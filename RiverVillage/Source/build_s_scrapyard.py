import bpy, bmesh, math, os, json, struct
from mathutils import Vector, Matrix, Euler

RV = r"E:\0_CorruptionSimulator\RiverVillage"
TEX_DIR = os.path.join(RV, "Textures")
GODOT_TEX = os.path.join(RV, "GodotKit", "Textures")

# ==============================================================================
# Helper: Load Texture, Create PBR Material, Mesh Builders, Swept Braided Ropes
# ==============================================================================
def load_tex(fname, is_normal=False):
    path = os.path.join(TEX_DIR, fname)
    for img in bpy.data.images:
        if os.path.basename(img.filepath).lower() == fname.lower() or img.name.lower() == fname.lower():
            img.filepath = path; img.reload(); img.name = fname
            img.colorspace_settings.name = 'Non-Color' if is_normal else 'sRGB'
            return img
    img = bpy.data.images.load(path, check_existing=True)
    img.name = fname
    img.colorspace_settings.name = 'Non-Color' if is_normal else 'sRGB'
    return img

def make_pbr_mat(name, col_tex, norm_tex=None, roughness=0.55, metallic=0.0, norm_strength=1.1, tint=None):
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

def add_box(bm, cx, cy, cz, sx, sy, sz, mat_idx=0, bevel=0.0, uv_scale=1.2, rot_euler=None, front_uv=None):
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
    inv_m = m.inverted()
    for f in faces:
        f.normal_update()
        f.material_index = mat_idx
        n = f.normal
        for l in f.loops:
            p = l.vert.co
            if front_uv is not None and n.y < -0.5:
                lp = inv_m @ p
                u0, u1, v0, v1 = front_uv
                l[uv_l].uv = (u0 + (lp.x + 0.5)*(u1 - u0), v0 + (lp.z + 0.5)*(v1 - v0))
            elif abs(n.z) > 0.7: l[uv_l].uv = (p.x * uv_scale, p.y * uv_scale)
            elif abs(n.x) > 0.7: l[uv_l].uv = (p.y * uv_scale, p.z * uv_scale)
            else:                l[uv_l].uv = (p.x * uv_scale, p.z * uv_scale)
    return faces

def add_cyl(bm, cx, cy, cz, r1, r2, depth, segs=16, mat_idx=0, rot_euler=(0,0,0), uv_scale=1.2, smooth=True):
    m = Matrix.Translation((cx, cy, cz)) @ Euler(rot_euler).to_matrix().to_4x4()
    ret = bmesh.ops.create_cone(bm, cap_ends=True, cap_tris=False, segments=segs, radius1=r1, radius2=r2, depth=depth, matrix=m)
    verts = ret["verts"]
    faces = list({f for v in verts for f in v.link_faces})
    uv_l = bm.loops.layers.uv.verify()
    inv_m = m.inverted()
    for f in faces:
        f.material_index = mat_idx; f.smooth = smooth
        for l in f.loops:
            lp = inv_m @ l.vert.co
            if abs(lp.z) >= depth * 0.495 and len(f.verts) >= 5:
                l[uv_l].uv = (lp.x * uv_scale * 2.0, lp.y * uv_scale * 2.0)
            else:
                ang = (math.atan2(lp.y, lp.x) / math.tau) % 1.0
                l[uv_l].uv = (ang * max(r1, r2) * math.tau * uv_scale, (lp.z + depth*0.5) * uv_scale)
    return faces

def add_hollow_pipe(bm, cx, cy, cz, r_out, r_in, length, segs=20, mat_out=0, mat_in=1, rot_euler=(0,0,0), uv_scale=0.85):
    """Build a true thick-walled hollow pipe along local Y (rotated by rot_euler) with clean cylindrical UVs."""
    m = Matrix.Translation((cx, cy, cz)) @ Euler(rot_euler).to_matrix().to_4x4()
    uv_l = bm.loops.layers.uv.verify()
    y0, y1 = -length * 0.5, length * 0.5
    o0, o1, i0, i1 = [], [], [], []
    for k in range(segs):
        a = math.tau * k / segs
        ca, sa = math.cos(a), math.sin(a)
        o0.append(bm.verts.new(m @ Vector((ca*r_out, y0, sa*r_out))))
        o1.append(bm.verts.new(m @ Vector((ca*r_out, y1, sa*r_out))))
        i0.append(bm.verts.new(m @ Vector((ca*r_in,  y0, sa*r_in))))
        i1.append(bm.verts.new(m @ Vector((ca*r_in,  y1, sa*r_in))))
    circ_out = math.tau * r_out * uv_scale
    circ_in  = math.tau * r_in * uv_scale
    v_len    = length * uv_scale
    for k in range(segs):
        kn = (k + 1) % segs
        u0_o, u1_o = (k / segs) * circ_out, ((k + 1) / segs) * circ_out
        u0_i, u1_i = (k / segs) * circ_in,  ((k + 1) / segs) * circ_in
        # Outer shell (normal outward)
        fo = bm.faces.new([o0[k], o0[kn], o1[kn], o1[k]])
        fo.material_index = mat_out; fo.smooth = True
        for l, uv in zip(fo.loops, [(u0_o, 0.0), (u1_o, 0.0), (u1_o, v_len), (u0_o, v_len)]): l[uv_l].uv = uv
        # Inner bore (normal inward!)
        fi = bm.faces.new([i0[kn], i0[k], i1[k], i1[kn]])
        fi.material_index = mat_in; fi.smooth = True
        for l, uv in zip(fi.loops, [(u1_i, 0.0), (u0_i, 0.0), (u0_i, v_len), (u1_i, v_len)]): l[uv_l].uv = uv
        # Front cut rim (y0, normal -Y)
        fr0 = bm.faces.new([o0[kn], o0[k], i0[k], i0[kn]])
        fr0.material_index = mat_out; fr0.smooth = False
        for l, uv in zip(fr0.loops, [(u1_o, 0.0), (u0_o, 0.0), (u0_o, 0.08), (u1_o, 0.08)]): l[uv_l].uv = uv
        # Rear cut rim (y1, normal +Y)
        fr1 = bm.faces.new([o1[k], o1[kn], i1[kn], i1[k]])
        fr1.material_index = mat_out; fr1.smooth = False
        for l, uv in zip(fr1.loops, [(u0_o, 0.0), (u1_o, 0.0), (u1_o, 0.08), (u0_o, 0.08)]): l[uv_l].uv = uv

