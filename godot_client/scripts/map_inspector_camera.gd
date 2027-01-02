# File: godot_client/scripts/map_inspector_camera.gd
# Purpose: Free-fly 3D camera controller for inspecting the Village_Map_corruption terrain map,
#          roads, POM depth, grass, lighting, and toggleable ground layout markers.

extends Camera3D

# References to optional scene controllers and HUD labels
@export var lighting_controller_path : NodePath
@export var ground_markers_root_path : NodePath
@export var status_banner_label_path : NodePath
@export var first_person_player_path : NodePath

# Movement and mouse look settings
var base_fly_speed_meters_per_second : float = 28.0
var fast_fly_speed_meters_per_second : float = 75.0
var mouse_look_sensitivity : float = 0.0028

var camera_yaw_radians : float = 0.0
var camera_pitch_radians : float = -0.45
var is_right_mouse_looking : bool = false
var is_ground_markers_visible : bool = true
var current_zone_preset_index : int = 0
var is_inspector_active : bool = true

var lighting_controller_node : Node = null
var ground_markers_root_node : Node3D = null
var status_banner_label : Label = null
var first_person_player_node : Node = null

# Curated camera viewpoints covering every compound, lush 3-tier grass meadow, concrete courtyard, and wide river
var zone_viewpoint_presets : Array = [
	{"zone_name": "Village_Map_corruption Overview", "camera_position": Vector3(0.0, 92.0, 118.0), "yaw_degrees": 0.0, "pitch_degrees": -40.0},
	{"zone_name": "South Bari Homesteads (5 Hybrid Tin Houses)", "camera_position": Vector3(-84.0, 12.0, 108.0), "yaw_degrees": 14.0, "pitch_degrees": -22.0},
	{"zone_name": "East Bari Homesteads (6 Hybrid Tin Houses)", "camera_position": Vector3(124.0, 14.0, 114.0), "yaw_degrees": -6.0, "pitch_degrees": -24.0},
	{"zone_name": "Concrete Road & Village Palms", "camera_position": Vector3(14.0, 2.2, 26.0), "yaw_degrees": -148.0, "pitch_degrees": -8.0},
	{"zone_name": "Village Meadow & Dirt Paths", "camera_position": Vector3(44.0, 1.85, 6.0), "yaw_degrees": -118.0, "pitch_degrees": -18.0},
	{"zone_name": "Checkpoint Road Repairs", "camera_position": Vector3(0.7, 1.85, 26.7), "yaw_degrees": 90.0, "pitch_degrees": -19.5},
	{"zone_name": "Village Haat Open Market Plaza", "camera_position": Vector3(-86.0, 26.0, 74.0), "yaw_degrees": 20.0, "pitch_degrees": -34.0},
	{"zone_name": "Construction Base & Bamboo Grove", "camera_position": Vector3(68.0, 28.0, -30.0), "yaw_degrees": -24.0, "pitch_degrees": -32.0},
	{"zone_name": "Union Parishad Paving & VIP Fish Pond", "camera_position": Vector3(30.0, 22.0, 106.0), "yaw_degrees": 32.0, "pitch_degrees": -34.0},
	{"zone_name": "Union Health Clinic Forecourt", "camera_position": Vector3(84.0, 24.0, 56.0), "yaw_degrees": -28.0, "pitch_degrees": -34.0},
	{"zone_name": "Wide Village River & Reeds", "camera_position": Vector3(-48.0, 9.0, 2.0), "yaw_degrees": -54.0, "pitch_degrees": -18.0},
	{"zone_name": "Union Meadow", "camera_position": Vector3(2.3, 1.78, 37.0), "yaw_degrees": -110.4, "pitch_degrees": -4.7},
	{"zone_name": "Chairman's Office Garden", "camera_position": Vector3(2.1, 1.58, 47.7), "yaw_degrees": 145.3, "pitch_degrees": -12.5},
	{"zone_name": "Roadside Tin & Trees", "camera_position": Vector3(4.5, 1.78, 26.0), "yaw_degrees": -113.6, "pitch_degrees": -4.3}
]


# Initialize references and place camera at the opening village overview
func _ready():
	if lighting_controller_path != NodePath(""):
		lighting_controller_node = get_node_or_null(lighting_controller_path)
	if ground_markers_root_path != NodePath(""):
		ground_markers_root_node = get_node_or_null(ground_markers_root_path)
	if status_banner_label_path != NodePath(""):
		status_banner_label = get_node_or_null(status_banner_label_path)
	if first_person_player_path != NodePath(""):
		first_person_player_node = get_node_or_null(first_person_player_path)

	jump_to_zone_preset(0)


