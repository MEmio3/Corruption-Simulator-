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

def sweep_torus(bm, cx, cy, cz, R_maj, r_min, segs_maj=24, segs_min=10, mat_idx=0, axis='Y'):
    uv_l = bm.loops.layers.uv.verify()
    rings = []
    for i in range(segs_maj):
        a = math.tau * i / segs_maj
        ring = []
        for k in range(segs_min):
            b = math.tau * k / segs_min
            rad = R_maj + r_min * math.cos(b)
            off = r_min * math.sin(b)
            if axis == 'Y':
                p = Vector((cx + rad*math.cos(a), cy + off, cz + rad*math.sin(a)))
            else:
                p = Vector((cx + rad*math.cos(a), cy + rad*math.sin(a), cz + off))
            ring.append(bm.verts.new(p))
        rings.append(ring)
    for i in range(segs_maj):
        inext = (i + 1) % segs_maj
        for k in range(segs_min):
            kn = (k + 1) % segs_min
            f = bm.faces.new([rings[i][k], rings[inext][k], rings[inext][kn], rings[i][kn]])
            f.material_index = mat_idx; f.smooth = True
            for l, uv in zip(f.loops, [(i/segs_maj*2.0, k/segs_min), ((i+1)/segs_maj*2.0, k/segs_min), ((i+1)/segs_maj*2.0, (k+1)/segs_min), (i/segs_maj*2.0, (k+1)/segs_min)]):
                l[uv_l].uv = uv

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
# 1. Start from P_Hotline.blend (exact 4x4m Hotline Shell!) -> Convert to V1_TeamVault!
#    Matches 11-Civic.png: "Reuse 4x4 Hotline shell with numbered safe wheel,
#    fold-down cash slot and a second exit."
# ==============================================================================
col_v1 = bpy.data.collections["P_Hotline"]; col_v1.name = "V1_TeamVault"
col_lib = bpy.data.collections["Hotline_Parts_Library"]; col_lib.name = "Vault_Parts_Library"
root = bpy.data.objects["P_Hotline"]; root.name = "V1_TeamVault"

# Remove Hotline-specific objects (payphone, emblems, hotline sign, half-walls, old colonly)
for o in list(col_v1.objects):
    if any(o.name.startswith(p) for p in ("Hotline_", "HotlineSign", "HalfWall_", "P_Hotline-colonly")):
        bpy.data.objects.remove(o, do_unlink=True)
for o in bpy.data.objects:
    if o.animation_data: o.animation_data_clear()
for act in list(bpy.data.actions): bpy.data.actions.remove(act)

# Swap HotlinePurple -> Fortified Reinforced Concrete-Slate ("VaultPlaster")!
mat_purp = bpy.data.materials.get("HotlinePurple")
if mat_purp:
    mat_purp.name = "VaultPlaster"
    make_pbr_mat("VaultPlaster", "LimeColor.png", "LimeNormal.png", roughness=0.88, metallic=0.0, norm_strength=1.0, tint=(0.56, 0.62, 0.60))

# Build Vault PBR Materials (calibrated normal strengths for turned antique brass & cast iron!)
mat_vault_iron  = make_pbr_mat("VaultSafeMetalMat", "VaultAtlas_Color.png", "VaultAtlas_Normal.png", roughness=0.44, metallic=0.55, norm_strength=0.65)
mat_vault_paper = make_pbr_mat("VaultPaperMat",     "VaultAtlas_Color.png", "VaultAtlas_Normal.png", roughness=0.78, metallic=0.0,  norm_strength=0.40)
mat_vault_plate = make_pbr_mat("VaultPlateMat",     "VaultAtlas_Color.png", "VaultAtlas_Normal.png", roughness=0.38, metallic=0.22, norm_strength=0.80)
mat_vault_sign  = make_pbr_mat("VaultSignMat",      "VaultSign.png",        "TinNormal.png",         roughness=0.46, metallic=0.14, norm_strength=0.25)
mat_brass       = make_pbr_mat("VaultBrassMat",     "ScrapBrass_Color.png", "ScrapBrass_Normal.png", roughness=0.26, metallic=0.88, norm_strength=0.34)
mat_rust        = make_pbr_mat("VaultFrameIronMat", "ScrapRust_Color.png",  "ScrapRust_Normal.png",  roughness=0.56, metallic=0.68, norm_strength=0.38, tint=(0.38, 0.43, 0.42))
mat_sal         = bpy.data.materials["Sal"]
mat_iron        = bpy.data.materials["Iron"]
mat_brick       = bpy.data.materials["Brick"]
mat_beacon_gold = make_pbr_mat("VaultBeaconMat",    "HotlinePhone_Color.png","HotlinePhone_Normal.png", roughness=0.18, metallic=0.05, norm_strength=1.2,
                               emission_color=(1.0, 0.72, 0.22), emission_strength=1.45)

