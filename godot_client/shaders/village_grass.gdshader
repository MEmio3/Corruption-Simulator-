// File: godot_client/shaders/village_grass.gdshader
// Purpose: AAA 3-Ring GPU heightmap-driven ultra-dense short village grass shader:
//          - Samples exact float32 terrain heightmap via bilinear texelFetch (zero float/sink!)
//          - Shares exact rotated-FBM organic dirt-patch function with village_terrain.gdshader
//            so short grass thins naturally while still sprouting right across dirt patches!
//          - Soft organic meadow growth-flow swirl (inspired by JAKL Valley Meadow & Ghost of Tsushima)
//            so tightly packed slender blades flow like velvet instead of stiff spiky starbursts!
//          - Exact length-preserving circular-arc wind bend (sin/cos — ZERO rubber stretching!)
//          - Deep lush chlorophyll palette with sunlit tip glow & seamless root-to-ground fusion

shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;

// Exact 32-bit float terrain elevation map (381x231), exclusion mask (1520x920), & tree-base tall grass mask!
uniform sampler2D terrain_height_texture : filter_nearest, repeat_disable;
uniform sampler2D grass_mask_texture : filter_linear, repeat_disable;
uniform sampler2D tree_tall_grass_mask_texture : hint_default_black, filter_linear, repeat_disable;

// Real photo-scanned lengthwise blade vein texture from local grass_pack_1
uniform sampler2D blade_albedo_texture : source_color, filter_linear_mipmap, repeat_disable;

// Exact Village_Map_corruption terrain world bounds & heightfield grid resolution
uniform vec2 terrain_world_min = vec2(-190.0, -115.0);
uniform vec2 terrain_world_size = vec2(380.0, 230.0);
uniform vec2 terrain_grid_size = vec2(381.0, 231.0);

// World-snapped grid spacing for deterministic per-tuft jitter, yaw, and scale (zero swimming!)
uniform float instance_grid_spacing = 0.24;
uniform float dirt_patch_coverage_strength : hint_range(0.0, 1.0) = 0.86;

// Camera ground focus point updated smoothly by village_grass_field_loader.gd
uniform vec2 grass_focus_world_xz = vec2(0.0, 0.0);
uniform float ring_inner_fade_start = 0.0;
uniform float ring_inner_fade_end = 0.0;
uniform float ring_outer_fade_start = 10.5;
uniform float ring_outer_fade_end = 13.8;

// Rich, deep, natural Valley Meadow chlorophyll palette calibrated to ambientCG Grass001 + Grass004 + Ground048
uniform vec3 turf_root_color : source_color = vec3(0.14, 0.22, 0.08);
uniform vec3 dirt_root_color : source_color = vec3(0.24, 0.22, 0.14);
uniform vec3 deep_blade_mid_color : source_color = vec3(0.22, 0.35, 0.11);
uniform vec3 sunlit_blade_mid_color : source_color = vec3(0.32, 0.44, 0.15);
uniform vec3 sunlit_blade_tip_color : source_color = vec3(0.48, 0.58, 0.21);
uniform vec3 warm_dry_tip_accent : source_color = vec3(0.62, 0.58, 0.26);
uniform vec3 clover_broadleaf_color : source_color = vec3(0.17, 0.30, 0.10);
uniform vec3 backlight_subsurface_color : source_color = vec3(0.48, 0.60, 0.19);

// Natural stiff short-grass wind wave & organic growth-flow parameters (arc-preserving!)
uniform vec2 wind_direction_xz = vec2(0.86, 0.51);
uniform float wind_wave_speed = 1.85;
uniform float wind_gust_frequency = 0.095;
uniform float wind_base_breeze_radians = 0.08;
uniform float wind_gust_max_radians = 0.36;
uniform float wind_micro_flutter_radians = 0.05;
uniform float natural_meadow_groom_radians = 0.24;

varying float blade_height_t;
varying float blade_species_id;
varying float blade_brightness_var;
varying float local_dirt_patch;
varying float local_meadow_sun;
varying float active_gust_wave;
varying float tuft_visibility_scale;
varying float tall_wild_grass_factor;

// Rotate 2D vector (identical helper to village_terrain.gdshader)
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

// Smooth quintic value noise (identical to village_terrain.gdshader!)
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

