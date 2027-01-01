# File: godot_client/scripts/player_profile_screen.gd
# Purpose: Dedicated, playful, cartoon village-styled Player Profile & Interactive Match
#          History screen (PlayerProfile.tscn) matching MainMenu.tscn's joyful game vibe.
#          - Sunny village sky, drifting clouds, distant green horizon, river & bunting flags
#          - Friendly Player Name + inline Change Name with glossy MenuPopButton SAVE
#          - 4 vibrant 3D beveled game stat tiles (Matches Played, Win Rate, Best Position, Best Score)
#          - Interactive 2-column Match History: click ANY match on the left to immediately view
#            WHO YOU PLAYED WITH, each player's rank (#1-#5), role, and score on the right!
#          - Warm, inviting Empty State for new players with zero matches played yet.
# Rule: Never display raw SQL, table names, or corporate DB jargon inside the game UI.
class_name PlayerProfileScreen
extends Control

# Playful game palette (harmonized directly with MainMenuController!)
const INK_DARK : Color       = Color("#251638")
const INK_BODY : Color       = Color("#1e1b4b")
const INK_MUTED : Color      = Color("#5b657e")
const CREAM_BOARD : Color    = Color("#fffdf7")
const CREAM_CARD : Color     = Color("#f7f9fd")
const CREAM_BORDER : Color   = Color("#d9e2f1")

const COLOR_CYAN : Color     = Color("#00a8d8")
const COLOR_GREEN : Color    = Color("#1ec76b")
const COLOR_GOLD : Color     = Color("#ff9e0c")
const COLOR_VIOLET : Color   = Color("#7349df")
const COLOR_PINK : Color     = Color("#ff2474")
const COLOR_BLUE : Color     = Color("#2f7cf6")
const COLOR_BRONZE : Color   = Color("#d97706")
const COLOR_PLUM : Color     = Color("#6d5a9e")

const RAIL_X : float         = 200.0
const RAIL_WIDTH : float     = 1520.0
const STAGE_Y : float        = 378.0
const STAGE_HEIGHT : float   = 668.0
const LEFT_BOARD_W : float   = 824.0
const RIGHT_BOARD_X : float  = 1048.0
const RIGHT_BOARD_W : float  = 672.0

const MONTH_NAMES : Array[String] = [
	"", "Jan", "Feb", "Mar", "Apr", "May", "Jun",
	"Jul", "Aug", "Sep", "Oct", "Nov", "Dec"
]

var display_font : Font = null
var font_regular : SystemFont = null
var font_semibold : SystemFont = null
var font_bold : SystemFont = null

# Interactive UI references
var refresh_button : MenuPopButton = null
var avatar_initial_label : Label = null
var hero_name_label : Label = null
var hero_joined_label : Label = null
var display_name_input : LineEdit = null
var save_name_button : MenuPopButton = null
var save_feedback_label : Label = null

# 4 tactile game stat tile labels
var stat_matches_value : Label = null
var stat_matches_sub : Label = null
var stat_winrate_value : Label = null
var stat_winrate_sub : Label = null
var stat_best_pos_value : Label = null
var stat_best_pos_sub : Label = null
var stat_best_score_value : Label = null
var stat_best_score_sub : Label = null

# Stage containers (Empty State vs Populated 2-Column Match History + Participants)
var empty_state_board : Panel = null
var empty_title_label : Label = null
var empty_body_label : Label = null

var populated_stage : Control = null
var history_count_label : Label = null
var history_scroll : ScrollContainer = null
var history_list_vbox : VBoxContainer = null

var detail_banner_panel : Panel = null
var detail_banner_title : Label = null
var detail_banner_meta : Label = null
var detail_section_label : Label = null
var detail_players_vbox : VBoxContainer = null

# Cached state
var cached_profile : Dictionary = {}
var cached_stats : Dictionary = {}
var cached_history : Array = []
var selected_match_id : int = -1
var cached_participants_by_match : Dictionary = {}
var is_loading_profile : bool = false
var is_saving_name : bool = false


func _get_game_session() -> Node:
	return get_node_or_null("/root/GameSession")


func _get_api_client() -> BackendApiClient:
	var game_session : Node = _get_game_session()
	if game_session != null and game_session.api_client != null:
		return game_session.api_client as BackendApiClient
	return null


func _ready():
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	_init_fonts()
	_build_profile_scene()
	_load_profile_async()


func _unhandled_input(event : InputEvent):
	if event is InputEventKey:
		var key_ev : InputEventKey = event as InputEventKey
		if key_ev.pressed and not key_ev.echo and key_ev.keycode == KEY_ESCAPE:
			_on_back_pressed()


func _init_fonts():
	display_font = load("res://ui/fonts/LilitaOne.ttf") as Font
	var family_stack : PackedStringArray = PackedStringArray(["Segoe UI", "Inter", "Nunito", "Arial"])

	font_regular = SystemFont.new()
	font_regular.font_names = family_stack
	font_regular.font_weight = 500
	font_regular.antialiasing = TextServer.FONT_ANTIALIASING_LCD

	font_semibold = SystemFont.new()
	font_semibold.font_names = family_stack
	font_semibold.font_weight = 600
	font_semibold.antialiasing = TextServer.FONT_ANTIALIASING_LCD

	font_bold = SystemFont.new()
	font_bold.font_names = family_stack
	font_bold.font_weight = 800
	font_bold.antialiasing = TextServer.FONT_ANTIALIASING_LCD


func _make_cartoon_style(
	bg_color : Color,
	border_color : Color,
	border_px : int = 4,
	bottom_bevel_px : int = 8,
	radius_px : int = 22,
	shadow_px : int = 8,
	pad_x : float = 0.0,
	pad_y : float = 0.0
) -> StyleBoxFlat:
	var sb : StyleBoxFlat = StyleBoxFlat.new()
	sb.bg_color = bg_color
	sb.border_color = border_color
	sb.set_border_width_all(border_px)
	sb.border_width_bottom = bottom_bevel_px
	sb.set_corner_radius_all(radius_px)
	if shadow_px > 0:
		sb.shadow_color = Color(0.08, 0.05, 0.19, 0.34)
		sb.shadow_size = shadow_px
		sb.shadow_offset = Vector2(0, 6)
	if pad_x > 0.0:
		sb.content_margin_left = pad_x
		sb.content_margin_right = pad_x
	if pad_y > 0.0:
		sb.content_margin_top = pad_y
		sb.content_margin_bottom = pad_y
	return sb


