# File: godot_client/scripts/main_menu_controller.gd
# Purpose: Clean standalone Start & Join Menu (MainMenu.tscn):
#          - Page 1 (HOME): Illustrated village river backdrop + YOUR NAME + PLAY / HOST / JOIN / EXPLORE
#          - Page 2 (JOIN_ROOM): Enter 6-letter Room Code -> transfers directly to the 3D Fenced Grassy Circle!
#          - NO 2D room box, NO AI Rival rows, NO Quota/Role cards, NO 3D showcase on 1st screen.
class_name MainMenuController
extends Control

const COLOR_GOLD : Color = Color("#ff9e0c")
const COLOR_PINK : Color = Color("#ff2474")
const COLOR_CYAN : Color = Color("#00b7d5")
const COLOR_VIOLET : Color = Color("#6644c6")

var display_font : Font = null
var cast_backdrop : MenuCastBackdrop = null
var page_layer : Control = null

var status_message_label : Label = null
var player_name_input : LineEdit = null
var room_code_input : LineEdit = null

var saved_player_name : String = "Maruf"
var current_page_name : String = "HOME"
var is_busy_request : bool = false


func _get_game_session() -> Node:
	return get_node_or_null("/root/GameSession")


func _ready():
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	display_font = load("res://ui/fonts/LilitaOne.ttf") as Font

	# Full-bleed illustrated river village hero + animated cast & banknotes on the right
	cast_backdrop = MenuCastBackdrop.new()
	cast_backdrop.name = "MenuCastBackdrop"
	add_child(cast_backdrop)

	page_layer = Control.new()
	page_layer.name = "MenuPageLayer"
	page_layer.z_index = 10
	page_layer.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(page_layer)

	var game_session : Node = _get_game_session()
	if game_session != null and game_session.api_client != null:
		if game_session.api_client.current_display_name != "":
			saved_player_name = game_session.api_client.current_display_name

	show_home_page()


func _clear_and_transition_page(next_page_name : String):
	current_page_name = next_page_name
	is_busy_request = false
	for child_node in page_layer.get_children():
		page_layer.remove_child(child_node)
		child_node.queue_free()

	page_layer.position.y = 22.0
	page_layer.modulate.a = 0.0
	var intro_tween : Tween = page_layer.create_tween()
	intro_tween.set_parallel(true)
	intro_tween.tween_property(page_layer, "position:y", 0.0, 0.26).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	intro_tween.tween_property(page_layer, "modulate:a", 1.0, 0.16)

	status_message_label = _add_cartoon_label("", 122.0, 842.0, 540.0, 22, Color("#fff2b2"))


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
# PAGE 1: CLEAN HOME SCREEN (Simple Previous Layout — ZERO 3D Showcase!)
# ==============================================================================
func show_home_page():
	_clear_and_transition_page("HOME")

	player_name_input = _add_styled_input("YOUR NAME", saved_player_name, 122.0, 444.0, 540.0, 62.0, true)

	_add_pop_button("PLAY",            122.0, 532.0, 540.0, 86.0, COLOR_GOLD,   _on_play_pressed,         38, "play", true)
	_add_pop_button("HOST",            122.0, 644.0, 258.0, 74.0, COLOR_PINK,   _on_host_private_pressed, 30, "host", false)
	_add_pop_button("JOIN",            404.0, 644.0, 258.0, 74.0, COLOR_CYAN,   show_join_room_page,      30, "join", false)
	_add_pop_button("EXPLORE VILLAGE", 122.0, 744.0, 540.0, 66.0, COLOR_VIOLET, _on_free_explore_pressed, 26, "explore", false)


