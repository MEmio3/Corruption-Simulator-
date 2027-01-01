# File: godot_client/scripts/backend_api_client.gd
# Purpose: Clean JSON HTTP client connecting Godot 4 to the local or remote Flask API server.
#          Stores the signed-in player session, active room code, assigned village role,
#          and latest cycle state so all gameplay scripts share one clean source of truth.
# Rule: Never expose raw database terms or SQL errors to players — only friendly game messages.
class_name BackendApiClient
extends Node

signal session_updated
signal match_state_updated(match_state_data : Dictionary)

# Default local Flask server address (editable from the Lobby UI for LAN / Online servers)
@export var server_base_url : String = "http://127.0.0.1:5000"

# Signed-in local player state
var is_authenticated : bool = false
var is_using_local_auth_fallback : bool = false
var current_user_id : int = -1
var current_username : String = ""
var current_display_name : String = ""
var current_email : String = ""
var current_account_role : String = "PLAYER"
var auth_bearer_token : String = ""

# Active match / room state
var current_match_id : int = -1
var current_join_code : String = ""
var current_room_mode : String = "PRIVATE_ROOM"
var current_team_number : int = 1
var current_role_id : int = 0
var current_role_name : String = ""
var current_round_number : int = 0
var is_match_host : bool = false
var is_solo_practice_mode : bool = false

# Latest synchronized match payload from GET /api/matches/<match_id>/state
var latest_match_state : Dictionary = {}
var latest_roster_list : Array = []


# Helper: Send an async JSON HTTP request (GET or POST) and return a clean Dictionary
func send_json_request(endpoint_path : String, http_method : int, payload_dictionary : Dictionary = {}) -> Dictionary:
	var http_request_node : HTTPRequest = HTTPRequest.new()
	http_request_node.timeout = 8.0
	add_child(http_request_node)

	var clean_base_url : String = server_base_url.strip_edges()
	while clean_base_url.ends_with("/"):
		clean_base_url = clean_base_url.left(clean_base_url.length() - 1)
	var full_request_url : String = clean_base_url + endpoint_path

	var request_headers : PackedStringArray = PackedStringArray(["Content-Type: application/json"])
	if auth_bearer_token != "":
		request_headers.append("Authorization: Bearer " + auth_bearer_token)
	var serialized_body : String = ""
	if http_method == HTTPClient.METHOD_POST or http_method == HTTPClient.METHOD_PUT:
		serialized_body = JSON.stringify(payload_dictionary)

	var start_error : int = http_request_node.request(full_request_url, request_headers, http_method, serialized_body)
	if start_error != OK:
		http_request_node.queue_free()
		return {
			"ok": false,
			"http_status": 0,
			"message": "Could not reach the village server. Check that it is running.",
		}

	var completed_args : Array = await http_request_node.request_completed
	http_request_node.queue_free()

	var transport_result : int = int(completed_args[0])
	var http_status_code : int = int(completed_args[1])
	var response_body_bytes : PackedByteArray = completed_args[3]

	if transport_result != HTTPRequest.RESULT_SUCCESS:
		return {
			"ok": false,
			"http_status": http_status_code,
			"message": "Connection to the village server timed out or failed.",
		}

	var response_text : String = response_body_bytes.get_string_from_utf8().strip_edges()
	if response_text.begins_with("{") or response_text.begins_with("["):
		var json_parser : JSON = JSON.new()
		var parse_error : int = json_parser.parse(response_text)
		if parse_error == OK and typeof(json_parser.data) == TYPE_DICTIONARY:
			var response_dictionary : Dictionary = json_parser.data as Dictionary
			response_dictionary["http_status"] = http_status_code
			return response_dictionary

	return {
		"ok": false,
		"http_status": http_status_code,
		"message": "Received an unexpected reply from the village server.",
	}


# Check whether the Flask game server is online and ready
func check_server_health() -> Dictionary:
	return await send_json_request("/api/health", HTTPClient.METHOD_GET)


# Sign in or register a local village player account cleanly (dev fallback helper)
func sign_in_player_account(username_text : String, display_name_text : String) -> Dictionary:
	var request_body : Dictionary = {
		"username": username_text.strip_edges(),
		"display_name": display_name_text.strip_edges(),
	}
	var server_reply : Dictionary = await send_json_request(
		"/api/dev/quick_player",
		HTTPClient.METHOD_POST,
		request_body
	)
	if server_reply.get("ok", false) == true:
		is_authenticated = true
		current_user_id = int(server_reply.get("user_id", -1))
		current_username = str(server_reply.get("username", ""))
		current_display_name = str(server_reply.get("display_name", ""))
		if current_email == "":
			current_email = current_username.to_lower() + "@village.local"
		session_updated.emit()
	return server_reply


