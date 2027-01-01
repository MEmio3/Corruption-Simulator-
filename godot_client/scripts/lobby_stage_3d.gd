# File: godot_client/scripts/lobby_stage_3d.gd
# Purpose: Dedicated 3D Circular Fenced Grassy Waiting Yard (LobbyStage3D.tscn).
#          Reuses the EXACT same real village rendering stack as Village_Map_corruption.tscn:
#          - Exact village_terrain_material.tres ground shader
#          - Exact 3-band village_grass.gdshader + dense_short_turf_lod0/1/2.res + TAA + footstep bend
#          - Exact VillageTreeBatches palms, broadleaf mango trees, bamboo stands & hedgerow shrubs
#          - Exact Phase 2 Bengal village sky, afternoon sun, volumetric fog & Dawson Oaks film grading
#          - Players spawn inside a circular bamboo fence with random 3D clay characters & floating Names
#          - Top-Left: LEAVE + Room Code & Copy | Top-Right: Elapsed Timer & X/5 | Bottom-Center: Host START
class_name LobbyStage3D
extends Node3D

const VillageTreeBatches = preload("res://scripts/village_tree_batches.gd")

const VILLAGE_SCENE_PATH : String = "res://scenes/Village_Map_corruption.tscn"
const SKY_MATERIAL_PATH : String = "res://materials/bengal_village_sky_material.tres"
const TERRAIN_MATERIAL_PATH : String = "res://materials/village_terrain_material.tres"
const FILM_GRADE_MATERIAL_PATH : String = "res://materials/dawson_oaks_grade_material.tres"
const GRASS_MESH_PATH : String = "res://meshes/dense_short_turf_lod%d.res"
const GRASS_MATERIAL_PATH : String = "res://materials/village_dense_short_grass_lod%d.tres"

# Exact 3-band LOD tile specs from village_grass_field_loader.gd!
const GRASS_TILES_PER_SIDE : int = 5
const GRASS_TILE_WIDTHS : Array = [3.0, 8.0, 20.0]
const GRASS_GRID_COUNTS : Array = [8, 9, 12]
const GRASS_FADES : Array = [
	Vector4(-2.0, -1.0, 2.9, 5.95),
	Vector4(2.7, 5.7, 9.0, 15.95),
	Vector4(8.5, 15.2, 26.0, 39.95),
]
const GRASS_WORLD_SIZE : Vector2 = Vector2(380.0, 230.0)
const NO_PLAYER_POS : Vector3 = Vector3(0.0, -1000.0, 0.0)

# Exact bamboo cluster stem offsets from village_trees_loader.gd
const BAMBOO_STAND_OFFSETS : Array = [
	Vector3(0.02, -0.05, 1.05), Vector3(-0.36, 0.25, 0.95),
	Vector3(0.48, 0.13, 0.83), Vector3(0.10, 0.51, 0.89),
	Vector3(-0.32, -0.48, 0.74), Vector3(0.38, -0.43, 1.02),
	Vector3(-0.75, -0.14, 0.83), Vector3(-0.22, 0.86, 0.91),
]

const REQUIRED_PLAYER_COUNT : int = 5
const FENCE_RADIUS_METERS : float = 5.45
const WALK_LIMIT_RADIUS_METERS : float = 4.35
const LOCAL_WALK_SPEED_MPS : float = 2.05
const LOCAL_RUN_SPEED_MPS : float = 3.55
const PLAYER_SEPARATION_METERS : float = 0.95

const COLOR_PINK : Color = Color("#ff2474")
const COLOR_GREEN : Color = Color("#22a853")
const COLOR_DISABLED_GREY : Color = Color("#595666")

const RANDOM_CLAY_MODEL_KEYS : Array[String] = [
	"Villager01",
	"Villager02",
	"Villager03",
	"Builder",
	"Chairman",
	"Police",
	"Reporter",
	"Wholesaler",
]

const CIRCLE_SPAWN_POSITIONS : Array[Vector3] = [
	Vector3( 0.00, 0.0,  1.25),
	Vector3(-2.15, 0.0,  0.45),
	Vector3( 2.15, 0.0,  0.45),
	Vector3(-1.55, 0.0, -1.65),
	Vector3( 1.55, 0.0, -1.65),
]

var stage_camera : Camera3D = null
var ui_layer : CanvasLayer = null
var hud_root : Control = null
var loading_overlay : Control = null
var loading_bar_fill : ColorRect = null
var loading_role_label : Label = null
var loading_faction_label : Label = null
var loading_status_label : Label = null

var display_font : Font = null
var wait_timer_label : Label = null
var player_count_label : Label = null
var copy_button_label : Label = null
var host_start_button : MenuPopButton = null
var guest_waiting_label : Label = null
var status_toast_label : Label = null

var grass_ring_containers : Array[Node3D] = []
var grass_ring_materials : Array[ShaderMaterial] = []
var grass_foot_trail : Vector3 = NO_PLAYER_POS
var cached_meadow_field_texture : ImageTexture = null
var cached_zero_mask_texture : ImageTexture = null

var cached_clay_scenes : Dictionary = {}
var assigned_random_looks : Dictionary = {}
var spawned_circle_players : Dictionary = {}

var local_player_animator : ClayCharacterAnimator = null
var elapsed_wait_seconds : float = 0.0
var roster_poll_timer : float = 0.0
var latest_player_count : int = 0
var is_start_request_busy : bool = false

var is_loading_village_scene : bool = false
var loading_reveal_timer : float = 0.0
var loading_bar_progress : float = 0.0

# Demo Showcase 10-second waiting yard controller (NPC bots join MySQL & roam inside the circle!)
var is_demo_mode : bool = false
var demo_countdown_seconds : float = 10.0
var demo_bot_next_index : int = 0
var demo_bot_join_busy : bool = false
var demo_npc_wander : Dictionary = {}


func _get_game_session() -> Node:
	return get_node_or_null("/root/GameSession")


func _ready():
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	randomize()
	display_font = load("res://ui/fonts/LilitaOne.ttf") as Font

	_enable_village_antialiasing()
	_preload_all_clay_character_models()
	_generate_flat_village_meadow_field()
	_build_exact_village_lighting_and_sky()
	_build_exact_village_terrain_and_real_grass()
	_build_real_village_trees_palms_and_shrubs()
	_build_circular_bamboo_fence()
	_build_camera_framing_circle()
	_build_village_film_grade_layer()
	_build_minimal_circle_hud()
	_build_loading_screen_overlay()
	_align_grass_bands_to_camera()

	var game_session : Node = _get_game_session()
	if game_session != null and bool(game_session.get("is_demo_showcase_session")):
		is_demo_mode = true
		demo_countdown_seconds = 10.0
		demo_bot_next_index = 0
		if status_toast_label != null:
			status_toast_label.text = "DEMO SHOWCASE · Players joining waiting yard (10s)..."
	if game_session != null and game_session.api_client != null:
		var initial_roster : Array = game_session.api_client.latest_roster_list
		if initial_roster.size() == 0 and game_session.api_client.current_user_id > 0:
			initial_roster = [
				{
					"user_id": game_session.api_client.current_user_id,
					"display_name": game_session.api_client.current_display_name,
				}
			]
		sync_circle_players_from_roster(initial_roster)
		if game_session.api_client.current_match_id > 0:
			_poll_live_room_roster()


# Enable the exact same TAA setting used by VillageLightingController so fine grass blades never jitter!
func _enable_village_antialiasing():
	var vp : Viewport = get_viewport()
	if vp != null:
		vp.msaa_3d = Viewport.MSAA_DISABLED
		if RenderingServer.get_current_rendering_method() == "forward_plus":
			vp.use_taa = true
			vp.screen_space_aa = Viewport.SCREEN_SPACE_AA_DISABLED
		else:
			vp.use_taa = false
			vp.screen_space_aa = Viewport.SCREEN_SPACE_AA_FXAA


func _preload_all_clay_character_models():
	for model_key in RANDOM_CLAY_MODEL_KEYS:
		var model_path : String = "res://models/characters/" + model_key + ".glb"
		if ResourceLoader.exists(model_path):
			cached_clay_scenes[model_key] = load(model_path) as PackedScene


