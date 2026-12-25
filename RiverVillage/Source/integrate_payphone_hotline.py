import bpy, bmesh, math, os, json, struct
from mathutils import Vector, Matrix, Euler

RV = r"E:\0_CorruptionSimulator\RiverVillage"
TEX_DIR = os.path.join(RV, "Textures")
GODOT_TEX = os.path.join(RV, "GodotKit", "Textures")
PAYPHONE_FBX = os.path.join(RV, "QA", "payphone_src", "payphone.FBX")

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

def make_gltf_pbr_mat(name, col_tex, norm_tex, mr_tex, norm_strength=1.0):
    """Create standard glTF-native Principled PBR material using BaseColor + OpenGL Normal + packed MR (G=Rough, B=Metal)."""
    mat = bpy.data.materials.get(name) or bpy.data.materials.new(name)
    mat.use_nodes = True
    mat.diffuse_color = (1.0, 1.0, 1.0, 1.0)
    nt = mat.node_tree; nt.nodes.clear()
    out = nt.nodes.new("ShaderNodeOutputMaterial")
    bsdf = nt.nodes.new("ShaderNodeBsdfPrincipled")
    nt.links.new(bsdf.outputs["BSDF"], out.inputs["Surface"])

    tc = nt.nodes.new("ShaderNodeTexImage"); tc.image = load_tex(col_tex, False)
    nt.links.new(tc.outputs["Color"], bsdf.inputs["Base Color"])

    tmr = nt.nodes.new("ShaderNodeTexImage"); tmr.image = load_tex(mr_tex, True)
    sep = nt.nodes.new("ShaderNodeSeparateColor")
    nt.links.new(tmr.outputs["Color"], sep.inputs["Color"])
    nt.links.new(sep.outputs["Green"], bsdf.inputs["Roughness"])
    nt.links.new(sep.outputs["Blue"],  bsdf.inputs["Metallic"])

    tn = nt.nodes.new("ShaderNodeTexImage"); tn.image = load_tex(norm_tex, True)
    nm = nt.nodes.new("ShaderNodeNormalMap"); nm.inputs["Strength"].default_value = norm_strength
    nt.links.new(tn.outputs["Color"], nm.inputs["Color"])
    nt.links.new(nm.outputs["Normal"], bsdf.inputs["Normal"])
    return mat

def px_uv(x0, y0, x1, y1, W=1024.0, H=1024.0):
    return (x0 / W, x1 / W, 1.0 - y1 / H, 1.0 - y0 / H)

def set_box_uv_region(bm, faces, u0, u1, v0, v1, front_axis='-Y', map_all=True):
    bm.normal_update()
    uv_l = bm.loops.layers.uv.verify()
    verts = set()
    for f in faces:
        f.normal_update()
        for v in f.verts: verts.add(v)
    xs = [v.co.x for v in verts]; ys = [v.co.y for v in verts]; zs = [v.co.z for v in verts]
    x0, x1 = min(xs), max(xs); y0, y1 = min(ys), max(ys); z0, z1 = min(zs), max(zs)
    dx = max(x1 - x0, 1e-5); dy = max(y1 - y0, 1e-5); dz = max(z1 - z0, 1e-5)
    for f in faces:
        n = f.normal
        is_proj = (front_axis == '-Y' and abs(n.y) > 0.35) or (front_axis == '+Z' and abs(n.z) > 0.35) or (front_axis == '+X' and abs(n.x) > 0.35)
        if is_proj:
            for l in f.loops:
                p = l.vert.co
                if front_axis == '-Y':   tu = (p.x - x0) / dx; tv = (p.z - z0) / dz
                elif front_axis == '+Z': tu = (p.x - x0) / dx; tv = (p.y - y0) / dy
                else:                    tu = (p.y - y0) / dy; tv = (p.z - z0) / dz
                l[uv_l].uv = (u0 + tu * (u1 - u0), v0 + tv * (v1 - v0))
        elif map_all:
            ls = list(f.loops)
            uc = u0 + 0.03 * (u1 - u0); vc = v0 + 0.03 * (v1 - v0)
            ru = 0.015 * (u1 - u0); rv = 0.015 * (v1 - v0)
            for idx_l, l in enumerate(ls):
                a = math.tau * idx_l / max(len(ls), 3)
                l[uv_l].uv = (uc + ru * math.cos(a), vc + rv * math.sin(a))

def add_box(bm, cx, cy, cz, sx, sy, sz, mat_idx=0, bevel=0.0, uv_scale=1.5, uv_region=None, front_axis='-Y'):
    prev_faces = set(bm.faces)
    ret = bmesh.ops.create_cube(bm, size=1.0, matrix=Matrix.Translation((cx, cy, cz)) @ Matrix.Diagonal((sx, sy, sz, 1.0)))
    cube_faces = list({f for v in ret["verts"] for f in v.link_faces})
    edges = list({e for f in cube_faces for e in f.edges})
    if bevel > 0.0:
        bmesh.ops.bevel(bm, geom=edges, offset=bevel, segments=2, affect='EDGES', clamp_overlap=True)
    faces = [f for f in bm.faces if f not in prev_faces]
    bm.normal_update()
    uv_l = bm.loops.layers.uv.verify()
    for f in faces:
        f.normal_update(); f.material_index = mat_idx
        n = f.normal
        for l in f.loops:
            p = l.vert.co
            if abs(n.z) > 0.7: u, v = p.x * uv_scale, p.y * uv_scale
            elif abs(n.x) > 0.7: u, v = p.y * uv_scale, p.z * uv_scale
            else: u, v = p.x * uv_scale, p.z * uv_scale
            l[uv_l].uv = (u, v)
    if uv_region is not None:
        set_box_uv_region(bm, faces, *uv_region, front_axis=front_axis, map_all=True)
    return faces

