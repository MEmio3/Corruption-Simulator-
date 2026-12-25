from pathlib import Path
import bpy,re,sys
from mathutils import Vector
root=Path(__file__).resolve().parents[1]
bpy.ops.wm.open_mainfile(filepath=str(root/'TeaLane.blend'),load_ui=False,use_scripts=False)
exec(Path(__file__).with_name('road_parts.py').read_text())
s=bpy.context.scene
for k in ['Earth','Track']:
    o=s.objects.get(k)
    assert o and o.type=='MESH',k
    bpy.data.objects.remove(o,do_unlink=True)
for o in s.objects:
    if o.name.lower().startswith(('grass','verge')) and -4.95<o.location.y<-4.0:
        o.location.y+=.67
kit=root/'GodotKit'
old=(kit/'TeaLane.tscn').read_text()
header=old.split('[sub_resource')[0].replace('[gd_scene format=3]','[gd_scene format=3]')
nodes='[node name="TeaLaneRoads" type="Node3D"]\n[node name="Afternoon"'+old.split('[node name="Afternoon"')[1]
def shift(m):
    y=float(m.group(2))
    return m.group(1)+str(y-.67 if 4<y<4.95 else y)+')'
nodes=re.sub(r'(position = Vector3\([^,]+, -0.025, )([0-9.]+)\)',shift,nodes)
ids={}
for i,key in enumerate(library):
    ids[key]='road'+str(i)
    header+=f'[ext_resource type="PackedScene" path="Roads/{key}.gltf" id="{ids[key]}"]\n'
lines=['[node name="Terrain" type="Node3D" parent="."]']
groups={}
for name in ['Road','Drainage','Frontage','Banks','Dress']:
    group=bpy.data.collections.new(name)
    s.collection.children.link(group)
    groups[name]=group
def put(k,x,y,z=0,a=0,group='Dress'):
    obj=bpy.data.objects.new(k,library[k])
    groups[group].objects.link(obj)
    obj.location=(x,y,z)
    obj.rotation_euler.z=a
    lines.append(f'[node name="{k}_{len(lines)}" parent="Terrain" instance=ExtResource("{ids[k]}")]\nposition = Vector3({x},{z},{-y})\nrotation = Vector3(0,{a},0)')
for x in range(-32,33,4):
    wet=x in [-20,-8,0,12,24]
    put('Lane_Monsoon' if wet else 'Lane_Packed',x,-6.9,group='Road')
    if wet:put('RutPool',x-.09,-7.64,-.016,group='Road')
    put('Drain_Earth',x,-4.45,group='Drainage')
    put('Drain_Water',x,-4.45,-.131,group='Drainage')
    if x in [-4,4,8,12]:put('Drain_BrickLip',x,-4.45,group='Drainage')
    put('Shoulder',x,-9.35,group='Banks')
    for j in range(8):
        put('Yard_4m',x,-2+4*j,group='Frontage')
        put('Yard_4m',x,-11.8-4*j,group='Banks')
    for i in range(4):
        if rng.random()<.54:put('Shingle_'+str(1+i%2),x-1.5+i,-5.16+rng.uniform(-.16,.11),.005,rng.uniform(-.32,.32))
        if rng.random()<.52:put('Shingle_'+str(1+i%2),x-1.5+i,-8.68+rng.uniform(-.12,.12),.005,rng.uniform(-.28,.28))
    for i in range(2):put('Windfall',x+rng.uniform(-1.8,1.8),-3.72,0,rng.random()*.28)
for k,x in [('Walkover_Sal',-4),('Walkover_Slab',4.9),('Walkover_Slab',6.9),('Walkover_Sal',9.35),('Drain_Grate',1.29)]:
    put(k,x,-4.45,.025 if k=='Walkover_Sal' else .01,group='Drainage')
for x,y,angle in [(-6.3,-3.55,.14),(-1.2,-3.42,-.2),(2.24,-3.44,.12),(10.67,-3.48,.16),(-4.1,-9.38,.08),(3.24,-9.38,-.06)]:
    put('Mud_Rim',x,y,0,angle)
    put('Mud_Fill',x,y,0,angle)
# One broad walking surface per strip and independent crossings. The drain remains below grade.
lines+=['[node name="GroundBody" type="StaticBody3D" parent="Terrain"]']
def collision(name,x,y,z,w,d):
    global header
    header+=f'[sub_resource type="BoxShape3D" id="{name}"]\nsize = Vector3({w},0.18,{d})\n'
    lines.append(f'[node name="{name}" type="CollisionShape3D" parent="Terrain/GroundBody"]\nshape = SubResource("{name}")\nposition = Vector3({x},{z-.09},{-y})')
collision('Roadbed',0,-6.9,.012,68,4)
collision('Frontage',0,12,0,68,32)
collision('Verge',0,-25.35,0,68,32.9)
collision('DrainBed',0,-4.45,-.21,68,.9)
for i,(x,w,h) in enumerate([(-4,1.615,.09),(5.9,4,.074),(9.35,1.615,.09),(1.29,.8,.05)]):
    collision('Bridge'+str(i),x,-4.45,h,w,1.14)
(kit/'TeaLaneRoads.tscn').write_text(header+'\n'+nodes+'\n'+'\n'.join(lines)+'\n')
s.render.resolution_x=1408
s.render.resolution_y=832
s.cycles.samples=10
s.cycles.max_bounces=3
s.cycles.transparent_max_bounces=20
s.view_settings.exposure=.12
def camera(pos,target,lens):
    cam=s.camera
    cam.location=pos
    cam.rotation_euler=(Vector(target)-cam.location).to_track_quat('-Z','Y').to_euler()
    cam.data.lens=lens
camera((-5.6,-15.15,3.05),(.9,-3.45,1.04),29)
s.render.filepath=str(root/'Previews'/'Roads.png')
bpy.context.preferences.filepaths.save_version=0
bpy.ops.file.pack_all()
bpy.ops.wm.save_as_mainfile(filepath=str(root/'TeaLaneRoads.blend'),compress=True)
bpy.ops.render.render(write_still=True)
camera((-3.95,-9.21,1.64),(.22,-5.86,.18),31)
s.render.filepath=str(root/'Previews'/'Ruts.png')
bpy.ops.render.render(write_still=True)
