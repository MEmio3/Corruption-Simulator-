// File: godot_client/shaders/bengal_village_sky.gdshader
// Purpose: Natural sunlit rural Bangladeshi sky dome with vibrant cerulean zenith,
//          glowing sun disc & golden Mie halo synced to LIGHT0_DIRECTION, and silky
//          crease-free isotropic 2D Simplex cumulus & cirrus clouds!

shader_type sky;

uniform vec3 sky_top_color : source_color = vec3(0.10, 0.36, 0.78);
uniform vec3 sky_mid_color : source_color = vec3(0.34, 0.65, 0.92);
uniform vec3 sky_horizon_color : source_color = vec3(0.84, 0.90, 0.92);
uniform vec3 ground_horizon_color : source_color = vec3(0.54, 0.62, 0.48);
uniform vec3 ground_bottom_color : source_color = vec3(0.22, 0.28, 0.20);

uniform vec3 sun_disc_color : source_color = vec3(1.0, 0.98, 0.88);
uniform vec3 sun_glow_color : source_color = vec3(1.0, 0.85, 0.58);
uniform vec3 cloud_lit_color : source_color = vec3(1.0, 0.99, 0.96);
uniform vec3 cloud_shadow_color : source_color = vec3(0.52, 0.64, 0.79);

uniform float cloud_coverage : hint_range(0.0, 1.0) = 0.52;
uniform float cloud_speed : hint_range(0.0, 0.1) = 0.006;
uniform float cloud_softness : hint_range(0.05, 0.45) = 0.20;

// True C2-continuous 2D Simplex Gradient Noise (zero axis-aligned lines or creases!)
vec2 hash_grad(vec2 p)
{
	vec2 h = vec2(dot(p, vec2(127.1, 311.7)), dot(p, vec2(269.5, 183.3)));
	return -1.0 + 2.0 * fract(sin(h) * 43758.5453123);
}

float simplex_noise(vec2 p)
{
	const float K1 = 0.366025404; // (sqrt(3)-1)/2
	const float K2 = 0.211324865; // (3-sqrt(3))/6

	vec2 i = floor(p + (p.x + p.y) * K1);
	vec2 a = p - i + (i.x + i.y) * K2;
	float m = step(a.y, a.x);
	vec2 o = vec2(m, 1.0 - m);
	vec2 b = a - o + K2;
	vec2 c = a - 1.0 + 2.0 * K2;

	vec3 h = max(0.5 - vec3(dot(a, a), dot(b, b), dot(c, c)), 0.0);
	vec3 h4 = h * h * h * h;
	vec3 n = h4 * vec3(
		dot(a, hash_grad(i)),
		dot(b, hash_grad(i + o)),
		dot(c, hash_grad(i + 1.0))
	);
	return clamp((dot(n, vec3(70.0)) * 0.5) + 0.5, 0.0, 1.0);
}

float cloud_fbm(vec2 p)
{
	float sum = 0.0;
	float amp = 0.54;
	mat2 rot = mat2(vec2(0.80, -0.60), vec2(0.60, 0.80));
	for (int i = 0; i < 4; i++)
	{
		sum += amp * simplex_noise(p);
		p = (rot * p) * 2.04 + vec2(17.3, 9.2);
		amp *= 0.48;
	}
	return sum;
}

void sky()
{
	vec3 dir = normalize(EYEDIR);
	vec3 sun_dir = normalize(LIGHT0_DIRECTION);
	float elev = dir.y;
	float sun_dot = max(dot(dir, sun_dir), 0.0);

	// 1. Vibrant natural atmospheric gradient: sunlit horizon -> rich sky blue -> deep cerulean zenith
	float h_band = clamp(pow(max(elev, 0.0), 0.36), 0.0, 1.0);
	float z_band = clamp(pow(max(elev, 0.0), 0.78), 0.0, 1.0);
	vec3 upper_sky = mix(sky_horizon_color, sky_mid_color, smoothstep(0.0, 0.48, h_band));
	upper_sky = mix(upper_sky, sky_top_color, z_band);

	// Warm golden Mie atmospheric glow around sun
	float horizon_haze = exp(-abs(elev) * 5.8);
	float sun_scatter = pow(sun_dot, 3.2) * (0.22 + (0.42 * horizon_haze));
	upper_sky += sun_glow_color * sun_scatter * 0.52;

	// Crisp radiant solar disc + tight atmospheric corona
	float sun_corona = pow(sun_dot, 48.0) * 0.72;
	float sun_disc = smoothstep(0.9985, 0.9996, dot(dir, sun_dir));
	vec3 sky_col = upper_sky + (sun_glow_color * sun_corona) + (sun_disc_color * sun_disc * 4.2);

	// 2. Silky, organic sunlit cumulus clouds (zero grid lines!)
	if (elev > 0.008)
	{
		vec2 dome_uv = dir.xz / (elev + 0.28);
		vec2 drift = vec2(TIME * cloud_speed, TIME * cloud_speed * 0.30);

		float base_shape = cloud_fbm((dome_uv * 0.58) + drift);
		float puff_detail = cloud_fbm((dome_uv * 1.55) - (drift * 1.15));
		float raw_cloud = (base_shape * 0.74) + (puff_detail * 0.26);

		float threshold = 0.88 - (cloud_coverage * 0.58);
		float cloud_density = smoothstep(threshold - cloud_softness, threshold + cloud_softness, raw_cloud);

		// Soft directional cloud self-shading toward sun (smooth Simplex gradient, zero seams!)
		vec2 sun_step = normalize(sun_dir.xz + vec2(0.0001)) * 0.12;
		float toward_sun = cloud_fbm(((dome_uv + sun_step) * 0.58) + drift);
		float lit_factor = clamp(0.58 + ((raw_cloud - toward_sun) * 2.4) + (pow(sun_dot, 5.0) * 0.35), 0.0, 1.0);

		vec3 cloud_col = mix(cloud_shadow_color, cloud_lit_color, lit_factor);
		cloud_col += sun_glow_color * pow(sun_dot, 10.0) * 0.40 * (1.0 - (cloud_density * 0.35));

		// Soft high-altitude cirrus wisps
		float cirrus_n = cloud_fbm((dome_uv * vec2(0.28, 0.95)) + (drift * 0.42));
		float cirrus = smoothstep(0.56, 0.82, cirrus_n) * 0.22 * smoothstep(0.04, 0.28, elev);

		float horizon_fade = smoothstep(0.014, 0.15, elev);
		float final_alpha = clamp((cloud_density * 0.92) + cirrus, 0.0, 0.95) * horizon_fade;
		sky_col = mix(sky_col, cloud_col, final_alpha);

		float mist_band = exp(-elev * 18.0) * 0.40;
		sky_col = mix(sky_col, sky_horizon_color + (sun_glow_color * pow(sun_dot, 4.0) * 0.14), mist_band);
	}

	// 3. Lower hemisphere horizon blend
	float lower_t = clamp(pow(max(-elev, 0.0), 0.45), 0.0, 1.0);
	vec3 lower_col = mix(sky_horizon_color * 0.92, ground_horizon_color, smoothstep(0.0, 0.16, lower_t));
	lower_col = mix(lower_col, ground_bottom_color, smoothstep(0.16, 0.85, lower_t));

	COLOR = mix(lower_col, sky_col, smoothstep(-0.015, 0.015, elev));
}
