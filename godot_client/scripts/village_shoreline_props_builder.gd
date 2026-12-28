# File: godot_client/scripts/village_shoreline_props_builder.gd
# Purpose: Generates 3 sculpted river-worn boulder/cobble ArrayMesh variants + 1 crossed
#          3-card curved riverside reed/Kashful clump ArrayMesh during headless scene bake,
#          saves compact binary .res meshes & editable .tres PBR materials, and attaches
#          the @tool village_shoreline_props_loader.gd for live GPU MultiMesh rendering!

extends RefCounted
class_name VillageShorelinePropsBuilder

const SHORELINE_MESH_DIR : String = "res://meshes/shoreline"
const SHORELINE_ROCK_MATERIAL_PATH : String = "res://materials/village_river_rock_material.tres"
const SHORELINE_REED_MATERIAL_PATH : String = "res://materials/village_reeds_material.tres"


# Helper to load imported Texture2D cleanly or fallback to disk ImageTexture during Pass 1
func load_shore_texture(resource_path : String, is_normal_map : bool) -> Texture2D:
	if ResourceLoader.exists(resource_path):
		return load(resource_path)
	var abs_path : String = ProjectSettings.globalize_path(resource_path)
	if FileAccess.file_exists(abs_path):
		var loaded_image : Image = Image.load_from_file(abs_path)
		if loaded_image != null:
			loaded_image.generate_mipmaps(is_normal_map)
			return ImageTexture.create_from_image(loaded_image)
	return null


# Procedurally sculpt one natural river-tumbled stone / boulder ArrayMesh with flat bottom
# so stones rest naturally embedded in Ganges pebbles & mud (never floating spheres!)
func build_sculpted_river_stone_mesh(variant_seed : int) -> ArrayMesh:
	var surface_tool : SurfaceTool = SurfaceTool.new()
	surface_tool.begin(Mesh.PRIMITIVE_TRIANGLES)

	var ring_count : int = 10
	var sector_count : int = 16
	var phase_a : float = float(variant_seed) * 2.17 + 0.65
	var phase_b : float = float(variant_seed) * 3.41 + 1.20

	var grid_vertices : Array = []
	var grid_uvs : Array = []

	for ring_idx in range(ring_count + 1):
		var v_frac : float = float(ring_idx) / float(ring_count)
		var phi : float = v_frac * PI
		var sin_phi : float = sin(phi)
		var cos_phi : float = cos(phi)

		for sec_idx in range(sector_count + 1):
			var u_frac : float = float(sec_idx) / float(sector_count)
			var theta : float = u_frac * TAU

			var unit_x : float = sin_phi * cos(theta)
			var unit_y : float = cos_phi
			var unit_z : float = sin_phi * sin(theta)

			# Multi-frequency organic river-worn rock displacement (water-smoothed facets & flats!)
			var noise_primary : float = sin((unit_x * 2.6) + phase_a) * cos((unit_z * 2.4) - phase_b) * 0.16
			var noise_secondary : float = sin((unit_y * 3.8) + (unit_x * 3.1) + phase_b) * 0.10
			var noise_ridge : float = cos((unit_z * 4.5) - (unit_y * 3.2) + phase_a) * 0.06
			var radius : float = 0.85 + noise_primary + noise_secondary + noise_ridge

			var px : float = unit_x * radius
			var py : float = unit_y * radius
			var pz : float = unit_z * radius

			# Flatten the underside naturally so half-buried cobbles sit firmly on the riverbank!
			if py < -0.18:
				py = -0.18 + ((py + 0.18) * 0.35)
			# Shift base near Y = 0 so instance transforms plant cleanly into the shore
			py = py + 0.42

			grid_vertices.append(Vector3(px, py, pz))
			grid_uvs.append(Vector2(u_frac * 1.5, v_frac * 1.5))

	var stride : int = sector_count + 1
	for ring_idx in range(ring_count):
		for sec_idx in range(sector_count):
			var i00 : int = (ring_idx * stride) + sec_idx
			var i10 : int = i00 + 1
			var i01 : int = ((ring_idx + 1) * stride) + sec_idx
			var i11 : int = i01 + 1

			# Outward-facing Godot 4 CW winding so rock normals point cleanly outward into sunlight!
			surface_tool.set_uv(grid_uvs[i00])
			surface_tool.add_vertex(grid_vertices[i00])
			surface_tool.set_uv(grid_uvs[i01])
			surface_tool.add_vertex(grid_vertices[i01])
			surface_tool.set_uv(grid_uvs[i10])
			surface_tool.add_vertex(grid_vertices[i10])

			surface_tool.set_uv(grid_uvs[i10])
			surface_tool.add_vertex(grid_vertices[i10])
			surface_tool.set_uv(grid_uvs[i01])
			surface_tool.add_vertex(grid_vertices[i01])
			surface_tool.set_uv(grid_uvs[i11])
			surface_tool.add_vertex(grid_vertices[i11])

	surface_tool.index()
	surface_tool.generate_normals()
	surface_tool.generate_tangents()
	return surface_tool.commit()


