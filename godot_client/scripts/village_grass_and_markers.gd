# File: godot_client/scripts/village_grass_and_markers.gd
# Purpose: Builds the ultra-dense multi-species short village grass meshes (LOD0 close plush
#          turf with fine blades, wide low cushion blades, slender shoots, and tiny meadow
#          clover leaves; LOD1 seamless mid-range turf) and editable .tres shader materials,
#          PLUS toggleable flat ground architectural markers for all 42 buildings, fences,
#          trees, and future props.

extends RefCounted
class_name VillageGrassAndMarkers


# Helper: append a silky 3-segment curved grass blade (5 triangles) with slender natural width,
# smooth cubic arch (ZERO chunky low-poly triangle kinks!), pinched root, and needle tip!
func append_silky_3seg_short_blade(
	surface_tool : SurfaceTool,
	root_origin : Vector3,
	lean_direction_xz : Vector2,
	blade_height : float,
	blade_width : float,
	arch_reach_ratio : float,
	blade_vertex_color : Color
):
	var side_dir_xz : Vector2 = Vector2(-lean_direction_xz.y, lean_direction_xz.x)
	var arch_reach : float = blade_height * arch_reach_ratio

	# 4 height stations along a smooth botanical curve: root(0.0) -> lower(0.36) -> upper(0.70) -> needle tip(1.0)
	var prev_left : Vector3 = Vector3.ZERO
	var prev_right : Vector3 = Vector3.ZERO
	var prev_v : float = 1.0

	var t_steps : Array = [0.0, 0.36, 0.70, 1.0]
	var width_profile : Array = [0.42, 0.50, 0.32, 0.0]

	for step_idx in range(4):
		var height_t : float = t_steps[step_idx]
		var forward_dist : float = (height_t * height_t) * arch_reach
		var vertical_y : float = -0.012 + (blade_height * (height_t - (0.12 * height_t * height_t * height_t)))
		var center_pt : Vector3 = Vector3(
			root_origin.x + (lean_direction_xz.x * forward_dist),
			vertical_y,
			root_origin.z + (lean_direction_xz.y * forward_dist)
		)
		var cur_v : float = 1.0 - height_t

		if step_idx < 3:
			var half_w : float = blade_width * width_profile[step_idx]
			var cur_left : Vector3 = center_pt - Vector3(side_dir_xz.x * half_w, 0.0, side_dir_xz.y * half_w)
			var cur_right : Vector3 = center_pt + Vector3(side_dir_xz.x * half_w, 0.0, side_dir_xz.y * half_w)

			if step_idx > 0:
				surface_tool.set_color(blade_vertex_color)
				surface_tool.set_uv(Vector2(0.0, prev_v))
				surface_tool.add_vertex(prev_left)
				surface_tool.set_color(blade_vertex_color)
				surface_tool.set_uv(Vector2(1.0, prev_v))
				surface_tool.add_vertex(prev_right)
				surface_tool.set_color(blade_vertex_color)
				surface_tool.set_uv(Vector2(0.0, cur_v))
				surface_tool.add_vertex(cur_left)

				surface_tool.set_color(blade_vertex_color)
				surface_tool.set_uv(Vector2(1.0, prev_v))
				surface_tool.add_vertex(prev_right)
				surface_tool.set_color(blade_vertex_color)
				surface_tool.set_uv(Vector2(1.0, cur_v))
				surface_tool.add_vertex(cur_right)
				surface_tool.set_color(blade_vertex_color)
				surface_tool.set_uv(Vector2(0.0, cur_v))
				surface_tool.add_vertex(cur_left)

			prev_left = cur_left
			prev_right = cur_right
			prev_v = cur_v
		else:
			# Needle-pointed graceful blade tip
			surface_tool.set_color(blade_vertex_color)
			surface_tool.set_uv(Vector2(0.0, prev_v))
			surface_tool.add_vertex(prev_left)
			surface_tool.set_color(blade_vertex_color)
			surface_tool.set_uv(Vector2(1.0, prev_v))
			surface_tool.add_vertex(prev_right)
			surface_tool.set_color(blade_vertex_color)
			surface_tool.set_uv(Vector2(0.5, 0.0))
			surface_tool.add_vertex(center_pt)


