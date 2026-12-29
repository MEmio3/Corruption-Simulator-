// File: godot_client/shaders/bridge_wet_concrete.gdshader
// Purpose: Board-formed structural concrete shader for B05 Village Bridge piers, abutments, and T-girders.
//          Uses world-space elevation Y against river_water_level_y (-0.72m) to seamlessly darken
//          and add damp river-silt/algae wetness along the splash zone & submerged pier footings.

shader_type spatial;
render_mode cull_back, diffuse_burley, specular_schlick_ggx;

uniform sampler2D concrete_albedo_texture : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D concrete_roughness_texture : hint_roughness_r, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D concrete_normal_texture : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;

uniform vec3 dry_concrete_tint : source_color = vec3(1.0, 1.0, 1.0);
uniform vec3 wet_waterline_tint : source_color = vec3(0.42, 0.44, 0.36);
uniform float river_water_level_y = -0.72;
uniform float splash_band_height = 0.72;
uniform float normal_strength : hint_range(0.0, 2.0) = 0.90;

varying float vertex_world_y;


void vertex() {
	vec4 world_position = MODEL_MATRIX * vec4(VERTEX, 1.0);
	vertex_world_y = world_position.y;
}


void fragment() {
	vec3 base_albedo = texture(concrete_albedo_texture, UV).rgb;
	float base_roughness = texture(concrete_roughness_texture, UV).r;

	float dryness_factor = smoothstep(
		river_water_level_y - 0.10,
		river_water_level_y + splash_band_height,
		vertex_world_y
	);

	ALBEDO = base_albedo * mix(wet_waterline_tint, dry_concrete_tint, dryness_factor);
	METALLIC = 0.0;
	ROUGHNESS = mix(0.54, clamp(base_roughness, 0.68, 0.98), dryness_factor);
	SPECULAR = mix(0.38, 0.26, dryness_factor);
	NORMAL_MAP = texture(concrete_normal_texture, UV).rgb;
	NORMAL_MAP_DEPTH = normal_strength;
}
