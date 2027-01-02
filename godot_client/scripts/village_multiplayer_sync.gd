# File: godot_client/scripts/village_multiplayer_sync.gd
# Purpose: Manages live 5-role clay avatars, canonical role spawn landmarks, ENet LAN/Online
#          multiplayer position/animation synchronization, and Solo Practice rival spawns!
#          Reuses VillageMarketVillagers.create_clay_character() so all 5 roles share zero extra VRAM.
class_name VillageMultiplayerSync
extends Node3D

const MULTIPLAYER_DEFAULT_PORT : int = 7777
const TRANSFORM_SYNC_INTERVAL_SECONDS : float = 0.06
const VillageMatch = preload("res://scripts/village_match.gd")
var match_game : VillageMatch
var reconnect_after : float = 0.0

# Verified canonical starting landmarks inside Village_Map_corruption for all 5 roles
const ROLE_SPAWN_LANDMARKS : Dictionary = {
	"Chairman": {
		"landmark_name": "Union Parishad Plaza (B01/B02)",
		"position": Vector3(4.5, 0.35, 67.5),
		"yaw_degrees": 48.0,
	},
	"Builder": {
		"landmark_name": "Material Supply Depot (B06)",
		"position": Vector3(76.0, 0.06, -73.0),
		"yaw_degrees": 105.0,
	},
	"Wholesaler": {
		"landmark_name": "Haat Weighing Station (B14B)",
		"position": Vector3(-77.52, 0.61, 27.32),
		"yaw_degrees": 118.0,
	},
	"Police": {
		"landmark_name": "Thana Checkpost & Jail (B22/B22B)",
		"position": Vector3(23.0, 0.06, 18.0),
		"yaw_degrees": 12.0,
	},
	"Reporter": {
		"landmark_name": "Press Booth & Ferry Approach (B23)",
		"position": Vector3(2.0, 0.06, 15.0),
		"yaw_degrees": 63.0,
	},
}

var api_client_reference : BackendApiClient = null
var market_villagers_reference : VillageMarketVillagers = null
var local_player_controller : Node3D = null
var buildings_loader_reference : Node = null

# Active clay avatar nodes for all OTHER 4 roles in the village (keyed by user_id -> Dictionary)
var spawned_role_avatars : Dictionary = {}
var _enet_peer : ENetMultiplayerPeer = null
var _sync_elapsed_seconds : float = 0.0
var _previous_local_position : Vector3 = Vector3.ZERO
var is_network_active : bool = false


func _session() -> Node:
	return get_node_or_null("/root/GameSession")


func _ready():
	var gs : Node = _session()
	if gs != null and gs.api_client != null:
		api_client_reference = gs.api_client
	call_deferred("_bootstrap_village_session_from_menu")


# Automatically spawn roles & clean up dev HUD when arriving from MainMenu.tscn!
func _bootstrap_village_session_from_menu():
	var parent_scene : Node = get_parent()
	if parent_scene == null:
		return

	var bldg : Node = parent_scene.get_node_or_null("VillageBuildings")
	if bldg != null and bldg.get("is_buildings_ready") == false and bldg.has_signal("buildings_ready"):
		await bldg.buildings_ready
	var vmv : Node = parent_scene.find_child("VillageMarketVillagers", true, false)
	if vmv != null and vmv.get("is_npcs_ready") == false and vmv.has_signal("npcs_ready"):
		await vmv.npcs_ready

	var gs : Node = _session()
	if gs != null and gs.is_active_match_session:
		# Keep the 3D village 100% clean & immersive — hide old debug coordinate bar during real matches!
		var old_debug_panel : Control = parent_scene.find_child("TopStatusPanel", true, false) as Control
		if old_debug_panel != null:
			old_debug_panel.visible = false
		var counter : Control = parent_scene.find_child("TopRightFpsCounterPanel", true, false)
		if counter != null:
			counter.hide()
		if api_client_reference == null:
			return
		if not api_client_reference.latest_match_state.has("village"):
			await api_client_reference.fetch_live_match_state()
		if not api_client_reference.latest_match_state.has("village"):
			gs.return_to_main_menu()
			return

		if gs.use_enet_multiplayer and api_client_reference != null:
			if api_client_reference.is_match_host:
				start_multiplayer_host()
			else:
				join_multiplayer_host(gs.multiplayer_host_ip)

		if api_client_reference != null and not api_client_reference.latest_match_state.is_empty():
			spawn_match_roles_from_state(api_client_reference.latest_match_state)
			match_game = VillageMatch.new()
			match_game.name = "VillageMatch"
			add_child(match_game)
			match_game.setup(self)


