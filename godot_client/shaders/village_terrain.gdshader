// File: godot_client/shaders/village_terrain.gdshader
// One continuous surface for paths, market yards, grass, silt and pebbles.
// The same planting data colours the soil and the meadow growing above it.
shader_type spatial;
render_mode cull_back, diffuse_burley, specular_schlick_ggx;

#include "res://shaders/village_soil.gdshaderinc"

uniform sampler2D plant_shade : hint_default_black, filter_linear, repeat_disable;
uniform sampler2D grass_albedo_texture : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D grass_normal_texture : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D meadow_detail_albedo_texture : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D sand_albedo_texture : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D sand_normal_texture : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D mud_albedo_texture : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D mud_normal_texture : hint_normal, filter_linear_mipmap, repeat_enable;
uniform float river_water_level_y = -0.72;

varying vec3 ground_position;
varying float camera_distance;

// Project both normal maps along the same world axes, even as the road turns.
// Keep bank slopes, but soften the little skirt faces that intersect the soil.
void vertex()
{
	ground_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	camera_distance = length(CAMERA_POSITION_WORLD - ground_position);
	float slope = smoothstep(0.08, 0.35, length(NORMAL.xz));
	NORMAL = normalize(mix(vec3(0.0, 1.0, 0.0), NORMAL, slope));
	TANGENT = normalize(vec3(1.0, 0.0, 0.0) - NORMAL * NORMAL.x);
	BINORMAL = normalize(cross(TANGENT, NORMAL));
}

// Cool stands and straw-coloured stands continue into the distance. Muted
// moving highlights carry the wind beyond the last strip of visible blades.
vec3 meadow_floor(vec2 position, vec4 field, out vec3 leaf_normal)
{
	vec2 turf_uv = position * 0.40;
	vec2 detail_uv = mat2(vec2(0.6, -0.8), vec2(0.8, 0.6)) * position * 0.28;
	vec3 turf = texture(grass_albedo_texture, turf_uv).rgb;
	vec3 thatch = texture(meadow_detail_albedo_texture, detail_uv).rgb;
	leaf_normal = texture(grass_normal_texture, turf_uv).rgb;

	float warmth = smoothstep(0.04, 0.94, field.b);
	vec3 color = mix(turf, thatch, 0.12 + warmth * 0.56);
	color *= mix(vec3(0.47, 0.88, 1.09), vec3(1.27, 1.01, 0.82), warmth);
	color *= mix(0.81, 1.03, field.a);
	float breeze = sin(dot(position, vec2(0.714, 0.482)) - TIME * 2.021);
	float distant = smoothstep(12.0, 34.0, camera_distance);
	// Once the individual blades recede, keep the soil under each
	// trunk and shrub in soft shade, including on the Low preset.
	vec2 shade_size = vec2(textureSize(plant_shade, 0));
	vec2 shade_uv = ((position / world_size + 0.5) * (shade_size - 1.0) + 0.5) / shade_size;
	color *= 1.0 - 0.49 * texture(plant_shade, shade_uv).r;
	return color * mix(0.80, 1.06 + breeze * 0.052, distant);
}

// Blend only the surfaces present at this pixel. Water edges are determined
// by the actual bank elevation so distant land never gets square mud patches.
void fragment()
{
	vec2 position = ground_position.xz;
	vec2 field_uv = planting_coordinates(position);
	vec4 field = texture(meadow_field, field_uv);
	float shore = 1.0 - smoothstep(-0.40, -0.12, ground_position.y + (field.a - 0.5) * 0.13);
	float turf_weight = smoothstep(0.06, 0.94, field.g);
	vec3 color = vec3(0.0);
	vec3 surface_normal = vec3(0.5, 0.5, 1.0);
	float roughness = 0.90;

	// The road, the verge and the gaps between step stones have one soil colour.
	if (turf_weight < 1.0 && shore < 1.0)
	{
		float wear = texture(road_wear, field_uv).r;
		color = packed_soil(position, field, wear, surface_normal, roughness);
	}
	if (turf_weight > 0.0)
	{
		vec3 turf_normal;
		vec3 turf = meadow_floor(position, field, turf_normal);
		color = mix(color, turf, turf_weight);
		surface_normal = mix(surface_normal, turf_normal, turf_weight);
		roughness = mix(roughness, 0.92, turf_weight);
	}

	// Break the contour with silt and stones. A narrow wave dampens the bank.
	float wetness = 0.0;
	if (shore > 0.0)
	{
		vec2 pebble_uv = position * 0.24;
		vec2 silt_uv = position * 0.32;
		vec3 pebbles = texture(sand_albedo_texture, pebble_uv).rgb * vec3(0.88, 0.80, 0.68);
		vec3 mud = texture(mud_albedo_texture, silt_uv).rgb;
		float stones = smoothstep(0.22, 0.78, field.b + (field.a - 0.5) * 0.37);
		color = mix(color, mix(mud, pebbles, stones), shore);
		vec3 bank_normal = mix(texture(mud_normal_texture, silt_uv).rgb, texture(sand_normal_texture, pebble_uv).rgb, stones);
		surface_normal = mix(surface_normal, bank_normal, shore);
		float wave = sin(position.x * 0.35 - TIME * 1.85 + field.a * 4.5) * 0.03;
		wetness = (1.0 - smoothstep(river_water_level_y, -0.24, ground_position.y - wave)) * shore;
		color *= mix(1.0, 0.54, wetness);
		roughness = mix(roughness, 0.25, wetness);
	}

	float baked_sun_sh = sample_village_sun_shadow(position, camera_distance);
	ALBEDO = color * mix(vec3(1.0), village_baked_shadow_tint, baked_sun_sh);
	NORMAL_MAP = surface_normal;
	NORMAL_MAP_DEPTH = mix(0.74, 0.25, smoothstep(8.0, 43.0, camera_distance));
	ROUGHNESS = clamp(roughness, 0.18, 0.98);
	SPECULAR = mix(0.17, 0.54, wetness) * (1.0 - baked_sun_sh * 0.85);
}
