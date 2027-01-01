# File: godot_client/scripts/main_menu_controller.gd
# Purpose: Dedicated standalone Start & Room Lobby page (MainMenu.tscn) designed like Among Us:
#          - Clean retail-build UI (ZERO server URL boxes, ZERO IP boxes, ZERO emojis, ZERO DB text!)
#          - Crisp custom-drawn vector game icons on every glossy cartoon button
#          - All 5 roles are ALWAYS secretly & randomly assigned by the server at match start!
#          - Smooth scene transition into the uncluttered 3D Village_Map_corruption.tscn scene.
class_name MainMenuController
extends Control

const COLOR_GOLD : Color = Color("#ff9e0c")
const COLOR_PINK : Color = Color("#ff2474")
const COLOR_CYAN : Color = Color("#00b7d5")
const COLOR_VIOLET : Color = Color("#6644c6")
const COLOR_GREEN : Color = Color("#22a853")

const SEAT_AVATAR_COLORS : Array[Color] = [
	Color("#ff9e0c"),
	Color("#00b7d5"),
	Color("#ff2474"),
	Color("#22a853"),
	Color("#915eff"),
]

const ROLE_BRIEFING_DECK : Array = [
	{
		"title": "POLITICIAN (CHAIRMAN)",
		"faction": "Corruption Syndicate",
		"accent": Color("#ffae33"),
		"summary": "Splits the random Ministry Grant in 20s, prints fake relief vouchers, and collects Bazaar tax."
	},
	{
		"title": "CONSTRUCTION WORKER",
		"faction": "Corruption Syndicate",
		"accent": Color("#ff7b29"),
		"summary": "Builds Bridge B05 piece by piece—skims steel for bamboo via middleman and hides corrupt carts!"
	},
	{
		"title": "HAAT WHOLESALER",
		"faction": "Corruption Syndicate",
		"accent": Color("#4ee37b"),
		"summary": "Rigs market scales with a hidden magnet, buys out Haat stalls, and can leak Police bribes!"
	},
	{
		"title": "POLICE OFFICER (OC)",
		"faction": "Village Authorities",
		"accent": Color("#49d4ff"),
		"summary": "Hunts 40s Snitch Warrants with a Taser to Thana Jail, collects Chanda, or takes Gush bribes!"
	},
	{
		"title": "NEWS REPORTER",
		"faction": "Village Authorities",
		"accent": Color("#ff4f93"),
		"summary": "Crosses the river by paid ferry, snaps red-outlined proof photos, and tips off the Police!"
	},
]

var display_font : Font = null
var cast_backdrop : MenuCastBackdrop = null
var page_layer : Control = null

var status_message_label : Label = null
var player_name_input : LineEdit = null
var room_code_input : LineEdit = null
var roster_slots_container : VBoxContainer = null
var seat_counter_label : Label = null
var copy_code_button : Button = null
var privacy_toggle_button : Button = null
var ai_fill_toggle_button : Button = null
var role_intel_title_label : Label = null
var role_intel_faction_label : Label = null
var role_intel_body_label : Label = null
var role_intel_page_label : Label = null

var saved_player_name : String = "Maruf"
var current_page_name : String = "HOME"
var is_ai_fill_enabled : bool = true
var is_room_private_flag : bool = true
var is_local_player_ready : bool = true
var active_intel_index : int = 0
var _roster_poll_timer : float = 0.0
var _is_busy_request : bool = false


func _session() -> Node:
	return get_node_or_null("/root/GameSession")


func _ready():
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	display_font = load("res://ui/fonts/LilitaOne.ttf") as Font

	# Full-bleed illustrated river village hero + animated cast & banknotes
	cast_backdrop = MenuCastBackdrop.new()
	cast_backdrop.name = "MenuCastBackdrop"
	add_child(cast_backdrop)

	page_layer = Control.new()
	page_layer.name = "MenuPageLayer"
	page_layer.z_index = 10
	page_layer.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(page_layer)

	var gs : Node = _session()
	if gs != null and gs.api_client != null:
		if gs.api_client.current_display_name != "":
			saved_player_name = gs.api_client.current_display_name

	show_home_page()


func _clear_and_transition_page(next_page_name : String):
	current_page_name = next_page_name
	_is_busy_request = false
	for child_node in page_layer.get_children():
		page_layer.remove_child(child_node)
		child_node.queue_free()

	# Gently slide ONLY the 3 foreground characters right on the wider 2-column Room Lobby (river stays full-bleed!)
	if cast_backdrop != null:
		var target_cast_x : float = 0.0
		if next_page_name == "ROOM_LOBBY":
			target_cast_x = 185.0
		var shift_tween : Tween = cast_backdrop.create_tween()
		shift_tween.tween_property(cast_backdrop, "cast_horizontal_shift", target_cast_x, 0.34).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)

	page_layer.position.y = 24.0
	page_layer.modulate.a = 0.0
	var intro_tween : Tween = page_layer.create_tween()
	intro_tween.set_parallel(true)
	intro_tween.tween_property(page_layer, "position:y", 0.0, 0.28).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	intro_tween.tween_property(page_layer, "modulate:a", 1.0, 0.16)

	# Quiet bottom feedback line (only shown when connecting or if an error occurs)
	status_message_label = _add_cartoon_label("", 88.0, 958.0, 940.0, 22, Color("#fff2b2"))


