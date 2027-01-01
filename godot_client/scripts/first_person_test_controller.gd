# File: godot_client/scripts/first_person_test_controller.gd
# Purpose: Invisible First-Person Roaming Test-Run Controller for Village_Map_corruption.
#          Provides grounded human-scale walking, running, crouching, jump + stair step-up,
#          organic multi-axis head-bobbing & landing compression, AND full interactive water
#          physics (wading drag, buoyant swimming, diving, GPU water shader ripples/wake,
#          3D splash droplet bursts, and underwater caustic/fog immersion) across all 6 water bodies.

extends CharacterBody3D

# Scene node references wired in Village_Map_corruption.tscn
@export var fly_camera_path : NodePath
@export var water_bodies_root_path : NodePath
@export var lighting_controller_path : NodePath
@export var world_environment_path : NodePath
@export var ground_markers_root_path : NodePath
@export var status_banner_label_path : NodePath
@export var start_active_on_play : bool = true

# Physical human proportions (1.74m tall, eye level 1.60m standing / 1.05m crouched)
const CAPSULE_RADIUS : float = 0.32
const CAPSULE_HEIGHT : float = 1.74
const STAND_EYE_HEIGHT : float = 1.60
const CROUCH_EYE_HEIGHT : float = 1.05

# Ground movement & jump feel (natural, grounded, zero slippery ice)
const WALK_SPEED : float = 3.7
const SPRINT_SPEED : float = 6.9
const CROUCH_SPEED : float = 2.05
const GROUND_ACCEL : float = 14.0
const GROUND_DECEL : float = 11.5
const AIR_ACCEL : float = 4.2
const GRAVITY : float = 14.8
const JUMP_VELOCITY : float = 5.45
const COYOTE_TIME_MAX : float = 0.12
const JUMP_BUFFER_MAX : float = 0.12

# Automatic stair/ghat step-up & step-down assist (smoothly climbs 4-44cm masonry, ghat & plinth steps)
const STEP_MAX_HEIGHT : float = 0.44
const STEP_MIN_NORMAL_Y : float = 0.72
const STEP_RAY_CLEARANCE : float = 0.06

# Interactive water depth thresholds (measured as water_y - player_feet_y)
const WATER_WADE_START_DEPTH : float = 0.04
const WATER_SWIM_START_DEPTH : float = 1.06
const WATER_FLOAT_TARGET_DEPTH : float = 1.30
const SWIM_SPEED : float = 2.85
const SWIM_SPRINT_SPEED : float = 4.45
const WATER_DRAG_ACCEL : float = 6.2

# Mouse look & camera FOV tuning
const MOUSE_SENSITIVITY : float = 0.0023
const BASE_FOV : float = 68.0
const SPRINT_FOV : float = 75.5
const UNDERWATER_FOV : float = 62.5
const RIPPLE_SLOT_COUNT : int = 8

# Runtime references
var fly_camera_node : Camera3D = null
var water_bodies_root : Node3D = null
var lighting_controller_node : Node = null
var world_environment_node : WorldEnvironment = null
var ground_markers_root_node : Node3D = null
var status_banner_label : Label = null

# Self-created child hierarchy
var body_collision_shape : CollisionShape3D = null
var head_pivot : Node3D = null
var fp_camera : Camera3D = null
var splash_multimesh_node : MultiMeshInstance3D = null
var splash_multimesh : MultiMesh = null
var splash_droplets : Array = []
var splash_droplet_cursor : int = 0
const SPLASH_DROPLET_POOL_SIZE : int = 96
var bubble_emit_cooldown : float = 0.0
var overlay_layer : CanvasLayer = null
var underwater_rect : ColorRect = null
var underwater_shader_mat : ShaderMaterial = null
var crosshair_dot : ColorRect = null

# Controller active / input state
var is_active_mode : bool = false
var is_mouse_captured : bool = false
var is_riding_ferry_boat : bool = false
var yaw_radians : float = 0.0
var pitch_radians : float = 0.0
var _mouse_warp_ignore_timer : float = 0.0
var current_walk_preset_index : int = 0
var is_crouching : bool = false

# Locomotion, jump & stair smoothing state
var coyote_timer : float = 0.0
var jump_buffer_timer : float = 0.0
var was_on_floor : bool = false
var previous_vertical_velocity : float = 0.0
var current_eye_height : float = STAND_EYE_HEIGHT
var step_smooth_offset : float = 0.0

# Head-bobbing, landing spring & idle breathing state
var gait_phase : float = 0.0
var prev_step_sine : float = 0.0
var idle_breath_time : float = 0.0
var bob_offset : Vector3 = Vector3.ZERO
var bob_roll : float = 0.0
var bob_pitch : float = 0.0
var landing_dip_y : float = 0.0
var landing_dip_vel : float = 0.0
var landing_pitch : float = 0.0

# Interactive water state across all WaterBodies (W01..W06)
var water_zones : Array = []
var water_shader_materials : Array = []
var ripple_ring_slots : Array = []
var next_ripple_slot_index : int = 0
var in_water_submersion : float = 0.0
var active_water_surface_y : float = -999.0
var active_water_name : String = ""
var is_wading : bool = false
var is_swimming : bool = false
var was_in_water : bool = false
var is_head_underwater : bool = false
var underwater_blend : float = 0.0
var wet_lens_blend : float = 0.0
var swim_ripple_cooldown : float = 0.0
var idle_water_ripple_cooldown : float = 0.0

# Saved dry-air Environment fog settings for clean underwater restore
var has_saved_air_fog : bool = false
var saved_fog_color : Color = Color(0.80, 0.88, 0.93)
var saved_fog_density : float = 0.0018
var saved_fog_begin : float = 135.0
var saved_fog_end : float = 980.0
var saved_fog_sky_affect : float = 0.04
var saved_vol_fog_enabled : bool = true

# Curated first-person walking spawn points (verified dry ground facing each landmark!)
var walk_spawn_presets : Array = [
	{"name": "Union Parishad Plaza (B01/B02/B03)", "pos": Vector3(4.5, 0.35, 67.5), "yaw_deg": 48.0, "pitch_deg": -2.0},
	{"name": "B03 VIP Fish Pond & Ghat (W05 Water)", "pos": Vector3(-12.6, 0.35, 86.2), "yaw_deg": -112.0, "pitch_deg": -8.0},
	{"name": "Central Checkpoint & Concrete Road (B22/B23)", "pos": Vector3(12.0, 0.35, 22.0), "yaw_deg": 0.0, "pitch_deg": -2.0},
	{"name": "B05 Village Bridge & River (W01 Water)", "pos": Vector3(-8.0, 0.35, -4.5), "yaw_deg": -8.0, "pitch_deg": -4.0},
	{"name": "B24 Village Ferry Ghat & Riverbank", "pos": Vector3(-62.0, 0.35, -13.5), "yaw_deg": 0.0, "pitch_deg": -7.0},
	{"name": "Construction Base Yard (B06-B10)", "pos": Vector3(88.0, 0.35, -72.0), "yaw_deg": -36.0, "pitch_deg": -3.0},
	{"name": "South Bari Village Homesteads", "pos": Vector3(-82.0, 0.35, 88.0), "yaw_deg": 75.0, "pitch_deg": -2.0},
	{"name": "East Bari Village Homesteads", "pos": Vector3(126.0, 0.35, 84.0), "yaw_deg": -65.0, "pitch_deg": -2.0}
]


func _ready():
	floor_max_angle = deg_to_rad(50.0)
	floor_snap_length = 0.28
	safe_margin = 0.008
	max_slides = 6

	resolve_scene_references()
	build_invisible_player_rig()
	build_water_splash_particles()
	build_underwater_and_hud_overlays()
	scan_scene_water_bodies()
	initialize_ripple_slots()

	# Spawn cleanly at Union Parishad Flagpole Plaza facing B01/B02/B03
	teleport_to_walk_preset(0)

	if start_active_on_play and not Engine.is_editor_hint():
		# Start with clean immersive ground view (blueprint markers off; press M anytime to toggle!)
		if ground_markers_root_node != null:
			ground_markers_root_node.visible = false
		if fly_camera_node != null and fly_camera_node.has_method("set_inspector_active"):
			fly_camera_node.set_inspector_active(false)
		set_controller_active(true, true)
	else:
		set_controller_active(false, false)


