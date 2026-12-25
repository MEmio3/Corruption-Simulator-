import bpy, bmesh, math, os, json, struct
from mathutils import Vector, Matrix, Euler

RV = r"E:\0_CorruptionSimulator\RiverVillage"
TEX_DIR = os.path.join(RV, "Textures")
GODOT_TEX = os.path.join(RV, "GodotKit", "Textures")

def load_tex(fname, is_normal=False):
    for img in bpy.data.images:
        if os.path.basename(img.filepath).lower() == fname.lower() or img.name.lower() == fname.lower():
            img.filepath = os.path.join(TEX_DIR, fname)
            img.reload()
            img.name = fname
            if is_normal: img.colorspace_settings.name = 'Non-Color'
            return img
    img = bpy.data.images.load(os.path.join(TEX_DIR, fname), check_existing=True)
    img.name = fname
    if is_normal: img.colorspace_settings.name = 'Non-Color'
    return img

def make_shared_mat(name, base_tex, norm_tex, tint_rgba=None, rough=0.88, metal=0.0, norm_strength=1.0):
    if name in bpy.data.materials:
        mat = bpy.data.materials[name]
    else:
        mat = bpy.data.materials.new(name)
    mat.use_nodes = True
    mat.diffuse_color = (tint_rgba[0], tint_rgba[1], tint_rgba[2], 1.0) if tint_rgba else (1.0, 1.0, 1.0, 1.0)
    nt = mat.node_tree; nt.nodes.clear()
    out = nt.nodes.new("ShaderNodeOutputMaterial")
    bsdf = nt.nodes.new("ShaderNodeBsdfPrincipled")
    bsdf.inputs["Roughness"].default_value = rough
    bsdf.inputs["Metallic"].default_value = metal
    nt.links.new(bsdf.outputs["BSDF"], out.inputs["Surface"])

    if base_tex:
        t_col = nt.nodes.new("ShaderNodeTexImage")
        t_col.image = load_tex(base_tex, False)
        if tint_rgba:
            mix = nt.nodes.new("ShaderNodeMix")
            mix.data_type = 'RGBA'; mix.blend_type = 'MULTIPLY'
            mix.inputs["Factor"].default_value = 1.0
            mix.inputs["B"].default_value = (tint_rgba[0], tint_rgba[1], tint_rgba[2], 1.0)
            nt.links.new(t_col.outputs["Color"], mix.inputs["A"])
            nt.links.new(mix.outputs["Result"], bsdf.inputs["Base Color"])
        else:
            nt.links.new(t_col.outputs["Color"], bsdf.inputs["Base Color"])
    if norm_tex:
        t_nrm = nt.nodes.new("ShaderNodeTexImage")
        t_nrm.image = load_tex(norm_tex, True)
        nmap = nt.nodes.new("ShaderNodeNormalMap")
        nmap.inputs["Strength"].default_value = norm_strength
        nt.links.new(t_nrm.outputs["Color"], nmap.inputs["Color"])
        nt.links.new(nmap.outputs["Normal"], bsdf.inputs["Normal"])
    return mat

def add_box(bm, center, size, mat_idx=0, rot_euler=(0,0,0), bevel=0.0):
    res = bmesh.ops.create_cube(bm, size=1.0)
    verts = res['verts']
    bmesh.ops.transform(bm, matrix=Matrix.Translation(center) @ Euler(rot_euler, 'XYZ').to_matrix().to_4x4() @ Matrix.Diagonal((size[0], size[1], size[2], 1.0)), verts=verts)
    faces = list({f for v in verts for f in v.link_faces})
    for f in faces: f.material_index = mat_idx
    if bevel > 0.0:
        edges = list({e for f in faces for e in f.edges})
        rb = bmesh.ops.bevel(bm, geom=edges, offset=bevel, segments=1, affect='EDGES', clamp_overlap=True)
        for f in rb['faces']: f.material_index = mat_idx
    return verts

