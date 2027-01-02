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

# Pre-baked 3-preset world sun shadow maps (Morning, Afternoon, Sunset)
const BAKED_SUN_SHADOW_PATHS : Dictionary = {
	1: "res://textures/map_generated/sun_shadow_phase1.res",
	2: "res://textures/map_generated/sun_shadow_phase2.res",
	3: "res://textures/map_generated/sun_shadow_phase3.res",
}
var baked_sun_shadow_textures : Dictionary = {}

# Low-end optimization tier: 0 = LOW (Max FPS, 100% Baked Shadows), 1 = MEDIUM (Hybrid 38m + Baked), 2 = HIGH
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

	for phase_key in BAKED_SUN_SHADOW_PATHS.keys():
		var sh_path : String = BAKED_SUN_SHADOW_PATHS[phase_key]
		if ResourceLoader.exists(sh_path):
			baked_sun_shadow_textures[phase_key] = load(sh_path) as Texture2D

	build_top_right_fps_counter()
	apply_lighting_phase(2)
	set_film_grading_enabled(true)
	apply_quality_tier(1)


func _exit_tree():
	# Reset baked village shadow global so LobbyStage3D (which shares terrain/grass shaders) stays clean!
	RenderingServer.global_shader_parameter_set("village_baked_shadow_params", Vector4(0.0, 0.0, 0.0, 0.0))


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
	fps_panel.visible = false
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


func _unhandled_input(event : InputEvent):
	if event is InputEventKey and event.pressed and not event.echo:
		if (event as InputEventKey).keycode == KEY_F8 and fps_panel != null:
			fps_panel.visible = not fps_panel.visible


