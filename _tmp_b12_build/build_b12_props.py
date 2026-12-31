import os, sys, math, importlib
import bpy, bmesh
from mathutils import Vector, Matrix

sys.path.insert(0, r"E:\0_correption_redo\_tmp_b12_build")
import b12_kit
importlib.reload(b12_kit)


def build_rusty_oil_drum(mats, loc=(-1.60, 0.0, 0.0)):
    """Authentic 200L ribbed steel Bangladeshi industrial oil drum (0.58m dia x 0.88m tall)."""
    root = bpy.data.objects.new("Haat_RustyOilDrum_Root", None)
    root.location = loc
    bpy.context.scene.collection.objects.link(root)

    segs = 24
    R = 0.29
    # Profile (r, z) with bottom chime, 2 rolled rolling-hoops, top chime & recessed lid!
    prof = [
        (0.0, 0.014), (R - 0.012, 0.014), (R + 0.008, 0.002), (R + 0.010, 0.022),
        (R, 0.032), (R, 0.275),
        (R + 0.015, 0.295), (R + 0.015, 0.312), (R, 0.330),
        (R, 0.545),
        (R + 0.015, 0.565), (R + 0.015, 0.582), (R, 0.600),
        (R, 0.848), (R + 0.011, 0.862), (R + 0.009, 0.880),
        (R - 0.012, 0.880), (R - 0.018, 0.852), (0.0, 0.852),
    ]
    bm = bmesh.new()
    uv_layer = bm.loops.layers.uv.verify()
    rings = []
    for r, z in prof:
        if r < 1e-4:
            rings.append((z, [bm.verts.new(Vector((0.0, 0.0, z)))]))
        else:
            rings.append((z, [bm.verts.new(Vector((math.cos(2*math.pi*s/segs)*r, math.sin(2*math.pi*s/segs)*r, z))) for s in range(segs)]))
    for i in range(len(rings) - 1):
        za, ra = rings[i]
        zb, rb = rings[i + 1]
        if len(ra) == 1:
            for s in range(segs):
                f = bm.faces.new((ra[0], rb[(s+1)%segs], rb[s]))
                for lp in f.loops:
                    lp[uv_layer].uv = (0.5 + lp.vert.co.x * 1.4, 0.1 + lp.vert.co.y * 0.25)
        elif len(rb) == 1:
            for s in range(segs):
                f = bm.faces.new((ra[s], ra[(s+1)%segs], rb[0]))
                for lp in f.loops:
                    lp[uv_layer].uv = (0.5 + lp.vert.co.x * 1.4, 0.88 + lp.vert.co.y * 0.22)
        else:
            for s in range(segs):
                sn = (s + 1) % segs
                f = bm.faces.new((ra[s], ra[sn], rb[sn], rb[s]))
                u0, u1 = s / segs, (s + 1) / segs
                v0, v1 = za / 0.88, zb / 0.88
                for lp, uvc in zip(f.loops, [(u0, v0), (u1, v0), (u1, v1), (u0, v1)]):
                    lp[uv_layer].uv = uvc
    b12_kit.finish_bmesh(bm, "Haat_OilDrum_Shell", mats["Mat_B12_Oil_Drum"], parent=root, uv_scale=None, recalc=True, smooth=True)

    # Twin top steel bung caps (2-inch & 3/4-inch)
    bm_b = bmesh.new()
    b12_kit.add_cylinder_between(bm_b, (0.14, 0.04, 0.850), (0.14, 0.04, 0.874), 0.032, 0.030, segs=10)
    b12_kit.add_cylinder_between(bm_b, (-0.15, -0.05, 0.850), (-0.15, -0.05, 0.870), 0.018, 0.017, segs=8)
    b12_kit.finish_bmesh(bm_b, "Haat_OilDrum_Bungs", mats["Mat_B12_Dark_Iron"], parent=root, uv_scale=3.0, smooth=True)
    return root