UV_DOOR   = px_uv(0, 0, 512, 512)
UV_FLAP   = px_uv(512, 0, 1024, 256)
UV_TAKA   = px_uv(512, 256, 1024, 512)
UV_V1     = px_uv(0, 512, 256, 768)
UV_V2     = px_uv(256, 512, 512, 768)
UV_V3     = px_uv(0, 768, 256, 1024)
UV_V4     = px_uv(256, 768, 512, 1024)
UV_WARN   = px_uv(512, 512, 1024, 1024)
UV_FRESNEL= px_uv(530, 848, 1006, 1006)

def make_lib_part(part_name, bm, mats):
    mesh = bpy.data.meshes.get(part_name) or bpy.data.meshes.new(part_name)
    finalize_mesh(mesh, bm, mats)
    o = bpy.data.objects.get(f"LIB_{part_name}")
    if not o:
        o = bpy.data.objects.new(f"LIB_{part_name}", mesh)
        col_lib.objects.link(o)
    else:
        o.data = mesh
    return mesh

def place_inst(name, mesh, loc, rot=(0,0,0), parent=root):
    o = bpy.data.objects.new(name, mesh)
    o.location = loc; o.rotation_euler = rot; o.parent = parent
    col_v1.objects.link(o)
    return o

# Import standard Door_HingeLeft from Parts so the East SECOND EXIT matches the village kit!
before_objs = set(bpy.data.objects)
bpy.ops.import_scene.gltf(filepath=os.path.join(RV, "Parts", "Door_HingeLeft.glb"))
new_objs = [o for o in bpy.data.objects if o not in before_objs]
imp_door = next(o for o in new_objs if o.type == 'MESH')
mesh_door = imp_door.data
mesh_door.name = "Door_HingeLeft"
for o in new_objs:
    bpy.data.objects.remove(o, do_unlink=True)

# Reuse existing full-height Panel_Purple_2m (now tinted VaultPlaster!) for West wall & Front-East wall,
# and build a clean matching Vault Portal frame on the Rear-East bay for the SECOND EXIT!
mesh_panel = bpy.data.meshes["Panel_Purple_2m"]
mesh_step  = bpy.data.meshes["Kit_Step"]

# West side: two fortified full-height walls
place_inst("Panel_West_1", mesh_panel, (-1.90, -0.95, 0.20), (0, 0,  math.pi/2))
place_inst("Panel_West_2", mesh_panel, (-1.90,  0.95, 0.20), (0, 0,  math.pi/2))
# East side: Front-East solid wall + Rear-East SECOND EXIT doorway + animated escape door + exterior step!
place_inst("Panel_East_1", mesh_panel, ( 1.90, -0.95, 0.20), (0, 0, -math.pi/2))
# Custom solid lintel, jambs, matching brick plinth skirt & top timber fascia around East Exit door!
bm_pe = bmesh.new()
add_box(bm_pe, 0.0, 0.0, 2.66, 1.90, 0.16, 0.68, mat_idx=0, bevel=0.004, uv_scale=0.8)    # plaster lintel above door
for sx in (-0.82, 0.82):
    add_box(bm_pe, sx, 0.0, 1.38, 0.26, 0.16, 1.96, mat_idx=0, bevel=0.004, uv_scale=0.8) # upper plaster jambs
    add_box(bm_pe, sx, 0.0, 0.20, 0.28, 0.19, 0.40, mat_idx=2, bevel=0.005, uv_scale=1.0) # matching clay-brick plinth skirt
