// File: godot_client/shaders/village_terrain.gdshader
// Purpose: Renders crisp photorealistic short village turf (ambientCG Grass001 + Grass004)
//          with 100% organic rotated-FBM irregular dirt/loam patches underneath (Ground048)
//          using height-aware blending (ZERO straight grid edges!), plus riverbank sand,
//          damp paddy mud, and packed earth shoulders. Shares exact dirt-patch math with
//          village_grass.gdshader so 3D short grass roots fuse seamlessly into the ground.

shader_type spatial;
render_mode cull_back, diffuse_burley, specular_schlick_ggx;

// Opaque RGB biome splatmap: R=Sand Shore, G=Paddy/Trail Mud, B=Packed Earth; Grass = remainder
uniform sampler2D biome_splatmap_texture : filter_linear, repeat_disable;

// Primary lush deep short grass turf (ambientCG Grass001 2K)
uniform sampler2D grass_albedo_texture : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D grass_normal_texture : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D grass_roughness_texture : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D grass_height_texture : filter_linear_mipmap_anisotropic, repeat_enable;

// Secondary sunlit natural village short meadow turf (ambientCG Grass004 2K)
uniform sampler2D meadow_detail_albedo_texture : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D meadow_detail_normal_texture : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D meadow_detail_roughness_texture : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D meadow_detail_height_texture : filter_linear_mipmap_anisotropic, repeat_enable;

// Rich crumbly dark village loam/topsoil for organic dirt patches underneath the grass (ambientCG Ground048 2K)
uniform sampler2D under_dirt_albedo_texture : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D under_dirt_normal_texture : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D under_dirt_roughness_texture : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D under_dirt_height_texture : filter_linear_mipmap_anisotropic, repeat_enable;

// Riverbank sand, paddy mud, and packed earth shoulders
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

// Crisp real-world tiling scales
uniform float grass_uv_tile_scale = 0.38;
uniform float under_dirt_uv_tile_scale = 0.36;
uniform float sand_uv_tile_scale = 0.24;
uniform float mud_uv_tile_scale = 0.22;
uniform float earth_uv_tile_scale = 0.24;
uniform float height_blend_sharpness : hint_range(0.05, 0.5) = 0.16;
uniform float normal_map_depth_scale : hint_range(0.2, 2.0) = 1.15;

// Rich deep natural village chlorophyll & earthy loam calibration (no orange mulch, no neon tint!)
uniform vec3 grass_deep_lush_tint : source_color = vec3(0.92, 1.00, 0.86);
uniform vec3 grass_sunlit_patch_tint : source_color = vec3(0.94, 0.99, 0.86);
uniform vec3 under_dirt_tint_color : source_color = vec3(0.76, 0.76, 0.70);
uniform vec3 sand_tint_color : source_color = vec3(0.95, 0.88, 0.72);
uniform vec3 mud_tint_color : source_color = vec3(0.66, 0.58, 0.43);
uniform vec3 earth_tint_color : source_color = vec3(0.86, 0.77, 0.62);

// Controls organic brown village dirt patches peeking naturally underneath the short grass
uniform float dirt_patch_coverage_strength : hint_range(0.0, 1.0) = 0.86;

varying vec3 world_vertex_position;
varying float camera_distance_meters;

// Rotate a 2D vector to eliminate axis-aligned grid artifacts in both textures and procedural noise
vec2 rotate_2d(vec2 input_vec, float angle_radians)
{
	float cosine_a = cos(angle_radians);
	float sine_a = sin(angle_radians);
	return vec2(
		(input_vec.x * cosine_a) - (input_vec.y * sine_a),
		(input_vec.x * sine_a) + (input_vec.y * cosine_a)
	);
}

// Deterministic 2D hash
float hash_2d(vec2 grid_cell)
{
	return fract(sin(dot(grid_cell, vec2(127.1, 311.7))) * 43758.5453123);
}

