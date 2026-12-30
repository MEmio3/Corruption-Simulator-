// File: godot_client/shaders/village_water.gdshader
// Purpose: High-craft animated liquid Village River & village ponds shader for Godot 4.7:
//          - True world-space vertical water depth (works identically at eye-level & aerial!)
//          - Crystal-clear sunlit jade-turquoise shallows -> rich river teal -> deep blue-teal
//          - Depth-verified screen refraction showing submerged Ganges River Pebbles clearly
//          - Shimmering animated underwater sun caustics across the shallow pebble bed
//          - Delicate organic cellular shoreline foam lace + 2 animated lapping wavelets
//          - Controlled liquid Fresnel & golden sun sparkles (no muddy chrome peach wash!)

shader_type spatial;
render_mode blend_mix, cull_disabled, diffuse_burley, specular_schlick_ggx;

uniform sampler2D depth_texture : hint_depth_texture, filter_linear_mipmap;
uniform sampler2D screen_texture : hint_screen_texture, filter_linear_mipmap;
uniform sampler2D water_normal_texture_a : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D water_normal_texture_b : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D water_foam_noise_texture : filter_linear_mipmap_anisotropic, repeat_enable;

// Vibrant sunlit Bengal river jade-turquoise -> cool teal -> deep river blue palette
uniform vec3 shallow_water_color : source_color = vec3(0.24, 0.72, 0.65);
uniform vec3 mid_river_color : source_color = vec3(0.11, 0.48, 0.56);
uniform vec3 deep_river_color : source_color = vec3(0.05, 0.27, 0.40);
uniform vec3 shoreline_foam_color : source_color = vec3(0.98, 0.97, 0.93);
uniform vec3 caustic_light_color : source_color = vec3(1.00, 0.94, 0.76);
uniform vec3 sky_reflection_tint : source_color = vec3(0.84, 0.87, 0.88);

// Downstream flow, ripple scale, refraction & shoreline foam controls
uniform float river_flow_speed = 1.15;
uniform float ripple_uv_scale = 0.052;
uniform float refraction_distortion_strength = 0.020;
uniform float water_depth_fade_meters = 1.65;
uniform float edge_feather_depth_meters = 0.14;
uniform float foam_contact_depth_meters = 0.18;
uniform float foam_wave_zone_meters = 0.92;

// Interactive player water disturbance uniforms (driven live by first_person_test_controller.gd)
// player_wake: xy = world XZ, z = submersion intensity (0..1), w = horizontal speed (m/s)
uniform vec4 player_wake = vec4(0.0, 0.0, 0.0, 0.0);
// player_ripple_0..7: xy = world XZ origin, z = age in seconds (negative = inactive), w = strength (0..2)
uniform vec4 player_ripple_0 = vec4(0.0, 0.0, -1.0, 0.0);
uniform vec4 player_ripple_1 = vec4(0.0, 0.0, -1.0, 0.0);
uniform vec4 player_ripple_2 = vec4(0.0, 0.0, -1.0, 0.0);
uniform vec4 player_ripple_3 = vec4(0.0, 0.0, -1.0, 0.0);
uniform vec4 player_ripple_4 = vec4(0.0, 0.0, -1.0, 0.0);
uniform vec4 player_ripple_5 = vec4(0.0, 0.0, -1.0, 0.0);
uniform vec4 player_ripple_6 = vec4(0.0, 0.0, -1.0, 0.0);
uniform vec4 player_ripple_7 = vec4(0.0, 0.0, -1.0, 0.0);

varying vec3 world_water_position;