func _create_label(
	text_value : String,
	pos_vec : Vector2,
	size_vec : Vector2,
	font_res : Font,
	font_size : int,
	text_color : Color,
	align_h : int = HORIZONTAL_ALIGNMENT_LEFT,
	outline_px : int = 0
) -> Label:
	var lbl : Label = Label.new()
	lbl.text = text_value
	lbl.position = pos_vec
	lbl.size = size_vec
	lbl.clip_text = true
	lbl.horizontal_alignment = align_h
	lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	if font_res != null:
		lbl.add_theme_font_override("font", font_res)
	lbl.add_theme_font_size_override("font_size", font_size)
	lbl.add_theme_color_override("font_color", text_color)
	if outline_px > 0:
		lbl.add_theme_color_override("font_outline_color", INK_DARK)
		lbl.add_theme_constant_override("outline_size", outline_px)
		lbl.add_theme_color_override("font_shadow_color", Color(0.09, 0.05, 0.22, 0.52))
		lbl.add_theme_constant_override("shadow_offset_x", 2)
		lbl.add_theme_constant_override("shadow_offset_y", 4)
	return lbl


func _add_pop_btn(
	parent_node : Node,
	caption : String,
	pos_vec : Vector2,
	size_vec : Vector2,
	fill_color : Color,
	font_pts : int,
	icon_key : String,
	callback : Callable,
	hero_pulse : bool = false
) -> MenuPopButton:
	var btn : MenuPopButton = MenuPopButton.new()
	parent_node.add_child(btn)
	btn.position = pos_vec
	btn.size = size_vec
	btn.setup_pop_button(caption, fill_color, display_font, font_pts, icon_key, hero_pulse, false)
	btn.pressed.connect(callback)
	return btn


func _create_pill_badge(caption : String, bg_col : Color, border_col : Color, text_col : Color, font_pts : int = 13) -> PanelContainer:
	var pill : PanelContainer = PanelContainer.new()
	pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pill.add_theme_stylebox_override("panel", _make_cartoon_style(bg_col, border_col, 2, 3, 12, 0, 12.0, 4.0))
	var lbl : Label = Label.new()
	lbl.text = caption
	lbl.add_theme_font_override("font", font_bold)
	lbl.add_theme_font_size_override("font_size", font_pts)
	lbl.add_theme_color_override("font_color", text_col)
	lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	pill.add_child(lbl)
	return pill