add_box(bm_pe, 0.0, 0.0, 2.35, 1.48, 0.20, 0.08, mat_idx=1, bevel=0.004, uv_scale=1.4)    # timber doorframe top
add_box(bm_pe, 0.0, 0.0, 2.94, 1.92, 0.21, 0.12, mat_idx=1, bevel=0.004, uv_scale=1.2)    # matching top timber header beam
mesh_exit_portal = make_lib_part("Vault_ExitPortal", bm_pe, [mat_purp, mat_sal, mat_brick])
place_inst("Vault_ExitPortal_E", mesh_exit_portal, (1.90, 0.95, 0.20), (0, 0, -math.pi/2))
place_inst("Step_Exit_East",     mesh_step,        (2.21, 0.95, 0.00), (0, 0,  math.pi/2))
obj_exit_door = place_inst("Door_HingeLeft_Exit", mesh_door, (1.975, 0.253, 0.215), (0, 0, math.pi/2))

# ==============================================================================
# 2. Build 7 New Reusable Modular Team Vault Parts!
#    (Vault_SafeBody, Vault_SafeWheel, Vault_CashFlap, VaultSign_Bangla,
#     Vault_Plate_V1, Vault_Plate_V2, Vault_Plate_V3, Vault_Plate_V4)
# ==============================================================================

# --- PART 1: Vault_SafeBody (Heavy Bangladeshi Cast-Iron Bank Sinduk Safe + 0-90 Dial + 1000-Taka Stack!) ---
# Origin at (0,0,0) = floor center under safe (placed at (0.0, 1.28, 0.20), facing -Y!)
bm = bmesh.new()
# Heavy reinforced plinth base
add_box(bm, 0.0, 0.0, 0.075, 1.66, 0.84, 0.15, mat_idx=1, bevel=0.010, uv_scale=1.2)
# Massive fortified cast-iron safe cabinet body (1.54 wide x 0.76 deep x 1.76 tall, Z=0.15..1.91)
add_box(bm, 0.0, 0.02, 1.03, 1.54, 0.74, 1.76, mat_idx=1, bevel=0.016, uv_scale=1.0)
# Stepped armored top cornice molding
add_box(bm, 0.0, 0.01, 1.94, 1.62, 0.80, 0.075, mat_idx=1, bevel=0.010, uv_scale=1.0)
# Crisp UV-mapped Safe Door Front Armor Plate w/ Brass Crest & 0-90 Combination Dial (center at Z=1.05, width 1.32, height 1.52!)
add_box(bm, 0.0, -0.358, 1.04, 1.34, 0.024, 1.52, mat_idx=0, bevel=0.005, uv_region=UV_DOOR, front_axis='-Y')
# Heavy external antique-brass barrel safe hinges on right edge of door (X = +0.71)
for hz in (0.48, 1.04, 1.60):
    add_cyl(bm, 0.71, -0.37, hz, 0.036, 0.036, 0.17, segs=12, mat_idx=2)
    add_box(bm, 0.66, -0.37, hz, 0.12, 0.038, 0.065, mat_idx=2, bevel=0.004, uv_scale=3.0)