def sweep_rope_tube(bm, pts, radius=0.012, n_rad=7, mat_idx=0, closed=False, uv_repeat_per_m=4.5, braided_wobble=True):
    pvecs = [Vector(p) for p in pts]; n_pts = len(pvecs)
    if n_pts < 2: return
    uv_l = bm.loops.layers.uv.verify()
    tangents = []
    for i in range(n_pts):
        if closed: t = pvecs[(i+1)%n_pts] - pvecs[(i-1)%n_pts]
        elif i == 0: t = pvecs[1] - pvecs[0]
        elif i == n_pts - 1: t = pvecs[-1] - pvecs[-2]
        else: t = pvecs[i+1] - pvecs[i-1]
        tangents.append(t.normalized() if t.length > 1e-6 else Vector((0,0,1)))
    t0 = tangents[0]
    ref = Vector((1,0,0)) if abs(t0.x) < 0.85 else Vector((0,1,0))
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
            wob = (1.0 + 0.06 * math.cos(3.0 * ang + arc_lens[i] * uv_repeat_per_m * 4.0 * math.tau)) if braided_wobble else 1.0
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
            for l, uv in zip(f.loops, [(u0, k/n_rad), (u1, k/n_rad), (u1, (k+1)/n_rad), (u0, (k+1)/n_rad)]):
                l[uv_l].uv = uv
    if not closed:
        c0 = bm.verts.new(pvecs[0]); c1 = bm.verts.new(pvecs[-1])
        for k in range(n_rad):
            kn = (k + 1) % n_rad
            f0 = bm.faces.new([c0, rings[0][kn], rings[0][k]]); f0.material_index = mat_idx
            f1 = bm.faces.new([c1, rings[-1][k], rings[-1][kn]]); f1.material_index = mat_idx
            for fc in (f0, f1):
                for idx_l, l in enumerate(fc.loops):
                    a = math.tau * idx_l / 3.0
                    l[uv_l].uv = (0.5 + 0.12*math.cos(a), 0.5 + 0.12*math.sin(a))

def finalize_mesh(mesh, bm, mats):
    mesh.materials.clear()
    for m in mats: mesh.materials.append(m)
    ngons = [f for f in bm.faces if len(f.verts) > 4]
    if ngons: bmesh.ops.triangulate(bm, faces=ngons)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    uv_l = bm.loops.layers.uv.verify()
    for f in bm.faces:
        ls = list(f.loops); u0 = ls[0][uv_l].uv
        if any(abs((ls[i][uv_l].uv.x-u0.x)*(ls[i+1][uv_l].uv.y-u0.y)-(ls[i+1][uv_l].uv.x-u0.x)*(ls[i][uv_l].uv.y-u0.y)) < 1e-9 for i in range(1, len(ls)-1)):
            for idx_l, l in enumerate(ls):
                a = math.tau * idx_l / max(len(ls), 3)
                l[uv_l].uv = (0.5 + 0.08*math.cos(a), 0.5 + 0.08*math.sin(a))
    bm.to_mesh(mesh); bm.free(); mesh.update()

# ==============================================================================
# 1. Start from D_Depot.blend Modular Frame -> Convert Cleanly into S_ScrapYard!
# ==============================================================================
col_d = bpy.data.collections["D_Depot"]
col_d.name = "S_ScrapYard"
col_lib = bpy.data.collections["Depot_Parts_Library"]
col_lib.name = "Scrap_Parts_Library"

root = bpy.data.objects["D_Depot"]
root.name = "S_ScrapYard"

# Remove Depot-only equipment & machinery while preserving the EXACT 8x6m architectural frame + rear door + tally desk!
remove_prefixes = (
    "HoistBeam", "HoistHook", "ConcreteMixer", "Mixer_DrumTiltPivot",
    "DepotRack", "BambooBundle", "PaintBucket", "CementSack",
    "BrickStack", "HollowBrickStack", "SandHeap", "Shovel",
    "DepotSign_Bangla", "D_Depot-colonly", "WoodPallet", "RodBundle",
    "Crate_PaintStand"
)
for o in list(col_d.objects):
    if any(o.name.startswith(p) for p in remove_prefixes):
        bpy.data.objects.remove(o, do_unlink=True)

# Clean all actions & NLA tracks so we build fresh clean NLA_TRACKS for Scale_Weigh + Open_Rear
for o in bpy.data.objects:
    if o.animation_data: o.animation_data_clear()
for act in list(bpy.data.actions):
    bpy.data.actions.remove(act)

# ==============================================================================
# 2. Build Pinpoint-Perfection Scrap Yard PBR Materials (ALL with Albedo + Normal!)
# ==============================================================================
# Swap Depot's bright Mango-Honey plaster walls to gritty weathered chalk-ochre industrial plaster for Scrap Yard!
mat_honey = bpy.data.materials.get("Honey")
if mat_honey and mat_honey.use_nodes:
    mat_honey.name = "ScrapWallPlaster"
    mat_honey.diffuse_color = (0.74, 0.70, 0.62, 1.0)
    for n in mat_honey.node_tree.nodes:
        if n.type == 'MIX' and n.data_type == 'RGBA':
            n.inputs["B"].default_value = (0.74, 0.70, 0.62, 1.0)

mat_rust       = make_pbr_mat("ScrapRustMat", "ScrapRust_Color.png", "ScrapRust_Normal.png",
                              roughness=0.66, metallic=0.58, norm_strength=0.92)
mat_pipe_inner = make_pbr_mat("ScrapPipeInnerMat", "ScrapRust_Color.png", "ScrapRust_Normal.png",
                              roughness=0.92, metallic=0.35, norm_strength=1.10, tint=(0.14, 0.12, 0.11))
mat_brass      = make_pbr_mat("ScrapBrassMat", "ScrapBrass_Color.png", "ScrapBrass_Normal.png",
                              roughness=0.34, metallic=0.84, norm_strength=1.05)
mat_rope       = make_pbr_mat("TwistedRopeMat", "TwistedRope_Color.png", "TwistedRope_Normal.png",
                              roughness=0.88, metallic=0.0, norm_strength=1.30)