# Generate a smooth flat meadow_field RGBA8 texture matching village_grass.gdshader & village_terrain.gdshader!
# R = elevation (0.3125 -> Y = 0.0m), G = lush coverage, B = cool/warm green patch tone, A = blade height/lean.
func _generate_flat_village_meadow_field():
	var tex_w : int = 128
	var tex_h : int = 96
	var field_img : Image = Image.create(tex_w, tex_h, false, Image.FORMAT_RGBA8)
	var flat_r : float = 1.0 / 3.2  # Matches village_grass.gdshader: elevation = field.r * 3.2 - 1.0 -> 0.0

	for py in range(tex_h):
		var v_norm : float = float(py) / float(tex_h - 1)
		var world_z : float = (v_norm - 0.5) * GRASS_WORLD_SIZE.y
		for px in range(tex_w):
			var u_norm : float = float(px) / float(tex_w - 1)
			var world_x : float = (u_norm - 0.5) * GRASS_WORLD_SIZE.x
			var dist_center : float = Vector2(world_x, world_z).length()

			# Lush, soft turf inside the circular fence (so sandals stay clean) and full meadow outside!
			var inner_blend : float = clampf((dist_center - 3.6) / 2.2, 0.0, 1.0)
			var grass_coverage : float = lerpf(0.68, 0.98, inner_blend)

			# Natural organic cool-emerald to sunlit-olive meadow patches
			var wave_a : float = sin(world_x * 0.085 + cos(world_z * 0.072) * 1.4)
			var wave_b : float = cos(world_z * 0.110 - sin(world_x * 0.064) * 1.2)
			var warmth_tone : float = clampf(0.36 + 0.18 * wave_a + 0.11 * wave_b, 0.14, 0.66)

			# Organic blade height & wind-lean variation
			var height_wave : float = sin(world_x * 0.14 - world_z * 0.12) * 0.18 + cos(world_x * 0.06 + world_z * 0.09) * 0.12
			var blade_height_val : float = clampf(0.56 + height_wave, 0.30, 0.85)
			if dist_center < 4.8:
				blade_height_val = blade_height_val * 0.72

			field_img.set_pixel(px, py, Color(flat_r, grass_coverage, warmth_tone, blade_height_val))

	cached_meadow_field_texture = ImageTexture.create_from_image(field_img)

	var blank_img : Image = Image.create(4, 4, false, Image.FORMAT_RGBA8)
	blank_img.fill(Color(0.0, 0.0, 0.0, 1.0))
	cached_zero_mask_texture = ImageTexture.create_from_image(blank_img)


# ==============================================================================
# 1. EXACT SAME VILLAGE LIGHTING, VOLUMETRIC FOG & BENGAL SKY
# ==============================================================================
func _build_exact_village_lighting_and_sky():
	var world_env_node : WorldEnvironment = WorldEnvironment.new()
	world_env_node.name = "VillageMatchedEnvironment"

	var env : Environment = Environment.new()
	var sky : Sky = Sky.new()
	var base_sky_mat : ShaderMaterial = load(SKY_MATERIAL_PATH) as ShaderMaterial
	if base_sky_mat != null:
		var sky_mat : ShaderMaterial = base_sky_mat.duplicate() as ShaderMaterial
		sky_mat.set_shader_parameter("sky_top_color", Color("#876D66"))
		sky_mat.set_shader_parameter("sky_mid_color", Color("#C49988"))
		sky_mat.set_shader_parameter("sky_horizon_color", Color("#EABC95"))
		sky_mat.set_shader_parameter("ground_horizon_color", Color("#C4A088"))
		sky_mat.set_shader_parameter("sun_disc_color", Color("#FFF3DE"))
		sky_mat.set_shader_parameter("sun_glow_color", Color("#F8C894"))
		sky_mat.set_shader_parameter("cloud_lit_color", Color("#FFF0DC"))
		sky_mat.set_shader_parameter("cloud_shadow_color", Color("#987C76"))
		sky_mat.set_shader_parameter("cloud_coverage", 0.48)
		sky.sky_material = sky_mat

	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_color = Color("#C2AEA0")
	env.ambient_light_sky_contribution = 0.72
	env.ambient_light_energy = 0.75
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY

	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_exposure = 1.05
	env.tonemap_white = 6.0

	env.ssao_enabled = true
	env.ssao_radius = 0.78
	env.ssao_intensity = 1.18
	env.ssao_power = 1.23
	env.ssao_sharpness = 0.76
	env.ssao_detail = 0.36
	env.ssao_light_affect = 0.09

	env.glow_enabled = true
	env.glow_intensity = 0.38
	env.glow_strength = 0.8
	env.glow_bloom = 0.09
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_SOFTLIGHT
	env.glow_hdr_threshold = 0.94

	# Exact Phase 2 Village depth fog + true 3D volumetric haze!
	env.fog_enabled = true
	env.fog_mode = Environment.FOG_MODE_DEPTH
	env.fog_depth_begin = 11.0
	env.fog_depth_end = 215.0
	env.fog_depth_curve = 0.86
	env.fog_density = 0.53
	env.fog_light_color = Color("#E0C4AE")
	env.fog_sun_scatter = 0.42
	env.fog_sky_affect = 0.06

	env.volumetric_fog_enabled = true
	env.volumetric_fog_density = 0.0025
	env.volumetric_fog_albedo = Color("#E6BEAA")
	env.volumetric_fog_emission = Color("#342420")
	env.volumetric_fog_emission_energy = 0.04
	env.volumetric_fog_length = 210.0
	env.volumetric_fog_sky_affect = 0.0
	env.volumetric_fog_gi_inject = 0.75
	env.volumetric_fog_anisotropy = 0.65
	env.volumetric_fog_detail_spread = 2.4
	env.volumetric_fog_ambient_inject = 0.38

	env.adjustment_enabled = true
	env.adjustment_brightness = 1.02
	env.adjustment_contrast = 0.98
	env.adjustment_saturation = 0.90

	world_env_node.environment = env
	add_child(world_env_node)

	# Exact Phase 2 Village Afternoon Sun
	var sun_light : DirectionalLight3D = DirectionalLight3D.new()
	sun_light.name = "VillageAfternoonSun"
	sun_light.rotation_degrees = Vector3(-22.0, -52.0, 0.0)
	sun_light.light_color = Color("#F8D5AC")
	sun_light.light_energy = 1.42
	sun_light.light_volumetric_fog_energy = 2.0
	sun_light.shadow_enabled = true
	sun_light.shadow_blur = 2.0
	sun_light.shadow_opacity = 0.72
	sun_light.directional_shadow_max_distance = 120.0
	sun_light.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	add_child(sun_light)


# Exact Dawson Oaks editorial film grading overlay from Village_Map_corruption.tscn!
func _build_village_film_grade_layer():
	var grade_mat : ShaderMaterial = load(FILM_GRADE_MATERIAL_PATH) as ShaderMaterial
	if grade_mat == null:
		return
	var grade_layer : CanvasLayer = CanvasLayer.new()
	grade_layer.name = "VillageFilmGradeLayer"
	grade_layer.layer = 5
	add_child(grade_layer)

	var grade_rect : ColorRect = ColorRect.new()
	grade_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	grade_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	grade_rect.material = grade_mat
	grade_layer.add_child(grade_rect)


