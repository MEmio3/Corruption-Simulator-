# File: godot_client/scripts/village_grass_and_markers.gd
# Bake three small patches of blades and one shared map of field conditions.
# The second half draws optional architectural markers for the inspector.
extends RefCounted
class_name VillageGrassAndMarkers

const FIELD_TEXTURE_PATH : String = "res://textures/map_generated/meadow_field.res"
const ROAD_WEAR_PATH : String = "res://textures/map_generated/road_wear.res"
const PATCH_MESH_PATH : String = "res://meshes/dense_short_turf_lod%d.res"


# Add a tapered ribbon with shared vertices. Each vertex carries its own blade's
# root in UV2 so the wind can still bend the tip without moving the foot.
func append_meadow_blade(
	surface : SurfaceTool, root : Vector2, height : float, width : float,
	direction : Vector2, reach : float, variation : Color, segments : int, first_index : int
):
	var across : Vector2 = Vector2(-direction.y, direction.x)
	for section in range(segments + 1):
		var progress : float = float(section) / float(segments)
		var center : Vector2 = root + direction * reach * progress * progress
		var section_height : float = height * progress * (1.12 - 0.12 * progress * progress)
		var half_width : float = width * (0.47 - 0.24 * progress * progress)

		# The last section has just one vertex, giving a fine point to each blade.
		var vertex_count : int = 2
		if section == segments:
			vertex_count = 1
		for side in range(vertex_count):
			var side_offset : float = float(side) * 2.0 - 1.0
			if section == segments:
				side_offset = 0.0
			var point : Vector2 = center + across * half_width * side_offset
			surface.set_color(variation)
			# Store the centreline separately so a distance fade thins both
			# edges equally without straightening or displacing the blade.
			surface.set_custom(0, Color(center.x - root.x, center.y - root.y, 0.0, 0.0))
			surface.set_uv(Vector2(side_offset, progress))
			surface.set_uv2(root)
			surface.add_vertex(Vector3(point.x, section_height, point.y))

		# Each pair of rows forms two triangles except for the single tip.
		if section > 0:
			var lower_left : int = first_index + (section - 1) * 2
			surface.add_index(lower_left)
			surface.add_index(lower_left + 1)
			surface.add_index(lower_left + 2)
			if section < segments:
				surface.add_index(lower_left + 1)
				surface.add_index(lower_left + 3)
				surface.add_index(lower_left + 2)


# Return a repeatable square patch. Spread roots across all cells, with a small
# random offset inside each one so clumps never leave regular bare gaps.
func create_meadow_patch(detail_level : int) -> ArrayMesh:
	var surface : SurfaceTool = SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	surface.set_custom_format(0, SurfaceTool.CUSTOM_RG_HALF)
	var random : RandomNumberGenerator = RandomNumberGenerator.new()
	random.seed = 370101 + detail_level
	var cells_per_side : int = 10
	var blade_width : float = 0.022
	if detail_level == 1:
		blade_width = 0.047
	elif detail_level == 2:
		cells_per_side = 8
		blade_width = 0.081

	var next_index : int = 0
	for row in range(cells_per_side):
		for column in range(cells_per_side):
			var root : Vector2 = Vector2(column + random.randf(), row + random.randf())
			root = root / float(cells_per_side) - Vector2(0.5, 0.5)
			var angle : float = random.randf_range(0.0, TAU)
			var direction : Vector2 = Vector2.from_angle(angle)
			var height : float = random.randf_range(0.305, 0.46)
			var width : float = blade_width * random.randf_range(0.74, 1.24)
			var reach : float = random.randf_range(0.16, 0.50) * height

			# Keep a few soft lower leaves and thin sunlit shoots within the canopy.
			var kind : float = random.randf()
			if kind < 0.15:
				height *= 0.73
				width *= 1.18
				reach *= 1.35
			elif kind > 0.90:
				height *= 1.12
				width *= 0.74
			var segments : int = 1
			if detail_level == 0:
				segments = 2
				if height > 0.405:
					segments = 3
			elif detail_level == 1 and kind > 0.68:
				segments = 2
			var variation : Color = Color(kind, random.randf(), random.randf(), random.randf())
			append_meadow_blade(surface, root, height, width, direction, reach, variation, segments, next_index)
			next_index += segments * 2 + 1
	if surface.commit_to_arrays()[Mesh.ARRAY_VERTEX].size() != next_index:
		return null
	return surface.commit()


