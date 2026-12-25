import bpy, bmesh, math, os, json, struct
from mathutils import Vector, Matrix, Euler

RV = r"E:\0_CorruptionSimulator\RiverVillage"
TEX_DIR = os.path.join(RV, "Textures")
GODOT_TEX = os.path.join(RV, "GodotKit", "Textures")
PAYPHONE_FBX = os.path.join(RV, "QA", "payphone_src", "payphone.FBX")
VESPA_OBJ    = os.path.join(RV, "QA", "vespa_src", "Vespa", "model_0.obj")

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

def make_pbr_mat(name, col_tex, norm_tex=None, roughness=0.50, metallic=0.0, norm_strength=1.0,
                 tint=None, emission_color=None, emission_strength=0.0):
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

def make_gltf_pbr_mat(name, col_tex, norm_tex, mr_tex, norm_strength=1.0):
    mat = bpy.data.materials.get(name) or bpy.data.materials.new(name)
    mat.use_nodes = True; mat.diffuse_color = (1.0, 1.0, 1.0, 1.0)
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

def add_box(bm, cx, cy, cz, sx, sy, sz, mat_idx=0, bevel=0.0, uv_scale=1.2, rot_euler=None, uv_region=None, front_axis='-Y', uniform_uv=False):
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
            if uniform_uv:
                ls = list(f.loops)
                uc = 0.5*(u0+u1); vc = 0.5*(v0+v1); ru = 0.32*(u1-u0); rv = 0.32*(v1-v0)
                for idx_l, l in enumerate(ls):
                    a = math.tau * idx_l / max(len(ls), 3)
                    l[uv_l].uv = (uc + ru*math.cos(a), vc + rv*math.sin(a))
            else:
                is_proj = (front_axis == '-Y' and abs(n.y) > 0.35) or (front_axis == '+Z' and abs(n.z) > 0.35) or (front_axis == '+X' and abs(n.x) > 0.35) or (front_axis == '+Y' and abs(n.y) > 0.35)
                if is_proj:
                    for l in f.loops:
                        lp = inv_m @ l.vert.co
                        if front_axis == '-Y':   tu, tv = lp.x + 0.5, lp.z + 0.5
                        elif front_axis == '+Y': tu, tv = 0.5 - lp.x, lp.z + 0.5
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

def sweep_tube(bm, pts, radius=0.015, n_rad=8, mat_idx=0, closed=False, uv_region=(0.0, 1.0, 0.0, 1.0)):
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
    t0 = tangents[0]; ref = Vector((0,1,0)) if abs(t0.y) < 0.85 else Vector((1,0,0))
    nrm = (ref - t0 * ref.dot(t0)).normalized(); bnrm = t0.cross(nrm).normalized()
    rings = []
    for i in range(n_pts):
        if i > 0:
            ti = tangents[i]
            nrm = (tangents[i-1].rotation_difference(ti) @ nrm).normalized()
            nrm = (nrm - ti * nrm.dot(ti)).normalized(); bnrm = ti.cross(nrm).normalized()
        rings.append([bm.verts.new(pvecs[i] + (nrm*math.cos(math.tau*k/n_rad) + bnrm*math.sin(math.tau*k/n_rad))*radius) for k in range(n_rad)])
    segs = n_pts if closed else (n_pts - 1)
    for i in range(segs):
        inext = (i + 1) % n_pts
        tu0 = u0_r + (i / segs)*(u1_r - u0_r); tu1 = u0_r + ((i+1) / segs)*(u1_r - u0_r)
        for k in range(n_rad):
            kn = (k + 1) % n_rad
            f = bm.faces.new([rings[i][k], rings[inext][k], rings[inext][kn], rings[i][kn]])
            f.material_index = mat_idx; f.smooth = True
            for l, uv in zip(f.loops, [(tu0, v0_r+(k/n_rad)*(v1_r-v0_r)), (tu1, v0_r+(k/n_rad)*(v1_r-v0_r)), (tu1, v0_r+((k+1)/n_rad)*(v1_r-v0_r)), (tu0, v0_r+((k+1)/n_rad)*(v1_r-v0_r))]):
                l[uv_l].uv = uv

def finalize_mesh(mesh, bm, mats, recalc_normals=True):
    mesh.materials.clear()
    for m in mats: mesh.materials.append(m)
    ngons = [f for f in bm.faces if len(f.verts) > 4]
    if ngons: bmesh.ops.triangulate(bm, faces=ngons)
    if recalc_normals: bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    uv_l = bm.loops.layers.uv.verify()
    for f in bm.faces:
        ls = list(f.loops); u0 = ls[0][uv_l].uv
        if any(abs((ls[i][uv_l].uv.x-u0.x)*(ls[i+1][uv_l].uv.y-u0.y)-(ls[i+1][uv_l].uv.x-u0.x)*(ls[i][uv_l].uv.y-u0.y)) < 1e-8 for i in range(1, len(ls)-1)):
            for idx_l, l in enumerate(ls):
                a = math.tau * idx_l / max(len(ls), 3)
                l[uv_l].uv = (0.08 + 0.02*math.cos(a), 0.08 + 0.02*math.sin(a))
    bm.to_mesh(mesh); bm.free(); mesh.update()

# ==============================================================================
# 1. Start from M3_Bank.blend (exact 10x6m Shell) -> Convert cleanly into M4_AuditVIP!
# ==============================================================================
col_m4 = bpy.data.collections.new("M4_AuditVIP")
col_lib = bpy.data.collections.new("M4_Parts_Library")
col_studio = bpy.data.collections.new("Preview_Studio")
bpy.context.scene.collection.children.link(col_m4)
bpy.context.scene.collection.children.link(col_lib)
bpy.context.scene.collection.children.link(col_studio)

root = bpy.data.objects.new("M4_AuditVIP", None)
col_m4.objects.link(root)

mesh_portal = bpy.data.meshes["Portal_Lagoon"]
mesh_door   = bpy.data.meshes["Door_HingeLeft"]
mesh_step   = bpy.data.meshes["Step"]
mesh_panel  = bpy.data.meshes["Panel_Lagoon"]
mesh_serv   = bpy.data.meshes["Service_Lagoon"]
mesh_desk   = bpy.data.meshes["Desk"]
mesh_stool  = bpy.data.meshes["Stool"]
mesh_arch   = bpy.data.meshes["Archives"]
mesh_ledger = bpy.data.meshes["Ledger"]
mesh_print  = bpy.data.meshes["ReceiptPrinter"]

