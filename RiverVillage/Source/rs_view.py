from pathlib import Path
import bpy,math
from mathutils import Vector
root=Path(__file__).resolve().parents[1]
out=root/'GodotKit/Roadside'
def place(name,x,y,z=0,angle=0):
    bpy.ops.import_scene.gltf(filepath=str(out/(name+'.gltf')))
    o=next(o for o in bpy.context.selected_objects if o.type=='MESH')
    o.location=(x,y,z)
    o.rotation_mode='XYZ'
    o.rotation_euler.z=angle
    return o
def shot(s,pos,target,lens,key):
    cam=s.camera
    cam.location=pos
    cam.rotation_euler=(Vector(target)-cam.location).to_track_quat('-Z','Y').to_euler()
    cam.data.lens=lens
    s.render.filepath=str(root/'Previews'/(key+'.png'))
    s.cycles.use_denoising=True
    s.cycles.use_auto_tile=True
    s.cycles.tile_size=512
    s.cycles.max_bounces=2
    s.cycles.samples=10
    bpy.ops.render.render(write_still=True)
def studio():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    s=bpy.context.scene
    s.world=bpy.data.worlds.new('Sky')
    s.world.color=(.58,.68,.88)
    bpy.ops.object.light_add(type='SUN',location=(-3,-5,6))
    sun=bpy.context.object
    sun.rotation_euler=(-sun.location).to_track_quat('-Z','Y').to_euler()
    sun.data.energy=4.2;sun.data.angle=.22;sun.data.color=(1,.804,.6)
    bpy.ops.object.camera_add()
    s.camera=bpy.context.object
    bpy.ops.mesh.primitive_plane_add(size=80,location=(0,0,-.002))
    m=bpy.data.materials.new('Clay yard');m.diffuse_color=(.35,.266,.19,1)
    bpy.context.object.data.materials.append(m)
    s.render.engine='CYCLES';s.cycles.samples=6;s.cycles.use_denoising=True
    s.render.resolution_percentage=100;s.render.resolution_x=1344;s.render.resolution_y=680
    return s
if __name__=='__main__':
    s=studio()
    place('CycleRickshaw',-1.35,.25,0,-.54)
    place('BlackBicycle',.89,-.28,0,.16)
    place('TubeWell',2.23,.36,.085,.15)
    shot(s,(.36,-7.67,2.54),(0,0,.91),51,'RoadsideParts')
