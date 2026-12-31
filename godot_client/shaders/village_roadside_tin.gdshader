// File: godot_client/shaders/village_roadside_tin.gdshader
// Old roof sheets reused along the village road. Lighting follows the
// actual corrugations. Zinc, rust, jute and cane have different finishes.
shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;

uniform sampler2D roof : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D oxidized : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D bamboo : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D jute : source_color, filter_linear_mipmap, repeat_enable;

void fragment()
{
	vec3 paint = vec3(0.078, 0.064, 0.047);
	float roughness = 0.83;
	float metal = 0.0;
	float seed = COLOR.g;
	if (COLOR.r < 0.15)
	{
		// Offset the vertical streaks on adjacent sheets. A few replacement
		// panels still have their faded blue-green coating under the dirt.
		vec2 base = vec2(UV.x * 0.47 + seed * 2.19, UV.y * 0.97 + 0.02);
		vec3 zinc = texture(roof, base).rgb;
		vec3 stain = texture(oxidized, vec2(base.x + seed, base.y * 0.5)).rgb;
		float age = mix(0.04, 0.64, COLOR.a * COLOR.a);
		vec3 sheet = mix(zinc, stain, age);
		float rust = smoothstep(0.035, 0.16, sheet.r - sheet.b);
		vec3 coating = mix(vec3(0.98, 1.12, 1.19), vec3(0.36, 0.67, 0.72), smoothstep(0.62, 0.81, seed));
		paint = sheet * mix(coating, vec3(0.86, 0.86, 0.79), rust);
		paint *= mix(0.84, 1.24, fract(seed * 4.31));
		float soil = (1.0 - COLOR.b) * 0.64;
		paint = mix(paint, vec3(0.11, 0.065, 0.037), soil);
		metal = (1.0 - rust) * 0.26;
		roughness = mix(0.64, 0.94, rust);
	}
	else if (COLOR.r < 0.50)
	{
		paint = texture(bamboo, vec2(UV.x * 0.51 + seed, UV.y * 3.4 + seed)).rgb;
		paint *= vec3(0.61, 0.69, 0.81) * mix(0.69, 1.08, seed);
	}
	else if (COLOR.r < 0.84)
	{
		paint = texture(jute, UV * vec2(0.35, 9.0)).rgb * 1.18;
	}
	else
	{
		roughness = 0.56;
		metal = 0.50;
	}
	ALBEDO = paint * COLOR.b;
	ROUGHNESS = roughness;
	METALLIC = metal;
	SPECULAR = 0.29;
	AO = mix(0.76, 1.0, COLOR.b);
}
