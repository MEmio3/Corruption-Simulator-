import bpy,bmesh,json,math
from pathlib import Path
from mathutils import Vector,Matrix
root=Path(__file__).resolve().parents[1]
tmp=root/'QA/RS'
out=root/'GodotKit/Roadside'
welltex=next((root.parent/'RoadSideAAssets').glob('tube*/textures'))
def shader(name,col,rough,metal=0,albedo=None,normal=None):
    m=bpy.data.materials.new(name)
    m.use_nodes=True
    nodes=m.node_tree.nodes
    link=m.node_tree.links.new
    sh=next(n for n in nodes if n.type=='BSDF_PRINCIPLED')
    sh.inputs['Base Color'].default_value=[(i/255)**2.2 for i in bytes.fromhex(col)]+[1]
    m.diffuse_color=sh.inputs['Base Color'].default_value
    sh.inputs['Metallic'].default_value=metal
    sh.inputs['Roughness'].default_value=rough
    for slot,file in [('Base Color',albedo),('Normal',normal)]:
        if not file:continue
        t=nodes.new('ShaderNodeTexImage')
        t.image=bpy.data.images.load(str(file),check_existing=True)
        if t.image.size[0]>1024:
            size=1024 if 'Body_Base' in str(file) else 512
            t.image.scale(size,size)
            t.image.pack()
        t.location=(-780,300 if slot=='Base Color' else -120)
        plug=t.outputs[0]
        if slot=='Normal':
            t.image.colorspace_settings.name='Non-Color'
            n=nodes.new('ShaderNodeNormalMap');n.location=(-440,-95)
            link(plug,n.inputs[1]);plug=n.outputs[0]
        link(plug,sh.inputs[slot])
    return m
def tri(o):return len(o.data.loop_triangles)
def simplify(o,target):
    bm=bmesh.new();bm.from_mesh(o.data)
    bmesh.ops.remove_doubles(bm,verts=list(bm.verts),dist=.000005)
    bmesh.ops.delete(bm,geom=[v for v in bm.verts if not v.link_faces],context='VERTS')
    bmesh.ops.triangulate(bm,faces=list(bm.faces))
    bm.to_mesh(o.data);bm.free()
    if tri(o)>target:
        mod=o.modifiers.new('Reduce','DECIMATE')
        mod.ratio=target/tri(o)
        mod.use_collapse_triangulate=True
        deps=bpy.context.evaluated_depsgraph_get()
        mesh=bpy.data.meshes.new_from_object(o.evaluated_get(deps))
        o.modifiers.clear()
        o.data=mesh
def tint(i,nt):
    if 281<=i<=283:return 0,680
    if nt==188:return 1,12
    if i in (90,91,197):return 1,128
    if i in (284,285):return 3,200
    if i==272:return 12,1100
    if i==273:return 14,144
    if i==14:return 9,1100
    if i==269:return 7,190
    if i in (20,23):return 13,130
    if i in (21,22):return 5,80
    if i in (210,211):return 15,250
    if i in (238,239):return 8,240
    if i in (279,280):return 2,490
    if i in (34,35):return 1,330
    if i in (36,37,278,10,12):return 11,160
    if 15<=i<=19:return 5,156
    if 214<=i<=268:return (5 if i%2 else 3),min(148,max(26,int(nt*.08)))
    if i in (9,204,207,144):return 1,240
    if i>=274:return 5,108
    return (4 if i<=13 else 3),min(nt,max(32,int(nt*.112)))
