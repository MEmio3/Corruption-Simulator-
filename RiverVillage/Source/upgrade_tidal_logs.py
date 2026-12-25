import bpy, bmesh, math, os, random, json, struct
from mathutils import Vector, Matrix, Euler

RV = r"E:\0_CorruptionSimulator\RiverVillage"
TEX_DIR = os.path.join(RV, "Textures")
GODOT_TEX = os.path.join(RV, "GodotKit", "Textures")

def load_tex(fname, is_normal=False):
    for img in bpy.data.images:
        if os.path.basename(img.filepath).lower() == fname.lower() or img.name.lower() == fname.lower():
            img.filepath = os.path.join(TEX_DIR, fname)
            img.reload(); img.name = fname
            if is_normal: img.colorspace_settings.name = 'Non-Color'
            return img
    img = bpy.data.images.load(os.path.join(TEX_DIR, fname), check_existing=True)
    img.name = fname
    if is_normal: img.colorspace_settings.name = 'Non-Color'
    return img

def make_shared_mat(name, base_tex, norm_tex, tint_rgba=None, rough=0.84, metal=0.0, norm_strength=0.80):
    mat = bpy.data.materials.get(name) or bpy.data.materials.new(name)
    mat.use_nodes = True
    mat.diffuse_color = (tint_rgba[0], tint_rgba[1], tint_rgba[2], 1.0) if tint_rgba else (1.0, 1.0, 1.0, 1.0)
    nt = mat.node_tree; nt.nodes.clear()
    out = nt.nodes.new("ShaderNodeOutputMaterial")
    bsdf = nt.nodes.new("ShaderNodeBsdfPrincipled")
    bsdf.inputs["Roughness"].default_value = rough
    bsdf.inputs["Metallic"].default_value = metal
    nt.links.new(bsdf.outputs["BSDF"], out.inputs["Surface"])
    if base_tex:
        t_col = nt.nodes.new("ShaderNodeTexImage"); t_col.image = load_tex(base_tex, False)
        if tint_rgba:
            mix = nt.nodes.new("ShaderNodeMix"); mix.data_type = 'RGBA'; mix.blend_type = 'MULTIPLY'
            mix.inputs["Factor"].default_value = 1.0
            mix.inputs["B"].default_value = (tint_rgba[0], tint_rgba[1], tint_rgba[2], 1.0)
            nt.links.new(t_col.outputs["Color"], mix.inputs["A"])
            nt.links.new(mix.outputs["Result"], bsdf.inputs["Base Color"])
        else:
            nt.links.new(t_col.outputs["Color"], bsdf.inputs["Base Color"])
    if norm_tex:
        t_nrm = nt.nodes.new("ShaderNodeTexImage"); t_nrm.image = load_tex(norm_tex, True)
        nmap = nt.nodes.new("ShaderNodeNormalMap"); nmap.inputs["Strength"].default_value = norm_strength
        nt.links.new(t_nrm.outputs["Color"], nmap.inputs["Color"])
        nt.links.new(nmap.outputs["Normal"], bsdf.inputs["Normal"])
    return mat

mat_bark_real = make_shared_mat("RiverLogBark",    "RiverLogBark_Color.png", "RiverLogBark_Normal.png", (0.85, 0.80, 0.72), rough=0.86, norm_strength=0.85)
mat_bark_wet  = make_shared_mat("WetRiverBark",    "RiverLogBark_Color.png", "RiverLogBark_Normal.png", (0.34, 0.39, 0.28), rough=0.52, norm_strength=0.90)
mat_rope      = make_shared_mat("TwistedRopeMat",  "TwistedRope_Color.png",  "TwistedRope_Normal.png",  None,               rough=0.88, norm_strength=1.35)
mat_cut_wood  = bpy.data.materials["Cane"]
mat_plank     = bpy.data.materials["FormWood"]
mat_sal       = bpy.data.materials["Sal"]
mat_bamboo    = bpy.data.materials["Green"]
mat_hazard    = bpy.data.materials["HazardStripeMat"]

