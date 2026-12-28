# File: godot_client/scripts/village_buildings_loader.gd
# Purpose: Production @tool loader for all finished 3D village buildings in Nadia Union.
#          Reads exact building pad coordinates and facing angles from map_blueprint_coordinates.json,
#          grounds every building cleanly on the baked terrain heightmap, applies calibrated PBR
#          and custom POM/Curved tin shaders with per-building rust variation, and builds
#          walkable runtime collisions.
#
# Completed Buildings:
#   - Building #1: Village Homestead (Hybrid: 9,668 tris | 12-Layer POM Walls + Real Curved Scalloped Roof)
#     Placed across all 11 residential pads: South Bari (B25A-B25E) & East Bari (B26A-B26F).

@tool
extends Node3D

const BLUEPRINT_COORDINATES_PATH : String = "res://data/map_blueprint_coordinates.json"
const TERRAIN_HEIGHTS_FILE_PATH : String = "res://textures/map_generated/terrain_heights_f32.bin"
const TERRAIN_GRID_COLUMNS : int = 381
const TERRAIN_GRID_ROWS : int = 231
const TERRAIN_WORLD_X_MIN : float = -190.0
const TERRAIN_WORLD_Z_MIN : float = -115.0

const HOMESTEAD_POM_MODEL_PATH : String = "res://models/buildings/village_homestead/village_homestead_pom.glb"
const HOMESTEAD_CURVED_MODEL_PATH : String = "res://models/buildings/village_homestead/village_homestead_curved.glb"
const HOMESTEAD_TEXTURE_FOLDER : String = "res://textures/buildings/village_homestead/"

const TIN_POM_SHADER_PATH : String = "res://shaders/village_corrugated_tin_pom.gdshader"
const TIN_CURVED_SHADER_PATH : String = "res://shaders/village_corrugated_tin_curved.gdshader"
const TIN_CURVED_PLUS_POM_SHADER_PATH : String = "res://shaders/village_corrugated_tin_curved_plus_pom.gdshader"
const WEATHERED_CONCRETE_SHADER_PATH : String = "res://shaders/village_weathered_concrete.gdshader"

# Blueprint IDs for all 11 residential Village Homesteads across South Bari and East Bari
const VILLAGE_HOMESTEAD_PAD_IDS : Array = [
	"B25A", "B25B", "B25C", "B25D", "B25E",
	"B26A", "B26B", "B26C", "B26D", "B26E", "B26F"
]

var cached_terrain_heights : PackedFloat32Array = PackedFloat32Array()
var homestead_material_library : Dictionary = {}
var cached_homestead_pom_scene : PackedScene = null
var cached_homestead_curved_scene : PackedScene = null


# Populate all finished buildings automatically in both the Godot Editor and live gameplay
func _ready():
	clear_existing_building_children()
	load_terrain_height_grid()
	build_homestead_material_library()
	load_building_model_scenes()
	populate_all_completed_buildings()


# Remove any stale child nodes so @tool reloads never duplicate buildings
func clear_existing_building_children():
	for child_index in range(get_child_count() - 1, -1, -1):
		var existing_child : Node = get_child(child_index)
		existing_child.queue_free()


# Load the baked 381x231 float32 terrain heightmap once into memory
func load_terrain_height_grid():
	if FileAccess.file_exists(TERRAIN_HEIGHTS_FILE_PATH) == false:
		push_warning("VillageBuildingsLoader could not find terrain heights binary: " + TERRAIN_HEIGHTS_FILE_PATH)
		return

	var height_file : FileAccess = FileAccess.open(TERRAIN_HEIGHTS_FILE_PATH, FileAccess.READ)
	if height_file == null:
		return

	var expected_byte_count : int = TERRAIN_GRID_COLUMNS * TERRAIN_GRID_ROWS * 4
	var raw_height_bytes : PackedByteArray = height_file.get_buffer(expected_byte_count)
	height_file.close()

	if raw_height_bytes.size() == expected_byte_count:
		cached_terrain_heights = raw_height_bytes.to_float32_array()