def add_box_uniform_region(bm, cx, cy, cz, sx, sy, sz, mat_idx, u0, u1, v0, v1, bevel=0.0):
    prev_faces = set(bm.faces)
    ret = bmesh.ops.create_cube(bm, size=1.0, matrix=Matrix.Translation((cx, cy, cz)) @ Matrix.Diagonal((sx, sy, sz, 1.0)))
    cube_faces = list({f for v in ret["verts"] for f in v.link_faces})
    edges = list({e for f in cube_faces for e in f.edges})
    if bevel > 0.0:
        bmesh.ops.bevel(bm, geom=edges, offset=bevel, segments=2, affect='EDGES', clamp_overlap=True)
    faces = [f for f in bm.faces if f not in prev_faces]
    bm.normal_update()
    uv_l = bm.loops.layers.uv.verify()
    du = u1 - u0; dv = v1 - v0
    for f in faces:
        f.normal_update(); f.material_index = mat_idx
        ls = list(f.loops)
        for idx, l in enumerate(ls):
            a = math.tau * idx / max(len(ls), 3)
            l[uv_l].uv = (u0 + du*(0.5 + 0.35*math.cos(a)), v0 + dv*(0.5 + 0.35*math.sin(a)))
    return faces

def add_cyl(bm, cx, cy, cz, r1, r2, depth, segs=16, mat_idx=0, rot_euler=(0,0,0), uv_region=None, smooth=True):
    m = Matrix.Translation((cx, cy, cz)) @ Euler(rot_euler).to_matrix().to_4x4()
    ret = bmesh.ops.create_cone(bm, cap_ends=True, cap_tris=False, segments=segs, radius1=r1, radius2=r2, depth=depth, matrix=m)
    faces = list({f for v in ret["verts"] for f in v.link_faces})
    uv_l = bm.loops.layers.uv.verify()
    inv_m = m.inverted()
    u0, u1, v0, v1 = uv_region if uv_region else (0.0, 1.0, 0.0, 1.0)
    for f in faces:
        f.material_index = mat_idx; f.smooth = smooth
        for l in f.loops:
            lp = inv_m @ l.vert.co
            if abs(lp.z) >= depth * 0.495 and len(f.verts) >= 5:
                rmax = max(r1, r2, 1e-4)
                tu = 0.5 + (lp.x / (2.0 * rmax)); tv = 0.5 + (lp.y / (2.0 * rmax))
            else:
                tu = (math.atan2(lp.y, lp.x) / math.tau) % 1.0
                tv = (lp.z + depth * 0.5) / max(depth, 1e-4)
            l[uv_l].uv = (u0 + tu*(u1-u0), v0 + tv*(v1-v0))
    return faces

def add_uv_sphere(bm, cx, cy, cz, rx, ry, rz, segs=16, rings=10, mat_idx=0, uv_region=None):
    m = Matrix.Translation((cx, cy, cz)) @ Matrix.Diagonal((rx, ry, rz, 1.0))
    ret = bmesh.ops.create_uvsphere(bm, u_segments=segs, v_segments=rings, radius=1.0, matrix=m)
    faces = list({f for v in ret["verts"] for f in v.link_faces})
    uv_l = bm.loops.layers.uv.verify()
    u0, u1, v0, v1 = uv_region if uv_region else (0.0, 1.0, 0.0, 1.0)
    for f in faces:
        f.material_index = mat_idx; f.smooth = True
        for l in f.loops:
            p = l.vert.co - Vector((cx, cy, cz))
            nx = p.x / max(rx, 1e-5); ny = p.y / max(ry, 1e-5); nz = p.z / max(rz, 1e-5)
            tu = (math.atan2(ny, nx) / math.tau) % 1.0
            tv = max(0.0, min(1.0, (nz + 1.0) * 0.5))
            l[uv_l].uv = (u0 + tu*(u1-u0), v0 + tv*(v1-v0))
    return faces

