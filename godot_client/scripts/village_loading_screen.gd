# File: godot_client/scripts/village_loading_screen.gd
# Purpose: Game-matched cartoon Village Loading Screen owned by GameSession autoload.
#          Covers scene transition + chunked building/NPC spawning + initial GPU shader
#          warmup so entering Village_Map_corruption never freezes or feels laggy.
class_name VillageLoadingScreen
extends CanvasLayer

const INK : Color = Color("#241712")
const CREAM : Color = Color("#fffaf0")
const CREAM_SUB : Color = Color("#f6ecda")
const TRACK_BG : Color = Color("#2d1e19")
const GOLD : Color = Color("#ffae24")
const EMERALD : Color = Color("#1ec76b")

const PORTRAIT_PATHS : Dictionary = {
	"Builder":    "res://ui/art/portraits/portrait_builder.png",
	"Chairman":   "res://ui/art/portraits/portrait_chairman.png",
	"Police":     "res://ui/art/portraits/portrait_police.png",
	"Reporter":   "res://ui/art/portraits/portrait_reporter.png",
	"Wholesaler": "res://ui/art/portraits/portrait_wholesaler.png",
}

const VILLAGE_TIPS : Array[String] = [
	"Press [1] Morning, [2] Afternoon, or [3] Golden Sunset anytime to swap sky lighting & pre-baked shadows.",
	"Press [F3] to switch LOW (100% pre-baked shadows, max FPS), MED (hybrid 38m + baked), or HIGH.",
	"Visit B24 Ferry Ghat on the river to buy a 500 BDT ticket and cross to the North Bank.",
	"Press [Tab] during Explore mode to teleport between all 8 village landmarks instantly.",
	"Press [V] during Explore mode to switch between walking and free aerial fly-camera.",
]

var _display_font : Font = null
var _root : Control = null
var _bg_tex_rect : TextureRect = null
var _card_panel : PanelContainer = null
var _ribbon_panel : PanelContainer = null
var _ribbon_label : Label = null
var _portrait_circle : PanelContainer = null
var _portrait_tex : TextureRect = null
var _title_label : Label = null
var _subtitle_label : Label = null
var _bar_track : Panel = null
var _bar_fill : Panel = null
var _bar_shine : ColorRect = null
var _pct_label : Label = null
var _stage_label : Label = null
var _tip_label : Label = null

var _target_progress : float = 0.0
var _display_progress : float = 0.0
var _accent_color : Color = EMERALD
var _fade_tween : Tween = null
var _pulse_time : float = 0.0


func _ready():
	layer = 120
	visible = false
	_display_font = load("res://ui/fonts/LilitaOne.ttf") as Font
	_build_ui()


