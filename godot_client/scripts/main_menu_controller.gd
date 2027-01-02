# File: godot_client/scripts/main_menu_controller.gd
# Purpose: Clean standalone Authentication & Lobby Entry Menu (MainMenu.tscn):
#          - Page 0 (LOGIN): Email/Username + Password -> LOGIN / SIGN UP / FORGOT? / EXPLORE VILLAGE
#          - Page 0B (SIGN_UP): Display Name, Email, Username, Password -> Request 6-Digit Email OTP
#          - Page 0C (VERIFY_OTP): 6-Digit OTP Verification -> Account Created -> HOME
#          - Page 0D (FORGOT_REQUEST & FORGOT_CONFIRM): Email -> 6-Digit Reset OTP + New Password
#          - Page 1 (HOME): Signed-In Account Badge + LOGOUT button + PLAY / HOST / JOIN / EXPLORE
#          - Page 2 (JOIN_ROOM): 6-letter Room Code -> transfers straight to 3D Fenced Grassy Circle!
#          Wired directly to Abrar's Feature #1 /api/auth/* routes with clean 404 local preview fallback.
class_name MainMenuController
extends Control

const COLOR_GOLD : Color = Color("#ff9e0c")
const COLOR_PINK : Color = Color("#ff2474")
const COLOR_CYAN : Color = Color("#00b7d5")
const COLOR_VIOLET : Color = Color("#6644c6")
const COLOR_GREEN : Color = Color("#1ec76b")

const LEFT_COLUMN_X : float = 122.0
const LEFT_COLUMN_WIDTH : float = 540.0

var display_font : Font = null
var cast_backdrop : MenuCastBackdrop = null
var page_layer : Control = null
var status_message_label : Label = null

# Active page input references
var login_identifier_input : LineEdit = null
var login_password_input : LineEdit = null
var signup_display_name_input : LineEdit = null
var signup_email_input : LineEdit = null
var signup_username_input : LineEdit = null
var signup_password_input : LineEdit = null
var otp_code_input : LineEdit = null
var forgot_email_input : LineEdit = null
var forgot_otp_input : LineEdit = null
var forgot_new_password_input : LineEdit = null
var room_code_input : LineEdit = null

# Preserved pending registration / password reset details between OTP steps
var pending_signup_display_name : String = ""
var pending_signup_email : String = ""
var pending_signup_username : String = ""
var pending_signup_password : String = ""
var pending_reset_email : String = ""
var last_login_identifier : String = ""

var current_page_name : String = "LOGIN"
var is_busy_request : bool = false


func _get_game_session() -> Node:
	return get_node_or_null("/root/GameSession")


func _get_api_client() -> BackendApiClient:
	var game_session : Node = _get_game_session()
	if game_session != null and game_session.api_client != null:
		return game_session.api_client as BackendApiClient
	return null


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

	var api_client : BackendApiClient = _get_api_client()
	if api_client != null and api_client.is_authenticated and api_client.current_user_id > 0:
		show_home_page()
	else:
		show_login_page()

	# Silently preload the village scene on a background thread while the user is on MainMenu!
	call_deferred("_begin_background_village_preload")


func _begin_background_village_preload():
	var game_session : Node = _get_game_session()
	if game_session != null and game_session.has_method("begin_background_village_preload"):
		game_session.begin_background_village_preload()


func _clear_and_transition_page(next_page_name : String, status_y : float = 846.0):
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

	status_message_label = _add_cartoon_label("", LEFT_COLUMN_X, status_y, LEFT_COLUMN_WIDTH, 21, Color("#fff2b2"))


func _set_status_message(message_text : String, text_color : Color = Color("#fff2b2")):
	if status_message_label == null or not is_instance_valid(status_message_label):
		return
	status_message_label.text = message_text
	status_message_label.add_theme_color_override("font_color", text_color)


