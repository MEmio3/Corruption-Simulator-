# File: godot_client/scripts/village_terrain_and_roads.gd
# Purpose: Builds the sculpted 380m x 230m Village_Map_corruption terrain mesh, crisscross red brick
#          arterial road (with Godot 4 Deep POM), weathered concrete plazas, dirt collector
#          roads, seamless market/compound courtyards, and wide animated Village River + 5 ponds.

extends RefCounted
class_name VillageTerrainAndRoads

var terrain_grid_columns : int = 257
var terrain_grid_rows : int = 157
var world_x_min : float = -190.0
var world_x_max : float = 190.0
var world_z_min : float = -115.0
var world_z_max : float = 115.0
var river_water_level_y : float = -0.72
var pond_water_level_y : float = -0.58
var vip_pond_water_level_y : float = -0.45
var terrain_height_values : PackedFloat32Array = PackedFloat32Array()


# Load the sculpted heightfield binary and metadata JSON generated from the map blueprint
func load_terrain_height_data() -> bool:
	var metadata_file_path : String = "res://data/terrain_metadata.json"
	if FileAccess.file_exists(metadata_file_path) == false:
		push_error("Missing terrain metadata file: " + metadata_file_path)
		return false

	var metadata_file : FileAccess = FileAccess.open(metadata_file_path, FileAccess.READ)
	var metadata_text : String = metadata_file.get_as_text()
	metadata_file.close()

	var parsed_metadata : Variant = JSON.parse_string(metadata_text)
	if typeof(parsed_metadata) != TYPE_DICTIONARY:
		push_error("Failed to parse terrain_metadata.json")
		return false

	var metadata_dict : Dictionary = parsed_metadata
	terrain_grid_columns = int(metadata_dict["grid_columns"])
	terrain_grid_rows = int(metadata_dict["grid_rows"])
	world_x_min = float(metadata_dict["world_x_min"])
	world_x_max = float(metadata_dict["world_x_max"])
	world_z_min = float(metadata_dict["world_z_min"])
	world_z_max = float(metadata_dict["world_z_max"])
	river_water_level_y = float(metadata_dict["river_water_level_y"])
	pond_water_level_y = float(metadata_dict["pond_water_level_y"])
	vip_pond_water_level_y = float(metadata_dict["vip_pond_water_level_y"])

	var binary_file_path : String = "res://textures/map_generated/terrain_heights_f32.bin"
	if FileAccess.file_exists(binary_file_path) == false:
		push_error("Missing terrain height binary: " + binary_file_path)
		return false

	var binary_file : FileAccess = FileAccess.open(binary_file_path, FileAccess.READ)
	var raw_bytes : PackedByteArray = binary_file.get_buffer(binary_file.get_length())
	binary_file.close()

	terrain_height_values = raw_bytes.to_float32_array()
	return terrain_height_values.size() == (terrain_grid_columns * terrain_grid_rows)


# Bilinearly sample exact terrain elevation Y (meters) at any world (X, Z) position
func sample_terrain_height(world_x : float, world_z : float) -> float:
	if terrain_height_values.size() == 0:
		return 0.0

	var normalized_u : float = clamp((world_x - world_x_min) / (world_x_max - world_x_min), 0.0, 1.0)
	var normalized_v : float = clamp((world_z - world_z_min) / (world_z_max - world_z_min), 0.0, 1.0)

	var float_column : float = normalized_u * float(terrain_grid_columns - 1)
	var float_row : float = normalized_v * float(terrain_grid_rows - 1)

	var column_left : int = int(floor(float_column))
	var row_top : int = int(floor(float_row))
	var column_right : int = min(column_left + 1, terrain_grid_columns - 1)
	var row_bottom : int = min(row_top + 1, terrain_grid_rows - 1)

	var fraction_x : float = float_column - float(column_left)
	var fraction_z : float = float_row - float(row_top)

	var height_top_left : float = terrain_height_values[row_top * terrain_grid_columns + column_left]
	var height_top_right : float = terrain_height_values[row_top * terrain_grid_columns + column_right]
	var height_bottom_left : float = terrain_height_values[row_bottom * terrain_grid_columns + column_left]
	var height_bottom_right : float = terrain_height_values[row_bottom * terrain_grid_columns + column_right]

	var top_interpolated : float = lerp(height_top_left, height_top_right, fraction_x)
	var bottom_interpolated : float = lerp(height_bottom_left, height_bottom_right, fraction_x)
	return lerp(top_interpolated, bottom_interpolated, fraction_z)


# Helper to load imported Texture2D assets cleanly from res://
func load_texture_resource(resource_path : String) -> Texture2D:
	if ResourceLoader.exists(resource_path):
		var loaded_resource : Resource = load(resource_path)
		if loaded_resource is Texture2D:
			return loaded_resource

	var absolute_file_path : String = ProjectSettings.globalize_path(resource_path)
	if FileAccess.file_exists(absolute_file_path):
		var loaded_image : Image = Image.load_from_file(absolute_file_path)
		if loaded_image != null:
			loaded_image.generate_mipmaps()
			return ImageTexture.create_from_image(loaded_image)
	push_warning("Could not load texture: " + resource_path)
	return null


