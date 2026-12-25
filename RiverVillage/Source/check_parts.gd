extends SceneTree

func _initialize():
    check.call_deferred()

func check():
    var parts = 0
    var total = 0
    for file in DirAccess.get_files_at("res://Parts"):
        if file.ends_with(".gltf"):
            var part = load("res://Parts/"+file).instantiate()
            assert(part is MeshInstance3D or part.find_children("*","MeshInstance3D",true,false).size()>0)
            parts+=1
            part.free()
    for file in DirAccess.get_files_at("res://Buildings"):
        if file.ends_with(".gltf"):
            var holder = preload("res://DoorCollisions.gd").new()
            var model = load("res://Buildings/"+file).instantiate()
            holder.add_child(model)
            root.add_child(holder)
            var doors = holder.find_children("Door_HingeLeft*", "MeshInstance3D", true, false)
            for door in doors:
                var body = door.get_node("DoorBody")
                assert(body.get_child(0).shape is BoxShape3D)
                assert(door.get_aabb().get_center().distance_to(body.get_child(0).position)<0.1)
                total+=1
            holder.free()
    print("Verified parts ",parts," and door bodies ",total)
    quit()