func resolve_scene_references():
	if fly_camera_path != NodePath(""):
		fly_camera_node = get_node_or_null(fly_camera_path) as Camera3D
	if water_bodies_root_path != NodePath(""):
		water_bodies_root = get_node_or_null(water_bodies_root_path) as Node3D
	if lighting_controller_path != NodePath(""):
		lighting_controller_node = get_node_or_null(lighting_controller_path)
	if world_environment_path != NodePath(""):
		world_environment_node = get_node_or_null(world_environment_path) as WorldEnvironment
	if ground_markers_root_path != NodePath(""):
		ground_markers_root_node = get_node_or_null(ground_markers_root_path) as Node3D
	if status_banner_label_path != NodePath(""):
		status_banner_label = get_node_or_null(status_banner_label_path) as Label


# Build invisible human-scale collision capsule + head bob pivot + eye Camera3D
func build_invisible_player_rig():
	body_collision_shape = CollisionShape3D.new()
	body_collision_shape.name = "InvisibleBodyCapsule"
	var capsule : CapsuleShape3D = CapsuleShape3D.new()
	capsule.radius = CAPSULE_RADIUS
	capsule.height = CAPSULE_HEIGHT
	body_collision_shape.shape = capsule
	body_collision_shape.position = Vector3(0.0, CAPSULE_HEIGHT * 0.5, 0.0)
	add_child(body_collision_shape)

	head_pivot = Node3D.new()
	head_pivot.name = "HeadPivot"
	head_pivot.position = Vector3(0.0, STAND_EYE_HEIGHT, 0.0)
	add_child(head_pivot)

	fp_camera = Camera3D.new()
	fp_camera.name = "FirstPersonCamera"
	fp_camera.fov = BASE_FOV
	fp_camera.near = 0.08
	fp_camera.far = 2400.0
	head_pivot.add_child(fp_camera)


# Build deterministic 1-draw-call pooled 3D water droplets + underwater air bubbles (MultiMeshInstance3D)
func build_water_splash_particles():
	splash_multimesh = MultiMesh.new()
	splash_multimesh.transform_format = MultiMesh.TRANSFORM_3D
	splash_multimesh.use_colors = true
	splash_multimesh.instance_count = SPLASH_DROPLET_POOL_SIZE

	var droplet_mesh : SphereMesh = SphereMesh.new()
	droplet_mesh.radius = 0.044
	droplet_mesh.height = 0.088
	droplet_mesh.radial_segments = 8
	droplet_mesh.rings = 5

	var droplet_mat : StandardMaterial3D = StandardMaterial3D.new()
	droplet_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	droplet_mat.shading_mode = BaseMaterial3D.SHADING_MODE_PER_PIXEL
	droplet_mat.vertex_color_use_as_albedo = true
	droplet_mat.albedo_color = Color(0.95, 0.99, 1.0, 0.90)
	droplet_mat.emission_enabled = true
	droplet_mat.emission = Color(0.76, 0.92, 0.94)
	droplet_mat.emission_energy_multiplier = 0.35
	droplet_mat.roughness = 0.08
	droplet_mat.specular_mode = BaseMaterial3D.SPECULAR_SCHLICK_GGX
	droplet_mesh.material = droplet_mat
	splash_multimesh.mesh = droplet_mesh

	splash_multimesh_node = MultiMeshInstance3D.new()
	splash_multimesh_node.name = "InteractiveWaterSplashDroplets"
	splash_multimesh_node.multimesh = splash_multimesh
	splash_multimesh_node.top_level = true
	splash_multimesh_node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	splash_multimesh_node.extra_cull_margin = 250.0
	add_child(splash_multimesh_node)

	splash_droplets.clear()
	var hidden_xform : Transform3D = Transform3D(Basis.from_scale(Vector3.ZERO), Vector3(0.0, -500.0, 0.0))
	for i in range(SPLASH_DROPLET_POOL_SIZE):
		splash_droplets.append({
			"active": false,
			"pos": Vector3(0.0, -500.0, 0.0),
			"vel": Vector3.ZERO,
			"age": 0.0,
			"life": 0.65,
			"base_scale": 1.0,
			"is_bubble": false,
			"water_y": -0.45,
			"color": Color(0.95, 0.99, 1.0, 0.9)
		})
		splash_multimesh.set_instance_transform(i, hidden_xform)
		splash_multimesh.set_instance_color(i, Color(1.0, 1.0, 1.0, 0.0))


# Build fullscreen underwater refraction/caustic tint overlay + minimal subtle center dot
func build_underwater_and_hud_overlays():
	overlay_layer = CanvasLayer.new()
	overlay_layer.name = "FirstPersonOverlayLayer"
	overlay_layer.layer = 8
	add_child(overlay_layer)

	underwater_rect = ColorRect.new()
	underwater_rect.name = "UnderwaterAtmosphereRect"
	underwater_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	underwater_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	underwater_rect.color = Color(1.0, 1.0, 1.0, 1.0)
	underwater_rect.visible = false

	var underwater_shader : Shader = load("res://shaders/underwater_overlay.gdshader") as Shader
	if underwater_shader != null:
		underwater_shader_mat = ShaderMaterial.new()
		underwater_shader_mat.shader = underwater_shader
		underwater_shader_mat.set_shader_parameter("submerge_amount", 0.0)
		underwater_shader_mat.set_shader_parameter("wet_lens_amount", 0.0)
		underwater_shader_mat.set_shader_parameter("water_depth_meters", 0.5)
		underwater_rect.material = underwater_shader_mat
	overlay_layer.add_child(underwater_rect)

	# Tiny crisp subtle center reticle dot for natural first-person spatial grounding
	crosshair_dot = ColorRect.new()
	crosshair_dot.name = "CenterCrosshairDot"
	crosshair_dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	crosshair_dot.color = Color(1.0, 0.98, 0.92, 0.55)
	crosshair_dot.size = Vector2(4.0, 4.0)
	crosshair_dot.set_anchors_preset(Control.PRESET_CENTER)
	crosshair_dot.offset_left = -2.0
	crosshair_dot.offset_top = -2.0
	crosshair_dot.offset_right = 2.0
	crosshair_dot.offset_bottom = 2.0
	overlay_layer.add_child(crosshair_dot)


# Auto-discover all water planes (VillageRiverWater, W02_Water..W06_Water) and cache their shader materials
func scan_scene_water_bodies():
	water_zones.clear()
	water_shader_materials.clear()
	if water_bodies_root == null:
		return

	for child in water_bodies_root.get_children():
		if child is MeshInstance3D:
			var water_mesh_node : MeshInstance3D = child as MeshInstance3D
			var half_x : float = 12.0
			var half_z : float = 12.0
			if water_mesh_node.mesh is PlaneMesh:
				var plane_sz : Vector2 = (water_mesh_node.mesh as PlaneMesh).size
				half_x = plane_sz.x * 0.5
				half_z = plane_sz.y * 0.5
			elif water_mesh_node.mesh != null:
				var local_aabb : AABB = water_mesh_node.mesh.get_aabb()
				half_x = local_aabb.size.x * 0.5
				half_z = local_aabb.size.z * 0.5

			var center : Vector3 = water_mesh_node.global_position
			water_zones.append({
				"name": water_mesh_node.name,
				"water_y": center.y,
				"min_x": center.x - half_x,
				"max_x": center.x + half_x,
				"min_z": center.z - half_z,
				"max_z": center.z + half_z
			})

			var mat : Material = water_mesh_node.material_override
			if mat == null and water_mesh_node.mesh != null:
				mat = water_mesh_node.mesh.surface_get_material(0)
			if mat is ShaderMaterial and not water_shader_materials.has(mat):
				water_shader_materials.append(mat)