// IDENTICAL rotated-FBM organic dirt-patch function shared with village_terrain.gdshader!
float compute_organic_dirt_patch(vec2 world_xz)
{
	vec2 warp_a = vec2(
		quintic_noise_2d(rotate_2d(world_xz, 0.42) * 0.11 + vec2(3.1, 7.4)) - 0.5,
		quintic_noise_2d(rotate_2d(world_xz, 1.17) * 0.11 + vec2(11.8, 2.6)) - 0.5
	) * 6.8;
	vec2 warp_b = vec2(
		quintic_noise_2d(rotate_2d(world_xz, 0.89) * 0.27 + vec2(5.2, 1.9)) - 0.5,
		quintic_noise_2d(rotate_2d(world_xz, 1.73) * 0.27 + vec2(9.4, 6.1)) - 0.5
	) * 2.2;
	vec2 warped_xz = world_xz + warp_a + warp_b;

	float octave_1 = quintic_noise_2d(rotate_2d(warped_xz, 0.31) * 0.105 + vec2(1.7, 4.3));
	float octave_2 = quintic_noise_2d(rotate_2d(warped_xz, 1.04) * 0.23 - vec2(6.2, 2.9));
	float octave_3 = quintic_noise_2d(rotate_2d(warped_xz, 1.82) * 0.49 + vec2(8.4, 1.2));
	float octave_4 = quintic_noise_2d(rotate_2d(world_xz, 2.41) * 1.15 - vec2(3.3, 5.7));
	float fbm_val = (octave_1 * 0.46) + (octave_2 * 0.28) + (octave_3 * 0.17) + (octave_4 * 0.09);
	return smoothstep(0.57, 0.76, fbm_val);
}

// Exact bilinear heightfield sample matching CPU VillageTerrainAndRoads.sample_terrain_height()!
float sample_terrain_height_meters(vec2 world_xz)
{
	vec2 normalized_uv = clamp((world_xz - terrain_world_min) / terrain_world_size, vec2(0.0), vec2(1.0));
	vec2 grid_pos = normalized_uv * (terrain_grid_size - vec2(1.0));
	ivec2 cell_min = ivec2(floor(grid_pos));
	ivec2 max_idx = ivec2(terrain_grid_size) - ivec2(1);
	ivec2 cell_max = min(cell_min + ivec2(1), max_idx);
	vec2 frac_pos = fract(grid_pos);

	float height_00 = texelFetch(terrain_height_texture, ivec2(cell_min.x, cell_min.y), 0).r;
	float height_10 = texelFetch(terrain_height_texture, ivec2(cell_max.x, cell_min.y), 0).r;
	float height_01 = texelFetch(terrain_height_texture, ivec2(cell_min.x, cell_max.y), 0).r;
	float height_11 = texelFetch(terrain_height_texture, ivec2(cell_max.x, cell_max.y), 0).r;

	float top_row = mix(height_00, height_10, frac_pos.x);
	float bottom_row = mix(height_01, height_11, frac_pos.x);
	return mix(top_row, bottom_row, frac_pos.y);
}