func _add_cartoon_label(caption_text : String, pos_x : float, pos_y : float, box_width : float, points : int, text_color : Color = Color.WHITE) -> Label:
	var label_node : Label = Label.new()
	label_node.text = caption_text
	label_node.position = Vector2(pos_x, pos_y)
	label_node.size.x = box_width
	label_node.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label_node.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	if display_font != null:
		label_node.add_theme_font_override("font", display_font)
	label_node.add_theme_font_size_override("font_size", points)
	label_node.add_theme_color_override("font_color", text_color)
	label_node.add_theme_constant_override("outline_size", 7)
	label_node.add_theme_color_override("font_outline_color", Color("#28163c"))
	label_node.add_theme_color_override("font_shadow_color", Color("#241536b9"))
	label_node.add_theme_constant_override("shadow_offset_y", 4)
	label_node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	page_layer.add_child(label_node)
	return label_node


func _add_styled_input(
	placeholder_text : String,
	initial_text : String,
	pos_x : float,
	pos_y : float,
	box_width : float,
	box_height : float = 62.0,
	with_user_icon : bool = false
) -> LineEdit:
	var input_field : LineEdit = LineEdit.new()
	input_field.placeholder_text = placeholder_text
	input_field.text = initial_text
	input_field.position = Vector2(pos_x, pos_y)
	input_field.size = Vector2(box_width, box_height)
	input_field.alignment = HORIZONTAL_ALIGNMENT_CENTER
	input_field.max_length = 28
	if display_font != null:
		input_field.add_theme_font_override("font", display_font)
	input_field.add_theme_font_size_override("font_size", 26)
	input_field.add_theme_color_override("font_color", Color.WHITE)
	input_field.add_theme_color_override("font_placeholder_color", Color(0.84, 0.78, 0.92, 0.68))

	var input_style : StyleBoxFlat = StyleBoxFlat.new()
	input_style.bg_color = Color("#211638eb")
	input_style.border_color = Color("#ffd56b")
	input_style.set_border_width_all(3)
	input_style.set_corner_radius_all(20)
	input_style.shadow_color = Color(0.08, 0.04, 0.16, 0.45)
	input_style.shadow_size = 7
	input_field.add_theme_stylebox_override("normal", input_style)

	var focus_style : StyleBoxFlat = input_style.duplicate() as StyleBoxFlat
	focus_style.border_color = Color.WHITE
	input_field.add_theme_stylebox_override("focus", focus_style)
	page_layer.add_child(input_field)

	if with_user_icon and ResourceLoader.exists("res://ui/icons/user.svg"):
		var user_tex : Texture2D = load("res://ui/icons/user.svg") as Texture2D
		if user_tex != null:
			var user_icon : TextureRect = TextureRect.new()
			user_icon.texture = user_tex
			user_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			user_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			user_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
			user_icon.position = Vector2(pos_x + 22.0, pos_y + (box_height - 30.0) * 0.5)
			user_icon.size = Vector2(30.0, 30.0)
			user_icon.modulate = Color("#ffd56b")
			page_layer.add_child(user_icon)

	return input_field


func _add_pop_button(
	caption_text : String,
	pos_x : float,
	pos_y : float,
	box_width : float,
	box_height : float,
	fill_color : Color,
	callback : Callable,
	points : int = 30,
	icon_type : String = "",
	hero_pulse : bool = false
) -> MenuPopButton:
	var pop_btn : MenuPopButton = MenuPopButton.new()
	page_layer.add_child(pop_btn)
	pop_btn.position = Vector2(pos_x, pos_y)
	pop_btn.size = Vector2(box_width, box_height)
	pop_btn.setup_pop_button(caption_text, fill_color, display_font, points, icon_type, hero_pulse)
	pop_btn.pressed.connect(callback)
	return pop_btn


# ==============================================================================
# PAGE 1: CLEAN RETAIL HOME SCREEN (Among-Us Style — ZERO URLs, ZERO Emojis!)
# ==============================================================================
func show_home_page():
	_clear_and_transition_page("HOME")

	# Clean Player Name pill sitting naturally beneath the CORRUPTION SIMULATOR logo
	player_name_input = _add_styled_input("YOUR NAME", saved_player_name, 122.0, 444.0, 540.0, 62.0, true)

	# 1. Hero Primary Action: PLAY (joins public match or opens quick village room automatically!)
	_add_pop_button("PLAY", 122.0, 532.0, 540.0, 86.0, COLOR_GOLD, _on_play_pressed, 38, "play", true)

	# 2. Clean 2-Column Multiplayer Pair: HOST ROOM | JOIN ROOM
	_add_pop_button("HOST", 122.0, 644.0, 258.0, 74.0, COLOR_PINK, _on_host_private_pressed, 30, "host", false)
	_add_pop_button("JOIN", 404.0, 644.0, 258.0, 74.0, COLOR_CYAN, show_join_room_page, 30, "join", false)

	# 3. Clean Secondary Action: EXPLORE VILLAGE (free roam without starting a match)
	_add_pop_button("EXPLORE VILLAGE", 122.0, 744.0, 540.0, 66.0, COLOR_VIOLET, _on_free_explore_pressed, 26, "explore", false)


