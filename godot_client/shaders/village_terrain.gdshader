// File: godot_client/shaders/village_terrain.gdshader
// Purpose: Low-end-optimized photorealistic short village turf (Grass001 + Grass004) with
//          organic dirt patches (Ground048), Ganges River Pebbles & damp silt along shorelines,
//          dynamic wet lapping waterline sheen, 1-tap parallax relief, and branch-skipped biomes
//          (cuts texture fetches from ~60/pixel down to ~8/pixel for blazing low-end GPU FPS!).

shader_type spatial;
render_mode cull_back, diffuse_burley, specular_schlick_ggx;

uniform sampler2D biome_splatmap_texture : filter_linear, repeat_disable;

uniform sampler2D grass_albedo_texture : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D grass_normal_texture : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D grass_roughness_texture : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D grass_height_texture : filter_linear_mipmap_anisotropic, repeat_enable;

uniform sampler2D meadow_detail_albedo_texture : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D meadow_detail_normal_texture : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D meadow_detail_roughness_texture : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D meadow_detail_height_texture : filter_linear_mipmap_anisotropic, repeat_enable;

uniform sampler2D under_dirt_albedo_texture : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D under_dirt_normal_texture : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D under_dirt_roughness_texture : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D under_dirt_height_texture : filter_linear_mipmap_anisotropic, repeat_enable;

uniform sampler2D sand_albedo_texture : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D sand_normal_texture : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D sand_roughness_texture : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D sand_height_texture : filter_linear_mipmap_anisotropic, repeat_enable;

uniform sampler2D mud_albedo_texture : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D mud_normal_texture : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D mud_roughness_texture : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D mud_height_texture : filter_linear_mipmap_anisotropic, repeat_enable;

uniform sampler2D earth_albedo_texture : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D earth_normal_texture : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D earth_roughness_texture : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D earth_height_texture : filter_linear_mipmap_anisotropic, repeat_enable;

uniform float grass_uv_tile_scale = 0.38;
uniform float under_dirt_uv_tile_scale = 0.36;
uniform float sand_uv_tile_scale = 0.42;
uniform float mud_uv_tile_scale = 0.28;
uniform float earth_uv_tile_scale = 0.24;
uniform float height_blend_sharpness : hint_range(0.05, 0.5) = 0.18;
uniform float normal_map_depth_scale : hint_range(0.2, 2.2) = 0.82;
uniform float terrain_pom_depth_meters : hint_range(0.0, 0.14) = 0.026;
uniform float river_water_level_y = -0.72;

uniform vec3 grass_deep_lush_tint : source_color = vec3(0.92, 1.00, 0.86);
uniform vec3 grass_sunlit_patch_tint : source_color = vec3(0.94, 0.99, 0.86);
uniform vec3 under_dirt_tint_color : source_color = vec3(0.76, 0.76, 0.70);
uniform vec3 sand_tint_color : source_color = vec3(1.00, 0.94, 0.84);
uniform vec3 mud_tint_color : source_color = vec3(0.68, 0.59, 0.46);
uniform vec3 earth_tint_color : source_color = vec3(0.86, 0.77, 0.62);
uniform float dirt_patch_coverage_strength : hint_range(0.0, 1.0) = 0.86;

varying vec3 world_vertex_position;
varying float camera_distance_meters;

vec2 rotate_2d(vec2 input_vec, float angle_radians)
{
	float c = cos(angle_radians);
	float s = sin(angle_radians);
	return vec2((input_vec.x * c) - (input_vec.y * s), (input_vec.x * s) + (input_vec.y * c));
}

float hash_2d(vec2 grid_cell)
{
	return fract(sin(dot(grid_cell, vec2(127.1, 311.7))) * 43758.5453123);
}

float fast_noise_2d(vec2 p)
{
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(
		mix(hash_2d(i), hash_2d(i + vec2(1.0, 0.0)), u.x),
		mix(hash_2d(i + vec2(0.0, 1.0)), hash_2d(i + vec2(1.0, 1.0)), u.x),
		u.y
	);
}

float compute_organic_dirt_patch(vec2 world_xz)
{
	vec2 warp = vec2(
		fast_noise_2d(rotate_2d(world_xz, 0.42) * 0.11 + vec2(3.1, 7.4)) - 0.5,
		fast_noise_2d(rotate_2d(world_xz, 1.17) * 0.11 + vec2(11.8, 2.6)) - 0.5
	) * 6.5;
	vec2 w_xz = world_xz + warp;
	float o1 = fast_noise_2d(rotate_2d(w_xz, 0.31) * 0.105 + vec2(1.7, 4.3));
	float o2 = fast_noise_2d(rotate_2d(w_xz, 1.04) * 0.24 - vec2(6.2, 2.9));
	float o3 = fast_noise_2d(rotate_2d(world_xz, 1.92) * 0.58 + vec2(8.4, 1.2));
	float fbm = (o1 * 0.54) + (o2 * 0.31) + (o3 * 0.15);
	return smoothstep(0.57, 0.76, fbm);
}

