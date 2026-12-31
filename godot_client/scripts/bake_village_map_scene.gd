# File: godot_client/scripts/bake_village_map_scene.gd
# Purpose: Headless Godot 4.7 builder script that assembles the complete Village_Map_corruption
#          terrain map (sculpted terrain, instanced concrete road, dirt/concrete
#          roads & courtyards, water, 3D wind grass, Dawson Oaks lighting/sky/grading,
#          and flat ground layout markers) and saves res://scenes/Village_Map_corruption.tscn.
# Usage:   Godot_v4.7.2-stable_win64_console.exe --headless --path E:\0_correption_redo\godot_client --script res://scripts/bake_village_map_scene.gd

extends SceneTree


# Main entry point executed automatically when run via Godot --script
func _initialize():
	print("=== Building Village_Map_corruption 3D Map Scene in Godot 4.7 ===")

	# Ensure output directories exist
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://scenes"))
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://materials"))

	# 1. Load map blueprint JSON coordinates
	var blueprint_file_path : String = "res://data/map_blueprint_coordinates.json"
	var blueprint_file : FileAccess = FileAccess.open(blueprint_file_path, FileAccess.READ)
	if blueprint_file == null:
		push_error("Cannot open blueprint JSON: " + blueprint_file_path)
		quit(1)
		return

	var blueprint_text : String = blueprint_file.get_as_text()
	blueprint_file.close()
	var map_blueprint : Dictionary = JSON.parse_string(blueprint_text)

	# 2. Load terrain heightfield data
	var terrain_and_roads_builder : VillageTerrainAndRoads = VillageTerrainAndRoads.new()
	if terrain_and_roads_builder.load_terrain_height_data() == false:
		push_error("Failed to load terrain heightfield data!")
		quit(1)
		return

	# 3. Create root scene node
	var scene_root : Node3D = Node3D.new()
	scene_root.name = "Village_Map_corruption"

	# 4. Create Dawson Oaks Lighting, Sky, Fog, SSAO & Bloom Rig
	var sun_light : DirectionalLight3D = create_dawson_oaks_sun_light()
	scene_root.add_child(sun_light)

	var world_environment : WorldEnvironment = create_dawson_oaks_world_environment()
	scene_root.add_child(world_environment)

	# 5. Build the sculpted terrain, roads, plazas and water.
	var terrain_node : MeshInstance3D = terrain_and_roads_builder.build_sculpted_terrain_node(scene_root)
	var roads_root : Node3D = terrain_and_roads_builder.build_roads_and_courtyards(scene_root, map_blueprint)
	var water_root : Node3D = terrain_and_roads_builder.build_water_surfaces(scene_root, map_blueprint)

	# Save reusable editable .tres PBR/POM materials so they can be tweaked cleanly in Godot Inspector!
	save_editable_materials(terrain_node, roads_root, water_root)

	# 6. Attach the animated meadow, trees, shoreline reeds, stones and markers.
	var grass_and_markers_builder : VillageGrassAndMarkers = VillageGrassAndMarkers.new()
	var grass_field_root : Node3D = grass_and_markers_builder.build_village_grass_multimesh(scene_root, terrain_and_roads_builder)
	var trees_builder = preload("res://scripts/village_trees_builder.gd").new()
	var village_trees_root : Node3D = trees_builder.build_village_trees_system(scene_root)
	var shoreline_props_builder = preload("res://scripts/village_shoreline_props_builder.gd").new()
	var shoreline_props_root : Node3D = shoreline_props_builder.build_village_shoreline_props(scene_root)
	var ground_markers_root : Node3D = grass_and_markers_builder.build_flat_ground_layout_markers(scene_root, terrain_and_roads_builder, map_blueprint)

	# 7. Create Full-Screen Dawson Oaks Film Grading Post-Process Layer (layer = 1)
	var grading_canvas_layer : CanvasLayer = CanvasLayer.new()
	grading_canvas_layer.name = "DawsonOaksGradingLayer"
	grading_canvas_layer.layer = 1
	scene_root.add_child(grading_canvas_layer)

	var grading_color_rect : ColorRect = ColorRect.new()
	grading_color_rect.name = "DawsonOaksColorGradeRect"
	grading_color_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	grading_color_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var grading_shader : Shader = load("res://shaders/dawson_oaks_grade.gdshader")
	var grading_material : ShaderMaterial = ShaderMaterial.new()
	grading_material.shader = grading_shader
	ResourceSaver.save(grading_material, "res://materials/dawson_oaks_grade_material.tres")
	grading_color_rect.material = load("res://materials/dawson_oaks_grade_material.tres")
	grading_canvas_layer.add_child(grading_color_rect)

	# 8. Create Clean Minimalistic Top Inspection HUD Layer (layer = 10, crisp above film grain!)
	var hud_canvas_layer : CanvasLayer = CanvasLayer.new()
	hud_canvas_layer.name = "InspectorHudLayer"
	hud_canvas_layer.layer = 10
	scene_root.add_child(hud_canvas_layer)

	var hud_panel : PanelContainer = PanelContainer.new()
	hud_panel.name = "TopStatusPanel"
	hud_panel.position = Vector2(14.0, 12.0)
	var hud_style : StyleBoxFlat = StyleBoxFlat.new()
	hud_style.bg_color = Color(0.10, 0.08, 0.16, 0.78)
	hud_style.border_color = Color(0.96, 0.81, 0.61, 0.85)
	hud_style.set_border_width_all(2)
	hud_style.set_corner_radius_all(8)
	hud_style.content_margin_left = 14.0
	hud_style.content_margin_right = 14.0
	hud_style.content_margin_top = 8.0
	hud_style.content_margin_bottom = 8.0
	hud_panel.add_theme_stylebox_override("panel", hud_style)
	hud_canvas_layer.add_child(hud_panel)

	var status_label : Label = Label.new()
	status_label.name = "InspectorStatusLabel"
	status_label.text = "Village_Map_corruption"
	status_label.add_theme_font_size_override("font_size", 15)
	status_label.add_theme_color_override("font_color", Color("#FFF4E0"))
	hud_panel.add_child(status_label)

	# 9. Attach Lighting Controller & Free-Fly Inspector Camera
	var lighting_controller : Node = Node.new()
	lighting_controller.name = "VillageLightingController"
	lighting_controller.set_script(load("res://scripts/village_lighting_controller.gd"))
	lighting_controller.set("sun_directional_light_path", NodePath("../DawsonOaksSunLight"))
	lighting_controller.set("world_environment_path", NodePath("../DawsonOaksWorldEnvironment"))
	lighting_controller.set("grading_overlay_rect_path", NodePath("../DawsonOaksGradingLayer/DawsonOaksColorGradeRect"))
	lighting_controller.set("grass_field_path", NodePath("../RealisticVillageGrassField"))
	scene_root.add_child(lighting_controller)

	var inspector_camera : Camera3D = Camera3D.new()
	inspector_camera.name = "MapInspectorCamera"
	inspector_camera.fov = 56.0
	inspector_camera.near = 0.15
	inspector_camera.far = 900.0
	inspector_camera.current = true
	inspector_camera.position = Vector3(0.0, 92.0, 118.0)
	inspector_camera.rotation_degrees = Vector3(-40.0, 0.0, 0.0)
	inspector_camera.set_script(load("res://scripts/map_inspector_camera.gd"))
	inspector_camera.set("lighting_controller_path", NodePath("../VillageLightingController"))
	inspector_camera.set("ground_markers_root_path", NodePath("../GroundLayoutMarkers"))
	inspector_camera.set("status_banner_label_path", NodePath("../InspectorHudLayer/TopStatusPanel/InspectorStatusLabel"))
	scene_root.add_child(inspector_camera)

	# 10. Assign scene owner recursively so EVERY mesh, collider, label, and HUD node packs cleanly!
	assign_scene_owner_recursively(scene_root, scene_root)

	# 11. Save PackedScene to res://scenes/Village_Map_corruption.tscn
	var packed_scene : PackedScene = PackedScene.new()
	var pack_result : Error = packed_scene.pack(scene_root)
	if pack_result != OK:
		push_error("Failed to pack Village_Map_corruption.tscn: error " + str(pack_result))
		quit(1)
		return

	var save_path : String = "res://scenes/Village_Map_corruption.tscn"
	var save_result : Error = ResourceSaver.save(packed_scene, save_path)
	if save_result != OK:
		push_error("Failed to save Village_Map_corruption.tscn: error " + str(save_result))
		quit(1)
		return

	print("SUCCESS: Baked complete Village_Map_corruption 3D map scene -> " + save_path)
	if grass_field_root != null:
		print("  - Grass field root: " + grass_field_root.name)
	print("  - Ground markers group: " + ground_markers_root.name)
	scene_root.free()
	quit(0)