# Sample smooth bilinear terrain elevation (Y meters) at any world (X, Z) coordinate
func sample_terrain_height_at_world_xz(world_x : float, world_z : float) -> float:
	if cached_terrain_heights.is_empty():
		return 0.0

	var grid_x : float = clamp(world_x - TERRAIN_WORLD_X_MIN, 0.0, float(TERRAIN_GRID_COLUMNS - 1))
	var grid_z : float = clamp(world_z - TERRAIN_WORLD_Z_MIN, 0.0, float(TERRAIN_GRID_ROWS - 1))

	var column_left : int = int(floor(grid_x))
	var row_top : int = int(floor(grid_z))
	var column_right : int = min(column_left + 1, TERRAIN_GRID_COLUMNS - 1)
	var row_bottom : int = min(row_top + 1, TERRAIN_GRID_ROWS - 1)

	var fraction_x : float = grid_x - float(column_left)
	var fraction_z : float = grid_z - float(row_top)

	var height_top_left : float = cached_terrain_heights[row_top * TERRAIN_GRID_COLUMNS + column_left]
	var height_top_right : float = cached_terrain_heights[row_top * TERRAIN_GRID_COLUMNS + column_right]
	var height_bottom_left : float = cached_terrain_heights[row_bottom * TERRAIN_GRID_COLUMNS + column_left]
	var height_bottom_right : float = cached_terrain_heights[row_bottom * TERRAIN_GRID_COLUMNS + column_right]

	var interpolated_top : float = lerp(height_top_left, height_top_right, fraction_x)
	var interpolated_bottom : float = lerp(height_bottom_left, height_bottom_right, fraction_x)
	return lerp(interpolated_top, interpolated_bottom, fraction_z)


# Safely load a homestead PBR texture map
func load_homestead_texture(texture_filename : String) -> Texture2D:
	var full_texture_path : String = HOMESTEAD_TEXTURE_FOLDER + texture_filename
	if ResourceLoader.exists(full_texture_path) == false:
		push_warning("Missing homestead texture: " + full_texture_path)
		return null
	return load(full_texture_path) as Texture2D


# Preload the reusable GLB scenes once for fast instantiation across the village
func load_building_model_scenes():
	if ResourceLoader.exists(HOMESTEAD_POM_MODEL_PATH):
		cached_homestead_pom_scene = load(HOMESTEAD_POM_MODEL_PATH) as PackedScene
	if ResourceLoader.exists(HOMESTEAD_CURVED_MODEL_PATH):
		cached_homestead_curved_scene = load(HOMESTEAD_CURVED_MODEL_PATH) as PackedScene


