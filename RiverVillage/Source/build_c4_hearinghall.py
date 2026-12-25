import bpy, bmesh, math, os, json, struct
from mathutils import Vector, Matrix, Euler

RV = r"E:\0_CorruptionSimulator\RiverVillage"
TEX_DIR = os.path.join(RV, "Textures")
GODOT_TEX = os.path.join(RV, "GodotKit", "Textures")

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

def px_uv(x0, y0, x1, y1, W=1024.0, H=1024.0):
    return (x0 / W, x1 / W, 1.0 - y1 / H, 1.0 - y0 / H)

def add_box(bm, cx, cy, cz, sx, sy, sz, mat_idx=0, bevel=0.0, uv_scale=1.2, rot_euler=None, uv_region=None, front_axis='-Y'):
    prev_faces = set(bm.faces)
    m = Matrix.Translation((cx, cy, cz))
    if rot_euler: m = m @ Euler(rot_euler).to_matrix().to_4x4()
    m = m @ Matrix.Diagonal((sx, sy, sz, 1.0))
    ret = bmesh.ops.create_cube(bm, size=1.0, matrix=m)
    cube_faces = list({f for v in ret["verts"] for f in v.link_faces})
    edges = list({e for f in cube_faces for e in f.edges})
    if bevel > 0.0:
        bmesh.ops.bevel(bm, geom=edges, offset=bevel, segments=2, affect='EDGES', clamp_overlap=True)
    faces = [f for f in bm.faces if f not in prev_faces]
    bm.normal_update()
    uv_l = bm.loops.layers.uv.verify()
    inv_m = m.inverted()
    for f in faces:
        f.normal_update(); f.material_index = mat_idx
        n = f.normal
        if uv_region is not None:
            u0, u1, v0, v1 = uv_region
            is_proj = (front_axis == '-Y' and abs(n.y) > 0.35) or (front_axis == '+Z' and abs(n.z) > 0.35) or (front_axis == '+X' and abs(n.x) > 0.35)
            if is_proj:
                for l in f.loops:
                    lp = inv_m @ l.vert.co
                    if front_axis == '-Y':   tu, tv = lp.x + 0.5, lp.z + 0.5
                    elif front_axis == '+Z': tu, tv = lp.x + 0.5, lp.y + 0.5
                    else:                    tu, tv = lp.y + 0.5, lp.z + 0.5
                    l[uv_l].uv = (u0 + tu*(u1-u0), v0 + tv*(v1-v0))
            else:
                ls = list(f.loops)
                uc = u0 + 0.04*(u1-u0); vc = v0 + 0.04*(v1-v0); ru = 0.015*(u1-u0); rv = 0.015*(v1-v0)
                for idx_l, l in enumerate(ls):
                    a = math.tau * idx_l / max(len(ls), 3)
                    l[uv_l].uv = (uc + ru*math.cos(a), vc + rv*math.sin(a))
        else:
            for l in f.loops:
                p = l.vert.co
                if abs(n.z) > 0.7: l[uv_l].uv = (p.x * uv_scale, p.y * uv_scale)
                elif abs(n.x) > 0.7: l[uv_l].uv = (p.y * uv_scale, p.z * uv_scale)
                else: l[uv_l].uv = (p.x * uv_scale, p.z * uv_scale)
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

def sweep_tube(bm, pts, radius=0.006, n_rad=6, mat_idx=0):
    pvecs = [Vector(p) for p in pts]; n_pts = len(pvecs)
    if n_pts < 2: return
    uv_l = bm.loops.layers.uv.verify()
    tangents = [(pvecs[1]-pvecs[0] if i==0 else (pvecs[-1]-pvecs[-2] if i==n_pts-1 else pvecs[i+1]-pvecs[i-1])).normalized() for i in range(n_pts)]
    t0 = tangents[0]; ref = Vector((0,1,0)) if abs(t0.y) < 0.85 else Vector((1,0,0))
    nrm = (ref - t0 * ref.dot(t0)).normalized(); bnrm = t0.cross(nrm).normalized()
    rings = []
    for i in range(n_pts):
        if i > 0:
            ti = tangents[i]
            nrm = (tangents[i-1].rotation_difference(ti) @ nrm).normalized()
            nrm = (nrm - ti * nrm.dot(ti)).normalized(); bnrm = ti.cross(nrm).normalized()
        rings.append([bm.verts.new(pvecs[i] + (nrm*math.cos(math.tau*k/n_rad) + bnrm*math.sin(math.tau*k/n_rad))*radius) for k in range(n_rad)])
    for i in range(n_pts - 1):
        for k in range(n_rad):
            kn = (k + 1) % n_rad
            f = bm.faces.new([rings[i][k], rings[i+1][k], rings[i+1][kn], rings[i][kn]])
            f.material_index = mat_idx; f.smooth = True
            for l, uv in zip(f.loops, [(i/n_pts, k/n_rad), ((i+1)/n_pts, k/n_rad), ((i+1)/n_pts, (k+1)/n_rad), (i/n_pts, (k+1)/n_rad)]): l[uv_l].uv = uv