# ==============================================================================
# PAGE 2: JOIN PRIVATE ROOM BY 6-LETTER CODE (ZERO Raw IP Boxes!)
# ==============================================================================
func show_join_room_page():
	_save_typed_name()
	_clear_and_transition_page("JOIN_ROOM")

	_add_cartoon_label("ENTER ROOM CODE", 122.0, 452.0, 540.0, 34, Color("#ffe37d"))
	room_code_input = _add_styled_input("A B C 1 2 3", "", 122.0, 514.0, 540.0, 74.0, false)
	room_code_input.add_theme_font_size_override("font_size", 34)
	room_code_input.max_length = 8

	_add_pop_button("JOIN ROOM", 122.0, 616.0, 540.0, 80.0, COLOR_CYAN, _on_join_by_code_pressed, 33, "join", true)
	_add_pop_button("BACK",      242.0, 724.0, 300.0, 62.0, COLOR_VIOLET, show_home_page, 26, "back", false)


# Helper: Create a sleek small interactive pill button with a Solar Bold Duotone SVG icon
func _make_mini_pill_button(
	caption_text : String,
	icon_key : String,
	bg_color : Color,
	border_color : Color,
	pos_x : float,
	pos_y : float,
	box_width : float,
	box_height : float,
	callback : Callable
) -> Button:
	var pill_btn : Button = Button.new()
	pill_btn.position = Vector2(pos_x, pos_y)
	pill_btn.size = Vector2(box_width, box_height)
	pill_btn.text = ""
	pill_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND

	var normal_style : StyleBoxFlat = StyleBoxFlat.new()
	normal_style.bg_color = bg_color
	normal_style.border_color = border_color
	normal_style.set_border_width_all(2)
	normal_style.set_corner_radius_all(14)
	var hover_style : StyleBoxFlat = normal_style.duplicate() as StyleBoxFlat
	hover_style.bg_color = bg_color.lightened(0.14)
	hover_style.border_color = Color.WHITE
	pill_btn.add_theme_stylebox_override("normal", normal_style)
	pill_btn.add_theme_stylebox_override("hover", hover_style)
	pill_btn.add_theme_stylebox_override("pressed", normal_style)

	var inner_row : HBoxContainer = HBoxContainer.new()
	inner_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	inner_row.alignment = BoxContainer.ALIGNMENT_CENTER
	inner_row.size = Vector2(box_width, box_height)
	inner_row.add_theme_constant_override("separation", 8)
	pill_btn.add_child(inner_row)

	var icon_path : String = str(MenuPopButton.ICON_SVG_PATHS.get(icon_key, ""))
	if icon_path != "" and ResourceLoader.exists(icon_path):
		var icon_tex : Texture2D = load(icon_path) as Texture2D
		if icon_tex != null:
			var icon_rect : TextureRect = TextureRect.new()
			icon_rect.name = "PillIcon"
			icon_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
			icon_rect.texture = icon_tex
			icon_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			icon_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			icon_rect.custom_minimum_size = Vector2(22.0, 22.0)
			icon_rect.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			inner_row.add_child(icon_rect)

	var text_lbl : Label = Label.new()
	text_lbl.name = "PillText"
	text_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	text_lbl.text = caption_text
	text_lbl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	if display_font != null:
		text_lbl.add_theme_font_override("font", display_font)
	text_lbl.add_theme_font_size_override("font_size", 18)
	text_lbl.add_theme_color_override("font_color", Color.WHITE)
	text_lbl.add_theme_constant_override("outline_size", 4)
	text_lbl.add_theme_color_override("font_outline_color", Color("#251638"))
	inner_row.add_child(text_lbl)

	pill_btn.pressed.connect(callback)
	page_layer.add_child(pill_btn)
	return pill_btn


# Helper: Add a crisp info row with a Solar icon inside the Match Briefing panel
func _add_briefing_metric_row(parent_box : VBoxContainer, icon_key : String, heading_text : String, detail_text : String, accent_col : Color):
	var row_panel : PanelContainer = PanelContainer.new()
	var row_style : StyleBoxFlat = StyleBoxFlat.new()
	row_style.bg_color = Color("#2a1d48cc")
	row_style.border_color = Color(1.0, 1.0, 1.0, 0.16)
	row_style.set_border_width_all(2)
	row_style.set_corner_radius_all(14)
	row_style.content_margin_left = 14
	row_style.content_margin_right = 14
	row_style.content_margin_top = 10
	row_style.content_margin_bottom = 10
	row_panel.add_theme_stylebox_override("panel", row_style)
	parent_box.add_child(row_panel)

	var hbox : HBoxContainer = HBoxContainer.new()
	hbox.add_theme_constant_override("separation", 12)
	row_panel.add_child(hbox)

	var icon_path : String = str(MenuPopButton.ICON_SVG_PATHS.get(icon_key, ""))
	if icon_path != "" and ResourceLoader.exists(icon_path):
		var tex : Texture2D = load(icon_path) as Texture2D
		if tex != null:
			var tr : TextureRect = TextureRect.new()
			tr.texture = tex
			tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			tr.custom_minimum_size = Vector2(30.0, 30.0)
			tr.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			tr.modulate = accent_col
			hbox.add_child(tr)

	var text_col : VBoxContainer = VBoxContainer.new()
	text_col.add_theme_constant_override("separation", 2)
	text_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hbox.add_child(text_col)

	var head_lbl : Label = Label.new()
	head_lbl.text = heading_text
	if display_font != null:
		head_lbl.add_theme_font_override("font", display_font)
	head_lbl.add_theme_font_size_override("font_size", 19)
	head_lbl.add_theme_color_override("font_color", accent_col)
	text_col.add_child(head_lbl)

	var sub_lbl : Label = Label.new()
	sub_lbl.text = detail_text
	sub_lbl.add_theme_font_size_override("font_size", 14)
	sub_lbl.add_theme_color_override("font_color", Color(0.92, 0.90, 0.98, 0.88))
	text_col.add_child(sub_lbl)


