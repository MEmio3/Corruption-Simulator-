// File: godot_client/shaders/village_tree_foliage.gdshader
// Purpose: High-detail stylized-realistic bark & foliage shader for TreeGen Studio
//          (ProcThreeTree) village species instanced via MultiMeshInstance3D in Godot 4.7:
//          - True 8-layer Tangent-Space POM + 1K Photo-Scanned Poly Haven Bark PBR
//            (Albedo + Normal + Displacement Height + Roughness + AO) on all trunks/branches!
//          - Crisp sculpted botanical vein normal relief on leaves + lifted shadow readability
//          - Opaque Alpha-Scissor pipeline + velvety matte reflectance (zero sky glare!)
//          - Coherent village breeze sway + individual leaf flutter via TreeGen CUSTOM0

shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;

uniform sampler2D albedo_map : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D normal_map : hint_normal, filter_linear_mipmap_anisotropic;
uniform sampler2D orm_map : filter_linear_mipmap_anisotropic;

// Dedicated 1K photo-scanned Poly Haven bark PBR height, roughness & AO maps for trunks/limbs
uniform bool use_polyhaven_bark = false;
uniform sampler2D bark_height_map : filter_linear_mipmap_anisotropic;
uniform sampler2D bark_ao_map : filter_linear_mipmap_anisotropic;
uniform sampler2D bark_roughness_map : filter_linear_mipmap_anisotropic;
uniform float bark_uv_scale = 1.65;
uniform float pom_height_scale = 0.042;
uniform vec3 bark_tint_color = vec3(1.0, 0.97, 0.92);

uniform bool leaf = false;
uniform float opacity = 1.0;
uniform vec4 underside = vec4(0.85, 0.92, 0.72, 0.25);
uniform float transmission = 1.0;
uniform vec4 motion = vec4(0.32, 0.95, 0.45, 2.4);
uniform float tree_height = 10.0;

// Soft radial-skyward canopy normal blending for cohesive stylized-realistic tree volume
uniform float canopy_normal_softness = 0.42;
uniform float canopy_center_height = 5.0;

// Unified gentle afternoon village breeze matching our Village_Map_corruption grass wind direction
uniform vec2 wind_flow = vec2(0.86, 0.51);

varying float instance_tint_seed;
varying float camera_distance_meters;
varying vec3 canopy_dome_normal_view;

float hash_tree_origin(vec2 tree_world_xz)
{
	return fract(sin(dot(tree_world_xz, vec2(127.1, 311.7))) * 43758.5453123);
}

// 8-layer Tangent-Space Parallax Occlusion Mapping (POM) for photo-scanned 1K tree bark
vec2 compute_bark_pom_uv(vec2 tiled_uv, vec3 view_tangent_space, float active_scale)
{
	const int POM_LAYER_COUNT = 8;
	float layer_depth_step = 1.0 / float(POM_LAYER_COUNT);
	vec2 max_parallax_offset = (view_tangent_space.xy / max(view_tangent_space.z, 0.24)) * active_scale;
	vec2 delta_uv = max_parallax_offset * layer_depth_step;

	vec2 current_uv = tiled_uv;
	float current_layer_depth = 0.0;
	float sampled_depth = 1.0 - texture(bark_height_map, current_uv).r;

	for (int step_index = 0; step_index < POM_LAYER_COUNT; step_index++)
	{
		if (current_layer_depth >= sampled_depth)
		{
			break;
		}
		current_uv = current_uv - delta_uv;
		sampled_depth = 1.0 - texture(bark_height_map, current_uv).r;
		current_layer_depth = current_layer_depth + layer_depth_step;
	}

	vec2 previous_uv = current_uv + delta_uv;
	float depth_after = sampled_depth - current_layer_depth;
	float depth_before = (1.0 - texture(bark_height_map, previous_uv).r) - (current_layer_depth - layer_depth_step);
	float interp_weight = clamp(depth_after / (depth_after - depth_before + 0.0001), 0.0, 1.0);
	return mix(current_uv, previous_uv, interp_weight);
}

