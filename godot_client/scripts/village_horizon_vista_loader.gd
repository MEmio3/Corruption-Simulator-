# File: godot_client/scripts/village_horizon_vista_loader.gd
# Purpose: Extend the river, terrain and planted skyline past the map boundary.

@tool
extends Node3D

const TERRAIN_HEIGHTS_FILE_PATH : String = "res://textures/map_generated/terrain_heights_f32.bin"
const TreeBatches = preload("res://scripts/village_tree_batches.gd")
const WATER_MATERIAL_PATH : String = "res://materials/village_water_material.tres"
const VISTA_SHADER = preload("res://shaders/distant_countryside_vista.gdshader")
const GROVE_SHADER = preload("res://shaders/village_distant_groves.gdshader")
const Lanes = preload("res://scripts/village_distant_lanes.gd")
const TERRAIN_MATERIAL = preload("res://materials/village_terrain_material.tres")
const SIDES : Array[Vector2] = [Vector2.UP, Vector2.RIGHT, Vector2.DOWN, Vector2.LEFT]
# Keep the first 12 m level with the clamped grass and road samples.
const OUTER_ROWS : Array[float] = [12.0, 17.0, 24.0, 33.0, 45.0, 60.0, 78.0, 103.0,
	133.0, 170.0, 215.0, 275.0, 350.0, 450.0, 590.0, 750.0, 960.0]

const GRID_COLS : int = 381
const GRID_ROWS : int = 231
const HALF_X : float = 190.0
const HALF_Z : float = 115.0
const RIVER_WATER_Y : float = -0.72

# A mix of lower, wider crowns breaks up the distant line of palms.
const HORIZON_MODELS : Array = [
	"coconut_palm_a", "coconut_palm_b",
	"broadleaf_a", "broadleaf_a", "broadleaf_a", "broadleaf_a", "broadleaf_a",
	"broadleaf_b", "broadleaf_b", "broadleaf_b"
]

@export var preview_in_editor : bool = false:
	set(value):
		preview_in_editor = value
		if Engine.is_editor_hint() and is_inside_tree():
			clear_vista_children()
			if preview_in_editor:
				build_complete_horizon_vista()

var cached_heights : PackedFloat32Array = PackedFloat32Array()
var horizon_tree_nodes : Array = []


# The horizon is scenery only and never participates in movement.
func _ready():
	clear_vista_children()
	if Engine.is_editor_hint() and not preview_in_editor:
		return
	build_complete_horizon_vista()


# Dispose of the previous editor preview before creating another one.
func clear_vista_children():
	horizon_tree_nodes.clear()
	for i in range(get_child_count() - 1, -1, -1):
		get_child(i).queue_free()


# Continue the landscape first, then place the nearby and distant trees.
func build_complete_horizon_vista():
	load_terrain_height_grid()
	build_outer_countryside_skirt_mesh()
	build_extended_horizon_river_planes()
	var lanes : Lanes = Lanes.new()
	lanes.extend_roads(self, countryside_height)
	build_real_lod_perimeter_treeline(lanes)
	build_grove_layers()


# Optional low-end quality scaling hook called by VillageLightingController [F3]
func set_vista_tree_visibility_distance(max_dist : float):
	for mmi in horizon_tree_nodes:
		if is_instance_valid(mmi):
			mmi.visibility_range_end = max_dist


# Load the same one-metre survey used by the village terrain.
func load_terrain_height_grid():
	if not FileAccess.file_exists(TERRAIN_HEIGHTS_FILE_PATH):
		return
	var f : FileAccess = FileAccess.open(TERRAIN_HEIGHTS_FILE_PATH, FileAccess.READ)
	if f == null:
		return
	var expected_bytes : int = GRID_COLS * GRID_ROWS * 4
	var raw : PackedByteArray = f.get_buffer(expected_bytes)
	f.close()
	if raw.size() == expected_bytes:
		cached_heights = raw.to_float32_array()


# Clamp to the last row of the playable terrain, including at corners.
func sample_perimeter_height(wx : float, wz : float) -> float:
	if cached_heights.is_empty():
		return 0.0
	var gx : float = clamp(wx + HALF_X, 0.0, float(GRID_COLS - 1))
	var gz : float = clamp(wz + HALF_Z, 0.0, float(GRID_ROWS - 1))
	var c0 : int = clamp(int(floor(gx)), 0, GRID_COLS - 2)
	var r0 : int = clamp(int(floor(gz)), 0, GRID_ROWS - 2)
	var fx : float = gx - float(c0)
	var fz : float = gz - float(r0)
	var h00 : float = cached_heights[(r0 * GRID_COLS) + c0]
	var h10 : float = cached_heights[(r0 * GRID_COLS) + c0 + 1]
	var h01 : float = cached_heights[((r0 + 1) * GRID_COLS) + c0]
	var h11 : float = cached_heights[((r0 + 1) * GRID_COLS) + c0 + 1]
	return lerp(lerp(h00, h10, fx), lerp(h01, h11, fx), fz)