def finalize_mesh(mesh, bm, mats):
    mesh.materials.clear()
    for m in mats: mesh.materials.append(m)
    ngons = [f for f in bm.faces if len(f.verts) > 4]
    if ngons: bmesh.ops.triangulate(bm, faces=ngons)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    uv_l = bm.loops.layers.uv.verify()
    for f in bm.faces:
        ls = list(f.loops); u0 = ls[0][uv_l].uv
        if any(abs((ls[i][uv_l].uv.x-u0.x)*(ls[i+1][uv_l].uv.y-u0.y)-(ls[i+1][uv_l].uv.x-u0.x)*(ls[i][uv_l].uv.y-u0.y)) < 1e-8 for i in range(1, len(ls)-1)):
            for idx_l, l in enumerate(ls):
                a = math.tau * idx_l / max(len(ls), 3)
                l[uv_l].uv = (0.08 + 0.02*math.cos(a), 0.08 + 0.02*math.sin(a))
    bm.to_mesh(mesh); bm.free(); mesh.update()

# ==============================================================================
# 1. Start from M3_Bank.blend (exact 10x6m Hall Shell) -> Convert cleanly to C4_HearingHall!
# ==============================================================================
# Clean scene collections & group everything properly under C4_HearingHall / C4_Parts_Library / Preview_Studio
col_c4 = bpy.data.collections.new("C4_HearingHall")
col_lib = bpy.data.collections.new("C4_Parts_Library")
col_studio = bpy.data.collections.new("Preview_Studio")
bpy.context.scene.collection.children.link(col_c4)
bpy.context.scene.collection.children.link(col_lib)
bpy.context.scene.collection.children.link(col_studio)

root = bpy.data.objects.new("C4_HearingHall", None)
col_c4.objects.link(root)

# Remove M3-specific furniture, bank props, dummy cube, old collision & old actions
remove_prefixes = (
    "Archives", "Bench", "Chalkboard", "CivicCrest", "Cube", "Desk", "Invoice",
    "Ledger", "ReceiptPrinter", "Stool", "M3_Bank-colonly", "Door_HingeLeft",
    "Portal_Lagoon", "Step", "Camera", "Light"
)
# Keep structural shell: Floor_2m, Panel_Lagoon, Service_Lagoon, Pillar, Tie, Slope6, Gable6, Ridge!
# Save references to Portal_Lagoon, Door_HingeLeft, Step meshes before removing their old instances!
mesh_portal = bpy.data.meshes["Portal_Lagoon"]
mesh_door   = bpy.data.meshes["Door_HingeLeft"]
mesh_step   = bpy.data.meshes["Step"]
mesh_panel  = bpy.data.meshes["Panel_Lagoon"]
mesh_serv   = bpy.data.meshes["Service_Lagoon"]

for o in list(bpy.data.objects):
    if o == root: continue
    if any(o.name.startswith(p) for p in remove_prefixes):
        bpy.data.objects.remove(o, do_unlink=True)
    else:
        for c in list(o.users_collection): c.objects.unlink(o)
        col_c4.objects.link(o)
        o.parent = root

# Clean all old M3 actions
for o in bpy.data.objects:
    if o.animation_data: o.animation_data_clear()
for act in list(bpy.data.actions): bpy.data.actions.remove(act)

# Replace M3 Lagoon-teal plaster node tree cleanly -> Warm Bangladeshi Civic Parchment-Cream ("HearingPlaster")!
mat_lag = bpy.data.materials.get("Lagoon")
if mat_lag:
    mat_lag.name = "HearingPlaster"
    make_pbr_mat("HearingPlaster", "LimeColor.png", "LimeNormal.png", roughness=0.88, metallic=0.0, norm_strength=0.95, tint=(0.88, 0.79, 0.64))

# Remove the two middle side panels (West X=-5,Y=0 and East X=+5,Y=0) so we can fit TWO SIDE EXITS!
for o in list(col_c4.objects):
    if o.data == mesh_panel and abs(o.location.y) < 0.2 and abs(abs(o.location.x) - 5.0) < 0.2:
        bpy.data.objects.remove(o, do_unlink=True)
# Also fill the back-right portal bay (X=+4, Y=+3) with a solid back panel since C4's exits are Front + West + East!
o_back_fill = bpy.data.objects.new("Panel_Back_05", mesh_panel)
o_back_fill.location = (4.0, 3.0, 0.2); o_back_fill.rotation_euler = (0, 0, math.pi); o_back_fill.parent = root
col_c4.objects.link(o_back_fill)

# Place Front Open Grand Entrance (Portal at X=0, Y=-3 -> open archway, NO blocking door!) + Front Step!
def place_inst(name, mesh, loc, rot=(0,0,0), parent=root):
    o = bpy.data.objects.new(name, mesh)
    o.location = loc; o.rotation_euler = rot; o.parent = parent
    col_c4.objects.link(o)
    return o

place_inst("Portal_Front_Center", mesh_portal, (0.0, -3.0, 0.2), (0, 0, 0))
place_inst("Step_Front_Center",   mesh_step,   (0.0, -3.21, 0.0), (0, 0, 0))

# Place TWO SIDE EXITS (West X=-5, Y=0 & East X=+5, Y=0) with animated doors & exterior steps!
place_inst("Portal_Side_West", mesh_portal, (-5.0, 0.0, 0.2), (0, 0, -math.pi/2))
place_inst("Step_Side_West",   mesh_step,   (-5.21, 0.0, 0.0), (0, 0, -math.pi/2))
obj_door_west = place_inst("Door_HingeLeft_West", mesh_door, (-5.075, 0.697, 0.215), (0, 0, -math.pi/2))

