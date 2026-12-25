extends SceneTree
func _initialize():
    var lane = load("res://GodotKit/TeaLane.tscn").instantiate()
    print("Lane objects ",lane.get_child_count())
    assert(lane.get_child_count()>150)
    for file in DirAccess.get_files_at("res://GodotKit/Vegetation"):
        if not file.ends_with(".gltf"):
            continue
        var obj=load("res://GodotKit/Vegetation/"+file).instantiate()
        var meshes=obj.find_children("*","MeshInstance3D",true,false)
        if obj is MeshInstance3D: meshes.append(obj)
        assert(meshes.size()==1)
        var masked=0
        var count=0
        for i in meshes[0].mesh.get_surface_count():
            var mat=meshes[0].mesh.surface_get_material(i)
            if mat.albedo_texture: count+=1
            if mat.transparency==BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR:masked+=1
        print(file," textured ",count," masks ",masked)
        assert(count>0)
        if file.begins_with("Mango") or file.begins_with("Krishna") or file.begins_with("Verge"):assert(masked>0)
        obj.free()
    lane.free()
    print("PASS")
    quit()