# Take the distance from the closest side, even in the corners.
func countryside_height(position : Vector2) -> float:
	var offset : Vector2 = position.abs() - Vector2(HALF_X, HALF_Z)
	var outside : float = maxf(offset.x, offset.y)
	var border : float = sample_perimeter_height(position.x, position.y)
	if outside <= OUTER_ROWS[0]:
		return border
	return compute_outer_terrain_height(position.x, position.y, border, outside)


# Beyond the grassy edge, carry the low fields and the river bends outwards.
func compute_outer_terrain_height(wx : float, wz : float, border_h : float, ring_dist : float) -> float:
	var border_weight : float = 1.0 - smoothstep(12.0, 62.0, ring_dist)
	var rolling_hills : float = (
		sin((wx * 0.0055) + 0.7) * cos((wz * 0.0062) - 0.4) * 1.45
		+ sin((wx * 0.0115) - (wz * 0.009)) * 0.65
	)
	var far_ridge_t : float = clamp((ring_dist - 380.0) / 560.0, 0.0, 1.0)
	var far_ridge : float = far_ridge_t * far_ridge_t * (10.5 + (sin(atan2(wz, wx) * 5.0 + 1.2) * 5.5) + (cos(atan2(wz, wx) * 9.0) * 3.0))
	var land_h : float = 0.55 + (rolling_hills * clamp(ring_dist / 120.0, 0.0, 1.0)) + far_ridge

	if absf(wx) > HALF_X - 2.0:
		var river : Vector2 = river_section(wx)
		var distance : float = absf(wz - river.x)
		var bank : float = smoothstep(river.y * 0.55, river.y * 1.48, distance)
		land_h = lerpf(-2.65, land_h, bank)
	return lerpf(land_h, border_h, border_weight)


# Return the centre Z and half-width along the same bend for land and trees.
func river_section(world_x : float) -> Vector2:
	var distance : float = maxf(absf(world_x) - HALF_X, 0.0)
	var progress : float = clampf(distance / 140.0, 0.0, 1.0)
	if world_x < 0.0:
		var west : float = -42.0 - sin(distance * 0.0045) * 38.0
		return Vector2(lerpf(-44.5, west, progress), lerpf(34.5, 42.0, progress))
	var east : float = -38.0 + sin(distance * 0.0048) * 34.0
	return Vector2(lerpf(-41.5, east, progress), lerpf(22.0, 36.0, progress))


# Leave a little land between a three-dimensional trunk and the water.
func is_in_outer_river(wx : float, wz : float) -> bool:
	if absf(wx) < HALF_X - 4.0:
		return false
	var river : Vector2 = river_section(wx)
	return absf(wz - river.x) < river.y + 13.5


# Reuse the actual ground material up to the last visible grass. The outer
# fields use a cheaper material that shares the same textures along the seam.
func build_outer_countryside_skirt_mesh():
	var paddies : ShaderMaterial = ShaderMaterial.new()
	paddies.shader = VISTA_SHADER
	for texture_name in ["meadow_field", "grass_albedo_texture", "meadow_detail_albedo_texture",
			"earth_albedo_texture", "sand_albedo_texture"]:
		paddies.set_shader_parameter(texture_name, TERRAIN_MATERIAL.get_shader_parameter(texture_name))
	for side in range(SIDES.size()):
		var edge : Array[float] = [0.0, 5.0, OUTER_ROWS[0]]
		add_field_strip(side, edge, TERRAIN_MATERIAL, "MeadowEdge")
		add_field_strip(side, OUTER_ROWS, paddies, "RiceFields")