func _build_profile_scene():
	# 1. Lush painted Bangladesh village river panorama (matching MainMenu art style, zero logo/characters!)
	var bg_texture_rect : TextureRect = TextureRect.new()
	bg_texture_rect.name = "PaintedVillageBackdrop"
	bg_texture_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg_texture_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bg_texture_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg_texture_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	if ResourceLoader.exists("res://ui/art/profile_bg.png"):
		bg_texture_rect.texture = load("res://ui/art/profile_bg.png") as Texture2D
	add_child(bg_texture_rect)

	# Very subtle atmospheric tint so cream cartoon boards pop effortlessly over sunlit art
	var soft_scrim : ColorRect = ColorRect.new()
	soft_scrim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	soft_scrim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	soft_scrim.color = Color(0.06, 0.14, 0.28, 0.16)
	add_child(soft_scrim)

	# 2. Floating Top Bar (BACK + MY PROFILE + REFRESH)
	_add_pop_btn(self, "BACK", Vector2(RAIL_X, 30.0), Vector2(174.0, 58.0), COLOR_VIOLET, 24, "back", _on_back_pressed)

	add_child(_create_label(
		"MY PROFILE",
		Vector2(RAIL_X + 198.0, 28.0),
		Vector2(520.0, 62.0),
		display_font, 44, Color.WHITE, HORIZONTAL_ALIGNMENT_LEFT, 10
	))

	refresh_button = _add_pop_btn(
		self, "REFRESH",
		Vector2(RAIL_X + RAIL_WIDTH - 196.0, 30.0),
		Vector2(196.0, 58.0),
		COLOR_CYAN, 23, "refresh", _load_profile_async
	)

	# 3. Warm Friendly Player Card (Avatar + Display Name + Joined + Inline Change Name)
	var player_card : Panel = Panel.new()
	player_card.position = Vector2(RAIL_X, 108.0)
	player_card.size = Vector2(RAIL_WIDTH, 106.0)
	player_card.add_theme_stylebox_override("panel", _make_cartoon_style(CREAM_BOARD, INK_DARK, 4, 8, 22, 8))
	add_child(player_card)

	var avatar_badge : Panel = Panel.new()
	avatar_badge.position = Vector2(22.0, 17.0)
	avatar_badge.size = Vector2(68.0, 68.0)
	avatar_badge.add_theme_stylebox_override("panel", _make_cartoon_style(COLOR_GOLD, INK_DARK, 3, 6, 18, 4))
	player_card.add_child(avatar_badge)

	avatar_initial_label = _create_label("M", Vector2.ZERO, Vector2(68.0, 62.0), display_font, 36, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, 6)
	avatar_badge.add_child(avatar_initial_label)

	hero_name_label = _create_label(
		"Villager",
		Vector2(108.0, 14.0),
		Vector2(620.0, 46.0),
		display_font, 36, INK_DARK
	)
	player_card.add_child(hero_name_label)

	hero_joined_label = _create_label(
		"Member since —",
		Vector2(110.0, 60.0),
		Vector2(480.0, 28.0),
		font_semibold, 15, INK_MUTED
	)
	player_card.add_child(hero_joined_label)

	save_feedback_label = _create_label(
		"",
		Vector2(RAIL_WIDTH - 760.0, 34.0),
		Vector2(270.0, 34.0),
		font_bold, 15, COLOR_GREEN, HORIZONTAL_ALIGNMENT_RIGHT
	)
	player_card.add_child(save_feedback_label)

	display_name_input = LineEdit.new()
	display_name_input.position = Vector2(RAIL_WIDTH - 472.0, 24.0)
	display_name_input.size = Vector2(282.0, 54.0)
	display_name_input.placeholder_text = "Change your name..."
	display_name_input.max_length = 40
	display_name_input.add_theme_font_override("font", font_bold)
	display_name_input.add_theme_font_size_override("font_size", 17)
	display_name_input.add_theme_color_override("font_color", INK_BODY)
	display_name_input.add_theme_color_override("font_placeholder_color", Color("#94a3b8"))
	display_name_input.add_theme_stylebox_override("normal", _make_cartoon_style(Color("#f1f5fb"), Color("#b8c5dc"), 3, 4, 16, 0, 16.0, 6.0))
	display_name_input.add_theme_stylebox_override("focus", _make_cartoon_style(Color.WHITE, COLOR_CYAN, 3, 4, 16, 0, 16.0, 6.0))
	display_name_input.text_submitted.connect(_on_save_name_submitted)
	player_card.add_child(display_name_input)

	save_name_button = _add_pop_btn(
		player_card, "SAVE",
		Vector2(RAIL_WIDTH - 172.0, 22.0),
		Vector2(150.0, 56.0),
		COLOR_GREEN, 22, "check", _on_save_name_pressed
	)

	# 4. 4 Vibrant Tactile 3D Beveled Game Stat Tiles
	var tile_w : float = 362.0
	var tile_gap : float = 24.0
	var tile_specs : Array[Dictionary] = [
		{"title": "MATCHES PLAYED", "color": COLOR_CYAN,   "icon": "play",   "sub": "Village games played"},
		{"title": "WIN RATE",       "color": COLOR_GREEN,  "icon": "host",   "sub": "0 first-place wins"},
		{"title": "BEST POSITION",  "color": COLOR_GOLD,   "icon": "shield", "sub": "Out of 5 players"},
		{"title": "BEST SCORE",     "color": COLOR_VIOLET, "icon": "globe",  "sub": "Personal record"},
	]
	for i in range(tile_specs.size()):
		var spec : Dictionary = tile_specs[i]
		var tile_col : Color = spec["color"] as Color
		var tile_x : float = RAIL_X + i * (tile_w + tile_gap)
		var tile_panel : Panel = Panel.new()
		tile_panel.position = Vector2(tile_x, 232.0)
		tile_panel.size = Vector2(tile_w, 126.0)
		tile_panel.add_theme_stylebox_override("panel", _make_cartoon_style(tile_col, Color.WHITE, 4, 9, 22, 8))
		add_child(tile_panel)

		# Subtle glossy specular top highlight strip
		var gloss : Panel = Panel.new()
		gloss.mouse_filter = Control.MOUSE_FILTER_IGNORE
		gloss.position = Vector2(14.0, 10.0)
		gloss.size = Vector2(tile_w - 28.0, 26.0)
		gloss.add_theme_stylebox_override("panel", _make_cartoon_style(Color(1.0, 1.0, 1.0, 0.18), Color.TRANSPARENT, 0, 0, 12, 0))
		tile_panel.add_child(gloss)

		# Translucent circular icon medallion on the left
		var icon_circle : Panel = Panel.new()
		icon_circle.mouse_filter = Control.MOUSE_FILTER_IGNORE
		icon_circle.position = Vector2(20.0, 28.0)
		icon_circle.size = Vector2(66.0, 66.0)
		icon_circle.add_theme_stylebox_override("panel", _make_cartoon_style(Color(1.0, 1.0, 1.0, 0.22), Color(1.0, 1.0, 1.0, 0.55), 2, 3, 20, 0))
		tile_panel.add_child(icon_circle)

		var icon_path : String = "res://ui/icons/" + str(spec["icon"]) + ".svg"
		if ResourceLoader.exists(icon_path):
			var icon_tex : Texture2D = load(icon_path) as Texture2D
			if icon_tex != null:
				var icon_rect : TextureRect = TextureRect.new()
				icon_rect.texture = icon_tex
				icon_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
				icon_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
				icon_rect.position = Vector2(15.0, 15.0)
				icon_rect.size = Vector2(36.0, 36.0)
				icon_circle.add_child(icon_rect)

		tile_panel.add_child(_create_label(
			str(spec["title"]),
			Vector2(102.0, 16.0),
			Vector2(tile_w - 118.0, 22.0),
			font_bold, 13, Color.WHITE, HORIZONTAL_ALIGNMENT_LEFT, 2
		))

		var val_lbl : Label = _create_label(
			"—",
			Vector2(102.0, 38.0),
			Vector2(tile_w - 118.0, 48.0),
			display_font, 38, Color.WHITE, HORIZONTAL_ALIGNMENT_LEFT, 6
		)
		tile_panel.add_child(val_lbl)

		var sub_lbl : Label = _create_label(
			str(spec["sub"]),
			Vector2(102.0, 88.0),
			Vector2(tile_w - 118.0, 22.0),
			font_bold, 14, Color.WHITE, HORIZONTAL_ALIGNMENT_LEFT, 2
		)
		tile_panel.add_child(sub_lbl)

		if i == 0:
			stat_matches_value = val_lbl
			stat_matches_sub = sub_lbl
		elif i == 1:
			stat_winrate_value = val_lbl
			stat_winrate_sub = sub_lbl
		elif i == 2:
			stat_best_pos_value = val_lbl
			stat_best_pos_sub = sub_lbl
		elif i == 3:
			stat_best_score_value = val_lbl
			stat_best_score_sub = sub_lbl

	# 5A. Friendly Empty State Board (for new players with 0 matches!)
	_build_empty_state_board()

	# 5B. Interactive 2-Column Match History + Who You Played With Stage
	_build_populated_match_stage()


func _build_empty_state_board():
	empty_state_board = Panel.new()
	empty_state_board.position = Vector2(RAIL_X, STAGE_Y)
	empty_state_board.size = Vector2(RAIL_WIDTH, STAGE_HEIGHT)
	empty_state_board.add_theme_stylebox_override("panel", _make_cartoon_style(CREAM_BOARD, INK_DARK, 4, 9, 26, 10))
	empty_state_board.visible = true
	add_child(empty_state_board)

	# Soft warm sunlit top accent band
	var accent_band : Panel = Panel.new()
	accent_band.mouse_filter = Control.MOUSE_FILTER_IGNORE
	accent_band.position = Vector2(22.0, 18.0)
	accent_band.size = Vector2(RAIL_WIDTH - 44.0, 12.0)
	accent_band.add_theme_stylebox_override("panel", _make_cartoon_style(Color("#ffe29a"), Color.TRANSPARENT, 0, 0, 6, 0))
	empty_state_board.add_child(accent_band)

	# Cheerful golden crown medallion
	var crown_circle : Panel = Panel.new()
	crown_circle.position = Vector2((RAIL_WIDTH - 118.0) * 0.5, 118.0)
	crown_circle.size = Vector2(118.0, 118.0)
	crown_circle.add_theme_stylebox_override("panel", _make_cartoon_style(COLOR_GOLD, INK_DARK, 4, 8, 34, 6))
	empty_state_board.add_child(crown_circle)

	if ResourceLoader.exists("res://ui/icons/host.svg"):
		var crown_tex : Texture2D = load("res://ui/icons/host.svg") as Texture2D
		if crown_tex != null:
			var crown_rect : TextureRect = TextureRect.new()
			crown_rect.texture = crown_tex
			crown_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			crown_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			crown_rect.position = Vector2(27.0, 25.0)
			crown_rect.size = Vector2(64.0, 64.0)
			crown_circle.add_child(crown_rect)

	empty_title_label = _create_label(
		"No Matches Played Yet!",
		Vector2(200.0, 260.0),
		Vector2(RAIL_WIDTH - 400.0, 56.0),
		display_font, 42, INK_DARK, HORIZONTAL_ALIGNMENT_CENTER
	)
	empty_state_board.add_child(empty_title_label)

	empty_body_label = Label.new()
	empty_body_label.text = "Host a private room to share a code with your friends, or jump straight into a village match.\nEvery match you play will appear right here with your rank out of 5, your score, and everyone you played with!"
	empty_body_label.position = Vector2(310.0, 328.0)
	empty_body_label.size = Vector2(RAIL_WIDTH - 620.0, 110.0)
	empty_body_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	empty_body_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	empty_body_label.add_theme_font_override("font", font_semibold)
	empty_body_label.add_theme_font_size_override("font_size", 19)
	empty_body_label.add_theme_color_override("font_color", INK_MUTED)
	empty_state_board.add_child(empty_body_label)

	_add_pop_btn(
		empty_state_board, "PLAY A MATCH",
		Vector2((RAIL_WIDTH - 310.0) * 0.5, 464.0),
		Vector2(310.0, 72.0),
		COLOR_GOLD, 28, "play", _on_back_pressed, true
	)


