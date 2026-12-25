import bpy, bmesh, math, os, json, struct
from mathutils import Vector, Matrix, Euler

RV = r"E:\0_CorruptionSimulator\RiverVillage"
TEX_DIR = os.path.join(RV, "Textures")
GODOT_TEX = os.path.join(RV, "GodotKit", "Textures")

# ==============================================================================
# Helper: Load Texture, Create PBR Material, Mesh Builders, Coiled Cord Sweeper
# ==============================================================================
def load_tex(fname, is_normal=False):
    path = os.path.join(TEX_DIR, fname)
    for img in bpy.data.images:
        if os.path.basename(img.filepath).lower() == fname.lower() or img.name.lower() == fname.lower():
            img.filepath = path
            img.reload()
            img.name = fname
            img.colorspace_settings.name = 'Non-Color' if is_normal else 'sRGB'
            return img
    img = bpy.data.images.load(path, check_existing=True)
    img.name = fname
    img.colorspace_settings.name = 'Non-Color' if is_normal else 'sRGB'
    return img

def make_pbr_mat(name, col_tex, norm_tex=None, roughness=0.45, metallic=0.0,
                 norm_strength=1.0, tint=None, emission_color=None, emission_strength=0.0):
    mat = bpy.data.materials.get(name) or bpy.data.materials.new(name)
    mat.use_nodes = True
    nt = mat.node_tree; nt.nodes.clear()
    out = nt.nodes.new("ShaderNodeOutputMaterial")
    bsdf = nt.nodes.new("ShaderNodeBsdfPrincipled")
    bsdf.inputs["Roughness"].default_value = roughness
    bsdf.inputs["Metallic"].default_value = metallic
    if emission_strength > 0.0 and emission_color is not None:
        bsdf.inputs["Emission Color"].default_value = (*emission_color, 1.0)
        bsdf.inputs["Emission Strength"].default_value = emission_strength
    nt.links.new(bsdf.outputs["BSDF"], out.inputs["Surface"])

    tc = nt.nodes.new("ShaderNodeTexImage"); tc.image = load_tex(col_tex, False)
    if tint is not None:
        mat.diffuse_color = (*tint, 1.0)
        mix = nt.nodes.new("ShaderNodeMix")
        mix.data_type = 'RGBA'; mix.blend_type = 'MULTIPLY'
        mix.inputs["Factor"].default_value = 1.0
        mix.inputs["B"].default_value = (*tint, 1.0)
        nt.links.new(tc.outputs["Color"], mix.inputs["A"])
        nt.links.new(mix.outputs["Result"], bsdf.inputs["Base Color"])
    else:
        mat.diffuse_color = (1.0, 1.0, 1.0, 1.0)
        nt.links.new(tc.outputs["Color"], bsdf.inputs["Base Color"])

    if norm_tex:
        tn = nt.nodes.new("ShaderNodeTexImage"); tn.image = load_tex(norm_tex, True)
        nm = nt.nodes.new("ShaderNodeNormalMap"); nm.inputs["Strength"].default_value = norm_strength
        nt.links.new(tn.outputs["Color"], nm.inputs["Color"])
        nt.links.new(nm.outputs["Normal"], bsdf.inputs["Normal"])
    return mat

def set_box_uv_region(bm, faces, u0, u1, v0, v1, front_axis='-Y', map_all=False):
    bm.normal_update()
    uv_l = bm.loops.layers.uv.verify()
    # Compute bounding box of faces for projection
    verts = set()
    for f in faces:
        f.normal_update()
        for v in f.verts: verts.add(v)
    xs = [v.co.x for v in verts]; ys = [v.co.y for v in verts]; zs = [v.co.z for v in verts]
    x0, x1 = min(xs), max(xs); y0, y1 = min(ys), max(ys); z0, z1 = min(zs), max(zs)
    dx = max(x1 - x0, 1e-5); dy = max(y1 - y0, 1e-5); dz = max(z1 - z0, 1e-5)
    for f in faces:
        n = f.normal
        # Check whether face is front/back/angled (has area in projection plane) or perpendicular side wall!
        is_proj = (front_axis == '-Y' and abs(n.y) > 0.35) or (front_axis == '+Z' and abs(n.z) > 0.35) or (front_axis == '+X' and abs(n.x) > 0.35)
        if is_proj:
            for l in f.loops:
                p = l.vert.co
                if front_axis == '-Y':
                    tu = (p.x - x0) / dx; tv = (p.z - z0) / dz
                elif front_axis == '+Z':
                    tu = (p.x - x0) / dx; tv = (p.y - y0) / dy
                else:
                    tu = (p.y - y0) / dy; tv = (p.z - z0) / dz
                l[uv_l].uv = (u0 + tu * (u1 - u0), v0 + tv * (v1 - v0))
        elif map_all:
            # Non-degenerate tiny border patch inside [u0,u1]x[v0,v1] so side bevel walls never have 0-area UVs!
            ls = list(f.loops)
            uc = u0 + 0.03 * (u1 - u0); vc = v0 + 0.03 * (v1 - v0)
            ru = 0.015 * (u1 - u0); rv = 0.015 * (v1 - v0)
            for idx_l, l in enumerate(ls):
                a = math.tau * idx_l / max(len(ls), 3)
                l[uv_l].uv = (uc + ru * math.cos(a), vc + rv * math.sin(a))

def add_box(bm, cx, cy, cz, sx, sy, sz, mat_idx=0, bevel=0.0, uv_scale=1.5, uv_region=None, front_axis='-Y'):
    prev_faces = set(bm.faces)
    ret = bmesh.ops.create_cube(bm, size=1.0, matrix=Matrix.Translation((cx, cy, cz)) @ Matrix.Diagonal((sx, sy, sz, 1.0)))
    verts = ret["verts"]
    cube_faces = list({f for v in verts for f in v.link_faces})
    edges = list({e for f in cube_faces for e in f.edges})
    if bevel > 0.0:
        bmesh.ops.bevel(bm, geom=edges, offset=bevel, segments=2, affect='EDGES', clamp_overlap=True)
    faces = [f for f in bm.faces if f not in prev_faces]
    bm.normal_update()
    uv_l = bm.loops.layers.uv.verify()
    for f in faces:
        f.normal_update()
        f.material_index = mat_idx
        n = f.normal
        for l in f.loops:
            p = l.vert.co
            if abs(n.z) > 0.7: u, v = p.x * uv_scale, p.y * uv_scale
            elif abs(n.x) > 0.7: u, v = p.y * uv_scale, p.z * uv_scale
            else: u, v = p.x * uv_scale, p.z * uv_scale
            l[uv_l].uv = (u, v)
    if uv_region is not None:
        u0, u1, v0, v1 = uv_region
        set_box_uv_region(bm, faces, u0, u1, v0, v1, front_axis=front_axis, map_all=True)
    return faces