# Sample every terrain vertex on each side. The ends fan out at 45 degrees
# to meet the next side. A single distant triangle never spans a whole bank.
func add_field_strip(side : int, rows : Array[float], material : Material, label : String):
	var outward : Vector2 = SIDES[side]
	var along : Vector2 = Vector2(-outward.y, outward.x)
	var half_size : Vector2 = Vector2(HALF_X, HALF_Z)
	var length : int = int(along.abs().dot(half_size))
	var edge : float = outward.abs().dot(half_size)
	var corner_steps : int = 10
	var half_count : int = length + corner_steps
	var stride : int = half_count * 2 + 1
	var surface : SurfaceTool = SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for row in range(rows.size()):
		var distance : float = rows[row]
		for column in range(-half_count, half_count + 1):
			var lateral : float = clampf(column, -length, length)
			lateral += (float(column) - lateral) * distance / float(corner_steps)
			var point : Vector2 = along * lateral + outward * (edge + distance)
			var height : float = countryside_height(point)
			surface.set_normal(Vector3.UP)
			surface.add_vertex(Vector3(point.x, height, point.y))
			if row == 0 or column == -half_count:
				continue
			var next : int = row * stride + column + half_count
			for index in [next - stride - 1, next - 1, next, next - stride - 1, next, next - stride]:
				surface.add_index(index)
	var fields : MeshInstance3D = MeshInstance3D.new()
	fields.name = label + str(side)
	fields.mesh = surface.commit()
	fields.material_override = material
	fields.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(fields)


# Carry the moving water past the tree lines on both sides.
func build_extended_horizon_river_planes():
	var water_mat : Material = load(WATER_MATERIAL_PATH) as Material
	if water_mat == null:
		return

	var ext_len : float = 950.0
	var ext_width : float = 148.0

	var west_plane : PlaneMesh = PlaneMesh.new()
	west_plane.size = Vector2(ext_len, ext_width)
	west_plane.subdivide_width = 16
	west_plane.subdivide_depth = 6
	var west_river : MeshInstance3D = MeshInstance3D.new()
	west_river.name = "WestHorizonRiverExtension"
	west_river.mesh = west_plane
	west_river.material_override = water_mat
	west_river.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	west_river.position = Vector3(-HALF_X - (ext_len * 0.5) + 1.0, RIVER_WATER_Y, -40.0)
	add_child(west_river)

	var east_plane : PlaneMesh = PlaneMesh.new()
	east_plane.size = Vector2(ext_len, ext_width)
	east_plane.subdivide_width = 16
	east_plane.subdivide_depth = 6
	var east_river : MeshInstance3D = MeshInstance3D.new()
	east_river.name = "EastHorizonRiverExtension"
	east_river.mesh = east_plane
	east_river.material_override = water_mat
	east_river.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	east_river.position = Vector3(HALF_X + (ext_len * 0.5) - 1.0, RIVER_WATER_Y, -38.0)
	add_child(east_river)


# Keep the existing countryside positions and river cutout. Smaller tiles
# let the renderer skip distant groups on the sides of the camera.
func build_real_lod_perimeter_treeline(lanes : Lanes):
	var batches = TreeBatches.new()
	batches.tile_size = 56.0
	var rng : RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 20260419
	for index in range(190):
		var side : int = index % 4
		var distance : float = rng.randf_range(6.0, 65.0)
		var wx : float = 0.0
		var wz : float = 0.0
		if side < 2:
			wx = rng.randf_range(-HALF_X - distance, HALF_X + distance)
			wz = -HALF_Z - distance
			if side == 1:
				wz = -wz
		else:
			wz = rng.randf_range(-HALF_Z - distance, HALF_Z + distance)
			wx = -HALF_X - distance
			if side == 3:
				wx = -wx
		if is_in_outer_river(wx, wz):
			continue
		var wy : float = countryside_height(Vector2(wx, wz))
		if wy < -0.22:
			continue

		var model : String = HORIZON_MODELS[rng.randi() % HORIZON_MODELS.size()]
		var size : float = rng.randf_range(0.88, 1.24)
		var rotation_y : float = rng.randf_range(0.0, TAU)
		if lanes.on_lane(Vector2(wx, wz)):
			continue
		var orientation : Basis = Basis(Vector3.UP, rotation_y).scaled(Vector3.ONE * size)
		batches.add_tree(model, Transform3D(orientation, Vector3(wx, wy - 0.12, wz)))

	var treeline : Node3D = Node3D.new()
	treeline.name = "OuterRealTreelineSectors"
	add_child(treeline)
	horizon_tree_nodes = batches.populate(treeline, true)