# ==============================================================================
# 2. EXACT REAL GAME TERRAIN SHADER + 3-BAND VILLAGE GRASS LOADER!
# ==============================================================================
func _build_exact_village_terrain_and_real_grass():
	var meadow_root : Node3D = Node3D.new()
	meadow_root.name = "ExactVillageMeadowWorld"
	add_child(meadow_root)

	# Ground plane using the EXACT village_terrain_material.tres shader!
	var ground_mesh_instance : MeshInstance3D = MeshInstance3D.new()
	ground_mesh_instance.name = "VillageMeadowGround"
	var ground_plane : PlaneMesh = PlaneMesh.new()
	ground_plane.size = Vector2(360.0, 220.0)
	ground_plane.subdivide_width = 24
	ground_plane.subdivide_depth = 24
	ground_mesh_instance.mesh = ground_plane

	var base_terrain_mat : ShaderMaterial = load(TERRAIN_MATERIAL_PATH) as ShaderMaterial
	if base_terrain_mat != null:
		var terrain_mat : ShaderMaterial = base_terrain_mat.duplicate() as ShaderMaterial
		terrain_mat.set_shader_parameter("meadow_field", cached_meadow_field_texture)
		terrain_mat.set_shader_parameter("road_wear", cached_zero_mask_texture)
		terrain_mat.set_shader_parameter("plant_shade", cached_zero_mask_texture)
		ground_mesh_instance.material_override = terrain_mat
	meadow_root.add_child(ground_mesh_instance)

	# Exact 3-band tiled MultiMesh village grass from village_grass_field_loader.gd!
	grass_ring_containers.clear()
	grass_ring_materials.clear()
	for level in range(3):
		var blade_mesh : Mesh = load(GRASS_MESH_PATH % level) as Mesh
		var template_mat : ShaderMaterial = load(GRASS_MATERIAL_PATH % level) as ShaderMaterial
		if blade_mesh == null or template_mat == null:
			continue
		var band_mat : ShaderMaterial = template_mat.duplicate() as ShaderMaterial
		var tile_width : float = GRASS_TILE_WIDTHS[level]
		var grid_count : int = GRASS_GRID_COUNTS[level]
		var spacing : float = tile_width / float(grid_count)
		band_mat.set_shader_parameter("meadow_field", cached_meadow_field_texture)
		band_mat.set_shader_parameter("patch_size", spacing)
		band_mat.set_shader_parameter("fade_distances", GRASS_FADES[level])

		var patch_grid : MultiMesh = _create_village_grass_patch_grid(blade_mesh, grid_count, spacing)
		var band_container : Node3D = _create_village_grass_tile_container(level, patch_grid, band_mat, tile_width)
		meadow_root.add_child(band_container)
		grass_ring_containers.append(band_container)
		grass_ring_materials.append(band_mat)


func _create_village_grass_patch_grid(mesh : Mesh, count : int, spacing : float) -> MultiMesh:
	var grid : MultiMesh = MultiMesh.new()
	grid.transform_format = MultiMesh.TRANSFORM_3D
	grid.use_custom_data = true
	grid.mesh = mesh
	grid.instance_count = count * count
	var rng : RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 1024 + count
	for row in range(count):
		for column in range(count):
			var idx : int = row * count + column
			var center : Vector3 = Vector3(column + 0.5, 0.0, row + 0.5) * spacing
			var rot_angle : float = rng.randi_range(0, 3) * PI * 0.5
			grid.set_instance_transform(idx, Transform3D(Basis.IDENTITY, center))
			grid.set_instance_custom_data(idx, Color(cos(rot_angle), sin(rot_angle), rng.randf(), rng.randf()))
	return grid


func _create_village_grass_tile_container(level : int, grid : MultiMesh, material : ShaderMaterial, width : float) -> Node3D:
	var container : Node3D = Node3D.new()
	container.name = "VillageGrassBand_" + str(level)
	var bounds : AABB = AABB(Vector3(-0.75, -0.6, -0.75), Vector3(width + 1.5, 3.6, width + 1.5))
	for row in range(GRASS_TILES_PER_SIDE):
		for column in range(GRASS_TILES_PER_SIDE):
			var tile : MultiMeshInstance3D = MultiMeshInstance3D.new()
			tile.name = "Patch_%d_%d" % [column, row]
			tile.position = Vector3(column * width, 0.0, row * width)
			tile.multimesh = grid
			tile.material_override = material
			tile.custom_aabb = bounds
			tile.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			container.add_child(tile)
	return container


func _align_grass_bands_to_camera():
	if stage_camera == null:
		return
	var eye : Vector3 = stage_camera.global_position
	for level in range(grass_ring_containers.size()):
		var container : Node3D = grass_ring_containers[level]
		var width : float = GRASS_TILE_WIDTHS[level]
		var corner_x : float = (floorf(eye.x / width) - 2.0) * width
		var corner_z : float = (floorf(eye.z / width) - 2.0) * width
		var corner : Vector3 = Vector3(corner_x, 0.0, corner_z)
		if container.position != corner:
			container.position = corner


# ==============================================================================
# 3. REAL VILLAGE TREES, COCONUT PALMS, BAMBOO STANDS & SHRUBS (VillageTreeBatches!)
# ==============================================================================
func _build_real_village_trees_palms_and_shrubs():
	var foliage_root : Node3D = Node3D.new()
	foliage_root.name = "VillageGroveBackdrop"
	add_child(foliage_root)

	var batches : VillageTreeBatches = VillageTreeBatches.new()
	var rng : RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 40701

	# Curated nearby hero trees framing the left & right wings while keeping the central sky view vast & open!
	var hero_trees : Array = [
		{"model": "coconut_palm_a", "x": -11.5, "z":  -6.8, "scale": 1.08, "yaw": 25.0},
		{"model": "coconut_palm_b", "x": -14.2, "z":  -3.2, "scale": 0.96, "yaw": 118.0},
		{"model": "broadleaf_a",    "x": -16.0, "z": -12.5, "scale": 1.05, "yaw": 48.0},
		{"model": "betel_palm",     "x":  -9.8, "z": -11.5, "scale": 1.02, "yaw": 74.0},
		{"model": "coconut_palm_a", "x":  11.8, "z":  -7.2, "scale": 1.12, "yaw": 210.0},
		{"model": "betel_palm",     "x":  13.6, "z":  -3.4, "scale": 0.98, "yaw": 152.0},
		{"model": "broadleaf_b",    "x":  16.5, "z": -13.0, "scale": 1.08, "yaw": 295.0},
		{"model": "broadleaf_c",    "x":  -8.4, "z": -20.5, "scale": 1.10, "yaw": 82.0},
		{"model": "broadleaf_d",    "x":  10.2, "z": -22.0, "scale": 1.04, "yaw": 195.0},
		{"model": "coconut_palm_b", "x":   5.8, "z": -25.5, "scale": 1.05, "yaw": 320.0},
		{"model": "coconut_palm_a", "x":  -4.8, "z": -28.0, "scale": 1.02, "yaw": 60.0},
	]
	for item in hero_trees:
		var basis : Basis = Basis(Vector3.UP, deg_to_rad(float(item["yaw"]))).scaled(Vector3.ONE * float(item["scale"]))
		batches.add_tree(str(item["model"]), Transform3D(basis, Vector3(float(item["x"]), -0.08, float(item["z"]))))

	# Authentic rural bamboo clumps flanking the grassy meadow behind the fence
	var bamboo_sites : Array = [
		{"x": -12.6, "z": -10.4, "scale": 0.96, "yaw": 20.0, "stems": 6},
		{"x":  13.4, "z": -10.8, "scale": 0.94, "yaw": 140.0, "stems": 6},
		{"x": -19.5, "z": -18.5, "scale": 1.02, "yaw": 65.0, "stems": 7},
		{"x":  20.5, "z": -19.0, "scale": 1.00, "yaw": 230.0, "stems": 7},
	]
	for b_site in bamboo_sites:
		var center_v2 : Vector2 = Vector2(float(b_site["x"]), float(b_site["z"]))
		var yaw_rad : float = deg_to_rad(float(b_site["yaw"]))
		var base_scale : float = float(b_site["scale"])
		var stem_count : int = int(b_site["stems"])
		for s_idx in range(mini(stem_count, BAMBOO_STAND_OFFSETS.size())):
			var model_name : String = "bamboo_a"
			if s_idx % 2 == 1:
				model_name = "bamboo_b"
			var stem_vec : Vector3 = BAMBOO_STAND_OFFSETS[s_idx]
			var offset_2d : Vector2 = Vector2(stem_vec.x, stem_vec.y).rotated(-yaw_rad)
			var stem_pt : Vector2 = center_v2 + offset_2d * base_scale
			var lean_up : Vector3 = Vector3(offset_2d.x * 0.18, 1.0, offset_2d.y * 0.18).normalized()
			var stem_basis : Basis = Basis(Quaternion(Vector3.UP, lean_up)) * Basis(Vector3.UP, yaw_rad + float(s_idx) * 2.4)
			stem_basis = stem_basis.scaled(Vector3.ONE * (base_scale * stem_vec.z))
			batches.add_tree(model_name, Transform3D(stem_basis, Vector3(stem_pt.x, -0.09, stem_pt.y)))

	# Natural distant Bangladeshi village tree skyline ring (30m..78m) framing the vast sunset horizon!
	var skyline_models : Array[String] = [
		"broadleaf_a", "broadleaf_b", "broadleaf_c", "broadleaf_d",
		"coconut_palm_a", "coconut_palm_b", "betel_palm",
	]
	for tree_idx in range(62):
		# Arc behind & beside the circular fence (leaving camera approach Z > 4m completely open!)
		var arc_angle : float = rng.randf_range(deg_to_rad(-192.0), deg_to_rad(12.0))
		var dist_m : float = rng.randf_range(28.0, 76.0)
		var tx : float = cos(arc_angle) * dist_m
		var tz : float = sin(arc_angle) * dist_m
		if tz > 3.5 and absf(tx) < 12.0:
			continue
		var chosen_model : String = skyline_models[rng.randi() % skyline_models.size()]
		var t_scale : float = rng.randf_range(0.86, 1.24)
		var t_basis : Basis = Basis(Vector3.UP, rng.randf_range(0.0, TAU)).scaled(Vector3.ONE * t_scale)
		batches.add_tree(chosen_model, Transform3D(t_basis, Vector3(tx, -0.10, tz)))

	# Soft rural village hedgerow shrubs dotted gently outside the bamboo fence
	var shrub_spots : Array = [
		{"x": -6.8, "z": -3.2, "w": 1.15, "h": 0.92},
		{"x": -7.5, "z": -5.6, "w": 1.35, "h": 1.05},
		{"x":  7.0, "z": -3.4, "w": 1.20, "h": 0.96},
		{"x":  7.8, "z": -6.0, "w": 1.38, "h": 1.04},
		{"x": -5.2, "z": -7.2, "w": 1.10, "h": 0.85},
		{"x":  5.6, "z": -7.4, "w": 1.22, "h": 0.88},
		{"x": -10.4, "z": -1.8, "w": 1.42, "h": 1.10},
		{"x":  10.8, "z": -2.0, "w": 1.36, "h": 1.06},
	]
	for sh in shrub_spots:
		var sh_basis : Basis = Basis(Vector3.UP, rng.randf_range(0.0, TAU)).scaled(Vector3(float(sh["w"]), float(sh["h"]), float(sh["w"])))
		batches.add_tree("hedgerow", Transform3D(sh_basis, Vector3(float(sh["x"]), -0.06, float(sh["z"]))))

	batches.populate(foliage_root, false)


