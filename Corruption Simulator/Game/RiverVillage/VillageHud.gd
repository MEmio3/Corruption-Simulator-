extends CanvasLayer

# Playful, clean gameplay HUD for River Village.
# Displays: current neighborhood, secret dealt role + wallet/team-vault/heat card (live from MySQL 8.4),
# toast notices, [E]/[F] interaction prompts, Judgment Day overlay with 6-round progression,
# and [Tab] Live MySQL 8.4 Audit & SQL Ledger overlay for CSC 370 live demonstrations.

var district_label: Label
var status_label: Label
var heat_bar: ProgressBar
var toast_panel: PanelContainer
var toast_label: Label
var toast_timer: float = 0.0
var prompt_panel: PanelContainer
var prompt_label: Label
var help_panel: PanelContainer
var judgment_panel: PanelContainer
var judgment_text: Label
var next_round_btn: Button
var ledger_panel: PanelContainer
var ledger_text: Label

var player_ref: Node
var village_game: Node


func _ready() -> void:
	player_ref = get_parent().get_node_or_null("Player")
	village_game = get_parent().get_node_or_null("VillageGame")
	build_hud()

	if village_game != null:
		village_game.state_updated.connect(_on_state_updated)
		village_game.notice_received.connect(_on_notice_received)
		village_game.judgment_received.connect(_on_judgment_received)
		village_game.db_report_received.connect(_on_db_report_received)


