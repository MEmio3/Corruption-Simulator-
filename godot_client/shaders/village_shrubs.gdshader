// File: godot_client/shaders/village_shrubs.gdshader
// Purpose: Shade the village's low shrubs. The leaf clusters and the woody
// stems share one opaque draw, with the material marked in the red channel.
shader_type spatial;
render_mode cull_disabled, diffuse_lambert, specular_disabled;

uniform sampler2D leaves : source_color, filter_linear_mipmap;
varying vec3 plant_color;
varying float distance_weight;


// Darken the base, lift sunlit tips and keep the wind in step with the meadow.
void vertex()
{
	vec3 base = MODEL_MATRIX[3].xyz;
	vec3 world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float top = clamp(VERTEX.y / 1.10, 0.0, 1.0);
	// The reduced stems start 16 cm above the lowest leaf. Seat them
	// just below the soil without lowering the top of the shrub.
	VERTEX.y -= 0.19 * (1.0 - smoothstep(0.16, 0.58, VERTEX.y));
	float seed = fract(sin(dot(base.xz, vec2(16.12, 42.97))) * 108.16);
	float distance_to_eye = distance(base, MAIN_CAM_INV_VIEW_MATRIX[3].xyz);
	distance_weight = smoothstep(5.0, 29.0, distance_to_eye);
	float breeze = sin(dot(world.xz, vec2(0.714, 0.482)) - 2.021 * TIME);
	vec3 sway = vec3(0.83, 0.0, 0.56) * (0.032 * breeze * top * top * (1.0 - distance_weight));
	VERTEX += transpose(mat3(MODEL_MATRIX)) * sway;
	VERTEX *= 1.0 - smoothstep(53.0, 79.0, distance_to_eye);

	vec3 up = normalize(vec3(VERTEX.x, 0.42 + VERTEX.y * 0.28, VERTEX.z));
	NORMAL = normalize(mix(NORMAL, up, 0.70));
	vec3 shade = mix(vec3(0.44, 0.65, 0.60), vec3(0.93, 0.84, 0.51), seed);
	plant_color = shade * mix(0.34, 1.14, smoothstep(0.05, 0.96, top));
}


// Keep the twigs solid. Ease the leaf cutoff as the mip level increases.
void fragment()
{
	vec3 pigment = vec3(0.15, 0.081, 0.043);
	if (COLOR.r > 0.5)
	{
		vec4 leaf = texture(leaves, UV);
		if (leaf.a < mix(0.40, 0.23, distance_weight))
		{
			discard;
		}
		pigment = leaf.rgb;
	}
	if (!FRONT_FACING)
	{
		NORMAL = -NORMAL;
	}
	ALBEDO = pigment * plant_color;
	ROUGHNESS = 0.92;
	BACKLIGHT = ALBEDO * 0.25;
}