func _unhandled_input(input_event : InputEvent):
	if input_event is InputEventKey:
		var key_event : InputEventKey = input_event as InputEventKey
		if key_event.pressed and not key_event.echo and key_event.keycode == KEY_F2:
			stop_multiplayer_session()
			var gs : Node = _session()
			if gs != null:
				gs.return_to_main_menu()


# Map canonical backend ROLE.role_name -> clay GLB key ("Chairman", "Builder", "Wholesaler", "Police", "Reporter")
static func map_role_name_to_model_key(role_name_text : String) -> String:
	var lower_name : String = role_name_text.to_lower()
	if lower_name.contains("politician") or lower_name.contains("chairman"):
		return "Chairman"
	if lower_name.contains("construction") or lower_name.contains("builder") or lower_name.contains("contractor"):
		return "Builder"
	if lower_name.contains("wholesaler"):
		return "Wholesaler"
	if lower_name.contains("police") or lower_name.contains("thana"):
		return "Police"
	if lower_name.contains("reporter") or lower_name.contains("news") or lower_name.contains("press"):
		return "Reporter"
	return "Villager01"


# Host an ENet multiplayer session on UDP port 7777 so friends can sync live positions in the village
func start_multiplayer_host(listen_port : int = MULTIPLAYER_DEFAULT_PORT) -> bool:
	stop_multiplayer_session()
	_enet_peer = ENetMultiplayerPeer.new()
	var host_error : int = _enet_peer.create_server(listen_port, 5)
	if host_error != OK:
		_enet_peer = null
		return false
	multiplayer.multiplayer_peer = _enet_peer
	is_network_active = true
	return true


# Join an existing host's ENet multiplayer session on UDP port 7777
func join_multiplayer_host(host_ip_address : String, target_port : int = MULTIPLAYER_DEFAULT_PORT) -> bool:
	stop_multiplayer_session()
	_enet_peer = ENetMultiplayerPeer.new()
	var client_error : int = _enet_peer.create_client(host_ip_address.strip_edges(), target_port)
	if client_error != OK:
		_enet_peer = null
		return false
	multiplayer.multiplayer_peer = _enet_peer
	is_network_active = true
	return true


# Cleanly shut down ENet multiplayer peer when leaving a room
func stop_multiplayer_session():
	if _enet_peer != null:
		_enet_peer.close()
		_enet_peer = null
	multiplayer.multiplayer_peer = null
	is_network_active = false


# Clear all previously spawned rival clay role avatars
func clear_all_role_avatars():
	for user_id_key in spawned_role_avatars.keys():
		var entry : Dictionary = spawned_role_avatars[user_id_key]
		var avatar_node : Node = entry.get("animator", null)
		if avatar_node != null and is_instance_valid(avatar_node):
			avatar_node.queue_free()
	spawned_role_avatars.clear()


