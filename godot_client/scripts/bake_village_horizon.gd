# File: godot_client/scripts/bake_village_horizon.gd
# Photograph groups of the village's imported trees, bushes and tin houses.
# Run offline with a graphics driver. Nothing here runs in a playable scene.
extends SceneTree

const Buildings = preload("res://scripts/village_buildings_loader.gd")
const Batches = preload("res://scripts/village_tree_batches.gd")
const OUTPUT : String = "res://textures/village_canopy/distant_groves.png"
const TREES : Array = ["broadleaf_a", "broadleaf_b", "broadleaf_c", "broadleaf_d"]
const FRAME_SIZE : Vector2i = Vector2i(1024, 256)
const FULL_FRAME : Rect2i = Rect2i(Vector2i.ZERO, FRAME_SIZE)

var buildings : Buildings
var random : RandomNumberGenerator = RandomNumberGenerator.new()


# A transparent viewport needs a real renderer. Leave a prior bake intact
# when the driver is unavailable.
func _initialize():
	if DisplayServer.get_name() == "headless":
		push_error("The grove atlas needs a graphics driver.")
		quit(1)
		return
	call_deferred("bake")


# Frame a 96 by 24 metre strip. The ground is 1.5 metres above the bottom
# so that each group can be sunk into a sloping field without a straight cut.
func create_studio() -> SubViewport:
	var studio : SubViewport = SubViewport.new()
	studio.size = FRAME_SIZE * 2
	studio.transparent_bg = true
	studio.own_world_3d = true
	studio.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	studio.mesh_lod_threshold = 0.0
	root.add_child(studio)
	var camera : Camera3D = Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = 24.0
	camera.position = Vector3(0.0, 10.5, 55.0)
	studio.add_child(camera)
	var light : DirectionalLight3D = DirectionalLight3D.new()
	light.rotation_degrees = Vector3(-52.0, -27.0, 0.0)
	light.light_energy = 1.55
	light.shadow_enabled = true
	light.directional_shadow_max_distance = 100.0
	studio.add_child(light)
	var lighting : Environment = Environment.new()
	lighting.background_mode = Environment.BG_COLOR
	lighting.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	lighting.ambient_light_color = Color(0.92, 0.96, 1.0)
	lighting.ambient_light_energy = 1.40
	camera.environment = lighting
	return studio


# Each photograph has different spacing and roof positions. The first
# four have larger openings. The last four form a deeper line of woods.
func compose_grove(index : int) -> Node3D:
	var group : Node3D = Node3D.new()
	var batches : Batches = Batches.new()
	var dense : bool = index >= 4
	var gap : float = [-17.0, 9.0, 1.0, 24.0, -10.0, 21.0, 8.0, -25.0][index]
	var rows : int = 2
	if dense:
		rows = 3
	for row in range(rows):
		var offset : float = random.randf_range(-39.0, -35.0)
		while offset < 39.0:
			var space : float = absf(offset - gap)
			var next : float = random.randf_range(4.0, 8.2)
			if not dense and (space < 8.0 or random.randf() < 0.18):
				offset += next
				continue
			var size : float = random.randf_range(0.64, 1.10) + float(row) * 0.17
			if absf(offset) > 35.0:
				size = minf(size, 0.88)
			var depth : float = random.randf_range(-1.9, 1.9) - row * 6.0
			var tree : String = TREES[random.randi_range(0, TREES.size() - 1)]
			add_plant(batches, tree, offset, depth, size)
			offset += next
	if index in [0, 1, 3, 5, 6]:
		var angle : float = random.randf_range(-42.0, 42.0)
		buildings.spawn_hybrid_village_homestead(group, "Tin", gap, 4.8, angle)
		if index in [0, 3, 6]:
			buildings.spawn_hybrid_village_homestead(group, "Second", gap - 9.5, 4.3, -angle)
	# Irregular shrubs hide the trunks' feet, preserving holes for the sky.
	for number in range(110):
		var along : float = random.randf_range(-41.0, 41.0)
		if not dense and absf(along - gap) < 6.0 and number % 3 != 0:
			continue
		add_plant(batches, "hedgerow", along, random.randf_range(4.9, 10.2), random.randf_range(0.75, 2.45))
	batches.populate(group, false)
	return group


# Use the same mesh, pivot and material bindings as the playable map.
func add_plant(batches : Batches, model : String, along : float, depth : float, size : float):
	var orientation : Basis = Basis(Vector3.UP, random.randf_range(0.0, TAU))
	var position : Vector3 = Vector3(along, -0.09, depth)
	batches.add_tree(model, Transform3D(orientation.scaled(Vector3.ONE * size), position))


# Supersample leaf edges and keep the empty border of each cell transparent
# so texture filtering cannot pull a second skyline across a gap.
func bake():
	random.seed = 19230405
	buildings = Buildings.new()
	buildings.cached_homestead_pom_scene = load(buildings.HOMESTEAD_POM_MODEL_PATH)
	buildings.cached_homestead_curved_scene = load(buildings.HOMESTEAD_CURVED_MODEL_PATH)
	buildings.build_homestead_material_library()
	var studio : SubViewport = create_studio()
	var atlas : Image = Image.create_empty(2048, 1024, false, Image.FORMAT_RGBA8)
	for index in range(8):
		var grove : Node3D = compose_grove(index)
		studio.add_child(grove)
		for frame in range(4):
			await RenderingServer.frame_post_draw
		var picture : Image = studio.get_texture().get_image()
		picture.convert(Image.FORMAT_RGBA8)
		picture.resize(FRAME_SIZE.x, FRAME_SIZE.y, Image.INTERPOLATE_BILINEAR)
		var coverage : Rect2i = picture.get_used_rect()
		if coverage.size.x < 720 or coverage.size.y < 80 or coverage.position.y == 0:
			push_error("Incomplete or cropped grove %d at %s" % [index, coverage])
			quit(1)
			return
		var cell : Vector2i = Vector2i(index % 2, index / 2)
		atlas.blit_rect(picture, FULL_FRAME, cell * FRAME_SIZE)
		studio.remove_child(grove)
		grove.free()
	buildings.free()
	atlas.fix_alpha_edges()
	var result : Error = atlas.save_png(OUTPUT)
	if result != OK:
		push_error("Could not save the grove atlas.")
	print("Saved ", OUTPUT, " with eight village views.")
	quit(result)