# Evaluate a smooth Catmull-Rom curve through road or water control points
func sample_catmull_rom_spline(control_points : Array, samples_per_segment : int, is_closed_loop : bool) -> Array:
	var vector_points : Array = []
	for i in range(control_points.size()):
		var raw_point : Array = control_points[i]
		vector_points.append(Vector2(float(raw_point[0]), float(raw_point[1])))

	var point_count : int = vector_points.size()
	if point_count < 3:
		return vector_points

	var extended_points : Array = []
	var segment_count : int = 0
	if is_closed_loop == true:
		extended_points.append(vector_points[point_count - 1])
		for i in range(point_count):
			extended_points.append(vector_points[i])
		extended_points.append(vector_points[0])
		extended_points.append(vector_points[1])
		segment_count = point_count
	else:
		var virtual_start : Vector2 = (vector_points[0] * 2.0) - vector_points[1]
		var virtual_end : Vector2 = (vector_points[point_count - 1] * 2.0) - vector_points[point_count - 2]
		extended_points.append(virtual_start)
		for i in range(point_count):
			extended_points.append(vector_points[i])
		extended_points.append(virtual_end)
		segment_count = point_count - 1

	var sampled_points : Array = []
	for segment_index in range(segment_count):
		var point_0 : Vector2 = extended_points[segment_index]
		var point_1 : Vector2 = extended_points[segment_index + 1]
		var point_2 : Vector2 = extended_points[segment_index + 2]
		var point_3 : Vector2 = extended_points[segment_index + 3]

		for step_index in range(samples_per_segment):
			var t : float = float(step_index) / float(samples_per_segment)
			var t_squared : float = t * t
			var t_cubed : float = t_squared * t
			var curve_position : Vector2 = 0.5 * (
				(2.0 * point_1)
				+ (-point_0 + point_2) * t
				+ (2.0 * point_0 - 5.0 * point_1 + 4.0 * point_2 - point_3) * t_squared
				+ (-point_0 + 3.0 * point_1 - 3.0 * point_2 + point_3) * t_cubed
			)
			sampled_points.append(curve_position)

	if is_closed_loop == false:
		sampled_points.append(vector_points[point_count - 1])

	return sampled_points


