# File: godot_client/scripts/game_session.gd
# Purpose: Persistent Autoload singleton bridging MainMenu.tscn, the 3D Grassy Fenced
#          Waiting Circle (LobbyStage3D.tscn), and Village_Map_corruption.tscn.
extends Node

var api_client : BackendApiClient = null
var is_active_match_session : bool = false
var is_free_explore_session : bool = false
var is_demo_showcase_session : bool = false
var demo_bots_queue : Array = []
var multiplayer_host_ip : String = "127.0.0.1"
var use_enet_multiplayer : bool = false


func _ready():
	api_client = BackendApiClient.new()
	api_client.name = "SharedBackendApiClient"
	add_child(api_client)


# Transfer cleanly into the 3D Circular Fenced Grassy Waiting Yard after Play / Host / Join!
func enter_waiting_circle_scene():
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	get_tree().change_scene_to_file("res://scenes/LobbyStage3D.tscn")


# Transition cleanly into the live 3D village (free explore or active match)
func enter_village_scene(start_as_match : bool, enable_enet : bool = false, host_ip : String = "127.0.0.1"):
	is_active_match_session = start_as_match
	is_free_explore_session = not start_as_match
	use_enet_multiplayer = enable_enet
	multiplayer_host_ip = host_ip.strip_edges()
	get_tree().change_scene_to_file("res://scenes/Village_Map_corruption.tscn")


# Transfer cleanly into the dedicated full-screen Player Career & Match History scene
func enter_profile_scene():
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	get_tree().change_scene_to_file("res://scenes/PlayerProfile.tscn")


# Return cleanly back to the standalone MainMenu.tscn page (e.g. pressing Leave or F2)
func return_to_main_menu():
	is_active_match_session = false
	is_demo_showcase_session = false
	demo_bots_queue = []
	use_enet_multiplayer = false
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	get_tree().change_scene_to_file("res://scenes/MainMenu.tscn")