def add_box_uniform_region(bm, cx, cy, cz, sx, sy, sz, mat_idx, u0, u1, v0, v1, bevel=0.0, rot_euler=None):
    prev_faces = set(bm.faces)
    m = Matrix.Translation((cx, cy, cz))
    if rot_euler: m = m @ Euler(rot_euler).to_matrix().to_4x4()
    m = m @ Matrix.Diagonal((sx, sy, sz, 1.0))
    ret = bmesh.ops.create_cube(bm, size=1.0, matrix=m)
    verts = ret["verts"]
    cube_faces = list({f for v in verts for f in v.link_faces})
    edges = list({e for f in cube_faces for e in f.edges})
    if bevel > 0.0:
        bmesh.ops.bevel(bm, geom=edges, offset=bevel, segments=2, affect='EDGES', clamp_overlap=True)
    faces = [f for f in bm.faces if f not in prev_faces]
    bm.normal_update()
    uv_l = bm.loops.layers.uv.verify()
    du = u1 - u0; dv = v1 - v0
    for f in faces:
        f.normal_update()
        f.material_index = mat_idx
        ls = list(f.loops)
        # Map every face safely inside the solid sub-region [u0,u1]x[v0,v1]
        for idx, l in enumerate(ls):
            a = math.tau * idx / max(len(ls), 3)
            l[uv_l].uv = (u0 + du*(0.5 + 0.35*math.cos(a)), v0 + dv*(0.5 + 0.35*math.sin(a)))
    return faces

def add_cyl(bm, cx, cy, cz, r1, r2, depth, segs=16, mat_idx=0, rot_euler=(0,0,0), uv_region=None, smooth=True):
    m = Matrix.Translation((cx, cy, cz)) @ Euler(rot_euler).to_matrix().to_4x4()
    ret = bmesh.ops.create_cone(bm, cap_ends=True, cap_tris=False, segments=segs, radius1=r1, radius2=r2, depth=depth, matrix=m)
    verts = ret["verts"]
    faces = list({f for v in verts for f in v.link_faces})
    uv_l = bm.loops.layers.uv.verify()
    inv_m = m.inverted()
    u0, u1, v0, v1 = uv_region if uv_region else (0.0, 1.0, 0.0, 1.0)
    for f in faces:
        f.material_index = mat_idx
        f.smooth = smooth
        for l in f.loops:
            lp = inv_m @ l.vert.co
            ang = (math.atan2(lp.y, lp.x) / math.tau) % 1.0
            if abs(lp.z) >= depth * 0.495 and len(f.verts) >= 5:
                rmax = max(r1, r2, 1e-4)
                tu = 0.5 + (lp.x / (2.0 * rmax))
                tv = 0.5 + (lp.y / (2.0 * rmax))
            else:
                tu = ang
                tv = (lp.z + depth * 0.5) / max(depth, 1e-4)
            l[uv_l].uv = (u0 + tu*(u1-u0), v0 + tv*(v1-v0))
    return faces

def add_uv_sphere(bm, cx, cy, cz, rx, ry, rz, segs=18, rings=12, mat_idx=0, uv_region=None, hemi_top=False):
    m = Matrix.Translation((cx, cy, cz)) @ Matrix.Diagonal((rx, ry, rz, 1.0))
    ret = bmesh.ops.create_uvsphere(bm, u_segments=segs, v_segments=rings, radius=1.0, matrix=m)
    verts = ret["verts"]
    if hemi_top:
        del_v = [v for v in verts if v.co.z < cz - 1e-4]
        if del_v: bmesh.ops.delete(bm, geom=del_v, context='VERTS')
        verts = [v for v in verts if v.is_valid]
    faces = list({f for v in verts for f in v.link_faces})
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

def sweep_tube(bm, pts, radius=0.006, n_rad=7, mat_idx=0, closed=False, uv_region=(0.56, 0.94, 0.56, 0.72), rx_scale=1.0, ry_scale=1.0):
    pvecs = [Vector(p) for p in pts]; n_pts = len(pvecs)
    if n_pts < 2: return
    uv_l = bm.loops.layers.uv.verify()
    u0_r, u1_r, v0_r, v1_r = uv_region
    tangents = []
    for i in range(n_pts):
        if closed: t = pvecs[(i+1)%n_pts] - pvecs[(i-1)%n_pts]
        elif i == 0: t = pvecs[1] - pvecs[0]
        elif i == n_pts - 1: t = pvecs[-1] - pvecs[-2]
        else: t = pvecs[i+1] - pvecs[i-1]
        tangents.append(t.normalized() if t.length > 1e-6 else Vector((0,0,1)))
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
        ring = []
        r_i = radius(i / max(n_pts - 1, 1)) if callable(radius) else radius
        for k in range(n_rad):
            ang = math.tau * k / n_rad
            ring.append(bm.verts.new(pvecs[i] + nrm*(math.cos(ang)*r_i*rx_scale) + bnrm*(math.sin(ang)*r_i*ry_scale)))
        rings.append(ring)
    seg_count = n_pts if closed else (n_pts - 1)
    total_len = max(arc_lens[-1], 1e-4)
    for i in range(seg_count):
        inext = (i + 1) % n_pts
        tu0 = u0_r + (arc_lens[i] / total_len) * (u1_r - u0_r)
        tu1 = u0_r + (arc_lens[inext] / total_len) * (u1_r - u0_r)
        for k in range(n_rad):
            kn = (k + 1) % n_rad
            f = bm.faces.new([rings[i][k], rings[inext][k], rings[inext][kn], rings[i][kn]])
            f.material_index = mat_idx; f.smooth = True
            tv0 = v0_r + (k / n_rad) * (v1_r - v0_r)
            tv1 = v0_r + ((k + 1) / n_rad) * (v1_r - v0_r)
            for l, uv in zip(f.loops, [(tu0, tv0), (tu1, tv0), (tu1, tv1), (tu0, tv1)]):
                l[uv_l].uv = uv
    if not closed:
        c0 = bm.verts.new(pvecs[0]); c1 = bm.verts.new(pvecs[-1])
        uc = 0.5*(u0_r+u1_r); vc = 0.5*(v0_r+v1_r); du = 0.15*(u1_r-u0_r); dv = 0.15*(v1_r-v0_r)
        for k in range(n_rad):
            kn = (k + 1) % n_rad
            f0 = bm.faces.new([c0, rings[0][kn], rings[0][k]]); f0.material_index = mat_idx
            f1 = bm.faces.new([c1, rings[-1][k], rings[-1][kn]]); f1.material_index = mat_idx
            for fc in (f0, f1):
                for idx_l, l in enumerate(fc.loops):
                    a = math.tau * idx_l / 3.0
                    l[uv_l].uv = (uc + du*math.cos(a), vc + dv*math.sin(a))

def finalize_mesh(mesh, bm, mats):
    mesh.materials.clear()
    for m in mats: mesh.materials.append(m)
    ngons = [f for f in bm.faces if len(f.verts) > 4]
    if ngons: bmesh.ops.triangulate(bm, faces=ngons)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    uv_l = bm.loops.layers.uv.verify()
    for f in bm.faces:
        ls = list(f.loops); u0 = ls[0][uv_l].uv
        if any(abs((ls[i][uv_l].uv.x-u0.x)*(ls[i+1][uv_l].uv.y-u0.y)-(ls[i+1][uv_l].uv.x-u0.x)*(ls[i][uv_l].uv.y-u0.y)) < 1e-7 for i in range(1, len(ls)-1)):
            for idx_l, l in enumerate(ls):
                a = math.tau * idx_l / max(len(ls), 3)
                l[uv_l].uv = (0.72 + 0.04*math.cos(a), 0.62 + 0.04*math.sin(a))
    bm.to_mesh(mesh); bm.free(); mesh.update()

