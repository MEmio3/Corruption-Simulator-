// File: godot_client/shaders/village_brick_road.gdshader
// Keep the herringbone pattern aligned to the road, but let the same soil
// from the adjoining path settle into the joints and over the outer rows.
shader_type spatial;
render_mode cull_back, diffuse_burley, specular_schlick_ggx;

#include "res://shaders/village_soil.gdshaderinc"

uniform sampler2D brick_albedo : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D brick_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D brick_depth : filter_linear_mipmap, repeat_enable;
uniform sampler2D brick_roughness : filter_linear_mipmap, repeat_enable;
uniform sampler2D brick_occlusion : filter_linear_mipmap, repeat_enable;
uniform float meters_per_tile = 2.35;
uniform float half_width = 4.5;

varying vec3 road_position;
varying float camera_distance;

// The sideways UV measures distance from the centreline along the entire spline.
void vertex()
{
	road_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	camera_distance = distance(CAMERA_POSITION_WORLD, road_position);
	float shoulder = smoothstep(half_width - 0.1, half_width + 0.42, abs(UV.x) * meters_per_tile);
	NORMAL = normalize(mix(NORMAL, vec3(0.0, 1.0, 0.0), shoulder * 0.87));
}

// A short, bounded depth search gives the close joints relief at walking height.
// Fade the offset away before the gaps become smaller than a pixel.
vec2 paving_coordinates(vec2 coordinates, vec3 tangent_view, float strength)
{
	vec2 step_size = tangent_view.xy * (0.00115 * strength / max(tangent_view.z, 0.28));
	vec2 sample_position = coordinates;
	float depth = 0.0;
	for (int index = 0; index < 4; index++)
	{
		float surface = texture(brick_depth, sample_position).r;
		if (depth >= surface)
		{
			break;
		}
		sample_position -= step_size;
		depth += 0.25;
	}
	return sample_position;
}

// Wear varies over several metres. Keep the very edge in world coordinates
// so stones and fine grain continue from the paving onto the roadside.
void fragment()
{
	vec2 field_uv = planting_coordinates(road_position.xz);
	vec4 field = texture(meadow_field, field_uv);
	float lateral = abs(UV.x) * meters_per_tile;
	float relief = 1.0 - smoothstep(4.5, 12.0, camera_distance);
	vec2 brick_uv = UV;
	if (relief > 0.0)
	{
		vec3 tangent_view = vec3(dot(VIEW, TANGENT), dot(VIEW, BINORMAL), dot(VIEW, NORMAL));
		brick_uv = paving_coordinates(UV, tangent_view, relief);
	}
	vec3 brick = texture(brick_albedo, brick_uv).rgb * vec3(0.90, 0.86, 0.83);
	vec3 detail = texture(brick_normal, brick_uv).rgb;
	float roughness = texture(brick_roughness, brick_uv).r;
	float occlusion = texture(brick_occlusion, brick_uv).r;
	float sand = 0.0;
	if (lateral > half_width - 1.45)
	{
		vec3 soil_normal;
		float soil_roughness;
		float wear = texture(road_wear, field_uv).r;
		vec3 soil = packed_soil(road_position.xz, field, wear, soil_normal, soil_roughness);
		float drift = (field.a - 0.5) * 0.62 + (field.b - 0.5) * 0.34;
		float grains = (soil.r - 0.26) * 1.55 + (1.0 - occlusion) * 0.34;
		float spread = smoothstep(half_width - 1.45, half_width - 0.3, lateral);
		sand = smoothstep(half_width - 0.6, half_width + 0.52, lateral + drift + grains) * spread;
		sand = max(sand, smoothstep(half_width, half_width + 0.39, lateral));
		brick = mix(brick, soil, sand);
		detail = mix(detail, soil_normal, sand);
		roughness = mix(roughness, soil_roughness, sand);
	}
	ALBEDO = brick * mix(0.88, 1.10, field.b * 0.55 + field.a * 0.45);
	NORMAL_MAP = detail;
	NORMAL_MAP_DEPTH = mix(0.87, 0.33, smoothstep(9.0, 45.0, camera_distance));
	AO = mix(occlusion, 1.0, sand);
	ROUGHNESS = clamp(roughness, 0.60, 0.96);
	SPECULAR = 0.18;
}
