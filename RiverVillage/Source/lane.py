from pathlib import Path
import bpy,random,math,sys
from mathutils import Vector
root=Path(__file__).resolve().parents[1]
kit=root/'GodotKit'
bpy.ops.wm.read_factory_settings(use_empty=True)
s=bpy.context.scene
rng=random.Random(370)
items={}
positions=[]
def put(name,x,y,scale=1,angle=0,z=0):
    if name not in items:
        file=next(kit.glob('*/'+name+'.gltf'))
        bpy.ops.import_scene.gltf(filepath=str(file))
        objects=list(bpy.context.selected_objects)
        for ob in objects:
            if '-colonly' in ob.name:ob.hide_render=True;ob.hide_set(True)
            if ob.animation_data:ob.animation_data_clear()
        roots=[o for o in objects if not o.parent]
        if len(roots)>1:
            group=bpy.data.objects.new(name,None)
            s.collection.objects.link(group)
            for child in roots:child.parent=group
            roots=[group]
        items[name]=(roots,file)
    else:
        roots=[obj.copy() for obj in items[name][0]]
        for obj in roots:s.collection.objects.link(obj)
    for o in roots:
        o.location=(x,y,z)
        o.rotation_mode='XYZ'
        o.rotation_euler.z=angle
        o.scale=(scale,)*3
    positions.append((name,x,y,z,angle,scale))
put('H2_Rose',-4,1)
put('T_Tea',7,1)
put('Krishnachura_A',1.25,.7,.96,.3)
put('Mango_A',-9.65,.5,.78,1.1)
put('Mango_B',13.8,2,.88,2.1)
put('Coconut',-5,5.5,.8,1.3)
put('Coconut',9.8,6,.68,.5)
put('Betel',-2.6,5,.92,1.4)
put('Betel',-1.7,5,.74,-.5)
put('Betel',11.95,2.6,.78,2)
for x in range(-28,31,4):
    put(rng.choice(['Mango_A','Mango_B','Betel','Coconut']),x,rng.uniform(11,19),rng.uniform(.57,.93),rng.random()*6)
for x in [-12,-10,-8,1,12,14]:put('BambooFence',x,-2.14)
for x in [-15.68,-7.68]:
    put('PowerPole',x,-3.22,1,-math.pi/2)
put('Cable8m',-15.68,-3.22,1,-math.pi/2,6.12)
for x in [-16,-12,-8,-4,0,4,8,12,16,20]:
    put('BambooFence',x,8)
    put('BambooFence',x+2,8)
for i in range(65):
    x=rng.choice([-1.65,2.4,-7.52,11.5])+rng.uniform(-.36,.36)
    put('Verge'+str(rng.randint(1,3)),x,rng.uniform(-2.06,2.45),rng.uniform(.55,1.22),rng.random()*6,-.025)
for i in range(255):
    x=rng.uniform(-15,16)
    y=rng.uniform(-4.5,-2.3)
    if -5.9<x<-2.2 or 2.55<x<11.45:continue
    if -7.1<x<-.9 and y>-3.34:continue
    put('Verge'+str(rng.randint(1,3)),x,y,rng.uniform(.36,.94),rng.random()*6,-.025)
for i in range(65):
    put('Verge'+str(rng.randint(1,3)),rng.uniform(-16,16),rng.uniform(-12,-9.6),rng.uniform(.5,1),rng.random()*6,-.03)
# Save a portable scene with relative references for the game engine.
lines=['[gd_scene format=3]','']
ids={}
for k,(name,(_,file)) in enumerate(items.items()):
    ids[name]=str(k+1)
    lines.append(f'[ext_resource type="PackedScene" path="{file.relative_to(kit).as_posix()}" id="{k+1}"]')