void vertex()
{
	vec3 world_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	camera_distance_meters = length(CAMERA_POSITION_WORLD - world_position);
	vec2 instance_origin_xz = MODEL_MATRIX[3].xz;
	instance_tint_seed = hash_tree_origin(floor(instance_origin_xz * 2.0));

	// Compute smooth outward-and-skyward canopy dome normal in view space via MODELVIEW_NORMAL_MATRIX
	vec3 local_dome_normal = normalize(vec3(
		VERTEX.x * 0.45,
		max(0.35, ((VERTEX.y - canopy_center_height) * 0.65) + 1.45),
		VERTEX.z * 0.45
	));
	canopy_dome_normal_view = normalize(MODELVIEW_NORMAL_MATRIX * local_dome_normal);

	// Gentle coherent trunk/crown sway + high-frequency individual leaf flutter from CUSTOM0
	float wind_time = TIME * motion.y;
	float gust_wave = sin((wind_time * 1.65) + dot(world_position.xz, vec2(0.18, 0.14)));
	float height_fraction = clamp(VERTEX.y / max(tree_height, 0.5), 0.0, 1.0);
	float sway_amount = (height_fraction * height_fraction) * min(1.0, tree_height * 0.45) * (0.055 + (0.075 * gust_wave) + (0.032 * sin((wind_time * 2.3) + world_position.y)));

	float leaf_phase = (CUSTOM0.y * 6.283185) + dot(instance_origin_xz, vec2(0.21, 0.33));
	float flutter_frequency = 7.5 + (CUSTOM0.z * 6.0);
	if (motion.w > 0.0)
	{
		flutter_frequency = motion.w * 6.283185;
	}
	float flutter_angle = (wind_time * flutter_frequency) + leaf_phase;
	float tip_flutter = (CUSTOM0.x * CUSTOM0.x) * CUSTOM0.w * motion.z * (0.045 + (0.11 * CUSTOM0.z)) * (0.78 + (0.26 * gust_wave));

	float flow_length = max(0.001, length(wind_flow));
	vec3 flow_direction = vec3(wind_flow.x, 0.0, wind_flow.y) / flow_length;
	vec3 world_delta = (flow_direction * sway_amount) + (tip_flutter * ((MODEL_NORMAL_MATRIX * NORMAL) * (sin(flutter_angle) + (0.34 * sin((flutter_angle * 1.71) + leaf_phase))) + ((flow_direction + vec3(0.0, 0.35, 0.0)) * 0.45 * cos(flutter_angle))));

	// Fast inverse transform using transpose divided by uniform scale squared
	float uniform_scale_squared = max(0.0001, dot(MODEL_MATRIX[0].xyz, MODEL_MATRIX[0].xyz));
	vec3 local_delta = (transpose(mat3(MODEL_MATRIX)) * world_delta) / uniform_scale_squared;
	VERTEX = VERTEX + (local_delta * motion.x * min(1.6, flow_length));
}