# Build the main sculpted 380m x 230m terrain MeshInstance3D with 4-biome PBR shader + collision
func build_sculpted_terrain_node(parent_node : Node3D) -> MeshInstance3D:
	var surface_tool : SurfaceTool = SurfaceTool.new()
	surface_tool.begin(Mesh.PRIMITIVE_TRIANGLES)

	var width_meters : float = world_x_max - world_x_min
	var depth_meters : float = world_z_max - world_z_min

	for row_index in range(terrain_grid_rows):
		var uv_v : float = float(row_index) / float(terrain_grid_rows - 1)
		var vertex_z : float = world_z_min + (uv_v * depth_meters)
		for column_index in range(terrain_grid_columns):
			var uv_u : float = float(column_index) / float(terrain_grid_columns - 1)
			var vertex_x : float = world_x_min + (uv_u * width_meters)
			var vertex_y : float = terrain_height_values[row_index * terrain_grid_columns + column_index]
			surface_tool.set_uv(Vector2(uv_u, uv_v))
			surface_tool.add_vertex(Vector3(vertex_x, vertex_y, vertex_z))

	for row_index in range(terrain_grid_rows - 1):
		for column_index in range(terrain_grid_columns - 1):
			var top_left_index : int = (row_index * terrain_grid_columns) + column_index
			var top_right_index : int = top_left_index + 1
			var bottom_left_index : int = top_left_index + terrain_grid_columns
			var bottom_right_index : int = bottom_left_index + 1

			surface_tool.add_index(top_left_index)
			surface_tool.add_index(top_right_index)
			surface_tool.add_index(bottom_left_index)

			surface_tool.add_index(top_right_index)
			surface_tool.add_index(bottom_right_index)
			surface_tool.add_index(bottom_left_index)

	surface_tool.generate_normals()
	surface_tool.generate_tangents()
	var terrain_array_mesh : ArrayMesh = surface_tool.commit()

	var terrain_shader : Shader = load("res://shaders/village_terrain.gdshader")
	var terrain_material : ShaderMaterial = ShaderMaterial.new()
	terrain_material.shader = terrain_shader
	terrain_material.set_shader_parameter("biome_splatmap_texture", load_texture_resource("res://textures/map_generated/terrain_splatmap.png"))

	terrain_material.set_shader_parameter("grass_albedo_texture", load_texture_resource("res://textures/ambientcg/Grass001/albedo.jpg"))
	terrain_material.set_shader_parameter("grass_normal_texture", load_texture_resource("res://textures/ambientcg/Grass001/normal.jpg"))
	terrain_material.set_shader_parameter("grass_roughness_texture", load_texture_resource("res://textures/ambientcg/Grass001/roughness.jpg"))
	terrain_material.set_shader_parameter("grass_height_texture", load_texture_resource("res://textures/ambientcg/Grass001/height.jpg"))

	terrain_material.set_shader_parameter("meadow_detail_albedo_texture", load_texture_resource("res://textures/ambientcg/Grass004/albedo.jpg"))
	terrain_material.set_shader_parameter("meadow_detail_normal_texture", load_texture_resource("res://textures/ambientcg/Grass004/normal.jpg"))
	terrain_material.set_shader_parameter("meadow_detail_roughness_texture", load_texture_resource("res://textures/ambientcg/Grass004/roughness.jpg"))
	terrain_material.set_shader_parameter("meadow_detail_height_texture", load_texture_resource("res://textures/ambientcg/Grass004/height.jpg"))

	terrain_material.set_shader_parameter("under_dirt_albedo_texture", load_texture_resource("res://textures/ambientcg/Ground048/albedo.jpg"))
	terrain_material.set_shader_parameter("under_dirt_normal_texture", load_texture_resource("res://textures/ambientcg/Ground048/normal.jpg"))
	terrain_material.set_shader_parameter("under_dirt_roughness_texture", load_texture_resource("res://textures/ambientcg/Ground048/roughness.jpg"))
	terrain_material.set_shader_parameter("under_dirt_height_texture", load_texture_resource("res://textures/ambientcg/Ground048/height.jpg"))

	terrain_material.set_shader_parameter("sand_albedo_texture", load_texture_resource("res://textures/polyhaven/ganges_river_pebbles/albedo.jpg"))
	terrain_material.set_shader_parameter("sand_normal_texture", load_texture_resource("res://textures/polyhaven/ganges_river_pebbles/normal.png"))
	terrain_material.set_shader_parameter("sand_roughness_texture", load_texture_resource("res://textures/polyhaven/ganges_river_pebbles/roughness.png"))
	terrain_material.set_shader_parameter("sand_height_texture", load_texture_resource("res://textures/polyhaven/ganges_river_pebbles/height_pom.png"))
	terrain_material.set_shader_parameter("river_water_level_y", river_water_level_y)

	terrain_material.set_shader_parameter("mud_albedo_texture", load_texture_resource("res://textures/polyhaven/brown_mud_02/albedo.jpg"))
	terrain_material.set_shader_parameter("mud_normal_texture", load_texture_resource("res://textures/polyhaven/brown_mud_02/normal.png"))
	terrain_material.set_shader_parameter("mud_roughness_texture", load_texture_resource("res://textures/polyhaven/brown_mud_02/roughness.png"))
	terrain_material.set_shader_parameter("mud_height_texture", load_texture_resource("res://textures/polyhaven/brown_mud_02/height_pom.png"))

	terrain_material.set_shader_parameter("earth_albedo_texture", load_texture_resource("res://textures/polyhaven/dirt_floor/albedo.jpg"))
	terrain_material.set_shader_parameter("earth_normal_texture", load_texture_resource("res://textures/polyhaven/dirt_floor/normal.png"))
	terrain_material.set_shader_parameter("earth_roughness_texture", load_texture_resource("res://textures/polyhaven/dirt_floor/roughness.png"))
	terrain_material.set_shader_parameter("earth_height_texture", load_texture_resource("res://textures/polyhaven/dirt_floor/height_pom.png"))

	var terrain_mesh_instance : MeshInstance3D = MeshInstance3D.new()
	terrain_mesh_instance.name = "VillageTerrainMesh"
	terrain_mesh_instance.mesh = terrain_array_mesh
	terrain_mesh_instance.material_override = terrain_material
	parent_node.add_child(terrain_mesh_instance)
	terrain_mesh_instance.create_trimesh_collision()
	return terrain_mesh_instance


# Create a PBR StandardMaterial3D with selective Godot 4 Parallax Occlusion Mapping (POM)
func create_pbr_pom_material(
	polyhaven_folder_name : String,
	albedo_tint : Color,
	normal_strength : float,
	roughness_multiplier : float,
	use_deep_pom : bool,
	pom_depth_scale : float,
	pom_min_layers : int,
	pom_max_layers : int
) -> StandardMaterial3D:
	var base_folder : String = "res://textures/polyhaven/" + polyhaven_folder_name + "/"
	var surface_material : StandardMaterial3D = StandardMaterial3D.new()
	surface_material.albedo_color = albedo_tint
	surface_material.albedo_texture = load_texture_resource(base_folder + "albedo.jpg")

	surface_material.normal_enabled = true
	surface_material.normal_texture = load_texture_resource(base_folder + "normal.png")
	surface_material.normal_scale = normal_strength

	surface_material.roughness = roughness_multiplier
	surface_material.roughness_texture = load_texture_resource(base_folder + "roughness.png")
	surface_material.ao_enabled = true
	surface_material.ao_texture = load_texture_resource(base_folder + "ao.png")
	surface_material.ao_light_affect = 0.55

	if use_deep_pom == true:
		surface_material.heightmap_enabled = true
		surface_material.heightmap_deep_parallax = true
		surface_material.heightmap_texture = load_texture_resource(base_folder + "height_pom.png")
		surface_material.heightmap_scale = pom_depth_scale
		surface_material.heightmap_min_layers = pom_min_layers
		surface_material.heightmap_max_layers = pom_max_layers
		surface_material.heightmap_flip_tangent = false
		surface_material.heightmap_flip_binormal = false

	surface_material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	return surface_material


