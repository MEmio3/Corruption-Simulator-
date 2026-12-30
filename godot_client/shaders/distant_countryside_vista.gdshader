// File: godot_client/shaders/distant_countryside_vista.gdshader
// Purpose: Procedural rural Bangladeshi countryside horizon material for the 2.2km outer vista
//          skirt surrounding Village_Map_corruption — stitches flush at the village border and
//          transitions into sunlit green rice paddy fields, earthen bunds, mudbanks, and distant ridges.

shader_type spatial;
render_mode blend_mix, cull_back, diffuse_burley, specular_schlick_ggx;

uniform vec3 border_meadow_color : source_color = vec3(0.24, 0.34, 0.14);
uniform vec3 paddy_lush_green : source_color = vec3(0.27, 0.43, 0.15);
uniform vec3 paddy_young_lime : source_color = vec3(0.39, 0.50, 0.18);
uniform vec3 paddy_golden_crop : source_color = vec3(0.56, 0.50, 0.22);
uniform vec3 earthen_bund_color : source_color = vec3(0.42, 0.34, 0.21);
uniform vec3 riverbank_mud_color : source_color = vec3(0.36, 0.29, 0.19);
uniform vec3 distant_ridge_color : source_color = vec3(0.21, 0.32, 0.22);

varying vec3 world_pos;

float hash21(vec2 p)
{
	p = fract(p * vec2(127.1, 311.7));
	p += dot(p, p + 19.19);
	return fract(p.x * p.y);
}

float smooth_noise(vec2 p)
{
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(
		mix(hash21(i), hash21(i + vec2(1.0, 0.0)), u.x),
		mix(hash21(i + vec2(0.0, 1.0)), hash21(i + vec2(1.0, 1.0)), u.x),
		u.y
	);
}

void vertex()
{
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment()
{
	// Distance outside the playable 380m x 230m village rectangle
	vec2 outside_vec = max(abs(world_pos.xz) - vec2(190.0, 115.0), vec2(0.0));
	float outside_dist = length(outside_vec);

	// 1. Subtle multi-scale natural meadow variation right near the border
	float macro_var = smooth_noise(world_pos.xz * 0.012);
	float mid_var = smooth_noise(world_pos.xz * 0.048);
	float fine_var = smooth_noise(world_pos.xz * 0.22);

	vec3 near_meadow = mix(border_meadow_color * 0.86, border_meadow_color * 1.18, (macro_var * 0.65) + (mid_var * 0.35));
	near_meadow = mix(near_meadow, earthen_bund_color, smoothstep(0.68, 0.92, mid_var) * 0.28);

	// 2. Authentic rural Bangladeshi rice paddy field patchwork (rectangular plots + narrow earthen bunds)
	// Slightly rotate plot grid for organic rural look
	vec2 rot_xz = vec2(
		(world_pos.x * 0.96) - (world_pos.z * 0.28),
		(world_pos.x * 0.28) + (world_pos.z * 0.96)
	);
	vec2 plot_uv = rot_xz / vec2(44.0, 32.0);
	vec2 plot_id = floor(plot_uv);
	vec2 plot_local = fract(plot_uv);
	float plot_rand = hash21(plot_id);

	vec3 crop_col = paddy_lush_green;
	if (plot_rand < 0.38)
	{
		crop_col = mix(paddy_lush_green, paddy_young_lime, plot_rand / 0.38);
	}
	else if (plot_rand < 0.76)
	{
		crop_col = mix(paddy_young_lime, border_meadow_color * 1.15, (plot_rand - 0.38) / 0.38);
	}
	else
	{
		crop_col = mix(paddy_young_lime, paddy_golden_crop, (plot_rand - 0.76) / 0.24);
	}
	// Subtle organic brush variation inside each paddy plot
	crop_col *= (0.88 + (mid_var * 0.20) + (fine_var * 0.06));

	// Thin raised earthen bund ('ail') borders around paddy plots
	float edge_x = min(plot_local.x, 1.0 - plot_local.x);
	float edge_z = min(plot_local.y, 1.0 - plot_local.y);
	float bund_mask = 1.0 - smoothstep(0.025, 0.055, min(edge_x, edge_z));
	vec3 paddy_surface = mix(crop_col, earthen_bund_color, bund_mask * 0.65);

	// Smooth transition from village border meadow -> open countryside paddy fields -> distant woodland ridges
	float paddy_blend = smoothstep(18.0, 88.0, outside_dist);
	vec3 ground_col = mix(near_meadow, paddy_surface, paddy_blend);

	// 3. Distant low forested hill ridges at far horizon (400m+ outside border)
	float ridge_blend = smoothstep(3.2, 14.0, world_pos.y);
	ground_col = mix(ground_col, distant_ridge_color * (0.88 + (macro_var * 0.28)), ridge_blend * 0.78);

	// 4. Riverbank mud & submerged alluvial sand along extended West/East river channels
	float bank_mask = 1.0 - smoothstep(-0.65, 0.38, world_pos.y);
	ground_col = mix(ground_col, riverbank_mud_color * (0.85 + (mid_var * 0.25)), bank_mask);

	ALBEDO = clamp(ground_col, 0.0, 1.0);
	ROUGHNESS = mix(0.92, 0.55, 1.0 - smoothstep(-0.78, -0.42, world_pos.y));
	METALLIC = 0.0;
	SPECULAR = 0.22;
}