# Build the low-angle warm apricot-peach afternoon sun matching Dawson Oaks Trailer Park
func create_dawson_oaks_sun_light() -> DirectionalLight3D:
	var sun_light : DirectionalLight3D = DirectionalLight3D.new()
	sun_light.name = "DawsonOaksSunLight"
	sun_light.rotation_degrees = Vector3(-22.0, -52.0, 0.0)
	sun_light.light_color = Color("#F6CE9B")
	sun_light.light_energy = 1.45
	sun_light.shadow_enabled = true
	sun_light.shadow_blur = 2.2
	sun_light.shadow_opacity = 0.72
	sun_light.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
	sun_light.directional_shadow_max_distance = 260.0
	return sun_light


# Build the warm dusty-rose/peach sky, ACES tonemap, SSAO, bloom, and atmospheric haze
func create_dawson_oaks_world_environment() -> WorldEnvironment:
	var sky_material : ProceduralSkyMaterial = ProceduralSkyMaterial.new()
	sky_material.sky_top_color = Color("#9B7C6C")
	sky_material.sky_horizon_color = Color("#EABC95")
	sky_material.sky_curve = 0.22
	sky_material.ground_bottom_color = Color("#382823")
	sky_material.ground_horizon_color = Color("#C49F87")
	sky_material.sun_angle_max = 28.0
	sky_material.sun_curve = 0.14

	var village_sky : Sky = Sky.new()
	village_sky.sky_material = sky_material

	var environment_resource : Environment = Environment.new()
	environment_resource.background_mode = Environment.BG_SKY
	environment_resource.sky = village_sky

	# Warm ambient bounce so shaded areas stay soft and plum-tinted instead of cold grey
	environment_resource.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	environment_resource.ambient_light_color = Color("#C49F87")
	environment_resource.ambient_light_energy = 0.65
	environment_resource.ambient_light_sky_contribution = 0.72

	# Filmic ACES tonemap with creamy highlight roll-off
	environment_resource.tonemap_mode = Environment.TONE_MAPPER_ACES
	environment_resource.tonemap_exposure = 1.05
	environment_resource.tonemap_white = 6.0

	# Soft SSAO grounding
	environment_resource.ssao_enabled = true
	environment_resource.ssao_radius = 1.4
	environment_resource.ssao_intensity = 1.1

	# Subtle warm halation glow
	environment_resource.glow_enabled = true
	environment_resource.glow_intensity = 0.42
	environment_resource.glow_strength = 0.85
	environment_resource.glow_bloom = 0.14
	environment_resource.glow_hdr_threshold = 0.92
	environment_resource.glow_blend_mode = Environment.GLOW_BLEND_MODE_SOFTLIGHT

	# Warm dusty-rose distance fog
	environment_resource.fog_enabled = true
	environment_resource.fog_mode = Environment.FOG_MODE_DEPTH
	environment_resource.fog_light_color = Color("#D4A694")
	environment_resource.fog_sun_scatter = 0.35
	environment_resource.fog_depth_begin = 42.0
	environment_resource.fog_depth_end = 260.0
	environment_resource.fog_density = 0.0065

	# Gentle earthy color balance
	environment_resource.adjustment_enabled = true
	environment_resource.adjustment_brightness = 1.02
	environment_resource.adjustment_contrast = 0.96
	environment_resource.adjustment_saturation = 0.88

	var world_env_node : WorldEnvironment = WorldEnvironment.new()
	world_env_node.name = "DawsonOaksWorldEnvironment"
	world_env_node.environment = environment_resource
	return world_env_node