place_inst("Portal_Side_East", mesh_portal, ( 5.0, 0.0, 0.2), (0, 0,  math.pi/2))
place_inst("Step_Side_East",   mesh_step,   ( 5.21, 0.0, 0.0), (0, 0,  math.pi/2))
obj_door_east = place_inst("Door_HingeLeft_East", mesh_door, ( 5.075, -0.697, 0.215), (0, 0,  math.pi/2))

# ==============================================================================
# 2. Build Crisp C4 Hearing Hall PBR Materials
# ==============================================================================
mat_c4_atlas = make_pbr_mat("C4HallMat", "C4Hall_Color.png", "C4Hall_Normal.png", roughness=0.48, metallic=0.08, norm_strength=1.0)
mat_c4_paper = make_pbr_mat("C4PaperMat", "C4Hall_Color.png", "C4Hall_Normal.png", roughness=0.80, metallic=0.0, norm_strength=0.45)
mat_c4_sign  = make_pbr_mat("HearingSignMat", "HearingSign.png", "TinNormal.png", roughness=0.46, metallic=0.14, norm_strength=0.30)
mat_brass    = make_pbr_mat("C4BrassMat", "ScrapBrass_Color.png", "ScrapBrass_Normal.png", roughness=0.30, metallic=0.85, norm_strength=0.95)
mat_sal      = bpy.data.materials["Sal"]
mat_teal     = bpy.data.materials["Teal"]
mat_iron     = bpy.data.materials["Iron"]
mat_plaster  = mat_lag  # HearingPlaster
mat_red      = bpy.data.materials["Red"]

UV_BANNER    = px_uv(0, 0, 512, 512)
UV_SEAL      = px_uv(136, 112, 376, 352)
UV_BOX       = px_uv(512, 0, 1024, 512)
UV_NAMEPLATE = px_uv(54, 584, 458, 652)
UV_COFFERS   = px_uv(20, 676, 492, 992)
UV_NOTICE    = px_uv(512, 512, 1024, 1024)

def make_lib_part(part_name, bm, mats):
    mesh = bpy.data.meshes.get(part_name) or bpy.data.meshes.new(part_name)
    finalize_mesh(mesh, bm, mats)
    o = bpy.data.objects.new(f"LIB_{part_name}", mesh)
    col_lib.objects.link(o)
    return mesh

# ==============================================================================
# 3. Build 6 New Reusable C4 Hearing Hall Parts!
# ==============================================================================

# --- PART 1: C4_CivicPediment (Triangular Bangladeshi Civic Hall Pediment + Scales Seal!) ---
# Origin at (0,0,0) = center bottom edge resting cleanly on front eaves tie beam (world (0.0, -3.10, 3.22))
bm = bmesh.new()
W_P = 3.80; H_P = 1.08; D_P = 0.24
# Triangular gable plaster tympanum wall (extruded solid prism)
v_f0 = bm.verts.new((-W_P*0.5, -D_P*0.5, 0.0))
v_f1 = bm.verts.new(( W_P*0.5, -D_P*0.5, 0.0))
v_f2 = bm.verts.new(( 0.0,     -D_P*0.5, H_P))
v_b0 = bm.verts.new((-W_P*0.5,  D_P*0.5, 0.0))
v_b1 = bm.verts.new(( W_P*0.5,  D_P*0.5, 0.0))
v_b2 = bm.verts.new(( 0.0,      D_P*0.5, H_P))
uv_l = bm.loops.layers.uv.verify()
ped_faces = [
    bm.faces.new([v_f0, v_f1, v_f2]),
    bm.faces.new([v_b1, v_b0, v_b2]),
    bm.faces.new([v_f0, v_b0, v_b1, v_f1]),
    bm.faces.new([v_f1, v_b1, v_b2, v_f2]),
    bm.faces.new([v_f2, v_b2, v_b0, v_f0]),
]
for f in ped_faces:
    f.material_index = 0
    for l in f.loops: l[uv_l].uv = (l.vert.co.x*0.5 + 0.5, l.vert.co.z*0.5)
# Horizontal timber base cornice molding
add_box(bm, 0.0, -0.02, -0.02, W_P + 0.28, D_P + 0.14, 0.09, mat_idx=1, bevel=0.008, uv_scale=1.2)
# Twin sloping teal-corrugated & timber gable bargeboards meeting cleanly at apex!
slope_len = math.hypot(W_P*0.5 + 0.16, H_P + 0.06)
slope_ang = math.atan2(H_P, W_P*0.5)
for sgn in (-1.0, 1.0):
    add_box(bm, sgn*(W_P*0.25 + 0.04), -0.01, H_P*0.5 + 0.04, slope_len, D_P + 0.18, 0.095,
            mat_idx=1, bevel=0.008, uv_scale=1.2, rot_euler=(0, sgn*slope_ang, 0))
    add_box(bm, sgn*(W_P*0.25 + 0.04), -0.01, H_P*0.5 + 0.105, slope_len + 0.06, D_P + 0.26, 0.055,
            mat_idx=2, bevel=0.005, uv_scale=1.2, rot_euler=(0, sgn*slope_ang, 0))
# Circular brass-rimmed Civic Scales-of-Justice Emblem Medallion centered in pediment!
add_cyl(bm, 0.0, -D_P*0.5 - 0.025, 0.44, 0.30, 0.285, 0.045, segs=24, mat_idx=3, rot_euler=(math.pi/2, 0, 0))
add_cyl(bm, 0.0, -D_P*0.5 - 0.048, 0.44, 0.265, 0.265, 0.014, segs=24, mat_idx=4, rot_euler=(math.pi/2, 0, 0), uv_region=UV_SEAL)
mesh_pediment = make_lib_part("C4_CivicPediment", bm, [mat_plaster, mat_sal, mat_teal, mat_brass, mat_c4_atlas])