# ==============================================================================
# PAGE 3: INTERACTIVE 2-COLUMN VILLAGE STAGING LOBBY (Copy Code, Seat Cards,
#         Privacy/AI Controls, Interactive 5-Role Briefing Deck & Start!)
# ==============================================================================
func show_active_room_lobby_page():
	_clear_and_transition_page("ROOM_LOBBY")
	var gs : Node = _session()
	var join_code_text : String = gs.api_client.current_join_code
	is_room_private_flag = (gs.api_client.current_room_mode == "PRIVATE_ROOM")

	# 1. Top Interactive Room Ticket Header (Room Code + Copy Button + Privacy Toggle + Seat Counter)
	var header_bar : Panel = Panel.new()
	header_bar.position = Vector2(88.0, 404.0)
	header_bar.size = Vector2(960.0, 76.0)
	var header_style : StyleBoxFlat = StyleBoxFlat.new()
	header_style.bg_color = Color("#1d1334ee")
	header_style.border_color = Color("#ffd56b")
	header_style.set_border_width_all(3)
	header_style.set_corner_radius_all(20)
	header_style.shadow_color = Color(0.04, 0.02, 0.10, 0.50)
	header_style.shadow_size = 12
	header_bar.add_theme_stylebox_override("panel", header_style)
	page_layer.add_child(header_bar)

	var code_lbl : Label = _add_cartoon_label("ROOM  " + join_code_text, 110.0, 421.0, 310.0, 34, Color("#ffe37d"))
	code_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT

	copy_code_button = _make_mini_pill_button(
		"COPY CODE", "copy", Color("#3a2766"), Color("#ffd56b"),
		416.0, 419.0, 162.0, 46.0, _on_copy_room_code_pressed
	)

	var privacy_caption : String = "PRIVATE"
	var privacy_icon : String = "lock"
	if not is_room_private_flag:
		privacy_caption = "PUBLIC"
		privacy_icon = "globe"
	privacy_toggle_button = _make_mini_pill_button(
		privacy_caption, privacy_icon, Color("#2f2354"), Color("#68d6ff"),
		592.0, 419.0, 148.0, 46.0, _on_toggle_room_privacy_pressed
	)

	# Seat count badge right side of header
	var count_bg : Panel = Panel.new()
	count_bg.position = Vector2(756.0, 419.0)
	count_bg.size = Vector2(272.0, 46.0)
	var count_style : StyleBoxFlat = StyleBoxFlat.new()
	count_style.bg_color = Color("#291c47")
	count_style.border_color = Color("#58f08a")
	count_style.set_border_width_all(2)
	count_style.set_corner_radius_all(14)
	count_bg.add_theme_stylebox_override("panel", count_style)
	page_layer.add_child(count_bg)

	seat_counter_label = _add_cartoon_label("1 / 5 VILLAGERS", 764.0, 428.0, 256.0, 21, Color("#74ff92"))

	# 2. LEFT COLUMN: 5 Tactile Individual Player Seat Cards!
	roster_slots_container = VBoxContainer.new()
	roster_slots_container.position = Vector2(88.0, 498.0)
	roster_slots_container.size = Vector2(532.0, 342.0)
	roster_slots_container.add_theme_constant_override("separation", 10)
	page_layer.add_child(roster_slots_container)
	_render_five_seat_roster(gs.api_client.latest_roster_list)

	# 3. RIGHT COLUMN: Interactive Village Match Settings & Role Intel Deck!
	var briefing_panel : Panel = Panel.new()
	briefing_panel.position = Vector2(640.0, 498.0)
	briefing_panel.size = Vector2(408.0, 342.0)
	var brief_style : StyleBoxFlat = StyleBoxFlat.new()
	brief_style.bg_color = Color("#1d1334ea")
	brief_style.border_color = Color(1.0, 1.0, 1.0, 0.45)
	brief_style.set_border_width_all(3)
	brief_style.set_corner_radius_all(22)
	brief_style.shadow_color = Color(0.04, 0.02, 0.10, 0.45)
	brief_style.shadow_size = 10
	briefing_panel.add_theme_stylebox_override("panel", brief_style)
	page_layer.add_child(briefing_panel)

	var brief_vbox : VBoxContainer = VBoxContainer.new()
	brief_vbox.position = Vector2(656.0, 514.0)
	brief_vbox.size = Vector2(376.0, 312.0)
	brief_vbox.add_theme_constant_override("separation", 10)
	page_layer.add_child(brief_vbox)

	_add_briefing_metric_row(
		brief_vbox, "clock",
		"15:00  •  3 QUOTA CYCLES",
		"Village Bridge  •  Main Road  •  Health Clinic",
		Color("#ffe37d")
	)
	_add_briefing_metric_row(
		brief_vbox, "shield",
		"5 HIDDEN VILLAGE ROLES",
		"3 Syndicate vs 2 Authorities (Shuffled at Start)",
		Color("#58dcff")
	)

	# Interactive AI Rival Fill Toggle inside the right panel
	var ai_caption : String = "AI RIVAL FILL: ON"
	var ai_col : Color = Color("#1f6b43")
	if not is_ai_fill_enabled:
		ai_caption = "AI RIVAL FILL: OFF"
		ai_col = Color("#4a2d5e")
	ai_fill_toggle_button = _make_mini_pill_button(
		ai_caption, "bot", ai_col, Color("#74ff92"),
		656.0, 648.0, 376.0, 42.0, _on_toggle_ai_fill_pressed
	)

	# Interactive Secret Role Intel Preview Card (browse all 5 roles while waiting!)
	var intel_box : Panel = Panel.new()
	intel_box.position = Vector2(656.0, 700.0)
	intel_box.size = Vector2(376.0, 124.0)
	var intel_style : StyleBoxFlat = StyleBoxFlat.new()
	intel_style.bg_color = Color("#281a47e0")
	intel_style.border_color = Color("#ffd56b")
	intel_style.set_border_width_all(2)
	intel_style.set_corner_radius_all(14)
	intel_box.add_theme_stylebox_override("panel", intel_style)
	page_layer.add_child(intel_box)

	role_intel_title_label = _add_cartoon_label("", 668.0, 708.0, 260.0, 19, Color("#ffae33"))
	role_intel_title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT

	role_intel_page_label = _add_cartoon_label("1/5", 930.0, 708.0, 90.0, 16, Color(0.85, 0.82, 0.94, 0.85))
	role_intel_page_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT

	role_intel_faction_label = _add_cartoon_label("", 668.0, 732.0, 260.0, 13, Color(0.82, 0.92, 1.0, 0.92))
	role_intel_faction_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT

	role_intel_body_label = Label.new()
	role_intel_body_label.position = Vector2(668.0, 752.0)
	role_intel_body_label.size = Vector2(274.0, 66.0)
	role_intel_body_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	role_intel_body_label.add_theme_font_size_override("font_size", 13)
	role_intel_body_label.add_theme_color_override("font_color", Color(0.96, 0.94, 0.98, 0.95))
	page_layer.add_child(role_intel_body_label)

	_make_mini_pill_button("NEXT", "play", Color("#3c2868"), Color("#ffd56b"), 946.0, 756.0, 76.0, 44.0, _on_next_role_intel_pressed)
	_refresh_role_intel_card()

	# 4. Crisp Aligned Action Footer (START MATCH + LEAVE ROOM)
	if gs.api_client.is_match_host:
		_add_pop_button("START MATCH", 88.0, 860.0, 610.0, 78.0, COLOR_GREEN, _on_start_room_match_pressed, 33, "play", true)
	else:
		_add_pop_button("READY UP", 88.0, 860.0, 610.0, 78.0, COLOR_CYAN, _on_toggle_guest_ready_pressed, 32, "check", true)

	_add_pop_button("LEAVE ROOM", 720.0, 860.0, 328.0, 78.0, COLOR_PINK, _on_leave_room_pressed, 27, "leave", false)