func build_hud() -> void:
	# Top-left neighborhood & live MySQL role/wallet/round card
	var left_panel := make_pill_panel(Color(0.11, 0.16, 0.22, 0.88), Color(0.95, 0.80, 0.42, 0.92))
	left_panel.position = Vector2(20, 18)
	left_panel.custom_minimum_size = Vector2(450, 0)
	add_child(left_panel)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 6)
	left_panel.add_child(vbox)

	district_label = Label.new()
	district_label.text = "River Village"
	district_label.add_theme_font_size_override("font_size", 17)
	district_label.add_theme_color_override("font_color", Color(1.0, 0.94, 0.78))
	vbox.add_child(district_label)

	status_label = Label.new()
	status_label.text = "Offline Explore Mode (Sign in via Start.tscn for MySQL 8.4 match)"
	status_label.add_theme_font_size_override("font_size", 14)
	status_label.add_theme_color_override("font_color", Color(0.86, 0.93, 0.92))
	vbox.add_child(status_label)

	heat_bar = ProgressBar.new()
	heat_bar.min_value = 0
	heat_bar.max_value = 100
	heat_bar.value = 0
	heat_bar.custom_minimum_size = Vector2(410, 18)
	heat_bar.show_percentage = false
	vbox.add_child(heat_bar)

	# Top-right compact controls pill
	help_panel = make_pill_panel(Color(0.11, 0.17, 0.22, 0.78), Color(0.65, 0.78, 0.80, 0.65))
	help_panel.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	help_panel.offset_left = -580
	help_panel.offset_top = 18
	help_panel.offset_right = -20
	help_panel.offset_bottom = 64
	add_child(help_panel)

	var help_label := Label.new()
	help_label.text = "WASD Move · E Animate · F Action · Tab SQL Ledger · T Tide · V View · 1-5 Jump · H Help"
	help_label.add_theme_font_size_override("font_size", 13)
	help_label.add_theme_color_override("font_color", Color(0.90, 0.94, 0.94))
	help_panel.add_child(help_label)

	# Toast notification banner (top-center)
	toast_panel = make_pill_panel(Color(0.18, 0.28, 0.20, 0.92), Color(0.98, 0.82, 0.32, 1.0))
	toast_panel.set_anchors_preset(Control.PRESET_CENTER_TOP)
	toast_panel.offset_left = -330
	toast_panel.offset_top = 82
	toast_panel.offset_right = 330
	toast_panel.offset_bottom = 132
	toast_panel.visible = false
	add_child(toast_panel)

	toast_label = Label.new()
	toast_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	toast_label.add_theme_font_size_override("font_size", 15)
	toast_label.add_theme_color_override("font_color", Color(1.0, 0.97, 0.86))
	toast_panel.add_child(toast_label)

	# Center reticle dot
	var dot := ColorRect.new()
	dot.color = Color(1.0, 0.96, 0.85, 0.78)
	dot.size = Vector2(6, 6)
	dot.set_anchors_preset(Control.PRESET_CENTER)
	dot.offset_left = -3
	dot.offset_top = -3
	dot.offset_right = 3
	dot.offset_bottom = 3
	dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(dot)

	# Bottom-center interaction prompt pill
	prompt_panel = make_pill_panel(Color(0.14, 0.24, 0.22, 0.92), Color(0.96, 0.76, 0.28, 1.0))
	prompt_panel.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	prompt_panel.offset_left = -330
	prompt_panel.offset_top = -108
	prompt_panel.offset_right = 330
	prompt_panel.offset_bottom = -28
	prompt_panel.visible = false
	add_child(prompt_panel)

	prompt_label = Label.new()
	prompt_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	prompt_label.add_theme_font_size_override("font_size", 16)
	prompt_label.add_theme_color_override("font_color", Color(1.0, 0.96, 0.84))
	prompt_panel.add_child(prompt_label)

	# Judgment Day Verdict overlay
	judgment_panel = make_pill_panel(Color(0.10, 0.13, 0.20, 0.96), Color(1.0, 0.75, 0.22, 1.0))
	judgment_panel.set_anchors_preset(Control.PRESET_CENTER)
	judgment_panel.offset_left = -360
	judgment_panel.offset_top = -220
	judgment_panel.offset_right = 360
	judgment_panel.offset_bottom = 220
	judgment_panel.visible = false
	judgment_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(judgment_panel)

	var jbox := VBoxContainer.new()
	jbox.add_theme_constant_override("separation", 12)
	judgment_panel.add_child(jbox)

	var jtitle := Label.new()
	jtitle.text = "JUDGMENT DAY — RIVER VILLAGE VERDICT"
	jtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	jtitle.add_theme_font_size_override("font_size", 22)
	jtitle.add_theme_color_override("font_color", Color(1.0, 0.84, 0.34))
	jbox.add_child(jtitle)

	judgment_text = Label.new()
	judgment_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	judgment_text.add_theme_font_size_override("font_size", 15)
	judgment_text.add_theme_color_override("font_color", Color(0.95, 0.96, 0.95))
	jbox.add_child(judgment_text)

	var btn_row := HBoxContainer.new()
	btn_row.alignment = BoxContainer.ALIGNMENT_CENTER
	btn_row.add_theme_constant_override("separation", 14)
	jbox.add_child(btn_row)

	next_round_btn = Button.new()
	next_round_btn.text = "Next Round (Reshuffle Roles)"
	next_round_btn.pressed.connect(_on_next_round_pressed)
	btn_row.add_child(next_round_btn)

	var sql_btn := Button.new()
	sql_btn.text = "View Live MySQL Ledger"
	sql_btn.pressed.connect(_on_open_ledger_pressed)
	btn_row.add_child(sql_btn)

	var new_btn := Button.new()
	new_btn.text = "New Match"
	new_btn.pressed.connect(_on_new_match_pressed)
	btn_row.add_child(new_btn)

	var close_btn := Button.new()
	close_btn.text = "Keep Exploring"
	close_btn.pressed.connect(_on_close_judgment_pressed)
	btn_row.add_child(close_btn)

	# [Tab] Live MySQL 8.4 Audit & Ledger Panel (CSC 370 live SQL query demonstration!)
	ledger_panel = make_pill_panel(Color(0.08, 0.12, 0.18, 0.96), Color(0.35, 0.86, 0.80, 1.0))
	ledger_panel.set_anchors_preset(Control.PRESET_CENTER)
	ledger_panel.offset_left = -420
	ledger_panel.offset_top = -260
	ledger_panel.offset_right = 420
	ledger_panel.offset_bottom = 260
	ledger_panel.visible = false
	ledger_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(ledger_panel)

	var lbox := VBoxContainer.new()
	lbox.add_theme_constant_override("separation", 10)
	ledger_panel.add_child(lbox)

	var ltitle := Label.new()
	ltitle.text = "LIVE MYSQL 8.4 AUDIT LEDGER  (CSC 370 · 13-TABLE 3NF DATABASE)"
	ltitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ltitle.add_theme_font_size_override("font_size", 20)
	ltitle.add_theme_color_override("font_color", Color(0.56, 0.96, 0.90))
	lbox.add_child(ltitle)

	ledger_text = Label.new()
	ledger_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	ledger_text.add_theme_font_size_override("font_size", 14)
	ledger_text.add_theme_color_override("font_color", Color(0.92, 0.96, 0.96))
	lbox.add_child(ledger_text)

	var close_lbtn := Button.new()
	close_lbtn.text = "Close Ledger [Tab]"
	close_lbtn.pressed.connect(_on_close_ledger_pressed)
	lbox.add_child(close_lbtn)