def build_security_door_and_chains(mats, loc=(0.0, 0.0, 0.0)):
    """Heavy Z-braced timber & corrugated tin backroom door (1.36m x 2.12m) with forged chains & twin padlocks!
    Origin at bottom-left hinge edge (X = 0..1.36, Z = 0..2.12) so rotating around Z swings cleanly!"""
    root = bpy.data.objects.new("Haat_SecurityDoorAndChains_Root", None)
    root.location = loc
    bpy.context.scene.collection.objects.link(root)

    DW, DH = 1.36, 2.12
    # Corrugated rusted tin inner leaf panel
    bm_tin = bmesh.new()
    b12_kit.add_box(bm_tin, DW * 0.5, 0.0, DH * 0.5, DW - 0.14, 0.024, DH - 0.14)
    b12_kit.finish_bmesh(bm_tin, "Haat_SecDoor_TinPanel", mats["Mat_B12_Tin_Wall"], parent=root, uv_scale=0.75)

    # Heavy weathered teak outer stiles, top/mid/bottom rails & bold Z-braces on BOTH faces!
    bm_w = bmesh.new()
    # Left & right vertical stiles
    b12_kit.add_box(bm_w, 0.065, 0.0, DH * 0.5, 0.13, 0.072, DH)
    b12_kit.add_box(bm_w, DW - 0.065, 0.0, DH * 0.5, 0.13, 0.072, DH)
    # Top, middle & bottom horizontal ledges
    for rz in (0.075, DH * 0.5, DH - 0.075):
        b12_kit.add_box(bm_w, DW * 0.5, 0.0, rz, DW - 0.18, 0.072, 0.14)
    # Twin diagonal Z-braces (lower & upper bays, protruding cleanly on front -Y & back +Y!)
    for sy in (-0.026, 0.026):
        b12_kit.add_cylinder_between(bm_w, (0.14, sy, 0.15), (DW - 0.14, sy, DH * 0.5 - 0.08), 0.045, 0.045, segs=4)
        b12_kit.add_cylinder_between(bm_w, (0.14, sy, DH - 0.15), (DW - 0.14, sy, DH * 0.5 + 0.08), 0.045, 0.045, segs=4)
    b12_kit.finish_bmesh(bm_w, "Haat_SecDoor_TimberFrame", mats["Mat_B12_Teak_Frame"], parent=root, uv_scale=0.85)

    # Forged iron strap hinges, heavy hasp latch & DRAPED 3D CHAIN LOOPS across the front face (-Y)!
    bm_fe = bmesh.new()
    for hz in (0.38, DH - 0.38):
        b12_kit.add_box(bm_fe, 0.24, -0.042, hz, 0.44, 0.014, 0.065)
        b12_kit.add_cylinder_between(bm_fe, (0.0, -0.042, hz - 0.055), (0.0, -0.042, hz + 0.055), 0.018, 0.018, segs=8)
    # Iron pull handle & hasp plate on latch edge
    b12_kit.add_box(bm_fe, DW - 0.14, -0.046, DH * 0.5, 0.22, 0.018, 0.075)
    b12_kit.add_cylinder_between(bm_fe, (DW - 0.26, -0.055, DH * 0.5 - 0.10), (DW - 0.26, -0.055, DH * 0.5 + 0.10), 0.012, 0.012, segs=6)

    # 2 swagged catenary iron chains draped diagonally across the door front!
    def add_chain_swag(p0, p1, sag, n_links=16):
        v0, v1 = Vector(p0), Vector(p1)
        prev = v0
        for i in range(1, n_links + 1):
            t = i / float(n_links)
            pt = v0.lerp(v1, t)
            pt.z -= math.sin(t * math.pi) * sag
            pt.y -= math.sin(t * math.pi) * 0.025
            # Alternate link thickness to read clearly as forged iron chain!
            r = 0.014 if (i % 2 == 0) else 0.010
            b12_kit.add_cylinder_between(bm_fe, prev, pt, r, r, segs=6)
            prev = pt

    add_chain_swag((0.08, -0.050, 1.18), (DW - 0.08, -0.050, 1.56), sag=0.22, n_links=18)
    add_chain_swag((0.12, -0.052, 0.88), (DW - 0.14, -0.052, 1.12), sag=0.28, n_links=16)

    # Padlock steel shackles
    for px, pz in ((0.44, 0.96), (0.76, 0.72)):
        b12_kit.add_cylinder_between(bm_fe, (px - 0.024, -0.075, pz + 0.04), (px - 0.024, -0.075, pz + 0.11), 0.008, 0.008, segs=6)
        b12_kit.add_cylinder_between(bm_fe, (px + 0.024, -0.075, pz + 0.04), (px + 0.024, -0.075, pz + 0.11), 0.008, 0.008, segs=6)
        b12_kit.add_cylinder_between(bm_fe, (px - 0.024, -0.075, pz + 0.11), (px + 0.024, -0.075, pz + 0.11), 0.008, 0.008, segs=6)
    b12_kit.finish_bmesh(bm_fe, "Haat_SecDoor_IronAndChains", mats["Mat_B12_Dark_Iron"], parent=root, uv_scale=2.5, smooth=True)

    # Twin heavy antique brass padlocks hanging from the chains!
    bm_pad = bmesh.new()
    for px, pz in ((0.44, 0.96), (0.76, 0.72)):
        b12_kit.add_box(bm_pad, px, -0.075, pz, 0.088, 0.036, 0.098)
    b12_kit.finish_bmesh(bm_pad, "Haat_SecDoor_Padlocks", mats["Mat_B12_Padlock_Brass"], parent=root, uv_scale=3.0, smooth=False)
    return root