remove_prefixes = (
    "Archives", "Bench", "Chalkboard", "CivicCrest", "Cube", "Desk", "Invoice",
    "Ledger", "ReceiptPrinter", "Stool", "M3_Bank-colonly", "Door_HingeLeft",
    "Portal_Lagoon", "Step", "Service_Lagoon", "Camera", "Light"
)
for o in list(bpy.data.objects):
    if o == root: continue
    if any(o.name.startswith(p) for p in remove_prefixes):
        bpy.data.objects.remove(o, do_unlink=True)
    else:
        for c in list(o.users_collection): c.objects.unlink(o)
        col_m4.objects.link(o)
        o.parent = root

for o in bpy.data.objects:
    if o.animation_data: o.animation_data_clear()
for act in list(bpy.data.actions): bpy.data.actions.remove(act)

# Replace M3 Lagoon-teal plaster node tree cleanly -> Weathered Municipal Warm Slate-Ochre ("AuditPlaster")!
mat_lag = bpy.data.materials.get("Lagoon")
if mat_lag:
    mat_lag.name = "AuditPlaster"
    make_pbr_mat("AuditPlaster", "LimeColor.png", "LimeNormal.png", roughness=0.88, metallic=0.0, norm_strength=0.95, tint=(0.76, 0.72, 0.64))

# Clear front right bay (X=+2, Y=-3) and Pillar at (3, -3) to open a WIDE 4.0m Scooter Garage Bay (X = +1..+5)!
for o in list(col_m4.objects):
    # Front Panel at X=+2, Y=-3
    if o.data == mesh_panel and abs(o.location.y + 3.0) < 0.2 and o.location.x > 0.5:
        bpy.data.objects.remove(o, do_unlink=True)
    # Front intermediate Pillar at (3.0, -3.0) so 4m garage bay is completely open!
    elif o.name.startswith("Pillar") and abs(o.location.y + 3.0) < 0.2 and abs(o.location.x - 3.0) < 0.2:
        bpy.data.objects.remove(o, do_unlink=True)

# Fill back-right bay (X=+4, Y=+3) with solid panel so garage rear wall is solid
def place_inst(name, mesh, loc, rot=(0,0,0), parent=root):
    o = bpy.data.objects.new(name, mesh)
    o.location = loc; o.rotation_euler = rot; o.parent = parent
    col_m4.objects.link(o)
    return o

place_inst("Panel_Back_05", mesh_panel, (4.0, 3.0, 0.2), (0, 0, math.pi))

# Front Bay 3 (X=0, Y=-3): Central Audit Office Entrance Door + Step
place_inst("Portal_Front_Audit", mesh_portal, (0.0, -3.0, 0.2), (0, 0, 0))
place_inst("Step_Front_Audit",   mesh_step,   (0.0, -3.21, 0.0), (0, 0, 0))
obj_front_door = place_inst("Door_HingeLeft_Front", mesh_door, (-0.697, -3.075, 0.215), (0, 0, 0))

# ==============================================================================
# 2. Build Crisp M4 PBR Materials (including REAL Payphone PBR maps!)
# ==============================================================================
mat_m4_enamel  = make_pbr_mat("M4VIPEnamelMat", "M4VIP_Color.png", "M4VIP_Normal.png", roughness=0.26, metallic=0.22, norm_strength=0.28)
mat_m4_shutter = make_pbr_mat("M4ShutterMat",   "M4VIP_Color.png", "M4VIP_Normal.png", roughness=0.52, metallic=0.62, norm_strength=1.20)
mat_m4_fabric  = make_pbr_mat("M4FabricMat",    "M4VIP_Color.png", "M4VIP_Normal.png", roughness=0.88, metallic=0.0,  norm_strength=0.65)
mat_m4_sign    = make_pbr_mat("AuditVIPSignMat","AuditVIPSign.png", "TinNormal.png",   roughness=0.46, metallic=0.14, norm_strength=0.30)
mat_brass      = make_pbr_mat("M4BrassMat",     "ScrapBrass_Color.png", "ScrapBrass_Normal.png", roughness=0.30, metallic=0.85, norm_strength=0.90)
mat_rust       = make_pbr_mat("M4IronBarMat",   "ScrapRust_Color.png", "ScrapRust_Normal.png",   roughness=0.58, metallic=0.72, norm_strength=0.75, tint=(0.45, 0.48, 0.52))
mat_beacon     = make_pbr_mat("M4BeaconGlowMat","HotlinePhone_Color.png", "HotlinePhone_Normal.png",
                              roughness=0.16, metallic=0.05, norm_strength=1.25,
                              emission_color=(1.0, 0.52, 0.12), emission_strength=1.65)
mat_headlight  = make_pbr_mat("M4HeadlightMat", "HotlinePhone_Color.png", "HotlinePhone_Normal.png",
                              roughness=0.12, metallic=0.0, norm_strength=0.4,
                              emission_color=(1.0, 0.92, 0.72), emission_strength=2.2)
mat_pay_body   = make_gltf_pbr_mat("PayphoneBodyMat", "PayphoneBody_Color.png", "PayphoneBody_Normal.png", "PayphoneBody_MR.png", 1.0)
mat_pay_hs     = make_gltf_pbr_mat("PayphoneHandsetMat", "PayphoneHandset_Color.png", "PayphoneHandset_Normal.png", "PayphoneHandset_MR.png", 1.0)
mat_vespa      = make_gltf_pbr_mat("VespaScootyMat", "VespaScooty_Color.png", "VespaScooty_Normal.png", "VespaScooty_MR.png", 1.0)
mat_sal        = bpy.data.materials["Sal"]
mat_iron       = bpy.data.materials["Iron"]
mat_steel      = bpy.data.materials["Steel"]
mat_red        = bpy.data.materials["Red"]
mat_brick      = bpy.data.materials["Brick"]

UV_SCOOT_PAINT = px_uv(12, 12, 244, 186)
UV_SCOOT_STRIPE= px_uv(12, 198, 244, 224)
UV_SPEEDO      = px_uv(264, 8, 504, 248)
UV_SEAT        = px_uv(12, 268, 244, 500)
UV_PLATE       = px_uv(262, 262, 506, 380)
UV_TIRE        = px_uv(264, 392, 504, 504)
UV_SHUTTER     = px_uv(518, 6, 1018, 506)
UV_VIP_PLAQUE  = px_uv(10, 522, 502, 758)
UV_GAMCHA      = px_uv(8, 774, 504, 1018)
UV_AUDIT_BOARD = px_uv(522, 522, 1014, 832)
UV_AUDIT_FILE  = px_uv(524, 842, 774, 1012)
UV_AUDIT_SEAL  = px_uv(786, 842, 1012, 1012)
UV_FRESNEL     = px_uv(530, 848, 1006, 1006)

