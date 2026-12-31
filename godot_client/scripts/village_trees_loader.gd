# File: godot_client/scripts/village_trees_loader.gd
# Purpose: Live @tool GPU-instanced loader for all 1,149 high-detail village trees, palms,
#          banana plants, bamboo groves, and flowering shrubs across the village.
#          Uses tight 38m x 38m centroid-centered spatial chunks with 3-tier hardware LOD
#          switching (Hero AAA LOD0 close -> Mid LOD1 -> Lightweight Far LOD2),
#          double-sided close/mid shadows, and gameplay trunk capsule collisions!

@tool
extends Node3D

const TREE_CATALOG_PATH : String = "res://data/tree_species_catalog.json"
const TREE_LAYOUT_PATH : String = "res://data/village_trees_layout.json"
const HERO_TEXTURE_DIR : String = "res://textures/hero_trees"

# Whitelist of user-approved species currently active on the map (coconut palms only until new trees are approved)
const APPROVED_TREE_SPECIES : Array = [
	"coconut_palm_a",
	"coconut_palm_b"
]

# Tight 10x6 spatial chunks (~38m x 38m sectors) so Hero small-leaf LOD0 stays crisp out to 66m
# while trees behind or far from the camera are cleanly frustum-culled for low-end GPUs!
const WORLD_X_MIN : float = -190.0
const WORLD_Z_MIN : float = -115.0
const CHUNK_WIDTH_X : float = 38.0
const CHUNK_DEPTH_Z : float = 38.4
const CHUNK_COLS : int = 10
const CHUNK_ROWS : int = 6

# Generous crisp Hero LOD0 range (keeps fine realistic small leaves everywhere near the player while staying fast!)
const HERO_LOD0_END_DISTANCE : float = 52.0
const MID_LOD1_BEGIN_DISTANCE : float = 47.0
const MID_LOD1_END_DISTANCE : float = 125.0
const FAR_LOD2_BEGIN_DISTANCE : float = 118.0
const FAR_LOD2_END_DISTANCE : float = 265.0

# Understory shrub & banana distance limits
const BUSH_LOD0_END_DISTANCE : float = 42.0
const BUSH_LOD1_BEGIN_DISTANCE : float = 37.0
const BUSH_LOD1_END_DISTANCE : float = 95.0

@export var preview_in_editor : bool = false:
	set(value):
		preview_in_editor = value
		if Engine.is_editor_hint() and is_inside_tree():
			clear_existing_tree_children()
			if preview_in_editor:
				load_and_populate_village_trees()


# Build all chunked MultiMeshInstance3D tree layers cleanly in live gameplay (and optionally in Editor)
func _ready():
	clear_existing_tree_children()
	if Engine.is_editor_hint() and not preview_in_editor:
		return
	load_and_populate_village_trees()


func clear_existing_tree_children():
	if get_child_count() > 0:
		for child_idx in range(get_child_count() - 1, -1, -1):
			var stale_child : Node = get_child(child_idx)
			stale_child.queue_free()


