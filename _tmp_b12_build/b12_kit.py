import os, sys, math, bpy, bmesh
from mathutils import Vector, Matrix

TEX_B01 = r"E:\0_correption_redo\godot_client\textures\buildings\chairmans_office"
TEX_B09 = r"E:\0_correption_redo\godot_client\textures\buildings\scrap_dealer_yard"
TEX_B10 = r"E:\0_correption_redo\godot_client\textures\buildings\bamboo_harvest_shed"
TEX_B11 = r"E:\0_correption_redo\godot_client\textures\buildings\wholesaler_main_stall"
TEX_B12 = r"E:\0_correption_redo\godot_client\textures\buildings\secret_backroom_shed"

PROPS_DIR = r"E:\0_correption_redo\assets\models_3d\props\haat_market_props"
BLDG_DIR  = r"E:\0_correption_redo\assets\models_3d\buildings\secret_backroom_shed"
GLB_OUT   = r"E:\0_correption_redo\godot_client\models\buildings\secret_backroom_shed\secret_backroom_shed.glb"

os.makedirs(PROPS_DIR, exist_ok=True)
os.makedirs(BLDG_DIR, exist_ok=True)
os.makedirs(os.path.dirname(GLB_OUT), exist_ok=True)


def clear_scene():
    for o in list(bpy.data.objects):
        bpy.data.objects.remove(o, do_unlink=True)
    for col in list(bpy.data.collections):
        bpy.data.collections.remove(col)
    for m in list(bpy.data.meshes):
        bpy.data.meshes.remove(m, do_unlink=True)
    for mat in list(bpy.data.materials):
        bpy.data.materials.remove(mat, do_unlink=True)
    for ld in list(bpy.data.lights):
        bpy.data.lights.remove(ld, do_unlink=True)
    for cd in list(bpy.data.cameras):
        bpy.data.cameras.remove(cd, do_unlink=True)


def setup_world_sun():
    world = bpy.context.scene.world
    if not world:
        world = bpy.data.worlds.new("World")
        bpy.context.scene.world = world
    world.use_nodes = True
    bg = next((n for n in world.node_tree.nodes if n.type == 'BACKGROUND'), None)
    if bg:
        bg.inputs[0].default_value = (0.76, 0.68, 0.58, 1.0)
        bg.inputs[1].default_value = 0.78
    if "PreviewSun" not in bpy.data.objects:
        ld = bpy.data.lights.new("PreviewSun", 'SUN')
        ld.energy = 3.2
        ld.color = (1.0, 0.92, 0.80)
        lo = bpy.data.objects.new("PreviewSun", ld)
        lo.rotation_euler = (math.radians(48), math.radians(16), math.radians(-38))
        bpy.context.scene.collection.objects.link(lo)


def load_img(path, colorspace='sRGB'):
    if not path or not os.path.exists(path):
        return None
    name = os.path.basename(path)
    img = bpy.data.images.get(name) or bpy.data.images.load(path)
    img.colorspace_settings.name = colorspace
    return img


def make_pbr_mat(name, alb=None, nrm=None, rgh=None, met=None,
                 base_color=(0.75, 0.75, 0.75, 1.0), rough_val=0.72, met_val=0.0,
                 uv_scale=(1.0, 1.0), nrm_str=1.0, emit_col=None, emit_str=0.0):
    mat = bpy.data.materials.get(name) or bpy.data.materials.new(name)
    mat.use_nodes = True
    mat.node_tree.nodes.clear()
    nt = mat.node_tree
    out = nt.nodes.new("ShaderNodeOutputMaterial"); out.location = (600, 0)
    bsdf = nt.nodes.new("ShaderNodeBsdfPrincipled"); bsdf.location = (260, 0)
    nt.links.new(bsdf.outputs["BSDF"], out.inputs["Surface"])
    bsdf.inputs["Base Color"].default_value = base_color
    bsdf.inputs["Roughness"].default_value = rough_val
    bsdf.inputs["Metallic"].default_value = met_val
    if emit_col and "Emission Color" in bsdf.inputs:
        bsdf.inputs["Emission Color"].default_value = emit_col
        bsdf.inputs["Emission Strength"].default_value = emit_str

    tc = nt.nodes.new("ShaderNodeTexCoord"); tc.location = (-780, 0)
    mp = nt.nodes.new("ShaderNodeMapping"); mp.location = (-580, 0)
    mp.inputs["Scale"].default_value = (uv_scale[0], uv_scale[1], 1.0)
    nt.links.new(tc.outputs["UV"], mp.inputs["Vector"])

    def add_tex(p, cs, y):
        im = load_img(p, cs)
        if not im:
            return None
        tn = nt.nodes.new("ShaderNodeTexImage"); tn.location = (-320, y)
        tn.image = im
        nt.links.new(mp.outputs["Vector"], tn.inputs["Vector"])
        return tn

    t_alb = add_tex(alb, 'sRGB', 280)
    if t_alb:
        nt.links.new(t_alb.outputs["Color"], bsdf.inputs["Base Color"])
    t_rgh = add_tex(rgh, 'Non-Color', 20)
    if t_rgh:
        nt.links.new(t_rgh.outputs["Color"], bsdf.inputs["Roughness"])
    t_met = add_tex(met, 'Non-Color', -180)
    if t_met:
        nt.links.new(t_met.outputs["Color"], bsdf.inputs["Metallic"])
    t_nrm = add_tex(nrm, 'Non-Color', -380)
    if t_nrm:
        nm = nt.nodes.new("ShaderNodeNormalMap"); nm.location = (20, -340)
        nm.inputs["Strength"].default_value = nrm_str
        nt.links.new(t_nrm.outputs["Color"], nm.inputs["Color"])
        nt.links.new(nm.outputs["Normal"], bsdf.inputs["Normal"])
    return mat