def make_lib_part(part_name, bm, mats, recalc=True):
    mesh = bpy.data.meshes.get(part_name) or bpy.data.meshes.new(part_name)
    finalize_mesh(mesh, bm, mats, recalc_normals=recalc)
    o = bpy.data.objects.new(f"LIB_{part_name}", mesh)
    col_lib.objects.link(o)
    return mesh

# ==============================================================================
# 3. Build 7 New Reusable M4 Modules + Real Payphone inside VIP Cell!
# ==============================================================================

# --- PART 1: M4_PrisonGrille (Full-height 2m heavy forged-iron barred detention bay!) ---
# Origin at (0,0,0) = floor center of 2.0m x 3.0m barred bay!
bm = bmesh.new()
# Low clay-brick curb plinth at base of bars (matches rest of building's brick skirt!)
add_box(bm, 0.0, 0.0, 0.22, 1.92, 0.22, 0.44, mat_idx=2, bevel=0.008, uv_scale=1.0)
# Heavy forged steel outer rectangular frame (Z = 0.44..2.94, X = -0.92..+0.92)
add_box(bm, 0.0, 0.0, 0.47, 1.88, 0.09, 0.065, mat_idx=0, bevel=0.004, uv_scale=1.6)
add_box(bm, 0.0, 0.0, 2.91, 1.88, 0.09, 0.065, mat_idx=0, bevel=0.004, uv_scale=1.6)
for sx in (-0.91, 0.91):
    add_box(bm, sx, 0.0, 1.69, 0.065, 0.09, 2.48, mat_idx=0, bevel=0.004, uv_scale=1.6)
# Three heavy horizontal tie-flat rails piercing the vertical bars
for hz in (1.05, 1.72, 2.38):
    add_box(bm, 0.0, 0.0, hz, 1.84, 0.065, 0.045, mat_idx=0, bevel=0.003, uv_scale=1.8)
# 11 thick round vertical forged iron prison bars (unmistakable from Market Street!)
for i in range(11):
    bx = -0.78 + i * (1.56 / 10.0)
    add_cyl(bm, bx, 0.0, 1.69, 0.019, 0.019, 2.46, segs=10, mat_idx=0)
mesh_grille = make_lib_part("M4_PrisonGrille", bm, [mat_rust, mat_iron, mat_brick])

# --- PART 2: M4_CellDoor (Hinged Barred Iron VIP Detention Cell Gate, left hinge pivot (0,0,0)!) ---
# Width 1.44m (X = 0.0..1.44), Height 2.38m (Z = 0.0..2.38)
bm = bmesh.new()
add_box(bm, 0.03, 0.0, 1.19, 0.06, 0.075, 2.38, mat_idx=0, bevel=0.004, uv_scale=1.8)
add_box(bm, 1.41, 0.0, 1.19, 0.06, 0.075, 2.38, mat_idx=0, bevel=0.004, uv_scale=1.8)
for hz in (0.05, 0.78, 1.56, 2.33):
    add_box(bm, 0.72, 0.0, hz, 1.42, 0.065, 0.055, mat_idx=0, bevel=0.003, uv_scale=1.8)
for i in range(8):
    bx = 0.16 + i * (1.12 / 7.0)
    add_cyl(bm, bx, 0.0, 1.19, 0.017, 0.017, 2.28, segs=10, mat_idx=0)
# Heavy brass padlock box & sliding deadbolt on the right stile
add_box(bm, 1.32, 0.0, 1.12, 0.18, 0.095, 0.24, mat_idx=0, bevel=0.005, uv_scale=2.0)
add_box(bm, 1.34, -0.055, 1.06, 0.065, 0.032, 0.072, mat_idx=1, bevel=0.004, uv_scale=4.0)
# Twin steel barrel hinges on the left stile (X=0.0)
for hz in (0.42, 1.96):
    add_cyl(bm, 0.0, 0.0, hz, 0.024, 0.024, 0.14, segs=10, mat_idx=1)
mesh_celldoor = make_lib_part("M4_CellDoor", bm, [mat_rust, mat_brass])

# --- PART 3: M4_VIPBench (VIP Detention Wooden Cot/Bench w/ Woven Striped Gamcha/Chador Blanket & Bolster Pillow!) ---
# Origin at (0,0,0) = floor center under cot (1.96m long along X, 0.88m wide along Y)
bm = bmesh.new()
# Heavy Sal timber cot frame & turned corner posts
for lx in (-0.92, 0.92):
    for ly in (-0.38, 0.38):
        add_box(bm, lx, ly, 0.25, 0.085, 0.085, 0.50, mat_idx=0, bevel=0.006, uv_scale=1.4)
add_box(bm, 0.0, 0.0, 0.42, 1.94, 0.84, 0.09, mat_idx=0, bevel=0.008, uv_scale=1.0)
# Tall wooden headboard on left end (X = -0.94)
add_box(bm, -0.94, 0.0, 0.72, 0.07, 0.86, 0.52, mat_idx=0, bevel=0.008, uv_scale=1.2)
# Cushioned mattress & woven Bangladeshi striped chador/gamcha blanket (Region C bottom!)
add_box(bm, 0.02, 0.0, 0.54, 1.80, 0.78, 0.15, mat_idx=1, bevel=0.026, uv_region=UV_GAMCHA, front_axis='+Z')
# Hanging chador drape flap on front edge
add_box(bm, 0.18, -0.405, 0.42, 1.24, 0.028, 0.26, mat_idx=1, bevel=0.006, uv_region=UV_GAMCHA, front_axis='-Y')
# Plush cylindrical Bangladeshi VIP bolster pillow ("কোলবালিশ") at headboard!
add_cyl(bm, -0.72, 0.0, 0.69, 0.125, 0.125, 0.64, segs=16, mat_idx=1, rot_euler=(math.pi/2, 0, 0), uv_region=UV_GAMCHA)
mesh_vipbench = make_lib_part("M4_VIPBench", bm, [mat_sal, mat_m4_fabric])

# --- PART 4: M4_GarageShutter (Corrugated Steel Roll-Up Garage Shutter, top pivot (0,0,0) for Shutter_Open!) ---
# Width 3.84m (spanning 4m garage bay X=+1..+5), Height 2.38m descending from Z=0 down to Z=-2.38!
bm = bmesh.new()
add_box(bm, 0.0, 0.0, -1.19, 3.84, 0.048, 2.38, mat_idx=0, bevel=0.003, uv_region=UV_SHUTTER, front_axis='-Y')
# Bottom reinforced steel angle bar + twin chrome pull handles!
add_box(bm, 0.0, -0.015, -2.37, 3.86, 0.085, 0.065, mat_idx=1, bevel=0.004, uv_scale=1.8)
for hx in (-1.15, 1.15):
    add_box(bm, hx, -0.065, -2.35, 0.22, 0.028, 0.032, mat_idx=2, bevel=0.004, uv_scale=3.0)
