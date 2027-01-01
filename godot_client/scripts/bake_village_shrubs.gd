# File: godot_client/scripts/bake_village_shrubs.gd
# Purpose: Find sheltered pockets beside the tin, foundations and trees.
# Run after the road and grass bakes with Godot --headless --script res://scripts/bake_village_shrubs.gd.
extends SceneTree

const FIELD_PATH : String = "res://textures/map_generated/meadow_field.res"
const SHADE_PATH : String = "res://textures/map_generated/plant_shade.res"
const OUTPUT_PATH : String = "res://data/village_shrubs.json"
const BUILDING_LAYOUT : String = "res://data/map_blueprint_coordinates.json"
const GROVE_LAYOUT : String = "res://data/village_groves.json"
const ROAD_SCENE : String = "res://scenes/village_concrete_road.scn"

var ground : VillageTerrainAndRoads = VillageTerrainAndRoads.new()
var meadow : Image
var shade : Image
var random : RandomNumberGenerator = RandomNumberGenerator.new()
var trunks : PackedVector2Array = PackedVector2Array()
var planted : PackedVector2Array = PackedVector2Array()
var shrubs : PackedStringArray = PackedStringArray()
var crown_offset : Vector2


# Use the finished map so the game never has to scan a texture, build
# placements or check neighbours while the player is walking.
func _initialize():
	var village : Variant = JSON.parse_string(FileAccess.get_file_as_string(BUILDING_LAYOUT))
	var groves : Variant = JSON.parse_string(FileAccess.get_file_as_string(GROVE_LAYOUT))
	if not ground.load_terrain_height_data() or not village is Dictionary or not groves is Dictionary:
		quit(1)
		return
	meadow = load(FIELD_PATH).get_image()
	if meadow == null or meadow.is_empty():
		push_error("Missing meadow. Run bake_village_grass.gd first.")
		quit(1)
		return
	var mesh : ArrayMesh = load("res://meshes/trees/hedgerow.res")
	var center : Vector3 = mesh.get_aabb().get_center()
	crown_offset = Vector2(center.x, center.z)
	# Two samples per metre are enough for diffuse contact shadows.
	var extent : Vector2i = Vector2i(ground.world_x_max - ground.world_x_min, ground.world_z_max - ground.world_z_min)
	shade = Image.create_empty(extent.x * 2 + 1, extent.y * 2 + 1, false, Image.FORMAT_R8)
	for tree in groves.sites:
		var point : Vector2 = Vector2(tree.x, tree.z)
		trunks.append(point)
		var radius : float = 1.10
		if tree.model == "bamboo":
			radius = 1.83
		elif tree.model.begins_with("broadleaf"):
			radius = 1.55
		shade_roots(point, radius * tree.scale)

	var road : Node3D = load(ROAD_SCENE).instantiate()
	var planted_fences : int = 0
	for body in road.get_children():
		if body.name.begins_with("TinFence_"):
			var before : int = shrubs.size()
			plant_fence(body)
			if shrubs.size() > before:
				planted_fences += 1
	road.free()
	print(shrubs.size(), " shrubs beside ", planted_fences, " stretches of tin.")
	var fences : int = shrubs.size()
	var properties : int = 0
	for building in village.buildings:
		# The bridge and open market stalls have no surrounding garden.
		if building.id == "B05" or building.id.begins_with("B15T"):
			continue
		var before : int = shrubs.size()
		plant_building(building)
		if shrubs.size() > before:
			properties += 1
		if building.id == "B01":
			print(shrubs.size() - before, " around the Chairman's Office.")
	print(shrubs.size() - fences, " shrubs at ", properties, " buildings.")
	plant_groves(groves.sites)
	if planted_fences == 0 or properties == 0:
		quit(1)
		return
	var shade_texture : ImageTexture = ImageTexture.create_from_image(shade)
	if ResourceSaver.save(shade_texture, SHADE_PATH, ResourceSaver.FLAG_COMPRESS) != OK:
		push_error("Cannot save plant contact shading.")
		quit(1)
		return
	var file : FileAccess = FileAccess.open(OUTPUT_PATH, FileAccess.WRITE)
	if file == null:
		quit(1)
		return
	file.store_string("{\n\t\"shrubs\": [\n\t\t" + ",\n\t\t".join(shrubs) + "\n\t]\n}\n")
	file.close()
	print("Saved ", shrubs.size(), " shrubs.")
	quit()


# Leave the road-facing panels visible. A taller bush can peek over one
# end while the shorter plants sit beside the posts or behind the rails.
func plant_fence(body : StaticBody3D):
	random.seed = String(body.name).hash()
	var extent : float = body.get_node("Fence").shape.size.x * 0.5
	var side : float = 1.0
	if random.randf() < 0.5:
		side = -1.0
	var offset : float = side * (extent - 0.25)
	var height : float = random.randf_range(0.91, 1.31)
	fence_shrub(body, offset, 0.88, height)
	fence_shrub(body, offset + side * 0.72, 0.51, height * 0.72)
	fence_shrub(body, offset - side * 0.86, 1.14, height * 0.88)
	if random.randf() < 0.72:
		fence_shrub(body, -offset, 0.74, random.randf_range(0.68, 1.02))
	if random.randf() < 0.56:
		fence_shrub(body, -offset - side * 0.52, -0.35, random.randf_range(0.56, 0.83))
	if random.randf() < 0.42:
		fence_shrub(body, random.randf_range(-0.46, 0.43), 1.80, height * 0.98)


# The local positive Z axis of a fence always points into the field.
func fence_shrub(body : StaticBody3D, along : float, across : float, height : float):
	var point : Vector3 = body.transform * Vector3(along, 0.0, across)
	add_shrub(Vector2(point.x, point.z), height)