# Helper: append a lightweight 2-segment curved grass blade (3 triangles) for LOD1 & LOD2 mid/far rings!
func append_curved_short_blade(
	surface_tool : SurfaceTool,
	root_origin : Vector3,
	lean_direction_xz : Vector2,
	blade_height : float,
	blade_width : float,
	arch_reach_ratio : float,
	blade_vertex_color : Color
):
	var side_dir_xz : Vector2 = Vector2(-lean_direction_xz.y, lean_direction_xz.x)
	var arch_reach : float = blade_height * arch_reach_ratio

	var root_center : Vector3 = Vector3(root_origin.x, -0.012, root_origin.z)
	var root_half_w : float = blade_width * 0.44
	var root_left : Vector3 = root_center - Vector3(side_dir_xz.x * root_half_w, 0.0, side_dir_xz.y * root_half_w)
	var root_right : Vector3 = root_center + Vector3(side_dir_xz.x * root_half_w, 0.0, side_dir_xz.y * root_half_w)

	var mid_forward : float = arch_reach * 0.34
	var mid_center : Vector3 = root_origin + Vector3(lean_direction_xz.x * mid_forward, blade_height * 0.56, lean_direction_xz.y * mid_forward)
	var mid_half_w : float = blade_width * 0.48
	var mid_left : Vector3 = mid_center - Vector3(side_dir_xz.x * mid_half_w, 0.0, side_dir_xz.y * mid_half_w)
	var mid_right : Vector3 = mid_center + Vector3(side_dir_xz.x * mid_half_w, 0.0, side_dir_xz.y * mid_half_w)

	var tip_center : Vector3 = root_origin + Vector3(lean_direction_xz.x * arch_reach, blade_height * 0.92, lean_direction_xz.y * arch_reach)

	surface_tool.set_color(blade_vertex_color)
	surface_tool.set_uv(Vector2(0.0, 1.0))
	surface_tool.add_vertex(root_left)
	surface_tool.set_color(blade_vertex_color)
	surface_tool.set_uv(Vector2(1.0, 1.0))
	surface_tool.add_vertex(root_right)
	surface_tool.set_color(blade_vertex_color)
	surface_tool.set_uv(Vector2(0.0, 0.46))
	surface_tool.add_vertex(mid_left)

	surface_tool.set_color(blade_vertex_color)
	surface_tool.set_uv(Vector2(1.0, 1.0))
	surface_tool.add_vertex(root_right)
	surface_tool.set_color(blade_vertex_color)
	surface_tool.set_uv(Vector2(1.0, 0.46))
	surface_tool.add_vertex(mid_right)
	surface_tool.set_color(blade_vertex_color)
	surface_tool.set_uv(Vector2(0.0, 0.46))
	surface_tool.add_vertex(mid_left)

	surface_tool.set_color(blade_vertex_color)
	surface_tool.set_uv(Vector2(0.0, 0.46))
	surface_tool.add_vertex(mid_left)
	surface_tool.set_color(blade_vertex_color)
	surface_tool.set_uv(Vector2(1.0, 0.46))
	surface_tool.add_vertex(mid_right)
	surface_tool.set_color(blade_vertex_color)
	surface_tool.set_uv(Vector2(0.5, 0.0))
	surface_tool.add_vertex(tip_center)