func initialize_ripple_slots():
	ripple_ring_slots.clear()
	for _i in range(RIPPLE_SLOT_COUNT):
		ripple_ring_slots.append({"pos": Vector2.ZERO, "age": -1.0, "strength": 0.0})


# Activate or deactivate First-Person Roaming Mode cleanly (paired with MapInspectorCamera via V key)
func set_controller_active(active : bool, capture_mouse : bool = true):
	is_active_mode = active
	set_physics_process(active)
	set_process(active)
	set_process_unhandled_input(active)

	if crosshair_dot != null:
		crosshair_dot.visible = active

	if active:
		if fp_camera != null:
			fp_camera.current = true
		if capture_mouse and DisplayServer.get_name() != "headless":
			Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)
			is_mouse_captured = true
			_mouse_warp_ignore_timer = 0.25
		else:
			is_mouse_captured = false
		update_hud_banner()
	else:
		is_mouse_captured = false
		if is_head_underwater:
			is_head_underwater = false
			restore_air_environment_fog()
		underwater_blend = 0.0
		wet_lens_blend = 0.0
		if underwater_rect != null:
			underwater_rect.visible = false
		push_idle_water_uniforms()


# Lock or release player movement while seated inside a moving rural Nouka ferry boat!
func set_boat_ride_lock(locked : bool, world_position : Vector3, yaw_rad : float):
	is_riding_ferry_boat = locked
	velocity = Vector3.ZERO
	global_position = world_position
	yaw_radians = yaw_rad
	if locked:
		pitch_radians = deg_to_rad(-4.0)
	rotation = Vector3(0.0, yaw_radians, 0.0)
	if body_collision_shape != null:
		body_collision_shape.disabled = locked
	if locked:
		is_crouching = false
		is_swimming = false
		is_wading = false
		was_in_water = false
		landing_dip_y = 0.0
		landing_dip_vel = 0.0
		step_smooth_offset = 0.0
	else:
		if fp_camera != null:
			fp_camera.rotation = Vector3(pitch_radians, 0.0, 0.0)


# Update seated player transform gently with the Nouka boat's water motion (mouse look stays 360-deg free!)
func update_boat_ride_pose(world_seat_position : Vector3, boat_pitch_rad : float, boat_roll_rad : float):
	global_position = world_seat_position
	velocity = Vector3.ZERO
	if head_pivot != null:
		head_pivot.position = Vector3(0.0, STAND_EYE_HEIGHT - 0.34, 0.0)
	if fp_camera != null:
		fp_camera.rotation = Vector3(pitch_radians + boat_pitch_rad * 0.45, 0.0, boat_roll_rad * 0.55)


# Teleport local First-Person player cleanly to an assigned role's starting landmark
func teleport_to_custom_spawn(world_position : Vector3, yaw_degrees : float, pitch_degrees : float = -2.0):
	global_position = world_position
	velocity = Vector3.ZERO
	yaw_radians = deg_to_rad(yaw_degrees)
	pitch_radians = deg_to_rad(pitch_degrees)
	_mouse_warp_ignore_timer = 0.20
	rotation.y = yaw_radians
	if head_pivot != null:
		head_pivot.rotation = Vector3(pitch_radians, 0.0, 0.0)
	if fp_camera != null:
		fp_camera.rotation = Vector3.ZERO


# Switch seamlessly to the Free-Fly Overview Camera (pressing V)
func switch_to_fly_overview_camera():
	set_controller_active(false, false)
	if fly_camera_node != null:
		if fly_camera_node.has_method("sync_and_activate_from_player"):
			var elevated_pos : Vector3 = global_position + Vector3(0.0, 6.5, 0.0)
			fly_camera_node.sync_and_activate_from_player(elevated_pos, yaw_radians, clamp(pitch_radians - 0.18, -1.2, 0.6))
		elif fly_camera_node.has_method("set_inspector_active"):
			fly_camera_node.set_inspector_active(true)
		else:
			fly_camera_node.current = true
			Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)


func _unhandled_input(input_event : InputEvent):
	if not is_active_mode:
		return

	if input_event is InputEventMouseMotion and is_mouse_captured:
		if _mouse_warp_ignore_timer > 0.0:
			return
		var mm : InputEventMouseMotion = input_event as InputEventMouseMotion
		yaw_radians -= mm.relative.x * MOUSE_SENSITIVITY
		pitch_radians = clamp(pitch_radians - (mm.relative.y * MOUSE_SENSITIVITY), deg_to_rad(-84.0), deg_to_rad(84.0))
		rotation.y = yaw_radians

	elif input_event is InputEventMouseButton:
		var mb : InputEventMouseButton = input_event as InputEventMouseButton
		if mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT and not is_mouse_captured:
			Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)
			is_mouse_captured = true

	elif input_event is InputEventKey and input_event.pressed and not input_event.echo:
		var ke : InputEventKey = input_event as InputEventKey
		if ke.keycode == KEY_ESCAPE:
			if is_mouse_captured:
				Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
				is_mouse_captured = false
			else:
				Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)
				is_mouse_captured = true
		elif ke.keycode == KEY_F3:
			if lighting_controller_node != null and lighting_controller_node.has_method("cycle_quality_tier"):
				lighting_controller_node.cycle_quality_tier()
				has_saved_air_fog = false
		elif ke.keycode == KEY_F11 or (ke.keycode == KEY_ENTER and ke.alt_pressed):
			toggle_fullscreen_mode()
		elif ke.keycode == KEY_H:
			toggle_hud_visibility()
		elif ke.keycode == KEY_V:
			switch_to_fly_overview_camera()
		elif ke.keycode == KEY_TAB:
			var next_idx : int = (current_walk_preset_index + 1) % walk_spawn_presets.size()
			teleport_to_walk_preset(next_idx)
		elif ke.keycode == KEY_M:
			if ground_markers_root_node != null:
				ground_markers_root_node.visible = not ground_markers_root_node.visible
				if fly_camera_node != null and "is_ground_markers_visible" in fly_camera_node:
					fly_camera_node.is_ground_markers_visible = ground_markers_root_node.visible
		elif ke.keycode == KEY_G:
			if lighting_controller_node != null and lighting_controller_node.has_method("set_film_grading_enabled"):
				lighting_controller_node.set_film_grading_enabled(not lighting_controller_node.is_film_grading_enabled)
		elif ke.keycode == KEY_1:
			apply_lighting_and_sync_fog(1)
		elif ke.keycode == KEY_2:
			apply_lighting_and_sync_fog(2)
		elif ke.keycode == KEY_3:
			apply_lighting_and_sync_fog(3)


func apply_lighting_and_sync_fog(phase_num : int):
	if lighting_controller_node != null and lighting_controller_node.has_method("apply_lighting_phase"):
		lighting_controller_node.apply_lighting_phase(phase_num)
	has_saved_air_fog = false
	if is_head_underwater:
		apply_underwater_environment_fog()


# Safely place player on ground at a curated village walking preset
func teleport_to_walk_preset(preset_index : int):
	current_walk_preset_index = preset_index % walk_spawn_presets.size()
	var preset : Dictionary = walk_spawn_presets[current_walk_preset_index]
	var target_pos : Vector3 = preset["pos"]

	# Probe downward against live terrain/building collisions to land cleanly on feet
	var world_state : PhysicsDirectSpaceState3D = get_world_3d().direct_space_state if is_inside_tree() else null
	if world_state != null:
		var ray_from : Vector3 = Vector3(target_pos.x, target_pos.y + 10.0, target_pos.z)
		var ray_to : Vector3 = Vector3(target_pos.x, target_pos.y - 6.0, target_pos.z)
		var query : PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(ray_from, ray_to)
		query.exclude = [get_rid()]
		var hit : Dictionary = world_state.intersect_ray(query)
		if not hit.is_empty():
			target_pos.y = hit["position"].y + 0.06

	global_position = target_pos
	velocity = Vector3.ZERO
	yaw_radians = deg_to_rad(float(preset["yaw_deg"]))
	pitch_radians = deg_to_rad(float(preset["pitch_deg"]))
	rotation = Vector3(0.0, yaw_radians, 0.0)
	step_smooth_offset = 0.0
	landing_dip_y = 0.0
	landing_dip_vel = 0.0
	update_camera_transform_immediate()