# Feature #1: Login via Abrar's /api/auth/login (falls back cleanly to /api/dev/quick_player ONLY on 404)
func login_player_account(identifier_text : String, password_text : String) -> Dictionary:
	var cleaned_identifier : String = identifier_text.strip_edges()
	var request_body : Dictionary = {
		"identifier": cleaned_identifier,
		"email_or_username": cleaned_identifier,
		"password": password_text,
	}
	var server_reply : Dictionary = await send_json_request(
		"/api/auth/login",
		HTTPClient.METHOD_POST,
		request_body
	)
	var http_status_code : int = int(server_reply.get("http_status", 0))
	if server_reply.get("ok", false) == true:
		is_using_local_auth_fallback = false
		_apply_authenticated_user_payload(server_reply)
		return server_reply

	# Only when /api/auth/login is not merged yet (HTTP 404), use clean local dev sign-in so UI stays testable!
	if http_status_code == 404 and not server_reply.has("message"):
		var derived_name : String = _derive_display_name_from_identifier(cleaned_identifier)
		var derived_username : String = derived_name.to_lower().replace(" ", "_")
		var fallback_reply : Dictionary = await sign_in_player_account(derived_username, derived_name)
		if fallback_reply.get("ok", false) == true:
			is_using_local_auth_fallback = true
			if cleaned_identifier.contains("@"):
				current_email = cleaned_identifier.to_lower()
			fallback_reply["dev_fallback"] = true
		return fallback_reply

	return server_reply


# Direct Sign-Up (no SMTP OTP on demo-showcase branch) -> creates real USER + PLAYER rows in MySQL!
func register_direct_account(
	display_name_text : String,
	email_text : String,
	username_text : String,
	password_text : String
) -> Dictionary:
	var request_body : Dictionary = {
		"display_name": display_name_text.strip_edges(),
		"email": email_text.strip_edges().to_lower(),
		"username": username_text.strip_edges(),
		"password": password_text,
	}
	var server_reply : Dictionary = await send_json_request(
		"/api/auth/register/direct",
		HTTPClient.METHOD_POST,
		request_body
	)
	if server_reply.get("ok", false) == true:
		is_using_local_auth_fallback = false
		_apply_authenticated_user_payload(server_reply)
	return server_reply


# Demo Showcase API (real MySQL GAME_MATCH / TEAM / JOINS / PROJECT / ROUND / PLAYS / ACTS!)
func prepare_demo_showcase_room() -> Dictionary:
	var server_reply : Dictionary = await send_json_request(
		"/api/demo/prepare",
		HTTPClient.METHOD_POST,
		{"user_id": current_user_id}
	)
	if server_reply.get("ok", false) == true:
		current_match_id = int(server_reply.get("match_id", -1))
		current_join_code = str(server_reply.get("join_code", ""))
		current_team_number = 1
		is_match_host = true
		latest_roster_list = server_reply.get("roster", [])
		session_updated.emit()
	return server_reply


func join_demo_bot_to_room(bot_user_id : int, bot_team_no : int) -> Dictionary:
	if current_match_id <= 0:
		return {"ok": false}
	var server_reply : Dictionary = await send_json_request(
		"/api/demo/" + str(current_match_id) + "/join_bot",
		HTTPClient.METHOD_POST,
		{"user_id": bot_user_id, "team_no": bot_team_no}
	)
	if server_reply.get("ok", false) == true:
		latest_roster_list = server_reply.get("roster", [])
		session_updated.emit()
	return server_reply


func start_demo_showcase_match() -> Dictionary:
	if current_match_id <= 0:
		return {"ok": false}
	var server_reply : Dictionary = await send_json_request(
		"/api/demo/" + str(current_match_id) + "/start",
		HTTPClient.METHOD_POST,
		{"user_id": current_user_id}
	)
	if server_reply.get("ok", false) == true:
		latest_match_state = server_reply
		var cycle_info : Dictionary = server_reply.get("cycle", {})
		current_round_number = int(cycle_info.get("round_no", 1))
		var players_list : Array = server_reply.get("players", [])
		for i in range(players_list.size()):
			var p_row : Dictionary = players_list[i]
			if int(p_row.get("user_id", -1)) == current_user_id:
				current_role_id = int(p_row.get("role_id", 0))
				current_role_name = str(p_row.get("role_name", "Construction Worker"))
				current_team_number = int(p_row.get("team_no", 1))
				break
		match_state_updated.emit(server_reply)
		session_updated.emit()
	return server_reply