# Pixel helper for HotlinePhone 1024x1024 atlas -> Blender UV (v=1 at top y=0)
def px_uv(x0, y0, x1, y1, W=1024.0, H=1024.0):
    return (x0 / W, x1 / W, 1.0 - y1 / H, 1.0 - y0 / H)

# ==============================================================================
# 1. Create / Upgrade OCD Materials
# ==============================================================================
# Slightly brighten interior booth plaster so interior details read richly in afternoon shade!
mat_purple = bpy.data.materials.get("HotlinePurple")
if mat_purple and mat_purple.use_nodes:
    mat_purple.diffuse_color = (0.42, 0.25, 0.46, 1.0)
    for n in mat_purple.node_tree.nodes:
        if n.type == 'MIX' and n.data_type == 'RGBA':
            n.inputs["B"].default_value = (0.42, 0.25, 0.46, 1.0)

mat_phone_enamel = make_pbr_mat("HotlinePhoneMat", "HotlinePhone_Color.png", "HotlinePhone_Normal.png",
                                roughness=0.34, metallic=0.12, norm_strength=0.65)
mat_phone_handset= make_pbr_mat("HotlineHandsetMat", "HotlinePhone_Color.png", "HotlinePhone_Normal.png",
                                roughness=0.26, metallic=0.08, norm_strength=0.42)
mat_phone_metal  = make_pbr_mat("HotlinePhoneMetalMat", "HotlinePhone_Color.png", "HotlinePhone_Normal.png",
                                roughness=0.34, metallic=0.45, norm_strength=1.05)
mat_phone_paper  = make_pbr_mat("HotlinePhonePaperMat", "HotlinePhone_Color.png", "HotlinePhone_Normal.png",
                                roughness=0.82, metallic=0.0, norm_strength=0.45)
mat_brass        = make_pbr_mat("HotlineBrassMat", "ScrapBrass_Color.png", "ScrapBrass_Normal.png",
                                roughness=0.28, metallic=0.86, norm_strength=0.95)
mat_emblem       = make_pbr_mat("HotlineEmblemMat", "HotlineEmblem_Color.png", "HotlineEmblem_Normal.png",
                                roughness=0.36, metallic=0.12, norm_strength=1.15)
mat_beacon       = make_pbr_mat("HotlineBeaconLamp", "HotlinePhone_Color.png", "HotlinePhone_Normal.png",
                                roughness=0.18, metallic=0.05, norm_strength=1.35,
                                emission_color=(1.0, 0.42, 0.22), emission_strength=1.25)
mat_desk_glow    = make_pbr_mat("HotlineDeskBulbMat", "HotlinePhone_Color.png", "HotlinePhone_Normal.png",
                                roughness=0.15, metallic=0.0, norm_strength=0.85,
                                emission_color=(1.0, 0.80, 0.48), emission_strength=3.2)
mat_sal          = bpy.data.materials["Sal"]
mat_iron         = bpy.data.materials["Iron"]
mat_teal         = bpy.data.materials["Teal"]

# Hammered cast-iron sub-region (safe inside Quadrant B3: x=540..980, y=270..480)
UV_HAMMERED = px_uv(548, 278, 972, 480)
UV_EAR_CAP  = px_uv(536, 24, 744, 232)
UV_MIC_CAP  = px_uv(776, 24, 984, 232)
UV_FACE     = px_uv(0, 0, 512, 640)
UV_DROPBOX  = px_uv(0, 640, 512, 1024)
UV_FORM     = px_uv(524, 524, 760, 830)
UV_NOTICE   = px_uv(772, 524, 1012, 830)
UV_FRESNEL  = px_uv(530, 848, 1006, 1006)

# ==============================================================================
# 2. Rebuild Hotline_PhoneBox (Armored Payphone + Twin Brass Bells + 3D Keys
#    + Helical Coiled Cord + Stenciled Evidence Drop Box w/ Padlock
#    + Bangladeshi Complaint Forms + Pen + Wall Notice + Brass Desk Lantern!)
# ==============================================================================
# Mats: [0:Sal, 1:PhoneEnamel, 2:PhoneMetal, 3:Brass, 4:Iron, 5:PhonePaper, 6:DeskGlow, 7:Teal]
bm = bmesh.new()

# --- A. Beveled Sal Timber Writing Shelf & Corbel Brackets ---
# Shelf top at Z=0.00, thickness 0.055m, X=-0.94..+0.94, Y=-0.46..+0.01
add_box(bm, 0.0, -0.225, -0.0275, 1.88, 0.47, 0.055, mat_idx=0, bevel=0.008, uv_scale=1.2)
# Rear wall cleat strip under shelf
add_box(bm, 0.0, -0.022, -0.082, 1.82, 0.055, 0.055, mat_idx=0, bevel=0.004, uv_scale=1.4)
# Two angled corbel brackets properly sloping back to rear wall (X=-0.70, +0.70)
for bx in (-0.70, 0.70):
    add_box(bm, bx, -0.028, -0.21, 0.062, 0.055, 0.31, mat_idx=0, bevel=0.004, uv_scale=1.4)
    add_box(bm, bx, -0.20, -0.082, 0.062, 0.34, 0.055, mat_idx=0, bevel=0.004, uv_scale=1.4)
    # Diagonal strut from (bx, -0.34, -0.08) down-back to (bx, -0.03, -0.33)
    p0 = Vector((bx, -0.33, -0.095)); p1 = Vector((bx, -0.035, -0.33))
    mid = (p0 + p1) * 0.5; d = p1 - p0; L = d.length
    ang = math.atan2(d.z, d.y)
    m = Matrix.Translation(mid) @ Euler((ang, 0, 0)).to_matrix().to_4x4() @ Matrix.Diagonal((0.052, L, 0.052, 1.0))
    ret = bmesh.ops.create_cube(bm, size=1.0, matrix=m)
    fs = list({f for v in ret["verts"] for f in v.link_faces})
    uv_l = bm.loops.layers.uv.verify()
    for f in fs:
        f.material_index = 0
        for l in f.loops: l[uv_l].uv = (l.vert.co.y*1.4, l.vert.co.z*1.4)

# --- B. Payphone Unit (Left Bay, centered at X=-0.40, Z=0.34..0.84, clear of Pillar_BC!) ---
PX = -0.40
# Wooden mounting backboard flush on wall
add_box(bm, PX, -0.012, 0.60, 0.48, 0.038, 0.64, mat_idx=0, bevel=0.006, uv_scale=1.4)
# Heavy cast-iron hammered-enamel payphone housing (X: PX-0.185..PX+0.185, Y: -0.175..-0.02, Z: 0.34..0.82)
add_box_uniform_region(bm, PX, -0.098, 0.58, 0.37, 0.155, 0.48, 1, *UV_HAMMERED, bevel=0.012)
# Slight protective angled top drip-hood visor over the faceplate
add_box_uniform_region(bm, PX, -0.145, 0.822, 0.382, 0.095, 0.018, 1, *UV_HAMMERED, bevel=0.004)