mesh_shutter = make_lib_part("M4_GarageShutter", bm, [mat_m4_shutter, mat_rust, mat_steel])

# --- PART 5: M4_Scooter (Real Sculpted Vespa Scooty from E:\0_CorruptionSimulator\vespa-scooty, recolored muted vintage teal, optimized + "ঢাকা মেট্রো-হ ১০-০৪২০" Plate!) ---
bpy.ops.wm.obj_import(filepath=VESPA_OBJ)
v_obj = bpy.data.objects["model_0"]
v_mw  = v_obj.matrix_world.copy()
# Apply exact orientation (X=-z, Y=x, Z=-y+0.013) & real-world Vespa scale (1.86m long) right into mesh data!
S_V = 1.86 / 4.640
for vert in v_obj.data.vertices:
    w = v_mw @ vert.co
    vert.co = Vector((-w.z, w.x, -w.y + 0.013)) * S_V
v_obj.matrix_world = Matrix.Identity(4)
v_obj.data.update()

# Optimize cleanly from 36,277 tris -> ~6,500 tris while preserving UV seams & smooth Vespa silhouette!
raw_tris = sum(len(p.vertices) - 2 for p in v_obj.data.polygons)
dec = v_obj.modifiers.new("OptVespa", type='DECIMATE')
dec.decimate_type = 'COLLAPSE'
dec.ratio = 0.19
dec.delimit = {'UV'}
bpy.ops.object.select_all(action='DESELECT')
v_obj.select_set(True); bpy.context.view_layer.objects.active = v_obj
bpy.ops.object.modifier_apply(modifier="OptVespa")
opt_tris = sum(len(p.vertices) - 2 for p in v_obj.data.polygons)
print(f"VESPA_OPTIMIZATION: {raw_tris} -> {opt_tris} tris")

# Copy optimized Vespa mesh into bmesh, assign slot 0 (VespaScootyMat), and mount crisp Bangladeshi "ঢাকা মেট্রো-হ ১০-০৪২০" license plates (slot 1: M4VIPEnamelMat)!
bm = bmesh.new(); bm.from_mesh(v_obj.data)
for f in bm.faces:
    f.material_index = 0
    f.smooth = True
bpy.data.objects.remove(v_obj, do_unlink=True)

# Front Bangladeshi Green License Plate ("ঢাকা মেট্রো-হ ১০-০৪২০") mounted cleanly proud & parallel to upper front legshield!
# Legshield leans backward (dy/dz > 0 -> negative X rotation tilts top toward +Y, bottom toward -Y!).
# At z=0.80, legshield nose is at y=-0.531 (tie ridge at -0.58); mounting at y=-0.618 stands crisp & flush with zero clip!
add_box(bm, 0.0, -0.618, 0.79, 0.21, 0.012, 0.108, mat_idx=1, bevel=0.002, rot_euler=(-0.52, 0, 0), uv_region=UV_PLATE, front_axis='-Y')
add_box(bm, 0.0, -0.608, 0.784, 0.224, 0.014, 0.120, mat_idx=2, bevel=0.002, rot_euler=(-0.52, 0, 0), uv_scale=4.0)
# Twin matte-black mounting standoffs anchoring front plate bracket solidly to legshield
for sx in (-0.065, 0.065):
    add_box(bm, sx, -0.575, 0.768, 0.018, 0.075, 0.022, mat_idx=2, bevel=0.002, rot_euler=(-0.52, 0, 0), uv_scale=4.0)

# Rear Bangladeshi Green License Plate ("ঢাকা মেট্রো-হ ১০-০৪২০") mounted flush on rear mudguard bracket below ruby taillight!
# Rear tail slopes forward as Z rises (dy/dz < 0 -> positive X rotation tilts top toward -Y, bottom toward +Y!).
add_box(bm, 0.0,  0.888, 0.455, 0.22, 0.012, 0.114, mat_idx=1, bevel=0.002, rot_euler=(0.30, 0, 0), uv_region=UV_PLATE, front_axis='+Y')
add_box(bm, 0.0,  0.878, 0.458, 0.234, 0.014, 0.126, mat_idx=2, bevel=0.002, rot_euler=(0.30, 0, 0), uv_scale=4.0)
for sx in (-0.065, 0.065):
    add_box(bm, sx, 0.845, 0.468, 0.018, 0.070, 0.022, mat_idx=2, bevel=0.002, rot_euler=(0.30, 0, 0), uv_scale=4.0)

mesh_scooter = make_lib_part("M4_Scooter", bm, [mat_vespa, mat_m4_enamel, mat_iron], recalc=False)

# --- PART 6: M4_AuditBoard (Framed Audit Investigation Wall Board + VIP Plaque + Red-Flagged File Stack!) ---
bm = bmesh.new()
add_box(bm, 0.0, 0.015, 0.0, 1.04, 0.042, 0.72, mat_idx=0, bevel=0.008, uv_scale=1.4)
add_box(bm, 0.0, -0.012, 0.0, 0.96, 0.012, 0.64, mat_idx=1, bevel=0.002, uv_region=UV_AUDIT_BOARD, front_axis='-Y')
mesh_auditboard = make_lib_part("M4_AuditBoard", bm, [mat_sal, mat_m4_fabric])

# --- PART 7: M4_VIPPlaque + M4_BeaconLamp + M4Sign_Bangla ---
bm = bmesh.new()
add_box(bm, 0.0, 0.012, 0.0, 0.86, 0.032, 0.44, mat_idx=0, bevel=0.006, uv_scale=1.6)
add_box(bm, 0.0, -0.010, 0.0, 0.80, 0.010, 0.39, mat_idx=1, bevel=0.002, uv_region=UV_VIP_PLAQUE, front_axis='-Y')
mesh_vipplaque = make_lib_part("M4_VIPPlaque", bm, [mat_rust, mat_m4_enamel])

