extends SceneTree

func _initialize():
    var lane = load("res://GodotKit/TeaLaneRoadside.tscn").instantiate()
    var side = lane.get_node("Roadside")
    print("Collision shapes ",side.get_node("Static").get_child_count())
    var count = 0
    for file in DirAccess.get_files_at("res://GodotKit/Roadside"):
        if not file.ends_with(".gltf"):
            continue
        var obj=load("res://GodotKit/Roadside/"+file).instantiate()
        var meshes=obj.find_children("*","MeshInstance3D",true,false)
        if obj is MeshInstance3D: meshes.append(obj)
        assert(meshes.size()==1)
        var mesh=meshes[0].mesh
        for i in mesh.get_surface_count():
            var mat=mesh.surface_get_material(i)
            if file.begins_with("Poster_") or file=="CycleRickshaw.gltf":
                assert(mat.albedo_texture)
            if file=="CycleRickshaw.gltf":
                assert(mat.normal_enabled and mat.normal_texture)
        count+=1
        obj.free()
    print("Checked ",count," parts")
    lane.free()
    quit()
