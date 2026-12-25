from pathlib import Path
import bpy
from mathutils import Vector
root=Path(__file__).resolve().parents[1]
file=root/'RoadKit.blend'
bpy.ops.wm.open_mainfile(filepath=str(file),load_ui=False,use_scripts=False)
s=bpy.context.scene
layout={
 'Lane_Packed':(-6,5),'Lane_Monsoon':(-2,5),'Lane_Fade':(2,5),'Lane_Plain':(6,5),
 'Bend30':(-9,-.4),'Drain30_Inner':(-9,-.4),'Drain30_Outer':(-9,-.4),
 'Water30_Outer':(-9,-.4,-.131),'Water30_Inner':(-9,-.4,-.131),
 'RutPool':(-2.09,4.26,-.016),'Drain_Earth':(-2,1.75),'Drain_Water':(-2,1.75,-.131),
 'Drain_BrickLip':(-2,.33),'Drain_Grate':(-.65,-.82),'Walkover_Slab':(-2.82,-.89),
 'Walkover_Sal':(1.2,-.91),'Mud_Rim':(1.3,1.37),'Mud_Fill':(1.3,1.37),
 'Shingle_1':(3.2,-.54),'Shingle_2':(3.2,-1.24),'Windfall':(5.4,-1.05),
 'Shoulder':(6.4,-.1),'Yard_4m':(6.4,1.99)}
# Keep small dressing samples free of the yard and place the arc below the strip.
layout['Yard_4m']=(6.4,-4.1)
for obj in s.objects:
    xy=layout[obj.name]
    obj.location=(*xy,0) if len(xy)==2 else xy
for area in bpy.context.screen.areas:
    if area.type=='VIEW_3D':
        v=area.spaces.active
        v.shading.type='SOLID'
        v.shading.color_type='TEXTURE'
        v.overlay.show_overlays=False
        v.region_3d.view_location=(0,-1.7,.2)
        v.region_3d.view_distance=24
        v.region_3d.view_rotation=Vector((.08,-.55,1)).to_track_quat('Z','Y')
        v.region_3d.view_perspective='ORTHO'
bpy.context.preferences.filepaths.save_version=0
bpy.ops.wm.save_as_mainfile(filepath=str(file),compress=True)
