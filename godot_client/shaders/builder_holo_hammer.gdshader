shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, unshaded;

uniform vec4 holo_color : source_color = vec4(0.10, 0.96, 0.48, 0.62);
uniform vec4 rim_color  : source_color = vec4(0.75, 1.00, 0.86, 0.96);
uniform float scan_density = 38.0;
uniform float scan_speed = 2.4;

varying float v_world_y;

void vertex() {
	v_world_y = (MODEL_MATRIX * vec4(VERTEX, 1.0)).y;
}

void fragment() {
	float fresnel = pow(1.0 - clamp(abs(dot(normalize(NORMAL), normalize(VIEW))), 0.0, 1.0), 2.1);
	float scan = 0.84 + 0.16 * sin(v_world_y * scan_density - TIME * scan_speed * 6.28318);
	float pulse = 0.92 + 0.08 * sin(TIME * 3.8);
	vec3 col = mix(holo_color.rgb, rim_color.rgb, clamp(fresnel * 1.15, 0.0, 1.0)) * scan * pulse;
	float alpha = clamp(mix(holo_color.a, rim_color.a, fresnel) * scan, 0.24, 0.95);
	ALBEDO = col;
	ALPHA = alpha;
}
