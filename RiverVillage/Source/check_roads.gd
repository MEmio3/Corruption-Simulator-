extends SceneTree

func _initialize():
    var lane = load("res://GodotKit/TeaLaneRoads.tscn").instantiate()
    var terrain = lane.get_node("Terrain")
    print("Terrain children ", terrain.get_child_count())
    print("Collision shapes ",terrain.get_node("GroundBody").get_child_count())
    var parts = 0
    for file in DirAccess.get_files_at("res://GodotKit/Roads"):
        if not file.ends_with(".gltf"):
            continue
        var piece = load("res://GodotKit/Roads/"+file).instantiate()
        var meshes = piece.find_children("*","MeshInstance3D",true,false)
        if piece is MeshInstance3D: meshes.append(piece)
        assert(meshes.size()==1)
        var mesh=meshes[0].mesh
        for i in mesh.get_surface_count():
            var flags=mesh.surface_get_format(i)
            assert(flags & Mesh.ARRAY_FORMAT_NORMAL)
            assert(flags & Mesh.ARRAY_FORMAT_TANGENT)
            assert(flags & Mesh.ARRAY_FORMAT_TEX_UV)
            var m=mesh.surface_get_material(i)
            if m.albedo_texture:
                assert(m.normal_enabled and m.normal_texture and m.roughness_texture)
        parts+=1
        piece.free()
    print("Verified ",parts," road parts")
    lane.free()
    quit()
