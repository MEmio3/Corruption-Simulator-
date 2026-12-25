extends SceneTree

func _initialize():
    var count = 0
    for file in DirAccess.get_files_at("res://"):
        if not file.ends_with(".glb"):
            continue
        var model = load("res://" + file).instantiate()
        root.add_child(model)
        var shapes = model.find_children("*","CollisionShape3D",true,false)
        var players = model.find_children("*","AnimationPlayer",true,false)
        var doors = model.find_children("Door_HingeLeft*","MeshInstance3D",true,false)
        print(file, " shapes ", shapes.size(), " doors ", doors.size(), " clips ", players[0].get_animation_list() if players.size() else [])
        if shapes.is_empty() or players.is_empty() or doors.is_empty():
            quit(1)
            return
        for clip in players[0].get_animation_list():
            if clip=="RESET":
                continue
            players[0].play(clip)
            players[0].seek(0,true)
            var initial = []
            for door in doors:
                initial.append(door.transform)
            players[0].seek(players[0].current_animation_length,true)
            var moved = false
            for i in doors.size():
                if not doors[i].transform.is_equal_approx(initial[i]):
                    moved = true
            if not moved:
                print("FAILED ",clip)
                quit(1)
                return
        model.free()
        count+=1
    print("Passed ", count)
    quit(0 if count==12 else 1)
