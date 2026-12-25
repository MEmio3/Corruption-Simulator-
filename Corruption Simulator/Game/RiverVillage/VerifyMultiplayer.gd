extends Node

# Visual verification for Lobby.tscn, Collapsed Bamboo Bridge swap, and RemotePlayer avatar.

var step := 0
var wait_frames := 0
var lobby_inst: Control
var map_inst: Node3D
var cam: Camera3D


func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	GameSession.username = "Maruf"
	GameSession.join_code = "RV4821"
	var lpack := load("res://Game/Lobby.tscn") as PackedScene
	lobby_inst = lpack.instantiate() as Control
	add_child(lobby_inst)
	# Preview lobby with 2 connected players
	NetworkManager.players = {
		1: {"username": "Maruf", "color_index": 0},
		2: {"username": "Rafi", "color_index": 1},
	}
	NetworkManager.lobby_updated.emit(NetworkManager.players)
	wait_frames = 55


func _process(_delta: float) -> void:
	if wait_frames > 0:
		wait_frames -= 1
		return

	if step == 0:
		var img := get_viewport().get_texture().get_image()
		img.save_png("E:/0_CorruptionSimulator/RiverVillage/QA/Godot_Lobby.png")
		print("SAVED_SHOT: Godot_Lobby.png")
		lobby_inst.queue_free()

		# Load RiverVillage and preview the [Tab] Live MySQL 8.4 SQL Ledger overlay over the live 3D village!
		var vpack := load("res://Game/RiverVillage/RiverVillage.tscn") as PackedScene
		map_inst = vpack.instantiate() as Node3D
		add_child(map_inst)
		var pl := map_inst.get_node_or_null("Player")
		if pl != null:
			pl.set_physics_process(false)
			pl.visible = false
		var hud := map_inst.get_node_or_null("VillageHud")
		if hud != null:
			hud._on_state_updated({
				"match": {"join_code": "RVA8GE", "game_mode": "Duos", "round_no": 2, "map_name": "City Junction"},
				"player": {"role_name": "Inspector", "special_power": "Surprise Check", "pocket_cash": 16000, "team_name": "Team Padma", "team_vault_cash": 41000, "photos_left": 2, "suspicion": 40},
				"sections": [{"build_stage": "Deck"}],
				"bridge_integrity": 33,
			})
			hud._on_db_report_received({
				"table_counts": {"account": 4, "player": 4, "game_match": 3, "team": 2, "membership": 5, "game_round": 4, "game_map": 8, "game_role": 10, "participation": 7, "bid": 3, "project_section": 4, "game_action": 18},
				"rounds": [
					{"round_no": 1, "map_name": "River Village", "phase": "Judgment Day", "budget": 80000, "outcome": "Collapsed"},
					{"round_no": 2, "map_name": "City Junction", "phase": "Build & Scheme", "budget": 90000, "outcome": "In Progress"},
				],
				"teams": [
					{"team_no": 2, "team_name": "Team Meghna", "vault_cash": 41000},
					{"team_no": 1, "team_name": "Team Padma", "vault_cash": 16000},
				],
				"action_summary": [
					{"action_type": "Stash Cash in Vault", "count": 1, "total_taka": 41000, "total_heat": 0},
					{"action_type": "Swap Steel for Bamboo", "count": 2, "total_taka": 36000, "total_heat": 50},
					{"action_type": "Build with Steel", "count": 1, "total_taka": 8000, "total_heat": 0},
					{"action_type": "Report to Hotline 106", "count": 1, "total_taka": 4000, "total_heat": -10},
				],
				"bids": [
					{"round_no": 1, "bidder": "qa370player", "price": 68000, "quality": "Steel", "thick_card": true},
				],
			})
		map_inst.update_bridge_visuals(25)
		step = 1
		wait_frames = 5
	elif step == 1:
		var img2 := get_viewport().get_texture().get_image()
		img2.save_png("E:/0_CorruptionSimulator/RiverVillage/QA/Godot_SQLLedger.png")
		print("SAVED_SHOT: Godot_SQLLedger.png")
		print("GODOT_DUOS_LEDGER_PASS")
		get_tree().quit(0)