# ==============================================================================
# 4. HANDMADE RURAL CIRCULAR BAMBOO FENCE ENCLOSING THE WAITING PLAYERS
# ==============================================================================
func _build_circular_bamboo_fence():
	var fence_root : Node3D = Node3D.new()
	fence_root.name = "CircularBambooFence"
	add_child(fence_root)

	var bamboo_mat : StandardMaterial3D = StandardMaterial3D.new()
	bamboo_mat.albedo_color = Color(0.92, 0.86, 0.72)
	bamboo_mat.roughness = 0.72
	if ResourceLoader.exists("res://textures/buildings/bamboo_harvest_shed/b10_bamboo_golden_albedo.png"):
		bamboo_mat.albedo_texture = load("res://textures/buildings/bamboo_harvest_shed/b10_bamboo_golden_albedo.png") as Texture2D
	if ResourceLoader.exists("res://textures/buildings/bamboo_harvest_shed/b10_bamboo_golden_normal_gl.png"):
		bamboo_mat.normal_enabled = true
		bamboo_mat.normal_texture = load("res://textures/buildings/bamboo_harvest_shed/b10_bamboo_golden_normal_gl.png") as Texture2D
	if ResourceLoader.exists("res://textures/buildings/bamboo_harvest_shed/b10_bamboo_golden_roughness.png"):
		bamboo_mat.roughness_texture = load("res://textures/buildings/bamboo_harvest_shed/b10_bamboo_golden_roughness.png") as Texture2D

	var rope_mat : StandardMaterial3D = StandardMaterial3D.new()
	rope_mat.albedo_color = Color(0.54, 0.43, 0.30)
	rope_mat.roughness = 0.92
	if ResourceLoader.exists("res://textures/buildings/bamboo_harvest_shed/b10_jute_rope_albedo.png"):
		rope_mat.albedo_texture = load("res://textures/buildings/bamboo_harvest_shed/b10_jute_rope_albedo.png") as Texture2D

	var post_mesh : CylinderMesh = CylinderMesh.new()
	post_mesh.top_radius = 0.052
	post_mesh.bottom_radius = 0.062
	post_mesh.height = 1.24
	post_mesh.radial_segments = 10

	var picket_mesh : CylinderMesh = CylinderMesh.new()
	picket_mesh.top_radius = 0.025
	picket_mesh.bottom_radius = 0.028
	picket_mesh.height = 1.04
	picket_mesh.radial_segments = 8

	var rope_knot_mesh : TorusMesh = TorusMesh.new()
	rope_knot_mesh.inner_radius = 0.048
	rope_knot_mesh.outer_radius = 0.072
	rope_knot_mesh.rings = 10
	rope_knot_mesh.ring_segments = 8

	var fence_rng : RandomNumberGenerator = RandomNumberGenerator.new()
	fence_rng.seed = 9001

	var post_count : int = 28
	var post_positions : Array[Vector3] = []
	for post_idx in range(post_count):
		var angle_rad : float = (float(post_idx) / float(post_count)) * TAU
		var px : float = cos(angle_rad) * FENCE_RADIUS_METERS
		var pz : float = sin(angle_rad) * FENCE_RADIUS_METERS
		post_positions.append(Vector3(px, 0.0, pz))

		var post_mi : MeshInstance3D = MeshInstance3D.new()
		post_mi.mesh = post_mesh
		post_mi.material_override = bamboo_mat
		var height_jitter : float = fence_rng.randf_range(-0.04, 0.05)
		post_mi.position = Vector3(px, 0.58 + height_jitter, pz)
		post_mi.rotation = Vector3(
			fence_rng.randf_range(-0.025, 0.025),
			angle_rad,
			fence_rng.randf_range(-0.025, 0.025)
		)
		fence_root.add_child(post_mi)

		for rail_y in [0.38, 0.90]:
			var knot_mi : MeshInstance3D = MeshInstance3D.new()
			knot_mi.mesh = rope_knot_mesh
			knot_mi.material_override = rope_mat
			knot_mi.position = Vector3(px, rail_y, pz)
			fence_root.add_child(knot_mi)

	var rail_mesh_length : float = post_positions[0].distance_to(post_positions[1]) + 0.06
	var rail_mesh : CylinderMesh = CylinderMesh.new()
	rail_mesh.top_radius = 0.032
	rail_mesh.bottom_radius = 0.034
	rail_mesh.height = rail_mesh_length
	rail_mesh.radial_segments = 8

	for bay_idx in range(post_count):
		var p_start : Vector3 = post_positions[bay_idx]
		var p_end : Vector3 = post_positions[(bay_idx + 1) % post_count]
		var mid_point : Vector3 = (p_start + p_end) * 0.5
		var bay_dir : Vector3 = (p_end - p_start).normalized()
		var side_axis : Vector3 = Vector3.UP.cross(bay_dir).normalized()
		var rail_basis : Basis = Basis(side_axis, bay_dir, Vector3.UP).orthonormalized()

		for rail_y in [0.38, 0.90]:
			var rail_mi : MeshInstance3D = MeshInstance3D.new()
			rail_mi.mesh = rail_mesh
			rail_mi.material_override = bamboo_mat
			rail_mi.transform = Transform3D(rail_basis, Vector3(mid_point.x, rail_y, mid_point.z))
			fence_root.add_child(rail_mi)

		for slat_step in range(1, 4):
			var frac : float = float(slat_step) / 4.0
			var slat_pos : Vector3 = p_start.lerp(p_end, frac)
			var picket_mi : MeshInstance3D = MeshInstance3D.new()
			picket_mi.mesh = picket_mesh
			picket_mi.material_override = bamboo_mat
			picket_mi.position = Vector3(slat_pos.x, 0.52 + fence_rng.randf_range(-0.02, 0.03), slat_pos.z)
			picket_mi.rotation.z = fence_rng.randf_range(-0.02, 0.02)
			fence_root.add_child(picket_mi)