func _on_copy_room_code_pressed():
	var gs : Node = _session()
	if gs == null or gs.api_client == null:
		return
	DisplayServer.clipboard_set(gs.api_client.current_join_code)
	if copy_code_button != null:
		var lbl : Label = copy_code_button.find_child("PillText", true, false) as Label
		if lbl != null:
			lbl.text = "COPIED!"
		await get_tree().create_timer(1.8).timeout
		if copy_code_button != null and is_instance_valid(copy_code_button):
			var lbl2 : Label = copy_code_button.find_child("PillText", true, false) as Label
			if lbl2 != null:
				lbl2.text = "COPY CODE"


func _on_toggle_room_privacy_pressed():
	is_room_private_flag = not is_room_private_flag
	if privacy_toggle_button != null:
		var lbl : Label = privacy_toggle_button.find_child("PillText", true, false) as Label
		var ic : TextureRect = privacy_toggle_button.find_child("PillIcon", true, false) as TextureRect
		if is_room_private_flag:
			if lbl != null:
				lbl.text = "PRIVATE"
			if ic != null:
				ic.texture = load("res://ui/icons/lock.svg") as Texture2D
		else:
			if lbl != null:
				lbl.text = "PUBLIC"
			if ic != null:
				ic.texture = load("res://ui/icons/globe.svg") as Texture2D


func _on_toggle_ai_fill_pressed():
	is_ai_fill_enabled = not is_ai_fill_enabled
	if ai_fill_toggle_button != null:
		var lbl : Label = ai_fill_toggle_button.find_child("PillText", true, false) as Label
		if lbl != null:
			if is_ai_fill_enabled:
				lbl.text = "AI RIVAL FILL: ON"
			else:
				lbl.text = "AI RIVAL FILL: OFF"
	var gs : Node = _session()
	if gs != null and gs.api_client != null:
		_render_five_seat_roster(gs.api_client.latest_roster_list)


func _on_toggle_guest_ready_pressed():
	is_local_player_ready = not is_local_player_ready
	if is_local_player_ready:
		status_message_label.text = "You are READY! Waiting for host to start."
	else:
		status_message_label.text = "Not ready — click READY UP when set."


