# File: godot_client/scripts/village_paving_section.gd
# Keep placements in the scene as ordinary floats. A headless map bake has
# no graphics buffer to read back. Upload each complete section just once.
@tool
extends MultiMeshInstance3D

const FLOATS_PER_BLOCK : int = 16
@export_storage var block_mesh : ArrayMesh
@export_storage var placements : PackedFloat32Array


# Fill the buffer in one operation when the village or editor opens.
func _ready():
	if block_mesh == null or placements.is_empty() or placements.size() % FLOATS_PER_BLOCK != 0:
		push_error("Incomplete road section. Run bake_village_road.gd.")
		return
	var batch : MultiMesh = MultiMesh.new()
	batch.transform_format = MultiMesh.TRANSFORM_3D
	batch.use_custom_data = true
	batch.mesh = block_mesh
	batch.instance_count = placements.size() / FLOATS_PER_BLOCK
	batch.buffer = placements
	multimesh = batch