void vertex()
{
	world_vertex_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	camera_distance_meters = length(CAMERA_POSITION_WORLD - world_vertex_position);
}

void fragment()
{
	vec3 splat_rgb = texture(biome_splatmap_texture, UV).rgb;
	float w_sand = splat_rgb.r;
	float w_mud = splat_rgb.g;
	float w_earth = splat_rgb.b;
	float w_grass = clamp(1.0 - (w_sand + w_mud + w_earth), 0.0, 1.0);

	vec2 world_xz = world_vertex_position.xz;

	// Cheap 1-tap parallax shift only within 16m on dominant active biome
	vec2 pom_xz = world_xz;
	if (camera_distance_meters < 16.0 && terrain_pom_depth_meters > 0.001)
	{
		float pom_fade = 1.0 - smoothstep(8.0, 16.0, camera_distance_meters);
		float h_dom = 0.5;
		if (w_sand > 0.35)
		{
			h_dom = texture(sand_height_texture, world_xz * sand_uv_tile_scale).r;
		}
		else if (w_earth > 0.35)
		{
			h_dom = texture(earth_height_texture, world_xz * earth_uv_tile_scale).r;
		}
		else
		{
			h_dom = texture(grass_height_texture, world_xz * grass_uv_tile_scale).r;
		}
		vec3 view_dir = normalize(CAMERA_POSITION_WORLD - world_vertex_position);
		pom_xz = world_xz - ((view_dir.xz / max(view_dir.y, 0.35)) * ((1.0 - h_dom) * terrain_pom_depth_meters * pom_fade));
	}

	// Branch-skip inactive biomes so each pixel only fetches what it actually displays!
	vec3 col_grass = vec3(0.0);
	vec3 nrm_grass = vec3(0.5, 0.5, 1.0);
	float rgh_grass = 0.90;
	float h_grass = 0.5;

	if (w_grass > 0.01)
	{
		float raw_dirt = compute_organic_dirt_patch(world_xz) * dirt_patch_coverage_strength;
		float meadow_macro = fast_noise_2d(rotate_2d(world_xz, 0.52) * 0.052 + vec2(2.3, 5.1));
		vec2 g_uv1 = pom_xz * grass_uv_tile_scale;
		vec2 g_uv2 = rotate_2d(pom_xz * (grass_uv_tile_scale * 0.73), 0.68) + vec2(3.7, 1.9);

		vec3 g_deep = texture(grass_albedo_texture, g_uv1).rgb * grass_deep_lush_tint;
		vec3 g_sun = texture(meadow_detail_albedo_texture, g_uv2).rgb * grass_sunlit_patch_tint;
		vec3 turf_col = mix(g_deep, g_sun, meadow_macro * 0.52);
		vec3 turf_nrm = texture(grass_normal_texture, g_uv1).rgb;
		float turf_rgh = texture(grass_roughness_texture, g_uv1).r;
		float turf_h = texture(grass_height_texture, g_uv1).r;

		if (raw_dirt > 0.02)
		{
			vec2 d_uv = pom_xz * under_dirt_uv_tile_scale;
			vec3 d_col = texture(under_dirt_albedo_texture, d_uv).rgb * under_dirt_tint_color;
			vec3 d_nrm = texture(under_dirt_normal_texture, d_uv).rgb;
			float d_rgh = texture(under_dirt_roughness_texture, d_uv).r;
			float d_h = texture(under_dirt_height_texture, d_uv).r;
			float dirt_blend = clamp(raw_dirt + ((d_h - turf_h) * 0.30 * smoothstep(0.04, 0.50, raw_dirt)), 0.0, 0.92);
			col_grass = mix(turf_col, d_col, dirt_blend) * mix(0.89, 1.07, meadow_macro);
			nrm_grass = mix(turf_nrm, d_nrm, dirt_blend);
			rgh_grass = mix(turf_rgh, d_rgh, dirt_blend);
			h_grass = mix(turf_h, d_h, dirt_blend);
		}
		else
		{
			col_grass = turf_col * mix(0.89, 1.07, meadow_macro);
			nrm_grass = turf_nrm;
			rgh_grass = turf_rgh;
			h_grass = turf_h;
		}
	}

	vec3 col_sand = vec3(0.0);
	vec3 nrm_sand = vec3(0.5, 0.5, 1.0);
	float rgh_sand = 0.85;
	float h_sand = 0.5;
	if (w_sand > 0.01)
	{
		vec2 s_uv = pom_xz * sand_uv_tile_scale;
		col_sand = texture(sand_albedo_texture, s_uv).rgb * sand_tint_color;
		nrm_sand = texture(sand_normal_texture, s_uv).rgb;
		rgh_sand = texture(sand_roughness_texture, s_uv).r;
		h_sand = texture(sand_height_texture, s_uv).r;
	}

	vec3 col_mud = vec3(0.0);
	vec3 nrm_mud = vec3(0.5, 0.5, 1.0);
	float rgh_mud = 0.88;
	float h_mud = 0.5;
	if (w_mud > 0.01)
	{
		vec2 m_uv = pom_xz * mud_uv_tile_scale;
		col_mud = texture(mud_albedo_texture, m_uv).rgb * mud_tint_color;
		nrm_mud = texture(mud_normal_texture, m_uv).rgb;
		rgh_mud = texture(mud_roughness_texture, m_uv).r;
		h_mud = texture(mud_height_texture, m_uv).r;
	}

	vec3 col_earth = vec3(0.0);
	vec3 nrm_earth = vec3(0.5, 0.5, 1.0);
	float rgh_earth = 0.90;
	float h_earth = 0.5;
	if (w_earth > 0.01)
	{
		vec2 e_uv = pom_xz * earth_uv_tile_scale;
		col_earth = texture(earth_albedo_texture, e_uv).rgb * earth_tint_color;
		nrm_earth = texture(earth_normal_texture, e_uv).rgb;
		rgh_earth = texture(earth_roughness_texture, e_uv).r;
		h_earth = texture(earth_height_texture, e_uv).r;
	}

	// Height-aware 4-biome blending
	float s_g = w_grass + (h_grass * w_grass * 0.42);
	float s_s = w_sand + (h_sand * w_sand * 0.48);
	float s_m = w_mud + (h_mud * w_mud * 0.44);
	float s_e = w_earth + (h_earth * w_earth * 0.42);

	float hi = max(max(s_g, s_s), max(s_m, s_e));
	float th = hi - height_blend_sharpness;

	float b_g = max(s_g - th, 0.0);
	float b_s = max(s_s - th, 0.0);
	float b_m = max(s_m - th, 0.0);
	float b_e = max(s_e - th, 0.0);
	float inv_sum = 1.0 / (b_g + b_s + b_m + b_e + 0.0001);
	b_g *= inv_sum;
	b_s *= inv_sum;
	b_m *= inv_sum;
	b_e *= inv_sum;

	vec3 final_albedo = (col_grass * b_g) + (col_sand * b_s) + (col_mud * b_m) + (col_earth * b_e);
	vec3 final_normal = (nrm_grass * b_g) + (nrm_sand * b_s) + (nrm_mud * b_m) + (nrm_earth * b_e);
	float final_rough = (rgh_grass * b_g) + (rgh_sand * b_s) + (rgh_mud * b_m) + (rgh_earth * b_e);
	float final_height = (h_grass * b_g) + (h_sand * b_s) + (h_mud * b_m) + (h_earth * b_e);

	// Wet lapping shoreline glistening along rivers & ponds
	float shore_presence = clamp(b_s + (b_m * 0.85), 0.0, 1.0);
	float soaked_wet = 0.0;
	if (shore_presence > 0.02 && world_vertex_position.y < (river_water_level_y + 0.85))
	{
		float shore_n = fast_noise_2d(world_xz * 0.45);
		float lap = sin((world_xz.x * 0.35) - (TIME * 1.85) + (shore_n * 4.5)) * 0.032;
		float h_above = world_vertex_position.y - (river_water_level_y + lap);
		soaked_wet = (1.0 - smoothstep(-0.08, 0.24 + (shore_n * 0.10), h_above)) * shore_presence;
		float damp = (1.0 - smoothstep(0.14, 0.50 + (shore_n * 0.14), h_above)) * shore_presence;
		final_albedo *= mix(1.0, 0.72, damp * 0.65);
		final_albedo *= mix(1.0, 0.56, soaked_wet);
		final_rough = mix(final_rough, 0.42, damp * 0.45);
		final_rough = mix(final_rough, 0.14, soaked_wet * 0.88);
	}

	float far_t = smoothstep(32.0, 115.0, camera_distance_meters);
	ALBEDO = clamp(final_albedo, 0.0, 1.0);
	NORMAL_MAP = final_normal;
	NORMAL_MAP_DEPTH = mix(normal_map_depth_scale, 0.42, far_t);
	AO = mix(0.74, 1.0, final_height);
	ROUGHNESS = clamp(final_rough, 0.12, 0.96);
	SPECULAR = mix(0.16, 0.62, soaked_wet);
	METALLIC = 0.0;
}