func _build_camera_framing_circle():
	stage_camera = Camera3D.new()
	stage_camera.name = "CircleLobbyCamera"
	stage_camera.fov = 44.0
	stage_camera.near = 0.1
	stage_camera.far = 360.0
	add_child(stage_camera)
	stage_camera.make_current()
	stage_camera.global_position = Vector3(0.0, 2.38, 8.35)
	stage_camera.look_at(Vector3(0.0, 1.48, -0.45), Vector3.UP)


# ==============================================================================
# 5. MINIMAL HUD: TOP-LEFT LEAVE + CODE, TOP-RIGHT TIMER, BOTTOM-CENTER START
# ==============================================================================
func _build_minimal_circle_hud():
	ui_layer = CanvasLayer.new()
	ui_layer.name = "CircleLobbyHudLayer"
	ui_layer.layer = 10
	add_child(ui_layer)

	hud_root = Control.new()
	hud_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	hud_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui_layer.add_child(hud_root)

	var game_session : Node = _get_game_session()
	var room_code_text : String = ""
	var is_host : bool = true
	if game_session != null and game_session.api_client != null:
		room_code_text = game_session.api_client.current_join_code
		is_host = game_session.api_client.is_match_host

	# TOP-LEFT: LEAVE button + clean Room Code & Copy pill (no off-screen slide clip!)
	var leave_btn : MenuPopButton = MenuPopButton.new()
	hud_root.add_child(leave_btn)
	leave_btn.position = Vector2(28.0, 24.0)
	leave_btn.size = Vector2(182.0, 58.0)
	leave_btn.setup_pop_button("LEAVE", COLOR_PINK, display_font, 24, "leave", false, false)
	leave_btn.pressed.connect(_on_leave_circle_pressed)

	if room_code_text != "":
		var code_pill : PanelContainer = PanelContainer.new()
		code_pill.position = Vector2(226.0, 26.0)
		code_pill.size = Vector2(280.0, 54.0)
		var pill_style : StyleBoxFlat = StyleBoxFlat.new()
		pill_style.bg_color = Color("#1b132cd8")
		pill_style.border_color = Color("#ffd56b")
		pill_style.set_border_width_all(2)
		pill_style.set_corner_radius_all(18)
		pill_style.content_margin_left = 16
		pill_style.content_margin_right = 10
		pill_style.content_margin_top = 6
		pill_style.content_margin_bottom = 6
		code_pill.add_theme_stylebox_override("panel", pill_style)
		hud_root.add_child(code_pill)

		var code_row : HBoxContainer = HBoxContainer.new()
		code_row.add_theme_constant_override("separation", 12)
		code_pill.add_child(code_row)

		var code_lbl : Label = _create_hud_label("CODE  " + room_code_text, 22, Color("#ffe37d"))
		code_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		code_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		code_row.add_child(code_lbl)

		var copy_btn : Button = Button.new()
		copy_btn.custom_minimum_size = Vector2(88.0, 38.0)
		copy_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		var c_style : StyleBoxFlat = StyleBoxFlat.new()
		c_style.bg_color = Color("#39285e")
		c_style.border_color = Color("#ffd56b")
		c_style.set_border_width_all(2)
		c_style.set_corner_radius_all(12)
		copy_btn.add_theme_stylebox_override("normal", c_style)
		var c_hover : StyleBoxFlat = c_style.duplicate() as StyleBoxFlat
		c_hover.bg_color = Color("#4d387d")
		copy_btn.add_theme_stylebox_override("hover", c_hover)
		copy_btn.add_theme_stylebox_override("pressed", c_style)
		copy_btn.pressed.connect(_on_copy_room_code_pressed)
		code_row.add_child(copy_btn)

		copy_button_label = _create_hud_label("COPY", 17, Color.WHITE)
		copy_button_label.set_anchors_preset(Control.PRESET_FULL_RECT)
		copy_button_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		copy_button_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		copy_btn.add_child(copy_button_label)

	# TOP-RIGHT: Live Elapsed Wait Timer + Player Count
	var timer_pill : PanelContainer = PanelContainer.new()
	timer_pill.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	timer_pill.offset_left = -296.0
	timer_pill.offset_right = -28.0
	timer_pill.offset_top = 24.0
	timer_pill.offset_bottom = 82.0
	var timer_style : StyleBoxFlat = StyleBoxFlat.new()
	timer_style.bg_color = Color("#1b132cd8")
	timer_style.border_color = Color("#ffd56b")
	timer_style.set_border_width_all(2)
	timer_style.set_corner_radius_all(18)
	timer_style.content_margin_left = 16
	timer_style.content_margin_right = 16
	timer_style.content_margin_top = 8
	timer_style.content_margin_bottom = 8
	timer_pill.add_theme_stylebox_override("panel", timer_style)
	hud_root.add_child(timer_pill)

	var timer_row : HBoxContainer = HBoxContainer.new()
	timer_row.alignment = BoxContainer.ALIGNMENT_CENTER
	timer_row.add_theme_constant_override("separation", 12)
	timer_pill.add_child(timer_row)

	if ResourceLoader.exists("res://ui/icons/clock.svg"):
		var clock_icon : TextureRect = TextureRect.new()
		clock_icon.texture = load("res://ui/icons/clock.svg") as Texture2D
		clock_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		clock_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		clock_icon.custom_minimum_size = Vector2(26.0, 26.0)
		clock_icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		clock_icon.modulate = Color("#ffd56b")
		timer_row.add_child(clock_icon)

	wait_timer_label = _create_hud_label("00:00", 26, Color.WHITE)
	timer_row.add_child(wait_timer_label)

	var divider_lbl : Label = _create_hud_label("|", 22, Color(1.0, 1.0, 1.0, 0.35))
	timer_row.add_child(divider_lbl)

	player_count_label = _create_hud_label("1 / 5", 24, Color("#74ff92"))
	timer_row.add_child(player_count_label)

	# BOTTOM-CENTER: HOST START BUTTON (responsive center-bottom anchor; greyed out until 5/5!)
	if is_host:
		var start_anchor : Control = Control.new()
		start_anchor.name = "BottomCenterStartAnchor"
		start_anchor.mouse_filter = Control.MOUSE_FILTER_IGNORE
		start_anchor.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
		start_anchor.offset_left = -210.0
		start_anchor.offset_right = 210.0
		start_anchor.offset_top = -114.0
		start_anchor.offset_bottom = -34.0
		hud_root.add_child(start_anchor)

		host_start_button = MenuPopButton.new()
		start_anchor.add_child(host_start_button)
		host_start_button.position = Vector2.ZERO
		host_start_button.size = Vector2(420.0, 80.0)
		host_start_button.setup_pop_button("START  (1 / 5)", COLOR_DISABLED_GREY, display_font, 30, "play", false, false)
		host_start_button.update_pop_button_state("START  (1 / 5)", COLOR_DISABLED_GREY, false, true)
		host_start_button.modulate = Color(0.84, 0.84, 0.88, 0.88)
		host_start_button.pressed.connect(_on_start_match_pressed)
	else:
		guest_waiting_label = _create_hud_label("Waiting for players (1 / 5)...", 26, Color("#ffe37d"))
		guest_waiting_label.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
		guest_waiting_label.offset_left = -300.0
		guest_waiting_label.offset_right = 300.0
		guest_waiting_label.offset_top = -94.0
		guest_waiting_label.offset_bottom = -44.0
		hud_root.add_child(guest_waiting_label)

	status_toast_label = _create_hud_label("", 20, Color("#fff2b2"))
	status_toast_label.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	status_toast_label.offset_left = -360.0
	status_toast_label.offset_right = 360.0
	status_toast_label.offset_top = -152.0
	status_toast_label.offset_bottom = -118.0
	hud_root.add_child(status_toast_label)


