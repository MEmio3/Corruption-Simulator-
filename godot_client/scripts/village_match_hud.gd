# File: godot_client/scripts/village_match_hud.gd
# Purpose: Eye-catching cartoon village HUD featuring:
#          1) Top-Left real 3D Clay Character Portrait medallion + warm cream comic Taka ribbon
#          2) Top-Right Round Circular Alarm-Clock Timer (sweeping radial arc + shaking twin bells!)
#          3) Compact Top-Center Live Individual Rank pill (#1/5 + personal score — no team quota!)
#          4) Tall authentic 19.5:9 (316x618) modern in-game Smartphone with live status bar,
#             Dynamic Island, real sender clay portrait card, and lower thumb-zone pill buttons
#          5) Warm cartoon End-of-Match ranking board matching PlayerProfile.tscn
extends Control

signal action_selected(action : String)

# Exported palette constants referenced by village_match.gd (keep exact names!)
const GOLD : Color         = Color("#ffb703")
const GREEN : Color        = Color("#1ec76b")
const RED : Color          = Color("#ff3b5c")

# Joyful Cartoon Village palette (warm cream + comic espresso ink — ZERO navy blue!)
const INK : Color          = Color("#241712")
const CREAM : Color        = Color("#fffaf0")
const CREAM_CARD : Color   = Color("#f5eee0")
const CREAM_LINE : Color   = Color("#dfd2bc")
const MUTED_INK : Color    = Color("#6b5c4f")

const ACCENT_GOLD : Color   = Color("#ff9e0c")
const ACCENT_GREEN : Color  = Color("#1ec76b")
const ACCENT_CYAN : Color   = Color("#00a8d8")
const ACCENT_AMBER : Color  = Color("#f59e0b")
const ACCENT_CRIMSON : Color = Color("#ef3b53")
const ACCENT_VIOLET : Color = Color("#7c4dff")

# Tall Modern Smartphone OS Palette (sleek titanium shell + rich twilight-teal OS wallpaper)
const PHONE_SHELL : Color   = Color("#18191e")
const PHONE_RIM : Color     = Color("#414552")
const PHONE_BG_TOP : Color  = Color("#0f252c")
const PHONE_BG_BOT : Color  = Color("#171b24")
const PHONE_GLASS : Color   = Color(1.0, 1.0, 1.0, 0.09)
const PHONE_GLASS_B : Color = Color(1.0, 1.0, 1.0, 0.17)
const PHONE_TEXT : Color    = Color("#f8fafc")
const PHONE_SUB : Color     = Color("#a8bec7")

const USER_ICON = preload("res://ui/icons/user.svg")
const SHIELD_ICON = preload("res://ui/icons/shield.svg")
const CLOCK_ICON = preload("res://ui/icons/clock.svg")
const DISPLAY_FONT : Font = preload("res://ui/fonts/LilitaOne.ttf")
const PHONE_ICONS : Dictionary = {
	"check": preload("res://ui/icons/check.svg"),
	"lock": preload("res://ui/icons/lock.svg"),
	"back": preload("res://ui/icons/back.svg"),
	"leave": preload("res://ui/icons/leave.svg"),
	"shield": SHIELD_ICON,
}
const PORTRAIT_PATHS : Dictionary = {
	"police": "res://ui/art/portraits/portrait_police.png",
	"wholesaler": "res://ui/art/portraits/portrait_wholesaler.png",
	"builder": "res://ui/art/portraits/portrait_builder.png",
	"chairman": "res://ui/art/portraits/portrait_chairman.png",
	"reporter": "res://ui/art/portraits/portrait_reporter.png",
}
const ITEM_NAMES : Dictionary = {
	"bamboo": "Bamboo",
	"steel": "Steel Rod",
	"credit": "Credit Steel",
	"magnet": "Magnet",
	"voucher": "Fake Voucher",
	"cash": "চাঁদা Cash",
	"camera": "Press Camera",
	"taser": "Yellow Taser",
	"pistol": "Service Pistol",
}
const CONTRABAND_ITEMS : Array[String] = ["bamboo", "magnet", "voucher", "cash"]

var face : SystemFont = SystemFont.new()
var bold : SystemFont = SystemFont.new()
var portraits : Dictionary = {}
var live : Dictionary = {}
var cycle : Dictionary = {}
var me : Dictionary = {}
var seats : Dictionary = {}
var now : float = 0.0
var phone_open : bool = false
var grant_modal_open : bool = false
var audit_modal_open : bool = false
var grant_stage : int = 1
var skim_pct : int = 20
var skim_slider : HSlider = null
var finished : bool = false
var tools : Array[Button] = []
var phone_actions : Array = []
var phone_title : String = ""
var phone_detail : String = ""
var hint : String = ""
var warning : String = ""
var tool : String = ""
var prompt : String = ""
var looking : bool = false
var snitch_mode : bool = false
var distance_label : String = ""
var hunted : bool = false
var escape_left : float = 0.0
var chanda_hold_ratio : float = 0.0
var hold_label : String = "HOLD E  ·  COLLECTING চাঁদা"
var hold_duration : float = 3.5
var guides : Array = []
var _guide_edge_y : Dictionary = {}
var _last_delta : float = 0.016
var eye : Camera3D
var note : String = ""
var note_until : int = 0
var flash_until : int = 0
var styles : Dictionary = {}


func _ready():
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	process_priority = 100
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	face.font_names = PackedStringArray(["Segoe UI", "Nirmala UI", "Noto Sans Bengali", "Arial"])
	face.font_weight = 500
	face.antialiasing = TextServer.FONT_ANTIALIASING_LCD
	bold.font_names = face.font_names
	bold.font_weight = 700
	bold.antialiasing = TextServer.FONT_ANTIALIASING_LCD

	for k in PORTRAIT_PATHS.keys():
		var p_path : String = str(PORTRAIT_PATHS[k])
		if ResourceLoader.exists(p_path):
			portraits[k] = load(p_path) as Texture2D

	for index in 4:
		var button : Button = Button.new()
		button.flat = false
		button.focus_mode = Control.FOCUS_NONE
		button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		button.size = Vector2(272, 50)
		button.text = ""
		button.pressed.connect(press_action.bind(index))
		button.visible = false

		var center_box : CenterContainer = CenterContainer.new()
		center_box.name = "BtnCenter"
		center_box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		center_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
		button.add_child(center_box)

		var row_box : HBoxContainer = HBoxContainer.new()
		row_box.name = "BtnRow"
		row_box.alignment = BoxContainer.ALIGNMENT_CENTER
		row_box.add_theme_constant_override("separation", 9)
		row_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
		center_box.add_child(row_box)

		var icon_rect : TextureRect = TextureRect.new()
		icon_rect.name = "BtnIcon"
		icon_rect.custom_minimum_size = Vector2(19, 19)
		icon_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row_box.add_child(icon_rect)

		var cap_lbl : Label = Label.new()
		cap_lbl.name = "BtnLabel"
		cap_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		cap_lbl.add_theme_color_override("font_color", Color.WHITE)
		cap_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row_box.add_child(cap_lbl)

		add_child(button)
		tools.append(button)

	# Native invisible HSlider overlaid on our custom 2-zone cartoon skim track for silky dragging & arrow keys!
	skim_slider = HSlider.new()
	skim_slider.min_value = 0.0
	skim_slider.max_value = 55.0
	skim_slider.step = 5.0
	skim_slider.value = float(skim_pct)
	skim_slider.focus_mode = Control.FOCUS_NONE
	skim_slider.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	skim_slider.visible = false
	var empty_sb : StyleBoxEmpty = StyleBoxEmpty.new()
	skim_slider.add_theme_stylebox_override("slider", empty_sb)
	skim_slider.add_theme_stylebox_override("grabber_area", empty_sb)
	skim_slider.add_theme_stylebox_override("grabber_area_highlight", empty_sb)
	var blank_img : Image = Image.create(1, 1, false, Image.FORMAT_RGBA8)
	blank_img.fill(Color(0, 0, 0, 0))
	var blank_tex : ImageTexture = ImageTexture.create_from_image(blank_img)
	skim_slider.add_theme_icon_override("grabber", blank_tex)
	skim_slider.add_theme_icon_override("grabber_highlight", blank_tex)
	skim_slider.value_changed.connect(_on_skim_slider_changed)
	add_child(skim_slider)


func _grant_advance_taka() -> int:
	var key : String = "road_grant_advance" if grant_stage == 2 else "grant_advance"
	var raw_adv : int = int(live.get(key, 0))
	if raw_adv >= 8000:
		return raw_adv
	var raw_b : float = float(cycle.get("opening_budget", 46000))
	var scaled : float = 8000.0 + ((raw_b - 36000.0) / 20000.0) * 6000.0
	return clampi(int(round(scaled / 500.0)) * 500, 8000, 14000)


func _grant_skim_taka(pct : int) -> int:
	var adv : int = _grant_advance_taka()
	if pct <= 0:
		return 0
	var max_skim : int = adv - int(ceil(float(adv) * 0.45))
	return mini(max_skim, int(round((float(adv) * float(pct) / 100.0) / 500.0)) * 500)


func _on_skim_slider_changed(new_val : float):
	skim_pct = clampi(int(round(new_val)), 0, 55)
	_refresh_grant_button_caption()
	queue_redraw()


func adjust_skim_pct(delta_pct : int):
	skim_pct = clampi(skim_pct + delta_pct, 0, 55)
	if skim_slider != null:
		skim_slider.value = float(skim_pct)
	_refresh_grant_button_caption()
	queue_redraw()


func _refresh_grant_button_caption():
	if not grant_modal_open or tools.is_empty():
		return
	var skim_amt : int = _grant_skim_taka(skim_pct)
	var btn : Button = tools[0]
	var cap_lbl : Label = btn.get_node_or_null("BtnCenter/BtnRow/BtnLabel") as Label
	var icon_rect : TextureRect = btn.get_node_or_null("BtnCenter/BtnRow/BtnIcon") as TextureRect
	if skim_amt <= 0:
		if cap_lbl != null:
			cap_lbl.text = "SEND FULL BUDGET  [ENTER]"
		if icon_rect != null:
			icon_rect.texture = PHONE_ICONS["check"]
		_style_grant_cta_button(btn, ACCENT_GREEN)
	elif skim_pct <= 25:
		if cap_lbl != null:
			cap_lbl.text = "SEND & SKIM %s BDT  [ENTER]" % _format_bdt(skim_amt)
		if icon_rect != null:
			icon_rect.texture = PHONE_ICONS["lock"]
		_style_grant_cta_button(btn, ACCENT_GOLD)
	else:
		if cap_lbl != null:
			cap_lbl.text = "RISKY SKIM %s BDT!  [ENTER]" % _format_bdt(skim_amt)
		if icon_rect != null:
			icon_rect.texture = PHONE_ICONS["lock"]
		_style_grant_cta_button(btn, ACCENT_CRIMSON)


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


func _style_phone_pill_button(button : Button, fill_col : Color, is_secondary : bool = false):
	var rad : int = 25
	if is_secondary:
		var bg : Color = Color(fill_col.r, fill_col.g, fill_col.b, 0.18)
		var border : Color = Color(fill_col.r, fill_col.g, fill_col.b, 0.65)
		button.add_theme_stylebox_override("normal", _box(bg, border, 2, 2, rad, 0))
		button.add_theme_stylebox_override("hover", _box(Color(fill_col.r, fill_col.g, fill_col.b, 0.30), fill_col, 2, 2, rad, 2))
		button.add_theme_stylebox_override("pressed", _box(Color(fill_col.r, fill_col.g, fill_col.b, 0.42), fill_col, 2, 2, rad, 0))
	else:
		button.add_theme_stylebox_override("normal", _box(fill_col, fill_col.lightened(0.22), 1, 3, rad, 4))
		button.add_theme_stylebox_override("hover", _box(fill_col.lightened(0.08), Color.WHITE, 1, 3, rad, 6))
		button.add_theme_stylebox_override("pressed", _box(fill_col.darkened(0.10), fill_col.darkened(0.2), 1, 1, rad, 1))
	var cap_lbl : Label = button.get_node_or_null("BtnCenter/BtnRow/BtnLabel") as Label
	if cap_lbl != null:
		cap_lbl.add_theme_font_override("font", bold)
		cap_lbl.add_theme_font_size_override("font_size", 16)
		cap_lbl.add_theme_color_override("font_color", Color.WHITE if not is_secondary else fill_col.lightened(0.45))
		cap_lbl.add_theme_constant_override("outline_size", 0)


func _style_grant_cta_button(button : Button, fill_col : Color):
	button.add_theme_stylebox_override("normal", _box(fill_col, INK, 3, 6, 16, 5))
	button.add_theme_stylebox_override("hover", _box(fill_col.lightened(0.10), INK, 3, 7, 16, 7))
	button.add_theme_stylebox_override("pressed", _box(fill_col.darkened(0.08), INK, 3, 3, 16, 2))
	var cap_lbl : Label = button.get_node_or_null("BtnCenter/BtnRow/BtnLabel") as Label
	if cap_lbl != null:
		cap_lbl.add_theme_font_override("font", DISPLAY_FONT)
		cap_lbl.add_theme_font_size_override("font_size", 21)
		cap_lbl.add_theme_color_override("font_color", Color.WHITE)
		cap_lbl.add_theme_color_override("font_outline_color", INK)
		cap_lbl.add_theme_constant_override("outline_size", 5)