# ---------------------------------------------------------
# 1. REBUILD Bridge_Deck_2x4m_Cracked WITH PROPER 0..1 UVs + TANGENT-SPACE NORMAL MAP + SUBTLE 3D SAG!
#    (ZERO black strips, ZERO brown boxes, ZERO z-fighting!)
# ---------------------------------------------------------
mat_conc_deck    = bpy.data.materials["BridgeConcreteDeck"]
mat_conc_pier    = bpy.data.materials["BridgeConcretePier"]
mat_conc_cracked = make_shared_mat(
    "BridgeConcreteCracked",
    "CrackedConcrete_Color.png",
    "CrackedConcrete_Normal.png",
    tint_rgba=(0.56, 0.50, 0.40),  # Exact match to BridgeConcreteDeck!
    rough=0.90,
    norm_strength=1.45,
)

mesh_cr = bpy.data.meshes["Bridge_Deck_2x4m_Cracked"]
mesh_cr.materials.clear()
for m in [mat_conc_cracked, mat_conc_deck, mat_conc_pier]:
    mesh_cr.materials.append(m)

bm = bmesh.new()
uv_layer = bm.loops.layers.uv.verify()

# Build clean subdivided top road slab (X in [-0.997, +0.997], Y in [-1.997, +1.997], Z = 0.18 .. 0.38)
# Top surface uses clean 8 x 14 grid with 0..1 planar UVs mapped directly to CrackedConcrete_Color/Normal
# AND subtle structural sag (-0.018 m in the center, 0.000 m at outer edges so neighbors stay 100% flush!)
hx, hy = 0.997, 1.997
z_bot, z_top = 0.180, 0.380
nx, ny = 8, 14

def sag_z(u, v):
    # u, v in [0, 1]; zero along outer borders, gentle structural slump (-1.8 cm) in middle!
    sx = math.sin(u * math.pi)
    sy = math.sin(v * math.pi)
    return z_top - 0.018 * (sx * sy) ** 1.6

top_grid = [[None]*(ny+1) for _ in range(nx+1)]
bot_grid = [[None]*(ny+1) for _ in range(nx+1)]
for i in range(nx+1):
    u = i / nx
    px = -hx + 2.0 * hx * u
    for j in range(ny+1):
        v = j / ny
        py = -hy + 2.0 * hy * v
        top_grid[i][j] = bm.verts.new((px, py, sag_z(u, v)))
        # Only need perimeter vertices on bottom + corners (or full simple grid)
        bot_grid[i][j] = bm.verts.new((px, py, z_bot))

# Top cracked faces (mat 0 = BridgeConcreteCracked, exact [0..1] UVs!)
for i in range(nx):
    for j in range(ny):
        f = bm.faces.new([top_grid[i][j], top_grid[i+1][j], top_grid[i+1][j+1], top_grid[i][j+1]])
        f.material_index = 0
        f.smooth = True
        for l, (iu, iv) in zip(f.loops, [(i,j), (i+1,j), (i+1,j+1), (i,j+1)]):
            l[uv_layer].uv = (iu / nx, iv / ny)

# Bottom solid underside face (mat 1)
for i in range(nx):
    for j in range(ny):
        f = bm.faces.new([bot_grid[i][j], bot_grid[i][j+1], bot_grid[i+1][j+1], bot_grid[i+1][j]])
        f.material_index = 1
        for l in f.loops:
            l[uv_layer].uv = (l.vert.co.x * 0.45, l.vert.co.y * 0.45)

# 4 outer perimeter rim walls (mat 1 = BridgeConcreteDeck, clean box UVs)
for i in range(nx):
    # South edge (j=0)
    f = bm.faces.new([bot_grid[i][0], bot_grid[i+1][0], top_grid[i+1][0], top_grid[i][0]])
    f.material_index = 1
    for l in f.loops: l[uv_layer].uv = (l.vert.co.x * 0.45, l.vert.co.z * 0.45)
    # North edge (j=ny)
    f = bm.faces.new([bot_grid[i+1][ny], bot_grid[i][ny], top_grid[i][ny], top_grid[i+1][ny]])
    f.material_index = 1
    for l in f.loops: l[uv_layer].uv = (l.vert.co.x * 0.45, l.vert.co.z * 0.45)