func _build_loading_screen_overlay():
	loading_overlay = Control.new()
	loading_overlay.name = "LoadingScreenOverlay"
	loading_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	loading_overlay.visible = false
	ui_layer.add_child(loading_overlay)

	var bg : ColorRect = ColorRect.new()
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.color = Color("#160e29")
	loading_overlay.add_child(bg)

	var col : VBoxContainer = VBoxContainer.new()
	col.set_anchors_preset(Control.PRESET_CENTER)
	col.offset_left = -380.0
	col.offset_right = 380.0
	col.offset_top = -170.0
	col.offset_bottom = 170.0
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_theme_constant_override("separation", 18)
	loading_overlay.add_child(col)

	col.add_child(_create_hud_label("YOUR SECRET ROLE", 26, Color("#ffe37d")))
	loading_role_label = _create_hud_label("ASSIGNING ROLES...", 50, Color("#74ff92"))
	col.add_child(loading_role_label)

	loading_faction_label = _create_hud_label("Preparing village...", 26, Color.WHITE)
	col.add_child(loading_faction_label)

	var bar_holder : Control = Control.new()
	bar_holder.custom_minimum_size = Vector2(560.0, 22.0)
	bar_holder.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	col.add_child(bar_holder)

	var bar_bg : Panel = Panel.new()
	bar_bg.size = Vector2(560.0, 22.0)
	var bar_style : StyleBoxFlat = StyleBoxFlat.new()
	bar_style.bg_color = Color("#2a1d4a")
	bar_style.border_color = Color("#ffd56b")
	bar_style.set_border_width_all(2)
	bar_style.set_corner_radius_all(11)
	bar_bg.add_theme_stylebox_override("panel", bar_style)
	bar_holder.add_child(bar_bg)

	loading_bar_fill = ColorRect.new()
	loading_bar_fill.position = Vector2(4.0, 4.0)
	loading_bar_fill.size = Vector2(16.0, 14.0)
	loading_bar_fill.color = Color("#ffae24")
	bar_holder.add_child(loading_bar_fill)

	loading_status_label = _create_hud_label("Loading village...", 20, Color(0.88, 0.85, 0.96, 0.90))
	col.add_child(loading_status_label)


func _create_hud_label(caption_text : String, points : int, text_color : Color) -> Label:
	var lbl : Label = Label.new()
	lbl.text = caption_text
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	if display_font != null:
		lbl.add_theme_font_override("font", display_font)
	lbl.add_theme_font_size_override("font_size", points)
	lbl.add_theme_color_override("font_color", text_color)
	lbl.add_theme_constant_override("outline_size", 6)
	lbl.add_theme_color_override("font_outline_color", Color("#221238"))
	return lbl


# ==============================================================================
# 6. RANDOM 3D CLAY CHARACTER SPAWNING INSIDE THE CIRCULAR FENCE
# ==============================================================================
func _get_or_roll_random_character_look(player_user_id : int) -> Dictionary:
	if assigned_random_looks.has(player_user_id):
		return assigned_random_looks[player_user_id]

	var chosen_model_key : String = RANDOM_CLAY_MODEL_KEYS[randi() % RANDOM_CLAY_MODEL_KEYS.size()]
	var skin_idx : int = randi() % VillageMarketVillagers.SKIN_PALETTE.size()
	var shirt_idx : int = randi() % VillageMarketVillagers.SHIRT_PALETTE.size()
	var pants_idx : int = randi() % VillageMarketVillagers.PANTS_PALETTE.size()

	var look_data : Dictionary = {
		"model_key": chosen_model_key,
		"skin": skin_idx,
		"shirt": shirt_idx,
		"pants": pants_idx,
	}
	assigned_random_looks[player_user_id] = look_data
	return look_data


func sync_circle_players_from_roster(roster_rows : Array):
	latest_player_count = roster_rows.size()
	if player_count_label != null and is_instance_valid(player_count_label):
		player_count_label.text = "%d / %d" % [latest_player_count, REQUIRED_PLAYER_COUNT]

	_refresh_start_button_readiness()

	var game_session : Node = _get_game_session()
	var local_user_id : int = -1
	if game_session != null and game_session.api_client != null:
		local_user_id = game_session.api_client.current_user_id

	var active_ids : Dictionary = {}
	for i in range(mini(roster_rows.size(), REQUIRED_PLAYER_COUNT)):
		var row_data : Dictionary = roster_rows[i]
		var uid : int = int(row_data.get("user_id", i + 1))
		var player_name : String = str(row_data.get("display_name", "Villager"))
		active_ids[uid] = true

		if not spawned_circle_players.has(uid):
			var is_local : bool = (uid == local_user_id)
			var is_host_seat : bool = (i == 0)
			_spawn_random_player_in_circle(uid, player_name, i, is_host_seat, is_local)

	for existing_uid in spawned_circle_players.keys():
		if not active_ids.has(existing_uid):
			var entry : Dictionary = spawned_circle_players[existing_uid]
			var anim_node : Node = entry.get("animator", null)
			if anim_node != null and is_instance_valid(anim_node):
				anim_node.queue_free()
			if anim_node == local_player_animator:
				local_player_animator = null
			spawned_circle_players.erase(existing_uid)


func _spawn_random_player_in_circle(
	player_user_id : int,
	display_name_text : String,
	slot_index : int,
	is_host_seat : bool,
	is_local_player : bool
):
	var look_data : Dictionary = _get_or_roll_random_character_look(player_user_id)
	var model_key : String = str(look_data["model_key"])
	var packed_scene : PackedScene = cached_clay_scenes.get(model_key, null) as PackedScene
	if packed_scene == null:
		packed_scene = cached_clay_scenes.get("Villager01", null) as PackedScene
	if packed_scene == null:
		return

	var anim_root : ClayCharacterAnimator = ClayCharacterAnimator.new()
	anim_root.name = "CircleVillager_" + str(player_user_id)
	var model_inst : Node3D = packed_scene.instantiate() as Node3D
	anim_root.setup_character_model(model_inst, slot_index + 5)

	if model_key.begins_with("Villager"):
		var s_col : Color = VillageMarketVillagers.SKIN_PALETTE[int(look_data["skin"])]
		var sh_col : Color = VillageMarketVillagers.SHIRT_PALETTE[int(look_data["shirt"])]
		var p_col : Color = VillageMarketVillagers.PANTS_PALETTE[int(look_data["pants"])]
		anim_root.apply_clay_color_variant(model_key, s_col, sh_col, p_col)

	add_child(anim_root)
	var spawn_pos : Vector3 = CIRCLE_SPAWN_POSITIONS[posmod(slot_index, CIRCLE_SPAWN_POSITIONS.size())]
	anim_root.global_position = spawn_pos

	var look_vec : Vector3 = Vector3(0.0, 0.0, 6.2) - spawn_pos
	anim_root.rotation.y = atan2(look_vec.x, look_vec.z)

	var name_label : Label3D = Label3D.new()
	name_label.name = "PlayerOverheadName"
	name_label.position = Vector3(0.0, 2.08, 0.0)
	name_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	name_label.pixel_size = 0.0038
	name_label.font_size = 44
	if display_font != null:
		name_label.font = display_font
	name_label.text = display_name_text
	if is_host_seat:
		name_label.modulate = Color("#ffe37d")
	else:
		name_label.modulate = Color.WHITE
	name_label.outline_size = 10
	name_label.outline_modulate = Color("#201134")
	name_label.shaded = false
	anim_root.add_child(name_label)

	anim_root.scale = Vector3(0.08, 0.08, 0.08)
	var pop_tween : Tween = anim_root.create_tween()
	pop_tween.tween_property(anim_root, "scale", Vector3.ONE, 0.34).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

	if is_local_player:
		local_player_animator = anim_root
		grass_foot_trail = anim_root.global_position

	spawned_circle_players[player_user_id] = {
		"animator": anim_root,
		"name_label": name_label,
		"slot_index": slot_index,
		"is_local": is_local_player,
	}
	if not is_local_player and is_demo_mode:
		demo_npc_wander[player_user_id] = {
			"target": _pick_random_circle_point(),
			"pause": randf_range(0.3, 1.1),
			"speed": randf_range(1.25, 1.75),
		}