# Build calibrated Hybrid Homestead PBR materials and shaders with per-house monsoon rust variation
func build_homestead_material_library():
	homestead_material_library.clear()

	var rusty_albedo_texture : Texture2D = load_homestead_texture("rusty_metal_sheet_albedo.png")
	var rusty_roughness_texture : Texture2D = load_homestead_texture("rusty_metal_sheet_roughness.png")
	var rusty_normal_texture : Texture2D = load_homestead_texture("rusty_metal_sheet_normal_gl.png")
	var rusty_height_texture : Texture2D = load_homestead_texture("rusty_metal_sheet_height.png")

	# 1. Hybrid Walls: 12-layer analytical sinusoidal POM on low-poly flat sheets (988 tris)
	var tin_pom_material : ShaderMaterial = ShaderMaterial.new()
	tin_pom_material.shader = load(TIN_POM_SHADER_PATH)
	tin_pom_material.set_shader_parameter("rusty_sheet_albedo_texture", rusty_albedo_texture)
	tin_pom_material.set_shader_parameter("rusty_sheet_roughness_texture", rusty_roughness_texture)
	tin_pom_material.set_shader_parameter("rusty_sheet_normal_texture", rusty_normal_texture)
	tin_pom_material.set_shader_parameter("wave_pitch_meters", 0.0762)
	tin_pom_material.set_shader_parameter("wave_depth_meters", 0.018)
	tin_pom_material.set_shader_parameter("texture_uv_scale", 0.65)
	tin_pom_material.set_shader_parameter("micro_normal_strength", 0.45)
	tin_pom_material.set_shader_parameter("instance_rust_variation", 1.0)
	homestead_material_library["Mat_Homestead_Tin_POM"] = tin_pom_material

	# 2. Hybrid Roof: Real 3D scalloped curved roof mesh + 36.6-deg curvature & rust-pitting POM
	var tin_curved_plus_pom_material : ShaderMaterial = ShaderMaterial.new()
	tin_curved_plus_pom_material.shader = load(TIN_CURVED_PLUS_POM_SHADER_PATH)
	tin_curved_plus_pom_material.set_shader_parameter("rusty_sheet_albedo_texture", rusty_albedo_texture)
	tin_curved_plus_pom_material.set_shader_parameter("rusty_sheet_roughness_texture", rusty_roughness_texture)
	tin_curved_plus_pom_material.set_shader_parameter("rusty_sheet_normal_texture", rusty_normal_texture)
	tin_curved_plus_pom_material.set_shader_parameter("rusty_sheet_height_texture", rusty_height_texture)
	tin_curved_plus_pom_material.set_shader_parameter("wave_pitch_meters", 0.0762)
	tin_curved_plus_pom_material.set_shader_parameter("residual_wave_pom_depth", 0.0075)
	tin_curved_plus_pom_material.set_shader_parameter("micro_rust_pom_depth", 0.0045)
	tin_curved_plus_pom_material.set_shader_parameter("analytical_slope_boost", 0.56)
	tin_curved_plus_pom_material.set_shader_parameter("texture_uv_scale", 0.65)
	tin_curved_plus_pom_material.set_shader_parameter("micro_normal_strength", 0.58)
	tin_curved_plus_pom_material.set_shader_parameter("instance_rust_variation", 1.0)
	homestead_material_library["Mat_Homestead_Tin_Curved_Geo"] = tin_curved_plus_pom_material

	# 3. Smooth Bent Corner (Kona Tin) & Ridge (Moatka) Flashings
	var tin_flashing_material : ShaderMaterial = ShaderMaterial.new()
	tin_flashing_material.shader = load(TIN_CURVED_SHADER_PATH)
	tin_flashing_material.set_shader_parameter("rusty_sheet_albedo_texture", rusty_albedo_texture)
	tin_flashing_material.set_shader_parameter("rusty_sheet_roughness_texture", rusty_roughness_texture)
	tin_flashing_material.set_shader_parameter("rusty_sheet_normal_texture", rusty_normal_texture)
	tin_flashing_material.set_shader_parameter("enable_wave_trough_ao", false)
	tin_flashing_material.set_shader_parameter("texture_uv_scale", 0.65)
	tin_flashing_material.set_shader_parameter("micro_normal_strength", 0.45)
	tin_flashing_material.set_shader_parameter("instance_rust_variation", 1.0)
	homestead_material_library["Mat_Homestead_Tin_Flashing"] = tin_flashing_material

	# 4. Weathered Concrete Veranda Slab & Entry Step
	var concrete_material : ShaderMaterial = ShaderMaterial.new()
	concrete_material.shader = load(WEATHERED_CONCRETE_SHADER_PATH)
	concrete_material.set_shader_parameter("concrete_albedo_texture", load_homestead_texture("concrete_floor_albedo.png"))
	concrete_material.set_shader_parameter("concrete_roughness_texture", load_homestead_texture("concrete_floor_roughness.png"))
	concrete_material.set_shader_parameter("concrete_normal_texture", load_homestead_texture("concrete_floor_normal_gl.png"))
	concrete_material.set_shader_parameter("texture_uv_scale", 0.55)
	concrete_material.set_shader_parameter("normal_strength", 0.90)
	homestead_material_library["Mat_Homestead_Weathered_Concrete"] = concrete_material

	# 5. Red Clay Brick Plinth (with Deep Parallax mortar joints)
	var red_brick_material : StandardMaterial3D = StandardMaterial3D.new()
	red_brick_material.albedo_texture = load_homestead_texture("red_brick_albedo.png")
	red_brick_material.roughness = 1.0
	red_brick_material.roughness_texture = load_homestead_texture("red_brick_roughness.png")
	red_brick_material.normal_enabled = true
	red_brick_material.normal_texture = load_homestead_texture("red_brick_normal_gl.png")
	red_brick_material.normal_scale = 1.0
	red_brick_material.heightmap_enabled = true
	red_brick_material.heightmap_texture = load_homestead_texture("red_brick_height.png")
	red_brick_material.heightmap_scale = 2.4
	red_brick_material.heightmap_deep_parallax = true
	red_brick_material.heightmap_min_layers = 4
	red_brick_material.heightmap_max_layers = 12
	red_brick_material.heightmap_flip_texture = true
	red_brick_material.uv1_scale = Vector3(0.72, 0.84, 1.0)
	homestead_material_library["Mat_Homestead_Red_Brick"] = red_brick_material

	# 6. Door & Window Shutter Planks
	var wood_planks_material : StandardMaterial3D = StandardMaterial3D.new()
	wood_planks_material.albedo_texture = load_homestead_texture("wood_shutter_albedo.png")
	wood_planks_material.roughness = 1.0
	wood_planks_material.roughness_texture = load_homestead_texture("wood_shutter_roughness.png")
	wood_planks_material.normal_enabled = true
	wood_planks_material.normal_texture = load_homestead_texture("wood_shutter_normal_gl.png")
	wood_planks_material.normal_scale = 0.88
	wood_planks_material.heightmap_enabled = true
	wood_planks_material.heightmap_texture = load_homestead_texture("wood_shutter_height.png")
	wood_planks_material.heightmap_scale = 1.4
	wood_planks_material.heightmap_flip_texture = true
	wood_planks_material.uv1_scale = Vector3(1.0, 1.0, 1.0)
	homestead_material_library["Mat_Homestead_Wood_Planks"] = wood_planks_material

	# 7. Structural Hardwood Beams, Posts, Frames & Kathamo
	var wood_timber_material : StandardMaterial3D = StandardMaterial3D.new()
	wood_timber_material.albedo_texture = load_homestead_texture("wood_planks_albedo.png")
	wood_timber_material.roughness = 1.0
	wood_timber_material.roughness_texture = load_homestead_texture("wood_planks_roughness.png")
	wood_timber_material.normal_enabled = true
	wood_timber_material.normal_texture = load_homestead_texture("wood_planks_normal_gl.png")
	wood_timber_material.normal_scale = 0.88
	wood_timber_material.heightmap_enabled = true
	wood_timber_material.heightmap_texture = load_homestead_texture("wood_planks_height.png")
	wood_timber_material.heightmap_scale = 1.4
	wood_timber_material.heightmap_flip_texture = true
	wood_timber_material.uv1_scale = Vector3(0.55, 0.70, 1.0)
	homestead_material_library["Mat_Homestead_Wood_Timber"] = wood_timber_material

	# 8. Custom Forged Iron Hinge Straps & Sliding Bolt Hardware Trim
	var hardware_trim_material : StandardMaterial3D = StandardMaterial3D.new()
	hardware_trim_material.albedo_texture = load_homestead_texture("homestead_hardware_trim_albedo.png")
	hardware_trim_material.ao_enabled = true
	hardware_trim_material.ao_texture = load_homestead_texture("homestead_hardware_trim_ao.png")
	hardware_trim_material.ao_light_affect = 0.55
	hardware_trim_material.metallic = 1.0
	hardware_trim_material.metallic_texture = load_homestead_texture("homestead_hardware_trim_metallic.png")
	hardware_trim_material.roughness = 1.0
	hardware_trim_material.roughness_texture = load_homestead_texture("homestead_hardware_trim_roughness.png")
	hardware_trim_material.normal_enabled = true
	hardware_trim_material.normal_texture = load_homestead_texture("homestead_hardware_trim_normal_gl.png")
	hardware_trim_material.normal_scale = 1.15
	hardware_trim_material.heightmap_enabled = true
	hardware_trim_material.heightmap_texture = load_homestead_texture("homestead_hardware_trim_height.png")
	hardware_trim_material.heightmap_scale = 1.1
	hardware_trim_material.heightmap_flip_texture = true
	hardware_trim_material.uv1_scale = Vector3(1.0, 1.0, 1.0)
	homestead_material_library["Mat_Homestead_Hardware_Trim"] = hardware_trim_material

	# 9. Hammered Dark Iron Window Security Grills
	var dark_iron_material : StandardMaterial3D = StandardMaterial3D.new()
	dark_iron_material.albedo_texture = load_homestead_texture("homestead_forged_iron_albedo.png")
	dark_iron_material.ao_enabled = true
	dark_iron_material.ao_texture = load_homestead_texture("homestead_forged_iron_ao.png")
	dark_iron_material.ao_light_affect = 0.55
	dark_iron_material.metallic = 1.0
	dark_iron_material.metallic_texture = load_homestead_texture("homestead_forged_iron_metallic.png")
	dark_iron_material.roughness = 1.0
	dark_iron_material.roughness_texture = load_homestead_texture("homestead_forged_iron_roughness.png")
	dark_iron_material.normal_enabled = true
	dark_iron_material.normal_texture = load_homestead_texture("homestead_forged_iron_normal_gl.png")
	dark_iron_material.normal_scale = 0.95
	dark_iron_material.uv1_scale = Vector3(2.2, 2.2, 2.2)
	homestead_material_library["Mat_Homestead_Dark_Iron"] = dark_iron_material

	# 10. Smooth Forged Iron Door Pull-Ring (Kora), Hasp & Turned Hinge Barrels
	var forged_steel_smooth_material : StandardMaterial3D = StandardMaterial3D.new()
	forged_steel_smooth_material.albedo_texture = load_homestead_texture("homestead_forged_iron_albedo.png")
	forged_steel_smooth_material.albedo_color = Color(0.62, 0.62, 0.62, 1.0)
	forged_steel_smooth_material.metallic = 1.0
	forged_steel_smooth_material.metallic_texture = load_homestead_texture("homestead_forged_iron_metallic.png")
	forged_steel_smooth_material.roughness = 1.0
	forged_steel_smooth_material.roughness_texture = load_homestead_texture("homestead_forged_iron_roughness.png")
	forged_steel_smooth_material.normal_enabled = true
	forged_steel_smooth_material.normal_texture = load_homestead_texture("homestead_forged_iron_normal_gl.png")
	forged_steel_smooth_material.normal_scale = 0.38
	forged_steel_smooth_material.uv1_scale = Vector3(1.6, 1.6, 1.6)
	homestead_material_library["Mat_Homestead_Forged_Steel_Smooth"] = forged_steel_smooth_material

	# 11. Matte Dark Window Interior Backdrop (double-sided so open windows never see through)
	var interior_dark_material : StandardMaterial3D = StandardMaterial3D.new()
	interior_dark_material.albedo_color = Color(0.025, 0.022, 0.020, 1.0)
	interior_dark_material.roughness = 0.98
	interior_dark_material.metallic = 0.0
	interior_dark_material.cull_mode = BaseMaterial3D.CULL_DISABLED
	homestead_material_library["Mat_Homestead_Interior_Dark"] = interior_dark_material