func _add_cartoon_label(
	caption_text : String,
	pos_x : float,
	pos_y : float,
	box_width : float,
	points : int,
	text_color : Color = Color.WHITE
) -> Label:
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
	box_height : float = 58.0,
	icon_key : String = "",
	is_password_field : bool = false,
	max_characters : int = 64
) -> LineEdit:
	var input_field : LineEdit = LineEdit.new()
	input_field.placeholder_text = placeholder_text
	input_field.text = initial_text
	input_field.secret = is_password_field
	input_field.secret_character = "•"
	input_field.position = Vector2(pos_x, pos_y)
	input_field.size = Vector2(box_width, box_height)
	input_field.alignment = HORIZONTAL_ALIGNMENT_CENTER
	input_field.max_length = max_characters
	if display_font != null:
		input_field.add_theme_font_override("font", display_font)
	input_field.add_theme_font_size_override("font_size", 24)
	input_field.add_theme_color_override("font_color", Color.WHITE)
	input_field.add_theme_color_override("font_placeholder_color", Color(0.84, 0.78, 0.92, 0.68))

	var input_style : StyleBoxFlat = StyleBoxFlat.new()
	input_style.bg_color = Color("#211638eb")
	input_style.border_color = Color("#ffd56b")
	input_style.set_border_width_all(3)
	input_style.set_corner_radius_all(20)
	input_style.content_margin_left = 54.0
	input_style.content_margin_right = 54.0
	input_style.shadow_color = Color(0.08, 0.04, 0.16, 0.45)
	input_style.shadow_size = 7
	input_field.add_theme_stylebox_override("normal", input_style)

	var focus_style : StyleBoxFlat = input_style.duplicate() as StyleBoxFlat
	focus_style.border_color = Color.WHITE
	input_field.add_theme_stylebox_override("focus", focus_style)
	page_layer.add_child(input_field)

	if icon_key != "":
		var icon_path : String = "res://ui/icons/" + icon_key + ".svg"
		if ResourceLoader.exists(icon_path):
			var icon_tex : Texture2D = load(icon_path) as Texture2D
			if icon_tex != null:
				var icon_rect : TextureRect = TextureRect.new()
				icon_rect.texture = icon_tex
				icon_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
				icon_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
				icon_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
				icon_rect.position = Vector2(pos_x + 20.0, pos_y + (box_height - 28.0) * 0.5)
				icon_rect.size = Vector2(28.0, 28.0)
				icon_rect.modulate = Color("#ffd56b")
				page_layer.add_child(icon_rect)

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
# PAGE 0: LOGIN SCREEN (Email / Username + Password + Sign Up / Forgot / Explore)
# ==============================================================================
func show_login_page(initial_notice : String = "", notice_color : Color = Color("#fff2b2")):
	_clear_and_transition_page("LOGIN", 896.0)

	login_identifier_input = _add_styled_input(
		"EMAIL OR USERNAME",
		last_login_identifier,
		LEFT_COLUMN_X, 476.0, LEFT_COLUMN_WIDTH, 58.0,
		"user", false, 64
	)
	login_password_input = _add_styled_input(
		"PASSWORD",
		"",
		LEFT_COLUMN_X, 548.0, LEFT_COLUMN_WIDTH, 58.0,
		"lock", true, 64
	)
	login_password_input.text_submitted.connect(_on_login_password_submitted)

	_add_pop_button("LOGIN",           LEFT_COLUMN_X, 626.0, LEFT_COLUMN_WIDTH, 80.0, COLOR_GOLD,   _on_login_pressed,        36, "play",    true)
	_add_pop_button("SIGN UP",         LEFT_COLUMN_X, 722.0, LEFT_COLUMN_WIDTH, 66.0, COLOR_CYAN,   show_signup_page,         28, "user",    false)
	_add_pop_button("EXPLORE VILLAGE", LEFT_COLUMN_X, 804.0, LEFT_COLUMN_WIDTH, 62.0, COLOR_VIOLET, _on_free_explore_pressed, 25, "explore", false)

	if initial_notice != "":
		_set_status_message(initial_notice, notice_color)