# Crisp UV-Mapped Brushed Steel Front Faceplate (X: PX-0.165..PX+0.165 = 0.33m, Z: 0.375..0.7875 = 0.4125m -> exact 512:640 aspect!)
FW, FH = 0.330, 0.4125
FX0, FZ0 = PX - FW*0.5, 0.375
FY_FACE = -0.176
uv_l = bm.loops.layers.uv.verify()
# Recessed front plate quad with exact pixel-to-meter correspondence!
add_box(bm, PX, FY_FACE + 0.004, FZ0 + FH*0.5, FW, 0.010, FH, mat_idx=2, bevel=0.002, uv_region=UV_FACE, front_axis='-Y')

# 12 ACTUAL 3D BEVELED KEYPAD BUTTONS mapped 1-to-1 pixel-exact onto Quadrant A!
# In pixels: x0=102, y0=286, stepX=104, stepY=68, cellW=84, cellH=54 out of (512, 640)
for row in range(4):
    for col_i in range(3):
        px0 = 102 + col_i * 104
        py0 = 286 + row * 68
        px1 = px0 + 84
        py1 = py0 + 54
        bx0 = FX0 + (px0 / 512.0) * FW
        bx1 = FX0 + (px1 / 512.0) * FW
        # y=0 is top (FZ0+FH), y=640 is bottom (FZ0)
        bz1 = FZ0 + (1.0 - py0 / 640.0) * FH
        bz0 = FZ0 + (1.0 - py1 / 640.0) * FH
        key_uv = px_uv(px0 + 1, py0 + 1, px1 - 1, py1 - 1)
        # Protruding 3D tactile keycap (front at Y = FY_FACE - 0.009)
        add_box(bm, (bx0+bx1)*0.5, FY_FACE - 0.004, (bz0+bz1)*0.5, (bx1-bx0), 0.010, (bz1-bz0),
                mat_idx=1, bevel=0.0018, uv_region=key_uv, front_axis='-Y')

# 3D Brass Coin/Token Slot Escutcheon Rim & Glowing Coral Status LED Dome!
# Coin slot in pixels: x=54..390, y=202..256 -> subtle raised brass bevel lip around slot
cx0 = FX0 + (90/512.0)*FW; cx1 = FX0 + (354/512.0)*FW
cz_mid = FZ0 + (1.0 - 239/640.0)*FH
add_box(bm, (cx0+cx1)*0.5, FY_FACE - 0.003, cz_mid + 0.007, (cx1-cx0)+0.008, 0.006, 0.004, mat_idx=3, bevel=0.001, uv_scale=4.0)
add_box(bm, (cx0+cx1)*0.5, FY_FACE - 0.003, cz_mid - 0.007, (cx1-cx0)+0.008, 0.006, 0.004, mat_idx=3, bevel=0.001, uv_scale=4.0)
# Glowing LED jewel at exact pixel (434, 229)
led_x = FX0 + (434/512.0)*FW; led_z = FZ0 + (1.0 - 229/640.0)*FH
add_cyl(bm, led_x, FY_FACE - 0.003, led_z, 0.0115, 0.0105, 0.008, segs=12, mat_idx=4, rot_euler=(math.pi/2, 0, 0))
add_uv_sphere(bm, led_x, FY_FACE - 0.007, led_z, 0.008, 0.006, 0.008, segs=12, rings=8, mat_idx=6, uv_region=UV_FRESNEL)

# --- C. Twin External Antique-Brass Ringer Bells on Top of Payphone! ---
# Mounted on cast-iron bridge bar at Z=0.832, bells at X = PX - 0.080 and PX + 0.080
add_box(bm, PX, -0.098, 0.832, 0.21, 0.044, 0.016, mat_idx=4, bevel=0.002, uv_scale=4.0)
for gx in (PX - 0.078, PX + 0.078):
    # Brass mounting stem
    add_cyl(bm, gx, -0.098, 0.848, 0.010, 0.010, 0.026, segs=10, mat_idx=3)
    # Classic hemispherical brass bell dome (radius 0.056m, height 0.046m)
    add_uv_sphere(bm, gx, -0.098, 0.844, 0.056, 0.056, 0.044, segs=18, rings=10, mat_idx=3, hemi_top=True)
    # Turned top brass acorn crown nut
    add_cyl(bm, gx, -0.098, 0.892, 0.011, 0.008, 0.014, segs=10, mat_idx=3)

# --- D. Side Cast-Iron Cradle Fork & Switch Hook (Left Side of Phone Box, X = PX - 0.185..-0.26) ---
CRADLE_X = PX - 0.235  # = -0.635
CRADLE_Y = -0.105
CRADLE_Z = 0.640
# Side housing boss + chrome hook switch plunger
add_box(bm, PX - 0.195, CRADLE_Y, CRADLE_Z, 0.032, 0.076, 0.105, mat_idx=4, bevel=0.004, uv_scale=4.0)
# Twin smooth continuous curved brass U-cradle prongs cradling handset neck at CRADLE_X = -0.635 (zero corner seams!)
for dy_p in (-0.022, 0.022):
    prong_pts = [
        (PX - 0.192, CRADLE_Y + dy_p, CRADLE_Z - 0.015),
        (PX - 0.236, CRADLE_Y + dy_p, CRADLE_Z - 0.015),
        (PX - 0.252, CRADLE_Y + dy_p, CRADLE_Z - 0.010),
        (PX - 0.260, CRADLE_Y + dy_p, CRADLE_Z + 0.004),
        (PX - 0.260, CRADLE_Y + dy_p, CRADLE_Z + 0.042),
    ]
    sweep_tube(bm, prong_pts, radius=0.0068, n_rad=8, mat_idx=3, closed=False, uv_region=(0.0, 1.0, 0.0, 1.0))