# Read map_blueprint_coordinates.json and spawn all completed building types onto their exact pads
func populate_all_completed_buildings():
	if FileAccess.file_exists(BLUEPRINT_COORDINATES_PATH) == false:
		push_warning("Missing blueprint coordinates JSON: " + BLUEPRINT_COORDINATES_PATH)
		return

	var blueprint_file : FileAccess = FileAccess.open(BLUEPRINT_COORDINATES_PATH, FileAccess.READ)
	var blueprint_text : String = blueprint_file.get_as_text()
	blueprint_file.close()

	var parsed_blueprint : Variant = JSON.parse_string(blueprint_text)
	if typeof(parsed_blueprint) != TYPE_DICTIONARY:
		return

	var blueprint_dictionary : Dictionary = parsed_blueprint
	var building_entries : Array = blueprint_dictionary.get("buildings", [])

	var homestead_folder : Node3D = Node3D.new()
	homestead_folder.name = "VillageHomesteads_Hybrid"
	add_child(homestead_folder)

	for building_entry in building_entries:
		var building_id : String = String(building_entry.get("id", ""))
		if VILLAGE_HOMESTEAD_PAD_IDS.has(building_id):
			var world_x : float = float(building_entry.get("x", 0.0))
			var world_z : float = float(building_entry.get("z", 0.0))
			# Blueprint rotation convention converts directly to Godot Y-yaw via negation
			var godot_yaw_degrees : float = -float(building_entry.get("rot", 0.0))
			spawn_hybrid_village_homestead(homestead_folder, building_id, world_x, world_z, godot_yaw_degrees)


