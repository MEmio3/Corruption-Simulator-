extends Node

# Connects 3D River Village stations to the Flask + MySQL 8.4 backend API.
# Uses plain HTTPRequest calls and explicit dictionaries so every query is easy to follow.

signal state_updated(state: Dictionary)
signal notice_received(text: String)
signal judgment_received(judgment: Dictionary)
signal db_report_received(report: Dictionary)

const STATION_RANGE := 6.0

var http: HTTPRequest
var is_busy: bool = false
var last_endpoint: String = ""
var last_state: Dictionary = {}
var station_points: Array = []


func _ready() -> void:
	http = HTTPRequest.new()
	http.timeout = 8.0
	add_child(http)
	http.request_completed.connect(_on_request_completed)

	# Define gameplay action stations matching Placement.csv coordinates
	station_points = [
		{"id": "T", "pos": Vector3(64.0, 0.0, 18.0), "label": "Tea & Tender Stall", "prompt": "Submit Tender Bid (Tk 68,000 + Envelope)", "kind": "bid"},
		{"id": "D", "pos": Vector3(30.0, 0.0, 46.0), "label": "Construction Depot", "prompt": "Deliver Genuine Steel (+Tk 8,000)", "kind": "action", "action": "Build with Steel"},
		{"id": "G", "pos": Vector3(20.0, 0.0, 58.0), "label": "Bamboo Grove", "prompt": "Swap Steel for Bamboo (+Tk 18,000, +25 Heat)", "kind": "action", "action": "Swap Steel for Bamboo"},
		{"id": "S", "pos": Vector3(87.0, 0.0, 46.0), "label": "Scrap Yard", "prompt": "Sell Stolen Rods (+Tk 12,000, +20 Heat)", "kind": "action", "action": "Sell Stolen Rods"},
		{"id": "P", "pos": Vector3(65.0, 0.0, 46.0), "label": "Hotline 106 Booth", "prompt": "Report Evidence Tip (+Tk 4,000, -10 Heat)", "kind": "action", "action": "Report to Hotline 106"},
		{"id": "Y", "pos": Vector3(88.0, 0.0, 18.0), "label": "Testing Yard", "prompt": "Honest Material Test & Stamp (+Tk 6,000)", "kind": "action", "action": "Inspect & Stamp"},
		{"id": "I", "pos": Vector3(30.0, 0.0, 18.0), "label": "Inspection Shed", "prompt": "Approve Weak Mix for Bribe (+Tk 14,000, +25 Heat)", "kind": "action", "action": "Take Bribe Stamp"},
		{"id": "M4", "pos": Vector3(84.0, 0.0, 76.0), "label": "Audit & VIP Garage", "prompt": "Face Audit Raid Check (Heat >= 70 Fines Pocket)", "kind": "action", "action": "Audit Raid Check"},
		{"id": "C4", "pos": Vector3(84.0, 0.0, -14.0), "label": "Public Hearing Hall", "prompt": "Call Judgment Day Verdict & Scoreboard!", "kind": "judgment"},
		{"id": "V1", "pos": Vector3(20.0, 0.0, -2.0), "label": "Team Vault 01", "prompt": "Stash All Pocket Taka Safely in Vault", "kind": "action", "action": "Stash Cash in Vault"},
		{"id": "V2", "pos": Vector3(76.0, 0.0, 66.0), "label": "Team Vault 02", "prompt": "Stash All Pocket Taka Safely in Vault", "kind": "action", "action": "Stash Cash in Vault"},
		{"id": "V3", "pos": Vector3(76.0, 0.0, -2.0), "label": "Team Vault 03", "prompt": "Stash All Pocket Taka Safely in Vault", "kind": "action", "action": "Stash Cash in Vault"},
		{"id": "V4", "pos": Vector3(20.0, 0.0, 66.0), "label": "Team Vault 04", "prompt": "Stash All Pocket Taka Safely in Vault", "kind": "action", "action": "Stash Cash in Vault"},
	]

	NetworkManager.next_round_received.connect(_on_remote_next_round)

	# Connect to existing multiplayer match OR start a new Solo/Duos match in MySQL 8.4
	if GameSession.token != "":
		if GameSession.match_id > 0:
			post_json("/game/state", {
				"token": GameSession.token,
				"match_id": GameSession.match_id,
				"round_no": GameSession.round_no,
			})
		elif GameSession.join_code != "" and GameSession.join_code != "LOCAL":
			post_json("/game/join_match", {
				"token": GameSession.token,
				"join_code": GameSession.join_code,
			})
		else:
			start_new_match()
	else:
		notice_received.emit("Offline Explore Mode — launch via Start.tscn + local.py for live MySQL 8.4 tracking.")


