# File: godot_client/scripts/village_roadside_fences.gd
# Purpose: Bake short, weathered tin fences along the dry verges of R01.
# Each run is one static mesh and one narrow collider. The lanes between
# runs, house approaches and bridge ramps stay open.
extends RefCounted

const RoadProfile = preload("res://scripts/village_road_profile.gd")
# Each entry gives the centre along its bank, signed offset from the road
# centre in metres, then the number of overlapping sheets. See cross_section.
const NORTH : Array[Vector3] = [
	Vector3(4.3, 6.05, 4), Vector3(14.2, -6.18, 5),
	Vector3(23.2, -5.91, 3), Vector3(25.8, 6.05, 5),
	Vector3(33.0, 6.26, 3), Vector3(37.8, -6.20, 5),
	Vector3(45.5, 6.09, 4), Vector3(53.1, -5.98, 6),
	Vector3(60.4, 6.24, 4), Vector3(65.0, -6.18, 3)
]
const SOUTH : Array[Vector3] = [
	Vector3(10.9, 6.32, 4), Vector3(12.4, -6.19, 3),
	Vector3(23.8, -5.93, 4), Vector3(25.7, 6.02, 5),
	Vector3(35.4, -6.24, 4), Vector3(39.4, 6.12, 5),
	Vector3(50.9, 6.27, 3), Vector3(56.9, -6.03, 4),
	Vector3(60.0, 6.07, 6), Vector3(72.3, 6.19, 4),
	Vector3(76.3, -6.24, 3), Vector3(82.4, 5.95, 5),
	Vector3(87.0, -6.15, 6), Vector3(93.5, 6.21, 3),
	Vector3(102.5, 5.98, 5), Vector3(113.7, -6.29, 4),
	Vector3(116.9, 6.08, 5), Vector3(124.6, -6.01, 3),
	Vector3(131.2, 6.22, 4), Vector3(141.7, -6.00, 3),
	Vector3(143.2, 6.03, 5), Vector3(151.4, 6.35, 3),
	Vector3(153.8, -6.18, 6), Vector3(167.4, 6.06, 4),
	Vector3(171.1, -6.25, 3), Vector3(179.2, 5.98, 5),
	Vector3(184.7, -6.06, 5), Vector3(190.0, 6.27, 3)
]

const SHEET : float = 0.0
const BAMBOO : float = 0.33
const JUTE : float = 0.66
const FASTENER : float = 1.0
const LEVELS : Array[float] = [0.0, 0.43, 0.76, 0.90, 1.0]
const COLUMNS : int = 40

var random : RandomNumberGenerator = RandomNumberGenerator.new()
var surface : SurfaceTool
var slope : float
var run_height : float
var tilt : float


# The support rails are on the field side, with local +Z away from traffic.
# The road builder saves everything in local coordinates for tight culling.
func build_bank(road : Node3D, profile : RoadProfile, north : bool) -> Error:
	var sites : Array = SOUTH
	var label : String = "South"
	if north:
		sites = NORTH
		label = "North"
	for site in sites:
		if site.x >= profile.length or absf(site.y) < profile.half_width + 1.0:
			return ERR_INVALID_DATA
		random.seed = int(1000.0 * site.x + 700.0 * site.y)
		var centerline : Transform2D = profile.cross_section(site.x)
		var center : Vector2 = centerline.origin + centerline.y * site.y
		var direction : Vector2 = centerline.x * signf(site.y)
		var along : Vector3 = Vector3(direction.x, 0.0, direction.y)
		var width : float = random.randf_range(0.77, 0.90)
		var length : float = width * site.z
		var start : Vector2 = center - direction * length * 0.5
		var end : Vector2 = center + direction * length * 0.5
		var left : float = profile.terrain.sample_terrain_height(start.x, start.y)
		var right : float = profile.terrain.sample_terrain_height(end.x, end.y)
		slope = (right - left) / length
		var body : StaticBody3D = StaticBody3D.new()
		body.name = "TinFence_" + label + "_" + str(roundi(site.x * 10.0))
		body.basis = Basis(along, Vector3.UP, along.cross(Vector3.UP))
		body.position = Vector3(center.x, (left + right) * 0.5, center.y)
		road.add_child(body)
		body.owner = road
		add_run(body, int(site.z), width)
	return OK