# Glowing Amber Municipal Audit Beacon Lamp on a neat wall-mounted cast-iron gooseneck bracket below eaves (zero roof clipping!)
bm = bmesh.new()
add_box(bm, 0.0, 0.16, -0.02, 0.14, 0.04, 0.16, mat_idx=0, bevel=0.004, uv_scale=2.0)  # vertical wall mount plate
add_box(bm, 0.0, 0.08,  0.00, 0.08, 0.18, 0.055, mat_idx=0, bevel=0.005, uv_scale=2.0) # horizontal arm
add_cyl(bm, 0.0, 0.0, 0.065, 0.085, 0.105, 0.09, segs=16, mat_idx=2)
add_uv_sphere(bm, 0.0, 0.0, 0.21, 0.135, 0.135, 0.145, segs=18, rings=12, mat_idx=1, uv_region=UV_FRESNEL)
add_cyl(bm, 0.0, 0.0, 0.21, 0.145, 0.145, 0.016, segs=18, mat_idx=0)
add_cyl(bm, 0.0, 0.0, 0.365, 0.042, 0.024, 0.022, segs=12, mat_idx=2)
mesh_beacon = make_lib_part("M4_BeaconLamp", bm, [mat_rust, mat_beacon, mat_brass])

bm = bmesh.new()
add_box(bm, 0.0, 0.014, 0.0, 1.88, 0.052, 0.64, mat_idx=0, bevel=0.008, uv_scale=1.2)
add_box(bm, 0.0, -0.018, 0.0, 1.80, 0.012, 0.58, mat_idx=1, bevel=0.002, uv_region=(0.0, 1.0, 0.0, 1.0), front_axis='-Y')
for bx in (-0.68, 0.68):
    add_box(bm, bx, 0.06, 0.34, 0.048, 0.14, 0.10, mat_idx=2, bevel=0.003, uv_scale=2.0)
mesh_m4sign = make_lib_part("M4Sign_Bangla", bm, [mat_rust, mat_m4_sign, mat_iron])

# ==============================================================================
# 4. Import REAL Sculpted Payphone into the Barred VIP Detention Cell!
#    ("Jailed players can still make prank calls!")
# ==============================================================================
bpy.ops.import_scene.fbx(filepath=PAYPHONE_FBX)
fbx_obj = bpy.data.objects["Object002"]
fbx_mw  = fbx_obj.matrix_world.copy()
fbx_bm  = bmesh.new(); fbx_bm.from_mesh(fbx_obj.data); fbx_bm.faces.ensure_lookup_table()
fbx_uv  = fbx_bm.loops.layers.uv["UVChannel_1"]

S_P = 0.54 / 2.60
RAW_O = Vector((2.874, 0.577, -1.100))
def to_pay_local(v_co): return (fbx_mw @ v_co - RAW_O) * S_P

vis = set(); islands = []
for f in fbx_bm.faces:
    if f.index in vis: continue
    stack = [f]; vis.add(f.index); comp = []
    while stack:
        cur = stack.pop(); comp.append(cur)
        for e in cur.edges:
            for nf in e.link_faces:
                if nf.index not in vis: vis.add(nf.index); stack.append(nf)
    islands.append(comp)
body_isl, hs_isl, hk_isl = [], None, None
for comp in islands:
    mi = comp[0].material_index; n = len(comp)
    if mi == 1 and n > 120: hs_isl = comp
    elif mi == 0 and 19 <= n <= 25: hk_isl = comp
    else: body_isl.append(comp)

def copy_isl(t_bm, isls, mat_map, off=Vector()):
    uv_dst = t_bm.loops.layers.uv.verify(); vmap = {}
    for comp in isls:
        for f in comp:
            nvs = []
            for v in f.verts:
                if v.index not in vmap: vmap[v.index] = t_bm.verts.new(to_pay_local(v.co) - off)
                nvs.append(vmap[v.index])
            try: nf = t_bm.faces.new(nvs)
            except ValueError: continue
            nf.material_index = mat_map[f.material_index]; nf.smooth = f.smooth
            for ls, ld in zip(f.loops, nf.loops): ld[uv_dst].uv = ls[fbx_uv].uv.copy()

hs_pts = [to_pay_local(v.co) for f in hs_isl for v in f.verts]
HS_PIV = Vector((0.5*(min(p.x for p in hs_pts)+max(p.x for p in hs_pts)), 0.5*(min(p.y for p in hs_pts)+max(p.y for p in hs_pts)), min(p.z for p in hs_pts)+0.65*(max(p.z for p in hs_pts)-min(p.z for p in hs_pts))))
hk_pts = [to_pay_local(v.co) for f in hk_isl for v in f.verts]
HK_PIV = Vector((0.5*(min(p.x for p in hk_pts)+max(p.x for p in hk_pts)), max(p.y for p in hk_pts), 0.5*(min(p.z for p in hk_pts)+max(p.z for p in hk_pts))))

bm_pb = bmesh.new(); copy_isl(bm_pb, body_isl, {0: 0, 1: 1})
mesh_vip_phone = make_lib_part("M4_VIPPhoneBody", bm_pb, [mat_pay_body, mat_pay_hs], recalc=False)
bm_ph = bmesh.new(); copy_isl(bm_ph, [hs_isl], {1: 0}, off=HS_PIV)
mesh_vip_hs = make_lib_part("M4_VIPPhoneHandset", bm_ph, [mat_pay_hs], recalc=False)
bm_pk = bmesh.new(); copy_isl(bm_pk, [hk_isl], {0: 0}, off=HK_PIV)
mesh_vip_hk = make_lib_part("M4_VIPPhoneHook", bm_pk, [mat_pay_body], recalc=False)
fbx_bm.free(); bpy.data.objects.remove(fbx_obj, do_unlink=True)

# ==============================================================================
# 5. Assemble M4_AuditVIP Cleanly (VIP Barred Cell | Audit Desk | 4m Scooter Garage!)
# ==============================================================================
# Front Bay 1 (X=-4, Y=-3): STREET-FACING BARRED VIP CELL WINDOW GRILLE (matches 11-Civic.png!)
place_inst("M4_PrisonGrille_Front", mesh_grille, (-4.0, -3.0, 0.20))
# Interior Barred Cell Partition along X=-1.0 (Y=-2.0 and Y=+2.0 solid bars, center Y=0.0 hinged cell gate!)
place_inst("M4_PrisonGrille_IntF",  mesh_grille, (-1.0, -2.0, 0.20), (0, 0, math.pi/2))
place_inst("M4_PrisonGrille_IntB",  mesh_grille, (-1.0,  2.0, 0.20), (0, 0, math.pi/2))
obj_celldoor = place_inst("M4_CellDoor", mesh_celldoor, (-1.0, -0.72, 0.20), (0, 0, math.pi/2))