# --- PART 2: C4_HearingDais (Stepped Magistrate Dais + Rosewood Paneled Bench + Velvet Tribunal Banner + Bell & Dossiers!) ---
# Origin at (0,0,0) = floor center under dais (placed at (0.0, 1.80, 0.20), facing -Y toward public benches!)
bm = bmesh.new()
# Raised two-tier hardwood courtroom dais platform (4.2 x 2.05 x 0.34m)
add_box(bm, 0.0, 0.0, 0.085, 4.36, 2.15, 0.17, mat_idx=0, bevel=0.010, uv_scale=0.8)
add_box(bm, 0.0, 0.14, 0.255, 4.10, 1.85, 0.17, mat_idx=0, bevel=0.010, uv_scale=0.8)
# Left & right corner step-up treads onto dais
for sx in (-1.65, 1.65):
    add_box(bm, sx, -0.94, 0.17, 0.72, 0.28, 0.17, mat_idx=0, bevel=0.008, uv_scale=1.0)
# Stately Rosewood Magistrate Hearing Bench (width 2.90m, height 1.06m above dais top Z=0.34 -> Z=1.40)
# Top desk counter slab with beveled mahogany edge
add_box(bm, 0.0, -0.34, 1.38, 2.96, 0.86, 0.075, mat_idx=0, bevel=0.010, uv_scale=1.0)
# Raised modesty front riser ledge hiding judge's notes
add_box(bm, 0.0, -0.71, 1.46, 2.92, 0.08, 0.11, mat_idx=0, bevel=0.008, uv_scale=1.2)
# Front carved coffered rosewood panel + separate zero-stretch 5.9:1 brass nameplate ("প্রধান বিচারক ও শুনানি মঞ্চ")!
add_box(bm, 0.0, -0.71, 0.86, 2.74, 0.08, 0.98, mat_idx=0, bevel=0.006, uv_scale=1.2)
add_box(bm, 0.0, -0.752, 0.76, 2.52, 0.016, 0.66, mat_idx=1, bevel=0.003, uv_region=UV_COFFERS, front_axis='-Y')
add_box(bm, 0.0, -0.758, 1.22, 1.32, 0.016, 0.22, mat_idx=1, bevel=0.003, uv_region=UV_NAMEPLATE, front_axis='-Y')
# Side wing panels of magistrate bench
for sx in (-1.40, 1.40):
    add_box(bm, sx, -0.34, 0.86, 0.10, 0.80, 0.98, mat_idx=0, bevel=0.006, uv_scale=1.2)
# High-back Magistrate Chair behind the bench (Y = +0.46)
add_box(bm, 0.0, 0.44, 0.80, 0.64, 0.58, 0.08, mat_idx=0, bevel=0.008, uv_scale=1.4)
add_box(bm, 0.0, 0.44, 0.85, 0.56, 0.50, 0.04, mat_idx=4, bevel=0.008, uv_scale=2.0)  # crimson cushion
add_box(bm, 0.0, 0.70, 1.38, 0.64, 0.08, 1.12, mat_idx=0, bevel=0.010, uv_scale=1.4)
add_box(bm, 0.0, 0.67, 1.38, 0.48, 0.04, 0.88, mat_idx=4, bevel=0.006, uv_scale=2.0)  # crimson backrest pad
for lx in (-0.27, 0.27):
    for ly in (0.19, 0.69):
        add_box(bm, lx, ly, 0.57, 0.065, 0.065, 0.46, mat_idx=0, bevel=0.005, uv_scale=1.6)
    add_box(bm, lx, 0.44, 1.04, 0.065, 0.54, 0.06, mat_idx=0, bevel=0.006, uv_scale=1.6)
# Hardwood Sounding Block right where C4_Gavel strikes! (local X=+0.34, Y=-0.38, Z=1.42..1.46)
add_cyl(bm, 0.34, -0.38, 1.44, 0.095, 0.085, 0.045, segs=18, mat_idx=0)
add_cyl(bm, 0.34, -0.38, 1.464, 0.072, 0.072, 0.006, segs=18, mat_idx=2)
# Antique brass courthouse call bell on left side of bench (X=-0.88, Y=-0.36, Z=1.42)
add_cyl(bm, -0.88, -0.36, 1.44, 0.070, 0.062, 0.036, segs=16, mat_idx=2)
add_cyl(bm, -0.88, -0.36, 1.475, 0.054, 0.020, 0.045, segs=16, mat_idx=2)
add_cyl(bm, -0.88, -0.36, 1.508, 0.012, 0.012, 0.025, segs=10, mat_idx=3)
# Stack of thick official tribunal case dossiers on left-center of bench
for di, (dx, dy, dz, rz) in enumerate([(-0.46, -0.28, 1.435, 0.06), (-0.44, -0.26, 1.472, -0.05), (-0.45, -0.27, 1.508, 0.12)]):
    add_box(bm, dx, dy, dz, 0.30, 0.24, 0.032, mat_idx=(4 if di==2 else 5), bevel=0.003, rot_euler=(0,0,rz), uv_scale=2.0)
