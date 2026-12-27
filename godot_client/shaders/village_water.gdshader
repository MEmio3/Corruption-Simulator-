// File: godot_client/shaders/village_water.gdshader
// Purpose: Renders a wide, clear, animated River Ichamati and village ponds with smooth
//          organic Perlin/FBM downstream ripples (zero plaid grid!), underwater sandy-bed
//          refraction, luminous sunlit turquoise-to-teal depth grading, animated gentle
//          waves, soft lapping shoreline foam, and sunlit water highlights.

shader_type spatial;
render_mode blend_mix, cull_back, diffuse_burley, specular_schlick_ggx;

uniform sampler2D depth_texture : hint_depth_texture, filter_linear_mipmap;
uniform sampler2D screen_texture : hint_screen_texture, filter_linear_mipmap;
uniform sampler2D water_normal_texture_a : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D water_normal_texture_b : hint_normal, filter_linear_mipmap, repeat_enable;

// Luminous sunlit Bengal river turquoise-cerulean tones (calibrated for Dawson Oaks peach light!)
uniform vec3 shallow_water_color : source_color = vec3(0.32, 0.80, 0.76);
uniform vec3 mid_river_color : source_color = vec3(0.16, 0.60, 0.70);
uniform vec3 deep_river_color : source_color = vec3(0.10, 0.42, 0.58);
uniform vec3 shoreline_foam_color : source_color = vec3(0.98, 0.96, 0.90);
uniform vec3 sky_reflection_tint : source_color = vec3(0.94, 0.84, 0.76);

// Flowing downstream river animation parameters
uniform float river_flow_speed = 1.55;
uniform float ripple_uv_scale = 0.042;
uniform float refraction_distortion_strength = 0.018;
uniform float water_depth_fade_meters = 1.65;
uniform float foam_shore_width_meters = 0.62;

varying vec3 world_water_position;

void vertex()
{
	// Gentle organic downstream river wave swells flowing West -> East (+X)
	vec3 world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float primary_swell = sin(world_pos.x * 0.20 - TIME * (river_flow_speed * 1.4) + world_pos.z * 0.14) * 0.036;
	float cross_swell = cos(world_pos.x * 0.31 - TIME * (river_flow_speed * 1.9) - world_pos.z * 0.25) * 0.022;
	VERTEX.y = VERTEX.y + primary_swell + cross_swell;
	world_water_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment()
{
	// 1. Blend two organic Perlin/FBM normal maps scrolling downstream at natural angles
	vec2 flow_uv_a = world_water_position.xz * ripple_uv_scale + vec2(-TIME * 0.045, TIME * 0.011);
	vec2 flow_uv_b = world_water_position.xz * (ripple_uv_scale * 1.62) + vec2(-TIME * 0.028, -TIME * 0.016);
	vec3 normal_sample_a = texture(water_normal_texture_a, flow_uv_a).rgb;
	vec3 normal_sample_b = texture(water_normal_texture_b, flow_uv_b).rgb;
	vec3 blended_normal_map = normalize(mix(normal_sample_a, normal_sample_b, 0.5));

	// Extract signed XY ripple tilt for realistic refraction and foam variation
	vec2 ripple_tilt_xy = (blended_normal_map.rg * 2.0) - vec2(1.0);

	// 2. Measure true water column depth behind this pixel
	float raw_scene_depth = texture(depth_texture, SCREEN_UV).r;
	vec4 scene_view_pos = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, raw_scene_depth, 1.0);
	scene_view_pos.xyz = scene_view_pos.xyz / scene_view_pos.w;
	float water_column_depth = max(VERTEX.z - scene_view_pos.z, 0.0);

	// 3. Refract the sandy riverbed visibly beneath shallow water!
	float shallow_clarity = clamp(1.0 - smoothstep(0.05, 1.35, water_column_depth), 0.0, 1.0);
	vec2 refracted_uv = clamp(SCREEN_UV + (ripple_tilt_xy * refraction_distortion_strength * (0.35 + shallow_clarity * 0.65)), vec2(0.002), vec2(0.998));
	vec3 refracted_bed_color = texture(screen_texture, refracted_uv).rgb;

	// Beer-Lambert style absorption from clear sunlit shallows -> vibrant mid-teal -> deep blue-teal
	float shallow_to_mid = clamp(1.0 - exp(-water_column_depth / (water_depth_fade_meters * 0.55)), 0.0, 1.0);
	float mid_to_deep = clamp(1.0 - exp(-max(water_column_depth - 0.55, 0.0) / water_depth_fade_meters), 0.0, 1.0);
	vec3 water_tint_color = mix(shallow_water_color, mid_river_color, shallow_to_mid);
	water_tint_color = mix(water_tint_color, deep_river_color, mid_to_deep);

	// Mix refracted sandy riverbed in shallows with luminous tinted water volume in deeper channel
	vec3 body_color = mix(refracted_bed_color * vec3(0.84, 0.98, 0.94), water_tint_color, clamp(0.28 + shallow_to_mid * 0.68, 0.0, 0.96));

	// 4. Soft organic animated shoreline foam gently lapping along curving sandy banks
	float organic_foam_shift = (ripple_tilt_xy.x + ripple_tilt_xy.y) * 0.22;
	float lapping_wave = sin(water_column_depth * 14.0 - TIME * 2.7 + organic_foam_shift * 6.0);
	float bank_foam_line = 1.0 - smoothstep(0.02, foam_shore_width_meters * (0.55 + organic_foam_shift), water_column_depth);
	float second_lap_ripple = smoothstep(0.62, 0.96, lapping_wave) * (1.0 - smoothstep(0.14, foam_shore_width_meters * 1.35, water_column_depth));
	float shore_foam_mask = clamp(bank_foam_line * 0.82 + second_lap_ripple * 0.42, 0.0, 1.0);

	// 5. Gentle Fresnel sky sheen + soft natural sunlight scatter inside clear water
	float fresnel_factor = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.4);
	vec3 final_water_albedo = mix(body_color, sky_reflection_tint, fresnel_factor * 0.36);
	final_water_albedo = mix(final_water_albedo, shoreline_foam_color, shore_foam_mask * 0.85);

	ALBEDO = clamp(final_water_albedo, 0.0, 1.0);
	// Subtle internal turquoise sunlight scatter keeps water luminous even against warm plum shadows!
	EMISSION = water_tint_color * (0.14 + (1.0 - mid_to_deep) * 0.08);
	NORMAL_MAP = blended_normal_map;
	NORMAL_MAP_DEPTH = 0.55;
	ROUGHNESS = mix(0.06, 0.45, shore_foam_mask);
	METALLIC = 0.04;
	SPECULAR = 0.80;
	ALPHA = clamp(mix(0.82, 0.98, shallow_to_mid) + shore_foam_mask * 0.18, 0.0, 1.0);
}