# Instantiate one Hybrid Village Homestead (POM walls + Real Curved Scalloped Roof) on a blueprint pad
func spawn_hybrid_village_homestead(
	parent_folder : Node3D,
	building_id : String,
	world_x : float,
	world_z : float,
	godot_yaw_degrees : float
):
	if cached_homestead_pom_scene == null or cached_homestead_curved_scene == null:
		return

	# Ground on the lowest corner across the plinth footprint so the 7cm brick skirt never floats
	var center_ground_y : float = sample_terrain_height_at_world_xz(world_x, world_z)
	var corner_north_east_y : float = sample_terrain_height_at_world_xz(world_x + 3.5, world_z - 3.5)
	var corner_north_west_y : float = sample_terrain_height_at_world_xz(world_x - 3.5, world_z - 3.5)
	var corner_south_east_y : float = sample_terrain_height_at_world_xz(world_x + 3.5, world_z + 3.5)
	var corner_south_west_y : float = sample_terrain_height_at_world_xz(world_x - 3.5, world_z + 3.5)
	var grounded_elevation_y : float = min(
		center_ground_y,
		min(min(corner_north_east_y, corner_north_west_y), min(corner_south_east_y, corner_south_west_y))
	) + 0.03

	var homestead_root : Node3D = Node3D.new()
	homestead_root.name = "VillageHomestead_" + building_id
	homestead_root.position = Vector3(world_x, grounded_elevation_y, world_z)
	homestead_root.rotation = Vector3(0.0, deg_to_rad(godot_yaw_degrees), 0.0)
	parent_folder.add_child(homestead_root)

	# Assemble Hybrid model: POM low-poly walls/framing + Real Curved scalloped roof
	var hybrid_model : Node = cached_homestead_pom_scene.instantiate()
	var flat_roof_node : Node = hybrid_model.get_node_or_null("Roof_Shade")
	if flat_roof_node != null:
		hybrid_model.remove_child(flat_roof_node)
		flat_roof_node.queue_free()

	var curved_donor_instance : Node = cached_homestead_curved_scene.instantiate()
	var curved_roof_node : Node = curved_donor_instance.get_node_or_null("Roof_Shade_NoPOM")
	if curved_roof_node != null:
		curved_donor_instance.remove_child(curved_roof_node)
		curved_roof_node.owner = null
		hybrid_model.add_child(curved_roof_node)
	curved_donor_instance.queue_free()

	homestead_root.add_child(hybrid_model)
	apply_hybrid_materials_recursively(hybrid_model)

	# Build lightweight walkable gameplay collisions during runtime (skipped in editor viewport)
	if Engine.is_editor_hint() == false:
		attach_homestead_gameplay_collisions(homestead_root)


