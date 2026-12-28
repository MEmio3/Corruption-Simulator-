# File: godot_client/scripts/village_lighting_controller.gd
# Purpose: Controls the Dawson Oaks Trailer Park lighting presets (Morning, Afternoon, Sunset)
#          and toggles the full-screen dusty-rose/peach film color-grading shader.

extends Node

# References to the scene's Sun light, WorldEnvironment, and Grading ColorRect
@export var sun_directional_light_path : NodePath
@export var world_environment_path : NodePath
@export var grading_overlay_rect_path : NodePath

var sun_directional_light : DirectionalLight3D = null
var world_environment_node : WorldEnvironment = null
var grading_overlay_rect : ColorRect = null

# Active lighting phase: 1 = Morning, 2 = Dawson Oaks Afternoon (Default), 3 = Sunset Dash
var current_lighting_phase_number : int = 2
var is_film_grading_enabled : bool = true


# Find scene nodes and apply the signature Dawson Oaks Afternoon preset on startup
func _ready():
	if sun_directional_light_path != NodePath(""):
		sun_directional_light = get_node_or_null(sun_directional_light_path)
	if world_environment_path != NodePath(""):
		world_environment_node = get_node_or_null(world_environment_path)
	if grading_overlay_rect_path != NodePath(""):
		grading_overlay_rect = get_node_or_null(grading_overlay_rect_path)

	apply_lighting_phase(2)
	set_film_grading_enabled(true)


# Switch between the 3 official Village_Map_corruption day lighting phases
func apply_lighting_phase(phase_number : int):
	current_lighting_phase_number = phase_number
	if sun_directional_light == null or world_environment_node == null:
		return

	var environment_resource : Environment = world_environment_node.environment
	if environment_resource == null:
		return

	var sky_material : ProceduralSkyMaterial = null
	if environment_resource.sky != null and environment_resource.sky.sky_material is ProceduralSkyMaterial:
		sky_material = environment_resource.sky.sky_material

	if phase_number == 1:
		# Phase 1: Morning Briefing (Crisp warm golden morning sunlight)
		sun_directional_light.rotation_degrees = Vector3(-28.0, -35.0, 0.0)
		sun_directional_light.light_color = Color("#FFE8C8")
		sun_directional_light.light_energy = 1.35
		sun_directional_light.shadow_blur = 1.8
		sun_directional_light.shadow_opacity = 0.78
		environment_resource.fog_light_color = Color("#DFB9A2")
		environment_resource.ambient_light_color = Color("#D6B69E")
		environment_resource.ambient_light_energy = 0.70
		if sky_material != null:
			sky_material.sky_top_color = Color("#8D827E")
			sky_material.sky_horizon_color = Color("#F5D1AA")
			sky_material.ground_horizon_color = Color("#D4B09A")
	elif phase_number == 3:
		# Phase 3: Sunset Banking Dash ("Last Bell" deep rose-coral dusk)
		sun_directional_light.rotation_degrees = Vector3(-11.5, -68.0, 0.0)
		sun_directional_light.light_color = Color("#FF9E7A")
		sun_directional_light.light_energy = 1.15
		sun_directional_light.shadow_blur = 2.6
		sun_directional_light.shadow_opacity = 0.82
		environment_resource.fog_light_color = Color("#C9897C")
		environment_resource.ambient_light_color = Color("#B57E74")
		environment_resource.ambient_light_energy = 0.58
		if sky_material != null:
			sky_material.sky_top_color = Color("#6D4D54")
			sky_material.sky_horizon_color = Color("#E89B7E")
			sky_material.ground_horizon_color = Color("#A8736A")
	else:
		# Phase 2: Main Village Action (Signature Dawson Oaks Trailer Park Peach-Rose Look)
		sun_directional_light.rotation_degrees = Vector3(-22.0, -52.0, 0.0)
		sun_directional_light.light_color = Color("#F6CE9B")
		sun_directional_light.light_energy = 1.45
		sun_directional_light.shadow_blur = 2.2
		sun_directional_light.shadow_opacity = 0.72
		environment_resource.fog_light_color = Color("#D4A694")
		environment_resource.ambient_light_color = Color("#C49F87")
		environment_resource.ambient_light_energy = 0.65
		if sky_material != null:
			sky_material.sky_top_color = Color("#9B7C6C")
			sky_material.sky_horizon_color = Color("#EABC95")
			sky_material.ground_horizon_color = Color("#C49F87")


# Turn the dusty-rose/peach film grain and grading post-process shader on or off
func set_film_grading_enabled(should_enable : bool):
	is_film_grading_enabled = should_enable
	if grading_overlay_rect == null:
		return

	if grading_overlay_rect.material is ShaderMaterial:
		var shader_material : ShaderMaterial = grading_overlay_rect.material
		if is_film_grading_enabled == true:
			shader_material.set_shader_parameter("grading_blend_strength", 1.0)
		else:
			shader_material.set_shader_parameter("grading_blend_strength", 0.0)


# Return a clean human-readable name for the active lighting phase
func get_current_phase_display_name() -> String:
	if current_lighting_phase_number == 1:
		return "1: Morning Briefing"
	elif current_lighting_phase_number == 3:
		return "3: Sunset Dash"
	else:
		return "2: Dawson Oaks Afternoon"
