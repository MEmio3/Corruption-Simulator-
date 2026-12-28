# File: godot_client/scripts/village_trees_builder.gd
# Purpose: Hybrid high-detail Bangladeshi village forest baker run during headless scene bake:
#          1) Unpacks all 14 fruit-free TreeGen Studio (.treegen) species into compact
#             binary .res LOD meshes, baked leaf PNG maps, and binds REAL 1K photo-scanned
#             Poly Haven Bark PBR packs (Albedo + Normal + POM Height + Roughness + AO)
#             onto every tree trunk and branch!
#          2) Parses our 5 sculpted AAA local hero glTF 2.0 trees (Mango A, Mango B, Coconut,
#             Krishnachura A, Betel Palm) with zero hanging fruits/nuts, binding upgraded
#             high-relief normal maps, Frankot-Chellappa POM heightmaps, and cavity AO maps!
#          3) Writes res://data/tree_species_catalog.json and attaches village_trees_loader.gd.

extends RefCounted
class_name VillageTreesBuilder

const TREEGEN_SOURCE_DIR : String = "res://models/treegen_village"
const HERO_GLTF_SOURCE_DIR : String = "res://models/hero_trees"
const HERO_TEXTURE_DIR : String = "res://textures/hero_trees"
const POLYHAVEN_BARK_DIR : String = "res://textures/polyhaven_bark"
const BAKED_MESH_DIR : String = "res://meshes/trees"
const BAKED_TEXTURE_DIR : String = "res://textures/treegen_baked"
const BAKED_MATERIAL_DIR : String = "res://materials/trees"
const SPECIES_CATALOG_JSON_PATH : String = "res://data/tree_species_catalog.json"

# Mapping of signature village species to sculpted high-poly local hero glTF models (LOD0)
const HERO_GLTF_SPECIES_MAP : Dictionary = {
	"mango_large": {
		"gltf_filename": "Mango_A.gltf",
		"scale_adjust": 1.00,
		"canopy_center_height": 6.8
	},
	"mango_wide": {
		"gltf_filename": "Mango_B.gltf",
		"scale_adjust": 1.00,
		"canopy_center_height": 6.6
	},
	"coconut_palm_a": {
		"gltf_filename": "Coconut.gltf",
		"scale_adjust": 1.00,
		"canopy_center_height": 10.2
	},
	"coconut_palm_b": {
		"gltf_filename": "Coconut.gltf",
		"scale_adjust": 0.88,
		"canopy_center_height": 9.0
	},
	"krishnachura": {
		"gltf_filename": "Krishnachura_A.gltf",
		"scale_adjust": 1.06,
		"canopy_center_height": 6.8
	},
	"betel_palm": {
		"gltf_filename": "Betel.gltf",
		"scale_adjust": 1.00,
		"canopy_center_height": 9.2
	}
}

# Mapping of every TreeGen bark species to real photo-scanned 1K Poly Haven Bark PBR sets
const SPECIES_POLYHAVEN_BARK_MAP : Dictionary = {
	"indian_banyan": {
		"pack": "bark_brown_02",
		"uv_scale": 1.75,
		"tint": Vector3(0.96, 0.93, 0.88)
	},
	"jackfruit": {
		"pack": "bark_brown_02",
		"uv_scale": 1.65,
		"tint": Vector3(0.92, 0.88, 0.82)
	},
	"tamarind": {
		"pack": "bark_brown_02",
		"uv_scale": 1.80,
		"tint": Vector3(0.88, 0.85, 0.82)
	},
	"neem": {
		"pack": "jolcham_oak_bark_01",
		"uv_scale": 1.70,
		"tint": Vector3(0.94, 0.93, 0.87)
	},
	"mango_large": {
		"pack": "jolcham_oak_bark_01",
		"uv_scale": 1.65,
		"tint": Vector3(0.96, 0.94, 0.88)
	},
	"mango_wide": {
		"pack": "jolcham_oak_bark_01",
		"uv_scale": 1.65,
		"tint": Vector3(0.96, 0.94, 0.88)
	},
	"krishnachura": {
		"pack": "bark_platanus",
		"uv_scale": 1.55,
		"tint": Vector3(0.96, 0.94, 0.90)
	},
	"coconut_palm_a": {
		"pack": "palm_bark",
		"uv_scale": 1.80,
		"tint": Vector3(0.98, 0.95, 0.90)
	},
	"coconut_palm_b": {
		"pack": "palm_bark",
		"uv_scale": 1.80,
		"tint": Vector3(0.98, 0.95, 0.90)
	},
	"betel_palm": {
		"pack": "palm_bark",
		"uv_scale": 1.60,
		"tint": Vector3(1.04, 1.02, 0.96)
	},
	"village_hibiscus": {
		"pack": "jolcham_oak_bark_01",
		"uv_scale": 1.50,
		"tint": Vector3(0.95, 0.94, 0.88)
	}
}


