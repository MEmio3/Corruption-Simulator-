// File: godot_client/shaders/village_concrete_pavers.gdshader
// One porous grey concrete finish across laid, displaced and stacked blocks.
// Instance data carries a random sample offset, road dust, chipping and wear.
shader_type spatial;
render_mode cull_back, diffuse_burley, specular_schlick_ggx;

uniform sampler2D cement_albedo : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D cement_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D cement_roughness : filter_linear_mipmap, repeat_enable;

global uniform sampler2D village_sun_shadow_map : filter_linear, repeat_disable;
global uniform vec4 village_baked_shadow_params;
global uniform vec3 village_baked_shadow_tint;

varying vec2 concrete_uv;
varying vec3 finish;
varying float dust;
varying float depth;
varying float camera_distance;
varying vec2 world_xz;

// Push a few corners inwards. The top, bevel and side move together.
// The top face stays level across the rest of the block.
void vertex()
{
	float seed = INSTANCE_CUSTOM.x;
	float chip = min(INSTANCE_CUSTOM.z, 1.0);
	vec2 corner = step(vec2(0.5), fract(seed * vec2(21.3, 63.7)));
	vec2 distance_from_corner = abs(UV - corner);
	float broken = 1.0 - smoothstep(0.07, 0.27, length(distance_from_corner));
	VERTEX.xz += (0.5 - corner) * vec2(0.061, 0.046) * broken * chip;
	VERTEX.y -= 0.015 * broken * chip;
	// Irregular wedges left by the missing blocks have broken on two axes.
	if (INSTANCE_CUSTOM.z > 1.0)
	{
		vec2 quadrant = step(vec2(0.5), UV);
		float fracture = fract(seed * 21.9 + dot(quadrant, vec2(0.63, 0.35)));
		VERTEX.xz *= 0.28 + 0.91 * fracture;
		VERTEX.y -= 0.048 * (1.0 - fracture);
	}

	vec3 axis = vec3(1.0, 0.0, 0.0);
	if (abs(NORMAL.x) > 0.85)
	{
		axis = vec3(0.0, 0.0, 1.0);
	}
	BINORMAL = normalize(cross(NORMAL, axis));
	TANGENT = cross(BINORMAL, NORMAL);
	concrete_uv = (VERTEX.xz + vec2(0.71, 1.0) * VERTEX.y) / 0.79;
	concrete_uv += fract(seed * vec2(53.3, 137.0));
	vec3 world_p = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_xz = world_p.xz;
	camera_distance = distance(CAMERA_POSITION_WORLD, world_p);
	float mottling = fract(seed * 14.13);
	finish = mix(vec3(0.80, 1.00, 1.28), vec3(1.04, 1.11, 1.22), mottling);
	finish *= (0.81 + seed * 0.42) * (1.0 - 0.18 * INSTANCE_CUSTOM.w);
	dust = INSTANCE_CUSTOM.y;
	depth = clamp(-VERTEX.y / 0.039, 0.0, 1.0);
}

// The worn top catches the sun. Packed dust and shadows collect lower down.
void fragment()
{
	vec3 grain = texture(cement_albedo, concrete_uv).rgb;
	float grit = clamp(0.5 + (grain.g - 0.16) * 3.0, 0.0, 1.0);
	vec3 concrete = grain * finish;
	vec3 sand = vec3(0.28, 0.191, 0.104) * (0.62 + grit * 0.80);
	float coverage = smoothstep(0.06, 1.14, dust + (grit - 0.5) * 0.50);
	float baked_sun_sh = 0.0;
	if (village_baked_shadow_params.x > 0.001)
	{
		vec2 norm = world_xz / vec2(380.0, 230.0) + 0.5;
		if (norm.x >= 0.0 && norm.x <= 1.0 && norm.y >= 0.0 && norm.y <= 1.0)
		{
			vec2 sz = vec2(textureSize(village_sun_shadow_map, 0));
			vec2 uv = (norm * (sz - 1.0) + 0.5) / sz;
			float dist_blend = (village_baked_shadow_params.z <= 0.5)
				? 1.0
				: smoothstep(village_baked_shadow_params.y, village_baked_shadow_params.z, camera_distance);
			baked_sun_sh = texture(village_sun_shadow_map, uv).r * dist_blend * village_baked_shadow_params.x;
		}
	}
	ALBEDO = mix(concrete, sand, coverage * 0.74) * (1.0 - depth * 0.39) * mix(vec3(1.0), village_baked_shadow_tint, baked_sun_sh);
	AO = 1.0 - depth * 0.68;
	ROUGHNESS = clamp(texture(cement_roughness, concrete_uv).r, 0.72, 0.97);
	NORMAL_MAP = texture(cement_normal, concrete_uv).rgb;
	NORMAL_MAP_DEPTH = mix(0.8, 0.16, smoothstep(4.0, 22.0, camera_distance));
	SPECULAR = 0.17 * (1.0 - baked_sun_sh * 0.85);
}