# Sample the same two triangles used by the visible terrain in each grid cell.
# A bilinear surface can lift roots away from the ground on steep riverbanks.
func sample_field_height(terrain : VillageTerrainAndRoads, column : float, row : float) -> float:
	var left : int = mini(int(column), terrain.terrain_grid_columns - 2)
	var top : int = mini(int(row), terrain.terrain_grid_rows - 2)
	var offset : int = top * terrain.terrain_grid_columns + left
	var fraction_x : float = column - left
	var fraction_z : float = row - top
	var top_left : float = terrain.terrain_height_values[offset]
	var top_right : float = terrain.terrain_height_values[offset + 1]
	var bottom_left : float = terrain.terrain_height_values[offset + terrain.terrain_grid_columns]
	if fraction_x + fraction_z <= 1.0:
		return top_left + (top_right - top_left) * fraction_x + (bottom_left - top_left) * fraction_z
	var bottom_right : float = terrain.terrain_height_values[offset + terrain.terrain_grid_columns + 1]
	return bottom_right + (bottom_left - bottom_right) * (1.0 - fraction_x) + (top_right - bottom_right) * (1.0 - fraction_z)


# Bake elevation, growth, leaf colour and height variation together. One texture
# lookup then replaces per-vertex noise and multiple terrain samples in play.
func bake_meadow_field(terrain : VillageTerrainAndRoads) -> Error:
	var plan = preload("res://scripts/village_planting_map.gd").new()
	var result : Error = plan.build(terrain)
	if result != OK:
		return result
	var width : int = plan.sample_count.x - 1
	var depth : int = plan.sample_count.y - 1
	var field : Image = Image.create_empty(width + 1, depth + 1, false, Image.FORMAT_RGBA8)
	var tracks : Image = Image.create_empty(width + 1, depth + 1, false, Image.FORMAT_R8)
	var noise : FastNoiseLite = FastNoiseLite.new()
	noise.seed = 603
	noise.frequency = 1.0
	noise.fractal_octaves = 3
	for row in range(depth + 1):
		var grid_row : float = float(row) * (terrain.terrain_grid_rows - 1) / float(depth)
		var world_z : float = lerpf(terrain.world_z_min, terrain.world_z_max, float(row) / depth)
		for column in range(width + 1):
			var grid_column : float = float(column) * (terrain.terrain_grid_columns - 1) / float(width)
			var world_x : float = lerpf(terrain.world_x_min, terrain.world_x_max, float(column) / width)
			var height : float = sample_field_height(terrain, grid_column, grid_row)

			# Break up the verge and wall edges, keeping fully clear areas clear.
			var index : int = row * plan.sample_count.x + column
			var coverage : float = plan.growth[index]
			var broad : float = noise.get_noise_2d(world_x * 0.065, world_z * 0.065)
			var patch : float = noise.get_noise_2d(world_x * 0.30, world_z * 0.30)
			var fine : float = noise.get_noise_2d(world_x * 0.92, world_z * 0.92)
			var edge : float = (fine * 2.2 + patch * 1.4) * coverage * (1.0 - coverage)
			var growth : float = clampf(coverage + edge, 0.0, 1.0) * smoothstep(-0.36, -0.09, height)
			var warmth : float = clampf(0.48 + broad * 0.60 + patch * 0.36 + fine * 0.14, 0.0, 1.0)
			var length_mix : float = clampf(0.54 - broad * 0.16 + patch * 0.42 + fine * 0.38, 0.0, 1.0)

			# Dry land spans -1 to 2.2 metres. Quantisation error stays under 7 mm.
			var elevation : float = clampf((height + 1.0) / 3.2, 0.0, 1.0)
			field.set_pixel(column, row, Color(elevation, growth, warmth, length_mix))
			if plan.wheel_marks[index] > 0.0:
				var wear : float = plan.wheel_marks[index] * clampf(0.65 + patch * 0.40 + fine * 0.37, 0.0, 1.0)
				tracks.set_pixel(column, row, Color(wear, 0.0, 0.0))

	# Store the winding tracks separately. Only the soil shader samples them.
	var wear_texture : ImageTexture = ImageTexture.create_from_image(tracks)
	result = ResourceSaver.save(wear_texture, ROAD_WEAR_PATH, ResourceSaver.FLAG_COMPRESS)
	if result != OK:
		return result
	var texture : ImageTexture = ImageTexture.create_from_image(field)
	return ResourceSaver.save(texture, FIELD_TEXTURE_PATH, ResourceSaver.FLAG_COMPRESS)


