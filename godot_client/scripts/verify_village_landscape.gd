# File: godot_client/scripts/verify_village_landscape.gd
# Exercise the village ground, road, fencing, grass and trees without a GPU.
# Run Godot --headless --fixed-fps 60 --script res://scripts/verify_village_landscape.gd.
extends SceneTree

const FRAME : float = 1.0 / 60.0
var village : Node3D
var player : CharacterBody3D
var field : Node3D
var road : Node3D
var failures : int = 0
var terrain : VillageTerrainAndRoads = VillageTerrainAndRoads.new()
var layout : Dictionary
var meadow : Image
var shrubs : PackedVector2Array = PackedVector2Array()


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
	layout = JSON.parse_string(FileAccess.get_file_as_string("res://data/map_blueprint_coordinates.json"))
	meadow = load("res://textures/map_generated/meadow_field.res").get_image()
	check(terrain.load_terrain_height_data(), "Missing terrain data.")
	village = load("res://scenes/Village_Map_corruption.tscn").instantiate()
	var required : Array = [
		"VillageTerrainMesh", "RoadsAndCourtyards", "RealisticVillageGrassField",
		"VillageTreesAndFoliage", "VillageHorizonVista", "FirstPersonTestPlayer"
	]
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
	check_trees()
	check_fences()
	check_road()
	await travel("Through the damaged lane", Vector2(6.0, 25.68), Vector2(-6.4, 25.68), false)
	await travel("Sprint past the works", Vector2(-16.0, 23.9), Vector2(12.0, 23.9), true)
	await travel("Across both shoulders", Vector2(-3.45, 31.0), Vector2(-3.45, 17.4), false)
	await travel("Northern approach", Vector2(6.5, -106.0), Vector2(21.0, -106.0), true)
	await travel("Open gate between tin stretches", Vector2(16.2, 27.3), Vector2(16.2, 34.0), false)
	await travel("Brush past the meadow shrubs", Vector2(2.5, 35.07), Vector2(8.75, 35.07), false)
	await travel("Test the nearby broadleaf trunk", Vector2(2.5, 34.25), Vector2(8.75, 34.25), false, true)
	await travel("Test tin fence", Vector2(10.5, 27.0), Vector2(10.5, 33.0), false, true)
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


# Both banks and the horizon share the same small set of imported models.
# A second distance node would duplicate the tree and its shadow.
func check_trees():
	var forest : Node3D = village.get_node("VillageTreesAndFoliage")
	var horizon : Node3D = village.get_node("VillageHorizonVista")
	var expected : Array = [
		"coconut_palm_a_hero_lod0.res", "betel_palm_hero_lod0.res",
		"broadleaf_a.res", "broadleaf_b.res", "broadleaf_c.res", "broadleaf_d.res",
		"bamboo_a.res", "bamboo_b.res", "hedgerow.res"
	]
	var checked : Dictionary = {}
	var palms : int = 0
	var leafy_trees : int = 0
	var bushes : int = 0
	var count : int = 0
	for area in [forest, horizon]:
		var batches : Array = area.find_children("*", "MultiMeshInstance3D", true, false)
		check(not batches.is_empty(), "Missing tree batches in " + str(area.name))
		for batch in batches:
			var mesh : ArrayMesh = batch.multimesh.mesh
			var filename : String = mesh.resource_path.get_file()
			check(filename in expected, "Unexpected tree " + filename)
			check(batch.visibility_range_begin == 0.0, "Separate distance model for " + filename)
			if filename == "hedgerow.res":
				check(area == forest, "Shrubs placed outside the village.")
				bushes += batch.multimesh.instance_count
				if DisplayServer.get_name() != "headless":
					for index in range(batch.multimesh.instance_count):
						var local : Transform3D = batch.multimesh.get_instance_transform(index)
						var root_position : Vector3 = batch.to_global(local.origin)
						shrubs.append(Vector2(root_position.x, root_position.z))
			elif area == forest:
				count += batch.multimesh.instance_count
				if filename.begins_with("coconut"):
					palms += batch.multimesh.instance_count
				elif filename.begins_with("broadleaf"):
					leafy_trees += batch.multimesh.instance_count
			if checked.has(filename):
				continue
			checked[filename] = true
			var triangles : int = 0
			var reduced : bool = false
			for surface in mesh.get("_surfaces"):
				triangles += surface.index_count / 3
				if surface.has("lods") and not surface.lods.is_empty():
					reduced = true
			var budget : int = 45000
			if filename != "hedgerow.res":
				check_tree_materials(mesh, filename)
			if filename.begins_with("broadleaf"):
				budget = 16000
			elif filename == "hedgerow.res":
				budget = 3000
			check(reduced and triangles < budget, "Tree budget or distance levels missing for " + filename)
	var trunks : Node3D = forest.get_node("VillageTreeTrunkCollisions")
	check(count == trunks.get_child_count(), "Tree collision count differs from the number of stems.")
	check(palms == 129 and checked.size() == expected.size(), "Village canopy changed unexpectedly.")
	check(leafy_trees >= 150, "Too few leafy trees.")
	for collider in trunks.get_children():
		var base : Vector3 = collider.position - collider.basis.y * 1.5
		check(growth_at(Vector2(base.x, base.z)) > 0.16, "Tree trunk on a path or building pad at " + str(base))
	check_shrub_sites(bushes)
	print("Village stems ", count, " including ", palms, " coconuts, ", leafy_trees, " broadleaf trees and ", shrubs.size(), " separate shrubs.")