# Recessed dark cash deposit throat cavity on upper-right or above safe door -> Wait!
# Let's place the Fold-Down Cash Deposit Slot cleanly on a side-mounted armored deposit box right beside the safe wheel (X=+0.48, Z=1.35)
# OR centered on the lower front safe apron below the wheel (X=0.0, Z=0.42) so BOTH the huge numbered safe wheel AND the fold-down cash flap
# are 100% unobstructed and crystal clear!
# Let's check: Safe door center dial is at UV y=286/512 -> from top (1.80) down 55.8% -> Z = 1.80 - 0.558*1.52 = 0.95m!
# Better yet: put Cash Deposit Chute Box cleanly integrated into the TOP-LEFT/FRONT-SIDE reinforced plinth counter right beside the safe at X=-0.98, Y=-0.10, Z=0.0..1.18,
# OR right on the upper front safe hood (Z = 1.98..2.34) — WAIT: right beside the safe at waist height (X = -1.10, Z = 0.95) is ergonomic for a 1.75m player AND leaves the ENTIRE safe door + 0-90 dial + spinning wheel 100% unobstructed!!
# Even better: build a unified armored steel safe-and-deposit-hopper station:
#   - Main heavy safe door & 0-90 dial on the LEFT/CENTER (X = -0.24, width 1.30m -> X: -0.89..+0.41, Z: 0.15..1.90)
#   - Side-bolted armored Cash Deposit Hopper tower on the RIGHT (X = +0.72, width 0.58m -> X: +0.43..+1.01, Z: 0.15..1.48) with a dark interior cash throat + fat stacks of 1000-Taka Bangladesh Bank notes inside!
# Let's keep the Safe symmetric & commanding (centered X = -0.26, deposit tower at X = +0.76 -> total width 1.98m, cleanly centered inside the 3.8m interior!).
bm.free(); bm = bmesh.new()
SX = -0.24
# Unified heavy plinth under safe + deposit tower (X: -1.04..+1.08)
add_box(bm, 0.02, 0.0, 0.075, 2.18, 0.84, 0.15, mat_idx=1, bevel=0.010, uv_scale=1.2)
# Main Fortified Safe Cabinet (X = SX = -0.24, width 1.44m, depth 0.74m, Z = 0.15..1.91)
add_box(bm, SX, 0.02, 1.03, 1.44, 0.74, 1.76, mat_idx=1, bevel=0.016, uv_scale=1.0)
add_box(bm, SX, 0.01, 1.94, 1.52, 0.80, 0.075, mat_idx=1, bevel=0.010, uv_scale=1.0)
# Crisp UV-mapped Safe Door Front w/ Brass Crest & 0-90 Combination Dial (1.28 x 1.50m, dial center at Z = 0.97!)
add_box(bm, SX, -0.358, 1.05, 1.28, 0.024, 1.50, mat_idx=0, bevel=0.005, uv_region=UV_DOOR, front_axis='-Y')
for hz in (0.48, 1.05, 1.62):
    add_cyl(bm, SX + 0.67, -0.37, hz, 0.034, 0.034, 0.16, segs=12, mat_idx=2)
    add_box(bm, SX + 0.62, -0.37, hz, 0.11, 0.036, 0.062, mat_idx=2, bevel=0.004, uv_scale=3.0)

# Side-Bolted Armored Cash Deposit Tower (X = +0.78, width 0.58m, depth 0.66m, Z = 0.15..1.52)
DX = 0.78
add_box(bm, DX, 0.05, 0.56, 0.58, 0.66, 0.82, mat_idx=1, bevel=0.012, uv_scale=1.2)   # lower steel vault belly
add_box(bm, DX, 0.24, 1.24, 0.58, 0.28, 0.54, mat_idx=1, bevel=0.010, uv_scale=1.2)   # rear wall of deposit throat
for side_x in (DX - 0.26, DX + 0.26):
    add_box(bm, side_x, 0.05, 1.24, 0.06, 0.66, 0.54, mat_idx=1, bevel=0.006, uv_scale=1.4) # side cheeks of throat
add_box(bm, DX, 0.05, 1.52, 0.62, 0.70, 0.06, mat_idx=1, bevel=0.008, uv_scale=1.2)   # top armored cap
# Fat Stack of 1000-Taka Bangladesh Banknote Bundles sitting inside the deposit throat + one bundle waiting on top of the deposit counter!
for bx, by, bz, rz in [(DX - 0.06, -0.05, 1.00, 0.08), (DX + 0.07, -0.02, 1.00, -0.10), (DX, -0.04, 1.045, 0.02), (DX - 0.04, -0.04, 1.572, 0.18)]:
    add_box(bm, bx, by, bz, 0.19, 0.10, 0.042, mat_idx=3, bevel=0.003, rot_euler=(0,0,rz), uv_region=UV_TAKA, front_axis='+Z')