func _on_next_role_intel_pressed():
	active_intel_index = (active_intel_index + 1) % ROLE_BRIEFING_DECK.size()
	_refresh_role_intel_card()


func _refresh_role_intel_card():
	if role_intel_title_label == null:
		return
	var entry : Dictionary = ROLE_BRIEFING_DECK[active_intel_index]
	role_intel_title_label.text = str(entry["title"])
	role_intel_title_label.add_theme_color_override("font_color", entry["accent"])
	role_intel_faction_label.text = str(entry["faction"])
	role_intel_body_label.text = str(entry["summary"])
	role_intel_page_label.text = str(active_intel_index + 1) + " / " + str(ROLE_BRIEFING_DECK.size())


func _render_five_seat_roster(roster_rows : Array):
	if roster_slots_container == null or not is_instance_valid(roster_slots_container):
		return
	for child_node in roster_slots_container.get_children():
		child_node.queue_free()

	if seat_counter_label != null and is_instance_valid(seat_counter_label):
		seat_counter_label.text = "%d / 5 VILLAGERS" % [roster_rows.size()]

	for slot_index in range(5):
		var is_filled : bool = slot_index < roster_rows.size()
		var seat_card : PanelContainer = PanelContainer.new()
		seat_card.custom_minimum_size = Vector2(532.0, 60.0)

		var card_style : StyleBoxFlat = StyleBoxFlat.new()
		if is_filled:
			card_style.bg_color = Color("#271947f0")
			card_style.border_color = SEAT_AVATAR_COLORS[slot_index]
			card_style.set_border_width_all(3)
		else:
			card_style.bg_color = Color("#18102bc8")
			card_style.border_color = Color(0.75, 0.70, 0.90, 0.30)
			card_style.set_border_width_all(2)
		card_style.set_corner_radius_all(16)
		card_style.content_margin_left = 14
		card_style.content_margin_right = 14
		card_style.content_margin_top = 8
		card_style.content_margin_bottom = 8
		seat_card.add_theme_stylebox_override("panel", card_style)
		roster_slots_container.add_child(seat_card)

		var row_hbox : HBoxContainer = HBoxContainer.new()
		row_hbox.add_theme_constant_override("separation", 14)
		seat_card.add_child(row_hbox)

		# Colored circular avatar emblem with Solar Bold Duotone icon
		var avatar_circle : PanelContainer = PanelContainer.new()
		avatar_circle.custom_minimum_size = Vector2(40.0, 40.0)
		avatar_circle.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		var circle_style : StyleBoxFlat = StyleBoxFlat.new()
		if is_filled:
			circle_style.bg_color = SEAT_AVATAR_COLORS[slot_index]
		else:
			circle_style.bg_color = Color(0.24, 0.18, 0.38, 0.75)
		circle_style.set_corner_radius_all(20)
		circle_style.content_margin_left = 8
		circle_style.content_margin_right = 8
		circle_style.content_margin_top = 8
		circle_style.content_margin_bottom = 8
		avatar_circle.add_theme_stylebox_override("panel", circle_style)
		row_hbox.add_child(avatar_circle)

		var icon_key : String = "user"
		if is_filled and slot_index == 0:
			icon_key = "host"
		elif not is_filled and is_ai_fill_enabled:
			icon_key = "bot"
		var icon_path : String = str(MenuPopButton.ICON_SVG_PATHS.get(icon_key, ""))
		if icon_path != "" and ResourceLoader.exists(icon_path):
			var av_rect : TextureRect = TextureRect.new()
			av_rect.texture = load(icon_path) as Texture2D
			av_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			av_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			if not is_filled:
				av_rect.modulate = Color(0.80, 0.76, 0.92, 0.65)
			avatar_circle.add_child(av_rect)

		# Player Name Label
		var name_lbl : Label = Label.new()
		name_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		name_lbl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		if display_font != null:
			name_lbl.add_theme_font_override("font", display_font)
		name_lbl.add_theme_font_size_override("font_size", 23)
		name_lbl.add_theme_constant_override("outline_size", 4)
		name_lbl.add_theme_color_override("font_outline_color", Color("#211438"))
		if is_filled:
			var player_row : Dictionary = roster_rows[slot_index]
			name_lbl.text = str(player_row.get("display_name", "Player"))
			name_lbl.add_theme_color_override("font_color", Color.WHITE)
		else:
			if is_ai_fill_enabled:
				name_lbl.text = "Village AI Rival"
			else:
				name_lbl.text = "Waiting for player..."
			name_lbl.add_theme_color_override("font_color", Color(0.76, 0.72, 0.88, 0.68))
		row_hbox.add_child(name_lbl)

		# Right Status Pill (HOST / READY / AUTO-FILL / OPEN)
		var badge_panel : PanelContainer = PanelContainer.new()
		badge_panel.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		var b_style : StyleBoxFlat = StyleBoxFlat.new()
		b_style.set_corner_radius_all(10)
		b_style.content_margin_left = 12
		b_style.content_margin_right = 12
		b_style.content_margin_top = 4
		b_style.content_margin_bottom = 4

		var b_lbl : Label = Label.new()
		if display_font != null:
			b_lbl.add_theme_font_override("font", display_font)
		b_lbl.add_theme_font_size_override("font_size", 15)

		if is_filled and slot_index == 0:
			b_style.bg_color = Color("#ff9e0c")
			b_lbl.text = "HOST"
			b_lbl.add_theme_color_override("font_color", Color("#241236"))
		elif is_filled:
			b_style.bg_color = Color("#22a853")
			b_lbl.text = "READY"
			b_lbl.add_theme_color_override("font_color", Color.WHITE)
		elif is_ai_fill_enabled:
			b_style.bg_color = Color("#34255c")
			b_lbl.text = "AI STANDBY"
			b_lbl.add_theme_color_override("font_color", Color("#c2b8e8"))
		else:
			b_style.bg_color = Color("#241a40")
			b_lbl.text = "OPEN"
			b_lbl.add_theme_color_override("font_color", Color(0.75, 0.72, 0.85, 0.65))

		badge_panel.add_theme_stylebox_override("panel", b_style)
		badge_panel.add_child(b_lbl)
		row_hbox.add_child(badge_panel)