# Save only the field texture and grass templates, preserving the live map scene.
func bake_grass_assets(terrain : VillageTerrainAndRoads) -> Error:
	var result : Error = bake_meadow_field(terrain)
	if result != OK:
		return result
	for detail_level in range(3):
		var patch : ArrayMesh = create_meadow_patch(detail_level)
		if patch == null or patch.get_surface_count() != 1:
			return ERR_INVALID_DATA
		result = ResourceSaver.save(patch, PATCH_MESH_PATH % detail_level, ResourceSaver.FLAG_COMPRESS)
		if result != OK:
			return result
	return OK


# Attach the field to the full scene builder using the same assets as the grass-only bake.
func build_village_grass_multimesh(parent_node : Node3D, terrain_builder : VillageTerrainAndRoads) -> Node3D:
	var grass_root : Node3D = Node3D.new()
	grass_root.name = "RealisticVillageGrassField"
	parent_node.add_child(grass_root)
	if bake_grass_assets(terrain_builder) != OK:
		push_error("Could not bake the village meadow.")
		return grass_root
	grass_root.set_script(load("res://scripts/village_grass_field_loader.gd"))
	return grass_root


# Helper: compute world 2D polygon corners for any building (including the 90-deg L-shaped Clinic!)
func compute_building_footprint_polygon(building_entry : Dictionary) -> Array:
	var center_x : float = float(building_entry["x"])
	var center_z : float = float(building_entry["z"])
	var rotation_radians : float = deg_to_rad(float(building_entry["rot"]))
	var cosine_r : float = cos(rotation_radians)
	var sine_r : float = sin(rotation_radians)
	var shape_name : String = str(building_entry["shape"])

	var local_corners : Array = []
	if shape_name == "l_clinic":
		local_corners = [
			Vector2(-11.0, -7.5), Vector2(11.0, -7.5), Vector2(11.0, 9.5),
			Vector2(3.5, 9.5), Vector2(3.5, -0.5), Vector2(-11.0, -0.5)
		]
	else:
		var half_w : float = float(building_entry["w"]) * 0.5
		if shape_name == "bridge":
			half_w = 24.5
		var half_d : float = float(building_entry["d"]) * 0.5
		local_corners = [
			Vector2(-half_w, -half_d),
			Vector2(half_w, -half_d),
			Vector2(half_w, half_d),
			Vector2(-half_w, half_d)
		]

	var world_corners : Array = []
	for i in range(local_corners.size()):
		var pt : Vector2 = local_corners[i]
		var rotated_x : float = center_x + (pt.x * cosine_r) - (pt.y * sine_r)
		var rotated_z : float = center_z + (pt.x * sine_r) + (pt.y * cosine_r)
		world_corners.append(Vector2(rotated_x, rotated_z))
	return world_corners


