# File: godot_client/scripts/village_grass_field_loader.gd
# Reuse one patch grid per distance band. The GPU animates individual blades.
# The CPU follows the camera in whole tiles and sends just two player positions.
@tool
extends Node3D

const FIELD_PATH : String = "res://textures/map_generated/meadow_field.res"
const MESH_PATH : String = "res://meshes/dense_short_turf_lod%d.res"
const MATERIAL_PATH : String = "res://materials/village_dense_short_grass_lod%d.tres"
const TILES_PER_SIDE : int = 5
const NO_PLAYER : Vector3 = Vector3(0.0, -1000.0, 0.0)

# Each band always has two complete tiles between the camera and its outer edge.
# The four distances mark the start and end of the inward and outward fades.
const NORMAL_TILE_WIDTHS : Array = [3.0, 8.0, 20.0]
const NORMAL_GRID_COUNTS : Array = [9, 10, 12]
const NORMAL_FADES : Array = [
	Vector4(-2.0, -1.0, 4.1, 5.95),
	Vector4(3.6, 5.4, 11.0, 15.95),
	Vector4(9.8, 14.5, 26.0, 39.95)
]
const LOW_TILE_WIDTHS : Array = [2.25, 6.0, 15.0]
const LOW_GRID_COUNTS : Array = [5, 6, 7]
const LOW_FADES : Array = [
	Vector4(-2.0, -1.0, 3.0, 4.45),
	Vector4(2.6, 4.0, 8.0, 11.95),
	Vector4(7.0, 10.5, 19.0, 29.95)
]

@export var player_path : NodePath = NodePath("../FirstPersonTestPlayer")
@export var preview_in_editor : bool = false:
	set(value):
		preview_in_editor = value
		if Engine.is_editor_hint() and is_inside_tree():
			refresh_field()

var player : CharacterBody3D
var trail_position : Vector3 = NO_PLAYER
var last_player_position : Vector3 = NO_PLAYER
var low_quality : bool = false
var ring_containers : Array[Node3D] = []
var ring_materials : Array[ShaderMaterial] = []
var tile_widths : Array = NORMAL_TILE_WIDTHS
var fade_distances : Array = NORMAL_FADES


# Locate the character separately from the camera. Free flight cannot bend grass.
func _ready():
	if not Engine.is_editor_hint():
		player = get_node_or_null(player_path) as CharacterBody3D
	refresh_field()


# Rebuild only on a quality or editor preview change. All tiles share their grids.
func refresh_field():
	set_process(false)
	for container in ring_containers:
		remove_child(container)
		container.queue_free()
	ring_containers.clear()
	ring_materials.clear()
	last_player_position = NO_PLAYER
	trail_position = NO_PLAYER
	if Engine.is_editor_hint() and not preview_in_editor:
		return

	var field : Texture2D = load(FIELD_PATH)
	if field == null:
		push_error("Missing meadow field. Run bake_village_grass.gd.")
		return

	# Shorter ranges and slightly wider blades keep the low tier filled at eye level.
	var grid_counts : Array = NORMAL_GRID_COUNTS
	tile_widths = NORMAL_TILE_WIDTHS
	fade_distances = NORMAL_FADES
	if low_quality:
		grid_counts = LOW_GRID_COUNTS
		tile_widths = LOW_TILE_WIDTHS
		fade_distances = LOW_FADES

	for level in range(3):
		var mesh : Mesh = load(MESH_PATH % level)
		var template : ShaderMaterial = load(MATERIAL_PATH % level)
		if mesh == null or template == null:
			push_error("Missing meadow patch or material at level " + str(level))
			return
		var material : ShaderMaterial = template.duplicate()
		var spacing : float = tile_widths[level] / float(grid_counts[level])
		material.set_shader_parameter("meadow_field", field)
		material.set_shader_parameter("patch_size", spacing)
		material.set_shader_parameter("fade_distances", fade_distances[level])
		if low_quality:
			material.set_shader_parameter("blade_width_scale", 1.28)
		var grid : MultiMesh = create_patch_grid(mesh, grid_counts[level], spacing)
		var container : Node3D = create_tile_container(level, grid, material, tile_widths[level])
		add_child(container)
		ring_containers.append(container)
		ring_materials.append(material)

	var camera : Camera3D = find_active_scene_camera()
	if camera != null:
		update_grass_rings_for_camera(camera)
	set_process(true)