# Helper: append a low rounded broadleaf / clover leaf (2-triangle diamond) nestled inside the short turf!
func append_broadleaf_clover_leaf(
	surface_tool : SurfaceTool,
	stem_base : Vector3,
	outward_dir_xz : Vector2,
	leaf_height : float,
	leaf_length : float,
	leaf_width : float,
	leaf_vertex_color : Color
):
	var side_dir_xz : Vector2 = Vector2(-outward_dir_xz.y, outward_dir_xz.x)
	var base_pt : Vector3 = Vector3(stem_base.x, leaf_height * 0.32, stem_base.z)
	var mid_pt : Vector3 = stem_base + Vector3(outward_dir_xz.x * (leaf_length * 0.55), leaf_height, outward_dir_xz.y * (leaf_length * 0.55))
	var tip_pt : Vector3 = stem_base + Vector3(outward_dir_xz.x * leaf_length, leaf_height * 0.84, outward_dir_xz.y * leaf_length)
	var left_pt : Vector3 = mid_pt - Vector3(side_dir_xz.x * (leaf_width * 0.5), 0.008, side_dir_xz.y * (leaf_width * 0.5))
	var right_pt : Vector3 = mid_pt + Vector3(side_dir_xz.x * (leaf_width * 0.5), 0.008, side_dir_xz.y * (leaf_width * 0.5))

	surface_tool.set_color(leaf_vertex_color)
	surface_tool.set_uv(Vector2(0.5, 0.90))
	surface_tool.add_vertex(base_pt)
	surface_tool.set_color(leaf_vertex_color)
	surface_tool.set_uv(Vector2(0.0, 0.42))
	surface_tool.add_vertex(left_pt)
	surface_tool.set_color(leaf_vertex_color)
	surface_tool.set_uv(Vector2(1.0, 0.42))
	surface_tool.add_vertex(right_pt)

	surface_tool.set_color(leaf_vertex_color)
	surface_tool.set_uv(Vector2(0.0, 0.42))
	surface_tool.add_vertex(left_pt)
	surface_tool.set_color(leaf_vertex_color)
	surface_tool.set_uv(Vector2(0.5, 0.05))
	surface_tool.add_vertex(tip_pt)
	surface_tool.set_color(leaf_vertex_color)
	surface_tool.set_uv(Vector2(1.0, 0.42))
	surface_tool.add_vertex(right_pt)


