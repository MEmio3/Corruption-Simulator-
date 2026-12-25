shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_burley, specular_schlick_ggx;

uniform vec3 shallow_color : source_color = vec3(0.24, 0.54, 0.52);
uniform vec3 deep_color : source_color = vec3(0.11, 0.34, 0.37);
uniform vec3 foam_color : source_color = vec3(0.84, 0.88, 0.84);
uniform float wave_speed = 0.65;
uniform float wave_scale = 0.45;
uniform float bank_north_z = 22.0;
uniform float bank_south_z = 42.0;

varying vec3 world_pos;

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float ripple_a = sin(world_pos.x * 0.75 + TIME * wave_speed * 1.4);
	float ripple_b = cos(world_pos.z * 0.95 - TIME * wave_speed * 1.1);
	VERTEX.y += (ripple_a + ripple_b) * 0.025;
}

void fragment() {
	vec2 p = world_pos.xz * wave_scale;
	float t = TIME * wave_speed;

	// Simple two-layer procedural ripples (gl_compatibility safe)
	float w1 = sin(p.x * 2.4 + t * 1.3 + sin(p.y * 1.7 - t * 0.6));
	float w2 = cos(p.y * 2.9 - t * 1.1 + cos(p.x * 1.5 + t * 0.8));
	float ripple = (w1 + w2) * 0.5;

	// Blend shallower turquoise near both riverbanks and deeper teal mid-river
	float dist_north = abs(world_pos.z - bank_north_z);
	float dist_south = abs(world_pos.z - bank_south_z);
	float bank_dist = min(dist_north, dist_south);
	float depth_mix = clamp(bank_dist / 5.5, 0.0, 1.0);
	vec3 water_col = mix(shallow_color, deep_color, depth_mix);

	// Soft foam line hugging both banks
	float foam_band = 1.0 - smoothstep(0.15, 1.15, bank_dist + ripple * 0.22);
	water_col = mix(water_col, foam_color, foam_band * 0.45);
	water_col += vec3(0.03, 0.04, 0.03) * max(ripple, 0.0);

	ALBEDO = water_col;
	ROUGHNESS = mix(0.24, 0.14, depth_mix);
	METALLIC = 0.05;
	ALPHA = 0.88;
}