# ==============================================================================
# PAGE 4: SECRET RANDOM ROLE REVEAL DOSSIER (Clean Spacing — Zero Overlap!)
# ==============================================================================
func show_random_role_reveal_page(assigned_role_name : String, faction_label : String):
	_clear_and_transition_page("ROLE_REVEAL")

	var dossier_card : Panel = Panel.new()
	dossier_card.position = Vector2(102.0, 456.0)
	dossier_card.size = Vector2(580.0, 290.0)
	var card_style : StyleBoxFlat = StyleBoxFlat.new()
	card_style.bg_color = Color("#1d1234f2")
	card_style.border_color = Color("#ffd56b")
	card_style.set_border_width_all(4)
	card_style.set_corner_radius_all(26)
	card_style.shadow_color = Color(0.05, 0.02, 0.12, 0.62)
	card_style.shadow_size = 14
	dossier_card.add_theme_stylebox_override("panel", card_style)
	page_layer.add_child(dossier_card)

	_add_cartoon_label("YOUR SECRET ROLE", 122.0, 486.0, 540.0, 26, Color("#ffe37d"))

	var role_accent : Color = Color("#74ff92")
	if faction_label == "Corruption Syndicate":
		role_accent = Color("#ffae33")
	else:
		role_accent = Color("#58dcff")

	_add_cartoon_label(assigned_role_name.to_upper(), 122.0, 544.0, 540.0, 40, role_accent)
	_add_cartoon_label(faction_label, 122.0, 624.0, 540.0, 25, Color.WHITE)
	_add_cartoon_label("Roles are hidden — watch everyone closely.", 122.0, 678.0, 540.0, 20, Color(0.90, 0.86, 0.98, 0.88))

	# Clean animated progress bar beneath dossier card
	var bar_bg : ColorRect = ColorRect.new()
	bar_bg.position = Vector2(172.0, 774.0)
	bar_bg.size = Vector2(440.0, 12.0)
	bar_bg.color = Color("#211638d8")
	page_layer.add_child(bar_bg)

	var bar_fill : ColorRect = ColorRect.new()
	bar_fill.position = Vector2(172.0, 774.0)
	bar_fill.size = Vector2(8.0, 12.0)
	bar_fill.color = Color("#ffd56b")
	page_layer.add_child(bar_fill)
	var fill_tween : Tween = bar_fill.create_tween()
	fill_tween.tween_property(bar_fill, "size:x", 440.0, 1.55).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)


func _save_typed_name():
	if player_name_input != null and is_instance_valid(player_name_input):
		var cleaned_name : String = player_name_input.text.strip_edges()
		if cleaned_name.length() > 0:
			saved_player_name = cleaned_name


func _ensure_player_signed_in() -> bool:
	_save_typed_name()
	if saved_player_name.length() < 2:
		status_message_label.text = "Please enter your name (at least 2 letters)."
		return false
	var gs : Node = _session()
	if gs == null or gs.api_client == null:
		return false
	status_message_label.text = "Connecting..."
	var safe_username : String = saved_player_name.to_lower().replace(" ", "_")
	var login_reply : Dictionary = await gs.api_client.sign_in_player_account(safe_username, saved_player_name)
	if login_reply.get("ok", false) != true:
		status_message_label.text = "Unable to connect right now. Try Explore Village or retry."
		return false
	return true


# Fill any remaining empty seats (< 5) cleanly with village AI rivals before shuffling all 5 roles
func _fill_empty_seats_up_to_five():
	var gs : Node = _session()
	var roster_reply : Dictionary = await gs.api_client.fetch_room_roster()
	var current_seats : int = int(roster_reply.get("player_count", 1))
	var needed_rivals : int = maxi(0, 5 - current_seats)
	var rival_pool : Array = [
		{"user": "ai_rival_1", "name": "Alam Mia"},
		{"user": "ai_rival_2", "name": "Karim Bepari"},
		{"user": "ai_rival_3", "name": "Rahim Sheikh"},
		{"user": "ai_rival_4", "name": "Jamal Uddin"},
	]
	for i in range(mini(needed_rivals, rival_pool.size())):
		var rival_info : Dictionary = rival_pool[i]
		var rival_acc : Dictionary = await gs.api_client.provision_practice_bot_account(
			rival_info["user"],
			rival_info["name"]
		)
		if rival_acc.get("ok", false) == true:
			await gs.api_client.seat_practice_bot_in_room(int(rival_acc["user_id"]), 0)