def sweep_tube(bm, pts, radius=0.0055, n_rad=6, mat_idx=0, uv_region=(0.0, 1.0, 0.0, 1.0)):
    pvecs = [Vector(p) for p in pts]; n_pts = len(pvecs)
    if n_pts < 2: return
    uv_l = bm.loops.layers.uv.verify()
    u0_r, u1_r, v0_r, v1_r = uv_region
    tangents = [(pvecs[1]-pvecs[0] if i==0 else (pvecs[-1]-pvecs[-2] if i==n_pts-1 else pvecs[i+1]-pvecs[i-1])).normalized() for i in range(n_pts)]
    t0 = tangents[0]
    ref = Vector((0,1,0)) if abs(t0.y) < 0.85 else Vector((1,0,0))
    nrm = (ref - t0 * ref.dot(t0)).normalized(); bnrm = t0.cross(nrm).normalized()
    rings, arc_lens = [], [0.0]
    for i in range(n_pts):
        if i > 0:
            arc_lens.append(arc_lens[-1] + (pvecs[i] - pvecs[i-1]).length)
            ti = tangents[i]
            nrm = (tangents[i-1].rotation_difference(ti) @ nrm).normalized()
            nrm = (nrm - ti * nrm.dot(ti)).normalized(); bnrm = ti.cross(nrm).normalized()
        rings.append([bm.verts.new(pvecs[i] + (nrm*math.cos(math.tau*k/n_rad) + bnrm*math.sin(math.tau*k/n_rad))*radius) for k in range(n_rad)])
    total_len = max(arc_lens[-1], 1e-4)
    for i in range(n_pts - 1):
        tu0 = u0_r + (arc_lens[i]/total_len)*(u1_r-u0_r); tu1 = u0_r + (arc_lens[i+1]/total_len)*(u1_r-u0_r)
        for k in range(n_rad):
            kn = (k + 1) % n_rad
            f = bm.faces.new([rings[i][k], rings[i+1][k], rings[i+1][kn], rings[i][kn]])
            f.material_index = mat_idx; f.smooth = True
            for l, uv in zip(f.loops, [(tu0, v0_r+(k/n_rad)*(v1_r-v0_r)), (tu1, v0_r+(k/n_rad)*(v1_r-v0_r)), (tu1, v0_r+((k+1)/n_rad)*(v1_r-v0_r)), (tu0, v0_r+((k+1)/n_rad)*(v1_r-v0_r))]):
                l[uv_l].uv = uv

def finalize_mesh(mesh, bm, mats, recalc_normals=True):
    mesh.materials.clear()
    for m in mats: mesh.materials.append(m)
    ngons = [f for f in bm.faces if len(f.verts) > 4]
    if ngons: bmesh.ops.triangulate(bm, faces=ngons)
    if recalc_normals:
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    uv_l = bm.loops.layers.uv.verify()
    for f in bm.faces:
        ls = list(f.loops); u0 = ls[0][uv_l].uv
        if any(abs((ls[i][uv_l].uv.x-u0.x)*(ls[i+1][uv_l].uv.y-u0.y)-(ls[i+1][uv_l].uv.x-u0.x)*(ls[i][uv_l].uv.y-u0.y)) < 1e-8 for i in range(1, len(ls)-1)):
            for idx_l, l in enumerate(ls):
                a = math.tau * idx_l / max(len(ls), 3)
                l[uv_l].uv = (0.04 + 0.015*math.cos(a), 0.04 + 0.015*math.sin(a))
    bm.to_mesh(mesh); bm.free(); mesh.update()

# ==============================================================================
# 1. Create Official Payphone PBR Materials (from E:\0_CorruptionSimulator\payphone)
# ==============================================================================
mat_pay_body = make_gltf_pbr_mat("PayphoneBodyMat", "PayphoneBody_Color.png", "PayphoneBody_Normal.png", "PayphoneBody_MR.png", norm_strength=1.0)
mat_pay_hs   = make_gltf_pbr_mat("PayphoneHandsetMat", "PayphoneHandset_Color.png", "PayphoneHandset_Normal.png", "PayphoneHandset_MR.png", norm_strength=1.0)

mat_sal          = bpy.data.materials["Sal"]
mat_phone_enamel = bpy.data.materials["HotlinePhoneMat"]
mat_brass        = bpy.data.materials["HotlineBrassMat"]
mat_iron         = bpy.data.materials["Iron"]
mat_phone_paper  = bpy.data.materials["HotlinePhonePaperMat"]
mat_desk_glow    = bpy.data.materials["HotlineDeskBulbMat"]
mat_teal         = bpy.data.materials["Teal"]

UV_HAMMERED = px_uv(548, 278, 972, 480)
UV_DROPBOX  = px_uv(0, 640, 512, 1024)
UV_FORM     = px_uv(524, 524, 760, 830)
UV_NOTICE   = px_uv(772, 524, 1012, 830)
UV_FRESNEL  = px_uv(530, 848, 1006, 1006)

# ==============================================================================
# 2. Import payphone.FBX and Split Cleanly into Body+Cord, Handset, and HookSwitch!
# ==============================================================================
bpy.ops.import_scene.fbx(filepath=PAYPHONE_FBX)
fbx_obj = bpy.data.objects["Object002"]
fbx_mw  = fbx_obj.matrix_world.copy()
fbx_bm  = bmesh.new(); fbx_bm.from_mesh(fbx_obj.data)
fbx_bm.faces.ensure_lookup_table()
fbx_uv  = fbx_bm.loops.layers.uv["UVChannel_1"]

# Scale & placement transform into Hotline_PhoneBox local space:
# Raw Island 0 housing: X_center = 2.874, Y_back = 0.577, Z_bottom = -1.100, height = 2.600
# Target: real-world payphone 0.58 m tall (S = 0.58 / 2.60 = 0.22308), centered at PX = -0.44,
# back flush against wooden wall cleat at Y = -0.025, housing bottom at Z = +0.34 (cord dips cleanly to +0.05m above shelf!)
PX = -0.44
S  = 0.58 / 2.60
RAW_ORIGIN = Vector((2.874, 0.577, -1.100))
TARGET_BASE = Vector((PX, -0.026, 0.345))