# Assign calibrated POM, Curved+POM, and PBR materials cleanly across every surface
func apply_hybrid_materials_recursively(current_node : Node):
	if current_node is MeshInstance3D:
		var mesh_instance : MeshInstance3D = current_node
		var mesh_resource : Mesh = mesh_instance.mesh
		if mesh_resource != null:
			var uses_thin_tin_sheet : bool = false
			var surface_count : int = mesh_resource.get_surface_count()
			var is_smooth_flashing_mesh : bool = (
				mesh_instance.name.contains("Corner_Flashings")
				or mesh_instance.name.contains("Ridge_And_Flashings")
			)
			for surface_index in range(surface_count):
				var original_material : Material = mesh_resource.surface_get_material(surface_index)
				if original_material == null:
					continue
				var slot_material_name : String = original_material.resource_name
				var matched_material : Material = null

				if is_smooth_flashing_mesh == true and slot_material_name.begins_with("Mat_Homestead_Tin"):
					matched_material = homestead_material_library["Mat_Homestead_Tin_Flashing"]
				else:
					matched_material = find_matching_library_material(slot_material_name)

				if matched_material != null:
					mesh_instance.set_surface_override_material(surface_index, matched_material)
				if slot_material_name.begins_with("Mat_Homestead_Tin"):
					uses_thin_tin_sheet = true

			# Thin tin sheets cast double-sided shadows to prevent sunlight bleeding into verandas
			if uses_thin_tin_sheet == true:
				mesh_instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_DOUBLE_SIDED
			else:
				mesh_instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON

	for child_node in current_node.get_children():
		apply_hybrid_materials_recursively(child_node)