# Build LOD0 Hero Ultra-Dense Plush Short Turf Cushion (44 silky slender 3-segment blades + 6 clover leaves!)
# Yields ~869 silky individual grass blades & clover leaves per m^2 right around the player!
func create_dense_short_turf_lod0_mesh(random_seed_value : int) -> ArrayMesh:
	var surface_tool : SurfaceTool = SurfaceTool.new()
	surface_tool.begin(Mesh.PRIMITIVE_TRIANGLES)

	var rng : RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = random_seed_value

	# Gentle shared local clump flow direction so tufts look softly groomed (not prickly hedgehogs!)
	var clump_groom_dir : Vector2 = Vector2(0.84, 0.54)

	# 1. 24x Silky Slender Short Meadow Blades (0.11m - 0.21m tall, slender 1.2-1.8cm width, 3 smooth segments!)
	for fine_idx in range(24):
		var angle_rad : float = (float(fine_idx) / 24.0) * TAU + rng.randf_range(-0.28, 0.28)
		var radius_m : float = sqrt(rng.randf()) * 0.22
		var root_pos : Vector3 = Vector3(cos(angle_rad) * radius_m, 0.0, sin(angle_rad) * radius_m)
		var radial_dir : Vector2 = Vector2(cos(angle_rad), sin(angle_rad))
		var lean_dir : Vector2 = (radial_dir * 0.58 + clump_groom_dir * 0.55 + Vector2(rng.randf_range(-0.32, 0.32), rng.randf_range(-0.32, 0.32))).normalized()

		var blade_h : float = rng.randf_range(0.11, 0.21)
		var blade_w : float = rng.randf_range(0.012, 0.018)
		var arch_ratio : float = rng.randf_range(0.32, 0.56)
		var species_code : float = rng.randf_range(0.06, 0.62)
		var vcol : Color = Color(species_code, rng.randf_range(0.20, 0.90), rng.randf(), rng.randf_range(0.68, 0.92))
		append_silky_3seg_short_blade(surface_tool, root_pos, lean_dir, blade_h, blade_w, arch_ratio, vcol)

	# 2. 14x Low Soft Understory Cushion Blades (0.06m - 0.13m tall, 1.8-2.6cm width, soft horizontal splay!)
	for cushion_idx in range(14):
		var angle_rad : float = (float(cushion_idx) / 14.0) * TAU + rng.randf_range(-0.32, 0.32)
		var radius_m : float = rng.randf_range(0.04, 0.24)
		var root_pos : Vector3 = Vector3(cos(angle_rad) * radius_m, 0.0, sin(angle_rad) * radius_m)
		var radial_dir : Vector2 = Vector2(cos(angle_rad), sin(angle_rad))
		var lean_dir : Vector2 = (radial_dir * 0.72 + clump_groom_dir * 0.35).normalized()

		var blade_h : float = rng.randf_range(0.06, 0.13)
		var blade_w : float = rng.randf_range(0.018, 0.026)
		var arch_ratio : float = rng.randf_range(0.58, 0.88)
		var species_code : float = rng.randf_range(0.10, 0.46)
		var vcol : Color = Color(species_code, rng.randf_range(0.15, 0.72), rng.randf(), rng.randf_range(0.36, 0.55))
		append_silky_3seg_short_blade(surface_tool, root_pos, lean_dir, blade_h, blade_w, arch_ratio, vcol)

	# 3. 6x Slender Delicate Wild Tip Shoots (0.20m - 0.28m tall -> silky natural sunlit tips!)
	for shoot_idx in range(6):
		var angle_rad : float = (float(shoot_idx) / 6.0) * TAU + rng.randf_range(-0.45, 0.45)
		var radius_m : float = rng.randf_range(0.02, 0.16)
		var root_pos : Vector3 = Vector3(cos(angle_rad) * radius_m, 0.0, sin(angle_rad) * radius_m)
		var radial_dir : Vector2 = Vector2(cos(angle_rad), sin(angle_rad))
		var lean_dir : Vector2 = (radial_dir * 0.45 + clump_groom_dir * 0.65).normalized()

		var blade_h : float = rng.randf_range(0.20, 0.28)
		var blade_w : float = rng.randf_range(0.010, 0.014)
		var arch_ratio : float = rng.randf_range(0.42, 0.66)
		var vcol : Color = Color(rng.randf_range(0.45, 0.68), rng.randf_range(0.52, 0.96), rng.randf(), 1.0)
		append_silky_3seg_short_blade(surface_tool, root_pos, lean_dir, blade_h, blade_w, arch_ratio, vcol)

	# 4. 2x Miniature 3-Leaf Meadow Clover Rosettes (6 tiny rounded deep-green leaves!)
	for rosette_idx in range(2):
		var rosette_angle : float = (float(rosette_idx) * PI) + rng.randf_range(-0.6, 0.6)
		var rosette_radius : float = rng.randf_range(0.06, 0.20)
		var stem_pos : Vector3 = Vector3(cos(rosette_angle) * rosette_radius, 0.0, sin(rosette_angle) * rosette_radius)
		var base_leaf_rot : float = rng.randf_range(0.0, TAU)
		var rosette_h : float = rng.randf_range(0.042, 0.080)
		for petal_idx in range(3):
			var petal_ang : float = base_leaf_rot + (float(petal_idx) * (TAU / 3.0)) + rng.randf_range(-0.20, 0.20)
			var petal_dir : Vector2 = Vector2(cos(petal_ang), sin(petal_ang))
			var leaf_col : Color = Color(0.92, rng.randf_range(0.32, 0.76), rng.randf(), 0.28)
			append_broadleaf_clover_leaf(surface_tool, stem_pos, petal_dir, rosette_h, rng.randf_range(0.036, 0.056), rng.randf_range(0.028, 0.042), leaf_col)

	surface_tool.generate_normals()
	surface_tool.generate_tangents()
	return surface_tool.commit()