func make_pill_panel(bg_col: Color, border_col: Color) -> PanelContainer:
	var panel := PanelContainer.new()
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var style := StyleBoxFlat.new()
	style.bg_color = bg_col
	style.border_color = border_col
	style.set_border_width_all(2)
	style.set_corner_radius_all(14)
	style.content_margin_left = 16
	style.content_margin_right = 16
	style.content_margin_top = 10
	style.content_margin_bottom = 10
	panel.add_theme_stylebox_override("panel", style)
	return panel


func _on_state_updated(state: Dictionary) -> void:
	var m: Dictionary = state.get("match", {})
	var p = state.get("player", null)
	if p == null:
		return
	var stage_name := "Foundation"
	var sections: Array = state.get("sections", [])
	if sections.size() > 0:
		stage_name = str(sections[0].get("build_stage", "Foundation"))

	var susp: int = int(p.get("suspicion", 0))
	heat_bar.value = susp

	var vault_line := "Hidden Vault: Tk %d" % int(p.get("hidden_cash", 0))
	if str(p.get("team_name", "")) != "":
		vault_line = "%s Vault: Tk %d" % [str(p.get("team_name", "")), int(p.get("team_vault_cash", 0))]

	status_label.text = (
		"Match %s (%s)  |  Round %d/6: %s\n" % [str(m.get("join_code", "")), str(m.get("game_mode", "Solo")), int(m.get("round_no", 1)), str(m.get("map_name", "River Village"))]
		+ "Secret Role: %s (%s)\n" % [str(p.get("role_name", "")), str(p.get("special_power", ""))]
		+ "Pocket: Tk %d   |   %s   |   Photos: %d\n" % [int(p.get("pocket_cash", 0)), vault_line, int(p.get("photos_left", 0))]
		+ "Bridge: %s (%d%% Steel)   |   Heat: %d / 100" % [stage_name, int(state.get("bridge_integrity", 100)), susp]
	)


func _on_notice_received(text: String) -> void:
	toast_label.text = text
	toast_panel.visible = true
	toast_timer = 4.5


func _on_judgment_received(judgment: Dictionary) -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	var rno: int = int(judgment.get("round_no", 1))
	next_round_btn.visible = bool(judgment.get("can_next_round", false))
	next_round_btn.text = "Advance to Round %d / 6 (Reshuffle Roles)" % (rno + 1)

	var lines := [
		"Round %d Outcome: %s" % [rno, str(judgment.get("outcome", ""))],
		str(judgment.get("verdict", "")),
		"",
	]

	var teams: Array = judgment.get("teams", [])
	if teams.size() > 0:
		lines.append("Team Vault Standings (MySQL team.vault_cash):")
		for t in teams:
			lines.append("  • %s (Team %d): Tk %d" % [str(t.get("team_name", "")), int(t.get("team_no", 0)), int(t.get("vault_cash", 0))])
		lines.append("")

	lines.append("Player Standings (Saved in MySQL membership.final_score):")
	for row in judgment.get("scoreboard", []):
		lines.append(
			"  • %s (%s): Final Tk %d  [Vault Tk %d, Pocket Tk %d, Heat %d]" % [
				str(row.get("display_name", "")),
				str(row.get("role_name", "")),
				int(row.get("final_score", 0)),
				int(row.get("hidden_cash", 0)),
				int(row.get("pocket_cash", 0)),
				int(row.get("suspicion", 0)),
			]
		)
	judgment_text.text = "\n".join(lines)
	judgment_panel.visible = true