def build_b12_materials():
    m = {}
    # Reused zero-VRAM structural PBRs from B01, B09, B10, B11!
    m["Mat_B12_Teak_Frame"] = make_pbr_mat(
        "Mat_B12_Teak_Frame",
        alb=os.path.join(TEX_B01, "b01_civic_teak_wood_albedo.png"),
        nrm=os.path.join(TEX_B01, "b01_civic_teak_wood_normal.png"),
        rgh=os.path.join(TEX_B01, "b01_civic_teak_wood_roughness.png"),
        uv_scale=(0.65, 0.65), nrm_str=1.15,
    )
    m["Mat_B12_Tin_Roof"] = make_pbr_mat(
        "Mat_B12_Tin_Roof",
        alb=os.path.join(TEX_B09, "scrap_yard_roof_tin_albedo.png"),
        nrm=os.path.join(TEX_B09, "scrap_yard_roof_tin_normal_gl.png"),
        rgh=os.path.join(TEX_B09, "scrap_yard_roof_tin_roughness.png"),
        met=os.path.join(TEX_B09, "scrap_yard_roof_tin_metallic.png"),
        uv_scale=(0.55, 0.55), nrm_str=1.25,
    )
    m["Mat_B12_Tin_Wall"] = make_pbr_mat(
        "Mat_B12_Tin_Wall",
        alb=os.path.join(TEX_B09, "scrap_yard_tin_wall_albedo.png"),
        nrm=os.path.join(TEX_B09, "scrap_yard_tin_wall_normal_gl.png"),
        rgh=os.path.join(TEX_B09, "scrap_yard_tin_wall_roughness.png"),
        met=os.path.join(TEX_B09, "scrap_yard_tin_wall_metallic.png"),
        uv_scale=(0.60, 0.60), nrm_str=1.20,
    )
    m["Mat_B12_Tin_Under"] = make_pbr_mat(
        "Mat_B12_Tin_Under",
        alb=os.path.join(TEX_B09, "scrap_yard_roof_under_albedo.png"),
        nrm=os.path.join(TEX_B09, "scrap_yard_roof_under_normal_gl.png"),
        rgh=os.path.join(TEX_B09, "scrap_yard_roof_under_roughness.png"),
        met=os.path.join(TEX_B09, "scrap_yard_roof_under_metallic.png"),
        uv_scale=(0.55, 0.55), nrm_str=1.0,
    )
    m["Mat_B12_Bamboo_Post"] = make_pbr_mat(
        "Mat_B12_Bamboo_Post",
        alb=os.path.join(TEX_B10, "b10_bamboo_golden_albedo.png"),
        nrm=os.path.join(TEX_B10, "b10_bamboo_golden_normal_gl.png"),
        rgh=os.path.join(TEX_B10, "b10_bamboo_golden_roughness.png"),
        uv_scale=(1.0, 1.0), nrm_str=1.1,
    )
    m["Mat_B12_Jute_Rope"] = make_pbr_mat(
        "Mat_B12_Jute_Rope",
        alb=os.path.join(TEX_B10, "b10_jute_rope_albedo.png"),
        nrm=os.path.join(TEX_B10, "b10_jute_rope_normal_gl.png"),
        rgh=os.path.join(TEX_B10, "b10_jute_rope_roughness.png"),
        uv_scale=(2.2, 2.2), nrm_str=1.15,
    )
    m["Mat_B12_Dark_Iron"] = make_pbr_mat(
        "Mat_B12_Dark_Iron",
        alb=os.path.join(TEX_B01, "b01_grill_iron_albedo.png"),
        nrm=os.path.join(TEX_B01, "b01_grill_iron_normal.png"),
        rgh=os.path.join(TEX_B01, "b01_grill_iron_roughness.png"),
        met_val=0.84, nrm_str=1.1,
    )
    m["Mat_B12_Jute_Sack"] = make_pbr_mat(
        "Mat_B12_Jute_Sack",
        alb=os.path.join(TEX_B11, "b11_jute_burlap_albedo.png"),
        nrm=os.path.join(TEX_B11, "b11_jute_burlap_normal.png"),
        rgh=os.path.join(TEX_B11, "b11_jute_burlap_roughness.png"),
        uv_scale=(1.2, 1.2), nrm_str=1.35,
    )
    # 3 Bespoke B12 textures!
    m["Mat_B12_Sign_NoEntry"] = make_pbr_mat(
        "Mat_B12_Sign_NoEntry",
        alb=os.path.join(TEX_B12, "b12_sign_no_entry_albedo.png"),
        nrm=os.path.join(TEX_B12, "b12_sign_no_entry_normal.png"),
        rgh=os.path.join(TEX_B12, "b12_sign_no_entry_roughness.png"),
        nrm_str=1.0,
    )
    m["Mat_B12_Blue_Tarp"] = make_pbr_mat(
        "Mat_B12_Blue_Tarp",
        alb=os.path.join(TEX_B12, "b12_blue_tarp_albedo.png"),
        nrm=os.path.join(TEX_B12, "b12_blue_tarp_normal.png"),
        rgh=os.path.join(TEX_B12, "b12_blue_tarp_roughness.png"),
        uv_scale=(1.4, 1.4), nrm_str=1.25,
    )
    m["Mat_B12_Oil_Drum"] = make_pbr_mat(
        "Mat_B12_Oil_Drum",
        alb=os.path.join(TEX_B12, "b12_oil_drum_albedo.png"),
        nrm=os.path.join(TEX_B12, "b12_oil_drum_normal.png"),
        rgh=os.path.join(TEX_B12, "b12_oil_drum_roughness.png"),
        met=os.path.join(TEX_B12, "b12_oil_drum_metallic.png"),
        nrm_str=1.25,
    )
    m["Mat_B12_Padlock_Brass"] = make_pbr_mat(
        "Mat_B12_Padlock_Brass",
        base_color=(0.66, 0.49, 0.20, 1.0), rough_val=0.40, met_val=0.86,
    )
    m["Mat_B12_Lantern_Metal"] = make_pbr_mat(
        "Mat_B12_Lantern_Metal",
        base_color=(0.16, 0.22, 0.24, 1.0), rough_val=0.46, met_val=0.78,
    )
    m["Mat_B12_Warm_Bulb"] = make_pbr_mat(
        "Mat_B12_Warm_Bulb",
        base_color=(1.0, 0.86, 0.56, 1.0), rough_val=0.18, met_val=0.0,
        emit_col=(1.0, 0.78, 0.40, 1.0), emit_str=3.5,
    )
    return m


