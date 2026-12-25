import bpy, bmesh, math, os, json, struct
from mathutils import Vector, Matrix, Euler

RV = r"E:\0_CorruptionSimulator\RiverVillage"
TEX_DIR = os.path.join(RV, "Textures")
GODOT_TEX = os.path.join(RV, "GodotKit", "Textures")

# Build one Safe House variant at a time (or all 3 via HOUSE_VARIANT env var: H6_Chalk / H7_Ochre / H8_Mist).
# Expects H5_Honey.blend to already be open as the clean modular template!
VARIANTS = {
    "H6_Chalk": {
        "plaster_mat": "ChalkPlaster",
        "plaster_tint": (0.87, 0.83, 0.76),
        "wood_mat": "OliveWood",
        "wood_tint": (0.31, 0.44, 0.31),
        "tin_mat": "TinSlate",
        "tin_tint": (0.47, 0.56, 0.54),
        "bench_pos": (1.89, -3.09, 0.20),
        "jar_pos": (-2.33, -3.38, 0.20),
        "extra_jar": None,
        "bucket_pos": (-2.02, -2.66, 0.20),
        "sandals_pos": (-0.97, -3.53, 0.20),
        "sandals_rz": -0.26,
        "laundry_pos": (-3.92, 0.21, 0.0),
        "laundry_rz": math.pi / 2,
        "grass_side": -1,
    },
    "H7_Ochre": {
        "plaster_mat": "OchrePlaster",
        "plaster_tint": (0.58, 0.25, 0.13),
        "wood_mat": "IndigoWood",
        "wood_tint": (0.10, 0.19, 0.33),
        "tin_mat": "TinAged",
        "tin_tint": (0.36, 0.30, 0.24),
        "bench_pos": (-2.02, -2.92, 0.20),
        "jar_pos": (2.33, -3.38, 0.20),
        "extra_jar": (-1.08, -3.56, 0.20),
        "bucket_pos": (2.06, -2.66, 0.20),
        "sandals_pos": (1.08, -3.50, 0.20),
        "sandals_rz": 0.34,
        "laundry_pos": (3.92, 0.21, 0.0),
        "laundry_rz": math.pi / 2,
        "grass_side": 1,
    },
    "H8_Mist": {
        "plaster_mat": "MistPlaster",
        "plaster_tint": (0.38, 0.54, 0.62),
        "wood_mat": "TealWood",
        "wood_tint": (0.08, 0.24, 0.26),
        "tin_mat": "TinMist",
        "tin_tint": (0.24, 0.38, 0.44),
        "bench_pos": (1.89, -3.09, 0.20),
        "jar_pos": (-2.33, -3.38, 0.20),
        "extra_jar": None,
        "bucket_pos": (-1.94, -2.66, 0.20),
        "sandals_pos": (1.02, -3.52, 0.20),
        "sandals_rz": -0.14,
        "laundry_pos": (-3.92, 0.85, 0.0),
        "laundry_rz": math.pi / 2,
        "grass_side": -1,
    },
}

def load_tex(fname, is_noncolor=False):
    path = os.path.join(TEX_DIR, fname)
    for img in bpy.data.images:
        if os.path.basename(img.filepath).lower() == fname.lower() or img.name.lower() == fname.lower():
            img.filepath = path; img.reload(); img.name = fname
            img.colorspace_settings.name = 'Non-Color' if is_noncolor else 'sRGB'
            return img
    img = bpy.data.images.load(path, check_existing=True)
    img.name = fname
    img.colorspace_settings.name = 'Non-Color' if is_noncolor else 'sRGB'
    return img