# VIP Cell Furnishings (Left Room X=-5..-1): Comfy Striped Gamcha Cot + REAL Prank-Call Payphone!
place_inst("M4_VIPBench", mesh_vipbench, (-3.65, 1.95, 0.20), (0, 0, 0.0))
# Mount Real Payphone inside VIP cell on back-right cell wall (facing -Y straight toward street bars so you can see it from outside!)
obj_vip_phone = place_inst("M4_VIPPhoneBody", mesh_vip_phone, (-2.05, 2.86, 1.48))
obj_vip_hs    = place_inst("M4_VIPPhoneHandset", mesh_vip_hs, HS_PIV, parent=obj_vip_phone)
obj_vip_hk    = place_inst("M4_VIPPhoneHook",    mesh_vip_hk, HK_PIV, parent=obj_vip_phone)

# Exterior VIP Plaque on Bay 2 (X=-2, Y=-3.12), Municipal Signboard (X=0, Y=-3.14), Amber Audit Beacon cleanly mounted below eaves!
place_inst("M4_VIPPlaque_Ext", mesh_vipplaque, (-2.0, -3.12, 1.65))
place_inst("M4Sign_Bangla",    mesh_m4sign,    ( 0.0, -3.14, 2.74))
obj_beacon = place_inst("M4_BeaconLamp", mesh_beacon, (-2.0, -3.26, 2.52))

# Center Audit Desk & Red-Flagged Audit Files (X=-0.1..+1.3, back half of center bay)
place_inst("M4_AuditDesk",    mesh_desk,   (0.20, 1.95, 0.20), (0, 0, 0.0))
place_inst("M4_AuditStool",   mesh_stool,  (0.20, 1.15, 0.20), (0, 0, 0.22))
place_inst("M4_AuditArchive", mesh_arch,   (1.85, 2.58, 0.20), (0, 0, 0.0))
place_inst("M4_AuditLedger",  mesh_ledger, (-0.18, 1.92, 1.00), (0, 0, 0.08))
place_inst("M4_AuditPrinter", mesh_print,  (0.55, 2.02, 1.00), (0, 0, -0.15))
place_inst("M4_AuditBoard",   mesh_auditboard, (0.20, 2.87, 1.86))

# Right 4.0m Scooter Garage Bay (X = +1..+5): Roll-Up Shutter + Overhead Guide Hood + Concrete Apron + VIP Scooter!
# Shutter hood & side tracks built into one small static frame mesh or placed cleanly at top of bay (Z = 3.04)
bm_gh = bmesh.new()
# Overhead galvanized roller housing box (X=+3.0, Y=-3.05, Z=3.02)
add_box(bm_gh, 3.0, -3.06, 3.02, 3.96, 0.28, 0.28, mat_idx=0, bevel=0.008, uv_scale=1.2)
# Side steel vertical guide tracks at X=+1.06 and X=+4.94
for sx in (1.06, 4.94):
    add_box(bm_gh, sx, -3.02, 1.60, 0.075, 0.11, 2.76, mat_idx=0, bevel=0.004, uv_scale=1.6)
# Concrete sloped driveway apron ramp at front of 4m garage bay (Y = -3.0..-3.62, Z = 0.0..0.20)
add_box(bm_gh, 3.0, -3.30, 0.08, 3.92, 0.62, 0.16, mat_idx=1, bevel=0.012, rot_euler=(0.18, 0, 0), uv_scale=1.0)
# Red steel mechanic toolbox & oil drum + sealed Audit File Folder stack!
add_box(bm_gh, 4.48, 2.35, 0.36, 0.56, 0.28, 0.32, mat_idx=2, bevel=0.008, uv_scale=2.0)
add_cyl(bm_gh, 4.42, 1.65, 0.56, 0.24, 0.24, 0.72, segs=16, mat_idx=0)
# Red-flagged Audit File Folders sitting on Audit Desk at (0.18, 1.90, 1.01)
add_box(bm_gh, 0.18, 1.90, 1.015, 0.28, 0.22, 0.03, mat_idx=3, bevel=0.002, rot_euler=(0,0,-0.12), uv_region=UV_AUDIT_FILE, front_axis='+Z')
add_box(bm_gh, 0.22, 1.88, 1.046, 0.26, 0.20, 0.025, mat_idx=3, bevel=0.002, rot_euler=(0,0,0.08), uv_region=UV_AUDIT_SEAL, front_axis='+Z')
mesh_gh = bpy.data.meshes.new("M4_GarageHardware")
finalize_mesh(mesh_gh, bm_gh, [mat_rust, bpy.data.materials["Dust"], mat_red, mat_m4_fabric])
place_inst("M4_GarageHardware", mesh_gh, (0.0, 0.0, 0.0))

# Roll-Up Garage Shutter (rests raised OPEN leaving 2.28m clearance so VIP Scooter is proudly visible; closes & opens in Shutter_Open!)
# At scale_z = 0.22 (curled up neatly inside top hood!), Z = 2.92 -> bottom at 2.40m!
obj_shutter = place_inst("M4_GarageShutter", mesh_shutter, (3.0, -3.02, 2.92))
obj_shutter.scale = (1.0, 1.0, 0.22)

# Park the Vintage Bangladeshi VIP Scooter ("ঢাকা মেট্রো-হ ১০-০৪২০") at a proud 3/4 angle inside the open 4m garage bay!
place_inst("M4_Scooter", mesh_scooter, (3.05, -0.35, 0.20), (0, 0, -0.65))

# ==============================================================================
# 6. Lightweight Walkable Collision (M4_AuditVIP-colonly)
# ==============================================================================
bm_col = bmesh.new()
col_boxes = [
    (0.0, 0.0, 0.10, 10.0, 6.0, 0.20),       # Floor slab
    (0.0, -3.21, 0.08, 2.0, 0.42, 0.16),     # Front audit step
    (3.0, -3.30, 0.08, 3.9, 0.60, 0.16),     # Garage ramp
    (0.0,  3.00, 1.70, 10.0, 0.22, 3.00),    # Back wall
    (-5.00, 0.00, 1.70, 0.22, 6.0, 3.00),    # West wall
    ( 5.00, 0.00, 1.70, 0.22, 6.0, 3.00),    # East wall
    # Front wall: barred VIP cell + Bay 2 (X=-5..-0.8), leaving Bay 3 doorway (X=-0.8..+0.8) & 4m garage bay (X=+1..+5) OPEN!
    (-2.90, -3.00, 1.70, 4.20, 0.22, 3.00),
    # Interior barred cell partition split around cell gate at Y=0
    (-1.00, -1.90, 1.70, 0.18, 2.20, 3.00),
    (-1.00,  1.90, 1.70, 0.18, 2.20, 3.00),
    # Roof prism
    (0.0, 0.0, 3.85, 10.3, 6.6, 1.30),
    # Interior props (VIP cot, audit desk, archive rack, scooter)
    (-3.65, 1.95, 0.55, 1.95, 0.90, 0.80),
    ( 0.20, 1.95, 0.60, 1.50, 0.85, 0.85),
    ( 1.85, 2.58, 1.05, 1.35, 0.55, 1.80),
    ( 3.05, -0.35, 0.65, 0.72, 1.65, 1.10),
]
for cx, cy, cz, sx, sy, sz in col_boxes:
    add_box(bm_col, cx, cy, cz, sx, sy, sz, mat_idx=0, uv_scale=1.0)
