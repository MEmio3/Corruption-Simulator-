# File: godot_client/scripts/village_explore_hud.gd
# Purpose: Joyful cartoon Free-Explore HUD matching VillageMatchHud & LobbyStage3D 1-for-1:
#          1) Top-Left sunlit portrait medallion + skewed EXPLORE/FLY ribbon + live BDT wallet + area tag
#          2) Top-Right round cartoon Sky-Time dial (Morning / Afternoon / Sunset) + MENU [F2] button
#          3) Bottom-Left warm-cream NEXT SPOT [TAB] pill
#          4) Bottom-Right cartoon icon-tile dock (KEY V · FLY CAM + KEY H · GUIDE)
#          5) Optional toggleable [H] Controls Guide card + smooth feedback toasts
#          Automatically hides itself whenever a live 5-player / Demo match is active.
class_name VillageExploreHud
extends Control

const INK : Color            = Color("#241712")
const CREAM : Color          = Color("#fffaf0")
const CREAM_CARD : Color     = Color("#f5eee0")
const CREAM_LINE : Color     = Color("#dfd2bc")
const MUTED_INK : Color      = Color("#6b5c4f")

const ACCENT_GOLD : Color    = Color("#ff9e0c")
const ACCENT_GREEN : Color   = Color("#1ec76b")
const ACCENT_CYAN : Color    = Color("#00a8d8")
const ACCENT_CRIMSON : Color = Color("#ef3b53")
const ACCENT_PINK : Color    = Color("#ff2474")
const ACCENT_VIOLET : Color  = Color("#7c4dff")

const DISPLAY_FONT : Font    = preload("res://ui/fonts/LilitaOne.ttf")
const PORTRAIT_PATH : String = "res://ui/art/portraits/portrait_chairman.png"
const LEAVE_ICON : Texture2D = preload("res://ui/icons/leave.svg")

var face : SystemFont = SystemFont.new()
var bold : SystemFont = SystemFont.new()
var portrait_tex : Texture2D = null
var styles : Dictionary = {}

var player_node : Node3D = null
var fly_camera_node : Node = null
var lighting_node : Node = null
var ferry_node : Node = null

var guide_open : bool = false
var toast_text : String = ""
var toast_until_ms : int = 0
var menu_button : Button = null


func setup(player_ref : Node3D, fly_cam_ref : Node, lighting_ref : Node, ferry_ref : Node):
	player_node = player_ref
	fly_camera_node = fly_cam_ref
	lighting_node = lighting_ref
	ferry_node = ferry_ref


func _ready():
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	face.font_names = PackedStringArray(["Segoe UI", "Nirmala UI", "Noto Sans Bengali", "Arial"])
	face.font_weight = 500
	face.antialiasing = TextServer.FONT_ANTIALIASING_LCD
	bold.font_names = face.font_names
	bold.font_weight = 700
	bold.antialiasing = TextServer.FONT_ANTIALIASING_LCD

	if ResourceLoader.exists(PORTRAIT_PATH):
		portrait_tex = load(PORTRAIT_PATH) as Texture2D

	_build_menu_button()


func _build_menu_button():
	menu_button = Button.new()
	menu_button.name = "ExploreMenuButton"
	menu_button.focus_mode = Control.FOCUS_NONE
	menu_button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	menu_button.text = ""
	menu_button.size = Vector2(146.0, 50.0)
	menu_button.add_theme_stylebox_override("normal", _box(ACCENT_PINK, INK, 3, 6, 24, 5))
	menu_button.add_theme_stylebox_override("hover", _box(ACCENT_PINK.lightened(0.08), INK, 3, 7, 24, 7))
	menu_button.add_theme_stylebox_override("pressed", _box(ACCENT_PINK.darkened(0.08), INK, 3, 3, 24, 2))
	menu_button.pressed.connect(_on_menu_pressed)

	var center_box : CenterContainer = CenterContainer.new()
	center_box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	menu_button.add_child(center_box)

	var row : HBoxContainer = HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 8)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	center_box.add_child(row)

	var ic : TextureRect = TextureRect.new()
	ic.texture = LEAVE_ICON
	ic.custom_minimum_size = Vector2(19, 19)
	ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(ic)

	var lbl : Label = Label.new()
	lbl.text = "MENU"
	lbl.add_theme_font_override("font", DISPLAY_FONT)
	lbl.add_theme_font_size_override("font_size", 21)
	lbl.add_theme_color_override("font_color", Color.WHITE)
	lbl.add_theme_color_override("font_outline_color", INK)
	lbl.add_theme_constant_override("outline_size", 5)
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(lbl)

	var key_badge : Label = Label.new()
	key_badge.text = "F2"
	key_badge.add_theme_font_override("font", bold)
	key_badge.add_theme_font_size_override("font_size", 11)
	key_badge.add_theme_color_override("font_color", Color("#ffe3ec"))
	key_badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(key_badge)

	add_child(menu_button)