# Append a flat ground-hugging colored line ribbon between two 2D points
func append_flat_ground_stripe(
	surface_tool : SurfaceTool,
	terrain_builder : VillageTerrainAndRoads,
	start_point : Vector2,
	end_point : Vector2,
	stripe_width : float,
	height_above_ground : float,
	vertex_color : Color,
	clamp_above_water : bool
):
	var segment_vector : Vector2 = end_point - start_point
	var segment_length : float = segment_vector.length()
	if segment_length < 0.05:
		return

	var subdivisions : int = max(1, int(ceil(segment_length / 2.0)))
	var perp_right : Vector2 = Vector2(-segment_vector.y, segment_vector.x).normalized() * (stripe_width * 0.5)

	for step_i in range(subdivisions):
		var frac_a : float = float(step_i) / float(subdivisions)
		var frac_b : float = float(step_i + 1) / float(subdivisions)
		var pt_a : Vector2 = start_point.lerp(end_point, frac_a)
		var pt_b : Vector2 = start_point.lerp(end_point, frac_b)

		var a_left : Vector2 = pt_a - perp_right
		var a_right : Vector2 = pt_a + perp_right
		var b_left : Vector2 = pt_b - perp_right
		var b_right : Vector2 = pt_b + perp_right

		var ya_l : float = terrain_builder.sample_terrain_height(a_left.x, a_left.y)
		var ya_r : float = terrain_builder.sample_terrain_height(a_right.x, a_right.y)
		var yb_l : float = terrain_builder.sample_terrain_height(b_left.x, b_left.y)
		var yb_r : float = terrain_builder.sample_terrain_height(b_right.x, b_right.y)

		if clamp_above_water == true:
			ya_l = max(ya_l, terrain_builder.river_water_level_y + 0.15)
			ya_r = max(ya_r, terrain_builder.river_water_level_y + 0.15)
			yb_l = max(yb_l, terrain_builder.river_water_level_y + 0.15)
			yb_r = max(yb_r, terrain_builder.river_water_level_y + 0.15)

		surface_tool.set_color(vertex_color)
		surface_tool.add_vertex(Vector3(a_left.x, ya_l + height_above_ground, a_left.y))
		surface_tool.set_color(vertex_color)
		surface_tool.add_vertex(Vector3(b_left.x, yb_l + height_above_ground, b_left.y))
		surface_tool.set_color(vertex_color)
		surface_tool.add_vertex(Vector3(a_right.x, ya_r + height_above_ground, a_right.y))

		surface_tool.set_color(vertex_color)
		surface_tool.add_vertex(Vector3(a_right.x, ya_r + height_above_ground, a_right.y))
		surface_tool.set_color(vertex_color)
		surface_tool.add_vertex(Vector3(b_left.x, yb_l + height_above_ground, b_left.y))
		surface_tool.set_color(vertex_color)
		surface_tool.add_vertex(Vector3(b_right.x, yb_r + height_above_ground, b_right.y))


# Append a flat ground-hugging triangle (used for directional facing arrows & footprint pads)
func append_flat_ground_triangle(
	surface_tool : SurfaceTool,
	terrain_builder : VillageTerrainAndRoads,
	p0 : Vector2,
	p1 : Vector2,
	p2 : Vector2,
	height_above_ground : float,
	vertex_color : Color,
	clamp_above_water : bool
):
	var y0 : float = terrain_builder.sample_terrain_height(p0.x, p0.y)
	var y1 : float = terrain_builder.sample_terrain_height(p1.x, p1.y)
	var y2 : float = terrain_builder.sample_terrain_height(p2.x, p2.y)
	if clamp_above_water == true:
		y0 = max(y0, terrain_builder.river_water_level_y + 0.15)
		y1 = max(y1, terrain_builder.river_water_level_y + 0.15)
		y2 = max(y2, terrain_builder.river_water_level_y + 0.15)

	surface_tool.set_color(vertex_color)
	surface_tool.add_vertex(Vector3(p0.x, y0 + height_above_ground, p0.y))
	surface_tool.set_color(vertex_color)
	surface_tool.add_vertex(Vector3(p1.x, y1 + height_above_ground, p1.y))
	surface_tool.set_color(vertex_color)
	surface_tool.add_vertex(Vector3(p2.x, y2 + height_above_ground, p2.y))


