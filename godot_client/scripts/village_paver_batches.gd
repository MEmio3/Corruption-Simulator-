# File: godot_client/scripts/village_paver_batches.gd
# Build the shared concrete block once. Each short stretch of road can then
# be culled or simplified independently, with no script on individual blocks.
extends RefCounted

const PavingSection = preload("res://scripts/village_paving_section.gd")
const BLOCK_LENGTH : float = 0.34
const BLOCK_WIDTH : float = 0.18
const BLOCK_HEIGHT : float = 0.08
const MATERIAL_PATH : String = "res://materials/village_concrete_pavers.tres"

var block_mesh : ArrayMesh
var placements : PackedFloat32Array = PackedFloat32Array()
var paved_count : int = 0


# An eight-sided outline clips the four corners by slightly different amounts.
# The pivot is at the walking surface. The lower rim sits down in the gravel.
func make_block_mesh() -> ArrayMesh:
	var outline : PackedVector2Array = PackedVector2Array([
		Vector2(-0.157, -0.090), Vector2(0.160, -0.090),
		Vector2(0.170, -0.081), Vector2(0.170, 0.076),
		Vector2(0.155, 0.090), Vector2(-0.162, 0.090),
		Vector2(-0.170, 0.081), Vector2(-0.170, -0.077)
	])
	var vertices : PackedVector3Array = PackedVector3Array()
	var normals : PackedVector3Array = PackedVector3Array()
	var coordinates : PackedVector2Array = PackedVector2Array()
	var indices : PackedInt32Array = PackedInt32Array()
	var half_size : Vector2 = Vector2(BLOCK_LENGTH, BLOCK_WIDTH) * 0.5

	# Separate the horizontal face, the sloping bevel and the upright sides
	# so a low sun picks out a worn lip without rounding the entire slab.
	for ring in range(5):
		for corner in range(outline.size()):
			var point : Vector2 = outline[corner]
			var direction : Vector2 = point.sign()
			var normal : Vector3 = Vector3.UP
			var y : float = 0.0
			if ring < 2:
				point -= direction * 0.005
			if ring >= 2:
				y = -0.006
			if ring == 4:
				y = -BLOCK_HEIGHT
			if ring > 0:
				var outward : Vector2 = ((point.abs() / half_size - Vector2.ONE * 0.90) * 10.0).max(Vector2.ZERO)
				outward = (outward * direction).normalized()
				normal = Vector3(outward.x, 0.0, outward.y)
				if ring <= 2:
					normal = (normal + Vector3.UP * 1.05).normalized()
			vertices.append(Vector3(point.x, y, point.y))
			normals.append(normal)
			coordinates.append(point / (half_size * 2.0) + Vector2.ONE * 0.5)
	for corner in range(1, 7):
		indices.append_array(PackedInt32Array([0, corner, corner + 1]))
	for first in [8, 24]:
		for corner in range(8):
			var a : int = first + corner
			var b : int = first + (corner + 1) % 8
			indices.append_array(PackedInt32Array([a, a + 8, b, b, a + 8, b + 8]))

	# Once the bevel is narrower than a pixel, four shared vertices suffice.
	var distant : PackedInt32Array = PackedInt32Array()
	for sign_x in [-1.0, 1.0]:
		for sign_z in [-1.0, 1.0]:
			vertices.append(Vector3(sign_x * half_size.x, 0.0, sign_z * half_size.y))
			normals.append(Vector3.UP)
			coordinates.append(Vector2(sign_x, sign_z) * 0.5 + Vector2.ONE * 0.5)
	distant.append_array(PackedInt32Array([40, 42, 41, 41, 42, 43]))
	var arrays : Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_TEX_UV] = coordinates
	arrays[Mesh.ARRAY_INDEX] = indices
	var mesh : ArrayMesh = ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, [], {0.015: distant})
	mesh.surface_set_material(0, load(MATERIAL_PATH))
	return mesh


# Godot stores three transform rows followed by four custom shader values.
func add_block(pose : Transform3D, finish : Color):
	var x : Vector3 = pose.basis.x
	var y : Vector3 = pose.basis.y
	var z : Vector3 = pose.basis.z
	placements.append_array(PackedFloat32Array([
		x.x, y.x, z.x, pose.origin.x, x.y, y.y, z.y, pose.origin.y,
		x.z, y.z, z.z, pose.origin.z, finish.r, finish.g, finish.b, finish.a
	]))


# One draw batch covers a stretch of paving, including any loose fragments.
# Stacked blocks at the works keep their vertical faces and cast shadows.
func finish_section(road : Node3D, is_stack : bool = false):
	if placements.is_empty():
		return
	if block_mesh == null:
		block_mesh = make_block_mesh()
	var paving : PavingSection = PavingSection.new()
	paving.name = "Paving_" + str(road.get_child_count())
	paving.block_mesh = block_mesh
	paving.placements = placements
	if is_stack:
		paving.name = "SpareBlocks_" + str(road.get_child_count())
		paving.lod_bias = 16.0
	else:
		paving.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		paving.visibility_range_end = 80.0
		paving.visibility_range_end_margin = 3.0
		paved_count += placements.size() / PavingSection.FLOATS_PER_BLOCK
	road.add_child(paving)
	paving.owner = road
	placements = PackedFloat32Array()
