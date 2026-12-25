import bpy, bmesh, math, os, json, struct
from mathutils import Vector, Matrix, Euler

RV = r"E:\0_CorruptionSimulator\RiverVillage"
TEX_DIR = os.path.join(RV, "Textures")
GODOT_TEX = os.path.join(RV, "GodotKit", "Textures")

def load_tex(fname, is_normal=False):
    for img in bpy.data.images:
        if os.path.basename(img.filepath).lower() == fname.lower() or img.name.lower() == fname.lower():
            img.filepath = os.path.join(TEX_DIR, fname); img.reload(); img.name = fname
            if is_normal: img.colorspace_settings.name = 'Non-Color'
            return img
    img = bpy.data.images.load(os.path.join(TEX_DIR, fname), check_existing=True)
    img.name = fname
    if is_normal: img.colorspace_settings.name = 'Non-Color'
    return img

# Upgrade Jute -> TwistedRopeMat (real 3-strand helical braided rope with normal map!)
mat_rope = bpy.data.materials.get("TwistedRopeMat") or bpy.data.materials.new("TwistedRopeMat")
mat_rope.use_nodes = True; mat_rope.diffuse_color = (1.0, 1.0, 1.0, 1.0)
nt = mat_rope.node_tree; nt.nodes.clear()
out = nt.nodes.new("ShaderNodeOutputMaterial")
bsdf = nt.nodes.new("ShaderNodeBsdfPrincipled")
bsdf.inputs["Roughness"].default_value = 0.88
nt.links.new(bsdf.outputs["BSDF"], out.inputs["Surface"])
tc = nt.nodes.new("ShaderNodeTexImage"); tc.image = load_tex("TwistedRope_Color.png", False)
tn = nt.nodes.new("ShaderNodeTexImage"); tn.image = load_tex("TwistedRope_Normal.png", True)
nm = nt.nodes.new("ShaderNodeNormalMap"); nm.inputs["Strength"].default_value = 1.35
nt.links.new(tc.outputs["Color"], bsdf.inputs["Base Color"])
nt.links.new(tn.outputs["Color"], nm.inputs["Color"])
nt.links.new(nm.outputs["Normal"], bsdf.inputs["Normal"])

mat_sal      = bpy.data.materials["Sal"]
mat_plank_lt = bpy.data.materials["FormWood"]
mat_plank_md = bpy.data.materials["WeatheredPlank"]
mat_wood_wet = bpy.data.materials["WetTimber"]
mat_iron     = bpy.data.materials["Iron"]
mat_brick    = bpy.data.materials["Brick"]
mat_conc     = bpy.data.materials["BridgeConcretePier"]