# Append a flat painted ground ring (used to mark future Tree/Vegetation spots WITHOUT placing 3D trees!)
func append_flat_ground_ring(
	surface_tool : SurfaceTool,
	terrain_builder : VillageTerrainAndRoads,
	center_point : Vector2,
	inner_radius : float,
	outer_radius : float,
	height_above_ground : float,
	vertex_color : Color
):
	var ring_segments : int = 16
	for seg_i in range(ring_segments):
		var angle_a : float = (float(seg_i) / float(ring_segments)) * TAU
		var angle_b : float = (float(seg_i + 1) / float(ring_segments)) * TAU

		var dir_a : Vector2 = Vector2(cos(angle_a), sin(angle_a))
		var dir_b : Vector2 = Vector2(cos(angle_b), sin(angle_b))

		var in_a : Vector2 = center_point + (dir_a * inner_radius)
		var out_a : Vector2 = center_point + (dir_a * outer_radius)
		var in_b : Vector2 = center_point + (dir_b * inner_radius)
		var out_b : Vector2 = center_point + (dir_b * outer_radius)

		append_flat_ground_triangle(surface_tool, terrain_builder, in_a, out_a, out_b, height_above_ground, vertex_color, false)
		append_flat_ground_triangle(surface_tool, terrain_builder, in_a, out_b, in_b, height_above_ground, vertex_color, false)