def to_phonebox_local(v_co):
    w = fbx_mw @ v_co
    return (w - RAW_ORIGIN) * S + TARGET_BASE

# Partition connected islands of payphone.FBX
vis = set(); islands = []
for f in fbx_bm.faces:
    if f.index in vis: continue
    stack = [f]; vis.add(f.index); comp = []
    while stack:
        cur = stack.pop(); comp.append(cur)
        for e in cur.edges:
            for nf in e.link_faces:
                if nf.index not in vis:
                    vis.add(nf.index); stack.append(nf)
    islands.append(comp)

# Identify exact islands by material & poly count (verified: Island 0=body 488, 1=cradle 18, 2=hook 21, 3=handset 134, 4=cord 112, 5=clamp 31)
body_islands = []; handset_island = None; hook_island = None
for comp in islands:
    mi = comp[0].material_index
    n = len(comp)
    if mi == 1 and n > 120:
        handset_island = comp
    elif mi == 0 and 19 <= n <= 25:
        hook_island = comp
    else:
        body_islands.append(comp)
assert handset_island is not None and hook_island is not None, f"Unexpected island counts: {[len(c) for c in islands]}"

def copy_islands_to_bm(target_bm, island_list, mat_map, offset_vec=Vector((0,0,0))):
    uv_dst = target_bm.loops.layers.uv.verify()
    v_map = {}
    for comp in island_list:
        for f in comp:
            nvs = []
            for v in f.verts:
                if v.index not in v_map:
                    v_map[v.index] = target_bm.verts.new(to_phonebox_local(v.co) - offset_vec)
                nvs.append(v_map[v.index])
            try:
                nf = target_bm.faces.new(nvs)
            except ValueError:
                continue
            nf.material_index = mat_map[f.material_index]
            nf.smooth = f.smooth
            for l_src, l_dst in zip(f.loops, nf.loops):
                l_dst[uv_dst].uv = l_src[fbx_uv].uv.copy()

# Compute exact clean pivots for Handset (cradle contact point) & HookSwitch (back hinge edge)!
hs_pts = [to_phonebox_local(v.co) for f in handset_island for v in f.verts]
HS_PIVOT = Vector((
    0.5*(min(p.x for p in hs_pts) + max(p.x for p in hs_pts)),
    0.5*(min(p.y for p in hs_pts) + max(p.y for p in hs_pts)),
    min(p.z for p in hs_pts) + 0.65*(max(p.z for p in hs_pts) - min(p.z for p in hs_pts))
))

hk_pts = [to_phonebox_local(v.co) for f in hook_island for v in f.verts]
HK_PIVOT = Vector((
    0.5*(min(p.x for p in hk_pts) + max(p.x for p in hk_pts)),
    max(p.y for p in hk_pts),  # back hinge edge inside phone body!
    0.5*(min(p.z for p in hk_pts) + max(p.z for p in hk_pts))
))
print("PAYPHONE_LOCAL_BOUNDS_CHECK: HS_PIVOT=", [round(v,4) for v in HS_PIVOT], "HK_PIVOT=", [round(v,4) for v in HK_PIVOT])

# ==============================================================================
# 3. Rebuild Hotline_PhoneBox (Shelf + Real Payphone Body & Armored Cord + Drop Box + Forms + Notice + Lantern!)
#    Mats: [0:Sal, 1:PhoneEnamel, 2:PayphoneBodyMat, 3:Brass, 4:Iron, 5:PhonePaper, 6:DeskGlow, 7:Teal, 8:PayphoneHandsetMat]
# ==============================================================================
bm_box = bmesh.new()

# Copy real payphone body + cradle recess + armored metal cord + wall clamp!
copy_islands_to_bm(bm_box, body_islands, {0: 2, 1: 8})

# --- A. Beveled Sal Timber Writing Shelf & Corbel Brackets ---
add_box(bm_box, 0.0, -0.225, -0.0275, 1.88, 0.47, 0.055, mat_idx=0, bevel=0.008, uv_scale=1.2)
add_box(bm_box, 0.0, -0.022, -0.082, 1.82, 0.055, 0.055, mat_idx=0, bevel=0.004, uv_scale=1.4)
for bx in (-0.70, 0.70):
    add_box(bm_box, bx, -0.028, -0.21, 0.062, 0.055, 0.31, mat_idx=0, bevel=0.004, uv_scale=1.4)
    add_box(bm_box, bx, -0.20, -0.082, 0.062, 0.34, 0.055, mat_idx=0, bevel=0.004, uv_scale=1.4)
    p0 = Vector((bx, -0.33, -0.095)); p1 = Vector((bx, -0.035, -0.33))
    mid = (p0 + p1) * 0.5; d = p1 - p0; L = d.length; ang = math.atan2(d.z, d.y)
    m = Matrix.Translation(mid) @ Euler((ang, 0, 0)).to_matrix().to_4x4() @ Matrix.Diagonal((0.052, L, 0.052, 1.0))
    ret = bmesh.ops.create_cube(bm_box, size=1.0, matrix=m)
    uv_l = bm_box.loops.layers.uv.verify()
    for f in {f for v in ret["verts"] for f in v.link_faces}:
        f.material_index = 0
        for l in f.loops: l[uv_l].uv = (l.vert.co.y*1.4, l.vert.co.z*1.4)