# A nearer row with clearings and two receding rows give different parallax
# on foot. The whole background costs one draw per side with no shadow pass.
func build_grove_layers():
	var material : ShaderMaterial = ShaderMaterial.new()
	material.shader = GROVE_SHADER
	material.set_shader_parameter("groves", load("res://textures/village_canopy/distant_groves.png"))
	var random : RandomNumberGenerator = RandomNumberGenerator.new()
	random.seed = 120617
	var bounds : Vector2 = Vector2(HALF_X, HALF_Z)
	for side in range(SIDES.size()):
		var outward : Vector2 = SIDES[side]
		var along : Vector2 = Vector2(-outward.y, outward.x)
		var surface : SurfaceTool = SurfaceTool.new()
		surface.begin(Mesh.PRIMITIVE_TRIANGLES)
		for layer in range(3):
			var setback : float = [47.0, 94.0, 164.0][layer]
			var start : float = -bounds.dot(along.abs()) - setback
			var finish : float = -start
			var number : int = side + layer
			while start < finish:
				var distance : float = bounds.dot(outward.abs()) + setback + random.randf_range(-9.0, 13.0)
				var width : float = random.randf_range(75.0, 109.0)
				var height : float = random.randf_range(17.5, 24.0) + layer * 3.8
				var cell : int = number % 4
				if layer > 0:
					cell += 4
				var position : Vector2 = outward * distance + along * (start + width * 0.5)
				var direction : Vector2 = along.rotated(random.randf_range(-0.14, 0.14))
				if random.randf() < 0.5:
					direction = -direction
				add_grove(surface, position, direction * width, height, cell)
				var advance : float = width * 0.69
				if layer == 0:
					advance = width * random.randf_range(0.99, 1.23)
				start += advance
				number += 1
		if side == 1 or side == 3:
			add_river_woods(surface, outward.x)
		var woods : MeshInstance3D = MeshInstance3D.new()
		woods.name = "DistantGroves" + str(side)
		woods.mesh = surface.commit()
		woods.material_override = material
		woods.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(woods)


# Continue both shorelines past the last open field. Leave the full waterway
# visible from boats, the bridge and either end of the playable river.
func add_river_woods(surface : SurfaceTool, direction : float):
	for segment in range(4):
		var middle : float = direction * (HALF_X + 94.0 + segment * 76.0)
		for bank in [-1.0, 1.0]:
			var start : Vector2 = bank_position(middle - 49.0, bank)
			var finish : Vector2 = bank_position(middle + 49.0, bank)
			var cell : int = 4 + posmod(segment + int(bank), 4)
			add_grove(surface, (start + finish) * 0.5, finish - start, 22.0 + segment * 1.7, cell)


# Both the bank width and the water centre change beyond the playable map.
func bank_position(world_x : float, side : float) -> Vector2:
	var section : Vector2 = river_section(world_x)
	return Vector2(world_x, section.x + side * (section.y * 1.28 + 8.0))


# Fit the whole picture to a dry stretch of bank. Cutting a strip in the
# middle or scaling just one end leaves sliced or slanted trunks.
func add_grove(surface : SurfaceTool, center : Vector2, span : Vector2, height : float, cell : int):
	var start : int = 0
	for step in range(25):
		var point : Vector2 = center + (float(step) / 24.0 - 0.5) * span
		if countryside_height(point) >= -0.12 and step < 24:
			continue
		var length : float = float(step - start) / 24.0
		if length > 0.43:
			var middle : Vector2 = center + (float(step + start) / 48.0 - 0.5) * span
			var extent : float = height * sqrt(length)
			draw_grove(surface, middle, span * length, extent, cell)
		start = step + 1


# Bend the strip slightly so oblique views retain some depth.
func draw_grove(surface : SurfaceTool, center : Vector2, span : Vector2, height : float, cell : int):
	var base_uv : Vector2 = Vector2(cell % 2, cell / 2)
	var bend : Vector2 = span.orthogonal() * 0.042
	var slices : int = 16
	var previous : Vector3 = Vector3.ZERO
	for step in range(slices + 1):
		var progress : float = float(step) / float(slices)
		var point : Vector2 = center + (progress - 0.5) * span + sin(progress * PI) * bend
		var ground : float = countryside_height(point)
		var foot : Vector3 = Vector3(point.x, ground - 0.40, point.y)
		if step > 0:
			for corner in [0, 1, 2, 2, 1, 3]:
				var root_point : Vector3 = previous
				var horizontal : float = float(step - 1) / float(slices)
				if corner >= 2:
					root_point = foot
					horizontal = progress
				var vertical : float = float(corner % 2) * 0.90
				surface.set_uv((base_uv + Vector2(horizontal, 0.94 - vertical)) * Vector2(0.5, 0.25))
				surface.set_normal(Vector3.UP)
				surface.add_vertex(root_point + Vector3.UP * height * vertical)
		previous = foot