# --- E. TRUE HELICAL COILED RUBBER TELEPHONE CORD (24 tight loops along graceful catenary!) ---
# Starts from brass bottom cord gland (PX - 0.09, -0.105, 0.340) -> hangs to Z=0.105 -> cleanly plugs into handset mouthpiece ferrule!
add_cyl(bm, PX - 0.09, CRADLE_Y, 0.332, 0.014, 0.011, 0.024, segs=10, mat_idx=3)
p_start = Vector((PX - 0.09, CRADLE_Y, 0.324))
p_end   = Vector((CRADLE_X + 0.006, CRADLE_Y, CRADLE_Z - 0.158))
cord_pts = []
n_turns = 22
n_steps = n_turns * 8
coil_r = 0.0115
for i in range(n_steps + 1):
    t = i / n_steps
    # Smooth quadratic catenary backbone
    base = p_start.lerp(p_end, t)
    base.z -= 0.235 * (4.0 * t * (1.0 - t))
    base.y -= 0.025 * math.sin(math.pi * t)
    # Approximate backbone tangent for helix plane
    dt = 0.005
    t_next = min(1.0, t + dt); t_prev = max(0.0, t - dt)
    bn = p_start.lerp(p_end, t_next); bn.z -= 0.235 * (4.0*t_next*(1.0-t_next)); bn.y -= 0.025*math.sin(math.pi*t_next)
    bp = p_start.lerp(p_end, t_prev); bp.z -= 0.235 * (4.0*t_prev*(1.0-t_prev)); bp.y -= 0.025*math.sin(math.pi*t_prev)
    tang = (bn - bp).normalized()
    ref = Vector((0, 1, 0)) if abs(tang.y) < 0.9 else Vector((1, 0, 0))
    u_ax = (ref - tang * ref.dot(tang)).normalized()
    v_ax = tang.cross(u_ax).normalized()
    # Taper helix radius smoothly to 0 at both grommet ends!
    env = min(1.0, t * 14.0, (1.0 - t) * 14.0)
    ang = t * n_turns * math.tau
    cord_pts.append(base + (u_ax * math.cos(ang) + v_ax * math.sin(ang)) * (coil_r * env))
sweep_tube(bm, cord_pts, radius=0.0038, n_rad=6, mat_idx=1, closed=False, uv_region=UV_HAMMERED)

# --- F. Stenciled Confidential Evidence Drop Box with 3D Brass Padlock (Right Shelf, X = +0.52) ---
DX = 0.52
# Drop box body (0.38 wide x 0.28 deep x 0.30 tall, sitting cleanly at Z = 0.00..0.30)
add_box_uniform_region(bm, DX, -0.18, 0.15, 0.38, 0.28, 0.30, 1, *UV_HAMMERED, bevel=0.008)
# Crisp UV-mapped front stenciled plate (Quadrant C: "গোপন প্রমাণ বাক্স")
add_box(bm, DX, -0.321, 0.15, 0.365, 0.008, 0.274, mat_idx=1, bevel=0.001, uv_region=UV_DROPBOX, front_axis='-Y')
# Overhanging beveled top lid + rain-hood mail slot
add_box_uniform_region(bm, DX, -0.18, 0.308, 0.405, 0.305, 0.024, 1, *UV_HAMMERED, bevel=0.004)
# Raised brass mail drop escutcheon on top lid + dark recessed slot
add_box(bm, DX, -0.20, 0.326, 0.21, 0.056, 0.014, mat_idx=3, bevel=0.002, uv_scale=4.0)
add_box(bm, DX, -0.20, 0.331, 0.165, 0.016, 0.008, mat_idx=4, bevel=0.001, uv_scale=4.0)
# 3D Brass Hasp + Heavy Padlock hanging right in center lock bay (DX, -0.332, 0.135)
add_box(bm, DX, -0.328, 0.175, 0.036, 0.008, 0.072, mat_idx=3, bevel=0.002, uv_scale=5.0)
add_box(bm, DX, -0.340, 0.112, 0.056, 0.024, 0.062, mat_idx=3, bevel=0.004, uv_scale=5.0)
# Curved U-shackle loop of the padlock
shackle_pts = []
for i in range(13):
    a = math.pi * i / 12.0
    shackle_pts.append((DX + math.cos(a)*0.019, -0.340, 0.142 + math.sin(a)*0.026))
sweep_tube(bm, shackle_pts, radius=0.0055, n_rad=6, mat_idx=4, closed=False, uv_region=(0.0, 1.0, 0.0, 1.0))

# --- G. Tacked Wall Instruction Notice Poster (Right Back Wall, X = +0.52, Z = 0.66) ---
add_box(bm, 0.52, -0.005, 0.66, 0.34, 0.006, 0.435, mat_idx=5, bevel=0.0, uv_region=UV_NOTICE, front_axis='-Y')
# 4 tiny brass thumbtacks
for tx in (0.37, 0.67):
    for tz in (0.46, 0.86):
        add_cyl(bm, tx, -0.011, tz, 0.007, 0.006, 0.006, segs=8, mat_idx=3, rot_euler=(math.pi/2, 0, 0))

# --- H. Bangladeshi Anti-Corruption Complaint Form Stack & Pen (Center Shelf, X = +0.06) ---
# 4 slightly angled cream paper sheets + top sheet mapped 1-to-1 onto Sub-region D1!
for s_i, (ang_z, z_off) in enumerate([(-0.08, 0.002), (0.04, 0.005), (-0.03, 0.008), (0.09, 0.011)]):
    m = Matrix.Translation((0.04, -0.23, z_off)) @ Euler((0, 0, ang_z)).to_matrix().to_4x4() @ Matrix.Diagonal((0.20, 0.26, 0.003, 1.0))
    ret = bmesh.ops.create_cube(bm, size=1.0, matrix=m)
    fs = list({f for v in ret["verts"] for f in v.link_faces})
    for f in fs:
        f.material_index = 5
        for l in f.loops:
            lp = m.inverted() @ l.vert.co
            tu = lp.x + 0.5; tv = lp.y + 0.5
            u0, u1, v0, v1 = UV_FORM
            l[uv_l].uv = (u0 + tu*(u1-u0), v0 + tv*(v1-v0))
# Classic brass-tipped ballpoint pen resting diagonally on top of the forms!
add_cyl(bm, 0.11, -0.24, 0.020, 0.0055, 0.0055, 0.145, segs=8, mat_idx=7, rot_euler=(math.pi/2, 0, 0.65))
add_cyl(bm, 0.065, -0.185, 0.020, 0.0055, 0.001, 0.024, segs=8, mat_idx=3, rot_euler=(math.pi/2, 0, 0.65))

# --- I. Vintage Brass & Teal-Enamel Booth Desk Lantern (Left Shelf, X = -0.79, Y = -0.26) ---
LX, LY = -0.79, -0.26
# Weighted turned brass foot & collar
add_cyl(bm, LX, LY, 0.016, 0.078, 0.064, 0.032, segs=16, mat_idx=3)
add_cyl(bm, LX, LY, 0.044, 0.056, 0.046, 0.026, segs=16, mat_idx=4)
# Glowing warm fluted glass hurricane globe
add_cyl(bm, LX, LY, 0.112, 0.048, 0.044, 0.112, segs=16, mat_idx=6, uv_region=UV_FRESNEL)
# 3 slim brass protective cage wires around glass
for k in range(3):
    a = math.tau * k / 3.0 + 0.3
    add_cyl(bm, LX + math.cos(a)*0.053, LY + math.sin(a)*0.053, 0.112, 0.003, 0.003, 0.116, segs=6, mat_idx=3)
# Flared conical weathered-teal enamel shade + brass top cap & carrying ring
add_cyl(bm, LX, LY, 0.182, 0.118, 0.038, 0.054, segs=18, mat_idx=7)
add_cyl(bm, LX, LY, 0.218, 0.032, 0.020, 0.024, segs=12, mat_idx=3)
add_uv_sphere(bm, LX, LY, 0.236, 0.012, 0.012, 0.012, segs=10, rings=6, mat_idx=3)