func trigger_demo_script_step(step_name : String) -> Dictionary:
	if current_match_id <= 0:
		return {"ok": false}
	var server_reply : Dictionary = await send_json_request(
		"/api/demo/" + str(current_match_id) + "/script_step",
		HTTPClient.METHOD_POST,
		{"step": step_name}
	)
	if server_reply.get("ok", false) == true:
		latest_match_state = server_reply
		session_updated.emit()
	return server_reply


func finish_demo_showcase_match() -> Dictionary:
	if current_match_id <= 0:
		return {"ok": false}
	var server_reply : Dictionary = await send_json_request(
		"/api/demo/" + str(current_match_id) + "/finish",
		HTTPClient.METHOD_POST,
		{"user_id": current_user_id}
	)
	if server_reply.get("ok", false) == true:
		latest_match_state = server_reply
		session_updated.emit()
	return server_reply


# Feature #1: Step 1 of Registration — request 6-digit SMTP Email OTP via /api/auth/register/request-otp
func request_signup_email_otp(
	display_name_text : String,
	email_text : String,
	username_text : String,
	password_text : String
) -> Dictionary:
	var request_body : Dictionary = {
		"display_name": display_name_text.strip_edges(),
		"email": email_text.strip_edges().to_lower(),
		"username": username_text.strip_edges(),
		"password": password_text,
	}
	var server_reply : Dictionary = await send_json_request(
		"/api/auth/register/request-otp",
		HTTPClient.METHOD_POST,
		request_body
	)
	if int(server_reply.get("http_status", 0)) == 404:
		return {
			"ok": true,
			"http_status": 200,
			"dev_fallback": true,
			"message": "Preview mode: enter any 6 digits (e.g. 123456) to verify.",
		}
	return server_reply


# Feature #1: Step 2 of Registration — verify 6-digit OTP & create USER + PLAYER via /api/auth/register/verify-otp
func verify_signup_email_otp(
	email_text : String,
	otp_code_text : String,
	display_name_text : String,
	username_text : String,
	password_text : String
) -> Dictionary:
	var request_body : Dictionary = {
		"email": email_text.strip_edges().to_lower(),
		"otp_code": otp_code_text.strip_edges(),
		"display_name": display_name_text.strip_edges(),
		"username": username_text.strip_edges(),
		"password": password_text,
	}
	var server_reply : Dictionary = await send_json_request(
		"/api/auth/register/verify-otp",
		HTTPClient.METHOD_POST,
		request_body
	)
	var http_status_code : int = int(server_reply.get("http_status", 0))
	if server_reply.get("ok", false) == true:
		is_using_local_auth_fallback = false
		_apply_authenticated_user_payload(server_reply)
		return server_reply

	if http_status_code == 404:
		var cleaned_name : String = display_name_text.strip_edges()
		var cleaned_username : String = username_text.strip_edges().to_lower().replace(" ", "_")
		var fallback_reply : Dictionary = await sign_in_player_account(cleaned_username, cleaned_name)
		if fallback_reply.get("ok", false) == true:
			is_using_local_auth_fallback = true
			current_email = email_text.strip_edges().to_lower()
			fallback_reply["dev_fallback"] = true
		return fallback_reply

	return server_reply


# Feature #1: Step 1 of Forgot Password — send 6-digit reset OTP via /api/auth/forgot-password/request-otp
func request_password_reset_otp(email_text : String) -> Dictionary:
	var request_body : Dictionary = {
		"email": email_text.strip_edges().to_lower(),
	}
	var server_reply : Dictionary = await send_json_request(
		"/api/auth/forgot-password/request-otp",
		HTTPClient.METHOD_POST,
		request_body
	)
	if int(server_reply.get("http_status", 0)) == 404:
		return {
			"ok": true,
			"http_status": 200,
			"dev_fallback": true,
			"message": "Preview mode: enter any 6 digits and a new password.",
		}
	return server_reply