func _grant_modal_rect() -> Rect2:
	var bsize : Vector2 = Vector2(800.0, 514.0)
	return Rect2(size * 0.5 - bsize * 0.5, bsize)


func _audit_modal_rect() -> Rect2:
	var bsize : Vector2 = Vector2(760.0, 416.0)
	return Rect2(size * 0.5 - bsize * 0.5, bsize)


func _style_summary_cta_button(button : Button):
	button.add_theme_stylebox_override("normal", _box(ACCENT_GOLD, INK, 3, 7, 20, 6))
	button.add_theme_stylebox_override("hover", _box(ACCENT_GOLD.lightened(0.12), INK, 3, 8, 20, 8))
	button.add_theme_stylebox_override("pressed", _box(ACCENT_GOLD.darkened(0.08), INK, 3, 3, 20, 2))
	var cap_lbl : Label = button.get_node_or_null("BtnCenter/BtnRow/BtnLabel") as Label
	if cap_lbl != null:
		cap_lbl.add_theme_font_override("font", DISPLAY_FONT)
		cap_lbl.add_theme_font_size_override("font_size", 26)
		cap_lbl.add_theme_color_override("font_color", Color.WHITE)
		cap_lbl.add_theme_color_override("font_outline_color", INK)
		cap_lbl.add_theme_constant_override("outline_size", 6)


func press_action(index : int):
	if index < phone_actions.size():
		action_selected.emit(phone_actions[index][0])


# Tall authentic 19.5:9 smartphone rectangle (316 x 618) anchored cleanly at bottom-right!
func _phone_rect() -> Rect2:
	return Rect2(size.x - 352.0, size.y - 650.0, 316.0, 618.0)


func phone_menu(title : String, detail : String, actions : Array):
	phone_title = title
	phone_detail = detail
	phone_actions = actions
	var p_rect : Rect2 = _phone_rect()
	var n_actions : int = mini(actions.size(), tools.size())
	# Place buttons in the natural smartphone THUMB ZONE (lower portion above home bar!)
	var stack_h : float = float(n_actions) * 58.0
	var base_y : float = p_rect.position.y + p_rect.size.y - 52.0 - stack_h

	var g_rect : Rect2 = _grant_modal_rect()
	var a_rect : Rect2 = _audit_modal_rect()
	if skim_slider != null:
		skim_slider.visible = grant_modal_open
		if grant_modal_open:
			skim_slider.position = Vector2(g_rect.position.x + 34.0, g_rect.position.y + 284.0)
			skim_slider.size = Vector2(g_rect.size.x - 68.0, 46.0)
			skim_slider.value = float(skim_pct)

	for index in tools.size():
		var button : Button = tools[index]
		button.visible = (phone_open or grant_modal_open or audit_modal_open or finished) and index < actions.size()
		if button.visible:
			var act_id : String = str(actions[index][0])
			var cap_lbl : Label = button.get_node_or_null("BtnCenter/BtnRow/BtnLabel") as Label
			var icon_rect : TextureRect = button.get_node_or_null("BtnCenter/BtnRow/BtnIcon") as TextureRect
			if cap_lbl != null:
				cap_lbl.text = str(actions[index][1])
			if icon_rect != null:
				icon_rect.texture = PHONE_ICONS.get(str(actions[index][2]), PHONE_ICONS["check"])
			if finished:
				button.size = Vector2(296, 58)
				button.position = Vector2((size.x - 296.0) * 0.5, size.y * 0.5 + 206.0)
				_style_summary_cta_button(button)
			elif grant_modal_open:
				# Single generously padded centered CTA right below the skim slider panel!
				button.size = Vector2(404.0, 56.0)
				button.position = Vector2(g_rect.position.x + (g_rect.size.x - 404.0) * 0.5, g_rect.position.y + 392.0)
				_refresh_grant_button_caption()
			elif audit_modal_open:
				# Two cleanly raised side-by-side CTAs with balanced top/bottom padding!
				var bw : float = 342.0
				var gap : float = 28.0
				var bx : float = a_rect.position.x + 24.0 + float(index) * (bw + gap)
				button.size = Vector2(bw, 56.0)
				button.position = Vector2(bx, a_rect.position.y + 292.0)
				_style_grant_cta_button(button, ACCENT_GREEN if act_id == "ACCEPT_GRANT" else ACCENT_CRIMSON)
			else:
				button.size = Vector2(272, 50)
				button.position = Vector2(p_rect.position.x + 22.0, base_y + 58.0 * float(index))
				var is_sec : bool = (index > 0 and act_id in ["CLOSE", "LEAVE"])
				var col : Color = ACCENT_GREEN
				if act_id in ["SKIM_GRANT", "OFFER_BRIBE", "JAIL_BRIBE", "OPEN_SNITCH_CAM"]:
					col = ACCENT_GOLD
				elif act_id in ["CLOSE", "LEAVE"]:
					col = ACCENT_CRIMSON
				elif act_id == "STASH_BANK":
					col = ACCENT_GREEN
				_style_phone_pill_button(button, col, is_sec)


func toast(message : String, duration : float = 2.4):
	note = message
	note_until = Time.get_ticks_msec() + int(duration * 1000.0)


func shutter():
	flash_until = Time.get_ticks_msec() + 125


func _format_bdt(val : int) -> String:
	var s : String = str(abs(val))
	var out : String = ""
	var c : int = 0
	for idx in range(s.length() - 1, -1, -1):
		if c > 0 and c % 3 == 0:
			out = "," + out
		out = s[idx] + out
		c += 1
	return ("-" + out) if val < 0 else out


func _role_key(role_name : String) -> String:
	var r : String = role_name.to_lower()
	if r.contains("police"):
		return "police"
	if r.contains("wholesaler"):
		return "wholesaler"
	if r.contains("builder") or r.contains("construct"):
		return "builder"
	if r.contains("chairman") or r.contains("politician"):
		return "chairman"
	if r.contains("reporter"):
		return "reporter"
	return "police"


func _role_color(role_name : String) -> Color:
	match _role_key(role_name):
		"police":
			return ACCENT_CYAN
		"wholesaler":
			return ACCENT_GOLD
		"builder":
			return ACCENT_AMBER
		"chairman":
			return ACCENT_GREEN
		"reporter":
			return ACCENT_CRIMSON
		_:
			return ACCENT_GREEN


func _get_portrait(role_name : String) -> Texture2D:
	var k : String = _role_key(role_name)
	if portraits.has(k):
		return portraits[k] as Texture2D
	return null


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


func _draw_keycap(letter : String, rect : Rect2, fill_c : Color = CREAM):
	draw_style_box(_box(fill_c, INK, 2, 4, 9, 2), rect)
	draw_string(bold, Vector2(rect.position.x, rect.position.y + rect.size.y * 0.5 + 6.0), letter, HORIZONTAL_ALIGNMENT_CENTER, rect.size.x, 16, INK)


func _split_leading_key(raw_text : String) -> Array[String]:
	var cleaned : String = raw_text.strip_edges()
	var parts : PackedStringArray = cleaned.split(" ", false, 1)
	if parts.size() == 2 and parts[0].length() == 1 and parts[0] == parts[0].to_upper() and parts[0] >= "A" and parts[0] <= "Z":
		return [parts[0], parts[1].strip_edges()]
	return ["", cleaned]


func _has_phone_ping() -> bool:
	if me.is_empty():
		return false
	if str(me.get("role", "")) == "Chairman" and str(live.get("grant", "")) == "" and float(live.get("start", 0.0)) > 0.0:
		return true
	if str(me.get("role", "")) == "Police":
		for uid in seats:
			if int((seats[uid] as Dictionary).get("offer", 0)) > 0:
				return true
	if float(me.get("jail", 0.0)) > now and float(me.get("escape", 0.0)) == 0.0 and not bool(me.get("ko", false)) and not bool(me.get("unlocked", false)) and int(me.get("offer", 0)) == 0 and str(me.get("role", "")) != "Police" and int(me.get("pocket_cash", 0)) > 0:
		return true
	return false


func _process(delta : float):
	_last_delta = clampf(delta, 0.001, 0.05)
	if not me.is_empty():
		queue_redraw()


func _draw():
	if me.is_empty():
		return
	var center : Vector2 = size * 0.5
	if finished:
		_draw_summary(center)
		return

	var any_modal : bool = grant_modal_open or audit_modal_open
	_draw_top_left_character_card()
	_draw_bottom_left_rank_pill()
	_draw_top_right_alarm_clock()
	if not phone_open:
		_draw_top_right_fps_pill()
	if not phone_open and not any_modal:
		_draw_bottom_right_dock()

	if not phone_open and not any_modal and not looking:
		_draw_guides()
	if looking:
		_draw_finder(center)

	# Single focused urgency bar cleanly above bottom-left rank pill (Escape OR non-Police warning)
	if not any_modal:
		if str(me.get("role", "")) == "Police":
			_draw_police_warrant_faces()
		if escape_left > 0.0:
			_draw_escape_bar()
		elif not warning.is_empty() and str(me.get("role", "")) != "Police":
			_draw_warrant_bar(warning)

	var now_ms : int = Time.get_ticks_msec()
	if now_ms < note_until and not note.is_empty():
		var fade : float = clampf(float(note_until - now_ms) / 350.0, 0.0, 1.0)
		var toast_y : float = size.y - 178.0 if not looking else size.y - 122.0
		_draw_toast(center.x, toast_y, note, fade)

	if chanda_hold_ratio > 0.0 and not phone_open and not any_modal:
		_draw_chanda_hold_bar(center.x, size.y - 118.0)
	elif not prompt.is_empty() and not phone_open and not any_modal:
		_draw_interact_prompt(center.x, size.y - 108.0, prompt)
	if not hint.is_empty() and not any_modal:
		_draw_hint_caption(center.x, size.y - 42.0, hint)

	if grant_modal_open:
		_draw_opening_grant_modal()
	elif audit_modal_open:
		_draw_builder_audit_modal()
	elif phone_open:
		_draw_tall_smartphone()

	if now_ms < flash_until:
		draw_rect(Rect2(Vector2.ZERO, size), Color(1.0, 0.99, 0.92, float(flash_until - now_ms) / 135.0))


