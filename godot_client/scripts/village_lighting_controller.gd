# File: godot_client/scripts/village_lighting_controller.gd
# Purpose: Controls sunlit rural Bangladeshi day lighting presets (Morning Mist, Sunlit Afternoon,
#          Golden Sunset), true 3D Volumetric Fog + Screen-Space Ambient Occlusion (SSAO),
#          dynamic [F3] Low-End Device Quality Tiers (LOW / MED / HIGH), and the sleek
#          Top-Right Live FPS + Frame-Time + VRAM/RAM Performance Counter.

extends Node

@export var sun_directional_light_path : NodePath
@export var world_environment_path : NodePath
@export var grading_overlay_rect_path : NodePath
@export var grass_field_path : NodePath
@export var horizon_vista_path : NodePath
@export var hud_layer_path : NodePath

var sun_directional_light : DirectionalLight3D = null
var world_environment_node : WorldEnvironment = null
var grading_overlay_rect : ColorRect = null
var grass_field_node : Node = null
var horizon_vista_node : Node = null
var hud_layer_node : CanvasLayer = null

# Active lighting phase: 1 = Morning Mist, 2 = Sunlit Village Afternoon (Default), 3 = Golden Sunset
var current_lighting_phase_number : int = 2
var is_film_grading_enabled : bool = true

# Low-end optimization tier: 0 = LOW (Max FPS), 1 = MEDIUM (Balanced Low-End Default), 2 = HIGH
var current_quality_tier : int = 1
const QUALITY_TIER_NAMES : Array = ["LOW", "MED", "HIGH"]

# Top-Right Live FPS Counter HUD elements
var fps_panel : PanelContainer = null
var fps_value_label : Label = null
var fps_detail_label : Label = null
var hud_update_accum : float = 0.0
var smoothed_frame_ms : float = 16.6


func _ready():
	if sun_directional_light_path != NodePath(""):
		sun_directional_light = get_node_or_null(sun_directional_light_path)
	if world_environment_path != NodePath(""):
		world_environment_node = get_node_or_null(world_environment_path)
	if grading_overlay_rect_path != NodePath(""):
		grading_overlay_rect = get_node_or_null(grading_overlay_rect_path)
	if grass_field_path != NodePath(""):
		grass_field_node = get_node_or_null(grass_field_path)
	if horizon_vista_path != NodePath(""):
		horizon_vista_node = get_node_or_null(horizon_vista_path)
	if hud_layer_path != NodePath(""):
		hud_layer_node = get_node_or_null(hud_layer_path)

	build_top_right_fps_counter()
	apply_lighting_phase(2)
	set_film_grading_enabled(true)
	apply_quality_tier(1)


# Build clean, compact Top-Right FPS + Frame-Time + VRAM/RAM + Quality Tier counter pill
func build_top_right_fps_counter():
	var parent_layer : Node = hud_layer_node
	if parent_layer == null:
		var cl : CanvasLayer = CanvasLayer.new()
		cl.name = "PerformanceHudLayer"
		cl.layer = 12
		add_child(cl)
		parent_layer = cl

	fps_panel = PanelContainer.new()
	fps_panel.name = "TopRightFpsCounterPanel"
	fps_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fps_panel.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	fps_panel.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	fps_panel.offset_top = 12.0
	fps_panel.offset_right = -14.0
	fps_panel.offset_left = -220.0
	fps_panel.offset_bottom = 66.0

	var style : StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = Color(0.08, 0.09, 0.13, 0.80)
	style.border_width_left = 1
	style.border_width_top = 1
	style.border_width_right = 1
	style.border_width_bottom = 1
	style.border_color = Color(0.86, 0.78, 0.62, 0.55)
	style.corner_radius_top_left = 7
	style.corner_radius_top_right = 7
	style.corner_radius_bottom_right = 7
	style.corner_radius_bottom_left = 7
	style.content_margin_left = 12.0
	style.content_margin_right = 12.0
	style.content_margin_top = 6.0
	style.content_margin_bottom = 6.0
	fps_panel.add_theme_stylebox_override("panel", style)

	var vbox : VBoxContainer = VBoxContainer.new()
	vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vbox.add_theme_constant_override("separation", 1)
	fps_panel.add_child(vbox)

	fps_value_label = Label.new()
	fps_value_label.name = "FpsMainLabel"
	fps_value_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	fps_value_label.add_theme_font_size_override("font_size", 18)
	fps_value_label.add_theme_color_override("font_color", Color("#6BFF95"))
	fps_value_label.text = "-- FPS  |  -- ms"
	vbox.add_child(fps_value_label)

	fps_detail_label = Label.new()
	fps_detail_label.name = "FpsDetailLabel"
	fps_detail_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	fps_detail_label.add_theme_font_size_override("font_size", 12)
	fps_detail_label.add_theme_color_override("font_color", Color("#EFE7D6"))
	fps_detail_label.text = "Quality [F3]: MED  |  VRAM -- MB"
	vbox.add_child(fps_detail_label)

	parent_layer.add_child(fps_panel)