# Official Crimson Velvet & Gold Scales-of-Justice Tribunal Banner hanging cleanly ABOVE the chair backrest!
add_box(bm, 0.0, 1.07, 2.28, 1.34, 0.04, 1.34, mat_idx=0, bevel=0.008, uv_scale=1.2)
add_box(bm, 0.0, 1.045, 2.28, 1.24, 0.016, 1.24, mat_idx=1, bevel=0.002, uv_region=UV_BANNER, front_axis='-Y')
# Brass hanging rod across top of tribunal banner
add_cyl(bm, 0.0, 1.045, 2.97, 0.020, 0.020, 1.52, segs=12, mat_idx=2, rot_euler=(0, math.pi/2, 0))
mesh_dais = make_lib_part("C4_HearingDais", bm, [mat_sal, mat_c4_atlas, mat_brass, mat_iron, mat_red, mat_c4_paper])

# --- PART 3: C4_Gavel (Sculpted Judge's Gavel, handle butt pivot (0,0,0) for Gavel_Strike animation!) ---
bm = bmesh.new()
# Turned hardwood handle extending along +Y (or +X: let's extend handle along -X toward judge's right hand so hammer strikes at +X!)
# Pivot at (0,0,0) = wrist grip end -> handle goes 0..0.24m along -Y (forward toward sounding block!), hammer head at Y=-0.24!
add_cyl(bm, 0.0, -0.12, 0.0, 0.014, 0.011, 0.24, segs=12, mat_idx=0, rot_euler=(math.pi/2, 0, 0))
# Brass decorative ferrule band around handle grip
add_cyl(bm, 0.0, -0.04, 0.0, 0.016, 0.016, 0.025, segs=12, mat_idx=1, rot_euler=(math.pi/2, 0, 0))
# Heavy turned gavel barrel head along X at Y = -0.23
add_cyl(bm, 0.0, -0.23, 0.0, 0.036, 0.036, 0.135, segs=16, mat_idx=0, rot_euler=(0, math.pi/2, 0))
# Twin brass striking bands on gavel head
for gx in (-0.042, 0.042):
    add_cyl(bm, gx, -0.23, 0.0, 0.0385, 0.0385, 0.016, segs=16, mat_idx=1, rot_euler=(0, math.pi/2, 0))
mesh_gavel = make_lib_part("C4_Gavel", bm, [mat_sal, mat_brass])

# --- PART 4: C4_PublicBench (Chunky Bangladeshi Courtroom Spectator Bench with Slatted Backrest!) ---
# Origin at (0,0,0) = floor center under bench, width 2.20m along X, facing +Y (toward hearing dais!)
bm = bmesh.new()
# Thick beveled seat plank (Z = 0.46)
add_box(bm, 0.0, 0.0, 0.46, 2.24, 0.42, 0.055, mat_idx=0, bevel=0.008, uv_scale=1.0)
# Sturdy mortised legs & cross-stretchers
for lx in (-0.96, 0.0, 0.96):
    add_box(bm, lx,  0.15, 0.22, 0.075, 0.075, 0.44, mat_idx=0, bevel=0.005, uv_scale=1.4)
    add_box(bm, lx, -0.16, 0.46, 0.075, 0.075, 0.92, mat_idx=0, bevel=0.005, uv_scale=1.4)  # tall rear post up to backrest!
    add_box(bm, lx,  0.0,  0.16, 0.055, 0.34,  0.055, mat_idx=0, bevel=0.004, uv_scale=1.4)
add_box(bm, 0.0, 0.0, 0.16, 1.94, 0.055, 0.055, mat_idx=0, bevel=0.004, uv_scale=1.2)
# Twin horizontal backrest slats at Z = 0.68 & 0.86 along rear edge (Y = -0.18 -> audience faces +Y dais!)
add_box(bm, 0.0, -0.175, 0.68, 2.18, 0.036, 0.11, mat_idx=0, bevel=0.006, uv_scale=1.0)
add_box(bm, 0.0, -0.175, 0.86, 2.18, 0.036, 0.12, mat_idx=0, bevel=0.006, uv_scale=1.0)
# Brass corner reinforcement bolts
for lx in (-0.96, 0.96):
    add_cyl(bm, lx, -0.195, 0.86, 0.012, 0.012, 0.016, segs=8, mat_idx=1, rot_euler=(math.pi/2, 0, 0))
mesh_bench = make_lib_part("C4_PublicBench", bm, [mat_sal, mat_brass])

