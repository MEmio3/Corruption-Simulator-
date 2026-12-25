import bpy, bmesh, math, json
from pathlib import Path
from mathutils import Vector, Matrix
from math import sin,cos,pi
root=Path(__file__).resolve().parents[1]
scene=bpy.context.scene
materials={}
images={}
library={}
def mat(name,color,surface=None,rough=.76,metal=0):
    m=bpy.data.materials.new(name)
    materials[name]=m
    m.use_nodes=True
    nodes=m.node_tree.nodes
    link=m.node_tree.links.new
    shader=next(n for n in nodes if n.type=='BSDF_PRINCIPLED')
    rgb=[(c/255)**2.2 for c in bytes.fromhex(color)]+[1]
    m.diffuse_color=rgb
    shader.inputs['Base Color'].default_value=rgb
    shader.inputs['Roughness'].default_value=rough
    shader.inputs['Metallic'].default_value=metal
    if not surface:return
    for kind in ('Color','Normal'):
        key=surface+kind
        if key not in images:
            im=bpy.data.images.load(str(root/'Textures'/(key+'.png')))
            if kind=='Normal':im.colorspace_settings.name='Non-Color'
            images[key]=im
        tex=nodes.new('ShaderNodeTexImage')
        tex.image=images[key]
        tex.location=(-840,300 if kind=='Color' else -100)
        if kind=='Color':
            mix=nodes.new('ShaderNodeMixRGB')
            mix.blend_type='MULTIPLY'
            mix.inputs[0].default_value=1
            mix.inputs[2].default_value=rgb
            mix.location=(-500,320)
            link(tex.outputs[0],mix.inputs[1])
            link(mix.outputs[0],shader.inputs['Base Color'])
        else:
            n=nodes.new('ShaderNodeNormalMap')
            n.location=(-500,-90)
            link(tex.outputs[0],n.inputs['Color'])
            link(n.outputs[0],shader.inputs['Normal'])

for name,color in [('Honey','e5b456'),('Chalk','fff1ce'),('Lagoon','659e9c'),('Dust','b1a18a'),('Rose','de8465'),('Sage','b0be86')]:mat(name,color,'Lime')
for name,color in [('Sal','75432c'),('Bark','492c26'),('Cane','d6a765'),('Teal','267876'),('Indigo','365578'),('Leaf','708345'),('Board','29443c'),('Rust','ac4731')]:mat(name,color,'Wood')
mat('Brick','ffffff','Brick')
mat('Zinc','508383','Tin',.58,.28)
mat('Steel','a1acac','Tin',.42,.55)
mat('Iron','39434a','Tin',.54,.42)
mat('Brass','e7a649','Tin',.35,.6)
for name,color in [('Chilli','c14a31'),('Milk','ffedc6'),('Jute','c5a474'),('Blue','32628b')]:mat(name,color,'Canvas')
for name,color in [('Tea','793419'),('Ink','20252a'),('Paper','ffedc7'),('Clay','b95c3b'),('Mint','72afa1'),('Red','e54f2d'),('Gold','ffbc34'),('Green','679449'),('DarkGreen','346950'),('Ivory','fff4d9')]:mat(name,color,None,.46)

def begin():
    global verts,faces,slots,colors
    verts=[];faces=[];slots=[];colors=[]
def piece(points,polys,c):
    k=len(verts)
    verts.extend(points)
    if c not in colors:colors.append(c)
    for f in polys:
        faces.append(tuple(k+i for i in f))
        slots.append(colors.index(c))
def box(c,p,d,rot=(0,0,0)):
    from mathutils import Euler
    R=Euler(rot).to_matrix()
    pts=[Vector(p)+R@Vector((a*d[0]/2,b*d[1]/2,z*d[2]/2)) for z in (-1,1) for a,b in [(-1,-1),(1,-1),(1,1),(-1,1)]]
    piece(pts,[(3,2,1,0),(4,5,6,7)]+[(i,(i+1)%4,(i+1)%4+4,i+4) for i in range(4)],c)
def beam(c,a,b,w,h=None):
    v=Vector(b)-Vector(a)
    box(c,(Vector(a)+Vector(b))/2,(w,h or w,v.length),v.to_track_quat('Z','Y').to_euler())
def spin(c,p,profile,n=16,axis=(0,0,1)):
    R=Vector(axis).to_track_quat('Z','Y').to_matrix()
    points=[Vector(p)+R@Vector((r*cos(i*2*pi/n),r*sin(i*2*pi/n),z)) for z,r in profile for i in range(n)]
    last=len(points)-n
    polys=[tuple(reversed(range(n))),tuple(range(last,last+n))]
    for j in range(0,last,n):
        for i in range(n):
            k=(i+1)%n
            polys.append((j+i,j+k,j+k+n,j+i+n))
    piece(points,polys,c)
def rod(c,a,b,r,n=12):
    v=Vector(b)-Vector(a)
    spin(c,a,[(0,r),(v.length,r)],n,v)
def pipe(c,pts,r):
    for a,b in zip(pts,pts[1:]):
        v=(Vector(b)-Vector(a)).normalized()*r*.28
        rod(c,Vector(a)-v,Vector(b)+v,r,10)
def finish(name,bevel=.004):
    mesh=bpy.data.meshes.new(name)
    mesh.from_pydata(verts,[],faces)
    for c in colors:mesh.materials.append(materials[c])
    for f,i in zip(mesh.polygons,slots):f.material_index=i
    bm=bmesh.new()
    bm.from_mesh(mesh)
    bmesh.ops.recalc_face_normals(bm,faces=list(bm.faces))
    if bevel:
        bevel=min(bevel,min(e.calc_length() for e in bm.edges)*.32)
        edges=[e for e in bm.edges if e.is_manifold and e.calc_face_angle()>.79]
        if edges:bmesh.ops.bevel(bm,geom=edges,offset=bevel,segments=1,affect='EDGES',clamp_overlap=True)
        bmesh.ops.dissolve_degenerate(bm,dist=.00001,edges=list(bm.edges))
    bmesh.ops.triangulate(bm,faces=[f for f in bm.faces if len(f.verts)>4])
    bm.normal_update()
    uv=bm.loops.layers.uv.new('UVMap')
    for f in bm.faces:
        normal=f.normal
        axis=max(range(3),key=lambda i:abs(normal[i]))
        a,b=[(1,2),(0,2),(0,1)][axis]
        sign=1 if normal[axis]>0 else -1
        if axis==1:sign=-sign
        tile=2 if colors[f.material_index]=='Brick' else 1.45
        for loop in f.loops:
            v=loop.vert.co
            if colors[f.material_index] in ('Sal','Cane','Bark','Teal') and axis!=2 and max(p.co.z for p in f.verts)-min(p.co.z for p in f.verts)>.38:
                loop[uv].uv=(v[b]/tile,-sign*v[a]/tile)
            else:loop[uv].uv=(sign*v[a]/tile,v[b]/tile)
    bm.to_mesh(mesh)
    bm.free()
    mesh.update()
    library[name]=mesh
def place(name,x=0,y=0,z=0,angle=0,parent=None):
    obj=bpy.data.objects.new(name,library.get(name))
    scene.collection.objects.link(obj)
    obj.parent=parent
    obj.location=(x,y,z)
    obj.rotation_euler.z=angle
    if not obj.data:obj.empty_display_size=.14
    return obj