# Framed Vault Warning Notice mounted neatly on top-right back wall / safe side!
add_box(bm, DX, -0.282, 0.56, 0.44, 0.014, 0.44, mat_idx=3, bevel=0.002, uv_region=UV_WARN, front_axis='-Y')

mesh_safebody = make_lib_part("Vault_SafeBody", bm, [mat_vault_iron, mat_rust, mat_brass, mat_vault_paper])

# --- PART 2: Vault_SafeWheel (4-Spoke Antique Brass Vault Combination Handwheel, exact coaxial center pivot (0,0,0)!) ---
bm = bmesh.new()
# Center turned brass hub + knurled dial boss
add_cyl(bm, 0.0, -0.035, 0.0, 0.062, 0.048, 0.085, segs=18, mat_idx=0, rot_euler=(math.pi/2, 0, 0))
add_cyl(bm, 0.0, -0.082, 0.0, 0.032, 0.026, 0.024, segs=14, mat_idx=1, rot_euler=(math.pi/2, 0, 0))
# Outer solid turned brass handwheel rim torus (radius 0.205m, tube 0.020m)
sweep_torus(bm, 0.0, -0.068, 0.0, 0.205, 0.020, segs_maj=24, segs_min=10, mat_idx=0, axis='Y')
# 4 tapered spokes + protruding ergonomic crank spinner handle!
for k in range(4):
    a = k * math.pi * 0.5 + math.pi * 0.25
    add_cyl(bm, math.cos(a)*0.115, -0.068, math.sin(a)*0.115, 0.015, 0.013, 0.175, segs=10, mat_idx=0, rot_euler=(0, math.pi/2 - a, 0))
# Crank handle sticking forward (-Y) on spoke 0 so rotation is unmistakably readable!
add_cyl(bm, 0.145, -0.118, 0.145, 0.016, 0.019, 0.095, segs=12, mat_idx=1, rot_euler=(math.pi/2, 0, 0))
mesh_safewheel = make_lib_part("Vault_SafeWheel", bm, [mat_brass, mat_iron])

# --- PART 3: Vault_CashFlap (Fold-Down Armored Cash Deposit Chute, bottom hinge pivot (0,0,0)!) ---
# Width 0.46m (X=-0.23..+0.23), Height 0.44m (Z=0.0..+0.44), hinges open forward (-Y) around X!
bm = bmesh.new()
# Bottom horizontal brass hinge barrel along (0,0,0)
add_cyl(bm, 0.0, 0.0, 0.0, 0.022, 0.022, 0.48, segs=12, mat_idx=2, rot_euler=(0, math.pi/2, 0))
# Armored front flap plate mapped 1-to-1 onto "টাকা জমা স্লট / নগদ বান্ডিল এখানে দিন"!
add_box(bm, 0.0, -0.016, 0.22, 0.46, 0.032, 0.42, mat_idx=0, bevel=0.005, uv_region=UV_FLAP, front_axis='-Y')
# Twin triangular inner steel hopper side-walls extending +Y inside throat so cash slides smoothly in when tilted open!
for sx in (-0.215, 0.215):
    add_box(bm, sx, 0.12, 0.18, 0.020, 0.26, 0.32, mat_idx=1, bevel=0.003, uv_scale=2.0)
# Brass top pull handle bar along upper front edge!
add_cyl(bm, 0.0, -0.062, 0.37, 0.012, 0.012, 0.24, segs=10, mat_idx=2, rot_euler=(0, math.pi/2, 0))
for hx in (-0.11, 0.11):
    add_box(bm, hx, -0.040, 0.37, 0.022, 0.048, 0.026, mat_idx=2, bevel=0.002, uv_scale=3.0)
mesh_cashflap = make_lib_part("Vault_CashFlap", bm, [mat_vault_iron, mat_rust, mat_brass])