# Read 32-bit float vertex bytes cleanly into Godot's PackedVector3Array or PackedVector2Array
func unpack_float32_vector_bytes(raw_bytes : PackedByteArray) -> PackedByteArray:
	if PackedVector3Array([Vector3.ZERO]).to_byte_array().size() == 12:
		return raw_bytes
	return PackedFloat64Array(Array(raw_bytes.to_float32_array())).to_byte_array()


# Load any texture cleanly via ResourceLoader when imported, else fallback to ImageTexture
func load_texture_resource_or_file(res_path : String, is_normal_map : bool) -> Texture2D:
	if ResourceLoader.exists(res_path):
		return load(res_path)
	var abs_path : String = ProjectSettings.globalize_path(res_path)
	if FileAccess.file_exists(abs_path):
		var loaded_img : Image = Image.load_from_file(abs_path)
		if loaded_img != null:
			loaded_img.generate_mipmaps(is_normal_map)
			return ImageTexture.create_from_image(loaded_img)
	return null


# Derive matching *_height.png / *_ao.png prefix from a hero albedo filename
func derive_hero_prefix_from_filename(albedo_filename : String) -> String:
	var stem : String = albedo_filename.get_basename()
	var known_suffixes : Array = ["_diff", "_D", "_Diff"]
	for suffix in known_suffixes:
		if stem.ends_with(suffix):
			return stem.trim_suffix(suffix)
	return stem


# Decode a single TreeGen mesh part (positions, normals, linear vertex colors, UVs, CUSTOM0 wind, indices)
func decode_treegen_part_mesh(binary_file : FileAccess, vertex_count : int, index_count : int) -> ArrayMesh:
	if vertex_count < 3 or index_count < 3 or (index_count % 3) != 0:
		return null

	var surface_arrays : Array = []
	surface_arrays.resize(Mesh.ARRAY_MAX)
	surface_arrays[Mesh.ARRAY_VERTEX] = unpack_float32_vector_bytes(binary_file.get_buffer(12 * vertex_count)).to_vector3_array()
	surface_arrays[Mesh.ARRAY_NORMAL] = unpack_float32_vector_bytes(binary_file.get_buffer(12 * vertex_count)).to_vector3_array()

	var color_floats : PackedFloat32Array = binary_file.get_buffer(12 * vertex_count).to_float32_array()
	var vertex_colors : PackedColorArray = PackedColorArray()
	vertex_colors.resize(vertex_count)
	for vertex_index in range(vertex_count):
		var color_base : int = vertex_index * 3
		vertex_colors[vertex_index] = Color(
			color_floats[color_base],
			color_floats[color_base + 1],
			color_floats[color_base + 2]
		)
	surface_arrays[Mesh.ARRAY_COLOR] = vertex_colors

	surface_arrays[Mesh.ARRAY_TEX_UV] = unpack_float32_vector_bytes(binary_file.get_buffer(8 * vertex_count)).to_vector2_array()
	var wind_rgba8_bytes : PackedByteArray = binary_file.get_buffer(4 * vertex_count)

	var triangle_indices : PackedInt32Array = binary_file.get_buffer(4 * index_count).to_int32_array()
	for triangle_base in range(0, index_count, 3):
		# Flip winding from Three.js CCW to Godot CW matching TreeGen's official Godot importer
		var swap_index : int = triangle_indices[triangle_base + 1]
		triangle_indices[triangle_base + 1] = triangle_indices[triangle_base + 2]
		triangle_indices[triangle_base + 2] = swap_index
	surface_arrays[Mesh.ARRAY_INDEX] = triangle_indices

	var surface_tool : SurfaceTool = SurfaceTool.new()
	surface_tool.create_from_arrays(surface_arrays, Mesh.PRIMITIVE_TRIANGLES)
	surface_tool.generate_tangents()
	surface_arrays[Mesh.ARRAY_TANGENT] = surface_tool.commit_to_arrays()[Mesh.ARRAY_TANGENT]
	surface_arrays[Mesh.ARRAY_CUSTOM0] = wind_rgba8_bytes

	var array_mesh : ArrayMesh = ArrayMesh.new()
	var custom_format_flags : int = Mesh.ARRAY_CUSTOM_RGBA8_UNORM << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT
	array_mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, surface_arrays, [], {}, custom_format_flags)
	return array_mesh