# ==============================================================================
# PAGE 0B: SIGN UP (Step 1 — Collect Account Details & Send 6-Digit Email OTP)
# ==============================================================================
func show_signup_page():
	_clear_and_transition_page("SIGN_UP", 904.0)

	signup_display_name_input = _add_styled_input(
		"DISPLAY NAME",
		pending_signup_display_name,
		LEFT_COLUMN_X, 472.0, LEFT_COLUMN_WIDTH, 52.0,
		"user", false, 32
	)
	signup_email_input = _add_styled_input(
		"EMAIL ADDRESS",
		pending_signup_email,
		LEFT_COLUMN_X, 536.0, LEFT_COLUMN_WIDTH, 52.0,
		"globe", false, 64
	)
	signup_username_input = _add_styled_input(
		"USERNAME",
		pending_signup_username,
		LEFT_COLUMN_X, 600.0, LEFT_COLUMN_WIDTH, 52.0,
		"user", false, 32
	)
	signup_password_input = _add_styled_input(
		"PASSWORD (6+ CHARS)",
		pending_signup_password,
		LEFT_COLUMN_X, 664.0, LEFT_COLUMN_WIDTH, 52.0,
		"lock", true, 64
	)

	_add_pop_button("CREATE ACCOUNT", LEFT_COLUMN_X,         736.0, LEFT_COLUMN_WIDTH, 74.0, COLOR_GREEN,  _on_signup_direct_pressed, 30, "check", true)
	_add_pop_button("BACK TO LOGIN",  LEFT_COLUMN_X + 110.0, 826.0, 320.0,             58.0, COLOR_VIOLET, show_login_page,           24, "back",  false)


# ==============================================================================
# PAGE 0C: 6-DIGIT EMAIL OTP VERIFICATION (Step 2 of Sign Up)
# ==============================================================================
func show_verify_otp_page(notice_text : String = ""):
	_clear_and_transition_page("VERIFY_OTP", 878.0)

	_add_cartoon_label("VERIFY 6-DIGIT EMAIL OTP", LEFT_COLUMN_X, 476.0, LEFT_COLUMN_WIDTH, 30, Color("#ffe37d"))
	_add_cartoon_label("Code sent to " + pending_signup_email, LEFT_COLUMN_X, 518.0, LEFT_COLUMN_WIDTH, 20, Color("#d4e7ff"))

	otp_code_input = _add_styled_input(
		"0 0 0 0 0 0",
		"",
		LEFT_COLUMN_X, 560.0, LEFT_COLUMN_WIDTH, 72.0,
		"shield", false, 6
	)
	otp_code_input.add_theme_font_size_override("font_size", 34)
	otp_code_input.text_submitted.connect(_on_signup_otp_submitted)

	_add_pop_button("VERIFY & CREATE", LEFT_COLUMN_X,         656.0, LEFT_COLUMN_WIDTH, 78.0, COLOR_GREEN,  _on_verify_signup_otp_pressed, 31, "check", true)
	_add_pop_button("RESEND OTP",      LEFT_COLUMN_X,         754.0, 258.0,             62.0, COLOR_CYAN,   _on_resend_signup_otp_pressed, 24, "clock", false)
	_add_pop_button("BACK",            LEFT_COLUMN_X + 282.0, 754.0, 258.0,             62.0, COLOR_VIOLET, show_signup_page,              24, "back",  false)

	if notice_text != "":
		_set_status_message(notice_text, Color("#a9f0be"))


# ==============================================================================
# PAGE 0D: FORGOT PASSWORD (Step 1: Email -> Step 2: 6-Digit Reset OTP + Password)
# ==============================================================================
func show_forgot_request_page():
	_clear_and_transition_page("FORGOT_REQUEST", 854.0)

	_add_cartoon_label("RESET YOUR PASSWORD", LEFT_COLUMN_X, 484.0, LEFT_COLUMN_WIDTH, 32, Color("#ffe37d"))
	forgot_email_input = _add_styled_input(
		"REGISTERED EMAIL",
		pending_reset_email,
		LEFT_COLUMN_X, 544.0, LEFT_COLUMN_WIDTH, 64.0,
		"globe", false, 64
	)

	_add_pop_button("SEND RESET OTP", LEFT_COLUMN_X,         634.0, LEFT_COLUMN_WIDTH, 78.0, COLOR_PINK,   _on_forgot_request_otp_pressed, 31, "shield", true)
	_add_pop_button("BACK TO LOGIN",  LEFT_COLUMN_X + 110.0, 734.0, 320.0,             62.0, COLOR_VIOLET, show_login_page,                24, "back",   false)