# --- PARTS 4..7: 4 Interchangeable Removable Team Vault Plates (Vault_Plate_V1..V4)! ---
plate_meshes = {}
for p_id, uv_r in [("Vault_Plate_V1", UV_V1), ("Vault_Plate_V2", UV_V2), ("Vault_Plate_V3", UV_V3), ("Vault_Plate_V4", UV_V4)]:
    bm = bmesh.new()
    add_box(bm, 0.0, 0.012, 0.0, 0.56, 0.028, 0.56, mat_idx=0, bevel=0.006, uv_scale=1.6)
    add_box(bm, 0.0, -0.010, 0.0, 0.52, 0.012, 0.52, mat_idx=1, bevel=0.002, uv_region=uv_r, front_axis='-Y')
    plate_meshes[p_id] = make_lib_part(p_id, bm, [mat_rust, mat_vault_plate])

# --- PART 8: VaultSign_Bangla ---
bm = bmesh.new()
add_box(bm, 0.0, 0.014, 0.0, 1.76, 0.052, 0.62, mat_idx=0, bevel=0.008, uv_scale=1.2)
add_box(bm, 0.0, -0.018, 0.0, 1.68, 0.012, 0.56, mat_idx=1, bevel=0.002, uv_region=(0.0, 1.0, 0.0, 1.0), front_axis='-Y')
for bx in (-0.64, 0.64):
    add_box(bm, bx, 0.06, 0.34, 0.048, 0.14, 0.10, mat_idx=2, bevel=0.003, uv_scale=2.0)
mesh_vsign = make_lib_part("VaultSign_Bangla", bm, [mat_rust, mat_vault_sign, mat_iron])

# Update RoofLamp material -> VaultBeaconMat (warm gold/amber vault security lamp!)
mesh_rooflamp = bpy.data.meshes["Hotline_RoofLamp"]
if len(mesh_rooflamp.materials) >= 2:
    mesh_rooflamp.materials[1] = mat_beacon_gold

# ==============================================================================
# 3. Assemble V1_TeamVault Scene!
# ==============================================================================
obj_safe   = place_inst("Vault_SafeBody",   mesh_safebody,  (0.0, 1.28, 0.20))
# Dial center on safe door: SX=-0.24, Y=-0.37, Z=1.05 - (286/512 - 0.5)*1.50 = 1.05 - 0.088 = 0.962!
obj_wheel  = place_inst("Vault_SafeWheel",  mesh_safewheel, (SX, -0.370, 0.962), parent=obj_safe)
# Cash flap bottom hinge on deposit tower: DX=+0.78, Y=-0.28, Z=0.98!
obj_flap   = place_inst("Vault_CashFlap",   mesh_cashflap,  (DX, -0.275, 0.980), parent=obj_safe)
# Removable Team Plate V1 centered cleanly in upper plaster bay (Z=2.04, zero overlap with horizontal wood rail!)
place_inst("Vault_TeamPlate",  plate_meshes["Vault_Plate_V1"], (-1.99, -0.95, 2.04), (0, 0, -math.pi/2))
place_inst("VaultSign_Bangla", mesh_vsign,                     ( 0.00, -2.04, 2.63))
place_inst("Vault_RoofLamp",   mesh_rooflamp,                  ( 0.00,  0.00, 4.11))

# ==============================================================================
# 4. Lightweight Walkable Collision (V1_TeamVault-colonly)
# ==============================================================================
bm_col = bmesh.new()
col_boxes = [
    (0.0, 0.0, 0.10, 4.0, 4.0, 0.20),
    (0.0, -2.21, 0.08, 2.0, 0.42, 0.16),
    (2.21, 0.95, 0.08, 0.42, 2.0, 0.16),
    (0.0, 1.90, 1.70, 4.0, 0.22, 3.00),    # Back wall
    (-1.90, 0.0, 1.70, 0.22, 4.0, 3.00),   # West wall
    ( 1.90,-0.95, 1.70, 0.22, 2.0, 3.00),  # Front-east wall (leaving Rear-East 1.4m exit door open!)
    (0.0, 0.0, 3.70, 4.3, 4.4, 1.05),      # Roof
    (0.02, 1.28, 1.15, 2.15, 0.85, 1.95),  # Safe & deposit tower
]
for cx, cy, cz, sx, sy, sz in col_boxes:
    add_box(bm_col, cx, cy, cz, sx, sy, sz, mat_idx=0, uv_scale=1.0)
