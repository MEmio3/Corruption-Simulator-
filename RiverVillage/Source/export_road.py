from pathlib import Path
import bpy
bpy.ops.wm.read_factory_settings(use_empty=True)
exec(Path(__file__).with_name('road_parts.py').read_text())
for name,mesh in library.items():
    obj=bpy.data.objects.new(name,mesh)
    bpy.context.scene.collection.objects.link(obj)
    obj.select_set(True)
    bpy.context.view_layer.objects.active=obj
    bpy.ops.export_scene.gltf(filepath=str(out/(name+'.gltf')),export_format='GLTF_SEPARATE',export_texture_dir='Maps',export_tangents=True,use_selection=True)
    obj.select_set(False)
    obj.location=(5*(len(bpy.context.scene.objects)%4),5*(len(bpy.context.scene.objects)//4),0)
bpy.context.preferences.filepaths.save_version=0
bpy.ops.file.pack_all()
bpy.ops.wm.save_as_mainfile(filepath=str(root/'RoadKit.blend'),compress=True)
