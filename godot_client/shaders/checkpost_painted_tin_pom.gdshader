// File: godot_client/shaders/checkpost_painted_tin_pom.gdshader
// Purpose: Painted Bangladeshi Dheu Tin corrugated wall shader using 12-layer analytical
//          sinusoidal Parallax Occlusion Mapping (76.2mm pitch x 18mm wave depth)
//          over custom 2K weathered painted tin PBR textures (Police Blue/White exterior
//          and Police Blue dado / raw galvanized interior) with Euclidean Nyquist filtering.

shader_type spatial;
render_mode cull_back, diffuse_burley, specular_schlick_ggx;

uniform sampler2D tin_albedo_texture : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D tin_roughness_texture : hint_roughness_r, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D tin_metallic_texture : hint_default_black, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D tin_micro_normal_texture : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;

// Real Bangladeshi Dheu Tin corrugation calibration:
// UV.x in [0, 1] spans 2.4384m = exactly 32 real 76.2mm waves (zero fractional mismatch).
uniform float uv_width_meters : hint_range(0.5, 10.0) = 2.4384;
uniform float wave_pitch_meters : hint_range(0.03, 0.20) = 0.0762;
uniform float wave_depth_meters : hint_range(0.004, 0.04) = 0.018;
uniform float micro_normal_strength : hint_range(0.0, 2.0) = 0.72;
uniform float trough_ao_darkness : hint_range(0.3, 1.0) = 0.56;
uniform float trough_albedo_darkness : hint_range(0.6, 1.0) = 0.84;


void fragment() {
	// Convert mesh horizontal UV into exact physical meters along the wall
	float horizontal_meters = UV.x * uv_width_meters;

	// Screen-space Euclidean Nyquist anti-aliasing filter: prevents distant zebra moire
	float meters_per_pixel = length(vec2(dFdx(horizontal_meters), dFdy(horizontal_meters)));
	float waves_per_pixel = meters_per_pixel / max(wave_pitch_meters, 0.005);
	float wave_detail_fade = 1.0 - smoothstep(0.22, 0.46, waves_per_pixel);

	// 1. Tangent-space 12-layer analytical sinusoidal Parallax Occlusion Mapping
	float wave_frequency = (2.0 * PI) / max(wave_pitch_meters, 0.005);
	float view_dot_normal = max(abs(dot(VIEW, NORMAL)), 0.22);
	float view_dot_tangent = dot(VIEW, TANGENT);
	float maximum_meter_shift = -(view_dot_tangent / view_dot_normal) * wave_depth_meters * wave_detail_fade;

	const int POM_LAYER_COUNT = 12;
	float layer_step = 1.0 / float(POM_LAYER_COUNT);

	float previous_meters = horizontal_meters;
	float previous_ray_depth = 0.0;
	float previous_surface_depth = 0.5 - 0.5 * sin(previous_meters * wave_frequency);
	float resolved_meters = horizontal_meters;
	bool found_intersection = false;

	for (int layer_index = 1; layer_index <= POM_LAYER_COUNT; layer_index++) {
		float current_ray_depth = float(layer_index) * layer_step;
		float current_meters = horizontal_meters + (maximum_meter_shift * current_ray_depth);
		float current_surface_depth = 0.5 - 0.5 * sin(current_meters * wave_frequency);

		if (!found_intersection && current_ray_depth >= current_surface_depth) {
			float depth_before_hit = max(previous_surface_depth - previous_ray_depth, 0.0);
			float depth_after_hit = max(current_ray_depth - current_surface_depth, 0.0);
			float secant_weight = depth_before_hit / max(depth_before_hit + depth_after_hit, 0.0001);
			resolved_meters = mix(previous_meters, current_meters, secant_weight);
			found_intersection = true;
		}

		previous_meters = current_meters;
		previous_ray_depth = current_ray_depth;
		previous_surface_depth = current_surface_depth;
	}

	if (!found_intersection) {
		resolved_meters = horizontal_meters + maximum_meter_shift;
	}

	// 2. Analytical 36.6-degree sinusoidal wave normal + physical rain-trough AO
	float resolved_phase = resolved_meters * wave_frequency;
	float wave_slope = ((PI * wave_depth_meters) / max(wave_pitch_meters, 0.005)) * cos(resolved_phase) * wave_detail_fade;
	vec3 analytical_wave_normal = normalize(vec3(-wave_slope, 0.0, 1.0));
	float wave_height_ratio = mix(0.5, 0.5 + 0.5 * sin(resolved_phase), wave_detail_fade);
	float wave_trough_ao = mix(trough_ao_darkness, 1.0, smoothstep(0.0, 0.78, wave_height_ratio));

	// 3. Sample 2K painted PBR maps at POM-displaced UV (clamp V cleanly so stripes never wrap)
	vec2 displaced_uv = vec2(resolved_meters / max(uv_width_meters, 0.01), clamp(UV.y, 0.002, 0.998));
	vec3 painted_albedo = texture(tin_albedo_texture, displaced_uv).rgb;
	float painted_roughness = texture(tin_roughness_texture, displaced_uv).r;
	float painted_metallic = texture(tin_metallic_texture, displaced_uv).r;
	vec3 micro_normal_sample = texture(tin_micro_normal_texture, displaced_uv).xyz * 2.0 - 1.0;

	// Whiteout tangent-space blend combining crisp analytical waves + real photo rust/paint-chip micro-normal
	vec3 combined_tangent_normal = normalize(vec3(
		analytical_wave_normal.xy + (micro_normal_sample.xy * micro_normal_strength),
		max(analytical_wave_normal.z * max(micro_normal_sample.z, 0.1), 0.05)
	));

	float trough_shade = mix(trough_albedo_darkness, 1.0, wave_height_ratio);

	ALBEDO = painted_albedo * trough_shade;
	METALLIC = painted_metallic;
	ROUGHNESS = clamp(painted_roughness, 0.24, 0.96);
	AO = wave_trough_ao;
	AO_LIGHT_AFFECT = 0.62;
	NORMAL_MAP = combined_tangent_normal * 0.5 + 0.5;
	NORMAL_MAP_DEPTH = 1.0;
}