# Slice raw bytes for a single glTF accessor cleanly from its loaded binary buffer
func slice_gltf_accessor_bytes(gltf_json : Dictionary, binary_buffer : PackedByteArray, accessor_index : int) -> PackedByteArray:
	var accessors_list : Array = gltf_json["accessors"]
	var buffer_views_list : Array = gltf_json["bufferViews"]
	var accessor_dict : Dictionary = accessors_list[accessor_index]
	var buffer_view_index : int = int(accessor_dict["bufferView"])
	var buffer_view_dict : Dictionary = buffer_views_list[buffer_view_index]

	var view_offset : int = int(buffer_view_dict.get("byteOffset", 0))
	var accessor_offset : int = int(accessor_dict.get("byteOffset", 0))
	var start_byte : int = view_offset + accessor_offset
	var byte_length : int = int(buffer_view_dict["byteLength"]) - accessor_offset
	return binary_buffer.slice(start_byte, start_byte + byte_length)


# Parse one local sculpted hero glTF 2.0 tree into a multi-surface binary ArrayMesh (.res)
# with POM heightmaps, enhanced normal maps, cavity AO, and ZERO fruit/nut primitives!
func bake_hero_gltf_lod0(species_id : String, hero_config : Dictionary, hero_tree_shader : Shader) -> Dictionary:
	var gltf_filename : String = str(hero_config["gltf_filename"])
	var scale_adjust : float = float(hero_config["scale_adjust"])
	var canopy_center_height : float = float(hero_config["canopy_center_height"])

	var gltf_abs_path : String = ProjectSettings.globalize_path(HERO_GLTF_SOURCE_DIR + "/" + gltf_filename)
	if FileAccess.file_exists(gltf_abs_path) == false:
		push_warning("Hero glTF model not found: " + gltf_abs_path)
		return {}

	var gltf_file : FileAccess = FileAccess.open(gltf_abs_path, FileAccess.READ)
	var gltf_text : String = gltf_file.get_as_text()
	gltf_file.close()

	var parsed_gltf : Variant = JSON.parse_string(gltf_text)
	if typeof(parsed_gltf) != TYPE_DICTIONARY:
		push_warning("Could not parse glTF JSON: " + gltf_abs_path)
		return {}

	var gltf_json : Dictionary = parsed_gltf
	var buffers_list : Array = gltf_json["buffers"]
	var bin_uri : String = str(buffers_list[0]["uri"])
	var bin_abs_path : String = ProjectSettings.globalize_path(HERO_GLTF_SOURCE_DIR + "/" + bin_uri)
	if FileAccess.file_exists(bin_abs_path) == false:
		push_warning("Hero glTF binary buffer not found: " + bin_abs_path)
		return {}

	var bin_file : FileAccess = FileAccess.open(bin_abs_path, FileAccess.READ)
	var binary_buffer : PackedByteArray = bin_file.get_buffer(bin_file.get_length())
	bin_file.close()

	var images_list : Array = gltf_json.get("images", [])
	var textures_list : Array = gltf_json.get("textures", [])
	var materials_list : Array = gltf_json.get("materials", [])
	var accessors_list : Array = gltf_json["accessors"]
	var primitives_list : Array = gltf_json["meshes"][0]["primitives"]

	# Find full hero model height from vertex accessors for wind height normalization
	var max_hero_height : float = 10.0
	for primitive_entry in primitives_list:
		var pos_accessor_idx : int = int(primitive_entry["attributes"]["POSITION"])
		var pos_accessor : Dictionary = accessors_list[pos_accessor_idx]
		if pos_accessor.has("max"):
			var max_y_value : float = float(pos_accessor["max"][1]) * scale_adjust
			if max_y_value > max_hero_height:
				max_hero_height = max_y_value

	# Build editable ShaderMaterial .tres resources for each non-fruit glTF surface
	var built_materials_by_index : Dictionary = {}
	var skipped_fruit_indices : Dictionary = {}
	var surface_texture_bindings : Array = []

	for material_index in range(materials_list.size()):
		var mat_dict : Dictionary = materials_list[material_index]
		var mat_name : String = str(mat_dict.get("name", "Surface_" + str(material_index)))
		var mat_name_lower : String = mat_name.to_lower()

		# Strictly omit hanging fruit/nut clusters so every hero tree is pure clean bark & foliage
		if mat_name_lower.contains("fruit") or mat_name_lower.contains("nut"):
			skipped_fruit_indices[material_index] = true
			continue

		var is_flower_surface : bool = mat_name_lower.contains("flower")
		var is_foliage_surface : bool = (
			is_flower_surface
			or mat_name_lower.contains("foliage")
			or mat_name_lower.contains("frond")
			or mat_name_lower.contains("leaflet")
			or mat_name_lower.contains("rachis")
		)
		var is_palm_frond_surface : bool = (
			mat_name_lower.contains("frond")
			or mat_name_lower.contains("leaflet")
			or mat_name_lower.contains("rachis")
		)
		var alpha_mode : String = str(mat_dict.get("alphaMode", "OPAQUE"))
		var use_alpha_scissor : bool = (alpha_mode == "MASK")
		var alpha_cutoff : float = float(mat_dict.get("alphaCutoff", 0.44))

		var pbr_dict : Dictionary = mat_dict.get("pbrMetallicRoughness", {})
		var color_factor : Array = pbr_dict.get("baseColorFactor", [1.0, 1.0, 1.0, 1.0])
		var roughness_val : float = float(pbr_dict.get("roughnessFactor", 0.83))

		var albedo_filename : String = ""
		if pbr_dict.has("baseColorTexture"):
			var base_tex_idx : int = int(pbr_dict["baseColorTexture"]["index"])
			var base_img_idx : int = int(textures_list[base_tex_idx]["source"])
			var raw_uri : String = str(images_list[base_img_idx]["uri"])
			albedo_filename = raw_uri.get_file()

		var normal_filename : String = ""
		if mat_dict.has("normalTexture"):
			var norm_tex_idx : int = int(mat_dict["normalTexture"]["index"])
			var norm_img_idx : int = int(textures_list[norm_tex_idx]["source"])
			var raw_norm_uri : String = str(images_list[norm_img_idx]["uri"])
			normal_filename = raw_norm_uri.get_file()

		# Locate matching upgraded POM heightmap & cavity AO map for hero bark/branch/boot surfaces
		var height_filename : String = ""
		var ao_filename : String = ""
		if is_foliage_surface == false and albedo_filename != "":
			var hero_prefix : String = derive_hero_prefix_from_filename(albedo_filename)
			var candidate_height : String = hero_prefix + "_height.png"
			var candidate_ao : String = hero_prefix + "_ao.png"
			if FileAccess.file_exists(ProjectSettings.globalize_path(HERO_TEXTURE_DIR + "/" + candidate_height)):
				height_filename = candidate_height
			if FileAccess.file_exists(ProjectSettings.globalize_path(HERO_TEXTURE_DIR + "/" + candidate_ao)):
				ao_filename = candidate_ao

		var hero_material : ShaderMaterial = ShaderMaterial.new()
		hero_material.shader = hero_tree_shader
		hero_material.resource_name = species_id + "_hero_" + mat_name

		if albedo_filename != "":
			hero_material.set_shader_parameter("use_albedo_texture", true)
			var albedo_tex : Texture2D = load_texture_resource_or_file(HERO_TEXTURE_DIR + "/" + albedo_filename, false)
			if albedo_tex != null:
				hero_material.set_shader_parameter("albedo_map", albedo_tex)
		else:
			hero_material.set_shader_parameter("use_albedo_texture", false)

		if normal_filename != "":
			hero_material.set_shader_parameter("use_normal_texture", true)
			var normal_tex : Texture2D = load_texture_resource_or_file(HERO_TEXTURE_DIR + "/" + normal_filename, true)
			if normal_tex != null:
				hero_material.set_shader_parameter("normal_map", normal_tex)
			# Strong tactile normal depth: 1.65 on bark/branches/boots, 1.15 on veined leaves & palm fronds
			var boosted_normal_depth : float = 1.15 if is_foliage_surface else 1.65
			hero_material.set_shader_parameter("normal_strength", boosted_normal_depth)
		else:
			hero_material.set_shader_parameter("use_normal_texture", false)

		if height_filename != "":
			hero_material.set_shader_parameter("use_height_pom", true)
			hero_material.set_shader_parameter("pom_height_scale", 0.042)
			var height_tex : Texture2D = load_texture_resource_or_file(HERO_TEXTURE_DIR + "/" + height_filename, false)
			if height_tex != null:
				hero_material.set_shader_parameter("height_map", height_tex)
		else:
			hero_material.set_shader_parameter("use_height_pom", false)

		if ao_filename != "":
			hero_material.set_shader_parameter("use_ao_texture", true)
			var ao_tex : Texture2D = load_texture_resource_or_file(HERO_TEXTURE_DIR + "/" + ao_filename, false)
			if ao_tex != null:
				hero_material.set_shader_parameter("ao_map", ao_tex)
		else:
			hero_material.set_shader_parameter("use_ao_texture", false)

		hero_material.set_shader_parameter("use_alpha_scissor", use_alpha_scissor)
		hero_material.set_shader_parameter("alpha_scissor_threshold", alpha_cutoff)
		hero_material.set_shader_parameter("is_foliage", is_foliage_surface)
		hero_material.set_shader_parameter("is_flower", is_flower_surface)
		hero_material.set_shader_parameter(
			"base_color_tint",
			Vector4(
				float(color_factor[0]),
				float(color_factor[1]),
				float(color_factor[2]),
				float(color_factor[3])
			)
		)
		hero_material.set_shader_parameter("roughness_value", roughness_val)
		hero_material.set_shader_parameter("transmission_strength", 1.0)
		hero_material.set_shader_parameter("wind_speed", 0.95)
		hero_material.set_shader_parameter("tree_height", max_hero_height)
		hero_material.set_shader_parameter("canopy_center_height", canopy_center_height)
		hero_material.set_shader_parameter("wind_flow", Vector2(0.86, 0.51))

		if is_palm_frond_surface:
			hero_material.set_shader_parameter("canopy_normal_softness", 0.26)
			hero_material.set_shader_parameter("foliage_flutter_strength", 0.11)
			hero_material.set_shader_parameter("wind_sway_strength", 0.34)
		elif is_foliage_surface:
			hero_material.set_shader_parameter("canopy_normal_softness", 0.42)
			hero_material.set_shader_parameter("foliage_flutter_strength", 0.085)
			hero_material.set_shader_parameter("wind_sway_strength", 0.26)
		else:
			hero_material.set_shader_parameter("canopy_normal_softness", 0.0)
			hero_material.set_shader_parameter("foliage_flutter_strength", 0.0)
			hero_material.set_shader_parameter("wind_sway_strength", 0.26)

		var material_save_path : String = BAKED_MATERIAL_DIR + "/" + species_id + "_hero_surf" + str(material_index) + ".tres"
		ResourceSaver.save(hero_material, material_save_path)
		built_materials_by_index[material_index] = load(material_save_path)

	# Assemble all non-fruit glTF primitives into one clean multi-surface ArrayMesh
	var hero_array_mesh : ArrayMesh = ArrayMesh.new()
	var total_triangles : int = 0

	for prim_index in range(primitives_list.size()):
		var primitive_dict : Dictionary = primitives_list[prim_index]
		var mat_idx : int = int(primitive_dict.get("material", 0))
		if skipped_fruit_indices.has(mat_idx):
			continue

		var attributes_dict : Dictionary = primitive_dict["attributes"]
		var pos_accessor_idx : int = int(attributes_dict["POSITION"])
		var norm_accessor_idx : int = int(attributes_dict["NORMAL"])
		var uv_accessor_idx : int = int(attributes_dict["TEXCOORD_0"])
		var idx_accessor_idx : int = int(primitive_dict["indices"])

		var vertex_count : int = int(accessors_list[pos_accessor_idx]["count"])
		var index_count : int = int(accessors_list[idx_accessor_idx]["count"])
		var idx_component_type : int = int(accessors_list[idx_accessor_idx]["componentType"])

		var raw_positions : PackedVector3Array = unpack_float32_vector_bytes(
			slice_gltf_accessor_bytes(gltf_json, binary_buffer, pos_accessor_idx).slice(0, 12 * vertex_count)
		).to_vector3_array()

		if abs(scale_adjust - 1.0) > 0.0001:
			for v_i in range(raw_positions.size()):
				raw_positions[v_i] = raw_positions[v_i] * scale_adjust

		var raw_normals : PackedVector3Array = unpack_float32_vector_bytes(
			slice_gltf_accessor_bytes(gltf_json, binary_buffer, norm_accessor_idx).slice(0, 12 * vertex_count)
		).to_vector3_array()

		var raw_uvs : PackedVector2Array = unpack_float32_vector_bytes(
			slice_gltf_accessor_bytes(gltf_json, binary_buffer, uv_accessor_idx).slice(0, 8 * vertex_count)
		).to_vector2_array()

		var idx_bytes : PackedByteArray = slice_gltf_accessor_bytes(gltf_json, binary_buffer, idx_accessor_idx)
		var triangle_indices : PackedInt32Array = PackedInt32Array()
		triangle_indices.resize(index_count)

		if idx_component_type == 5123:
			for idx_pos in range(index_count):
				triangle_indices[idx_pos] = idx_bytes.decode_u16(idx_pos * 2)
		else:
			triangle_indices = idx_bytes.slice(0, 4 * index_count).to_int32_array()

		# Flip CCW glTF triangle winding to Godot CW front-face winding
		for tri_base in range(0, index_count, 3):
			var temp_idx : int = triangle_indices[tri_base + 1]
			triangle_indices[tri_base + 1] = triangle_indices[tri_base + 2]
			triangle_indices[tri_base + 2] = temp_idx

		var surface_arrays : Array = []
		surface_arrays.resize(Mesh.ARRAY_MAX)
		surface_arrays[Mesh.ARRAY_VERTEX] = raw_positions
		surface_arrays[Mesh.ARRAY_NORMAL] = raw_normals
		surface_arrays[Mesh.ARRAY_TEX_UV] = raw_uvs
		surface_arrays[Mesh.ARRAY_INDEX] = triangle_indices

		if attributes_dict.has("TANGENT"):
			var tan_accessor_idx : int = int(attributes_dict["TANGENT"])
			var tan_bytes : PackedByteArray = slice_gltf_accessor_bytes(gltf_json, binary_buffer, tan_accessor_idx).slice(0, 16 * vertex_count)
			surface_arrays[Mesh.ARRAY_TANGENT] = tan_bytes.to_float32_array()

		hero_array_mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, surface_arrays)
		var surface_slot : int = hero_array_mesh.get_surface_count() - 1
		if built_materials_by_index.has(mat_idx):
			hero_array_mesh.surface_set_material(surface_slot, built_materials_by_index[mat_idx])
			var mat_path : String = BAKED_MATERIAL_DIR + "/" + species_id + "_hero_surf" + str(mat_idx) + ".tres"
			surface_texture_bindings.append({"material_path": mat_path})
		total_triangles = total_triangles + int(index_count / 3)

	var hero_mesh_save_path : String = BAKED_MESH_DIR + "/" + species_id + "_hero_lod0.res"
	ResourceSaver.save(hero_array_mesh, hero_mesh_save_path)

	print("      + Sculpted Hero LOD0 [%s]: %s (%d tris, %d clean fruit-free surfaces, POM bark enabled)" % [species_id, gltf_filename, total_triangles, hero_array_mesh.get_surface_count()])
	return {
		"part_name": "hero_combined",
		"mesh_path": hero_mesh_save_path,
		"material_path": "",
		"is_leaf": true,
		"is_multi_surface": true,
		"surface_bindings": surface_texture_bindings
	}