# Helper: exact shortest 2D distance from point P to polyline segments
func distance_to_polyline_2d(point_2d : Vector2, polyline_points : Array) -> float:
	var best_distance : float = 1e9
	for i in range(polyline_points.size() - 1):
		var seg_a : Vector2 = polyline_points[i]
		var seg_b : Vector2 = polyline_points[i + 1]
		var seg_vec : Vector2 = seg_b - seg_a
		var seg_len_sq : float = seg_vec.length_squared()
		var dist : float = 0.0
		if seg_len_sq < 0.0001:
			dist = point_2d.distance_to(seg_a)
		else:
			var t : float = clamp((point_2d - seg_a).dot(seg_vec) / seg_len_sq, 0.0, 1.0)
			dist = point_2d.distance_to(seg_a + (seg_vec * t))
		if dist < best_distance:
			best_distance = dist
	return best_distance


# Helper: check whether a 2D point lies inside a convex 4-corner polygon (with optional shrink/expand margin)
func signed_distance_inside_quad(point_2d : Vector2, quad_corners : Array) -> float:
	# Returns positive meters inside quad, negative meters outside quad (assuming clockwise screen-XZ order)
	var min_edge_dist : float = 1e9
	for i in range(4):
		var a : Vector2 = quad_corners[i]
		var b : Vector2 = quad_corners[(i + 1) % 4]
		var edge : Vector2 = (b - a).normalized()
		# Inward normal for clockwise XZ polygon
		var inward_normal : Vector2 = Vector2(-edge.y, edge.x)
		var signed_d : float = (point_2d - a).dot(inward_normal)
		if signed_d < min_edge_dist:
			min_edge_dist = signed_d
	return min_edge_dist


# Build a terrain-conforming curved 3D road ribbon with soft rounded shoulders & clean junction tuck-under!
func append_road_ribbon_to_surface(
	surface_tool : SurfaceTool,
	spline_points : Array,
	road_width_meters : float,
	center_crown_height : float,
	edge_height_offset : float,
	skirt_drop_meters : float,
	uv_meters_per_tile : float,
	add_speed_bumps : bool,
	skip_submerged_river : bool,
	main_brick_spline : Array,
	main_brick_half_width : float,
	concrete_plaza_quads : Array
):
	if spline_points.size() < 2:
		return

	var dry_segments : Array = []
	var current_segment : Array = []
	for i in range(spline_points.size()):
		var point_2d : Vector2 = spline_points[i]
		var ground_y : float = sample_terrain_height(point_2d.x, point_2d.y)
		if skip_submerged_river == true and ground_y < (river_water_level_y + 0.28):
			if current_segment.size() >= 2:
				dry_segments.append(current_segment)
			current_segment = []
		else:
			current_segment.append(point_2d)

	if current_segment.size() >= 2:
		dry_segments.append(current_segment)

	# Smooth 7-point rounded road cross-section (eliminates harsh shelf/lip ridge along dirt road edges!)
	var half_width : float = road_width_meters * 0.5
	var skirt_width : float = half_width + 1.15
	var lateral_offsets : Array = [
		-skirt_width,
		-half_width,
		-half_width * 0.58,
		0.0,
		half_width * 0.58,
		half_width,
		skirt_width
	]
	var shoulder_mid_height : float = lerp(edge_height_offset, center_crown_height, 0.72)
	var vertical_offsets : Array = [
		-skirt_drop_meters,
		edge_height_offset,
		shoulder_mid_height,
		center_crown_height,
		shoulder_mid_height,
		edge_height_offset,
		-skirt_drop_meters
	]

	for seg_idx in range(dry_segments.size()):
		var segment_points : Array = dry_segments[seg_idx]
		# Precompute total arc length of segment so we can smoothly taper start & end bumps/edges
		var cumulative_lengths : Array = [0.0]
		var total_seg_length : float = 0.0
		for p_idx in range(1, segment_points.size()):
			total_seg_length = total_seg_length + segment_points[p_idx].distance_to(segment_points[p_idx - 1])
			cumulative_lengths.append(total_seg_length)

		var ring_vertices : Array = []
		var ring_uvs : Array = []

		for p_idx in range(segment_points.size()):
			var current_pt : Vector2 = segment_points[p_idx]
			var accumulated_distance : float = cumulative_lengths[p_idx]
			var dist_to_nearest_end : float = min(accumulated_distance, total_seg_length - accumulated_distance)

			var tangent_2d : Vector2 = Vector2.RIGHT
			if p_idx == 0:
				tangent_2d = (segment_points[1] - current_pt).normalized()
			elif p_idx == segment_points.size() - 1:
				tangent_2d = (current_pt - segment_points[p_idx - 1]).normalized()
			else:
				tangent_2d = (segment_points[p_idx + 1] - segment_points[p_idx - 1]).normalized()

			var right_2d : Vector2 = Vector2(-tangent_2d.y, tangent_2d.x)

			# Subtle gentle rural bumps (NEVER near road junctions/ends!)
			var bump_extra_height : float = 0.0
			if add_speed_bumps == true and dist_to_nearest_end > 6.5:
				var end_fade : float = clamp((dist_to_nearest_end - 6.5) / 5.0, 0.0, 1.0)
				var periodic_bump_wave : float = sin(accumulated_distance * 0.26)
				if periodic_bump_wave > 0.90:
					bump_extra_height = (periodic_bump_wave - 0.90) * 0.30 * end_fade

			var current_ring_verts : Array = []
			var current_ring_uvs : Array = []
			for c_idx in range(7):
				var lat_offset : float = lateral_offsets[c_idx]
				var sample_pt : Vector2 = current_pt + (right_2d * lat_offset)
				var base_ground_y : float = sample_terrain_height(sample_pt.x, sample_pt.y)
				var extra_y : float = vertical_offsets[c_idx]
				if c_idx >= 1 and c_idx <= 5:
					extra_y = extra_y + bump_extra_height

				# SMART JUNCTION TUCK-UNDER FOR COLLECTOR DIRT ROADS:
				# 1) Never poke over the Main Crisscross Red Brick Road (R01)!
				if main_brick_spline.size() >= 2:
					var dist_to_brick : float = distance_to_polyline_2d(sample_pt, main_brick_spline)
					var brick_outer_edge : float = main_brick_half_width + 0.10
					if dist_to_brick < (brick_outer_edge + 1.8):
						var tuck_t : float = clamp((dist_to_brick - (brick_outer_edge - 0.35)) / 2.15, 0.0, 1.0)
						extra_y = lerp(-0.025, extra_y, tuck_t)

				# 2) Never poke up through Concrete Civic Courtyards (Union Parishad & Health Clinic)!
				for q_idx in range(concrete_plaza_quads.size()):
					var inside_d : float = signed_distance_inside_quad(sample_pt, concrete_plaza_quads[q_idx])
					if inside_d > -0.6:
						var plaza_tuck : float = clamp((inside_d + 0.6) / 1.8, 0.0, 1.0)
						extra_y = lerp(extra_y, -0.02, plaza_tuck)

				# 3) Never poke jagged skirts out over the Village River shoreline!
				if skip_submerged_river == false and base_ground_y < (river_water_level_y + 0.32):
					extra_y = min(extra_y, -0.05)

				current_ring_verts.append(Vector3(sample_pt.x, base_ground_y + extra_y, sample_pt.y))
				current_ring_uvs.append(Vector2(lat_offset / uv_meters_per_tile, accumulated_distance / uv_meters_per_tile))

			ring_vertices.append(current_ring_verts)
			ring_uvs.append(current_ring_uvs)

		for p_idx in range(ring_vertices.size() - 1):
			var ring_a : Array = ring_vertices[p_idx]
			var ring_b : Array = ring_vertices[p_idx + 1]
			var uv_a : Array = ring_uvs[p_idx]
			var uv_b : Array = ring_uvs[p_idx + 1]

			for c_idx in range(6):
				surface_tool.set_uv(uv_a[c_idx])
				surface_tool.add_vertex(ring_a[c_idx])
				surface_tool.set_uv(uv_b[c_idx])
				surface_tool.add_vertex(ring_b[c_idx])
				surface_tool.set_uv(uv_a[c_idx + 1])
				surface_tool.add_vertex(ring_a[c_idx + 1])

				surface_tool.set_uv(uv_a[c_idx + 1])
				surface_tool.add_vertex(ring_a[c_idx + 1])
				surface_tool.set_uv(uv_b[c_idx])
				surface_tool.add_vertex(ring_b[c_idx])
				surface_tool.set_uv(uv_b[c_idx + 1])
				surface_tool.add_vertex(ring_b[c_idx + 1])


