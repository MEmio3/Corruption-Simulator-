// File: godot_client/shaders/underwater_overlay.gdshader
// Purpose: Smooth full-screen underwater atmosphere + post-surfacing wet lens sheen
//          driven dynamically by first_person_test_controller.gd when diving in river/ponds.

shader_type canvas_item;

uniform sampler2D screen_texture : hint_screen_texture, filter_linear_mipmap;
uniform float submerge_amount : hint_range(0.0, 1.0) = 0.0;
uniform float wet_lens_amount : hint_range(0.0, 1.0) = 0.0;
uniform float water_depth_meters : hint_range(0.0, 6.0) = 0.5;
uniform vec3 shallow_tint : source_color = vec3(0.14, 0.52, 0.50);
uniform vec3 deep_tint : source_color = vec3(0.04, 0.22, 0.28);

void fragment()
{
	vec2 uv = SCREEN_UV;
	float sub = clamp(submerge_amount, 0.0, 1.0);
	float wet = clamp(wet_lens_amount, 0.0, 1.0);

	if (sub <= 0.001 && wet <= 0.001)
	{
		COLOR = vec4(0.0, 0.0, 0.0, 0.0);
	}
	else
	{
		// Gentle organic liquid refraction wobble while underwater (soft & natural)
		vec2 wave_offset = vec2(
			sin((uv.y * 15.0) + (TIME * 2.4)) * 0.0042,
			cos((uv.x * 13.0) + (TIME * 1.9)) * 0.0032
		) * sub;

		// Subtle downward water-film runoff shimmer right after breaking the surface
		float drip_wave = sin((uv.x * 42.0) + sin(uv.y * 11.0 - TIME * 4.5)) * cos((uv.y * 28.0) - (TIME * 5.2));
		vec2 wet_offset = vec2(drip_wave * 0.0022, abs(drip_wave) * 0.0035) * wet * (1.0 - sub);

		vec2 sample_uv = clamp(uv + wave_offset + wet_offset, vec2(0.002), vec2(0.998));
		vec3 scene_rgb = texture(screen_texture, sample_uv).rgb;

		// Depth-driven jade-teal color absorption
		float depth_t = clamp(water_depth_meters / 3.2, 0.0, 1.0);
		vec3 water_tint = mix(shallow_tint, deep_tint, depth_t);

		// Shimmering overhead caustic rays near top of view while underwater
		float ray_a = sin((uv.x * 24.0) + (TIME * 1.7) + (uv.y * 5.0));
		float ray_b = cos((uv.x * 38.0) - (TIME * 1.3) + (uv.y * 7.5));
		float caustic_rays = pow(clamp((ray_a * 0.5 + 0.5) * (ray_b * 0.5 + 0.5), 0.0, 1.0), 2.4);
		float top_mask = smoothstep(0.68, 0.02, uv.y);

		// Peripheral aquatic vignette
		vec2 centered = (uv - vec2(0.5)) * vec2(1.35, 1.15);
		float vignette = smoothstep(0.28, 0.96, length(centered));

		vec3 underwater_rgb = mix(scene_rgb * vec3(0.62, 0.94, 0.88), water_tint, 0.34 + (depth_t * 0.22));
		underwater_rgb += vec3(0.55, 0.92, 0.82) * caustic_rays * top_mask * 0.14;
		underwater_rgb *= (1.0 - (vignette * 0.28));

		// Subtle bright watery rim sheen when surfacing
		vec3 wet_rgb = scene_rgb + (vec3(0.75, 0.92, 0.94) * max(0.0, drip_wave) * 0.06 * wet);

		vec3 final_rgb = mix(wet_rgb, underwater_rgb, sub);
		float final_alpha = clamp(max(sub, wet * 0.45), 0.0, 1.0);
		COLOR = vec4(clamp(final_rgb, 0.0, 1.0), final_alpha);
	}
}