# Unpack a single .treegen file into reusable binary .res LOD meshes, baked leaf maps,
# and real photo-scanned 1K Poly Haven Bark PBR materials with 8-layer POM!
func bake_single_treegen_species(species_id : String, treegen_res_path : String, foliage_shader : Shader, hero_tree_shader : Shader) -> Dictionary:
	var binary_file : FileAccess = FileAccess.open(treegen_res_path, FileAccess.READ)
	if binary_file == null:
		push_warning("Could not open .treegen file: " + treegen_res_path)
		return {}

	var magic_header : int = binary_file.get_32()
	if magic_header != 0x31454754:
		push_warning("Invalid .treegen magic header in: " + treegen_res_path)
		binary_file.close()
		return {}

	var header_byte_size : int = binary_file.get_32()
	var header_json_text : String = binary_file.get_buffer(header_byte_size).get_string_from_utf8()
	var header_dict : Variant = JSON.parse_string(header_json_text)
	if typeof(header_dict) != TYPE_DICTIONARY:
		binary_file.close()
		return {}

	var meta : Dictionary = header_dict
	var wind_info : Dictionary = meta["wind"]
	var recipe_info : Dictionary = meta["recipe"]
	var tree_height_meters : float = float(meta["height"])
	var material_paths_by_part : Dictionary = {}

	# 1. Extract baked leaf maps (saving fresh PNGs only if not already upgraded on pass 2)
	#    and bind real 1K photo-scanned Poly Haven Bark PBR + POM maps onto bark surfaces!
	var materials_list : Array = meta["materials"]
	for mat_entry in materials_list:
		var part_name : String = str(mat_entry["name"])
		var map_entries : Array = mat_entry["maps"]
		var map_suffixes : Array = ["albedo", "normal", "orm"]
		var param_names : Array = ["albedo_map", "normal_map", "orm_map"]
		var is_leaf_part : bool = (part_name == "leaf")

		var shader_mat : ShaderMaterial = ShaderMaterial.new()
		shader_mat.shader = foliage_shader
		shader_mat.resource_name = species_id + "_" + part_name

		# Always consume the 3 embedded texture buffers from the .treegen stream to advance file pointer!
		var extracted_images : Array = []
		for map_idx in range(3):
			var texture_width : int = int(map_entries[map_idx]["width"])
			var texture_height : int = int(map_entries[map_idx]["height"])
			var pixel_bytes : PackedByteArray = binary_file.get_buffer(texture_width * texture_height * 4)
			extracted_images.append(Image.create_from_data(texture_width, texture_height, false, Image.FORMAT_RGBA8, pixel_bytes))

		var bind_polyhaven_bark : bool = (is_leaf_part == false and SPECIES_POLYHAVEN_BARK_MAP.has(species_id))
		if bind_polyhaven_bark:
			var bark_spec : Dictionary = SPECIES_POLYHAVEN_BARK_MAP[species_id]
			var pack_dir : String = POLYHAVEN_BARK_DIR + "/" + str(bark_spec["pack"])
			shader_mat.set_shader_parameter("use_polyhaven_bark", true)
			shader_mat.set_shader_parameter("bark_uv_scale", float(bark_spec["uv_scale"]))
			shader_mat.set_shader_parameter("pom_height_scale", 0.044)
			shader_mat.set_shader_parameter("bark_tint_color", bark_spec["tint"])
			shader_mat.set_shader_parameter("albedo_map", load_texture_resource_or_file(pack_dir + "/albedo.jpg", false))
			shader_mat.set_shader_parameter("normal_map", load_texture_resource_or_file(pack_dir + "/normal.png", true))
			shader_mat.set_shader_parameter("bark_height_map", load_texture_resource_or_file(pack_dir + "/height.png", false))
			shader_mat.set_shader_parameter("bark_ao_map", load_texture_resource_or_file(pack_dir + "/ao.png", false))
			shader_mat.set_shader_parameter("bark_roughness_map", load_texture_resource_or_file(pack_dir + "/roughness.png", false))
		else:
			shader_mat.set_shader_parameter("use_polyhaven_bark", false)
			for map_idx in range(3):
				var png_res_path : String = BAKED_TEXTURE_DIR + "/" + species_id + "_" + part_name + "_" + map_suffixes[map_idx] + ".png"
				var abs_png_path : String = ProjectSettings.globalize_path(png_res_path)
				# Write baked PNG only when missing (preserves upgraded leaf-vein normal maps on Bake Pass 2!)
				if FileAccess.file_exists(abs_png_path) == false:
					extracted_images[map_idx].save_png(abs_png_path)
				var runtime_texture : Texture2D = load_texture_resource_or_file(png_res_path, map_idx == 1)
				shader_mat.set_shader_parameter(param_names[map_idx], runtime_texture)

		shader_mat.set_shader_parameter("leaf", is_leaf_part)
		shader_mat.set_shader_parameter("opacity", float(mat_entry.get("opacity", 1.0)))

		var underside_hex : String = str(recipe_info.get("underside", "#d8e6b0"))
		var underside_color : Color = Color.from_string(underside_hex, Color.WHITE).srgb_to_linear()
		var underside_mix : float = float(recipe_info.get("undersideMix", 0.25))
		shader_mat.set_shader_parameter("underside", Vector4(underside_color.r, underside_color.g, underside_color.b, underside_mix))
		shader_mat.set_shader_parameter("transmission", float(recipe_info.get("transmission", 1.0)))
		shader_mat.set_shader_parameter("tree_height", tree_height_meters)

		var canopy_center_height : float = tree_height_meters * 0.58
		var canopy_softness : float = 0.44
		if species_id == "banana_plant":
			canopy_softness = 0.22
			canopy_center_height = tree_height_meters * 0.45
		elif species_id == "village_bamboo":
			canopy_softness = 0.38
			canopy_center_height = tree_height_meters * 0.62
		elif species_id == "village_shrub" or species_id == "village_hibiscus":
			canopy_softness = 0.44
			canopy_center_height = tree_height_meters * 0.45

		shader_mat.set_shader_parameter("canopy_normal_softness", canopy_softness)
		shader_mat.set_shader_parameter("canopy_center_height", canopy_center_height)

		var wind_strength : float = float(wind_info.get("strength", 0.32))
		if bool(wind_info.get("rigid", false)):
			wind_strength = 0.0
		var motion_vector : Vector4 = Vector4(
			clamp(wind_strength, 0.16, 0.50),
			float(wind_info.get("speed", 0.95)),
			float(wind_info.get("flutter", 0.45)),
			float(wind_info.get("flutterHz", 2.4))
		)
		shader_mat.set_shader_parameter("motion", motion_vector)
		shader_mat.set_shader_parameter("wind_flow", Vector2(0.86, 0.51))

		var mat_save_path : String = BAKED_MATERIAL_DIR + "/" + species_id + "_" + part_name + ".tres"
		ResourceSaver.save(shader_mat, mat_save_path)
		material_paths_by_part[part_name] = mat_save_path

	# 2. Extract & save all TreeGen LOD binary .res meshes (LOD0, LOD1, and LOD2)
	var treegen_lods : Array = []
	var levels_list : Array = meta["levels"]
	for lod_idx in range(levels_list.size()):
		var level_dict : Dictionary = levels_list[lod_idx]
		var parts_out : Array = []
		for part_dict in level_dict["parts"]:
			var part_name : String = str(part_dict["name"])
			var vertex_count : int = int(part_dict["n"])
			var index_count : int = int(part_dict["i"])
			var decoded_mesh : ArrayMesh = decode_treegen_part_mesh(binary_file, vertex_count, index_count)
			if decoded_mesh == null:
				continue
			var mesh_save_path : String = BAKED_MESH_DIR + "/" + species_id + "_treegen_lod" + str(lod_idx) + "_" + part_name + ".res"
			ResourceSaver.save(decoded_mesh, mesh_save_path)
			parts_out.append({
				"part_name": part_name,
				"mesh_path": mesh_save_path,
				"material_path": material_paths_by_part.get(part_name, ""),
				"is_leaf": (part_name == "leaf"),
				"is_multi_surface": false
			})
		if parts_out.is_empty() == false:
			treegen_lods.append(parts_out)

	binary_file.close()

	# 3. For our 6 signature hero species, insert the sculpted AAA glTF mesh as LOD0
	var final_lods : Array = []
	var has_hero_gltf : bool = false
	if HERO_GLTF_SPECIES_MAP.has(species_id):
		var hero_part : Dictionary = bake_hero_gltf_lod0(species_id, HERO_GLTF_SPECIES_MAP[species_id], hero_tree_shader)
		if hero_part.is_empty() == false:
			final_lods.append([hero_part])
			has_hero_gltf = true
			for tg_lod in treegen_lods:
				if final_lods.size() < 3:
					final_lods.append(tg_lod)

	if has_hero_gltf == false:
		final_lods = treegen_lods

	# 4. Store lightweight primary trunk capsule collider dimensions
	var trunk_capsules : Array = []
	var raw_capsules : Array = meta.get("capsules", [])
	var max_capsule_count : int = min(2, raw_capsules.size())
	for capsule_idx in range(max_capsule_count):
		var capsule_entry : Dictionary = raw_capsules[capsule_idx]
		trunk_capsules.append({
			"start": capsule_entry["start"],
			"end": capsule_entry["end"],
			"radius": float(capsule_entry["radius"])
		})

	return {
		"species_id": species_id,
		"height_meters": tree_height_meters,
		"has_hero_gltf": has_hero_gltf,
		"lods": final_lods,
		"trunk_capsules": trunk_capsules
	}