# Respond to F3 without disabling any band, including the grass at the player's feet.
func set_low_end_grass_mode(enabled : bool):
	if enabled != low_quality:
		low_quality = enabled
		refresh_field()


# Track the active view without rebuilding any grass while walking or turning.
func _process(delta_seconds : float):
	var camera : Camera3D = find_active_scene_camera()
	if camera != null:
		update_grass_rings_for_camera(camera)
		update_player_bend(delta_seconds)


# Return the live camera or the first 3D editor viewport when preview is enabled.
func find_active_scene_camera() -> Camera3D:
	if not Engine.is_editor_hint():
		return get_viewport().get_camera_3d()
	if Engine.has_singleton("EditorInterface"):
		var editor : Object = Engine.get_singleton("EditorInterface")
		var viewport : Viewport = editor.call("get_editor_viewport_3d", 0)
		if viewport != null:
			return viewport.get_camera_3d()
	return null


# Move only by whole tile widths. A turn in place never changes any root positions.
func update_grass_rings_for_camera(camera : Camera3D):
	var eye : Vector3 = camera.global_position
	for level in range(ring_containers.size()):
		var container : Node3D = ring_containers[level]
		var width : float = tile_widths[level]
		container.visible = eye.y < fade_distances[level].w + 4.0
		if container.visible:
			var corner_x : float = (floorf(eye.x / width) - 2.0) * width
			var corner_z : float = (floorf(eye.z / width) - 2.0) * width
			var corner : Vector3 = Vector3(corner_x, 0.0, corner_z)
			if container.position != corner:
				container.position = corner


# A short wake follows footsteps and relaxes when the player stops. Teleports
# reset it immediately so a shortcut across the village never leaves a furrow.
func update_player_bend(delta_seconds : float):
	var feet : Vector3 = NO_PLAYER
	if is_instance_valid(player) and player.is_physics_processing():
		feet = player.global_position
	if feet == last_player_position and feet == trail_position:
		return
	if feet.distance_squared_to(last_player_position) > 9.0:
		trail_position = feet
	else:
		trail_position = trail_position.lerp(feet, 1.0 - exp(-6.0 * delta_seconds))
		if trail_position.distance_squared_to(feet) < 0.0001:
			trail_position = feet
	last_player_position = feet
	ring_materials[0].set_shader_parameter("player_feet", feet)
	ring_materials[0].set_shader_parameter("player_trail", trail_position)


# Rotate square patches in quarter turns so their planted edges still meet.
# Store both rotation components once, along with a subtle colour and length offset.
func create_patch_grid(mesh : Mesh, count : int, spacing : float) -> MultiMesh:
	var grid : MultiMesh = MultiMesh.new()
	grid.transform_format = MultiMesh.TRANSFORM_3D
	grid.use_custom_data = true
	grid.mesh = mesh
	grid.instance_count = count * count
	var random : RandomNumberGenerator = RandomNumberGenerator.new()
	random.seed = 1024 + count
	for row in range(count):
		for column in range(count):
			var index : int = row * count + column
			var center : Vector3 = Vector3(column + 0.5, 0.0, row + 0.5) * spacing
			var rotation_angle : float = random.randi_range(0, 3) * PI * 0.5
			grid.set_instance_transform(index, Transform3D(Basis.IDENTITY, center))
			grid.set_instance_custom_data(index, Color(cos(rotation_angle), sin(rotation_angle), random.randf(), random.randf()))
	return grid


# Give each tile a separate culling box, including extra space for swaying tips.
# Blades receive the environment's shadows without rendering extra shadow passes.
func create_tile_container(level : int, grid : MultiMesh, material : ShaderMaterial, width : float) -> Node3D:
	var container : Node3D = Node3D.new()
	container.name = "MeadowBand" + str(level)
	var bounds : AABB = AABB(Vector3(-0.75, -0.6, -0.75), Vector3(width + 1.5, 3.6, width + 1.5))
	for row in range(TILES_PER_SIDE):
		for column in range(TILES_PER_SIDE):
			var tile : MultiMeshInstance3D = MultiMeshInstance3D.new()
			tile.name = "Patch_%d_%d" % [column, row]
			tile.position = Vector3(column * width, 0.0, row * width)
			tile.multimesh = grid
			tile.material_override = material
			tile.custom_aabb = bounds
			tile.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			container.add_child(tile)
	return container