# Spawn clay avatars for all other players in the match AND teleport local player to their role landmark!
func spawn_match_roles_from_state(match_state_dictionary : Dictionary):
	clear_all_role_avatars()

	var root_scene : Node = get_parent()
	if root_scene != null:
		if market_villagers_reference == null:
			market_villagers_reference = root_scene.find_child("VillageMarketVillagers", true, false) as VillageMarketVillagers
		if local_player_controller == null:
			local_player_controller = root_scene.find_child("FirstPersonTestPlayer", true, false) as Node3D
		if buildings_loader_reference == null:
			buildings_loader_reference = root_scene.get_node_or_null("VillageBuildings")

	var players_list : Array = match_state_dictionary.get("players", [])
	var local_user_id : int = -1
	if api_client_reference != null:
		local_user_id = api_client_reference.current_user_id

	for i in range(players_list.size()):
		var player_data : Dictionary = players_list[i]
		var seat_user_id : int = int(player_data.get("user_id", -1))
		var seat_display_name : String = str(player_data.get("display_name", "Player"))
		var seat_role_name : String = str(player_data.get("role_name", ""))
		var model_key : String = map_role_name_to_model_key(seat_role_name)
		var spawn_info : Dictionary = ROLE_SPAWN_LANDMARKS.get(model_key, ROLE_SPAWN_LANDMARKS["Chairman"])
		var spawn_position : Vector3 = spawn_info["position"]
		var spawn_yaw_degrees : float = float(spawn_info["yaw_degrees"])
		var custom_npc_yaw : float = deg_to_rad(spawn_yaw_degrees) + PI

		# Ground cleanly onto exact terrain elevation at the landmark
		if buildings_loader_reference != null and buildings_loader_reference.has_method("sample_terrain_height_at_world_xz"):
			var ground_y : float = float(buildings_loader_reference.call("sample_terrain_height_at_world_xz", spawn_position.x, spawn_position.z))
			spawn_position.y = maxf(spawn_position.y, ground_y + 0.05)

		# In Demo Showcase mode, place Demo Police at Stall B15T4 and Demo Chairman on the flat B02 Vault plaza!
		var gs_demo : Node = _session()
		if gs_demo != null and bool(gs_demo.get("is_demo_showcase_session")) and seat_user_id != local_user_id:
			if model_key == "Police":
				var stall_b15t4 : Node3D = root_scene.find_child("HaatCentralCanopy_B15T4", true, false) as Node3D if root_scene != null else null
				if stall_b15t4 != null:
					spawn_position = stall_b15t4.to_global(Vector3(0.15, 0.02, 2.55))
					custom_npc_yaw = stall_b15t4.global_rotation.y + PI
				else:
					spawn_position = Vector3(-96.85, 0.05, 24.9)
			elif model_key == "Chairman":
				var b02_vault : Node3D = root_scene.find_child("GovtTreasuryVault_B02", true, false) as Node3D if root_scene != null else null
				if b02_vault != null:
					spawn_position = b02_vault.to_global(Vector3(-4.08, 0.02, 6.25))
					custom_npc_yaw = b02_vault.global_rotation.y + PI
				else:
					spawn_position = Vector3(12.59, 0.10, 55.67)

		if seat_user_id == local_user_id:
			# Teleport local First-Person camera/controller directly to THEIR role's starting landmark!
			if local_player_controller != null and local_player_controller.has_method("teleport_to_custom_spawn"):
				local_player_controller.call("teleport_to_custom_spawn", spawn_position + Vector3(0.0, 0.25, 0.0), spawn_yaw_degrees)
				_previous_local_position = spawn_position
		else:
			# Spawn an animated 23-bone clay avatar + crisp overhead nameplate for every other role!
			_spawn_single_role_avatar(
				seat_user_id,
				seat_display_name,
				seat_role_name,
				model_key,
				spawn_position,
				custom_npc_yaw,
				i
			)


