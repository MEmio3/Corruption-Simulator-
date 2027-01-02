# File: godot_client/scripts/village_tree_batches.gd
# Purpose: Share a single copy of each artist mesh between the map and skyline.
# Godot selects an index buffer inside that mesh as its projected size changes.
@tool
extends RefCounted

const MODELS : Dictionary = {
	"coconut_palm_a": "coconut_palm_a_hero_lod0",
	"betel_palm": "betel_palm_hero_lod0",
	"broadleaf_a": "broadleaf_a",
	"broadleaf_b": "broadleaf_b",
	"broadleaf_c": "broadleaf_c",
	"broadleaf_d": "broadleaf_d",
	"hedgerow": "hedgerow",
	"bamboo_a": "bamboo_a",
	"bamboo_b": "bamboo_b"
}

var groups : Dictionary = {}
var tile_size : float = 42.0


# Group trees by model and neighbourhood. The GPU can skip whole groups
# outside the camera, without switching an entire bank of trees at once.
func add_tree(model : String, placement : Transform3D):
	# In the source pack palm B has the exact vertices of A scaled to 88%.
	# Share its geometry, material bindings and draw calls within each tile.
	if model == "coconut_palm_b":
		model = "coconut_palm_a"
		placement.basis = placement.basis.scaled(Vector3.ONE * 0.88)
	if not MODELS.has(model):
		push_error("Unknown village tree model " + model)
		return
	var position : Vector3 = placement.origin
	var width : float = tile_size
	if model == "hedgerow":
		width = 20.0
	var tile : Vector2i = Vector2i(floori(position.x / width), floori(position.z / width))
	if not groups.has(model):
		groups[model] = {}
	if not groups[model].has(tile):
		groups[model][tile] = []
	groups[model][tile].append(placement)


# Keep each group close to its origin for accurate shadow and distance tests.
func populate(parent : Node3D, horizon : bool) -> Array:
	var instances : Array = []
	for model in groups:
		var mesh : ArrayMesh = load("res://meshes/trees/" + MODELS[model] + ".res")
		for tile in groups[model]:
			var placements : Array = groups[model][tile]
			var center : Vector3 = Vector3.ZERO
			for placement in placements:
				center += placement.origin
			center /= float(placements.size())

			var batch : MultiMesh = MultiMesh.new()
			batch.transform_format = MultiMesh.TRANSFORM_3D
			batch.mesh = mesh
			batch.instance_count = placements.size()
			for index in range(placements.size()):
				var local : Transform3D = placements[index]
				local.origin -= center
				batch.set_instance_transform(index, local)

			var trees : MultiMeshInstance3D = MultiMeshInstance3D.new()
			trees.name = model + "_%d_%d" % [tile.x, tile.y]
			trees.position = center
			trees.multimesh = batch
			trees.extra_cull_margin = 0.5
			trees.visibility_range_end = 265.0
			trees.visibility_range_end_margin = 8.0
			if horizon:
				trees.lod_bias = 0.65
				trees.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				trees.visibility_range_end = 330.0
			elif model == "hedgerow":
				# A 20 m tile can extend 14 m beyond its centre. Keep it
				# visible until its last shrub has faded into the ground.
				# Shrubs already receive pre-baked directional shadows + plant_shade AO.
				trees.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				trees.visibility_range_end = 98.0
				trees.visibility_range_end_margin = 3.0
			parent.add_child(trees)
			instances.append(trees)
	return instances
