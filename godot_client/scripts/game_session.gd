# File: godot_client/scripts/game_session.gd
# Purpose: Persistent Autoload singleton bridging MainMenu.tscn, the 3D Grassy Fenced
#          Waiting Circle (LobbyStage3D.tscn), and Village_Map_corruption.tscn.
#          Also manages background village scene preloading and the unified game-matched
#          VillageLoadingScreen + chunked zero-freeze building/NPC boot!
extends Node

const VILLAGE_SCENE_PATH : String = "res://scenes/Village_Map_corruption.tscn"
const VillageLoadingScreenScript = preload("res://scripts/village_loading_screen.gd")

var api_client : BackendApiClient = null
var loading_screen : CanvasLayer = null

var is_active_match_session : bool = false
var is_free_explore_session : bool = false
var is_demo_showcase_session : bool = false
var demo_bots_queue : Array = []
var multiplayer_host_ip : String = "127.0.0.1"
var use_enet_multiplayer : bool = false

# Background preloading + chunked async boot coordination
var defer_buildings_async_boot : bool = false
var _village_preload_requested : bool = false
var _is_entering_village : bool = false


func _ready():
	api_client = BackendApiClient.new()
	api_client.name = "SharedBackendApiClient"
	add_child(api_client)

	loading_screen = VillageLoadingScreenScript.new()
	loading_screen.name = "VillageLoadingScreen"
	add_child(loading_screen)


# Silently preload Village_Map_corruption.tscn on a worker thread while the player is
# on MainMenu or in the waiting circle, eliminating the ~2s main-thread stall on click!
func begin_background_village_preload():
	if _village_preload_requested or _is_entering_village:
		return
	var st : ResourceLoader.ThreadLoadStatus = ResourceLoader.load_threaded_get_status(VILLAGE_SCENE_PATH)
	if st == ResourceLoader.THREAD_LOAD_IN_PROGRESS or st == ResourceLoader.THREAD_LOAD_LOADED:
		_village_preload_requested = true
		return
	var err : int = ResourceLoader.load_threaded_request(VILLAGE_SCENE_PATH, "", false)
	if err == OK:
		_village_preload_requested = true


# Transfer cleanly into the 3D Circular Fenced Grassy Waiting Yard after Play / Host / Join!
func enter_waiting_circle_scene():
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	begin_background_village_preload()
	get_tree().change_scene_to_file("res://scenes/LobbyStage3D.tscn")


# Transition cleanly into the live 3D village (free explore or active match) with zero freeze!
func enter_village_scene(start_as_match : bool, enable_enet : bool = false, host_ip : String = "127.0.0.1"):
	if _is_entering_village:
		return
	_is_entering_village = true
	is_active_match_session = start_as_match
	is_free_explore_session = not start_as_match
	use_enet_multiplayer = enable_enet
	multiplayer_host_ip = host_ip.strip_edges()
	_run_async_village_entry(start_as_match)


