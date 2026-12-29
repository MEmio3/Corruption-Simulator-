// File: godot_client/shaders/village_corrugated_tin_pom.gdshader
// Purpose: Bangladeshi Dheu Tin corrugated metal sheet shader using 12-layer analytical
//          sinusoidal Parallax Occlusion Mapping (76.2mm pitch x 18mm wave depth)
//          plus photorealistic weathered zinc patina and fine vertical monsoon rust streaks.
//          Paired 1-to-1 with village_corrugated_tin_curved.gdshader for A/B testing.

shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;

uniform sampler2D rusty_sheet_albedo_texture : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D rusty_sheet_roughness_texture : hint_roughness_r, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D rusty_sheet_normal_texture : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;

// Real Bangladeshi Dheu Tin corrugation dimensions (meters)
uniform float wave_pitch_meters : hint_range(0.03, 0.20) = 0.0762;
uniform float wave_depth_meters : hint_range(0.004, 0.04) = 0.018;
uniform float texture_uv_scale : hint_range(0.1, 4.0) = 0.65;
uniform float micro_normal_strength : hint_range(0.0, 2.0) = 0.45;

// Aged rural zinc & fine vertical monsoon rust streaks (NO large cow-spot blotches)
uniform vec3 galvanized_zinc_tint : source_color = vec3(0.58, 0.62, 0.65);
uniform float zinc_blend_factor : hint_range(0.0, 1.0) = 0.48;
uniform vec3 rust_dark_color : source_color = vec3(0.20, 0.10, 0.055);
uniform vec3 rust_warm_color : source_color = vec3(0.38, 0.18, 0.085);
uniform float rust_coverage_amount : hint_range(0.0, 1.0) = 0.52;
uniform float zinc_metallic_value : hint_range(0.0, 1.0) = 0.56;
uniform float rust_metallic_value : hint_range(0.0, 1.0) = 0.06;
uniform float rust_roughness_value : hint_range(0.0, 1.0) = 0.90;
uniform float instance_rust_variation : hint_range(0.0, 1.0) = 0.0;
uniform bool enable_galvanized_backface = false;
uniform vec3 backface_zinc_color : source_color = vec3(0.34, 0.36, 0.38);

varying vec3 local_surface_position;
varying vec3 world_origin_offset;


float hash_3d_to_float(vec3 grid_cell) {
	vec3 wrapped = fract(grid_cell * 0.1031);
	wrapped += dot(wrapped, wrapped.yzx + 33.33);
	return fract((wrapped.x + wrapped.y) * wrapped.z);
}


float value_noise_3d(vec3 sample_point) {
	vec3 cell_index = floor(sample_point);
	vec3 cell_fraction = fract(sample_point);
	vec3 smooth_fraction = cell_fraction * cell_fraction * (3.0 - 2.0 * cell_fraction);

	float corner_000 = hash_3d_to_float(cell_index + vec3(0.0, 0.0, 0.0));
	float corner_100 = hash_3d_to_float(cell_index + vec3(1.0, 0.0, 0.0));
	float corner_010 = hash_3d_to_float(cell_index + vec3(0.0, 1.0, 0.0));
	float corner_110 = hash_3d_to_float(cell_index + vec3(1.0, 1.0, 0.0));
	float corner_001 = hash_3d_to_float(cell_index + vec3(0.0, 0.0, 1.0));
	float corner_101 = hash_3d_to_float(cell_index + vec3(1.0, 0.0, 1.0));
	float corner_011 = hash_3d_to_float(cell_index + vec3(0.0, 1.0, 1.0));
	float corner_111 = hash_3d_to_float(cell_index + vec3(1.0, 1.0, 1.0));

	float lerp_x00 = mix(corner_000, corner_100, smooth_fraction.x);
	float lerp_x10 = mix(corner_010, corner_110, smooth_fraction.x);
	float lerp_x01 = mix(corner_001, corner_101, smooth_fraction.x);
	float lerp_x11 = mix(corner_011, corner_111, smooth_fraction.x);

	float lerp_xy0 = mix(lerp_x00, lerp_x10, smooth_fraction.y);
	float lerp_xy1 = mix(lerp_x01, lerp_x11, smooth_fraction.y);
	return mix(lerp_xy0, lerp_xy1, smooth_fraction.z);
}


