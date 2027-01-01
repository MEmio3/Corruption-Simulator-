// File: godot_client/shaders/village_tree_wind.gdshaderinc
// Bend branches and leaves together, including in the sun's shadow pass.
uniform bool is_foliage = false;
uniform float canopy_normal_softness = 0.40;
uniform float canopy_center_height = 6.0;
uniform float tree_height = 11.5;

// Match the breeze in the grass.
uniform float wind_sway_strength = 0.28;
uniform float wind_speed = 0.95;
uniform float foliage_flutter_strength = 0.085;
uniform vec2 wind_flow = vec2(0.86, 0.51);

varying float instance_tint_seed;
varying float camera_distance_meters;
varying vec3 canopy_dome_normal_view;


// The same root always gets the same tint and flutter phase.
float hash_tree_origin(vec2 tree_world_xz)
{
	return fract(sin(dot(tree_world_xz, vec2(127.1, 311.7))) * 43758.5453123);
}


// Use the player's view for the distance fade in every render pass.
void vertex()
{
	vec3 world_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	camera_distance_meters = length(MAIN_CAM_INV_VIEW_MATRIX[3].xyz - world_position);
	vec2 instance_origin_xz = MODEL_MATRIX[3].xz;
	instance_tint_seed = hash_tree_origin(floor(instance_origin_xz * 2.0));

	// Aim normals outwards from the canopy.
	vec3 local_dome_normal = normalize(vec3(
		VERTEX.x * 0.45,
		max(0.35, ((VERTEX.y - canopy_center_height) * 0.65) + 1.45),
		VERTEX.z * 0.45
	));
	canopy_dome_normal_view = normalize(MODELVIEW_NORMAL_MATRIX * local_dome_normal);

	// Anchor the trunk and let the upper branches move farther.
	float wind_time = TIME * wind_speed;
	float gust_wave = sin((wind_time * 1.55) + dot(world_position.xz, vec2(0.16, 0.13)));
	float height_fraction = clamp(VERTEX.y / max(tree_height, 0.5), 0.0, 1.0);
	float sway_amount = (height_fraction * height_fraction) * (0.045 + (0.068 * gust_wave) + (0.025 * sin((wind_time * 2.2) + world_position.y)));

	float flow_length = max(0.001, length(wind_flow));
	vec3 flow_direction = vec3(wind_flow.x, 0.0, wind_flow.y) / flow_length;
	vec3 world_delta = flow_direction * sway_amount * wind_sway_strength;

	// Only nearby leaf tips need a second, faster ripple.
	if (is_foliage && foliage_flutter_strength > 0.001 && camera_distance_meters < 43.0)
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
		float near_motion = 1.0 - smoothstep(12.0, 43.0, camera_distance_meters);
		world_delta += flutter_offset * foliage_flutter_strength * radial_weight * (0.75 + 0.25 * gust_wave) * near_motion;
	}

	// The instance can be rotated and scaled. Move it along the world wind.
	float uniform_scale_squared = max(0.0001, dot(MODEL_MATRIX[0].xyz, MODEL_MATRIX[0].xyz));
	vec3 local_delta = (transpose(mat3(MODEL_MATRIX)) * world_delta) / uniform_scale_squared;
	VERTEX = VERTEX + local_delta;
}