func _process(delta : float):
	if fps_value_label == null or (fps_panel != null and not fps_panel.visible):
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
	var env : Environment = null
	if world_environment_node != null:
		env = world_environment_node.environment

	# Accumulate fine moving silhouettes in the 3D view. Leave HUD text at
	# native resolution and keep the cheaper single-frame filter on Low.
	if vp != null:
		vp.msaa_3d = Viewport.MSAA_DISABLED
		vp.use_taa = current_quality_tier > 0 and RenderingServer.get_current_rendering_method() == "forward_plus"
		vp.screen_space_aa = Viewport.SCREEN_SPACE_AA_FXAA
		if vp.use_taa:
			vp.screen_space_aa = Viewport.SCREEN_SPACE_AA_DISABLED
	if env != null:
		# Unreal-Engine-style sky hemisphere bounce & subtle sky specular reflections on all tiers!
		env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
		env.ambient_light_sky_contribution = 0.72
		env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
		env.ssao_sharpness = 0.76
		env.ssao_detail = 0.36
		env.ssao_light_affect = 0.09
		env.glow_bloom = 0.09

	var is_forward_plus : bool = RenderingServer.get_current_rendering_method() == "forward_plus"
	if current_quality_tier == 0:
		# LOW (Max FPS): Zero real-time shadow passes — 100% pre-baked 3-preset world shadows!
		if env != null:
			if is_forward_plus:
				env.ssao_enabled = false
				env.ssil_enabled = false
				env.ssr_enabled = false
				env.volumetric_fog_enabled = false
			env.glow_enabled = false
		if sun_directional_light != null:
			sun_directional_light.shadow_enabled = false
		if grass_field_node != null and grass_field_node.has_method("set_low_end_grass_mode"):
			grass_field_node.set_low_end_grass_mode(true)
		if horizon_vista_node != null and horizon_vista_node.has_method("set_vista_tree_visibility_distance"):
			horizon_vista_node.set_vista_tree_visibility_distance(290.0)
	elif current_quality_tier == 2:
		# HIGH: Crisp 2-split 96m dynamic shadows + seamless pre-baked 3-preset horizon shadows.
		if vp != null:
			vp.msaa_3d = Viewport.MSAA_2X
		if env != null:
			if is_forward_plus:
				RenderingServer.environment_set_ssao_quality(RenderingServer.ENV_SSAO_QUALITY_MEDIUM, true, 0.5, 2, 28.0, 55.0)
				env.ssao_enabled = true
				env.ssao_radius = 0.91
				env.ssao_intensity = 1.35
				env.ssao_power = 1.32
				RenderingServer.environment_set_ssil_quality(RenderingServer.ENV_SSIL_QUALITY_MEDIUM, true, 0.5, 4, 65.0, 320.0)
				env.ssil_enabled = true
				env.ssil_radius = 5.0
				env.ssil_intensity = 0.92
				env.ssil_sharpness = 0.92
				env.ssil_normal_rejection = 1.0
				env.ssr_enabled = true
				env.ssr_max_steps = 36
				env.ssr_fade_in = 0.20
				env.ssr_fade_out = 2.2
				env.ssr_depth_tolerance = 0.22
				env.volumetric_fog_enabled = true
				env.volumetric_fog_length = 260.0
			env.glow_enabled = true
		if sun_directional_light != null:
			sun_directional_light.shadow_enabled = true
			sun_directional_light.directional_shadow_max_distance = 96.0
			sun_directional_light.directional_shadow_fade_start = 0.76
			sun_directional_light.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
		if grass_field_node != null and grass_field_node.has_method("set_low_end_grass_mode"):
			grass_field_node.set_low_end_grass_mode(false)
		if horizon_vista_node != null and horizon_vista_node.has_method("set_vista_tree_visibility_distance"):
			horizon_vista_node.set_vista_tree_visibility_distance(450.0)
	else:
		# MED (Balanced Default): Single-split 38m sharp close dynamic shadows (cuts shadow GPU
		# cost ~75%!) seamlessly handing off to pre-baked 3-preset village shadows (24m..380m)!
		if env != null:
			if is_forward_plus:
				RenderingServer.environment_set_ssao_quality(RenderingServer.ENV_SSAO_QUALITY_LOW, true, 0.5, 2, 16.0, 34.0)
				env.ssao_enabled = true
				env.ssao_radius = 0.78
				env.ssao_intensity = 1.18
				env.ssao_power = 1.23
				env.ssil_enabled = false
				env.ssr_enabled = false
				env.volumetric_fog_enabled = true
				env.volumetric_fog_length = 210.0
			env.glow_enabled = true
		if sun_directional_light != null:
			sun_directional_light.shadow_enabled = true
			sun_directional_light.directional_shadow_max_distance = 38.0
			sun_directional_light.directional_shadow_fade_start = 0.68
			sun_directional_light.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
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

	# Leave the player's immediate surroundings clear. In depth mode density
	# is the maximum haze at the far end of the curve, not a per-metre rate.
	env.fog_enabled = true
	env.fog_mode = Environment.FOG_MODE_DEPTH
	env.fog_depth_begin = 11.0
	env.fog_depth_end = 215.0
	env.fog_depth_curve = 0.86
	env.fog_density = 0.53
	if current_quality_tier == 0:
		env.fog_depth_end = 180.0
		env.fog_density = 0.72
	env.fog_sky_affect = 0.06

	env.volumetric_fog_sky_affect = 0.0
	env.volumetric_fog_gi_inject = 0.75
	env.volumetric_fog_anisotropy = 0.65
	env.volumetric_fog_detail_spread = 2.4
	env.volumetric_fog_ambient_inject = 0.38

	# Restore authentic signature Dawson Oaks Trailer Park editorial film tone (clean, zero grain!)
	env.adjustment_enabled = true
	env.adjustment_brightness = 1.02
	env.adjustment_contrast = 0.98
	env.adjustment_saturation = 0.90

	if phase_number == 1:
		# Phase 1: Morning Briefing (Warm golden morning sunlight, muted dusty-slate zenith, apricot horizon)
		sun_directional_light.rotation_degrees = Vector3(-28.0, -35.0, 0.0)
		sun_directional_light.light_color = Color("#FFE8C8")
		sun_directional_light.light_energy = 1.38
		sun_directional_light.light_volumetric_fog_energy = 2.1
		sun_directional_light.shadow_blur = 1.8
		sun_directional_light.shadow_opacity = 0.78
		env.fog_light_color = Color("#DFB9A2")
		env.fog_sun_scatter = 0.40
		env.volumetric_fog_density = 0.0033
		env.volumetric_fog_albedo = Color("#EED2BE")
		env.volumetric_fog_emission = Color("#3A2B24")
		env.volumetric_fog_emission_energy = 0.04
		env.ambient_light_color = Color("#D6B69E")
		env.ambient_light_energy = 0.76
		if sky_shader_mat != null:
			sky_shader_mat.set_shader_parameter("sky_top_color", Color("#7E7678"))
			sky_shader_mat.set_shader_parameter("sky_mid_color", Color("#C9AA9A"))
			sky_shader_mat.set_shader_parameter("sky_horizon_color", Color("#F5D1AA"))
			sky_shader_mat.set_shader_parameter("ground_horizon_color", Color("#D4B09A"))
			sky_shader_mat.set_shader_parameter("sun_disc_color", Color("#FFF8E6"))
			sky_shader_mat.set_shader_parameter("sun_glow_color", Color("#FFD6A0"))
			sky_shader_mat.set_shader_parameter("cloud_lit_color", Color("#FFF5E6"))
			sky_shader_mat.set_shader_parameter("cloud_shadow_color", Color("#A48E8A"))
			sky_shader_mat.set_shader_parameter("cloud_coverage", 0.46)
	elif phase_number == 3:
		# Phase 3: Sunset Banking Dash ("Last Bell" deep plum-rose dusk, coral clouds, amber shafts)
		sun_directional_light.rotation_degrees = Vector3(-11.5, -68.0, 0.0)
		sun_directional_light.light_color = Color("#FF9E7A")
		sun_directional_light.light_energy = 1.20
		sun_directional_light.light_volumetric_fog_energy = 2.5
		sun_directional_light.shadow_blur = 2.4
		sun_directional_light.shadow_opacity = 0.82
		env.fog_light_color = Color("#C9897C")
		env.fog_sun_scatter = 0.58
		env.volumetric_fog_density = 0.0035
		env.volumetric_fog_albedo = Color("#E6A492")
		env.volumetric_fog_emission = Color("#422320")
		env.volumetric_fog_emission_energy = 0.05
		env.ambient_light_color = Color("#B57E74")
		env.ambient_light_energy = 0.65
		if sky_shader_mat != null:
			sky_shader_mat.set_shader_parameter("sky_top_color", Color("#5C3F49"))
			sky_shader_mat.set_shader_parameter("sky_mid_color", Color("#A66764"))
			sky_shader_mat.set_shader_parameter("sky_horizon_color", Color("#E89B7E"))
			sky_shader_mat.set_shader_parameter("ground_horizon_color", Color("#A8736A"))
			sky_shader_mat.set_shader_parameter("sun_disc_color", Color("#FFE0B5"))
			sky_shader_mat.set_shader_parameter("sun_glow_color", Color("#F5865E"))
			sky_shader_mat.set_shader_parameter("cloud_lit_color", Color("#FFCAA8"))
			sky_shader_mat.set_shader_parameter("cloud_shadow_color", Color("#6B464F"))
			sky_shader_mat.set_shader_parameter("cloud_coverage", 0.54)
	else:
		# Phase 2: Main Village Action (Signature Dawson Oaks Trailer Park Warm Dusty-Rose & Peach-Amber Look!)
		sun_directional_light.rotation_degrees = Vector3(-22.0, -52.0, 0.0)
		sun_directional_light.light_color = Color("#F8D5AC")
		sun_directional_light.light_energy = 1.42
		sun_directional_light.light_volumetric_fog_energy = 2.0
		sun_directional_light.shadow_blur = 2.0
		sun_directional_light.shadow_opacity = 0.72
		env.fog_light_color = Color("#E0C4AE")
		env.fog_sun_scatter = 0.42
		env.volumetric_fog_density = 0.0025
		env.volumetric_fog_albedo = Color("#E6BEAA")
		env.volumetric_fog_emission = Color("#342420")
		env.volumetric_fog_emission_energy = 0.04
		env.ambient_light_color = Color("#C2AEA0")
		env.ambient_light_energy = 0.75
		if sky_shader_mat != null:
			sky_shader_mat.set_shader_parameter("sky_top_color", Color("#876D66"))
			sky_shader_mat.set_shader_parameter("sky_mid_color", Color("#C49988"))
			sky_shader_mat.set_shader_parameter("sky_horizon_color", Color("#EABC95"))
			sky_shader_mat.set_shader_parameter("ground_horizon_color", Color("#C49F87"))
			sky_shader_mat.set_shader_parameter("sun_disc_color", Color("#FFF3DC"))
			sky_shader_mat.set_shader_parameter("sun_glow_color", Color("#F8C288"))
			sky_shader_mat.set_shader_parameter("cloud_lit_color", Color("#FFEFDC"))
			sky_shader_mat.set_shader_parameter("cloud_shadow_color", Color("#9B7A74"))
			sky_shader_mat.set_shader_parameter("cloud_coverage", 0.48)

	_apply_baked_sun_shadow_for_phase(phase_number)


