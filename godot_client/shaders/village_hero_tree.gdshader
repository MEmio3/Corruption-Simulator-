// File: godot_client/shaders/village_hero_tree.gdshader
// Purpose: High-detail stylized-realistic PBR + Parallax Occlusion Mapping (POM) + wind
//          shader for local sculpted AAA hero village trees (Mango A/B, Coconut Palm,
//          Krishnachura, Betel Palm) instanced via multi-surface MultiMeshInstance3D:
//          - True 8-layer Tangent-Space POM using real heightmaps on bark/trunks/branches/boots
//          - Strong high-definition bark & veined-leaf normal mapping + cavity crevice AO
//          - Opaque Alpha-Scissor pipeline + velvety low-specular matte foliage (no sky glare!)
//          - Safe NaN-proof canopy dome normal blending + synchronized village breeze sway

shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;

uniform sampler2D albedo_map : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D normal_map : hint_normal, filter_linear_mipmap_anisotropic;
uniform sampler2D height_map : filter_linear_mipmap_anisotropic;
uniform sampler2D ao_map : filter_linear_mipmap_anisotropic;

uniform bool use_albedo_texture = true;
uniform bool use_normal_texture = true;
uniform bool use_height_pom = false;
uniform bool use_ao_texture = false;
uniform bool use_alpha_scissor = false;
uniform float alpha_scissor_threshold = 0.45;

uniform bool is_foliage = false;
uniform bool is_flower = false;

// Linear RGB tint matching glTF 2.0 baseColorFactor directly
uniform vec4 base_color_tint = vec4(1.0, 0.94, 0.84, 1.0);
uniform float roughness_value = 0.85;
uniform float normal_strength = 1.60;
uniform float pom_height_scale = 0.042;
uniform float transmission_strength = 1.0;

// Soft radial-skyward canopy normal blending for cohesive stylized-realistic shading
uniform float canopy_normal_softness = 0.40;
uniform float canopy_center_height = 6.0;
uniform float tree_height = 11.5;

// Synchronized gentle village breeze matching grass and TreeGen species
uniform float wind_sway_strength = 0.28;
uniform float wind_speed = 0.95;
uniform float foliage_flutter_strength = 0.085;
uniform vec2 wind_flow = vec2(0.86, 0.51);

varying float instance_tint_seed;
varying float camera_distance_meters;
varying vec3 canopy_dome_normal_view;

float hash_tree_origin(vec2 tree_world_xz)
{
	return fract(sin(dot(tree_world_xz, vec2(127.1, 311.7))) * 43758.5453123);
}

// 8-layer Tangent-Space Parallax Occlusion Mapping (POM) for real 3D carved bark crevices
vec2 compute_bark_pom_uv(vec2 base_uv, vec3 view_tangent_space, float active_scale)
{
	const int POM_LAYER_COUNT = 8;
	float layer_depth_step = 1.0 / float(POM_LAYER_COUNT);
	vec2 max_parallax_offset = (view_tangent_space.xy / max(view_tangent_space.z, 0.24)) * active_scale;
	vec2 delta_uv = max_parallax_offset * layer_depth_step;

	vec2 current_uv = base_uv;
	float current_layer_depth = 0.0;
	float sampled_depth = 1.0 - texture(height_map, current_uv).r;

	for (int step_index = 0; step_index < POM_LAYER_COUNT; step_index++)
	{
		if (current_layer_depth >= sampled_depth)
		{
			break;
		}
		current_uv = current_uv - delta_uv;
		sampled_depth = 1.0 - texture(height_map, current_uv).r;
		current_layer_depth = current_layer_depth + layer_depth_step;
	}

	// Smooth linear depth interpolation between last two steps eliminates layer stair-stepping
	vec2 previous_uv = current_uv + delta_uv;
	float depth_after = sampled_depth - current_layer_depth;
	float depth_before = (1.0 - texture(height_map, previous_uv).r) - (current_layer_depth - layer_depth_step);
	float interp_weight = clamp(depth_after / (depth_after - depth_before + 0.0001), 0.0, 1.0);
	return mix(current_uv, previous_uv, interp_weight);
}