# Feature #1: Step 2 of Forgot Password — verify reset OTP & update password via /api/auth/forgot-password/reset
func confirm_password_reset_with_otp(email_text : String, otp_code_text : String, new_password_text : String) -> Dictionary:
	var request_body : Dictionary = {
		"email": email_text.strip_edges().to_lower(),
		"otp_code": otp_code_text.strip_edges(),
		"new_password": new_password_text,
	}
	var server_reply : Dictionary = await send_json_request(
		"/api/auth/forgot-password/reset",
		HTTPClient.METHOD_POST,
		request_body
	)
	if int(server_reply.get("http_status", 0)) == 404:
		return {
			"ok": true,
			"http_status": 200,
			"dev_fallback": true,
			"message": "Password updated (preview mode). Please log in.",
		}
	return server_reply


# Feature #1: Logout cleanly via /api/auth/logout and clear all local session credentials
func logout_player_account() -> Dictionary:
	if is_authenticated and not is_using_local_auth_fallback:
		await send_json_request("/api/auth/logout", HTTPClient.METHOD_POST, {"user_id": current_user_id})
	is_authenticated = false
	is_using_local_auth_fallback = false
	current_user_id = -1
	current_username = ""
	current_display_name = ""
	current_email = ""
	current_account_role = "PLAYER"
	auth_bearer_token = ""
	current_match_id = -1
	current_join_code = ""
	current_role_id = 0
	current_role_name = ""
	current_round_number = 0
	is_match_host = false
	latest_roster_list = []
	latest_match_state = {}
	session_updated.emit()
	return {"ok": true}


func _apply_authenticated_user_payload(server_reply : Dictionary):
	var user_payload : Dictionary = server_reply
	if server_reply.has("user") and typeof(server_reply["user"]) == TYPE_DICTIONARY:
		user_payload = server_reply["user"] as Dictionary

	is_authenticated = true
	current_user_id = int(user_payload.get("user_id", current_user_id))
	current_username = str(user_payload.get("username", current_username))
	current_display_name = str(user_payload.get("display_name", current_username))
	current_email = str(user_payload.get("email", current_email))
	current_account_role = str(user_payload.get("account_role", user_payload.get("admin_level", "PLAYER")))
	if server_reply.has("token"):
		auth_bearer_token = str(server_reply.get("token", ""))
	elif server_reply.has("access_token"):
		auth_bearer_token = str(server_reply.get("access_token", ""))
	session_updated.emit()


func _derive_display_name_from_identifier(identifier_text : String) -> String:
	var base_text : String = identifier_text
	if base_text.contains("@"):
		base_text = base_text.split("@")[0]
	base_text = base_text.replace("_", " ").replace(".", " ").strip_edges()
	if base_text.length() < 2:
		return "Villager"
	return base_text.capitalize()


# Provision a quick AI stand-in player account for Solo Practice testing of all 5 roles
func provision_practice_bot_account(bot_username : String, bot_display_name : String) -> Dictionary:
	var request_body : Dictionary = {
		"username": bot_username,
		"display_name": bot_display_name,
	}
	return await send_json_request("/api/dev/quick_player", HTTPClient.METHOD_POST, request_body)


# Feature #4: Create a new PRIVATE_ROOM or PUBLIC_RANDOM village lobby
func create_village_room(room_mode : String, preferred_team_number : int = 1) -> Dictionary:
	var request_body : Dictionary = {
		"user_id": current_user_id,
		"mode": room_mode,
		"team_no": preferred_team_number,
	}
	var server_reply : Dictionary = await send_json_request(
		"/api/matches/create",
		HTTPClient.METHOD_POST,
		request_body
	)
	if server_reply.get("ok", false) == true:
		current_match_id = int(server_reply.get("match_id", -1))
		current_join_code = str(server_reply.get("join_code", ""))
		current_room_mode = str(server_reply.get("mode", room_mode))
		current_team_number = preferred_team_number
		is_match_host = true
		latest_roster_list = server_reply.get("roster", [])
		session_updated.emit()
	return server_reply


# Feature #4: Join a room by 6-letter join code OR auto-match into an open public room
func join_village_room(join_code_text : String, preferred_team_number : int = 0) -> Dictionary:
	var request_body : Dictionary = {
		"user_id": current_user_id,
		"join_code": join_code_text.strip_edges().to_upper(),
		"team_no": preferred_team_number,
	}
	var server_reply : Dictionary = await send_json_request(
		"/api/matches/join",
		HTTPClient.METHOD_POST,
		request_body
	)
	if server_reply.get("ok", false) == true:
		current_match_id = int(server_reply.get("match_id", -1))
		current_join_code = str(server_reply.get("join_code", ""))
		current_team_number = int(server_reply.get("team_no", 1))
		is_match_host = false
		latest_roster_list = server_reply.get("roster", [])
		session_updated.emit()
	return server_reply