def uvmap(o,atlas=None,keep=False):
    mesh=o.data
    uv=mesh.uv_layers.active or mesh.uv_layers.new(name='UVMap')
    uv.name='UVMap'
    bounds=[Vector(p) for p in o.bound_box]
    lo=bounds[0];span=bounds[6]-lo
    for f in mesh.polygons:
        a,b=((1,2),(0,2),(0,1))[max(range(3),key=lambda k:abs(f.normal[k]))]
        loops=list(f.loop_indices)
        if keep:
            p,q,r=[uv.data[k].uv for k in loops]
            if abs((q.x-p.x)*(r.y-p.y)-(q.y-p.y)*(r.x-p.x))>1e-10:continue
        for k in loops:
            co=mesh.vertices[mesh.loops[k].vertex_index].co
            x=(co[a]-lo[a])/max(span[a],1e-8)
            y=(co[b]-lo[b])/max(span[b],1e-8)
            if atlas is not None:
                x=(atlas%4+.035+.93*x)/4
                y=(3-atlas//4+.035+.93*y)/4
            uv.data[k].uv=(x,y)
    mesh.update()
def combine(objects,name):
    bpy.ops.object.select_all(action='DESELECT')
    for o in objects:o.select_set(True)
    bpy.context.view_layer.objects.active=objects[0]
    if len(objects)>1:bpy.ops.object.join()
    o=objects[0];o.name=name;o.data.name=name
    return o
def export(k,name):
    bpy.ops.wm.open_mainfile(filepath=str(tmp/(k+'.blend')),load_ui=False,use_scripts=False)
    rows=[a.split() for a in (tmp/(k+'.txt')).read_text().splitlines()[1:]]
    objects=[]
    for i,row in enumerate(rows):
        if k=='bike' and abs(float(row[3])-.339)>.23:continue
        o=bpy.context.scene.objects[row[1]]
        objects.append((i,o))
    pre=sum(tri(o) for i,o in objects)
    print('SOURCE',k,pre,len(objects))
    if k=='rick':
        paints=[shader('Meena','ffffff',r,m,out/'Maps/RickshawPaint.png',out/'Maps/RickshawNormal.png') for r,m in [(.6,.05),(.33,.68)]]
    if k=='bike':
        bike=[shader('BlackEnamel','252929',.34,.38),shader('Rubber','171719',.83),shader('Chrome','b3b0a7',.34,.68),shader('Saddle','382e27',.62)]
    for i,o in objects:
        if k=='rick':
            tile,budget=tint(i,tri(o))
            simplify(o,budget)
            o.data.materials.clear()
            o.data.materials.append(paints[int(tile==1)])
            uvmap(o,tile)
        elif k=='bike':
            simplify(o,max(40,int(tri(o)*(.055 if i==45 else .42 if i in (7,0) else .19))))
            for j,m in enumerate(o.data.materials):
                o.data.materials[j]=bike[3 if i==69 else 1 if 'Rough' in m.name else 2 if 'Metal' in m.name or 'Grey' in m.name else 0]
            uvmap(o,keep=True)
        else:
            simplify(o,7400)
            for j,m in enumerate(o.data.materials):
                prefix=m.name.split('.')[0]
                o.data.materials[j]=shader('Pump_'+prefix,'ffffff',.57,.32,welltex/(prefix+'_Base_Color.png'),welltex/(prefix+'_Normal.png'))
            uvmap(o,keep=True)
    obj=combine([o for _,o in objects],name)
    mesh=obj.data
    mesh.validate(clean_customdata=False)
    lo,hi=[Vector(obj.bound_box[i]) for i in (0,6)]
    delta=hi-lo
    scale={'bike':1.79/delta.y,'rick':2.54/delta.x,'well':1.24/delta.z}[k]
    origin=(lo+hi)/2
    origin.z=lo.z
    if k=='well':origin.x=48.492;origin.z=0
    mesh.transform(Matrix.Scale(scale,4)@Matrix.Translation(-origin))
    if k=='bike':mesh.transform(Matrix.Rotation(math.pi/2,4,'Z'))
    mesh.update()
    bm=bmesh.new()
    bm.from_mesh(mesh)
    bmesh.ops.delete(bm,geom=[f for f in bm.faces if f.calc_area()<1e-10],context='FACES')
    bm.to_mesh(mesh)
    bm.free()
    mesh.update()
    uv=mesh.uv_layers.active
    for face in mesh.polygons:
        a,b,c=[uv.data[i].uv.copy() for i in face.loop_indices]
        if abs((b.x-a.x)*(c.y-a.y)-(b.y-a.y)*(c.x-a.x))<1e-9:
            for i,shift in zip(face.loop_indices,[(0,0),(.0004,0),(0,.0004)]):
                uv.data[i].uv=(a.x+shift[0],a.y+shift[1])
    mesh.update()
    mesh.calc_tangents()
    for f in mesh.polygons:
        if any(mesh.loops[i].tangent.length<.99 for i in f.loop_indices):
            f.use_smooth=False
            a=uv.data[f.loop_start].uv.copy()
            for i,shift in zip(f.loop_indices,[(0,0),(.001,0),(0,.001)]):
                uv.data[i].uv=(a.x+shift[0],a.y+shift[1])
    mesh.free_tangents()
    mesh.update()
    bpy.context.view_layer.update()
    print('OUTPUT',name,pre,tri(obj),tuple(round(x,3) for x in obj.dimensions))
    bpy.ops.export_scene.gltf(filepath=str(out/(name+'.gltf')),export_format='GLTF_SEPARATE',export_texture_dir='Maps',export_tangents=True,use_selection=True)
for k,name in [('rick','CycleRickshaw'),('bike','BlackBicycle'),('well','TubeWell')]:export(k,name)