def box_project_uvs(bm, scale=1.0):
    bm.normal_update()
    uv_layer = bm.loops.layers.uv.verify()
    for f in bm.faces:
        n = f.normal
        ax, ay, az = abs(n.x), abs(n.y), abs(n.z)
        for lp in f.loops:
            co = lp.vert.co
            if az >= ax and az >= ay:
                lp[uv_layer].uv = (co.x * scale, co.y * scale)
            elif ax >= ay:
                lp[uv_layer].uv = (co.y * scale, co.z * scale)
            else:
                lp[uv_layer].uv = (co.x * scale, co.z * scale)


def finish_bmesh(bm, name, mat, parent=None, uv_scale=1.0, recalc=True, smooth=False):
    if recalc:
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    if uv_scale is not None:
        box_project_uvs(bm, uv_scale)
    mesh = bpy.data.meshes.new(name)
    bm.to_mesh(mesh)
    bm.free()
    if smooth:
        mesh.polygons.foreach_set("use_smooth", [True] * len(mesh.polygons))
    obj = bpy.data.objects.new(name, mesh)
    bpy.context.scene.collection.objects.link(obj)
    if mat is not None:
        obj.data.materials.append(mat)
    if parent is not None:
        obj.parent = parent
    return obj


def add_box(bm, cx, cy, cz, sx, sy, sz, rot_x=0.0, rot_y=0.0, rot_z=0.0):
    ret = bmesh.ops.create_cube(bm, size=1.0)
    verts = ret["verts"]
    bmesh.ops.scale(bm, vec=(sx, sy, sz), verts=verts)
    rot_m = Matrix.Rotation(rot_z, 4, 'Z') @ Matrix.Rotation(rot_y, 4, 'Y') @ Matrix.Rotation(rot_x, 4, 'X')
    bmesh.ops.transform(bm, matrix=Matrix.Translation((cx, cy, cz)) @ rot_m, verts=verts)