func _pick_random_circle_point() -> Vector3:
	var ang : float = randf_range(0.0, TAU)
	var rad : float = sqrt(randf()) * (WALK_LIMIT_RADIUS_METERS - 0.55)
	return Vector3(cos(ang) * rad, 0.0, sin(ang) * rad)


func _update_demo_npc_roaming(delta_seconds : float):
	for uid in spawned_circle_players.keys():
		var entry : Dictionary = spawned_circle_players[uid]
		if bool(entry.get("is_local", false)):
			continue
		var anim : ClayCharacterAnimator = entry.get("animator", null) as ClayCharacterAnimator
		if anim == null or not is_instance_valid(anim):
			continue
		if not demo_npc_wander.has(uid):
			demo_npc_wander[uid] = {
				"target": _pick_random_circle_point(),
				"pause": randf_range(0.2, 0.9),
				"speed": randf_range(1.25, 1.75),
			}
		var st : Dictionary = demo_npc_wander[uid]
		if float(st["pause"]) > 0.0:
			st["pause"] = float(st["pause"]) - delta_seconds
			anim.update_locomotion(0.0)
			continue
		var cur_p : Vector3 = anim.global_position
		var tgt_p : Vector3 = st["target"]
		var diff : Vector3 = Vector3(tgt_p.x - cur_p.x, 0.0, tgt_p.z - cur_p.z)
		if diff.length() < 0.35:
			st["target"] = _pick_random_circle_point()
			st["pause"] = randf_range(0.4, 1.35)
			anim.update_locomotion(0.0)
			continue
		var dir : Vector3 = diff.normalized()
		var spd : float = float(st["speed"])
		var next_p : Vector3 = cur_p + dir * spd * delta_seconds
		# Gentle anti-overlap separation inside the circular bamboo yard
		for other_uid in spawned_circle_players.keys():
			if other_uid == uid:
				continue
			var o_anim : Node3D = spawned_circle_players[other_uid].get("animator", null) as Node3D
			if o_anim == null or not is_instance_valid(o_anim):
				continue
			var away : Vector2 = Vector2(next_p.x - o_anim.global_position.x, next_p.z - o_anim.global_position.z)
			var d_bet : float = away.length()
			if d_bet < PLAYER_SEPARATION_METERS:
				var pdir : Vector2 = (away / d_bet) if d_bet > 0.001 else Vector2(1.0, 0.0)
				var push : float = (PLAYER_SEPARATION_METERS - d_bet) * 0.65
				next_p.x += pdir.x * push
				next_p.z += pdir.y * push
		var fl : float = Vector2(next_p.x, next_p.z).length()
		if fl > WALK_LIMIT_RADIUS_METERS - 0.15:
			var sc : float = (WALK_LIMIT_RADIUS_METERS - 0.15) / fl
			next_p.x *= sc
			next_p.z *= sc
		next_p.y = 0.0
		anim.global_position = next_p
		var yaw : float = atan2(dir.x, dir.z)
		anim.rotation.y = lerp_angle(anim.rotation.y, yaw, clampf(delta_seconds * 8.5, 0.0, 1.0))
		anim.update_locomotion(spd)


func _tick_demo_showcase_lobby(delta_seconds : float):
	var gs : Node = _get_game_session()
	if gs == null or gs.api_client == null or is_loading_village_scene:
		return
	demo_countdown_seconds = maxf(0.0, demo_countdown_seconds - delta_seconds)
	if wait_timer_label != null and is_instance_valid(wait_timer_label):
		wait_timer_label.text = "00:%02d" % ceili(demo_countdown_seconds)
	if status_toast_label != null and is_instance_valid(status_toast_label):
		status_toast_label.text = "DEMO SHOWCASE · Starting in %ds (%d/5 players in circle)" % [ceili(demo_countdown_seconds), latest_player_count]

	# Stagger the 4 seeded demo NPCs joining MySQL JOINS table at 1.4s, 3.1s, 4.8s, 6.5s!
	var bots : Array = gs.demo_bots_queue
	var join_times : Array[float] = [1.4, 3.1, 4.8, 6.5]
	if demo_bot_next_index < bots.size() and not demo_bot_join_busy:
		var elapsed_demo : float = 10.0 - demo_countdown_seconds
		if elapsed_demo >= join_times[mini(demo_bot_next_index, join_times.size() - 1)]:
			demo_bot_join_busy = true
			var b_info : Dictionary = bots[demo_bot_next_index]
			demo_bot_next_index += 1
			_join_single_demo_bot_async(int(b_info.get("user_id", -1)), int(b_info.get("team_no", 1)))

	if demo_countdown_seconds <= 0.0 and not is_start_request_busy:
		_start_demo_showcase_match_now()


func _join_single_demo_bot_async(bot_uid : int, bot_team : int):
	var gs : Node = _get_game_session()
	if gs != null and gs.api_client != null:
		var reply : Dictionary = await gs.api_client.join_demo_bot_to_room(bot_uid, bot_team)
		if reply.get("ok", false) == true:
			sync_circle_players_from_roster(reply.get("roster", []))
	demo_bot_join_busy = false


func _start_demo_showcase_match_now():
	if is_start_request_busy:
		return
	is_start_request_busy = true
	var gs : Node = _get_game_session()
	if gs == null or gs.api_client == null:
		is_start_request_busy = false
		return
	_show_loading_screen("DEMO SHOWCASE STARTING...", "Assigning you as Construction Worker...")
	var start_reply : Dictionary = await gs.api_client.start_demo_showcase_match()
	if start_reply.get("ok", false) != true:
		loading_overlay.visible = false
		if status_toast_label != null:
			status_toast_label.text = str(start_reply.get("message", "Could not start demo match."))
		is_start_request_busy = false
		return
	_reveal_secret_role_and_load_village()


func _refresh_start_button_readiness():
	var is_room_full : bool = (latest_player_count >= REQUIRED_PLAYER_COUNT)
	if host_start_button != null and is_instance_valid(host_start_button):
		if is_demo_mode:
			host_start_button.modulate = Color.WHITE
			host_start_button.update_pop_button_state("START DEMO NOW", COLOR_GREEN, true, false)
		elif is_room_full:
			host_start_button.modulate = Color.WHITE
			host_start_button.update_pop_button_state("START MATCH", COLOR_GREEN, true, false)
		else:
			host_start_button.modulate = Color(0.84, 0.84, 0.88, 0.88)
			var waiting_caption : String = "START  (%d / %d)" % [latest_player_count, REQUIRED_PLAYER_COUNT]
			host_start_button.update_pop_button_state(waiting_caption, COLOR_DISABLED_GREY, false, true)

	if guest_waiting_label != null and is_instance_valid(guest_waiting_label):
		if is_demo_mode:
			guest_waiting_label.text = ""
		elif is_room_full:
			guest_waiting_label.text = "Room full! Waiting for host to start..."
		else:
			guest_waiting_label.text = "Waiting for players (%d / %d)..." % [latest_player_count, REQUIRED_PLAYER_COUNT]


# ==============================================================================
# 7. BUTTON ACTIONS & LOADING SCREEN TRANSITION INTO VILLAGE
# ==============================================================================
func _on_copy_room_code_pressed():
	var game_session : Node = _get_game_session()
	if game_session != null and bool(game_session.get("is_demo_showcase_session")):
		is_demo_mode = true
		demo_countdown_seconds = 10.0
		demo_bot_next_index = 0
		if status_toast_label != null:
			status_toast_label.text = "DEMO SHOWCASE · Players joining waiting yard (10s)..."
	if game_session != null and game_session.api_client != null:
		DisplayServer.clipboard_set(game_session.api_client.current_join_code)
		if copy_button_label != null:
			copy_button_label.text = "COPIED"
			await get_tree().create_timer(1.6).timeout
			if copy_button_label != null and is_instance_valid(copy_button_label):
				copy_button_label.text = "COPY"


func _on_leave_circle_pressed():
	if is_loading_village_scene:
		return
	var game_session : Node = _get_game_session()
	if game_session != null and bool(game_session.get("is_demo_showcase_session")):
		is_demo_mode = true
		demo_countdown_seconds = 10.0
		demo_bot_next_index = 0
		if status_toast_label != null:
			status_toast_label.text = "DEMO SHOWCASE · Players joining waiting yard (10s)..."
	if game_session != null and game_session.api_client != null:
		await game_session.api_client.leave_current_room()
	if game_session != null:
		game_session.return_to_main_menu()