void vertex()
{
	vec3 world_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	camera_distance_meters = length(CAMERA_POSITION_WORLD - world_position);
	vec2 instance_origin_xz = MODEL_MATRIX[3].xz;
	instance_tint_seed = hash_tree_origin(floor(instance_origin_xz * 2.0));

	// Smooth radial-skyward crown normal in view space via MODELVIEW_NORMAL_MATRIX
	vec3 local_dome_normal = normalize(vec3(
		VERTEX.x * 0.45,
		max(0.35, ((VERTEX.y - canopy_center_height) * 0.65) + 1.45),
		VERTEX.z * 0.45
	));
	canopy_dome_normal_view = normalize(MODELVIEW_NORMAL_MATRIX * local_dome_normal);

	// Smooth height-squared trunk & crown sway along unified Village_Map_corruption breeze direction
	float wind_time = TIME * wind_speed;
	float gust_wave = sin((wind_time * 1.55) + dot(world_position.xz, vec2(0.16, 0.13)));
	float height_fraction = clamp(VERTEX.y / max(tree_height, 0.5), 0.0, 1.0);
	float sway_amount = (height_fraction * height_fraction) * (0.045 + (0.068 * gust_wave) + (0.025 * sin((wind_time * 2.2) + world_position.y)));

	float flow_length = max(0.001, length(wind_flow));
	vec3 flow_direction = vec3(wind_flow.x, 0.0, wind_flow.y) / flow_length;
	vec3 world_delta = flow_direction * sway_amount * wind_sway_strength;

	// Delicate outer-branch leaf & palm frond ripple driven by radial distance from the trunk
	if (is_foliage && foliage_flutter_strength > 0.001)
	{
		float radial_distance = length(VERTEX.xz);
		float radial_weight = clamp(radial_distance / 4.2, 0.0, 1.4);
		float flutter_phase = dot(world_position, vec3(1.15, 0.85, 1.05)) + (instance_tint_seed * 6.283185);
		float flutter_wave = sin((wind_time * 3.4) + flutter_phase);
		float secondary_wave = cos((wind_time * 4.7) + (flutter_phase * 1.37));
		vec3 flutter_offset = vec3(
			flow_direction.x * flutter_wave,
			0.55 * secondary_wave,
			flow_direction.z * flutter_wave
		);
		world_delta = world_delta + (flutter_offset * foliage_flutter_strength * radial_weight * (0.75 + (0.25 * gust_wave)));
	}

	// Fast local-space transform for MultiMesh uniform-scaled trees
	float uniform_scale_squared = max(0.0001, dot(MODEL_MATRIX[0].xyz, MODEL_MATRIX[0].xyz));
	vec3 local_delta = (transpose(mat3(MODEL_MATRIX)) * world_delta) / uniform_scale_squared;
	VERTEX = VERTEX + local_delta;
}