func show_forgot_confirm_page(notice_text : String = ""):
	_clear_and_transition_page("FORGOT_CONFIRM", 880.0)

	_add_cartoon_label("ENTER RESET CODE & NEW PASSWORD", LEFT_COLUMN_X, 474.0, LEFT_COLUMN_WIDTH, 26, Color("#ffe37d"))
	forgot_otp_input = _add_styled_input(
		"6-DIGIT RESET OTP",
		"",
		LEFT_COLUMN_X, 524.0, LEFT_COLUMN_WIDTH, 60.0,
		"shield", false, 6
	)
	forgot_otp_input.add_theme_font_size_override("font_size", 30)

	forgot_new_password_input = _add_styled_input(
		"NEW PASSWORD (6+ CHARS)",
		"",
		LEFT_COLUMN_X, 600.0, LEFT_COLUMN_WIDTH, 60.0,
		"lock", true, 64
	)

	_add_pop_button("UPDATE PASSWORD", LEFT_COLUMN_X,         682.0, LEFT_COLUMN_WIDTH, 76.0, COLOR_GOLD,   _on_forgot_confirm_reset_pressed, 30, "check", true)
	_add_pop_button("BACK",            LEFT_COLUMN_X + 120.0, 778.0, 300.0,             58.0, COLOR_VIOLET, show_forgot_request_page,         24, "back",  false)

	if notice_text != "":
		_set_status_message(notice_text, Color("#a9f0be"))


# ==============================================================================
# PAGE 1: SIGNED-IN HOME SCREEN (Account Badge + LOGOUT + PLAY / HOST / JOIN)
# ==============================================================================
func show_home_page():
	_clear_and_transition_page("HOME", 886.0)

	var api_client : BackendApiClient = _get_api_client()
	var signed_in_name : String = "Villager"
	if api_client != null and api_client.current_display_name != "":
		signed_in_name = api_client.current_display_name

	# Sleek clickable Account Pill (opens separate PlayerProfile.tscn!) + LOGOUT (24px gap matching HOST/JOIN!)
	_add_signed_in_account_pill(signed_in_name, LEFT_COLUMN_X, 482.0, 344.0, 62.0)
	_add_pop_button("LOGOUT", LEFT_COLUMN_X + 368.0, 482.0, 172.0, 62.0, COLOR_PINK, _on_logout_pressed, 23, "leave", false)

	_add_pop_button("DEMO PLAY",       LEFT_COLUMN_X,         570.0, 258.0,             84.0, COLOR_GREEN,  _on_demo_play_pressed,    32, "play",    true)
	_add_pop_button("PLAY",            LEFT_COLUMN_X + 282.0, 570.0, 258.0,             84.0, COLOR_GOLD,   _on_play_pressed,         34, "play",    false)
	_add_pop_button("HOST",            LEFT_COLUMN_X,         680.0, 258.0,             74.0, COLOR_PINK,   _on_host_private_pressed, 30, "host",    false)
	_add_pop_button("JOIN",            LEFT_COLUMN_X + 282.0, 680.0, 258.0,             74.0, COLOR_CYAN,   show_join_room_page,      30, "join",    false)
	_add_pop_button("EXPLORE VILLAGE", LEFT_COLUMN_X,         780.0, LEFT_COLUMN_WIDTH, 66.0, COLOR_VIOLET, _on_free_explore_pressed, 26, "explore", false)


func _on_open_profile_pressed():
	var game_session : Node = _get_game_session()
	if game_session != null:
		game_session.enter_profile_scene()