for j in range(ny):
    # West edge (i=0)
    f = bm.faces.new([bot_grid[0][j+1], bot_grid[0][j], top_grid[0][j], top_grid[0][j+1]])
    f.material_index = 1
    for l in f.loops: l[uv_layer].uv = (l.vert.co.y * 0.45, l.vert.co.z * 0.45)
    # East edge (i=nx)
    f = bm.faces.new([bot_grid[nx][j], bot_grid[nx][j+1], top_grid[nx][j+1], top_grid[nx][j]])
    f.material_index = 1
    for l in f.loops: l[uv_layer].uv = (l.vert.co.y * 0.45, l.vert.co.z * 0.45)

# Twin underside cast concrete girder ribs + cross diaphragm (matching Bridge_Deck_2x4m 100%)
for gx in (-0.62, 0.62):
    add_box(bm, (gx, 0, 0.09), (0.36, 3.96, 0.18), mat_idx=2, bevel=0.015)
add_box(bm, (0, 0, 0.10), (1.80, 0.28, 0.16), mat_idx=2, bevel=0.01)
for f in bm.faces:
    if f.material_index == 2:
        n = f.normal; ax, ay, az = abs(n.x), abs(n.y), abs(n.z)
        for l in f.loops:
            co = l.vert.co
            l[uv_layer].uv = (co.x*0.45, co.y*0.45) if az>=ax and az>=ay else ((co.y*0.45, co.z*0.45) if ax>=ay else (co.x*0.45, co.z*0.45))

ngons = [f for f in bm.faces if len(f.verts) > 4]
if ngons: bmesh.ops.triangulate(bm, faces=ngons)
bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
bm.to_mesh(mesh_cr); bm.free(); mesh_cr.update()
print("Rebuilt Bridge_Deck_2x4m_Cracked with real normal-mapped fractures: tris =", sum(len(p.vertices)-2 for p in mesh_cr.polygons))

# ---------------------------------------------------------
# 2. BUILD & ADD REUSABLE Bridge_Barrier_Rest (IRON CATCH CRADLE POST FOR CLOSED BOOM!)
# ---------------------------------------------------------
mat_iron  = bpy.data.materials["Iron"]
mat_ochre = bpy.data.materials["OchreCap"]
mat_steel = bpy.data.materials["Steel"]

mesh_rest = bpy.data.meshes.get("Bridge_Barrier_Rest") or bpy.data.meshes.new("Bridge_Barrier_Rest")
mesh_rest.materials.clear()
for m in [mat_conc_pier, mat_iron, mat_ochre, mat_steel]:
    mesh_rest.materials.append(m)

bm_r = bmesh.new()
add_box(bm_r, (0, 0, 0.05), (0.28, 0.28, 0.10), mat_idx=0, bevel=0.012)     # concrete base
add_box(bm_r, (0, 0, 0.46), (0.10, 0.10, 0.72), mat_idx=1, bevel=0.008)     # iron upright
add_box(bm_r, (0, 0, 0.60), (0.11, 0.11, 0.10), mat_idx=2, bevel=0.005)     # ochre visibility collar
# U-shaped steel catch fork cradling the closed barrier arm (boom center Z = 0.88, bottom at Z = 0.825!)
add_box(bm_r, (0, 0,     0.815), (0.12, 0.22, 0.025), mat_idx=3, bevel=0.004)
add_box(bm_r, (0,-0.095, 0.885), (0.12, 0.03, 0.15),  mat_idx=3, bevel=0.004)
add_box(bm_r, (0, 0.095, 0.885), (0.12, 0.03, 0.15),  mat_idx=3, bevel=0.004)