mat_sign       = make_pbr_mat("ScrapSignMat", "ScrapSign.png", "TinNormal.png",
                              roughness=0.52, metallic=0.18, norm_strength=0.35)
mat_sal        = bpy.data.materials["Sal"]
mat_iron       = bpy.data.materials["Iron"]
mat_steel      = bpy.data.materials["Steel"]

# ==============================================================================
# 3. Build 6 New Reusable Scrap Yard Parts into Scrap_Parts_Library!
# ==============================================================================
def make_lib_part(part_name, bm, mats):
    mesh = bpy.data.meshes.get(part_name) or bpy.data.meshes.new(part_name)
    finalize_mesh(mesh, bm, mats)
    lib_name = f"LIB_{part_name}"
    obj = bpy.data.objects.get(lib_name)
    if not obj:
        obj = bpy.data.objects.new(lib_name, mesh)
        col_lib.objects.link(obj)
    else:
        obj.data = mesh
    return mesh

# --- PART 1: ScrapScale_Frame (Overhead riveted iron mounting frame + brass calibration arch!) ---
# Origin at (0,0,0) = underside of central roof tie/truss beam (placed at world (0.0, -2.05, 3.12))
# Fulcrum clevis sits at Z = -0.36 (world Z = 2.76m)
bm = bmesh.new()
# Top clamp saddle straddling overhead timber beam
add_box(bm, 0.0, 0.0, 0.04, 1.38, 0.20, 0.09, mat_idx=0, bevel=0.006, uv_scale=1.2)
# Riveted clamp straps flanking beam
for sx in (-0.58, 0.0, 0.58):
    add_box(bm, sx, 0.0, 0.05, 0.08, 0.24, 0.14, mat_idx=1, bevel=0.004, uv_scale=2.0)
# Central heavy vertical forged iron suspension stem descending to fulcrum at Z=-0.36
add_box(bm, 0.0, 0.0, -0.17, 0.075, 0.075, 0.36, mat_idx=0, bevel=0.005, uv_scale=1.6)
# Twin diagonal forged iron stabilizer struts from X=+/-0.52 down to central stem
for sgn in (-1.0, 1.0):
    p0 = Vector((sgn*0.54, 0.0, 0.0)); p1 = Vector((sgn*0.03, 0.0, -0.28))
    mid = (p0 + p1)*0.5; d = p1 - p0; L = d.length
    ang_y = -math.atan2(d.z, d.x)
    add_box(bm, mid.x, 0.0, mid.z, L, 0.042, 0.042, mat_idx=0, bevel=0.003, uv_scale=1.6, rot_euler=(0, ang_y, 0))
# Twin clevis cheeks flanking fulcrum at Z=-0.36 + antique brass pivot pin!
for dy in (-0.058, 0.058):
    add_box(bm, 0.0, dy, -0.355, 0.11, 0.022, 0.11, mat_idx=0, bevel=0.004, uv_scale=2.0)
add_cyl(bm, 0.0, 0.0, -0.36, 0.024, 0.024, 0.165, segs=12, mat_idx=2, rot_euler=(math.pi/2, 0, 0))
# Curved brass balance calibration arch above fulcrum (r = 0.25m, spanning -40..+40 deg around +Z)
arch_pts = []
for i in range(13):
    a = math.radians(-42 + i * 7.0)
    arch_pts.append((math.sin(a)*0.24, -0.058, -0.36 + math.cos(a)*0.24))
sweep_rope_tube(bm, arch_pts, radius=0.011, n_rad=7, mat_idx=2, closed=False, uv_repeat_per_m=3.0, braided_wobble=False)
# Center zero-index brass notch diamond at top of arch
add_box(bm, 0.0, -0.068, -0.115, 0.026, 0.016, 0.038, mat_idx=2, bevel=0.002, uv_scale=3.0)
mesh_scale_frame = make_lib_part("ScrapScale_Frame", bm, [mat_rust, mat_iron, mat_brass])

# --- PART 2: ScrapScale_Beam (Center fulcrum pivot (0,0,0), span X=-0.92..+0.92, hooks at X=+/-0.86) ---
bm = bmesh.new()
# Center forged diamond fulcrum hub
add_box(bm, 0.0, 0.0, 0.0, 0.18, 0.082, 0.125, mat_idx=0, bevel=0.008, uv_scale=1.6)
# Twin tapered arms extending to X = -0.90 and +0.90 (thick near fulcrum, sleek toward end hooks!)
for sgn in (-1.0, 1.0):
    # Inner arm segment
    add_box(bm, sgn*0.30, 0.0, 0.0, 0.52, 0.058, 0.088, mat_idx=0, bevel=0.005, uv_scale=1.4)
    # Outer tapered arm segment
    add_box(bm, sgn*0.72, 0.0, 0.0, 0.42, 0.046, 0.064, mat_idx=0, bevel=0.004, uv_scale=1.4)
    # Decorative hammered brass reinforcing band collars at X = +/-0.48 and +/-0.86
    add_box(bm, sgn*0.48, 0.0, 0.0, 0.052, 0.068, 0.098, mat_idx=2, bevel=0.004, uv_scale=2.5)
    add_box(bm, sgn*0.86, 0.0, 0.0, 0.075, 0.064, 0.082, mat_idx=2, bevel=0.005, uv_scale=2.5)
    # Curved forged brass hanging hook descending cleanly to (sgn*0.86, 0.0, -0.04)
    hook_pts = [
        (sgn*0.86, 0.0, -0.032),
        (sgn*0.86, 0.0, -0.072),
        (sgn*0.83, 0.0, -0.092),
        (sgn*0.80, 0.0, -0.072),
    ]
    sweep_rope_tube(bm, hook_pts, radius=0.013, n_rad=8, mat_idx=2, closed=False, uv_repeat_per_m=3.0, braided_wobble=False)
# Tall brass balance pointer needle pointing up into calibration arch!
add_cyl(bm, 0.0, -0.048, 0.125, 0.014, 0.004, 0.24, segs=8, mat_idx=2)
add_box(bm, 0.0, -0.048, 0.225, 0.028, 0.012, 0.028, mat_idx=2, bevel=0.002, rot_euler=(0, math.pi/4, 0))
mesh_scale_beam = make_lib_part("ScrapScale_Beam", bm, [mat_rust, mat_iron, mat_brass])

