extends Control

# Playful multiplayer & solo lobby matching the Start.tscn visual style (1440 x 810 canvas).
# Uses explicit (x, y, width, height) before Pop.setup() so gloss, pivot, and slide-in animations align cleanly.

var font = preload("res://Game/Fonts/LilitaOne.ttf")
var pink := Color("#ff2474")
var cyan := Color("#00b7d5")
var violet := Color("#6644c6")
var gold := Color("#ff9e0c")

var http: HTTPRequest
var card: Panel
var status_label: Label
var code_label: Label
var roster_label: Label
var ip_input: LineEdit
var code_input: LineEdit
var mode_btn: Button
var start_btn: Node


func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	http = HTTPRequest.new()
	http.timeout = 8.0
	add_child(http)
	http.request_completed.connect(_on_http_done)

	NetworkManager.lobby_updated.connect(_on_lobby_updated)
	NetworkManager.connection_status_changed.connect(_on_status_changed)

	build_ui()


func build_ui() -> void:
	# Warm deep sunset backdrop matching Start.tscn mood
	var bg := ColorRect.new()
	bg.position = Vector2.ZERO
	bg.size = Vector2(1440, 810)
	bg.color = Color("#1e1532")
	add_child(bg)

	# Centered rounded lobby card (1040 x 690 inside 1440 x 810)
	card = Panel.new()
	card.position = Vector2(200, 60)
	card.size = Vector2(1040, 690)
	var style := StyleBoxFlat.new()
	style.bg_color = Color("#281d42")
	style.border_color = Color("#ffd56b")
	style.set_border_width_all(4)
	style.set_corner_radius_all(26)
	style.shadow_color = Color(0, 0, 0, 0.45)
	style.shadow_size = 20
	card.add_theme_stylebox_override("panel", style)
	add_child(card)

	# Title & subtitle
	add_label("RIVER VILLAGE LOBBY", 40, 26, 960, 44, Color("#ffe37d"))
	var user_display: String = GameSession.username if GameSession.username != "" else "Guest (Offline)"
	add_label("Signed in as: " + user_display + "   •   2–8 Players (ENet UDP 7777 + MySQL 8.4)", 40, 82, 960, 20, Color("#e4daf2"))

	# Subtle divider line between left and right columns
	var divider := ColorRect.new()
	divider.position = Vector2(518, 134)
	divider.size = Vector2(3, 476)
	divider.color = Color(0.55, 0.45, 0.78, 0.42)
	card.add_child(divider)

	# --- LEFT COLUMN: MODE TOGGLE / HOST / SOLO / MATCH CODE / START ---
	add_label("HOST OR PRACTICE", 46, 130, 434, 24, Color("#ffd56b"))

	mode_btn = Button.new()
	mode_btn.text = "MODE: SOLO  (Click for Duos Teams)"
	mode_btn.position = Vector2(46, 166)
	mode_btn.size = Vector2(434, 46)
	mode_btn.add_theme_font_override("font", font)
	mode_btn.add_theme_font_size_override("font_size", 19)
	var mstyle := StyleBoxFlat.new()
	mstyle.bg_color = Color("#3a2b61")
	mstyle.border_color = Color("#ffe37d")
	mstyle.set_border_width_all(2)
	mstyle.set_corner_radius_all(12)
	mode_btn.add_theme_stylebox_override("normal", mstyle)
	mode_btn.pressed.connect(_on_toggle_mode_pressed)
	card.add_child(mode_btn)

	add_pop_button("HOST MULTIPLAYER (2-8)", 46, 224, 434, 64, gold, _on_host_pressed, 25)
	add_pop_button("SOLO PRACTICE MATCH", 46, 304, 434, 60, cyan, _on_solo_pressed, 24)

	# Join Code highlight box
	var code_box := Panel.new()
	code_box.position = Vector2(46, 380)
	code_box.size = Vector2(434, 60)
	var cb_style := StyleBoxFlat.new()
	cb_style.bg_color = Color("#1b132e")
	cb_style.border_color = Color("#57d4cb")
	cb_style.set_border_width_all(2)
	cb_style.set_corner_radius_all(14)
	code_box.add_theme_stylebox_override("panel", cb_style)
	card.add_child(code_box)

	code_label = add_label("Match Join Code:  —", 46, 394, 434, 25, Color("#8ff5e8"))

	start_btn = add_pop_button("START MATCH FOR ALL", 46, 456, 434, 64, pink, _on_start_match_pressed, 25)
	start_btn.visible = false

	add_pop_button("BACK TO TITLE", 46, 538, 240, 54, violet, _on_back_pressed, 20)

	# --- RIGHT COLUMN: JOIN FRIEND + CONNECTED ROSTER ---
	add_label("JOIN A FRIEND'S MATCH", 558, 134, 434, 24, Color("#ffd56b"))

	ip_input = add_entry("Host IP (127.0.0.1 for same PC)", "127.0.0.1", 558, 176, 434, 54)
	code_input = add_entry("MySQL Join Code (e.g. RV4821)", "", 558, 244, 434, 54)
	add_pop_button("JOIN MATCH", 558, 314, 434, 62, cyan, _on_join_pressed, 25)

	# Connected Player Roster Box
	var roster_box := Panel.new()
	roster_box.position = Vector2(558, 398)
	roster_box.size = Vector2(434, 206)
	var rb_style := StyleBoxFlat.new()
	rb_style.bg_color = Color("#1b132e")
	rb_style.border_color = Color("#6f5ca3")
	rb_style.set_border_width_all(2)
	rb_style.set_corner_radius_all(14)
	roster_box.add_theme_stylebox_override("panel", rb_style)
	card.add_child(roster_box)

	roster_label = Label.new()
	roster_label.position = Vector2(576, 412)
	roster_label.size = Vector2(398, 178)
	roster_label.text = "Connected Players:\n  (Click Host or Join to connect)"
	roster_label.add_theme_font_size_override("font_size", 19)
	roster_label.add_theme_color_override("font_color", Color("#f2ecfa"))
	card.add_child(roster_label)

	# Bottom status line
	status_label = add_label("Ready. Roles are dealt secretly and randomly when the match begins.", 40, 632, 960, 19, Color("#c9e8d2"))


