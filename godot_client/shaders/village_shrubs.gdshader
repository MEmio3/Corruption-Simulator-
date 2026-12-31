// File: godot_client/shaders/village_shrubs.gdshader
// Short leafy plants share one colour texture per species. Leaves darken
// near the ground and bend gently at the tips in the same wind as the grass.
shader_type spatial;
render_mode cull_disabled, diffuse_lambert, specular_disabled;

uniform sampler2D leaves : source_color, filter_linear_mipmap_anisotropic;
uniform vec3 leaf_tint = vec3(0.80, 0.85, 0.77);
uniform bool dark_atlas = true;
uniform float plant_height = 1.0;
varying vec3 plant_color;
varying float distance_weight;

void vertex()
{
	vec3 base = MODEL_MATRIX[3].xyz;
	vec3 world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float top = clamp(VERTEX.y / plant_height, 0.0, 1.0);
	float seed = fract(sin(dot(base.xz, vec2(16.12, 42.97))) * 108.16);
	float distance_to_eye = distance(base, CAMERA_POSITION_WORLD);
	distance_weight = smoothstep(5.0, 29.0, distance_to_eye);
	float breeze = sin(dot(world.xz, vec2(0.714, 0.482)) - 2.021 * TIME);
	vec3 sway = vec3(0.83, 0.0, 0.56) * (0.032 * breeze * top * top * (1.0 - distance_weight));
	VERTEX += transpose(mat3(MODEL_MATRIX)) * sway;
	VERTEX *= 1.0 - smoothstep(52.0, 76.0, distance_to_eye);

	vec3 up = normalize(vec3(VERTEX.x, 0.42 + VERTEX.y * 0.28, VERTEX.z));
	NORMAL = normalize(mix(NORMAL, up, 0.70));
	vec3 shade = mix(vec3(0.81, 0.96, 0.92), vec3(1.18, 1.04, 0.73), seed);
	plant_color = leaf_tint * shade * mix(0.31, 1.14, smoothstep(0.05, 0.96, top));
}

void fragment()
{
	vec4 sample_color = texture(leaves, UV);
	if (sample_color.a < mix(0.41, 0.25, distance_weight))
	{
		discard;
	}
	if (!FRONT_FACING)
	{
		NORMAL = -NORMAL;
	}
	vec3 pigment = sample_color.rgb;
	if (dark_atlas)
	{
		// The scanned understory atlas is much darker than the canopy.
		// Lift its shadows while keeping the little red buds subdued.
		pigment = sqrt(pigment) * vec3(0.91, 1.13, 0.93);
		pigment.r = min(pigment.r, 0.46);
	}
	ALBEDO = pigment * plant_color;
	ROUGHNESS = 0.92;
	BACKLIGHT = ALBEDO * 0.25;
}