// Smooth quintic value noise (C2 continuous -> zero grid crease lines!)
float quintic_noise_2d(vec2 sample_point)
{
	vec2 cell_index = floor(sample_point);
	vec2 local_fraction = fract(sample_point);
	vec2 quintic_fraction = local_fraction * local_fraction * local_fraction * (local_fraction * (local_fraction * 6.0 - 15.0) + 10.0);
	float corner_00 = hash_2d(cell_index);
	float corner_10 = hash_2d(cell_index + vec2(1.0, 0.0));
	float corner_01 = hash_2d(cell_index + vec2(0.0, 1.0));
	float corner_11 = hash_2d(cell_index + vec2(1.0, 1.0));
	return mix(mix(corner_00, corner_10, quintic_fraction.x), mix(corner_01, corner_11, quintic_fraction.x), quintic_fraction.y);
}

// SHARED ROTATED MULTI-OCTAVE DOMAIN-WARPED DIRT PATCH FUNCTION
// (Identical copy inside village_grass.gdshader -> 100% curved irregular soil patches, ZERO straight lines!)
float compute_organic_dirt_patch(vec2 world_xz)
{
	// Two rotated domain-warp octaves twist all patch borders organically
	vec2 warp_a = vec2(
		quintic_noise_2d(rotate_2d(world_xz, 0.42) * 0.11 + vec2(3.1, 7.4)) - 0.5,
		quintic_noise_2d(rotate_2d(world_xz, 1.17) * 0.11 + vec2(11.8, 2.6)) - 0.5
	) * 6.8;
	vec2 warp_b = vec2(
		quintic_noise_2d(rotate_2d(world_xz, 0.89) * 0.27 + vec2(5.2, 1.9)) - 0.5,
		quintic_noise_2d(rotate_2d(world_xz, 1.73) * 0.27 + vec2(9.4, 6.1)) - 0.5
	) * 2.2;
	vec2 warped_xz = world_xz + warp_a + warp_b;

	// Four rotated noise octaves produce varied 2m-8m irregular natural village dirt spots!
	float octave_1 = quintic_noise_2d(rotate_2d(warped_xz, 0.31) * 0.105 + vec2(1.7, 4.3));
	float octave_2 = quintic_noise_2d(rotate_2d(warped_xz, 1.04) * 0.23 - vec2(6.2, 2.9));
	float octave_3 = quintic_noise_2d(rotate_2d(warped_xz, 1.82) * 0.49 + vec2(8.4, 1.2));
	float octave_4 = quintic_noise_2d(rotate_2d(world_xz, 2.41) * 1.15 - vec2(3.3, 5.7));
	float fbm_val = (octave_1 * 0.46) + (octave_2 * 0.28) + (octave_3 * 0.17) + (octave_4 * 0.09);

	// Soft irregular feathered dirt patches (~22-26% scattered naturally across fields)
	return smoothstep(0.57, 0.76, fbm_val);
}

void vertex()
{
	world_vertex_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	camera_distance_meters = length(CAMERA_POSITION_WORLD - world_vertex_position);
}