func _add_signed_in_account_pill(player_display_name : String, pos_x : float, pos_y : float, box_width : float, box_height : float):
	var pill_btn : Button = Button.new()
	pill_btn.position = Vector2(pos_x, pos_y)
	pill_btn.size = Vector2(box_width, box_height)
	pill_btn.text = ""
	pill_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	pill_btn.pressed.connect(_on_open_profile_pressed)

	var normal_style : StyleBoxFlat = StyleBoxFlat.new()
	normal_style.bg_color = Color("#211638eb")
	normal_style.border_color = Color("#ffd56b")
	normal_style.set_border_width_all(3)
	normal_style.set_corner_radius_all(20)
	normal_style.content_margin_left = 18.0
	normal_style.content_margin_right = 16.0
	normal_style.shadow_color = Color(0.08, 0.04, 0.16, 0.45)
	normal_style.shadow_size = 7

	var hover_style : StyleBoxFlat = normal_style.duplicate() as StyleBoxFlat
	hover_style.bg_color = Color("#2f1f52f4")
	hover_style.border_color = Color.WHITE

	var pressed_style : StyleBoxFlat = normal_style.duplicate() as StyleBoxFlat
	pressed_style.bg_color = Color("#18102bf4")
	pressed_style.border_color = Color("#ffec8b")

	pill_btn.add_theme_stylebox_override("normal", normal_style)
	pill_btn.add_theme_stylebox_override("hover", hover_style)
	pill_btn.add_theme_stylebox_override("pressed", pressed_style)
	pill_btn.add_theme_stylebox_override("focus", hover_style)
	page_layer.add_child(pill_btn)

	var pill_row : HBoxContainer = HBoxContainer.new()
	pill_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pill_row.set_anchors_preset(Control.PRESET_FULL_RECT)
	pill_row.offset_left = 16.0
	pill_row.offset_right = -14.0
	pill_row.alignment = BoxContainer.ALIGNMENT_CENTER
	pill_row.add_theme_constant_override("separation", 10)
	pill_btn.add_child(pill_row)

	if ResourceLoader.exists("res://ui/icons/user.svg"):
		var user_tex : Texture2D = load("res://ui/icons/user.svg") as Texture2D
		if user_tex != null:
			var icon_rect : TextureRect = TextureRect.new()
			icon_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
			icon_rect.texture = user_tex
			icon_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			icon_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			icon_rect.custom_minimum_size = Vector2(26.0, 26.0)
			icon_rect.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			icon_rect.modulate = Color("#ffd56b")
			pill_row.add_child(icon_rect)

	var name_label : Label = Label.new()
	name_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	name_label.text = player_display_name
	name_label.clip_text = true
	name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	if display_font != null:
		name_label.add_theme_font_override("font", display_font)
	name_label.add_theme_font_size_override("font_size", 24)
	name_label.add_theme_color_override("font_color", Color.WHITE)
	pill_row.add_child(name_label)

	var badge_panel : PanelContainer = PanelContainer.new()
	badge_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	badge_panel.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var badge_style : StyleBoxFlat = StyleBoxFlat.new()
	badge_style.bg_color = Color("#342459")
	badge_style.border_color = Color("#ffd56b")
	badge_style.set_border_width_all(2)
	badge_style.set_corner_radius_all(10)
	badge_style.content_margin_left = 10.0
	badge_style.content_margin_right = 10.0
	badge_style.content_margin_top = 3.0
	badge_style.content_margin_bottom = 3.0
	badge_panel.add_theme_stylebox_override("panel", badge_style)
	pill_row.add_child(badge_panel)

	var badge_lbl : Label = Label.new()
	badge_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	badge_lbl.text = "PROFILE"
	if display_font != null:
		badge_lbl.add_theme_font_override("font", display_font)
	badge_lbl.add_theme_font_size_override("font_size", 15)
	badge_lbl.add_theme_color_override("font_color", Color("#ffe37d"))
	badge_panel.add_child(badge_lbl)


# ==============================================================================
# PAGE 2: ENTER ROOM CODE -> TRANSFERS STRAIGHT TO 3D FENCED GRASSY CIRCLE!
# ==============================================================================
func show_join_room_page():
	_clear_and_transition_page("JOIN_ROOM", 884.0)

	_add_cartoon_label("ENTER ROOM CODE", LEFT_COLUMN_X, 488.0, LEFT_COLUMN_WIDTH, 34, Color("#ffe37d"))
	room_code_input = _add_styled_input("A B C 1 2 3", "", LEFT_COLUMN_X, 550.0, LEFT_COLUMN_WIDTH, 74.0, "", false, 8)
	room_code_input.add_theme_font_size_override("font_size", 34)

	_add_pop_button("JOIN ROOM", LEFT_COLUMN_X,         652.0, LEFT_COLUMN_WIDTH, 80.0, COLOR_CYAN,   _on_join_by_code_pressed, 33, "join", true)
	_add_pop_button("BACK",      LEFT_COLUMN_X + 120.0, 760.0, 300.0,             62.0, COLOR_VIOLET, show_home_page,           26, "back", false)


# ==============================================================================
# AUTHENTICATION ACTION HANDLERS (LOGIN / SIGN UP + OTP / FORGOT / LOGOUT)
# ==============================================================================
func _on_login_password_submitted(_submitted_text : String):
	_on_login_pressed()