# Enable or disable free-fly overview camera when toggling with FirstPersonTestPlayer (V key)
func set_inspector_active(active : bool):
	is_inspector_active = active
	set_process(active)
	set_process_unhandled_input(active)
	if active:
		current = true
		is_right_mouse_looking = false
		Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
		update_status_hud_text()
	else:
		is_right_mouse_looking = false


# Smoothly start flying right from above the first-person player's location
func sync_and_activate_from_player(world_pos : Vector3, yaw_rad : float, pitch_rad : float):
	global_position = world_pos
	camera_yaw_radians = yaw_rad
	camera_pitch_radians = clamp(pitch_rad, -1.48, 1.35)
	apply_camera_rotation()
	set_inspector_active(true)


# Handle mouse look and keyboard shortcuts (1/2/3 lighting, M markers, G grading, Tab zones, V walk mode)
func _unhandled_input(input_event : InputEvent):
	if not is_inspector_active:
		return

	if input_event is InputEventMouseButton:
		var mouse_button_event : InputEventMouseButton = input_event
		if mouse_button_event.button_index == MOUSE_BUTTON_RIGHT:
			is_right_mouse_looking = mouse_button_event.pressed
			if is_right_mouse_looking == true:
				Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)
			else:
				Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)

	elif input_event is InputEventMouseMotion and is_right_mouse_looking == true:
		var mouse_motion_event : InputEventMouseMotion = input_event
		camera_yaw_radians = camera_yaw_radians - (mouse_motion_event.relative.x * mouse_look_sensitivity)
		camera_pitch_radians = camera_pitch_radians - (mouse_motion_event.relative.y * mouse_look_sensitivity)
		camera_pitch_radians = clamp(camera_pitch_radians, -1.48, 1.35)
		apply_camera_rotation()

	elif input_event is InputEventKey and input_event.pressed == true and input_event.echo == false:
		var key_event : InputEventKey = input_event
		if key_event.keycode == KEY_V and first_person_player_node != null and first_person_player_node.has_method("set_controller_active"):
			set_inspector_active(false)
			first_person_player_node.set_controller_active(true, true)
			var eh = first_person_player_node.get("explore_hud")
			if eh != null:
				eh.call("show_toast", "First-Person Walk Mode")
		elif key_event.keycode == KEY_F3 and lighting_controller_node != null and lighting_controller_node.has_method("cycle_quality_tier"):
			lighting_controller_node.cycle_quality_tier()
			if first_person_player_node != null:
				var eh2 = first_person_player_node.get("explore_hud")
				if eh2 != null:
					var qn : Array = ["LOW", "MED", "HIGH"]
					var qt : int = clampi(int(lighting_controller_node.get("current_quality_tier")), 0, 2)
					eh2.call("show_toast", "Graphics Quality: " + qn[qt])
		elif key_event.keycode == KEY_F11 or (key_event.keycode == KEY_ENTER and key_event.alt_pressed):
			var cur_mode : DisplayServer.WindowMode = DisplayServer.window_get_mode()
			if cur_mode == DisplayServer.WINDOW_MODE_FULLSCREEN or cur_mode == DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN:
				DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
			else:
				DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
		elif key_event.keycode == KEY_H:
			if first_person_player_node != null and first_person_player_node.has_method("toggle_hud_visibility"):
				first_person_player_node.toggle_hud_visibility()
		elif key_event.keycode == KEY_M:
			toggle_ground_layout_markers()
		elif key_event.keycode == KEY_G:
			toggle_film_color_grading()
		elif key_event.keycode == KEY_1:
			change_lighting_phase(1)
			if first_person_player_node != null and first_person_player_node.get("explore_hud") != null:
				first_person_player_node.get("explore_hud").call("show_toast", "Sky: Morning Mist")
		elif key_event.keycode == KEY_2:
			change_lighting_phase(2)
			if first_person_player_node != null and first_person_player_node.get("explore_hud") != null:
				first_person_player_node.get("explore_hud").call("show_toast", "Sky: Sunlit Village Afternoon")
		elif key_event.keycode == KEY_3:
			change_lighting_phase(3)
			if first_person_player_node != null and first_person_player_node.get("explore_hud") != null:
				first_person_player_node.get("explore_hud").call("show_toast", "Sky: Golden Village Sunset")
		elif key_event.keycode == KEY_TAB:
			var next_preset_index : int = (current_zone_preset_index + 1) % zone_viewpoint_presets.size()
			jump_to_zone_preset(next_preset_index)
			if first_person_player_node != null and first_person_player_node.get("explore_hud") != null:
				var zn : String = str(zone_viewpoint_presets[next_preset_index]["zone_name"]).split("(")[0].strip_edges()
				first_person_player_node.get("explore_hud").call("show_toast", "Sky View: " + zn)
		elif key_event.keycode == KEY_ESCAPE:
			is_right_mouse_looking = false
			Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)


