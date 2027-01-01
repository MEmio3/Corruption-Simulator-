# File: godot_client/scripts/menu_pop_button.gd
# Purpose: Glossy skewed cartoon button paired with genuine Iconify Solar Bold Duotone SVG icons
#          in a tightly centered icon+label lockup (LilitaOne font, cartoon shadow, shine sweep & bounce).
class_name MenuPopButton
extends Button

const ICON_SVG_PATHS : Dictionary = {
	"play":    "res://ui/icons/play.svg",
	"host":    "res://ui/icons/host.svg",
	"join":    "res://ui/icons/join.svg",
	"explore": "res://ui/icons/explore.svg",
	"user":    "res://ui/icons/user.svg",
	"back":    "res://ui/icons/back.svg",
	"leave":   "res://ui/icons/leave.svg",
	"copy":    "res://ui/icons/copy.svg",
	"check":   "res://ui/icons/check.svg",
	"lock":    "res://ui/icons/lock.svg",
	"globe":   "res://ui/icons/globe.svg",
	"users":   "res://ui/icons/users.svg",
	"clock":   "res://ui/icons/clock.svg",
	"shield":  "res://ui/icons/shield.svg",
	"bot":     "res://ui/icons/bot.svg",
	"refresh": "res://ui/icons/refresh.svg",
}

var shine_overlay_rect : ColorRect = ColorRect.new()
var caption_label_node : Label = null
var elapsed_seconds : float = 0.0
var shine_burst_timer : float = 1.0
var active_bounce_tween : Tween = null
var base_scale_vector : Vector2 = Vector2.ONE
var outline_shade_color : Color = Color("#251638")
var is_hero_pulse_button : bool = false
var _signals_connected : bool = false


func _apply_button_styles(button_fill_color : Color):
	var button_states : Array[String] = ["normal", "hover", "pressed", "focus", "hover_pressed", "disabled"]
	for i in range(button_states.size()):
		var state_name : String = button_states[i]
		var button_style : StyleBoxFlat = StyleBoxFlat.new()
		button_style.set_corner_radius_all(22)
		button_style.skew = Vector2(0.08, 0.0)
		button_style.bg_color = button_fill_color
		button_style.set_border_width_all(4)
		button_style.border_color = Color.WHITE
		button_style.shadow_color = Color("#150e30c9")
		button_style.shadow_size = 7
		button_style.shadow_offset = Vector2(4, 9)
		button_style.border_width_bottom = 8
		if state_name == "hover":
			button_style.bg_color = button_fill_color.lightened(0.14)
			button_style.shadow_offset.y = 13
		elif state_name == "pressed" or state_name == "hover_pressed":
			button_style.shadow_offset.y = 2
			button_style.border_width_bottom = 3
		elif state_name == "focus":
			button_style.bg_color = Color.TRANSPARENT
			button_style.border_color = Color("#ffec7a")
			button_style.shadow_size = 0
			button_style.border_width_bottom = 4
		elif state_name == "disabled":
			button_style.bg_color = button_fill_color.darkened(0.08)
			button_style.border_color = Color(0.84, 0.84, 0.88, 0.65)
			button_style.shadow_size = 4
			button_style.shadow_offset = Vector2(2, 5)
			button_style.border_width_bottom = 5
		add_theme_stylebox_override(state_name, button_style)


# Update an existing MenuPopButton's caption, color, pulse, and disabled state without rebuilding children
func update_pop_button_state(
	caption_text : String,
	button_fill_color : Color,
	enable_hero_pulse : bool,
	is_button_disabled : bool
):
	disabled = is_button_disabled
	is_hero_pulse_button = enable_hero_pulse and not is_button_disabled
	_apply_button_styles(button_fill_color)
	if caption_label_node != null and is_instance_valid(caption_label_node):
		caption_label_node.text = caption_text
	if is_button_disabled:
		mouse_default_cursor_shape = Control.CURSOR_ARROW
		shine_overlay_rect.visible = false
		scale = Vector2.ONE
		rotation = 0.0
	else:
		mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		shine_overlay_rect.visible = true


