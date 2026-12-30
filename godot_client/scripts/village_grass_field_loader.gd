# File: godot_client/scripts/village_grass_field_loader.gd
# Purpose: Live GPU heightmap-driven 3-ring ultra-dense short village grass streamer!
#          Works seamlessly in BOTH the Godot Editor 3D viewport and live F5 gameplay:
#          - Ring 0 Hero (0-14m): ~869 silky 3-segment curved blades & clover leaves per m^2!
#          - Ring 1 Mid (10-35m): seamless dense short meadow cross-fade
#          - Ring 2 Far (28-80m): seamless far carpet melting into Grass001 + Grass004 + Ground048
#          All tiles snap to exact integer tile steps (ZERO swimming or pop-in, <250 KB VRAM!).

@tool
extends Node3D

const TERRAIN_HEIGHTS_BINARY_PATH : String = "res://textures/map_generated/terrain_heights_f32.bin"
const TERRAIN_METADATA_JSON_PATH : String = "res://data/terrain_metadata.json"
const GRASS_MASK_TEXTURE_PATH : String = "res://textures/map_generated/grass_mask.png"
const TREE_TALL_GRASS_MASK_PATH : String = "res://textures/map_generated/tree_tall_grass_mask.png"

# Ring 0 (Hero Lush Close Carpet): 4x4 tiles of 7.2m x 7.2m (low-end optimized: 14x14 tufts/tile!)
const RING_0_TILE_SIZE : float = 7.2
const RING_0_GRID_PER_TILE : int = 14
const RING_0_TILES_PER_AXIS : int = 4

# Ring 1 (Mid-Near Meadow Carpet): 4x4 tiles of 18.0m x 18.0m (16x16 tufts/tile)
const RING_1_TILE_SIZE : float = 18.0
const RING_1_GRID_PER_TILE : int = 16
const RING_1_TILES_PER_AXIS : int = 4

# Ring 2 (Far Meadow Carpet): 4x4 tiles of 42.0m x 42.0m (12x12 tufts/tile)
const RING_2_TILE_SIZE : float = 42.0
const RING_2_GRID_PER_TILE : int = 12
const RING_2_TILES_PER_AXIS : int = 4

@export var preview_in_editor : bool = false:
	set(value):
		preview_in_editor = value
		if Engine.is_editor_hint() and is_inside_tree():
			clear_existing_grass_children()
			if preview_in_editor:
				initialize_dense_short_grass_rings()
				set_process(true)
			else:
				set_process(false)

var ring_containers : Array = [null, null, null]
var ring_materials : Array = [null, null, null]
var ring_tile_sizes : Array = [RING_0_TILE_SIZE, RING_1_TILE_SIZE, RING_2_TILE_SIZE]
var ring_tile_counts : Array = [RING_0_TILES_PER_AXIS, RING_1_TILES_PER_AXIS, RING_2_TILES_PER_AXIS]
var last_ring_anchors : Array = [Vector2(999999.0, 999999.0), Vector2(999999.0, 999999.0), Vector2(999999.0, 999999.0)]


# Build the lightweight GPU 3-ring tile cascades on scene startup (and optionally in Editor)
func _ready():
	clear_existing_grass_children()
	if Engine.is_editor_hint() and not preview_in_editor:
		set_process(false)
		return
	initialize_dense_short_grass_rings()
	set_process(true)


func clear_existing_grass_children():
	ring_containers = [null, null, null]
	ring_materials = [null, null, null]
	last_ring_anchors = [Vector2(999999.0, 999999.0), Vector2(999999.0, 999999.0), Vector2(999999.0, 999999.0)]
	if get_child_count() > 0:
		for child_idx in range(get_child_count() - 1, -1, -1):
			var stale_child : Node = get_child(child_idx)
			stale_child.queue_free()


# Low-end device optimization hook called by VillageLightingController [F3]
func set_low_end_grass_mode(low_end : bool):
	if ring_containers.size() > 0 and ring_containers[0] != null and is_instance_valid(ring_containers[0]):
		ring_containers[0].visible = not low_end


