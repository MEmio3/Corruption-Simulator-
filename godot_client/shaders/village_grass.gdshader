// File: godot_client/shaders/village_grass.gdshader
// Animate opaque, rooted meadow blades in world space, including the player's wake.
// Each distance band reads the same baked elevation, coverage, colour and height.
shader_type spatial;
render_mode cull_disabled, diffuse_lambert, specular_disabled;

uniform sampler2D meadow_field : filter_linear, repeat_disable;
uniform vec2 world_size = vec2(380.0, 230.0);
uniform vec4 fade_distances;
uniform float patch_size = 1.0;
uniform float blade_width_scale = 1.0;
uniform bool nearby = false;
uniform vec3 player_feet = vec3(0.0, -1000.0, 0.0);
uniform vec3 player_trail = vec3(0.0, -1000.0, 0.0);

uniform vec3 cool_leaf : source_color = vec3(0.18, 0.38, 0.19);
uniform vec3 olive_leaf : source_color = vec3(0.34, 0.46, 0.16);
uniform vec3 dry_leaf : source_color = vec3(0.58, 0.53, 0.26);
uniform vec3 tip_light : source_color = vec3(0.60, 0.67, 0.32);

global uniform sampler2D village_sun_shadow_map : filter_linear, repeat_disable;
global uniform vec4 village_baked_shadow_params;
global uniform vec3 village_baked_shadow_tint;

varying vec3 leaf_color;

// A moving front curves as it meets a second breeze. A slower undulation
// changes the distance between gusts, so the whole field never rocks in sync.
float travelling_gust(vec2 root)
{
	float drift = dot(root, vec2(0.83, 0.56)) - TIME * 2.35;
	float crosswind = dot(root, vec2(-0.56, 0.83));
	float wave = sin(drift * 0.86 + 1.32 * sin(crosswind * 0.59 + TIME * 0.72));
	float ripple = sin(drift * 1.84 + crosswind * 0.41 + sin(root.y * 0.83 - TIME));
	return clamp(0.5 + wave * 0.35 + ripple * 0.15, 0.0, 1.0);
}

// Push blades away from the nearest point along a short, fading step.
// Ground height prevents feet on a roof or a jump from pushing the field below.
vec2 footstep_bend(vec2 root, float elevation)
{
	vec2 travel = player_feet.xz - player_trail.xz;
	float along = dot(root - player_trail.xz, travel) / max(dot(travel, travel), 0.0001);
	vec3 step_position = mix(player_trail, player_feet, clamp(along, 0.0, 1.0));
	vec2 away = root - step_position.xz;
	float pressure = 1.0 - smoothstep(0.06, 0.78, length(away));
	pressure *= 1.0 - smoothstep(0.10, 0.48, abs(elevation - step_position.y));
	pressure *= 1.0 - smoothstep(0.24, 1.60, length(root - player_feet.xz));
	vec2 push = away + travel * 0.22;
	return push * inversesqrt(dot(push, push) + 0.004) * pressure * 0.98;
}