func _build_populated_match_stage():
	populated_stage = Control.new()
	populated_stage.position = Vector2.ZERO
	populated_stage.size = Vector2(1920.0, 1080.0)
	populated_stage.visible = false
	add_child(populated_stage)

	# --- LEFT BOARD: MATCH HISTORY CARDS ---
	var left_board : Panel = Panel.new()
	left_board.position = Vector2(RAIL_X, STAGE_Y)
	left_board.size = Vector2(LEFT_BOARD_W, STAGE_HEIGHT)
	left_board.add_theme_stylebox_override("panel", _make_cartoon_style(CREAM_BOARD, INK_DARK, 4, 9, 24, 10))
	populated_stage.add_child(left_board)

	left_board.add_child(_create_label(
		"MATCH HISTORY",
		Vector2(26.0, 18.0),
		Vector2(250.0, 38.0),
		display_font, 28, INK_DARK
	))

	var count_pill : PanelContainer = _create_pill_badge("0 Matches", Color("#e0f4ff"), COLOR_CYAN, Color("#0369a1"), 13)
	count_pill.position = Vector2(238.0, 22.0)
	left_board.add_child(count_pill)
	history_count_label = count_pill.get_child(0) as Label

	left_board.add_child(_create_label(
		"Click any match to see who you played with →",
		Vector2(430.0, 22.0),
		Vector2(LEFT_BOARD_W - 456.0, 30.0),
		font_semibold, 14, INK_MUTED, HORIZONTAL_ALIGNMENT_RIGHT
	))

	var left_divider : ColorRect = ColorRect.new()
	left_divider.position = Vector2(22.0, 68.0)
	left_divider.size = Vector2(LEFT_BOARD_W - 44.0, 2.0)
	left_divider.color = Color("#e5ecf6")
	left_board.add_child(left_divider)

	# ScrollContainer snapped to EXACT 5 full cards (5 * 102 + 4 * 13 = 562px — zero sliced cards!)
	history_scroll = ScrollContainer.new()
	history_scroll.position = Vector2(22.0, 82.0)
	history_scroll.size = Vector2(LEFT_BOARD_W - 38.0, 562.0)
	history_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_style_light_scrollbar(history_scroll)
	left_board.add_child(history_scroll)

	var history_pad : MarginContainer = MarginContainer.new()
	history_pad.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	history_pad.add_theme_constant_override("margin_right", 14)
	history_scroll.add_child(history_pad)

	history_list_vbox = VBoxContainer.new()
	history_list_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	history_list_vbox.add_theme_constant_override("separation", 13)
	history_pad.add_child(history_list_vbox)

	# --- RIGHT BOARD: WHO YOU PLAYED WITH (CLICKED MATCH RECAP) ---
	var right_board : Panel = Panel.new()
	right_board.position = Vector2(RIGHT_BOARD_X, STAGE_Y)
	right_board.size = Vector2(RIGHT_BOARD_W, STAGE_HEIGHT)
	right_board.add_theme_stylebox_override("panel", _make_cartoon_style(CREAM_BOARD, INK_DARK, 4, 9, 24, 10))
	populated_stage.add_child(right_board)

	detail_banner_panel = Panel.new()
	detail_banner_panel.position = Vector2(18.0, 18.0)
	detail_banner_panel.size = Vector2(RIGHT_BOARD_W - 36.0, 114.0)
	detail_banner_panel.add_theme_stylebox_override("panel", _make_cartoon_style(COLOR_BLUE, INK_DARK, 3, 6, 18, 4))
	right_board.add_child(detail_banner_panel)

	var banner_gloss : Panel = Panel.new()
	banner_gloss.mouse_filter = Control.MOUSE_FILTER_IGNORE
	banner_gloss.position = Vector2(12.0, 8.0)
	banner_gloss.size = Vector2(RIGHT_BOARD_W - 60.0, 22.0)
	banner_gloss.add_theme_stylebox_override("panel", _make_cartoon_style(Color(1.0, 1.0, 1.0, 0.18), Color.TRANSPARENT, 0, 0, 10, 0))
	detail_banner_panel.add_child(banner_gloss)

	detail_banner_title = _create_label(
		"SELECT A MATCH",
		Vector2(22.0, 16.0),
		Vector2(RIGHT_BOARD_W - 80.0, 44.0),
		display_font, 32, Color.WHITE, HORIZONTAL_ALIGNMENT_LEFT, 6
	)
	detail_banner_panel.add_child(detail_banner_title)

	detail_banner_meta = _create_label(
		"Click any match on the left to view everyone's score",
		Vector2(24.0, 64.0),
		Vector2(RIGHT_BOARD_W - 84.0, 30.0),
		font_bold, 15, Color.WHITE, HORIZONTAL_ALIGNMENT_LEFT, 3
	)
	detail_banner_panel.add_child(detail_banner_meta)

	detail_section_label = _create_label(
		"WHO YOU PLAYED WITH",
		Vector2(24.0, 146.0),
		Vector2(RIGHT_BOARD_W - 48.0, 28.0),
		font_bold, 15, INK_MUTED
	)
	right_board.add_child(detail_section_label)

	var detail_scroll : ScrollContainer = ScrollContainer.new()
	detail_scroll.position = Vector2(18.0, 182.0)
	detail_scroll.size = Vector2(RIGHT_BOARD_W - 36.0, 464.0)
	detail_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_style_light_scrollbar(detail_scroll)
	right_board.add_child(detail_scroll)

	detail_players_vbox = VBoxContainer.new()
	detail_players_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	detail_players_vbox.add_theme_constant_override("separation", 10)
	detail_scroll.add_child(detail_players_vbox)