func _build_ui():
	_root = Control.new()
	_root.name = "VillageLoadingRoot"
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_root)

	# Solid warm-sky fallback so underlying 3D scene never bleeds through while loading
	var solid_bg : ColorRect = ColorRect.new()
	solid_bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	solid_bg.color = Color("#2e6fa8")
	_root.add_child(solid_bg)

	# Full-bleed sunny illustrated village river backdrop (exact match to PlayerProfile!)
	_bg_tex_rect = TextureRect.new()
	_bg_tex_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_bg_tex_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_bg_tex_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	if ResourceLoader.exists("res://ui/art/profile_bg.png"):
		_bg_tex_rect.texture = load("res://ui/art/profile_bg.png") as Texture2D
	_root.add_child(_bg_tex_rect)

	# Soft warm sunset scrim so the cream comic card pops cleanly
	var scrim : ColorRect = ColorRect.new()
	scrim.set_anchors_preset(Control.PRESET_FULL_RECT)
	scrim.color = Color(0.10, 0.08, 0.06, 0.28)
	scrim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(scrim)

	# Centered comic cream card
	var center_box : CenterContainer = CenterContainer.new()
	center_box.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.add_child(center_box)

	var card_anchor : Control = Control.new()
	card_anchor.custom_minimum_size = Vector2(760.0, 388.0)
	center_box.add_child(card_anchor)

	_card_panel = PanelContainer.new()
	_card_panel.position = Vector2(0.0, 36.0)
	_card_panel.size = Vector2(760.0, 352.0)
	var card_sb : StyleBoxFlat = StyleBoxFlat.new()
	card_sb.bg_color = CREAM
	card_sb.border_color = INK
	card_sb.set_border_width_all(4)
	card_sb.set_corner_radius_all(26)
	card_sb.shadow_color = Color(INK.r, INK.g, INK.b, 0.55)
	card_sb.shadow_size = 0
	card_sb.shadow_offset = Vector2(0.0, 9.0)
	card_sb.content_margin_left = 34.0
	card_sb.content_margin_right = 34.0
	card_sb.content_margin_top = 42.0
	card_sb.content_margin_bottom = 26.0
	_card_panel.add_theme_stylebox_override("panel", card_sb)
	card_anchor.add_child(_card_panel)

	# Break-out circular character medallion resting cleanly on the top-left corner of the card!
	_portrait_circle = PanelContainer.new()
	_portrait_circle.position = Vector2(24.0, -4.0)
	_portrait_circle.size = Vector2(102.0, 102.0)
	var port_sb : StyleBoxFlat = StyleBoxFlat.new()
	port_sb.bg_color = Color("#fff3d6")
	port_sb.border_color = INK
	port_sb.set_border_width_all(4)
	port_sb.set_corner_radius_all(51)
	port_sb.shadow_color = Color(INK.r, INK.g, INK.b, 0.48)
	port_sb.shadow_offset = Vector2(0.0, 5.0)
	port_sb.content_margin_left = 4.0
	port_sb.content_margin_right = 4.0
	port_sb.content_margin_top = 4.0
	port_sb.content_margin_bottom = 4.0
	_portrait_circle.add_theme_stylebox_override("panel", port_sb)
	card_anchor.add_child(_portrait_circle)

	var clip_panel : Panel = Panel.new()
	clip_panel.clip_children = CanvasItem.CLIP_CHILDREN_AND_DRAW
	var clip_sb : StyleBoxFlat = StyleBoxFlat.new()
	clip_sb.bg_color = Color("#fff3d6")
	clip_sb.set_corner_radius_all(47)
	clip_panel.add_theme_stylebox_override("panel", clip_sb)
	_portrait_circle.add_child(clip_panel)

	_portrait_tex = TextureRect.new()
	_portrait_tex.set_anchors_preset(Control.PRESET_FULL_RECT)
	_portrait_tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_portrait_tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	clip_panel.add_child(_portrait_tex)

	# Top floating colored ribbon badge beside medallion
	_ribbon_panel = PanelContainer.new()
	_ribbon_panel.position = Vector2(138.0, 14.0)
	_ribbon_panel.size = Vector2(310.0, 42.0)
	var rib_sb : StyleBoxFlat = StyleBoxFlat.new()
	rib_sb.bg_color = EMERALD
	rib_sb.border_color = INK
	rib_sb.set_border_width_all(3)
	rib_sb.set_corner_radius_all(14)
	rib_sb.shadow_color = Color(INK.r, INK.g, INK.b, 0.45)
	rib_sb.shadow_offset = Vector2(0.0, 4.0)
	rib_sb.content_margin_left = 18.0
	rib_sb.content_margin_right = 18.0
	rib_sb.content_margin_top = 4.0
	rib_sb.content_margin_bottom = 4.0
	_ribbon_panel.add_theme_stylebox_override("panel", rib_sb)
	card_anchor.add_child(_ribbon_panel)

	_ribbon_label = _make_label("ENTERING VILLAGE", 20, Color.WHITE, 4)
	_ribbon_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_ribbon_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_ribbon_panel.add_child(_ribbon_label)

	# Card inner stack
	var col : VBoxContainer = VBoxContainer.new()
	col.add_theme_constant_override("separation", 12)
	_card_panel.add_child(col)

	var header_pad : MarginContainer = MarginContainer.new()
	header_pad.add_theme_constant_override("margin_left", 104)
	col.add_child(header_pad)

	var header_col : VBoxContainer = VBoxContainer.new()
	header_col.add_theme_constant_override("separation", 2)
	header_pad.add_child(header_col)

	_title_label = _make_label("SONARGAON VILLAGE", 38, INK, 0)
	_title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	header_col.add_child(_title_label)

	_subtitle_label = _make_label("Free Village Tour · 42 Handcrafted Landmarks", 19, Color("#6a5143"), 0)
	_subtitle_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	header_col.add_child(_subtitle_label)

	# Spacer
	var sp1 : Control = Control.new()
	sp1.custom_minimum_size = Vector2(0.0, 10.0)
	col.add_child(sp1)

	# Stage caption + percentage row
	var status_row : HBoxContainer = HBoxContainer.new()
	col.add_child(status_row)

	_stage_label = _make_label("Preparing village terrain & shadows...", 20, Color("#4a342a"), 0)
	_stage_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_stage_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	status_row.add_child(_stage_label)

	_pct_label = _make_label("0%", 24, INK, 0)
	_pct_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	status_row.add_child(_pct_label)

	# Chunky comic progress bar
	var bar_holder : Control = Control.new()
	bar_holder.custom_minimum_size = Vector2(692.0, 34.0)
	col.add_child(bar_holder)

	_bar_track = Panel.new()
	_bar_track.position = Vector2.ZERO
	_bar_track.size = Vector2(692.0, 34.0)
	var track_sb : StyleBoxFlat = StyleBoxFlat.new()
	track_sb.bg_color = TRACK_BG
	track_sb.border_color = INK
	track_sb.set_border_width_all(3)
	track_sb.set_corner_radius_all(17)
	_bar_track.add_theme_stylebox_override("panel", track_sb)
	bar_holder.add_child(_bar_track)

	_bar_fill = Panel.new()
	_bar_fill.position = Vector2(4.0, 4.0)
	_bar_fill.size = Vector2(28.0, 26.0)
	var fill_sb : StyleBoxFlat = StyleBoxFlat.new()
	fill_sb.bg_color = EMERALD
	fill_sb.set_corner_radius_all(13)
	_bar_fill.add_theme_stylebox_override("panel", fill_sb)
	bar_holder.add_child(_bar_fill)

	_bar_shine = ColorRect.new()
	_bar_shine.position = Vector2(10.0, 4.0)
	_bar_shine.size = Vector2(14.0, 7.0)
	_bar_shine.color = Color(1.0, 1.0, 1.0, 0.34)
	_bar_shine.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bar_fill.add_child(_bar_shine)

	# Spacer
	var sp2 : Control = Control.new()
	sp2.custom_minimum_size = Vector2(0.0, 6.0)
	col.add_child(sp2)

	# Warm cream tip pill at the bottom of the card
	var tip_panel : PanelContainer = PanelContainer.new()
	var tip_sb : StyleBoxFlat = StyleBoxFlat.new()
	tip_sb.bg_color = CREAM_SUB
	tip_sb.border_color = Color("#d9c8ac")
	tip_sb.set_border_width_all(2)
	tip_sb.set_corner_radius_all(14)
	tip_sb.content_margin_left = 18.0
	tip_sb.content_margin_right = 18.0
	tip_sb.content_margin_top = 10.0
	tip_sb.content_margin_bottom = 10.0
	tip_panel.add_theme_stylebox_override("panel", tip_sb)
	col.add_child(tip_panel)

	_tip_label = _make_label(VILLAGE_TIPS[0], 16, Color("#5a4336"), 0)
	_tip_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_tip_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tip_panel.add_child(_tip_label)


