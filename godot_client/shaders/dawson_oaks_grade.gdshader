// File: godot_client/shaders/dawson_oaks_grade.gdshader
// Purpose: Applies warm dusty-rose/peach Dawson Oaks color grading, lifted plum shadows,
//          subtle animated 35mm film grain, and a soft corner vignette over the 3D scene.

shader_type canvas_item;

uniform sampler2D screen_texture : hint_screen_texture, filter_linear_mipmap;
uniform float grading_blend_strength : hint_range(0.0, 1.0) = 1.0;

uniform vec3 shadow_lift_color = vec3(0.048, 0.024, 0.034);
uniform vec3 midtone_rose_tint = vec3(1.032, 0.975, 0.942);
uniform vec3 highlight_peach_tint = vec3(1.048, 0.984, 0.905);
uniform float film_grain_strength : hint_range(0.0, 0.08) = 0.017;
uniform float vignette_strength : hint_range(0.0, 0.5) = 0.18;

float calculate_film_grain_value(vec2 screen_coordinates, float current_time_seconds)
{
	float animated_seed = dot(screen_coordinates + fract(current_time_seconds * 0.37), vec2(12.9898, 78.233));
	return fract(sin(animated_seed) * 43758.5453) - 0.5;
}

void fragment()
{
	vec3 original_pixel_color = texture(screen_texture, SCREEN_UV).rgb;
	float pixel_luminance = dot(original_pixel_color, vec3(0.2126, 0.7152, 0.0722));

	float shadow_weight = 1.0 - smoothstep(0.0, 0.45, pixel_luminance);
	vec3 graded_pixel_color = original_pixel_color + (shadow_lift_color * shadow_weight);

	float highlight_weight = smoothstep(0.45, 0.95, pixel_luminance);
	vec3 combined_color_tint = mix(midtone_rose_tint, highlight_peach_tint, highlight_weight);
	graded_pixel_color = graded_pixel_color * combined_color_tint;

	float grain_offset = calculate_film_grain_value(SCREEN_UV * 960.0, TIME) * film_grain_strength;
	graded_pixel_color = graded_pixel_color + vec3(grain_offset);

	vec2 centered_coordinates = SCREEN_UV - vec2(0.5, 0.5);
	float radial_distance = length(centered_coordinates);
	float vignette_mask = smoothstep(0.42, 0.96, radial_distance) * vignette_strength;
	graded_pixel_color = graded_pixel_color * (1.0 - vignette_mask);

	vec3 final_pixel_color = mix(original_pixel_color, clamp(graded_pixel_color, 0.0, 1.0), grading_blend_strength);
	COLOR = vec4(final_pixel_color, 1.0);
}