# --- PART 5: C4_ComplaintBox (Pedestal-Mounted Stenciled Civic Complaint & Witness Box w/ 3D Padlock!) ---
# Origin at (0,0,0) = floor under pedestal base, facing -Y!
bm = bmesh.new()
# Heavy Sal timber pedestal post & flared foot
add_box(bm, 0.0, 0.0, 0.04, 0.44, 0.36, 0.08, mat_idx=0, bevel=0.008, uv_scale=1.2)
add_box(bm, 0.0, 0.0, 0.46, 0.15, 0.15, 0.78, mat_idx=0, bevel=0.006, uv_scale=1.4)
# Lockable civic teal-steel complaint chest (Z = 0.84..1.30)
add_box(bm, 0.0, 0.0, 1.07, 0.46, 0.34, 0.46, mat_idx=3, bevel=0.008, uv_scale=1.4)
# Crisp stenciled front face ("গণঅভিযোগ বাক্স / সাক্ষ্য • নথি • আবেদন") mapped 1-to-1 onto Region B!
add_box(bm, 0.0, -0.173, 1.07, 0.43, 0.010, 0.43, mat_idx=1, bevel=0.002, uv_region=UV_BOX, front_axis='-Y')
# Overhanging sloped rain-hood lid + raised brass complaint slot escutcheon
add_box(bm, 0.0, 0.0, 1.315, 0.50, 0.38, 0.036, mat_idx=3, bevel=0.005, uv_scale=1.4)
add_box(bm, 0.0, -0.02, 1.342, 0.26, 0.072, 0.018, mat_idx=2, bevel=0.002, uv_scale=3.0)
add_box(bm, 0.0, -0.02, 1.349, 0.21, 0.020, 0.010, mat_idx=4, bevel=0.001, uv_scale=3.0)
# 3D Brass Hasp & Padlock hanging cleanly in center lock recess!
add_box(bm, 0.0, -0.182, 1.095, 0.040, 0.010, 0.080, mat_idx=2, bevel=0.002, uv_scale=4.0)
add_box(bm, 0.0, -0.196, 1.022, 0.064, 0.028, 0.070, mat_idx=2, bevel=0.004, uv_scale=4.0)
shk = [(math.cos(math.pi*i/12.0)*0.021, -0.196, 1.055 + math.sin(math.pi*i/12.0)*0.028) for i in range(13)]
sweep_tube(bm, shk, radius=0.006, n_rad=6, mat_idx=4)
mesh_cbox = make_lib_part("C4_ComplaintBox", bm, [mat_sal, mat_c4_atlas, mat_brass, mat_teal, mat_iron])

# --- PART 6: C4Sign_Bangla (Civic Signboard + Wall Cause List Frame) ---
bm = bmesh.new()
add_box(bm, 0.0, 0.014, 0.0, 1.84, 0.052, 0.64, mat_idx=0, bevel=0.008, uv_scale=1.2)
add_box(bm, 0.0, -0.018, 0.0, 1.76, 0.012, 0.58, mat_idx=1, bevel=0.002, uv_region=(0.0, 1.0, 0.0, 1.0), front_axis='-Y')
for bx in (-0.66, 0.66):
    add_box(bm, bx, 0.06, 0.34, 0.048, 0.14, 0.10, mat_idx=2, bevel=0.003, uv_scale=2.0)
mesh_sign = make_lib_part("C4Sign_Bangla", bm, [mat_sal, mat_c4_sign, mat_iron])

# Also create reusable C4_CauseListBoard (Wall-mounted Cause List Notice Board outside & inside!)
bm = bmesh.new()
add_box(bm, 0.0, 0.015, 0.0, 0.94, 0.042, 0.94, mat_idx=0, bevel=0.008, uv_scale=1.4)
add_box(bm, 0.0, -0.012, 0.0, 0.86, 0.012, 0.86, mat_idx=1, bevel=0.002, uv_region=UV_NOTICE, front_axis='-Y')
for bx in (-0.38, 0.38):
    for bz in (-0.38, 0.38):
        add_cyl(bm, bx, -0.020, bz, 0.012, 0.010, 0.012, segs=8, mat_idx=2, rot_euler=(math.pi/2, 0, 0))
mesh_cause = make_lib_part("C4_CauseListBoard", bm, [mat_sal, mat_c4_paper, mat_brass])

# ==============================================================================
# 4. Assemble C4_HearingHall Interior & Exterior Cleanly!
# ==============================================================================
place_inst("C4_CivicPediment", mesh_pediment, (0.0, -3.10, 3.22))
place_inst("C4Sign_Bangla",    mesh_sign,     (0.0, -3.14, 2.74))
place_inst("C4_CauseList_Ext", mesh_cause,    (2.0, -3.11, 1.62))
place_inst("C4_CauseList_ExtL",mesh_cause,    (-2.0,-3.11, 1.62))

# Raised Hearing Dais against rear wall (Y = +1.80) + animated Gavel resting on sounding block!
obj_dais = place_inst("C4_HearingDais", mesh_dais, (0.0, 1.80, 0.20))
# Sounding block is at local (0.34, -0.38, 1.467) on dais -> Gavel wrist pivot sits at (0.34, -0.15, 1.503)!
obj_gavel = place_inst("C4_Gavel", mesh_gavel, (0.34, -0.15, 1.503), parent=obj_dais)

# 4 Public Spectator Benches in 2 neat columns (leaves 1.6m center aisle + unobstructed paths to BOTH West & East side doors!)
place_inst("C4_PublicBench_FL", mesh_bench, (-2.30, -1.65, 0.20))
place_inst("C4_PublicBench_FR", mesh_bench, ( 2.30, -1.65, 0.20))
place_inst("C4_PublicBench_ML", mesh_bench, (-2.30, -0.55, 0.20))
place_inst("C4_PublicBench_MR", mesh_bench, ( 2.30, -0.55, 0.20))

# Public Complaint Box cleanly accessible just inside front-left plaza entry!
place_inst("C4_ComplaintBox", mesh_cbox, (-1.15, -2.42, 0.20), (0, 0, 0.22))

