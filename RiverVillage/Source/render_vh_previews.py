import bpy, math, os
from mathutils import Vector

RV = r"E:\0_CorruptionSimulator\RiverVillage"
stem = os.path.splitext(os.path.basename(bpy.data.filepath))[0]
s = bpy.context.scene
c = bpy.data.objects["Camera"]
s.camera = c
s.render.engine = "CYCLES"
s.cycles.samples = 32
s.cycles.use_denoising = True
s.render.resolution_x = 1280
s.render.resolution_y = 800

if stem == "M4_AuditVIP":
    if os.environ.get("ONLY_GARAGE") != "1":
        c.location = (-8.2, -10.2, 3.85)
        c.rotation_euler = (Vector((0.2, -0.4, 1.75)) - c.location).to_track_quat("-Z", "Y").to_euler()
        c.data.lens = 35
        s.render.filepath = os.path.join(RV, "Previews", "M4_AuditVIP.png")
        bpy.ops.render.render(write_still=True)

    c.location = (1.55, -3.55, 1.38)
    c.rotation_euler = (Vector((2.92, -0.15, 0.84)) - c.location).to_track_quat("-Z", "Y").to_euler()
    c.data.lens = 35
    s.render.filepath = os.path.join(RV, "Previews", "M4_AuditVIP_Garage.png")
    bpy.ops.render.render(write_still=True)

elif stem == "V1_TeamVault":
    c.location = (-5.75, -6.65, 3.25)
    c.rotation_euler = (Vector((0.0, 0.1, 2.15)) - c.location).to_track_quat("-Z", "Y").to_euler()
    c.data.lens = 35
    s.render.filepath = os.path.join(RV, "Previews", "V1_TeamVault.png")
    bpy.ops.render.render(write_still=True)

    bpy.data.objects["Vault_CashFlap"].rotation_euler = (math.radians(28.0), 0.0, 0.0)
    c.location = (0.15, -1.65, 1.55)
    c.rotation_euler = (Vector((0.05, 1.15, 1.25)) - c.location).to_track_quat("-Z", "Y").to_euler()
    c.data.lens = 32
    s.render.filepath = os.path.join(RV, "Previews", "V1_TeamVault_Interior.png")
    bpy.ops.render.render(write_still=True)

elif stem in ("H6_Chalk", "H7_Ochre", "H8_Mist"):
    c.location = (-6.2, -8.2, 3.15)
    c.rotation_euler = (Vector((0.1, -0.8, 1.75)) - c.location).to_track_quat("-Z", "Y").to_euler()
    c.data.lens = 35
    s.render.filepath = os.path.join(RV, "Previews", f"{stem}.png")
    bpy.ops.render.render(write_still=True)

print("PREVIEW_RENDER_DONE:", stem)