# Seat an extra AI bot user into the current room (used ONLY in 1-Click Solo Practice mode)
func seat_practice_bot_in_room(bot_user_id : int, team_number : int) -> Dictionary:
	var request_body : Dictionary = {
		"user_id": bot_user_id,
		"join_code": current_join_code,
		"team_no": team_number,
	}
	return await send_json_request("/api/matches/join", HTTPClient.METHOD_POST, request_body)


# Feature #4: Refresh live room roster
func fetch_room_roster(target_match_id : int = -1) -> Dictionary:
	var lookup_match_id : int = target_match_id
	if lookup_match_id < 0:
		lookup_match_id = current_match_id
	var server_reply : Dictionary = await send_json_request(
		"/api/matches/" + str(lookup_match_id) + "/roster",
		HTTPClient.METHOD_GET
	)
	if server_reply.get("ok", false) == true:
		latest_roster_list = server_reply.get("roster", [])
	return server_reply


# Feature #4: Leave current lobby cleanly
func leave_current_room() -> Dictionary:
	if current_match_id < 0 or current_user_id < 0:
		return {"ok": true}
	var server_reply : Dictionary = await send_json_request(
		"/api/matches/" + str(current_match_id) + "/leave",
		HTTPClient.METHOD_POST,
		{"user_id": current_user_id}
	)
	if server_reply.get("ok", false) == true:
		current_match_id = -1
		current_join_code = ""
		current_role_id = 0
		current_role_name = ""
		current_round_number = 0
		is_match_host = false
		latest_roster_list = []
		latest_match_state = {}
		session_updated.emit()
	return server_reply


# Feature #6 & #11: Start Cycle 1, 2, or 3 with fresh randomized Ministry Grant & Daily Event
func start_match_cycle(round_number : int, optional_role_assignments : Dictionary = {}) -> Dictionary:
	var request_body : Dictionary = {"round_no": round_number}
	if round_number == 1 and optional_role_assignments.is_empty():
		request_body["live_village"] = true
	if not optional_role_assignments.is_empty():
		request_body["role_assignments"] = optional_role_assignments
	var server_reply : Dictionary = await send_json_request(
		"/api/matches/" + str(current_match_id) + "/cycles/start",
		HTTPClient.METHOD_POST,
		request_body
	)
	if server_reply.get("ok", false) == true:
		current_round_number = int(server_reply.get("round_no", round_number))
	return server_reply


# Feature #6 & #8: Pull complete live cycle state, player roles, Heat tiers & 40s warrants
func fetch_live_match_state(target_match_id : int = -1) -> Dictionary:
	var lookup_match_id : int = target_match_id
	if lookup_match_id < 0:
		lookup_match_id = current_match_id
	var server_reply : Dictionary = await send_json_request(
		"/api/matches/" + str(lookup_match_id) + "/state",
		HTTPClient.METHOD_GET
	)
	if server_reply.get("ok", false) == true:
		latest_match_state = server_reply
		var cycle_info : Dictionary = server_reply.get("cycle", {})
		current_round_number = int(cycle_info.get("round_no", current_round_number))

		# Sync local player's assigned role & faction from live server state
		var players_list : Array = server_reply.get("players", [])
		for i in range(players_list.size()):
			var player_entry : Dictionary = players_list[i]
			if int(player_entry.get("user_id", -1)) == current_user_id:
				current_role_id = int(player_entry.get("role_id", 0))
				current_role_name = str(player_entry.get("role_name", ""))
				current_team_number = int(player_entry.get("team_no", current_team_number))
				break

		match_state_updated.emit(server_reply)
	return server_reply


# Feature #7: Commit a corruption or role action
func commit_corruption_action(
	action_type_text : String,
	cash_delta_taka : int,
	heat_delta_value : float,
	target_user_id : int = -1,
	village : Dictionary = {}
) -> Dictionary:
	var resolved_target_id : int = target_user_id
	if resolved_target_id < 0:
		resolved_target_id = current_user_id
	var request_body : Dictionary = {
		"initiator_id": current_user_id,
		"target_id": resolved_target_id,
		"action_type": action_type_text,
		"cash_delta": cash_delta_taka,
		"village": village,
		"amount": abs(cash_delta_taka),
		"heat_delta": heat_delta_value,
	}
	return await send_json_request(
		"/api/matches/" + str(current_match_id) + "/actions/commit",
		HTTPClient.METHOD_POST,
		request_body
	)


