# Use Blender's glTF exporter to pack the supplied leaf masks into base color alpha.
import bpy, pathlib, json, math
from pathlib import Path
root=Path(__file__).resolve().parents[1]
out=root/'GodotKit'/'Vegetation'
out.mkdir(exist_ok=True)
trees=Path('C:/1_LAB_Unreal/SourceArt/Annex/trees')
maps={f.stem:f for f in (trees/'textures').rglob('*.png')}
def clear():
    bpy.ops.wm.read_factory_settings(use_empty=True)
def assign(mat):
    key=mat.name.removeprefix('Mat_')
    kind=key.split('_')[-1]
    mat.use_nodes=True
    nodes=mat.node_tree.nodes
    link=mat.node_tree.links.new
    shader=next(n for n in nodes if n.type=='BSDF_PRINCIPLED')
    for inp in shader.inputs:
        for conn in list(inp.links):mat.node_tree.links.remove(conn)
    shader.inputs['Metallic'].default_value=0
    shader.inputs['Roughness'].default_value=.83
    shader.inputs['Base Color'].default_value={'Fruit':(.33,.28,.058,1),'Nuts':(.62,.235,.04,1),'RachisDry':(.28,.129,.049,1)}.get(kind,(.22,.25,.063,1))
    k='T_'+key.replace('Fronds','Leaflet')
    def texture(suffix,slot):
        if k+suffix not in maps:return
        tex=nodes.new('ShaderNodeTexImage')
        tex.image=bpy.data.images.load(str(maps[k+suffix]),check_existing=True)
        plug=tex.outputs[0]
        if slot!='Base Color':tex.image.colorspace_settings.name='Non-Color'
        if slot=='Normal':
            normal=nodes.new('ShaderNodeNormalMap')
            link(plug,normal.inputs['Color'])
            normal.inputs['Strength'].default_value=.53
            plug=normal.outputs[0]
        link(plug,shader.inputs[slot])
    for suffix,slot in [('_D','Base Color'),('_diff','Base Color'),('_N','Normal'),('_nor_gl','Normal'),('_A','Alpha')]:
        texture(suffix,slot)
    if kind in ['Flowers','Foliage']:mat.surface_render_method='DITHERED'
def export(name):
    bpy.ops.export_scene.gltf(filepath=str(out/(name+'.gltf')),export_format='GLTF_SEPARATE',export_texture_dir='Maps',export_tangents=True,use_selection=True)
    path=out/(name+'.gltf')
    doc=json.loads(path.read_text())
    for m in doc['materials']:
        m['doubleSided']=True
        p=m['pbrMetallicRoughness']
        if 'Grass' in m['name'] or m['name'].endswith(('Foliage','Flowers')):
            m['alphaMode']='MASK'
            m['alphaCutoff']=.44
            if 'Grass' in m['name']:p['baseColorFactor']=[.81,.72,.49,1]
        if 'baseColorTexture' in p and 'Grass' not in m['name']:
            p['baseColorFactor']=[1,.94,.84,1]
    path.write_text(json.dumps(doc,indent=1))
for file in sorted(trees.glob('SM_Tree_*.glb')):
    clear()
    bpy.ops.import_scene.gltf(filepath=str(file))
    obj=next(o for o in bpy.context.scene.objects if o.type=='MESH')
    for layer in list(obj.data.color_attributes):obj.data.color_attributes.remove(layer)
    for m in obj.data.materials:assign(m)
    export(file.stem[8:])
clear()
bpy.ops.import_scene.gltf(filepath=str(next((root.parent/'Tree and vegitations').rglob('sketchfab.glb'))))
for obj in list(bpy.context.scene.objects):
    if not obj.name.startswith('grass'):continue
    bpy.ops.object.select_all(action='DESELECT')
    obj.select_set(True)
    bpy.context.view_layer.objects.active=obj
    obj.location=(0,0,0)
    bpy.ops.object.transform_apply(location=False,rotation=True,scale=True)
    factor=.42/obj.dimensions.z
    bottom=min(v.co.z for v in obj.data.vertices)
    for v in obj.data.vertices:
        v.co.z-=bottom
        v.co*=factor
    export('Verge'+obj.name[-1])