def make_pbr_mat(name, col_tex, norm_tex=None, roughness=0.50, metallic=0.0, norm_strength=1.0, tint=None):
    mat = bpy.data.materials.get(name) or bpy.data.materials.new(name)
    mat.use_nodes = True
    nt = mat.node_tree; nt.nodes.clear()
    out = nt.nodes.new("ShaderNodeOutputMaterial")
    bsdf = nt.nodes.new("ShaderNodeBsdfPrincipled")
    bsdf.inputs["Roughness"].default_value = roughness
    bsdf.inputs["Metallic"].default_value = metallic
    nt.links.new(bsdf.outputs["BSDF"], out.inputs["Surface"])
    tc = nt.nodes.new("ShaderNodeTexImage"); tc.image = load_tex(col_tex, False)
    if tint is not None:
        mat.diffuse_color = (*tint, 1.0)
        mix = nt.nodes.new("ShaderNodeMix")
        mix.data_type = 'RGBA'; mix.blend_type = 'MULTIPLY'
        mix.inputs["Factor"].default_value = 1.0
        in_a = next(i for i in mix.inputs if i.name == 'A' and i.type == 'RGBA')
        in_b = next(i for i in mix.inputs if i.name == 'B' and i.type == 'RGBA')
        out_r = next(o for o in mix.outputs if o.type == 'RGBA')
        in_b.default_value = (*tint, 1.0)
        nt.links.new(tc.outputs["Color"], in_a)
        nt.links.new(out_r, bsdf.inputs["Base Color"])
    else:
        mat.diffuse_color = (1.0, 1.0, 1.0, 1.0)
        nt.links.new(tc.outputs["Color"], bsdf.inputs["Base Color"])
    if norm_tex:
        tn = nt.nodes.new("ShaderNodeTexImage"); tn.image = load_tex(norm_tex, True)
        nm = nt.nodes.new("ShaderNodeNormalMap"); nm.inputs["Strength"].default_value = norm_strength
        nt.links.new(tn.outputs["Color"], nm.inputs["Color"])
        nt.links.new(nm.outputs["Normal"], bsdf.inputs["Normal"])
    return mat

def add_col_box(bm, cx, cy, cz, sx, sy, sz):
    m = Matrix.Translation((cx, cy, cz)) @ Matrix.Diagonal((sx, sy, sz, 1.0))
    ret = bmesh.ops.create_cube(bm, size=1.0, matrix=m)
    uv_l = bm.loops.layers.uv.verify()
    faces = list({f for v in ret["verts"] for f in v.link_faces})
    bm.normal_update()
    for f in faces:
        f.normal_update(); n = f.normal
        for l in f.loops:
            p = l.vert.co
            if abs(n.z) > 0.7: l[uv_l].uv = (p.x, p.y)
            elif abs(n.x) > 0.7: l[uv_l].uv = (p.y, p.z)
            else: l[uv_l].uv = (p.x, p.z)

def patch_and_share(glb_path, gltf_out_path, tex_rel_prefix="../Textures/"):
    with open(glb_path, "rb") as f: data = f.read()
    json_len, _ = struct.unpack("<II", data[12:20])
    gltf = json.loads(data[20:20+json_len].decode("utf-8"))
    bin_off = 20 + json_len
    bin_len, _ = struct.unpack("<II", data[bin_off:bin_off+8])
    bin_bytes = data[bin_off+8:bin_off+8+bin_len]
    for mat_g in gltf.get("materials", []):
        bmat = bpy.data.materials.get(mat_g.get("name", ""))
        if bmat and bmat.use_nodes and any(n.type == 'MIX' and n.data_type == 'RGBA' and n.blend_type == 'MULTIPLY' for n in bmat.node_tree.nodes):
            c = bmat.diffuse_color
            mat_g.setdefault("pbrMetallicRoughness", {})["baseColorFactor"] = [round(c[0], 5), round(c[1], 5), round(c[2], 5), 1.0]
    jbytes = json.dumps(gltf, separators=(",", ":")).encode("utf-8")
    while len(jbytes) % 4 != 0: jbytes += b" "
    bbytes = bin_bytes
    while len(bbytes) % 4 != 0: bbytes += b"\x00"
    with open(glb_path, "wb") as f:
        f.write(struct.pack("<4sII", b"glTF", 2, 12 + 8 + len(jbytes) + 8 + len(bbytes)))
        f.write(struct.pack("<II", len(jbytes), 0x4E4F534A)); f.write(jbytes)
        f.write(struct.pack("<II", len(bbytes), 0x004E4942)); f.write(bbytes)
    gltf_ext = json.loads(json.dumps(gltf)); img_bvs = set()
    known_tex = {os.path.splitext(fn)[0].lower(): fn for fn in os.listdir(GODOT_TEX) if fn.lower().endswith(".png")}
    for img in gltf_ext.get("images", []):
        if "bufferView" in img: img_bvs.add(img.pop("bufferView"))
        base = os.path.splitext(img.get("name", ""))[0].lower()
        if "." in base and base.split(".")[0] in known_tex: base = base.split(".")[0]
        fn = known_tex.get(base) or next(fn for k, fn in known_tex.items() if base.startswith(k) or k.startswith(base))
        img["uri"] = tex_rel_prefix + fn; img.pop("mimeType", None)
    old_bvs, new_bvs, bv_remap, out_chunks = gltf_ext.get("bufferViews", []), [], {}, bytearray()
    for idx, bv in enumerate(old_bvs):
        if idx in img_bvs: continue
        while len(out_chunks) % 4 != 0: out_chunks.append(0)
        new_off = len(out_chunks); out_chunks.extend(bin_bytes[bv.get("byteOffset",0):bv.get("byteOffset",0)+bv["byteLength"]])
        nbv = dict(bv); nbv["byteOffset"] = new_off; nbv["buffer"] = 0
        bv_remap[idx] = len(new_bvs); new_bvs.append(nbv)
    while len(out_chunks) % 4 != 0: out_chunks.append(0)
    gltf_ext["bufferViews"] = new_bvs
    for acc in gltf_ext.get("accessors", []):
        if "bufferView" in acc: acc["bufferView"] = bv_remap[acc["bufferView"]]
    bin_name = os.path.splitext(os.path.basename(gltf_out_path))[0] + ".bin"
    gltf_ext["buffers"] = [{"byteLength": len(out_chunks), "uri": bin_name}]
    with open(os.path.join(os.path.dirname(gltf_out_path), bin_name), "wb") as f: f.write(out_chunks)
    with open(gltf_out_path, "w", encoding="utf-8") as f: json.dump(gltf_ext, f, separators=(",", ":"))