def build_kerosene_lantern(mats, loc=(2.05, 0.0, 0.0)):
    """Classic Bangladeshi hurricane kerosene lantern ('হারিকেন') with wire guard & warm glass globe."""
    root = bpy.data.objects.new("Haat_KeroseneLantern_Root", None)
    root.location = loc
    bpy.context.scene.collection.objects.link(root)

    segs = 18
    # Flared tin oil tank base + top vented chimney hood + twin tubular air-pipes
    bm_m = bmesh.new()
    base_prof = [
        (0.0, 0.0), (0.088, 0.0), (0.094, 0.022), (0.082, 0.075),
        (0.052, 0.095), (0.048, 0.112), (0.0, 0.112),
    ]
    def lathe(bm, prof):
        rs = []
        for r, z in prof:
            if r < 1e-4:
                rs.append([bm.verts.new(Vector((0, 0, z)))])
            else:
                rs.append([bm.verts.new(Vector((math.cos(2*math.pi*s/segs)*r, math.sin(2*math.pi*s/segs)*r, z))) for s in range(segs)])
        for i in range(len(rs) - 1):
            ra, rb = rs[i], rs[i + 1]
            if len(ra) == 1:
                for s in range(segs):
                    bm.faces.new((ra[0], rb[(s+1)%segs], rb[s]))
            elif len(rb) == 1:
                for s in range(segs):
                    bm.faces.new((ra[s], ra[(s+1)%segs], rb[0]))
            else:
                for s in range(segs):
                    sn = (s + 1) % segs
                    bm.faces.new((ra[s], ra[sn], rb[sn], rb[s]))

    lathe(bm_m, base_prof)
    hood_prof = [
        (0.0, 0.245), (0.056, 0.245), (0.078, 0.258), (0.046, 0.275),
        (0.040, 0.325), (0.050, 0.332), (0.028, 0.352), (0.0, 0.352),
    ]
    lathe(bm_m, hood_prof)
    # Twin external air-pipes curving up left & right sides + arched carrying bail handle
    for sx in (-1, 1):
        b12_kit.add_cylinder_between(bm_m, (sx * 0.082, 0, 0.065), (sx * 0.095, 0, 0.175), 0.010, 0.010, segs=8)
        b12_kit.add_cylinder_between(bm_m, (sx * 0.095, 0, 0.175), (sx * 0.044, 0, 0.305), 0.010, 0.009, segs=8)
        # Wire bail handle arch
        b12_kit.add_cylinder_between(bm_m, (sx * 0.088, 0, 0.265), (sx * 0.062, 0, 0.395), 0.0045, 0.0045, segs=6)
    b12_kit.add_cylinder_between(bm_m, (-0.062, 0, 0.395), (0.062, 0, 0.395), 0.0045, 0.0045, segs=6)
    b12_kit.finish_bmesh(bm_m, "Haat_Lantern_MetalBody", mats["Mat_B12_Lantern_Metal"], parent=root, uv_scale=3.0, smooth=True)

    # Bulged warm glowing glass globe
    bm_g = bmesh.new()
    globe_prof = [(0.044, 0.110), (0.068, 0.155), (0.072, 0.185), (0.062, 0.220), (0.048, 0.248)]
    lathe(bm_g, globe_prof)
    b12_kit.finish_bmesh(bm_g, "Haat_Lantern_WarmGlobe", mats["Mat_B12_Warm_Bulb"], parent=root, uv_scale=3.0, smooth=True)
    return root