# Leave one sheet sagging or torn in every stretch, with occasional slits
# through which the poles behind the tin are visible.
func add_run(body : StaticBody3D, count : int, width : float):
	surface = SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	run_height = random.randf_range(0.96, 1.34)
	tilt = random.randf_range(-0.066, 0.070)
	var length : float = width * count
	var start : float = -0.5 * length
	var fallen : int = random.randi_range(0, count - 1)
	var patina : float = random.randf()
	for index in range(count):
		var origin : float = start + index * width
		var overlap : float = 0.047
		if index != 0 and random.randf() < 0.21:
			overlap = -random.randf_range(0.07, 0.21)
		var height : float = run_height * random.randf_range(0.87, 1.05)
		if index == fallen:
			height *= random.randf_range(0.43, 0.70)
		add_sheet(origin - overlap, width + overlap, height, index, patina)
	add_supports(length)

	surface.index()
	surface.generate_normals()
	var mesh : MeshInstance3D = MeshInstance3D.new()
	mesh.name = "CorrugatedTinAndLashings"
	mesh.mesh = surface.commit()
	mesh.material_override = load("res://materials/village_roadside_tin.tres")
	mesh.visibility_range_end = 150.0
	mesh.visibility_range_end_margin = 7.0
	body.add_child(mesh)
	mesh.owner = body.owner

	var shape : BoxShape3D = BoxShape3D.new()
	shape.size = Vector3(length, run_height * 0.88, 0.20)
	var collision : CollisionShape3D = CollisionShape3D.new()
	collision.name = "Fence"
	collision.shape = shape
	collision.rotation.z = atan(slope)
	collision.position = Vector3(0.0, shape.size.y * 0.5, 0.043 + tilt * 0.5)
	body.add_child(collision)
	collision.owner = body.owner


# Model the eight ribs, lapped edges, dents and folded top in the mesh so
# the silhouette and shadows survive even where the grass hides the base.
func add_sheet(start : float, width : float, height : float, index : int, patina : float):
	var lean : float = random.randf_range(-0.086, 0.09)
	# Keep dents on the traffic side. The sheet's high ridges rest on the
	# front of the rail, which sits 19 mm behind the nominal sheet plane.
	var buckle : float = random.randf_range(-0.047, 0.0)
	var corner : float = random.randf_range(-0.145, 0.0)
	var tear_at : float = random.randf_range(0.04, 0.97)
	var tear_depth : float = 0.024 + pow(random.randf(), 2.0) * 0.31
	var fold : float = pow(random.randf(), 2.0) * 0.27
	if height < run_height * 0.79:
		buckle -= 0.062
		lean -= 0.16
		fold += 0.09
	elif index % 3 == 1:
		corner *= 0.18
		fold *= 0.23
	var finish : Color = Color(SHEET, random.randf(), 1.0, clampf(patina + random.randf_range(-0.26, 0.26), 0.0, 1.0))
	var depth : float = -0.025 * (index % 2)
	var previous : PackedVector3Array = PackedVector3Array()
	for column in range(COLUMNS + 1):
		var u : float = float(column) / COLUMNS
		var x : float = start + u * width
		var rib : float = 0.0165 * cos(u * 8.0 * TAU)
		var edge : float = smoothstep(0.64, 1.0, u)
		var rip : float = maxf(0.0, 1.0 - absf(u - tear_at) * 15.0)
		var top : float = height + (u - 0.5) * lean - edge * fold * 0.39
		top -= rip * tear_depth + random.randf_range(-0.009, 0.008)
		var current : PackedVector3Array = PackedVector3Array()
		for row in range(LEVELS.size()):
			var v : float = LEVELS[row]
			var y : float = (top - 0.055) * v + 0.055
			var dent : float = buckle * sin(u * PI) * sin(v * PI)
			var curl : float = smoothstep(0.71, 1.0, v) * (corner * (1.0 - u) - fold * edge)
			var z : float = depth + rib + y * tilt + dent + curl
			current.append(Vector3(x, y + slope * x, z))
			if column > 0 and row > 0:
				add_panel_quad(previous, current, column, row, finish)
		previous = current
	# Nail heads sit in the troughs nearest the two ends of the sheet.
	for u in [0.1875, 0.8125]:
		var x : float = start + u * width
		for level in [0.30, 0.70]:
			var y : float = run_height * level
			if y > height + (u - 0.5) * lean - 0.12:
				continue
			var v : float = clampf((y - 0.055) / (height - 0.055), 0.0, 1.0)
			var z : float = depth - 0.0165 + y * tilt + buckle * sin(u * PI) * sin(v * PI)
			var point : Vector3 = Vector3(x, y + slope * x, z)
			var anchor : Vector3 = support_at(x, y, 0.045)
			add_pole(anchor, point + Vector3.FORWARD * 0.019, 0.014, FASTENER)