// Evaluate one expanding circular water wave ring: returns vec3(normal_tilt_x, normal_tilt_z, foam_crest)
vec3 eval_player_ripple(vec2 frag_xz, vec4 ripple_data)
{
	float age = ripple_data.z;
	float strength = ripple_data.w;
	if (age < 0.0 || age > 3.2 || strength <= 0.001)
	{
		return vec3(0.0);
	}
	vec2 delta = frag_xz - ripple_data.xy;
	float dist = length(delta);
	float wave_radius = 0.24 + (age * 1.95);
	float band_width = 0.34 + (age * 0.20);
	float radial_offset = dist - wave_radius;
	if (abs(radial_offset) > band_width * 2.6 || dist < 0.001)
	{
		return vec3(0.0);
	}
	float envelope = exp(-(radial_offset * radial_offset) / max(band_width * band_width * 0.36, 0.01));
	float life_fade = (1.0 - smoothstep(0.0, 3.0, age)) * smoothstep(0.0, 0.05, age);
	float phase = radial_offset * 15.0;
	// Strong refractive liquid wave slope (catches bright sun highlights & bends submerged pebbles!)
	float wave_slope = cos(phase) * envelope * life_fade * strength;
	// Delicate airy crest froth that only appears on fresh, higher-energy waves
	float fresh_fade = 1.0 - smoothstep(0.15, 1.85, age);
	float wave_crest = pow(max(0.0, sin(phase + 1.05)), 1.8) * envelope * fresh_fade * strength;
	vec2 radial_dir = delta / dist;
	return vec3(radial_dir.x * wave_slope * 1.35, radial_dir.y * wave_slope * 1.35, wave_crest * 0.52);
}

// Reconstruct exact world-space Y position of the opaque seabed/boulder behind any screen UV
float reconstruct_world_y_from_depth(vec2 sample_screen_uv, mat4 inv_proj, mat4 inv_view)
{
	float raw_depth = texture(depth_texture, sample_screen_uv).r;
	vec4 ndc_coords = vec4((sample_screen_uv * 2.0) - vec2(1.0), raw_depth, 1.0);
	vec4 view_coords = inv_proj * ndc_coords;
	// Divide all 4 components so w == 1.0 before transforming by INV_VIEW_MATRIX!
	view_coords = view_coords / view_coords.w;
	vec4 world_coords = inv_view * view_coords;
	return world_coords.y;
}