# --- PART 3: ScrapScale_Pan (Top hook pivot (0,0,0), 3 real braided suspension ropes + hammered brass dish!) ---
bm = bmesh.new()
# Top forged brass hanging ring sitting cleanly in beam hook at (0,0,0)
ring_pts = [(math.cos(math.tau*i/16)*0.038, 0.0, -0.032 + math.sin(math.tau*i/16)*0.038) for i in range(16)]
sweep_rope_tube(bm, ring_pts, radius=0.010, n_rad=7, mat_idx=0, closed=True, uv_repeat_per_m=4.0, braided_wobble=False)
# Brass braided-knot gather collar at Z=-0.082
add_cyl(bm, 0.0, 0.0, -0.082, 0.028, 0.024, 0.042, segs=12, mat_idx=0)
# 3 real swept braided suspension ropes fanning in classic triangle down to pan rim (r=0.345m, Z=-1.02m)!
PAN_R = 0.365
RIM_Z = -1.02
for k in range(3):
    a = math.tau * k / 3.0 + math.pi / 6.0  # One rope center-back, two front-left & front-right -> crisp triangle from front!
    rx, ry = math.cos(a) * (PAN_R - 0.012), math.sin(a) * (PAN_R - 0.012)
    pts = [
        (math.cos(a)*0.016, math.sin(a)*0.016, -0.095),
        (rx * 0.35, ry * 0.35, -0.40),
        (rx * 0.70, ry * 0.70, -0.71),
        (rx, ry, RIM_Z + 0.015),
    ]
    sweep_rope_tube(bm, pts, radius=0.0125, n_rad=7, mat_idx=1, closed=False, uv_repeat_per_m=4.5, braided_wobble=True)
    # Forged iron eyelet lug + helical lashing collar where rope meets brass pan rim!
    add_cyl(bm, rx, ry, RIM_Z + 0.012, 0.020, 0.020, 0.028, segs=10, mat_idx=2)
    knot_ring = [(rx + math.cos(math.tau*s/10)*0.020, ry + math.sin(math.tau*s/10)*0.020, RIM_Z + 0.042 + (s/10.0)*0.025) for s in range(11)]
    sweep_rope_tube(bm, knot_ring, radius=0.009, n_rad=6, mat_idx=1, closed=False, uv_repeat_per_m=5.5, braided_wobble=True)

# Turned & hand-hammered concave bazaar brass weighing pan (24 segments, rolled bead rim + dished belly!)
segs = 24
# Profile (radius, z) from outer lip -> rolled bead -> inner dish wall -> inner flat bottom -> outer underside back to lip!
prof = [
    (PAN_R + 0.018, RIM_Z + 0.008),
    (PAN_R + 0.022, RIM_Z - 0.008),
    (PAN_R - 0.015, RIM_Z - 0.052),
    (PAN_R * 0.72,  RIM_Z - 0.118),
    (PAN_R * 0.34,  RIM_Z - 0.136),
    (0.012,         RIM_Z - 0.138), # outer bottom center ring (non-zero for clean UVs)
    (0.012,         RIM_Z - 0.118), # inner bottom center ring
    (PAN_R * 0.34,  RIM_Z - 0.116),
    (PAN_R * 0.70,  RIM_Z - 0.098),
    (PAN_R - 0.024, RIM_Z - 0.036),
    (PAN_R - 0.004, RIM_Z + 0.010),
]
uv_l = bm.loops.layers.uv.verify()
p_rings = []
for r_p, z_p in prof:
    ring = []
    for s in range(segs):
        a = math.tau * s / segs
        ring.append(bm.verts.new((math.cos(a)*r_p, math.sin(a)*r_p, z_p)))
    p_rings.append(ring)
n_pr = len(prof)
for p_i in range(n_pr):
    p_next = (p_i + 1) % n_pr
    v0 = p_i / n_pr * 2.0
    v1 = (p_i + 1) / n_pr * 2.0
    for s in range(segs):
        sn = (s + 1) % segs
        f = bm.faces.new([p_rings[p_i][s], p_rings[p_i][sn], p_rings[p_next][sn], p_rings[p_next][s]])
        f.material_index = 0; f.smooth = True
        u0 = (s / segs) * 2.0; u1 = ((s + 1) / segs) * 2.0
        for l, uv in zip(f.loops, [(u0, v0), (u1, v0), (u1, v1), (u0, v1)]): l[uv_l].uv = uv
# Close tiny center discs on top and bottom cleanly
for r_idx, flip in [(5, True), (6, False)]:
    c_v = bm.verts.new((0.0, 0.0, prof[r_idx][1]))
    for s in range(segs):
        sn = (s + 1) % segs
        vs = [c_v, p_rings[r_idx][sn], p_rings[r_idx][s]] if flip else [c_v, p_rings[r_idx][s], p_rings[r_idx][sn]]
        f = bm.faces.new(vs); f.material_index = 0; f.smooth = True
        for idx_l, l in enumerate(f.loops):
            a = math.tau * idx_l / 3.0
            l[uv_l].uv = (0.5 + 0.08*math.cos(a), 0.5 + 0.08*math.sin(a))

mesh_scale_pan = make_lib_part("ScrapScale_Pan", bm, [mat_brass, mat_rope, mat_rust])

# --- PART 4: ScrapPipe_Pile (6 thick hollow rusted iron pipes in 3-2-1 pyramid on timber sleepers + rope tie!) ---
# Origin at (0,0,0) = floor center under pile; pipes run along Y so hollow round bores face -Y street!
bm = bmesh.new()
# Two heavy Sal timber sleeper beams + triangular chock blocks stopping outer pipes from rolling
for sy in (-0.54, 0.54):
    add_box(bm, 0.0, sy, 0.045, 1.34, 0.13, 0.09, mat_idx=2, bevel=0.008, uv_scale=1.2)
    for sx in (-0.58, 0.58):
        add_box(bm, sx, sy, 0.115, 0.12, 0.11, 0.075, mat_idx=2, bevel=0.005, uv_scale=1.4, rot_euler=(0, sx*0.35, 0))