def sweep_rope_tube(bm, pts, radius=0.024, n_rad=7, mat_idx=0, closed=False, uv_repeat_per_m=4.0):
    pvecs = [Vector(p) for p in pts]; n_pts = len(pvecs)
    if n_pts < 2: return
    uv_l = bm.loops.layers.uv.verify()
    tangents = []
    for i in range(n_pts):
        if closed: t = pvecs[(i+1)%n_pts] - pvecs[(i-1)%n_pts]
        elif i == 0: t = pvecs[1] - pvecs[0]
        elif i == n_pts - 1: t = pvecs[-1] - pvecs[-2]
        else: t = pvecs[i+1] - pvecs[i-1]
        tangents.append(t.normalized() if t.length > 1e-6 else Vector((0,1,0)))
    t0 = tangents[0]
    ref = Vector((1,0,0)) if abs(t0.x) < 0.85 else Vector((0,0,1))
    nrm = (ref - t0 * ref.dot(t0)).normalized(); bnrm = t0.cross(nrm).normalized()
    rings, arc_lens = [], [0.0]
    for i in range(n_pts):
        if i > 0:
            arc_lens.append(arc_lens[-1] + (pvecs[i] - pvecs[i-1]).length)
            ti = tangents[i]
            nrm = (tangents[i-1].rotation_difference(ti) @ nrm).normalized()
            nrm = (nrm - ti * nrm.dot(ti)).normalized(); bnrm = ti.cross(nrm).normalized()
        ring = []
        for k in range(n_rad):
            ang = math.tau * k / n_rad
            wob = 1.0 + 0.06 * math.cos(3.0 * ang + arc_lens[i] * uv_repeat_per_m * 4.0 * math.tau)
            ring.append(bm.verts.new(pvecs[i] + (nrm*math.cos(ang) + bnrm*math.sin(ang))*(radius*wob)))
        rings.append(ring)
    seg_count = n_pts if closed else (n_pts - 1)
    total_len = arc_lens[-1] + ((pvecs[0] - pvecs[-1]).length if closed else 0.0)
    for i in range(seg_count):
        inext = (i + 1) % n_pts
        u0 = arc_lens[i] * uv_repeat_per_m
        u1 = (total_len if (closed and inext == 0) else arc_lens[inext]) * uv_repeat_per_m
        for k in range(n_rad):
            kn = (k + 1) % n_rad
            f = bm.faces.new([rings[i][k], rings[inext][k], rings[inext][kn], rings[i][kn]])
            f.material_index = mat_idx; f.smooth = True
            for l, uv in zip(f.loops, [(u0, k/n_rad), (u1, k/n_rad), (u1, (k+1)/n_rad), (u0, (k+1)/n_rad)]): l[uv_l].uv = uv
    if not closed:
        c0 = bm.verts.new(pvecs[0]); c1 = bm.verts.new(pvecs[-1])
        for k in range(n_rad):
            kn = (k + 1) % n_rad
            f0 = bm.faces.new([c0, rings[0][kn], rings[0][k]]); f0.material_index = mat_idx
            f1 = bm.faces.new([c1, rings[-1][k], rings[-1][kn]]); f1.material_index = mat_idx
            for fc in (f0, f1):
                for idx_l, l in enumerate(fc.loops): l[uv_l].uv = (0.1+(idx_l%2)*0.08, 0.1+(idx_l//2)*0.08)

def add_helical_coil(bm, cx, cy, z_bot, r_post, turns, r_rope, mat_idx):
    pts = []
    n_steps = int(turns * 12)
    for s in range(n_steps + 1):
        t = s / n_steps; ang = t * turns * math.tau
        pts.append((cx + math.cos(ang)*(r_post + r_rope*0.85), cy + math.sin(ang)*(r_post + r_rope*0.85), z_bot + t*turns*(r_rope*1.85)))
    sweep_rope_tube(bm, pts, radius=r_rope, n_rad=6, mat_idx=mat_idx, closed=False, uv_repeat_per_m=4.8)

def add_catenary_braid(bm, p0, p1, sag, radius, segs, mat_idx):
    v0, v1 = Vector(p0), Vector(p1)
    pts = []
    for i in range(segs + 1):
        t = i / segs; p = v0.lerp(v1, t); p.z -= sag * 4.0 * t * (1.0 - t)
        pts.append(p)
    sweep_rope_tube(bm, pts, radius=radius, n_rad=7, mat_idx=mat_idx, closed=False, uv_repeat_per_m=3.8)

def finalize_rebuilt(mesh, bm, mats):
    mesh.materials.clear()
    for m in mats: mesh.materials.append(m)
    ngons = [f for f in bm.faces if len(f.verts) > 4]
    if ngons: bmesh.ops.triangulate(bm, faces=ngons)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    uv_l = bm.loops.layers.uv.verify()
    for f in bm.faces:
        ls = list(f.loops); u0 = ls[0][uv_l].uv
        if any(abs((ls[i][uv_l].uv.x-u0.x)*(ls[i+1][uv_l].uv.y-u0.y)-(ls[i+1][uv_l].uv.x-u0.x)*(ls[i][uv_l].uv.y-u0.y)) < 1e-9 for i in range(1, len(ls)-1)):
            for idx_l, l in enumerate(ls): l[uv_l].uv = (0.1+(idx_l%2)*0.05, 0.1+(idx_l//2)*0.05)
    bm.to_mesh(mesh); bm.free(); mesh.update()

# 1. RopeDeck_4x2m: replace square box lashings & smooth cables (mat 3) with real braided rope tubes & rounded wraps!
m = bpy.data.meshes["RopeDeck_4x2m"]
bm = bmesh.new(); bm.from_mesh(m)
bmesh.ops.delete(bm, geom=[f for f in bm.faces if f.material_index == 3], context='FACES')
for sx in (-1.84, 1.84):
    sweep_rope_tube(bm, [(sx*0.96, -1.01, -0.24), (sx*0.96, 0.0, -0.24), (sx*0.96, 1.01, -0.24)], radius=0.036, n_rad=8, mat_idx=3, closed=False, uv_repeat_per_m=3.2)
    # Real rounded wrapped rope turns tying rub-rail & outer stringer at Y = +/-0.60 (ZERO square boxes!)
    for ly in (-0.60, 0.60):
        for dy in (-0.022, 0.022):
            loop = []
            for s in range(12):
                a = math.tau * s / 12
                rx = 0.095 if math.cos(a) * sx > 0 else 0.115
                loop.append((sx - 0.04*(1 if sx>0 else -1) + math.cos(a)*rx, ly + dy, -0.08 + math.sin(a)*0.165))
            sweep_rope_tube(bm, loop, radius=0.016, n_rad=6, mat_idx=3, closed=True, uv_repeat_per_m=5.0)
finalize_rebuilt(m, bm, [mat_sal, mat_plank_lt, mat_plank_md, mat_rope])

# 2. RopeRail_2m: replace all smooth cylinder ropes & sleeve rings (mat 1) with real braided ropes + helical post wraps!
m = bpy.data.meshes["RopeRail_2m"]
bm = bmesh.new(); bm.from_mesh(m)
bmesh.ops.delete(bm, geom=[f for f in bm.faces if f.material_index == 1], context='FACES')
add_helical_coil(bm, 0.0, 0.0, 0.99, 0.058, 3.0, 0.016, mat_idx=1)
add_helical_coil(bm, 0.0, 0.0, 0.50, 0.060, 2.5, 0.015, mat_idx=1)
add_catenary_braid(bm, (0.0, -1.01, 1.045), (0.0, 0.0,  1.045), 0.024, 0.029, 6, mat_idx=1)
add_catenary_braid(bm, (0.0,  0.0,  1.045), (0.0, 1.01, 1.045), 0.024, 0.029, 6, mat_idx=1)
add_catenary_braid(bm, (0.0, -1.01, 0.555), (0.0, 0.0,  0.555), 0.020, 0.021, 6, mat_idx=1)
add_catenary_braid(bm, (0.0,  0.0,  0.555), (0.0, 1.01, 0.555), 0.020, 0.021, 6, mat_idx=1)
for dy in (-0.50, 0.50):
    sweep_rope_tube(bm, [(0.0, dy, 0.04), (0.0, dy, 0.55), (0.0, dy, 1.03)], radius=0.013, n_rad=6, mat_idx=1, closed=False, uv_repeat_per_m=5.0)
finalize_rebuilt(m, bm, [mat_sal, mat_rope, mat_iron])

# 3. RopeAnchor_Post: replace flat cylinder collars & smooth guy ropes (mat 1) with REAL helical rope coils + braided guy-ropes!
m = bpy.data.meshes["RopeAnchor_Post"]
bm = bmesh.new(); bm.from_mesh(m)
bmesh.ops.delete(bm, geom=[f for f in bm.faces if f.material_index == 1], context='FACES')
add_helical_coil(bm, 0.0, 0.0, 1.48, 0.122, 4.0, 0.024, mat_idx=1)
add_helical_coil(bm, 0.0, 0.0, 0.98, 0.126, 3.0, 0.021, mat_idx=1)
add_helical_coil(bm, 0.0, -1.40, 0.16, 0.080, 3.0, 0.020, mat_idx=1)
add_catenary_braid(bm, (0.0, -0.08, 1.62), (0.0, -1.40, 0.24), 0.03, 0.035, 8, mat_idx=1)
add_catenary_braid(bm, (0.0, -0.08, 1.06), (0.0, -1.40, 0.24), 0.02, 0.028, 8, mat_idx=1)
finalize_rebuilt(m, bm, [mat_sal, mat_rope, mat_iron, mat_brick, mat_conc])

# 4. RopePile_Support: replace box knot & smooth collars (mat 2) with real wrapped helical coils + X-cross lashing!
m = bpy.data.meshes["RopePile_Support"]
bm = bmesh.new(); bm.from_mesh(m)
bmesh.ops.delete(bm, geom=[f for f in bm.faces if f.material_index == 2], context='FACES')
for sx in (-1.62, 1.62):
    add_helical_coil(bm, sx, 0.0, -0.42, 0.125, 3.5, 0.022, mat_idx=2)
# Real diagonal X-wrap binding the diagonal timber cross-braces at (0, 0, -0.945)
for ang_sign in (-1.0, 1.0):
    pts = [(math.cos(math.tau*s/10)*0.11, math.sin(math.tau*s/10)*0.095, -0.945 + ang_sign*math.cos(math.tau*s/10)*0.08) for s in range(10)]
    sweep_rope_tube(bm, pts, radius=0.020, n_rad=6, mat_idx=2, closed=True, uv_repeat_per_m=5.0)
finalize_rebuilt(m, bm, [mat_sal, mat_wood_wet, mat_rope])

# 5. RopeSuspension_Cables: true continuous braided sweeping catenary cables & vertical hangers!
m = bpy.data.meshes["RopeSuspension_Cables"]
bm = bmesh.new()
SAG_MAX = 0.36
def deck_z(y): u = y / 10.0; return -SAG_MAX * (1.0 - u*u)
for sx in (-1.86, 1.86):
    add_catenary_braid(bm, (sx, -10.15, 1.62), (sx, 10.15, 1.62), 0.56, 0.036, 20, mat_idx=0)
    for hy in (-8.0, -6.0, -4.0, -2.0, 0.0, 2.0, 4.0, 6.0, 8.0):
        t = (hy + 10.15) / 20.30
        z_cab = 1.62 - 0.56 * 4.0 * t * (1.0 - t)
        z_rail = deck_z(hy) + 1.04
        if z_cab > z_rail + 0.04:
            sweep_rope_tube(bm, [(sx, hy, z_rail), (sx, hy, z_cab)], radius=0.015, n_rad=6, mat_idx=0, closed=False, uv_repeat_per_m=5.0)
finalize_rebuilt(m, bm, [mat_rope])

for blk in (bpy.data.materials, bpy.data.images):
    for item in list(blk):
        if item.users == 0: blk.remove(item)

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

vl_lib = bpy.context.view_layer.layer_collection.children["Rope_Parts_Library"]
vl_lib.exclude = False
for part_name in ("RopeDeck_4x2m", "RopeRail_2m", "RopeAnchor_Post", "RopePile_Support", "RopeSuspension_Cables"):
    bpy.ops.object.select_all(action='DESELECT')
    obj = bpy.data.objects[f"LIB_{part_name}"]
    obj.name = part_name; obj.select_set(True); bpy.context.view_layer.objects.active = obj
    glb_p = os.path.join(RV, "Parts", f"{part_name}.glb")
    gltf_p = os.path.join(RV, "GodotKit", "Parts", f"{part_name}.gltf")
    bpy.ops.export_scene.gltf(filepath=glb_p, export_format='GLB', use_selection=True, export_yup=True, export_apply=True, export_texcoords=True, export_normals=True, export_tangents=True, export_materials='EXPORT', export_animations=False)
    obj.name = f"LIB_{part_name}"
    patch_and_share(glb_p, gltf_p)
vl_lib.exclude = True

col_rope = bpy.data.collections["W_RopeCrossing"]
col_obj  = bpy.data.objects["W_RopeCrossing-colonly"]
bpy.ops.object.select_all(action='DESELECT')
col_obj.hide_viewport = False
for o in col_rope.objects: o.select_set(True)
bpy.context.view_layer.objects.active = bpy.data.objects["W_RopeCrossing"]
glb_w = os.path.join(RV, "Buildings", "W_RopeCrossing.glb")
gltf_w = os.path.join(RV, "GodotKit", "Buildings", "W_RopeCrossing.gltf")
bpy.ops.export_scene.gltf(filepath=glb_w, export_format='GLB', use_selection=True, export_yup=True, export_apply=False, export_texcoords=True, export_normals=True, export_tangents=True, export_materials='EXPORT', export_animations=True, export_animation_mode='ACTIONS')
col_obj.hide_viewport = True
bpy.ops.object.select_all(action='DESELECT')
patch_and_share(glb_w, gltf_w)

bpy.ops.file.pack_all()
bpy.ops.wm.save_as_mainfile(filepath=os.path.join(RV, "Buildings", "W_RopeCrossing.blend"), compress=True)

# Re-render W_RopeCrossing Cycles previews with real braided helical ropes!
scene = bpy.context.scene; cam = bpy.data.objects["Camera"]
scene.camera = cam; scene.render.engine = 'CYCLES'; scene.cycles.samples = 48; scene.cycles.use_denoising = True
scene.render.resolution_x = 1280; scene.render.resolution_y = 800

cam.location = (-13.2, -16.8, 6.2)
cam.rotation_euler = (Vector((0.0, -0.5, -0.2)) - cam.location).to_track_quat('-Z', 'Y').to_euler()
cam.data.lens = 34
scene.render.filepath = os.path.join(RV, "Previews", "W_RopeCrossing.png")
bpy.ops.render.render(write_still=True)

cam.location = (-0.35, -13.8, 1.72)
cam.rotation_euler = (Vector((0.0, 2.0, 0.35)) - cam.location).to_track_quat('-Z', 'Y').to_euler()
cam.data.lens = 35
scene.render.filepath = os.path.join(RV, "Previews", "W_RopeCrossing_Walkway.png")
bpy.ops.render.render(write_still=True)
vis_objs = [o for o in col_rope.objects if o.type == 'MESH' and not o.hide_render]
print("W_ROPECROSSING_UPGRADE_DONE tris =", sum(sum(len(p.vertices)-2 for p in o.data.polygons) for o in vis_objs))