# Build LOD1 Mid-Near Dense Short Turf Mesh (24 slender 2-segment curved blades = 72 tris!)
func create_dense_short_turf_lod1_mesh(random_seed_value : int) -> ArrayMesh:
	var surface_tool : SurfaceTool = SurfaceTool.new()
	surface_tool.begin(Mesh.PRIMITIVE_TRIANGLES)

	var rng : RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = random_seed_value
	var clump_groom_dir : Vector2 = Vector2(0.84, 0.54)

	for blade_idx in range(24):
		var angle_rad : float = (float(blade_idx) / 24.0) * TAU + rng.randf_range(-0.30, 0.30)
		var radius_m : float = sqrt(rng.randf()) * 0.36
		var root_pos : Vector3 = Vector3(cos(angle_rad) * radius_m, 0.0, sin(angle_rad) * radius_m)
		var radial_dir : Vector2 = Vector2(cos(angle_rad), sin(angle_rad))
		var lean_dir : Vector2 = (radial_dir * 0.58 + clump_groom_dir * 0.52).normalized()

		var blade_h : float = rng.randf_range(0.10, 0.24)
		var blade_w : float = rng.randf_range(0.022, 0.034)
		var arch_ratio : float = rng.randf_range(0.36, 0.62)
		var species_code : float = rng.randf_range(0.08, 0.66)
		var vcol : Color = Color(species_code, rng.randf_range(0.22, 0.90), rng.randf(), rng.randf_range(0.55, 0.92))
		append_curved_short_blade(surface_tool, root_pos, lean_dir, blade_h, blade_w, arch_ratio, vcol)

	surface_tool.generate_normals()
	surface_tool.generate_tangents()
	return surface_tool.commit()


# Build LOD2 Far Seamless Short Turf Mesh (14 fuller 2-segment curved blades = 42 tris!)
func create_dense_short_turf_lod2_mesh(random_seed_value : int) -> ArrayMesh:
	var surface_tool : SurfaceTool = SurfaceTool.new()
	surface_tool.begin(Mesh.PRIMITIVE_TRIANGLES)

	var rng : RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = random_seed_value
	var clump_groom_dir : Vector2 = Vector2(0.84, 0.54)

	for blade_idx in range(14):
		var angle_rad : float = (float(blade_idx) / 14.0) * TAU + rng.randf_range(-0.30, 0.30)
		var radius_m : float = sqrt(rng.randf()) * 0.66
		var root_pos : Vector3 = Vector3(cos(angle_rad) * radius_m, 0.0, sin(angle_rad) * radius_m)
		var radial_dir : Vector2 = Vector2(cos(angle_rad), sin(angle_rad))
		var lean_dir : Vector2 = (radial_dir * 0.55 + clump_groom_dir * 0.55).normalized()

		var blade_h : float = rng.randf_range(0.12, 0.25)
		var blade_w : float = rng.randf_range(0.044, 0.068)
		var arch_ratio : float = rng.randf_range(0.38, 0.62)
		var species_code : float = rng.randf_range(0.12, 0.65)
		var vcol : Color = Color(species_code, rng.randf_range(0.24, 0.88), rng.randf(), rng.randf_range(0.55, 0.88))
		append_curved_short_blade(surface_tool, root_pos, lean_dir, blade_h, blade_w, arch_ratio, vcol)

	surface_tool.generate_normals()
	surface_tool.generate_tangents()
	return surface_tool.commit()