R_OUT = 0.162; R_IN = 0.128; Z_BASE = 0.090 + R_OUT
DX = R_OUT * 2.04
DZ = R_OUT * 1.78
# 6 thick hollow rusted pipes (3 bottom + 2 middle + 1 top) with realistic hacksaw length variation!
pipes_spec = [
    (-DX,      0.04, Z_BASE,         1.58, 0.00, 0.00),
    ( 0.0,    -0.05, Z_BASE,         1.70, 0.00, 0.015),
    ( DX,      0.02, Z_BASE,         1.52, 0.00, -0.015),
    (-DX*0.5, -0.02, Z_BASE + DZ,    1.64, 0.00, 0.01),
    ( DX*0.5,  0.06, Z_BASE + DZ,    1.50, 0.00, -0.01),
    ( 0.0,    -0.03, Z_BASE + 2*DZ,  1.62, 0.00, 0.005),
]
for px, py, pz, plen, rx, rz in pipes_spec:
    add_hollow_pipe(bm, px, py, pz, R_OUT, R_IN, plen, segs=22, mat_out=0, mat_in=1, rot_euler=(rx, 0.0, rz), uv_scale=0.95)

# Two real swept braided lashing loops hugging the curved pyramid contour cleanly at Y = -0.32 and +0.32!
for ly in (-0.32, 0.32):
    # Trace exact tangent envelope around the 3-2-1 pipe pyramid!
    contour = [
        (-DX - R_OUT*1.02, ly, Z_BASE - 0.04),
        (-DX - R_OUT*0.92, ly, Z_BASE + R_OUT*0.55),
        (-DX*0.5 - R_OUT*0.86, ly, Z_BASE + DZ + R_OUT*0.48),
        (-R_OUT*0.85, ly, Z_BASE + 2*DZ + R_OUT*0.62),
        ( 0.0, ly, Z_BASE + 2*DZ + R_OUT*1.06),
        ( R_OUT*0.85, ly, Z_BASE + 2*DZ + R_OUT*0.62),
        ( DX*0.5 + R_OUT*0.86, ly, Z_BASE + DZ + R_OUT*0.48),
        ( DX + R_OUT*0.92, ly, Z_BASE + R_OUT*0.55),
        ( DX + R_OUT*1.02, ly, Z_BASE - 0.04),
        ( DX + R_OUT*0.55, ly, 0.095),
        ( 0.0, ly, 0.092),
        (-DX - R_OUT*0.55, ly, 0.095),
    ]
    sweep_rope_tube(bm, contour, radius=0.017, n_rad=7, mat_idx=3, closed=True, uv_repeat_per_m=4.2, braided_wobble=True)
mesh_pipe_pile = make_lib_part("ScrapPipe_Pile", bm, [mat_rust, mat_pipe_inner, mat_sal, mat_rope])

# --- PART 5: ScrapChute (Sloped riveted galvanized-and-rusted sorting chute + scrap iron catch bin!) ---
# Origin at (0,0,0) = floor under center of chute; slopes from high back (+X=+0.82, Z=1.36) down to catch bin (-X=-0.52, Z=0.0..0.52)!
bm = bmesh.new()
# Heavy Sal timber & riveted iron A-frame legs supporting the upper hopper end
for sy in (-0.42, 0.42):
    add_box(bm, 0.72, sy, 0.68, 0.095, 0.095, 1.36, mat_idx=1, bevel=0.006, uv_scale=1.2)
    add_box(bm, 0.05, sy, 0.42, 0.090, 0.090, 0.84, mat_idx=1, bevel=0.006, uv_scale=1.2)
    # Longitudinal timber stringer connecting front and rear legs
    add_box(bm, 0.38, sy, 0.36, 0.68, 0.070, 0.075, mat_idx=1, bevel=0.004, uv_scale=1.2)
add_box(bm, 0.72, 0.0, 0.45, 0.08, 0.88, 0.08, mat_idx=1, bevel=0.004, uv_scale=1.2)

# Sloped riveted sheet-metal trough bed & flared side walls (pitch 28 deg downward toward -X bin!)
pitch = math.radians(-27.0)
chute_c = Vector((0.36, 0.0, 0.96))
# Chute bottom plate
add_box(bm, chute_c.x, 0.0, chute_c.z, 1.38, 0.82, 0.036, mat_idx=0, bevel=0.004, uv_scale=1.0, rot_euler=(0, pitch, 0))
# Raised riveted side containment walls
for sy in (-0.42, 0.42):
    add_box(bm, chute_c.x + 0.06, sy, chute_c.z + 0.125, 1.38, 0.036, 0.25, mat_idx=0, bevel=0.004, uv_scale=1.0, rot_euler=(0, pitch, 0))
# High rear hopper backstop lip
add_box(bm, 0.96, 0.0, 1.36, 0.04, 0.86, 0.28, mat_idx=0, bevel=0.004, uv_scale=1.0)

# Heavy riveted scrap iron catch bin at the lower end (X: -0.82..-0.10, Y: -0.52..+0.52, Z: 0.0..0.54)
add_box(bm, -0.46, 0.0, 0.035, 0.74, 1.04, 0.07, mat_idx=0, bevel=0.004, uv_scale=1.0)
add_box(bm, -0.81, 0.0, 0.28, 0.045, 1.04, 0.54, mat_idx=0, bevel=0.004, uv_scale=1.0)
add_box(bm, -0.11, 0.0, 0.24, 0.045, 1.04, 0.46, mat_idx=0, bevel=0.004, uv_scale=1.0)
for sy in (-0.50, 0.50):
    add_box(bm, -0.46, sy, 0.28, 0.74, 0.045, 0.54, mat_idx=0, bevel=0.004, uv_scale=1.0)
# Corner angle-iron framing posts on catch bin
for bx in (-0.81, -0.11):
    for by in (-0.50, 0.50):
        add_box(bm, bx, by, 0.28, 0.068, 0.068, 0.56, mat_idx=2, bevel=0.004, uv_scale=2.0)

