# File: godot_client/scripts/bake_tree_distances.gd
# Add smaller index lists to the existing imported trees. All levels share
# the original model's vertices, UVs, materials, pivot and wind animation.
# Run from godot_client with Godot --headless --script res://scripts/bake_tree_distances.gd.
extends SceneTree

const MODELS : Array = [
	"coconut_palm_a_hero_lod0", "betel_palm_hero_lod0",
	"broadleaf_a", "broadleaf_b", "bamboo_a", "bamboo_b"
]


# Update the game meshes only. Keep the source glTF files untouched.
func _initialize():
	for species in MODELS:
		var path : String = "res://meshes/trees/" + species + ".res"
		var original : ArrayMesh = load(path)
		if original == null:
			quit(1)
			return
		var optimized : ArrayMesh = with_distance_indices(original)
		if optimized == null or ResourceSaver.save(optimized, path, ResourceSaver.FLAG_COMPRESS) != OK:
			push_error("Could not save distance levels for " + species)
			quit(1)
			return
	quit()


# Ask Godot for reductions of each existing surface. Reject levels which
# strip too much of a crown away or leave just a few bare stalks.
static func with_distance_indices(original : ArrayMesh) -> ArrayMesh:
	var importer : ImporterMesh = ImporterMesh.new()
	for surface in range(original.get_surface_count()):
		importer.add_surface(Mesh.PRIMITIVE_TRIANGLES, original.surface_get_arrays(surface))
	importer.generate_lods(60.0, 25.0, [])
	var result : ArrayMesh = ArrayMesh.new()
	var near_count : int = 0
	var distant_count : int = 0
	for surface in range(original.get_surface_count()):
		var arrays : Array = original.surface_get_arrays(surface)
		var material : ShaderMaterial = original.surface_get_material(surface)
		var foliage : bool = material.get_shader_parameter("is_foliage")
		var original_count : int = arrays[Mesh.ARRAY_INDEX].size()
		var vertices : PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var original_area : float = surface_area(vertices, arrays[Mesh.ARRAY_INDEX])
		var selected_count : int = original_count
		var levels : Dictionary = {}
		for index in range(importer.get_surface_lod_count(surface)):
			var reduced : PackedInt32Array = importer.get_surface_lod_indices(surface, index)
			var minimum : float = 0.048
			if foliage:
				minimum = 0.19
			if reduced.size() < minimum * original_count or surface_area(vertices, reduced) < original_area * 0.75:
				break
			if reduced.size() >= selected_count:
				continue
			# Increase the error threshold geometrically so twigs and trunks
			# simplify before the outline of the leaves at the same distance.
			var threshold : float = 0.010 * pow(1.95, levels.size())
			if foliage:
				threshold = 0.031 * pow(2.4, levels.size())
			levels[threshold] = reduced
			selected_count = reduced.size()
		near_count += original_count / 3
		distant_count += selected_count / 3
		result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, [], levels)
		result.surface_set_material(surface, material)
		result.surface_set_name(surface, original.surface_get_name(surface))
	if result.get_aabb() != original.get_aabb() or near_count <= distant_count:
		push_error("Unexpected change to the imported tree.")
		return null
	print(original.resource_path, " near ", near_count, " distant ", distant_count, " triangles.")
	return result


# A low triangle count alone can leave the canopy floating. Reject a level
# if it loses a quarter of the original bark or leaf surface.
static func surface_area(vertices : PackedVector3Array, indices : PackedInt32Array) -> float:
	var total : float = 0.0
	for index in range(0, indices.size(), 3):
		var corner : Vector3 = vertices[indices[index]]
		var first : Vector3 = vertices[indices[index + 1]] - corner
		var second : Vector3 = vertices[indices[index + 2]] - corner
		total += first.cross(second).length() * 0.5
	return total
