// File: godot_client/shaders/village_reeds.gdshader
// Purpose: Renders photo-scanned swaying Bangladeshi riverside reeds & wild Kashful plumes
//          along River Ichamati & village pond shorelines using crisp alpha-scissor cutout,
//          normal mapping, darkened wet root bases, synchronized breeze sway & warm backlight.

shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;

uniform sampler2D reed_albedo_texture : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D reed_normal_texture : hint_normal, filter_linear_mipmap_anisotropic, repeat_disable;

uniform vec3 reed_tint_color : source_color = vec3(0.86, 0.98, 0.70);
uniform vec2 wind_direction_xz = vec2(0.86, 0.51);
uniform float wind_wave_speed = 2.05;
uniform float wind_bend_strength = 0.30;
uniform float fade_start_distance = 72.0;
uniform float fade_end_distance = 122.0;

varying float stalk_height_t;
varying float distance_scale_factor;
varying float clump_tint_seed;

float hash_reed_origin(vec2 origin_xz)
{
	return fract(sin(dot(origin_xz, vec2(127.1, 311.7))) * 43758.5453123);
}

void vertex()
{
	// UV.y = 1.0 at wet mud root, 0.0 at feathery Kashful reed plume tip
	stalk_height_t = clamp(1.0 - UV.y, 0.0, 1.0);
	vec3 world_origin = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	clump_tint_seed = hash_reed_origin(floor(world_origin.xz * 3.0));

	float cam_dist = length(CAMERA_POSITION_WORLD - world_origin);
	distance_scale_factor = 1.0 - smoothstep(fade_start_distance, fade_end_distance, cam_dist);
	VERTEX = VERTEX * distance_scale_factor;

	// Synchronized river breeze sway with subtle per-clump phase offset
	vec2 wind_dir = normalize(wind_direction_xz);
	float gust_wave = sin(dot(world_origin.xz, wind_dir) * 0.065 - (TIME * wind_wave_speed) + (clump_tint_seed * 6.283)) * 0.5 + 0.5;
	float bend_amount = (stalk_height_t * stalk_height_t) * wind_bend_strength * (0.45 + (0.65 * gust_wave)) * distance_scale_factor;

	float uniform_scale_sq = max(0.0001, dot(MODEL_MATRIX[0].xyz, MODEL_MATRIX[0].xyz));
	vec3 world_offset = vec3(wind_dir.x * bend_amount, -bend_amount * 0.16, wind_dir.y * bend_amount);
	vec3 local_offset = (transpose(mat3(MODEL_MATRIX)) * world_offset) / uniform_scale_sq;
	VERTEX = VERTEX + local_offset;
	NORMAL = normalize(mix(NORMAL, vec3(0.0, 1.0, 0.0), 0.55));
}

void fragment()
{
	if (distance_scale_factor < 0.04)
	{
		discard;
	}

	vec4 sampled_reed = texture(reed_albedo_texture, UV);
	if (sampled_reed.a < 0.42)
	{
		discard;
	}

	// Soft skyward normal alignment eliminates black back-facing reed planes
	vec3 view_space_up = normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz);
	vec3 corrected_face_normal = FRONT_FACING ? NORMAL : -NORMAL;
	NORMAL = normalize(mix(corrected_face_normal, view_space_up, 0.70));

	// Darken wet root base gently where reeds emerge from the damp muddy shallows
	float root_wet_ao = mix(0.56, 1.06, smoothstep(0.0, 0.42, stalk_height_t));
	vec3 organic_hue = mix(vec3(0.88, 1.00, 0.84), vec3(1.08, 1.02, 0.82), clump_tint_seed);

	ALBEDO = clamp(sampled_reed.rgb * reed_tint_color * organic_hue * root_wet_ao, 0.0, 1.0);
	NORMAL_MAP = texture(reed_normal_texture, UV).rgb;
	NORMAL_MAP_DEPTH = 0.85;
	ROUGHNESS = 0.80;
	SPECULAR = 0.10;
	METALLIC = 0.0;
	BACKLIGHT = vec3(0.46, 0.54, 0.24) * stalk_height_t;
}
