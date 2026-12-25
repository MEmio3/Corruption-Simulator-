from pathlib import Path
import bpy,bmesh,math
from math import pi,sin,cos
from mathutils import Vector,Matrix
bpy.ops.wm.read_factory_settings(use_empty=True)
scene=bpy.context.scene
root=Path(__file__).resolve().parents[1]
out=root/'GodotKit/Roadside'
library={}
materials={}
kit=(root/'Source/kit.py').read_text()
exec(kit[kit.index('def begin():'):])
def ink(name,hexcode,path=None):
    m=bpy.data.materials.new(name)
    m.use_nodes=True
    materials[name]=m
    nodes=m.node_tree.nodes
    links=m.node_tree.links
    sh=next(n for n in nodes if n.type=='BSDF_PRINCIPLED')
    m.diffuse_color=[(i/255)**2.2 for i in bytes.fromhex(hexcode)]+[1]
    sh.inputs['Base Color'].default_value=m.diffuse_color
    sh.inputs['Roughness'].default_value=.82
    if path:
        tex=nodes.new('ShaderNodeTexImage')
        tex.image=bpy.data.images.load(str(path),check_existing=True)
        tex.location=(-590,280)
        links.new(tex.outputs[0],sh.inputs['Base Color'])
for key,c in [('Teak','824c33'),('Plank','a76b42'),('Dark','553028'),('Turquoise','206462'),('Cream','f0d5a1'),('Brass','d9a955'),('Ink','303539'),('Slab','a49177'),('Brick','ae5436'),('Shade','736956')]:ink(key,c)
begin()
for i in range(9):box('Teak' if i%3 else 'Plank',((i-4)*.203,0,.51),(.199,.05,1.018))
for s in [-1,1]:
    box('Dark',(s*.938,0,.51),(.068,.098,1.1))
    box('Turquoise',(0,0,.51+s*.528),(1.94,.11,.069))
    box('Plank',(0,.047,.51+s*.32),(1.81,.057,.083))
finish('NoticeFrame',.006)
begin()
box('Teak',(0,0,.951),(.092,.1,1.902))
box('Dark',(0,0,.13),(.119,.119,.26))
box('Brass',(0,-.056,1.74),(.037,.018,.037))
finish('NoticeLeg')
begin()
box('Turquoise',(0,0,0),(2.14,.46,.046),(.155,0,0))
for i in range(26):box('Turquoise',((i-12.5)*.081,0,.021),(.025,.461,.018),(.155,0,0))
box('Cream',(0,-.226,-.061),(2.13,.036,.059))
for s in [-1,1]:beam('Dark',(s*.78,.08,-.28),(s*.78,-.16,-.046),.055)
finish('RainCap')
begin()
for s in [-1,1]:rod('Brass',(s*.198,.001,.311),(s*.198,-.008,.311),.011,8)
finish('PosterPins',0)
begin()
for s in [-1,1]:box('Cream',(s*.18,-.002,.312),(.121,.004,.035),(0,s*.38,0))
finish('PosterTape',0)
begin()
for sign in [-1,1]:
    box('Teak',(0,0,sign*.338),(.554,.036,.042))
    rod('Dark',(sign*.181,0,.355),(0,0,.54),.006,8)
finish('HangingBattens',.0015)
for key in ['Regatta','Chai','Cup','Bridge']:
    ink(key,'ffffff',out/'Maps'/(key+'.png'))
    begin()
    points=[];polys=[];uvs=[]
    for j in range(9):
        for i in range(7):
            u=i/6;v=j/8
            curl=(1-v)**6*(.012+.032*u**5)
            points.append(((u-.5)*.48,-curl-.0025*sin(i*2+j)*sin(j*pi/8),(v-.5)*.66+curl*.19))
            uvs.append((u,v))
            if i<6 and j<8:
                a=j*7+i
                polys.append((a,a+1,a+8,a+7))
    piece(points,polys,key)
    name='Poster_'+key
    finish(name,0)
    mesh=library[name]
    for l in mesh.loops:mesh.uv_layers.active.data[l.index].uv=uvs[l.vertex_index]
    for p in mesh.polygons:p.use_smooth=True
begin()
box('Slab',(0,0,.058),(1.42,1.03,.13))
for i in range(6):
    for sign in [-1,1]:
        if sign==-1 and i==1:continue
        box('Brick',((i-2.5)*.231,sign*.473,.14),(.226,.09,.062))
for sign in [-1,1]:
    for j in range(4):box('Brick',(sign*.661,(j-1.5)*.209,.14),(.09,.204,.062))
box('Shade',(-.346,-.185,.124),(.142,.656,.006))
box('Shade',(-.346,0,.127),(.43,.31,.009))
for i in range(6):box('Ink',(-.346+(i-2.5)*.049,0,.134),(.021,.23,.009))
finish('PumpPlatform',.002)
begin()
rod('Ink',(0,0,0),(-.14,-.202,-.281),.012)
box('Ink',(-.14,-.202,-.281),(.064,.031,.014))
finish('BicycleStand',.001)
for name,mesh in library.items():
    bpy.ops.object.select_all(action='DESELECT')
    ob=place(name)
    bpy.context.view_layer.objects.active=ob
    ob.select_set(True)
    bpy.ops.export_scene.gltf(filepath=str(out/(name+'.gltf')),export_format='GLTF_SEPARATE',export_texture_dir='Maps',use_selection=True,export_tangents=True)