def add_uv_quad(name, mat, p0, p1, p2, p3, uvs=((0, 0), (1, 0), (1, 1), (0, 1)), parent=None):
    bm = bmesh.new()
    vs = [bm.verts.new(Vector(p)) for p in (p0, p1, p2, p3)]
    f = bm.faces.new(vs)
    uv_layer = bm.loops.layers.uv.verify()
    for lp, uv_c in zip(f.loops, uvs):
        lp[uv_layer].uv = uv_c
    return finish_bmesh(bm, name, mat, parent=parent, uv_scale=None, recalc=False, smooth=False)


def add_cylinder_between(bm, p0, p1, r0, r1=None, segs=10):
    if r1 is None:
        r1 = r0
    v0, v1 = Vector(p0), Vector(p1)
    axis = v1 - v0
    if axis.length < 1e-4:
        return
    z_dir = axis.normalized()
    up = Vector((0, 0, 1)) if abs(z_dir.z) < 0.95 else Vector((1, 0, 0))
    x_dir = up.cross(z_dir).normalized()
    y_dir = z_dir.cross(x_dir).normalized()
    ra, rb = [], []
    for s in range(segs):
        a = 2.0 * math.pi * s / segs
        d = x_dir * math.cos(a) + y_dir * math.sin(a)
        ra.append(bm.verts.new(v0 + d * r0))
        rb.append(bm.verts.new(v1 + d * r1))
    for s in range(segs):
        sn = (s + 1) % segs
        bm.faces.new((ra[s], ra[sn], rb[sn], rb[s]))
    bm.faces.new(list(reversed(ra)))
    bm.faces.new(rb)


def add_bamboo_culm(bm, p0, p1, r_bot=0.056, r_top=0.048, segs=12, nodes=6):
    v0, v1 = Vector(p0), Vector(p1)
    axis = v1 - v0
    length = axis.length
    if length < 1e-4:
        return
    z_dir = axis.normalized()
    up = Vector((0, 0, 1)) if abs(z_dir.z) < 0.95 else Vector((1, 0, 0))
    x_dir = up.cross(z_dir).normalized()
    y_dir = z_dir.cross(x_dir).normalized()
    t_vals = []
    for k in range(nodes):
        t0 = k / float(nodes)
        t1 = (k + 1) / float(nodes)
        t_vals.append((t0, 1.0))
        if k > 0:
            t_vals.append((t0 + 0.015, 1.09))
            t_vals.append((t0 + 0.032, 0.97))
        t_vals.append(((t0 + t1) * 0.5, 0.985))
    t_vals.append((1.0, 1.0))
    uv_layer = bm.loops.layers.uv.verify()
    rings = []
    for t, mul in t_vals:
        r = (r_bot * (1.0 - t) + r_top * t) * mul
        ctr = v0 + z_dir * (t * length)
        rings.append((t, [bm.verts.new(ctr + (x_dir * math.cos(2*math.pi*s/segs) + y_dir * math.sin(2*math.pi*s/segs)) * r) for s in range(segs)]))
    for i in range(len(rings) - 1):
        t_a, ra = rings[i]
        t_b, rb = rings[i + 1]
        for s in range(segs):
            sn = (s + 1) % segs
            f = bm.faces.new((ra[s], ra[sn], rb[sn], rb[s]))
            u0, u1 = s / segs, (s + 1) / segs
            for lp, uv_c in zip(f.loops, [(u0, t_a * length), (u1, t_a * length), (u1, t_b * length), (u0, t_b * length)]):
                lp[uv_layer].uv = uv_c