# Build a lush 3-card intersecting curved riverside reed/Kashful plume clump ArrayMesh
# Uses 4 vertical height segments per card so wind curves stalks gracefully instead of bending stiffly!
func build_riverside_reed_clump_mesh() -> ArrayMesh:
	var surface_tool : SurfaceTool = SurfaceTool.new()
	surface_tool.begin(Mesh.PRIMITIVE_TRIANGLES)

	var card_angles_deg : Array = [0.0, 58.0, 118.0]
	var card_heights : Array = [1.72, 1.48, 1.60]
	var card_widths : Array = [1.36, 1.24, 1.30]
	var vertical_segments : int = 4

	for card_idx in range(card_angles_deg.size()):
		var angle_rad : float = deg_to_rad(float(card_angles_deg[card_idx]))
		var half_w : float = float(card_widths[card_idx]) * 0.5
		var total_h : float = float(card_heights[card_idx])
		var axis_x : Vector3 = Vector3(cos(angle_rad), 0.0, sin(angle_rad))
		var arch_dir : Vector3 = Vector3(-sin(angle_rad), 0.0, cos(angle_rad))

		for seg_idx in range(vertical_segments):
			var t0 : float = float(seg_idx) / float(vertical_segments)
			var t1 : float = float(seg_idx + 1) / float(vertical_segments)

			var y0 : float = t0 * total_h
			var y1 : float = t1 * total_h
			# Natural outward plume lean near the feathery top
			var arch0 : float = (t0 * t0) * 0.14
			var arch1 : float = (t1 * t1) * 0.14

			var p_bl : Vector3 = (-axis_x * half_w) + (arch_dir * arch0) + Vector3(0.0, y0, 0.0)
			var p_br : Vector3 = (axis_x * half_w) + (arch_dir * arch0) + Vector3(0.0, y0, 0.0)
			var p_tl : Vector3 = (-axis_x * half_w) + (arch_dir * arch1) + Vector3(0.0, y1, 0.0)
			var p_tr : Vector3 = (axis_x * half_w) + (arch_dir * arch1) + Vector3(0.0, y1, 0.0)

			var uv_v0 : float = 1.0 - t0
			var uv_v1 : float = 1.0 - t1

			surface_tool.set_normal(Vector3.UP)
			surface_tool.set_uv(Vector2(0.0, uv_v0))
			surface_tool.add_vertex(p_bl)
			surface_tool.set_normal(Vector3.UP)
			surface_tool.set_uv(Vector2(1.0, uv_v0))
			surface_tool.add_vertex(p_br)
			surface_tool.set_normal(Vector3.UP)
			surface_tool.set_uv(Vector2(0.0, uv_v1))
			surface_tool.add_vertex(p_tl)

			surface_tool.set_normal(Vector3.UP)
			surface_tool.set_uv(Vector2(1.0, uv_v0))
			surface_tool.add_vertex(p_br)
			surface_tool.set_normal(Vector3.UP)
			surface_tool.set_uv(Vector2(1.0, uv_v1))
			surface_tool.add_vertex(p_tr)
			surface_tool.set_normal(Vector3.UP)
			surface_tool.set_uv(Vector2(0.0, uv_v1))
			surface_tool.add_vertex(p_tl)

	surface_tool.generate_tangents()
	return surface_tool.commit()


# Bake shoreline stone & reed meshes + materials and attach live @tool GPU MultiMesh loader
func build_village_shoreline_props(parent_node : Node3D) -> Node3D:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(SHORELINE_MESH_DIR))

	# 1. Save 3 sculpted river stone variants as compact binary .res meshes
	for variant_idx in range(3):
		var rock_mesh : ArrayMesh = build_sculpted_river_stone_mesh(variant_idx)
		ResourceSaver.save(rock_mesh, SHORELINE_MESH_DIR + "/river_stone_variant_" + str(variant_idx) + ".res")

	# 2. Save curved 3-card riverside reed clump as compact binary .res mesh
	var reed_clump_mesh : ArrayMesh = build_riverside_reed_clump_mesh()
	ResourceSaver.save(reed_clump_mesh, SHORELINE_MESH_DIR + "/riverside_reed_clump.res")

	# 3. Save editable wet/mossy river stone ShaderMaterial (Poly Haven dark_rock 1K PBR!)
	var rock_material : ShaderMaterial = ShaderMaterial.new()
	rock_material.shader = load("res://shaders/village_river_rock.gdshader")
	rock_material.set_shader_parameter("rock_albedo_map", load_shore_texture("res://textures/polyhaven/dark_rock/albedo.jpg", false))
	rock_material.set_shader_parameter("rock_normal_map", load_shore_texture("res://textures/polyhaven/dark_rock/normal.png", true))
	rock_material.set_shader_parameter("rock_roughness_map", load_shore_texture("res://textures/polyhaven/dark_rock/roughness.png", false))
	rock_material.set_shader_parameter("rock_ao_map", load_shore_texture("res://textures/polyhaven/dark_rock/ao.png", false))
	rock_material.set_shader_parameter("river_water_level_y", -0.72)
	ResourceSaver.save(rock_material, SHORELINE_ROCK_MATERIAL_PATH)

	# 4. Save editable swaying riverside reeds ShaderMaterial (photo-scanned T_Grass_Reeds!)
	var reed_material : ShaderMaterial = ShaderMaterial.new()
	reed_material.shader = load("res://shaders/village_reeds.gdshader")
	reed_material.set_shader_parameter("reed_albedo_texture", load_shore_texture("res://textures/grass_packs/T_Grass_Reeds_D.png", false))
	reed_material.set_shader_parameter("reed_normal_texture", load_shore_texture("res://textures/grass_packs/T_Grass_Reeds_N.png", true))
	ResourceSaver.save(reed_material, SHORELINE_REED_MATERIAL_PATH)

	var shoreline_root : Node3D = Node3D.new()
	shoreline_root.name = "VillageShorelineReedsAndStones"
	shoreline_root.set_script(load("res://scripts/village_shoreline_props_loader.gd"))
	parent_node.add_child(shoreline_root)

	print("  - Shoreline Reeds & Wet River Stones System Baked:")
	print("      3 sculpted river boulder variants + curved 3-card Kashful reed clump saved.")
	return shoreline_root