# Save core PBR/POM materials AND large geometry meshes as compact binary .res files!
func save_editable_materials(terrain_node : MeshInstance3D, roads_root : Node3D, water_root : Node3D):
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://meshes"))
	if terrain_node != null:
		if terrain_node.mesh != null:
			ResourceSaver.save(terrain_node.mesh, "res://meshes/village_terrain_mesh.res")
			terrain_node.mesh = load("res://meshes/village_terrain_mesh.res")
		save_trimesh_collision_as_binary(terrain_node, "res://meshes/village_terrain_collision.res")

	# Keep the authored ground references intact. The dirt road and terrain
	# deliberately share a single instance of the same soil material.
	var material_map : Dictionary = {
		"CollectorDirtRoadsAndMarketPlaza_POM": "res://materials/village_terrain_material.tres",
		"ConcreteCivicCourtyards_POM": "res://materials/concrete_courtyard_pom.tres"
	}
	for node_name in material_map.keys():
		var mesh_child : MeshInstance3D = roads_root.get_node_or_null(node_name)
		if mesh_child != null:
			if mesh_child.mesh != null:
				var mesh_res_path : String = "res://meshes/" + node_name.to_lower() + "_mesh.res"
				ResourceSaver.save(mesh_child.mesh, mesh_res_path)
				mesh_child.mesh = load(mesh_res_path)
			save_trimesh_collision_as_binary(mesh_child, "res://meshes/" + node_name.to_lower() + "_collision.res")
			if mesh_child.material_override != null:
				var target_path : String = material_map[node_name]
				if mesh_child.material_override.resource_path.is_empty():
					ResourceSaver.save(mesh_child.material_override, target_path)
				mesh_child.material_override = load(target_path)

	var river_child : MeshInstance3D = water_root.get_node_or_null("VillageRiverWater")
	if river_child != null and river_child.material_override != null:
		ResourceSaver.save(river_child.material_override, "res://materials/village_water_material.tres")
		var shared_water_mat : Material = load("res://materials/village_water_material.tres")
		for idx in range(water_root.get_child_count()):
			var w_child : Node = water_root.get_child(idx)
			if w_child is MeshInstance3D:
				w_child.material_override = shared_water_mat


# Save generated StaticBody3D trimesh collision shape as a compact binary .res file
func save_trimesh_collision_as_binary(mesh_owner : MeshInstance3D, save_res_path : String):
	for i in range(mesh_owner.get_child_count()):
		var body_child : Node = mesh_owner.get_child(i)
		if body_child is StaticBody3D:
			for j in range(body_child.get_child_count()):
				var shape_child : Node = body_child.get_child(j)
				if shape_child is CollisionShape3D and shape_child.shape != null:
					ResourceSaver.save(shape_child.shape, save_res_path)
					shape_child.shape = load(save_res_path)
					return


# Recursively assign scene owner so PackedScene includes all generated children
func assign_scene_owner_recursively(current_node : Node, root_owner : Node):
	for i in range(current_node.get_child_count()):
		var child_node : Node = current_node.get_child(i)
		child_node.owner = root_owner
		# The concrete road owns its baked sections and walking surface.
		if not child_node.scene_file_path.is_empty():
			continue
		assign_scene_owner_recursively(child_node, root_owner)
