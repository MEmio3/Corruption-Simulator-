import bpy,bmesh
from pathlib import Path
from mathutils import Vector
tmp=Path(__file__).resolve().parents[1]/'QA/RS'
bpy.ops.wm.open_mainfile(filepath=str(tmp/'well.blend'),load_ui=False,use_scripts=False)
o=next(o for o in bpy.context.scene.objects if o.type=='MESH')
print(o.matrix_world)
bm=bmesh.new();bm.from_mesh(o.data)
bmesh.ops.remove_doubles(bm,verts=list(bm.verts),dist=.00001)
left=set(bm.verts)
groups=[]
while left:
    stack=[left.pop()];vs=[]
    while stack:
        v=stack.pop();vs.append(v.co.copy())
        for e in v.link_edges:
            w=e.other_vert(v)
            if w in left:left.remove(w);stack.append(w)
    groups.append(vs)
for vs in sorted(groups,key=len,reverse=True)[:18]:
    print(len(vs),*[tuple(round(fn(v[i] for v in vs),3) for i in range(3)) for fn in [min,max]])
