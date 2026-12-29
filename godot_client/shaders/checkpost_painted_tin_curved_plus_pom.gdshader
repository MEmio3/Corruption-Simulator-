// File: godot_client/shaders/checkpost_painted_tin_curved_plus_pom.gdshader
// Purpose: V3 Hybrid curved corrugated roof shader for painted Bangladeshi Dheu Tin roofs.
//          Combines REAL physically curved 72-wave sinusoidal geometry WITH:
//            - Per-pixel analytical 36.6-degree sinusoidal curvature restoration
//            - 6-layer tangent-space rust-pitting heightmap POM
//            - Screen-space Euclidean Nyquist anti-aliasing
//            - Dual-sided FRONT_FACING switch: weathered Police Blue painted top vs
//              raw unpainted galvanized silvery zinc underside under eaves & inside booth!

shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;

uniform sampler2D roof_top_albedo_texture : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D roof_top_roughness_texture : hint_roughness_r, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D roof_top_metallic_texture : hint_default_black, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D roof_micro_normal_texture : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D roof_height_texture : hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable;

uniform sampler2D roof_underside_albedo_texture : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D roof_underside_roughness_texture : hint_roughness_r, filter_linear_mipmap_anisotropic, repeat_enable;

// Exact 72-wave calibration: UV.x in [0, 1] spans 72 * 0.0762m = 5.4864m across roof width
uniform float uv_width_meters : hint_range(1.0, 12.0) = 5.4864;
uniform float wave_pitch_meters : hint_range(0.03, 0.20) = 0.0762;
uniform float analytical_slope_boost : hint_range(0.0, 1.0) = 0.52;
uniform float micro_rust_pom_depth : hint_range(0.0, 0.015) = 0.0045;
uniform float micro_normal_strength : hint_range(0.0, 2.0) = 0.65;
uniform float underside_metallic : hint_range(0.0, 1.0) = 0.56;


void fragment() {
	// Convert horizontal UV to exact meters (exact phase lock with 72 real 3D curved waves)
	float horizontal_meters = UV.x * uv_width_meters;
	float meters_per_pixel = length(vec2(dFdx(horizontal_meters), dFdy(horizontal_meters)));
	float waves_per_pixel = meters_per_pixel / max(wave_pitch_meters, 0.005);
	float wave_detail_fade = 1.0 - smoothstep(0.22, 0.46, waves_per_pixel);

	// 1. 6-layer tangent-space heightmap POM on rust-pitting height map
	float view_dot_normal = max(abs(dot(VIEW, NORMAL)), 0.25);
	float view_dot_tangent = dot(VIEW, TANGENT);
	float view_dot_binormal = dot(VIEW, BINORMAL);
	vec2 max_micro_uv_shift = vec2(-view_dot_tangent, -view_dot_binormal) * (micro_rust_pom_depth / view_dot_normal) * wave_detail_fade;

	vec2 current_uv = UV;
	vec2 micro_step_uv = max_micro_uv_shift / 6.0;
	float micro_ray_depth = 0.0;
	float micro_layer_step = 1.0 / 6.0;
	float micro_surface_depth = 1.0 - texture(roof_height_texture, current_uv).r;
	vec2 previous_uv = current_uv;
	float previous_ray = 0.0;
	float previous_surface = micro_surface_depth;

	for (int step_index = 1; step_index <= 6; step_index++) {
		if (micro_ray_depth >= micro_surface_depth) {
			break;
		}
		previous_uv = current_uv;
		previous_ray = micro_ray_depth;
		previous_surface = micro_surface_depth;
		current_uv += micro_step_uv;
		micro_ray_depth += micro_layer_step;
		micro_surface_depth = 1.0 - texture(roof_height_texture, current_uv).r;
	}

	float depth_before = max(previous_surface - previous_ray, 0.0);
	float depth_after = max(micro_ray_depth - micro_surface_depth, 0.0);
	float hit_weight = depth_before / max(depth_before + depth_after, 0.0001);
	vec2 resolved_uv = mix(previous_uv, current_uv, hit_weight);

	// 2. Analytical sinusoidal curvature boost (upgrades smooth 4-seg mesh normals to crisp 36.6-deg steel ribs)
	float wave_frequency = (2.0 * PI) / max(wave_pitch_meters, 0.005);
	float wave_phase = (resolved_uv.x * uv_width_meters) * wave_frequency;
	float residual_slope = analytical_slope_boost * cos(wave_phase) * wave_detail_fade;
	vec3 curvature_boost_normal = normalize(vec3(-residual_slope, 0.0, 1.0));
	float wave_height_ratio = mix(0.5, 0.5 + 0.5 * sin(wave_phase), wave_detail_fade);
	float wave_trough_ao = mix(0.56, 1.0, smoothstep(0.0, 0.78, wave_height_ratio));

	// 3. Sample micro-rust normal & pitting height + Whiteout tangent-space normal blend
	vec3 micro_normal_sample = texture(roof_micro_normal_texture, resolved_uv).xyz * 2.0 - 1.0;
	float micro_pit_height = texture(roof_height_texture, resolved_uv).r;
	vec3 combined_tangent_normal = normalize(vec3(
		curvature_boost_normal.xy + (micro_normal_sample.xy * micro_normal_strength),
		max(curvature_boost_normal.z * max(micro_normal_sample.z, 0.1), 0.05)
	));

	// 4. Dual-sided surface switch: Painted Police Blue exterior vs Raw Galvanized Zinc underside
	vec3 final_albedo;
	float final_roughness;
	float final_metallic;
	if (FRONT_FACING) {
		final_albedo = texture(roof_top_albedo_texture, resolved_uv).rgb;
		final_roughness = texture(roof_top_roughness_texture, resolved_uv).r;
		final_metallic = texture(roof_top_metallic_texture, resolved_uv).r;
	} else {
		final_albedo = texture(roof_underside_albedo_texture, resolved_uv).rgb;
		final_roughness = texture(roof_underside_roughness_texture, resolved_uv).r;
		final_metallic = underside_metallic;
	}

	float trough_shade = mix(0.84, 1.0, wave_height_ratio);
	float micro_pit_ao = mix(0.88, 1.0, micro_pit_height);

	ALBEDO = final_albedo * trough_shade;
	METALLIC = final_metallic;
	ROUGHNESS = clamp(final_roughness, 0.24, 0.96);
	AO = wave_trough_ao * micro_pit_ao;
	AO_LIGHT_AFFECT = 0.65;
	NORMAL_MAP = combined_tangent_normal * 0.5 + 0.5;
	NORMAL_MAP_DEPTH = 1.0;
}