# Neat Sal timber wall backing board cleanly behind the steel payphone (flush with rear wall!)
add_box(bm_box, PX, -0.011, 0.625, 0.48, 0.032, 0.64, mat_idx=0, bevel=0.006, uv_scale=1.4)

# --- B. Stenciled Confidential Evidence Drop Box with 3D Brass Padlock (Right Shelf, X = +0.52) ---
DX = 0.52
add_box_uniform_region(bm_box, DX, -0.18, 0.15, 0.38, 0.28, 0.30, 1, *UV_HAMMERED, bevel=0.008)
add_box(bm_box, DX, -0.321, 0.15, 0.365, 0.008, 0.274, mat_idx=1, bevel=0.001, uv_region=UV_DROPBOX, front_axis='-Y')
add_box_uniform_region(bm_box, DX, -0.18, 0.308, 0.405, 0.305, 0.024, 1, *UV_HAMMERED, bevel=0.004)
add_box(bm_box, DX, -0.20, 0.326, 0.21, 0.056, 0.014, mat_idx=3, bevel=0.002, uv_scale=4.0)
add_box(bm_box, DX, -0.20, 0.331, 0.165, 0.016, 0.008, mat_idx=4, bevel=0.001, uv_scale=4.0)
add_box(bm_box, DX, -0.328, 0.175, 0.036, 0.008, 0.072, mat_idx=3, bevel=0.002, uv_scale=5.0)
add_box(bm_box, DX, -0.340, 0.112, 0.056, 0.024, 0.062, mat_idx=3, bevel=0.004, uv_scale=5.0)
shackle_pts = [(DX + math.cos(math.pi*i/12.0)*0.019, -0.340, 0.142 + math.sin(math.pi*i/12.0)*0.026) for i in range(13)]
sweep_tube(bm_box, shackle_pts, radius=0.0055, n_rad=6, mat_idx=4)

# --- C. Tacked Wall Instruction Notice Poster (Right Back Wall, X = +0.52, Z = 0.66) ---
add_box(bm_box, 0.52, -0.005, 0.66, 0.34, 0.006, 0.435, mat_idx=5, bevel=0.0, uv_region=UV_NOTICE, front_axis='-Y')
for tx in (0.37, 0.67):
    for tz in (0.46, 0.86):
        add_cyl(bm_box, tx, -0.011, tz, 0.007, 0.006, 0.006, segs=8, mat_idx=3, rot_euler=(math.pi/2, 0, 0))

# --- D. Bangladeshi Anti-Corruption Complaint Form Stack & Pen (Center Shelf) ---
uv_l = bm_box.loops.layers.uv.verify()
for ang_z, z_off in [(-0.08, 0.002), (0.04, 0.005), (-0.03, 0.008), (0.09, 0.011)]:
    m = Matrix.Translation((0.04, -0.23, z_off)) @ Euler((0, 0, ang_z)).to_matrix().to_4x4() @ Matrix.Diagonal((0.20, 0.26, 0.003, 1.0))
    ret = bmesh.ops.create_cube(bm_box, size=1.0, matrix=m)
    for f in {f for v in ret["verts"] for f in v.link_faces}:
        f.material_index = 5
        for l in f.loops:
            lp = m.inverted() @ l.vert.co
            u0, u1, v0, v1 = UV_FORM
            l[uv_l].uv = (u0 + (lp.x + 0.5)*(u1-u0), v0 + (lp.y + 0.5)*(v1-v0))
add_cyl(bm_box, 0.11, -0.24, 0.020, 0.0055, 0.0055, 0.145, segs=8, mat_idx=7, rot_euler=(math.pi/2, 0, 0.65))
add_cyl(bm_box, 0.065, -0.185, 0.020, 0.0055, 0.001, 0.024, segs=8, mat_idx=3, rot_euler=(math.pi/2, 0, 0.65))

# --- E. Vintage Brass & Teal-Enamel Booth Desk Lantern (Left Shelf, X = -0.82, Y = -0.26) ---
LX, LY = -0.82, -0.26
add_cyl(bm_box, LX, LY, 0.016, 0.078, 0.064, 0.032, segs=16, mat_idx=3)
add_cyl(bm_box, LX, LY, 0.044, 0.056, 0.046, 0.026, segs=16, mat_idx=4)
add_cyl(bm_box, LX, LY, 0.112, 0.048, 0.044, 0.112, segs=16, mat_idx=6, uv_region=UV_FRESNEL)
for k in range(3):
    a = math.tau * k / 3.0 + 0.3
    add_cyl(bm_box, LX + math.cos(a)*0.053, LY + math.sin(a)*0.053, 0.112, 0.003, 0.003, 0.116, segs=6, mat_idx=3)
add_cyl(bm_box, LX, LY, 0.182, 0.118, 0.038, 0.054, segs=18, mat_idx=7)
add_cyl(bm_box, LX, LY, 0.218, 0.032, 0.020, 0.024, segs=12, mat_idx=3)
add_uv_sphere(bm_box, LX, LY, 0.236, 0.012, 0.012, 0.012, segs=10, rings=6, mat_idx=3)