finalize_mesh(bpy.data.meshes["Hotline_PhoneBox"], bm,
              [mat_sal, mat_phone_enamel, mat_phone_metal, mat_brass, mat_iron, mat_phone_paper, mat_desk_glow, mat_teal])

# ==============================================================================
# 3. Create New Reusable Animated Part: Hotline_RingerHammer (brass clapper between twin gongs!)
# ==============================================================================
mesh_hammer = bpy.data.meshes.get("Hotline_RingerHammer") or bpy.data.meshes.new("Hotline_RingerHammer")
bm = bmesh.new()
# Pivot at (0,0,0) = base of hammer rod right between the two brass gongs
add_cyl(bm, 0.0, 0.0, 0.026, 0.004, 0.004, 0.052, segs=8, mat_idx=0)
add_uv_sphere(bm, 0.0, 0.0, 0.056, 0.012, 0.012, 0.012, segs=12, rings=8, mat_idx=1)
finalize_mesh(mesh_hammer, bm, [mat_iron, mat_brass])

# Add LIB_Hotline_RingerHammer to library + Hotline_RingerHammer child of Hotline_PhoneBox
col_lib = bpy.data.collections["Hotline_Parts_Library"]
col_p   = bpy.data.collections["P_Hotline"]
if "LIB_Hotline_RingerHammer" not in bpy.data.objects:
    o_lh = bpy.data.objects.new("LIB_Hotline_RingerHammer", mesh_hammer)
    col_lib.objects.link(o_lh)
obj_phone = bpy.data.objects["Hotline_PhoneBox"]
obj_hammer = bpy.data.objects.get("Hotline_RingerHammer")
if not obj_hammer:
    obj_hammer = bpy.data.objects.new("Hotline_RingerHammer", mesh_hammer)
    col_p.objects.link(obj_hammer)
obj_hammer.parent = obj_phone
obj_hammer.location = (PX, -0.098, 0.836)
obj_hammer.rotation_euler = (0.0, 0.0, 0.0)

# Remove redundant old Hotline_DeskLamp and Hotline_Invoice since upgraded lantern & textured forms are now cleanly fitted on the shelf!
for old_n in ("Hotline_DeskLamp", "Hotline_Invoice"):
    old_o = bpy.data.objects.get(old_n)
    if old_o: bpy.data.objects.remove(old_o, do_unlink=True)

# ==============================================================================
# 4. Rebuild Hotline_Handset (Ergonomic Sculpted Retro Handset + Acoustic Speaker/Mic Grilles!)
# ==============================================================================
# Pivot at cradle rest point: (-0.635, -0.105, 0.640) relative to Hotline_PhoneBox
bm = bmesh.new()
# Smooth arched grip backbone sweeping from top ear (+0.11) curving slightly -X (outward) down to bottom mouth (-0.11)
grip_pts = []
for i in range(15):
    t = i / 14.0
    z = 0.112 - t * 0.224
    x = -0.014 - 0.022 * math.sin(math.pi * t)
    grip_pts.append((x, 0.0, z))
sweep_tube(bm, grip_pts, radius=lambda t: 0.0185 + 0.0055 * (1.0 - math.sin(math.pi*t)),
           n_rad=10, mat_idx=0, closed=False, uv_region=UV_HAMMERED, rx_scale=0.85, ry_scale=1.18)

# Top Earpiece Cup (centered at Z = +0.112, acoustic cap facing +X toward the phone box / ear)
add_cyl(bm, 0.006, 0.0, 0.112, 0.030, 0.038, 0.036, segs=18, mat_idx=0, rot_euler=(0, math.pi/2, 0), uv_region=UV_HAMMERED)
# Circular Ear Acoustic Speaker Grille disc mapped 1-to-1 onto Sub-region B1!
add_cyl(bm, 0.025, 0.0, 0.112, 0.037, 0.036, 0.006, segs=18, mat_idx=0, rot_euler=(0, math.pi/2, 0), uv_region=UV_EAR_CAP)

# Bottom Mouthpiece Cup (centered at Z = -0.112, acoustic cap facing +X)
add_cyl(bm, 0.008, 0.0, -0.112, 0.030, 0.039, 0.038, segs=18, mat_idx=0, rot_euler=(0, math.pi/2, 0), uv_region=UV_HAMMERED)
# Circular Mouthpiece Mic Grille disc mapped 1-to-1 onto Sub-region B2!
add_cyl(bm, 0.028, 0.0, -0.112, 0.038, 0.037, 0.006, segs=18, mat_idx=0, rot_euler=(0, math.pi/2, 0), uv_region=UV_MIC_CAP)

# Brass cord strain-relief boot seated flush into bottom of mouthpiece cup (Z = -0.145 -> meets coiled cord seamlessly!)
add_cyl(bm, 0.006, 0.0, -0.146, 0.012, 0.0085, 0.030, segs=12, mat_idx=1)

finalize_mesh(bpy.data.meshes["Hotline_Handset"], bm, [mat_phone_handset, mat_brass])

obj_handset = bpy.data.objects["Hotline_Handset"]
obj_handset.parent = obj_phone
obj_handset.location = (CRADLE_X, CRADLE_Y, CRADLE_Z)
obj_handset.rotation_euler = (0.0, 0.0, 0.0)

# ==============================================================================
# 5. Rebuild Hotline_RoofLamp (V-Saddle Flange Hugging Ridge + Fluted Fresnel Globe + Cage!)
# ==============================================================================
bm = bmesh.new()
# Inverted-V cast-iron saddle flange matching 22-deg roof ridge pitch so zero air gap!
for side_s in (-1.0, 1.0):
    m = Matrix.Translation((0.0, side_s*0.095, -0.022)) @ Euler((side_s*0.36, 0, 0)).to_matrix().to_4x4() @ Matrix.Diagonal((0.26, 0.22, 0.032, 1.0))
    ret = bmesh.ops.create_cube(bm, size=1.0, matrix=m)
    fs = list({f for v in ret["verts"] for f in v.link_faces})
    uv_l = bm.loops.layers.uv.verify()
    for f in fs:
        f.material_index = 0
        for l in f.loops: l[uv_l].uv = (l.vert.co.x*2.0, l.vert.co.y*2.0)
# Cast-iron riser pedestal + antique brass stepped collar
add_cyl(bm, 0.0, 0.0, 0.055, 0.115, 0.088, 0.110, segs=14, mat_idx=0)
add_cyl(bm, 0.0, 0.0, 0.128, 0.104, 0.126, 0.044, segs=16, mat_idx=2)
# Ribbed Fresnel coral-amber glass globe (mapped onto Sub-region D3 vertical optical ribs!)
add_uv_sphere(bm, 0.0, 0.0, 0.305, 0.185, 0.185, 0.180, segs=20, rings=14, mat_idx=1, uv_region=UV_FRESNEL)
# Protective cast-iron equatorial guard band + 4 curved guard ribs + brass top finial
add_cyl(bm, 0.0, 0.0, 0.305, 0.198, 0.198, 0.020, segs=20, mat_idx=0)
for k in range(4):
    a = k * math.pi * 0.5 + math.pi * 0.25
    rib_pts = []
    for s in range(13):
        phi = -0.45 * math.pi + (0.95 * math.pi) * (s / 12.0)
        r = 0.200 * math.cos(phi)
        z = 0.305 + 0.194 * math.sin(phi)
        rib_pts.append((math.cos(a)*r, math.sin(a)*r, z))
    sweep_tube(bm, rib_pts, radius=0.009, n_rad=6, mat_idx=0, closed=False, uv_region=(0.0, 1.0, 0.0, 1.0))