# Shared UVs make each sheet sample one continuous set of rust streaks.
func add_panel_quad(previous : PackedVector3Array, current : PackedVector3Array, column : int, row : int, finish : Color):
	var left : float = float(column - 1) / COLUMNS
	var right : float = float(column) / COLUMNS
	var low : float = LEVELS[row - 1]
	var high : float = LEVELS[row]
	var lower : Color = finish
	var upper : Color = finish
	lower.b = lerpf(0.41, 1.0, smoothstep(0.0, 0.60, low))
	upper.b = lerpf(0.41, 1.0, smoothstep(0.0, 0.60, high))
	add_vertex(previous[row - 1], Vector2(left, low), lower)
	add_vertex(current[row - 1], Vector2(right, low), lower)
	add_vertex(current[row], Vector2(right, high), upper)
	add_vertex(previous[row - 1], Vector2(left, low), lower)
	add_vertex(current[row], Vector2(right, high), upper)
	add_vertex(previous[row], Vector2(left, high), upper)


# Bamboo posts lean into the field. Lash both rails to each post with short
# jute bands and cut the exposed ends at slightly different heights.
func add_supports(length : float):
	var extent : float = length * 0.5
	var bays : int = ceili(length / 2.2)
	for level in [0.30, 0.70]:
		var y : float = run_height * level
		var left : Vector3 = support_at(-extent - 0.09, y, 0.055)
		var right : Vector3 = support_at(extent + 0.075, y, 0.055)
		add_pole(left, right, 0.036, BAMBOO)
	for index in range(bays + 1):
		var x : float = lerpf(-extent + 0.052, extent - 0.052, float(index) / bays)
		var top : float = run_height + random.randf_range(-0.12, 0.22)
		var bend : float = random.randf_range(-0.06, 0.075)
		var base : Vector3 = support_at(x, -0.09, 0.127)
		var tip : Vector3 = support_at(x + bend, top, 0.127)
		add_pole(base, tip, 0.049, BAMBOO)
		for level in [0.30, 0.70]:
			var center : Vector3 = base.lerp(tip, (run_height * level + 0.09) / (top + 0.09))
			var axis : Vector3 = (tip - base).normalized()
			add_pole(center - axis * 0.039, center + axis * 0.039, 0.055, JUTE)
			for side in [-1.0, 1.0]:
				var start : Vector3 = center + Vector3(-0.077, 0.042 * side, -0.073)
				var end : Vector3 = center + Vector3(0.077, -0.042 * side, -0.073)
				add_pole(start, end, 0.010, JUTE)


# All rails follow the local slope of the bank.
func support_at(x : float, y : float, z : float) -> Vector3:
	return Vector3(x, y + slope * x, z + tilt * y)


# Merge the poles, rope and fasteners into the same draw as the sheets.
func add_pole(start : Vector3, end : Vector3, radius : float, kind : float):
	var length : float = start.distance_to(end)
	var cylinder : CylinderMesh = CylinderMesh.new()
	cylinder.radial_segments = 7
	cylinder.rings = 0
	cylinder.top_radius = radius
	cylinder.bottom_radius = radius
	cylinder.height = length
	var arrays : Array = cylinder.get_mesh_arrays()
	var basis : Basis = Basis(Quaternion(Vector3.UP, (end - start).normalized()))
	var pose : Transform3D = Transform3D(basis, (start + end) * 0.5)
	var tint : Color = Color(kind, random.randf(), 1.0, 1.0)
	for index in arrays[Mesh.ARRAY_INDEX]:
		var uv : Vector2 = arrays[Mesh.ARRAY_TEX_UV][index]
		var position : Vector3 = pose * arrays[Mesh.ARRAY_VERTEX][index]
		uv.y *= length
		tint.b = lerpf(0.52, 1.0, smoothstep(0.0, 0.54, position.y))
		add_vertex(position, uv, tint)


# The vertex channels carry material type, tint variation, contact shade
# and the degree of oxidation. The shader stays opaque on both faces.
func add_vertex(point : Vector3, uv : Vector2, tint : Color):
	surface.set_color(tint)
	surface.set_uv(uv)
	surface.add_vertex(point)