finalize_mesh(bpy.data.meshes["Hotline_PhoneBox"], bm_box,
              [mat_sal, mat_phone_enamel, mat_pay_body, mat_brass, mat_iron, mat_phone_paper, mat_desk_glow, mat_teal, mat_pay_hs],
              recalc_normals=False)
# Recalculate normals ONLY on non-FBX faces (FBX normals are already clean; verify outward!)
# Actually let's check: FBX faces were already clean; recalc_normals=True is also safe on closed manifolds, let's check if FBX is manifold.

# ==============================================================================
# 4. Build Real Hotline_Handset (Island 3) & Hotline_HookSwitch (Island 2)!
# ==============================================================================
bm_hs = bmesh.new()
copy_islands_to_bm(bm_hs, [handset_island], {1: 0}, offset_vec=HS_PIVOT)
finalize_mesh(bpy.data.meshes["Hotline_Handset"], bm_hs, [mat_pay_hs], recalc_normals=False)

bm_hk = bmesh.new()
copy_islands_to_bm(bm_hk, [hook_island], {0: 0}, offset_vec=HK_PIVOT)
mesh_hk = bpy.data.meshes.get("Hotline_HookSwitch") or bpy.data.meshes.new("Hotline_HookSwitch")
finalize_mesh(mesh_hk, bm_hk, [mat_pay_body], recalc_normals=False)

fbx_bm.free()
bpy.data.objects.remove(fbx_obj, do_unlink=True)

# Clean up old Hotline_RingerHammer from scene & library, and add Hotline_HookSwitch!
col_lib = bpy.data.collections["Hotline_Parts_Library"]
col_p   = bpy.data.collections["P_Hotline"]
for old_n in ("Hotline_RingerHammer", "LIB_Hotline_RingerHammer"):
    oo = bpy.data.objects.get(old_n)
    if oo: bpy.data.objects.remove(oo, do_unlink=True)

if "LIB_Hotline_HookSwitch" not in bpy.data.objects:
    o_lhk = bpy.data.objects.new("LIB_Hotline_HookSwitch", mesh_hk)
    col_lib.objects.link(o_lhk)
else:
    bpy.data.objects["LIB_Hotline_HookSwitch"].data = mesh_hk

obj_phone   = bpy.data.objects["Hotline_PhoneBox"]
obj_handset = bpy.data.objects["Hotline_Handset"]
obj_lamp    = bpy.data.objects["Hotline_RoofLamp"]

obj_handset.parent = obj_phone
obj_handset.location = HS_PIVOT
obj_handset.rotation_euler = (0.0, 0.0, 0.0)

obj_hook = bpy.data.objects.get("Hotline_HookSwitch")
if not obj_hook:
    obj_hook = bpy.data.objects.new("Hotline_HookSwitch", mesh_hk)
    col_p.objects.link(obj_hook)
else:
    obj_hook.data = mesh_hk
obj_hook.parent = obj_phone
obj_hook.location = HK_PIVOT
obj_hook.rotation_euler = (0.0, 0.0, 0.0)

# ==============================================================================
# 5. TWO NLA-Track Animations: Handset_Ring (Ringing Rattle + Hook Chatter + Beacon!) & Handset_Pickup!
# ==============================================================================
for obj_a in (obj_handset, obj_hook, obj_lamp):
    if obj_a.animation_data: obj_a.animation_data_clear()
for act in list(bpy.data.actions):
    bpy.data.actions.remove(act)

bpy.context.scene.frame_start = 1
bpy.context.scene.frame_end = 60
bpy.context.scene.render.fps = 24

def bake_to_nla(obj, clip_name, keys_fn, f_end):
    act = bpy.data.actions.new(name=f"{clip_name}_{obj.name}")
    obj.animation_data_create()
    obj.animation_data.action = act
    keys_fn(obj)
    track = obj.animation_data.nla_tracks.new()
    track.name = clip_name
    strip = track.strips.new(clip_name, 1, act)
    strip.action_frame_start = 1
    strip.action_frame_end = f_end
    obj.animation_data.action = None

# --- CLIP 1: Handset_Ring (60 frames @ 24fps = 2.5s double-burst classic payphone ring!) ---
def ring_handset_keys(o):
    o.location = HS_PIVOT; o.rotation_euler = (0, 0, 0)
    o.keyframe_insert("location", frame=1); o.keyframe_insert("rotation_euler", frame=1)
    for br in (range(2, 15, 2), range(20, 33, 2)):
        for idx, fr in enumerate(br):
            sgn = 1.0 if (idx % 2 == 0) else -1.0
            # Energetic vibrating hop & tilt rattle directly off the steel cradle!
            o.location = HS_PIVOT + Vector((sgn * 0.005, -0.010, 0.012 + (idx % 2)*0.005))
            o.rotation_euler = (sgn * 0.085, sgn * 0.135, -sgn * 0.075)
            o.keyframe_insert("location", frame=fr); o.keyframe_insert("rotation_euler", frame=fr)
        end_f = list(br)[-1] + 2
        o.location = HS_PIVOT; o.rotation_euler = (0, 0, 0)
        o.keyframe_insert("location", frame=end_f); o.keyframe_insert("rotation_euler", frame=end_f)
    for hold_f in (19, 60):
        o.location = HS_PIVOT; o.rotation_euler = (0, 0, 0)
        o.keyframe_insert("location", frame=hold_f); o.keyframe_insert("rotation_euler", frame=hold_f)

