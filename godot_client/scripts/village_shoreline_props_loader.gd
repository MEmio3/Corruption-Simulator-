# File: godot_client/scripts/village_shoreline_props_loader.gd
# Purpose: Live @tool GPU-instanced loader for all 1,033 clustered riverside reed/Kashful
#          clumps and 723 sculpted wet & mossy riverbank boulders across Village River
#          and the 4 natural village ponds. Groups instances cleanly by spatial sectors!

@tool
extends Node3D

const SHORELINE_LAYOUT_PATH : String = "res://data/shoreline_props_layout.json"
const REED_MESH_PATH : String = "res://meshes/shoreline/riverside_reed_clump.res"
const REED_MATERIAL_PATH : String = "res://materials/village_reeds_material.tres"
const ROCK_MATERIAL_PATH : String = "res://materials/village_river_rock_material.tres"

const WORLD_X_MIN : float = -190.0
const CHUNK_WIDTH_X : float = 64.0
const CHUNK_COLS : int = 6

@export var preview_in_editor : bool = false:
	set(value):
		preview_in_editor = value
		if Engine.is_editor_hint() and is_inside_tree():
			clear_existing_shoreline_children()
			if preview_in_editor:
				load_and_populate_shoreline_props()


# Rebuild GPU MultiMesh chunks cleanly in live gameplay (and optionally in Editor)
func _ready():
	clear_existing_shoreline_children()
	if Engine.is_editor_hint() and not preview_in_editor:
		return
	load_and_populate_shoreline_props()


func clear_existing_shoreline_children():
	if get_child_count() > 0:
		for child_idx in range(get_child_count() - 1, -1, -1):
			var stale_child : Node = get_child(child_idx)
			stale_child.queue_free()


# Read shoreline_props_layout.json and upload reed & wet river stone transforms to GPU
func load_and_populate_shoreline_props():
	if FileAccess.file_exists(SHORELINE_LAYOUT_PATH) == false:
		return

	var layout_file : FileAccess = FileAccess.open(SHORELINE_LAYOUT_PATH, FileAccess.READ)
	var layout_text : String = layout_file.get_as_text()
	layout_file.close()

	var parsed_data : Variant = JSON.parse_string(layout_text)
	if typeof(parsed_data) != TYPE_DICTIONARY:
		return

	var layout_dict : Dictionary = parsed_data
	populate_riverside_reeds(layout_dict.get("reeds", []))
	populate_riverbank_stones(layout_dict.get("stones", []))


# Populate clustered riverside reeds in 6 east-west river sectors
func populate_riverside_reeds(reeds_list : Array):
	if reeds_list.is_empty():
		return

	var reed_mesh : Mesh = load(REED_MESH_PATH)
	var reed_material : Material = load(REED_MATERIAL_PATH)
	if reed_mesh == null or reed_material == null:
		return

	var reeds_folder : Node3D = Node3D.new()
	reeds_folder.name = "RiversideReedBeds"
	add_child(reeds_folder)

	var buckets_by_col : Dictionary = {}
	for reed_idx in range(reeds_list.size()):
		var item : Dictionary = reeds_list[reed_idx]
		var world_x : float = float(item["x"])
		var col_idx : int = clamp(int(floor((world_x - WORLD_X_MIN) / CHUNK_WIDTH_X)), 0, CHUNK_COLS - 1)
		if buckets_by_col.has(col_idx) == false:
			buckets_by_col[col_idx] = []
		buckets_by_col[col_idx].append(item)

	for col_key in buckets_by_col.keys():
		var col_items : Array = buckets_by_col[col_key]
		if col_items.is_empty():
			continue

		var sum_x : float = 0.0
		var sum_z : float = 0.0
		for i in range(col_items.size()):
			sum_x = sum_x + float(col_items[i]["x"])
			sum_z = sum_z + float(col_items[i]["z"])
		var center_x : float = sum_x / float(col_items.size())
		var center_z : float = sum_z / float(col_items.size())

		var multi_mesh : MultiMesh = MultiMesh.new()
		multi_mesh.transform_format = MultiMesh.TRANSFORM_3D
		multi_mesh.mesh = reed_mesh
		multi_mesh.instance_count = col_items.size()

		for i in range(col_items.size()):
			var item : Dictionary = col_items[i]
			var scale_val : float = float(item["scale"])
			var yaw_rad : float = deg_to_rad(float(item["yaw_deg"]))
			var local_pos : Vector3 = Vector3(float(item["x"]) - center_x, float(item["y"]), float(item["z"]) - center_z)
			var reed_basis : Basis = Basis(Vector3.UP, yaw_rad).scaled(Vector3(scale_val, scale_val, scale_val))
			multi_mesh.set_instance_transform(i, Transform3D(reed_basis, local_pos))

		var mmi : MultiMeshInstance3D = MultiMeshInstance3D.new()
		mmi.name = "Reeds_Sector_" + str(col_key)
		mmi.position = Vector3(center_x, 0.0, center_z)
		mmi.multimesh = multi_mesh
		mmi.material_override = reed_material
		mmi.visibility_range_end = 132.0
		mmi.extra_cull_margin = 3.0
		mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		reeds_folder.add_child(mmi)