# Only leaf cards need cutouts. The palms have solid, modelled fronds.
# Distant broadleaf trees must keep both triangles of every remaining leaf.
func check_tree_materials(mesh : ArrayMesh, filename : String):
	var found : bool = false
	var broadleaf : bool = filename.begins_with("broadleaf")
	var uses_cards : bool = broadleaf or filename.begins_with("bamboo")
	for surface in range(mesh.get_surface_count()):
		var material : ShaderMaterial = mesh.surface_get_material(surface)
		if material == null or material.shader == null:
			check(false, "Missing tree material on " + filename)
			continue
		var foliage : bool = material.get_shader_parameter("is_foliage")
		if foliage:
			found = true
		if not foliage or not uses_cards:
			check(material.shader.resource_path == "res://shaders/village_tree_solid.gdshader", "Unexpected solid material on " + filename)
			continue
		check(material.shader.resource_path == "res://shaders/village_tree_leaves.gdshader", "Unexpected leaves on " + filename)
		check(material.get_shader_parameter("albedo_map") is Texture2D, "Missing leaf texture on " + filename)
		if not broadleaf:
			check(material.get_shader_parameter("leaf_mask") is Texture2D, "Missing bamboo leaf mask on " + filename)
			continue
		var data : Dictionary = mesh.get("_surfaces")[surface]
		var levels : Array = data.get("lods", [])
		check(levels.size() >= 4, "Missing leaf reductions on " + filename)
		for index in range(1, levels.size(), 2):
			# All four broadleaf meshes use 16-bit indices.
			check(levels[index].size() % 12 == 0, "Split leaf in " + filename)
	check(found, "Empty crown on " + filename)


# Use the same texel centres as the grass shader, including the outer row.
func growth_at(point : Vector2) -> float:
	var minimum : Vector2 = Vector2(terrain.world_x_min, terrain.world_z_min)
	var maximum : Vector2 = Vector2(terrain.world_x_max, terrain.world_z_max)
	var coordinate : Vector2 = (point - minimum) / (maximum - minimum)
	var pixel : Vector2i = Vector2i((coordinate * Vector2(meadow.get_size() - Vector2i.ONE)).round())
	if not Rect2i(Vector2i.ZERO, meadow.get_size()).has_point(pixel):
		return 0.0
	return meadow.get_pixelv(pixel).g


# Headless Godot does not store the individual MultiMesh transforms.
# With a graphics driver, also check every uploaded root against its site.
func check_shrub_sites(bushes : int):
	var sites : Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/village_shrubs.json"))
	check(sites.shrubs.size() == bushes and bushes > 500, "Incomplete shrub layer.")
	var expected : Dictionary = {}
	for site in sites.shrubs:
		var position : Vector2 = Vector2(site.x, site.z)
		expected[Vector2i((position * 100.0).round())] = true
		if DisplayServer.get_name() == "headless":
			shrubs.append(position)
	for point in shrubs:
		check(growth_at(point) > 0.18, "Shrub root in a path or wall at " + str(point))
		check(expected.erase(Vector2i((point * 100.0).round())), "Unexpected or repeated shrub at " + str(point))
	check(expected.is_empty(), "Shrubs missing from the map.")
	var office_count : int = 0
	var homes : int = 0
	for building in layout.buildings:
		var home : bool = building.id.begins_with("B25") or building.id.begins_with("B26")
		if not home and building.id != "B01":
			continue
		var center : Vector2 = Vector2(building.x, building.z)
		var angle : float = deg_to_rad(building.rot)
		var reach : Vector2 = Vector2(building.w, building.d) * 0.5 + Vector2.ONE * 2.3
		var nearby : int = 0
		for point in shrubs:
			var local : Vector2 = (point - center).rotated(-angle)
			if absf(local.x) <= reach.x and absf(local.y) <= reach.y:
				nearby += 1
		if home:
			check(nearby >= 4, "Too little planting beside " + building.id)
			homes += 1
		else:
			office_count = nearby
	check(office_count >= 15, "Too little planting beside Building 1.")
	print("Verified ", office_count, " shrubs around Building 1 and planting at ", homes, " homesteads.")


# Find the closest point on the actual road centreline. The ends as well
# as the centre of each straight panel must clear the shoulder on bends.
func check_fences():
	var line : Curve2D = Curve2D.new()
	var half_width : float = 0.0
	for route in layout.roads:
		if route.road_type == "main_arterial":
			half_width = route.width_m * 0.5
			for point in terrain.sample_catmull_rom_spline(route.points, 20, false):
				line.add_point(point)
	var total : float = 0.0
	var runs : int = 0
	for body in road.get_children():
		if not body.name.begins_with("TinFence_"):
			continue
		var shape : BoxShape3D = body.get_node("Fence").shape
		total += shape.size.x
		runs += 1
		check(body.get_child_count() == 2, "Unexpected fence collision or mesh.")
		var nearby : int = 0
		var to_panel : Transform3D = body.global_transform.affine_inverse()
		for root_position in shrubs:
			var local : Vector3 = to_panel * Vector3(root_position.x, 0.0, root_position.y)
			if absf(local.x) < shape.size.x * 0.5 + 1.0 and absf(local.z) < 2.2:
				nearby += 1
		check(nearby >= 2, "Missing plants beside " + str(body.name))
		for step in range(17):
			var local_x : float = (step / 16.0 - 0.5) * shape.size.x
			var world : Vector3 = body.to_global(Vector3(local_x, 0.0, 0.0))
			var point : Vector2 = Vector2(world.x, world.z)
			var edge : float = line.get_closest_point(point).distance_to(point) - half_width
			check(edge > 0.84 and edge < 2.42, "Fence outside the verge at " + str(point))
			check(growth_at(point) > 0.16, "Fence covers a path at " + str(point))
	check(runs >= 30 and total < 165.0, "Fence coverage should leave most of the verge open.")
	print(runs, " separate fences covering ", snappedf(total, 0.1), " m.")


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
