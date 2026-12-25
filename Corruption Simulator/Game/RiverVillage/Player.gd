extends CharacterBody3D

# Beginner-readable walkable player controller for exploring River Village.
# Supports WASD walking, Shift sprinting, Space jumping, Mouse look,
# V to toggle 1st/3rd person view, E to interact with doors/props,
# and keys 1-5 to quick-jump between major village landmarks.

const WALK_SPEED := 5.4
const SPRINT_SPEED := 9.2
const JUMP_VELOCITY := 5.6
const GRAVITY := 14.5
const MOUSE_SENSITIVITY := 0.0025
const INTERACT_RANGE := 3.8

var camera_pitch := -0.15
var is_third_person := true
var sync_timer := 0.0
var interactive_targets := []
var nearest_target = null
var nearest_station = null
var village_game: Node = null

@onready var camera_pivot: Node3D = $CameraPivot
@onready var spring_arm: SpringArm3D = $CameraPivot/SpringArm3D
@onready var camera: Camera3D = $CameraPivot/SpringArm3D/Camera3D
@onready var body_mesh: MeshInstance3D = $AvatarMesh


func _ready() -> void:
	# Start on North Main Street facing south-west toward the Tea Stall, Bridge, and River
	position = Vector3(54.5, 0.25, 12.0)
	rotation.y = 0.45
	village_game = get_parent().get_node_or_null("VillageGame")
	update_camera_mode()
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func set_interactive_targets(targets: Array) -> void:
	interactive_targets = targets


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		rotate_y(-event.relative.x * MOUSE_SENSITIVITY)
		camera_pitch = clamp(camera_pitch - event.relative.y * MOUSE_SENSITIVITY, -1.15, 0.95)
		camera_pivot.rotation.x = camera_pitch

	if event is InputEventMouseButton and event.pressed and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_ESCAPE:
			if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
				Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
			else:
				Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		elif event.keycode == KEY_V:
			is_third_person = not is_third_person
			update_camera_mode()
		elif event.keycode == KEY_E:
			trigger_nearest_interaction()
		elif event.keycode == KEY_F:
			trigger_nearest_station()
		elif event.keycode == KEY_T:
			var village := get_parent()
			if village != null and village.has_method("trigger_monsoon_tide"):
				village.trigger_monsoon_tide()
				NetworkManager.broadcast_tide_event()
		elif event.keycode == KEY_1:
			teleport_to(Vector3(54.5, 0.25, 12.0), 0.45) # Tea Stall & Bridge
		elif event.keycode == KEY_2:
			teleport_to(Vector3(30.0, 0.25, 52.0), 0.0) # Construction Depot & Bamboo Grove
		elif event.keycode == KEY_3:
			teleport_to(Vector3(73.0, 0.25, 52.0), 0.15) # Hotline 106 & Scrap Yard
		elif event.keycode == KEY_4:
			teleport_to(Vector3(84.0, 0.25, 70.5), PI) # Audit & VIP Garage (Vespa)
		elif event.keycode == KEY_5:
			teleport_to(Vector3(20.0, 0.25, -7.5), 0.0) # Council Hall & Team Vault V1


func update_camera_mode() -> void:
	if is_third_person:
		spring_arm.spring_length = 4.2
		camera_pivot.position = Vector3(0.0, 1.55, 0.0)
		body_mesh.visible = true
	else:
		spring_arm.spring_length = 0.0
		camera_pivot.position = Vector3(0.0, 1.62, 0.0)
		body_mesh.visible = false


func teleport_to(target_pos: Vector3, yaw: float) -> void:
	position = target_pos
	rotation.y = yaw
	velocity = Vector3.ZERO


func _physics_process(delta: float) -> void:
	# Apply gravity
	if not is_on_floor():
		velocity.y -= GRAVITY * delta

	# Jump with Space
	if Input.is_key_pressed(KEY_SPACE) and is_on_floor():
		velocity.y = JUMP_VELOCITY

	# Read simple WASD / Arrow movement
	var input_x := 0.0
	var input_z := 0.0
	if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT):
		input_x -= 1.0
	if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT):
		input_x += 1.0
	if Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP):
		input_z -= 1.0
	if Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN):
		input_z += 1.0

	var move_dir := (transform.basis * Vector3(input_x, 0.0, input_z)).normalized()
	var current_speed := SPRINT_SPEED if Input.is_key_pressed(KEY_SHIFT) else WALK_SPEED

	if move_dir.length() > 0.01:
		velocity.x = move_dir.x * current_speed
		velocity.z = move_dir.z * current_speed
	else:
		velocity.x = move_toward(velocity.x, 0.0, current_speed * 10.0 * delta)
		velocity.z = move_toward(velocity.z, 0.0, current_speed * 10.0 * delta)

	move_and_slide()

	# Safety rescue if a player somehow falls below the riverbed
	if position.y < -4.5:
		teleport_to(Vector3(48.0, 1.8, 32.0), 0.0)

	# Lightweight 15 Hz transform sync for multiplayer peers (zero static scenery traffic)
	if NetworkManager.is_multiplayer_active:
		sync_timer += delta
		if sync_timer >= 0.066:
			sync_timer = 0.0
			NetworkManager.send_my_transform(global_position, rotation.y)

	find_nearest_interaction()
	if village_game != null and village_game.has_method("find_nearest_station"):
		nearest_station = village_game.find_nearest_station(global_position)


func find_nearest_interaction() -> void:
	nearest_target = null
	var best_dist := INTERACT_RANGE

	for target in interactive_targets:
		var node: Node3D = target["node"]
		if not is_instance_valid(node):
			continue
		var dist := global_position.distance_to(node.global_position)
		if dist < best_dist:
			best_dist = dist
			nearest_target = target


func trigger_nearest_interaction() -> void:
	if nearest_target == null:
		return
	var anim_player: AnimationPlayer = nearest_target["player"]
	var clip_name: String = nearest_target["clip"]
	if not is_instance_valid(anim_player) or not anim_player.has_animation(clip_name):
		return

	# Play the Blender-exported NLA animation clip cleanly and broadcast to multiplayer peers
	anim_player.stop()
	anim_player.play(clip_name)
	NetworkManager.broadcast_prop_animation(str(nearest_target["building_id"]), clip_name)


func trigger_nearest_station() -> void:
	if nearest_station != null and village_game != null and village_game.has_method("trigger_station"):
		village_game.trigger_station(nearest_station)


func get_interaction_prompt() -> String:
	var lines := []
	if nearest_target != null:
		lines.append("[E] " + str(nearest_target["action_text"]) + " (" + str(nearest_target["building_label"]) + ")")
	if nearest_station != null:
		lines.append("[F] " + str(nearest_station["prompt"]))
	return "\n".join(lines)


func get_current_district() -> String:
	if position.z < -4.0:
		return "North Civic Row (Council · Records · Press · Hearing Hall)"
	elif position.z < 22.0:
		return "North Bank (Inspector · Tea Stall · Testing Yard)"
	elif position.z <= 42.0:
		if position.x < 32.0:
			return "West Rope Bridge"
		elif position.x > 64.0:
			return "East Tidal Logs Crossing"
		return "Central River Bridge"
	elif position.z < 64.0:
		return "South Bank (Depot · Hotline 106 · Scrap Yard · Bamboo Grove)"
	return "South Market Row (Market · Labour · Bank · Audit & VIP Garage)"