void fragment()
{
	vec3 splat_rgb = texture(biome_splatmap_texture, UV).rgb;
	float weight_sand_raw = splat_rgb.r;
	float weight_mud_raw = splat_rgb.g;
	float weight_earth_raw = splat_rgb.b;
	float weight_grass_raw = clamp(1.0 - (weight_sand_raw + weight_mud_raw + weight_earth_raw), 0.0, 1.0);

	// Dual rotated UV scales completely eliminate repetition across the 380m x 230m map
	vec2 grass_uv_primary = world_vertex_position.xz * grass_uv_tile_scale;
	vec2 grass_uv_rotated = rotate_2d(world_vertex_position.xz * (grass_uv_tile_scale * 0.73), 0.68) + vec2(3.7, 1.9);
	vec2 under_dirt_uv_primary = world_vertex_position.xz * under_dirt_uv_tile_scale;
	vec2 under_dirt_uv_rotated = rotate_2d(world_vertex_position.xz * (under_dirt_uv_tile_scale * 0.64), 1.12) + vec2(5.2, 2.4);

	vec2 sand_uv = world_vertex_position.xz * sand_uv_tile_scale;
	vec2 mud_uv = world_vertex_position.xz * mud_uv_tile_scale;
	vec2 earth_uv = world_vertex_position.xz * earth_uv_tile_scale;

	// Broad organic sunlit-vs-shaded meadow variation (rotated quintic noise -> zero grid lines!)
	float meadow_macro_noise = quintic_noise_2d(rotate_2d(world_vertex_position.xz, 0.52) * 0.048 + vec2(2.3, 5.1));
	float meadow_medium_noise = quintic_noise_2d(rotate_2d(world_vertex_position.xz, 1.34) * 0.14 - vec2(4.2, 1.7));
	float meadow_sun_mix = clamp((meadow_macro_noise * 0.62) + (meadow_medium_noise * 0.38), 0.0, 1.0);

	// Sample lush deep Grass001 + sunlit outdoor Grass004
	vec3 grass_deep_albedo = texture(grass_albedo_texture, grass_uv_primary).rgb * grass_deep_lush_tint;
	vec3 grass_sunlit_albedo = texture(meadow_detail_albedo_texture, grass_uv_rotated).rgb * grass_sunlit_patch_tint;
	vec3 turf_albedo = mix(grass_deep_albedo, grass_sunlit_albedo, meadow_sun_mix * 0.52);

	vec3 turf_normal = mix(
		texture(grass_normal_texture, grass_uv_primary).rgb,
		texture(meadow_detail_normal_texture, grass_uv_rotated).rgb,
		meadow_sun_mix * 0.50
	);
	float turf_roughness = mix(
		texture(grass_roughness_texture, grass_uv_primary).r,
		texture(meadow_detail_roughness_texture, grass_uv_rotated).r,
		meadow_sun_mix * 0.50
	);
	float turf_height = mix(
		texture(grass_height_texture, grass_uv_primary).r,
		texture(meadow_detail_height_texture, grass_uv_rotated).r,
		meadow_sun_mix * 0.50
	);

	// Sample rich crumbly dark-brown village loam/topsoil (Ground048) for dirt patches underneath grass
	vec3 dirt_sample_a = texture(under_dirt_albedo_texture, under_dirt_uv_primary).rgb;
	vec3 dirt_sample_b = texture(under_dirt_albedo_texture, under_dirt_uv_rotated).rgb;
	vec3 under_dirt_albedo = mix(dirt_sample_a, dirt_sample_b, 0.40) * under_dirt_tint_color;
	vec3 under_dirt_normal = mix(
		texture(under_dirt_normal_texture, under_dirt_uv_primary).rgb,
		texture(under_dirt_normal_texture, under_dirt_uv_rotated).rgb,
		0.36
	);
	float under_dirt_roughness = texture(under_dirt_roughness_texture, under_dirt_uv_primary).r;
	float under_dirt_height = texture(under_dirt_height_texture, under_dirt_uv_primary).r;

	// Height-blended organic dirt patches peeking naturally underneath and through thin spots in the turf!
	float raw_dirt_patch = compute_organic_dirt_patch(world_vertex_position.xz) * dirt_patch_coverage_strength;
	float height_modulated_dirt = clamp(
		raw_dirt_patch + ((under_dirt_height - turf_height) * 0.34 * smoothstep(0.04, 0.52, raw_dirt_patch)),
		0.0,
		1.0
	);
	float final_dirt_blend = clamp(max(height_modulated_dirt, (1.0 - turf_height) * 0.14), 0.0, 0.92);

	vec3 grass_and_dirt_albedo = mix(turf_albedo, under_dirt_albedo, final_dirt_blend);
	vec3 grass_and_dirt_normal = mix(turf_normal, under_dirt_normal, final_dirt_blend);
	float grass_and_dirt_roughness = mix(turf_roughness, under_dirt_roughness, final_dirt_blend);
	float grass_and_dirt_height = mix(turf_height, under_dirt_height, final_dirt_blend);

	// Broad subtle organic sunlight mottling across large meadows
	float broad_earth_variation = mix(0.88, 1.08, meadow_macro_noise);
	grass_and_dirt_albedo = grass_and_dirt_albedo * broad_earth_variation;

	// Height-aware 4-biome blending with riverbank sand, paddy mud, and packed earth shoulders
	float sand_height_value = texture(sand_height_texture, sand_uv).r;
	float mud_height_value = texture(mud_height_texture, mud_uv).r;
	float earth_height_value = texture(earth_height_texture, earth_uv).r;

	float score_grass = weight_grass_raw + (grass_and_dirt_height * weight_grass_raw * 0.42);
	float score_sand = weight_sand_raw + (sand_height_value * weight_sand_raw * 0.42);
	float score_mud = weight_mud_raw + (mud_height_value * weight_mud_raw * 0.42);
	float score_earth = weight_earth_raw + (earth_height_value * weight_earth_raw * 0.42);

	float highest_score = max(max(score_grass, score_sand), max(score_mud, score_earth));
	float threshold_score = highest_score - height_blend_sharpness;

	float blend_grass = max(score_grass - threshold_score, 0.0);
	float blend_sand = max(score_sand - threshold_score, 0.0);
	float blend_mud = max(score_mud - threshold_score, 0.0);
	float blend_earth = max(score_earth - threshold_score, 0.0);

	float total_blend_weight = blend_grass + blend_sand + blend_mud + blend_earth + 0.0001;
	blend_grass = blend_grass / total_blend_weight;
	blend_sand = blend_sand / total_blend_weight;
	blend_mud = blend_mud / total_blend_weight;
	blend_earth = blend_earth / total_blend_weight;

	vec3 sand_albedo = texture(sand_albedo_texture, sand_uv).rgb * sand_tint_color;
	vec3 mud_albedo = texture(mud_albedo_texture, mud_uv).rgb * mud_tint_color;
	vec3 earth_albedo = texture(earth_albedo_texture, earth_uv).rgb * earth_tint_color;

	vec3 final_albedo_color = (
		(grass_and_dirt_albedo * blend_grass)
		+ (sand_albedo * blend_sand)
		+ (mud_albedo * blend_mud)
		+ (earth_albedo * blend_earth)
	);

	vec3 sand_normal = texture(sand_normal_texture, sand_uv).rgb;
	vec3 mud_normal = texture(mud_normal_texture, mud_uv).rgb;
	vec3 earth_normal = texture(earth_normal_texture, earth_uv).rgb;

	vec3 final_normal_map = (
		(grass_and_dirt_normal * blend_grass)
		+ (sand_normal * blend_sand)
		+ (mud_normal * blend_mud)
		+ (earth_normal * blend_earth)
	);

	float sand_rough = texture(sand_roughness_texture, sand_uv).r;
	float mud_rough = texture(mud_roughness_texture, mud_uv).r;
	float earth_rough = texture(earth_roughness_texture, earth_uv).r;

	float final_roughness_value = (
		(grass_and_dirt_roughness * blend_grass)
		+ (sand_rough * blend_sand)
		+ (mud_rough * blend_mud)
		+ (earth_rough * blend_earth)
	);

	// Damp darkened shoreline soil right along River Ichamati & village pond waterlines
	float shoreline_wetness = 1.0 - smoothstep(-0.85, -0.20, world_vertex_position.y);
	final_albedo_color = final_albedo_color * mix(1.0, 0.62, shoreline_wetness);
	final_roughness_value = mix(final_roughness_value, 0.28, shoreline_wetness * 0.70);

	float far_distance_factor = smoothstep(38.0, 130.0, camera_distance_meters);
	ALBEDO = clamp(final_albedo_color, 0.0, 1.0);
	NORMAL_MAP = final_normal_map;
	NORMAL_MAP_DEPTH = mix(normal_map_depth_scale, 0.42, far_distance_factor);
	ROUGHNESS = clamp(final_roughness_value, 0.34, 0.96);
	METALLIC = 0.0;
}