# Build concrete curb shoulder strips flanking the brick road WITH clean driveway cutouts at side-road junctions!
func append_road_curbs_to_surface(
	surface_tool : SurfaceTool,
	spline_points : Array,
	road_width_meters : float,
	junction_cutout_points : Array
):
	var dry_segments : Array = []
	var current_segment : Array = []
	for i in range(spline_points.size()):
		var point_2d : Vector2 = spline_points[i]
		if sample_terrain_height(point_2d.x, point_2d.y) < (river_water_level_y + 0.28):
			if current_segment.size() >= 2:
				dry_segments.append(current_segment)
			current_segment = []
		else:
			current_segment.append(point_2d)
	if current_segment.size() >= 2:
		dry_segments.append(current_segment)

	var half_width : float = road_width_meters * 0.5
	var curb_sides : Array = [-1.0, 1.0]

	for side_index in range(2):
		var side_sign : float = curb_sides[side_index]
		for seg_idx in range(dry_segments.size()):
			var segment_points : Array = dry_segments[seg_idx]
			var dist_accum : float = 0.0
			var prev_inner : Vector3 = Vector3.ZERO
			var prev_outer : Vector3 = Vector3.ZERO
			var prev_v : float = 0.0
			var prev_curb_open : bool = false

			for p_idx in range(segment_points.size()):
				var cur_pt : Vector2 = segment_points[p_idx]
				if p_idx > 0:
					dist_accum = dist_accum + cur_pt.distance_to(segment_points[p_idx - 1])

				var tangent_2d : Vector2 = Vector2.RIGHT
				if p_idx == 0:
					tangent_2d = (segment_points[1] - cur_pt).normalized()
				elif p_idx == segment_points.size() - 1:
					tangent_2d = (cur_pt - segment_points[p_idx - 1]).normalized()
				else:
					tangent_2d = (segment_points[p_idx + 1] - segment_points[p_idx - 1]).normalized()

				var right_2d : Vector2 = Vector2(-tangent_2d.y, tangent_2d.x)
				var inner_2d : Vector2 = cur_pt + right_2d * (side_sign * (half_width + 0.02))
				var outer_2d : Vector2 = cur_pt + right_2d * (side_sign * (half_width + 0.56))
				var curb_mid_2d : Vector2 = (inner_2d + outer_2d) * 0.5

				# Leave a clean driveway cutout wherever a collector dirt road meets this side of the brick road!
				var is_curb_open : bool = false
				for j_idx in range(junction_cutout_points.size()):
					var j_pt : Vector2 = junction_cutout_points[j_idx]
					if curb_mid_2d.distance_to(j_pt) < 4.8:
						is_curb_open = true
						break

				var inner_v3 : Vector3 = Vector3(inner_2d.x, sample_terrain_height(inner_2d.x, inner_2d.y) + 0.125, inner_2d.y)
				var outer_v3 : Vector3 = Vector3(outer_2d.x, sample_terrain_height(outer_2d.x, outer_2d.y) + 0.045, outer_2d.y)
				var cur_v : float = dist_accum / 2.2

				if p_idx > 0 and is_curb_open == false and prev_curb_open == false:
					if side_sign > 0.0:
						surface_tool.set_uv(Vector2(0.0, prev_v))
						surface_tool.add_vertex(prev_inner)
						surface_tool.set_uv(Vector2(0.0, cur_v))
						surface_tool.add_vertex(inner_v3)
						surface_tool.set_uv(Vector2(0.35, prev_v))
						surface_tool.add_vertex(prev_outer)

						surface_tool.set_uv(Vector2(0.35, prev_v))
						surface_tool.add_vertex(prev_outer)
						surface_tool.set_uv(Vector2(0.0, cur_v))
						surface_tool.add_vertex(inner_v3)
						surface_tool.set_uv(Vector2(0.35, cur_v))
						surface_tool.add_vertex(outer_v3)
					else:
						surface_tool.set_uv(Vector2(0.35, prev_v))
						surface_tool.add_vertex(prev_outer)
						surface_tool.set_uv(Vector2(0.35, cur_v))
						surface_tool.add_vertex(outer_v3)
						surface_tool.set_uv(Vector2(0.0, prev_v))
						surface_tool.add_vertex(prev_inner)

						surface_tool.set_uv(Vector2(0.0, prev_v))
						surface_tool.add_vertex(prev_inner)
						surface_tool.set_uv(Vector2(0.35, cur_v))
						surface_tool.add_vertex(outer_v3)
						surface_tool.set_uv(Vector2(0.0, cur_v))
						surface_tool.add_vertex(inner_v3)

				prev_inner = inner_v3
				prev_outer = outer_v3
				prev_v = cur_v
				prev_curb_open = is_curb_open