func _on_menu_pressed():
	var gs : Node = get_node_or_null("/root/GameSession")
	if gs != null and gs.has_method("return_to_main_menu"):
		gs.return_to_main_menu()


func show_toast(msg : String, duration_ms : int = 2300):
	toast_text = msg
	toast_until_ms = Time.get_ticks_msec() + duration_ms
	queue_redraw()


func toggle_guide():
	guide_open = not guide_open
	queue_redraw()


func _get_bool_prop(obj : Variant, prop : String, fallback : bool = false) -> bool:
	if obj == null or not is_instance_valid(obj):
		return fallback
	var v = obj.get(prop)
	return bool(v) if v != null else fallback


func _get_int_prop(obj : Variant, prop : String, fallback : int = 0) -> int:
	if obj == null or not is_instance_valid(obj):
		return fallback
	var v = obj.get(prop)
	return int(v) if v != null else fallback


func _is_match_active() -> bool:
	var gs : Node = get_node_or_null("/root/GameSession")
	if _get_bool_prop(gs, "is_active_match_session", false):
		return true
	if _get_bool_prop(player_node, "match_controls", false):
		return true
	return false


func _process(_delta : float):
	var in_match : bool = _is_match_active()
	visible = not in_match
	if in_match:
		return
	if ferry_node == null and get_tree().current_scene != null:
		ferry_node = get_tree().current_scene.find_child("VillageFerrySystem", true, false)
	if menu_button != null:
		menu_button.position = Vector2(size.x - 294.0, 56.0)
	queue_redraw()


func _box(bg : Color, border : Color = Color.TRANSPARENT, bw : int = 0, bevel : int = 0, rad : int = 14, sh : int = 0) -> StyleBoxFlat:
	var key : String = "%s|%s|%d|%d|%d|%d" % [bg.to_html(true), border.to_html(true), bw, bevel, rad, sh]
	if not styles.has(key):
		var sb : StyleBoxFlat = StyleBoxFlat.new()
		sb.bg_color = bg
		sb.border_color = border
		sb.set_border_width_all(bw)
		if bevel > bw:
			sb.border_width_bottom = bevel
		sb.set_corner_radius_all(rad)
		sb.anti_aliasing = true
		if sh > 0:
			sb.shadow_color = Color(0.08, 0.04, 0.02, 0.36)
			sb.shadow_size = sh
			sb.shadow_offset = Vector2(0, 4)
		styles[key] = sb
	return styles[key]


func _skew_box(bg : Color, border : Color, bw : int, bevel : int, rad : int, sh : int = 4, sk_x : float = -0.14) -> StyleBoxFlat:
	var key : String = "SK|%s|%s|%d|%d|%d|%d|%.2f" % [bg.to_html(true), border.to_html(true), bw, bevel, rad, sh, sk_x]
	if not styles.has(key):
		var sb : StyleBoxFlat = StyleBoxFlat.new()
		sb.bg_color = bg
		sb.border_color = border
		sb.set_border_width_all(bw)
		if bevel > bw:
			sb.border_width_bottom = bevel
		sb.set_corner_radius_all(rad)
		sb.skew = Vector2(sk_x, 0.0)
		sb.anti_aliasing = true
		if sh > 0:
			sb.shadow_color = Color(0.08, 0.04, 0.02, 0.38)
			sb.shadow_size = sh
			sb.shadow_offset = Vector2(0, 4)
		styles[key] = sb
	return styles[key]