void vertex()
{
	// Gentle organic downstream swells flowing West -> East (+X) kept soft so shore edge never clips
	vec3 world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float primary_swell = sin((world_pos.x * 0.22) - (TIME * river_flow_speed * 1.40) + (world_pos.z * 0.17)) * 0.016;
	float cross_swell = cos((world_pos.x * 0.36) - (TIME * river_flow_speed * 1.85) - (world_pos.z * 0.29)) * 0.010;

	// Subtle physical vertex wave lift when the player splashes or wades right here
	float player_wave_lift = 0.0;
	if (player_wake.z > 0.01)
	{
		float d_player = length(world_pos.xz - player_wake.xy);
		if (d_player < 6.5)
		{
			float wake_env = exp(-d_player * 0.55) * player_wake.z;
			player_wave_lift = sin((d_player * 5.2) - (TIME * 7.5)) * 0.022 * wake_env * (0.4 + min(player_wake.w * 0.22, 1.0));
		}
	}

	VERTEX.y = VERTEX.y + primary_swell + cross_swell + player_wave_lift;
	world_water_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment()
{
	// 1. Blend 3 multi-scale flowing normal layers (medium swell + cross chop + crisp capillary ripples)
	vec2 flow_uv_a = (world_water_position.xz * ripple_uv_scale) + vec2(-TIME * 0.036 * river_flow_speed, TIME * 0.009);
	vec2 flow_uv_b = (world_water_position.xz * (ripple_uv_scale * 1.72)) + vec2(-TIME * 0.024 * river_flow_speed, -TIME * 0.013);
	vec2 flow_uv_c = (world_water_position.xz * (ripple_uv_scale * 3.35)) + vec2(-TIME * 0.048 * river_flow_speed, TIME * 0.018);

	vec3 normal_a = (texture(water_normal_texture_a, flow_uv_a).rgb * 2.0) - vec3(1.0);
	vec3 normal_b = (texture(water_normal_texture_b, flow_uv_b).rgb * 2.0) - vec3(1.0);
	vec3 normal_c = (texture(water_normal_texture_b, flow_uv_c).rgb * 2.0) - vec3(1.0);

	// 1B. Accumulate interactive player ripples + live wading/swimming wake ring
	vec3 ripple_sum = vec3(0.0);
	ripple_sum += eval_player_ripple(world_water_position.xz, player_ripple_0);
	ripple_sum += eval_player_ripple(world_water_position.xz, player_ripple_1);
	ripple_sum += eval_player_ripple(world_water_position.xz, player_ripple_2);
	ripple_sum += eval_player_ripple(world_water_position.xz, player_ripple_3);
	ripple_sum += eval_player_ripple(world_water_position.xz, player_ripple_4);
	ripple_sum += eval_player_ripple(world_water_position.xz, player_ripple_5);
	ripple_sum += eval_player_ripple(world_water_position.xz, player_ripple_6);
	ripple_sum += eval_player_ripple(world_water_position.xz, player_ripple_7);

	float player_foam_crest = clamp(ripple_sum.z, 0.0, 0.92);
	if (player_wake.z > 0.01)
	{
		vec2 wake_delta = world_water_position.xz - player_wake.xy;
		float wake_dist = length(wake_delta);
		if (wake_dist < 4.5 && wake_dist > 0.001)
		{
			vec2 wake_dir = wake_delta / wake_dist;
			// Soft pulsing body meniscus collar hugging the player + outward wading ripples
			float collar = exp(-pow((wake_dist - 0.36) / 0.16, 2.0)) * player_wake.z;
			float continuous_wave = sin((wake_dist * 9.5) - (TIME * 6.8)) * exp(-wake_dist * 0.85) * player_wake.z * (0.28 + min(player_wake.w * 0.25, 0.95));
			ripple_sum.xy += wake_dir * (continuous_wave * 0.55);
			player_foam_crest = clamp(player_foam_crest + (collar * (0.48 + min(player_wake.w * 0.12, 0.35))) + (max(0.0, continuous_wave) * 0.25), 0.0, 0.95);
		}
	}

	vec3 combined_normal_ts = normalize(vec3(
		(normal_a.x * 0.44) + (normal_b.x * 0.34) + (normal_c.x * 0.22) + (ripple_sum.x * 0.65),
		(normal_a.y * 0.44) + (normal_b.y * 0.34) + (normal_c.y * 0.22) + (ripple_sum.y * 0.65),
		1.0
	));
	vec3 final_normal_map = (combined_normal_ts * 0.5) + vec3(0.5);
	vec2 ripple_tilt_xy = combined_normal_ts.xy;

	// If camera is underwater looking up at the water surface from underneath, render a luminous translucent ceiling!
	if (!FRONT_FACING)
	{
		vec2 under_refract_uv = clamp(SCREEN_UV + (ripple_tilt_xy * 0.032), vec2(0.002), vec2(0.998));
		vec3 sky_above_rgb = texture(screen_texture, under_refract_uv).rgb;
		float snell_rim = pow(1.0 - clamp(dot(normalize(-NORMAL), VIEW), 0.0, 1.0), 2.4);
		vec3 under_color = mix(sky_above_rgb * vec3(0.76, 0.98, 0.94), shallow_water_color * 0.95, clamp(0.22 + (snell_rim * 0.62), 0.0, 0.88));
		under_color = mix(under_color, shoreline_foam_color, player_foam_crest * 0.55);
		ALBEDO = clamp(under_color, 0.0, 1.0);
		EMISSION = shallow_water_color * 0.20;
		ROUGHNESS = 0.14;
		METALLIC = 0.0;
		ALPHA = clamp(0.42 + (snell_rim * 0.45) + (player_foam_crest * 0.35), 0.0, 0.92);
	}
	else
	{
	// 2. Measure EXACT true world-space vertical water depth (angle-independent at eye-level & aerial!)
	float seabed_world_y = reconstruct_world_y_from_depth(SCREEN_UV, INV_PROJECTION_MATRIX, INV_VIEW_MATRIX);
	float vertical_water_depth = max(world_water_position.y - seabed_world_y, 0.0);

	// 3. Depth-safe underwater refraction of the Ganges River Pebbles riverbed
	float depth_refract_fade = smoothstep(0.02, 0.22, vertical_water_depth);
	vec2 candidate_refract_uv = clamp(
		SCREEN_UV + (ripple_tilt_xy * refraction_distortion_strength * depth_refract_fade),
		vec2(0.002),
		vec2(0.998)
	);
	float refracted_seabed_y = reconstruct_world_y_from_depth(candidate_refract_uv, INV_PROJECTION_MATRIX, INV_VIEW_MATRIX);
	float refracted_vertical_depth = world_water_position.y - refracted_seabed_y;

	vec2 safe_refract_uv = SCREEN_UV;
	float effective_depth = vertical_water_depth;
	if (refracted_vertical_depth > 0.01)
	{
		safe_refract_uv = candidate_refract_uv;
		effective_depth = refracted_vertical_depth;
	}
	vec3 refracted_bed_rgb = texture(screen_texture, safe_refract_uv).rgb;

	// 4. Shimmering animated underwater sun caustics across the shallow pebbled riverbed (0.04m -> 1.5m!)
	vec2 caustic_uv_a = (world_water_position.xz * 0.24) + (ripple_tilt_xy * 0.14) + vec2(-TIME * 0.042, TIME * 0.021);
	vec2 caustic_uv_b = (world_water_position.xz * 0.33) - (ripple_tilt_xy * 0.11) + vec2(-TIME * 0.026, -TIME * 0.031);
	float caustic_sample_a = texture(water_foam_noise_texture, caustic_uv_a).b;
	float caustic_sample_b = texture(water_foam_noise_texture, caustic_uv_b).b;
	float caustic_shimmer = pow(clamp((caustic_sample_a + caustic_sample_b) * 0.95, 0.0, 1.0), 2.2);
	float caustic_depth_window = smoothstep(0.03, 0.20, effective_depth) * (1.0 - smoothstep(0.65, 1.65, effective_depth));
	vec3 lit_seabed_rgb = refracted_bed_rgb + (caustic_light_color * caustic_shimmer * caustic_depth_window * 0.65);

	// 5. Physical Beer-Lambert depth absorption: crystal-clear pebble shallows -> jade -> deep blue-teal
	float shallow_to_mid = clamp(1.0 - exp(-effective_depth / (water_depth_fade_meters * 0.45)), 0.0, 1.0);
	float mid_to_deep = clamp(1.0 - exp(-max(effective_depth - 0.50, 0.0) / water_depth_fade_meters), 0.0, 1.0);
	vec3 volume_water_color = mix(shallow_water_color, mid_river_color, shallow_to_mid);
	volume_water_color = mix(volume_water_color, deep_river_color, mid_to_deep);

	// Crystal-clear shallows reveal wet Ganges pebbles & submerged boulders cleanly up to ~1.3m depth
	float opacity_by_depth = clamp(1.0 - exp(-effective_depth / 1.15), 0.0, 0.92);
	vec3 water_body_color = mix(lit_seabed_rgb * vec3(0.92, 1.04, 0.98), volume_water_color, opacity_by_depth);

	// 6. Delicate organic cellular Voronoi shoreline foam lace + 2 animated pulsing shore wavelets + player ripples!
	vec2 foam_uv_a = (world_water_position.xz * 0.32) + vec2(-TIME * 0.026 * river_flow_speed, TIME * 0.011);
	vec2 foam_uv_b = (world_water_position.xz * 0.64) + vec2(-TIME * 0.015 * river_flow_speed, -TIME * 0.016);
	vec3 foam_tex_a = texture(water_foam_noise_texture, foam_uv_a).rgb;
	vec3 foam_tex_b = texture(water_foam_noise_texture, foam_uv_b).rgb;

	float frothy_lace = clamp((foam_tex_a.r * 0.65) + (foam_tex_b.r * 0.55), 0.0, 1.0);
	float foam_breakup = (foam_tex_a.g * 0.65) + (foam_tex_b.g * 0.35);

	// Delicate lacy contact froth hugging pebble coves & boulders while keeping shallow pebbles visible!
	float depth_wobble = (foam_breakup - 0.5) * 0.12;
	float edge_fade_in = smoothstep(0.012, 0.055, vertical_water_depth);
	float contact_band = edge_fade_in * (1.0 - smoothstep(0.04, foam_contact_depth_meters + depth_wobble, vertical_water_depth));
	float contact_foam = contact_band * smoothstep(0.24, 0.68, frothy_lace + (contact_band * 0.24));

	// Subtle broken river ripples drifting softly toward shore (calm rural river, not crashing ocean surf!)
	float wave_phase = (vertical_water_depth * 10.5) - (TIME * 1.95) + (foam_breakup * 4.4);
	float lap_crest = smoothstep(0.55, 0.94, sin(wave_phase));
	float lap_zone = smoothstep(0.08, 0.22, vertical_water_depth) * (1.0 - smoothstep(0.36, foam_wave_zone_meters, vertical_water_depth));
	float lapping_foam = lap_crest * lap_zone * smoothstep(0.26, 0.68, frothy_lace + (foam_breakup * 0.18));

	// Blend interactive player wading/splash froth smoothly using organic cellular foam lace
	float interactive_foam = player_foam_crest * smoothstep(0.14, 0.72, frothy_lace + (player_foam_crest * 0.48)) * smoothstep(0.01, 0.06, vertical_water_depth);
	float total_foam_mask = clamp((contact_foam * 0.62) + (lapping_foam * 0.48) + (interactive_foam * 0.85), 0.0, 0.92);

	// 7. Controlled natural liquid Fresnel + internal aquatic turquoise scatter (defeats peach chrome glare!)
	float n_dot_v = clamp(dot(normalize(NORMAL + vec3(ripple_tilt_xy.x, ripple_tilt_xy.y, 0.0) * 0.18), VIEW), 0.0, 1.0);
	float fresnel_reflect = clamp(0.03 + (0.97 * pow(1.0 - n_dot_v, 3.8)), 0.0, 1.0);
	float edge_feather_alpha = smoothstep(0.0, edge_feather_depth_meters, vertical_water_depth);

	vec3 final_albedo = mix(water_body_color, sky_reflection_tint, fresnel_reflect * 0.26 * edge_feather_alpha);
	final_albedo = mix(final_albedo, shoreline_foam_color, total_foam_mask * 0.88);

	ALBEDO = clamp(final_albedo, 0.0, 1.0);
	// Luminous internal teal-turquoise water glow + delicate natural sunlit foam sheen
	vec3 internal_water_scatter = mix(shallow_water_color, mid_river_color, shallow_to_mid) * (0.16 + (1.0 - mid_to_deep) * 0.08);
	EMISSION = mix(internal_water_scatter * edge_feather_alpha, shoreline_foam_color * 0.14, total_foam_mask);

	NORMAL_MAP = final_normal_map;
	NORMAL_MAP_DEPTH = mix(0.68 + clamp(length(ripple_sum.xy) * 0.35, 0.0, 0.45), 0.22, total_foam_mask);
	// Balanced liquid roughness preserves vivid river teal while letting sunlit wave facets sparkle!
	ROUGHNESS = mix(0.16, 0.64, total_foam_mask);
	METALLIC = 0.02;
	SPECULAR = mix(0.42, 0.18, total_foam_mask);
	ALPHA = clamp(edge_feather_alpha + (total_foam_mask * 0.65 * smoothstep(0.0, 0.035, vertical_water_depth)), 0.0, 1.0);
	}
}