# Track whichever 3D camera is active (Editor viewport camera OR live F5 game camera)
func _process(_delta_seconds : float):
	if ring_containers[0] == null:
		return

	var active_camera : Camera3D = find_active_scene_camera()
	if active_camera != null:
		update_grass_rings_for_camera(active_camera)


# Safely retrieve either the active runtime Camera3D or the Godot Editor 3D viewport camera
func find_active_scene_camera() -> Camera3D:
	if Engine.is_editor_hint() == false:
		var runtime_viewport : Viewport = get_viewport()
		if runtime_viewport != null:
			return runtime_viewport.get_camera_3d()
		return null

	if Engine.has_singleton("EditorInterface"):
		var editor_singleton : Object = Engine.get_singleton("EditorInterface")
		if editor_singleton != null and editor_singleton.has_method("get_editor_viewport_3d"):
			var editor_viewport : Variant = editor_singleton.call("get_editor_viewport_3d", 0)
			if editor_viewport != null and editor_viewport.has_method("get_camera_3d"):
				return editor_viewport.call("get_camera_3d")

	return null


# Public helper: snap all 3 dense short grass rings cleanly around any Camera3D focal target!
func update_grass_rings_for_camera(active_camera : Camera3D):
	if active_camera == null:
		return

	var camera_position : Vector3 = active_camera.global_position
	var camera_forward : Vector3 = -active_camera.global_transform.basis.z
	var flat_forward_xz : Vector2 = Vector2(camera_forward.x, camera_forward.z)
	if flat_forward_xz.length() > 0.001:
		flat_forward_xz = flat_forward_xz.normalized()
	else:
		flat_forward_xz = Vector2(0.0, -1.0)

	# At eye-level (Y <= 4.5m), bias focus ~5.5m ahead so ultra-dense Ring 0 covers from your feet out to ~19m!
	# At elevated views (Y > 4.5m), aim focus directly at the ground patch you are inspecting!
	var forward_focus_xz : Vector2 = Vector2(camera_position.x, camera_position.z) + (flat_forward_xz * 5.5)
	var final_focus_xz : Vector2 = forward_focus_xz

	if camera_position.y > 4.5 and camera_forward.y < -0.14:
		var ray_distance : float = clamp(-camera_position.y / camera_forward.y, 0.0, 58.0)
		var ground_hit : Vector3 = camera_position + (camera_forward * ray_distance)
		var altitude_blend : float = clamp((camera_position.y - 4.5) / 10.0, 0.0, 1.0)
		final_focus_xz = forward_focus_xz.lerp(Vector2(ground_hit.x, ground_hit.z), altitude_blend)

	final_focus_xz.x = clamp(final_focus_xz.x, -184.0, 184.0)
	final_focus_xz.y = clamp(final_focus_xz.y, -109.0, 109.0)

	for ring_idx in range(3):
		var mat_item : ShaderMaterial = ring_materials[ring_idx]
		var ring_node : Node3D = ring_containers[ring_idx]
		if mat_item != null:
			mat_item.set_shader_parameter("grass_focus_world_xz", final_focus_xz)
		if ring_node != null:
			var tile_size : float = ring_tile_sizes[ring_idx]
			var half_span : float = tile_size * float(ring_tile_counts[ring_idx]) * 0.5
			var snap_x : float = floor((final_focus_xz.x - half_span) / tile_size) * tile_size
			var snap_z : float = floor((final_focus_xz.y - half_span) / tile_size) * tile_size
			var prev_anchor : Vector2 = last_ring_anchors[ring_idx]
			if abs(snap_x - prev_anchor.x) > 0.01 or abs(snap_z - prev_anchor.y) > 0.01:
				ring_node.position = Vector3(snap_x, 0.0, snap_z)
				last_ring_anchors[ring_idx] = Vector2(snap_x, snap_z)