mesh_col = bpy.data.meshes.new("StaticBounds_V1_TeamVault")
finalize_mesh(mesh_col, bm_col, [mat_iron])
obj_col = bpy.data.objects.new("V1_TeamVault-colonly", mesh_col)
obj_col.parent = root; obj_col.hide_render = True; obj_col.hide_viewport = True
col_v1.objects.link(obj_col)

# ==============================================================================
# 5. THREE NLA-Track Animations: Vault_Unlock, Cash_Deposit, Open_Exit!
# ==============================================================================
bpy.context.scene.frame_start = 1; bpy.context.scene.frame_end = 60; bpy.context.scene.render.fps = 24
def bake_to_nla(obj, clip_name, keys_fn, f_end):
    act = bpy.data.actions.new(name=f"{clip_name}_{obj.name}")
    obj.animation_data_create(); obj.animation_data.action = act
    keys_fn(obj)
    tr = obj.animation_data.nla_tracks.new(); tr.name = clip_name
    st = tr.strips.new(clip_name, 1, act); st.action_frame_start = 1; st.action_frame_end = f_end
    obj.animation_data.action = None

# 1) Vault_Unlock (60f): brass combination handwheel spins coaxially around local Y!
def wheel_keys(o):
    for fr, deg in [(1, 0), (18, 250), (26, 250), (42, 70), (50, 70), (60, 0)]:
        o.rotation_euler = (0.0, math.radians(deg), 0.0); o.keyframe_insert("rotation_euler", frame=fr)
bake_to_nla(obj_wheel, "Vault_Unlock", wheel_keys, 60)

# 2) Cash_Deposit (48f): armored cash deposit flap tilts forward (+X rot -> top tips toward -Y player!) 52 deg!
def flap_keys(o):
    for fr, deg in [(1, 0), (14, 52), (32, 52), (48, 0)]:
        o.rotation_euler = (math.radians(deg), 0.0, 0.0); o.keyframe_insert("rotation_euler", frame=fr)
bake_to_nla(obj_flap, "Cash_Deposit", flap_keys, 48)

# 3) Open_Exit (40f): East second escape door swings open 95 deg!
base_ex_rz = obj_exit_door.rotation_euler.z
def exit_keys(o):
    for fr, dz in [(1, 0.0), (14, math.radians(-95.0)), (28, math.radians(-95.0)), (40, 0.0)]:
        o.rotation_euler = (0.0, 0.0, base_ex_rz + dz); o.keyframe_insert("rotation_euler", frame=fr)
bake_to_nla(obj_exit_door, "Open_Exit", exit_keys, 40)

obj_wheel.rotation_euler = (0,0,0)
obj_flap.rotation_euler  = (0,0,0)
obj_exit_door.rotation_euler = (0, 0, base_ex_rz)

# Clean old Hotline library items & orphan datablocks
keep_vlib = {"LIB_Floor_2m","LIB_Gable4","LIB_Grass","LIB_Panel_Purple_2m","LIB_Pillar","LIB_Ridge","LIB_Slope4","LIB_Step","LIB_Tie","LIB_Brace","LIB_Hotline_RoofLamp",
             "LIB_Vault_SafeBody","LIB_Vault_SafeWheel","LIB_Vault_CashFlap","LIB_Vault_ExitPortal","LIB_VaultSign_Bangla",
             "LIB_Vault_Plate_V1","LIB_Vault_Plate_V2","LIB_Vault_Plate_V3","LIB_Vault_Plate_V4"}
for o in list(col_lib.objects):
    if o.name not in keep_vlib: bpy.data.objects.remove(o, do_unlink=True)
for blk in (bpy.data.materials, bpy.data.images, bpy.data.meshes):
    for item in list(blk):
        if item.users == 0: blk.remove(item)

# ==============================================================================
# 6. Export All 9 New Vault Parts + V1_TeamVault.glb/.gltf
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