# Build ALL flat ground architectural markers (Buildings, Front Arrows, Tree Rings, Fence Chalk, Prop Spots)
func build_flat_ground_layout_markers(
	parent_node : Node3D,
	terrain_builder : VillageTerrainAndRoads,
	map_blueprint : Dictionary
) -> Node3D:
	var markers_root : Node3D = Node3D.new()
	markers_root.name = "GroundLayoutMarkers"
	parent_node.add_child(markers_root)

	var solid_lines_surface : SurfaceTool = SurfaceTool.new()
	solid_lines_surface.begin(Mesh.PRIMITIVE_TRIANGLES)

	var translucent_pads_surface : SurfaceTool = SurfaceTool.new()
	translucent_pads_surface.begin(Mesh.PRIMITIVE_TRIANGLES)

	var labels_container : Node3D = Node3D.new()
	labels_container.name = "SiteBlueprintLabels"
	markers_root.add_child(labels_container)

	var buildings_list : Array = map_blueprint["buildings"]
	for i in range(buildings_list.size()):
		var building_entry : Dictionary = buildings_list[i]
		var footprint_poly : Array = compute_building_footprint_polygon(building_entry)
		var zone_color : Color = Color(str(building_entry["zcol"]))
		var shape_name : String = str(building_entry["shape"])
		var is_bridge_or_water : bool = (shape_name == "bridge" or shape_name == "ferry")

		var pad_fill_color : Color = Color(zone_color.r, zone_color.g, zone_color.b, 0.24)
		if shape_name == "l_clinic":
			append_flat_ground_triangle(translucent_pads_surface, terrain_builder, footprint_poly[0], footprint_poly[1], footprint_poly[4], 0.125, pad_fill_color, false)
			append_flat_ground_triangle(translucent_pads_surface, terrain_builder, footprint_poly[0], footprint_poly[4], footprint_poly[5], 0.125, pad_fill_color, false)
			append_flat_ground_triangle(translucent_pads_surface, terrain_builder, footprint_poly[4], footprint_poly[1], footprint_poly[2], 0.125, pad_fill_color, false)
			append_flat_ground_triangle(translucent_pads_surface, terrain_builder, footprint_poly[4], footprint_poly[2], footprint_poly[3], 0.125, pad_fill_color, false)
		elif footprint_poly.size() == 4:
			append_flat_ground_triangle(translucent_pads_surface, terrain_builder, footprint_poly[0], footprint_poly[1], footprint_poly[2], 0.125, pad_fill_color, is_bridge_or_water)
			append_flat_ground_triangle(translucent_pads_surface, terrain_builder, footprint_poly[0], footprint_poly[2], footprint_poly[3], 0.125, pad_fill_color, is_bridge_or_water)

		var outline_color : Color = zone_color.lightened(0.22)
		for edge_idx in range(footprint_poly.size()):
			var p_start : Vector2 = footprint_poly[edge_idx]
			var p_end : Vector2 = footprint_poly[(edge_idx + 1) % footprint_poly.size()]
			append_flat_ground_stripe(solid_lines_surface, terrain_builder, p_start, p_end, 0.34, 0.15, outline_color, is_bridge_or_water)

		var gold_door_color : Color = Color("#FFE24E")
		var magenta_arrow_color : Color = Color("#FF2D95")
		if shape_name == "l_clinic":
			draw_front_door_marker(solid_lines_surface, terrain_builder, footprint_poly[5], footprint_poly[4], float(building_entry["rot"]), gold_door_color, magenta_arrow_color)
			draw_front_door_marker(solid_lines_surface, terrain_builder, footprint_poly[4], footprint_poly[3], float(building_entry["rot"]) + 90.0, gold_door_color, magenta_arrow_color)
		elif footprint_poly.size() == 4 and shape_name != "bridge" and shape_name != "yard" and building_entry.get("is_tent", false) == false:
			draw_front_door_marker(solid_lines_surface, terrain_builder, footprint_poly[2], footprint_poly[3], float(building_entry["rot"]), gold_door_color, magenta_arrow_color)

		var is_minor_tent : bool = building_entry.get("is_tent", false)
		if is_minor_tent == false or str(building_entry["id"]) == "B15T2":
			var label_3d : Label3D = Label3D.new()
			var bx : float = float(building_entry["x"])
			var bz : float = float(building_entry["z"])
			var by : float = terrain_builder.sample_terrain_height(bx, bz)
			if is_bridge_or_water == true:
				by = max(by, terrain_builder.river_water_level_y + 0.35)
			var facing_text : String = str(building_entry["facing_direction"])
			if shape_name == "l_clinic":
				facing_text = "SE+SW"
			if is_minor_tent == true:
				label_3d.text = "3+2 CENTRAL HAAT TENTS"
			else:
				label_3d.text = "#%d %s\n[Faces %s | %.0fx%.0fm]" % [
					int(building_entry["num"]),
					str(building_entry["name"]),
					facing_text,
					float(building_entry["w"]),
					float(building_entry["d"])
				]
			label_3d.position = Vector3(bx, by + 2.4, bz)
			label_3d.billboard = BaseMaterial3D.BILLBOARD_ENABLED
			label_3d.font_size = 54
			label_3d.pixel_size = 0.013
			label_3d.outline_size = 14
			label_3d.modulate = Color("#FFF9E6")
			label_3d.outline_modulate = Color("#181430")
			labels_container.add_child(label_3d)

	var fences_list : Array = map_blueprint["fences_and_walls"]
	for i in range(fences_list.size()):
		var fence_entry : Dictionary = fences_list[i]
		var material_name : String = str(fence_entry["material"])
		var line_color : Color = Color("#D84A40")
		var line_width : float = 0.24
		if material_name == "tin_fence":
			line_color = Color("#7EA6CC")
		elif material_name == "pry_gap":
			line_color = Color("#FFE224")
			line_width = 0.45
		elif material_name == "clinic_wall":
			line_color = Color("#E8F6F2")
		elif material_name == "wooden_fence":
			line_color = Color("#C2874E")
		elif material_name == "bamboo_fence":
			line_color = Color("#65B84B")

		var raw_pts : Array = fence_entry["points"]
		for p_idx in range(raw_pts.size() - 1):
			var p_a : Vector2 = Vector2(float(raw_pts[p_idx][0]), float(raw_pts[p_idx][1]))
			var p_b : Vector2 = Vector2(float(raw_pts[p_idx + 1][0]), float(raw_pts[p_idx + 1][1]))
			append_flat_ground_stripe(solid_lines_surface, terrain_builder, p_a, p_b, line_width, 0.14, line_color, false)

	var vegetation_groups : Array = map_blueprint["vegetation"]
	for g_idx in range(vegetation_groups.size()):
		var veg_group : Dictionary = vegetation_groups[g_idx]
		var species_name : String = str(veg_group["species"])
		var ring_color : Color = Color("#5CA844")
		var outer_r : float = 1.9
		if species_name == "krishnachura":
			ring_color = Color("#F2683C")
			outer_r = 1.8
		elif species_name == "coconut":
			ring_color = Color("#2FA364")
			outer_r = 1.5
		elif species_name == "betel":
			ring_color = Color("#86C957")
			outer_r = 1.15
		elif species_name == "bamboo":
			ring_color = Color("#B5D94A")
			outer_r = 1.75

		var tree_points : Array = veg_group["points"]
		for t_idx in range(tree_points.size()):
			var tp : Array = tree_points[t_idx]
			append_flat_ground_ring(solid_lines_surface, terrain_builder, Vector2(float(tp[0]), float(tp[1])), outer_r - 0.45, outer_r, 0.15, ring_color)

	var props_list : Array = map_blueprint["roadside_props"]
	for i in range(props_list.size()):
		var prop_entry : Dictionary = props_list[i]
		var prop_type : String = str(prop_entry["type"])
		var prop_center : Vector2 = Vector2(float(prop_entry["x"]), float(prop_entry["z"]))
		var prop_color : Color = Color("#00C4B8")
		if prop_type == "tubewell":
			prop_color = Color("#34A2F0")
		elif prop_type == "rickshaw":
			prop_color = Color("#F2AA28")
		elif prop_type == "notice_board":
			prop_color = Color("#FFE04E")
		elif prop_type == "stash":
			prop_color = Color("#FF4CA8")

		append_flat_ground_ring(solid_lines_surface, terrain_builder, prop_center, 0.45, 1.05, 0.15, prop_color)

	var solid_marker_material : StandardMaterial3D = StandardMaterial3D.new()
	solid_marker_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	solid_marker_material.vertex_color_use_as_albedo = true
	solid_marker_material.cull_mode = BaseMaterial3D.CULL_DISABLED

	var solid_lines_node : MeshInstance3D = MeshInstance3D.new()
	solid_lines_node.name = "FlatGroundChalkLines"
	solid_lines_node.mesh = solid_lines_surface.commit()
	solid_lines_node.material_override = solid_marker_material
	solid_lines_node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	markers_root.add_child(solid_lines_node)

	var pad_material : StandardMaterial3D = StandardMaterial3D.new()
	pad_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	pad_material.vertex_color_use_as_albedo = true
	pad_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	pad_material.cull_mode = BaseMaterial3D.CULL_DISABLED

	var pads_node : MeshInstance3D = MeshInstance3D.new()
	pads_node.name = "FlatBuildingFootprintPads"
	pads_node.mesh = translucent_pads_surface.commit()
	pads_node.material_override = pad_material
	pads_node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	markers_root.add_child(pads_node)

	return markers_root