# ==============================================================================
# PAGE 2: ENTER ROOM CODE -> TRANSFERS STRAIGHT TO 3D FENCED GRASSY CIRCLE!
# ==============================================================================
func show_join_room_page():
	_save_typed_name()
	_clear_and_transition_page("JOIN_ROOM")

	_add_cartoon_label("ENTER ROOM CODE", 122.0, 452.0, 540.0, 34, Color("#ffe37d"))
	room_code_input = _add_styled_input("A B C 1 2 3", "", 122.0, 514.0, 540.0, 74.0, false)
	room_code_input.add_theme_font_size_override("font_size", 34)
	room_code_input.max_length = 8

	_add_pop_button("JOIN ROOM", 122.0, 616.0, 540.0, 80.0, COLOR_CYAN,   _on_join_by_code_pressed, 33, "join", true)
	_add_pop_button("BACK",      242.0, 724.0, 300.0, 62.0, COLOR_VIOLET, show_home_page,           26, "back", false)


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
	var game_session : Node = _get_game_session()
	if game_session == null or game_session.api_client == null:
		return false
	status_message_label.text = "Connecting..."
	var safe_username : String = saved_player_name.to_lower().replace(" ", "_")
	var login_reply : Dictionary = await game_session.api_client.sign_in_player_account(safe_username, saved_player_name)
	if login_reply.get("ok", false) != true:
		status_message_label.text = "Unable to connect right now. Try Explore Village or retry."
		return false
	return true


# PLAY: Joins an open public circle or opens one, then transfers directly into the 3D Grassy Circle!
func _on_play_pressed():
	if is_busy_request:
		return
	is_busy_request = true
	if not await _ensure_player_signed_in():
		is_busy_request = false
		return

	var game_session : Node = _get_game_session()
	status_message_label.text = "Finding a village circle..."
	var join_reply : Dictionary = await game_session.api_client.join_village_room("", 0)
	if join_reply.get("ok", false) == true:
		game_session.enter_waiting_circle_scene()
		return

	var random_team_no : int = 1
	if randi() % 5 >= 3:
		random_team_no = 2
	var create_reply : Dictionary = await game_session.api_client.create_village_room("PUBLIC_RANDOM", random_team_no)
	if create_reply.get("ok", false) != true:
		status_message_label.text = "Could not open circle right now."
		is_busy_request = false
		return
	game_session.enter_waiting_circle_scene()


# HOST: Opens a private room & transfers immediately into the 3D Grassy Fenced Circle!
func _on_host_private_pressed():
	if is_busy_request:
		return
	is_busy_request = true
	if not await _ensure_player_signed_in():
		is_busy_request = false
		return

	var game_session : Node = _get_game_session()
	status_message_label.text = "Opening your village circle..."
	var random_team_no : int = 1
	if randi() % 5 >= 3:
		random_team_no = 2
	var create_reply : Dictionary = await game_session.api_client.create_village_room("PRIVATE_ROOM", random_team_no)
	if create_reply.get("ok", false) != true:
		status_message_label.text = "Could not create room right now."
		is_busy_request = false
		return
	game_session.enter_waiting_circle_scene()


# JOIN BY CODE: Joins the room code & transfers immediately into the 3D Grassy Fenced Circle!
func _on_join_by_code_pressed():
	if is_busy_request:
		return
	is_busy_request = true
	if not await _ensure_player_signed_in():
		is_busy_request = false
		return

	var entered_code : String = room_code_input.text.strip_edges().replace(" ", "").to_upper()
	if entered_code.length() < 4:
		status_message_label.text = "Enter the 6-letter room code from your host."
		is_busy_request = false
		return

	var game_session : Node = _get_game_session()
	status_message_label.text = "Joining circle..."
	var join_reply : Dictionary = await game_session.api_client.join_village_room(entered_code, 0)
	if join_reply.get("ok", false) != true:
		status_message_label.text = str(join_reply.get("message", "Room code not found."))
		is_busy_request = false
		return
	game_session.enter_waiting_circle_scene()


func _on_free_explore_pressed():
	_save_typed_name()
	var game_session : Node = _get_game_session()
	if game_session != null:
		game_session.enter_village_scene(false, false, "127.0.0.1")
