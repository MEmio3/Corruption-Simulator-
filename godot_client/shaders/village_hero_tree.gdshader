// File: godot_client/shaders/village_hero_tree.gdshader
// Purpose: Shared wind and weathered bark for the imported village trees.
//          Close bark uses a single height offset. Distant leaves soften
//          while their alpha cutoff compensates for filtering.

shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;

uniform sampler2D albedo_map : source_color, filter_linear_mipmap;
uniform sampler2D leaf_mask : filter_linear_mipmap;
uniform bool separate_leaf_mask = false;
uniform sampler2D normal_map : hint_normal, filter_linear_mipmap;
uniform sampler2D height_map : filter_linear_mipmap;
uniform sampler2D ao_map : filter_linear_mipmap;

uniform bool use_albedo_texture = true;
uniform bool use_normal_texture = true;
uniform bool use_height_pom = false;
uniform bool use_ao_texture = false;
uniform bool use_alpha_scissor = false;
uniform float alpha_scissor_threshold = 0.45;

uniform bool is_flower = false;

// Linear RGB tint matching glTF 2.0 baseColorFactor directly
uniform vec4 base_color_tint = vec4(1.0, 0.94, 0.84, 1.0);
uniform float roughness_value = 0.85;
uniform float normal_strength = 1.60;
uniform float pom_height_scale = 0.042;
uniform float transmission_strength = 1.0;

#include "res://shaders/village_tree_wind.gdshaderinc"

// A single parallax sample keeps nearby bark crevices visible.
vec2 compute_bark_pom_uv(vec2 base_uv, vec3 view_tangent_space, float active_scale)
{
	float bark_depth = 1.0 - texture(height_map, base_uv).r;
	vec2 uv_shift = (view_tangent_space.xy / max(view_tangent_space.z, 0.30)) * (bark_depth * active_scale * 0.55);
	return base_uv - uv_shift;
}

// Preserve the original materials for solid palms and weathered wood.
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
		if (separate_leaf_mask)
		{
			texture_sample.a = texture(leaf_mask, active_uv).r;
		}
		// Compensate for the thinner coverage of filtered leaflet tips.
		float cutoff = alpha_scissor_threshold * mix(1.0, 0.76, smoothstep(14.0, 90.0, camera_distance_meters));
		if (use_alpha_scissor && texture_sample.a < cutoff)
		{
			discard;
		}
	}

	vec3 shaded_albedo = texture_sample.rgb * base_color_tint.rgb;

	// Use stable, subtle differences between neighbouring crowns.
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

	if (use_normal_texture && camera_distance_meters < 52.0)
	{
		NORMAL_MAP = texture(normal_map, active_uv).rgb;
		NORMAL_MAP_DEPTH = normal_strength * (1.0 - smoothstep(16.0, 52.0, camera_distance_meters));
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

	// Warm sunlit translucency on leaves, palm fronds and flowers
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
