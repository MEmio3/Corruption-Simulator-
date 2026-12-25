from pathlib import Path
import bpy,bmesh,random,math,json
from math import sin,cos,pi,exp
from mathutils import Vector,Euler
root=Path(__file__).resolve().parents[1]
out=root/'GodotKit/Roads'
rng=random.Random(370)
library={}
mats={}
def material(key,color=None,rough=.83):
    m=bpy.data.materials.new('RV_'+key)
    m.use_nodes=True
    mats[key]=m
    nodes=m.node_tree.nodes
    link=m.node_tree.links.new
    sh=next(n for n in nodes if n.type=='BSDF_PRINCIPLED')
    sh.inputs['Roughness'].default_value=rough
    if color:
        sh.inputs['Base Color'].default_value=[(a/255)**2.2 for a in color]+[1]
        m.diffuse_color=sh.inputs['Base Color'].default_value
        return
    for i,kind in enumerate(['Albedo','Normal','Roughness']):
        tex=nodes.new('ShaderNodeTexImage')
        tex.location=(-860,330-i*325)
        tex.image=bpy.data.images.load(str(out/'Maps'/(key+kind+'.png')),check_existing=True)
        plug=tex.outputs[0]
        if i:tex.image.colorspace_settings.name='Non-Color'
        if kind=='Normal':
            n=nodes.new('ShaderNodeNormalMap')
            n.location=(-495,0)
            link(plug,n.inputs[1])
            plug=n.outputs[0]
        link(plug,sh.inputs[['Base Color','Normal','Roughness'][i]])
for k in ['Packed','Plain','Monsoon','Fade','Silt','Water','Yard']:material(k)
for k,c in {'Clay':(161,76,47),'Burnt':(129,62,43),'Pale':(188,104,66),'Gravel':(149,119,88),'Stone':(106,86,66),'Sand':(182,148,108),'Mortar':(128,115,93),'Timber':(119,76,45),'Wood':(149,96,51),'Nail':(60,55,48),'Leaf':(149,109,40),'Olive':(103,96,42)}.items():material(k,c)

def begin():
    global verts,faces,slots,colors,coords
    verts=[];faces=[];slots=[];colors=[];coords=[]
def add(points,polys,key,uv=None):
    k=len(verts)
    verts.extend(points)
    if key not in colors:colors.append(key)
    for face in polys:
        faces.append([i+k for i in face])
        slots.append(colors.index(key))
        coords.append([uv[i] for i in face] if uv else None)
def grid(nx,ny,func,key):
    points=[];uv=[];polys=[]
    for i in range(nx+1):
        for j in range(ny+1):
            x,y,z,u,v=func(i,j)
            points.append((x,y,z));uv.append((u,v))
            if i<nx and j<ny:
                a=i*(ny+1)+j
                polys.append((a,a+ny+1,a+ny+2,a+1))
    add(points,polys,key,uv)
def box(key,pos,size,rot=(0,0,0)):
    mat=Euler(rot).to_matrix()
    pts=[Vector(pos)+mat@Vector((i*size[0]/2,j*size[1]/2,k*size[2]/2)) for k in [-1,1] for i,j in [(-1,-1),(1,-1),(1,1),(-1,1)]]
    add(pts,[(3,2,1,0),(4,5,6,7)]+[(i,(i+1)%4,4+(i+1)%4,4+i) for i in range(4)],key)
def finish(name,smooth=False,bevel=0):
    mesh=bpy.data.meshes.new(name)
    mesh.from_pydata(verts,[],faces)
    for key in colors:mesh.materials.append(mats[key])
    for f,slot in zip(mesh.polygons,slots):f.material_index=slot
    bm=bmesh.new();bm.from_mesh(mesh)
    if bevel:bmesh.ops.bevel(bm,geom=list(bm.edges),offset=bevel,segments=1,affect='EDGES',clamp_overlap=True)
    bm.normal_update()
    uv=bm.loops.layers.uv.new('UVMap')
    for i,f in enumerate(bm.faces):
        f.smooth=smooth
        axis=max(range(3),key=lambda a:abs(f.normal[a]))
        a,b=((1,2),(0,2),(0,1))[axis]
        for j,loop in enumerate(f.loops):
            p=loop.vert.co
            loop[uv].uv=coords[i][j] if not bevel and coords[i] else (p[a],p[b])
    bmesh.ops.triangulate(bm,faces=list(bm.faces))
    bm.to_mesh(mesh);bm.free();mesh.update()
    library[name]=mesh

def road(i,j):
    x=i/8;y=(j-32)/16
    drift=.057*sin(x*pi/2)+.031*sin(x*pi)
    fade=sin(pi*x/4)**2
    z=.049*(1-(y/2)**2)
    if style!='Plain':
        for side in (-1,1):
            r=abs(y-side*.74-drift)
            rut=1-(x/4)**2*(3-x/2) if style=='Fade' else 1
            z-=rut*.042*exp(-(r/.172)**2)
            z+=rut*.008*exp(-((r-.237)/.074)**2)
    if style=='Monsoon':
        z-=.056*exp(-((x-1.91)/.84)**2-((y+.74)/.32)**2)*fade
    z+=fade*(1-(y/2)**2)*(.005*sin(6*x+9*y)+.003*cos(12*x-17*y))
    return x-2,y,z,x/4,y/4+.5
for style in ('Packed','Monsoon','Plain','Fade'):
    begin();grid(32,64,road,style);finish('Lane_'+style,True)
style='Packed'
# All curved pieces share one pivot at the arc centre. Positive X tangent at entry.
def bend(sample,offset):
    x,y,z,u,v=sample
    angle=(x+2)*pi/24
    radius=24/pi-y-offset
    return radius*sin(angle),-radius*cos(angle),z,u,v
