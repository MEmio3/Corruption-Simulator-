# File: godot_client/scripts/bake_tree_distances.gd
# Add smaller index lists to the existing imported trees. All levels share
# the original model's vertices, UVs, materials, pivot and wind animation.
# Run from godot_client with Godot --headless --script res://scripts/bake_tree_distances.gd.
extends SceneTree

const SOURCE_SHADER = preload("res://shaders/village_hero_tree.gdshader")
const SOLID_SHADER = preload("res://shaders/village_tree_solid.gdshader")
const LEAF_SHADER = preload("res://shaders/village_tree_leaves.gdshader")
const MODELS : Array = [
	"coconut_palm_a_hero_lod0", "betel_palm_hero_lod0",
	"broadleaf_a", "broadleaf_b", "broadleaf_c", "broadleaf_d",
	"bamboo_a", "bamboo_b"
]


# Update the game meshes only. Keep the source glTF files untouched.
func _initialize():
	var rebuild : bool = "--rebuild" in OS.get_cmdline_user_args()
	for species in MODELS:
		var path : String = "res://meshes/trees/" + species + ".res"
		var original : ArrayMesh = load(path)
		if original == null:
			quit(1)
			return
		var changed : bool = assign_tree_shaders(original)
		var optimized : ArrayMesh = original
		if rebuild or not has_distance_levels(original):
			optimized = with_distance_indices(original)
		elif not changed:
			continue
		if optimized == null or ResourceSaver.save(optimized, path, ResourceSaver.FLAG_COMPRESS) != OK:
			push_error("Could not save distance levels for " + species)
			quit(1)
			return
	quit()


# Only leaf cards test transparent pixels. Use the solid shader for bark
# and modelled fronds, keeping their colour, height and normal maps.
static func assign_tree_shaders(mesh : ArrayMesh) -> bool:
	var changed : bool = false
	for surface in range(mesh.get_surface_count()):
		var material : ShaderMaterial = mesh.surface_get_material(surface)
		if material.shader != SOURCE_SHADER:
			continue
		material = material.duplicate()
		if material.get_shader_parameter("use_alpha_scissor"):
			material.shader = LEAF_SHADER
		else:
			material.shader = SOLID_SHADER
		mesh.surface_set_material(surface, material)
		changed = true
	return changed


# Keep existing levels when changing only the shader. Unpacking and packing
# the normals again can change the triangles chosen at a distance.
static func has_distance_levels(mesh : ArrayMesh) -> bool:
	for surface in mesh.get("_surfaces"):
		if surface.has("lods") and not surface.lods.is_empty():
			return true
	return false


# Keep the source vertices and assign one or more smaller sets of triangles.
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
		var levels : Dictionary = {}
		if material.shader == LEAF_SHADER and not material.get_shader_parameter("separate_leaf_mask"):
			levels = leaf_levels(arrays)
		if levels.is_empty():
			var foliage : bool = material.get_shader_parameter("is_foliage")
			levels = branch_levels(importer, surface, arrays, foliage)
		var count : int = arrays[Mesh.ARRAY_INDEX].size() / 3
		near_count += count
		if not levels.is_empty():
			count = levels.values().back().size() / 3
		distant_count += count
		result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, [], levels)
		result.surface_set_material(surface, material)
		result.surface_set_name(surface, original.surface_get_name(surface))
	if result.get_aabb() != original.get_aabb() or near_count <= distant_count:
		push_error("Unexpected change to the imported tree.")
		return null
	print(original.resource_path, " near ", near_count, " distant ", distant_count, " triangles.")
	return result


# Keep the trunk connected and reject reductions that remove too much bark
# or strip the individual fronds away from the top of a palm.
static func branch_levels(importer : ImporterMesh, surface : int, arrays : Array, foliage : bool) -> Dictionary:
	var vertices : PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var original_area : float = surface_area(vertices, arrays[Mesh.ARRAY_INDEX])
	var selected_count : int = arrays[Mesh.ARRAY_INDEX].size()
	var minimum_count : float = selected_count * 0.048
	if foliage:
		minimum_count = selected_count * 0.19
	var levels : Dictionary = {}
	for index in range(importer.get_surface_lod_count(surface)):
		var reduced : PackedInt32Array = importer.get_surface_lod_indices(surface, index)
		if reduced.size() < minimum_count or surface_area(vertices, reduced) < original_area * 0.75:
			break
		if reduced.size() >= selected_count:
			continue
		var threshold : float = 0.010 * pow(1.95, levels.size())
		if foliage:
			threshold = 0.031 * pow(2.4, levels.size())
		levels[threshold] = reduced
		selected_count = reduced.size()
	return levels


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


# Group both triangles of a leaf by the diagonal across its texture.
# Keep whole leaves on distant trees so the silhouette has no cut triangles.
static func leaf_levels(arrays : Array) -> Dictionary:
	var points : PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var indices : PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	var coordinates : PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
	var cards : Dictionary = {}
	var center : Vector3 = Vector3.ZERO
	for index in range(0, indices.size(), 3):
		var first : int = indices[index]
		var second : int = indices[index + 1]
		var last : int = indices[index + 2]
		if coordinates[first].distance_squared_to(coordinates[last]) > 1.95:
			second = last
		elif coordinates[second].distance_squared_to(coordinates[last]) > 1.95:
			first = last
		elif coordinates[first].distance_squared_to(coordinates[second]) < 1.95:
			# A different model may use an atlas or curved leaves.
			return {}
		var middle : Vector3 = (points[first] + points[second]) * 0.5
		if not cards.has(middle):
			center += middle
			cards[middle] = []
		cards[middle].append(index)
	center /= float(cards.size())

	var levels : Dictionary = {}
	var width : float = sqrt(surface_area(points, indices) / float(cards.size()))
	var previous : int = indices.size()
	# Double the cell size at each level so a discarded leaf stays gone.
	for distance_threshold in [0.064, 0.128, 0.256]:
		var cells : Dictionary = {}
		var spacing : float = width * distance_threshold * 3.0
		# Retain an outer leaf in each cell to preserve the silhouette.
		for middle in cards:
			var cell : Vector3i = Vector3i((middle / spacing).floor())
			if not cells.has(cell) or center.distance_squared_to(middle) > center.distance_squared_to(cells[cell]):
				cells[cell] = middle

		var reduced : PackedInt32Array = PackedInt32Array()
		for middle in cells.values():
			for offset in cards[middle]:
				reduced.append(indices[offset])
				reduced.append(indices[offset + 1])
				reduced.append(indices[offset + 2])
		if reduced.size() < previous * 0.88:
			levels[distance_threshold] = reduced
			previous = reduced.size()
	return levels