# Build & save our 3-Ring LOD0/LOD1/LOD2 dense short grass meshes & ShaderMaterials, and attach live GPU streamer!
func build_village_grass_multimesh(parent_node : Node3D, terrain_builder : VillageTerrainAndRoads) -> Node3D:
	var grass_root : Node3D = Node3D.new()
	grass_root.name = "RealisticVillageGrassField"
	parent_node.add_child(grass_root)

	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://meshes"))
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://materials"))

	# Build & save compact binary LOD0 (hero silky 3-seg), LOD1 (mid-near), & LOD2 (far) meshes
	var turf_lod0_mesh : ArrayMesh = create_dense_short_turf_lod0_mesh(370101)
	var turf_lod1_mesh : ArrayMesh = create_dense_short_turf_lod1_mesh(370202)
	var turf_lod2_mesh : ArrayMesh = create_dense_short_turf_lod2_mesh(370303)
	ResourceSaver.save(turf_lod0_mesh, "res://meshes/dense_short_turf_lod0.res")
	ResourceSaver.save(turf_lod1_mesh, "res://meshes/dense_short_turf_lod1.res")
	ResourceSaver.save(turf_lod2_mesh, "res://meshes/dense_short_turf_lod2.res")

	var blade_albedo_tex : Texture2D = terrain_builder.load_texture_resource("res://textures/grass_packs/Grass1_Mat_diffuse.png")
	var grass_mask_tex : Texture2D = terrain_builder.load_texture_resource("res://textures/map_generated/grass_mask.png")
	var grass_shader : Shader = load("res://shaders/village_grass.gdshader")

	# Ring 0 Material (Hero Ultra-Close Silky Plush Carpet: 0m -> 13.8m, ~869 blades & leaves/m^2!)
	var lod0_material : ShaderMaterial = ShaderMaterial.new()
	lod0_material.shader = grass_shader
	lod0_material.set_shader_parameter("blade_albedo_texture", blade_albedo_tex)
	lod0_material.set_shader_parameter("grass_mask_texture", grass_mask_tex)
	lod0_material.set_shader_parameter("instance_grid_spacing", 7.2 / 30.0)
	lod0_material.set_shader_parameter("ring_inner_fade_start", 0.0)
	lod0_material.set_shader_parameter("ring_inner_fade_end", 0.0)
	lod0_material.set_shader_parameter("ring_outer_fade_start", 10.5)
	lod0_material.set_shader_parameter("ring_outer_fade_end", 13.8)
	lod0_material.set_shader_parameter("wind_gust_max_radians", 0.36)
	ResourceSaver.save(lod0_material, "res://materials/village_dense_short_grass_lod0.tres")

	# Ring 1 Material (Mid-Near Dense Turf: seamless cross-fade 10.2m -> 34.5m)
	var lod1_material : ShaderMaterial = ShaderMaterial.new()
	lod1_material.shader = grass_shader
	lod1_material.set_shader_parameter("blade_albedo_texture", blade_albedo_tex)
	lod1_material.set_shader_parameter("grass_mask_texture", grass_mask_tex)
	lod1_material.set_shader_parameter("instance_grid_spacing", 18.0 / 38.0)
	lod1_material.set_shader_parameter("ring_inner_fade_start", 10.2)
	lod1_material.set_shader_parameter("ring_inner_fade_end", 13.6)
	lod1_material.set_shader_parameter("ring_outer_fade_start", 28.0)
	lod1_material.set_shader_parameter("ring_outer_fade_end", 34.5)
	lod1_material.set_shader_parameter("wind_gust_max_radians", 0.34)
	ResourceSaver.save(lod1_material, "res://materials/village_dense_short_grass_lod1.tres")

	# Ring 2 Material (Far Seamless Meadow Carpet: cross-fade 27.5m -> 80.0m)
	var lod2_material : ShaderMaterial = ShaderMaterial.new()
	lod2_material.shader = grass_shader
	lod2_material.set_shader_parameter("blade_albedo_texture", blade_albedo_tex)
	lod2_material.set_shader_parameter("grass_mask_texture", grass_mask_tex)
	lod2_material.set_shader_parameter("instance_grid_spacing", 42.0 / 38.0)
	lod2_material.set_shader_parameter("ring_inner_fade_start", 27.5)
	lod2_material.set_shader_parameter("ring_inner_fade_end", 34.0)
	lod2_material.set_shader_parameter("ring_outer_fade_start", 64.0)
	lod2_material.set_shader_parameter("ring_outer_fade_end", 80.0)
	lod2_material.set_shader_parameter("wind_gust_max_radians", 0.32)
	ResourceSaver.save(lod2_material, "res://materials/village_dense_short_grass_lod2.tres")

	# Attach live @tool 3-ring GPU heightmap-driven streamer script!
	grass_root.set_script(load("res://scripts/village_grass_field_loader.gd"))

	print("  - 3-Ring Silky Ultra-Dense Short Grass System Baked:")
	print("      Ring 0 Hero (0-14m):   50 slender 3-seg blades & clover / tuft (~869 elements/m^2!)")
	print("      Ring 1 Mid (10-35m):   24 slender 2-seg blades / tuft")
	print("      Ring 2 Far (28-80m):   14 fuller blades / tuft -> melts into Grass001+Grass004+Ground048")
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