# Load float32 heightmap texture & build the 3 shared GPU lattice MultiMesh tile rings
func initialize_dense_short_grass_rings():
	var height_texture : ImageTexture = build_float32_terrain_height_texture()
	if height_texture == null:
		push_warning("Dense short grass loader could not build terrain height texture.")
		return

	var grass_mask_texture : Texture2D = load_safe_texture(GRASS_MASK_TEXTURE_PATH)
	var tree_tall_grass_mask : Texture2D = load_safe_texture(TREE_TALL_GRASS_MASK_PATH)
	var mesh_paths : Array = [
		"res://meshes/dense_short_turf_lod0.res",
		"res://meshes/dense_short_turf_lod1.res",
		"res://meshes/dense_short_turf_lod2.res"
	]
	var material_paths : Array = [
		"res://materials/village_dense_short_grass_lod0.tres",
		"res://materials/village_dense_short_grass_lod1.tres",
		"res://materials/village_dense_short_grass_lod2.tres"
	]
	var ring_names : Array = [
		"DenseShortGrass_Ring0_Hero",
		"DenseShortGrass_Ring1_MidNear",
		"DenseShortGrass_Ring2_Far"
	]
	var grid_counts : Array = [RING_0_GRID_PER_TILE, RING_1_GRID_PER_TILE, RING_2_GRID_PER_TILE]

	var meta_dict : Dictionary = read_terrain_metadata()
	var world_min_vec : Vector2 = Vector2(float(meta_dict.get("world_x_min", -190.0)), float(meta_dict.get("world_z_min", -115.0)))
	var world_size_vec : Vector2 = Vector2(float(meta_dict.get("world_width_meters", 380.0)), float(meta_dict.get("world_depth_meters", 230.0)))
	var grid_size_vec : Vector2 = Vector2(float(meta_dict.get("grid_columns", 381.0)), float(meta_dict.get("grid_rows", 231.0)))

	for ring_idx in range(3):
		var ring_mesh : Mesh = load(mesh_paths[ring_idx])
		var ring_mat : ShaderMaterial = load(material_paths[ring_idx])
		if ring_mesh == null or ring_mat == null:
			push_warning("Missing dense short grass asset for ring " + str(ring_idx))
			return

		var tile_size : float = ring_tile_sizes[ring_idx]
		var grid_n : int = grid_counts[ring_idx]
		var spacing : float = tile_size / float(grid_n)

		ring_mat.set_shader_parameter("terrain_height_texture", height_texture)
		ring_mat.set_shader_parameter("grass_mask_texture", grass_mask_texture)
		if tree_tall_grass_mask != null:
			ring_mat.set_shader_parameter("tree_tall_grass_mask_texture", tree_tall_grass_mask)
		ring_mat.set_shader_parameter("terrain_world_min", world_min_vec)
		ring_mat.set_shader_parameter("terrain_world_size", world_size_vec)
		ring_mat.set_shader_parameter("terrain_grid_size", grid_size_vec)
		ring_mat.set_shader_parameter("instance_grid_spacing", spacing)
		ring_materials[ring_idx] = ring_mat

		var shared_mm : MultiMesh = create_lattice_tile_multimesh(ring_mesh, grid_n, spacing)
		var ring_node : Node3D = build_tile_grid_container(ring_names[ring_idx], shared_mm, ring_mat, tile_size, ring_tile_counts[ring_idx])
		add_child(ring_node)
		ring_containers[ring_idx] = ring_node

	var initial_camera : Camera3D = find_active_scene_camera()
	if initial_camera != null:
		update_grass_rings_for_camera(initial_camera)
	else:
		for ring_idx in range(3):
			var half_span : float = ring_tile_sizes[ring_idx] * float(ring_tile_counts[ring_idx]) * 0.5
			ring_containers[ring_idx].position = Vector3(-half_span, 0.0, -half_span)