float fbm_3d_four_octaves(vec3 sample_point) {
	float total_value = 0.0;
	float current_amplitude = 0.52;
	vec3 current_point = sample_point;
	for (int octave_index = 0; octave_index < 4; octave_index++) {
		total_value += current_amplitude * value_noise_3d(current_point);
		current_point = current_point * 2.07 + vec3(17.3, 9.1, 23.7);
		current_amplitude *= 0.54;
	}
	return total_value;
}


void vertex() {
	local_surface_position = VERTEX;
	world_origin_offset = vec3(MODEL_MATRIX[3].x, 0.0, MODEL_MATRIX[3].z) * instance_rust_variation;
}


void fragment() {
	// Screen-space Nyquist anti-aliasing filter: 1.0 up close, smoothly fades sub-pixel analytical moire at far distance
	float uv_step_per_pixel = length(vec2(dFdx(UV.x), dFdy(UV.x)));
	float waves_per_pixel = uv_step_per_pixel / max(wave_pitch_meters, 0.005);
	float wave_detail_fade = 1.0 - smoothstep(0.22, 0.46, waves_per_pixel);

	// 1. Tangent-space 12-layer analytical sinusoidal Parallax Occlusion Mapping along UV.x
	float wave_frequency = (2.0 * PI) / max(wave_pitch_meters, 0.005);
	float view_dot_normal = max(abs(dot(VIEW, NORMAL)), 0.22);
	float view_dot_tangent = dot(VIEW, TANGENT);
	float maximum_u_shift = -(view_dot_tangent / view_dot_normal) * wave_depth_meters * wave_detail_fade;

	const int POM_LAYER_COUNT = 12;
	float layer_step = 1.0 / float(POM_LAYER_COUNT);

	float previous_u = UV.x;
	float previous_ray_depth = 0.0;
	float previous_surface_depth = 0.5 - 0.5 * sin(previous_u * wave_frequency);
	float resolved_u = UV.x;
	bool found_intersection = false;

	for (int layer_index = 1; layer_index <= POM_LAYER_COUNT; layer_index++) {
		float current_ray_depth = float(layer_index) * layer_step;
		float current_u = UV.x + (maximum_u_shift * current_ray_depth);
		float current_surface_depth = 0.5 - 0.5 * sin(current_u * wave_frequency);

		if (!found_intersection && current_ray_depth >= current_surface_depth) {
			float depth_before_hit = max(previous_surface_depth - previous_ray_depth, 0.0);
			float depth_after_hit = max(current_ray_depth - current_surface_depth, 0.0);
			float secant_weight = depth_before_hit / max(depth_before_hit + depth_after_hit, 0.0001);
			resolved_u = mix(previous_u, current_u, secant_weight);
			found_intersection = true;
		}

		previous_u = current_u;
		previous_ray_depth = current_ray_depth;
		previous_surface_depth = current_surface_depth;
	}

	if (!found_intersection) {
		resolved_u = UV.x + maximum_u_shift;
	}

	// 2. Analytical sinusoidal wave normal + micro-cavity trough AO (Nyquist-filtered at far distance)
	float resolved_phase = resolved_u * wave_frequency;
	float wave_slope_du = ((PI * wave_depth_meters) / max(wave_pitch_meters, 0.005)) * cos(resolved_phase) * wave_detail_fade;
	vec3 analytical_wave_normal = normalize(vec3(-wave_slope_du, 0.0, 1.0));
	float wave_height_ratio = mix(0.5, 0.5 + 0.5 * sin(resolved_phase), wave_detail_fade);
	float wave_trough_ao = mix(0.56, 1.0, smoothstep(0.0, 0.78, wave_height_ratio));

	// 3. Sample calibrated Poly Haven rusty sheet base maps at POM-displaced UV
	vec2 displaced_uv = vec2(resolved_u, UV.y) * texture_uv_scale;
	vec3 sheet_base_albedo = texture(rusty_sheet_albedo_texture, displaced_uv).rgb;
	float sheet_base_roughness = texture(rusty_sheet_roughness_texture, displaced_uv).r;
	vec3 micro_normal_sample = texture(rusty_sheet_normal_texture, displaced_uv).xyz * 2.0 - 1.0;

	// Whiteout tangent-space blend of analytical wave normal and micro-rust normal
	vec3 combined_tangent_normal = normalize(vec3(
		analytical_wave_normal.xy + (micro_normal_sample.xy * micro_normal_strength),
		max(analytical_wave_normal.z * max(micro_normal_sample.z, 0.1), 0.05)
	));

	// 4. Photorealistic fine monsoon weathering: thin vertical runoff streaks + texture-driven speckles + lap grime
	vec3 shifted_position = local_surface_position + world_origin_offset;
	float fine_vertical_streaks = fbm_3d_four_octaves(vec3(shifted_position.x * 3.4, shifted_position.y * 0.42, shifted_position.z * 3.4));
	float medium_weathered_wash = fbm_3d_four_octaves(vec3(shifted_position.x * 1.15, shifted_position.y * 0.65, shifted_position.z * 1.15) + vec3(4.1, 1.7, 7.3));
	float photo_rust_seed = clamp(1.15 - dot(sheet_base_albedo, vec3(0.45, 0.40, 0.35)) * 2.2, 0.0, 1.0);
	float combined_rust_signal = (fine_vertical_streaks * 0.52) + (medium_weathered_wash * 0.26) + (photo_rust_seed * 0.34);
	float rust_mask = smoothstep(0.50, 0.78, combined_rust_signal) * rust_coverage_amount;

	// Subtle extra warm oxidation trapped inside rain troughs
	rust_mask = clamp(rust_mask + (1.0 - wave_height_ratio) * 0.08 * medium_weathered_wash, 0.0, 0.85);

	float rust_hue_noise = fbm_3d_four_octaves(shifted_position * 3.2);
	vec3 rust_patch_color = mix(rust_dark_color, rust_warm_color, smoothstep(0.28, 0.72, rust_hue_noise));

	// Subtle dusty zinc mottling so clean panels look naturally aged rather than sterile silver
	float zinc_mottle = mix(0.88, 1.08, medium_weathered_wash);
	vec3 galvanized_albedo = mix(sheet_base_albedo, galvanized_zinc_tint * zinc_mottle, zinc_blend_factor);
	vec3 weathered_albedo = mix(galvanized_albedo, rust_patch_color, rust_mask);
	float trough_albedo_shade = mix(0.82, 1.0, wave_height_ratio);

	ALBEDO = weathered_albedo * trough_albedo_shade;
	METALLIC = mix(zinc_metallic_value, rust_metallic_value, rust_mask);
	ROUGHNESS = clamp(mix(sheet_base_roughness * 0.80 + 0.16, rust_roughness_value, rust_mask), 0.26, 0.96);
	if (enable_galvanized_backface && !FRONT_FACING) {
		ALBEDO = backface_zinc_color * mix(0.84, 1.04, medium_weathered_wash) * trough_albedo_shade;
		METALLIC = 0.52;
		ROUGHNESS = clamp(sheet_base_roughness * 0.55 + 0.34, 0.42, 0.82);
	}
	AO = wave_trough_ao;
	AO_LIGHT_AFFECT = 0.62;
	NORMAL_MAP = combined_tangent_normal * 0.5 + 0.5;
	NORMAL_MAP_DEPTH = 1.0;
}
