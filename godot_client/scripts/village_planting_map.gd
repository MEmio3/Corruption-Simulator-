# File: godot_client/scripts/village_planting_map.gd
# Offline planting plan for the village. Trace roads and paving from the blueprint
# and measure finished foundations and steps in their own rotated coordinates.
extends RefCounted

const SAMPLES_PER_METER : int = 4
const EDGE_WIDTH : float = 1.2
var origin : Vector2
var sample_count : Vector2i
var growth : PackedFloat32Array = PackedFloat32Array()
var wheel_marks : PackedFloat32Array = PackedFloat32Array()


# Begin with continuous meadow. Overlapping exclusions can only reduce coverage,
# so planting near a building never fills in a road, step or courtyard.
func build(terrain : VillageTerrainAndRoads) -> Error:
	var blueprint : Variant = JSON.parse_string(FileAccess.get_file_as_string("res://data/map_blueprint_coordinates.json"))
	if typeof(blueprint) != TYPE_DICTIONARY:
		return ERR_INVALID_DATA
	origin = Vector2(terrain.world_x_min, terrain.world_z_min)
	var map_size : Vector2 = Vector2(terrain.world_x_max, terrain.world_z_max) - origin
	sample_count = Vector2i(map_size * SAMPLES_PER_METER) + Vector2i.ONE
	growth.resize(sample_count.x * sample_count.y)
	growth.fill(1.0)
	wheel_marks.resize(growth.size())
	wheel_marks.fill(0.0)

	# Use the same number of Catmull-Rom samples as the raised road meshes.
	for road in blueprint["roads"]:
		var path : Array = terrain.sample_catmull_rom_spline(road["points"], 20, false)
		var radius : float = float(road["width_m"]) * 0.5
		var collector : bool = road["road_type"] == "collector"
		if road["road_type"] == "main_arterial":
			# The bevel continues beyond the nominal width before it meets the earth.
			radius += 0.48
		elif road["road_type"] == "stealth":
			radius *= 0.62
		for index in range(1, path.size()):
			trace_path(path[index - 1], path[index], radius, collector)

	for plaza in blueprint["courtyard_plazas"]:
		trace_courtyard(terrain, plaza["poly"])
	return trace_buildings()


# Restrict work to the small part of the map around the current object.
func sample_bounds(minimum : Vector2, maximum : Vector2) -> Rect2i:
	var margin : Vector2 = Vector2.ONE * EDGE_WIDTH
	var first : Vector2i = Vector2i(((minimum - margin - origin) * SAMPLES_PER_METER).floor())
	var last : Vector2i = Vector2i(((maximum + margin - origin) * SAMPLES_PER_METER).ceil()) + Vector2i.ONE
	return Rect2i(first, last - first).intersection(Rect2i(Vector2i.ZERO, sample_count))


# Keep the centre of each route open. Soft parallel wear bands follow the bends
# of the dirt roads and help distinguish the driven track from its shoulders.
func trace_path(start : Vector2, end : Vector2, radius : float, collector : bool = false):
	var bounds : Rect2i = sample_bounds(start.min(end) - Vector2.ONE * radius, start.max(end) + Vector2.ONE * radius)
	for row in range(bounds.position.y, bounds.end.y):
		for column in range(bounds.position.x, bounds.end.x):
			var point : Vector2 = origin + Vector2(column, row) / SAMPLES_PER_METER
			var nearest : Vector2 = Geometry2D.get_closest_point_to_segment(point, start, end)
			var distance : float = point.distance_to(nearest)
			var index : int = row * sample_count.x + column
			var verge : float = smoothstep(-0.06, 0.99, distance - radius)
			growth[index] = minf(growth[index], verge)
			if collector:
				var mark : float = 1.0 - smoothstep(0.06, 0.43, absf(distance - 0.78))
				var inside_segment : bool = nearest != start and nearest != end
				if inside_segment:
					wheel_marks[index] = maxf(wheel_marks[index], mark)


# Trace all four sides of the actual yard rather than its axis-aligned bounds.
func trace_courtyard(terrain : VillageTerrainAndRoads, corners : Array):
	var points : Array = []
	var first : Vector2 = Vector2(corners[0][0], corners[0][1])
	var minimum : Vector2 = first
	var maximum : Vector2 = first
	for corner in corners:
		var point : Vector2 = Vector2(corner[0], corner[1])
		points.append(point)
		minimum = minimum.min(point)
		maximum = maximum.max(point)

	var bounds : Rect2i = sample_bounds(minimum, maximum)
	for row in range(bounds.position.y, bounds.end.y):
		for column in range(bounds.position.x, bounds.end.x):
			var point : Vector2 = origin + Vector2(column, row) / SAMPLES_PER_METER
			var outside : float = -terrain.signed_distance_inside_quad(point, points)
			var index : int = row * sample_count.x + column
			growth[index] = minf(growth[index], smoothstep(0.01, 0.68, outside))