# Jumbled cut scrap iron bars, short hollow pipe stubs, and brass valves inside the catch bin & sliding down the chute!
scraps = [
    (-0.48, -0.22, 0.16, 0.052, 0.038, 0.42, (0.3, 1.1, 0.4)),
    (-0.34,  0.14, 0.18, 0.048, 0.034, 0.38, (-0.2, 1.4, -0.6)),
    (-0.56,  0.20, 0.22, 0.056, 0.042, 0.46, (0.4, 1.2, 0.9)),
    ( 0.22, -0.12, 0.96, 0.044, 0.032, 0.36, (0.2, 1.1, 0.25)),
    ( 0.48,  0.16, 1.08, 0.048, 0.036, 0.40, (-0.1, 1.0, -0.35)),
]
for sx, sy, sz, r_o, r_i, sl, rot in scraps:
    add_hollow_pipe(bm, sx, sy, sz, r_o, r_i, sl, segs=12, mat_out=0, mat_in=3, rot_euler=rot, uv_scale=1.4)
# Scattered chopped rebar iron stubs & brass fittings on top of the scrap pile
for rx, ry, rz, ang in [(-0.42, -0.02, 0.24, 0.4), (-0.52, -0.18, 0.28, -0.7), (-0.30, 0.26, 0.22, 1.1), (0.04, 0.08, 0.86, 0.2)]:
    add_cyl(bm, rx, ry, rz, 0.014, 0.014, 0.52, segs=8, mat_idx=2, rot_euler=(math.pi/2, 0.25, ang))
add_cyl(bm, -0.44, 0.05, 0.28, 0.055, 0.048, 0.09, segs=12, mat_idx=4, rot_euler=(0.4, 0.2, 0.5))

mesh_scrap_chute = make_lib_part("ScrapChute", bm, [mat_rust, mat_sal, mat_iron, mat_pipe_inner, mat_brass])

# --- PART 6: ScrapSign_Bangla (Sleek weathered Bengali tin signboard cleanly tucked under front eaves tie, ZERO roof poke-through!) ---
bm = bmesh.new()
# Riveted rusted-iron backing frame (1.76 x 0.62 x 0.052 m, facing -Y)
add_box(bm, 0.0, 0.012, 0.0, 1.76, 0.052, 0.62, mat_idx=0, bevel=0.008, uv_scale=0.8)
# Crisp UV-mapped signboard front face [0..1]x[0..1] displaying ScrapSign.png!
add_box(bm, 0.0, -0.018, 0.0, 1.68, 0.012, 0.56, mat_idx=1, bevel=0.002, front_uv=(0.0, 1.0, 0.0, 1.0))
# Twin iron L-brackets clamping cleanly into the UNDERSIDE of the front eaves tie beam (top at Z=+0.39, world Z=3.10 < 3.19 tie!)
for bx in (-0.64, 0.64):
    add_box(bm, bx, 0.06, 0.34, 0.048, 0.14, 0.10, mat_idx=2, bevel=0.003, uv_scale=2.0)
mesh_scrap_sign = make_lib_part("ScrapSign_Bangla", bm, [mat_rust, mat_sign, mat_iron])

# ==============================================================================
# 4. Assemble S_ScrapYard Scene Cleanly (Unobstructed 4m Front Bay + Clear Rear Exit!)
# ==============================================================================
def place_inst(name, mesh, loc, rot=(0,0,0), parent=root):
    o = bpy.data.objects.new(name, mesh)
    o.location = loc; o.rotation_euler = rot; o.parent = parent
    col_d.objects.link(o)
    return o

# 1) Overhead Weighing Scale right in the iconic open 4m front bay!
obj_scale_frame = place_inst("ScrapScale_Frame", mesh_scale_frame, (0.0, -2.05, 3.12))
obj_scale_beam  = place_inst("ScrapScale_Beam",  mesh_scale_beam,  (0.0, 0.0, -0.36), parent=obj_scale_frame)
obj_pan_l       = place_inst("ScrapScale_Pan_L", mesh_scale_pan,   (-0.86, 0.0, -0.05), parent=obj_scale_beam)
obj_pan_r       = place_inst("ScrapScale_Pan_R", mesh_scale_pan,   ( 0.86, 0.0, -0.05), parent=obj_scale_beam)

# 2) Hero Cut Pipe Piles (left foreground bay clearly readable from street + back-left reserve stack!)
place_inst("ScrapPipe_Pile_Front", mesh_pipe_pile, (-2.68, -1.78, 0.20), (0, 0, -0.10))
place_inst("ScrapPipe_Pile_Rear",  mesh_pipe_pile, (-2.72,  1.65, 0.20), (0, 0,  0.14))

# 3) Sloped Scrap Chute & Catch Bin on the right side (leaves center 4m & rear exit wide open!)
place_inst("ScrapChute_Main", mesh_scrap_chute, (2.78, -1.38, 0.20), (0, 0, 0.08))

# 4) Sleek Weathered Bengali Signboard cleanly below front eaves overhang (all 3 Bengali bands readable, ZERO roof poke-through!)
place_inst("ScrapSign_Bangla", mesh_scrap_sign, (0.0, -3.12, 2.71))

# 5) Stolen Steel Rod Bundles on Pallets tucked neatly along back-left wall (ready for illicit trade!)
mesh_pallet = bpy.data.meshes["Depot_WoodPallet"]
mesh_rods   = bpy.data.meshes["Kit_RodBundle"]
mesh_crate  = bpy.data.meshes["Kit_Crate"]
place_inst("Scrap_Pallet_Rods", mesh_pallet, (-0.78, 2.28, 0.20), (0, 0, 0.04))
place_inst("Scrap_RodBundle_01", mesh_rods,  (-0.78, 2.16, 0.33), (0, 0, 0.04))
place_inst("Scrap_RodBundle_02", mesh_rods,  (-0.78, 2.42, 0.33), (0, 0, -0.02))
place_inst("Scrap_RodBundle_03", mesh_rods,  (-0.76, 2.29, 0.60), (0, 0, 0.08))
place_inst("Scrap_Crate_01",     mesh_crate, ( 0.85, 2.42, 0.20), (0, 0, 0.22))
place_inst("Scrap_Crate_02",     mesh_crate, ( 1.48, 2.46, 0.20), (0, 0, -0.14))
place_inst("Scrap_Crate_03",     mesh_crate, ( 1.15, 2.44, 0.56), (0, 0, 0.35))

