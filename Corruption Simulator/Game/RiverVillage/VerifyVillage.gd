extends Node

# Automated verification & visual inspection capture script for RiverVillage.tscn.
# Verifies all 30 buildings/crossings, collisions, interactive targets, and saves
# 4 rendered Godot 4.7.2 screenshots into RiverVillage/QA/ when run with a renderer.

var map_inst: Node3D
var cam: Camera3D
var step_index := 0
var frame_wait := 0
var shots := [
	{"name": "Godot_RV_Overview.png", "pos": Vector3(48.0, 34.0, -24.0), "look": Vector3(48.0, 0.0, 34.0)},
	{"name": "Godot_RV_NorthBridge.png", "pos": Vector3(56.0, 3.2, 10.5), "look": Vector3(48.0, 1.5, 32.0)},
	{"name": "Godot_RV_SouthDepot.png", "pos": Vector3(36.0, 3.0, 53.5), "look": Vector3(30.0, 1.8, 46.0)},
	{"name": "Godot_RV_AuditVespa.png", "pos": Vector3(81.0, 2.5, 69.0), "look": Vector3(84.5, 1.3, 76.0)},
	{"name": "Godot_RV_CivicVault.png", "pos": Vector3(73.0, 3.2, -6.5), "look": Vector3(82.0, 1.8, -13.0)},
]


func _ready() -> void:
	var packed := load("res://Game/RiverVillage/RiverVillage.tscn") as PackedScene
	if packed == null:
		push_error("FAILED_LOAD_RIVERVILLAGE_TSCN")
		get_tree().quit(1)
		return

	map_inst = packed.instantiate() as Node3D
	add_child(map_inst)

	# Hide Player HUD & release mouse for clean camera screenshots
	var player := map_inst.get_node_or_null("Player")
	if player != null:
		player.set_physics_process(false)
		player.set_process_unhandled_input(false)
		player.visible = false
	var hud := map_inst.get_node_or_null("VillageHud")
	if hud != null:
		hud.visible = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

	# Audit scene counts
	var bldgs := map_inst.get_node("Buildings")
	var col_count := 0
	var mesh_count := 0
	for n in walk_nodes(map_inst):
		if n is StaticBody3D or n is AnimatableBody3D:
			col_count += 1
		if n is MeshInstance3D:
			mesh_count += 1

	var target_count: int = map_inst.interactive_targets.size()
	print("RV_BUILDINGS_COUNT:", bldgs.get_child_count())
	print("RV_INTERACTIVE_TARGETS:", target_count)
	print("RV_COLLISION_BODIES:", col_count)
	print("RV_MESH_INSTANCES:", mesh_count)

	if bldgs.get_child_count() < 30 or target_count < 30 or col_count < 40:
		push_error("RV_VERIFICATION_COUNTS_TOO_LOW")
		get_tree().quit(1)
		return

	cam = Camera3D.new()
	cam.fov = 62.0
	cam.far = 300.0
	add_child(cam)
	cam.current = true
	position_camera(0)


func position_camera(idx: int) -> void:
	var s: Dictionary = shots[idx]
	cam.global_position = s["pos"]
	cam.look_at(s["look"], Vector3.UP)
	frame_wait = 4


func _process(_delta: float) -> void:
	if cam == null:
		return
	if frame_wait > 0:
		frame_wait -= 1
		return

	if step_index < shots.size():
		var s: Dictionary = shots[step_index]
		var img := get_viewport().get_texture().get_image()
		if img != null and not img.is_empty():
			var out_path: String = "E:/0_CorruptionSimulator/RiverVillage/QA/" + str(s["name"])
			img.save_png(out_path)
			print("SAVED_GODOT_SHOT:", out_path)
		step_index += 1
		if step_index < shots.size():
			position_camera(step_index)
		else:
			print("GODOT_RIVERVILLAGE_PASS")
			get_tree().quit(0)


func walk_nodes(node: Node) -> Array:
	var out := [node]
	for c in node.get_children():
		out.append_array(walk_nodes(c))
	return out