func start_new_match() -> void:
	post_json("/game/start_match", {"token": GameSession.token, "game_mode": GameSession.game_mode})


func advance_next_round() -> void:
	if GameSession.token == "" or GameSession.match_id == 0:
		notice_received.emit("Sign in via Start.tscn to advance rounds in MySQL 8.4.")
		return
	post_json("/game/next_round", {"token": GameSession.token, "match_id": GameSession.match_id})


func fetch_db_report() -> void:
	if GameSession.token == "":
		notice_received.emit("Sign in via Start.tscn + local.py to view the live MySQL 8.4 SQL Ledger.")
		return
	post_json("/game/db_report", {"token": GameSession.token, "match_id": GameSession.match_id})


func _on_remote_next_round(new_round_no: int) -> void:
	var village_root := get_parent()
	if village_root != null and village_root.has_method("update_bridge_visuals"):
		village_root.update_bridge_visuals(100)
	if GameSession.token != "" and GameSession.match_id > 0:
		post_json("/game/state", {
			"token": GameSession.token,
			"match_id": GameSession.match_id,
			"round_no": new_round_no,
		})


func find_nearest_station(player_pos: Vector3):
	var best = null
	var best_dist := STATION_RANGE
	for st in station_points:
		var st_pos: Vector3 = st["pos"]
		var d := player_pos.distance_to(st_pos)
		if d < best_dist:
			best_dist = d
			best = st
	return best


func trigger_station(station: Dictionary) -> void:
	if GameSession.token == "":
		notice_received.emit("Offline Mode: Sign in through Start.tscn to save '" + str(station["label"]) + "' actions in MySQL 8.4.")
		return
	if GameSession.match_id == 0:
		notice_received.emit("Waiting for MySQL match to initialize...")
		return

	var kind: String = str(station["kind"])
	if kind == "bid":
		post_json("/game/submit_bid", {
			"token": GameSession.token,
			"match_id": GameSession.match_id,
			"round_no": GameSession.round_no,
			"price": 68000,
			"promised_quality": "Steel",
			"envelope": 1000,
		})
	elif kind == "action":
		post_json("/game/action", {
			"token": GameSession.token,
			"match_id": GameSession.match_id,
			"round_no": GameSession.round_no,
			"action_type": str(station["action"]),
		})
	elif kind == "judgment":
		post_json("/game/judgment_day", {
			"token": GameSession.token,
			"match_id": GameSession.match_id,
			"round_no": GameSession.round_no,
		})


func post_json(endpoint: String, payload: Dictionary) -> void:
	if is_busy:
		return
	is_busy = true
	last_endpoint = endpoint
	var url: String = GameSession.backend_url + endpoint
	var headers := ["Content-Type: application/json"]
	var err := http.request(url, headers, HTTPClient.METHOD_POST, JSON.stringify(payload))
	if err != OK:
		is_busy = false
		notice_received.emit("Could not reach local Flask/MySQL service at " + GameSession.backend_url)


func _on_request_completed(_result: int, status: int, _headers: PackedStringArray, body: PackedByteArray) -> void:
	is_busy = false
	if status != 200:
		notice_received.emit("Backend offline (HTTP " + str(status) + "). Start Backend/Service/local.py.")
		return

	var parsed = JSON.parse_string(body.get_string_from_utf8())
	if not (parsed is Dictionary):
		notice_received.emit("Unexpected server response.")
		return

	var data: Dictionary = parsed
	if data.has("message"):
		notice_received.emit(str(data["message"]))
		return

	if data.get("ok", false):
		if last_endpoint == "/game/db_report":
			db_report_received.emit(data)
			return

		last_state = data
		var match_info: Dictionary = data.get("match", {})
		GameSession.match_id = int(match_info.get("match_id", GameSession.match_id))
		GameSession.round_no = int(match_info.get("round_no", GameSession.round_no))
		GameSession.join_code = str(match_info.get("join_code", GameSession.join_code))
		state_updated.emit(data)

		if last_endpoint == "/game/next_round":
			NetworkManager.broadcast_next_round(GameSession.round_no)

		# Update 3D bridge deck visuals (Intact / Cracked / Collapsed bamboo burst) and broadcast to peers
		var integrity: int = int(data.get("bridge_integrity", 100))
		var village_root := get_parent()
		if village_root != null and village_root.has_method("update_bridge_visuals"):
			village_root.update_bridge_visuals(integrity)
		NetworkManager.broadcast_bridge_state(integrity)

		if data.has("notice"):
			notice_received.emit(str(data["notice"]))
		if data.has("judgment"):
			judgment_received.emit(data["judgment"])
