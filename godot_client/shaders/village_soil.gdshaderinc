// The raised dirt meshes, exposed roadside soil and dusty brick edges all
// sample the same grains at the same world position, regardless of mesh UVs.
uniform sampler2D meadow_field : filter_linear, repeat_disable;
uniform sampler2D road_wear : filter_linear, repeat_disable;
uniform sampler2D earth_albedo_texture : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D earth_normal_texture : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D earth_roughness_texture : filter_linear_mipmap, repeat_enable;
uniform sampler2D under_dirt_albedo_texture : source_color, filter_linear_mipmap, repeat_enable;
uniform vec2 world_size = vec2(380.0, 230.0);
uniform vec3 soil_tint : source_color = vec3(0.81, 0.86, 0.92);

global uniform sampler2D village_sun_shadow_map : filter_linear, repeat_disable;
global uniform vec4 village_baked_shadow_params;
global uniform vec3 village_baked_shadow_tint;

// Sample the pre-baked static sun shadow map for the active sky preset (1/2/3),
// seamlessly blending in beyond the close-range dynamic shadow cutoff (or from 0m on LOW).
float sample_village_sun_shadow(vec2 position, float cam_dist)
{
	float strength = village_baked_shadow_params.x;
	if (strength <= 0.001)
	{
		return 0.0;
	}
	vec2 norm = position / world_size + 0.5;
	if (norm.x < 0.0 || norm.x > 1.0 || norm.y < 0.0 || norm.y > 1.0)
	{
		return 0.0;
	}
	vec2 sz = vec2(textureSize(village_sun_shadow_map, 0));
	vec2 uv = (norm * (sz - 1.0) + 0.5) / sz;
	float baked = texture(village_sun_shadow_map, uv).r;
	float dist_blend = (village_baked_shadow_params.z <= 0.5)
		? 1.0
		: smoothstep(village_baked_shadow_params.y, village_baked_shadow_params.z, cam_dist);
	return baked * dist_blend * strength;
}

// The first and last samples sit on the village boundary, at texel centres.
vec2 planting_coordinates(vec2 position)
{
	vec2 size = vec2(textureSize(meadow_field, 0));
	return ((position / world_size + 0.5) * (size - 1.0) + 0.5) / size;
}

// Return the packed soil and its surface detail. The smaller flecks cross
// the larger earth grain at an angle, hiding repeated tiles on long roads.
vec3 packed_soil(vec2 position, vec4 field, float wear, out vec3 surface_normal, out float roughness)
{
	vec2 soil_uv = position / 3.55;
	vec2 grit_uv = mat2(vec2(0.8, 0.6), vec2(-0.6, 0.8)) * position / 1.73;
	vec3 soil = texture(earth_albedo_texture, soil_uv).rgb * soil_tint;
	vec3 grit = texture(under_dirt_albedo_texture, grit_uv).rgb;
	float grit_light = clamp(grit.g * 7.4 + 0.62, 0.62, 1.34);
	float dry_patch = field.b * 0.64 + field.a * 0.36;
	soil *= mix(0.81, 1.18, dry_patch) * mix(grit_light, 1.0, wear * 0.54);
	soil *= mix(vec3(1.0), vec3(0.76, 0.80, 0.85), wear);
	surface_normal = texture(earth_normal_texture, soil_uv).rgb;
	surface_normal.xy = mix(surface_normal.xy, vec2(0.5), wear * 0.34);
	roughness = mix(0.82, texture(earth_roughness_texture, soil_uv).r, 0.55) - wear * 0.11;
	return soil;
}