func _style_light_scrollbar(scroll_node : ScrollContainer):
	var vbar : VScrollBar = scroll_node.get_v_scroll_bar()
	if vbar == null:
		return
	vbar.custom_minimum_size = Vector2(10.0, 0.0)
	var track : StyleBoxFlat = StyleBoxFlat.new()
	track.bg_color = Color("#edf2f8")
	track.set_corner_radius_all(5)
	var grabber : StyleBoxFlat = StyleBoxFlat.new()
	grabber.bg_color = Color("#9dc4e4")
	grabber.set_corner_radius_all(5)
	var grabber_hi : StyleBoxFlat = StyleBoxFlat.new()
	grabber_hi.bg_color = COLOR_CYAN
	grabber_hi.set_corner_radius_all(5)
	vbar.add_theme_stylebox_override("scroll", track)
	vbar.add_theme_stylebox_override("grabber", grabber)
	vbar.add_theme_stylebox_override("grabber_highlight", grabber_hi)
	vbar.add_theme_stylebox_override("grabber_pressed", grabber_hi)


# ==============================================================================
# LIVE BACKEND FETCHING & RENDERING
# ==============================================================================
func _load_profile_async():
	if is_loading_profile:
		return
	var api_client : BackendApiClient = _get_api_client()
	if api_client == null or api_client.current_user_id <= 0:
		_render_offline_state("Please sign in first to see your profile and match history.")
		return

	is_loading_profile = true
	if refresh_button != null:
		refresh_button.update_pop_button_state("LOADING...", COLOR_CYAN, false, true)

	var profile_reply : Dictionary = await api_client.fetch_player_profile(api_client.current_user_id)
	if not is_instance_valid(self):
		return

	is_loading_profile = false
	if refresh_button != null:
		refresh_button.update_pop_button_state("REFRESH", COLOR_CYAN, false, false)

	if profile_reply.get("ok", false) != true:
		_render_offline_state(str(profile_reply.get("message", "Could not reach the game server right now.")))
		return

	cached_profile = profile_reply.get("profile", {}) as Dictionary
	cached_stats = profile_reply.get("stats", {}) as Dictionary
	cached_history = profile_reply.get("match_history", []) as Array
	cached_participants_by_match.clear()

	_apply_profile_and_stats()
	_rebuild_match_history_stage()


func _render_offline_state(notice_text : String):
	empty_state_board.visible = true
	populated_stage.visible = false
	if empty_title_label != null:
		empty_title_label.text = "Profile Offline"
	if empty_body_label != null:
		empty_body_label.text = notice_text


func _apply_profile_and_stats():
	var display_name : String = str(cached_profile.get("display_name", "Villager"))
	var joined_str : String = _format_friendly_month_year(str(cached_profile.get("created_at", "")))

	var initial_char : String = "V"
	if display_name.strip_edges().length() > 0:
		initial_char = display_name.strip_edges().substr(0, 1).to_upper()

	avatar_initial_label.text = initial_char
	hero_name_label.text = display_name
	hero_joined_label.text = ("Member since " + joined_str) if joined_str != "" else "Village Player"
	if display_name_input.text.strip_edges() == "":
		display_name_input.text = display_name

	var total_matches : int = int(cached_stats.get("total_matches", 0))
	var finished_matches : int = int(cached_stats.get("finished_matches", 0))
	var total_wins : int = int(cached_stats.get("total_wins", 0))
	var win_rate_pct : float = float(cached_stats.get("win_rate_pct", 0.0))
	var best_rank : int = int(cached_stats.get("best_rank", 0))
	var best_score : int = int(cached_stats.get("best_score", 0))

	stat_matches_value.text = str(total_matches)
	if total_matches == 0:
		stat_matches_sub.text = "No games played yet"
	elif finished_matches == total_matches:
		stat_matches_sub.text = str(finished_matches) + " finished"
	else:
		stat_matches_sub.text = str(finished_matches) + " finished"

	if finished_matches > 0:
		stat_winrate_value.text = str(int(round(win_rate_pct))) + "%"
		stat_winrate_sub.text = str(total_wins) + (" first-place win" if total_wins == 1 else " first-place wins")
	else:
		stat_winrate_value.text = "0%"
		stat_winrate_sub.text = "0 wins yet"

	if best_rank > 0:
		stat_best_pos_value.text = "#" + str(best_rank) + " / 5"
		stat_best_pos_sub.text = "Top finish in village"
	else:
		stat_best_pos_value.text = "—"
		stat_best_pos_sub.text = "Out of 5 players"

	if best_score > 0:
		stat_best_score_value.text = _format_bdt(best_score)
		stat_best_score_sub.text = "BDT personal best"
	else:
		stat_best_score_value.text = "—"
		stat_best_score_sub.text = "Personal record (BDT)"


func _rebuild_match_history_stage():
	if cached_history.is_empty():
		empty_state_board.visible = true
		populated_stage.visible = false
		empty_title_label.text = "No Matches Played Yet!"
		empty_body_label.text = "Host a private room to share a code with your friends, or jump straight into a village match.\nEvery match you play will appear right here with your rank out of 5, your score, and everyone you played with!"
		return

	empty_state_board.visible = false
	populated_stage.visible = true

	var match_count : int = cached_history.size()
	history_count_label.text = str(match_count) + (" Match" if match_count == 1 else " Matches")

	# Auto-select the most recent match if nothing is selected yet
	var found_selected : bool = false
	for i in range(cached_history.size()):
		if int((cached_history[i] as Dictionary).get("match_id", -1)) == selected_match_id:
			found_selected = true
			break
	if not found_selected:
		selected_match_id = int((cached_history[0] as Dictionary).get("match_id", -1))

	_render_match_cards()
	_load_selected_match_participants_async(selected_match_id)


func _render_match_cards():
	for child in history_list_vbox.get_children():
		child.queue_free()

	for i in range(cached_history.size()):
		var entry : Dictionary = cached_history[i] as Dictionary
		history_list_vbox.add_child(_build_clickable_match_card(entry))