# Populate 3 sculpted wet riverbank stone variants across 6 east-west sectors
func populate_riverbank_stones(stones_list : Array):
	if stones_list.is_empty():
		return

	var rock_material : Material = load(ROCK_MATERIAL_PATH)
	if rock_material == null:
		return

	var variant_meshes : Array = [
		load("res://meshes/shoreline/river_stone_variant_0.res"),
		load("res://meshes/shoreline/river_stone_variant_1.res"),
		load("res://meshes/shoreline/river_stone_variant_2.res")
	]

	var stones_folder : Node3D = Node3D.new()
	stones_folder.name = "RiverbankWetStones"
	add_child(stones_folder)

	var buckets : Dictionary = {}
	for stone_idx in range(stones_list.size()):
		var item : Dictionary = stones_list[stone_idx]
		var world_x : float = float(item["x"])
		var col_idx : int = clamp(int(floor((world_x - WORLD_X_MIN) / CHUNK_WIDTH_X)), 0, CHUNK_COLS - 1)
		var variant_id : int = clamp(int(item.get("variant", 0)), 0, 2)
		var bucket_key : String = str(variant_id) + "_" + str(col_idx)
		if buckets.has(bucket_key) == false:
			buckets[bucket_key] = {"variant": variant_id, "items": []}
		buckets[bucket_key]["items"].append(item)

	for bucket_key in buckets.keys():
		var bucket_entry : Dictionary = buckets[bucket_key]
		var variant_id : int = int(bucket_entry["variant"])
		var rock_mesh : Mesh = variant_meshes[variant_id]
		var stone_items : Array = bucket_entry["items"]
		if rock_mesh == null or stone_items.is_empty():
			continue

		var sum_x : float = 0.0
		var sum_z : float = 0.0
		for i in range(stone_items.size()):
			sum_x = sum_x + float(stone_items[i]["x"])
			sum_z = sum_z + float(stone_items[i]["z"])
		var center_x : float = sum_x / float(stone_items.size())
		var center_z : float = sum_z / float(stone_items.size())

		var multi_mesh : MultiMesh = MultiMesh.new()
		multi_mesh.transform_format = MultiMesh.TRANSFORM_3D
		multi_mesh.mesh = rock_mesh
		multi_mesh.instance_count = stone_items.size()

		for i in range(stone_items.size()):
			var item : Dictionary = stone_items[i]
			var yaw_rad : float = deg_to_rad(float(item["yaw_deg"]))
			var local_pos : Vector3 = Vector3(float(item["x"]) - center_x, float(item["y"]), float(item["z"]) - center_z)
			var rock_scale : Vector3 = Vector3(float(item["sx"]), float(item["sy"]), float(item["sz"]))
			var rock_basis : Basis = Basis(Vector3.UP, yaw_rad).scaled(rock_scale)
			multi_mesh.set_instance_transform(i, Transform3D(rock_basis, local_pos))

		var mmi : MultiMeshInstance3D = MultiMeshInstance3D.new()
		mmi.name = "RiverStones_" + bucket_key
		mmi.position = Vector3(center_x, 0.0, center_z)
		mmi.multimesh = multi_mesh
		mmi.material_override = rock_material
		mmi.visibility_range_end = 175.0
		mmi.extra_cull_margin = 3.0
		mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		stones_folder.add_child(mmi)