# Build a subdivided terrain-conforming 4-corner courtyard plaza (cleanly skipping VIP Fish Pond!)
func append_courtyard_plaza_to_surface(
	surface_tool : SurfaceTool,
	corner_points_raw : Array,
	elevation_offset : float,
	uv_meters_per_tile : float,
	skip_below_water_y : float
):
	if corner_points_raw.size() != 4:
		return

	var corner_0 : Vector2 = Vector2(float(corner_points_raw[0][0]), float(corner_points_raw[0][1]))
	var corner_1 : Vector2 = Vector2(float(corner_points_raw[1][0]), float(corner_points_raw[1][1]))
	var corner_2 : Vector2 = Vector2(float(corner_points_raw[2][0]), float(corner_points_raw[2][1]))
	var corner_3 : Vector2 = Vector2(float(corner_points_raw[3][0]), float(corner_points_raw[3][1]))

	var width_u_meters : float = corner_0.distance_to(corner_1)
	var depth_v_meters : float = corner_0.distance_to(corner_3)
	var step_size_meters : float = 1.5
	if skip_below_water_y > -0.40:
		step_size_meters = 0.85
	var steps_u : int = max(8, int(round(width_u_meters / step_size_meters)))
	var steps_v : int = max(8, int(round(depth_v_meters / step_size_meters)))

	for iv in range(steps_v):
		var v0 : float = float(iv) / float(steps_v)
		var v1 : float = float(iv + 1) / float(steps_v)
		for iu in range(steps_u):
			var u0 : float = float(iu) / float(steps_u)
			var u1 : float = float(iu + 1) / float(steps_u)

			var p00 : Vector2 = corner_0.lerp(corner_1, u0).lerp(corner_3.lerp(corner_2, u0), v0)
			var p10 : Vector2 = corner_0.lerp(corner_1, u1).lerp(corner_3.lerp(corner_2, u1), v0)
			var p01 : Vector2 = corner_0.lerp(corner_1, u0).lerp(corner_3.lerp(corner_2, u0), v1)
			var p11 : Vector2 = corner_0.lerp(corner_1, u1).lerp(corner_3.lerp(corner_2, u1), v1)

			var center_2d : Vector2 = (p00 + p10 + p01 + p11) * 0.25
			if sample_terrain_height(center_2d.x, center_2d.y) < skip_below_water_y:
				continue

			var y00 : float = sample_terrain_height(p00.x, p00.y) + elevation_offset
			var y10 : float = sample_terrain_height(p10.x, p10.y) + elevation_offset
			var y01 : float = sample_terrain_height(p01.x, p01.y) + elevation_offset
			var y11 : float = sample_terrain_height(p11.x, p11.y) + elevation_offset

			if iu == 0 or iv == 0:
				y00 = y00 - 0.04
			if iu == steps_u - 1 or iv == 0:
				y10 = y10 - 0.04
			if iu == 0 or iv == steps_v - 1:
				y01 = y01 - 0.04
			if iu == steps_u - 1 or iv == steps_v - 1:
				y11 = y11 - 0.04

			var uv00 : Vector2 = Vector2((u0 * width_u_meters) / uv_meters_per_tile, (v0 * depth_v_meters) / uv_meters_per_tile)
			var uv10 : Vector2 = Vector2((u1 * width_u_meters) / uv_meters_per_tile, (v0 * depth_v_meters) / uv_meters_per_tile)
			var uv01 : Vector2 = Vector2((u0 * width_u_meters) / uv_meters_per_tile, (v1 * depth_v_meters) / uv_meters_per_tile)
			var uv11 : Vector2 = Vector2((u1 * width_u_meters) / uv_meters_per_tile, (v1 * depth_v_meters) / uv_meters_per_tile)

			surface_tool.set_uv(uv00)
			surface_tool.add_vertex(Vector3(p00.x, y00, p00.y))
			surface_tool.set_uv(uv10)
			surface_tool.add_vertex(Vector3(p10.x, y10, p10.y))
			surface_tool.set_uv(uv01)
			surface_tool.add_vertex(Vector3(p01.x, y01, p01.y))

			surface_tool.set_uv(uv10)
			surface_tool.add_vertex(Vector3(p10.x, y10, p10.y))
			surface_tool.set_uv(uv11)
			surface_tool.add_vertex(Vector3(p11.x, y11, p11.y))
			surface_tool.set_uv(uv01)
			surface_tool.add_vertex(Vector3(p01.x, y01, p01.y))