# Feature #8: Submit snitch tip -> boosts suspect Heat & issues 40-second Police Capture Warrant
func submit_snitch_warrant(target_suspect_id : int, heat_spike_value : float = 35.0, action_type : String = "SNITCH_WARRANT_ALERT", village : Dictionary = {}) -> Dictionary:
	var request_body : Dictionary = {
		"initiator_id": current_user_id,
		"target_id": target_suspect_id,
		"action_type": action_type,
		"heat_spike": heat_spike_value,
		"village": village,
	}
	return await send_json_request(
		"/api/matches/" + str(current_match_id) + "/snitch",
		HTTPClient.METHOD_POST,
		request_body
	)


# Feature #8: Execute Police Taser Arrest / 10s Pistol Takedown / Reporter Photo Bust
func execute_arrest_or_bust(target_suspect_id : int, bust_action_type : String, village : Dictionary = {}) -> Dictionary:
	var request_body : Dictionary = {
		"initiator_id": current_user_id,
		"target_id": target_suspect_id,
		"action_type": bust_action_type,
		"village": village,
	}
	return await send_json_request(
		"/api/matches/" + str(current_match_id) + "/arrest",
		HTTPClient.METHOD_POST,
		request_body
	)


# Feature #9: Bank Pocket Cash to Hidden Stash (0% fee) or Syndicate Quota Vault (10% fee)
func transfer_cash_to_stash_or_vault(transfer_type_text : String, amount_taka : int, village : Dictionary = {}) -> Dictionary:
	var request_body : Dictionary = {
		"user_id": current_user_id,
		"transfer_type": transfer_type_text,
		"village": village,
		"amount": amount_taka,
	}
	return await send_json_request(
		"/api/matches/" + str(current_match_id) + "/cash/transfer",
		HTTPClient.METHOD_POST,
		request_body
	)


# Feature #10: Transfer Taka between two players (20s bKash split, Bamboo rotation, or Jail Gush bribe)
func execute_inter_player_transfer(
	target_player_id : int,
	interaction_type : String,
	amount_taka : int,
	initiator_heat_delta : float = 0.0,
	target_heat_delta : float = 0.0,
	village : Dictionary = {}
) -> Dictionary:
	var request_body : Dictionary = {
		"initiator_id": current_user_id,
		"target_id": target_player_id,
		"action_type": interaction_type,
		"amount": amount_taka,
		"initiator_heat_delta": initiator_heat_delta,
		"target_heat_delta": target_heat_delta,
		"village": village,
	}
	return await send_json_request(
		"/api/matches/" + str(current_match_id) + "/interactions/transfer",
		HTTPClient.METHOD_POST,
		request_body
	)


# Feature #3: Fetch full Player Profile, Career Stats & 5-table JOIN Match History
func fetch_player_profile(target_user_id : int = -1) -> Dictionary:
	var lookup_user_id : int = target_user_id
	if lookup_user_id <= 0:
		lookup_user_id = current_user_id
	if lookup_user_id <= 0:
		return {"ok": false, "message": "Please log in first to view your profile."}
	return await send_json_request(
		"/api/players/" + str(lookup_user_id) + "/profile",
		HTTPClient.METHOD_GET
	)


# Feature #3: Update Player display name inside PLAYER table atomically
func update_player_display_name(new_display_name : String) -> Dictionary:
	if current_user_id <= 0:
		return {"ok": false, "message": "Please log in first."}
	var request_body : Dictionary = {
		"display_name": new_display_name.strip_edges(),
	}
	var server_reply : Dictionary = await send_json_request(
		"/api/players/" + str(current_user_id) + "/profile",
		HTTPClient.METHOD_PUT,
		request_body
	)
	if server_reply.get("ok", false) == true:
		var profile_dict : Dictionary = server_reply.get("profile", {}) as Dictionary
		if profile_dict.has("display_name"):
			current_display_name = str(profile_dict.get("display_name", current_display_name))
			session_updated.emit()
	return server_reply


# Feature #3: Fetch all participants, roles, ranks & scores for one clicked match
func fetch_match_participants(target_match_id : int) -> Dictionary:
	if target_match_id <= 0:
		return {"ok": false, "message": "Invalid match selected."}
	return await send_json_request(
		"/api/matches/" + str(target_match_id) + "/participants",
		HTTPClient.METHOD_GET
	)


# Feature #12 Companion: Fetch All-Time Village Leaderboard
func fetch_village_leaderboard() -> Dictionary:
	return await send_json_request("/api/leaderboard", HTTPClient.METHOD_GET)
