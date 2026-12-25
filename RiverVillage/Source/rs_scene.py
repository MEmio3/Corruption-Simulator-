from pathlib import Path
import bpy,sys,math
from mathutils import Vector
root=Path(__file__).resolve().parents[1]
kit=root/'GodotKit'
out=kit/'Roadside'
exec((root/'Source/rs_view.py').read_text().split("if __name__")[0])
props=[]
def add(k,x,y,z=0,a=0,scale=1):
    props.append((k,x,y,z,a,scale))
def board(x,y):
    for sign in [-1,1]:add('NoticeLeg',x+sign*.78,y+.094,0)
    add('NoticeFrame',x,y,.77)
    add('RainCap',x,y,1.91)
    for i,name in enumerate(['Regatta','Bridge','Cup']):
        dx=x+.568*(i-1)
        add('Poster_'+name,dx,y-.036,1.29)
        add('PosterTape' if i==1 else 'PosterPins',dx,y-.041,1.29)
def hanger(x,y,z):
    add('HangingBattens',x,y,z)
    add('Poster_Chai',x,y-.008,z)
def vehicles():
    add('CycleRickshaw',-5.82,-5.64,.013,-.025)
    add('BlackBicycle',3.77,-3.21,0,-.16)
    add('BicycleStand',3.685,-3.196,.288,-.16)
    add('PumpPlatform',-.37,-3.24,0)
    add('TubeWell',-.37,-3.24,.123)
def populate():
    for k,x,y,z,a,u in props:
        obj=place(k,x,y,z,a)
        obj.scale=(u,)*3
def portable():
    text=(kit/'TeaLaneRoads.tscn').read_text()
    pos=text.index('[sub_resource')
    header=text[:pos]
    ids={}
    for k,*_ in props:
        if k in ids:continue
        ids[k]='rs'+str(len(ids)+1)
        header+=f'[ext_resource type="PackedScene" path="Roadside/{k}.gltf" id="{ids[k]}"]\n'
    body=text[pos:].replace('name="TeaLaneRoads"','name="TeaLaneRoadside"')
    body+='\n[node name="Roadside" type="Node3D" parent="."]\n'
    for i,(k,x,y,z,a,u) in enumerate(props):
        body+=f'[node name="{k}_{i}" parent="Roadside" instance=ExtResource("{ids[k]}")]\nposition = Vector3({x},{z},{-y})\nrotation = Vector3(0,{a},0)\nscale = Vector3({u},{u},{u})\n'
    body+='[node name="Static" type="StaticBody3D" parent="Roadside"]\n'
    for key,x,y,z,w,d,h,a in [('Rickshaw',-5.82,-5.64,.59,2.4,1.01,1.17,-.025),('Bike',3.77,-3.21,.53,1.72,.32,1.06,-.16),('Plinth',-.37,-3.24,.07,1.42,1.03,.14,0),('Pump',-.37,-3.24,.72,.28,.26,1.2,0),('Board',1.32,-2.42,.94,1.94,.17,1.88,0)]:
        header+=f'[sub_resource type="BoxShape3D" id="rs_{key}"]\nsize = Vector3({w},{h},{d})\n'
        body+=f'[node name="{key}" type="CollisionShape3D" parent="Roadside/Static"]\nshape = SubResource("rs_{key}")\nposition = Vector3({x},{z},{-y})\nrotation = Vector3(0,{a},0)\n'
    (kit/'TeaLaneRoadside.tscn').write_text(header+body)
def save(name):
    bpy.context.preferences.filepaths.save_version=0
    bpy.ops.file.pack_all()
    bpy.ops.wm.save_as_mainfile(filepath=str(root/(name+'.blend')),compress=True)
if 'studio' in sys.argv:
    s=studio()
    board(0,0)
    hanger(1.4,0,1.28)
    add('CycleRickshaw',-2.55,.45,0,-.35)
    add('BlackBicycle',-.58,-1.42,0,.12)
    add('BicycleStand',-.665,-1.43,.288,.12)
    add('PumpPlatform',2.6,-.4)
    add('TubeWell',2.6,-.4,.123)
    populate()
    s.camera.location=(0,-10,3.08)
    s.camera.rotation_euler=(Vector((0,0,.92))-s.camera.location).to_track_quat('-Z','Y').to_euler()
    s.camera.data.lens=43
    save('RoadsideKit')
    shot(s,(.1,-4.29,1.91),(.26,0,1.22),57,'Notices')
else:
    bpy.ops.wm.open_mainfile(filepath=str(root/'TeaLaneRoads.blend'),load_ui=False,use_scripts=False)
    s=bpy.context.scene
    board(1.32,-2.42)
    hanger(5.06,-1.151,.715)
    vehicles()
    portable()
    populate()
    s.render.use_simplify=True
    s.cycles.texture_limit_render='1024'
    s.render.resolution_x=1440;s.render.resolution_y=824
    s.camera.location=(-2.85,-16.65,2.32)
    s.camera.rotation_euler=(Vector((-.67,-3,1.36))-s.camera.location).to_track_quat('-Z','Y').to_euler()
    s.camera.data.lens=26
    s.render.filepath=str(root/'Previews/Roadside.png')
    save('TeaLaneRoadside')
    shot(s,(-2.85,-16.65,2.32),(-.67,-3,1.36),26,'Roadside')
    shot(s,(-1.62,-7.46,1.56),(1.24,-2.45,1.08),41,'PumpCorner')