# Build all road networks and open courtyard plazas with crisp Poly Haven PBR + selective Godot 4 POM
func build_roads_and_courtyards(parent_node : Node3D, map_blueprint : Dictionary) -> Node3D:
	var roads_root : Node3D = Node3D.new()
	roads_root.name = "RoadsAndCourtyards"
	parent_node.add_child(roads_root)

	var brick_road_surface : SurfaceTool = SurfaceTool.new()
	brick_road_surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var dirt_road_surface : SurfaceTool = SurfaceTool.new()
	dirt_road_surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var concrete_plaza_surface : SurfaceTool = SurfaceTool.new()
	concrete_plaza_surface.begin(Mesh.PRIMITIVE_TRIANGLES)

	var roads_list : Array = map_blueprint["roads"]
	var plazas_list : Array = map_blueprint["courtyard_plazas"]

	# Pre-extract Main Brick Road spline & Concrete Plaza quads for zero-overlap junction tuck-under!
	var main_brick_spline : Array = []
	var main_brick_half_width : float = 4.5
	for i in range(roads_list.size()):
		var r_item : Dictionary = roads_list[i]
		if str(r_item["road_type"]) == "main_arterial":
			main_brick_spline = sample_catmull_rom_spline(r_item["points"], 20, false)
			main_brick_half_width = float(r_item["width_m"]) * 0.5

	var concrete_plaza_quads : Array = []
	for i in range(plazas_list.size()):
		var pl_item : Dictionary = plazas_list[i]
		var pl_id : String = str(pl_item["id"])
		if pl_id == "PL_UNION" or pl_id == "PL_CLINIC":
			var q_pts : Array = []
			for c_i in range(4):
				q_pts.append(Vector2(float(pl_item["poly"][c_i][0]), float(pl_item["poly"][c_i][1])))
			concrete_plaza_quads.append(q_pts)

	# Build roads with strict elevation hierarchy (Brick +0.135m > Concrete +0.095m > Dirt +0.052m)
	for i in range(roads_list.size()):
		var road_entry : Dictionary = roads_list[i]
		var road_type : String = str(road_entry["road_type"])
		var road_width : float = float(road_entry["width_m"])
		var smooth_spline : Array = sample_catmull_rom_spline(road_entry["points"], 20, false)

		if road_type == "main_arterial":
			# Crisscross red brick road sloping smoothly directly into the dirt shoulder (no white curb outline!)
			append_road_ribbon_to_surface(brick_road_surface, smooth_spline, road_width, 0.130, 0.068, 0.08, 2.35, true, true, [], 0.0, [])
		elif road_type == "collector":
			append_road_ribbon_to_surface(dirt_road_surface, smooth_spline, road_width, 0.052, 0.015, 0.06, 3.6, true, false, main_brick_spline, main_brick_half_width, concrete_plaza_quads)

	for i in range(plazas_list.size()):
		var plaza_entry : Dictionary = plazas_list[i]
		var plaza_id : String = str(plaza_entry["id"])
		var plaza_poly : Array = plaza_entry["poly"]

		if plaza_id == "PL_UNION" or plaza_id == "PL_CLINIC":
			append_courtyard_plaza_to_surface(concrete_plaza_surface, plaza_poly, 0.095, 3.6, -0.14)
		else:
			append_courtyard_plaza_to_surface(dirt_road_surface, plaza_poly, 0.050, 3.8, -0.45)

	brick_road_surface.generate_normals()
	brick_road_surface.generate_tangents()
	var brick_material : StandardMaterial3D = create_pbr_pom_material(
		"herringbone_brick_03",
		Color(1.06, 0.92, 0.84, 1.0),
		1.40,
		0.90,
		true,
		3.2,
		16,
		32
	)
	var brick_road_node : MeshInstance3D = MeshInstance3D.new()
	brick_road_node.name = "MainCrisscrossBrickRoad_POM"
	brick_road_node.mesh = brick_road_surface.commit()
	brick_road_node.material_override = brick_material
	roads_root.add_child(brick_road_node)
	brick_road_node.create_trimesh_collision()

	dirt_road_surface.generate_normals()
	dirt_road_surface.generate_tangents()
	var dirt_material : StandardMaterial3D = create_pbr_pom_material(
		"dirt_floor",
		Color(0.96, 0.88, 0.72, 1.0),
		1.25,
		0.95,
		true,
		1.8,
		8,
		16
	)
	var dirt_road_node : MeshInstance3D = MeshInstance3D.new()
	dirt_road_node.name = "CollectorDirtRoadsAndMarketPlaza_POM"
	dirt_road_node.mesh = dirt_road_surface.commit()
	dirt_road_node.material_override = dirt_material
	roads_root.add_child(dirt_road_node)
	dirt_road_node.create_trimesh_collision()

	concrete_plaza_surface.generate_normals()
	concrete_plaza_surface.generate_tangents()
	# Replaced white-spotted dirty_concrete with clean weathered Poly Haven concrete_pavement (2K POM!)
	var concrete_plaza_material : StandardMaterial3D = create_pbr_pom_material(
		"concrete_pavement",
		Color(1.02, 0.98, 0.92, 1.0),
		1.15,
		0.88,
		true,
		1.6,
		8,
		16
	)
	concrete_plaza_material.ao_light_affect = 0.40
	var concrete_plaza_node : MeshInstance3D = MeshInstance3D.new()
	concrete_plaza_node.name = "ConcreteCivicCourtyards_POM"
	concrete_plaza_node.mesh = concrete_plaza_surface.commit()
	concrete_plaza_node.material_override = concrete_plaza_material
	roads_root.add_child(concrete_plaza_node)
	concrete_plaza_node.create_trimesh_collision()

	return roads_root


