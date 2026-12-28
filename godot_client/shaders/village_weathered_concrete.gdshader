// File: godot_client/shaders/village_weathered_concrete.gdshader
// Purpose: Weathered Bangladeshi village homestead concrete veranda slab and entry step
//          with subtle monsoon soil mottling and micro-pitting normal depth.

shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

uniform sampler2D concrete_albedo_texture : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D concrete_roughness_texture : hint_roughness_r, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D concrete_normal_texture : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;

uniform float texture_uv_scale : hint_range(0.1, 4.0) = 0.55;
uniform float normal_strength : hint_range(0.0, 2.0) = 0.90;
uniform vec3 monsoon_stain_color : source_color = vec3(0.64, 0.58, 0.50);
uniform vec3 sun_bleached_color : source_color = vec3(1.04, 1.02, 0.98);
uniform float weathering_blend : hint_range(0.0, 1.0) = 0.58;

varying vec3 local_slab_position;


float hash_3d_concrete(vec3 grid_cell) {
	vec3 wrapped = fract(grid_cell * 0.1031);
	wrapped += dot(wrapped, wrapped.yzx + 33.33);
	return fract((wrapped.x + wrapped.y) * wrapped.z);
}


float value_noise_concrete(vec3 sample_point) {
	vec3 cell_index = floor(sample_point);
	vec3 cell_fraction = fract(sample_point);
	vec3 smooth_fraction = cell_fraction * cell_fraction * (3.0 - 2.0 * cell_fraction);

	float c000 = hash_3d_concrete(cell_index + vec3(0.0, 0.0, 0.0));
	float c100 = hash_3d_concrete(cell_index + vec3(1.0, 0.0, 0.0));
	float c010 = hash_3d_concrete(cell_index + vec3(0.0, 1.0, 0.0));
	float c110 = hash_3d_concrete(cell_index + vec3(1.0, 1.0, 0.0));
	float c001 = hash_3d_concrete(cell_index + vec3(0.0, 0.0, 1.0));
	float c101 = hash_3d_concrete(cell_index + vec3(1.0, 0.0, 1.0));
	float c011 = hash_3d_concrete(cell_index + vec3(0.0, 1.0, 1.0));
	float c111 = hash_3d_concrete(cell_index + vec3(1.0, 1.0, 1.0));

	float x00 = mix(c000, c100, smooth_fraction.x);
	float x10 = mix(c010, c110, smooth_fraction.x);
	float x01 = mix(c001, c101, smooth_fraction.x);
	float x11 = mix(c011, c111, smooth_fraction.x);

	return mix(mix(x00, x10, smooth_fraction.y), mix(x01, x11, smooth_fraction.y), smooth_fraction.z);
}


void vertex() {
	local_slab_position = VERTEX;
}


void fragment() {
	vec2 scaled_uv = UV * texture_uv_scale;
	vec3 concrete_albedo = texture(concrete_albedo_texture, scaled_uv).rgb;
	float concrete_roughness = texture(concrete_roughness_texture, scaled_uv).r;

	// Large dusty monsoon damp mottling matching Blender Mat_Homestead_Weathered_Concrete
	float mottle_low = value_noise_concrete(local_slab_position * 0.65);
	float mottle_high = value_noise_concrete(local_slab_position * 1.45 + vec3(5.2, 2.7, 8.1));
	float mottle_factor = smoothstep(0.32, 0.72, mottle_low * 0.68 + mottle_high * 0.32);
	vec3 weathering_tint = mix(monsoon_stain_color, sun_bleached_color, mottle_factor);

	ALBEDO = mix(concrete_albedo, concrete_albedo * weathering_tint, weathering_blend);
	METALLIC = 0.0;
	ROUGHNESS = clamp(concrete_roughness * 0.92 + 0.08, 0.45, 0.98);
	NORMAL_MAP = texture(concrete_normal_texture, scaled_uv).rgb;
	NORMAL_MAP_DEPTH = normal_strength;
}