void fragment()
{
	vec2 active_uv = UV;
	float height_sample = 0.5;

	// Apply crisp distance-faded Parallax Occlusion Mapping on sculpted bark, trunks & palm boots
	if (use_height_pom && !is_foliage && camera_distance_meters < 30.0)
	{
		float pom_fade = 1.0 - smoothstep(16.0, 30.0, camera_distance_meters);
		vec3 view_tangent_space = normalize(vec3(
			dot(VIEW, TANGENT),
			dot(VIEW, BINORMAL),
			max(dot(VIEW, NORMAL), 0.18)
		));
		active_uv = compute_bark_pom_uv(UV, view_tangent_space, pom_height_scale * pom_fade);
		height_sample = texture(height_map, active_uv).r;
	}
	else if (use_height_pom && !is_foliage)
	{
		height_sample = texture(height_map, active_uv).r;
	}

	vec4 texture_sample = vec4(1.0);
	if (use_albedo_texture)
	{
		texture_sample = texture(albedo_map, active_uv);
		if (use_alpha_scissor && texture_sample.a < alpha_scissor_threshold)
		{
			discard;
		}
	}

	vec3 shaded_albedo = texture_sample.rgb * base_color_tint.rgb;

	// Warm organic per-tree variation so groves of Mango, Coconut & Betel feel naturally varied
	vec3 per_tree_tint = vec3(1.0);
	if (is_flower)
	{
		vec3 rich_crimson = vec3(0.96, 0.90, 0.92);
		vec3 fiery_vermilion = vec3(1.08, 1.04, 0.92);
		per_tree_tint = mix(rich_crimson, fiery_vermilion, instance_tint_seed);
	}
	else if (is_foliage)
	{
		vec3 cooler_emerald = vec3(0.92, 1.00, 0.93);
		vec3 warmer_sunlit = vec3(1.06, 1.04, 0.89);
		per_tree_tint = mix(cooler_emerald, warmer_sunlit, instance_tint_seed);
	}
	else
	{
		per_tree_tint = vec3(mix(0.90, 1.10, instance_tint_seed));
		// Deepen recessed bark fissures slightly for rich carved 3D relief
		if (use_height_pom)
		{
			float fissure_contrast = mix(0.76, 1.08, height_sample);
			shaded_albedo = shaded_albedo * fissure_contrast;
		}
	}

	// Subtle warmer underside bounce on double-sided foliage surfaces
	if (is_foliage && !FRONT_FACING)
	{
		shaded_albedo = shaded_albedo * vec3(1.04, 1.06, 0.94);
	}

	ALBEDO = clamp(shaded_albedo * per_tree_tint, 0.0, 1.0);

	if (!FRONT_FACING)
	{
		NORMAL = -NORMAL;
	}
	if (is_foliage && canopy_normal_softness > 0.001)
	{
		vec3 safe_dome_normal = normalize(canopy_dome_normal_view);
		vec3 blended_normal = mix(NORMAL, safe_dome_normal, canopy_normal_softness);
		if (length(blended_normal) > 0.05)
		{
			NORMAL = normalize(blended_normal);
		}
		else
		{
			NORMAL = safe_dome_normal;
		}
	}

	if (use_normal_texture)
	{
		NORMAL_MAP = texture(normal_map, active_uv).rgb;
		NORMAL_MAP_DEPTH = normal_strength;
	}

	// Cavity ambient occlusion + micro-roughness variation across ridges vs deep bark cracks
	if (use_ao_texture && !is_foliage)
	{
		float ao_sample = texture(ao_map, active_uv).r;
		AO = mix(1.0, ao_sample, 0.82);
	}
	else if (use_height_pom && !is_foliage)
	{
		AO = mix(0.55, 1.0, height_sample);
	}

	if (is_foliage)
	{
		ROUGHNESS = clamp(roughness_value + 0.02, 0.78, 0.95);
		SPECULAR = 0.10;
	}
	else if (use_height_pom)
	{
		// Matte dark crevices + subtly smoother raised sun-baked bark ridges
		ROUGHNESS = clamp(mix(0.96, 0.74, height_sample), 0.70, 0.96);
		SPECULAR = 0.20;
	}
	else
	{
		ROUGHNESS = clamp(roughness_value, 0.78, 0.96);
		SPECULAR = 0.18;
	}
	METALLIC = 0.0;

	// Warm sunlit translucency on leaves, palm fronds & scarlet Krishnachura flowers
	if (is_flower)
	{
		BACKLIGHT = ALBEDO * 0.44 * transmission_strength;
	}
	else if (is_foliage)
	{
		BACKLIGHT = ALBEDO * 0.34 * transmission_strength;
	}
	else
	{
		BACKLIGHT = vec3(0.0);
	}
}