# Move camera smoothly every frame using WASD + Q/E + Shift
func _process(delta_seconds : float):
	if not is_inspector_active:
		return

	var movement_direction : Vector3 = Vector3.ZERO

	if Input.is_key_pressed(KEY_W):
		movement_direction = movement_direction - global_transform.basis.z
	if Input.is_key_pressed(KEY_S):
		movement_direction = movement_direction + global_transform.basis.z
	if Input.is_key_pressed(KEY_A):
		movement_direction = movement_direction - global_transform.basis.x
	if Input.is_key_pressed(KEY_D):
		movement_direction = movement_direction + global_transform.basis.x
	if Input.is_key_pressed(KEY_E) or Input.is_key_pressed(KEY_SPACE):
		movement_direction = movement_direction + Vector3.UP
	if Input.is_key_pressed(KEY_Q):
		movement_direction = movement_direction - Vector3.UP

	if movement_direction.length() > 0.001:
		movement_direction = movement_direction.normalized()
		var active_speed : float = base_fly_speed_meters_per_second
		if Input.is_key_pressed(KEY_SHIFT):
			active_speed = fast_fly_speed_meters_per_second
		global_position = global_position + (movement_direction * active_speed * delta_seconds)
		# Keep camera above the riverbed floor
		if global_position.y < 1.2:
			global_position.y = 1.2

	update_status_hud_text()


# Apply yaw and pitch angles cleanly to the Camera3D basis
func apply_camera_rotation():
	rotation = Vector3(camera_pitch_radians, camera_yaw_radians, 0.0)


# Jump smoothly to a named village inspection viewpoint
func jump_to_zone_preset(preset_index : int):
	current_zone_preset_index = preset_index
	var preset_dictionary : Dictionary = zone_viewpoint_presets[preset_index]
	global_position = preset_dictionary["camera_position"]
	camera_yaw_radians = deg_to_rad(preset_dictionary["yaw_degrees"])
	camera_pitch_radians = deg_to_rad(preset_dictionary["pitch_degrees"])
	apply_camera_rotation()
	update_status_hud_text()


# Show or hide all flat architectural ground layout markers
func toggle_ground_layout_markers():
	is_ground_markers_visible = not is_ground_markers_visible
	if ground_markers_root_node != null:
		ground_markers_root_node.visible = is_ground_markers_visible
	update_status_hud_text()


# Toggle the Dawson Oaks color grading shader on or off
func toggle_film_color_grading():
	if lighting_controller_node != null and lighting_controller_node.has_method("set_film_grading_enabled"):
		var next_enabled_state : bool = not lighting_controller_node.is_film_grading_enabled
		lighting_controller_node.set_film_grading_enabled(next_enabled_state)
	update_status_hud_text()


# Change lighting preset via keyboard keys 1, 2, or 3
func change_lighting_phase(phase_number : int):
	if lighting_controller_node != null and lighting_controller_node.has_method("apply_lighting_phase"):
		lighting_controller_node.apply_lighting_phase(phase_number)
	update_status_hud_text()


# Refresh the compact top HUD bar with live coordinates and controls
func update_status_hud_text():
	if status_banner_label == null:
		return

	var preset_name : String = zone_viewpoint_presets[current_zone_preset_index]["zone_name"]
	var lighting_name : String = "Dawson Oaks Afternoon"
	var grading_status_text : String = "ON"
	if lighting_controller_node != null:
		if lighting_controller_node.has_method("get_current_phase_display_name"):
			lighting_name = lighting_controller_node.get_current_phase_display_name()
		if lighting_controller_node.is_film_grading_enabled == false:
			grading_status_text = "OFF"

	var markers_status_text : String = "ON"
	if is_ground_markers_visible == false:
		markers_status_text = "OFF"

	var coordinate_text : String = "X=%.1fm  Y=%.1fm  Z=%.1fm" % [global_position.x, global_position.y, global_position.z]
	status_banner_label.text = (
		"Overview Fly Camera  |  View: %s  |  %s  |  Lighting: %s  |  Grading [G]: %s  |  Markers [M]: %s\n"
		% [preset_name, coordinate_text, lighting_name, grading_status_text, markers_status_text]
		+ "Controls: [V] First-Person Walk  |  [WASD + Q/E] Fly  |  [Shift] Fast  |  [Right-Click Drag] Look  |  [Tab] Next Zone  |  [1/2/3] Sun"
	)