# Public test helper to drive yaw/pitch programmatically during verification
func set_look_angles_deg(yaw_deg : float, pitch_deg : float):
	yaw_radians = deg_to_rad(yaw_deg)
	pitch_radians = clamp(deg_to_rad(pitch_deg), deg_to_rad(-84.0), deg_to_rad(84.0))
	rotation = Vector3(0.0, yaw_radians, 0.0)
	update_camera_transform_immediate()


func update_camera_transform_immediate():
	if head_pivot != null:
		head_pivot.position = Vector3(0.0, current_eye_height, 0.0)
	if fp_camera != null:
		fp_camera.position = Vector3.ZERO
		fp_camera.rotation = Vector3(pitch_radians, 0.0, 0.0)


func _physics_process(delta : float):
	if _mouse_warp_ignore_timer > 0.0:
		_mouse_warp_ignore_timer = maxf(0.0, _mouse_warp_ignore_timer - delta)
	if not is_active_mode:
		return
	if is_riding_ferry_boat:
		update_interactive_water_fx(delta)
		return

	previous_vertical_velocity = velocity.y
	update_water_submersion_state()

	# Gather movement keys (WASD + Arrow fallback)
	var input_vec : Vector2 = Vector2.ZERO
	if Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP):
		input_vec.y -= 1.0
	if Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN):
		input_vec.y += 1.0
	if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT):
		input_vec.x -= 1.0
	if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT):
		input_vec.x += 1.0
	if input_vec.length_squared() > 1.0:
		input_vec = input_vec.normalized()

	var want_sprint : bool = Input.is_key_pressed(KEY_SHIFT)
	var want_dive_or_crouch : bool = Input.is_key_pressed(KEY_CTRL) or Input.is_key_pressed(KEY_C)
	var jump_held : bool = Input.is_key_pressed(KEY_SPACE)

	if Input.is_key_pressed(KEY_SPACE):
		if jump_buffer_timer <= 0.0 and not is_swimming:
			jump_buffer_timer = JUMP_BUFFER_MAX
	else:
		jump_buffer_timer = max(jump_buffer_timer - delta, 0.0)

	# Handle initial water entry splash (jumping or running straight into pond/river!)
	if (is_wading or is_swimming) and not was_in_water:
		var plunge_speed : float = abs(min(previous_vertical_velocity, 0.0))
		var horiz_speed : float = Vector2(velocity.x, velocity.z).length()
		var impact_strength : float = clamp(0.65 + (plunge_speed * 0.19) + (horiz_speed * 0.08), 0.65, 1.85)
		var drop_count : int = int(clamp(14.0 + (plunge_speed * 4.5) + (horiz_speed * 2.0), 14.0, 44.0))
		emit_water_ripple(Vector2(global_position.x, global_position.z), impact_strength)
		emit_water_splash_burst(Vector3(global_position.x, active_water_surface_y + 0.04, global_position.z), drop_count, 1.5 + (plunge_speed * 0.25))
		# Soften downward plunge velocity cleanly upon hitting deep water
		if plunge_speed > 2.0:
			velocity.y *= 0.35
	was_in_water = is_wading or is_swimming

	if is_swimming:
		is_crouching = false
		process_swimming_physics(delta, input_vec, want_sprint, jump_held, want_dive_or_crouch)
	else:
		is_crouching = want_dive_or_crouch and not want_sprint
		process_ground_and_wading_physics(delta, input_vec, want_sprint)

	# Keep inside 380x230m village world boundary cleanly
	global_position.x = clamp(global_position.x, -186.0, 186.0)
	global_position.z = clamp(global_position.z, -111.0, 111.0)
	if global_position.y < -12.0:
		teleport_to_walk_preset(current_walk_preset_index)

	# Update head-bobbing, landing spring, FOV & underwater effects
	update_head_bob_and_camera_feel(delta, input_vec, want_sprint)
	update_interactive_water_fx(delta)


# Check player feet against all detected water bodies (W01 river + W02..W06 ponds)
func update_water_submersion_state():
	var px : float = global_position.x
	var pz : float = global_position.z
	var best_submersion : float = 0.0
	var best_y : float = -999.0
	var best_name : String = ""

	for zone in water_zones:
		if px >= zone["min_x"] and px <= zone["max_x"] and pz >= zone["min_z"] and pz <= zone["max_z"]:
			var wy : float = zone["water_y"]
			var depth : float = wy - global_position.y
			if depth > best_submersion:
				best_submersion = depth
				best_y = wy
				best_name = zone["name"]

	in_water_submersion = best_submersion
	active_water_surface_y = best_y
	active_water_name = best_name
	is_swimming = in_water_submersion >= WATER_SWIM_START_DEPTH
	is_wading = (in_water_submersion >= WATER_WADE_START_DEPTH) and (not is_swimming)


# Natural walking, sprinting, crouching, jumping, stair step-up & shallow water wading
func process_ground_and_wading_physics(delta : float, input_vec : Vector2, want_sprint : bool):
	var forward_dir : Vector3 = -global_transform.basis.z
	var right_dir : Vector3 = global_transform.basis.x
	var wish_dir : Vector3 = (right_dir * input_vec.x) - (forward_dir * input_vec.y)
	wish_dir.y = 0.0
	if wish_dir.length_squared() > 0.0001:
		wish_dir = wish_dir.normalized()

	var target_speed : float = WALK_SPEED
	if is_crouching:
		target_speed = CROUCH_SPEED
	elif want_sprint and input_vec.y < 0.2:
		target_speed = SPRINT_SPEED

	# Progressive water wading drag (ankles feel light resistance, waist-deep feels weighty!)
	var wade_factor : float = 0.0
	if is_wading:
		wade_factor = clamp((in_water_submersion - WATER_WADE_START_DEPTH) / (WATER_SWIM_START_DEPTH - WATER_WADE_START_DEPTH), 0.0, 1.0)
		target_speed *= lerp(0.92, 0.46, wade_factor)

	var horiz_vel : Vector3 = Vector3(velocity.x, 0.0, velocity.z)
	var target_horiz : Vector3 = wish_dir * target_speed
	var accel_rate : float = GROUND_ACCEL if wish_dir.length_squared() > 0.01 else GROUND_DECEL
	if not is_on_floor():
		accel_rate = AIR_ACCEL
	elif is_wading:
		accel_rate = lerp(accel_rate, WATER_DRAG_ACCEL, wade_factor)

	horiz_vel = horiz_vel.move_toward(target_horiz, accel_rate * target_speed * delta * 0.45 + (accel_rate * delta))
	velocity.x = horiz_vel.x
	velocity.z = horiz_vel.z

	# Coyote time & responsive buffered jump
	if is_on_floor():
		coyote_timer = COYOTE_TIME_MAX
	else:
		coyote_timer = max(coyote_timer - delta, 0.0)

	if jump_buffer_timer > 0.0 and coyote_timer > 0.0:
		var jump_scale : float = lerp(1.0, 0.72, wade_factor)
		velocity.y = JUMP_VELOCITY * jump_scale
		coyote_timer = 0.0
		jump_buffer_timer = 0.0
		# Subtle launch kick feel + wading jump splash!
		landing_dip_vel += 0.75
		landing_pitch += deg_to_rad(1.6)
		if is_wading:
			emit_water_ripple(Vector2(global_position.x, global_position.z), 0.95)
			emit_water_splash_burst(Vector3(global_position.x, active_water_surface_y + 0.04, global_position.z), 16, 2.2)

	# Gravity (softened slightly by buoyancy when wading waist-deep)
	if not is_on_floor():
		var eff_gravity : float = lerp(GRAVITY, GRAVITY * 0.62, wade_factor)
		velocity.y -= eff_gravity * delta

	# Automatic stair/ghat step-up assist BEFORE move_and_slide when pushing into a riser
	var pre_move_y : float = global_position.y
	var stepped_up_stair : bool = false
	if (is_on_floor() or was_on_floor) and not is_swimming and velocity.y <= 0.15:
		var intent_dir : Vector3 = wish_dir
		if intent_dir.length_squared() < 0.01 and horiz_vel.length() > 0.25:
			intent_dir = horiz_vel.normalized()
		if intent_dir.length_squared() > 0.01:
			stepped_up_stair = try_step_up_stair(delta, intent_dir, maxf(horiz_vel.length(), target_speed * 0.5))

	move_and_slide()

	# Smooth step-down assist so descending stairs stays glued to steps instead of floating/bouncing
	if not stepped_up_stair and was_on_floor and not is_on_floor() and not is_swimming and velocity.y <= 0.05:
		try_snap_down_stair()

	# Smooth any sudden step-up elevation change so the eye camera glides fluidly up stairs
	var post_step_delta : float = global_position.y - pre_move_y
	if is_on_floor() and post_step_delta > 0.03 and post_step_delta <= STEP_MAX_HEIGHT + 0.06 and velocity.y <= 0.15:
		step_smooth_offset = clampf(step_smooth_offset - post_step_delta, -STEP_MAX_HEIGHT, STEP_MAX_HEIGHT)

	# Detect landing impact for organic knee-compression camera dip
	if is_on_floor() and not was_on_floor:
		var fall_speed : float = abs(min(previous_vertical_velocity, 0.0))
		if fall_speed > 1.8:
			var dip_strength : float = clamp(fall_speed * 0.022, 0.035, 0.17)
			landing_dip_vel -= dip_strength * 14.0
			landing_pitch -= clamp(deg_to_rad(fall_speed * 0.42), deg_to_rad(0.8), deg_to_rad(3.2))
			if is_wading:
				emit_water_ripple(Vector2(global_position.x, global_position.z), clamp(fall_speed * 0.18, 0.6, 1.4))
				emit_water_splash_burst(Vector3(global_position.x, active_water_surface_y + 0.03, global_position.z), 14, 1.8)

	was_on_floor = is_on_floor()