func _draw_text_pop(
	font_res : Font,
	text_val : String,
	pos : Vector2,
	pts : int,
	col : Color,
	width : float = -1.0,
	align : HorizontalAlignment = HORIZONTAL_ALIGNMENT_LEFT,
	outline_px : int = 0,
	outline_col : Color = INK
):
	if text_val.is_empty():
		return
	var safe : String = text_val
	if font_res == DISPLAY_FONT:
		safe = safe.replace("·", "-").replace("•", "-")
	if outline_px > 0:
		draw_string_outline(font_res, pos, safe, align, width, pts, outline_px, outline_col)
	draw_string(font_res, pos, safe, align, width, pts, col)


func _format_bdt(amount : int) -> String:
	var s : String = str(absi(amount))
	var out : String = ""
	var count : int = 0
	for i in range(s.length() - 1, -1, -1):
		if count > 0 and count % 3 == 0:
			out = "," + out
		out = s[i] + out
		count += 1
	return ("-" + out) if amount < 0 else out


func _is_flying() -> bool:
	return _get_bool_prop(fly_camera_node, "is_inspector_active", false)


func _get_clean_area_name() -> String:
	if _is_flying() and fly_camera_node != null and is_instance_valid(fly_camera_node):
		var presets = fly_camera_node.get("zone_viewpoint_presets")
		var idx : int = _get_int_prop(fly_camera_node, "current_zone_preset_index", 0)
		if presets is Array and idx >= 0 and idx < presets.size():
			var raw_z : String = str((presets[idx] as Dictionary).get("zone_name", "Village Sky View"))
			return raw_z.split("(")[0].strip_edges()
		return "Village Sky View"
	if player_node != null and is_instance_valid(player_node) and player_node.has_method("get_live_village_area_name"):
		var raw_a : String = str(player_node.call("get_live_village_area_name"))
		return raw_a.split("(")[0].strip_edges()
	return "Village Plaza"


func _get_wallet_bdt() -> int:
	return _get_int_prop(ferry_node, "free_explore_wallet_bdt", 5000)


func _get_sky_phase() -> int:
	return _get_int_prop(lighting_node, "current_lighting_phase_number", 2)


func _get_quality_label() -> String:
	var tier : int = _get_int_prop(lighting_node, "current_quality_tier", 1)
	var names : Array = ["LOW", "MED", "HIGH"]
	return names[clampi(tier, 0, 2)]


func _draw():
	if _is_match_active():
		return
	_draw_top_left_explorer_card()
	_draw_top_right_sky_dial()
	_draw_top_right_fps_pill()
	_draw_bottom_left_spot_pill()
	_draw_bottom_right_dock()
	if guide_open:
		_draw_controls_guide_card()

	var now_ms : int = Time.get_ticks_msec()
	if now_ms < toast_until_ms and not toast_text.is_empty():
		var fade : float = clampf(float(toast_until_ms - now_ms) / 350.0, 0.0, 1.0)
		_draw_toast(size.x * 0.5, size.y - 154.0, toast_text, fade)