# Plant informal clusters against the back and side walls. Keep the
# central front of every property free for its door and approach.
func plant_building(building : Dictionary):
	random.seed = String(building.id).hash() + 541
	var center : Vector2 = Vector2(building.x, building.z)
	var angle : float = deg_to_rad(building.rot)
	var half_size : Vector2 = Vector2(building.w, building.d) * 0.5
	var office : bool = building.id == "B01"
	for side in [-1.0, 1.0]:
		var corner : Vector2 = Vector2(side * half_size.x, -half_size.y)
		var total : int = random.randi_range(3, 6)
		if office:
			# Let a pair of larger bushes wrap the exposed rear corners.
			var anchor : Vector2 = corner + Vector2(side * 0.68, -0.71)
			add_shrub(center + anchor.rotated(angle), 1.12)
			add_shrub(center + (anchor + Vector2(side * 0.90, -0.35)).rotated(angle), 0.72)
			total = 10
		for step in range(total):
			var inset : float = step * 0.61 + random.randf_range(-0.43, 0.42)
			var outside : float = random.randf_range(0.72, 1.58)
			var offset : Vector2 = Vector2(-side * inset, -outside)
			if step % 2 == 1:
				offset = Vector2(side * outside, inset)
			var position : Vector2 = center + (corner + offset).rotated(angle)
			add_shrub(position, random.randf_range(0.59, 1.18))
		var front : Vector2 = Vector2(side * half_size.x, half_size.y)
		for step in range(3):
			var offset : Vector2 = Vector2(side * random.randf_range(0.74, 1.45), -step * random.randf_range(0.85, 1.23))
			add_shrub(center + (front + offset).rotated(angle), random.randf_range(0.61, 0.88))
	if office:
		for distance in [-6.7, -5.8, -4.7, -1.3, 0.0, 1.17, 4.1, 5.3, 6.18]:
			var offset : Vector2 = Vector2(distance, -half_size.y - random.randf_range(0.86, 1.42))
			add_shrub(center + offset.rotated(angle), random.randf_range(0.64, 0.97))


# Occasional groups beneath broad crowns connect the roadside to the
# village without filling the open fields or swallowing the paths.
func plant_groves(sites : Array):
	random.seed = 7142
	for site in sites:
		if not site.model.begins_with("broadleaf") or random.randf() > 0.55:
			continue
		var point : Vector2 = Vector2(site.x, site.z)
		var direction : Vector2 = Vector2.from_angle(random.randf_range(0.0, TAU))
		var center : Vector2 = point + direction * random.randf_range(1.04, 1.78)
		add_shrub(center, random.randf_range(0.83, 1.19))
		add_shrub(center + direction.orthogonal() * 0.94, random.randf_range(0.64, 0.92))


# Use the field mask traced from paths, steps, courtyards and real foundations.
func grass_at(point : Vector2) -> float:
	var origin : Vector2 = Vector2(ground.world_x_min, ground.world_z_min)
	var extent : Vector2 = Vector2(ground.world_x_max, ground.world_z_max) - origin
	var coordinate : Vector2 = (point - origin) / extent
	var pixel : Vector2i = Vector2i((coordinate * Vector2(meadow.get_size() - Vector2i.ONE)).round())
	if not Rect2i(Vector2i.ZERO, meadow.get_size()).has_point(pixel):
		return 0.0
	return meadow.get_pixelv(pixel).g


# The original shrub leans to one side. Check both its crown and the
# actual root after yaw, keeping all the information needed for instancing.
func add_shrub(center : Vector2, height : float):
	var angle : float = random.randf_range(0.0, TAU)
	var width : float = clampf(height * random.randf_range(0.84, 1.24), 0.65, 1.21)
	var base : Vector2 = center - crown_offset.rotated(-angle) * width
	if grass_at(center) < 0.61 or grass_at(base) < 0.35:
		return
	if ground.sample_terrain_height(base.x, base.y) < -0.22:
		return
	for sample in range(8):
		var edge : Vector2 = center + Vector2.from_angle(sample * TAU / 8.0) * width * 0.56
		if grass_at(edge) < 0.11:
			return
	for trunk in trunks:
		if base.distance_squared_to(trunk) < 0.48:
			return
	for neighbor in planted:
		if center.distance_squared_to(neighbor) < 0.65:
			return
	planted.append(center)
	shade_roots(center, 1.28 * width)
	shrubs.append(JSON.stringify({
		"x": snappedf(base.x, 0.01), "z": snappedf(base.y, 0.01),
		"yaw_deg": snappedf(rad_to_deg(angle), 0.1),
		"width": snappedf(width, 0.01), "height": snappedf(height, 0.01)
	}))


# Fade the contact shadow into the surrounding turf. Overlapping bushes
# share one shadow so a dense cluster never leaves a black patch.
func shade_roots(point : Vector2, radius : float):
	var origin : Vector2 = Vector2(ground.world_x_min, ground.world_z_min)
	var center : Vector2 = (point - origin) * 2.0
	var reach : int = ceili(radius * 2.0)
	var bounds : Rect2i = Rect2i(Vector2i(center.round()), Vector2i.ONE).grow(reach)
	bounds = bounds.intersection(Rect2i(Vector2i.ZERO, shade.get_size()))
	for row in range(bounds.position.y, bounds.end.y):
		for column in range(bounds.position.x, bounds.end.x):
			var distance : float = center.distance_to(Vector2(column, row)) * 0.5
			var weight : float = 1.0 - smoothstep(0.0, radius, distance)
			if weight > shade.get_pixel(column, row).r:
				shade.set_pixel(column, row, Color(weight, 0.0, 0.0))
