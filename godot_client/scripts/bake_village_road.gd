# File: godot_client/scripts/bake_village_road.gd
# Rebuild R01 independently of the village scene and its hand-placed nodes.
# From godot_client run Godot --headless --script res://scripts/bake_village_road.gd.
extends SceneTree

const RoadProfile = preload("res://scripts/village_road_profile.gd")
const PaverBatches = preload("res://scripts/village_paver_batches.gd")
const Roadworks = preload("res://scripts/village_roadworks.gd")
const RoadsideFences = preload("res://scripts/village_roadside_fences.gd")
const SCENE_PATH : String = "res://scenes/village_concrete_road.scn"
const SHOULDER_STEPS : int = 5
const COURSES_PER_BATCH : int = 52
const BED_DEPTH : float = 0.032
var terrain : VillageTerrainAndRoads = VillageTerrainAndRoads.new()
var road : Node3D = Node3D.new()
var paving : PaverBatches = PaverBatches.new()
var random : RandomNumberGenerator = RandomNumberGenerator.new()
var points : PackedVector3Array = PackedVector3Array()
var normals : PackedVector3Array = PackedVector3Array()
var colors : PackedColorArray = PackedColorArray()
var indices : PackedInt32Array = PackedInt32Array()
var walking_faces : PackedVector3Array = PackedVector3Array()


# Find the main arterial by type. Refuse to overwrite the working road if
# the footprint or the two dry approaches to the bridge cannot be found.
func _initialize():
	road.name = "VillageConcreteRoad"
	random.seed = 24107
	var blueprint : Variant = JSON.parse_string(FileAccess.get_file_as_string("res://data/map_blueprint_coordinates.json"))
	var result : Error = ERR_INVALID_DATA
	if terrain.load_terrain_height_data() and typeof(blueprint) == TYPE_DICTIONARY:
		for route in blueprint["roads"]:
			if route["road_type"] == "main_arterial":
				result = build_road(route)
				break
	road.free()
	if result != OK:
		push_error("Road bake failed. " + error_string(result))
		quit(1)
		return
	print("Saved ", paving.paved_count, " blocks and fragments, ", walking_faces.size() / 3, " walking triangles.")
	quit()


# Reserve the river for the existing bridge. Each bank measures its own
# distance from zero so changing one approach does not move the other.
func build_road(route : Dictionary) -> Error:
	var width : float = float(route["width_m"])
	var path : Array = terrain.sample_catmull_rom_spline(route["points"], 20, false)
	var banks : Array = []
	var current : Array = []
	for point in path:
		if terrain.sample_terrain_height(point.x, point.y) < terrain.river_water_level_y + 0.28:
			if current.size() >= 2:
				banks.append(current)
			current = []
		else:
			current.append(point)
	if current.size() >= 2:
		banks.append(current)
	if banks.size() != 2 or width < 5.0:
		return ERR_INVALID_DATA
	for bank in range(banks.size()):
		var profile : RoadProfile = RoadProfile.new(terrain, banks[bank], width, bank == 0)
		build_bank(profile)
		var equipment : Roadworks = Roadworks.new()
		for site in profile.works:
			equipment.add_site(road, profile, paving, site)
		var fences : RoadsideFences = RoadsideFences.new()
		var fence_status : Error = fences.build_bank(road, profile, bank == 0)
		if fence_status != OK:
			return fence_status
	add_roadbed()
	var packed : PackedScene = PackedScene.new()
	var result : Error = packed.pack(road)
	if result != OK:
		return result
	return ResourceSaver.save(packed, SCENE_PATH, ResourceSaver.FLAG_COMPRESS)


# Sample at half-block intervals so alternating courses can start with a
# half block at the shoulder. Use the same survey for geometry and physics.
func build_bank(profile : RoadProfile):
	var columns : int = roundi(profile.half_width * 2.0 / PaverBatches.BLOCK_LENGTH)
	var spacing : float = profile.half_width / float(columns)
	var row_width : int = (columns + SHOULDER_STEPS) * 2 + 1
	var courses : int = roundi(profile.length / PaverBatches.BLOCK_WIDTH)
	var first : int = points.size()
	var previous : PackedVector3Array = PackedVector3Array()
	var collision_row : PackedVector3Array = PackedVector3Array()
	for row in range(courses + 1):
		var along : float = profile.length * float(row) / float(courses)
		var section : Transform2D = profile.cross_section(along)
		var current : PackedVector3Array = PackedVector3Array()
		var start : int = points.size()
		for column in range(row_width):
			var across : float = (column - columns - SHOULDER_STEPS) * spacing
			var position : Vector2 = section.origin + section.y * across
			var surface : Vector4 = profile.sample_surface(section, along, across)
			var edge : float = absf(across) - profile.half_width
			var shoulder : float = smoothstep(-0.12, 0.28, edge)
			var top : Vector3 = Vector3(position.x, surface.x, position.y)
			current.append(top)
			var recess : float = BED_DEPTH * (1.0 - smoothstep(0.12, 0.73, surface.y))
			points.append(top - Vector3.UP * recess * (1.0 - shoulder))
			colors.append(Color(surface.y, shoulder, surface.z, surface.w))
			if row > 0 and column > 0:
				var index : int = start + column
				var last : int = index - row_width
				indices.append_array(PackedInt32Array([last - 1, index - 1, last, last, index - 1, index]))
		if row > 0:
			lay_course(previous, current, start, row)
			if row % COURSES_PER_BATCH == 0 or row == courses:
				paving.finish_section(road)
		if row % 2 == 0 or row == courses:
			if row > 0:
				add_walking_strip(collision_row, current)
			collision_row = current
		previous = current
	add_bed_normals(first, row_width)