func add_label(text: String, x: float, y: float, w: float, pts: int, col: Color) -> Label:
	var item := Label.new()
	item.text = text
	item.position = Vector2(x, y)
	item.size.x = w
	item.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	item.add_theme_font_override("font", font)
	item.add_theme_font_size_override("font_size", pts)
	item.add_theme_color_override("font_color", col)
	item.add_theme_constant_override("outline_size", 5)
	item.add_theme_color_override("font_outline_color", Color("#190e2b"))
	card.add_child(item)
	return item


func add_entry(placeholder: String, default_text: String, x: float, y: float, w: float, h: float) -> LineEdit:
	var field := LineEdit.new()
	field.placeholder_text = placeholder
	field.text = default_text
	field.position = Vector2(x, y)
	field.size = Vector2(w, h)
	field.alignment = HORIZONTAL_ALIGNMENT_CENTER
	field.add_theme_font_size_override("font_size", 21)
	var st := StyleBoxFlat.new()
	st.bg_color = Color("#1d1430")
	st.border_color = Color("#fff2c9")
	st.set_border_width_all(3)
	st.set_corner_radius_all(14)
	field.add_theme_stylebox_override("normal", st)
	field.add_theme_color_override("font_placeholder_color", Color("#bdb2cc"))
	card.add_child(field)
	return field


func add_pop_button(text: String, x: float, y: float, w: float, h: float, colour: Color, callback: Callable, pts: int) -> Node:
	var item = preload("res://Game/Pop.gd").new()
	card.add_child(item)
	item.position = Vector2(x, y)
	item.size = Vector2(w, h)
	item.setup(text, colour, font, pts)
	item.pressed.connect(callback)
	return item


func _on_toggle_mode_pressed() -> void:
	if GameSession.game_mode == "Solo":
		GameSession.game_mode = "Duos"
		mode_btn.text = "MODE: DUOS TEAMS  (Shared Team Vaults)"
	else:
		GameSession.game_mode = "Solo"
		mode_btn.text = "MODE: SOLO  (Click for Duos Teams)"


func _on_host_pressed() -> void:
	if not NetworkManager.host_game():
		return
	start_btn.visible = true
	if GameSession.token != "":
		status_label.text = "Creating MySQL 8.4 " + GameSession.game_mode + " match..."
		var payload := {"token": GameSession.token, "game_mode": GameSession.game_mode}
		http.request(
			GameSession.backend_url + "/game/start_match",
			["Content-Type: application/json"],
			HTTPClient.METHOD_POST,
			JSON.stringify(payload)
		)
	else:
		GameSession.join_code = "LOCAL"
		code_label.text = "Match Join Code:  LOCAL"


func _on_join_pressed() -> void:
	var ip := ip_input.text.strip_edges()
	if ip == "":
		ip = "127.0.0.1"
	GameSession.join_code = code_input.text.strip_edges().to_upper()
	NetworkManager.join_game(ip)


func _on_solo_pressed() -> void:
	NetworkManager.close_connection()
	GameSession.match_id = 0
	GameSession.join_code = ""
	get_tree().change_scene_to_file("res://Game/RiverVillage/RiverVillage.tscn")


func _on_start_match_pressed() -> void:
	NetworkManager.host_start_river_village()


func _on_back_pressed() -> void:
	NetworkManager.close_connection()
	get_tree().change_scene_to_file("res://Game/Start.tscn")


func _on_lobby_updated(roster: Dictionary) -> void:
	var lines := ["Connected Players (" + str(roster.size()) + " / 8):"]
	for pid in roster:
		var info: Dictionary = roster[pid]
		var tag := " [HOST]" if int(pid) == 1 else ""
		lines.append("  • " + str(info.get("username", "Player")) + tag)
	roster_label.text = "\n".join(lines)
	if GameSession.join_code != "":
		code_label.text = "Match Join Code:  " + GameSession.join_code


func _on_status_changed(text: String) -> void:
	status_label.text = text


func _on_http_done(_result: int, status: int, _headers: PackedStringArray, body: PackedByteArray) -> void:
	if status != 200:
		status_label.text = "Backend offline — hosting in LAN-only mode."
		return
	var parsed = JSON.parse_string(body.get_string_from_utf8())
	if parsed is Dictionary and parsed.get("ok", false):
		var m: Dictionary = parsed.get("match", {})
		GameSession.match_id = int(m.get("match_id", 0))
		GameSession.round_no = int(m.get("round_no", 1))
		GameSession.join_code = str(m.get("join_code", ""))
		code_label.text = "Match Join Code:  " + GameSession.join_code
		status_label.text = "Match created in MySQL 8.4! Share Join Code " + GameSession.join_code + " or click START MATCH."
		if multiplayer.is_server():
			NetworkManager.rpc("sync_lobby_players", NetworkManager.players, GameSession.join_code)