# Brass top cap & finial
add_cyl(bm, 0.0, 0.0, 0.494, 0.058, 0.036, 0.026, segs=14, mat_idx=2)
add_uv_sphere(bm, 0.0, 0.0, 0.520, 0.022, 0.022, 0.022, segs=10, rings=6, mat_idx=2)

finalize_mesh(bpy.data.meshes["Hotline_RoofLamp"], bm, [mat_iron, mat_beacon, mat_brass])
obj_lamp = bpy.data.objects["Hotline_RoofLamp"]
obj_lamp.location = (0.0, 0.0, 4.11)

# ==============================================================================
# 6. Rebuild Hotline_EmblemPlaque (Razor-Sharp Weathered Enamel Plaque!)
# ==============================================================================
# Local: front faces -Y, centered at (0,0,0), width 0.50m, height 0.54m
bm = bmesh.new()
# Beveled cast-iron outer frame backing
add_box(bm, 0.0, 0.008, 0.0, 0.52, 0.028, 0.52, mat_idx=0, bevel=0.006, uv_scale=2.0)
# Crisp UV-mapped enamel face plate [0..1]x[0..1]
add_box(bm, 0.0, -0.008, 0.0, 0.48, 0.012, 0.48, mat_idx=1, bevel=0.002, uv_region=(0.0, 1.0, 0.0, 1.0), front_axis='-Y')
finalize_mesh(bpy.data.meshes["Hotline_EmblemPlaque"], bm, [mat_iron, mat_emblem])

# ==============================================================================
# 7. TWO NLA-Track Animations: Handset_Ring (Classic Double-Ring!) + Handset_Pickup!
# ==============================================================================
# Clear existing actions & NLA tracks on animated objects
for obj_a in (obj_handset, obj_hammer, obj_lamp):
    if obj_a.animation_data:
        obj_a.animation_data_clear()
for act in list(bpy.data.actions):
    bpy.data.actions.remove(act)

bpy.context.scene.frame_start = 1
bpy.context.scene.frame_end = 60
bpy.context.scene.render.fps = 24

def bake_action_to_nla(obj, clip_name, keys_fn, frame_end):
    """Create an Action for obj, populate keyframes, and push it onto a named NLA track."""
    act = bpy.data.actions.new(name=f"{clip_name}_{obj.name}")
    obj.animation_data_create()
    obj.animation_data.action = act
    keys_fn(obj)
    # Push onto NLA track named exactly `clip_name` so glTF merges all objects sharing `clip_name` into ONE animation clip!
    track = obj.animation_data.nla_tracks.new()
    track.name = clip_name
    strip = track.strips.new(clip_name, 1, act)
    strip.action_frame_start = 1
    strip.action_frame_end = frame_end
    obj.animation_data.action = None

# --- CLIP 1: Handset_Ring (60 frames: double-burst classic telephone ring!) ---
# Burst 1: frames 2..14 | Brief silence: 15..19 | Burst 2: frames 20..32 | Pause: 33..60
rest_loc = Vector((CRADLE_X, CRADLE_Y, CRADLE_Z))

def ring_handset_keys(o):
    # Frame 1 rest
    o.location = rest_loc; o.rotation_euler = (0, 0, 0)
    o.keyframe_insert("location", frame=1); o.keyframe_insert("rotation_euler", frame=1)
    bursts = [range(2, 15, 2), range(20, 33, 2)]
    for br in bursts:
        for idx, fr in enumerate(br):
            sgn = 1.0 if (idx % 2 == 0) else -1.0
            o.location = rest_loc + Vector((sgn * 0.004, -0.003, 0.011 + (idx % 2)*0.004))
            o.rotation_euler = (sgn * 0.095, sgn * 0.125, -sgn * 0.065)
            o.keyframe_insert("location", frame=fr); o.keyframe_insert("rotation_euler", frame=fr)
        # Drop back cleanly onto cradle immediately after burst!
        end_f = list(br)[-1] + 2
        o.location = rest_loc; o.rotation_euler = (0, 0, 0)
        o.keyframe_insert("location", frame=end_f); o.keyframe_insert("rotation_euler", frame=end_f)
    # Hold still on frame 19 & frame 60
    for hold_f in (19, 60):
        o.location = rest_loc; o.rotation_euler = (0, 0, 0)
        o.keyframe_insert("location", frame=hold_f); o.keyframe_insert("rotation_euler", frame=hold_f)

def ring_hammer_keys(o):
    o.rotation_euler = (0, 0, 0); o.keyframe_insert("rotation_euler", frame=1)
    for br in (range(2, 15), range(20, 33)):
        for idx, fr in enumerate(br):
            sgn = 1.0 if (idx % 2 == 0) else -1.0
            o.rotation_euler = (0.0, sgn * 0.36, 0.0)
            o.keyframe_insert("rotation_euler", frame=fr)
        o.rotation_euler = (0, 0, 0); o.keyframe_insert("rotation_euler", frame=list(br)[-1] + 1)
    for hold_f in (19, 60):
        o.rotation_euler = (0, 0, 0); o.keyframe_insert("rotation_euler", frame=hold_f)

def ring_lamp_keys(o):
    o.scale = (1.0, 1.0, 1.0); o.rotation_euler = (0, 0, 0)
    o.keyframe_insert("scale", frame=1); o.keyframe_insert("rotation_euler", frame=1)
    for b_start in (2, 20):
        # Pulse pop & playful quiver during ring burst!
        o.scale = (1.07, 1.07, 1.07); o.rotation_euler = (0.0, 0.045, 0.0)
        o.keyframe_insert("scale", frame=b_start + 3); o.keyframe_insert("rotation_euler", frame=b_start + 3)
        o.scale = (1.02, 1.02, 1.02); o.rotation_euler = (0.0, -0.045, 0.0)
        o.keyframe_insert("scale", frame=b_start + 7); o.keyframe_insert("rotation_euler", frame=b_start + 7)
        o.scale = (1.07, 1.07, 1.07); o.rotation_euler = (0.0, 0.035, 0.0)
        o.keyframe_insert("scale", frame=b_start + 11); o.keyframe_insert("rotation_euler", frame=b_start + 11)
        o.scale = (1.0, 1.0, 1.0); o.rotation_euler = (0.0, 0.0, 0.0)
        o.keyframe_insert("scale", frame=b_start + 15); o.keyframe_insert("rotation_euler", frame=b_start + 15)
    o.scale = (1.0, 1.0, 1.0); o.rotation_euler = (0, 0, 0)
    o.keyframe_insert("scale", frame=60); o.keyframe_insert("rotation_euler", frame=60)