# Use four surveyed corners for the tilt and length of each block. This
# follows the crown and shortens the inside row when the road turns.
func lay_course(previous : PackedVector3Array, current : PackedVector3Array, start : int, row : int):
	var left : int = SHOULDER_STEPS
	var end : int = current.size() - SHOULDER_STEPS - 1
	while left < end:
		var right : int = mini(left + 2, end)
		if row % 2 == 0 and left == SHOULDER_STEPS:
			right = left + 1
		var a : Vector3 = previous[left]
		var b : Vector3 = previous[right]
		var c : Vector3 = current[left]
		var d : Vector3 = current[right]
		var center : Vector3 = (a + b + c + d) * 0.25
		var across : Vector3 = (b - a + d - c) * 0.5
		var back : Vector3 = (a - c + b - d) * 0.5
		var up : Vector3 = back.cross(across).normalized()
		var wear : Color = (colors[start + left] + colors[start + right]) * 0.5
		var damage : float = wear.r
		var verge : float = 1.0 - smoothstep(0.0, 8.0, minf(left - SHOULDER_STEPS, end - right))
		var dust : float = 0.07 + 0.53 * verge + 0.46 * damage + random.randf_range(-0.08, 0.15)
		var chip : float = minf(1.0, pow(random.randf(), 5.0) * 0.79 + damage * 1.38)
		var finish : Color = Color(random.randf(), dust, chip, wear.a)
		var remove : bool = damage > random.randf_range(0.32, 0.59)
		if random.randf() < 0.005 + 0.034 * verge:
			remove = true
		if remove:
			add_fragments(center, damage, wear.b)
		else:
			var loose : float = 0.014 + damage * 0.18 + verge * 0.021
			var width : float = across.length() - random.randf_range(0.005, 0.010)
			var depth : float = back.length() - random.randf_range(0.005, 0.009)
			var x_axis : Vector3 = across.normalized() * width / PaverBatches.BLOCK_LENGTH
			var z_axis : Vector3 = back.normalized() * depth / PaverBatches.BLOCK_WIDTH
			var basis : Basis = Basis(x_axis, up, z_axis)
			basis = basis.rotated(up, random.randf_range(-loose, loose))
			basis = basis.rotated(back.normalized(), random.randf_range(-loose, loose))
			center.y += random.randf_range(-0.007, 0.007) + damage * 0.019
			paving.add_block(Transform3D(basis, center), finish)
		left = right


# A few broken pieces sit in the exposed bed. These are visual detail,
# kept lower than the sole of a shoe, with no individual physics objects.
func add_fragments(center : Vector3, damage : float, repair : float):
	var count : int = random.randi_range(0, 3)
	if repair > 0.5:
		count = random.randi_range(0, 1)
	for index in range(count):
		var size : float = random.randf_range(0.07, 0.27)
		var scale : Vector3 = Vector3(size, size * 1.52, size * random.randf_range(0.91, 1.88))
		var basis : Basis = Basis.from_scale(scale)
		basis = basis.rotated(Vector3.RIGHT, random.randf_range(-0.45, 0.35))
		basis = basis.rotated(Vector3.UP, random.randf_range(0.0, TAU))
		var position : Vector3 = center
		position.x += random.randf_range(-0.079, 0.079)
		position.z += random.randf_range(-0.079, 0.079)
		position.y += 0.08 * size - BED_DEPTH * (1.0 - smoothstep(0.12, 0.73, damage))
		paving.add_block(Transform3D(basis, position), Color(random.randf(), random.randf(), 2.0, 0.85))


# One continuous collider spans the joints. It still dips into the damaged
# areas and rolls down to the field without a vertical step at the verge.
func add_walking_strip(previous : PackedVector3Array, current : PackedVector3Array):
	for i in range(2, current.size(), 2):
		walking_faces.append_array(PackedVector3Array([
			previous[i - 2], current[i - 2], previous[i],
			previous[i], current[i - 2], current[i]
		]))


# Average slopes on both sides of a vertex. Never sample across the river.
func add_bed_normals(first : int, row_width : int):
	for index in range(first, points.size()):
		var column : int = (index - first) % row_width
		var left : int = index - mini(column, 1)
		var right : int = index + mini(row_width - 1 - column, 1)
		var behind : int = index
		var ahead : int = index
		if index - row_width >= first:
			behind -= row_width
		if index + row_width < points.size():
			ahead += row_width
		normals.append((points[right] - points[left]).cross(points[ahead] - points[behind]).normalized())


# Save the gravel, collision and all instanced details as one road scene.
func add_roadbed():
	var arrays : Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_INDEX] = indices
	var mesh : ArrayMesh = ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var bed : MeshInstance3D = MeshInstance3D.new()
	bed.name = "GravelBedAndShoulders"
	bed.mesh = mesh
	bed.material_override = load("res://materials/village_roadbed.tres")
	bed.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	road.add_child(bed)
	bed.owner = road
	var body : StaticBody3D = StaticBody3D.new()
	body.name = "WalkingSurface"
	road.add_child(body)
	body.owner = road
	var shape : ConcavePolygonShape3D = ConcavePolygonShape3D.new()
	shape.set_faces(walking_faces)
	var collision : CollisionShape3D = CollisionShape3D.new()
	collision.name = "RoadProfile"
	collision.shape = shape
	body.add_child(collision)
	collision.owner = road