# ==============================================================================
# 1. TOP-LEFT: HERO BREAK-OUT CARTOON CHARACTER EMBLEM & SKEWED COMIC RIBBONS!
# ==============================================================================
func _draw_top_left_character_card():
	var role_name : String = str(me.get("role", "Villager"))
	var role_col : Color = _role_color(role_name)
	var heat_val : float = float(me.get("heat", 0.0))
	var warrant_left : float = float(me.get("warrant", 0.0)) - now
	var show_heat : bool = hunted or heat_val > 0.0 or warrant_left > 0.0

	# 1. Top Skewed Colored Role Ribbon (sweeping cleanly out from behind the character crest!)
	var role_ribbon : Rect2 = Rect2(106.0, 22.0, 158.0, 30.0)
	draw_style_box(_skew_box(role_col, INK, 3, 5, 11, 4, -0.16), role_ribbon)
	# Subtle glossy top highlight inside role ribbon
	draw_style_box(_skew_box(Color(1.0, 1.0, 1.0, 0.24), Color.TRANSPARENT, 0, 0, 6, 0, -0.16), Rect2(role_ribbon.position + Vector2(18, 4), Vector2(role_ribbon.size.x - 28, 7)))
	_draw_text_pop(DISPLAY_FONT, role_name.to_upper(), Vector2(role_ribbon.position.x + 28.0, role_ribbon.position.y + 22.0), 18, Color.WHITE, role_ribbon.size.x - 32.0, HORIZONTAL_ALIGNMENT_LEFT, 4)

	# 2. Main Skewed Warm-Cream Taka Plate with Shiny Golden Coin Medallion!
	var taka_plate : Rect2 = Rect2(96.0, 48.0, 232.0, 50.0)
	draw_style_box(_skew_box(CREAM, INK, 3, 7, 15, 6, -0.14), taka_plate)

	# Golden Taka Coin Medallion inside left side of plate
	var coin_c : Vector2 = Vector2(142.0, 72.0)
	draw_circle(coin_c + Vector2(0, 2), 16.0, INK)
	draw_circle(coin_c, 16.0, INK)
	draw_circle(coin_c, 13.0, ACCENT_GOLD)
	draw_circle(coin_c, 9.5, Color("#ffd166"))
	draw_string(bold, coin_c + Vector2(-12.0, 6.0), "৳", HORIZONTAL_ALIGNMENT_CENTER, 24.0, 16, INK)

	var taka_num : String = _format_bdt(int(me.get("pocket_cash", 0)))
	_draw_text_pop(DISPLAY_FONT, taka_num, Vector2(166.0, 82.0), 30, INK, 114.0)
	var num_w : float = DISPLAY_FONT.get_string_size(taka_num, HORIZONTAL_ALIGNMENT_LEFT, -1, 30).x
	_draw_text_pop(bold, "BDT", Vector2(172.0 + minf(num_w, 108.0), 80.0), 13, MUTED_INK, 44.0)

	# 3. Tapered Skewed Heat / Wanted Gauge cleanly underneath the Taka plate!
	if show_heat:
		var heat_box : Rect2 = Rect2(114.0, 104.0, 198.0, 24.0)
		var is_danger : bool = hunted or warrant_left > 0.0 or heat_val >= 70.0
		var box_bg : Color = Color("#3a1219") if (hunted or warrant_left > 0.0) else Color("#241914")
		draw_style_box(_skew_box(box_bg, INK, 2, 4, 9, 3, -0.14), heat_box)

		var ratio : float = 1.0 if (hunted or warrant_left > 0.0) else clampf(heat_val / 100.0, 0.0, 1.0)
		var fill_col : Color = ACCENT_GREEN if heat_val < 40.0 else (ACCENT_GOLD if heat_val < 75.0 else ACCENT_CRIMSON)
		if hunted or warrant_left > 0.0:
			fill_col = ACCENT_CRIMSON
		if ratio > 0.02:
			draw_style_box(_skew_box(fill_col, Color.TRANSPARENT, 0, 0, 6, 0, -0.14), Rect2(heat_box.position + Vector2(3, 3), Vector2(maxf(12.0, (heat_box.size.x - 6.0) * ratio), heat_box.size.y - 8.0)))

		var h_label : String = "HEAT  %d" % int(round(heat_val))
		if hunted:
			h_label = "POLICE NEARBY!"
		elif warrant_left > 0.0:
			h_label = "SNITCHED! WANTED %ds" % ceili(warrant_left)
		_draw_text_pop(bold, h_label, Vector2(heat_box.position.x + 8.0, heat_box.position.y + 16.0), 12, Color.WHITE if is_danger else CREAM, heat_box.size.x - 16.0, HORIZONTAL_ALIGNMENT_CENTER, 2)

	# 4. HERO PORTRAIT MEDALLION WITH SUNBURST + 3D BREAK-OUT HEAD ABOVE RIM!
	var pc : Vector2 = Vector2(76.0, 74.0)
	var r_outer : float = 54.0
	var r_inner : float = 44.0

	# Drop shadow + thick cartoon comic ink rim + bright golden-white inner bezel
	draw_circle(pc + Vector2(0, 6), r_outer, Color(0.08, 0.04, 0.02, 0.38))
	draw_circle(pc, r_outer, INK)
	draw_circle(pc, r_outer - 4.0, Color("#fff7dc"))
	draw_circle(pc, r_inner, role_col.darkened(0.06))

	# Dynamic cartoon sunburst radial rays behind character!
	var ray_col : Color = role_col.lightened(0.24)
	for ray_i in 8:
		var a0 : float = float(ray_i) * (TAU / 8.0) + 0.12
		var a1 : float = a0 + (TAU / 16.0)
		draw_colored_polygon(PackedVector2Array([
			pc,
			pc + Vector2(cos(a0), sin(a0)) * r_inner,
			pc + Vector2(cos(a1), sin(a1)) * r_inner,
		]), ray_col)

	# Expressive Illustrated Character Bust (breaks out slightly above top rim!)
	var portrait_tex : Texture2D = _get_portrait(role_name)
	if portrait_tex != null:
		draw_texture_rect(portrait_tex, Rect2(pc - Vector2(54.0, 64.0), Vector2(108.0, 108.0)), false)
	else:
		var fallback_icon : Texture2D = SHIELD_ICON if int(me.get("team_no", 1)) == 2 else USER_ICON
		draw_texture_rect(fallback_icon, Rect2(pc - Vector2(22.0, 22.0), Vector2(44.0, 44.0)), false, Color.WHITE)

	# Crisp lower crescent bezel cradling the shoulders while the head/hat pops FREE at top!
	draw_arc(pc, r_inner + 3.0, 0.06 * PI, 0.94 * PI, 36, Color("#fff7dc"), 6.0, true)
	draw_arc(pc, r_outer - 1.5, 0.03 * PI, 0.97 * PI, 40, INK, 4.0, true)


# ==============================================================================
# 2. TOP-CENTER: CLEAN INDIVIDUAL RANK & SCORE PILL (#1 / 5 — FREE-FOR-ALL!)
# ==============================================================================
func _compute_live_standing() -> Dictionary:
	var my_uid : int = int(me.get("user_id", -1))
	var my_rank : int = int(me.get("live_rank", me.get("final_rank", 0)))
	var my_score : int = int(me.get("live_score", me.get("final_score", 0)))
	var total_players : int = maxi(1, seats.size())
	if my_rank <= 0 or my_score == 0:
		var entries : Array = []
		for uid in seats:
			var s : Dictionary = seats[uid] as Dictionary
			var sc : int = int(s.get("live_score", s.get("final_score", 0)))
			if sc == 0:
				sc = maxi(0, int(round(float(s.get("marks", 0.0)) * 1000.0)) + int(s.get("pocket_cash", 0)) + int(s.get("hidden_cash", 0)))
			entries.append({"uid": int(s.get("user_id", uid)), "score": sc})
		entries.sort_custom(func(a : Dictionary, b : Dictionary) -> bool:
			if int(a["score"]) != int(b["score"]):
				return int(a["score"]) > int(b["score"])
			return int(a["uid"]) < int(b["uid"])
		)
		for idx in entries.size():
			if int(entries[idx]["uid"]) == my_uid:
				my_rank = idx + 1
				my_score = int(entries[idx]["score"])
				break
	if my_rank <= 0:
		my_rank = 1
	return {"rank": my_rank, "total": total_players, "score": my_score}


func _draw_bottom_left_rank_pill():
	var st : Dictionary = _compute_live_standing()
	var rank_num : int = int(st["rank"])
	var total_num : int = int(st["total"])
	var score_val : int = int(st["score"])

	var w : float = 258.0
	var x : float = 24.0
	var y : float = size.y - 76.0
	var card : Rect2 = Rect2(x, y, w, 50.0)
	draw_style_box(_box(CREAM, INK, 3, 6, 16, 5), card)

	var medal_col : Color = ACCENT_GOLD if rank_num == 1 else (ACCENT_CYAN if rank_num == 2 else (ACCENT_AMBER if rank_num == 3 else Color("#6e655c")))
	var r_badge : Rect2 = Rect2(x + 9.0, y + 9.0, 62.0, 30.0)
	draw_style_box(_box(medal_col, INK, 2, 3, 10), r_badge)
	_draw_text_pop(DISPLAY_FONT, "#%d/%d" % [rank_num, total_num], Vector2(r_badge.position.x, r_badge.position.y + 22.0), 17, Color.WHITE, r_badge.size.x, HORIZONTAL_ALIGNMENT_CENTER, 3)

	_draw_text_pop(bold, "SCORE", Vector2(x + 82.0, y + 29.0), 11, MUTED_INK, 54.0)
	_draw_text_pop(DISPLAY_FONT, _format_bdt(score_val), Vector2(x + 132.0, y + 32.0), 22, INK, 114.0, HORIZONTAL_ALIGNMENT_RIGHT)


# ==============================================================================
# 3. TOP-RIGHT: ROUND CIRCULAR ALARM-CLOCK TIMER (SWEEPS AROUND IN A CIRCLE!)
# ==============================================================================
	# Clean phase title + 1·2·3 hint (or time-left caption)
func _draw_top_right_fps_pill():
	var fps_val : int = int(Engine.get_frames_per_second())
	var dot_col : Color = ACCENT_GREEN if fps_val >= 55 else (ACCENT_GOLD if fps_val >= 30 else ACCENT_CRIMSON)
	var qual : String = "MED"
	var cur_sc : Node = get_tree().current_scene if get_tree() != null else null
	if cur_sc != null:
		var lc : Node = cur_sc.get_node_or_null("VillageLightingController")
		if lc != null:
			var t_val = lc.get("current_quality_tier")
			var names : Array = ["LOW", "MED", "HIGH"]
			if t_val != null:
				qual = names[clampi(int(t_val), 0, 2)]

	var pill_w : float = 132.0
	var pill_h : float = 34.0
	var rect : Rect2 = Rect2(size.x - 82.0 - pill_w * 0.5, 146.0, pill_w, pill_h)
	draw_style_box(_box(CREAM, INK, 3, 5, 13, 4), rect)

	var dot_c : Vector2 = Vector2(rect.position.x + 15.0, rect.position.y + pill_h * 0.5 - 1.0)
	draw_circle(dot_c, 6.2, INK)
	draw_circle(dot_c, 4.5, dot_col)

	_draw_text_pop(DISPLAY_FONT, "%d FPS" % fps_val, Vector2(rect.position.x + 26.0, rect.position.y + 22.0), 16, INK, 68.0)

	var q_rect : Rect2 = Rect2(rect.position.x + pill_w - 42.0, rect.position.y + 6.0, 34.0, 20.0)
	draw_style_box(_box(CREAM_CARD, INK, 1, 2, 6), q_rect)
	_draw_text_pop(bold, qual, Vector2(q_rect.position.x, q_rect.position.y + 14.0), 9, MUTED_INK, q_rect.size.x, HORIZONTAL_ALIGNMENT_CENTER)


func _draw_top_right_alarm_clock():
	var duration : float = maxf(1.0, float(live.get("duration", 720)))
	var seconds_left : float = duration
	if float(live.get("start", 0.0)) > 0.0:
		seconds_left = maxf(0.0, float(live.get("start", 0.0)) + duration - now)
	var ratio : float = clampf(seconds_left / duration, 0.0, 1.0)
	var is_alarm_ringing : bool = (seconds_left <= 60.0 and seconds_left > 0.0) or escape_left > 0.0

	# Shake subtly like an alarm clock going off when < 60s or during escape!
	var jiggle_x : float = sin(now * 36.0) * 3.0 if is_alarm_ringing else 0.0
	var jiggle_y : float = cos(now * 42.0) * 1.5 if is_alarm_ringing else 0.0
	var c : Vector2 = Vector2(size.x - 82.0 + jiggle_x, 82.0 + jiggle_y)
	var outer_r : float = 54.0

	# Alarm sound-wave arcs pulsing outside the bells when going off!
	if is_alarm_ringing:
		var wave_a : float = 0.45 + 0.45 * sin(now * 16.0)
		draw_arc(c + Vector2(-42, -38), 16.0, PI * 0.9, PI * 1.55, 16, Color(1.0, 0.28, 0.36, wave_a), 3.0, true)
		draw_arc(c + Vector2(42, -38), 16.0, -PI * 0.55, PI * 0.1, 16, Color(1.0, 0.28, 0.36, wave_a), 3.0, true)

	# Classic cartoon twin alarm bells perched on top-left & top-right + center stem
	var bell_col : Color = ACCENT_CRIMSON if is_alarm_ringing else ACCENT_GOLD
	for side in [-1.0, 1.0]:
		var bell_pos : Vector2 = c + Vector2(side * 37.0, -40.0)
		draw_line(c + Vector2(side * 24.0, -28.0), bell_pos, INK, 7.0)
		draw_circle(bell_pos, 16.0, INK)
		draw_circle(bell_pos, 12.5, bell_col)
		draw_circle(bell_pos + Vector2(side * -3.0, -4.0), 4.0, Color(1.0, 1.0, 1.0, 0.48))

	# Top center alarm button plunger
	draw_line(c + Vector2(0, -52), c + Vector2(0, -64), INK, 6.0)
	draw_style_box(_box(bell_col, INK, 2, 2, 5), Rect2(c + Vector2(-13.0, -69.0), Vector2(26.0, 9.0)))

	# Two tiny stubby feet at bottom of alarm clock
	for side in [-1.0, 1.0]:
		draw_line(c + Vector2(side * 28.0, 42.0), c + Vector2(side * 37.0, 56.0), INK, 8.0)

	# Main round cartoon clock body + drop shadow
	draw_circle(c + Vector2(0, 6), outer_r, Color(0.08, 0.04, 0.02, 0.35))
	draw_circle(c, outer_r, INK)
	draw_circle(c, outer_r - 4.0, CREAM)

	# Circular background track ring
	var ring_r : float = outer_r - 13.0
	draw_arc(c, ring_r, 0.0, TAU, 64, Color("#e6dcc8"), 10.0, true)

	# Sweeping radial progress arc running around the circle till 00:00!
	var arc_col : Color = ACCENT_GREEN if seconds_left > 300.0 else (ACCENT_GOLD if seconds_left > 60.0 else ACCENT_CRIMSON)
	if ratio > 0.004:
		var start_ang : float = -PI * 0.5
		var end_ang : float = start_ang + TAU * ratio
		draw_arc(c, ring_r, start_ang, end_ang, 64, arc_col, 10.0, true)
		# Crisp glowing tip dot at the leading edge of the circular timer!
		var tip_pt : Vector2 = c + Vector2(cos(end_ang), sin(end_ang)) * ring_r
		draw_circle(tip_pt, 6.0, INK)
		draw_circle(tip_pt, 4.0, Color.WHITE)

	# Crisp centered countdown numerals inside the circle
	var secs_int : int = ceili(seconds_left)
	var clock_text : String = "%02d:%02d" % [floori(secs_int / 60.0), secs_int % 60]
	_draw_text_pop(DISPLAY_FONT, clock_text, Vector2(c.x - 42.0, c.y + 8.0), 25, ACCENT_CRIMSON if is_alarm_ringing else INK, 84.0, HORIZONTAL_ALIGNMENT_CENTER)
	_draw_text_pop(bold, "LEFT", Vector2(c.x - 32.0, c.y + 24.0), 10, MUTED_INK, 64.0, HORIZONTAL_ALIGNMENT_CENTER)