# Read species catalog & tree placements JSON, then upload transforms directly to GPU MultiMeshes
func load_and_populate_village_trees():
	if FileAccess.file_exists(TREE_CATALOG_PATH) == false or FileAccess.file_exists(TREE_LAYOUT_PATH) == false:
		push_warning("Missing village tree catalog or layout JSON; re-run bake_village_map_scene.gd.")
		return

	var catalog_dict : Dictionary = read_json_dictionary(TREE_CATALOG_PATH)
	var layout_dict : Dictionary = read_json_dictionary(TREE_LAYOUT_PATH)
	var all_trees_list : Array = layout_dict.get("trees", [])
	if all_trees_list.is_empty():
		return

	# Organize raw placements by [species_id][chunk_key] -> Array of placement dicts
	var species_chunk_buckets : Dictionary = {}
	var trunk_collision_body : StaticBody3D = null
	if Engine.is_editor_hint() == false:
		trunk_collision_body = StaticBody3D.new()
		trunk_collision_body.name = "VillageTreeTrunkCollisions"
		add_child(trunk_collision_body)

	for tree_idx in range(all_trees_list.size()):
		var entry : Dictionary = all_trees_list[tree_idx]
		var species_id : String = str(entry["species"])
		if APPROVED_TREE_SPECIES.has(species_id) == false:
			continue
		if catalog_dict.has(species_id) == false:
			continue

		var world_x : float = float(entry["x"])
		var world_y : float = float(entry["y"])
		var world_z : float = float(entry["z"])
		var yaw_radians : float = deg_to_rad(float(entry["yaw_deg"]))
		var tree_scale : float = float(entry["scale"])

		var chunk_col : int = clamp(int(floor((world_x - WORLD_X_MIN) / CHUNK_WIDTH_X)), 0, CHUNK_COLS - 1)
		var chunk_row : int = clamp(int(floor((world_z - WORLD_Z_MIN) / CHUNK_DEPTH_Z)), 0, CHUNK_ROWS - 1)
		var chunk_key : String = str(chunk_col) + "_" + str(chunk_row)

		if species_chunk_buckets.has(species_id) == false:
			species_chunk_buckets[species_id] = {}
		if species_chunk_buckets[species_id].has(chunk_key) == false:
			species_chunk_buckets[species_id][chunk_key] = []

		species_chunk_buckets[species_id][chunk_key].append({
			"x": world_x,
			"y": world_y,
			"z": world_z,
			"yaw_rad": yaw_radians,
			"scale": tree_scale
		})

		# Add lightweight gameplay trunk capsule collider for solid trees (never on low bushes)
		if trunk_collision_body != null and species_id != "village_shrub" and species_id != "village_hibiscus":
			var species_meta : Dictionary = catalog_dict[species_id]
			var capsules_list : Array = species_meta.get("trunk_capsules", [])
			if capsules_list.size() > 0:
				var capsule_info : Dictionary = capsules_list[0]
				var clamped_radius : float = clamp(float(capsule_info["radius"]) * tree_scale, 0.22, 0.72)
				var capsule_shape : CapsuleShape3D = CapsuleShape3D.new()
				capsule_shape.radius = clamped_radius
				capsule_shape.height = 3.2
				var collision_node : CollisionShape3D = CollisionShape3D.new()
				collision_node.shape = capsule_shape
				collision_node.position = Vector3(world_x, world_y + 1.5, world_z)
				trunk_collision_body.add_child(collision_node)

	# Create GPU-instanced 3-tier LOD MultiMeshInstance3D nodes per species & tight chunk
	var species_keys : Array = species_chunk_buckets.keys()
	for species_index in range(species_keys.size()):
		var species_id : String = str(species_keys[species_index])
		var species_meta : Dictionary = catalog_dict[species_id]
		var lods_array : Array = species_meta.get("lods", [])
		if lods_array.is_empty():
			continue

		var is_small_shrub : bool = (
			species_id == "village_shrub"
			or species_id == "village_hibiscus"
			or species_id == "banana_plant"
		)

		var species_folder : Node3D = Node3D.new()
		species_folder.name = "Species_" + species_id
		add_child(species_folder)

		# Preload shared meshes & materials for every LOD tier of this species once
		var loaded_lods : Array = []
		for lod_index in range(lods_array.size()):
			var parts_loaded : Array = []
			for part_entry in lods_array[lod_index]:
				var part_mesh : Mesh = load(str(part_entry["mesh_path"]))
				if part_mesh == null:
					continue

				var is_multi_surface : bool = bool(part_entry.get("is_multi_surface", false))
				if is_multi_surface:
					# Multi-surface hero glTF ArrayMesh uses its own per-surface materials
					rebind_hero_surface_textures_if_needed(part_mesh, part_entry.get("surface_bindings", []))
					parts_loaded.append({
						"name": str(part_entry["part_name"]),
						"mesh": part_mesh,
						"material": null,
						"is_multi_surface": true
					})
				else:
					var part_material : Material = load(str(part_entry["material_path"]))
					if part_material != null:
						rebind_baked_textures_if_needed(part_material, species_id, str(part_entry["part_name"]))
						parts_loaded.append({
							"name": str(part_entry["part_name"]),
							"mesh": part_mesh,
							"material": part_material,
							"is_multi_surface": false
						})
			if parts_loaded.is_empty() == false:
				loaded_lods.append(parts_loaded)

		var total_lod_count : int = loaded_lods.size()
		if total_lod_count == 0:
			continue

		var chunk_dict : Dictionary = species_chunk_buckets[species_id]
		var chunk_keys : Array = chunk_dict.keys()
		for chunk_index in range(chunk_keys.size()):
			var chunk_key : String = str(chunk_keys[chunk_index])
			var placements_list : Array = chunk_dict[chunk_key]
			if placements_list.is_empty():
				continue

			# Compute exact mean centroid of trees in this chunk for razor-accurate LOD switching
			var sum_x : float = 0.0
			var sum_z : float = 0.0
			for item_idx in range(placements_list.size()):
				sum_x = sum_x + float(placements_list[item_idx]["x"])
				sum_z = sum_z + float(placements_list[item_idx]["z"])
			var centroid_x : float = sum_x / float(placements_list.size())
			var centroid_z : float = sum_z / float(placements_list.size())

			var local_transforms : Array = []
			for item_idx in range(placements_list.size()):
				var placement : Dictionary = placements_list[item_idx]
				var local_origin : Vector3 = Vector3(
					float(placement["x"]) - centroid_x,
					float(placement["y"]),
					float(placement["z"]) - centroid_z
				)
				var scale_val : float = float(placement["scale"])
				var tree_basis : Basis = Basis(Vector3.UP, float(placement["yaw_rad"])).scaled(
					Vector3(scale_val, scale_val, scale_val)
				)
				local_transforms.append(Transform3D(tree_basis, local_origin))

			for lod_index in range(total_lod_count):
				# Skip far LOD2 for low understory bushes to keep village overview crisp & fast
				if is_small_shrub and lod_index >= 2:
					continue

				var parts_loaded : Array = loaded_lods[lod_index]
				for part_item in parts_loaded:
					var multi_mesh : MultiMesh = MultiMesh.new()
					multi_mesh.transform_format = MultiMesh.TRANSFORM_3D
					multi_mesh.mesh = part_item["mesh"]
					multi_mesh.instance_count = local_transforms.size()
					for inst_idx in range(local_transforms.size()):
						multi_mesh.set_instance_transform(inst_idx, local_transforms[inst_idx])

					var multi_mesh_instance : MultiMeshInstance3D = MultiMeshInstance3D.new()
					multi_mesh_instance.name = species_id + "_LOD" + str(lod_index) + "_" + str(part_item["name"]) + "_" + chunk_key
					multi_mesh_instance.position = Vector3(centroid_x, 0.0, centroid_z)
					multi_mesh_instance.multimesh = multi_mesh
					multi_mesh_instance.extra_cull_margin = 5.0

					# Only apply material_override for single-surface TreeGen parts;
					# multi-surface sculpted hero glTF meshes keep each surface's own bark/foliage/flower shader!
					if bool(part_item["is_multi_surface"]) == false:
						multi_mesh_instance.material_override = part_item["material"]

					configure_lod_visibility_and_shadows(multi_mesh_instance, lod_index, total_lod_count, is_small_shrub)
					species_folder.add_child(multi_mesh_instance)