func _spawn_single_role_avatar(
	seat_user_id : int,
	display_name_text : String,
	role_name_text : String,
	model_key : String,
	spawn_position : Vector3,
	spawn_yaw_rad : float,
	seed_index : int
):
	if market_villagers_reference == null:
		return
	var clay_avatar : ClayCharacterAnimator = market_villagers_reference.create_clay_character(
		model_key,
		"RoleAvatar_" + model_key + "_" + str(seat_user_id),
		500 + seed_index
	)
	if clay_avatar == null:
		return

	add_child(clay_avatar)
	clay_avatar.global_position = spawn_position
	clay_avatar.rotation.y = spawn_yaw_rad
	clay_avatar.enable_market_shopkeeper_mode(spawn_yaw_rad)

	# Attach solid capsule collider so players interact physically and Police Taser raycasts hit cleanly!
	var body_node : AnimatableBody3D = AnimatableBody3D.new()
	body_node.name = "RoleAvatarBody"
	body_node.sync_to_physics = false
	body_node.collision_layer = 1
	body_node.collision_mask = 0
	body_node.set_meta("player_user_id", seat_user_id)
	body_node.set_meta("role_key", model_key)
	body_node.set_meta("role_name", role_name_text)
	body_node.set_meta("display_name", display_name_text)
	body_node.set_meta("animator_node", clay_avatar)
	body_node.add_to_group("playable_role_avatars")
	var capsule_shape_node : CollisionShape3D = CollisionShape3D.new()
	var capsule_shape : CapsuleShape3D = CapsuleShape3D.new()
	capsule_shape.radius = 0.36
	capsule_shape.height = 1.66
	capsule_shape_node.shape = capsule_shape
	capsule_shape_node.position = Vector3(0.0, 0.83, 0.0)
	body_node.add_child(capsule_shape_node)
	clay_avatar.add_child(body_node)

	# Crisp overhead floating role nameplate (name + role badge, subtle & readable)
	var nameplate_label : Label3D = Label3D.new()
	nameplate_label.name = "RoleNameplate"
	nameplate_label.position = Vector3(0.0, 1.94, 0.0)
	nameplate_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	nameplate_label.pixel_size = 0.0034
	nameplate_label.visibility_range_end = 20.0
	nameplate_label.font_size = 30
	nameplate_label.text = display_name_text + "\n[" + model_key + "]"
	nameplate_label.modulate = Color(1.0, 0.96, 0.82, 1.0)
	nameplate_label.outline_size = 7
	nameplate_label.outline_modulate = Color(0.08, 0.07, 0.06, 0.95)
	nameplate_label.shaded = false
	clay_avatar.add_child(nameplate_label)

	spawned_role_avatars[seat_user_id] = {
		"user_id": seat_user_id,
		"display_name": display_name_text,
		"role_name": role_name_text,
		"model_key": model_key,
		"animator": clay_avatar,
		"target_position": spawn_position,
		"target_yaw": spawn_yaw_rad,
		"target_speed": 0.0,
	}


# Retrieve a spawned role avatar's ClayCharacterAnimator by user_id (used by Taser / Jail TP!)
func get_role_avatar_animator(target_user_id : int) -> ClayCharacterAnimator:
	if not spawned_role_avatars.has(target_user_id):
		return null
	var entry : Dictionary = spawned_role_avatars[target_user_id]
	return entry.get("animator", null) as ClayCharacterAnimator


# Move Demo Police cleanly back to Stall B15T4 after serving a B22B jail sentence in Demo Showcase mode
func place_demo_police_at_stall_b15t4(police_user_id : int):
	if not spawned_role_avatars.has(police_user_id):
		return
	var entry : Dictionary = spawned_role_avatars[police_user_id]
	var av : ClayCharacterAnimator = entry.get("animator", null) as ClayCharacterAnimator
	if av == null or not is_instance_valid(av):
		return
	var root_scene : Node = get_parent()
	var stall_b15t4 : Node3D = root_scene.find_child("HaatCentralCanopy_B15T4", true, false) as Node3D if root_scene != null else null
	var target_pos : Vector3 = Vector3(-96.85, 0.05, 24.9)
	var target_yaw : float = 0.0
	if stall_b15t4 != null:
		target_pos = stall_b15t4.to_global(Vector3(0.15, 0.02, 2.55))
		target_yaw = stall_b15t4.global_rotation.y + PI
	av.global_position = target_pos
	av.rotation.y = target_yaw
	entry["target_position"] = target_pos
	entry["target_yaw"] = target_yaw