func _on_db_report_received(report: Dictionary) -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	var lines := []

	var tc: Dictionary = report.get("table_counts", {})
	lines.append("1. Live 3NF Table Row Counts (MySQL 8.4):")
	lines.append(
		"   account=%d  admin=%d  player=%d  game_match=%d  team=%d  membership=%d  game_round=%d" % [
			int(tc.get("account", 0)), int(tc.get("admin", 0)), int(tc.get("player", 0)), int(tc.get("game_match", 0)),
			int(tc.get("team", 0)), int(tc.get("membership", 0)), int(tc.get("game_round", 0)),
		]
	)
	lines.append(
		"   game_map=%d  game_role=%d  participation=%d  bid=%d  project_section=%d  game_action=%d" % [
			int(tc.get("game_map", 0)), int(tc.get("game_role", 0)), int(tc.get("participation", 0)),
			int(tc.get("bid", 0)), int(tc.get("project_section", 0)), int(tc.get("game_action", 0)),
		]
	)
	lines.append("")

	lines.append("2. Match Rounds (game_round JOIN game_map):")
	for r in report.get("rounds", []):
		lines.append("   • Round %d — %s | Phase: %s | Budget: Tk %d | Outcome: %s" % [
			int(r.get("round_no", 1)), str(r.get("map_name", "")), str(r.get("phase", "")),
			int(r.get("budget", 0)), str(r.get("outcome", "")),
		])
	lines.append("")

	var teams: Array = report.get("teams", [])
	if teams.size() > 0:
		lines.append("3. Team Vaults (team.vault_cash):")
		for t in teams:
			lines.append("   • %s: Tk %d" % [str(t.get("team_name", "")), int(t.get("vault_cash", 0))])
		lines.append("")

	lines.append("4. Action Totals (SELECT action_type, COUNT(*), SUM(amount) FROM game_action GROUP BY action_type):")
	var acts: Array = report.get("action_summary", [])
	if acts.is_empty():
		lines.append("   (No station actions logged yet — press [F] at Tea Stall, Depot, Bamboo Grove, or Vault!)")
	else:
		for a in acts:
			lines.append("   • %s: %dx  |  Total Tk %d  |  Net Heat %+d" % [
				str(a.get("action_type", "")), int(a.get("count", 0)),
				int(a.get("total_taka", 0)), int(a.get("total_heat", 0)),
			])
	lines.append("")

	lines.append("5. Public Tender Board (bid JOIN player — private envelope hidden as thick_card):")
	var bids: Array = report.get("bids", [])
	if bids.is_empty():
		lines.append("   (No bids submitted yet — press [F] at Tea Stall)")
	else:
		for b in bids:
			var env_str := "THICK ENVELOPE" if bool(b.get("thick_card", false)) else "Clean card"
			lines.append("   • R%d %s — Tk %d (%s) [%s]" % [
				int(b.get("round_no", 1)), str(b.get("bidder", "")),
				int(b.get("price", 0)), str(b.get("quality", "")), env_str,
			])

	ledger_text.text = "\n".join(lines)
	ledger_panel.visible = true


func _on_next_round_pressed() -> void:
	judgment_panel.visible = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	if village_game != null and village_game.has_method("advance_next_round"):
		village_game.advance_next_round()


func _on_open_ledger_pressed() -> void:
	judgment_panel.visible = false
	if village_game != null and village_game.has_method("fetch_db_report"):
		village_game.fetch_db_report()


func _on_close_ledger_pressed() -> void:
	ledger_panel.visible = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _on_new_match_pressed() -> void:
	judgment_panel.visible = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	if village_game != null and village_game.has_method("start_new_match"):
		village_game.start_new_match()


func _on_close_judgment_pressed() -> void:
	judgment_panel.visible = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_H:
			help_panel.visible = not help_panel.visible
		elif event.keycode == KEY_TAB:
			if ledger_panel.visible:
				_on_close_ledger_pressed()
			elif village_game != null and village_game.has_method("fetch_db_report"):
				village_game.fetch_db_report()


func _process(delta: float) -> void:
	if toast_timer > 0.0:
		toast_timer -= delta
		if toast_timer <= 0.0:
			toast_panel.visible = false

	if player_ref == null:
		return
	if player_ref.has_method("get_current_district"):
		district_label.text = player_ref.get_current_district()
	if player_ref.has_method("get_interaction_prompt"):
		var text: String = player_ref.get_interaction_prompt()
		prompt_panel.visible = text != ""
		prompt_label.text = text