func _on_login_pressed():
	if is_busy_request:
		return
	var identifier_text : String = login_identifier_input.text.strip_edges()
	var password_text : String = login_password_input.text
	if identifier_text.length() < 2:
		_set_status_message("Enter your email or username.", Color("#ffb2b2"))
		return
	if password_text.length() < 4:
		_set_status_message("Enter your password (at least 4 characters).", Color("#ffb2b2"))
		return

	var api_client : BackendApiClient = _get_api_client()
	if api_client == null:
		return

	is_busy_request = true
	last_login_identifier = identifier_text
	_set_status_message("Signing in...", Color("#fff2b2"))

	var login_reply : Dictionary = await api_client.login_player_account(identifier_text, password_text)
	if login_reply.get("ok", false) != true:
		_set_status_message(str(login_reply.get("message", "Invalid email, username, or password.")), Color("#ffb2b2"))
		is_busy_request = false
		return

	show_home_page()


func _is_valid_email_address(candidate_email : String) -> bool:
	var cleaned : String = candidate_email.strip_edges()
	if cleaned.length() < 5 or cleaned.length() > 120 or cleaned.contains(" "):
		return false
	var email_regex : RegEx = RegEx.new()
	email_regex.compile("^[A-Za-z0-9._%+\\-]+@[A-Za-z0-9.\\-]+\\.[A-Za-z]{2,}$")
	return email_regex.search(cleaned) != null


func _on_signup_direct_pressed():
	if is_busy_request:
		return
	pending_signup_display_name = signup_display_name_input.text.strip_edges()
	pending_signup_email = signup_email_input.text.strip_edges().to_lower()
	pending_signup_username = signup_username_input.text.strip_edges()
	pending_signup_password = signup_password_input.text

	if pending_signup_display_name.length() < 2:
		_set_status_message("Display name must be at least 2 characters.", Color("#ffb2b2"))
		return
	if not _is_valid_email_address(pending_signup_email):
		_set_status_message("Enter a valid email like name@gmail.com.", Color("#ffb2b2"))
		return
	if pending_signup_username.length() < 3 or pending_signup_username.contains(" "):
		_set_status_message("Username must be 3+ characters with no spaces.", Color("#ffb2b2"))
		return
	if pending_signup_password.length() < 4:
		_set_status_message("Password must be at least 4 characters.", Color("#ffb2b2"))
		return

	var api_client : BackendApiClient = _get_api_client()
	if api_client == null:
		return

	is_busy_request = true
	_set_status_message("Creating your account in MySQL...", Color("#fff2b2"))
	var reg_reply : Dictionary = await api_client.register_direct_account(
		pending_signup_display_name,
		pending_signup_email,
		pending_signup_username,
		pending_signup_password
	)
	if reg_reply.get("ok", false) != true:
		_set_status_message(str(reg_reply.get("message", "Could not create account.")), Color("#ffb2b2"))
		is_busy_request = false
		return

	last_login_identifier = pending_signup_username
	pending_signup_password = ""
	show_home_page()


func _on_demo_play_pressed():
	if is_busy_request:
		return
	var game_session : Node = _get_game_session()
	var api_client : BackendApiClient = _get_api_client()
	if game_session == null or api_client == null or not api_client.is_authenticated:
		show_login_page("Please log in to start Demo Play.", Color("#ffb2b2"))
		return

	is_busy_request = true
	_set_status_message("Preparing 5-player Demo Showcase in MySQL...", Color("#a9f0be"))
	var prep_reply : Dictionary = await api_client.prepare_demo_showcase_room()
	if prep_reply.get("ok", false) != true:
		_set_status_message(str(prep_reply.get("message", "Could not start Demo Showcase.")), Color("#ffb2b2"))
		is_busy_request = false
		return

	game_session.is_demo_showcase_session = true
	game_session.demo_bots_queue = prep_reply.get("demo_bots", [])
	game_session.enter_waiting_circle_scene()


