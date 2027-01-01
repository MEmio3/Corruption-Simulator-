// File: godot_client/shaders/village_tree_solid.gdshader
// Trunks and modelled palm fronds are solid. Depth and shadow passes
// can skip sampling textures when the shader has no alpha test.
shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;

#include "res://shaders/village_tree_surface.gdshaderinc"