# Hero PLAY Button: Joins an open public match or smoothly creates a live room and assigns random roles!
func _on_play_pressed():
	if _is_busy_request:
		return
	_is_busy_request = true
	if not await _ensure_player_signed_in():
		_is_busy_request = false
		return

	var gs : Node = _session()
	status_message_label.text = "Finding a village match..."
	var join_reply : Dictionary = await gs.api_client.join_village_room("", 0)
	if join_reply.get("ok", false) == true:
		_is_busy_request = false
		show_active_room_lobby_page()
		return

	# No open public lobby waiting -> seamlessly launch a fresh public village room!
	var random_team_no : int = 1
	if randi() % 5 >= 3:
		random_team_no = 2
	var create_reply : Dictionary = await gs.api_client.create_village_room("PUBLIC_RANDOM", random_team_no)
	if create_reply.get("ok", false) != true:
		status_message_label.text = "Could not start match right now."
		_is_busy_request = false
		return

	await _launch_randomized_match_into_village(false)


func _on_host_private_pressed():
	if _is_busy_request:
		return
	_is_busy_request = true
	if not await _ensure_player_signed_in():
		_is_busy_request = false
		return

	var gs : Node = _session()
	var random_team_no : int = 1
	if randi() % 5 >= 3:
		random_team_no = 2
	var create_reply : Dictionary = await gs.api_client.create_village_room("PRIVATE_ROOM", random_team_no)
	_is_busy_request = false
	if create_reply.get("ok", false) != true:
		status_message_label.text = "Could not create a room right now."
		return
	show_active_room_lobby_page()


func _on_join_by_code_pressed():
	if _is_busy_request:
		return
	_is_busy_request = true
	if not await _ensure_player_signed_in():
		_is_busy_request = false
		return

	var entered_code : String = room_code_input.text.strip_edges().replace(" ", "").to_upper()
	if entered_code.length() < 4:
		status_message_label.text = "Enter the 6-letter room code from your host."
		_is_busy_request = false
		return

	var gs : Node = _session()
	var join_reply : Dictionary = await gs.api_client.join_village_room(entered_code, 0)
	_is_busy_request = false
	if join_reply.get("ok", false) != true:
		status_message_label.text = str(join_reply.get("message", "Room code not found."))
		return
	show_active_room_lobby_page()


func _on_start_room_match_pressed():
	if _is_busy_request:
		return
	_is_busy_request = true
	await _launch_randomized_match_into_village(true)


func _launch_randomized_match_into_village(enable_enet : bool):
	var gs : Node = _session()
	status_message_label.text = "Assigning secret village roles..."
	if is_ai_fill_enabled:
		await _fill_empty_seats_up_to_five()

	# Backend randomly shuffles & assigns all 5 unique roles!
	var cycle_reply : Dictionary = await gs.api_client.start_match_cycle(1)
	if cycle_reply.get("ok", false) != true:
		status_message_label.text = str(cycle_reply.get("message", "Could not start match."))
		_is_busy_request = false
		return

	var state_reply : Dictionary = await gs.api_client.fetch_live_match_state()
	if state_reply.get("ok", false) != true:
		status_message_label.text = "Could not load village state."
		_is_busy_request = false
		return

	var assigned_name : String = gs.api_client.current_role_name
	var faction_name : String = "Corruption Syndicate"
	if gs.api_client.current_team_number == 2:
		faction_name = "Village Authorities"

	show_random_role_reveal_page(assigned_name, faction_name)
	await get_tree().create_timer(1.65).timeout
	gs.enter_village_scene(true, enable_enet, "127.0.0.1")


func _on_leave_room_pressed():
	var gs : Node = _session()
	if gs != null and gs.api_client != null:
		await gs.api_client.leave_current_room()
	show_home_page()


func _on_free_explore_pressed():
	_save_typed_name()
	var gs : Node = _session()
	if gs != null:
		gs.enter_village_scene(false, false, "127.0.0.1")


func _process(delta_seconds : float):
	var gs : Node = _session()
	if current_page_name == "ROOM_LOBBY" and gs != null and gs.api_client.current_match_id > 0:
		_roster_poll_timer = _roster_poll_timer + delta_seconds
		if _roster_poll_timer >= 1.6:
			_roster_poll_timer = 0.0
			_poll_live_room_status()


func _poll_live_room_status():
	var gs : Node = _session()
	if gs == null or gs.api_client == null:
		return
	var roster_reply : Dictionary = await gs.api_client.fetch_room_roster()
	if roster_reply.get("ok", false) == true:
		_render_five_seat_roster(roster_reply.get("roster", []))
		var match_header : Dictionary = roster_reply.get("match", {})
		if str(match_header.get("status", "")) == "IN_PROGRESS":
			await gs.api_client.fetch_live_match_state()
			var assigned_name : String = gs.api_client.current_role_name
			var faction_name : String = "Corruption Syndicate"
			if gs.api_client.current_team_number == 2:
				faction_name = "Village Authorities"
			show_random_role_reveal_page(assigned_name, faction_name)
			await get_tree().create_timer(1.65).timeout
			gs.enter_village_scene(true, true, "127.0.0.1")