# A guest may finish loading before the host has opened the LAN socket.
func network_connected() -> bool:
	return is_network_active and _enet_peer != null and _enet_peer.get_connection_status() == MultiplayerPeer.CONNECTION_CONNECTED


func _process(delta_seconds : float):
	if match_game != null and match_game.hud.finished:
		return
	if is_network_active and not network_connected():
		reconnect_after -= delta_seconds
		if reconnect_after <= 0 and not api_client_reference.is_match_host and _enet_peer.get_connection_status() == MultiplayerPeer.CONNECTION_DISCONNECTED:
			reconnect_after = 2.0
			join_multiplayer_host(_session().multiplayer_host_ip)
		return
	# 1. Smoothly interpolate remote multiplayer clay avatars toward their latest synced poses
	for user_id_key in spawned_role_avatars.keys():
		var avatar_entry : Dictionary = spawned_role_avatars[user_id_key]
		var anim_node : ClayCharacterAnimator = avatar_entry.get("animator", null) as ClayCharacterAnimator
		if anim_node == null or not is_instance_valid(anim_node):
			continue
		if anim_node.is_in_ragdoll_sequence:
			continue
		if is_network_active:
			var target_pos : Vector3 = avatar_entry["target_position"]
			var target_yaw : float = float(avatar_entry["target_yaw"])
			var target_speed : float = float(avatar_entry["target_speed"])
			if anim_node.global_position.distance_squared_to(target_pos) > 25.0:
				anim_node.global_position = target_pos
			else:
				anim_node.global_position = anim_node.global_position.lerp(target_pos, clampf(delta_seconds * 12.0, 0.0, 1.0))
			anim_node.rotation.y = lerp_angle(anim_node.rotation.y, target_yaw, clampf(delta_seconds * 12.0, 0.0, 1.0))
			anim_node.update_locomotion(target_speed)

	# 2. Broadcast local player's position & walk speed to remote ENet peers at ~16 Hz
	if not is_network_active or local_player_controller == null or api_client_reference == null:
		return
	if api_client_reference.current_user_id < 0:
		return
	if multiplayer.get_peers().is_empty():
		return

	_sync_elapsed_seconds = _sync_elapsed_seconds + delta_seconds
	if _sync_elapsed_seconds >= TRANSFORM_SYNC_INTERVAL_SECONDS:
		var measured_speed : float = local_player_controller.global_position.distance_to(_previous_local_position) / maxf(0.01, _sync_elapsed_seconds)
		_previous_local_position = local_player_controller.global_position
		_sync_elapsed_seconds = 0.0
		rpc_sync_player_pose.rpc(
			api_client_reference.current_match_id,
			api_client_reference.current_user_id,
			local_player_controller.global_position,
			local_player_controller.rotation.y + PI,
			measured_speed
		)


@rpc("any_peer", "unreliable_ordered")
func rpc_sync_player_pose(match_id : int, sender_user_id : int, world_position : Vector3, yaw_rad : float, move_speed : float):
	if api_client_reference.current_match_id != match_id or not world_position.is_finite():
		return
	if not spawned_role_avatars.has(sender_user_id):
		return
	var avatar_entry : Dictionary = spawned_role_avatars[sender_user_id]
	var anim_node : ClayCharacterAnimator = avatar_entry.get("animator", null) as ClayCharacterAnimator
	if anim_node != null and is_instance_valid(anim_node):
		anim_node.shopkeeper_mode = false
	avatar_entry["target_position"] = world_position
	avatar_entry["target_yaw"] = yaw_rad
	avatar_entry["target_speed"] = move_speed