void vertex()
{
	// Decode per-blade attributes stored cleanly in vertex colors by village_grass_and_markers.gd
	blade_height_t = clamp(1.0 - UV.y, 0.0, 1.0);
	blade_species_id = COLOR.r;
	blade_brightness_var = mix(0.80, 1.18, COLOR.g);
	float blade_phase_seed = COLOR.b * 6.283185;
	float blade_flexibility = COLOR.a;

	// World-space lattice anchor of this tuft (MODEL_MATRIX has identity rotation -> fast & exact!)
	vec2 lattice_world_xz = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xz;
	vec2 stable_cell_id = floor((lattice_world_xz / instance_grid_spacing) + vec2(0.5));

	// Deterministic world-space jitter breaks up lattice into 100% organic scatter (zero swimming!)
	float rand_jx = hash_2d(stable_cell_id + vec2(17.3, 41.9)) - 0.5;
	float rand_jz = hash_2d(stable_cell_id + vec2(73.1, 12.7)) - 0.5;
	vec2 jitter_offset = vec2(rand_jx, rand_jz) * (instance_grid_spacing * 0.94);
	vec2 tuft_world_xz = lattice_world_xz + jitter_offset;

	// Check village world bounds cleanly
	vec2 world_max = terrain_world_min + terrain_world_size;
	bool inside_bounds = (
		tuft_world_xz.x > (terrain_world_min.x + 1.5)
		&& tuft_world_xz.x < (world_max.x - 1.5)
		&& tuft_world_xz.y > (terrain_world_min.y + 1.5)
		&& tuft_world_xz.y < (world_max.y - 1.5)
	);

	// Smooth circular ring cross-fade relative to camera ground focus (zero hard square edges!)
	float focus_dist = length(tuft_world_xz - grass_focus_world_xz);
	float inner_fade = 1.0;
	if (ring_inner_fade_end > ring_inner_fade_start)
	{
		inner_fade = smoothstep(ring_inner_fade_start, ring_inner_fade_end, focus_dist);
	}
	float outer_fade = 1.0 - smoothstep(ring_outer_fade_start, ring_outer_fade_end, focus_dist);
	float ring_fade = inner_fade * outer_fade;

	// Sample road/plaza/building/water exclusion mask
	vec2 mask_uv = clamp((tuft_world_xz - terrain_world_min) / terrain_world_size, vec2(0.0), vec2(1.0));
	float mask_density = texture(grass_mask_texture, mask_uv).r;
	float drop_roll = hash_2d(stable_cell_id + vec2(91.7, 53.3));

	float ground_y = sample_terrain_height_meters(tuft_world_xz);

	// Keep riverbank grass natural & soft (fade dirt-patch thinning gently near shores)
	float dirt_patch = compute_organic_dirt_patch(tuft_world_xz) * min(dirt_patch_coverage_strength, 0.32) * smoothstep(-0.15, 0.25, ground_y);
	local_dirt_patch = dirt_patch;

	// Organic noise-waved shoreline taper: grass naturally thins & shortens near riverbanks/ponds
	// (replaces the old hard ground_y >= -0.22 cutoff that caused a straight line along the shore!)
	float shore_wave = (quintic_noise_2d(tuft_world_xz * 0.38 + vec2(3.4, 7.1)) - 0.5) * 0.28;
	float shore_fade = smoothstep(-0.46 + shore_wave, 0.04 + shore_wave, ground_y);

	// Keep ~56% of tufts sprouting right across dirt patches so soil shows underneath WITH grass on top!
	float dirt_survival_threshold = dirt_patch * 0.44;
	float edge_survival_threshold = 1.0 - smoothstep(0.14, 0.68, mask_density);
	float shore_survival_threshold = 1.0 - shore_fade;
	bool is_tuft_alive = inside_bounds
		&& (ring_fade > 0.02)
		&& (mask_density > 0.14)
		&& (shore_fade > 0.04)
		&& (drop_roll >= dirt_survival_threshold)
		&& (drop_roll >= edge_survival_threshold)
		&& (drop_roll >= shore_survival_threshold);

	if (!is_tuft_alive)
	{
		tuft_visibility_scale = 0.0;
		local_meadow_sun = 0.5;
		active_gust_wave = 0.0;
		tall_wild_grass_factor = 0.0;
		VERTEX = vec3(0.0);
	}
	else
	{
		float h_right = sample_terrain_height_meters(tuft_world_xz + vec2(0.85, 0.0));
		float h_front = sample_terrain_height_meters(tuft_world_xz + vec2(0.0, 0.85));
		vec3 terrain_normal = normalize(vec3(ground_y - h_right, 0.85, ground_y - h_front));

		// Broad sunlit meadow patch variation (matches village_terrain.gdshader!)
		float meadow_macro = quintic_noise_2d(rotate_2d(tuft_world_xz, 0.52) * 0.048 + vec2(2.3, 5.1));
		float meadow_medium = quintic_noise_2d(rotate_2d(tuft_world_xz, 1.34) * 0.14 - vec2(4.2, 1.7));
		local_meadow_sun = clamp((meadow_macro * 0.62) + (meadow_medium * 0.38), 0.0, 1.0);

		// Organic clump-height waves create lush velvety rolling turf texture (not flat lawn!)
		float clump_wave = quintic_noise_2d(rotate_2d(tuft_world_xz, 0.77) * 0.48 + vec2(5.4, 9.1));
		float rand_yaw = hash_2d(stable_cell_id + vec2(31.2, 64.8)) * 6.283185;
		float rand_scale_xz = mix(0.88, 1.24, hash_2d(stable_cell_id + vec2(44.1, 88.5)));
		float rand_scale_y = mix(0.78, 1.26, hash_2d(stable_cell_id + vec2(12.9, 27.4))) * mix(0.82, 1.18, clump_wave);

		// Read 3-channel height variety map:
		//   R = tall grass around tree trunks & roadside bushes
		//   G = roadside verge zone (0.25m..4.8m outside brick & dirt roads)
		//   B = multi-length organic roadside patches (short worn verge -> medium clumps -> tall overgrown pockets!)
		vec3 height_variety_sample = texture(tree_tall_grass_mask_texture, mask_uv).rgb;
		float tree_and_bush_tall_mask = height_variety_sample.r;
		float roadside_zone_mask = height_variety_sample.g;
		float roadside_patch_length = height_variety_sample.b;

		// Fine clump-level roadside height variation so short, medium & tall tufts mingle naturally!
		float roadside_micro_variety = quintic_noise_2d(rotate_2d(tuft_world_xz, 1.28) * 1.10 + vec2(4.1, 7.9));
		float roadside_length_blend = clamp((roadside_patch_length * 0.72) + (roadside_micro_variety * 0.28), 0.0, 1.0);
		float roadside_height_scale = mix(0.58, 2.42, smoothstep(0.10, 0.90, roadside_length_blend));
		float active_roadside_scale = mix(1.0, roadside_height_scale, roadside_zone_mask);

		// Keep right-at-pavement-edge & riverbank-edge blades tapered neatly and organically!
		float road_edge_scale = smoothstep(0.12, 0.58, mask_density) * mix(0.32, 1.0, shore_fade);
		float dirt_height_scale = mix(1.0, 0.62, dirt_patch);
		float tree_base_boost = mix(1.0, 2.05, tree_and_bush_tall_mask);
		float combined_height_boost = max(tree_base_boost, active_roadside_scale);
		tall_wild_grass_factor = smoothstep(1.25, 2.30, combined_height_boost);

		float final_scale_y = rand_scale_y * road_edge_scale * dirt_height_scale * combined_height_boost * ring_fade;
		float final_scale_xz = rand_scale_xz * mix(1.0, 1.16, tall_wild_grass_factor) * mix(0.74, 1.0, ring_fade);
		tuft_visibility_scale = ring_fade;

		// Rotate local multi-species tuft by deterministic yaw & scale
		float cos_yaw = cos(rand_yaw);
		float sin_yaw = sin(rand_yaw);
		vec3 local_pos = vec3(
			(VERTEX.x * cos_yaw - VERTEX.z * sin_yaw) * final_scale_xz,
			VERTEX.y * final_scale_y,
			(VERTEX.x * sin_yaw + VERTEX.z * cos_yaw) * final_scale_xz
		);

		// Tilt tuft gently along hill slope so tufts sit flush on banks & mounds
		local_pos.y += (local_pos.x * (-terrain_normal.x) + local_pos.z * (-terrain_normal.z)) * 0.55;

		// ORGANIC SWIRLING MEADOW GROOM FLOW + TRUE LENGTH-PRESERVING CIRCULAR-ARC WIND BEND!
		// Nearby blades gently share a natural swirling growth flow so dense grass looks silky, not prickly!
		vec2 wind_dir = normalize(wind_direction_xz);
		float swirl_angle = (quintic_noise_2d(rotate_2d(tuft_world_xz, 0.61) * 0.24 + vec2(2.1, 8.7)) - 0.5) * 1.9;
		vec2 groomed_flow_dir = rotate_2d(wind_dir, swirl_angle);

		float gust_warp = quintic_noise_2d(rotate_2d(tuft_world_xz, 0.38) * 0.055 - (wind_dir * TIME * 0.22)) * 2.8;
		float gust_travel = (dot(tuft_world_xz, wind_dir) * wind_gust_frequency) - (TIME * wind_wave_speed);
		float gust_wave = pow(sin(gust_travel + gust_warp) * 0.5 + 0.5, 1.45);
		active_gust_wave = gust_wave;

		// Individual blade micro-flutter (each blade has unique phase so clumps breathe naturally!)
		float flutter_osc = sin((TIME * 3.4) + blade_phase_seed + (tuft_world_xz.x * 0.65) + (tuft_world_xz.y * 0.55));
		vec2 combined_bend_vec = (groomed_flow_dir * natural_meadow_groom_radians)
			+ (wind_dir * (wind_base_breeze_radians + (gust_wave * wind_gust_max_radians) + (flutter_osc * wind_micro_flutter_radians)));

		float total_bend_mag = length(combined_bend_vec) * blade_flexibility * mix(1.0, 1.32, tall_wild_grass_factor);
		vec2 active_bend_dir = (total_bend_mag > 0.0001) ? (combined_bend_vec / max(length(combined_bend_vec), 0.0001)) : wind_dir;

		// Quadratic stem stiffness keeps roots anchored while upper slender blades arc cleanly (zero stretching!)
		float bend_theta = clamp(total_bend_mag * (blade_height_t * blade_height_t), 0.0, 0.82);
		float blade_h = max(local_pos.y, 0.0);
		float arc_forward = blade_h * sin(bend_theta);
		float arc_drop_y = blade_h * (1.0 - cos(bend_theta));

		local_pos.x += active_bend_dir.x * arc_forward;
		local_pos.z += active_bend_dir.y * arc_forward;
		local_pos.y -= arc_drop_y;

		// Embed roots 1.4cm cleanly into terrain surface (zero floating tufts!)
		VERTEX = local_pos + vec3(jitter_offset.x, ground_y - 0.014, jitter_offset.y);

		// Rotate mesh normal by yaw and softly tilt skyward + with wind wave for velvety meadow lighting
		vec3 rotated_normal = vec3(
			(NORMAL.x * cos_yaw) - (NORMAL.z * sin_yaw),
			NORMAL.y,
			(NORMAL.x * sin_yaw) + (NORMAL.z * cos_yaw)
		);
		vec3 sky_wind_normal = normalize(terrain_normal + vec3(active_bend_dir.x * sin(bend_theta) * 0.72, 0.42, active_bend_dir.y * sin(bend_theta) * 0.72));
		NORMAL = normalize(mix(rotated_normal, sky_wind_normal, 0.78));
	}
}