vl_lib = bpy.context.view_layer.layer_collection.children["Vault_Parts_Library"]
vl_lib.exclude = False
vault_parts = ("Vault_SafeBody","Vault_SafeWheel","Vault_CashFlap","Vault_ExitPortal","VaultSign_Bangla",
               "Vault_Plate_V1","Vault_Plate_V2","Vault_Plate_V3","Vault_Plate_V4")
for pname in vault_parts:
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
for o in col_v1.objects: o.select_set(True)
bpy.context.view_layer.objects.active = root
glb_b = os.path.join(RV, "Buildings", "V1_TeamVault.glb")
gltf_b = os.path.join(RV, "GodotKit", "Buildings", "V1_TeamVault.gltf")
bpy.ops.export_scene.gltf(filepath=glb_b, export_format='GLB', use_selection=True, export_yup=True, export_apply=False, export_texcoords=True, export_normals=True, export_tangents=True, export_materials='EXPORT', export_animations=True, export_animation_mode='NLA_TRACKS')
obj_col.hide_viewport = True
bpy.ops.object.select_all(action='DESELECT')
patch_and_share(glb_b, gltf_b)

with open(glb_b, "rb") as f:
    raw = f.read(); jlen, _ = struct.unpack("<II", raw[12:20])
    print("V1_TEAMVAULT_CLIPS:", [a["name"] for a in json.loads(raw[20:20+jlen]).get("animations", [])])

bpy.ops.file.pack_all()
bpy.ops.wm.save_as_mainfile(filepath=os.path.join(RV, "Buildings", "V1_TeamVault.blend"), compress=True)

vis_objs = [o for o in col_v1.objects if o.type == 'MESH' and not o.hide_render]
print("V1_TEAMVAULT_VISIBLE_TRIS:", sum(sum(len(p.vertices)-2 for p in o.data.polygons) for o in vis_objs))

# Frame live 3D viewport in Material Preview so the user immediately sees V1_TeamVault!
wm = bpy.context.window_manager
if wm and wm.windows:
    for area in wm.windows[0].screen.areas:
        if area.type == 'VIEW_3D':
            for space in area.spaces:
                if space.type == 'VIEW_3D':
                    space.shading.type = 'MATERIAL'
                    r3d = space.region_3d
                    r3d.view_perspective = 'PERSP'
                    r3d.view_location = Vector((0.0, 0.2, 1.85))
                    r3d.view_distance = 8.8
                    r3d.view_rotation = (Vector((0.0, 0.2, 1.85)) - Vector((-5.6, -6.4, 3.3))).to_track_quat('-Z', 'Y')

if os.environ.get("SKIP_RENDER") != "1":
    # Render 2 crisp Cycles Previews (Hero 3/4 + Interior Safe Wheel & Fold-Down Cash Flap!)
    scene = bpy.context.scene; cam = bpy.data.objects["Camera"]
    scene.camera = cam; scene.render.engine = 'CYCLES'; scene.cycles.samples = 36; scene.cycles.use_denoising = True
    scene.render.resolution_x = 1280; scene.render.resolution_y = 800

    cam.location = (-5.75, -6.65, 3.25)
    cam.rotation_euler = (Vector((0.0, 0.1, 2.15)) - cam.location).to_track_quat('-Z', 'Y').to_euler()
    cam.data.lens = 35
    scene.render.filepath = os.path.join(RV, "Previews", "V1_TeamVault.png")
    bpy.ops.render.render(write_still=True)

    # Interior close-up with Cash Flap slightly cracked open (+28 deg) so BOTH Bangla flap label & 1000-Taka notes inside throat shine!
    obj_flap.rotation_euler = (math.radians(28.0), 0.0, 0.0)
    cam.location = (0.15, -1.65, 1.55)
    cam.rotation_euler = (Vector((0.05, 1.15, 1.25)) - cam.location).to_track_quat('-Z', 'Y').to_euler()
    cam.data.lens = 32
    scene.render.filepath = os.path.join(RV, "Previews", "V1_TeamVault_Interior.png")
    bpy.ops.render.render(write_still=True)
    obj_flap.rotation_euler = (0.0, 0.0, 0.0)

print("V1_TEAMVAULT_BUILD_COMPLETE")
