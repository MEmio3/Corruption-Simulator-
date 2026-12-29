// File: godot_client/shaders/pressbooth_woven_canvas.gdshader
// Purpose: Double-sided heavy woven cotton duck canvas canopy shader for B23 Reporter Press Booth.
//          Renders sun-bleached dusty cream cotton on the exterior roof & valance faces,
//          warm shaded translucent backlit cotton on the interior ceiling underside via FRONT_FACING,
//          soft cloth grazing rim sheen, and woven warp/weft normal relief.

shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;

uniform sampler2D canvas_albedo_texture : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D canvas_roughness_texture : hint_roughness_r, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D canvas_normal_texture : hint_normal, filter_linear_mipmap_anisotropic, repeat_disable;

uniform vec3 interior_underside_tint : source_color = vec3(0.84, 0.78, 0.69);
uniform float canvas_normal_strength : hint_range(0.0, 2.0) = 0.36;
uniform float cloth_sheen_amount : hint_range(0.0, 0.35) = 0.12;
uniform vec3 cloth_sheen_color : source_color = vec3(0.95, 0.92, 0.85);
uniform float subsurface_warm_transmit : hint_range(0.0, 0.6) = 0.22;


void fragment() {
	vec2 clamped_uv = clamp(UV, vec2(0.002), vec2(0.998));
	vec3 exterior_albedo = texture(canvas_albedo_texture, clamped_uv).rgb;
	float base_roughness = texture(canvas_roughness_texture, clamped_uv).r;

	// Grazing soft cotton fuzz sheen so woven canvas never looks flat plastic
	float view_facing = clamp(abs(dot(VIEW, NORMAL)), 0.0, 1.0);
	float grazing_factor = pow(1.0 - view_facing, 3.0);
	vec3 surface_albedo = FRONT_FACING ? exterior_albedo : (exterior_albedo * interior_underside_tint);
	surface_albedo = mix(surface_albedo, cloth_sheen_color, grazing_factor * cloth_sheen_amount);

	// Gently damp weave normal relief at steep grazing angles to prevent moire aliasing
	float anti_moire_normal_depth = canvas_normal_strength * mix(0.35, 1.0, view_facing);

	ALBEDO = surface_albedo;
	METALLIC = 0.0;
	ROUGHNESS = clamp(base_roughness, 0.85, 0.98);
	SPECULAR = 0.16;
	BACKLIGHT = exterior_albedo * subsurface_warm_transmit;
	NORMAL_MAP = texture(canvas_normal_texture, clamped_uv).rgb;
	NORMAL_MAP_DEPTH = anti_moire_normal_depth;
}