bake_action_to_nla(obj_handset, "Handset_Ring", ring_handset_keys, 60)
bake_action_to_nla(obj_hammer,  "Handset_Ring", ring_hammer_keys,  60)
bake_action_to_nla(obj_lamp,    "Handset_Ring", ring_lamp_keys,    60)

# --- CLIP 2: Handset_Pickup (48 frames: lift receiver to ear, hold, replace cleanly) ---
def pickup_handset_keys(o):
    pts = [
        (1,  (0.0, 0.0, 0.0),         (0.0, 0.0, 0.0)),
        (10, (-0.06, -0.10, 0.08),    (0.20, -0.15, 0.35)),
        (20, (-0.10, -0.24, 0.16),    (0.32, -0.22, 0.65)),
        (32, (-0.10, -0.24, 0.16),    (0.32, -0.22, 0.65)),
        (42, (-0.05, -0.09, 0.07),    (0.16, -0.10, 0.25)),
        (48, (0.0, 0.0, 0.0),         (0.0, 0.0, 0.0)),
    ]
    for fr, dloc, rot in pts:
        o.location = rest_loc + Vector(dloc)
        o.rotation_euler = rot
        o.keyframe_insert("location", frame=fr); o.keyframe_insert("rotation_euler", frame=fr)

bake_action_to_nla(obj_handset, "Handset_Pickup", pickup_handset_keys, 48)

# Reset rest poses cleanly
obj_handset.location = rest_loc; obj_handset.rotation_euler = (0, 0, 0)
obj_hammer.rotation_euler = (0, 0, 0)
obj_lamp.scale = (1, 1, 1); obj_lamp.rotation_euler = (0, 0, 0)

# Purge unused orphan datablocks cleanly
for blk in (bpy.data.materials, bpy.data.images, bpy.data.meshes):
    for item in list(blk):
        if item.users == 0: blk.remove(item)

# ==============================================================================
# 8. Export All Reusable Parts + P_Hotline.glb / GodotKit/Buildings/P_Hotline.gltf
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
parts_to_export = (
    "HalfWall_Purple_2m", "Panel_Purple_2m", "Hotline_RoofLamp",
    "Hotline_PhoneBox", "Hotline_Handset", "Hotline_RingerHammer",
    "HotlineSign_Bangla", "Hotline_EmblemPlaque"
)
for pname in parts_to_export:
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

# Export full P_Hotline building with NLA_TRACKS (exports BOTH Handset_Ring and Handset_Pickup!)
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
    export_animations=True, export_animation_mode='NLA_TRACKS',
    export_nla_strips_merged_animation_name="Handset_Ring"
)
col_obj.hide_viewport = True
bpy.ops.object.select_all(action='DESELECT')
patch_and_share(glb_b, gltf_b)

# Verify exported clips directly inside P_Hotline.glb JSON
with open(glb_b, "rb") as f:
    raw = f.read()
    jlen, _ = struct.unpack("<II", raw[12:20])
    j = json.loads(raw[20:20+jlen])
    print("P_HOTLINE_CLIPS:", [a["name"] for a in j.get("animations", [])])

# ==============================================================================
# 9. Add Warm Booth Interior Lamp Light (in Preview_Studio only) & Save + Render 3 Previews!
# ==============================================================================
col_studio = bpy.data.collections["Preview_Studio"]
if "Booth_WarmLamp" not in bpy.data.objects:
    ld = bpy.data.lights.new("Booth_WarmLamp", type='POINT')
    ld.energy = 38.0; ld.color = (1.0, 0.84, 0.58); ld.shadow_soft_size = 0.22
    lo = bpy.data.objects.new("Booth_WarmLamp", ld)
    lo.location = (-0.35, 1.25, 2.25)
    col_studio.objects.link(lo)
if "Booth_DeskFill" not in bpy.data.objects:
    ld2 = bpy.data.lights.new("Booth_DeskFill", type='POINT')
    ld2.energy = 14.0; ld2.color = (1.0, 0.86, 0.64); ld2.shadow_soft_size = 0.14
    lo2 = bpy.data.objects.new("Booth_DeskFill", ld2)
    lo2.location = (-0.79, 1.56, 1.38)
    col_studio.objects.link(lo2)

bpy.ops.file.pack_all()
bpy.ops.wm.save_as_mainfile(filepath=os.path.join(RV, "Buildings", "P_Hotline.blend"), compress=True)

vis_objs = [o for o in col_p.objects if o.type == 'MESH' and not o.hide_render]
print("P_HOTLINE_VISIBLE_TRIS:", sum(sum(len(p.vertices)-2 for p in o.data.polygons) for o in vis_objs))

# Skip full re-render when SKIP_RENDERS=1 (fast UV-only re-export!)
if os.environ.get("SKIP_RENDERS") != "1":
    # Render crisp Cycles previews (Hero 3/4, Interior Shelf, Macro Phone Rest + Mid-Ring!)
    scene = bpy.context.scene; cam = bpy.data.objects["Camera"]
    scene.camera = cam; scene.render.engine = 'CYCLES'; scene.cycles.samples = 36; scene.cycles.use_denoising = True
    scene.render.resolution_x = 1280; scene.render.resolution_y = 800

    cam.location = (-5.75, -6.65, 3.25)
    cam.rotation_euler = (Vector((0.0, 0.1, 2.22)) - cam.location).to_track_quat('-Z', 'Y').to_euler()
    cam.data.lens = 35
    scene.render.filepath = os.path.join(RV, "Previews", "P_Hotline.png")
    bpy.ops.render.render(write_still=True)

    cam.location = (0.02, -0.35, 1.68)
    cam.rotation_euler = (Vector((0.0, 1.72, 1.54)) - cam.location).to_track_quat('-Z', 'Y').to_euler()
    cam.data.lens = 34
    scene.render.filepath = os.path.join(RV, "Previews", "P_Hotline_Interior.png")
    bpy.ops.render.render(write_still=True)

    cam.location = (-0.50, 0.70, 1.84)
    cam.rotation_euler = (Vector((-0.43, 1.72, 1.78)) - cam.location).to_track_quat('-Z', 'Y').to_euler()
    cam.data.lens = 42
    scene.render.filepath = os.path.join(RV, "Previews", "P_Hotline_PhoneClose.png")
    bpy.ops.render.render(write_still=True)

    for o_r in (obj_handset, obj_hammer, obj_lamp):
        for tr in o_r.animation_data.nla_tracks:
            tr.mute = (tr.name != "Handset_Ring")
    scene.frame_set(4)
    scene.render.resolution_x = 960; scene.render.resolution_y = 640
    cam.location = (-0.48, 0.72, 1.92)
    cam.rotation_euler = (Vector((-0.44, 1.72, 1.86)) - cam.location).to_track_quat('-Z', 'Y').to_euler()
    cam.data.lens = 44
    scene.render.filepath = os.path.join(RV, "Previews", "P_Hotline_Ringing.png")
    bpy.ops.render.render(write_still=True)
    for o_r in (obj_handset, obj_hammer, obj_lamp):
        for tr in o_r.animation_data.nla_tracks: tr.mute = False
    scene.frame_set(1)

print("P_HOTLINE_OCD_UPGRADE_COMPLETE")