func _process(delta : float):
	if fps_value_label == null:
		return
	var instant_ms : float = clamp(delta * 1000.0, 0.5, 500.0)
	smoothed_frame_ms = lerp(smoothed_frame_ms, instant_ms, 0.14)
	hud_update_accum += delta
	if hud_update_accum >= 0.20:
		hud_update_accum = 0.0
		refresh_fps_counter_text()


func refresh_fps_counter_text():
	if fps_value_label == null or fps_detail_label == null:
		return
	var live_fps : int = int(round(1000.0 / max(smoothed_frame_ms, 0.5)))
	fps_value_label.text = "%d FPS  |  %.1f ms" % [live_fps, smoothed_frame_ms]

	if live_fps >= 55:
		fps_value_label.add_theme_color_override("font_color", Color("#6BFF95"))
	elif live_fps >= 30:
		fps_value_label.add_theme_color_override("font_color", Color("#FFD666"))
	else:
		fps_value_label.add_theme_color_override("font_color", Color("#FF7A6B"))

	var vram_mb : float = float(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED)) / 1048576.0
	var ram_mb : float = float(OS.get_static_memory_usage()) / 1048576.0
	fps_detail_label.text = "Quality [F3]: %s  |  VRAM %.0fMB  RAM %.0fMB" % [
		QUALITY_TIER_NAMES[current_quality_tier], vram_mb, ram_mb
	]


# Cycle low-end performance preset live via [F3]: LOW -> MED -> HIGH
func cycle_quality_tier():
	apply_quality_tier((current_quality_tier + 1) % 3)


func apply_quality_tier(tier_index : int):
	current_quality_tier = clamp(tier_index, 0, 2)
	var vp : Viewport = get_viewport()
	var env : Environment = world_environment_node.environment if world_environment_node != null else null

	if current_quality_tier == 0:
		# LOW: Maximum FPS for low-end / integrated GPU laptops (Intel UHD / Vega / 2GB GPU)
		if vp != null:
			vp.msaa_3d = Viewport.MSAA_DISABLED
			vp.screen_space_aa = Viewport.SCREEN_SPACE_AA_FXAA
		if env != null:
			env.ssao_enabled = false
			env.volumetric_fog_enabled = false
			env.glow_enabled = false
		if sun_directional_light != null:
			sun_directional_light.directional_shadow_max_distance = 75.0
			sun_directional_light.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
		if grass_field_node != null and grass_field_node.has_method("set_low_end_grass_mode"):
			grass_field_node.set_low_end_grass_mode(true)
		if horizon_vista_node != null and horizon_vista_node.has_method("set_vista_tree_visibility_distance"):
			horizon_vista_node.set_vista_tree_visibility_distance(290.0)
	elif current_quality_tier == 2:
		# HIGH: Richer volumetric fog, stronger SSAO, 2x MSAA + FXAA, long shadows
		if vp != null:
			vp.msaa_3d = Viewport.MSAA_2X
			vp.screen_space_aa = Viewport.SCREEN_SPACE_AA_FXAA
		if env != null:
			env.ssao_enabled = true
			env.ssao_radius = 1.35
			env.ssao_intensity = 1.55
			env.ssao_power = 1.5
			env.volumetric_fog_enabled = true
			env.volumetric_fog_length = 260.0
			env.glow_enabled = true
		if sun_directional_light != null:
			sun_directional_light.directional_shadow_max_distance = 190.0
			sun_directional_light.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
		if grass_field_node != null and grass_field_node.has_method("set_low_end_grass_mode"):
			grass_field_node.set_low_end_grass_mode(false)
		if horizon_vista_node != null and horizon_vista_node.has_method("set_vista_tree_visibility_distance"):
			horizon_vista_node.set_vista_tree_visibility_distance(450.0)
	else:
		# MEDIUM (Default): Low-end-friendly sweet spot WITH Volumetric Fog + Half-Res SSAO + FXAA (no MSAA depth stall!)
		if vp != null:
			vp.msaa_3d = Viewport.MSAA_DISABLED
			vp.screen_space_aa = Viewport.SCREEN_SPACE_AA_FXAA
		if env != null:
			env.ssao_enabled = true
			env.ssao_radius = 1.15
			env.ssao_intensity = 1.35
			env.ssao_power = 1.45
			env.volumetric_fog_enabled = true
			env.volumetric_fog_length = 210.0
			env.glow_enabled = true
		if sun_directional_light != null:
			sun_directional_light.directional_shadow_max_distance = 120.0
			sun_directional_light.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
		if grass_field_node != null and grass_field_node.has_method("set_low_end_grass_mode"):
			grass_field_node.set_low_end_grass_mode(false)
		if horizon_vista_node != null and horizon_vista_node.has_method("set_vista_tree_visibility_distance"):
			horizon_vista_node.set_vista_tree_visibility_distance(330.0)

	# Re-apply current lighting phase so volumetric fog color/density syncs cleanly
	apply_lighting_phase(current_lighting_phase_number)
	refresh_fps_counter_text()