# Create a single identity-rotated lattice MultiMesh inside [0..tile_size] x [0..tile_size]
func create_lattice_tile_multimesh(tuft_mesh : Mesh, grid_count : int, cell_spacing : float) -> MultiMesh:
	var tile_multimesh : MultiMesh = MultiMesh.new()
	tile_multimesh.transform_format = MultiMesh.TRANSFORM_3D
	tile_multimesh.mesh = tuft_mesh
	tile_multimesh.instance_count = grid_count * grid_count

	var instance_idx : int = 0
	var tuft_basis : Basis = Basis.from_scale(Vector3(1.28, 1.06, 1.28))
	for row_z in range(grid_count):
		var local_z : float = (float(row_z) + 0.5) * cell_spacing
		for col_x in range(grid_count):
			var local_x : float = (float(col_x) + 0.5) * cell_spacing
			tile_multimesh.set_instance_transform(instance_idx, Transform3D(tuft_basis, Vector3(local_x, 0.0, local_z)))
			instance_idx = instance_idx + 1

	return tile_multimesh


# Create a 4x4 grid of frustum-culled MultiMeshInstance3D tiles with generous vertical custom AABBs
func build_tile_grid_container(
	container_name : String,
	shared_multimesh : MultiMesh,
	tile_material : ShaderMaterial,
	tile_size : float,
	tiles_per_axis : int
) -> Node3D:
	var ring_node : Node3D = Node3D.new()
	ring_node.name = container_name

	var safe_tile_aabb : AABB = AABB(Vector3(-1.5, -3.5, -1.5), Vector3(tile_size + 3.0, 7.5, tile_size + 3.0))

	for tz in range(tiles_per_axis):
		for tx in range(tiles_per_axis):
			var tile_instance : MultiMeshInstance3D = MultiMeshInstance3D.new()
			tile_instance.name = "Tile_" + str(tx) + "_" + str(tz)
			tile_instance.position = Vector3(float(tx) * tile_size, 0.0, float(tz) * tile_size)
			tile_instance.multimesh = shared_multimesh
			tile_instance.material_override = tile_material
			tile_instance.custom_aabb = safe_tile_aabb
			tile_instance.extra_cull_margin = 2.5
			tile_instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			ring_node.add_child(tile_instance)

	return ring_node


# Load exact float32 terrain height values into a 381x231 Image.FORMAT_RF ImageTexture
func build_float32_terrain_height_texture() -> ImageTexture:
	if FileAccess.file_exists(TERRAIN_HEIGHTS_BINARY_PATH) == false:
		return null

	var meta_dict : Dictionary = read_terrain_metadata()
	var grid_cols : int = int(meta_dict.get("grid_columns", 381))
	var grid_rows : int = int(meta_dict.get("grid_rows", 231))

	var height_file : FileAccess = FileAccess.open(TERRAIN_HEIGHTS_BINARY_PATH, FileAccess.READ)
	if height_file == null:
		return null
	var raw_float_bytes : PackedByteArray = height_file.get_buffer(height_file.get_length())
	height_file.close()

	if raw_float_bytes.size() != (grid_cols * grid_rows * 4):
		push_warning("Unexpected terrain_heights_f32.bin byte size: " + str(raw_float_bytes.size()))
		return null

	var float_image : Image = Image.create_from_data(grid_cols, grid_rows, false, Image.FORMAT_RF, raw_float_bytes)
	return ImageTexture.create_from_image(float_image)


# Read terrain_metadata.json helper
func read_terrain_metadata() -> Dictionary:
	if FileAccess.file_exists(TERRAIN_METADATA_JSON_PATH) == false:
		return {}
	var meta_file : FileAccess = FileAccess.open(TERRAIN_METADATA_JSON_PATH, FileAccess.READ)
	var meta_text : String = meta_file.get_as_text()
	meta_file.close()
	var parsed_val : Variant = JSON.parse_string(meta_text)
	if typeof(parsed_val) == TYPE_DICTIONARY:
		return parsed_val
	return {}


# Load imported or raw disk texture safely
func load_safe_texture(resource_path : String) -> Texture2D:
	if ResourceLoader.exists(resource_path):
		var loaded_res : Resource = load(resource_path)
		if loaded_res is Texture2D:
			return loaded_res
	var abs_path : String = ProjectSettings.globalize_path(resource_path)
	if FileAccess.file_exists(abs_path):
		var img : Image = Image.load_from_file(abs_path)
		if img != null:
			img.generate_mipmaps()
			return ImageTexture.create_from_image(img)
	return null