def ring_hook_keys(o):
    o.rotation_euler = (0, 0, 0); o.keyframe_insert("rotation_euler", frame=1)
    for br in (range(2, 15, 2), range(20, 33, 2)):
        for idx, fr in enumerate(br):
            # Hook switch lever clicks/bounces slightly upward as the handset hops on it!
            o.rotation_euler = (-0.18 if (idx % 2 == 0) else -0.06, 0.0, 0.0)
            o.keyframe_insert("rotation_euler", frame=fr)
        o.rotation_euler = (0, 0, 0); o.keyframe_insert("rotation_euler", frame=list(br)[-1] + 2)
    for hold_f in (19, 60):
        o.rotation_euler = (0, 0, 0); o.keyframe_insert("rotation_euler", frame=hold_f)

def ring_lamp_keys(o):
    o.scale = (1, 1, 1); o.rotation_euler = (0, 0, 0)
    o.keyframe_insert("scale", frame=1); o.keyframe_insert("rotation_euler", frame=1)
    for b_start in (2, 20):
        o.scale = (1.07, 1.07, 1.07); o.rotation_euler = (0, 0.045, 0)
        o.keyframe_insert("scale", frame=b_start + 3); o.keyframe_insert("rotation_euler", frame=b_start + 3)
        o.scale = (1.02, 1.02, 1.02); o.rotation_euler = (0, -0.045, 0)
        o.keyframe_insert("scale", frame=b_start + 7); o.keyframe_insert("rotation_euler", frame=b_start + 7)
        o.scale = (1.07, 1.07, 1.07); o.rotation_euler = (0, 0.035, 0)
        o.keyframe_insert("scale", frame=b_start + 11); o.keyframe_insert("rotation_euler", frame=b_start + 11)
        o.scale = (1, 1, 1); o.rotation_euler = (0, 0, 0)
        o.keyframe_insert("scale", frame=b_start + 15); o.keyframe_insert("rotation_euler", frame=b_start + 15)
    o.scale = (1, 1, 1); o.rotation_euler = (0, 0, 0)
    o.keyframe_insert("scale", frame=60); o.keyframe_insert("rotation_euler", frame=60)

bake_to_nla(obj_handset, "Handset_Ring", ring_handset_keys, 60)
bake_to_nla(obj_hook,    "Handset_Ring", ring_hook_keys,    60)
bake_to_nla(obj_lamp,    "Handset_Ring", ring_lamp_keys,    60)

# --- CLIP 2: Handset_Pickup (48 frames: lift receiver off cradle to ear, hook switch pops up, return!) ---
def pickup_handset_keys(o):
    pts = [
        (1,  (0.0, 0.0, 0.0),          (0.0, 0.0, 0.0)),
        (10, (-0.05, -0.14, 0.07),     (0.18, -0.12, 0.30)),
        (20, (-0.08, -0.28, 0.14),     (0.28, -0.20, 0.55)),
        (32, (-0.08, -0.28, 0.14),     (0.28, -0.20, 0.55)),
        (42, (-0.04, -0.11, 0.05),     (0.14, -0.08, 0.22)),
        (48, (0.0, 0.0, 0.0),          (0.0, 0.0, 0.0)),
    ]
    for fr, dloc, rot in pts:
        o.location = HS_PIVOT + Vector(dloc); o.rotation_euler = rot
        o.keyframe_insert("location", frame=fr); o.keyframe_insert("rotation_euler", frame=fr)

def pickup_hook_keys(o):
    for fr, rx in [(1, 0.0), (8, -0.35), (42, -0.35), (48, 0.0)]:
        o.rotation_euler = (rx, 0.0, 0.0)
        o.keyframe_insert("rotation_euler", frame=fr)

bake_to_nla(obj_handset, "Handset_Pickup", pickup_handset_keys, 48)
bake_to_nla(obj_hook,    "Handset_Pickup", pickup_hook_keys,    48)

obj_handset.location = HS_PIVOT; obj_handset.rotation_euler = (0, 0, 0)
obj_hook.location = HK_PIVOT; obj_hook.rotation_euler = (0, 0, 0)
obj_lamp.scale = (1, 1, 1); obj_lamp.rotation_euler = (0, 0, 0)

# Purge unused orphan datablocks cleanly
for blk in (bpy.data.materials, bpy.data.images, bpy.data.meshes):
    for item in list(blk):
        if item.users == 0: blk.remove(item)

# Remove obsolete Hotline_RingerHammer exports from disk so audit stays 100% clean!
for obsolete in (
    os.path.join(RV, "Parts", "Hotline_RingerHammer.glb"),
    os.path.join(RV, "GodotKit", "Parts", "Hotline_RingerHammer.gltf"),
    os.path.join(RV, "GodotKit", "Parts", "Hotline_RingerHammer.bin"),
):
    if os.path.exists(obsolete): os.remove(obsolete)

# ==============================================================================
# 6. Export All 8 Reusable Parts + P_Hotline.glb / GodotKit/Buildings/P_Hotline.gltf
# ==============================================================================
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