func _apply_baked_sun_shadow_for_phase(phase_number : int):
	var clamped_phase : int = 2
	if phase_number == 1 or phase_number == 3:
		clamped_phase = phase_number
	var baked_tex : Texture2D = baked_sun_shadow_textures.get(clamped_phase, null) as Texture2D
	if baked_tex != null:
		RenderingServer.global_shader_parameter_set("village_sun_shadow_map", baked_tex)

	var strength : float = 0.96
	var tint : Vector3 = Vector3(0.58, 0.56, 0.60)
	if clamped_phase == 1:
		strength = 1.0
		tint = Vector3(0.54, 0.56, 0.64)
	elif clamped_phase == 3:
		strength = 1.0
		tint = Vector3(0.50, 0.45, 0.56)

	var fade_begin : float = 24.0
	var fade_end : float = 38.0
	if current_quality_tier == 0:
		# LOW tier disables real-time directional shadows: baked shadow runs 0m..380m!
		fade_begin = 0.0
		fade_end = 0.0
	elif current_quality_tier == 2:
		fade_begin = 72.0
		fade_end = 96.0

	if baked_tex == null:
		strength = 0.0
	RenderingServer.global_shader_parameter_set("village_baked_shadow_params", Vector4(strength, fade_begin, fade_end, 0.0))
	RenderingServer.global_shader_parameter_set("village_baked_shadow_tint", tint)


func set_film_grading_enabled(should_enable : bool):
	is_film_grading_enabled = should_enable
	if grading_overlay_rect == null:
		return

	if grading_overlay_rect.material is ShaderMaterial:
		var shader_material : ShaderMaterial = grading_overlay_rect.material as ShaderMaterial
		shader_material.set_shader_parameter("film_grain_strength", 0.0)
		if is_film_grading_enabled == true:
			shader_material.set_shader_parameter("grading_blend_strength", 0.92)
		else:
			shader_material.set_shader_parameter("grading_blend_strength", 0.0)


func get_current_phase_display_name() -> String:
	if current_lighting_phase_number == 1:
		return "1: Morning Briefing"
	elif current_lighting_phase_number == 3:
		return "3: Sunset Dash"
	else:
		return "2: Dawson Oaks Afternoon"