# Helper to paint a gold front-door threshold bar + pink directional facing arrow on the ground
func draw_front_door_marker(
	surface_tool : SurfaceTool,
	terrain_builder : VillageTerrainAndRoads,
	front_corner_a : Vector2,
	front_corner_b : Vector2,
	facing_degrees : float,
	bar_color : Color,
	arrow_color : Color
):
	var bar_start : Vector2 = front_corner_a.lerp(front_corner_b, 0.22)
	var bar_end : Vector2 = front_corner_a.lerp(front_corner_b, 0.78)
	append_flat_ground_stripe(surface_tool, terrain_builder, bar_start, bar_end, 0.58, 0.17, bar_color, false)

	var door_midpoint : Vector2 = (front_corner_a + front_corner_b) * 0.5
	var rad_angle : float = deg_to_rad(facing_degrees)
	var forward_dir : Vector2 = Vector2(-sin(rad_angle), cos(rad_angle))
	var perp_dir : Vector2 = Vector2(-forward_dir.y, forward_dir.x)

	var arrow_tip : Vector2 = door_midpoint + (forward_dir * 2.4)
	var arrow_left : Vector2 = door_midpoint + (forward_dir * 0.55) + (perp_dir * 1.1)
	var arrow_right : Vector2 = door_midpoint + (forward_dir * 0.55) - (perp_dir * 1.1)
	append_flat_ground_triangle(surface_tool, terrain_builder, arrow_tip, arrow_left, arrow_right, 0.175, arrow_color, false)