# Reposition Tally Desk + Stool + Tools slightly forward of rear doorway (X=3.30, Y=0.65) so Rear Door swings freely!
for nm, new_loc in [
    ("Depot_Desk",        (3.32, 0.62, 0.20)),
    ("Depot_Stool",       (2.58, 0.62, 0.20)),
    ("Depot_Invoice",     (3.29, 0.48, 1.00)),
    ("Depot_Hammer",      (3.26, 0.94, 1.00)),
    ("Depot_TapeMeasure", (3.38, 0.74, 1.00)),
    ("Depot_Chalkboard",  (-1.00, 2.86, 1.52)),
]:
    o = bpy.data.objects.get(nm)
    if o:
        o.location = new_loc
        o.name = nm.replace("Depot_", "Scrap_")

# Add a neat front-beam brace under center truss so ScrapScale_Frame hangs from a solid horizontal structural beam!
mesh_tie = bpy.data.meshes["Kit_Tie"]
place_inst("Tie_ScaleMount_L", mesh_tie, (-1.0, -2.05, 3.16))
place_inst("Tie_ScaleMount_R", mesh_tie, ( 1.0, -2.05, 3.16))

# ==============================================================================
# 5. Lightweight Static Collision Mesh (S_ScrapYard-colonly)
# ==============================================================================
bm_col = bmesh.new()
col_boxes = [
    # Floor plinth & steps
    (0.0, 0.0, 0.10, 8.0, 6.0, 0.20),
    (-1.0, -3.21, 0.08, 2.0, 0.42, 0.16),
    ( 1.0, -3.21, 0.08, 2.0, 0.42, 0.16),
    ( 3.0,  3.21, 0.08, 2.0, 0.42, 0.16),
    # Outer perimeter walls (leaving 4m front opening & 1.4m rear doorway completely walkable!)
    (-1.0,  3.00, 1.70, 6.0, 0.22, 3.00), # Back wall X=-4..+2
    ( 3.85, 3.00, 1.70, 0.35, 0.22, 3.00),# Back right jamb
    ( 2.15, 3.00, 1.70, 0.35, 0.22, 3.00),# Back left jamb of rear door
    (-4.00, 0.00, 1.70, 0.22, 6.0, 3.00), # Left wall
    ( 4.00, 0.00, 1.70, 0.22, 6.0, 3.00), # Right wall
    # Front brick knee walls flanking 4m loading opening
    (-3.00, -3.00, 0.68, 2.0, 0.26, 0.96),
    ( 3.00, -3.00, 0.68, 2.0, 0.26, 0.96),
    # Roof bounding prism (high clearance Z=3.20..4.55)
    ( 0.00,  0.00, 3.85, 8.3, 6.6, 1.30),
    # Static major props (pipe piles, scrap chute, rod pallet, crates, tally desk)
    (-2.68, -1.78, 0.60, 1.35, 1.65, 0.85),
    (-2.72,  1.65, 0.60, 1.35, 1.65, 0.85),
    ( 2.78, -1.38, 0.80, 1.80, 1.15, 1.30),
    (-0.78,  2.28, 0.55, 1.70, 0.95, 0.70),
    ( 1.15,  2.44, 0.55, 1.15, 0.60, 0.72),
    ( 3.25,  0.62, 0.60, 0.95, 1.25, 0.82),
]
for cx, cy, cz, sx, sy, sz in col_boxes:
    add_box(bm_col, cx, cy, cz, sx, sy, sz, mat_idx=0, uv_scale=1.0)
mesh_col = bpy.data.meshes.new("StaticBounds_S_ScrapYard")
finalize_mesh(mesh_col, bm_col, [mat_iron])
obj_col = bpy.data.objects.new("S_ScrapYard-colonly", mesh_col)
obj_col.parent = root; obj_col.hide_render = True; obj_col.hide_viewport = True
col_d.objects.link(obj_col)

# ==============================================================================
# 6. TWO NLA-Track Animations: Scale_Weigh (Beam Swings + Pans Stay Level!) + Open_Rear!
# ==============================================================================
bpy.context.scene.frame_start = 1
bpy.context.scene.frame_end = 64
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

# Beam swing schedule (rad around Y: positive tilts Left Pan -X DOWN and Right Pan +X UP!)
# Wait: check right-hand rule around +Y!
# Rotating (-0.86, 0, 0) by +theta around +Y gives x' = x*cos(th), z' = -x*sin(th) = +0.86*sin(th) (UP)!
# So NEGATIVE rot_Y moves Left Pan (-X) DOWN and Right Pan (+X) UP!
beam_sched = [
    (1,   0.00,  0.00),
    (10, -0.24,  0.035),  # Heavy scrap metal dropped onto Left Pan -> tips left DOWN!
    (20,  0.11, -0.025),  # Rebound overshoot right
    (30, -0.17,  0.020),  # Second damped swing
    (40, -0.06, -0.010),  # Near equilibrium under load
    (50, -0.11,  0.006),  # Settles on payout
    (64,  0.00,  0.00),   # Returns cleanly to rest
]
def keys_beam(o):
    for fr, ang, _ in beam_sched:
        o.rotation_euler = (0.0, ang, 0.0)
        o.keyframe_insert("rotation_euler", frame=fr)

def keys_pan(o):
    for fr, ang, lag in beam_sched:
        # Exact counter-rotation (-ang) keeps hanging pan level vertically, plus gentle natural pendulum sway!
        o.rotation_euler = (0.0, -ang + lag, 0.0)
        o.keyframe_insert("rotation_euler", frame=fr)

bake_to_nla(obj_scale_beam, "Scale_Weigh", keys_beam, 64)
bake_to_nla(obj_pan_l,      "Scale_Weigh", keys_pan,  64)
bake_to_nla(obj_pan_r,      "Scale_Weigh", keys_pan,  64)

# Rear Alley Escape Door (Open_Rear: 40 frames)
obj_rear_door = bpy.data.objects["Door_HingeLeft_Rear"]
base_door_rot = obj_rear_door.rotation_euler.copy()
def keys_rear_door(o):
    for fr, dz in [(1, 0.0), (14, math.radians(-95.0)), (28, math.radians(-95.0)), (40, 0.0)]:
        o.rotation_euler = (base_door_rot.x, base_door_rot.y, base_door_rot.z + dz)
        o.keyframe_insert("rotation_euler", frame=fr)