void fragment()
{
	vec2 active_uv = UV;
	float bark_height_sample = 0.5;

	// Use tiled photo-scanned 1K Poly Haven bark + 8-layer POM depth on all tree trunks & branches
	if (!leaf && use_polyhaven_bark)
	{
		vec2 scaled_bark_uv = UV * bark_uv_scale;
		if (camera_distance_meters < 30.0)
		{
			float pom_fade = 1.0 - smoothstep(16.0, 30.0, camera_distance_meters);
			vec3 view_tangent_space = normalize(vec3(
				dot(VIEW, TANGENT),
				dot(VIEW, BINORMAL),
				max(dot(VIEW, NORMAL), 0.18)
			));
			active_uv = compute_bark_pom_uv(scaled_bark_uv, view_tangent_space, pom_height_scale * pom_fade);
		}
		else
		{
			active_uv = scaled_bark_uv;
		}
		bark_height_sample = texture(bark_height_map, active_uv).r;
	}

	vec4 base_sample = texture(albedo_map, active_uv);
	if (leaf && base_sample.a < 0.45)
	{
		discard;
	}
	if (leaf && opacity < 1.0 && fract(52.982 * fract(dot(floor(FRAGCOORD.xy), vec2(0.06711, 0.005838)))) >= opacity)
	{
		discard;
	}

	vec3 shaded_base = base_sample.rgb;

	if (leaf && !FRONT_FACING)
	{
		float leaf_luminance = dot(shaded_base, vec3(0.2126, 0.7152, 0.0722));
		shaded_base = mix(shaded_base, underside.rgb * sqrt(max(leaf_luminance, 0.001)), underside.w);
	}

	// Subtle per-tree organic color variation so every tree in a grove feels individually alive
	vec3 per_tree_tint = vec3(1.0);
	if (leaf)
	{
		vec3 cooler_emerald = vec3(0.92, 1.00, 0.93);
		vec3 warmer_sunlit = vec3(1.08, 1.05, 0.89);
		per_tree_tint = mix(cooler_emerald, warmer_sunlit, instance_tint_seed);
	}
	else
	{
		per_tree_tint = bark_tint_color * mix(0.88, 1.12, instance_tint_seed);
		if (use_polyhaven_bark)
		{
			// Accentuate carved crevices vs sunlit outer bark ridges
			shaded_base = shaded_base * mix(0.76, 1.10, bark_height_sample);
		}
	}

	// Preserve 100% saturated vertex colors on banana, bamboo & shrub species, while gently
	// lifting dark grayscale crown-AO vertex shading on textured broadleaf trees (zero black blobs!)
	float vertex_chroma = max(COLOR.r, max(COLOR.g, COLOR.b)) - min(COLOR.r, min(COLOR.g, COLOR.b));
	float vertex_color_weight = mix(0.58, 1.0, smoothstep(0.03, 0.14, vertex_chroma));
	vec3 lifted_vertex_color = mix(vec3(1.0), COLOR.rgb, leaf ? vertex_color_weight : 0.72);
	ALBEDO = clamp(shaded_base * lifted_vertex_color * per_tree_tint, 0.0, 1.0);

	// Flip back-face normal first, then safely blend foliage normals toward the crown dome
	if (!FRONT_FACING)
	{
		NORMAL = -NORMAL;
	}
	if (leaf && canopy_normal_softness > 0.001)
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

	NORMAL_MAP = texture(normal_map, active_uv).rgb;

	if (!leaf && use_polyhaven_bark)
	{
		float bark_ao = texture(bark_ao_map, active_uv).r;
		float bark_rough = texture(bark_roughness_map, active_uv).r;
		NORMAL_MAP_DEPTH = 1.68;
		AO = mix(1.0, bark_ao, 0.82);
		ROUGHNESS = clamp(bark_rough, 0.70, 0.96);
		SPECULAR = 0.20;
		METALLIC = 0.0;
		BACKLIGHT = vec3(0.0);
	}
	else
	{
		vec3 orm_sample = texture(orm_map, active_uv).rgb;
		NORMAL_MAP_DEPTH = leaf ? 1.25 : 1.50;
		AO = leaf ? mix(1.0, orm_sample.r, 0.45) : orm_sample.r;
		ROUGHNESS = leaf ? clamp(orm_sample.g + 0.18, 0.74, 0.95) : clamp(orm_sample.g, 0.72, 0.96);
		SPECULAR = leaf ? 0.10 : 0.18;
		METALLIC = orm_sample.b;
		if (leaf)
		{
			BACKLIGHT = ALBEDO * 0.34 * transmission;
		}
		else
		{
			BACKLIGHT = vec3(0.0);
		}
	}
}