# Assign clean hardware distance switching & shadow tiers for 1-LOD, 2-LOD, and 3-LOD species
func configure_lod_visibility_and_shadows(
	instance_node : MultiMeshInstance3D,
	lod_index : int,
	total_lod_count : int,
	is_small_shrub : bool
):
	if is_small_shrub:
		if total_lod_count >= 2:
			if lod_index == 0:
				instance_node.visibility_range_begin = 0.0
				instance_node.visibility_range_end = BUSH_LOD0_END_DISTANCE
				instance_node.visibility_range_end_margin = 3.0
				instance_node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
			else:
				instance_node.visibility_range_begin = BUSH_LOD1_BEGIN_DISTANCE
				instance_node.visibility_range_begin_margin = 3.0
				instance_node.visibility_range_end = BUSH_LOD1_END_DISTANCE
				instance_node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		else:
			instance_node.visibility_range_end = BUSH_LOD1_END_DISTANCE
			instance_node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		return

	if total_lod_count >= 3:
		if lod_index == 0:
			instance_node.visibility_range_begin = 0.0
			instance_node.visibility_range_end = HERO_LOD0_END_DISTANCE
			instance_node.visibility_range_end_margin = 3.5
			instance_node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		elif lod_index == 1:
			instance_node.visibility_range_begin = MID_LOD1_BEGIN_DISTANCE
			instance_node.visibility_range_begin_margin = 3.5
			instance_node.visibility_range_end = MID_LOD1_END_DISTANCE
			instance_node.visibility_range_end_margin = 4.5
			instance_node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		else:
			instance_node.visibility_range_begin = FAR_LOD2_BEGIN_DISTANCE
			instance_node.visibility_range_begin_margin = 4.5
			instance_node.visibility_range_end = FAR_LOD2_END_DISTANCE
			instance_node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	elif total_lod_count == 2:
		if lod_index == 0:
			instance_node.visibility_range_begin = 0.0
			instance_node.visibility_range_end = HERO_LOD0_END_DISTANCE
			instance_node.visibility_range_end_margin = 3.5
			instance_node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		else:
			instance_node.visibility_range_begin = MID_LOD1_BEGIN_DISTANCE
			instance_node.visibility_range_begin_margin = 3.5
			instance_node.visibility_range_end = FAR_LOD2_END_DISTANCE
			instance_node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	else:
		instance_node.visibility_range_end = FAR_LOD2_END_DISTANCE
		instance_node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON


# Ensure multi-surface hero tree materials always have valid imported PNG textures bound
func rebind_hero_surface_textures_if_needed(hero_mesh : Mesh, surface_bindings : Array):
	if not (hero_mesh is ArrayMesh):
		return
	for surf_idx in range(surface_bindings.size()):
		if surf_idx >= hero_mesh.get_surface_count():
			break
		var binding_info : Dictionary = surface_bindings[surf_idx]
		var mat_res : Material = hero_mesh.surface_get_material(surf_idx)
		if mat_res == null and str(binding_info.get("material_path", "")) != "":
			mat_res = load(str(binding_info["material_path"]))
			if mat_res != null:
				hero_mesh.surface_set_material(surf_idx, mat_res)
		if mat_res is ShaderMaterial:
			var shader_mat : ShaderMaterial = mat_res
			var albedo_file : String = str(binding_info.get("albedo_filename", ""))
			if albedo_file != "" and shader_mat.get_shader_parameter("albedo_map") == null:
				var tex_path : String = HERO_TEXTURE_DIR + "/" + albedo_file
				if ResourceLoader.exists(tex_path):
					shader_mat.set_shader_parameter("albedo_map", load(tex_path))
			var normal_file : String = str(binding_info.get("normal_filename", ""))
			if normal_file != "" and shader_mat.get_shader_parameter("normal_map") == null:
				var norm_path : String = HERO_TEXTURE_DIR + "/" + normal_file
				if ResourceLoader.exists(norm_path):
					shader_mat.set_shader_parameter("normal_map", load(norm_path))


# Ensure TreeGen ShaderMaterial textures point to imported PNGs cleanly on disk
func rebind_baked_textures_if_needed(material_resource : Material, species_id : String, part_name : String):
	if not (material_resource is ShaderMaterial):
		return
	var shader_mat : ShaderMaterial = material_resource
	if bool(shader_mat.get_shader_parameter("use_polyhaven_bark")):
		return
	var suffixes : Array = ["albedo", "normal", "orm"]
	var param_names : Array = ["albedo_map", "normal_map", "orm_map"]
	for map_idx in range(3):
		var current_texture : Variant = shader_mat.get_shader_parameter(param_names[map_idx])
		if current_texture == null:
			var png_path : String = "res://textures/treegen_baked/" + species_id + "_" + part_name + "_" + suffixes[map_idx] + ".png"
			if ResourceLoader.exists(png_path):
				shader_mat.set_shader_parameter(param_names[map_idx], load(png_path))
			else:
				var abs_path : String = ProjectSettings.globalize_path(png_path)
				if FileAccess.file_exists(abs_path):
					var fallback_image : Image = Image.load_from_file(abs_path)
					if fallback_image != null:
						fallback_image.generate_mipmaps(map_idx == 1)
						shader_mat.set_shader_parameter(param_names[map_idx], ImageTexture.create_from_image(fallback_image))


# Helper to parse JSON dictionary files safely
func read_json_dictionary(res_path : String) -> Dictionary:
	var file_handle : FileAccess = FileAccess.open(res_path, FileAccess.READ)
	if file_handle == null:
		return {}
	var text_data : String = file_handle.get_as_text()
	file_handle.close()
	var parsed : Variant = JSON.parse_string(text_data)
	if typeof(parsed) == TYPE_DICTIONARY:
		return parsed
	return {}