func _build_clickable_match_card(entry : Dictionary) -> Button:
	var match_id : int = int(entry.get("match_id", 0))
	var status_str : String = str(entry.get("status", "LOBBY"))
	var final_rank : int = int(entry.get("final_rank", 0))
	var total_players : int = maxi(1, int(entry.get("total_players", 5)))
	var role_name : String = _shorten_role_name(str(entry.get("role_name", "Unassigned")))
	var final_score : int = int(entry.get("final_score", 0))
	var mode_friendly : String = "Public Match" if str(entry.get("mode", "")) == "PUBLIC_RANDOM" else "Friends Room"
	var date_friendly : String = _format_friendly_date_time(str(entry.get("started_at", "")))
	var is_selected : bool = (match_id == selected_match_id)

	var card_btn : Button = Button.new()
	card_btn.custom_minimum_size = Vector2(0.0, 102.0)
	card_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	card_btn.text = ""

	var base_bg : Color = Color("#fff9e6") if is_selected else CREAM_CARD
	var base_border : Color = COLOR_GOLD if is_selected else CREAM_BORDER
	var hover_bg : Color = Color("#fff4d1") if is_selected else Color("#eef5ff")
	var hover_border : Color = COLOR_GOLD if is_selected else COLOR_CYAN
	var border_w : int = 3 if is_selected else 2

	card_btn.add_theme_stylebox_override("normal", _make_cartoon_style(base_bg, base_border, border_w, border_w + 3, 18, 0))
	card_btn.add_theme_stylebox_override("hover", _make_cartoon_style(hover_bg, hover_border, 3, 6, 18, 0))
	card_btn.add_theme_stylebox_override("pressed", _make_cartoon_style(hover_bg, hover_border, 3, 3, 18, 0))
	card_btn.add_theme_stylebox_override("focus", _make_cartoon_style(base_bg, COLOR_GOLD, 3, 5, 18, 0))
	card_btn.pressed.connect(_on_match_card_clicked.bind(match_id))

	# Left colorful Position Medal
	var medal_col : Color = COLOR_PLUM
	var medal_top_text : String = "LIVE"
	var medal_sub_text : String = ""
	if status_str == "FINISHED" and final_rank > 0:
		medal_top_text = "#" + str(final_rank)
		medal_sub_text = "of " + str(total_players)
		if final_rank == 1:
			medal_col = COLOR_GOLD
		elif final_rank == 2:
			medal_col = COLOR_BLUE
		elif final_rank == 3:
			medal_col = COLOR_BRONZE
		else:
			medal_col = COLOR_PLUM
	elif status_str == "LOBBY":
		medal_col = COLOR_CYAN
		medal_top_text = "LOBBY"
	elif status_str == "IN_PROGRESS":
		medal_col = COLOR_GREEN
		medal_top_text = "LIVE"
	else:
		medal_col = Color("#94a3b8")
		medal_top_text = "ENDED"

	var medal_box : Panel = Panel.new()
	medal_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	medal_box.position = Vector2(14.0, 14.0)
	medal_box.size = Vector2(88.0, 72.0)
	medal_box.add_theme_stylebox_override("panel", _make_cartoon_style(medal_col, INK_DARK, 3, 5, 16, 0))
	card_btn.add_child(medal_box)

	if medal_sub_text != "":
		medal_box.add_child(_create_label(medal_top_text, Vector2(0.0, 6.0), Vector2(88.0, 38.0), display_font, 28, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, 5))
		medal_box.add_child(_create_label(medal_sub_text, Vector2(0.0, 42.0), Vector2(88.0, 20.0), font_bold, 12, Color(1.0, 1.0, 1.0, 0.92), HORIZONTAL_ALIGNMENT_CENTER))
	else:
		medal_box.add_child(_create_label(medal_top_text, Vector2(0.0, 12.0), Vector2(88.0, 44.0), display_font, 20, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, 4))

	# Middle friendly story headline + players/date subline
	var headline : String = ""
	if status_str == "FINISHED" and final_rank == 1:
		headline = "1st Place Victory!  •  " + role_name
	elif status_str == "FINISHED" and final_rank > 1:
		headline = _ordinal_text(final_rank) + " Place  •  " + role_name
	elif status_str == "IN_PROGRESS":
		headline = "Match In Progress  •  " + role_name
	else:
		headline = "Waiting Room  •  " + role_name

	var others_count : int = maxi(0, total_players - 1)
	var players_phrase : String = ("With " + str(others_count) + (" other player" if others_count == 1 else " other players")) if others_count > 0 else "Solo room"
	var subline : String = players_phrase + "  •  " + mode_friendly
	if date_friendly != "":
		subline += "  •  " + date_friendly

	var hl_lbl : Label = _create_label(headline, Vector2(118.0, 18.0), Vector2(422.0, 32.0), font_bold, 18, INK_BODY)
	hl_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card_btn.add_child(hl_lbl)

	var sub_lbl : Label = _create_label(subline, Vector2(118.0, 52.0), Vector2(422.0, 26.0), font_semibold, 14, INK_MUTED)
	sub_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card_btn.add_child(sub_lbl)

	# Right Score + Interactive prompt
	var score_str : String = "In Lobby"
	if status_str == "FINISHED":
		score_str = _format_bdt(final_score) + " BDT"
	elif status_str == "IN_PROGRESS":
		score_str = "In Progress"
	elif status_str == "ABORTED":
		score_str = "Ended"
	var score_col : Color = Color("#c96f00") if (status_str == "FINISHED" and final_rank == 1) else (INK_BODY if status_str == "FINISHED" else INK_MUTED)
	var score_lbl : Label = _create_label(score_str, Vector2(540.0, 18.0), Vector2(190.0, 32.0), font_bold, 19, score_col, HORIZONTAL_ALIGNMENT_RIGHT)
	score_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card_btn.add_child(score_lbl)

	var cta_text : String = "Showing Players ›" if is_selected else "View Players ›"
	var cta_col : Color = Color("#c96f00") if is_selected else COLOR_CYAN
	var cta_lbl : Label = _create_label(cta_text, Vector2(540.0, 52.0), Vector2(190.0, 26.0), font_bold, 13, cta_col, HORIZONTAL_ALIGNMENT_RIGHT)
	cta_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card_btn.add_child(cta_lbl)

	return card_btn


func _on_match_card_clicked(match_id : int):
	if match_id <= 0:
		return
	selected_match_id = match_id
	_render_match_cards()
	_load_selected_match_participants_async(match_id)


