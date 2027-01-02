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

global uniform sampler2D village_sun_shadow_map : filter_linear, repeat_disable;
global uniform vec4 village_baked_shadow_params;
global uniform vec3 village_baked_shadow_tint;

varying vec3 local_slab_position;
varying vec2 world_slab_xz;
varying float camera_distance;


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
	vec3 world_p = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_slab_xz = world_p.xz;
	camera_distance = distance(CAMERA_POSITION_WORLD, world_p);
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

	float baked_sun_sh = 0.0;
	if (village_baked_shadow_params.x > 0.001) {
		vec2 norm = world_slab_xz / vec2(380.0, 230.0) + 0.5;
		if (norm.x >= 0.0 && norm.x <= 1.0 && norm.y >= 0.0 && norm.y <= 1.0) {
			vec2 sz = vec2(textureSize(village_sun_shadow_map, 0));
			vec2 uv = (norm * (sz - 1.0) + 0.5) / sz;
			float dist_blend = (village_baked_shadow_params.z <= 0.5)
				? 1.0
				: smoothstep(village_baked_shadow_params.y, village_baked_shadow_params.z, camera_distance);
			baked_sun_sh = texture(village_sun_shadow_map, uv).r * dist_blend * village_baked_shadow_params.x;
		}
	}

	ALBEDO = mix(concrete_albedo, concrete_albedo * weathering_tint, weathering_blend) * mix(vec3(1.0), village_baked_shadow_tint, baked_sun_sh);
	METALLIC = 0.0;
	ROUGHNESS = clamp(concrete_roughness * 0.92 + 0.08, 0.45, 0.98);
	NORMAL_MAP = texture(concrete_normal_texture, scaled_uv).rgb;
	NORMAL_MAP_DEPTH = normal_strength;
	SPECULAR = 0.25 * (1.0 - baked_sun_sh * 0.85);
}