func _run_async_village_entry(start_as_match : bool):
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)

	# 1. Immediately display the game-matched cartoon loading screen (0ms freeze!)
	if loading_screen != null:
		if start_as_match and api_client != null and api_client.current_role_name != "":
			var role_label : String = api_client.current_role_name
			var model_key : String = VillageMultiplayerSync.map_role_name_to_model_key(role_label)
			var is_auth : bool = (api_client.current_team_number == 2)
			var faction_txt : String = "Village Authorities · Keep the Peace" if is_auth else "Corruption Syndicate · Hide Your Tracks"
			var accent : Color = Color("#00b7d5") if is_auth else Color("#ff9e0c")
			loading_screen.show_loading("YOUR SECRET ROLE", role_label, faction_txt, model_key, accent)
		else:
			loading_screen.show_loading(
				"ENTERING VILLAGE",
				"SONARGAON VILLAGE",
				"Free Village Tour · 42 Handcrafted Landmarks & 3-Preset Shadows",
				"Builder",
				Color("#1ec76b")
			)
		loading_screen.set_progress(0.08, "Loading village terrain & river...")

	# Yield 1 frame so the loading screen renders instantaneously before heavy work!
	await get_tree().process_frame

	# 2. Ensure background threaded load of Village_Map_corruption.tscn is ready
	begin_background_village_preload()
	var packed_village : PackedScene = null
	var progress_arr : Array = []
	while true:
		var st : ResourceLoader.ThreadLoadStatus = ResourceLoader.load_threaded_get_status(VILLAGE_SCENE_PATH, progress_arr)
		if st == ResourceLoader.THREAD_LOAD_LOADED:
			packed_village = ResourceLoader.load_threaded_get(VILLAGE_SCENE_PATH) as PackedScene
			break
		elif st == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			var raw_pct : float = float(progress_arr[0]) if progress_arr.size() > 0 else 0.15
			if loading_screen != null:
				loading_screen.set_progress(0.08 + raw_pct * 0.28, "Loading village terrain & roads...")
			await get_tree().process_frame
		else:
			# Fallback if threaded loader reported invalid/failed
			packed_village = load(VILLAGE_SCENE_PATH) as PackedScene
			break

	_village_preload_requested = false
	if packed_village == null:
		if loading_screen != null:
			loading_screen.fade_out_and_hide()
		_is_entering_village = false
		return

	if loading_screen != null:
		loading_screen.set_progress(0.38, "Initializing village world...")
	await get_tree().process_frame

	# 3. Switch scene with VillageBuildings deferred to our smooth chunked async spawner
	defer_buildings_async_boot = true
	var change_err : int = get_tree().change_scene_to_packed(packed_village)
	if change_err != OK:
		defer_buildings_async_boot = false
		if loading_screen != null:
			loading_screen.fade_out_and_hide()
		_is_entering_village = false
		return

	# Wait 1 frame for the new scene's _ready() nodes to enter the tree
	await get_tree().process_frame
	var cur_scene : Node = get_tree().current_scene
	if cur_scene == null:
		if loading_screen != null:
			loading_screen.fade_out_and_hide()
		_is_entering_village = false
		return

	# Briefly pause movement & keep cursor visible while chunked landmarks finish spawning
	var fp_player : Node = cur_scene.get_node_or_null("FirstPersonTestPlayer")
	if fp_player != null:
		fp_player.set("movement_locked", true)
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)

	# 4. Run chunked non-blocking building spawning (updates cartoon loading bar 38% -> 88%!)
	var bldg_loader : Node = cur_scene.get_node_or_null("VillageBuildings")
	if bldg_loader != null and bldg_loader.has_method("rebuild_all_buildings_async") and bldg_loader.get("is_buildings_ready") == false:
		var on_bldg_progress : Callable = func(fraction : float, caption : String):
			if loading_screen != null:
				loading_screen.set_progress(0.38 + fraction * 0.50, caption)
		await bldg_loader.rebuild_all_buildings_async(on_bldg_progress)

	# 5. Wait for Haat stall vendors & road villagers to finish spawning (88% -> 94%)
	if loading_screen != null:
		loading_screen.set_progress(0.90, "Waking Haat vendors & river ferries...")
	var vmv : Node = cur_scene.get_node_or_null("VillageMarketVillagers")
	if vmv != null and vmv.get("is_npcs_ready") == false and vmv.has_signal("npcs_ready"):
		await vmv.npcs_ready

	# 6. Warm 3 live rendered frames behind the loading curtain so Vulkan pipelines & shadows
	#    upload cleanly BEFORE the curtain lifts (zero initial stutter on frame 1!)
	if loading_screen != null:
		loading_screen.set_progress(0.96, "Warming sunlight & pre-baked shadows...")
	for _warm in range(3):
		await get_tree().process_frame

	if fp_player != null and is_instance_valid(fp_player):
		fp_player.set("movement_locked", false)
		if bool(fp_player.get("is_active_mode")):
			Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)
			fp_player.set("is_mouse_captured", true)

	if loading_screen != null:
		loading_screen.set_progress(1.0, "Welcome to Sonargaon Village!")
		loading_screen.fade_out_and_hide()
	_is_entering_village = false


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
	defer_buildings_async_boot = false
	_is_entering_village = false
	if loading_screen != null:
		loading_screen.visible = false
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	get_tree().change_scene_to_file("res://scenes/MainMenu.tscn")