# ==============================================================================
# 5. Lightweight Walkable Collision (C4_HearingHall-colonly)
# ==============================================================================
bm_col = bmesh.new()
col_boxes = [
    (0.0, 0.0, 0.10, 10.0, 6.0, 0.20),      # Floor slab
    (0.0, -3.21, 0.08, 2.0, 0.42, 0.16),    # Front step
    (-5.21, 0.0, 0.08, 0.42, 2.0, 0.16),    # West exit step
    ( 5.21, 0.0, 0.08, 0.42, 2.0, 0.16),    # East exit step
    # Back wall solid
    (0.0,  3.00, 1.70, 10.0, 0.22, 3.00),
    # Front wall split around center 1.4m doorway (X=-5..-0.8 and X=+0.8..+5)
    (-2.95, -3.00, 1.70, 4.10, 0.22, 3.00),
    ( 2.95, -3.00, 1.70, 4.10, 0.22, 3.00),
    # West & East walls split around side doors at Y=0 (Y=-3..-0.8 and Y=+0.8..+3)
    (-5.00, -1.90, 1.70, 0.22, 2.20, 3.00),
    (-5.00,  1.90, 1.70, 0.22, 2.20, 3.00),
    ( 5.00, -1.90, 1.70, 0.22, 2.20, 3.00),
    ( 5.00,  1.90, 1.70, 0.22, 2.20, 3.00),
    # Roof volume
    (0.0, 0.0, 3.85, 10.3, 6.6, 1.30),
    # Dais, 4 benches, complaint box
    (0.0, 1.80, 0.85, 4.2, 2.0, 1.30),
    (-2.30, -1.65, 0.55, 2.20, 0.45, 0.75),
    ( 2.30, -1.65, 0.55, 2.20, 0.45, 0.75),
    (-2.30, -0.55, 0.55, 2.20, 0.45, 0.75),
    ( 2.30, -0.55, 0.55, 2.20, 0.45, 0.75),
    (-1.15, -2.42, 0.85, 0.52, 0.42, 1.35),
]
for cx, cy, cz, sx, sy, sz in col_boxes:
    add_box(bm_col, cx, cy, cz, sx, sy, sz, mat_idx=0, uv_scale=1.0)
mesh_col = bpy.data.meshes.new("StaticBounds_C4_HearingHall")
finalize_mesh(mesh_col, bm_col, [mat_iron])
obj_col = bpy.data.objects.new("C4_HearingHall-colonly", mesh_col)
obj_col.parent = root; obj_col.hide_render = True; obj_col.hide_viewport = True
col_c4.objects.link(obj_col)

# ==============================================================================
# 6. THREE NLA-Track Animations: Gavel_Strike + Open_West + Open_East!
# ==============================================================================
bpy.context.scene.frame_start = 1; bpy.context.scene.frame_end = 48; bpy.context.scene.render.fps = 24
def bake_to_nla(obj, clip_name, keys_fn, f_end):
    act = bpy.data.actions.new(name=f"{clip_name}_{obj.name}")
    obj.animation_data_create(); obj.animation_data.action = act
    keys_fn(obj)
    tr = obj.animation_data.nla_tracks.new(); tr.name = clip_name
    st = tr.strips.new(clip_name, 1, act); st.action_frame_start = 1; st.action_frame_end = f_end
    obj.animation_data.action = None

# 3 authoritative gavel strikes (BANG-BANG-BANG!)
# Handle points along -Y -> rotating NEGATIVE around X lifts hammer head UP (+Z), 0.0 slams onto sounding block!
def gavel_keys(o):
    seq = [
        (1,  0.00),
        (7, -0.82), (11, 0.00),   # Strike 1!
        (17,-0.75), (21, 0.00),   # Strike 2!
        (27,-0.88), (31, 0.00),   # Strike 3!
        (35,-0.12), (40, 0.00), (48, 0.00)
    ]
    for fr, rx in seq:
        o.rotation_euler = (rx, 0.0, 0.0); o.keyframe_insert("rotation_euler", frame=fr)
bake_to_nla(obj_gavel, "Gavel_Strike", gavel_keys, 48)

for o_d, cname in [(obj_door_west, "Open_West"), (obj_door_east, "Open_East")]:
    base_rz = o_d.rotation_euler.z
    def d_keys(o, brz=base_rz):
        for fr, dz in [(1, 0.0), (14, math.radians(-95.0)), (28, math.radians(-95.0)), (40, 0.0)]:
            o.rotation_euler = (0.0, 0.0, brz + dz); o.keyframe_insert("rotation_euler", frame=fr)
    bake_to_nla(o_d, cname, d_keys, 40)
    o_d.rotation_euler = (0.0, 0.0, base_rz)
obj_gavel.rotation_euler = (0.0, 0.0, 0.0)

for blk in (bpy.data.materials, bpy.data.images, bpy.data.meshes):
    for item in list(blk):
        if item.users == 0: blk.remove(item)

# ==============================================================================
# 7. Export All 7 New Reusable C4 Parts + C4_HearingHall.glb/.gltf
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

vl_lib = bpy.context.view_layer.layer_collection.children["C4_Parts_Library"]
vl_lib.exclude = False
c4_parts = ("C4_CivicPediment", "C4_HearingDais", "C4_Gavel", "C4_PublicBench", "C4_ComplaintBox", "C4Sign_Bangla", "C4_CauseListBoard")
for pname in c4_parts:
    bpy.ops.object.select_all(action='DESELECT')
    obj = bpy.data.objects[f"LIB_{pname}"]
    obj.name = pname; obj.select_set(True); bpy.context.view_layer.objects.active = obj
    glb_p = os.path.join(RV, "Parts", f"{pname}.glb")
    gltf_p = os.path.join(RV, "GodotKit", "Parts", f"{pname}.gltf")
    bpy.ops.export_scene.gltf(filepath=glb_p, export_format='GLB', use_selection=True, export_yup=True, export_apply=True, export_texcoords=True, export_normals=True, export_tangents=True, export_materials='EXPORT', export_animations=False)
    obj.name = f"LIB_{pname}"
    patch_and_share(glb_p, gltf_p)