mesh_col = bpy.data.meshes.new("StaticBounds_M4_AuditVIP")
finalize_mesh(mesh_col, bm_col, [mat_iron])
obj_col = bpy.data.objects.new("M4_AuditVIP-colonly", mesh_col)
obj_col.parent = root; obj_col.hide_render = True; obj_col.hide_viewport = True
col_m4.objects.link(obj_col)

# ==============================================================================
# 7. FOUR NLA-Track Animations: Shutter_Open, Cell_Open, Open_Front, Handset_Ring!
# ==============================================================================
bpy.context.scene.frame_start = 1; bpy.context.scene.frame_end = 60; bpy.context.scene.render.fps = 24
def bake_to_nla(obj, clip_name, keys_fn, f_end):
    act = bpy.data.actions.new(name=f"{clip_name}_{obj.name}")
    obj.animation_data_create(); obj.animation_data.action = act
    keys_fn(obj)
    tr = obj.animation_data.nla_tracks.new(); tr.name = clip_name
    st = tr.strips.new(clip_name, 1, act); st.action_frame_start = 1; st.action_frame_end = f_end
    obj.animation_data.action = None

# 1) Shutter_Open (48f): rolls down cleanly to seal garage bay (scale_z=1.0 -> Z=0.54) and smoothly rolls back open (0.22)!
def shutter_keys(o):
    for fr, sz in [(1, 0.22), (16, 1.00), (30, 1.00), (48, 0.22)]:
        o.scale = (1.0, 1.0, sz); o.keyframe_insert("scale", frame=fr)
bake_to_nla(obj_shutter, "Shutter_Open", shutter_keys, 48)

# 2) Cell_Open (40f): heavy iron jail cell gate swings open 95 deg!
base_cell_rz = obj_celldoor.rotation_euler.z
def cell_keys(o):
    for fr, dz in [(1, 0.0), (14, math.radians(-95.0)), (28, math.radians(-95.0)), (40, 0.0)]:
        o.rotation_euler = (0, 0, base_cell_rz + dz); o.keyframe_insert("rotation_euler", frame=fr)
bake_to_nla(obj_celldoor, "Cell_Open", cell_keys, 40)

# 3) Open_Front (40f): main Audit Office front door swings open 95 deg!
def fdoor_keys(o):
    for fr, dz in [(1, 0.0), (14, math.radians(-95.0)), (28, math.radians(-95.0)), (40, 0.0)]:
        o.rotation_euler = (0, 0, dz); o.keyframe_insert("rotation_euler", frame=fr)
bake_to_nla(obj_front_door, "Open_Front", fdoor_keys, 40)

# 4) Handset_Ring (60f): VIP jail cell prank-call payphone handset hops/rattles + hook chatters + amber beacon pulses!
def ring_hs(o):
    o.location = HS_PIV; o.rotation_euler = (0,0,0)
    o.keyframe_insert("location", frame=1); o.keyframe_insert("rotation_euler", frame=1)
    for br in (range(2, 15, 2), range(20, 33, 2)):
        for idx, fr in enumerate(br):
            sgn = 1.0 if (idx % 2 == 0) else -1.0
            o.location = HS_PIV + Vector((sgn*0.005, -0.010, 0.012))
            o.rotation_euler = (sgn*0.085, sgn*0.13, -sgn*0.07)
            o.keyframe_insert("location", frame=fr); o.keyframe_insert("rotation_euler", frame=fr)
        o.location = HS_PIV; o.rotation_euler = (0,0,0)
        o.keyframe_insert("location", frame=list(br)[-1]+2); o.keyframe_insert("rotation_euler", frame=list(br)[-1]+2)
    for hf in (19, 60):
        o.location = HS_PIV; o.rotation_euler = (0,0,0)
        o.keyframe_insert("location", frame=hf); o.keyframe_insert("rotation_euler", frame=hf)

def ring_hk(o):
    o.rotation_euler = (0,0,0); o.keyframe_insert("rotation_euler", frame=1)
    for br in (range(2, 15, 2), range(20, 33, 2)):
        for idx, fr in enumerate(br):
            o.rotation_euler = (-0.18 if idx%2==0 else -0.06, 0, 0); o.keyframe_insert("rotation_euler", frame=fr)
        o.rotation_euler = (0,0,0); o.keyframe_insert("rotation_euler", frame=list(br)[-1]+2)
    for hf in (19, 60):
        o.rotation_euler = (0,0,0); o.keyframe_insert("rotation_euler", frame=hf)

def ring_bcn(o):
    o.scale = (1,1,1); o.keyframe_insert("scale", frame=1)
    for bs in (2, 20):
        o.scale = (1.09, 1.09, 1.09); o.keyframe_insert("scale", frame=bs+4)
        o.scale = (1.00, 1.00, 1.00); o.keyframe_insert("scale", frame=bs+12)
    o.scale = (1,1,1); o.keyframe_insert("scale", frame=60)

bake_to_nla(obj_vip_hs, "Handset_Ring", ring_hs, 60)
bake_to_nla(obj_vip_hk, "Handset_Ring", ring_hk, 60)
bake_to_nla(obj_beacon, "Handset_Ring", ring_bcn, 60)

# Reset rest poses cleanly
obj_shutter.scale = (1.0, 1.0, 0.22)
obj_celldoor.rotation_euler = (0, 0, base_cell_rz)
obj_front_door.rotation_euler = (0, 0, 0)
obj_vip_hs.location = HS_PIV; obj_vip_hs.rotation_euler = (0,0,0)
obj_vip_hk.location = HK_PIV; obj_vip_hk.rotation_euler = (0,0,0)
obj_beacon.scale = (1,1,1)

for blk in (bpy.data.materials, bpy.data.images, bpy.data.meshes):
    for item in list(blk):
        if item.users == 0: blk.remove(item)

# ==============================================================================
# 8. Export All 9 New Reusable M4 Parts + M4_AuditVIP.glb/.gltf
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