# ==============================================================================
# 4. BOTTOM-RIGHT: CARTOON GEAR SLOT & SMARTPHONE ICON BUTTON
# ==============================================================================
func _draw_phone_glyph(at : Vector2):
	# Crisp miniature smartphone silhouette (dark bezel + glowing screen + notch + home bar)
	var body : Rect2 = Rect2(at - Vector2(8.0, 12.5), Vector2(16.0, 25.0))
	draw_style_box(_box(INK, Color.WHITE, 1, 1, 4), body)
	var screen : Rect2 = Rect2(at - Vector2(6.0, 9.5), Vector2(12.0, 18.0))
	draw_style_box(_box(Color("#38bdf8"), Color.TRANSPARENT, 0, 0, 2), screen)
	# Subtle diagonal glass sheen + speaker pill + bottom home indicator
	draw_line(at + Vector2(-2.5, -10.5), at + Vector2(2.5, -10.5), Color(1.0, 1.0, 1.0, 0.75), 1.5, true)
	draw_line(at + Vector2(-3.0, 10.2), at + Vector2(3.0, 10.2), Color(1.0, 1.0, 1.0, 0.85), 1.5, true)


func _draw_bottom_right_dock():
	var dock_y : float = size.y - 84.0
	var right_x : float = size.x - 24.0

	# Tactile Cartoon Smartphone Button (matches Gear Card icon-tile rhythm!)
	var p_w : float = 148.0
	var p_rect : Rect2 = Rect2(right_x - p_w, dock_y, p_w, 58.0)
	var ping : bool = _has_phone_ping()
	draw_style_box(_box(CREAM, INK, 3, 6, 17, 5), p_rect)
	var p_tile : Rect2 = Rect2(p_rect.position + Vector2(9.0, 8.0), Vector2(38.0, 38.0))
	draw_style_box(_box(ACCENT_GOLD if ping else ACCENT_CYAN, INK, 2, 3, 11), p_tile)
	_draw_phone_glyph(p_tile.position + p_tile.size * 0.5)
	_draw_text_pop(bold, "KEY P", p_rect.position + Vector2(56.0, 22.0), 10, ACCENT_CRIMSON if ping else MUTED_INK, 82.0)
	_draw_text_pop(bold, "PHONE", p_rect.position + Vector2(56.0, 43.0), 17, INK, 82.0)
	if ping:
		var r : float = 7.0 + 1.4 * sin(now * 8.0)
		draw_circle(p_rect.position + Vector2(p_w - 6.0, 6.0), r + 2.5, INK)
		draw_circle(p_rect.position + Vector2(p_w - 6.0, 6.0), r, ACCENT_CRIMSON)

	# Active Gear / Contraband Card right beside Phone
	if not tool.is_empty():
		var item_name : String = str(ITEM_NAMES.get(tool, tool))
		var is_risk : bool = tool in CONTRABAND_ITEMS
		var label_w : float = bold.get_string_size(item_name, HORIZONTAL_ALIGNMENT_LEFT, -1, 17).x
		var item_w : float = maxf(174.0, label_w + 76.0)
		var i_rect : Rect2 = Rect2(p_rect.position.x - item_w - 12.0, dock_y, item_w, 58.0)
		var card_bg : Color = Color("#fff1f2") if is_risk else CREAM
		var border_col : Color = ACCENT_CRIMSON if is_risk else INK
		draw_style_box(_box(card_bg, border_col, 3, 6, 17, 5), i_rect)

		var icon_tile : Rect2 = Rect2(i_rect.position + Vector2(9.0, 8.0), Vector2(38.0, 38.0))
		var tile_fill : Color = ACCENT_CRIMSON if is_risk else (ACCENT_GOLD if tool == "taser" else ACCENT_CYAN)
		draw_style_box(_box(tile_fill, INK, 2, 3, 11), icon_tile)
		_draw_item_glyph(icon_tile.position + icon_tile.size * 0.5)

		var sub_tag : String = "CONTRABAND!" if is_risk else ("POLICE GEAR" if tool in ["taser", "pistol"] else "CARRYING")
		_draw_text_pop(bold, sub_tag, i_rect.position + Vector2(56.0, 22.0), 10, ACCENT_CRIMSON if is_risk else MUTED_INK, item_w - 64.0)
		_draw_text_pop(bold, item_name, i_rect.position + Vector2(56.0, 43.0), 17, INK, item_w - 64.0)


func _draw_item_glyph(at : Vector2):
	match tool:
		"bamboo", "steel", "credit":
			var c : Color = Color.WHITE if tool != "bamboo" else Color("#fef08a")
			for i in [-1, 0, 1]:
				var b : Vector2 = Vector2(4.5, 3.0) * i
				draw_line(at + b + Vector2(-7, 9), at + b + Vector2(7, -9), c, 3.8, true)
		"magnet":
			draw_arc(at + Vector2(0, 2), 9, 0, PI, 18, Color.WHITE, 5, true)
			for x in [-9, 9]:
				draw_line(at + Vector2(x, 3), at + Vector2(x, -9), Color.WHITE, 5)
		"voucher", "cash":
			draw_style_box(_box(CREAM, INK, 1, 1, 3), Rect2(at - Vector2(11, 7), Vector2(22, 14)))
			draw_circle(at, 4.5, ACCENT_CRIMSON if tool == "voucher" else ACCENT_GREEN)
		"camera":
			draw_style_box(_box(INK, Color.WHITE, 1, 1, 4), Rect2(at - Vector2(11, 7), Vector2(22, 14)))
			draw_circle(at, 4.0, ACCENT_CYAN, false, 2.0, true)
		_:
			var slide_c : Color = Color("#fff3a1") if tool == "taser" else Color.WHITE
			var grip_c : Color = INK
			draw_colored_polygon(PackedVector2Array([
				at + Vector2(-12, -7), at + Vector2(10, -7), at + Vector2(11, -2), at + Vector2(9, 0), at + Vector2(-12, 0)
			]), slide_c)
			draw_colored_polygon(PackedVector2Array([
				at + Vector2(2, 0), at + Vector2(9, 0), at + Vector2(12, 10), at + Vector2(6, 10)
			]), grip_c)


# ==============================================================================
# 5. POLICE LEFT-SIDE CIRCULAR SUSPECT FACE TIMERS, URGENCY STRIP & PROMPT
# ==============================================================================
func _draw_police_warrant_faces():
	var active_targets : Array[Dictionary] = []
	for uid in seats:
		var s : Dictionary = seats[uid] as Dictionary
		if str(s.get("role", "")) == "Police":
			continue
		var w_end : float = float(s.get("warrant", 0.0))
		var w_notify : float = float(s.get("warrant_notify_at", 0.0))
		if w_end > now and now >= w_notify:
			active_targets.append(s)
	if active_targets.is_empty():
		return
	active_targets.sort_custom(func(a : Dictionary, b : Dictionary) -> bool:
		return float(a.get("warrant", 0.0)) < float(b.get("warrant", 0.0))
	)

	var base_x : float = 76.0
	var base_y : float = 196.0
	var spacing_y : float = 104.0
	var outer_r : float = 44.0
	var ring_r : float = 36.5
	var inner_r : float = 30.0

	for idx in range(mini(active_targets.size(), 4)):
		var s : Dictionary = active_targets[idx]
		var role_str : String = str(s.get("role", "Builder"))
		var w_end : float = float(s.get("warrant", 0.0))
		var w_total : float = float(s.get("warrant_total", 55.0 if role_str == "Chairman" else 45.0))
		if w_total <= 1.0:
			w_total = 55.0 if role_str == "Chairman" else 45.0
		var secs_left : float = maxf(0.0, w_end - now)
		var ratio : float = clampf(secs_left / w_total, 0.0, 1.0)
		var urgent : bool = secs_left <= 12.0
		var jiggle : float = sin(now * 34.0 + float(idx)) * 2.2 if urgent else 0.0
		var c : Vector2 = Vector2(base_x + jiggle, base_y + float(idx) * spacing_y)
		var role_col : Color = _role_color(role_str)

		# Drop shadow + dark comic ink casing + cream bezel matching top-right circular timer!
		draw_circle(c + Vector2(0, 5), outer_r, Color(0.08, 0.04, 0.02, 0.36))
		draw_circle(c, outer_r, INK)
		draw_circle(c, outer_r - 3.5, CREAM)

		# Role-colored inner medallion + crisp 3D clay suspect portrait face centered cleanly INSIDE the ring!
		draw_circle(c, inner_r + 1.5, INK)
		draw_circle(c, inner_r - 0.5, role_col.darkened(0.06))
		var tex : Texture2D = _get_portrait(role_str)
		if tex != null:
			draw_texture_rect(tex, Rect2(c - Vector2(26.5, 29.5), Vector2(53.0, 53.0)), false)

		# Pale background timer track + sweeping radial timer ring ON TOP around the character face!
		draw_arc(c, ring_r, 0.0, TAU, 64, Color("#e6dcc8"), 8.5, true)
		var arc_col : Color = ACCENT_GREEN if ratio > 0.55 else (ACCENT_GOLD if ratio > 0.25 else ACCENT_CRIMSON)
		if ratio > 0.005:
			var start_ang : float = -PI * 0.5
			var end_ang : float = start_ang + TAU * ratio
			draw_arc(c, ring_r, start_ang, end_ang, 64, arc_col, 8.5, true)
			var tip_pt : Vector2 = c + Vector2(cos(end_ang), sin(end_ang)) * ring_r
			draw_circle(tip_pt, 5.2, INK)
			draw_circle(tip_pt, 3.2, Color.WHITE)
		# Crisp inner & outer ink hairlines framing the timer ring cleanly
		draw_arc(c, inner_r + 1.5, 0.0, TAU, 48, INK, 2.5, true)
		draw_arc(c, outer_r - 1.5, 0.0, TAU, 48, INK, 3.0, true)