ngons = [f for f in bm_r.faces if len(f.verts) > 4]
if ngons: bmesh.ops.triangulate(bm_r, faces=ngons)
bmesh.ops.recalc_face_normals(bm_r, faces=bm_r.faces)
uv_r = bm_r.loops.layers.uv.verify()
for f in bm_r.faces:
    n = f.normal; ax, ay, az = abs(n.x), abs(n.y), abs(n.z)
    for l in f.loops:
        co = l.vert.co
        l[uv_r].uv = (co.x*1.2, co.y*1.2) if az>=ax and az>=ay else ((co.y*1.2, co.z*1.2) if ax>=ay else (co.x*1.2, co.z*1.2))
bm_r.to_mesh(mesh_rest); bm_r.free(); mesh_rest.update()

col_lib    = bpy.data.collections["Bridge_Parts_Library"]
col_bridge = bpy.data.collections["B_Bridge"]
grp_s4     = bpy.data.objects["Stage04_Finish"]

if "LIB_Bridge_Barrier_Rest" not in bpy.data.objects:
    lobj = bpy.data.objects.new("LIB_Bridge_Barrier_Rest", mesh_rest)
    col_lib.objects.link(lobj)

for rname, rloc in [
    ("Bridge_Barrier_Rest_South", ( 4.44, -16.25, 0.0)),
    ("Bridge_Barrier_Rest_North", (-4.44,  16.25, 0.0)),
]:
    if rname in bpy.data.objects:
        o = bpy.data.objects[rname]
    else:
        o = bpy.data.objects.new(rname, mesh_rest)
        col_bridge.objects.link(o)
        o.parent = grp_s4
    o.location = rloc
    o.rotation_euler = (0, 0, 0)

# ---------------------------------------------------------
# 3. EXPORT UPDATED PARTS & ASSEMBLED B_Bridge (works cleanly in background mode too!)
# ---------------------------------------------------------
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

vl_lib = bpy.context.view_layer.layer_collection.children["Bridge_Parts_Library"]
vl_lib.exclude = False
for part_name in ("Bridge_Deck_2x4m_Cracked", "Bridge_Barrier_Rest"):
    bpy.ops.object.select_all(action='DESELECT')
    obj = bpy.data.objects[f"LIB_{part_name}"]
    obj.name = part_name; obj.select_set(True); bpy.context.view_layer.objects.active = obj
    glb_p = os.path.join(RV, "Parts", f"{part_name}.glb")
    gltf_p = os.path.join(RV, "GodotKit", "Parts", f"{part_name}.gltf")
    bpy.ops.export_scene.gltf(
        filepath=glb_p, export_format='GLB', use_selection=True,
        export_yup=True, export_apply=True, export_texcoords=True,
        export_normals=True, export_tangents=True, export_materials='EXPORT',
        export_animations=False,
    )
    obj.name = f"LIB_{part_name}"
    patch_and_share(glb_p, gltf_p)
    print("Exported part:", part_name)
vl_lib.exclude = True

# Export updated B_Bridge (now with Gate Rest Fork Posts!)
col_obj = bpy.data.objects["B_Bridge-colonly"]
bpy.ops.object.select_all(action='DESELECT')
col_obj.hide_viewport = False
for o in col_bridge.objects: o.select_set(True)
bpy.context.view_layer.objects.active = bpy.data.objects["B_Bridge"]
glb_b = os.path.join(RV, "Buildings", "B_Bridge.glb")
gltf_b = os.path.join(RV, "GodotKit", "Buildings", "B_Bridge.gltf")
bpy.ops.export_scene.gltf(
    filepath=glb_b, export_format='GLB', use_selection=True,
    export_yup=True, export_apply=False, export_texcoords=True,
    export_normals=True, export_tangents=True, export_materials='EXPORT',
    export_animations=True, export_animation_mode='ACTIONS',
)
col_obj.hide_viewport = True
bpy.ops.object.select_all(action='DESELECT')
patch_and_share(glb_b, gltf_b)

bpy.ops.file.pack_all()
bpy.ops.wm.save_as_mainfile(filepath=os.path.join(RV, "Buildings", "B_Bridge.blend"), compress=True)

