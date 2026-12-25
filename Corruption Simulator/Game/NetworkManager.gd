extends Node

# Beginner-readable ENetMultiplayerPeer manager for 2-8 players.
# Synchronizes ONLY player transforms, lobby roster, prop animations, and bridge/tide states.
# Static 3D buildings, roads, and trees are NEVER sent over the network.

signal lobby_updated(players: Dictionary)
signal peer_transform_received(peer_id: int, pos: Vector3, yaw: float)
signal prop_animation_received(building_id: String, clip_name: String)
signal bridge_state_received(integrity: int)
signal tide_event_received()
signal next_round_received(new_round_no: int)
signal connection_status_changed(text: String)

const DEFAULT_PORT := 7777
const MAX_PLAYERS := 8

# peer_id -> {"username": String, "color_index": int}
var players: Dictionary = {}
var is_multiplayer_active: bool = false


func _ready() -> void:
	multiplayer.peer_connected.connect(_on_peer_connected)
	multiplayer.peer_disconnected.connect(_on_peer_disconnected)
	multiplayer.connected_to_server.connect(_on_connected_to_server)
	multiplayer.connection_failed.connect(_on_connection_failed)
	multiplayer.server_disconnected.connect(_on_server_disconnected)


func host_game(port: int = DEFAULT_PORT) -> bool:
	close_connection()
	var peer := ENetMultiplayerPeer.new()
	var err := peer.create_server(port, MAX_PLAYERS)
	if err != OK:
		connection_status_changed.emit("Could not open UDP port " + str(port) + " (error " + str(err) + ").")
		return false

	multiplayer.multiplayer_peer = peer
	is_multiplayer_active = true
	var my_name: String = GameSession.username if GameSession.username != "" else "Host"
	players[1] = {"username": my_name, "color_index": 0}
	connection_status_changed.emit("Hosting on UDP port " + str(port) + " (1 / 8 players)")
	lobby_updated.emit(players)
	return true


func join_game(host_ip: String, port: int = DEFAULT_PORT) -> bool:
	close_connection()
	var peer := ENetMultiplayerPeer.new()
	var err := peer.create_client(host_ip, port)
	if err != OK:
		connection_status_changed.emit("Could not connect to " + host_ip + ":" + str(port))
		return false

	multiplayer.multiplayer_peer = peer
	is_multiplayer_active = true
	connection_status_changed.emit("Connecting to " + host_ip + ":" + str(port) + "...")
	return true


func close_connection() -> void:
	if multiplayer.multiplayer_peer != null:
		multiplayer.multiplayer_peer.close()
		multiplayer.multiplayer_peer = null
	is_multiplayer_active = false
	players.clear()


func _on_connected_to_server() -> void:
	var my_id := multiplayer.get_unique_id()
	var my_name: String = GameSession.username if GameSession.username != "" else ("Player_" + str(my_id))
	connection_status_changed.emit("Connected to Host! Waiting for match start...")
	rpc_id(1, "register_player_on_host", my_id, my_name)


func _on_connection_failed() -> void:
	close_connection()
	connection_status_changed.emit("Connection failed. Check host IP and port 7777.")


func _on_server_disconnected() -> void:
	close_connection()
	connection_status_changed.emit("Disconnected from host.")


func _on_peer_connected(_peer_id: int) -> void:
	if multiplayer.is_server():
		connection_status_changed.emit("Player joined! (" + str(players.size() + 1) + " / 8)")


func _on_peer_disconnected(peer_id: int) -> void:
	if players.has(peer_id):
		players.erase(peer_id)
		lobby_updated.emit(players)
		if multiplayer.is_server():
			rpc("sync_lobby_players", players, GameSession.join_code)


@rpc("any_peer", "reliable")
func register_player_on_host(peer_id: int, username: String) -> void:
	if not multiplayer.is_server():
		return
	var color_idx := players.size() % 8
	players[peer_id] = {"username": username, "color_index": color_idx}
	lobby_updated.emit(players)
	rpc("sync_lobby_players", players, GameSession.join_code)


@rpc("authority", "call_local", "reliable")
func sync_lobby_players(roster: Dictionary, host_join_code: String) -> void:
	players = roster.duplicate(true)
	if host_join_code != "":
		GameSession.join_code = host_join_code
	lobby_updated.emit(players)


func host_start_river_village() -> void:
	if is_multiplayer_active and multiplayer.is_server():
		rpc("load_river_village_scene", GameSession.match_id, GameSession.join_code)
	else:
		get_tree().change_scene_to_file("res://Game/RiverVillage/RiverVillage.tscn")


@rpc("authority", "call_local", "reliable")
func load_river_village_scene(match_id: int, join_code: String) -> void:
	GameSession.match_id = match_id
	GameSession.join_code = join_code
	get_tree().change_scene_to_file("res://Game/RiverVillage/RiverVillage.tscn")


# --- Lightweight Live Gameplay Sync RPCs ---
func send_my_transform(pos: Vector3, yaw: float) -> void:
	if not is_multiplayer_active or multiplayer.multiplayer_peer == null:
		return
	var my_id := multiplayer.get_unique_id()
	rpc("receive_peer_transform", my_id, pos, yaw)


@rpc("any_peer", "unreliable_ordered")
func receive_peer_transform(peer_id: int, pos: Vector3, yaw: float) -> void:
	if peer_id == multiplayer.get_unique_id():
		return
	peer_transform_received.emit(peer_id, pos, yaw)


func broadcast_prop_animation(building_id: String, clip_name: String) -> void:
	if not is_multiplayer_active or multiplayer.multiplayer_peer == null:
		return
	rpc("receive_prop_animation", building_id, clip_name)


@rpc("any_peer", "reliable")
func receive_prop_animation(building_id: String, clip_name: String) -> void:
	prop_animation_received.emit(building_id, clip_name)


func broadcast_bridge_state(integrity: int) -> void:
	if not is_multiplayer_active or multiplayer.multiplayer_peer == null:
		return
	rpc("receive_bridge_state", integrity)


@rpc("any_peer", "reliable")
func receive_bridge_state(integrity: int) -> void:
	bridge_state_received.emit(integrity)


func broadcast_tide_event() -> void:
	if not is_multiplayer_active or multiplayer.multiplayer_peer == null:
		return
	rpc("receive_tide_event")


@rpc("any_peer", "reliable")
func receive_tide_event() -> void:
	tide_event_received.emit()


func broadcast_next_round(new_round_no: int) -> void:
	if not is_multiplayer_active or multiplayer.multiplayer_peer == null:
		return
	rpc("receive_next_round", new_round_no)


@rpc("any_peer", "reliable")
func receive_next_round(new_round_no: int) -> void:
	GameSession.round_no = new_round_no
	next_round_received.emit(new_round_no)