# Build wide, high-resolution animated Village River and all 5 village pond water surfaces
func build_water_surfaces(parent_node : Node3D, map_blueprint : Dictionary) -> Node3D:
	var water_root : Node3D = Node3D.new()
	water_root.name = "WaterBodies"
	parent_node.add_child(water_root)

	var water_shader : Shader = load("res://shaders/village_water.gdshader")
	var water_material : ShaderMaterial = ShaderMaterial.new()
	water_material.shader = water_shader
	water_material.set_shader_parameter("water_normal_texture_a", load_texture_resource("res://textures/map_generated/water_normal_a.png"))
	water_material.set_shader_parameter("water_normal_texture_b", load_texture_resource("res://textures/map_generated/water_normal_b.png"))
	water_material.set_shader_parameter("water_foam_noise_texture", load_texture_resource("res://textures/map_generated/water_foam_noise.png"))

	# Wide high-resolution subdivided Village River plane for smooth organic wave swells
	var river_plane_mesh : PlaneMesh = PlaneMesh.new()
	river_plane_mesh.size = Vector2(382.0, 108.0)
	river_plane_mesh.subdivide_width = 160
	river_plane_mesh.subdivide_depth = 44

	var river_mesh_instance : MeshInstance3D = MeshInstance3D.new()
	river_mesh_instance.name = "VillageRiverWater"
	river_mesh_instance.mesh = river_plane_mesh
	river_mesh_instance.material_override = water_material
	river_mesh_instance.position = Vector3(0.0, river_water_level_y, -38.0)
	river_mesh_instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	water_root.add_child(river_mesh_instance)

	var water_bodies : Array = map_blueprint["water_bodies"]
	for i in range(water_bodies.size()):
		var body_entry : Dictionary = water_bodies[i]
		var body_type : String = str(body_entry["type"])
		if body_type == "river":
			continue

		var poly_points : Array = body_entry["poly"]
		var min_x : float = 1e9
		var max_x : float = -1e9
		var min_z : float = 1e9
		var max_z : float = -1e9
		for p_idx in range(poly_points.size()):
			var px : float = float(poly_points[p_idx][0])
			var pz : float = float(poly_points[p_idx][1])
			if px < min_x:
				min_x = px
			if px > max_x:
				max_x = px
			if pz < min_z:
				min_z = pz
			if pz > max_z:
				max_z = pz

		var pond_plane : PlaneMesh = PlaneMesh.new()
		pond_plane.size = Vector2((max_x - min_x) + 4.0, (max_z - min_z) + 4.0)
		pond_plane.subdivide_width = 12
		pond_plane.subdivide_depth = 12

		var pond_level_y : float = pond_water_level_y
		if body_type == "brick_pond":
			pond_level_y = vip_pond_water_level_y

		var pond_instance : MeshInstance3D = MeshInstance3D.new()
		pond_instance.name = str(body_entry["id"]) + "_Water"
		pond_instance.mesh = pond_plane
		pond_instance.material_override = water_material
		pond_instance.position = Vector3((min_x + max_x) * 0.5, pond_level_y, (min_z + max_z) * 0.5)
		pond_instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		water_root.add_child(pond_instance)

	return water_root
