// File: godot_client/shaders/village_distant_lane.gdshader
// Beyond the player boundary, use a single strip for each continuation.
shader_type spatial;
render_mode cull_back, diffuse_lambert, specular_disabled;

uniform sampler2D soil : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D cement : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
varying vec2 field_position;

// Keep the grain fixed in the world as the lane bends.
void vertex()
{
	field_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
}

// Match the stagger and grey of the real pavers at the join. Filter out
// the joints before they become small enough to shimmer in motion.
void fragment()
{
	vec3 dirt = texture(soil, field_position / 3.55).rgb * vec3(0.62, 0.70, 0.79);
	float edge = abs(UV.x);
	float row = UV.y / 0.18;
	vec2 block = vec2(UV.x * 13.0 + mod(floor(row), 2.0) * 0.5, row);
	vec2 joint = abs(fract(block + 0.5) - 0.5);
	float shade = smoothstep(0.0, 0.06, min(joint.x, joint.y));
	float seed = fract(dot(floor(block), vec2(0.653, 0.371)));
	float detail = 1.0 - smoothstep(8.0, 26.0, UV.y);
	vec3 grain = texture(cement, field_position / 0.79).rgb;
	vec3 concrete = grain * mix(vec3(0.80, 1.00, 1.28), vec3(1.04, 1.11, 1.22), seed);
	concrete *= mix(1.0, (0.81 + seed * 0.42) * mix(0.36, 1.0, shade), detail);
	concrete = mix(concrete, vec3(0.28, 0.191, 0.104), 0.24 * smoothstep(0.55, 1.0, edge));
	ALBEDO = mix(dirt, concrete, COLOR.r * (1.0 - smoothstep(0.97, 1.04, edge)));
	ROUGHNESS = 0.88;
}