# Use the same ground-level boxes that support the player. Ignore upper floors,
# elevated signs, awnings and the large, empty space reserved for future works.
func trace_buildings() -> Error:
	var village : Node3D = load("res://scripts/village_buildings_loader.gd").new()
	village.rebuild_all_buildings()
	var foundation_count : int = 0
	for folder in village.get_children():
		for building in folder.get_children():
			var shapes : Array = building.find_children("*", "CollisionShape3D", true, false)
			for collider in shapes:
				if collider.disabled or not collider.shape is BoxShape3D:
					continue
				var size : Vector3 = collider.shape.size
				var box : AABB = AABB(-size * 0.5, size)
				var parent : Node = collider
				while parent != building:
					if parent is Node3D:
						box = parent.transform * box
					parent = parent.get_parent()
				if box.position.y > 0.28 or box.end.y < -0.12:
					continue
				var center : Vector3 = box.get_center()
				var half_size : Vector2 = Vector2(box.size.x, box.size.z) * 0.5
				var entry : bool = "Step" in collider.name or "Ramp" in collider.name or "Stair" in collider.name
				trace_foundation(building, Vector2(center.x, center.z), half_size, entry)
				foundation_count += 1
			trace_entrance(building)

	village.free()
	print("Traced ", foundation_count, " ground-level building shapes.")
	if foundation_count == 0:
		return ERR_INVALID_DATA
	return OK


# Bring short blades right up to the wall. A narrow clear margin protects steps
# and ramps. The distance to a rounded corner changes smoothly around the turn.
func trace_foundation(building : Node3D, offset : Vector2, half_size : Vector2, entry : bool):
	var angle : float = -building.rotation.y
	var center : Vector2 = Vector2(building.position.x, building.position.z) + offset.rotated(angle)
	var right : Vector2 = Vector2.from_angle(angle)
	var forward : Vector2 = Vector2(-right.y, right.x)
	var extent : Vector2 = right.abs() * half_size.x + forward.abs() * half_size.y
	var bounds : Rect2i = sample_bounds(center - extent, center + extent)
	var clearance : float = -0.08
	if entry:
		clearance = 0.19
	for row in range(bounds.position.y, bounds.end.y):
		for column in range(bounds.position.x, bounds.end.x):
			var relative : Vector2 = origin + Vector2(column, row) / SAMPLES_PER_METER - center
			var local : Vector2 = Vector2(relative.dot(right), relative.dot(forward))
			var edge : Vector2 = local.abs() - half_size
			var distance : float = edge.max(Vector2.ZERO).length() + minf(0.0, maxf(edge.x, edge.y))
			var index : int = row * sample_count.x + column
			growth[index] = minf(growth[index], smoothstep(clearance, clearance + 0.52, distance))


# A few open stalls have no slab. Keep their working areas clear and join
# isolated front steps to the existing track with a worn footpath.
func trace_entrance(building : Node3D):
	var name : String = building.name
	var start : Vector2 = Vector2(building.position.x, building.position.z)
	var forward : Vector2 = Vector2.DOWN.rotated(-building.rotation.y)
	if name.begins_with("VillageHomestead_"):
		trace_path(start + forward * 3.0, start + forward * 7.3, 0.75)
	elif name.begins_with("ReporterPressBooth_"):
		trace_path(start + forward * 1.9, Vector2(3.5, 21.0), 0.91)
	elif name.begins_with("PoliceCheckpost_"):
		trace_path(start + forward * 1.7, Vector2(20.0, 22.0), 1.1)
	elif name.begins_with("ThanaLockupJail_"):
		trace_path(start + forward * 2.1, Vector2(13.8, 22.0), 1.15)
	elif name.begins_with("BambooHarvestShed_"):
		trace_path(start + forward * 2.8, start + forward * 5.6, 1.0)
	elif name.begins_with("FishAndVegShop_"):
		trace_foundation(building, Vector2.ZERO, Vector2(6.75, 3.6), false)