// Keep full silhouette height through transitions. Thin individual blades
// sideways instead of lowering the whole meadow into circular depressions.
void vertex()
{
	vec2 rotation = INSTANCE_CUSTOM.xy;
	mat2 turn = mat2(rotation, vec2(-rotation.y, rotation.x));
	vec2 local_root = turn * UV2 * patch_size;
	vec2 root = MODEL_MATRIX[3].xz + local_root;
	vec2 field_size = vec2(textureSize(meadow_field, 0));
	vec2 field_position = root / world_size + 0.5;
	vec2 field_uv = (field_position * (field_size - 1.0) + 0.5) / field_size;
	vec4 field = textureLod(meadow_field, field_uv, 0.0);
	float elevation = field.r * 3.2 - 1.0;
	float altitude = max(CAMERA_POSITION_WORLD.y - elevation - 2.0, 0.0);
	float distance_to_eye = length(vec3(root - CAMERA_POSITION_WORLD.xz, altitude));
	// Stagger the handover per blade. Only a small fraction of any ring
	// is ever narrower than a pixel, even on a slow camera pan.
	float offset = (COLOR.b - 0.5) * 0.56;
	float emerge = smoothstep(0.28 + offset, 0.72 + offset, smoothstep(fade_distances.x, fade_distances.y, distance_to_eye));
	float recede = 1.0 - smoothstep(0.28 + offset, 0.72 + offset, smoothstep(fade_distances.z, fade_distances.w, distance_to_eye));
	float visible_width = emerge * recede * smoothstep(0.01, 0.36, field.g);
	// The outer meadow continues the height of the last survey samples.
	// Stagger its end by blade so no ruler-straight edge appears in the field.
	vec2 past_border = abs(root) - world_size * 0.5;
	float outside = max(past_border.x, past_border.y);
	visible_width *= 1.0 - smoothstep(5.0 + offset * 6.0, 11.8, outside);

	if (visible_width < 0.015)
	{
		// Collapse all vertices of this blade together. No transparent fragments.
		VERTEX = vec3(0.0);
		NORMAL = vec3(0.0, 1.0, 0.0);
		leaf_color = vec3(0.0);
	}
	else
	{
		float progress = UV.y;
		float growth = mix(0.14, 1.0, field.g);
		float detail = 1.0 - smoothstep(1.2, 13.0, distance_to_eye);
		float length_scale = (0.77 + field.a * 0.42 + INSTANCE_CUSTOM.w * 0.05) * growth;
		float height = VERTEX.y * length_scale;
		height = mix(0.375 * progress * length_scale, height, 0.55 + 0.45 * detail);
		float gust = travelling_gust(root);
		float flutter = sin(TIME * 3.9 + COLOR.b * 6.283185 + root.x * 1.7) * detail;
		vec2 tilt = vec2(0.83, 0.56) * (0.055 + 0.37 * gust * gust + flutter * 0.025);
		tilt += vec2(-0.56, 0.83) * (field.a - 0.5) * 0.31;
		if (nearby)
		{
			tilt += footstep_bend(root, elevation);
		}

		// Bend progressively up the blade, keeping its base fixed in the soil.
		vec2 sweep = tilt * progress;
		float bend = min(dot(sweep, sweep), 1.0);
		vec2 centerline = CUSTOM0.xy;
		vec2 edge = VERTEX.xz - UV2 - centerline;
		vec2 shape = turn * (centerline * growth + edge * visible_width * blade_width_scale);
		VERTEX.xz = local_root + shape + sweep * height * (1.0 - 0.20 * bend);
		VERTEX.y = elevation - 0.016 + height * (1.0 - bend * 0.59);

		// Cool and warm stands share a few fading tips and individual straw blades.
		float warmth = field.b + ((COLOR.g - 0.5) * 0.12 + (INSTANCE_CUSTOM.z - 0.5) * 0.05) * detail;
		vec3 body = mix(cool_leaf, olive_leaf, smoothstep(0.06, 0.72, warmth));
		float straw = smoothstep(0.62, 1.0, warmth) * 0.72 + smoothstep(0.94, 1.0, COLOR.r) * 0.24 * detail;
		body = mix(body, dry_leaf, clamp(straw, 0.0, 1.0));
		vec3 top = mix(body, tip_light, (0.18 + gust * 0.15) * (0.56 + 0.44 * detail));
		vec3 shaded_root = body * (0.57 - 0.24 * detail);
		leaf_color = mix(shaded_root, body, smoothstep(0.0, 0.54, progress));
		leaf_color = mix(leaf_color, top, smoothstep(0.50, 1.0, progress));
		leaf_color *= (1.0 + (COLOR.a - 0.5) * 0.18 * detail) * (0.89 + gust * 0.20);
		if (village_baked_shadow_params.x > 0.001)
		{
			if (field_position.x >= 0.0 && field_position.x <= 1.0 && field_position.y >= 0.0 && field_position.y <= 1.0)
			{
				vec2 sh_sz = vec2(textureSize(village_sun_shadow_map, 0));
				vec2 sh_uv = (field_position * (sh_sz - 1.0) + 0.5) / sh_sz;
				float dist_blend = (village_baked_shadow_params.z <= 0.5)
					? 1.0
					: smoothstep(village_baked_shadow_params.y, village_baked_shadow_params.z, distance_to_eye);
				float baked_sh = textureLod(village_sun_shadow_map, sh_uv, 0.0).r * dist_blend * village_baked_shadow_params.x;
				leaf_color *= mix(vec3(1.0), village_baked_shadow_tint, baked_sh);
			}
		}
		vec2 leaf_normal = mix(tilt * 0.26, sweep * 0.48, detail) + rotation * (COLOR.g - 0.5) * 0.15 * detail;
		NORMAL = normalize(vec3(leaf_normal.x, 1.0, leaf_normal.y));
	}
}

// Both sides share soft upward lighting. The small centre highlight suggests
// a folded leaf without a texture sample or a separate transparent pass.
void fragment()
{
	if (!FRONT_FACING)
	{
		NORMAL = -NORMAL;
	}
	float fold = 1.0 - 0.067 * abs(UV.x);
	ALBEDO = leaf_color * fold;
	ROUGHNESS = 0.87;
	SPECULAR = 0.0;
}