begin();grid(32,64,lambda i,j:bend(road(i,j),0),'Packed');finish('Bend30',True)
begin()
grid(12,4,lambda i,j:(i*.125-.75,j*.09-.18,0,i/32,j*.09), 'Water')
finish('RutPool')
begin()
grid(1,1,lambda i,j:((i-.5)*4,(j-.5)*4,0,i,j),'Yard')
finish('Yard_4m')
begin()
grid(1,1,lambda i,j:((i-.5)*4,(j-.5)*.9,0,i,j*.225),'Yard')
finish('Shoulder')
# Section follows the soil bank down to the channel bed, then back to grade.
profile=[(-.45,0),(-.365,-.009),(-.308,-.036),(-.24,-.144),(-.155,-.245),(.155,-.245),(.24,-.144),(.308,-.036),(.365,-.009),(.45,0)]
dist=[0]
for a,b in zip(profile,profile[1:]):dist.append(dist[-1]+math.dist(a,b))
def channel(i,j):
    y,z=profile[j]
    noise=sin(i*pi/24)*sin(j*pi/9)
    return i/6-2,y+.014*noise*cos(i*1.6+j),z+.018*noise*sin(1.94*i+3*j),i/24,dist[j]/2
begin();grid(24,9,channel,'Silt');finish('Drain_Earth',True)
for side,offset in [('Inner',2.45),('Outer',-2.45)]:
    begin();grid(24,9,lambda i,j:bend(channel(i,j),offset),'Silt');finish('Drain30_'+side,True)
    begin();grid(24,1,lambda i,j:bend((i/6-2,.59*j-.295,0,i/24,.59*j),offset),'Water');finish('Water30_'+side,True)
begin();grid(1,1,lambda i,j:(4*i-2,.59*j-.295,0,i,j*.59),'Water');finish('Drain_Water')
begin()
for sign in [-1,1]:
    box('Mortar',(0,sign*.345,-.075),(4,.141,.16))
    for i in range(16):
        box(rng.choice(['Burnt','Clay','Clay','Pale']),(-1.875+.25*i,sign*.345,-.019+rng.uniform(-.004,.004)),(.242,.153,.074),(0,rng.uniform(-.019,.019),rng.uniform(-.017,.017)))
finish('Drain_BrickLip',bevel=.007)
begin()
for s in [-1,1]:
    box('Timber',(s*.587,0,-.026),(.084,1.02,.05))
for i in range(9):
    x=(i-4)*.18
    box('Timber' if i%3 else 'Wood',(x,0,.036),(.173,1.13+rng.uniform(-.027,.027),.057),(0,rng.uniform(-.018,.018),0))
    for s in [-1,1]:box('Nail',(x,.426*s,.065),(.015,.015,.005))
finish('Walkover_Sal',bevel=.002)
begin()
for i in range(4):box('Mortar',((i-1.5)*.5,0,.018),(.492,1.17,.091))
finish('Walkover_Slab',bevel=.012)
begin()
for i in range(9):
    box('Nail',((i-4)*.09,0,.019),(.037,.99,.04))
for y in [-.415,0,.415]:box('Nail',(0,y,-.005),(.81,.045,.043))
finish('Drain_Grate',bevel=.005)
# A feathered, shallow mud pad. Outer edge sits slightly below grade.
begin()
pts=[(0,0,.006)];uv=[(.5,.5)];polys=[]
for ring,r in enumerate([.57,.79,.92,1]):
    for i in range(32):
        a=i*pi/16
        q=r*(1+.095*cos(3*a)+.074*sin(7*a)+.032*sin(13*a))
        x=.98*cos(a)*q;y=.43*sin(a)*q
        pts.append((x,y,[.008,.026,.012,-.008][ring]))
        uv.append((.5+x*.45,.5+y*.45))
        k=1+32*ring+i;l=1+32*ring+(i+1)%32
        polys.append((0,k,l) if not ring else (k-32,k,l,l-32))
add(pts,polys,'Silt',uv);finish('Mud_Rim',True)
begin()
water=[(x,y,.012) for x,y,z in pts[:33]]
water.extend([(x*.9,y*.9,.012) for x,y,z in pts[33:65]])
add(water,polys[:64],'Water',uv[:65])
finish('Mud_Fill')
for variant in range(2):
    begin()
    for i in range(28):
        x=rng.uniform(-.85,.85);y=rng.uniform(-.18,.18)
        r=rng.uniform(.009,.042)
        a=rng.random()*pi
        points=[(x+cos(a+j*pi/3)*r,y+sin(a+j*pi/3)*r*.73,-.007) for j in range(6)]
        points.extend([(x+cos(a+j*pi/3)*r*.63,y+sin(a+j*pi/3)*r*.5,r*.46) for j in range(6)])
        add(points,[(j,(j+1)%6,(j+1)%6+6,j+6) for j in range(6)]+[tuple(range(6,12))],rng.choice(['Gravel','Stone','Sand','Clay']))
    finish('Shingle_'+str(variant+1))
begin()
for i in range(9):
    x=rng.uniform(-.6,.6);y=rng.uniform(-.18,.18);a=rng.uniform(0,pi*2)
    r=rng.uniform(.065,.105)
    points=[(x+cos(a)*u-sin(a)*v,y+sin(a)*u+cos(a)*v,z) for u,v,z in [(-r,0,.008),(0,-r*.36,.002),(.17*r,0,.019),(0,r*.36,.002),(r,0,.006)]]
    add(points,[(0,1,2),(0,2,3),(1,4,2),(2,4,3)],rng.choice(['Olive','Leaf','Burnt']))
finish('Windfall')
