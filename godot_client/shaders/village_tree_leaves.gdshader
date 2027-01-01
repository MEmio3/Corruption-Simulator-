// File: godot_client/shaders/village_tree_leaves.gdshader
// The imported crowns only need a colour map and, on bamboo, a separate mask.
// Keep the same sway and tint as the branches without sampling bark textures.
shader_type spatial;
render_mode cull_disabled, diffuse_lambert, specular_disabled;

uniform sampler2D albedo_map : source_color, filter_linear_mipmap;
uniform sampler2D leaf_mask : filter_linear_mipmap;
uniform bool separate_leaf_mask = false;
uniform float alpha_scissor_threshold = 0.34;
uniform vec4 base_color_tint = vec4(1.0);
uniform float transmission_strength = 1.0;

#include "res://shaders/village_tree_wind.gdshaderinc"


// Keep leaf tips visible as the texture gets smaller. The shaded undersides
// pick up a little warm light from the ground.
void fragment()
{
	vec4 texel = texture(albedo_map, UV);
	float alpha = texel.a;
	if (separate_leaf_mask)
	{
		alpha = texture(leaf_mask, UV).r;
	}
	float cutoff = alpha_scissor_threshold * mix(1.0, 0.76, smoothstep(14.0, 90.0, camera_distance_meters));
	if (alpha < cutoff)
	{
		discard;
	}
	vec3 tint = mix(vec3(0.92, 1.00, 0.93), vec3(1.06, 1.04, 0.89), instance_tint_seed);
	if (!FRONT_FACING)
	{
		NORMAL = -NORMAL;
		tint *= vec3(1.04, 1.06, 0.94);
	}
	ALBEDO = texel.rgb * tint * base_color_tint.rgb;
	NORMAL = normalize(mix(NORMAL, normalize(canopy_dome_normal_view), canopy_normal_softness));
	ROUGHNESS = 0.92;
	BACKLIGHT = ALBEDO * 0.34 * transmission_strength;
}