# Bulletproof FPS stair/curb/plinth step-up: detects any blocked riser (including capsule bottom
# hemisphere contacts), probes the true tread height with vertical raycasts, verifies full capsule
# clearance at the elevated step, and glides smoothly upward with zero jumping required!
func try_step_up_stair(delta : float, move_dir_xz : Vector3, move_speed : float) -> bool:
	var step_dir : Vector3 = Vector3(move_dir_xz.x, 0.0, move_dir_xz.z)
	if step_dir.length_squared() < 0.0001:
		return false
	step_dir = step_dir.normalized()

	# Probe at least 0.10m ahead so high framerates (100+ FPS) never miss a riser on tiny delta
	var frame_dist : float = move_speed * delta
	var check_dist : float = maxf(frame_dist + 0.04, 0.10)
	var wall_col : KinematicCollision3D = KinematicCollision3D.new()
	if not test_move(global_transform, step_dir * check_dist, wall_col):
		return false

	# Ignore gentle walkable ramps (floor_max_angle handles those natively)
	if wall_col.get_normal().y >= STEP_MIN_NORMAL_Y:
		return false

	var world_state : PhysicsDirectSpaceState3D = get_world_3d().direct_space_state
	if world_state == null:
		return false

	# Cast vertical tread-finder rays just ahead of the capsule's front rim (center + left/right fan)
	var right_vec : Vector3 = Vector3(-step_dir.z, 0.0, step_dir.x)
	var probe_offsets : Array[Vector3] = [
		step_dir * (CAPSULE_RADIUS + 0.05),
		step_dir * (CAPSULE_RADIUS + 0.12),
		step_dir * (CAPSULE_RADIUS + 0.06) + right_vec * 0.14,
		step_dir * (CAPSULE_RADIUS + 0.06) - right_vec * 0.14,
	]

	var best_step_y : float = -9999.0
	var found_walkable_tread : bool = false
	for offset_vec in probe_offsets:
		var ray_origin : Vector3 = global_position + offset_vec + Vector3(0.0, STEP_MAX_HEIGHT + STEP_RAY_CLEARANCE, 0.0)
		var ray_end : Vector3 = global_position + offset_vec + Vector3(0.0, 0.015, 0.0)
		var ray_query : PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(ray_origin, ray_end)
		ray_query.exclude = [get_rid()]
		ray_query.hit_from_inside = false
		var ray_hit : Dictionary = world_state.intersect_ray(ray_query)
		if ray_hit.is_empty():
			continue
		var hit_normal : Vector3 = ray_hit["normal"]
		if hit_normal.y < STEP_MIN_NORMAL_Y:
			continue
		var rise_height : float = float(ray_hit["position"].y) - global_position.y
		if rise_height >= 0.02 and rise_height <= STEP_MAX_HEIGHT:
			if not found_walkable_tread or float(ray_hit["position"].y) < best_step_y:
				# Pick the lowest valid walkable tread right in front of us (never skip over steps!)
				best_step_y = float(ray_hit["position"].y)
				found_walkable_tread = true

	if not found_walkable_tread:
		return false

	var exact_rise : float = (best_step_y - global_position.y) + 0.018
	if exact_rise <= 0.02 or exact_rise > STEP_MAX_HEIGHT + 0.03:
		return false

	# Verify the full human capsule has clean headroom to rise onto this step
	var lift_vec : Vector3 = Vector3(0.0, exact_rise, 0.0)
	if test_move(global_transform, lift_vec):
		return false

	var lifted_xform : Transform3D = global_transform
	lifted_xform.origin += lift_vec

	# Verify the lifted capsule can actually advance forward onto the step (blocks sheer walls/railings!)
	var forward_advance : float = maxf(frame_dist, 0.045)
	var forward_col : KinematicCollision3D = KinematicCollision3D.new()
	if test_move(lifted_xform, step_dir * forward_advance, forward_col):
		# Allow tiny partial advance if approaching the next riser on tight staircases
		var safe_travel : Vector3 = forward_col.get_travel()
		if safe_travel.length() < 0.012:
			return false
		forward_advance = safe_travel.length()

	# Apply smooth step-up (camera step_smooth_offset cancels visual snap automatically!)
	global_position = lifted_xform.origin + step_dir * forward_advance
	if velocity.y < 0.0:
		velocity.y = 0.0
	return true


# Keep feet smoothly snapped to descending stair treads so walking downstairs never floats or bounces
func try_snap_down_stair():
	var down_col : KinematicCollision3D = KinematicCollision3D.new()
	var max_drop : float = STEP_MAX_HEIGHT + 0.04
	if not test_move(global_transform, Vector3(0.0, -max_drop, 0.0), down_col):
		return
	if down_col.get_normal().y < STEP_MIN_NORMAL_Y:
		return
	var drop_dist : float = down_col.get_travel().length()
	if drop_dist > 0.02 and drop_dist <= max_drop:
		global_position.y -= drop_dist
		step_smooth_offset = clampf(step_smooth_offset + drop_dist, -STEP_MAX_HEIGHT, STEP_MAX_HEIGHT)
		apply_floor_snap()


