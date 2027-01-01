// File: godot_client/shaders/village_hero_tree.gdshader
// The source catalog may use solid branches and cutout leaves in one model.
// The distance bake gives each type its own shader in the playable map.
shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;

#define TREE_LEAF_CUTOUT
uniform sampler2D leaf_mask : filter_linear_mipmap;
uniform bool separate_leaf_mask = false;
uniform bool use_alpha_scissor = false;
uniform float alpha_scissor_threshold = 0.45;

#include "res://shaders/village_tree_surface.gdshaderinc"