# Match glTF material names cleanly even if Blender appends numeric suffixes
func find_matching_library_material(slot_material_name : String) -> Material:
	if homestead_material_library.has(slot_material_name):
		return homestead_material_library[slot_material_name]

	for known_material_name in homestead_material_library.keys():
		if slot_material_name.begins_with(known_material_name):
			return homestead_material_library[known_material_name]

	return null


# Add clean StaticBody3D box collisions for walkable veranda, front step, core house walls, and posts
func attach_homestead_gameplay_collisions(homestead_root : Node3D):
	var collision_body : StaticBody3D = StaticBody3D.new()
	collision_body.name = "HomesteadStaticCollision"
	homestead_root.add_child(collision_body)

	# 1. Plinth & walkable concrete veranda slab (8.33m x 0.44m x 5.83m)
	add_box_collider(collision_body, "VerandaPlinthCollider", Vector3(8.33, 0.44, 5.83), Vector3(0.0, 0.22, 0.0))

	# 2. Walkable concrete front entry step (2.06m x 0.225m x 0.46m)
	add_box_collider(collision_body, "FrontStepCollider", Vector3(2.06, 0.225, 0.46), Vector3(0.0, 0.1125, 3.145))

	# 3. Enclosed main house body behind veranda (7.86m x 3.80m x 4.06m centered at local Z=-0.70m)
	add_box_collider(collision_body, "MainHouseBodyCollider", Vector3(7.86, 3.80, 4.06), Vector3(0.0, 2.34, -0.70))

	# 4. Four hand-hewn veranda posts along front slab edge (local Z=+2.73m)
	var veranda_post_x_positions : Array = [-3.84, -1.24, 1.24, 3.84]
	for post_index in range(veranda_post_x_positions.size()):
		var post_x : float = float(veranda_post_x_positions[post_index])
		add_box_collider(
			collision_body,
			"VerandaPostCollider_" + str(post_index + 1),
			Vector3(0.14, 2.0, 0.14),
			Vector3(post_x, 1.44, 2.73)
		)


# Small helper to attach one BoxShape3D collider to a StaticBody3D
func add_box_collider(
	static_body : StaticBody3D,
	collider_name : String,
	box_size : Vector3,
	local_center : Vector3
):
	var box_shape : BoxShape3D = BoxShape3D.new()
	box_shape.size = box_size
	var collision_shape : CollisionShape3D = CollisionShape3D.new()
	collision_shape.name = collider_name
	collision_shape.shape = box_shape
	collision_shape.position = local_center
	static_body.add_child(collision_shape)
