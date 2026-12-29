// File: godot_client/shaders/ghat_wet_timber.gdshader
// Purpose: Structural hardwood piling & timber frame shader for B24 Village Ferry Ghat.
//          Uses real world-space elevation Y against river_water_level_y to seamlessly darken
//          and add subtle damp sheen to the splash zone & submerged river pilings.

shader_type spatial;
render_mode cull_back, diffuse_burley, specular_schlick_ggx;

uniform sampler2D timber_albedo_texture : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D timber_roughness_texture : hint_roughness_r, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D timber_normal_texture : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;

uniform vec3 dry_timber_tint : source_color = vec3(0.56, 0.48, 0.40);
uniform vec3 wet_waterline_tint : source_color = vec3(0.18, 0.17, 0.13);
uniform float river_water_level_y = -0.72;
uniform float splash_band_height = 0.58;
uniform float normal_strength : hint_range(0.0, 2.0) = 0.95;

varying float vertex_world_y;


void vertex() {
	vec4 world_position = MODEL_MATRIX * vec4(VERTEX, 1.0);
	vertex_world_y = world_position.y;
}


void fragment() {
	vec3 base_timber_albedo = texture(timber_albedo_texture, UV).rgb;
	float base_roughness = texture(timber_roughness_texture, UV).r;

	// Smooth wetness transition from river water surface up through capillary splash band
	float dryness_factor = smoothstep(
		river_water_level_y - 0.12,
		river_water_level_y + splash_band_height,
		vertex_world_y
	);
	vec3 tinted_albedo = base_timber_albedo * mix(wet_waterline_tint, dry_timber_tint, dryness_factor);

	ALBEDO = tinted_albedo;
	METALLIC = 0.0;
	ROUGHNESS = mix(0.46, clamp(base_roughness, 0.65, 0.96), dryness_factor);
	SPECULAR = mix(0.42, 0.28, dryness_factor);
	NORMAL_MAP = texture(timber_normal_texture, UV).rgb;
	NORMAL_MAP_DEPTH = normal_strength;
}