def build_rope_coil(mats, loc=(2.85, 0.0, 0.0)):
    """4-turn braided jute cargo rope coil resting naturally on the ground."""
    root = bpy.data.objects.new("Haat_RopeCoil_Root", None)
    root.location = loc
    bpy.context.scene.collection.objects.link(root)

    bm = bmesh.new()
    n_steps = 56
    segs = 8
    r_rope = 0.017
    pts = []
    for i in range(n_steps + 1):
        t = i / float(n_steps)
        ang = t * 3.6 * 2.0 * math.pi
        rad = 0.14 + t * 0.145
        z = r_rope + (0.018 if t > 0.65 else 0.0) * math.sin((t - 0.65) * math.pi * 2.5)
        pts.append(Vector((math.cos(ang) * rad, math.sin(ang) * rad, max(r_rope, z))))
    rings = []
    for i, p in enumerate(pts):
        tan = (pts[min(i + 1, n_steps)] - pts[max(i - 1, 0)]).normalized()
        up = Vector((0, 0, 1))
        side = tan.cross(up).normalized()
        n_up = side.cross(tan).normalized()
        rings.append([bm.verts.new(p + (side * math.cos(2*math.pi*s/segs) + n_up * math.sin(2*math.pi*s/segs)) * r_rope) for s in range(segs)])
    for i in range(n_steps):
        for s in range(segs):
            sn = (s + 1) % segs
            bm.faces.new((rings[i][s], rings[i][sn], rings[i + 1][sn], rings[i + 1][s]))
    b12_kit.finish_bmesh(bm, "Haat_RopeCoil_Mesh", mats["Mat_B12_Jute_Rope"], parent=root, uv_scale=4.0, smooth=True)
    return root


# ==============================================================================
# BUILD & SAVE STANDALONE WORKSHOP: haat_backroom_hoarding_props.blend
# ==============================================================================
b12_kit.clear_scene()
b12_kit.setup_world_sun()
mats = b12_kit.build_b12_materials()

build_rusty_oil_drum(mats,           loc=(-1.55, 0.0, 0.0))
build_security_door_and_chains(mats, loc=(-0.55, 0.0, 0.0))
build_kerosene_lantern(mats,         loc=( 1.45, 0.0, 0.0))
build_rope_coil(mats,                loc=( 2.25, 0.0, 0.0))

out_blend = os.path.join(b12_kit.PROPS_DIR, "haat_backroom_hoarding_props.blend")
bpy.ops.wm.save_as_mainfile(filepath=out_blend)
total_faces = sum(len(o.data.polygons) for o in bpy.data.objects if o.type == 'MESH')
print(f"SAVED_B12_WORKSHOP={out_blend} | total_faces={total_faces}")