# Switch between the 3 crisp daylight & sunset phases (drives Sun, Sky Shader, Volumetric Fog & AO!)
func apply_lighting_phase(phase_number : int):
	current_lighting_phase_number = phase_number
	if sun_directional_light == null or world_environment_node == null:
		return

	var env : Environment = world_environment_node.environment
	if env == null:
		return

	var sky_shader_mat : ShaderMaterial = null
	if env.sky != null and env.sky.sky_material is ShaderMaterial:
		sky_shader_mat = env.sky.sky_material as ShaderMaterial

	# CRITICAL: Keep fog_sky_affect near 0 & volumetric_fog_sky_affect = 0 so our blue sky & clouds NEVER wash out!
	env.fog_enabled = true
	env.fog_mode = Environment.FOG_MODE_DEPTH
	env.fog_depth_begin = 135.0
	env.fog_depth_end = 980.0
	env.fog_density = 0.0018
	env.fog_sky_affect = 0.04

	env.volumetric_fog_sky_affect = 0.0
	env.volumetric_fog_gi_inject = 0.75
	env.volumetric_fog_anisotropy = 0.64
	env.volumetric_fog_detail_spread = 2.4
	env.volumetric_fog_ambient_inject = 0.35

	env.adjustment_enabled = true
	env.adjustment_brightness = 1.02
	env.adjustment_contrast = 1.04
	env.adjustment_saturation = 1.06

	if phase_number == 1:
		# Phase 1: Golden Rural Morning Mist (luminous cool sky, soft golden valley mist shafts)
		sun_directional_light.rotation_degrees = Vector3(-24.0, -34.0, 0.0)
		sun_directional_light.light_color = Color("#FFEDD0")
		sun_directional_light.light_energy = 1.48
		sun_directional_light.light_volumetric_fog_energy = 2.2
		sun_directional_light.shadow_blur = 1.6
		sun_directional_light.shadow_opacity = 0.78
		env.fog_light_color = Color("#D6E7F2")
		env.fog_sun_scatter = 0.42
		env.volumetric_fog_density = 0.0044
		env.volumetric_fog_albedo = Color("#EBF2F7")
		env.volumetric_fog_emission = Color("#243038")
		env.volumetric_fog_emission_energy = 0.04
		env.ambient_light_color = Color("#C4DDF0")
		env.ambient_light_energy = 0.66
		if sky_shader_mat != null:
			sky_shader_mat.set_shader_parameter("sky_top_color", Color("#1759B8"))
			sky_shader_mat.set_shader_parameter("sky_mid_color", Color("#5AA6E6"))
			sky_shader_mat.set_shader_parameter("sky_horizon_color", Color("#E8EFF2"))
			sky_shader_mat.set_shader_parameter("ground_horizon_color", Color("#87A07C"))
			sky_shader_mat.set_shader_parameter("sun_disc_color", Color("#FFFDF0"))
			sky_shader_mat.set_shader_parameter("sun_glow_color", Color("#FFD996"))
			sky_shader_mat.set_shader_parameter("cloud_lit_color", Color("#FFFFFF"))
			sky_shader_mat.set_shader_parameter("cloud_shadow_color", Color("#89A8C9"))
			sky_shader_mat.set_shader_parameter("cloud_coverage", 0.50)
	elif phase_number == 3:
		# Phase 3: Golden Bengal Sunset (deep cobalt-violet sky, golden volumetric shafts, rose-amber clouds)
		sun_directional_light.rotation_degrees = Vector3(-11.5, -68.0, 0.0)
		sun_directional_light.light_color = Color("#FFA06E")
		sun_directional_light.light_energy = 1.32
		sun_directional_light.light_volumetric_fog_energy = 2.6
		sun_directional_light.shadow_blur = 2.2
		sun_directional_light.shadow_opacity = 0.82
		env.fog_light_color = Color("#DE9F82")
		env.fog_sun_scatter = 0.65
		env.volumetric_fog_density = 0.0040
		env.volumetric_fog_albedo = Color("#F5C19B")
		env.volumetric_fog_emission = Color("#45271E")
		env.volumetric_fog_emission_energy = 0.06
		env.ambient_light_color = Color("#B58478")
		env.ambient_light_energy = 0.56
		if sky_shader_mat != null:
			sky_shader_mat.set_shader_parameter("sky_top_color", Color("#1F2F66"))
			sky_shader_mat.set_shader_parameter("sky_mid_color", Color("#8A5A7E"))
			sky_shader_mat.set_shader_parameter("sky_horizon_color", Color("#F59E6C"))
			sky_shader_mat.set_shader_parameter("ground_horizon_color", Color("#765848"))
			sky_shader_mat.set_shader_parameter("sun_disc_color", Color("#FFE5B0"))
			sky_shader_mat.set_shader_parameter("sun_glow_color", Color("#FF7F42"))
			sky_shader_mat.set_shader_parameter("cloud_lit_color", Color("#FFC99E"))
			sky_shader_mat.set_shader_parameter("cloud_shadow_color", Color("#5B435F"))
			sky_shader_mat.set_shader_parameter("cloud_coverage", 0.56)
	else:
		# Phase 2: Main Sunlit Bengal Afternoon (Default — vibrant cerulean sky, crisp white cumulus clouds, soft volumetric sun glow!)
		sun_directional_light.rotation_degrees = Vector3(-32.0, -48.0, 0.0)
		sun_directional_light.light_color = Color("#FFE9C7")
		sun_directional_light.light_energy = 1.54
		sun_directional_light.light_volumetric_fog_energy = 1.85
		sun_directional_light.shadow_blur = 1.8
		sun_directional_light.shadow_opacity = 0.74
		env.fog_light_color = Color("#CCE0EC")
		env.fog_sun_scatter = 0.36
		env.volumetric_fog_density = 0.0026
		env.volumetric_fog_albedo = Color("#E4EEF2")
		env.volumetric_fog_emission = Color("#1F2D33")
		env.volumetric_fog_emission_energy = 0.03
		env.ambient_light_color = Color("#BDD3E3")
		env.ambient_light_energy = 0.65
		if sky_shader_mat != null:
			sky_shader_mat.set_shader_parameter("sky_top_color", Color("#124AB0"))
			sky_shader_mat.set_shader_parameter("sky_mid_color", Color("#4B96DE"))
			sky_shader_mat.set_shader_parameter("sky_horizon_color", Color("#DCE8ED"))
			sky_shader_mat.set_shader_parameter("ground_horizon_color", Color("#7C9770"))
			sky_shader_mat.set_shader_parameter("sun_disc_color", Color("#FFFDF0"))
			sky_shader_mat.set_shader_parameter("sun_glow_color", Color("#FFD58C"))
			sky_shader_mat.set_shader_parameter("cloud_lit_color", Color("#FFFFFF"))
			sky_shader_mat.set_shader_parameter("cloud_shadow_color", Color("#7E9CBD"))
			sky_shader_mat.set_shader_parameter("cloud_coverage", 0.52)


func set_film_grading_enabled(should_enable : bool):
	is_film_grading_enabled = should_enable
	if grading_overlay_rect == null:
		return

	if grading_overlay_rect.material is ShaderMaterial:
		var shader_material : ShaderMaterial = grading_overlay_rect.material as ShaderMaterial
		shader_material.set_shader_parameter("film_grain_strength", 0.0)
		if is_film_grading_enabled == true:
			shader_material.set_shader_parameter("grading_blend_strength", 0.38)
		else:
			shader_material.set_shader_parameter("grading_blend_strength", 0.0)


func get_current_phase_display_name() -> String:
	if current_lighting_phase_number == 1:
		return "1: Morning Mist"
	elif current_lighting_phase_number == 3:
		return "3: Bengal Sunset"
	else:
		return "2: Sunlit Afternoon"