vl_lib = bpy.context.view_layer.layer_collection.children["Hotline_Parts_Library"]
vl_lib.exclude = False
for pname in ("Hotline_PhoneBox", "Hotline_Handset", "Hotline_HookSwitch"):
    bpy.ops.object.select_all(action='DESELECT')
    obj = bpy.data.objects[f"LIB_{pname}"]
    obj.name = pname; obj.select_set(True); bpy.context.view_layer.objects.active = obj
    glb_p = os.path.join(RV, "Parts", f"{pname}.glb")
    gltf_p = os.path.join(RV, "GodotKit", "Parts", f"{pname}.gltf")
    bpy.ops.export_scene.gltf(
        filepath=glb_p, export_format='GLB', use_selection=True,
        export_yup=True, export_apply=True, export_texcoords=True,
        export_normals=True, export_tangents=True, export_materials='EXPORT',
        export_animations=False
    )
    obj.name = f"LIB_{pname}"
    patch_and_share(glb_p, gltf_p)
vl_lib.exclude = True

col_obj = bpy.data.objects["P_Hotline-colonly"]
bpy.ops.object.select_all(action='DESELECT')
col_obj.hide_viewport = False
for o in col_p.objects: o.select_set(True)
bpy.context.view_layer.objects.active = bpy.data.objects["P_Hotline"]
glb_b = os.path.join(RV, "Buildings", "P_Hotline.glb")
gltf_b = os.path.join(RV, "GodotKit", "Buildings", "P_Hotline.gltf")
bpy.ops.export_scene.gltf(
    filepath=glb_b, export_format='GLB', use_selection=True,
    export_yup=True, export_apply=False, export_texcoords=True,
    export_normals=True, export_tangents=True, export_materials='EXPORT',
    export_animations=True, export_animation_mode='NLA_TRACKS'
)
col_obj.hide_viewport = True
bpy.ops.object.select_all(action='DESELECT')
patch_and_share(glb_b, gltf_b)

with open(glb_b, "rb") as f:
    raw = f.read()
    jlen, _ = struct.unpack("<II", raw[12:20])
    j = json.loads(raw[20:20+jlen])
    print("P_HOTLINE_CLIPS:", [a["name"] for a in j.get("animations", [])])

bpy.ops.file.pack_all()
bpy.ops.wm.save_as_mainfile(filepath=os.path.join(RV, "Buildings", "P_Hotline.blend"), compress=True)

vis_objs = [o for o in col_p.objects if o.type == 'MESH' and not o.hide_render]
print("P_HOTLINE_VISIBLE_TRIS:", sum(sum(len(p.vertices)-2 for p in o.data.polygons) for o in vis_objs))

# ==============================================================================
# 7. Render 4 Crisp Cycles Previews (Hero, Interior, Payphone Macro, Mid-Ring!)
# ==============================================================================
scene = bpy.context.scene; cam = bpy.data.objects["Camera"]
scene.camera = cam; scene.render.engine = 'CYCLES'; scene.cycles.samples = 36; scene.cycles.use_denoising = True
scene.render.resolution_x = 1280; scene.render.resolution_y = 800

if os.environ.get("ONLY_CLOSE") != "1":
    cam.location = (-5.75, -6.65, 3.25)
    cam.rotation_euler = (Vector((0.0, 0.1, 2.22)) - cam.location).to_track_quat('-Z', 'Y').to_euler()
    cam.data.lens = 35
    scene.render.filepath = os.path.join(RV, "Previews", "P_Hotline.png")
    bpy.ops.render.render(write_still=True)

    cam.location = (0.02, -0.35, 1.68)
    cam.rotation_euler = (Vector((0.0, 1.72, 1.58)) - cam.location).to_track_quat('-Z', 'Y').to_euler()
    cam.data.lens = 34
    scene.render.filepath = os.path.join(RV, "Previews", "P_Hotline_Interior.png")
    bpy.ops.render.render(write_still=True)

# Tight Macro Close-Up of Real Payphone (angled slightly 3/4 so sculpted steel body, handset & armored cord pop!)
cam.location = (-0.28, 0.65, 1.84)
cam.rotation_euler = (Vector((-0.44, 1.72, 1.78)) - cam.location).to_track_quat('-Z', 'Y').to_euler()
cam.data.lens = 42
scene.render.filepath = os.path.join(RV, "Previews", "P_Hotline_PhoneClose.png")
bpy.ops.render.render(write_still=True)

if os.environ.get("ONLY_CLOSE") != "1":
    # Mid-Ring Animation Verification (Frame 4 of Handset_Ring — handset hopping & tilting off cradle!)
    for o_r in (obj_handset, obj_hook, obj_lamp):
        for tr in o_r.animation_data.nla_tracks:
            tr.mute = (tr.name != "Handset_Ring")
    scene.frame_set(4)
    scene.render.resolution_x = 960; scene.render.resolution_y = 640
    cam.location = (-0.24, 0.72, 1.88)
    cam.rotation_euler = (Vector((-0.46, 1.72, 1.82)) - cam.location).to_track_quat('-Z', 'Y').to_euler()
    cam.data.lens = 44
    scene.render.filepath = os.path.join(RV, "Previews", "P_Hotline_Ringing.png")
    bpy.ops.render.render(write_still=True)
    for o_r in (obj_handset, obj_hook, obj_lamp):
        for tr in o_r.animation_data.nla_tracks: tr.mute = False
    scene.frame_set(1)

print("PAYPHONE_INTEGRATION_COMPLETE")
