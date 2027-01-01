# File: godot_client/scripts/game_session.gd
# Purpose: Persistent Autoload singleton bridging the dedicated MainMenu.tscn page and the
#          3D Village_Map_corruption.tscn scene. Holds the shared BackendApiClient, active
#          room/match state, multiplayer host/client settings, and clean scene switching.
extends Node

var api_client : BackendApiClient = null
var is_active_match_session : bool = false
var is_free_explore_session : bool = false
var multiplayer_host_ip : String = "127.0.0.1"
var use_enet_multiplayer : bool = false


func _ready():
	api_client = BackendApiClient.new()
	api_client.name = "SharedBackendApiClient"
	add_child(api_client)


# Transition cleanly from the dedicated Menu/Lobby page into the live 3D village
func enter_village_scene(start_as_match : bool, enable_enet : bool = false, host_ip : String = "127.0.0.1"):
	is_active_match_session = start_as_match
	is_free_explore_session = not start_as_match
	use_enet_multiplayer = enable_enet
	multiplayer_host_ip = host_ip.strip_edges()
	get_tree().change_scene_to_file("res://scenes/Village_Map_corruption.tscn")


# Return cleanly from the 3D village back to the dedicated MainMenu page (e.g. pressing F2)
func return_to_main_menu():
	is_active_match_session = false
	use_enet_multiplayer = false
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	get_tree().change_scene_to_file("res://scenes/MainMenu.tscn")