def build_variant(vname):
    cfg = VARIANTS[vname]
    scene = bpy.context.scene
    scene.name = vname

    # Clean old collision & stray studio objects
    for o in list(bpy.data.objects):
        if o.name.endswith("-colonly") or o.name.startswith(("Camera", "Light", "Cube", "Studio_")):
            bpy.data.objects.remove(o, do_unlink=True)
    for o in bpy.data.objects:
        if o.animation_data: o.animation_data_clear()
    for act in list(bpy.data.actions):
        bpy.data.actions.remove(act)

    # Create organized collections & root
    col_h = bpy.data.collections.new(vname)
    col_studio = bpy.data.collections.new("Preview_Studio")
    scene.collection.children.link(col_h)
    scene.collection.children.link(col_studio)
    root = bpy.data.objects.new(vname, None)
    col_h.objects.link(root)

    # Move all house objects under col_h and parent to root
    house_objs = [o for o in list(bpy.data.objects) if o != root]
    for o in house_objs:
        for c in list(o.users_collection): c.objects.unlink(o)
        col_h.objects.link(o)
        o.parent = root

    # Retint Plaster (Honey -> variant), Painted Wood (Teal -> variant), Corrugated Tin (Zinc -> variant)
    mat_honey = bpy.data.materials.get("Honey")
    if mat_honey:
        mat_honey.name = cfg["plaster_mat"]
        make_pbr_mat(cfg["plaster_mat"], "LimeColor.png", "LimeNormal.png", roughness=0.88, metallic=0.0, norm_strength=0.95, tint=cfg["plaster_tint"])

    mat_teal = bpy.data.materials.get("Teal")
    if mat_teal:
        mat_teal.name = cfg["wood_mat"]
        make_pbr_mat(cfg["wood_mat"], "WoodColor.png", "WoodNormal.png", roughness=0.62, metallic=0.0, norm_strength=0.65, tint=cfg["wood_tint"])

    mat_zinc = bpy.data.materials.get("Zinc")
    if mat_zinc:
        mat_zinc.name = cfg["tin_mat"]
        make_pbr_mat(cfg["tin_mat"], "TinColor.png", "TinNormal.png", roughness=0.58, metallic=0.38, norm_strength=0.85, tint=cfg["tin_tint"])

    # Vary porch & yard prop layout cleanly (keeping front entrance X=-0.9..+0.9 completely unobstructed!)
    door_obj = None
    jar_mesh = None; taro_mesh = None
    grass_objs = []
    for o in house_objs:
        base = o.name.split(".")[0]
        if base == "Door_HingeLeft":
            o.name = "Door_HingeLeft"
            door_obj = o
        elif base == "Bench":
            o.location = cfg["bench_pos"]
        elif base == "ClayJar":
            o.location = cfg["jar_pos"]; jar_mesh = o.data
        elif base == "Taro":
            jp = cfg["jar_pos"]
            o.location = (jp[0], jp[1], jp[2] + 0.38); taro_mesh = o.data
        elif base == "Bucket":
            o.location = cfg["bucket_pos"]
        elif base == "Sandals":
            o.location = cfg["sandals_pos"]
            o.rotation_euler = (0.0, 0.0, cfg["sandals_rz"])
        elif base == "Laundry":
            o.location = cfg["laundry_pos"]
            o.rotation_euler = (0.0, 0.0, cfg["laundry_rz"])
        elif base == "Grass":
            grass_objs.append(o)

    if cfg["extra_jar"] is not None and jar_mesh and taro_mesh:
        ex, ey, ez = cfg["extra_jar"]
        j2 = bpy.data.objects.new("ClayJar_Extra", jar_mesh)
        j2.location = (ex, ey, ez); j2.parent = root; col_h.objects.link(j2)
        t2 = bpy.data.objects.new("Taro_Extra", taro_mesh)
        t2.location = (ex, ey, ez + 0.38); t2.rotation_euler = (0, 0, 1.2); t2.parent = root; col_h.objects.link(t2)

    gside = cfg["grass_side"]
    for i, go in enumerate(sorted(grass_objs, key=lambda x: x.name)):
        go.location = (gside * (3.24 + 0.13 * math.sin(i)), i * 0.44 - 1.76, 0.0)
        go.rotation_euler = (0.0, 0.0, float(i))

    # Rebuild accurate lightweight StaticBounds collision from exact current placements!
    bpy.context.view_layer.update()
    bm_col = bmesh.new()
    for o in list(col_h.objects):
        if o.type != 'MESH': continue
        bname = o.name.split(".")[0]
        x, y, z = o.location
        side = abs(math.sin(o.rotation_euler.z)) > 0.5
        if bname.startswith("Portal"):
            for s in (-1, 1): add_col_box(bm_col, x + s * 0.85, y, z + 1.5, 0.30, 0.16, 3.0)
            add_col_box(bm_col, x, y, z + 2.66, 1.40, 0.16, 0.68)
        elif bname.startswith(("Panel", "Window")):
            add_col_box(bm_col, x, y, z + 1.5, 0.16 if side else 2.0, 2.0 if side else 0.16, 3.0)
        elif bname in ("Pillar", "CanopyPost", "Step", "Floor_2m", "Bench", "Desk", "Trunk", "Cot", "Stool"):
            w, d, h = o.dimensions
            if w > 0.01 and d > 0.01 and h > 0.01:
                add_col_box(bm_col, x, y, z + h * 0.5, d if side else w, w if side else d, h)
    # Roof collision prism
    add_col_box(bm_col, 0.0, -0.5, 3.72, 6.4, 5.4, 1.05)

    mesh_col = bpy.data.meshes.new(f"StaticBounds_{vname}")
    bmesh.ops.recalc_face_normals(bm_col, faces=bm_col.faces)
    bm_col.to_mesh(mesh_col); bm_col.free(); mesh_col.update()
    mesh_col.materials.append(bpy.data.materials.get("Ink") or bpy.data.materials["Iron"])
    obj_col = bpy.data.objects.new(f"{vname}-colonly", mesh_col)
    obj_col.parent = root; obj_col.display_type = 'WIRE'; obj_col.hide_render = True; obj_col.hide_viewport = True
    col_h.objects.link(obj_col)

    # Single clean Open_Front NLA animation on Door_HingeLeft
    scene.frame_start = 1; scene.frame_end = 40; scene.render.fps = 24
    if door_obj is not None:
        act = bpy.data.actions.new(name=f"Open_Front_{vname}")
        door_obj.animation_data_create(); door_obj.animation_data.action = act
        for fr, deg in [(1, 0.0), (14, -95.0), (28, -95.0), (40, 0.0)]:
            door_obj.rotation_euler = (0.0, 0.0, math.radians(deg))
            door_obj.keyframe_insert("rotation_euler", frame=fr)
        tr = door_obj.animation_data.nla_tracks.new(); tr.name = "Open_Front"
        st = tr.strips.new("Open_Front", 1, act); st.action_frame_start = 1; st.action_frame_end = 40
        door_obj.animation_data.action = None
        door_obj.rotation_euler = (0.0, 0.0, 0.0)

    # Clean orphan datablocks
    for blk in (bpy.data.materials, bpy.data.images, bpy.data.meshes):
        for item in list(blk):
            if item.users == 0: blk.remove(item)

    # Export Building GLB + GodotKit glTF/bin
    bpy.ops.object.select_all(action='DESELECT')
    obj_col.hide_viewport = False
    for o in col_h.objects: o.select_set(True)
    bpy.context.view_layer.objects.active = root
    glb_b = os.path.join(RV, "Buildings", f"{vname}.glb")
    gltf_b = os.path.join(RV, "GodotKit", "Buildings", f"{vname}.gltf")
    bpy.ops.export_scene.gltf(
        filepath=glb_b, export_format='GLB', use_selection=True,
        export_yup=True, export_apply=False, export_texcoords=True,
        export_normals=True, export_tangents=True, export_materials='EXPORT',
        export_animations=True, export_animation_mode='NLA_TRACKS'
    )
    obj_col.hide_viewport = True
    bpy.ops.object.select_all(action='DESELECT')
    patch_and_share(glb_b, gltf_b)

    with open(glb_b, "rb") as f:
        raw = f.read(); jlen, _ = struct.unpack("<II", raw[12:20])
        print(f"{vname}_CLIPS:", [a["name"] for a in json.loads(raw[20:20+jlen]).get("animations", [])])

    # Build Tea-Lane Warm Afternoon Studio
    bm_g = bmesh.new(); bmesh.ops.create_grid(bm_g, x_segments=2, y_segments=2, size=40.0)
    m_g = bpy.data.meshes.new("Studio_GroundMesh"); bm_g.to_mesh(m_g); bm_g.free()
    mat_g = make_pbr_mat("Studio_GroundMat", "LimeColor.png", "LimeNormal.png", roughness=0.92, tint=(0.66, 0.56, 0.44))
    m_g.materials.append(mat_g)
    col_studio.objects.link(bpy.data.objects.new("Studio_Ground", m_g))

    sun_d = bpy.data.lights.new("Sun_Afternoon", type='SUN')
    sun_d.energy = 6.0; sun_d.color = (1.0, 0.737, 0.465); sun_d.angle = math.radians(2.8)
    sun_o = bpy.data.objects.new("Sun_Afternoon", sun_d)
    sun_o.location = (-10.0, -8.0, 10.0); sun_o.rotation_euler = (0.908, 0.175, -0.663)
    col_studio.objects.link(sun_o)

    w = scene.world or bpy.data.worlds.new("World")
    scene.world = w; w.use_nodes = True
    bg = w.node_tree.nodes.get("Background")
    if bg: bg.inputs[0].default_value = (0.68, 0.80, 1.0, 1.0); bg.inputs[1].default_value = 0.56

    cam_d = bpy.data.cameras.new("Camera"); cam = bpy.data.objects.new("Camera", cam_d)
    col_studio.objects.link(cam); scene.camera = cam
    cam.location = (-6.2, -8.2, 3.15)
    cam.rotation_euler = (Vector((0.1, -0.8, 1.75)) - cam.location).to_track_quat('-Z', 'Y').to_euler()
    cam.data.lens = 35

    bpy.ops.file.pack_all()
    bpy.ops.wm.save_as_mainfile(filepath=os.path.join(RV, "Buildings", f"{vname}.blend"), compress=True)

    vis_objs = [o for o in col_h.objects if o.type == 'MESH' and not o.hide_render]
    print(f"{vname}_VISIBLE_TRIS:", sum(sum(len(p.vertices)-2 for p in o.data.polygons) for o in vis_objs))

    # Frame live 3D viewport nicely if GUI window is open
    wm = bpy.context.window_manager
    if wm and wm.windows:
        for area in wm.windows[0].screen.areas:
            if area.type == 'VIEW_3D':
                for space in area.spaces:
                    if space.type == 'VIEW_3D':
                        space.shading.type = 'MATERIAL'
                        r3d = space.region_3d
                        r3d.view_perspective = 'PERSP'
                        r3d.view_location = Vector((0.1, -0.8, 1.75))
                        r3d.view_distance = 10.2
                        r3d.view_rotation = (Vector((0.1, -0.8, 1.75)) - Vector((-6.2, -8.2, 3.15))).to_track_quat('-Z', 'Y')

    if os.environ.get("SKIP_RENDER") != "1":
        scene.render.engine = 'CYCLES'; scene.cycles.samples = 36; scene.cycles.use_denoising = True
        scene.render.resolution_x = 1280; scene.render.resolution_y = 800
        scene.render.filepath = os.path.join(RV, "Previews", f"{vname}.png")
        bpy.ops.render.render(write_still=True)

    print(f"{vname}_BUILD_COMPLETE")

if __name__ == "__main__":
    target = os.environ.get("HOUSE_VARIANT", "H6_Chalk")
    build_variant(target)