func _on_signup_request_otp_pressed():
	if is_busy_request:
		return
	pending_signup_display_name = signup_display_name_input.text.strip_edges()
	pending_signup_email = signup_email_input.text.strip_edges().to_lower()
	pending_signup_username = signup_username_input.text.strip_edges()
	pending_signup_password = signup_password_input.text

	if pending_signup_display_name.length() < 2:
		_set_status_message("Display name must be at least 2 characters.", Color("#ffb2b2"))
		return
	if not _is_valid_email_address(pending_signup_email):
		_set_status_message("Enter a valid email like name@gmail.com (no spaces).", Color("#ffb2b2"))
		return
	if pending_signup_username.length() < 3:
		_set_status_message("Username must be at least 3 characters.", Color("#ffb2b2"))
		return
	if pending_signup_password.length() < 6:
		_set_status_message("Password must be at least 6 characters.", Color("#ffb2b2"))
		return

	var api_client : BackendApiClient = _get_api_client()
	if api_client == null:
		return

	is_busy_request = true
	_set_status_message("Sending 6-digit verification code...", Color("#fff2b2"))
	var otp_reply : Dictionary = await api_client.request_signup_email_otp(
		pending_signup_display_name,
		pending_signup_email,
		pending_signup_username,
		pending_signup_password
	)
	if otp_reply.get("ok", false) != true:
		_set_status_message(str(otp_reply.get("message", "Could not send verification code.")), Color("#ffb2b2"))
		is_busy_request = false
		return

	show_verify_otp_page(str(otp_reply.get("message", "Check your inbox for the 6-digit code.")))


func _on_signup_otp_submitted(_submitted_text : String):
	_on_verify_signup_otp_pressed()


func _on_verify_signup_otp_pressed():
	if is_busy_request:
		return
	var entered_otp : String = otp_code_input.text.strip_edges().replace(" ", "")
	if entered_otp.length() != 6 or not entered_otp.is_valid_int():
		_set_status_message("Enter the exact 6-digit numeric code.", Color("#ffb2b2"))
		return

	var api_client : BackendApiClient = _get_api_client()
	if api_client == null:
		return

	is_busy_request = true
	_set_status_message("Verifying code & creating account...", Color("#fff2b2"))
	var verify_reply : Dictionary = await api_client.verify_signup_email_otp(
		pending_signup_email,
		entered_otp,
		pending_signup_display_name,
		pending_signup_username,
		pending_signup_password
	)
	if verify_reply.get("ok", false) != true:
		_set_status_message(str(verify_reply.get("message", "Invalid or expired 6-digit OTP.")), Color("#ffb2b2"))
		is_busy_request = false
		return

	last_login_identifier = pending_signup_username
	pending_signup_password = ""
	show_home_page()


func _on_resend_signup_otp_pressed():
	if is_busy_request:
		return
	var api_client : BackendApiClient = _get_api_client()
	if api_client == null:
		return
	is_busy_request = true
	_set_status_message("Resending 6-digit code...", Color("#fff2b2"))
	var resend_reply : Dictionary = await api_client.request_signup_email_otp(
		pending_signup_display_name,
		pending_signup_email,
		pending_signup_username,
		pending_signup_password
	)
	is_busy_request = false
	if resend_reply.get("ok", false) == true:
		_set_status_message(str(resend_reply.get("message", "Fresh 6-digit OTP sent to your email.")), Color("#a9f0be"))
	else:
		_set_status_message(str(resend_reply.get("message", "Could not resend OTP right now.")), Color("#ffb2b2"))


func _on_forgot_request_otp_pressed():
	if is_busy_request:
		return
	pending_reset_email = forgot_email_input.text.strip_edges().to_lower()
	if not _is_valid_email_address(pending_reset_email):
		_set_status_message("Enter a valid email like name@gmail.com.", Color("#ffb2b2"))
		return

	var api_client : BackendApiClient = _get_api_client()
	if api_client == null:
		return

	is_busy_request = true
	_set_status_message("Sending password reset OTP...", Color("#fff2b2"))
	var reset_reply : Dictionary = await api_client.request_password_reset_otp(pending_reset_email)
	if reset_reply.get("ok", false) != true:
		_set_status_message(str(reset_reply.get("message", "Could not send password reset code.")), Color("#ffb2b2"))
		is_busy_request = false
		return

	show_forgot_confirm_page(str(reset_reply.get("message", "Enter the 6-digit code sent to your email.")))


