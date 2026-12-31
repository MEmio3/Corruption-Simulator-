# File: godot_client/scripts/verify_village_landscape.gd
# Exercise the loaded village ground, road collision and grass without a GPU.
# Run Godot --headless --fixed-fps 60 --script res://scripts/verify_village_landscape.gd.
extends SceneTree

const FRAME : float = 1.0 / 60.0
var village : Node3D
var player : CharacterBody3D
var field : Node3D
var road : Node3D
var failures : int = 0


# The loaded terrain, grass and controller are the actual playable nodes.
# Exclude unrelated building construction, lighting and sky during this test.
func _initialize():
	call_deferred("run_checks")


# Collect all failed checks so one broken seam does not hide the next one.
func check(passed : bool, reason : String):
	if not passed:
		push_error(reason)
		failures += 1


# Use fixed physics ticks. Attach only the landscape and controller.
func run_checks():
	village = load("res://scenes/Village_Map_corruption.tscn").instantiate()
	var required : Array = ["VillageTerrainMesh", "RoadsAndCourtyards", "RealisticVillageGrassField", "FirstPersonTestPlayer"]
	for item in village.get_children():
		if not item.name in required:
			item.free()
	player = village.get_node("FirstPersonTestPlayer")
	player.start_active_on_play = false
	field = village.get_node("RealisticVillageGrassField")
	road = village.get_node("RoadsAndCourtyards/VillageConcreteRoad")
	root.add_child(village)
	await physics_frame
	check_grass()
	check_road()
	await travel("Through the damaged lane", Vector2(6.0, 25.68), Vector2(-6.4, 25.68), false)
	await travel("Sprint past the works", Vector2(-16.0, 23.9), Vector2(12.0, 23.9), true)
	await travel("Across both shoulders", Vector2(-3.45, 31.0), Vector2(-3.45, 17.4), false)
	await travel("Northern approach", Vector2(6.5, -106.0), Vector2(21.0, -106.0), true)
	await travel("Test warning rail", Vector2(-3.6, 27.15), Vector2(-10.0, 27.15), false, true)
	print("Landscape checks completed with ", failures, " failure(s).")
	quit(mini(1, failures))


# Ensure near, middle and distant patches survive tier changes. A real player
# leaves a short wake, while a teleport or free flight clears it at once.
func check_grass():
	for low in [true, false]:
		field.set_low_end_grass_mode(low)
		check(field.ring_containers.size() == 3, "A grass band disappeared.")
		for band in field.ring_containers:
			check(band.get_child_count() == 25, "Incomplete grass grid.")
		player.set_controller_active(true, false)
		player.position = Vector3(39.0, 0.0, 49.0)
		field.update_player_bend(FRAME)
		player.position.x += 0.24
		field.update_player_bend(FRAME)
		var material : ShaderMaterial = field.ring_materials[0]
		check(material.get_shader_parameter("player_feet") == player.position, "Incorrect grass interaction origin.")
		check(material.get_shader_parameter("player_trail").x < player.position.x, "No grass wake.")
		player.position.x += 15.0
		field.update_player_bend(FRAME)
		check(material.get_shader_parameter("player_trail") == player.position, "Trail spans a teleport.")
		player.set_controller_active(false, false)
		field.update_player_bend(FRAME)
		check(material.get_shader_parameter("player_feet").y < -100.0, "Grass still reacts to free flight.")


# Probe the saved collision rather than recalculating the intended profile.
func ground_at(point : Vector2) -> float:
	var origin : Vector3 = Vector3(point.x, 3.0, point.y)
	var query : PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(origin, origin + Vector3.DOWN * 6.0)
	query.exclude = [player.get_rid()]
	var hit : Dictionary = village.get_world_3d().direct_space_state.intersect_ray(query)
	if hit.is_empty():
		check(false, "No ground at " + str(point))
		return 0.0
	return hit.position.y


# Check both the uploaded placement source and the physical road relief.
func check_road():
	var blocks : int = 0
	var sites : int = 0
	for child in road.get_children():
		if child is MultiMeshInstance3D:
			check(child.placements.size() > 0, "Missing paving instances.")
			blocks += child.placements.size() / child.FLOATS_PER_BLOCK
		if child.name.begins_with("Roadworks_"):
			sites += 1
			check(child.get_node("Barrier").shape is BoxShape3D, "Missing sawhorse collision.")
			check(child.get_node("Stack").shape is BoxShape3D, "Missing pallet collision.")
	check(blocks > 30000, "The road did not retain its concrete paving.")
	check(sites == 3, "Missing roadworks.")
	var crown : float = ground_at(Vector2(-0.12, 24.0))
	var verge : float = ground_at(Vector2(-0.12, 30.2))
	var rim : float = ground_at(Vector2(-5.76, 25.65))
	var pit : float = ground_at(Vector2(-3.42, 25.68))
	print("Crown above verge ", snappedf(crown - verge, 0.001), " m, pothole below rim ", snappedf(rim - pit, 0.001), " m.")
	check(crown - verge > 0.10, "The road has lost its crown.")
	check(rim - pit > 0.06, "The pothole has no physical depth.")


# Drive the real controller's move_and_slide and stair assist on fixed ticks.
# Any loss of footing, invisible wall or large one-frame step fails the route.
func travel(label : String, start : Vector2, finish : Vector2, sprint : bool, blocked : bool = false):
	var direction : Vector2 = start.direction_to(finish)
	player.position = Vector3(start.x, ground_at(start) + 0.10, start.y)
	player.rotation = Vector3.ZERO
	player.velocity = Vector3.ZERO
	for frame in range(24):
		await physics_frame
		player.process_ground_and_wading_physics(FRAME, Vector2.ZERO, false)
	var airborne : int = 0
	var distance : float = 0.0
	var target : float = start.distance_to(finish)
	var largest_step : float = 0.0
	var hit_wall : bool = false
	for frame in range(ceili(target * 21.0) + 60):
		await physics_frame
		var previous : Vector3 = player.position
		player.process_ground_and_wading_physics(FRAME, direction, sprint)
		if not player.is_on_floor():
			airborne += 1
		largest_step = maxf(largest_step, absf(previous.y - player.position.y))
		distance = (Vector2(player.position.x, player.position.z) - start).dot(direction)
		if player.is_on_wall():
			hit_wall = true
			break
		if distance >= target:
			break
	print(label, " travelled ", snappedf(distance, 0.01), " m, max rise/drop ", snappedf(largest_step, 0.001), " m, airborne ticks ", airborne)
	check(airborne == 0, label + " lost contact with the floor.")
	check(largest_step < 0.065, label + " caused an abrupt step.")
	if blocked:
		check(hit_wall and distance < target - 1.0, label + " passed through the barrier.")
	else:
		check(not hit_wall and distance >= target, label + " could not reach the destination.")