func _make_label(text_str : String, font_sz : int, col : Color, outline_sz : int) -> Label:
	var lbl : Label = Label.new()
	lbl.text = text_str
	if _display_font != null:
		lbl.add_theme_font_override("font", _display_font)
	lbl.add_theme_font_size_override("font_size", font_sz)
	lbl.add_theme_color_override("font_color", col)
	if outline_sz > 0:
		lbl.add_theme_constant_override("outline_size", outline_sz)
		lbl.add_theme_color_override("font_outline_color", INK)
	return lbl


func show_loading(
	ribbon_text : String,
	title_text : String,
	subtitle_text : String,
	portrait_key : String = "Builder",
	accent_color : Color = EMERALD
):
	if _fade_tween != null and _fade_tween.is_valid():
		_fade_tween.kill()
	_accent_color = accent_color
	_target_progress = 0.05
	_display_progress = 0.04
	_pulse_time = 0.0

	_ribbon_label.text = ribbon_text.to_upper()
	_title_label.text = title_text.to_upper()
	_subtitle_label.text = subtitle_text
	_stage_label.text = "Preparing village..."
	_pct_label.text = "5%"
	_tip_label.text = "TIP · " + VILLAGE_TIPS[randi() % VILLAGE_TIPS.size()]

	var rib_sb : StyleBoxFlat = _ribbon_panel.get_theme_stylebox("panel") as StyleBoxFlat
	if rib_sb != null:
		rib_sb.bg_color = accent_color
	var fill_sb : StyleBoxFlat = _bar_fill.get_theme_stylebox("panel") as StyleBoxFlat
	if fill_sb != null:
		fill_sb.bg_color = accent_color

	var p_path : String = PORTRAIT_PATHS.get(portrait_key, PORTRAIT_PATHS["Builder"])
	if ResourceLoader.exists(p_path):
		_portrait_tex.texture = load(p_path) as Texture2D

	_root.modulate.a = 1.0
	visible = true
	_apply_bar_visual(0.05)


func set_progress(target_pct : float, stage_caption : String = ""):
	_target_progress = clampf(maxf(_target_progress, target_pct), 0.02, 1.0)
	if stage_caption != "":
		_stage_label.text = stage_caption
	# Immediately nudge bar forward so even during heavy frames progress visibly moves
	_display_progress = maxf(_display_progress, lerpf(_display_progress, _target_progress, 0.55))
	_apply_bar_visual(_display_progress)


func _process(delta : float):
	if not visible:
		return
	_pulse_time += delta
	_display_progress = lerpf(_display_progress, _target_progress, clampf(delta * 10.0, 0.0, 1.0))
	_apply_bar_visual(_display_progress)


func _apply_bar_visual(pct : float):
	var clamped : float = clampf(pct, 0.04, 1.0)
	var max_w : float = 684.0
	var fill_w : float = maxf(26.0, max_w * clamped)
	_bar_fill.size.x = fill_w
	_bar_shine.size.x = maxf(8.0, fill_w - 20.0)
	_pct_label.text = "%d%%" % int(round(clamped * 100.0))


func fade_out_and_hide():
	_target_progress = 1.0
	_display_progress = 1.0
	_apply_bar_visual(1.0)
	if _fade_tween != null and _fade_tween.is_valid():
		_fade_tween.kill()
	_fade_tween = create_tween()
	_fade_tween.tween_property(_root, "modulate:a", 0.0, 0.28).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_fade_tween.tween_callback(func():
		visible = false
		_root.modulate.a = 1.0
	)