func _on_forgot_confirm_reset_pressed():
	if is_busy_request:
		return
	var reset_otp_code : String = forgot_otp_input.text.strip_edges().replace(" ", "")
	var new_password_text : String = forgot_new_password_input.text
	if reset_otp_code.length() != 6 or not reset_otp_code.is_valid_int():
		_set_status_message("Enter the 6-digit numeric reset OTP.", Color("#ffb2b2"))
		return
	if new_password_text.length() < 6:
		_set_status_message("New password must be at least 6 characters.", Color("#ffb2b2"))
		return

	var api_client : BackendApiClient = _get_api_client()
	if api_client == null:
		return

	is_busy_request = true
	_set_status_message("Updating your password...", Color("#fff2b2"))
	var confirm_reply : Dictionary = await api_client.confirm_password_reset_with_otp(
		pending_reset_email,
		reset_otp_code,
		new_password_text
	)
	if confirm_reply.get("ok", false) != true:
		_set_status_message(str(confirm_reply.get("message", "Could not reset password.")), Color("#ffb2b2"))
		is_busy_request = false
		return

	last_login_identifier = pending_reset_email
	show_login_page(str(confirm_reply.get("message", "Password updated! Sign in with your new password.")), Color("#a9f0be"))


func _on_logout_pressed():
	if is_busy_request:
		return
	var api_client : BackendApiClient = _get_api_client()
	if api_client == null:
		show_login_page()
		return
	is_busy_request = true
	_set_status_message("Signing out...", Color("#fff2b2"))
	await api_client.logout_player_account()
	show_login_page("You have been logged out.", Color("#a9f0be"))


# ==============================================================================
# PLAY / HOST / JOIN / EXPLORE HANDLERS (SIGNED-IN HOME SCREEN)
# ==============================================================================
func _on_play_pressed():
	if is_busy_request:
		return
	var game_session : Node = _get_game_session()
	var api_client : BackendApiClient = _get_api_client()
	if game_session == null or api_client == null or not api_client.is_authenticated:
		show_login_page("Please log in to play.", Color("#ffb2b2"))
		return

	is_busy_request = true
	_set_status_message("Finding a village circle...", Color("#fff2b2"))
	var join_reply : Dictionary = await api_client.join_village_room("", 0)
	if join_reply.get("ok", false) == true:
		game_session.enter_waiting_circle_scene()
		return

	var random_team_no : int = 1
	if randi() % 5 >= 3:
		random_team_no = 2
	var create_reply : Dictionary = await api_client.create_village_room("PUBLIC_RANDOM", random_team_no)
	if create_reply.get("ok", false) != true:
		_set_status_message("Could not open circle right now.", Color("#ffb2b2"))
		is_busy_request = false
		return
	game_session.enter_waiting_circle_scene()


func _on_host_private_pressed():
	if is_busy_request:
		return
	var game_session : Node = _get_game_session()
	var api_client : BackendApiClient = _get_api_client()
	if game_session == null or api_client == null or not api_client.is_authenticated:
		show_login_page("Please log in to host a room.", Color("#ffb2b2"))
		return

	is_busy_request = true
	_set_status_message("Opening your village circle...", Color("#fff2b2"))
	var random_team_no : int = 1
	if randi() % 5 >= 3:
		random_team_no = 2
	var create_reply : Dictionary = await api_client.create_village_room("PRIVATE_ROOM", random_team_no)
	if create_reply.get("ok", false) != true:
		_set_status_message("Could not create room right now.", Color("#ffb2b2"))
		is_busy_request = false
		return
	game_session.enter_waiting_circle_scene()


func _on_join_by_code_pressed():
	if is_busy_request:
		return
	var game_session : Node = _get_game_session()
	var api_client : BackendApiClient = _get_api_client()
	if game_session == null or api_client == null or not api_client.is_authenticated:
		show_login_page("Please log in to join a room.", Color("#ffb2b2"))
		return

	var entered_code : String = room_code_input.text.strip_edges().replace(" ", "").to_upper()
	if entered_code.length() < 4:
		_set_status_message("Enter the 6-letter room code from your host.", Color("#ffb2b2"))
		return

	is_busy_request = true
	_set_status_message("Joining circle...", Color("#fff2b2"))
	var join_reply : Dictionary = await api_client.join_village_room(entered_code, 0)
	if join_reply.get("ok", false) != true:
		_set_status_message(str(join_reply.get("message", "Room code not found.")), Color("#ffb2b2"))
		is_busy_request = false
		return
	game_session.enter_waiting_circle_scene()


func _on_free_explore_pressed():
	if is_busy_request:
		return
	is_busy_request = true
	var game_session : Node = _get_game_session()
	if game_session != null:
		game_session.enter_village_scene(false, false, "127.0.0.1")