# Bake all 14 fruit-free village species with photo-scanned 1K Poly Haven POM bark & veined leaf normals
func build_village_trees_system(parent_node : Node3D) -> Node3D:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(BAKED_MESH_DIR))
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(BAKED_TEXTURE_DIR))
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(BAKED_MATERIAL_DIR))

	var trees_root : Node3D = Node3D.new()
	trees_root.name = "VillageTreesAndFoliage"
	parent_node.add_child(trees_root)

	var foliage_shader : Shader = load("res://shaders/village_tree_foliage.gdshader")
	var hero_tree_shader : Shader = load("res://shaders/village_hero_tree.gdshader")

	var source_dir : DirAccess = DirAccess.open(TREEGEN_SOURCE_DIR)
	if source_dir == null:
		push_warning("TreeGen village directory not found: " + TREEGEN_SOURCE_DIR)
		return trees_root

	var catalog_dict : Dictionary = {}
	source_dir.list_dir_begin()
	var filename : String = source_dir.get_next()
	var species_baked_count : int = 0
	var hero_species_count : int = 0

	while filename != "":
		if source_dir.current_is_dir() == false and filename.ends_with(".treegen"):
			var species_id : String = filename.trim_suffix(".treegen")
			var full_res_path : String = TREEGEN_SOURCE_DIR + "/" + filename
			var baked_entry : Dictionary = bake_single_treegen_species(species_id, full_res_path, foliage_shader, hero_tree_shader)
			if baked_entry.is_empty() == false:
				catalog_dict[species_id] = baked_entry
				species_baked_count = species_baked_count + 1
				if bool(baked_entry.get("has_hero_gltf", false)):
					hero_species_count = hero_species_count + 1
		filename = source_dir.get_next()
	source_dir.list_dir_end()

	var catalog_file : FileAccess = FileAccess.open(SPECIES_CATALOG_JSON_PATH, FileAccess.WRITE)
	if catalog_file != null:
		catalog_file.store_string(JSON.stringify(catalog_dict, "\t"))
		catalog_file.close()

	trees_root.set_script(load("res://scripts/village_trees_loader.gd"))

	print("  - High-Detail Fruit-Free POM Village Forest System Baked:")
	print("      Total Species Unpacked: %d (%d sculpted Hero LOD0 + %d high-detail TreeGen game LODs)" % [species_baked_count, hero_species_count, species_baked_count - hero_species_count])
	print("      Bark Relief:            Real 1K Poly Haven PBR + 8-Layer Parallax Occlusion Mapping")
	print("      Catalog Saved:          " + SPECIES_CATALOG_JSON_PATH)
	return trees_root