bake_to_nla(obj_rear_door, "Open_Rear", keys_rear_door, 40)

# Reset rest poses cleanly
obj_scale_beam.rotation_euler = (0, 0, 0)
obj_pan_l.rotation_euler = (0, 0, 0)
obj_pan_r.rotation_euler = (0, 0, 0)
obj_rear_door.rotation_euler = base_door_rot

# Purge unused Depot library objects & orphan datablocks cleanly
keep_lib = {
    "LIB_Floor_2m", "LIB_Panel_Honey", "LIB_Portal_Honey", "LIB_Window_Honey", "LIB_WindowGrille",
    "LIB_Door_HingeLeft", "LIB_Pillar", "LIB_Tie", "LIB_Brace", "LIB_Step", "LIB_Gable6",
    "LIB_Slope6", "LIB_Ridge", "LIB_BrickKneeWall_2m", "LIB_DepotTruss_6m",
    "LIB_WoodPallet", "LIB_RodBundle", "LIB_Crate", "LIB_Desk", "LIB_Stool",
    "LIB_Chalkboard", "LIB_Invoice", "LIB_Hammer", "LIB_TapeMeasure",
    "LIB_ScrapScale_Frame", "LIB_ScrapScale_Beam", "LIB_ScrapScale_Pan",
    "LIB_ScrapPipe_Pile", "LIB_ScrapChute", "LIB_ScrapSign_Bangla"
}
for o in list(col_lib.objects):
    if o.name not in keep_lib:
        bpy.data.objects.remove(o, do_unlink=True)
for blk in (bpy.data.materials, bpy.data.images, bpy.data.meshes):
    for item in list(blk):
        if item.users == 0: blk.remove(item)

# ==============================================================================
# 7. Export All 6 New Reusable Scrap Parts + S_ScrapYard.glb / GodotKit/Buildings/S_ScrapYard.gltf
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

vl_lib = bpy.context.view_layer.layer_collection.children["Scrap_Parts_Library"]
vl_lib.exclude = False
new_scrap_parts = (
    "ScrapScale_Frame", "ScrapScale_Beam", "ScrapScale_Pan",
    "ScrapPipe_Pile", "ScrapChute", "ScrapSign_Bangla"
)
for pname in new_scrap_parts:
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

# Export full S_ScrapYard building with NLA_TRACKS (Scale_Weigh + Open_Rear!)
bpy.ops.object.select_all(action='DESELECT')
obj_col.hide_viewport = False
for o in col_d.objects: o.select_set(True)
bpy.context.view_layer.objects.active = root
glb_s = os.path.join(RV, "Buildings", "S_ScrapYard.glb")
gltf_s = os.path.join(RV, "GodotKit", "Buildings", "S_ScrapYard.gltf")
bpy.ops.export_scene.gltf(
    filepath=glb_s, export_format='GLB', use_selection=True,
    export_yup=True, export_apply=False, export_texcoords=True,
    export_normals=True, export_tangents=True, export_materials='EXPORT',
    export_animations=True, export_animation_mode='NLA_TRACKS'
)
obj_col.hide_viewport = True
bpy.ops.object.select_all(action='DESELECT')
patch_and_share(glb_s, gltf_s)

with open(glb_s, "rb") as f:
    raw = f.read()
    jlen, _ = struct.unpack("<II", raw[12:20])
    j = json.loads(raw[20:20+jlen])
    print("S_SCRAPYARD_CLIPS:", [a["name"] for a in j.get("animations", [])])

# Add subtle warm interior shop bulb inside Preview_Studio so interior scale, pipe piles & chute pop cleanly!
col_studio = bpy.data.collections["Preview_Studio"]
if "Scrap_ShopLight" not in bpy.data.objects:
    ld = bpy.data.lights.new("Scrap_ShopLight", type='POINT')
    ld.energy = 65.0; ld.color = (1.0, 0.85, 0.62); ld.shadow_soft_size = 0.35
    lo = bpy.data.objects.new("Scrap_ShopLight", ld)
    lo.location = (0.0, -0.4, 2.75)
    col_studio.objects.link(lo)

bpy.ops.file.pack_all()
bpy.ops.wm.save_as_mainfile(filepath=os.path.join(RV, "Buildings", "S_ScrapYard.blend"), compress=True)

vis_objs = [o for o in col_d.objects if o.type == 'MESH' and not o.hide_render]
print("S_SCRAPYARD_VISIBLE_TRIS:", sum(sum(len(p.vertices)-2 for p in o.data.polygons) for o in vis_objs))

# Render 3 crisp Cycles previews (Hero 3/4, Interior Bay & Scale Close-up, Rear Alley Escape View!)
scene = bpy.context.scene; cam = bpy.data.objects["Camera"]
scene.camera = cam; scene.render.engine = 'CYCLES'; scene.cycles.samples = 36; scene.cycles.use_denoising = True
scene.render.resolution_x = 1280; scene.render.resolution_y = 800

# Shot 1: Hero 3/4 Front (iconic scale beam + two brass pans + hollow cut pipe pile + full 3-line ScrapSign with zero roof poke!)
cam.location = (-7.6, -9.2, 3.85)
cam.rotation_euler = (Vector((0.0, -0.4, 1.85)) - cam.location).to_track_quat('-Z', 'Y').to_euler()
cam.data.lens = 35
scene.render.filepath = os.path.join(RV, "Previews", "S_ScrapYard.png")
bpy.ops.render.render(write_still=True)

if os.environ.get("ONLY_HERO") != "1":
    # Shot 2: Eye-Level Player Interior View (cleanly underneath front sign -> shows FULL Scale Frame, Calibration Arch, Beam, Brass Pans, Pipes & Chute!)
    cam.location = (-0.95, -4.65, 1.65)
    cam.rotation_euler = (Vector((0.08, -0.35, 1.68)) - cam.location).to_track_quat('-Z', 'Y').to_euler()
    cam.data.lens = 28
    scene.render.filepath = os.path.join(RV, "Previews", "S_ScrapYard_Interior.png")
    bpy.ops.render.render(write_still=True)

print("S_SCRAPYARD_BUILD_COMPLETE")
