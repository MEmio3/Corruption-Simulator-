// File: godot_client/shaders/village_distant_groves.gdshader
// One filtered texture for all eight views of the village woods.
shader_type spatial;
render_mode cull_disabled, diffuse_lambert, specular_disabled;

uniform sampler2D groves : source_color, filter_linear_mipmap, repeat_disable;

// The photographed branches already have directional shading. Use the
// same upward light on each bank and let normal depth fog separate them.
void fragment()
{
	vec4 wood = texture(groves, UV);
	if (wood.a < 0.35)
	{
		discard;
	}
	NORMAL = VIEW_MATRIX[1].xyz;
	float crown = 1.0 - fract(UV.y * 4.0);
	ALBEDO = wood.rgb * vec3(0.42, 0.46, 0.48) * mix(0.58, 1.08, smoothstep(0.05, 0.64, crown));
	ROUGHNESS = 1.0;
}
