shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled, unshaded;

uniform vec4 ring_color : source_color = vec4(0.14, 0.98, 0.52, 0.92);
uniform vec4 fill_color : source_color = vec4(0.10, 0.92, 0.48, 0.22);
uniform float pulse_speed = 2.4;

void fragment() {
	vec2 centered = (UV - vec2(0.5)) * 2.0;
	float dist = length(centered);
	if (dist > 1.0) {
		discard;
	}
	// Smooth breathing radius that visibly increases and decreases continuously!
	float breathe = 0.5 + 0.5 * sin(TIME * pulse_speed);
	float active_r = mix(0.52, 0.92, breathe);

	// Crisp pulsing inner-to-outer breathing ring
	float ring_band = 1.0 - smoothstep(0.032, 0.082, abs(dist - active_r));

	// Second trailing harmonic ripple wave expanding smoothly outward
	float wave_r = fract(TIME * 0.42);
	float wave_ring = (1.0 - smoothstep(0.018, 0.065, abs(dist - wave_r))) * (1.0 - wave_r) * 0.72;

	// Outer subtle dashed submission boundary ring at r = 0.93
	float angle = atan(centered.y, centered.x);
	float dash = smoothstep(0.0, 0.15, sin(angle * 16.0 - TIME * 1.4));
	float outer_border = (1.0 - smoothstep(0.020, 0.048, abs(dist - 0.93))) * (0.45 + 0.55 * dash);

	// Soft translucent inner floor glow inside the active breathing circle
	float inside_glow = (1.0 - smoothstep(active_r - 0.06, active_r + 0.02, dist)) * (0.55 + 0.45 * (1.0 - dist));

	float alpha = clamp(inside_glow * fill_color.a + ring_band * 0.88 + wave_ring * 0.65 + outer_border * 0.70, 0.0, 0.92);
	vec3 bright = mix(fill_color.rgb, vec3(0.74, 1.0, 0.86), clamp(ring_band + outer_border * 0.7, 0.0, 1.0));
	ALBEDO = mix(ring_color.rgb, bright, 0.55);
	ALPHA = alpha;
}