func _load_selected_match_participants_async(match_id : int):
	if match_id <= 0:
		return

	# Find the clicked match metadata from cached_history to update the top banner immediately
	var clicked_match : Dictionary = {}
	for i in range(cached_history.size()):
		var candidate : Dictionary = cached_history[i] as Dictionary
		if int(candidate.get("match_id", -1)) == match_id:
			clicked_match = candidate
			break
	_update_detail_banner(clicked_match)

	if cached_participants_by_match.has(match_id):
		_render_participant_cards(cached_participants_by_match[match_id] as Array, str(clicked_match.get("status", "FINISHED")))
		return

	for child in detail_players_vbox.get_children():
		child.queue_free()
	var loading_lbl : Label = _create_label("Loading players in this match...", Vector2.ZERO, Vector2(600.0, 64.0), font_semibold, 16, INK_MUTED, HORIZONTAL_ALIGNMENT_CENTER)
	loading_lbl.custom_minimum_size = Vector2(0.0, 64.0)
	detail_players_vbox.add_child(loading_lbl)

	var api_client : BackendApiClient = _get_api_client()
	if api_client == null:
		return

	var recap_reply : Dictionary = await api_client.fetch_match_participants(match_id)
	if not is_instance_valid(self):
		return
	# Ignore stale responses if the player clicked a different match meanwhile
	if match_id != selected_match_id:
		return

	if recap_reply.get("ok", false) != true:
		for child in detail_players_vbox.get_children():
			child.queue_free()
		var err_lbl : Label = _create_label("Could not load players for this match.", Vector2.ZERO, Vector2(600.0, 64.0), font_semibold, 15, COLOR_PINK, HORIZONTAL_ALIGNMENT_CENTER)
		err_lbl.custom_minimum_size = Vector2(0.0, 64.0)
		detail_players_vbox.add_child(err_lbl)
		return

	var participants : Array = recap_reply.get("participants", []) as Array
	cached_participants_by_match[match_id] = participants
	_render_participant_cards(participants, str(clicked_match.get("status", "FINISHED")))


func _update_detail_banner(match_entry : Dictionary):
	var status_str : String = str(match_entry.get("status", "LOBBY"))
	var final_rank : int = int(match_entry.get("final_rank", 0))
	var total_players : int = maxi(1, int(match_entry.get("total_players", 5)))
	var mode_friendly : String = "Public Match" if str(match_entry.get("mode", "")) == "PUBLIC_RANDOM" else "Friends Room"
	var join_code : String = str(match_entry.get("join_code", ""))
	var date_friendly : String = _format_friendly_date_time(str(match_entry.get("started_at", "")))

	var banner_col : Color = COLOR_BLUE
	var title_text : String = "MATCH RECAP"
	if status_str == "FINISHED" and final_rank == 1:
		banner_col = COLOR_GOLD
		title_text = "1ST PLACE VICTORY!"
	elif status_str == "FINISHED" and final_rank > 1:
		banner_col = COLOR_BLUE
		title_text = "FINISHED #" + str(final_rank) + " OUT OF " + str(total_players)
	elif status_str == "IN_PROGRESS":
		banner_col = COLOR_GREEN
		title_text = "MATCH IN PROGRESS"
	else:
		banner_col = COLOR_CYAN
		title_text = "WAITING ROOM"

	detail_banner_panel.add_theme_stylebox_override("panel", _make_cartoon_style(banner_col, INK_DARK, 3, 6, 18, 4))
	detail_banner_title.text = title_text

	var meta_parts : Array[String] = [mode_friendly]
	if join_code != "":
		meta_parts.append("Room " + join_code)
	if date_friendly != "":
		meta_parts.append(date_friendly)
	detail_banner_meta.text = "  •  ".join(meta_parts)


func _render_participant_cards(participants : Array, match_status : String):
	for child in detail_players_vbox.get_children():
		child.queue_free()

	var p_count : int = participants.size()
	detail_section_label.text = "WHO YOU PLAYED WITH  •  " + str(p_count) + (" PLAYER" if p_count == 1 else " PLAYERS")

	if participants.is_empty():
		var none_lbl : Label = _create_label("No players recorded in this room yet.", Vector2.ZERO, Vector2(600.0, 64.0), font_semibold, 15, INK_MUTED, HORIZONTAL_ALIGNMENT_CENTER)
		none_lbl.custom_minimum_size = Vector2(0.0, 64.0)
		detail_players_vbox.add_child(none_lbl)
		return

	var api_client : BackendApiClient = _get_api_client()
	var my_user_id : int = api_client.current_user_id if api_client != null else -1

	for i in range(participants.size()):
		var p : Dictionary = participants[i] as Dictionary
		var p_uid : int = int(p.get("user_id", -1))
		var is_me : bool = (p_uid == my_user_id)
		var p_rank : int = int(p.get("final_rank", 0))
		var p_score : int = int(p.get("final_score", 0))
		var p_name : String = str(p.get("display_name", "Player"))
		var p_role : String = _shorten_role_name(str(p.get("role_name", "Unassigned")))
		var is_winner : bool = bool(p.get("is_winner", false))

		var card : Panel = Panel.new()
		card.custom_minimum_size = Vector2(0.0, 84.0)
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var card_bg : Color = Color("#ecfdf5") if is_me else CREAM_CARD
		var card_border : Color = COLOR_GREEN if is_me else CREAM_BORDER
		card.add_theme_stylebox_override("panel", _make_cartoon_style(card_bg, card_border, 3 if is_me else 2, 5 if is_me else 4, 16, 0))
		detail_players_vbox.add_child(card)

		# Rank Medal
		var rank_display : String = ("#" + str(p_rank)) if (match_status == "FINISHED" and p_rank > 0) else str(i + 1)
		var rank_col : Color = COLOR_PLUM
		if match_status == "FINISHED":
			if p_rank == 1:
				rank_col = COLOR_GOLD
			elif p_rank == 2:
				rank_col = COLOR_BLUE
			elif p_rank == 3:
				rank_col = COLOR_BRONZE
		else:
			rank_col = COLOR_CYAN

		var rank_box : Panel = Panel.new()
		rank_box.position = Vector2(14.0, 15.0)
		rank_box.size = Vector2(54.0, 52.0)
		rank_box.add_theme_stylebox_override("panel", _make_cartoon_style(rank_col, INK_DARK, 2, 4, 14, 0))
		card.add_child(rank_box)
		rank_box.add_child(_create_label(rank_display, Vector2.ZERO, Vector2(54.0, 48.0), display_font, 22, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, 4))

		# Player Name + YOU / WINNER chips
		var name_row : HBoxContainer = HBoxContainer.new()
		name_row.position = Vector2(82.0, 12.0)
		name_row.size = Vector2(360.0, 30.0)
		name_row.add_theme_constant_override("separation", 8)
		card.add_child(name_row)

		var name_lbl : Label = Label.new()
		name_lbl.text = p_name
		name_lbl.add_theme_font_override("font", font_bold)
		name_lbl.add_theme_font_size_override("font_size", 18)
		name_lbl.add_theme_color_override("font_color", INK_BODY)
		name_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		name_row.add_child(name_lbl)

		if is_me:
			name_row.add_child(_create_pill_badge("YOU", COLOR_GREEN, Color("#128a48"), Color.WHITE, 11))
		if is_winner:
			name_row.add_child(_create_pill_badge("WINNER", Color("#fff3c4"), COLOR_GOLD, Color("#a15200"), 11))

		# Role colored pill
		var role_colors : Array[Color] = _role_badge_colors(p_role)
		var role_pill : PanelContainer = _create_pill_badge(p_role, role_colors[0], role_colors[1], role_colors[2], 12)
		role_pill.position = Vector2(82.0, 46.0)
		card.add_child(role_pill)

		# Right Score — privacy boundary: player sees their OWN exact BDT score; rivals' private BDT stays Admin-only!
		var score_text : String = "—"
		var sub_text : String = "Not finished"
		var score_col : Color = INK_MUTED
		if match_status == "FINISHED":
			if is_me:
				score_text = _format_bdt(p_score) + " BDT"
				sub_text = "Your Final Score"
				score_col = Color("#c96f00") if is_winner else INK_BODY
			else:
				score_text = "Private"
				sub_text = "Admin audit only"
				score_col = INK_MUTED
		card.add_child(_create_label(score_text, Vector2(442.0, 14.0), Vector2(174.0, 30.0), font_bold, 19, score_col, HORIZONTAL_ALIGNMENT_RIGHT))
		card.add_child(_create_label(
			sub_text,
			Vector2(442.0, 46.0), Vector2(174.0, 22.0), font_semibold, 12, INK_MUTED, HORIZONTAL_ALIGNMENT_RIGHT
		))