# ---------------------------------------------------------
# 4. RENDER UPDATED CYCLES PREVIEWS (B_Bridge, StagesAndFailures, AND CrackedClose!)
# ---------------------------------------------------------
scene = bpy.context.scene; cam = bpy.data.objects["Camera"]
scene.camera = cam; scene.render.engine = 'CYCLES'; scene.cycles.samples = 48; scene.cycles.use_denoising = True
scene.render.resolution_x = 1280; scene.render.resolution_y = 800

# 1. Updated Hero Bridge (with new iron Gate Rest Fork Posts cradling booms!)
scene.frame_set(1)
cam.location = (-18.5, -26.0, 10.2)
cam.rotation_euler = (Vector((0.4, -1.5, 0.2)) - cam.location).to_track_quat('-Z', 'Y').to_euler()
cam.data.lens = 30
scene.render.filepath = os.path.join(RV, "Previews", "B_Bridge.png")
bpy.ops.render.render(write_still=True)

# 2. Full Stage 01 & Failure-State Lineup + Dedicated Close-Up of Normal-Mapped Cracked Deck!
col_show = bpy.data.collections.new("TMP_Showcase")
scene.collection.children.link(col_show)
bpy.context.view_layer.layer_collection.children["B_Bridge"].exclude = True

for nm, mn, loc, rot in [
    ("SH_Foot1",   "Bridge_Footing",          (-4.4, 29.5, 0.01), (0,0,0)),
    ("SH_Steel",   "Bridge_Cage_Steel",       (-4.4, 29.5, 0.81), (0,0,0)),
    ("SH_Foot2",   "Bridge_Footing",          ( 4.4, 29.5, 0.01), (0,0,0)),
    ("SH_Bamboo",  "Bridge_Cage_Bamboo",      ( 4.4, 29.5, 0.81), (0,0,0)),
    ("SH_Solid",   "Bridge_Deck_2x4m",        (-5.0, 23.0, 0.02), (0,0,math.pi/2)),
    ("SH_Cracked", "Bridge_Deck_2x4m_Cracked",( 0.0, 23.0, 0.02), (0,0,math.pi/2)),
    ("SH_Broken",  "Bridge_Deck_2x4m_Broken", ( 5.0, 23.0, 0.05), (0,0,math.pi/2)),
]:
    o = bpy.data.objects.new(nm, bpy.data.meshes[mn])
    col_show.objects.link(o); o.location = loc; o.rotation_euler = rot

cam.location = (0.0, 10.5, 7.6)
cam.rotation_euler = (Vector((0.0, 26.0, 0.8)) - cam.location).to_track_quat('-Z', 'Y').to_euler()
cam.data.lens = 32
scene.render.filepath = os.path.join(RV, "Previews", "B_Bridge_StagesAndFailures.png")
bpy.ops.render.render(write_still=True)

# Close-up raking angle on Solid vs Normal-Mapped Cracked vs Broken deck so every normal-mapped bevel shines!
cam.location = (-1.6, 17.6, 3.1)
cam.rotation_euler = (Vector((0.2, 23.0, 0.35)) - cam.location).to_track_quat('-Z', 'Y').to_euler()
cam.data.lens = 42
scene.render.filepath = os.path.join(RV, "Previews", "B_Bridge_CrackedClose.png")
bpy.ops.render.render(write_still=True)

for o in list(col_show.objects): bpy.data.objects.remove(o, do_unlink=True)
bpy.data.collections.remove(col_show)
bpy.context.view_layer.layer_collection.children["B_Bridge"].exclude = False
bpy.context.view_layer.update()

vis_objs = [o for o in col_bridge.objects if o.type == 'MESH' and not o.hide_render]
vis_tris = sum(sum(len(p.vertices) - 2 for p in o.data.polygons) for o in vis_objs)
print(f"SUCCESS: Final B_Bridge visible tris = {vis_tris}, Cracked deck tris = {sum(len(p.vertices)-2 for p in mesh_cr.polygons)}")