# Buoyant deep-water swimming, surface treading, diving (Ctrl/C), and shore-exit hop (Space)
func process_swimming_physics(delta : float, input_vec : Vector2, want_sprint : bool, jump_held : bool, dive_held : bool):
	coyote_timer = 0.0
	was_on_floor = false

	# 3D swim look direction (look down + W dives naturally; look level + W glides across surface!)
	var cam_basis : Basis = fp_camera.global_transform.basis if fp_camera != null else global_transform.basis
	var swim_forward : Vector3 = -cam_basis.z
	var swim_right : Vector3 = cam_basis.x
	swim_right.y = 0.0
	if swim_right.length_squared() > 0.0001:
		swim_right = swim_right.normalized()

	# Prevent accidental upward launch out of water just by looking up while pressing W
	if not is_head_underwater and swim_forward.y > 0.12:
		swim_forward.y = 0.12
		swim_forward = swim_forward.normalized()

	var wish_3d : Vector3 = (swim_right * input_vec.x) - (swim_forward * input_vec.y)
	var max_swim_speed : float = SWIM_SPRINT_SPEED if want_sprint else SWIM_SPEED
	var target_vel : Vector3 = wish_3d * max_swim_speed

	# Vertical buoyancy + Space swim up / Ctrl dive down
	var depth_error : float = in_water_submersion - WATER_FLOAT_TARGET_DEPTH
	var gentle_buoyancy : float = clamp(depth_error * 3.8, -1.6, 2.4)

	if jump_held:
		# Near water surface -> crisp upward surface hop so climbing onto ghat steps or riverbank feels effortless!
		if in_water_submersion < WATER_FLOAT_TARGET_DEPTH + 0.25 and is_on_wall():
			velocity.y = 4.9
			target_vel.y = 4.9
			emit_water_ripple(Vector2(global_position.x, global_position.z), 1.15)
			emit_water_splash_burst(Vector3(global_position.x, active_water_surface_y + 0.04, global_position.z), 18, 2.2)
		else:
			target_vel.y = max(target_vel.y, 2.8)
	elif dive_held:
		target_vel.y = -2.65
	else:
		# Natural gentle buoyancy floats chin right above surface when not actively diving
		if abs(input_vec.y) < 0.05 or not is_head_underwater:
			target_vel.y += gentle_buoyancy

	# Clamp top float height unless hopping onto shore so swimmer never bob-flies above surface
	if not jump_held and global_position.y > (active_water_surface_y - WATER_SWIM_START_DEPTH - 0.08):
		if target_vel.y > 0.0 and not is_on_wall():
			target_vel.y *= 0.25

	velocity = velocity.lerp(target_vel, clamp(WATER_DRAG_ACCEL * delta, 0.0, 1.0))
	move_and_slide()

	# Emit rhythmic swim stroke ripples & surface splash spray while swimming
	var swim_speed_xz : float = Vector2(velocity.x, velocity.z).length()
	swim_ripple_cooldown -= delta
	if swim_speed_xz > 0.55 and swim_ripple_cooldown <= 0.0 and not is_head_underwater:
		swim_ripple_cooldown = 0.48 if want_sprint else 0.68
		var stroke_offset : Vector3 = (global_transform.basis.x * (0.35 if int(idle_breath_time * 3.0) % 2 == 0 else -0.35))
		var splash_pos : Vector3 = Vector3(global_position.x + stroke_offset.x, active_water_surface_y + 0.03, global_position.z + stroke_offset.z)
		emit_water_ripple(Vector2(splash_pos.x, splash_pos.z), 0.72 if want_sprint else 0.52)
		emit_water_splash_burst(splash_pos, 10 if want_sprint else 6, 1.45)


# Organic human head-bobbing (figure-8 walk/run gait, footfall water kicks, landing spring & swim swell)
func update_head_bob_and_camera_feel(delta : float, input_vec : Vector2, want_sprint : bool):
	idle_breath_time += delta

	# Smooth stand <-> crouch eye height & stair step-up vertical smoothing
	var target_eye : float = CROUCH_EYE_HEIGHT if is_crouching else STAND_EYE_HEIGHT
	current_eye_height = lerp(current_eye_height, target_eye, clamp(10.0 * delta, 0.0, 1.0))
	step_smooth_offset = lerp(step_smooth_offset, 0.0, clamp(16.0 * delta, 0.0, 1.0))

	# Spring-damper for jump launch & landing compression dip
	var spring_force : float = (-landing_dip_y * 155.0) - (landing_dip_vel * 16.5)
	landing_dip_vel += spring_force * delta
	landing_dip_y = clamp(landing_dip_y + (landing_dip_vel * delta), -0.22, 0.12)
	landing_pitch = lerp(landing_pitch, 0.0, clamp(10.5 * delta, 0.0, 1.0))

	var horiz_speed : float = Vector2(velocity.x, velocity.z).length()
	var target_bob : Vector3 = Vector3.ZERO
	var target_roll : float = -input_vec.x * deg_to_rad(1.25)
	var target_pitch_bob : float = 0.0

	if is_swimming:
		# Smooth rhythmic water-swell + gentle swimming stroke sway
		var swim_t : float = clamp(horiz_speed / SWIM_SPEED, 0.0, 1.4)
		gait_phase += delta * (2.6 + (swim_t * 3.8))
		target_bob.y = (sin(gait_phase) * 0.048) + (sin(idle_breath_time * 1.9) * 0.022)
		target_bob.x = cos(gait_phase * 0.5) * 0.036 * (0.35 + swim_t * 0.65)
		target_roll += cos(gait_phase * 0.5) * deg_to_rad(1.8) * (0.35 + swim_t * 0.65)
		target_pitch_bob = sin(gait_phase) * deg_to_rad(0.9)
	# Smooth natural human figure-8 walk & sprint gait cycle (weighty, never jittery!)
	elif is_on_floor() and horiz_speed > 0.25:
		var speed_ratio : float = clamp(horiz_speed / WALK_SPEED, 0.0, 2.0)
		var is_running : bool = want_sprint and horiz_speed > 4.6 and not is_crouching
		var stride_freq : float = lerp(6.2, 9.2, clamp(speed_ratio, 0.0, 1.0))
		if is_running:
			stride_freq = lerp(9.2, 12.2, clamp((horiz_speed - WALK_SPEED) / (SPRINT_SPEED - WALK_SPEED), 0.0, 1.0))
		if is_wading:
			stride_freq *= 0.78

		gait_phase += delta * stride_freq
		var vert_amp : float = 0.036 if not is_running else 0.064
		var lat_amp : float = 0.018 if not is_running else 0.032
		var roll_amp_deg : float = 0.38 if not is_running else 0.85
		if is_crouching:
			vert_amp = 0.018
			lat_amp = 0.012
			roll_amp_deg = 0.25
		elif is_wading:
			vert_amp *= 0.82
			lat_amp *= 1.12

		var motion_weight : float = clamp(horiz_speed / 2.2, 0.0, 1.0)
		var step_wave : float = sin(gait_phase)
		var vert_cycle : float = -abs(step_wave) + 0.52
		target_bob.y = vert_cycle * vert_amp * motion_weight
		target_bob.x = cos(gait_phase) * lat_amp * motion_weight
		target_roll += cos(gait_phase) * deg_to_rad(roll_amp_deg) * motion_weight
		target_pitch_bob = vert_cycle * deg_to_rad(0.32 if not is_running else 0.65) * motion_weight

		# Trigger footfall splash & GPU water ripple on every step while wading!
		if is_wading and ((prev_step_sine >= 0.0 and step_wave < 0.0) or (prev_step_sine <= 0.0 and step_wave > 0.0)):
			var foot_side : float = 0.16 if step_wave < 0.0 else -0.16
			var foot_pos : Vector3 = global_position + (global_transform.basis.x * foot_side)
			var step_strength : float = clamp(0.48 + (horiz_speed * 0.09), 0.45, 1.15)
			emit_water_ripple(Vector2(foot_pos.x, foot_pos.z), step_strength)
			emit_water_splash_burst(Vector3(foot_pos.x, active_water_surface_y + 0.02, foot_pos.z), 8 if is_running else 5, 1.15 + (horiz_speed * 0.18))
		prev_step_sine = step_wave
	else:
		# Subtle organic breathing motion when standing idle (or airborne)
		target_bob.y = sin(idle_breath_time * 1.75) * 0.008
		target_bob.x = cos(idle_breath_time * 0.88) * 0.004

	bob_offset = bob_offset.lerp(target_bob, clamp(11.5 * delta, 0.0, 1.0))
	bob_roll = lerp(bob_roll, target_roll, clamp(9.5 * delta, 0.0, 1.0))
	bob_pitch = lerp(bob_pitch, target_pitch_bob, clamp(10.0 * delta, 0.0, 1.0))

	if head_pivot != null:
		head_pivot.position = Vector3(0.0, current_eye_height + step_smooth_offset + landing_dip_y, 0.0)
	if fp_camera != null:
		fp_camera.position = bob_offset
		fp_camera.rotation = Vector3(
			clamp(pitch_radians + bob_pitch + landing_pitch, deg_to_rad(-86.0), deg_to_rad(86.0)),
			0.0,
			bob_roll
		)
		# Dynamic responsive FOV (walk 68° -> sprint 75.5° -> underwater 62.5°)
		var target_fov : float = BASE_FOV
		if is_head_underwater:
			target_fov = UNDERWATER_FOV
		elif want_sprint and horiz_speed > 4.2 and not is_swimming:
			target_fov = SPRINT_FOV
		fp_camera.fov = lerp(fp_camera.fov, target_fov, clamp(7.0 * delta, 0.0, 1.0))


