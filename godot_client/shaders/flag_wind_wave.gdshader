// File: godot_client/shaders/flag_wind_wave.gdshader
// Purpose: Lightweight vertex-wave wind cloth shader for village Bangladesh & civic flags
//          (B04 Welcome Gate & B16 Bazaar Office). Pins vertices smoothly at the flagpole mast
//          (distance from local XZ origin = 0) while rippling the fly end naturally in the breeze.

shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;

uniform sampler2D albedo_texture : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D normal_texture : hint_normal, filter_linear_mipmap_anisotropic;
uniform sampler2D roughness_texture : hint_roughness_r, filter_linear_mipmap_anisotropic;

uniform vec4 albedo_tint : source_color = vec4(1.0, 1.0, 1.0, 1.0);
uniform float roughness_scale : hint_range(0.0, 1.0) = 0.88;
uniform float normal_strength : hint_range(0.0, 2.0) = 0.85;
uniform bool use_normal_map = true;
uniform bool use_roughness_map = true;

uniform float wind_speed = 3.2;
uniform float wave_frequency = 4.6;
uniform float wave_amplitude = 0.085;
uniform float gust_strength = 0.032;
uniform float phase_offset = 0.0;
// Local direction along which the flag extends away from the flagpole mast (normalized XZ)
uniform vec2 fly_direction_xz = vec2(1.0, 0.0);

void vertex() {
	// Distance away from the flagpole mast at local (0, y, 0)
	float dist_from_pole = length(VERTEX.xz);
	// Pin strictly to the mast/halyard (covers both B16 0.04m and B04 0.08m halyard offset) so hoist never detaches
	float pin_weight = smoothstep(0.09, 0.38, dist_from_pole);
	float t = TIME * wind_speed + phase_offset;

	// Primary travelling billow + secondary flutter + gentle gust sway
	float wave_primary = sin(dist_from_pole * wave_frequency - t + VERTEX.y * 1.35);
	float wave_flutter = sin(dist_from_pole * (wave_frequency * 2.15) - t * 1.72 - VERTEX.y * 2.4) * 0.30;
	float gust_sway = sin(t * 0.55 + phase_offset) * gust_strength;

	vec2 fly_dir = normalize(fly_direction_xz);
	vec2 perp_dir = vec2(-fly_dir.y, fly_dir.x);

	float lateral_disp = (wave_primary + wave_flutter) * wave_amplitude * pin_weight + gust_sway * pin_weight * dist_from_pole;
	float vertical_lift = cos(dist_from_pole * wave_frequency - t) * (wave_amplitude * 0.24) * pin_weight;

	VERTEX.x += perp_dir.x * lateral_disp;
	VERTEX.z += perp_dir.y * lateral_disp;
	VERTEX.y += vertical_lift;
}

void fragment() {
	vec4 tex_albedo = texture(albedo_texture, UV);
	ALBEDO = tex_albedo.rgb * albedo_tint.rgb;
	METALLIC = 0.0;
	SPECULAR = 0.24;
	if (use_roughness_map) {
		ROUGHNESS = clamp(texture(roughness_texture, UV).r * roughness_scale, 0.35, 1.0);
	} else {
		ROUGHNESS = roughness_scale;
	}
	if (use_normal_map) {
		NORMAL_MAP = texture(normal_texture, UV).rgb;
		NORMAL_MAP_DEPTH = normal_strength;
	}
	// Subtle cotton backlit translucency in warm village sunlight
	BACKLIGHT = vec3(0.22, 0.20, 0.16);
}
