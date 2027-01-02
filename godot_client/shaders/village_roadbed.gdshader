// File: godot_client/shaders/village_roadbed.gdshader
// The shoulder uses the same dirt, light and texture scale as the paths.
// Gravel is exposed in the holes, between the blocks and at unfinished edges.
shader_type spatial;
render_mode cull_back, diffuse_burley, specular_schlick_ggx;

#include "res://shaders/village_soil.gdshaderinc"

uniform sampler2D gravel_albedo : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D gravel_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;

varying vec3 road_position;
varying float camera_distance;

// World-aligned grain follows the adjoining ground at junctions.
void vertex()
{
	road_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	camera_distance = distance(road_position, CAMERA_POSITION_WORLD);
	NORMAL = normalize(mix(NORMAL, vec3(0.0, 1.0, 0.0), COLOR.g));
	TANGENT = normalize(vec3(1.0, 0.0, 0.0) - NORMAL * NORMAL.x);
	BINORMAL = normalize(cross(TANGENT, NORMAL));
}

// The four baked channels are exposed bed, verge, excavation and wheel wear.
void fragment()
{
	vec2 field_uv = planting_coordinates(road_position.xz);
	vec4 field = texture(meadow_field, field_uv);
	vec3 detail;
	float roughness;
	vec3 surface = packed_soil(road_position.xz, field, texture(road_wear, field_uv).r, detail, roughness);
	float inside = 1.0 - COLOR.g;
	vec2 stones_uv = road_position.xz / 0.68 + field.ba * 0.36;
	vec3 stones = texture(gravel_albedo, stones_uv).rgb;
	float scatter = smoothstep(0.13, 0.41, stones.g + COLOR.r * 0.13 + COLOR.b * 0.06);
	float gravel = inside * (0.22 + 0.64 * scatter);
	float recess = COLOR.r * inside;
	surface = mix(surface * (1.0 - 0.38 * recess), stones * vec3(0.74, 0.80, 0.87), gravel);
	detail = mix(detail, texture(gravel_normal, stones_uv).rgb, gravel);
	float mortar = inside * (1.0 - smoothstep(0.0, 0.55, COLOR.r));
	surface *= 1.0 - 0.42 * mortar - 0.13 * COLOR.a * inside;
	surface *= 1.0 - recess * (1.0 - COLOR.b) * 0.29;

	// At the culling distance a block is only a few pixels across. Carry
	// the same grey into the underlying surface before the batch leaves.
	float distant = smoothstep(32.0, 65.0, camera_distance);
	vec3 paving = vec3(0.147, 0.156, 0.169) * mix(0.85, 1.12, field.b);
	float baked_sun_sh = sample_village_sun_shadow(road_position.xz, camera_distance);
	ALBEDO = mix(surface, paving, distant * mortar) * mix(vec3(1.0), village_baked_shadow_tint, baked_sun_sh);
	NORMAL_MAP = detail;
	NORMAL_MAP_DEPTH = mix(0.74, 0.25, smoothstep(8.0, 43.0, camera_distance));
	ROUGHNESS = clamp(roughness, 0.71, 0.95);
	SPECULAR = 0.17 * (1.0 - baked_sun_sh * 0.85);
}