# Drive GPU interactive water shader uniforms, idle treading ripples, underwater overlay & fog!
func update_interactive_water_fx(delta : float):
	# Advance ripple ring ages
	for i in range(RIPPLE_SLOT_COUNT):
		var slot : Dictionary = ripple_ring_slots[i]
		if slot["age"] >= 0.0:
			slot["age"] += delta
			if slot["age"] > 3.25:
				slot["age"] = -1.0
				slot["strength"] = 0.0

	# Emit gentle ambient rings while standing or treading inside water
	if is_wading or is_swimming:
		idle_water_ripple_cooldown -= delta
		if idle_water_ripple_cooldown <= 0.0:
			idle_water_ripple_cooldown = 1.15 if is_swimming else 1.65
			emit_water_ripple(Vector2(global_position.x, global_position.z), 0.36 if is_swimming else 0.24)

	# Push live body wake + all 8 ripple rings to every village water ShaderMaterial
	var submersion_intensity : float = clamp(in_water_submersion / 0.65, 0.0, 1.0) if (is_wading or is_swimming) else 0.0
	var horiz_speed : float = Vector2(velocity.x, velocity.z).length()
	var wake_vec : Vector4 = Vector4(global_position.x, global_position.z, submersion_intensity, horiz_speed)

	for mat in water_shader_materials:
		mat.set_shader_parameter("player_wake", wake_vec)
		for i in range(RIPPLE_SLOT_COUNT):
			var slot : Dictionary = ripple_ring_slots[i]
			var p : Vector2 = slot["pos"]
			mat.set_shader_parameter("player_ripple_" + str(i), Vector4(p.x, p.y, slot["age"], slot["strength"]))

	# Check exact eye camera elevation against active water surface for underwater immersion!
	var eye_world_y : float = fp_camera.global_position.y if fp_camera != null else (global_position.y + current_eye_height)
	var now_underwater : bool = (is_wading or is_swimming) and (eye_world_y < active_water_surface_y - 0.02)

	if now_underwater and not is_head_underwater:
		is_head_underwater = true
		wet_lens_blend = 1.0
		apply_underwater_environment_fog()
	elif not now_underwater and is_head_underwater:
		is_head_underwater = false
		wet_lens_blend = 1.0
		restore_air_environment_fog()
		# Surface breach splash!
		emit_water_ripple(Vector2(global_position.x, global_position.z), 0.85)
		emit_water_splash_burst(Vector3(global_position.x, active_water_surface_y + 0.04, global_position.z), 12, 1.65)

	if is_head_underwater:
		underwater_blend = lerp(underwater_blend, 1.0, clamp(14.0 * delta, 0.0, 1.0))
	else:
		underwater_blend = lerp(underwater_blend, 0.0, clamp(11.0 * delta, 0.0, 1.0))
		wet_lens_blend = max(wet_lens_blend - (delta * 0.85), 0.0)

	if underwater_rect != null and underwater_shader_mat != null:
		var show_fx : bool = (underwater_blend > 0.005) or (wet_lens_blend > 0.005)
		underwater_rect.visible = show_fx
		if show_fx:
			var cam_depth : float = max(active_water_surface_y - eye_world_y, 0.1)
			underwater_shader_mat.set_shader_parameter("submerge_amount", underwater_blend)
			underwater_shader_mat.set_shader_parameter("wet_lens_amount", wet_lens_blend)
			underwater_shader_mat.set_shader_parameter("water_depth_meters", cam_depth)

	# Emit shimmering rising underwater air bubbles while submerged
	if is_head_underwater:
		bubble_emit_cooldown -= delta
		if bubble_emit_cooldown <= 0.0:
			bubble_emit_cooldown = 0.18
			emit_underwater_bubbles(3)

	update_splash_droplet_pool(delta)


func push_idle_water_uniforms():
	for mat in water_shader_materials:
		mat.set_shader_parameter("player_wake", Vector4.ZERO)


# Record a new expanding GPU water wave ring at world XZ
func emit_water_ripple(world_xz : Vector2, strength : float):
	ripple_ring_slots[next_ripple_slot_index] = {
		"pos": world_xz,
		"age": 0.0,
		"strength": clamp(strength, 0.15, 2.0)
	}
	next_ripple_slot_index = (next_ripple_slot_index + 1) % RIPPLE_SLOT_COUNT


# Burst 3D water spray droplets upward & outward from exact water surface world position
func emit_water_splash_burst(surface_world_pos : Vector3, count : int, upward_speed : float):
	if splash_multimesh == null:
		return
	for _i in range(count):
		var idx : int = splash_droplet_cursor
		splash_droplet_cursor = (splash_droplet_cursor + 1) % SPLASH_DROPLET_POOL_SIZE
		var angle : float = randf() * TAU
		var radial_r : float = randf_range(0.08, 0.42)
		var spawn_pos : Vector3 = surface_world_pos + Vector3(cos(angle) * radial_r, randf_range(0.02, 0.10), sin(angle) * radial_r)
		var out_speed : float = randf_range(0.75, 2.25) * (0.55 + (upward_speed * 0.25))
		var vel : Vector3 = Vector3(
			cos(angle) * out_speed,
			randf_range(0.65, 1.32) * upward_speed,
			sin(angle) * out_speed
		)
		splash_droplets[idx] = {
			"active": true,
			"pos": spawn_pos,
			"vel": vel,
			"age": 0.0,
			"life": randf_range(0.48, 0.85),
			"base_scale": randf_range(0.75, 1.65),
			"is_bubble": false,
			"water_y": surface_world_pos.y,
			"color": Color(randf_range(0.90, 1.0), randf_range(0.96, 1.0), 1.0, randf_range(0.78, 0.96))
		}


# Spawn buoyant glistening underwater air bubbles rising around the player when diving
func emit_underwater_bubbles(count : int):
	if splash_multimesh == null or fp_camera == null:
		return
	var cam_pos : Vector3 = fp_camera.global_position
	var cam_fwd : Vector3 = -fp_camera.global_transform.basis.z
	var cam_right : Vector3 = fp_camera.global_transform.basis.x
	for _i in range(count):
		var idx : int = splash_droplet_cursor
		splash_droplet_cursor = (splash_droplet_cursor + 1) % SPLASH_DROPLET_POOL_SIZE
		var spawn_pos : Vector3 = cam_pos + (cam_fwd * randf_range(0.45, 2.2)) + (cam_right * randf_range(-0.9, 0.9)) + Vector3(0.0, randf_range(-0.65, -0.15), 0.0)
		splash_droplets[idx] = {
			"active": true,
			"pos": spawn_pos,
			"vel": Vector3(randf_range(-0.18, 0.18), randf_range(0.65, 1.25), randf_range(-0.18, 0.18)),
			"age": 0.0,
			"life": randf_range(1.0, 1.8),
			"base_scale": randf_range(0.20, 0.48),
			"is_bubble": true,
			"water_y": active_water_surface_y,
			"color": Color(0.84, 0.99, 0.98, 0.68)
		}


