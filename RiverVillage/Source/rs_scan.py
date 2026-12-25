import bpy
from pathlib import Path
from mathutils import Vector
root=Path(__file__).resolve().parents[1]
tmp=root/'QA/RS'
def ingest(k):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    if k=='well':
        bpy.ops.import_scene.fbx(filepath=str(next((root.parent/'RoadSideAAssets').glob('tube*/source/*.fbx'))),use_image_search=False)
    else:bpy.ops.wm.obj_import(filepath=str(tmp/('Pack_transport.obj' if k=='bike' else 'Rikshwah.obj')),use_split_objects=True,use_split_groups=k=='rick')
    objs=[o for o in bpy.context.scene.objects if o.type=='MESH' and o.data.polygons]
    for o in objs:
        mat=o.matrix_world.copy()
        o.parent=None
        o.matrix_world.identity()
        o.data.transform(mat)
    bpy.context.view_layer.update()
    return objs
def tri(o):return sum(len(f.vertices)-2 for f in o.data.polygons)
def center(o):return sum((Vector(v) for v in o.bound_box),Vector())/8
def vec(v):return ' '.join('%g'%round(a,3) for a in v)
for k in ('rick','bike','well'):
    objs=ingest(k)
    with (tmp/(k+'.txt')).open('w') as f:
        print(len(objs),sum(tri(o) for o in objs),file=f)
        for i,o in enumerate(objs):
            print(i,o.name,tri(o),vec(center(o)),vec(o.dimensions),','.join(m.name for m in o.data.materials if m),len(o.data.uv_layers),file=f)
    bpy.ops.wm.save_as_mainfile(filepath=str(tmp/(k+'.blend')),compress=True)
