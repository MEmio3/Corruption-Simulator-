// File: godot_client/shaders/village_courtyard_pom.gdshader
// Purpose: Civic concrete courtyard slabs (PL_UNION, PL_CLINIC) with crisp PBR concrete
//          textures and pre-baked 3-preset Morning/Afternoon/Sunset static sun shadows.
shader_type spatial;
render_mode cull_back, diffuse_burley, specular_schlick_ggx;

uniform vec3 albedo_tint : source_color = vec3(1.02, 0.98, 0.92);
uniform sampler2D albedo_texture : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D normal_texture : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D roughness_texture : hint_roughness_r, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float normal_scale = 1.15;
uniform float roughness_scale = 0.88;

global uniform sampler2D village_sun_shadow_map : filter_linear, repeat_disable;
global uniform vec4 village_baked_shadow_params;
global uniform vec3 village_baked_shadow_tint;

varying vec2 world_xz;
varying float camera_distance;

void vertex()
{
	vec3 world_p = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_xz = world_p.xz;
	camera_distance = distance(CAMERA_POSITION_WORLD, world_p);
}

void fragment()
{
	vec3 base_col = texture(albedo_texture, UV).rgb * albedo_tint;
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
	ALBEDO = base_col * mix(vec3(1.0), village_baked_shadow_tint, baked_sun_sh);
	NORMAL_MAP = texture(normal_texture, UV).rgb;
	NORMAL_MAP_DEPTH = mix(normal_scale, 0.30, smoothstep(10.0, 48.0, camera_distance));
	ROUGHNESS = clamp(texture(roughness_texture, UV).r * roughness_scale, 0.45, 0.98);
	SPECULAR = 0.24 * (1.0 - baked_sun_sh * 0.85);
}