# ==============================================================================
# 1. TOP-LEFT: HERO BREAK-OUT PORTRAIT MEDALLION + EXPLORE RIBBON + WALLET + AREA
# ==============================================================================
func _draw_top_left_explorer_card():
	var flying : bool = _is_flying()
	var mode_col : Color = ACCENT_CYAN if flying else ACCENT_GREEN
	var mode_label : String = "FREE FLY" if flying else "EXPLORE"

	# 1. Top Skewed Mode Ribbon (exact VillageMatchHud geometry)
	var ribbon : Rect2 = Rect2(106.0, 22.0, 158.0, 30.0)
	draw_style_box(_skew_box(mode_col, INK, 3, 5, 11, 4, -0.16), ribbon)
	draw_style_box(_skew_box(Color(1.0, 1.0, 1.0, 0.24), Color.TRANSPARENT, 0, 0, 6, 0, -0.16), Rect2(ribbon.position + Vector2(18, 4), Vector2(ribbon.size.x - 28, 7)))
	_draw_text_pop(DISPLAY_FONT, mode_label, Vector2(ribbon.position.x + 28.0, ribbon.position.y + 22.0), 18, Color.WHITE, ribbon.size.x - 32.0, HORIZONTAL_ALIGNMENT_LEFT, 4)

	# 2. Main Skewed Warm-Cream Taka Wallet Plate (live synced with Ferry tickets!)
	var taka_plate : Rect2 = Rect2(96.0, 48.0, 232.0, 50.0)
	draw_style_box(_skew_box(CREAM, INK, 3, 7, 15, 6, -0.14), taka_plate)

	var coin_c : Vector2 = Vector2(142.0, 72.0)
	draw_circle(coin_c + Vector2(0, 2), 16.0, INK)
	draw_circle(coin_c, 16.0, INK)
	draw_circle(coin_c, 13.0, ACCENT_GOLD)
	draw_circle(coin_c, 9.5, Color("#ffd166"))
	draw_string(bold, coin_c + Vector2(-12.0, 6.0), "৳", HORIZONTAL_ALIGNMENT_CENTER, 24.0, 16, INK)

	var taka_num : String = _format_bdt(_get_wallet_bdt())
	_draw_text_pop(DISPLAY_FONT, taka_num, Vector2(166.0, 82.0), 30, INK, 114.0)
	var num_w : float = DISPLAY_FONT.get_string_size(taka_num, HORIZONTAL_ALIGNMENT_LEFT, -1, 30).x
	_draw_text_pop(bold, "BDT", Vector2(172.0 + minf(num_w, 108.0), 80.0), 13, MUTED_INK, 44.0)

	# 3. Clean Skewed Area Landmark Strip underneath (exact Heat-bar slot!)
	var area_name : String = _get_clean_area_name()
	var area_w : float = clampf(bold.get_string_size(area_name, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x + 42.0, 198.0, 300.0)
	var area_box : Rect2 = Rect2(114.0, 104.0, area_w, 26.0)
	draw_style_box(_skew_box(Color("#2d1f18"), INK, 2, 4, 9, 3, -0.14), area_box)
	# Warm gold location pin dot
	var pin_c : Vector2 = Vector2(area_box.position.x + 17.0, area_box.position.y + 12.0)
	draw_circle(pin_c, 5.0, ACCENT_GOLD)
	draw_circle(pin_c, 2.2, CREAM)
	_draw_text_pop(bold, area_name, Vector2(area_box.position.x + 28.0, area_box.position.y + 17.0), 13, CREAM, area_w - 36.0)

	# 4. HERO PORTRAIT MEDALLION WITH SUNBURST & BREAK-OUT BUST
	var pc : Vector2 = Vector2(76.0, 74.0)
	var r_outer : float = 54.0
	var r_inner : float = 44.0

	draw_circle(pc + Vector2(0, 6), r_outer, Color(0.08, 0.04, 0.02, 0.38))
	draw_circle(pc, r_outer, INK)
	draw_circle(pc, r_outer - 4.0, Color("#fff7dc"))
	draw_circle(pc, r_inner, mode_col.darkened(0.08))

	var ray_col : Color = mode_col.lightened(0.24)
	for ray_i in 8:
		var a0 : float = float(ray_i) * (TAU / 8.0) + 0.12
		var a1 : float = a0 + (TAU / 16.0)
		draw_colored_polygon(PackedVector2Array([
			pc,
			pc + Vector2(cos(a0), sin(a0)) * r_inner,
			pc + Vector2(cos(a1), sin(a1)) * r_inner,
		]), ray_col)

	if portrait_tex != null:
		draw_texture_rect(portrait_tex, Rect2(pc - Vector2(54.0, 64.0), Vector2(108.0, 108.0)), false)

	draw_arc(pc, r_inner + 3.0, 0.06 * PI, 0.94 * PI, 36, Color("#fff7dc"), 6.0, true)
	draw_arc(pc, r_outer - 1.5, 0.03 * PI, 0.97 * PI, 40, INK, 4.0, true)


# ==============================================================================
# 2. TOP-RIGHT: ROUND CARTOON SKY-TIME DIAL (MATCHES ALARM-CLOCK MEDALLION!)
# ==============================================================================
func _draw_top_right_sky_dial():
	var phase : int = _get_sky_phase()
	var c : Vector2 = Vector2(size.x - 82.0, 82.0)
	var outer_r : float = 52.0
	var ring_r : float = outer_r - 12.0

	var phase_name : String = "NOON"
	var ring_col : Color = ACCENT_GOLD
	var sun_col : Color = Color("#ffb703")
	var sky_tint : Color = Color("#fff3d6")
	var arc_frac : float = 0.66
	if phase == 1:
		phase_name = "MORN"
		ring_col = ACCENT_CYAN
		sun_col = Color("#ffd166")
		sky_tint = Color("#e8f7ff")
		arc_frac = 0.33
	elif phase == 3:
		phase_name = "DUSK"
		ring_col = ACCENT_CRIMSON
		sun_col = Color("#ff6b4a")
		sky_tint = Color("#ffe9e2")
		arc_frac = 1.0

	# Drop shadow + outer comic ink circle + warm cream face
	draw_circle(c + Vector2(0, 6), outer_r, Color(0.08, 0.04, 0.02, 0.35))
	draw_circle(c, outer_r, INK)
	draw_circle(c, outer_r - 4.0, CREAM)
	draw_circle(c, ring_r - 6.0, sky_tint)

	# Track + active sky-phase sweep ring
	draw_arc(c, ring_r, 0.0, TAU, 56, Color("#e6dcc8"), 9.0, true)
	var start_ang : float = -PI * 0.5
	var end_ang : float = start_ang + TAU * arc_frac
	draw_arc(c, ring_r, start_ang, end_ang, 48, ring_col, 9.0, true)
	var tip_pt : Vector2 = c + Vector2(cos(end_ang), sin(end_ang)) * ring_r
	draw_circle(tip_pt, 5.5, INK)
	draw_circle(tip_pt, 3.5, Color.WHITE)

	# Cartoon Sun glyph in upper center
	var sun_c : Vector2 = c + Vector2(0.0, -10.0)
	for i in 8:
		var ang : float = float(i) * (TAU / 8.0)
		draw_line(sun_c + Vector2(cos(ang), sin(ang)) * 11.5, sun_c + Vector2(cos(ang), sin(ang)) * 16.0, ring_col, 2.8, true)
	draw_circle(sun_c, 9.5, INK)
	draw_circle(sun_c, 7.5, sun_col)
	draw_circle(sun_c + Vector2(-2.2, -2.2), 2.4, Color(1.0, 1.0, 1.0, 0.65))

	# Clean phase title + 1·2·3 hint
	_draw_text_pop(DISPLAY_FONT, phase_name, Vector2(c.x - 36.0, c.y + 18.0), 17, INK, 72.0, HORIZONTAL_ALIGNMENT_CENTER)
	_draw_text_pop(bold, "1 · 2 · 3", Vector2(c.x - 32.0, c.y + 31.0), 9, MUTED_INK, 64.0, HORIZONTAL_ALIGNMENT_CENTER)


# Compact game-matched cartoon FPS + F3 Quality badge centered neatly beneath the top-right dial
func _draw_top_right_fps_pill():
	var fps_val : int = int(Engine.get_frames_per_second())
	var dot_col : Color = ACCENT_GREEN if fps_val >= 55 else (ACCENT_GOLD if fps_val >= 30 else ACCENT_CRIMSON)
	var qual : String = _get_quality_label()

	var pill_w : float = 132.0
	var pill_h : float = 34.0
	var rect : Rect2 = Rect2(size.x - 82.0 - pill_w * 0.5, 144.0, pill_w, pill_h)
	draw_style_box(_box(CREAM, INK, 3, 5, 13, 4), rect)

	# Glowing FPS health dot
	var dot_c : Vector2 = Vector2(rect.position.x + 15.0, rect.position.y + pill_h * 0.5 - 1.0)
	draw_circle(dot_c, 6.2, INK)
	draw_circle(dot_c, 4.5, dot_col)

	_draw_text_pop(DISPLAY_FONT, "%d FPS" % fps_val, Vector2(rect.position.x + 26.0, rect.position.y + 22.0), 16, INK, 68.0)

	# Compact quality badge (F3: LOW / MED / HIGH)
	var q_rect : Rect2 = Rect2(rect.position.x + pill_w - 42.0, rect.position.y + 6.0, 34.0, 20.0)
	draw_style_box(_box(CREAM_CARD, INK, 1, 2, 6), q_rect)
	_draw_text_pop(bold, qual, Vector2(q_rect.position.x, q_rect.position.y + 14.0), 9, MUTED_INK, q_rect.size.x, HORIZONTAL_ALIGNMENT_CENTER)


# ==============================================================================
# 3. BOTTOM-LEFT: WARM-CREAM SPOT TELEPORT PILL (MATCHES #1/5 SCORE PILL!)
# ==============================================================================
func _draw_bottom_left_spot_pill():
	var w : float = 248.0
	var x : float = 24.0
	var y : float = size.y - 76.0
	draw_style_box(_box(CREAM, INK, 3, 6, 16, 5), Rect2(x, y, w, 50.0))

	var badge : Rect2 = Rect2(x + 9.0, y + 9.0, 62.0, 30.0)
	draw_style_box(_box(ACCENT_GOLD, INK, 2, 3, 10), badge)
	_draw_text_pop(DISPLAY_FONT, "TAB", Vector2(badge.position.x, badge.position.y + 22.0), 17, Color.WHITE, badge.size.x, HORIZONTAL_ALIGNMENT_CENTER, 3)

	_draw_text_pop(bold, "NEXT SPOT", Vector2(x + 82.0, y + 30.0), 15, INK, 110.0)

	var cur_idx : int = 1
	var total_spots : int = 8
	if _is_flying() and fly_camera_node != null and is_instance_valid(fly_camera_node):
		cur_idx = _get_int_prop(fly_camera_node, "current_zone_preset_index", 0) + 1
		var zp = fly_camera_node.get("zone_viewpoint_presets")
		if zp is Array and zp.size() > 0:
			total_spots = zp.size()
	elif player_node != null and is_instance_valid(player_node):
		cur_idx = _get_int_prop(player_node, "current_walk_preset_index", 0) + 1
		var wp = player_node.get("walk_spawn_presets")
		if wp is Array and wp.size() > 0:
			total_spots = wp.size()
	_draw_text_pop(DISPLAY_FONT, "%d/%d" % [cur_idx, total_spots], Vector2(x + 178.0, y + 32.0), 19, MUTED_INK, 56.0, HORIZONTAL_ALIGNMENT_RIGHT)


# ==============================================================================
# 4. BOTTOM-RIGHT: CARTOON ACTION DOCK (MATCHES CARRYING + KEY P PHONE DOCK!)
# ==============================================================================
func _draw_bottom_right_dock():
	var dock_y : float = size.y - 84.0
	var right_x : float = size.x - 24.0

	# Right Card: KEY H · GUIDE
	var g_w : float = 152.0
	var g_rect : Rect2 = Rect2(right_x - g_w, dock_y, g_w, 58.0)
	draw_style_box(_box(CREAM, INK, 3, 6, 17, 5), g_rect)
	var g_tile : Rect2 = Rect2(g_rect.position + Vector2(9.0, 8.0), Vector2(38.0, 38.0))
	draw_style_box(_box(ACCENT_VIOLET if guide_open else ACCENT_GOLD, INK, 2, 3, 11), g_tile)
	_draw_text_pop(DISPLAY_FONT, "?", Vector2(g_tile.position.x, g_tile.position.y + 28.0), 26, Color.WHITE, g_tile.size.x, HORIZONTAL_ALIGNMENT_CENTER, 3)
	_draw_text_pop(bold, "KEY H", g_rect.position + Vector2(56.0, 22.0), 10, MUTED_INK, 86.0)
	_draw_text_pop(bold, "HIDE" if guide_open else "GUIDE", g_rect.position + Vector2(56.0, 43.0), 17, INK, 86.0)

	# Left Card: KEY V · FLY CAM / WALK
	var flying : bool = _is_flying()
	var v_w : float = 166.0
	var v_rect : Rect2 = Rect2(g_rect.position.x - v_w - 12.0, dock_y, v_w, 58.0)
	draw_style_box(_box(CREAM, INK, 3, 6, 17, 5), v_rect)
	var v_tile : Rect2 = Rect2(v_rect.position + Vector2(9.0, 8.0), Vector2(38.0, 38.0))
	draw_style_box(_box(ACCENT_GREEN if flying else ACCENT_CYAN, INK, 2, 3, 11), v_tile)
	_draw_mode_glyph(v_tile.position + v_tile.size * 0.5, flying)
	_draw_text_pop(bold, "KEY V", v_rect.position + Vector2(56.0, 22.0), 10, MUTED_INK, 100.0)
	_draw_text_pop(bold, "WALK" if flying else "FLY CAM", v_rect.position + Vector2(56.0, 43.0), 17, INK, 100.0)


func _draw_mode_glyph(at : Vector2, is_fly : bool):
	if is_fly:
		# Simple walking footsteps / shoe glyph
		draw_circle(at + Vector2(-4.0, -5.0), 4.2, Color.WHITE)
		draw_line(at + Vector2(-4.0, 0.0), at + Vector2(-4.0, 7.0), Color.WHITE, 3.2, true)
		draw_line(at + Vector2(-4.0, 7.0), at + Vector2(-8.0, 11.0), Color.WHITE, 2.8, true)
		draw_line(at + Vector2(-4.0, 7.0), at + Vector2(2.0, 11.0), Color.WHITE, 2.8, true)
		draw_line(at + Vector2(-4.0, 2.0), at + Vector2(3.0, 5.0), Color.WHITE, 2.6, true)
	else:
		# Crisp bird / soaring camera chevron wings
		draw_line(at + Vector2(-11.0, 2.0), at + Vector2(-3.0, -5.0), Color.WHITE, 3.2, true)
		draw_line(at + Vector2(-3.0, -5.0), at + Vector2(0.0, 1.0), Color.WHITE, 3.2, true)
		draw_line(at + Vector2(0.0, 1.0), at + Vector2(3.0, -5.0), Color.WHITE, 3.2, true)
		draw_line(at + Vector2(3.0, -5.0), at + Vector2(11.0, 2.0), Color.WHITE, 3.2, true)


# ==============================================================================
# 5. TOGGLEABLE [H] CARTOON CONTROLS GUIDE CARD (HIDDEN BY DEFAULT!)
# ==============================================================================
func _draw_controls_guide_card():
	var card_w : float = 330.0
	var rows : Array = [
		["WASD", "Move around village"],
		["SHIFT / SPACE", "Sprint & Jump"],
		["E", "Talk to villagers & Ride Ferry"],
		["TAB", "Hop to next village landmark"],
		["V", "Toggle Walk / Free-Fly camera"],
		["1 / 2 / 3", "Morning / Afternoon / Sunset"],
		["F3", "Graphics Quality (%s)" % _get_quality_label()],
		["ESC / F2", "Free Mouse / Return to Menu"],
	]
	var card_h : float = 56.0 + float(rows.size()) * 32.0 + 14.0
	var x : float = size.x - card_w - 24.0
	var y : float = size.y - 98.0 - card_h

	draw_style_box(_box(CREAM, INK, 3, 6, 18, 6), Rect2(x, y, card_w, card_h))
	draw_style_box(_box(ACCENT_GREEN, INK, 2, 3, 14), Rect2(x + 8.0, y + 8.0, card_w - 16.0, 36.0))
	_draw_text_pop(DISPLAY_FONT, "EXPLORE CONTROLS", Vector2(x + 20.0, y + 33.0), 19, Color.WHITE, card_w - 40.0, HORIZONTAL_ALIGNMENT_CENTER, 3)

	var ry : float = y + 58.0
	for r in rows:
		var key_rect : Rect2 = Rect2(x + 14.0, ry, 108.0, 24.0)
		draw_style_box(_box(CREAM_CARD, INK, 2, 3, 7), key_rect)
		_draw_text_pop(bold, str(r[0]), Vector2(key_rect.position.x, key_rect.position.y + 17.0), 11, INK, key_rect.size.x, HORIZONTAL_ALIGNMENT_CENTER)
		_draw_text_pop(face, str(r[1]), Vector2(x + 132.0, ry + 17.0), 13, INK, card_w - 146.0)
		ry += 32.0


func _draw_toast(cx : float, y : float, msg : String, alpha : float):
	var tw : float = clampf(bold.get_string_size(msg, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x + 44.0, 220.0, 560.0)
	var rect : Rect2 = Rect2(cx - tw * 0.5, y, tw, 40.0)
	var bg : Color = Color(CREAM.r, CREAM.g, CREAM.b, alpha)
	var br : Color = Color(INK.r, INK.g, INK.b, alpha)
	draw_style_box(_box(bg, br, 3, 5, 14, 4), rect)
	_draw_text_pop(bold, msg, Vector2(rect.position.x, rect.position.y + 25.0), 15, br, rect.size.x, HORIZONTAL_ALIGNMENT_CENTER)
