// A constant-width silhouette in screen space, occluded by buildings.
shader_type spatial;
render_mode unshaded, cull_front, depth_draw_never;

uniform float width_pixels = 3.0;

void vertex() {
	vec4 clip = PROJECTION_MATRIX * MODELVIEW_MATRIX * vec4(VERTEX, 1.0);
	vec3 n = MODELVIEW_NORMAL_MATRIX * NORMAL;
	clip.xy += n.xy / max(0.15, length(n.xy)) * (2.0 * width_pixels / VIEWPORT_SIZE) * clip.w;
	POSITION = clip;
}

void fragment() {
	ALBEDO = vec3(1.0, 0.005, 0.012);
	EMISSION = vec3(1.0, 0.0, 0.0);
}