func _draw_warrant_bar(text_val : String):
	var w : float = clampf(bold.get_string_size(text_val, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x + 48.0, 258.0, minf(440.0, size.x * 0.36))
	var rect : Rect2 = Rect2(24.0, size.y - 124.0, w, 38.0)
	draw_style_box(_box(ACCENT_CRIMSON, INK, 2, 4, 13, 4), rect)
	draw_circle(Vector2(rect.position.x + 17.0, rect.position.y + 18.0), 4.5, Color.WHITE)
	_draw_text_pop(bold, text_val, Vector2(rect.position.x + 28.0, rect.position.y + 24.0), 15, Color.WHITE, w - 38.0, HORIZONTAL_ALIGNMENT_LEFT, 2)


func _draw_escape_bar():
	var w : float = 258.0
	var rect : Rect2 = Rect2(24.0, size.y - 140.0, w, 54.0)
	var ratio : float = clampf(escape_left / 5.0, 0.0, 1.0)
	var col : Color = ACCENT_CRIMSON if escape_left <= 2.0 else ACCENT_GOLD
	draw_style_box(_box(col, INK, 3, 5, 15, 5), rect)
	_draw_text_pop(DISPLAY_FONT, "ESCAPE  %.1fs" % escape_left, Vector2(rect.position.x, rect.position.y + 29.0), 23, Color.WHITE, w, HORIZONTAL_ALIGNMENT_CENTER, 4)
	var track : Rect2 = Rect2(rect.position.x + 16.0, rect.position.y + 38.0, w - 32.0, 8.0)
	draw_style_box(_box(Color(0.14, 0.07, 0.05, 0.65), Color.TRANSPARENT, 0, 0, 4), track)
	if ratio > 0.01:
		draw_style_box(_box(Color.WHITE, Color.TRANSPARENT, 0, 0, 4), Rect2(track.position, Vector2(track.size.x * ratio, track.size.y)))


func _draw_toast(center_x : float, baseline_y : float, text_val : String, fade : float):
	var w : float = clampf(bold.get_string_size(text_val, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x + 42.0, 180.0, size.x - 160.0)
	var rect : Rect2 = Rect2(center_x - w * 0.5, baseline_y - 28.0, w, 38.0)
	draw_style_box(_box(Color(CREAM.r, CREAM.g, CREAM.b, 0.96 * fade), Color(INK.r, INK.g, INK.b, fade), 2, 4, 13, 3), rect)
	_draw_text_pop(bold, text_val, Vector2(rect.position.x, baseline_y - 3.0), 16, Color(INK.r, INK.g, INK.b, fade), w, HORIZONTAL_ALIGNMENT_CENTER)


func _draw_chanda_hold_bar(center_x : float, baseline_y : float):
	var w : float = 382.0
	var rect : Rect2 = Rect2(center_x - w * 0.5, baseline_y - 34.0, w, 62.0)
	draw_style_box(_box(CREAM, ACCENT_CRIMSON, 3, 6, 16, 6), rect)
	_draw_keycap("E", Rect2(rect.position + Vector2(10.0, 12.0), Vector2(32.0, 32.0)), ACCENT_GOLD)
	var dur : float = maxf(0.1, hold_duration)
	var elapsed_s : float = clampf(chanda_hold_ratio * dur, 0.0, dur)
	_draw_text_pop(bold, hold_label, rect.position + Vector2(52.0, 24.0), 14, INK, 232.0)
	_draw_text_pop(DISPLAY_FONT, "%.1fs / %.1fs" % [elapsed_s, dur], rect.position + Vector2(280.0, 25.0), 15, ACCENT_CRIMSON, 90.0, HORIZONTAL_ALIGNMENT_RIGHT)
	var track : Rect2 = Rect2(rect.position + Vector2(52.0, 35.0), Vector2(w - 66.0, 14.0))
	draw_style_box(_box(Color("#e6dcc8"), INK, 2, 2, 7), track)
	if chanda_hold_ratio > 0.01:
		draw_style_box(_box(ACCENT_GOLD, Color.TRANSPARENT, 0, 0, 5), Rect2(track.position + Vector2(2, 2), Vector2(maxf(10.0, (track.size.x - 4.0) * chanda_hold_ratio), track.size.y - 4.0)))


func _draw_interact_prompt(center_x : float, baseline_y : float, raw_prompt : String):
	var split : Array[String] = _split_leading_key(raw_prompt)
	var key_letter : String = split[0]
	var action_text : String = split[1]
	var text_w : float = bold.get_string_size(action_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 19).x
	var extra_w : float = 72.0 if not key_letter.is_empty() else 42.0
	var total_w : float = minf(size.x - 100.0, text_w + extra_w)
	var rect : Rect2 = Rect2(center_x - total_w * 0.5, baseline_y - 34.0, total_w, 50.0)

	draw_style_box(_box(CREAM, INK, 3, 6, 16, 5), rect)
	if not key_letter.is_empty():
		_draw_keycap(key_letter, Rect2(rect.position + Vector2(10.0, 8.0), Vector2(32.0, 30.0)), ACCENT_GREEN)
		draw_string(bold, Vector2(rect.position.x + 10.0, rect.position.y + 29.0), key_letter, HORIZONTAL_ALIGNMENT_CENTER, 32.0, 16, Color.WHITE)
		_draw_text_pop(bold, action_text, Vector2(rect.position.x + 52.0, baseline_y - 3.0), 19, INK, total_w - 62.0)
	else:
		_draw_text_pop(bold, action_text, Vector2(rect.position.x, baseline_y - 3.0), 19, INK, total_w, HORIZONTAL_ALIGNMENT_CENTER)


func _draw_hint_caption(center_x : float, baseline_y : float, raw_hint : String):
	var cleaned : String = raw_hint.replace("   ", "  ").strip_edges()
	var w : float = minf(size.x - 140.0, bold.get_string_size(cleaned, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x + 28.0)
	_draw_text_pop(bold, cleaned, Vector2(center_x - w * 0.5, baseline_y), 16, Color.WHITE, w, HORIZONTAL_ALIGNMENT_CENTER, 4, INK)


# ==============================================================================
# 6. WAYPOINT GUIDES & REPORTER VIEWFINDER (FRAME-LOCKED 60-144 FPS, ZERO JITTER)
# ==============================================================================
func _draw_guides():
	if eye == null:
		return
	var margin_x : float = 96.0
	var margin_top : float = 128.0
	var margin_bot : float = size.y - 118.0
	var smooth_t : float = clampf(_last_delta * 14.0, 0.0, 1.0)
	var active_keys : Dictionary = {}
	var left_edge_ys : Array[float] = []
	var right_edge_ys : Array[float] = []

	for target in guides:
		var world_pt : Vector3 = target[0] + Vector3.UP * 1.28
		var meters : float = eye.global_position.distance_to(world_pt)
		if meters < 2.2:
			continue
		var label_core : String = str(target[1]).replace("   ", " ").strip_edges()
		active_keys[label_core] = true
		var tag_col : Color = target[2] as Color
		var dist_str : String = "%dm" % roundi(meters)

		var local : Vector3 = eye.to_local(world_pt)
		var is_in_front : bool = local.z < -0.05
		var raw_screen : Vector2 = eye.unproject_position(world_pt) if is_in_front else Vector2(-9999.0, -9999.0)
		var is_on_screen : bool = (
			is_in_front
			and raw_screen.x >= margin_x
			and raw_screen.x <= size.x - margin_x
			and raw_screen.y >= margin_top
			and raw_screen.y <= margin_bot
		)

		if is_on_screen:
			# Rock-solid 1:1 world-projected pin directly above the 3D object (zero lag, zero vertical jump!)
			var anchor : Vector2 = Vector2(roundf(raw_screen.x), roundf(raw_screen.y))
			_guide_edge_y[label_core] = anchor.y

			# Crisp glowing world beacon diamond right over the target
			var d_pts : PackedVector2Array = PackedVector2Array([
				anchor + Vector2(0.0, -6.5),
				anchor + Vector2(6.5, 0.0),
				anchor + Vector2(0.0, 6.5),
				anchor + Vector2(-6.5, 0.0),
			])
			draw_colored_polygon(PackedVector2Array([
				anchor + Vector2(0.0, -8.5),
				anchor + Vector2(8.5, 0.0),
				anchor + Vector2(0.0, 8.5),
				anchor + Vector2(-8.5, 0.0),
			]), Color(INK.r, INK.g, INK.b, 0.85))
			draw_colored_polygon(d_pts, tag_col)

			# Sleek compact translucent dark-slate tag floating calmly above the diamond (stable width!)
			var title_w : float = bold.get_string_size(label_core, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x
			var pill_w : float = maxf(88.0, title_w + 56.0)
			var pill_h : float = 26.0
			var pill_rect : Rect2 = Rect2(anchor.x - pill_w * 0.5, anchor.y - 40.0, pill_w, pill_h)
			draw_style_box(_box(Color(0.11, 0.09, 0.08, 0.78), Color(tag_col.r, tag_col.g, tag_col.b, 0.90), 2, 2, 13, 0), pill_rect)
			draw_circle(pill_rect.position + Vector2(12.0, pill_h * 0.5), 3.8, tag_col)
			draw_string(bold, pill_rect.position + Vector2(21.0, 18.0), label_core, HORIZONTAL_ALIGNMENT_LEFT, title_w + 4.0, 13, Color.WHITE)
			draw_string(bold, Vector2(pill_rect.end.x - 42.0, pill_rect.position.y + 18.0), dist_str, HORIZONTAL_ALIGNMENT_RIGHT, 34.0, 12, tag_col.lightened(0.32))
		else:
			# Subtle, smooth off-screen edge compass chip (glides smoothly along the left/right screen margin!)
			var go_left : bool = (local.x < 0.0) if not is_in_front else (raw_screen.x < size.x * 0.5)
			var target_y : float = clampf(raw_screen.y, 200.0, size.y - 180.0) if is_in_front else clampf(size.y * 0.50 - (local.y / maxf(1.0, absf(local.x) + absf(local.z))) * 240.0, 200.0, size.y - 180.0)
			var edge_list : Array[float] = left_edge_ys if go_left else right_edge_ys
			for taken_y in edge_list:
				if absf(target_y - taken_y) < 34.0:
					target_y = taken_y + 34.0
			target_y = clampf(target_y, 200.0, size.y - 150.0)
			edge_list.append(target_y)
			var smooth_y : float = lerpf(float(_guide_edge_y.get(label_core, target_y)), target_y, smooth_t)
			_guide_edge_y[label_core] = smooth_y

			var title_w : float = bold.get_string_size(label_core, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x
			var pill_w : float = maxf(92.0, title_w + 54.0)
			var pill_h : float = 26.0
			var edge_x : float = 28.0 if go_left else (size.x - 28.0 - pill_w)
			var pill_rect : Rect2 = Rect2(edge_x, roundf(smooth_y - pill_h * 0.5), pill_w, pill_h)
			draw_style_box(_box(Color(0.11, 0.09, 0.08, 0.68), Color(tag_col.r, tag_col.g, tag_col.b, 0.72), 2, 2, 13, 0), pill_rect)
			var chev_x : float = (pill_rect.position.x - 9.0) if go_left else (pill_rect.end.x + 9.0)
			var chev_dir : float = -1.0 if go_left else 1.0
			var chev_cy : float = pill_rect.position.y + pill_h * 0.5
			draw_colored_polygon(PackedVector2Array([
				Vector2(chev_x + chev_dir * 6.0, chev_cy),
				Vector2(chev_x - chev_dir * 3.0, chev_cy - 5.5),
				Vector2(chev_x - chev_dir * 3.0, chev_cy + 5.5),
			]), tag_col)
			draw_string(bold, pill_rect.position + Vector2(12.0, 18.0), label_core, HORIZONTAL_ALIGNMENT_LEFT, title_w + 4.0, 13, Color(1.0, 1.0, 1.0, 0.92))
			draw_string(bold, Vector2(pill_rect.end.x - 42.0, pill_rect.position.y + 18.0), dist_str, HORIZONTAL_ALIGNMENT_RIGHT, 34.0, 12, tag_col.lightened(0.28))

	for old_k in _guide_edge_y.keys():
		if not active_keys.has(old_k):
			_guide_edge_y.erase(old_k)


func _draw_finder(center : Vector2):
	var radius : Vector2 = size * (Vector2(0.22, 0.25) if snitch_mode else Vector2(0.28, 0.30))
	var is_out : bool = distance_label.to_lower().contains("out") or distance_label.to_lower().contains("cooldown")
	var col : Color = ACCENT_CRIMSON if is_out else (ACCENT_GOLD if snitch_mode else Color.WHITE)
	if snitch_mode:
		# Sleek Phone Snitch Camera pill header cleanly above viewfinder frame
		var hdr_w : float = 264.0
		var hdr : Rect2 = Rect2(center.x - hdr_w * 0.5, center.y - radius.y - 44.0, hdr_w, 34.0)
		draw_style_box(_box(Color("#18191e"), ACCENT_GOLD, 2, 4, 12, 4), hdr)
		draw_circle(hdr.position + Vector2(18.0, 16.0), 5.0, ACCENT_CRIMSON)
		_draw_text_pop(bold, "PHONE SNITCH CAM  ·  15m", hdr.position + Vector2(28.0, 22.0), 13, Color.WHITE, hdr_w - 34.0, HORIZONTAL_ALIGNMENT_CENTER)
	for x in [-1, 1]:
		for y in [-1, 1]:
			var corner : Vector2 = center + radius * Vector2(x, y)
			draw_line(corner + Vector2(1, 2), corner - Vector2(x * 54, 0) + Vector2(1, 2), Color(0, 0, 0, 0.55), 5.0)
			draw_line(corner + Vector2(1, 2), corner - Vector2(0, y * 54) + Vector2(1, 2), Color(0, 0, 0, 0.55), 5.0)
			draw_line(corner, corner - Vector2(x * 54, 0), col, 3.5)
			draw_line(corner, corner - Vector2(0, y * 54), col, 3.5)
	draw_circle(center, 16.0, Color(col.r, col.g, col.b, 0.45), false, 1.8, true)
	draw_line(center + Vector2(-22, 0), center + Vector2(-8, 0), col, 2.0)
	draw_line(center + Vector2(8, 0), center + Vector2(22, 0), col, 2.0)
	draw_line(center + Vector2(0, -22), center + Vector2(0, -8), col, 2.0)
	draw_line(center + Vector2(0, 8), center + Vector2(0, 22), col, 2.0)
	if not distance_label.is_empty():
		_draw_text_pop(bold, distance_label, Vector2(center.x - 150.0, center.y + radius.y - 16.0), 18, ACCENT_CRIMSON if is_out else GOLD, 300.0, HORIZONTAL_ALIGNMENT_CENTER, 4, INK)


# ==============================================================================
# 7. TALL AUTHENTIC 19.5:9 MODERN SMARTPHONE (316 x 618 — REAL iOS/GAME UX!)
# ==============================================================================
func _find_sender_role_for_phone() -> String:
	var combined : String = (phone_title + " " + phone_detail).to_lower()
	for uid in seats:
		var s : Dictionary = seats[uid] as Dictionary
		var dname : String = str(s.get("display_name", "")).to_lower()
		if not dname.is_empty() and combined.contains(dname):
			return str(s.get("role", ""))
	return str(me.get("role", "Police"))


func _draw_tall_smartphone():
	var rect : Rect2 = _phone_rect()
	var pos : Vector2 = rect.position
	var role_name : String = str(me.get("role", "Villager"))
	var role_col : Color = _role_color(role_name)
	var sender_role : String = _find_sender_role_for_phone()

	# Physical side titanium power & volume buttons
	draw_style_box(_box(PHONE_RIM, Color.TRANSPARENT, 0, 0, 2), Rect2(pos + Vector2(rect.size.x + 8.0, 146.0), Vector2(4.0, 66.0)))
	draw_style_box(_box(PHONE_RIM, Color.TRANSPARENT, 0, 0, 2), Rect2(pos + Vector2(-12.0, 122.0), Vector2(4.0, 44.0)))
	draw_style_box(_box(PHONE_RIM, Color.TRANSPARENT, 0, 0, 2), Rect2(pos + Vector2(-12.0, 178.0), Vector2(4.0, 44.0)))

	# Sleek tall titanium smartphone chassis (42px rounded corners + deep shadow)
	draw_style_box(_box(PHONE_SHELL, PHONE_RIM, 3, 7, 44, 18), Rect2(pos - Vector2(10, 10), rect.size + Vector2(20, 20)))

	# Rich smartphone wallpaper screen (deep twilight teal-to-slate gradient look)
	draw_style_box(_box(PHONE_BG_BOT, Color("#2a343d"), 1, 1, 36), rect)
	draw_style_box(_box(PHONE_BG_TOP, Color.TRANSPARENT, 0, 0, 34), Rect2(pos + Vector2(2, 2), Vector2(rect.size.x - 4, 240.0)))
	# Subtle wallpaper ambient glow orb kept cleanly inside the phone screen bounds
	draw_circle(pos + Vector2(rect.size.x * 0.72, 112.0), 54.0, Color(role_col.r, role_col.g, role_col.b, 0.14))

	# --- TOP STATUS BAR (REAL MOBILE PROPORTIONS: Time | Dynamic Island | Signal + 4G + Battery) ---
	var seconds : int = int(live.get("duration", 720))
	if float(live.get("start", 0.0)) > 0.0:
		seconds = maxi(0, ceili(float(live.get("start", 0.0)) + float(live.get("duration", 720)) - now))
	var clock_str : String = "%02d:%02d" % [floori(seconds / 60.0), seconds % 60]
	draw_string(bold, pos + Vector2(22.0, 31.0), clock_str, HORIZONTAL_ALIGNMENT_LEFT, 60.0, 13, PHONE_TEXT)

	# Dynamic Island camera notch
	var island : Rect2 = Rect2(pos + Vector2(rect.size.x * 0.5 - 40.0, 14.0), Vector2(80.0, 21.0))
	draw_style_box(_box(Color("#07080a"), Color("#22262c"), 1, 1, 11), island)
	draw_circle(island.position + Vector2(64.0, 10.5), 4.2, Color("#1b2b3d"))
	draw_circle(island.position + Vector2(64.0, 10.5), 1.8, Color("#56b4e9"))

	# 4-bar signal + 4G + battery at top right
	var sig_x : float = pos.x + rect.size.x - 86.0
	for b in 4:
		var bh : float = 4.0 + b * 2.4
		draw_rect(Rect2(sig_x + b * 4.2, pos.y + 29.0 - bh, 2.8, bh), PHONE_TEXT)
	draw_string(bold, Vector2(sig_x + 20.0, pos.y + 29.0), "4G", HORIZONTAL_ALIGNMENT_LEFT, 22.0, 10, PHONE_SUB)
	var bat : Rect2 = Rect2(pos.x + rect.size.x - 42.0, pos.y + 19.0, 21.0, 11.0)
	draw_rect(bat, PHONE_TEXT, false, 1.5)
	draw_rect(Rect2(bat.position + Vector2(2, 2), Vector2(14, 7)), ACCENT_GREEN)
	draw_rect(Rect2(bat.position + Vector2(22, 3), Vector2(2, 5)), PHONE_TEXT)

	# --- APP NAVIGATION BAR (y = 50..94) ---
	var app_name : String = "GramPay"
	if role_name == "Police":
		app_name = "Thana Dispatch"
	elif role_name == "Chairman":
		app_name = "Parishad Desk"
	elif role_name == "Reporter":
		app_name = "Press Wire"
	draw_circle(pos + Vector2(30.0, 68.0), 11.0, role_col)
	draw_texture_rect(SHIELD_ICON if int(me.get("team_no", 1)) == 2 else USER_ICON, Rect2(pos + Vector2(23.0, 61.0), Vector2(14.0, 14.0)), false, Color.WHITE)
	draw_string(bold, pos + Vector2(48.0, 74.0), app_name, HORIZONTAL_ALIGNMENT_LEFT, 168.0, 17, PHONE_TEXT)
	var live_pill : Rect2 = Rect2(pos + Vector2(rect.size.x - 74.0, 56.0), Vector2(54.0, 22.0))
	draw_style_box(_box(Color(role_col.r, role_col.g, role_col.b, 0.24), role_col, 1, 1, 11), live_pill)
	draw_string(bold, live_pill.position + Vector2(0.0, 15.0), "LIVE", HORIZONTAL_ALIGNMENT_CENTER, live_pill.size.x, 10, role_col.lightened(0.32))

	# --- REAL SENDER MESSAGE / ALERT CARD WITH CLAY CHARACTER PORTRAIT (y = 104..294) ---
	var msg_card : Rect2 = Rect2(pos + Vector2(18.0, 104.0), Vector2(rect.size.x - 36.0, 184.0))
	draw_style_box(_box(PHONE_GLASS, PHONE_GLASS_B, 1, 2, 22), msg_card)

	# Circular Clay Character Portrait of the sender/role right inside the phone card!
	var av_c : Vector2 = msg_card.position + Vector2(48.0, 50.0)
	var av_col : Color = _role_color(sender_role)
	draw_circle(av_c, 30.0, Color.WHITE)
	draw_circle(av_c, 27.0, av_col.lightened(0.14))
	var av_tex : Texture2D = _get_portrait(sender_role)
	if av_tex != null:
		draw_texture_rect(av_tex, Rect2(av_c - Vector2(26.0, 28.0), Vector2(52.0, 52.0)), false)
	draw_arc(av_c, 28.5, 0.0, TAU, 36, Color.WHITE, 2.5, true)

	var card_kicker : String = "INCOMING MESSAGE"
	if phone_title.to_lower().contains("stash") or phone_title.to_lower().contains("vault"):
		card_kicker = "TREASURY VAULT"
	elif phone_title.to_lower().contains("budget") or phone_title.to_lower().contains("advance"):
		card_kicker = "MINISTRY GRANT"
	draw_string(bold, msg_card.position + Vector2(90.0, 36.0), card_kicker, HORIZONTAL_ALIGNMENT_LEFT, 178.0, 10, PHONE_SUB)
	draw_string(bold, msg_card.position + Vector2(90.0, 64.0), phone_title, HORIZONTAL_ALIGNMENT_LEFT, 178.0, 21, PHONE_TEXT)
	draw_string(face, msg_card.position + Vector2(90.0, 88.0), phone_detail, HORIZONTAL_ALIGNMENT_LEFT, 178.0, 13, GOLD)

	# Clean message body bubble inside card
	var bubble : Rect2 = Rect2(msg_card.position + Vector2(16.0, 104.0), Vector2(msg_card.size.x - 32.0, 64.0))
	draw_style_box(_box(Color(0.0, 0.0, 0.0, 0.24), Color(1.0, 1.0, 1.0, 0.10), 1, 1, 14), bubble)
	var has_active_warrant : bool = (role_name == "Police" and not phone_detail.to_lower().contains("no active") and not phone_detail.to_lower().contains("offer"))
	var bubble_caption : String = "Choose an action below before time runs out."
	if has_active_warrant:
		bubble_caption = "ACTIVE 45s WARRANT! Find and Tase the suspect (11m) to arrest them!"
	elif phone_actions.is_empty():
		if role_name == "Police":
			bubble_caption = "All quiet on patrol. Watch for Reporter tips or collect stall চাঁদা."
		elif role_name == "Reporter":
			bubble_caption = "Raise camera [C] within 20m to snap red-handed criminals!"
		else:
			bubble_caption = "All quiet in the village. Keep moving and watch your Heat."
	elif phone_detail.to_lower().contains("offer"):
		bubble_caption = "Accepting unlocks B22B gate and arms your Service Pistol for 5s!"
	elif phone_title.to_lower().contains("stash"):
		bubble_caption = "Hide pocket cash safely here so Police can never seize it."
	elif phone_title.to_lower().contains("budget") or phone_title.to_lower().contains("advance"):
		bubble_caption = "Send full funding or quietly skim extra Taka upfront."
	draw_multiline_string(face, bubble.position + Vector2(12.0, 24.0), bubble_caption, HORIZONTAL_ALIGNMENT_LEFT, bubble.size.x - 24.0, 13, 2, PHONE_SUB)

	# --- WALLET WIDGET CARDS IN MIDDLE INFORMATION ZONE (y = 304..394) ---
	var half_w : float = (rect.size.x - 46.0) * 0.5
	var p_card : Rect2 = Rect2(pos + Vector2(18.0, 304.0), Vector2(half_w, 86.0))
	draw_style_box(_box(PHONE_GLASS, Color(1.0, 0.72, 0.19, 0.32), 1, 2, 18), p_card)
	draw_string(bold, p_card.position + Vector2(14.0, 26.0), "POCKET", HORIZONTAL_ALIGNMENT_LEFT, half_w - 20.0, 10, GOLD)
	_draw_text_pop(DISPLAY_FONT, _format_bdt(int(me.get("pocket_cash", 0))), p_card.position + Vector2(14.0, 62.0), 23, PHONE_TEXT, half_w - 20.0)
	draw_string(bold, p_card.position + Vector2(14.0, 78.0), "BDT", HORIZONTAL_ALIGNMENT_LEFT, 50.0, 10, PHONE_SUB)

	var s_card : Rect2 = Rect2(pos + Vector2(28.0 + half_w, 304.0), Vector2(half_w, 86.0))
	draw_style_box(_box(PHONE_GLASS, Color(0.12, 0.78, 0.42, 0.35), 1, 2, 18), s_card)
	draw_string(bold, s_card.position + Vector2(14.0, 26.0), "SAFE STASH", HORIZONTAL_ALIGNMENT_LEFT, half_w - 20.0, 10, ACCENT_GREEN)
	_draw_text_pop(DISPLAY_FONT, _format_bdt(int(me.get("hidden_cash", 0))), s_card.position + Vector2(14.0, 62.0), 23, ACCENT_GREEN.lightened(0.25), half_w - 20.0)
	draw_string(bold, s_card.position + Vector2(14.0, 78.0), "BDT", HORIZONTAL_ALIGNMENT_LEFT, 50.0, 10, PHONE_SUB)

	# --- THUMB-ZONE ACTION LABEL (buttons automatically sit cleanly below y = 450!) ---
	if not phone_actions.is_empty():
		var label_y : float = pos.y + rect.size.y - 64.0 - float(phone_actions.size()) * 58.0
		draw_string(bold, Vector2(pos.x + 24.0, label_y), "QUICK ACTIONS", HORIZONTAL_ALIGNMENT_LEFT, 200.0, 10, PHONE_SUB)
	else:
		var idle_note : Rect2 = Rect2(pos + Vector2(18.0, 412.0), Vector2(rect.size.x - 36.0, 144.0))
		draw_style_box(_box(Color(1.0, 1.0, 1.0, 0.04), PHONE_GLASS_B, 1, 1, 18), idle_note)
		var idle_head : String = "No Pending Requests"
		var idle_sub : String = "Visit B02 Vault to hide cash in Safe Stash."
		if has_active_warrant:
			idle_head = "Warrant Active — Intercept!"
			idle_sub = "Close [P] and Tase suspect (11m)."
		elif role_name == "Police":
			idle_head = "On Village Patrol"
			idle_sub = "Warrants & jail bribe offers appear here live."
		elif role_name == "Reporter":
			idle_head = "Press Wire Ready"
			idle_sub = "Press [C] to aim viewfinder & alert Police!"
		draw_string(bold, idle_note.position + Vector2(0.0, 64.0), idle_head, HORIZONTAL_ALIGNMENT_CENTER, idle_note.size.x, 16, ACCENT_CRIMSON.lightened(0.25) if has_active_warrant else PHONE_TEXT)
		draw_string(face, idle_note.position + Vector2(16.0, 90.0), idle_sub, HORIZONTAL_ALIGNMENT_CENTER, idle_note.size.x - 32.0, 13, PHONE_SUB)

	# --- BOTTOM HOME BAR & CLOSE HINT ---
	draw_string(bold, pos + Vector2(0.0, rect.size.y - 28.0), "Press P or ESC to pocket", HORIZONTAL_ALIGNMENT_CENTER, rect.size.x, 11, PHONE_SUB)
	draw_style_box(_box(Color(1.0, 1.0, 1.0, 0.45), Color.TRANSPARENT, 0, 0, 3), Rect2(pos + Vector2(rect.size.x * 0.5 - 52.0, rect.size.y - 12.0), Vector2(104.0, 4.0)))


# ==============================================================================
# 8. CRUCIAL OPENING MINISTRY GRANT SLIDER MODAL (POLITICIAN — FIRST 15s!)
# ==============================================================================
func _draw_opening_grant_modal():
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.07, 0.04, 0.02, 0.56))
	var rect : Rect2 = _grant_modal_rect()
	var pos : Vector2 = rect.position
	var bsize : Vector2 = rect.size

	var is_road_stage : bool = (grant_stage == 2)
	var advance_taka : int = _grant_advance_taka()
	var skim_taka : int = _grant_skim_taka(skim_pct)
	var builder_gets : int = advance_taka - skim_taka
	var actual_pct : int = int(round((100.0 * float(skim_taka)) / float(advance_taka))) if advance_taka > 0 else 0
	var builder_pct : int = 100 - actual_pct
	var is_risky : bool = actual_pct > 25
	var heat_est : int = 0 if skim_taka <= 0 else maxi(1, int(round(float(actual_pct) * (0.40 if is_risky else 0.32))))
	var grant_t0 : float = float(live.get("road_grant_start", 0.0)) if is_road_stage else float(live.get("start", 0.0))
	var left_sec : float = clampf(grant_t0 + 15.0 - now, 0.0, 15.0)
	var time_ratio : float = clampf(left_sec / 15.0, 0.0, 1.0)

	# Outer warm-cream cartoon board matching MainMenu & PlayerProfile!
	draw_style_box(_box(CREAM, INK, 4, 9, 26, 18), rect)

	# Top Header Banner with Chairman's 3D Clay Bust + Live 15s Countdown Bar!
	var banner_col : Color = ACCENT_CYAN if is_road_stage else ACCENT_GREEN
	var banner : Rect2 = Rect2(pos + Vector2(18.0, 18.0), Vector2(bsize.x - 36.0, 104.0))
	draw_style_box(_box(banner_col, INK, 3, 6, 18, 4), banner)
	draw_style_box(_box(Color(1.0, 1.0, 1.0, 0.16), Color.TRANSPARENT, 0, 0, 10), Rect2(banner.position + Vector2(14, 8), Vector2(banner.size.x - 28, 18)))

	var av_c : Vector2 = banner.position + Vector2(54.0, 48.0)
	draw_circle(av_c, 35.0, INK)
	draw_circle(av_c, 32.0, Color("#fff7dc"))
	draw_circle(av_c, 28.0, banner_col.lightened(0.18))
	var ch_tex : Texture2D = _get_portrait("chairman")
	if ch_tex != null:
		draw_texture_rect(ch_tex, Rect2(av_c - Vector2(29.0, 33.0), Vector2(58.0, 58.0)), false)
	draw_arc(av_c, 30.0, 0.05 * PI, 0.95 * PI, 32, Color("#fff7dc"), 4.0, true)

	var modal_heading : String = "ROAD GRANT DECISION" if is_road_stage else "BRIDGE GRANT DECISION"
	var proj_tag : String = "Project 2/2 (Village Road)" if is_road_stage else "Project 1/2 (Village Bridge)"
	_draw_text_pop(DISPLAY_FONT, modal_heading, banner.position + Vector2(104.0, 46.0), 31, Color.WHITE, 490.0, HORIZONTAL_ALIGNMENT_LEFT, 6)
	var grant_sub : String = "%s  ·  Secret Grant: ৳ %s BDT (Only YOU see this!)" % [proj_tag, _format_bdt(advance_taka)]
	_draw_text_pop(bold, grant_sub, banner.position + Vector2(104.0, 72.0), 13, Color.WHITE, 515.0, HORIZONTAL_ALIGNMENT_LEFT, 3)

	var urgent : bool = left_sec <= 4.0
	var timer_pill : Rect2 = Rect2(banner.position.x + banner.size.x - 122.0, banner.position.y + 18.0, 104.0, 46.0)
	draw_style_box(_box(ACCENT_CRIMSON if urgent else CREAM, INK, 3, 4, 14), timer_pill)
	_draw_text_pop(DISPLAY_FONT, "%ds" % ceili(left_sec), timer_pill.position + Vector2(0.0, 28.0), 24, Color.WHITE if urgent else INK, timer_pill.size.x, HORIZONTAL_ALIGNMENT_CENTER, 3 if urgent else 0)
	_draw_text_pop(bold, "TO DECIDE", timer_pill.position + Vector2(0.0, 40.0), 9, Color.WHITE if urgent else MUTED_INK, timer_pill.size.x, HORIZONTAL_ALIGNMENT_CENTER)

	var bar_track : Rect2 = Rect2(banner.position.x + 18.0, banner.position.y + banner.size.y - 16.0, banner.size.x - 36.0, 8.0)
	draw_style_box(_box(Color(0.09, 0.24, 0.14, 0.65), Color.TRANSPARENT, 0, 0, 4), bar_track)
	if time_ratio > 0.005:
		draw_style_box(_box(ACCENT_CRIMSON if urgent else Color("#fef08a"), Color.TRANSPARENT, 0, 0, 4), Rect2(bar_track.position, Vector2(bar_track.size.x * time_ratio, bar_track.size.y)))

	# --- LIVE SPLIT PREVIEW ROW (Builder Gets vs You Skim Now) ---
	var card_w : float = 362.0
	var card_h : float = 104.0
	var gap : float = 24.0
	var row_y : float = pos.y + 138.0

	# Left Preview Tile: Builder Receives
	var c1 : Rect2 = Rect2(pos.x + 26.0, row_y, card_w, card_h)
	draw_style_box(_box(CREAM_CARD, ACCENT_GREEN, 3, 5, 16, 3), c1)
	draw_string(bold, c1.position + Vector2(16.0, 25.0), "BUILDER RECEIVES  (MIN 45% FLOOR)", HORIZONTAL_ALIGNMENT_LEFT, card_w - 32.0, 11, MUTED_INK)
	_draw_text_pop(DISPLAY_FONT, _format_bdt(builder_gets), c1.position + Vector2(16.0, 64.0), 32, ACCENT_GREEN.darkened(0.24), 170.0)
	var b_num_w : float = DISPLAY_FONT.get_string_size(_format_bdt(builder_gets), HORIZONTAL_ALIGNMENT_LEFT, -1, 32).x
	draw_string(bold, c1.position + Vector2(24.0 + b_num_w, 61.0), "BDT", HORIZONTAL_ALIGNMENT_LEFT, 48.0, 13, MUTED_INK)
	var pct_pill1 : Rect2 = Rect2(c1.position.x + card_w - 78.0, c1.position.y + 38.0, 62.0, 28.0)
	draw_style_box(_box(ACCENT_GREEN, INK, 2, 2, 9), pct_pill1)
	_draw_text_pop(DISPLAY_FONT, "%d%%" % builder_pct, pct_pill1.position + Vector2(0.0, 20.0), 16, Color.WHITE, pct_pill1.size.x, HORIZONTAL_ALIGNMENT_CENTER, 3)
	draw_string(face, c1.position + Vector2(16.0, 88.0), "Builder only sees what arrives — not the secret total.", HORIZONTAL_ALIGNMENT_LEFT, card_w - 32.0, 12, MUTED_INK)

	# Right Preview Tile: You Skim Now
	var c2 : Rect2 = Rect2(pos.x + 26.0 + card_w + gap, row_y, card_w, card_h)
	var skim_border : Color = ACCENT_CRIMSON if is_risky else (ACCENT_GOLD if skim_taka > 0 else CREAM_LINE)
	var skim_bg : Color = Color("#fff1f2") if is_risky else (Color("#fff7e6") if skim_taka > 0 else CREAM_CARD)
	draw_style_box(_box(skim_bg, skim_border, 3, 5, 16, 3), c2)
	draw_string(bold, c2.position + Vector2(16.0, 25.0), "YOU SKIM UPFRONT", HORIZONTAL_ALIGNMENT_LEFT, 160.0, 11, MUTED_INK)

	var zone_pill : Rect2 = Rect2(c2.position.x + card_w - 134.0, c2.position.y + 10.0, 118.0, 22.0)
	var zone_col : Color = ACCENT_CRIMSON if is_risky else ACCENT_GREEN
	draw_style_box(_box(zone_col, INK, 2, 2, 8), zone_pill)
	_draw_text_pop(bold, "AUDIT RISK!" if is_risky else ("SAFE ZONE" if skim_taka > 0 else "100% FAIR"), zone_pill.position + Vector2(0.0, 15.0), 10, Color.WHITE, zone_pill.size.x, HORIZONTAL_ALIGNMENT_CENTER)

	var skim_str : String = ("+" + _format_bdt(skim_taka)) if skim_taka > 0 else "0"
	var skim_txt_col : Color = ACCENT_CRIMSON if is_risky else (Color("#c96f00") if skim_taka > 0 else INK)
	_draw_text_pop(DISPLAY_FONT, skim_str, c2.position + Vector2(16.0, 64.0), 32, skim_txt_col, 170.0)
	var s_num_w : float = DISPLAY_FONT.get_string_size(skim_str, HORIZONTAL_ALIGNMENT_LEFT, -1, 32).x
	draw_string(bold, c2.position + Vector2(24.0 + s_num_w, 61.0), "BDT  ·  +%d HEAT" % heat_est, HORIZONTAL_ALIGNMENT_LEFT, 160.0, 12, MUTED_INK)
	var risk_desc : String = "Zero Heat — completely immune to Builder audit."
	if is_risky:
		risk_desc = "Danger! If Builder audits, you lose 100% + 45s Warrant!"
	elif skim_taka > 0:
		risk_desc = "Plausible skim — stays safe even if Builder audits!"
	draw_string(face, c2.position + Vector2(16.0, 88.0), risk_desc, HORIZONTAL_ALIGNMENT_LEFT, card_w - 32.0, 12, ACCENT_CRIMSON.darkened(0.15) if is_risky else MUTED_INK)

	# --- INTERACTIVE 2-ZONE SKIM SLIDER PANEL (0% -> 25% SAFE | 26% -> 55% AUDIT RISK!) ---
	var s_card : Rect2 = Rect2(pos.x + 26.0, pos.y + 256.0, bsize.x - 52.0, 114.0)
	draw_style_box(_box(CREAM_CARD, INK, 3, 5, 16, 3), s_card)

	var track : Rect2 = Rect2(s_card.position.x + 24.0, s_card.position.y + 42.0, s_card.size.x - 48.0, 22.0)
	var safe_ratio : float = 25.0 / 55.0
	var cur_ratio : float = clampf(float(skim_pct) / 55.0, 0.0, 1.0)
	var split_x : float = track.position.x + track.size.x * safe_ratio

	# Top ruler callouts above slider track
	draw_string(bold, Vector2(track.position.x, s_card.position.y + 26.0), "0% FAIR", HORIZONTAL_ALIGNMENT_LEFT, 100.0, 12, ACCENT_GREEN.darkened(0.25))
	draw_string(bold, Vector2(split_x - 86.0, s_card.position.y + 26.0), "25% AUDIT THRESHOLD", HORIZONTAL_ALIGNMENT_CENTER, 172.0, 12, ACCENT_CRIMSON)
	draw_string(bold, Vector2(track.position.x + track.size.x - 130.0, s_card.position.y + 26.0), "55% MAX SKIM", HORIZONTAL_ALIGNMENT_RIGHT, 130.0, 12, MUTED_INK)

	# Background 2-zone track (soft green 0-25% | soft rose 25-55%)
	draw_style_box(_box(Color("#d1fae5"), INK, 2, 3, 11), track)
	draw_style_box(_box(Color("#fee2e2"), Color.TRANSPARENT, 0, 0, 9), Rect2(split_x, track.position.y + 2.0, track.position.x + track.size.x - split_x - 2.0, track.size.y - 5.0))

	# Filled active portion: Green across Safe Zone (0-25%) + Crimson overflow above 25% Audit Threshold!
	if cur_ratio > 0.005:
		var safe_end_x : float = minf(track.position.x + track.size.x * cur_ratio, split_x)
		var green_w : float = maxf(0.0, safe_end_x - (track.position.x + 2.0))
		if green_w > 2.0:
			draw_style_box(_box(ACCENT_GREEN, Color.TRANSPARENT, 0, 0, 9), Rect2(track.position + Vector2(2.0, 2.0), Vector2(green_w, track.size.y - 5.0)))
		if cur_ratio > safe_ratio:
			var red_end_x : float = track.position.x + (track.size.x - 2.0) * cur_ratio
			var red_w : float = maxf(6.0, red_end_x - split_x)
			draw_style_box(_box(ACCENT_CRIMSON, Color.TRANSPARENT, 0, 0, 6), Rect2(Vector2(split_x, track.position.y + 2.0), Vector2(red_w, track.size.y - 5.0)))

	# Bold 25% threshold marker tick across the track
	draw_line(Vector2(split_x, track.position.y - 5.0), Vector2(split_x, track.position.y + track.size.y + 5.0), INK, 3.0)

	# Bottom scale ticks
	for tick_pct in [0, 10, 20, 25, 35, 45, 55]:
		var tx : float = track.position.x + track.size.x * (float(tick_pct) / 55.0)
		draw_line(Vector2(tx, track.position.y + track.size.y + 4.0), Vector2(tx, track.position.y + track.size.y + 10.0), MUTED_INK, 2.0)
		draw_string(bold, Vector2(tx - 18.0, s_card.position.y + 92.0), "%d%%" % tick_pct, HORIZONTAL_ALIGNMENT_CENTER, 36.0, 11, ACCENT_CRIMSON if tick_pct == 25 else MUTED_INK)

	# Chunky Draggable Cartoon Thumb Knob showing exact current %!
	var thumb_x : float = track.position.x + track.size.x * cur_ratio
	var thumb_rect : Rect2 = Rect2(thumb_x - 29.0, track.position.y - 7.0, 58.0, 34.0)
	var knob_col : Color = ACCENT_CRIMSON if is_risky else (ACCENT_GOLD if skim_pct > 0 else ACCENT_GREEN)
	draw_style_box(_box(knob_col, INK, 3, 5, 12, 4), thumb_rect)
	_draw_text_pop(DISPLAY_FONT, "%d%%" % skim_pct, thumb_rect.position + Vector2(0.0, 23.0), 17, Color.WHITE, thumb_rect.size.x, HORIZONTAL_ALIGNMENT_CENTER, 3)

	# Clean helper footer with balanced spacing below the centered CTA button
	draw_string(bold, Vector2(pos.x, pos.y + bsize.y - 24.0), "Drag slider or press ← / →  ·  Auto-sends Fair Budget at 0s", HORIZONTAL_ALIGNMENT_CENTER, bsize.x, 13, MUTED_INK)


# ==============================================================================
# 9. BUILDER OPENING WORK FUND AUDIT MODAL (REPORT SKIM CHALLENGE — 20s!)
# ==============================================================================
func _draw_builder_audit_modal():
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.07, 0.04, 0.02, 0.56))
	var rect : Rect2 = _audit_modal_rect()
	var pos : Vector2 = rect.position
	var bsize : Vector2 = rect.size

	var is_road_stage : bool = (grant_stage == 2)
	var received_taka : int = int(live.get("road_grant_sent" if is_road_stage else "grant_sent", me.get("pocket_cash", 0)))
	var dead_key : String = "road_audit_deadline" if is_road_stage else "audit_deadline"
	var left_sec : float = clampf(float(live.get(dead_key, 0.0)) - now, 0.0, 20.0)
	var time_ratio : float = clampf(left_sec / 20.0, 0.0, 1.0)

	draw_style_box(_box(CREAM, INK, 4, 9, 26, 18), rect)

	# Top Header Banner (Warm Builder Amber for Bridge | Vivid Cyan for Road Project!)
	var a_banner_col : Color = ACCENT_CYAN if is_road_stage else ACCENT_AMBER
	var banner : Rect2 = Rect2(pos + Vector2(18.0, 18.0), Vector2(bsize.x - 36.0, 104.0))
	draw_style_box(_box(a_banner_col, INK, 3, 6, 18, 4), banner)
	draw_style_box(_box(Color(1.0, 1.0, 1.0, 0.18), Color.TRANSPARENT, 0, 0, 10), Rect2(banner.position + Vector2(14, 8), Vector2(banner.size.x - 28, 18)))

	var av_c : Vector2 = banner.position + Vector2(54.0, 48.0)
	draw_circle(av_c, 35.0, INK)
	draw_circle(av_c, 32.0, Color("#fff7dc"))
	draw_circle(av_c, 28.0, a_banner_col.lightened(0.18))
	var b_tex : Texture2D = _get_portrait("builder")
	if b_tex != null:
		draw_texture_rect(b_tex, Rect2(av_c - Vector2(29.0, 33.0), Vector2(58.0, 58.0)), false)
	draw_arc(av_c, 30.0, 0.05 * PI, 0.95 * PI, 32, Color("#fff7dc"), 4.0, true)

	var a_title : String = "ROAD FUND RECEIVED" if is_road_stage else "BRIDGE FUND RECEIVED"
	var a_proj : String = "Road Project (6 Segments)" if is_road_stage else "Bridge Project (5 Spans)"
	_draw_text_pop(DISPLAY_FONT, a_title, banner.position + Vector2(104.0, 46.0), 31, Color.WHITE, 460.0, HORIZONTAL_ALIGNMENT_LEFT, 6)
	var sub_txt : String = "%s  ·  Wired ৳ %s BDT (Range ৳ 8,000 – 14,000)" % [a_proj, _format_bdt(received_taka)]
	_draw_text_pop(bold, sub_txt, banner.position + Vector2(104.0, 72.0), 13, Color.WHITE, 495.0, HORIZONTAL_ALIGNMENT_LEFT, 3)

	var urgent : bool = left_sec <= 5.0
	var timer_pill : Rect2 = Rect2(banner.position.x + banner.size.x - 122.0, banner.position.y + 18.0, 104.0, 46.0)
	draw_style_box(_box(ACCENT_CRIMSON if urgent else CREAM, INK, 3, 4, 14), timer_pill)
	_draw_text_pop(DISPLAY_FONT, "%ds" % ceili(left_sec), timer_pill.position + Vector2(0.0, 28.0), 24, Color.WHITE if urgent else INK, timer_pill.size.x, HORIZONTAL_ALIGNMENT_CENTER, 3 if urgent else 0)
	_draw_text_pop(bold, "TO AUDIT", timer_pill.position + Vector2(0.0, 40.0), 9, Color.WHITE if urgent else MUTED_INK, timer_pill.size.x, HORIZONTAL_ALIGNMENT_CENTER)

	var bar_track : Rect2 = Rect2(banner.position.x + 18.0, banner.position.y + banner.size.y - 16.0, banner.size.x - 36.0, 8.0)
	draw_style_box(_box(Color(0.28, 0.16, 0.04, 0.55), Color.TRANSPARENT, 0, 0, 4), bar_track)
	if time_ratio > 0.005:
		draw_style_box(_box(ACCENT_CRIMSON if urgent else Color("#fffbeb"), Color.TRANSPARENT, 0, 0, 4), Rect2(bar_track.position, Vector2(bar_track.size.x * time_ratio, bar_track.size.y)))

	# Center Comparison & Audit Rules Box (y = 138..270)
	var info_card : Rect2 = Rect2(pos.x + 24.0, pos.y + 138.0, bsize.x - 48.0, 132.0)
	draw_style_box(_box(CREAM_CARD, INK, 3, 5, 16, 3), info_card)

	draw_string(bold, info_card.position + Vector2(20.0, 28.0), "AMOUNT YOU RECEIVED", HORIZONTAL_ALIGNMENT_LEFT, 220.0, 11, MUTED_INK)
	_draw_text_pop(DISPLAY_FONT, "৳ %s BDT" % _format_bdt(received_taka), info_card.position + Vector2(20.0, 62.0), 30, INK, 240.0)

	# Visual suspicion gauge on right half of info box (3,600 floor -> 14,000 max)
	var g_x : float = info_card.position.x + 286.0
	var g_w : float = info_card.size.x - 308.0
	var g_track : Rect2 = Rect2(g_x, info_card.position.y + 38.0, g_w, 16.0)
	draw_string(bold, Vector2(g_x, info_card.position.y + 26.0), "৳ 3.6k MIN", HORIZONTAL_ALIGNMENT_LEFT, 90.0, 10, ACCENT_CRIMSON)
	draw_string(bold, Vector2(g_x, info_card.position.y + 26.0), "POSSIBLE RANGE", HORIZONTAL_ALIGNMENT_CENTER, g_w, 10, MUTED_INK)
	draw_string(bold, Vector2(g_x + g_w - 90.0, info_card.position.y + 26.0), "৳ 14k MAX", HORIZONTAL_ALIGNMENT_RIGHT, 90.0, 10, ACCENT_GREEN.darkened(0.2))
	draw_style_box(_box(Color("#e6dcc8"), INK, 2, 2, 8), g_track)
	var g_ratio : float = clampf((float(received_taka) - 3600.0) / 10400.0, 0.0, 1.0)
	var marker_x : float = g_track.position.x + g_track.size.x * g_ratio
	draw_style_box(_box(ACCENT_CRIMSON if received_taka < 8000 else ACCENT_GREEN, Color.TRANSPARENT, 0, 0, 6), Rect2(g_track.position + Vector2(2, 2), Vector2(maxf(12.0, (g_track.size.x - 4.0) * g_ratio), g_track.size.y - 4.0)))
	draw_circle(Vector2(marker_x, g_track.position.y + 8.0), 8.0, INK)
	draw_circle(Vector2(marker_x, g_track.position.y + 8.0), 5.0, ACCENT_GOLD)

	# 2 clear outcome rules right underneath
	draw_circle(info_card.position + Vector2(26.0, 88.0), 5.0, ACCENT_GREEN)
	draw_string(bold, info_card.position + Vector2(38.0, 93.0), "If Chairman skimmed > 25%: You recover 100% of the full grant + Police get a 45s Warrant!", HORIZONTAL_ALIGNMENT_LEFT, info_card.size.x - 54.0, 13, INK)
	draw_circle(info_card.position + Vector2(26.0, 112.0), 5.0, ACCENT_CRIMSON)
	draw_string(face, info_card.position + Vector2(38.0, 117.0), "If Chairman was honest or skimmed ≤ 25%: False audit costs you a ৳ 1,500 BDT fine.", HORIZONTAL_ALIGNMENT_LEFT, info_card.size.x - 54.0, 13, MUTED_INK)

	# Footer well below the raised buttons (buttons sit cleanly at y = 292..348!)
	draw_string(bold, Vector2(pos.x, pos.y + bsize.y - 24.0), "Auto-accepts funds at 0s  ·  Click a button or press [1] / [2]", HORIZONTAL_ALIGNMENT_CENTER, bsize.x, 13, MUTED_INK)


# ==============================================================================
# 10. CARTOON END-OF-MATCH RANKING BOARD (MATCHES PLAYERPROFILE.TSCN!)
# ==============================================================================
func _draw_summary(center : Vector2):
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.07, 0.04, 0.02, 0.72))
	var bsize : Vector2 = Vector2(752.0, 610.0)
	var pos : Vector2 = center - bsize * 0.5
	draw_style_box(_box(CREAM, INK, 4, 9, 26, 16), Rect2(pos, bsize))

	var ordered_players : Array = seats.values()
	ordered_players.sort_custom(func(a : Dictionary, b : Dictionary) -> bool:
		var ra : int = int(a.get("final_rank", 99))
		var rb : int = int(b.get("final_rank", 99))
		if ra <= 0:
			ra = 99
		if rb <= 0:
			rb = 99
		if ra != rb:
			return ra < rb
		return int(a.get("final_score", 0)) > int(b.get("final_score", 0))
	)

	var top_player : Dictionary = ordered_players[0] if not ordered_players.is_empty() else me
	var i_won : bool = (int(top_player.get("user_id", -1)) == int(me.get("user_id", -2)))
	var banner_col : Color = ACCENT_GOLD if i_won else _role_color(str(top_player.get("role", "Police")))
	var winner_text : String = "YOU WON #1!" if i_won else ("%s WINS!" % str(top_player.get("display_name", "Player")).to_upper())
	var banner_rect : Rect2 = Rect2(pos + Vector2(18.0, 18.0), Vector2(bsize.x - 36.0, 112.0))
	draw_style_box(_box(banner_col, INK, 3, 6, 18, 4), banner_rect)
	draw_style_box(_box(Color(1.0, 1.0, 1.0, 0.18), Color.TRANSPARENT, 0, 0, 10), Rect2(banner_rect.position + Vector2(14, 8), Vector2(banner_rect.size.x - 28, 20)))

	_draw_text_pop(DISPLAY_FONT, winner_text, banner_rect.position + Vector2(0.0, 60.0), 42, Color.WHITE, banner_rect.size.x, HORIZONTAL_ALIGNMENT_CENTER, 7)
	var sub_line : String = "1st Place  ·  %s  ·  %s pts" % [
		str(top_player.get("role", "Villager")),
		_format_bdt(int(top_player.get("final_score", 0)))
	]
	_draw_text_pop(bold, sub_line, banner_rect.position + Vector2(0.0, 94.0), 16, Color.WHITE, banner_rect.size.x, HORIZONTAL_ALIGNMENT_CENTER, 3)

	for row_idx in range(mini(5, ordered_players.size())):
		var p : Dictionary = ordered_players[row_idx] as Dictionary
		var rank_num : int = int(p.get("final_rank", row_idx + 1))
		if rank_num <= 0:
			rank_num = row_idx + 1
		var is_me : bool = (int(me.get("user_id", -1)) == int(p.get("user_id", -2)))
		var row_y : float = 148.0 + 68.0 * float(row_idx)
		var row_rect : Rect2 = Rect2(pos + Vector2(24.0, row_y), Vector2(bsize.x - 48.0, 58.0))
		draw_style_box(_box(Color("#ecfdf5") if is_me else CREAM_CARD, ACCENT_GREEN if is_me else CREAM_LINE, 3 if is_me else 2, 4, 14), row_rect)

		var medal_col : Color = ACCENT_GOLD if rank_num == 1 else (ACCENT_CYAN if rank_num == 2 else (ACCENT_AMBER if rank_num == 3 else Color("#6e655c")))
		var medal_rect : Rect2 = Rect2(row_rect.position + Vector2(12.0, 9.0), Vector2(44.0, 38.0))
		draw_style_box(_box(medal_col, INK, 2, 3, 10), medal_rect)
		_draw_text_pop(DISPLAY_FONT, "#%d" % rank_num, medal_rect.position + Vector2(0.0, 27.0), 20, Color.WHITE, 44.0, HORIZONTAL_ALIGNMENT_CENTER, 4)

		var nm : String = str(p.get("display_name", "Player")) + ("  (YOU)" if is_me else "")
		draw_string(bold, row_rect.position + Vector2(70.0, 35.0), nm, HORIZONTAL_ALIGNMENT_LEFT, 246.0, 19, INK)
		draw_string(bold, row_rect.position + Vector2(328.0, 35.0), str(p.get("role", "")), HORIZONTAL_ALIGNMENT_LEFT, 160.0, 17, _role_color(str(p.get("role", ""))).darkened(0.18))
		draw_string(bold, row_rect.position + Vector2(500.0, 35.0), _format_bdt(int(p.get("final_score", 0))) + " pts", HORIZONTAL_ALIGNMENT_RIGHT, 186.0, 20, Color("#c96f00") if rank_num == 1 else INK)