# Advance pooled 3D splash droplets (ballistic arcs) & underwater bubbles in a single MultiMesh pass
func update_splash_droplet_pool(delta : float):
	if splash_multimesh == null:
		return
	var hidden_xform : Transform3D = Transform3D(Basis.from_scale(Vector3.ZERO), Vector3(0.0, -500.0, 0.0))
	for i in range(SPLASH_DROPLET_POOL_SIZE):
		var d : Dictionary = splash_droplets[i]
		if not d["active"]:
			continue
		d["age"] += delta
		var t : float = d["age"] / max(d["life"], 0.01)
		if t >= 1.0:
			d["active"] = false
			splash_multimesh.set_instance_transform(i, hidden_xform)
			splash_multimesh.set_instance_color(i, Color(1.0, 1.0, 1.0, 0.0))
			continue

		var pos : Vector3 = d["pos"]
		var vel : Vector3 = d["vel"]
		if d["is_bubble"]:
			vel.x += sin((idle_breath_time * 5.0) + float(i)) * 0.45 * delta
			vel.z += cos((idle_breath_time * 4.3) + float(i)) * 0.45 * delta
			pos += vel * delta
			if pos.y >= d["water_y"] - 0.02:
				d["active"] = false
				splash_multimesh.set_instance_transform(i, hidden_xform)
				splash_multimesh.set_instance_color(i, Color(1.0, 1.0, 1.0, 0.0))
				continue
		else:
			vel.y -= 10.8 * delta
			vel.x *= max(1.0 - (0.8 * delta), 0.0)
			vel.z *= max(1.0 - (0.8 * delta), 0.0)
			pos += vel * delta
			if pos.y < d["water_y"] - 0.12 and vel.y < 0.0:
				d["active"] = false
				splash_multimesh.set_instance_transform(i, hidden_xform)
				splash_multimesh.set_instance_color(i, Color(1.0, 1.0, 1.0, 0.0))
				continue

		d["pos"] = pos
		d["vel"] = vel
		var fade_env : float = sin(clamp(t, 0.0, 1.0) * PI)
		var sc : float = d["base_scale"] * (0.45 + (0.65 * fade_env))
		var stretch_y : float = sc * (1.0 + clamp(abs(vel.y) * 0.16, 0.0, 0.9)) if not d["is_bubble"] else sc
		var xform : Transform3D = Transform3D(Basis.from_scale(Vector3(sc, stretch_y, sc)), pos)
		var c : Color = d["color"]
		c.a *= clamp(fade_env * 1.4, 0.0, 1.0)
		splash_multimesh.set_instance_transform(i, xform)
		splash_multimesh.set_instance_color(i, c)


func apply_underwater_environment_fog():
	if world_environment_node == null or world_environment_node.environment == null:
		return
	var env : Environment = world_environment_node.environment
	if not has_saved_air_fog:
		saved_fog_color = env.fog_light_color
		saved_fog_density = env.fog_density
		saved_fog_begin = env.fog_depth_begin
		saved_fog_end = env.fog_depth_end
		saved_fog_sky_affect = env.fog_sky_affect
		saved_vol_fog_enabled = env.volumetric_fog_enabled
		has_saved_air_fog = true
	env.fog_light_color = Color(0.08, 0.38, 0.42)
	env.fog_density = 0.065
	env.fog_depth_begin = 0.4
	env.fog_depth_end = 16.5
	env.fog_sky_affect = 0.65
	env.volumetric_fog_enabled = false


func restore_air_environment_fog():
	if world_environment_node == null or world_environment_node.environment == null:
		return
	var env : Environment = world_environment_node.environment
	if has_saved_air_fog:
		env.fog_light_color = saved_fog_color
		env.fog_density = saved_fog_density
		env.fog_depth_begin = saved_fog_begin
		env.fog_depth_end = saved_fog_end
		env.fog_sky_affect = saved_fog_sky_affect
		env.volumetric_fog_enabled = saved_vol_fog_enabled


func _process(_delta : float):
	if is_active_mode:
		update_hud_banner()


func toggle_fullscreen_mode():
	var cur_mode : DisplayServer.WindowMode = DisplayServer.window_get_mode()
	if cur_mode == DisplayServer.WINDOW_MODE_FULLSCREEN or cur_mode == DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	else:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)


func toggle_hud_visibility():
	if status_banner_label != null and status_banner_label.get_parent() is Control:
		var panel : Control = status_banner_label.get_parent() as Control
		panel.visible = not panel.visible


func get_live_village_area_name() -> String:
	var x : float = global_position.x
	var z : float = global_position.z
	if active_water_name == "W05_Water" or (x > -16.0 and x < 16.0 and z > 69.0 and z < 98.0):
		return "VIP Fish Pond & B03 Pavilion"
	if x > -34.0 and x < 42.0 and z > 36.0 and z < 104.0:
		return "Union Parishad Compound (B01/B02)"
	if x > 44.0 and x < 166.0 and z > -112.0 and z < -30.0:
		return "Construction Base (B06-B10)"
	if x > -84.0 and x < -42.0 and z > -52.0 and z < -6.0:
		return "B24 Village Ferry Ghat"
	if x > -28.0 and x < 18.0 and z > -58.0 and z < -2.0:
		return "B05 Village Bridge & River"
	if z > -64.0 and z < -12.0:
		return "Wide Village River"
	if x > -16.0 and x < 36.0 and z > -6.0 and z < 32.0:
		return "Central Checkpoint (B22/B23)"
	if x > -154.0 and x < -42.0 and z > -8.0 and z < 66.0:
		return "Village Haat Market Plaza"
	if x > 70.0 and x < 146.0 and z > -12.0 and z < 52.0:
		return "Union Health Clinic Compound"
	if x > -130.0 and x < -46.0 and z >= 66.0:
		return "South Bari Homesteads"
	if x > 92.0 and x < 168.0 and z >= 52.0:
		return "East Bari Homesteads"
	return "Village Countryside Road"


func update_hud_banner():
	if status_banner_label == null:
		return

	var state_text : String = "WALK"
	var horiz_speed : float = Vector2(velocity.x, velocity.z).length()
	if is_head_underwater:
		state_text = "UNDERWATER (%.1fm)" % max(active_water_surface_y - (global_position.y + current_eye_height), 0.0)
	elif is_swimming:
		state_text = "SWIMMING"
	elif is_wading:
		state_text = "WADING (%.2fm)" % in_water_submersion
	elif not is_on_floor():
		state_text = "JUMP"
	elif is_crouching:
		state_text = "CROUCH"
	elif Input.is_key_pressed(KEY_SHIFT) and horiz_speed > 4.4:
		state_text = "SPRINT"
	elif horiz_speed < 0.15:
		state_text = "IDLE"

	var spot_name : String = get_live_village_area_name()
	var cursor_hint : String = "Esc: Cursor" if is_mouse_captured else "Click: Look"
	status_banner_label.text = (
		"First-Person Walk  |  %s  |  Area: %s  |  X=%.1fm  Y=%.2fm  Z=%.1fm\n"
		% [state_text, spot_name, global_position.x, global_position.y, global_position.z]
		+ "[WASD] Move | [Shift] Run | [Space] Jump/Swim | [Ctrl/C] Dive | [Tab] Teleport | [V] Fly | [F3] Quality | [F11] Fullscreen | [1/2/3] Sky | [%s]"
		% [cursor_hint]
	)
