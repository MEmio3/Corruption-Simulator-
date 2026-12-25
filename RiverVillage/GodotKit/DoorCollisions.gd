extends Node3D

# Attach to the parent of one assembled building.
func _ready():
    for door in find_children("Door_HingeLeft*", "MeshInstance3D", true, false):
        if door.has_node("DoorBody"):
            continue
        var body = AnimatableBody3D.new()
        body.name = "DoorBody"
        body.sync_to_physics = false
        door.add_child(body)

        var panel = BoxShape3D.new()
        panel.size = Vector3(1.386, 2.31, 0.06)
        var collider = CollisionShape3D.new()
        collider.shape = panel
        collider.position = Vector3(0.693, 1.155, 0)
        body.add_child(collider)
