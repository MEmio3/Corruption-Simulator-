// File: godot_client/shaders/village_reeds.gdshader
// Purpose: Renders real photo-scanned tall riverside reeds & wild seed-head meadow stalks
//          from assets/models_3d/vegetation/source_packs/grass_pack_2_reeds using crisp
//          alpha-scissor cutout, coherent wind sway, and backlit subsurface sunlight glow.

shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;

uniform sampler2D reed_albedo_texture : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D reed_normal_texture : hint_normal, filter_linear_mipmap, repeat_disable;

uniform vec3 reed_tint_color : source_color = vec3(0.88, 0.98, 0.72);
uniform vec2 wind_direction_xz = vec2(0.86, 0.51);
uniform float wind_wave_speed = 2.2;
uniform float wind_bend_strength = 0.34;
uniform float fade_start_distance = 72.0;
uniform float fade_end_distance = 118.0;

varying float stalk_height_t;
varying float distance_scale_factor;

void vertex()
{
	// UV.y = 1.0 at soil root, 0.0 at feathery reed top
	stalk_height_t = clamp(1.0 - UV.y, 0.0, 1.0);
	vec3 world_origin = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	float cam_dist = length(CAMERA_POSITION_WORLD - world_origin);
	distance_scale_factor = 1.0 - smoothstep(fade_start_distance, fade_end_distance, cam_dist);
	VERTEX = VERTEX * distance_scale_factor;

	vec2 wind_dir = normalize(wind_direction_xz);
	float gust_wave = sin(dot(world_origin.xz, wind_dir) * 0.055 - (TIME * wind_wave_speed)) * 0.5 + 0.5;
	float bend_amount = stalk_height_t * stalk_height_t * wind_bend_strength * gust_wave * distance_scale_factor;
	mat3 world_to_local_rot = transpose(mat3(MODEL_MATRIX));
	vec3 world_offset = vec3(wind_dir.x * bend_amount, -bend_amount * 0.18, wind_dir.y * bend_amount);
	VERTEX = VERTEX + (world_to_local_rot * world_offset);
	NORMAL = normalize(mix(NORMAL, vec3(0.0, 1.0, 0.0), 0.55));
}

void fragment()
{
	if (distance_scale_factor < 0.04)
	{
		discard;
	}

	vec4 sampled_reed = texture(reed_albedo_texture, UV);
	// Crisp alpha scissor eliminates transparent sorting artifacts completely
	if (sampled_reed.a < 0.42)
	{
		discard;
	}

	// Keep reed normal facing skyward on both sides so back-faces never shade black
	vec3 view_space_up = normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz);
	vec3 corrected_face_normal = FRONT_FACING ? NORMAL : -NORMAL;
	NORMAL = normalize(mix(corrected_face_normal, view_space_up, 0.75));

	float root_ao = mix(0.68, 1.0, smoothstep(0.0, 0.38, stalk_height_t));
	ALBEDO = clamp(sampled_reed.rgb * reed_tint_color * root_ao, 0.0, 1.0);
	ROUGHNESS = 0.72;
	METALLIC = 0.0;
	BACKLIGHT = vec3(0.45, 0.56, 0.20) * stalk_height_t;
}
