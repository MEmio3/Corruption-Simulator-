from pathlib import Path
import sys
import bpy
if not bpy.app.background or bpy.data.filepath:
    raise RuntimeError('Run only in a fresh background Blender process with --factory-startup')
p=Path(__file__).resolve().parent
for src in ['kit.py','structure.py','props.py','extras.py','homes.py','village.py']:
    exec(compile((p/src).read_text(),src,'exec'))
def glb(folder,name):
    bpy.ops.export_scene.gltf(filepath=str(root/folder/(name+'.glb')),use_active_scene=True,export_tangents=True,export_extras=True,export_yup=True,export_format='GLB')
    # Preserve the Blender tint when the exporter only keeps the texture.
    import struct
    path=root/folder/(name+'.glb')
    data=path.read_bytes()
    size=struct.unpack_from('<I',data,12)[0]
    doc=json.loads(data[20:20+size])
    for m in doc['materials']:
        key=m['name'].split('.')[0]
        if key in materials:
            m['pbrMetallicRoughness']['baseColorFactor']=list(materials[key].diffuse_color)
    header=json.dumps(doc,separators=(',',':')).encode()
    header+=b' '*(-len(header)%4)
    chunk=data[20+size:]
    path.write_bytes(data[:8]+struct.pack('<II',20+len(header)+len(chunk),len(header))+b'JSON'+header+chunk)
def preview(name):
    from mathutils import Vector
    world=bpy.data.worlds.new('Sky')
    world.use_nodes=True
    bg=next(n for n in world.node_tree.nodes if n.type=='BACKGROUND')
    bg.inputs[0].default_value=(.52,.67,.94,1)
    bg.inputs[1].default_value=.65
    scene.world=world
    def add(data,pos,target):
        obj=bpy.data.objects.new(data.name,data)
        scene.collection.objects.link(obj)
        obj.location=pos
        obj.rotation_euler=(Vector(target)-Vector(pos)).to_track_quat('-Z','Y').to_euler()
        return obj
    sun=bpy.data.lights.new('Afternoon','SUN')
    sun.energy=4.2
    sun.angle=.13
    sun.color=(1,.75,.51)
    add(sun,(-5,-7,6),(0,0,0))
    sky=bpy.data.lights.new('Bounce','AREA')
    sky.energy=420
    sky.size=6
    add(sky,(2,-6,5),(0,0,1))
    cam=bpy.data.cameras.new('Camera')
    cam.lens=46
    w=max(o.location.x for o in scene.objects if o.type=='MESH')
    scene.camera=add(cam,(w*1.54,-w*3.24-2,4.9+w*.35),(0,-.61,1.71))
    begin()
    box('Dust',(0,0,-.065),(160,160,.12))
    finish('Studio',0)
    place('Studio')
    scene.render.engine='CYCLES'
    scene.cycles.samples=5
    scene.cycles.max_bounces=3
    scene.cycles.use_denoising=True
    scene.render.resolution_x=1120
    scene.render.resolution_y=720
    scene.render.resolution_percentage=100
    scene.render.filepath=str(root/'Previews'/(name+'.png'))
    bpy.ops.render.render(write_still=True,scene=scene.name)
def save(folder,name):
    for im in images.values():
        if not im.packed_file:im.pack()
    for previous in list(bpy.data.scenes):
        if previous!=scene:bpy.data.scenes.remove(previous)
    for area in bpy.context.screen.areas:
        if area.type=='VIEW_3D':
            view=area.spaces.active
            view.shading.color_type='MATERIAL'
            view.overlay.show_overlays=False
            view.region_3d.view_distance=16
            view.region_3d.view_location=(0,-.5,1.8)
            view.region_3d.view_rotation=Vector((.38,-1,.41)).to_track_quat('Z','Y')
    bpy.context.preferences.filepaths.save_version=0
    bpy.ops.wm.save_as_mainfile(filepath=str(root/folder/(name+'.blend')),compress=True,copy=True)
if '--' in sys.argv:
    for name in sys.argv[sys.argv.index('--')+1:]:
        if name=='Parts':
            scene=bpy.data.scenes.new('Library')
            bpy.context.window.scene=scene
            for key in list(library):
                if key in ['Studio','StaticBounds']:continue
                obj=place(key)
                glb('Parts',key)
                bpy.data.objects.remove(obj,do_unlink=True)
            continue
        create(name)
        bounds=collisions()
        glb('Buildings',name)
        save('Buildings',name)
        if not (root/'Previews'/(name+'.png')).exists():preview(name)
