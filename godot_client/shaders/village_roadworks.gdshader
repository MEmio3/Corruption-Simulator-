// File: godot_client/shaders/village_roadworks.gdshader
// Reuse the village carpentry grain on the pallets and worn warning rails.
shader_type spatial;
render_mode cull_back, diffuse_burley, specular_schlick_ggx;

uniform sampler2D timber_texture : source_color, filter_linear_mipmap_anisotropic, repeat_enable;

// Scale the hazard stripe angle to the long face of the sawhorse.
void fragment()
{
	vec3 timber = texture(timber_texture, UV * vec2(1.8, 0.36) + COLOR.gb).rgb;
	float grain = clamp(dot(timber, vec3(1.5, 3.1, 0.82)), 0.06, 1.0);
	vec3 surface = timber * 0.87;
	if (COLOR.r > 0.75)
	{
		float band = sin((UV.x * 5.7 - UV.y * 0.59) * 6.283185);
		float soften = max(fwidth(band) * 0.55, 0.02);
		float stripe = smoothstep(-soften, soften, band);
		vec3 paint = mix(vec3(0.025, 0.024, 0.022), vec3(0.94, 0.54, 0.048), stripe);
		float weather = smoothstep(0.0, 0.22, grain + min(UV.y, 1.0 - UV.y) * 0.37);
		surface = mix(timber, paint * (0.51 + grain * 0.61), weather * 0.94);
	}
	else if (COLOR.r > 0.25)
	{
		surface = vec3(0.073, 0.066, 0.054);
	}
	ALBEDO = surface;
	ROUGHNESS = 0.83;
	SPECULAR = 0.19;
}