vl_lib = bpy.context.view_layer.layer_collection.children["M4_Parts_Library"]
vl_lib.exclude = False
m4_parts = ("M4_PrisonGrille", "M4_CellDoor", "M4_VIPBench", "M4_GarageShutter", "M4_Scooter", "M4_AuditBoard", "M4_VIPPlaque", "M4_BeaconLamp", "M4Sign_Bangla")
for pname in m4_parts:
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
for o in col_m4.objects: o.select_set(True)
bpy.context.view_layer.objects.active = root
glb_b = os.path.join(RV, "Buildings", "M4_AuditVIP.glb")
gltf_b = os.path.join(RV, "GodotKit", "Buildings", "M4_AuditVIP.gltf")
bpy.ops.export_scene.gltf(filepath=glb_b, export_format='GLB', use_selection=True, export_yup=True, export_apply=False, export_texcoords=True, export_normals=True, export_tangents=True, export_materials='EXPORT', export_animations=True, export_animation_mode='NLA_TRACKS')
obj_col.hide_viewport = True
bpy.ops.object.select_all(action='DESELECT')
patch_and_share(glb_b, gltf_b)

with open(glb_b, "rb") as f:
    raw = f.read(); jlen, _ = struct.unpack("<II", raw[12:20])
    print("M4_AUDITVIP_CLIPS:", [a["name"] for a in json.loads(raw[20:20+jlen]).get("animations", [])])

# ==============================================================================
# 9. Build Tea-Lane Warm Afternoon Studio + Save + Render 3 Previews!
# ==============================================================================
bm_g = bmesh.new(); bmesh.ops.create_grid(bm_g, x_segments=2, y_segments=2, size=45.0)
m_g = bpy.data.meshes.new("Studio_GroundMesh"); bm_g.to_mesh(m_g); bm_g.free()
mat_g = make_pbr_mat("Studio_GroundMat", "LimeColor.png", "LimeNormal.png", roughness=0.92, tint=(0.66, 0.56, 0.44))
m_g.materials.append(mat_g)
col_studio.objects.link(bpy.data.objects.new("Studio_Ground", m_g))

sun_d = bpy.data.lights.new("Sun_Afternoon", type='SUN')
sun_d.energy = 6.0; sun_d.color = (1.0, 0.737, 0.465); sun_d.angle = math.radians(2.8)
sun_o = bpy.data.objects.new("Sun_Afternoon", sun_d)
sun_o.location = (-10.0, -8.0, 10.0); sun_o.rotation_euler = (0.908, 0.175, -0.663)
col_studio.objects.link(sun_o)

for li, lpos in enumerate([(-3.0, 0.4, 2.75), (0.4, 1.0, 2.75), (3.1, -0.2, 2.75)]):
    ld = bpy.data.lights.new(f"M4_Lamp_{li}", type='POINT')
    ld.energy = 52.0; ld.color = (1.0, 0.86, 0.62); ld.shadow_soft_size = 0.35
    lo = bpy.data.objects.new(f"M4_Lamp_{li}", ld); lo.location = lpos; col_studio.objects.link(lo)

w = bpy.context.scene.world or bpy.data.worlds.new("World")
bpy.context.scene.world = w; w.use_nodes = True
bg = w.node_tree.nodes.get("Background")
if bg: bg.inputs[0].default_value = (0.68, 0.80, 1.0, 1.0); bg.inputs[1].default_value = 0.56

cam_d = bpy.data.cameras.new("Camera"); cam = bpy.data.objects.new("Camera", cam_d)
col_studio.objects.link(cam); bpy.context.scene.camera = cam

bpy.ops.file.pack_all()
bpy.ops.wm.save_as_mainfile(filepath=os.path.join(RV, "Buildings", "M4_AuditVIP.blend"), compress=True)

vis_objs = [o for o in col_m4.objects if o.type == 'MESH' and not o.hide_render]
print("M4_AUDITVIP_VISIBLE_TRIS:", sum(sum(len(p.vertices)-2 for p in o.data.polygons) for o in vis_objs))

# Frame live 3D viewport in Material Preview so the user immediately sees the new Vespa & Garage!
wm = bpy.context.window_manager
if wm and wm.windows:
    for area in wm.windows[0].screen.areas:
        if area.type == 'VIEW_3D':
            for space in area.spaces:
                if space.type == 'VIEW_3D':
                    space.shading.type = 'MATERIAL'
                    r3d = space.region_3d
                    r3d.view_perspective = 'PERSP'
                    r3d.view_location = Vector((3.05, -0.35, 0.90))
                    r3d.view_distance = 3.8
                    r3d.view_rotation = (Vector((3.05, -0.35, 0.90)) - Vector((2.35, -4.15, 1.55))).to_track_quat('-Z', 'Y')

scene = bpy.context.scene
scene.render.engine = 'CYCLES'; scene.cycles.samples = 36; scene.cycles.use_denoising = True
scene.render.resolution_x = 1280; scene.render.resolution_y = 800

if os.environ.get("SKIP_RENDER") != "1":
    if os.environ.get("ONLY_GARAGE") != "1":
        # Shot 1: Hero 3/4 Street View (Barred VIP Cell + Beacon + Audit Sign + Open 4m Scooter Garage!)
        cam.location = (-8.2, -10.2, 3.85)
        cam.rotation_euler = (Vector((0.2, -0.4, 1.75)) - cam.location).to_track_quat('-Z', 'Y').to_euler()
        cam.data.lens = 35
        scene.render.filepath = os.path.join(RV, "Previews", "M4_AuditVIP.png")
        bpy.ops.render.render(write_still=True)

        # Shot 2: VIP Barred Cell & Audit Office Interior (Bars, Striped Gamcha Cot, REAL Payphone on Cell Wall, Audit Board!)
        cam.location = (-3.65, -4.65, 1.65)
        cam.rotation_euler = (Vector((-2.65, 1.95, 1.38)) - cam.location).to_track_quat('-Z', 'Y').to_euler()
        cam.data.lens = 28
        scene.render.filepath = os.path.join(RV, "Previews", "M4_AuditVIP_Cell.png")
        bpy.ops.render.render(write_still=True)

    # Shot 3: Scooter Garage Close-Up (Real Sculpted Vintage Seafoam Vespa + "ঢাকা মেট্রো-হ ১০-০৪২০" Plate + Audit Desk!)
    cam.location = (1.55, -3.55, 1.38)
    cam.rotation_euler = (Vector((2.92, -0.15, 0.84)) - cam.location).to_track_quat('-Z', 'Y').to_euler()
    cam.data.lens = 35
    scene.render.filepath = os.path.join(RV, "Previews", "M4_AuditVIP_Garage.png")
    bpy.ops.render.render(write_still=True)

print("M4_AUDITVIP_BUILD_COMPLETE")