vl_lib.exclude = True

bpy.ops.object.select_all(action='DESELECT')
obj_col.hide_viewport = False
for o in col_c4.objects: o.select_set(True)
bpy.context.view_layer.objects.active = root
glb_b = os.path.join(RV, "Buildings", "C4_HearingHall.glb")
gltf_b = os.path.join(RV, "GodotKit", "Buildings", "C4_HearingHall.gltf")
bpy.ops.export_scene.gltf(filepath=glb_b, export_format='GLB', use_selection=True, export_yup=True, export_apply=False, export_texcoords=True, export_normals=True, export_tangents=True, export_materials='EXPORT', export_animations=True, export_animation_mode='NLA_TRACKS')
obj_col.hide_viewport = True
bpy.ops.object.select_all(action='DESELECT')
patch_and_share(glb_b, gltf_b)

with open(glb_b, "rb") as f:
    raw = f.read(); jlen, _ = struct.unpack("<II", raw[12:20])
    print("C4_HEARINGHALL_CLIPS:", [a["name"] for a in json.loads(raw[20:20+jlen]).get("animations", [])])

# ==============================================================================
# 8. Build Tea-Lane Warm Afternoon Preview Studio + Save + Render 2 Previews!
# ==============================================================================
# Studio ground plane + Afternoon Sun (energy 6.0, warm gold) + Sky fill + Warm Hall Interior Lamp
bm_g = bmesh.new(); bmesh.ops.create_grid(bm_g, x_segments=2, y_segments=2, size=45.0)
m_g = bpy.data.meshes.new("Studio_GroundMesh"); bm_g.to_mesh(m_g); bm_g.free()
mat_g = make_pbr_mat("Studio_GroundMat", "LimeColor.png", "LimeNormal.png", roughness=0.92, tint=(0.66, 0.56, 0.44))
m_g.materials.append(mat_g)
o_g = bpy.data.objects.new("Studio_Ground", m_g); col_studio.objects.link(o_g)

sun_d = bpy.data.lights.new("Sun_Afternoon", type='SUN')
sun_d.energy = 6.0; sun_d.color = (1.0, 0.737, 0.465); sun_d.angle = math.radians(2.8)
sun_o = bpy.data.objects.new("Sun_Afternoon", sun_d)
sun_o.location = (-10.0, -8.0, 10.0); sun_o.rotation_euler = (0.908, 0.175, -0.663)
col_studio.objects.link(sun_o)

for li, lpos in enumerate([(-2.2, 0.2, 2.85), (2.2, 0.2, 2.85), (0.0, 1.0, 2.85)]):
    ld = bpy.data.lights.new(f"Hall_Lamp_{li}", type='POINT')
    ld.energy = 55.0; ld.color = (1.0, 0.86, 0.62); ld.shadow_soft_size = 0.35
    lo = bpy.data.objects.new(f"Hall_Lamp_{li}", ld); lo.location = lpos; col_studio.objects.link(lo)

w = bpy.context.scene.world or bpy.data.worlds.new("World")
bpy.context.scene.world = w; w.use_nodes = True
bg = w.node_tree.nodes.get("Background")
if bg: bg.inputs[0].default_value = (0.68, 0.80, 1.0, 1.0); bg.inputs[1].default_value = 0.56

cam_d = bpy.data.cameras.new("Camera"); cam = bpy.data.objects.new("Camera", cam_d)
col_studio.objects.link(cam); bpy.context.scene.camera = cam

bpy.ops.file.pack_all()
bpy.ops.wm.save_as_mainfile(filepath=os.path.join(RV, "Buildings", "C4_HearingHall.blend"), compress=True)

vis_objs = [o for o in col_c4.objects if o.type == 'MESH' and not o.hide_render]
print("C4_HEARINGHALL_VISIBLE_TRIS:", sum(sum(len(p.vertices)-2 for p in o.data.polygons) for o in vis_objs))

scene = bpy.context.scene
scene.render.engine = 'CYCLES'; scene.cycles.samples = 36; scene.cycles.use_denoising = True
scene.render.resolution_x = 1280; scene.render.resolution_y = 800

# Shot 1: Hero 3/4 Exterior (Civic Pediment + Hearing Sign + Cause Lists + West Side Exit!)
cam.location = (-8.8, -10.4, 4.15)
cam.rotation_euler = (Vector((0.0, -0.3, 1.95)) - cam.location).to_track_quat('-Z', 'Y').to_euler()
cam.data.lens = 35
scene.render.filepath = os.path.join(RV, "Previews", "C4_HearingHall.png")
bpy.ops.render.render(write_still=True)

# Shot 2: Interior Courtroom View (Dais, Zero-Stretch Brass Nameplate, Gavel, Bell, Scales Banner, Benches & Complaint Box!)
cam.location = (-1.15, -2.55, 2.05)
cam.rotation_euler = (Vector((0.05, 1.65, 1.48)) - cam.location).to_track_quat('-Z', 'Y').to_euler()
cam.data.lens = 24
scene.render.filepath = os.path.join(RV, "Previews", "C4_HearingHall_Interior.png")
bpy.ops.render.render(write_still=True)

print("C4_HEARINGHALL_BUILD_COMPLETE")