func _on_start_match_pressed():
	if is_demo_mode:
		_start_demo_showcase_match_now()
		return
	if is_start_request_busy or latest_player_count < REQUIRED_PLAYER_COUNT:
		return
	is_start_request_busy = true
	var game_session : Node = _get_game_session()
	if game_session == null or game_session.api_client == null:
		is_start_request_busy = false
		return

	_show_loading_screen("SHUFFLING ROLES...", "Assigning 5 secret village roles...")

	var cycle_reply : Dictionary = await game_session.api_client.start_match_cycle(1)
	if cycle_reply.get("ok", false) != true:
		loading_overlay.visible = false
		status_toast_label.text = str(cycle_reply.get("message", "Could not start match yet."))
		is_start_request_busy = false
		return

	await game_session.api_client.fetch_live_match_state()
	_reveal_secret_role_and_load_village()


func _show_loading_screen(headline_text : String, detail_text : String):
	loading_overlay.visible = true
	loading_role_label.text = headline_text
	loading_faction_label.text = detail_text
	loading_status_label.text = "Loading village..."
	loading_bar_fill.size.x = 20.0
	loading_bar_progress = 0.08


func _reveal_secret_role_and_load_village():
	var game_session : Node = _get_game_session()
	var role_name : String = game_session.api_client.current_role_name
	var faction_name : String = "Corruption Syndicate"
	var role_accent : Color = Color("#ffae33")
	if game_session.api_client.current_team_number == 2:
		faction_name = "Village Authorities"
		role_accent = Color("#58dcff")

	loading_role_label.text = role_name.to_upper()
	loading_role_label.add_theme_color_override("font_color", role_accent)
	loading_faction_label.text = faction_name
	loading_status_label.text = "Entering village..."

	game_session.is_active_match_session = true
	game_session.is_free_explore_session = false
	game_session.use_enet_multiplayer = true

	ResourceLoader.load_threaded_request(VILLAGE_SCENE_PATH)
	is_loading_village_scene = true
	loading_reveal_timer = 1.65


# ==============================================================================
# 8. LIVE UPDATE LOOP (TIMER, WASD STROLL + FOOTSTEP GRASS BEND, ROSTER POLL)
# ==============================================================================
func _process(delta_seconds : float):
	if not is_loading_village_scene:
		if is_demo_mode:
			_tick_demo_showcase_lobby(delta_seconds)
			_update_demo_npc_roaming(delta_seconds)
		else:
			elapsed_wait_seconds = elapsed_wait_seconds + delta_seconds
			var total_secs : int = int(floor(elapsed_wait_seconds))
			var mins : int = int(total_secs / 60)
			var secs : int = total_secs % 60
			if wait_timer_label != null and is_instance_valid(wait_timer_label):
				wait_timer_label.text = "%02d:%02d" % [mins, secs]

	if local_player_animator != null and is_instance_valid(local_player_animator) and not is_loading_village_scene:
		_update_local_circle_stroll(delta_seconds)
		if grass_ring_materials.size() > 0:
			var feet_pos : Vector3 = local_player_animator.global_position
			grass_foot_trail = grass_foot_trail.lerp(feet_pos, 1.0 - exp(-6.0 * delta_seconds))
			grass_ring_materials[0].set_shader_parameter("player_feet", feet_pos)
			grass_ring_materials[0].set_shader_parameter("player_trail", grass_foot_trail)

	var game_session : Node = _get_game_session()
	if not is_loading_village_scene and not is_demo_mode and game_session != null and game_session.api_client.current_match_id > 0:
		roster_poll_timer = roster_poll_timer + delta_seconds
		if roster_poll_timer >= 1.5:
			roster_poll_timer = 0.0
			_poll_live_room_roster()

	if is_loading_village_scene:
		loading_reveal_timer = maxf(0.0, loading_reveal_timer - delta_seconds)
		var progress_arr : Array = []
		var load_status : ResourceLoader.ThreadLoadStatus = ResourceLoader.load_threaded_get_status(VILLAGE_SCENE_PATH, progress_arr)
		var raw_pct : float = 0.15
		if progress_arr.size() > 0:
			raw_pct = float(progress_arr[0])
		if load_status == ResourceLoader.THREAD_LOAD_LOADED:
			raw_pct = 1.0
		loading_bar_progress = lerpf(loading_bar_progress, maxf(raw_pct, 0.18), clampf(delta_seconds * 6.0, 0.0, 1.0))
		loading_bar_fill.size.x = 552.0 * clampf(loading_bar_progress, 0.05, 1.0)

		if load_status == ResourceLoader.THREAD_LOAD_LOADED and loading_reveal_timer <= 0.0:
			is_loading_village_scene = false
			var packed_village : PackedScene = ResourceLoader.load_threaded_get(VILLAGE_SCENE_PATH) as PackedScene
			if packed_village != null:
				get_tree().change_scene_to_packed(packed_village)


func _update_local_circle_stroll(delta_seconds : float):
	var move_dir : Vector3 = Vector3.ZERO
	if Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP):
		move_dir.z = move_dir.z - 1.0
	if Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN):
		move_dir.z = move_dir.z + 1.0
	if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT):
		move_dir.x = move_dir.x - 1.0
	if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT):
		move_dir.x = move_dir.x + 1.0

	if move_dir.length_squared() > 0.001:
		move_dir = move_dir.normalized()
		var move_speed : float = LOCAL_WALK_SPEED_MPS
		if Input.is_key_pressed(KEY_SHIFT):
			move_speed = LOCAL_RUN_SPEED_MPS

		var next_pos : Vector3 = local_player_animator.global_position + move_dir * move_speed * delta_seconds

		# Smooth separation from other players standing inside the circular fence
		for other_uid in spawned_circle_players.keys():
			var entry : Dictionary = spawned_circle_players[other_uid]
			var other_anim : Node3D = entry.get("animator", null) as Node3D
			if other_anim == null or not is_instance_valid(other_anim) or other_anim == local_player_animator:
				continue
			var away_vec : Vector2 = Vector2(next_pos.x - other_anim.global_position.x, next_pos.z - other_anim.global_position.z)
			var dist_between : float = away_vec.length()
			if dist_between < PLAYER_SEPARATION_METERS:
				var push_dir : Vector2 = Vector2(1.0, 0.0)
				if dist_between > 0.001:
					push_dir = away_vec / dist_between
				var push_out : float = PLAYER_SEPARATION_METERS - dist_between
				next_pos.x = next_pos.x + push_dir.x * push_out
				next_pos.z = next_pos.z + push_dir.y * push_out

		# Keep character smoothly inside the circular bamboo fence
		var flat_dist : float = Vector2(next_pos.x, next_pos.z).length()
		if flat_dist > WALK_LIMIT_RADIUS_METERS:
			var clamped_ratio : float = WALK_LIMIT_RADIUS_METERS / flat_dist
			next_pos.x = next_pos.x * clamped_ratio
			next_pos.z = next_pos.z * clamped_ratio

		next_pos.y = 0.0
		local_player_animator.global_position = next_pos

		var target_yaw : float = atan2(move_dir.x, move_dir.z)
		local_player_animator.rotation.y = lerp_angle(local_player_animator.rotation.y, target_yaw, clampf(delta_seconds * 11.0, 0.0, 1.0))
		local_player_animator.update_locomotion(move_speed)
	else:
		local_player_animator.update_locomotion(0.0)


func _poll_live_room_roster():
	var game_session : Node = _get_game_session()
	if game_session == null or game_session.api_client == null:
		return
	var roster_reply : Dictionary = await game_session.api_client.fetch_room_roster()
	if roster_reply.get("ok", false) != true:
		return
	sync_circle_players_from_roster(roster_reply.get("roster", []))
	var match_header : Dictionary = roster_reply.get("match", {})
	if str(match_header.get("status", "")) == "IN_PROGRESS" and not is_loading_village_scene:
		_show_loading_screen("MATCH STARTING...", "Assigning your secret village role...")
		await game_session.api_client.fetch_live_match_state()
		_reveal_secret_role_and_load_village()