void fragment()
{
	if (tuft_visibility_scale < 0.02)
	{
		discard;
	}

	// Sample subtle lengthwise vein texture from local grass_pack_1
	vec2 safe_blade_uv = vec2(mix(0.45, 0.55, UV.x), clamp(UV.y, 0.05, 0.95));
	vec3 scanned_vein = texture(blade_albedo_texture, safe_blade_uv).rgb;
	float vein_detail = clamp(dot(scanned_vein, vec3(0.30, 0.59, 0.11)) * 1.40, 0.85, 1.15);

	// Root color seamlessly matches deep turf shadow OR earthy loam over dirt patches
	vec3 matched_root_color = mix(turf_root_color, dirt_root_color, local_dirt_patch * 0.70);

	// Rich deep natural chlorophyll tones (deep emerald-olive body + warm sun-kissed tips on tall roadside tufts!)
	vec3 species_mid_color = mix(deep_blade_mid_color, sunlit_blade_mid_color, clamp((local_meadow_sun * 0.62) + (blade_species_id * 0.42), 0.0, 1.0));
	float dry_tip_mix = clamp((smoothstep(0.46, 0.92, local_meadow_sun) * 0.34) + (tall_wild_grass_factor * 0.36), 0.0, 0.65);
	vec3 species_tip_color = mix(sunlit_blade_tip_color, warm_dry_tip_accent, dry_tip_mix);

	// Broadleaf / clover species (blade_species_id > 0.75) gets cooler matte deep clover-leaf tones
	float clover_mask = smoothstep(0.72, 0.88, blade_species_id);
	species_mid_color = mix(species_mid_color, clover_broadleaf_color, clover_mask * 0.86);
	species_tip_color = mix(species_tip_color, clover_broadleaf_color * 1.18, clover_mask * 0.80);

	// Smooth 3-stop botanical vertical gradient (deep shaded floor -> rich green body -> crisp sunlit top 30%!)
	vec3 lower_color = mix(matched_root_color, species_mid_color, smoothstep(0.0, 0.52, blade_height_t));
	vec3 blade_color = mix(lower_color, species_tip_color, smoothstep(0.55, 1.0, blade_height_t));

	// Plush carpet internal AO: deep lush depth at dense roots (0.72 -> 1.0), lighter over open dirt patches (0.84)
	float root_ao_floor = mix(0.72, 0.84, local_dirt_patch);
	float carpet_root_ao = mix(root_ao_floor, 1.0, smoothstep(0.0, 0.46, blade_height_t));

	// Velvety sunlight shimmer traveling across rolling wind wave crests!
	float wind_light_shimmer = 1.0 + (active_gust_wave * 0.15 * blade_height_t);
	vec3 final_albedo = blade_color * blade_brightness_var * vein_detail * carpet_root_ao * wind_light_shimmer;

	// Ensure BOTH sides of every slender curved blade catch warm sky light cleanly (zero black backfaces!)
	vec2 wind_dir = normalize(wind_direction_xz);
	vec3 view_space_sky_up = normalize((VIEW_MATRIX * vec4(wind_dir.x * (0.14 + active_gust_wave * 0.24), 1.0, wind_dir.y * (0.14 + active_gust_wave * 0.24), 0.0)).xyz);
	vec3 double_sided_normal = FRONT_FACING ? NORMAL : -NORMAL;
	NORMAL = normalize(mix(double_sided_normal, view_space_sky_up, 0.78));

	ALBEDO = clamp(final_albedo, 0.0, 1.0);
	ROUGHNESS = mix(0.84, 0.46, blade_height_t);
	METALLIC = 0.0;
	SPECULAR = 0.34;
	BACKLIGHT = backlight_subsurface_color * smoothstep(0.22, 1.0, blade_height_t) * (1.0 - clover_mask * 0.55);
}
