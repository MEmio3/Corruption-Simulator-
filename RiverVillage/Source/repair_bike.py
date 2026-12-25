import bpy
from pathlib import Path
base=Path(__file__).resolve().parents[1]
bpy.context.preferences.filepaths.save_version=0
for name in ['RoadsideKit','TeaLaneRoadside']:
    path=base/(name+'.blend')
    bpy.ops.wm.open_mainfile(filepath=str(path),load_ui=False,use_scripts=False)
    obj=next(o for o in bpy.context.scene.objects if o.name.startswith('BlackBicycle'))
    mesh=obj.data
    uv=mesh.uv_layers.active
    fixed=0
    for f in mesh.polygons:
        a,b,c=[uv.data[i].uv.copy() for i in f.loop_indices]
        if abs((b.x-a.x)*(c.y-a.y)-(b.y-a.y)*(c.x-a.x))<1e-8:
            for i,p in zip(f.loop_indices,[(0,0),(.001,0),(0,.001)]):
                uv.data[i].uv=(a.x+p[0],a.y+p[1])
            fixed+=1
    mesh.update()
    print('Repaired',fixed)
    if name=='RoadsideKit':
        bpy.ops.object.select_all(action='DESELECT')
        obj.select_set(True)
        bpy.context.view_layer.objects.active=obj
        pose=obj.matrix_world.copy()
        from mathutils import Matrix
        obj.matrix_world=Matrix.Identity(4)
        bpy.context.view_layer.update()
        bpy.ops.export_scene.gltf(filepath=str(base/'GodotKit/Roadside/BlackBicycle.gltf'),export_format='GLTF_SEPARATE',use_selection=True,export_tangents=True)
        obj.matrix_world=pose
    bpy.ops.wm.save_as_mainfile(filepath=str(path),compress=True)