# Configure caption, Solar Bold Duotone SVG icon, fill color, font, and size after setting position & size
func setup_pop_button(
	caption_text : String,
	button_fill_color : Color,
	display_font : Font,
	font_size_points : int,
	icon_type_name : String = "",
	enable_hero_pulse : bool = false,
	animate_slide_in : bool = true
):
	is_hero_pulse_button = enable_hero_pulse
	text = ""
	pivot_offset = size * 0.5
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_apply_button_styles(button_fill_color)

	# Sweeping glossy specular shine band
	shine_overlay_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	shine_overlay_rect.position = Vector2(18, 6)
	shine_overlay_rect.size = size - Vector2(36, 16)
	var shine_shader : Shader = load("res://ui/shaders/shine.gdshader") as Shader
	if shine_shader != null:
		var shine_material : ShaderMaterial = ShaderMaterial.new()
		shine_material.shader = shine_shader
		shine_overlay_rect.material = shine_material
	if shine_overlay_rect.get_parent() == null:
		add_child(shine_overlay_rect)

	# Optically centered icon + label lockup (zero awkward left-margin gap!)
	var content_row : HBoxContainer = HBoxContainer.new()
	content_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	content_row.alignment = BoxContainer.ALIGNMENT_CENTER
	content_row.position = Vector2(0.0, -2.0)
	content_row.size = size
	content_row.add_theme_constant_override("separation", 14)
	add_child(content_row)

	var icon_path : String = str(ICON_SVG_PATHS.get(icon_type_name, ""))
	if icon_path != "" and ResourceLoader.exists(icon_path):
		var icon_texture : Texture2D = load(icon_path) as Texture2D
		if icon_texture != null:
			var icon_pixel_size : float = clampf(float(font_size_points) * 1.12, 26.0, 42.0)
			var icon_holder : Control = Control.new()
			icon_holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
			icon_holder.custom_minimum_size = Vector2(icon_pixel_size, icon_pixel_size)
			icon_holder.size_flags_vertical = Control.SIZE_SHRINK_CENTER

			# Soft dark cartoon drop-shadow behind the duotone SVG for rich contrast
			var shadow_rect : TextureRect = TextureRect.new()
			shadow_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
			shadow_rect.texture = icon_texture
			shadow_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			shadow_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			shadow_rect.position = Vector2(2.0, 3.0)
			shadow_rect.size = Vector2(icon_pixel_size, icon_pixel_size)
			shadow_rect.modulate = Color("#251638b8")
			icon_holder.add_child(shadow_rect)

			var icon_rect : TextureRect = TextureRect.new()
			icon_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
			icon_rect.texture = icon_texture
			icon_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			icon_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			icon_rect.position = Vector2.ZERO
			icon_rect.size = Vector2(icon_pixel_size, icon_pixel_size)
			icon_holder.add_child(icon_rect)

			content_row.add_child(icon_holder)

	var caption_label : Label = Label.new()
	caption_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	caption_label.text = caption_text
	caption_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	caption_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	if display_font != null:
		caption_label.add_theme_font_override("font", display_font)
	caption_label.add_theme_font_size_override("font_size", font_size_points)
	caption_label.add_theme_color_override("font_color", Color.WHITE)
	caption_label.add_theme_color_override("font_outline_color", outline_shade_color)
	caption_label.add_theme_constant_override("outline_size", 6)
	caption_label.add_theme_color_override("font_shadow_color", Color("#1e1030b0"))
	caption_label.add_theme_constant_override("shadow_offset_y", 3)
	content_row.add_child(caption_label)
	caption_label_node = caption_label

	if animate_slide_in:
		play_slide_in_animation()
	if not _signals_connected:
		_signals_connected = true
		mouse_entered.connect(_on_hover_bounce.bind(1.055))
		mouse_exited.connect(_on_hover_bounce.bind(1.0))
		button_down.connect(_on_hover_bounce.bind(0.92))
		button_up.connect(_on_hover_bounce.bind(1.0))


func _on_hover_bounce(target_scale_factor : float):
	if disabled:
		return
	if target_scale_factor > 1.0:
		shine_burst_timer = 0.0
	if active_bounce_tween != null:
		active_bounce_tween.kill()
	active_bounce_tween = create_tween()

	var bounce_duration : float = 0.16
	var tilt_angle : float = 0.0
	if target_scale_factor < 1.0:
		bounce_duration = 0.055
	elif target_scale_factor > 1.0:
		tilt_angle = -0.020

	active_bounce_tween.set_parallel(true)
	active_bounce_tween.tween_property(self, "rotation", tilt_angle, bounce_duration)
	active_bounce_tween.tween_property(self, "scale", base_scale_vector * target_scale_factor, bounce_duration).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func play_slide_in_animation():
	var resting_position : Vector2 = position
	position.x = resting_position.x - 64.0
	modulate.a = 0.0
	var enter_tween : Tween = create_tween()
	enter_tween.tween_interval(minf(0.16, 0.04 * float(get_index())))
	enter_tween.tween_property(self, "position", resting_position, 0.28).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	enter_tween.parallel().tween_property(self, "modulate:a", 1.0, 0.14)


func _process(delta_seconds : float):
	elapsed_seconds = elapsed_seconds + delta_seconds
	shine_burst_timer = shine_burst_timer + delta_seconds
	var sweep_cycle : float = fmod(elapsed_seconds + 3.4 - 0.38 * float(get_index()), 4.2)
	if shine_burst_timer < 0.6:
		sweep_cycle = shine_burst_timer * 1.45
	if shine_overlay_rect.material is ShaderMaterial:
		(shine_overlay_rect.material as ShaderMaterial).set_shader_parameter("progress", sweep_cycle * 1.8 - 0.17)
	if is_hero_pulse_button and not disabled and not is_hovered() and not has_focus():
		var pulse_wave : float = maxf(0.0, 1.0 - absf(sweep_cycle - 0.3) * 2.6)
		scale = Vector2.ONE * (1.0 + 0.032 * pulse_wave)