def sweep_rope_tube(bm, pts, radius=0.022, n_rad=8, mat_idx=3, closed=False, uv_repeat_per_m=4.2):
    pvecs = [Vector(p) for p in pts]
    n_pts = len(pvecs)
    if n_pts < 2: return
    uv_l = bm.loops.layers.uv.verify()

    tangents = []
    for i in range(n_pts):
        if closed: t = pvecs[(i + 1) % n_pts] - pvecs[(i - 1) % n_pts]
        elif i == 0: t = pvecs[1] - pvecs[0]
        elif i == n_pts - 1: t = pvecs[-1] - pvecs[-2]
        else: t = pvecs[i + 1] - pvecs[i - 1]
        tangents.append(t.normalized() if t.length > 1e-6 else Vector((0, 1, 0)))

    t0 = tangents[0]
    ref = Vector((1, 0, 0)) if abs(t0.x) < 0.85 else Vector((0, 0, 1))
    nrm = (ref - t0 * ref.dot(t0)).normalized()
    bnrm = t0.cross(nrm).normalized()

    rings, arc_lens = [], [0.0]
    for i in range(n_pts):
        if i > 0:
            arc_lens.append(arc_lens[-1] + (pvecs[i] - pvecs[i - 1]).length)
            ti = tangents[i]
            nrm = (tangents[i - 1].rotation_difference(ti) @ nrm).normalized()
            nrm = (nrm - ti * nrm.dot(ti)).normalized()
            bnrm = ti.cross(nrm).normalized()
        ring = []
        for k in range(n_rad):
            ang = math.tau * k / n_rad
            wob = 1.0 + 0.065 * math.cos(3.0 * ang + arc_lens[i] * uv_repeat_per_m * 4.0 * math.tau)
            off = (nrm * math.cos(ang) + bnrm * math.sin(ang)) * (radius * wob)
            ring.append(bm.verts.new(pvecs[i] + off))
        rings.append(ring)

    seg_count = n_pts if closed else (n_pts - 1)
    total_len = arc_lens[-1] + ((pvecs[0] - pvecs[-1]).length if closed else 0.0)
    for i in range(seg_count):
        inext = (i + 1) % n_pts
        u0 = arc_lens[i] * uv_repeat_per_m
        u1 = (total_len if (closed and inext == 0) else arc_lens[inext]) * uv_repeat_per_m
        for k in range(n_rad):
            kn = (k + 1) % n_rad
            v0, v1 = k / n_rad, (k + 1) / n_rad
            f = bm.faces.new([rings[i][k], rings[inext][k], rings[inext][kn], rings[i][kn]])
            f.material_index = mat_idx; f.smooth = True
            for l, uv in zip(f.loops, [(u0, v0), (u1, v0), (u1, v1), (u0, v1)]): l[uv_l].uv = uv

    if not closed:
        c0 = bm.verts.new(pvecs[0]); c1 = bm.verts.new(pvecs[-1])
        for k in range(n_rad):
            kn = (k + 1) % n_rad
            f0 = bm.faces.new([c0, rings[0][kn], rings[0][k]]); f0.material_index = mat_idx
            f1 = bm.faces.new([c1, rings[-1][k], rings[-1][kn]]); f1.material_index = mat_idx
            for fc in (f0, f1):
                for idx_l, l in enumerate(fc.loops): l[uv_l].uv = (0.1 + (idx_l%2)*0.08, 0.1 + (idx_l//2)*0.08)

def add_wrapped_raft_lashing(bm, x_center, log_circles, mat_idx=3, batten_top_z=None):
    """Wraps true continuous braided rope loops tightly hugging EVERY individual log's rounded contour,
    dipping into the valleys between adjacent logs + tight cinched frapping collars & tucked knot tail!"""
    r_rope = 0.020
    logs = sorted(log_circles, key=lambda c: c[0])

    def build_contour(x_off, x_wave_amp=0.0):
        pts = []
        yr, zr, rr = logs[-1]
        for s in range(7):
            a = -math.pi * 0.5 + math.pi * (s / 6.0)
            pts.append((x_center + x_off + x_wave_amp * math.sin(a), yr + math.cos(a) * (rr + r_rope * 0.65), zr + math.sin(a) * (rr + r_rope * 0.65)))
        for idx in range(len(logs) - 2, -1, -1):
            y_prev, z_prev, r_prev = logs[idx + 1]
            y_cur,  z_cur,  r_cur  = logs[idx]
            y_val = 0.5 * (y_prev + y_cur)
            z_val = max(z_prev + r_prev, z_cur + r_cur) - 0.075
            if batten_top_z is not None: z_val = max(z_val, batten_top_z + r_rope * 0.55)
            pts.append((x_center + x_off * 0.85, y_val, z_val))
            z_crest = z_cur + r_cur + r_rope * 0.65
            if batten_top_z is not None: z_crest = max(z_crest, batten_top_z + r_rope * 0.65)
            if idx > 0:
                pts.append((x_center + x_off, y_cur + r_cur * 0.35, z_crest - 0.014))
                pts.append((x_center + x_off, y_cur,                z_crest))
                pts.append((x_center + x_off, y_cur - r_cur * 0.35, z_crest - 0.014))
        yl, zl, rl = logs[0]
        for s in range(7):
            a = math.pi * 0.5 + math.pi * (s / 6.0)
            pts.append((x_center + x_off - x_wave_amp * math.sin(a), yl + math.cos(a) * (rl + r_rope * 0.65), zl + math.sin(a) * (rl + r_rope * 0.65)))
        for idx in range(1, len(logs)):
            y_prev, z_prev, r_prev = logs[idx - 1]
            y_cur,  z_cur,  r_cur  = logs[idx]
            y_val = 0.5 * (y_prev + y_cur)
            z_val = min(z_prev - r_prev, z_cur - r_cur) + 0.055
            pts.append((x_center + x_off * 0.85, y_val, z_val))
            if idx < len(logs) - 1:
                pts.append((x_center + x_off, y_cur, z_cur - r_cur - r_rope * 0.65))
        return pts

    for turn_i, dx in enumerate((-0.034, 0.0, 0.034)):
        sweep_rope_tube(bm, build_contour(dx, 0.011 if turn_i != 1 else -0.009), radius=r_rope, n_rad=7, mat_idx=mat_idx, closed=True, uv_repeat_per_m=4.6)

    # Tight frapping collars cinched right in the valleys between logs!
    for idx in range(len(logs) - 1):
        y_a, z_a, r_a = logs[idx]; y_b, z_b, r_b = logs[idx + 1]
        y_mid = 0.5 * (y_a + y_b)
        z_top = max(z_a + r_a, z_b + r_b) - 0.04
        if batten_top_z is not None: z_top = max(z_top, batten_top_z + 0.015)
        frap_pts = [(x_center + math.cos(math.tau*s/10)*0.068, y_mid + math.sin(math.tau*s/10)*0.042, z_top + math.sin(math.tau*s/10)*0.020) for s in range(10)]
        sweep_rope_tube(bm, frap_pts, radius=0.015, n_rad=6, mat_idx=mat_idx, closed=True, uv_repeat_per_m=5.5)

    # Short tucked knot tail resting naturally along the first log curve
    y_k, z_k, r_k = logs[0]
    tail = [
        (x_center + 0.04, y_k + 0.03, z_k + r_k + 0.020),
        (x_center + 0.10, y_k - 0.01, z_k + r_k + 0.010),
        (x_center + 0.16, y_k - 0.06, z_k + r_k - 0.012),
        (x_center + 0.21, y_k - 0.11, z_k + r_k - 0.038),
    ]
    sweep_rope_tube(bm, tail, radius=0.016, n_rad=6, mat_idx=mat_idx, closed=False, uv_repeat_per_m=5.0)

def add_river_log(bm, x_len, y_off, z_off, r_left, r_right, bend_y, bend_z, seed, mat_bark, mat_wet, mat_cut, flatten_top=False):
    rng = random.Random(seed)
    n_len, n_rad = 8, 12
    rings = []
    uv_l = bm.loops.layers.uv.verify()
    for i in range(n_len + 1):
        t = i / n_len
        px = -x_len * 0.5 + x_len * t
        cy = y_off + math.sin(t * math.pi) * bend_y
        cz = z_off + math.sin(t * math.pi) * bend_z
        rad = r_left * (1.0 - t) + r_right * t
        ring = []
        for k in range(n_rad):
            ang = math.tau * k / n_rad
            wob = 1.0 + 0.05 * math.sin(ang * 3.0 + i * 1.1 + seed) + 0.035 * math.cos(ang * 2.0 - i * 0.8)
            dy, dz = math.cos(ang) * rad * wob, math.sin(ang) * rad * wob
            if flatten_top and dz > rad * 0.76: dz = rad * 0.76
            ring.append(bm.verts.new((px, cy + dy, cz + dz)))
        rings.append(ring)

    # Seamless Mango bark grain flows along V -> map U = around log, V = along log length X!
    for i in range(n_len):
        for k in range(n_rad):
            kn = (k + 1) % n_rad
            f = bm.faces.new([rings[i][k], rings[i+1][k], rings[i+1][kn], rings[i][kn]])
            f.smooth = True
            avg_z = sum(v.co.z for v in f.verts) * 0.25
            f.material_index = mat_wet if avg_z < -0.02 else mat_bark
            v0, v1 = (i / n_len) * 1.6, ((i + 1) / n_len) * 1.6
            u0, u1 = (k / n_rad) * 1.0, ((k + 1) / n_rad) * 1.0
            for l, uv in zip(f.loops, [(u0, v0), (u0, v1), (u1, v1), (u1, v0)]): l[uv_l].uv = uv

    c_l = bm.verts.new((-x_len * 0.5 - 0.015, y_off, z_off))
    c_r = bm.verts.new(( x_len * 0.5 + 0.015, y_off, z_off))
    for k in range(n_rad):
        kn = (k + 1) % n_rad
        fl = bm.faces.new([c_l, rings[0][kn], rings[0][k]]); fl.material_index = mat_cut
        fr = bm.faces.new([c_r, rings[n_len][k], rings[n_len][kn]]); fr.material_index = mat_cut
        for fc in (fl, fr):
            for l in fc.loops: l[uv_l].uv = (0.5 + (l.vert.co.y - y_off)*1.6, 0.5 + (l.vert.co.z - z_off)*1.6)

    # Pruned branch knot
    kx = rng.uniform(-x_len * 0.24, x_len * 0.24)
    ky_dir = 1.0 if (seed % 2 == 0) else -1.0
    r_mid = 0.5 * (r_left + r_right)
    p0 = Vector((kx, y_off + ky_dir * r_mid * 0.72, z_off + 0.03))
    p1 = Vector((kx + 0.07, y_off + ky_dir * (r_mid + 0.11), z_off + 0.09))
    dv = p1 - p0
    q = Vector((0, 0, 1)).rotation_difference(dv.normalized())
    res = bmesh.ops.create_cone(bm, cap_ends=True, cap_tris=False, segments=8, radius1=0.060, radius2=0.040, depth=dv.length)
    bmesh.ops.transform(bm, matrix=Matrix.Translation((p0+p1)*0.5) @ q.to_matrix().to_4x4(), verts=res['verts'])
    for f in {f for v in res['verts'] for f in v.link_faces}:
        f.material_index = mat_cut if f.normal.dot(dv.normalized()) > 0.7 else mat_bark
        f.smooth = (f.material_index == mat_bark)
        for l in f.loops: l[uv_l].uv = (l.vert.co.x * 1.8, l.vert.co.y * 1.8 + l.vert.co.z * 1.8)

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
    uv_l = bm.loops.layers.uv.verify()
    for f in bm.faces:
        if f.material_index == mat_idx:
            n = f.normal; ax, ay, az = abs(n.x), abs(n.y), abs(n.z)
            for l in f.loops:
                co = l.vert.co
                l[uv_l].uv = (co.x*0.9, co.y*0.9) if az>=ax and az>=ay else ((co.y*0.9, co.z*0.9) if ax>=ay else (co.x*0.9, co.z*0.9))

def rebuild_mesh(mesh, bm, mats):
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

# 1. TidalLog_GroupA
bm = bmesh.new()
add_river_log(bm, 3.65, -0.44, -0.02, 0.22, 0.19,  0.03, 0.01, seed=11, mat_bark=0, mat_wet=1, mat_cut=2)
add_river_log(bm, 3.80,  0.00,  0.00, 0.25, 0.23, -0.02, 0.02, seed=12, mat_bark=0, mat_wet=1, mat_cut=2, flatten_top=True)
add_river_log(bm, 3.55,  0.44, -0.03, 0.20, 0.22,  0.02, 0.01, seed=13, mat_bark=0, mat_wet=1, mat_cut=2)
for bx in (-1.12, 1.12):
    add_box(bm, (bx, 0.0, 0.220), (0.11, 1.04, 0.040), mat_idx=4, bevel=0.008)
    add_wrapped_raft_lashing(bm, bx, [(-0.44, -0.02, 0.205), (0.00, 0.00, 0.235), (0.44, -0.03, 0.21)], mat_idx=3, batten_top_z=0.240)
rebuild_mesh(bpy.data.meshes["TidalLog_GroupA"], bm, [mat_bark_real, mat_bark_wet, mat_cut_wood, mat_rope, mat_sal])

# 2. TidalLog_GroupB
bm = bmesh.new()
add_river_log(bm, 3.45, -0.30, -0.01, 0.25, 0.23, -0.03, 0.01, seed=21, mat_bark=0, mat_wet=1, mat_cut=2)
add_river_log(bm, 3.55,  0.24,  0.00, 0.24, 0.26,  0.02, 0.01, seed=22, mat_bark=0, mat_wet=1, mat_cut=2)
res = bmesh.ops.create_cone(bm, cap_ends=True, cap_tris=False, segments=10, radius1=0.062, radius2=0.058, depth=3.40)
bmesh.ops.transform(bm, matrix=Matrix.Translation((0.0, 0.56, 0.02)) @ Euler((0, math.pi/2, 0), 'XYZ').to_matrix().to_4x4(), verts=res['verts'])
uv_l = bm.loops.layers.uv.verify()
for f in {f for v in res['verts'] for f in v.link_faces}:
    f.material_index = 5; f.smooth = True
    for l in f.loops: l[uv_l].uv = (l.vert.co.x*0.8, l.vert.co.z*2.5)
for nx_p in (-1.0, 0.0, 1.0):
    resn = bmesh.ops.create_cone(bm, cap_ends=True, cap_tris=False, segments=10, radius1=0.072, radius2=0.072, depth=0.028)
    bmesh.ops.transform(bm, matrix=Matrix.Translation((nx_p, 0.56, 0.02)) @ Euler((0, math.pi/2, 0), 'XYZ').to_matrix().to_4x4(), verts=resn['verts'])
    for f in {f for v in resn['verts'] for f in v.link_faces}:
        f.material_index = 2
        for l in f.loops: l[uv_l].uv = (l.vert.co.x*1.5, l.vert.co.z*1.5)
for px in (-0.82, 0.0, 0.82):
    add_box(bm, (px, -0.02, 0.252), (0.56, 0.94, 0.050), mat_idx=4, rot_euler=(0, 0, px*0.04), bevel=0.009)
for bx in (-1.18, 1.18):
    add_wrapped_raft_lashing(bm, bx, [(-0.30, -0.01, 0.24), (0.24, 0.00, 0.25), (0.56, 0.02, 0.065)], mat_idx=3)
rebuild_mesh(bpy.data.meshes["TidalLog_GroupB"], bm, [mat_bark_real, mat_bark_wet, mat_cut_wood, mat_rope, mat_plank, mat_bamboo])

# 3. TidalLog_GroupC
bm = bmesh.new()
add_river_log(bm, 3.85,  0.00,  0.00, 0.34, 0.31,  0.04, 0.01, seed=31, mat_bark=0, mat_wet=1, mat_cut=2, flatten_top=True)
add_river_log(bm, 3.30, -0.48, -0.05, 0.16, 0.15, -0.02, 0.00, seed=32, mat_bark=0, mat_wet=1, mat_cut=2)
add_river_log(bm, 3.35,  0.48, -0.05, 0.15, 0.17,  0.02, 0.00, seed=33, mat_bark=0, mat_wet=1, mat_cut=2)
for bx in (-1.05, 1.05):
    add_wrapped_raft_lashing(bm, bx, [(-0.48, -0.05, 0.16), (0.00, 0.00, 0.265), (0.48, -0.05, 0.16)], mat_idx=3)
rebuild_mesh(bpy.data.meshes["TidalLog_GroupC"], bm, [mat_bark_real, mat_bark_wet, mat_cut_wood, mat_rope])

# 4. TidalMooring_Post with real helical spiral braided rope coils!
bm = bmesh.new(); uv_l = bm.loops.layers.uv.verify()
def cyl_uv(p0, p1, r0, r1, segs, midx, uv_mode="box"):
    v0, v1 = Vector(p0), Vector(p1); dv = v1 - v0
    q = Vector((0,0,1)).rotation_difference(dv.normalized())
    res = bmesh.ops.create_cone(bm, cap_ends=True, cap_tris=False, segments=segs, radius1=r0, radius2=r1, depth=dv.length)
    bmesh.ops.transform(bm, matrix=Matrix.Translation((v0+v1)*0.5) @ q.to_matrix().to_4x4(), verts=res['verts'])
    for f in {f for v in res['verts'] for f in v.link_faces}:
        f.material_index = midx; f.smooth = (abs(f.normal.z) < 0.7)
        for l in f.loops:
            if uv_mode == "hazard":
                l[uv_l].uv = (math.atan2(l.vert.co.y, l.vert.co.x + 1.65) / math.pi, l.vert.co.z * 2.5)
            else:
                l[uv_l].uv = (l.vert.co.x*1.1 + l.vert.co.y*1.1, l.vert.co.z*1.1)

cyl_uv((-1.65, 0.0, -0.45), (-1.65, 0.0, 1.18), 0.125, 0.112, 10, 0)
cyl_uv((-1.65, 0.0,  0.72), (-1.65, 0.0, 0.96), 0.122, 0.120, 10, 2, "hazard")
cyl_uv(( 1.65, 0.0, -0.45), ( 1.65, 0.0, 0.78), 0.100, 0.092, 8,  0)
add_box(bm, (0.0, 0.0, 0.07), (2.90, 0.58, 0.09), mat_idx=3, bevel=0.012)
for bx, r_post, z0, turns in [(-1.65, 0.125, 0.44, 3.5), (1.65, 0.100, 0.38, 2.5)]:
    coil_pts = []
    n_steps = int(turns * 14)
    for s in range(n_steps + 1):
        t = s / n_steps; ang = t * turns * math.tau
        coil_pts.append((bx + math.cos(ang)*(r_post + 0.017), math.sin(ang)*(r_post + 0.017), z0 + t*turns*0.042))
    ang_e = turns * math.tau
    coil_pts.append((bx + math.cos(ang_e+0.25)*(r_post+0.024), math.sin(ang_e+0.25)*(r_post+0.024), z0+turns*0.042-0.06))
    coil_pts.append((bx + math.cos(ang_e+0.35)*(r_post+0.032), math.sin(ang_e+0.35)*(r_post+0.032), z0+turns*0.042-0.16))
    sweep_rope_tube(bm, coil_pts, radius=0.020, n_rad=7, mat_idx=1, closed=False, uv_repeat_per_m=4.5)
rebuild_mesh(bpy.data.meshes["TidalMooring_Post"], bm, [mat_sal, mat_rope, mat_hazard, mat_plank])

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

vl_lib = bpy.context.view_layer.layer_collection.children["Logs_Parts_Library"]
vl_lib.exclude = False
for part_name in ("TidalLog_GroupA", "TidalLog_GroupB", "TidalLog_GroupC", "TidalMooring_Post"):
    bpy.ops.object.select_all(action='DESELECT')
    obj = bpy.data.objects[f"LIB_{part_name}"]
    obj.name = part_name; obj.select_set(True); bpy.context.view_layer.objects.active = obj
    glb_p = os.path.join(RV, "Parts", f"{part_name}.glb")
    gltf_p = os.path.join(RV, "GodotKit", "Parts", f"{part_name}.gltf")
    bpy.ops.export_scene.gltf(filepath=glb_p, export_format='GLB', use_selection=True, export_yup=True, export_apply=True, export_texcoords=True, export_normals=True, export_tangents=True, export_materials='EXPORT', export_animations=False)
    obj.name = f"LIB_{part_name}"
    patch_and_share(glb_p, gltf_p)
vl_lib.exclude = True

col_logs = bpy.data.collections["E_TidalLogs"]
col_obj  = bpy.data.objects["E_TidalLogs-colonly"]
bpy.ops.object.select_all(action='DESELECT')
col_obj.hide_viewport = False
for o in col_logs.objects: o.select_set(True)
bpy.context.view_layer.objects.active = bpy.data.objects["E_TidalLogs"]
glb_e = os.path.join(RV, "Buildings", "E_TidalLogs.glb")
gltf_e = os.path.join(RV, "GodotKit", "Buildings", "E_TidalLogs.gltf")
bpy.ops.export_scene.gltf(filepath=glb_e, export_format='GLB', use_selection=True, export_yup=True, export_apply=False, export_texcoords=True, export_normals=True, export_tangents=True, export_materials='EXPORT', export_animations=True, export_animation_mode='NLA_TRACKS')
col_obj.hide_viewport = True
bpy.ops.object.select_all(action='DESELECT')
patch_and_share(glb_e, gltf_e)

bpy.ops.file.pack_all()
bpy.ops.wm.save_as_mainfile(filepath=os.path.join(RV, "Buildings", "E_TidalLogs.blend"), compress=True)

# Render Close-up + Hero 3/4 + Drifting Cycles previews!
scene = bpy.context.scene; cam = bpy.data.objects["Camera"]
scene.camera = cam; scene.render.engine = 'CYCLES'; scene.cycles.samples = 48; scene.cycles.use_denoising = True
scene.render.resolution_x = 1280; scene.render.resolution_y = 800

for o in col_logs.objects:
    if o.animation_data:
        for t in o.animation_data.nla_tracks: t.mute = (t.name == "Tidal_DriftAway")
scene.frame_set(1)

cam.location = (-2.6, -11.4, 2.05)
cam.rotation_euler = (Vector((0.0, -7.2, 0.15)) - cam.location).to_track_quat('-Z', 'Y').to_euler()
cam.data.lens = 40
scene.render.filepath = os.path.join(RV, "Previews", "E_TidalLogs_Close.png")
bpy.ops.render.render(write_still=True)

cam.location = (-10.5, -14.8, 5.2)
cam.rotation_euler = (Vector((0.2, -0.5, 0.0)) - cam.location).to_track_quat('-Z', 'Y').to_euler()
cam.data.lens = 35
scene.render.filepath = os.path.join(RV, "Previews", "E_TidalLogs.png")
bpy.ops.render.render(write_still=True)

for o in col_logs.objects:
    if o.animation_data:
        for t in o.animation_data.nla_tracks: t.mute = (t.name == "Tidal_Bob")
scene.frame_set(68)
cam.location = (-10.5, -15.5, 6.2)
cam.rotation_euler = (Vector((3.2, 0.0, 0.0)) - cam.location).to_track_quat('-Z', 'Y').to_euler()
cam.data.lens = 32
scene.render.filepath = os.path.join(RV, "Previews", "E_TidalLogs_Drifting.png")
bpy.ops.render.render(write_still=True)

for o in col_logs.objects:
    if o.animation_data:
        for t in o.animation_data.nla_tracks: t.mute = False
scene.frame_set(1)
bpy.ops.wm.save_as_mainfile(filepath=os.path.join(RV, "Buildings", "E_TidalLogs.blend"), compress=True)
vis_objs = [o for o in col_logs.objects if o.type == 'MESH' and not o.hide_render]
print("E_TIDALLOGS_UPGRADE_DONE tris =", sum(sum(len(p.vertices)-2 for p in o.data.polygons) for o in vis_objs))