lines+=[''' 
[sub_resource type="StandardMaterial3D" id="Earth"]
albedo_color = Color(0.52,0.40,0.24,1)
[sub_resource type="PlaneMesh" id="Soil"]
material = SubResource("Earth")
size = Vector2(80,80)
[sub_resource type="StandardMaterial3D" id="Dust"]
albedo_color = Color(0.69,0.52,0.37,1)
[sub_resource type="PlaneMesh" id="Track"]
material = SubResource("Dust")
size = Vector2(80,5.42)
[node name="TeaLane" type="Node3D"]
[node name="Earth" type="MeshInstance3D" parent="."]
position = Vector3(0,-0.008,0)
mesh = SubResource("Soil")
[node name="Path" type="MeshInstance3D" parent="."]
position = Vector3(0,-0.004,6.91)
mesh = SubResource("Track")
[node name="Afternoon" type="DirectionalLight3D" parent="."]
rotation = Vector3(-0.66,-1.03,0)
light_color = Color(1,0.86,0.69,1)
light_energy = 1.65
shadow_enabled = true
''']
for i,(name,x,y,z,a,u) in enumerate(positions):
    lines+=['',f'[node name="{name}_{i}" parent="." instance=ExtResource("{ids[name]}")]',f'position = Vector3({x}, {z}, {-y})',f'rotation = Vector3(0, {a}, 0)',f'scale = Vector3({u}, {u}, {u})']
(kit/'TeaLane.tscn').write_text('\n'.join(lines)+'\n')
def ground(name,z,w,y,colors):
    bpy.ops.mesh.primitive_plane_add(size=2,location=(0,y,z))
    o=bpy.context.object
    o.name=name
    o.scale=(80,w,1)
    mat=bpy.data.materials.new(name)
    mat.use_nodes=True
    o.data.materials.append(mat)
    nodes=mat.node_tree.nodes
    link=mat.node_tree.links.new
    sh=next(n for n in nodes if n.type=='BSDF_PRINCIPLED')
    sh.inputs['Roughness'].default_value=.96
    tex=nodes.new('ShaderNodeTexNoise')
    tex.inputs['Scale'].default_value=1.45
    tex.inputs['Detail'].default_value=8
    link(nodes.new('ShaderNodeNewGeometry').outputs['Position'],tex.inputs[0])
    ramp=nodes.new('ShaderNodeValToRGB')
    for i,c in enumerate(colors):
        e=ramp.color_ramp.elements[i]
        e.position=.26+i*.48
        e.color=(*c,1)
    link(tex.outputs[0],ramp.inputs[0])
    link(ramp.outputs[0],sh.inputs[0])
    bump=nodes.new('ShaderNodeBump')
    bump.inputs['Strength'].default_value=.46
    bump.inputs['Distance'].default_value=.058
    link(tex.outputs[0],bump.inputs['Height'])
    link(bump.outputs[0],sh.inputs['Normal'])
ground('Earth',-.008,80,0,[(.069,.062,.028),(.43,.291,.148)])
ground('Track',-.004,2.71,-6.91,[(.21,.103,.047),(.61,.38,.211)])
s.world=bpy.data.worlds.new('Afternoon')
s.world.use_nodes=True
bg=next(n for n in s.world.node_tree.nodes if n.type=='BACKGROUND')
bg.inputs[0].default_value=(.68,.8,1,1)
bg.inputs[1].default_value=.56
world=s.world.node_tree
mix=world.nodes.new('ShaderNodeMixRGB')
mix.inputs[1].default_value=(.68,.8,1,1)
mix.inputs[2].default_value=(2.1,2.86,4.2,1)
world.links.new(world.nodes.new('ShaderNodeLightPath').outputs['Is Camera Ray'],mix.inputs[0])
world.links.new(mix.outputs[0],bg.inputs[0])
bpy.ops.object.light_add(type='SUN',location=(-10,-6,9))
sun=bpy.context.object
sun.rotation_euler=(-sun.location).to_track_quat('-Z','Y').to_euler()
sun.data.energy=6
sun.data.angle=.094
sun.data.color=(1,.737,.465)
bpy.ops.object.camera_add(location=(-5.4,-17,2.05))
cam=bpy.context.object
cam.rotation_euler=(Vector((.6,0,3.26))-cam.location).to_track_quat('-Z','Y').to_euler()
cam.data.lens=29
s.camera=cam
s.render.engine='CYCLES'
s.cycles.samples=12
s.cycles.max_bounces=3
s.cycles.transparent_max_bounces=24
s.cycles.use_denoising=True
s.render.resolution_percentage=100
s.render.resolution_x=1280
s.render.resolution_y=784
s.render.filepath=str(root/'Previews'/'TeaLane.png')
s.view_settings.exposure=.35
bpy.context.preferences.filepaths.save_version=0
bpy.ops.file.pack_all()
bpy.ops.wm.save_as_mainfile(filepath=str(root/'TeaLane.blend'),compress=True)
bpy.ops.render.render(write_still=True)