# ==============================================================================
# ACTIONS (SAVE DISPLAY NAME + BACK TO MENU)
# ==============================================================================
func _on_save_name_submitted(_submitted_text : String):
	_on_save_name_pressed()


func _on_save_name_pressed():
	if is_saving_name:
		return
	var new_name : String = display_name_input.text.strip_edges()
	if new_name.length() < 2 or new_name.length() > 40:
		save_feedback_label.text = "Use 2 to 40 characters."
		save_feedback_label.add_theme_color_override("font_color", COLOR_PINK)
		return

	var api_client : BackendApiClient = _get_api_client()
	if api_client == null:
		return

	is_saving_name = true
	save_name_button.update_pop_button_state("SAVING...", COLOR_GREEN, false, true)
	save_feedback_label.text = "Saving..."
	save_feedback_label.add_theme_color_override("font_color", INK_MUTED)

	var save_reply : Dictionary = await api_client.update_player_display_name(new_name)
	if not is_instance_valid(self):
		return

	is_saving_name = false
	save_name_button.update_pop_button_state("SAVE", COLOR_GREEN, false, false)

	if save_reply.get("ok", false) != true:
		save_feedback_label.text = str(save_reply.get("message", "Could not save name."))
		save_feedback_label.add_theme_color_override("font_color", COLOR_PINK)
		return

	cached_profile = save_reply.get("profile", cached_profile) as Dictionary
	cached_stats = save_reply.get("stats", cached_stats) as Dictionary
	cached_history = save_reply.get("match_history", cached_history) as Array
	cached_participants_by_match.clear()
	_apply_profile_and_stats()
	_rebuild_match_history_stage()

	save_feedback_label.text = "Name saved!"
	save_feedback_label.add_theme_color_override("font_color", Color("#128a48"))


func _on_back_pressed():
	var game_session : Node = _get_game_session()
	if game_session != null:
		game_session.return_to_main_menu()


# ==============================================================================
# FRIENDLY FORMATTING HELPERS
# ==============================================================================
func _format_bdt(amount_val : int) -> String:
	var s : String = str(abs(amount_val))
	var out : String = ""
	var count : int = 0
	for idx in range(s.length() - 1, -1, -1):
		if count > 0 and count % 3 == 0:
			out = "," + out
		out = s[idx] + out
		count += 1
	if amount_val < 0:
		out = "-" + out
	return out


func _ordinal_text(n : int) -> String:
	if n == 1:
		return "1st"
	if n == 2:
		return "2nd"
	if n == 3:
		return "3rd"
	return str(n) + "th"


func _shorten_role_name(raw_role : String) -> String:
	if raw_role.begins_with("Police Officer"):
		return "Police Officer"
	if raw_role.begins_with("Politician"):
		return "Politician"
	return raw_role


func _role_badge_colors(role_label : String) -> Array[Color]:
	if role_label.contains("Wholesaler"):
		return [Color("#fff0db"), Color("#f59e0b"), Color("#9a3412")]
	if role_label.contains("Construction"):
		return [Color("#fef9c3"), Color("#eab308"), Color("#854d0e")]
	if role_label.contains("Police"):
		return [Color("#e0f2fe"), Color("#0284c7"), Color("#075985")]
	if role_label.contains("Reporter"):
		return [Color("#fce7f3"), Color("#ec4899"), Color("#9d174d")]
	if role_label.contains("Politician"):
		return [Color("#ede9fe"), Color("#8b5cf6"), Color("#5b21b6")]
	return [Color("#f1f5f9"), Color("#cbd5e1"), Color("#475569")]


func _format_friendly_month_year(ts : String) -> String:
	var parts : PackedStringArray = ts.split(" ")[0].split("-")
	if parts.size() < 2:
		return ""
	var year_str : String = parts[0]
	var m_idx : int = clampi(int(parts[1]), 1, 12)
	return MONTH_NAMES[m_idx] + " " + year_str


func _format_friendly_date_time(ts : String) -> String:
	var tokens : PackedStringArray = ts.split(" ")
	if tokens.is_empty():
		return ""
	var date_parts : PackedStringArray = tokens[0].split("-")
	if date_parts.size() < 3:
		return ts
	var m_idx : int = clampi(int(date_parts[1]), 1, 12)
	var day_num : int = int(date_parts[2])
	var time_part : String = tokens[1] if tokens.size() > 1 else ""
	if time_part != "":
		return MONTH_NAMES[m_idx] + " " + str(day_num) + ", " + time_part
	return MONTH_NAMES[m_idx] + " " + str(day_num)
