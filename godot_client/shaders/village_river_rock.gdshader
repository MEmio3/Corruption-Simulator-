// File: godot_client/shaders/village_river_rock.gdshader
// Purpose: Renders sculpted GPU-instanced riverbank stones, weathered granite cobbles, and
//          half-submerged mossy boulders using real 1K Poly Haven rock normal/roughness/AO maps
//          tinted to natural warm sunlit river stone (matching Ganges River Pebbles!), with
//          automatic waterline glistening wetness and olive river-moss caps on dry tops!

shader_type spatial;
render_mode cull_back, diffuse_burley, specular_schlick_ggx;

uniform sampler2D rock_albedo_map : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D rock_normal_map : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D rock_roughness_map : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D rock_ao_map : filter_linear_mipmap_anisotropic, repeat_enable;

uniform float rock_uv_scale = 1.40;
uniform float river_water_level_y = -0.72;
// Warm weathered Bengal river granite & sandstone cobble tones harmonizing with Ganges pebbles
uniform vec3 stone_base_warm_tan : source_color = vec3(0.58, 0.51, 0.43);
uniform vec3 stone_base_cool_grey : source_color = vec3(0.46, 0.45, 0.42);
uniform vec3 river_moss_color : source_color = vec3(0.28, 0.39, 0.18);

varying vec3 world_rock_position;
varying vec3 world_rock_normal;
varying float rock_seed;

float hash_rock_xz(vec2 origin_xz)
{
	return fract(sin(dot(origin_xz, vec2(127.1, 311.7))) * 43758.5453123);
}

void vertex()
{
	world_rock_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_rock_normal = normalize(MODEL_NORMAL_MATRIX * NORMAL);
	rock_seed = hash_rock_xz(floor(MODEL_MATRIX[3].xz * 4.0));
}

void fragment()
{
	vec2 tiled_uv = (UV * rock_uv_scale) + vec2(rock_seed * 0.73, rock_seed * 0.41);
	vec3 tex_sample = texture(rock_albedo_map, tiled_uv).rgb;
	float base_roughness = texture(rock_roughness_map, tiled_uv).r;
	float base_ao = texture(rock_ao_map, tiled_uv).r;

	// Lift Poly Haven dark_rock micro-grain luminance cleanly into natural sunlit river stone tones!
	float rock_grain = clamp(dot(tex_sample, vec3(0.33, 0.34, 0.33)) * 5.2, 0.45, 1.35);
	vec3 stone_palette = mix(stone_base_cool_grey, stone_base_warm_tan, rock_seed);
	vec3 base_albedo = stone_palette * rock_grain * mix(0.86, 1.14, fract(rock_seed * 7.31));

	// Automatic waterline splash wetness: submerged & lapping lower half darkens & glistens cleanly
	float height_above_water = world_rock_position.y - river_water_level_y;
	float wet_mask = 1.0 - smoothstep(-0.04, 0.22, height_above_water);
	float damp_mask = 1.0 - smoothstep(0.14, 0.40, height_above_water);

	// Soft natural olive river-moss caps on upward-facing dry tops
	float moss_mask = smoothstep(0.42, 0.80, world_rock_normal.y) * smoothstep(0.08, 0.30, height_above_water) * smoothstep(0.20, 0.85, rock_seed);

	vec3 shaded_albedo = mix(base_albedo, river_moss_color * (0.72 + (base_ao * 0.50)), moss_mask * 0.56);
	shaded_albedo = shaded_albedo * mix(1.0, 0.78, damp_mask * 0.65);
	shaded_albedo = shaded_albedo * mix(1.0, 0.58, wet_mask);

	float final_roughness = mix(clamp(base_roughness, 0.65, 0.94), 0.88, moss_mask * 0.50);
	final_roughness = mix(final_roughness, 0.18, wet_mask * 0.86);

	ALBEDO = clamp(shaded_albedo, 0.0, 1.0);
	NORMAL_MAP = texture(rock_normal_map, tiled_uv).rgb;
	NORMAL_MAP_DEPTH = 1.45;
	AO = mix(1.0, base_ao, 0.72);
	ROUGHNESS = clamp(final_roughness, 0.16, 0.96);
	SPECULAR = mix(0.22, 0.60, wet_mask);
	METALLIC = 0.0;
}
