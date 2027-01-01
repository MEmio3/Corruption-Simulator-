# File: godot_client/scripts/village_match_construction.gd
# Match-only geometry. The authored village stays intact in free exploration.
# Project 1 (stages 0..4): 5 Bridge spans rise out of the empty river.
# Project 2 (stages 5..10): Keep the weathered bricked village road intact from start,
#           then construct 6 crowned, deep-POM textured black pitch (asphalt) road
#           segments right on top with a juicy tactile pop-up jump animation!
extends Node3D

const RoadProfile = preload("res://scripts/village_road_profile.gd")
const EDGES : Array[float] = [28.15, 15.50, 5.50, -5.50, -15.50, -28.15]
const RISE_TIME : float = 1.05
const PITCH_ALBEDO_PATH : String = "res://textures/roads/pitch_road_albedo.png"
const PITCH_NORMAL_PATH : String = "res://textures/roads/pitch_road_normal.png"
const PITCH_ROUGHNESS_PATH : String = "res://textures/roads/pitch_road_roughness.png"
const PITCH_HEIGHT_PATH : String = "res://textures/roads/pitch_road_height.png"
const HAMMER_SCENE_PATH : String = "res://models/props/holo_builder_hammer.glb"
const HOLO_HAMMER_SHADER : Shader = preload("res://shaders/builder_holo_hammer.gdshader")
const HOLO_RING_SHADER : Shader = preload("res://shaders/builder_holo_ring.gdshader")
const BRIDGE_BEACON_POSITIONS : Array[Vector3] = [
	Vector3(12.79, 0.05, -48.77),
	Vector3(4.94, 2.57, -38.73),
	Vector3(-1.28, 2.70, -30.77),
	Vector3(-8.05, 2.70, -22.10),
	Vector3(-14.20, 2.70, -14.22),
]
const ROAD_WORKSITE_POSITIONS : Array[Vector3] = [
	Vector3(20.77, 0.20, -61.18),
	Vector3(13.96, 0.20, -96.24),
	Vector3(-22.43, 0.19, 14.86),
	Vector3(22.88, 0.19, 26.23),
	Vector3(65.54, 0.28, 45.89),
	Vector3(81.54, 0.19, 90.92),
]

var parts : Array[StaticBody3D] = []
var stages : int = 0
var pitch_material : StandardMaterial3D = null
var holo_beacon : Node3D = null
var holo_hammer_pivot : Node3D = null
var holo_ring_mesh : MeshInstance3D = null
var holo_ring_mat : ShaderMaterial = null
var holo_hammer_mat : ShaderMaterial = null
var holo_time : float = 0.0
var is_builder_local : bool = false
var builder_holding_material : bool = false
var grant_ready_for_current : bool = false


# Copy only the visible geometry and solid sections for each new construction step.
func prepare(world : Node3D):
	var bridge : Node3D = world.find_child("VillageBridge_B05", true, false)
	bridge.hide()
	var original : StaticBody3D = bridge.get_node("VillageBridgeStaticCollision")
	original.collision_layer = 0
	for shape in original.get_children():
		shape.disabled = true
	for index in 5:
		var span : StaticBody3D = make_part("BR" + str(5 - index))
		span.global_transform = bridge.global_transform
		for piece in bridge.find_children("*", "MeshInstance3D", true, false):
			if piece.name.begins_with("BR"):
				if piece.name.begins_with(span.name):
					span.add_child(piece.duplicate())
			else:
				add_partial_mesh(span, piece, index)
		for shape in original.get_children():
			add_partial_collider(span, shape, index)
	prepare_pitch_road(world.get_node("RoadsAndCourtyards/VillageConcreteRoad"))
	_build_holo_builder_beacon()


func _build_holo_builder_beacon():
	holo_beacon = Node3D.new()
	holo_beacon.name = "BuilderHoloBeacon"
	holo_beacon.visible = false
	add_child(holo_beacon)

	# 1. Animated Transparent Glowing Green Ground Circle (radius increases & decreases smoothly!)
	holo_ring_mat = ShaderMaterial.new()
	holo_ring_mat.shader = HOLO_RING_SHADER
	holo_ring_mesh = MeshInstance3D.new()
	holo_ring_mesh.name = "HoloSubmitCircle"
	var disc : PlaneMesh = PlaneMesh.new()
	disc.size = Vector2(5.4, 5.4)
	holo_ring_mesh.mesh = disc
	holo_ring_mesh.material_override = holo_ring_mat
	holo_ring_mesh.position = Vector3(0.0, 0.11, 0.0)
	holo_ring_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	holo_beacon.add_child(holo_ring_mesh)

	# 2. Holographic Cartoonish Green Hammer Floating & Bobbing Above the Circle!
	holo_hammer_pivot = Node3D.new()
	holo_hammer_pivot.name = "HoloHammerPivot"
	holo_hammer_pivot.position = Vector3(0.0, 1.85, 0.0)
	holo_beacon.add_child(holo_hammer_pivot)

	holo_hammer_mat = ShaderMaterial.new()
	holo_hammer_mat.shader = HOLO_HAMMER_SHADER

	if ResourceLoader.exists(HAMMER_SCENE_PATH):
		var h_scene : PackedScene = load(HAMMER_SCENE_PATH) as PackedScene
		if h_scene != null:
			var h_inst : Node3D = h_scene.instantiate() as Node3D
			h_inst.scale = Vector3.ONE * 1.95
			h_inst.rotation_degrees = Vector3(0.0, 0.0, -24.0)
			for mesh_node in h_inst.find_children("*", "MeshInstance3D", true, false):
				var mi : MeshInstance3D = mesh_node as MeshInstance3D
				mi.material_override = holo_hammer_mat
				mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			holo_hammer_pivot.add_child(h_inst)


func _process(delta : float):
	if holo_beacon == null or not holo_beacon.visible:
		return
	holo_time += delta
	# Gentle playful cartoon hover, rotation & light tapping swing!
	var speed_mult : float = 1.45 if builder_holding_material else 1.0
	if holo_hammer_pivot != null:
		holo_hammer_pivot.position.y = 1.82 + sin(holo_time * 2.8 * speed_mult) * 0.16
		holo_hammer_pivot.rotation.y += delta * 1.15 * speed_mult
		holo_hammer_pivot.rotation.z = sin(holo_time * 4.2 * speed_mult) * 0.16
	# Also subtly breathe the physical ring scale in tandem with the shader wave!
	if holo_ring_mesh != null:
		var pulse_s : float = 0.90 + 0.16 * (0.5 + 0.5 * sin(holo_time * 2.6 * speed_mult))
		holo_ring_mesh.scale = Vector3(pulse_s, 1.0, pulse_s)


func _update_beacon_visibility():
	if holo_beacon == null:
		return
	var active_now : bool = is_builder_local and grant_ready_for_current and stages < 11
	holo_beacon.visible = active_now
	if not active_now:
		return
	var target_pos : Vector3 = BRIDGE_BEACON_POSITIONS[stages] if stages < 5 else ROAD_WORKSITE_POSITIONS[stages - 5]
	holo_beacon.global_position = target_pos
	if holo_ring_mat != null:
		holo_ring_mat.set_shader_parameter("pulse_speed", 3.4 if builder_holding_material else 2.2)
		holo_ring_mat.set_shader_parameter("fill_color", Color(0.14, 0.98, 0.52, 0.34 if builder_holding_material else 0.18))
	if holo_hammer_mat != null:
		holo_hammer_mat.set_shader_parameter("holo_color", Color(0.14, 1.0, 0.52, 0.76 if builder_holding_material else 0.50))


func set_builder_beacon_state(is_builder : bool, holding_material : bool, bridge_ready : bool, road_ready : bool):
	is_builder_local = is_builder
	builder_holding_material = holding_material
	grant_ready_for_current = bridge_ready if stages < 5 else road_ready
	_update_beacon_visibility()


func make_part(label : String) -> StaticBody3D:
	var body : StaticBody3D = StaticBody3D.new()
	body.name = label
	body.visible = false
	body.collision_layer = 0
	body.collision_mask = 0
	add_child(body)
	parts.append(body)
	return body


# Full PBR + Deep Parallax Occlusion Mapping (POM) material for newly paved pitch asphalt road!
func _get_pitch_material() -> StandardMaterial3D:
	if pitch_material != null:
		return pitch_material
	var mat : StandardMaterial3D = StandardMaterial3D.new()
	mat.albedo_color = Color(0.96, 0.96, 0.97)
	if ResourceLoader.exists(PITCH_ALBEDO_PATH):
		mat.albedo_texture = load(PITCH_ALBEDO_PATH) as Texture2D
	if ResourceLoader.exists(PITCH_NORMAL_PATH):
		mat.normal_enabled = true
		mat.normal_texture = load(PITCH_NORMAL_PATH) as Texture2D
		mat.normal_scale = 1.70
	if ResourceLoader.exists(PITCH_ROUGHNESS_PATH):
		mat.roughness_texture = load(PITCH_ROUGHNESS_PATH) as Texture2D
		mat.roughness = 1.0
	else:
		mat.roughness = 0.78
	if ResourceLoader.exists(PITCH_HEIGHT_PATH):
		mat.heightmap_enabled = true
		mat.heightmap_texture = load(PITCH_HEIGHT_PATH) as Texture2D
		mat.heightmap_deep_parallax = true
		mat.heightmap_min_layers = 12
		mat.heightmap_max_layers = 32
		mat.heightmap_scale = 0.044
	mat.specular_mode = BaseMaterial3D.SPECULAR_SCHLICK_GGX
	mat.metallic = 0.04
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	pitch_material = mat
	return mat


# The GLB shares rails and piers across all spans. Cut only triangles that
# cross a joint, retaining the source texture coordinates and tangent frames.
func add_partial_mesh(span : StaticBody3D, piece : MeshInstance3D, index : int):
	var mesh : Mesh = piece.mesh
	var low : float = EDGES[index + 1]
	var high : float = EDGES[index]
	var bounds : AABB = mesh.get_aabb()
	if bounds.end.x < low or bounds.position.x > high:
		return
	var section : ArrayMesh = ArrayMesh.new()
	for surface in mesh.get_surface_count():
		var arrays : Array = mesh.surface_get_arrays(surface)
		var positions : PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var source : PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
		var kept : PackedInt32Array = PackedInt32Array()
		for i in range(0, source.size(), 3):
			var a : float = positions[source[i]].x
			var b : float = positions[source[i + 1]].x
			var c : float = positions[source[i + 2]].x
			if maxf(a, maxf(b, c)) < low or minf(a, minf(b, c)) > high:
				continue
			kept.append(source[i])
			kept.append(source[i + 1])
			kept.append(source[i + 2])
		if kept.is_empty():
			continue
		for vertex in positions.size():
			positions[vertex].x = clampf(positions[vertex].x, low, high)
		arrays[Mesh.ARRAY_VERTEX] = positions
		arrays[Mesh.ARRAY_INDEX] = kept
		section.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		section.surface_set_material(section.get_surface_count() - 1, piece.get_active_material(surface))
	if section.get_surface_count() > 0:
		var copy : MeshInstance3D = MeshInstance3D.new()
		copy.name = piece.name
		copy.mesh = section
		copy.transform = piece.transform
		span.add_child(copy)


# Split the full-length walking deck and both rails, keeping the sloped
# approach shapes and pier shafts whole. No collider bridges a missing span.
func add_partial_collider(span : StaticBody3D, original : CollisionShape3D, index : int):
	var center : float = original.position.x
	var deck : bool = original.shape.size.x > 30.0
	if deck:
		if index == 0 or index == 4:
			return
	elif center < EDGES[index + 1] or center >= EDGES[index]:
		return
	var collider : CollisionShape3D = original.duplicate()
	collider.disabled = true
	if deck:
		collider.shape = original.shape.duplicate()
		collider.shape.size.x = EDGES[index] - EDGES[index + 1] + 0.04
		collider.position.x = (EDGES[index] + EDGES[index + 1]) * 0.5
	span.add_child(collider)


# Keep the authored weathered bricked road 100% VISIBLE from minute 0, and prepare
# 6 sequential crowned 3D POM black pitch (asphalt) road slabs right above it!
func prepare_pitch_road(road : Node3D):
	for child in road.get_children():
		if child.name.begins_with("Roadworks_"):
			child.collision_layer = 0
			child.hide()
		elif child.name.begins_with("SpareBlocks_"):
			child.hide()

	var terrain : VillageTerrainAndRoads = VillageTerrainAndRoads.new()
	terrain.load_terrain_height_data()
	var map : Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/map_blueprint_coordinates.json"))
	for route in map.roads:
		if route.id != "R01":
			continue
		var banks : Array = []
		var current : Array = []
		for point in terrain.sample_catmull_rom_spline(route.points, 20, false):
			if terrain.sample_terrain_height(point.x, point.y) < terrain.river_water_level_y + 0.28:
				if current.size() >= 2:
					banks.append(current)
				current = []
			else:
				current.append(point)
		banks.append(current)
		var north : RoadProfile = RoadProfile.new(terrain, banks[0], route.width_m, true)
		var south : RoadProfile = RoadProfile.new(terrain, banks[1], route.width_m, false)
		var n_len : float = north.length
		var s_len : float = south.length
		# 2 North Bank segments (starting at bridge end -> north gate) + 4 South Bank segments!
		# Exact shared boundary stations -> ZERO gap and ZERO overlap z-fighting once settled!
		_add_pitch_segment(north, n_len * 0.5, n_len, 1)
		_add_pitch_segment(north, 0.0, n_len * 0.5, 2)
		_add_pitch_segment(south, 0.0, s_len * 0.25, 3)
		_add_pitch_segment(south, s_len * 0.25, s_len * 0.50, 4)
		_add_pitch_segment(south, s_len * 0.50, s_len * 0.75, 5)
		_add_pitch_segment(south, s_len * 0.75, s_len, 6)
		break


# Generate one thick, crowned, POM-textured black pitch asphalt road segment with
# beveled curb skirts and tangent frames along [start_along, end_along].
func _add_pitch_segment(profile : RoadProfile, start_along : float, end_along : float, seg_num : int):
	var slab : StaticBody3D = make_part("PitchRoad_" + str(seg_num))

	# Temporarily clear old brick potholes so the newly laid pitch road crowns smoothly over them!
	var saved_hollows : Array[Vector4] = profile.hollows
	var saved_works : Array[Vector4] = profile.works
	profile.hollows = []
	profile.works = []

	var seg_len : float = maxf(1.0, end_along - start_along)
	var length_steps : int = maxi(24, roundi(seg_len / 1.15))
	var cross_samples : Array[float] = [-1.0, -0.92, -0.82, -0.60, -0.32, 0.0, 0.32, 0.60, 0.82, 0.92, 1.0]
	var half_span : float = profile.half_width + 0.52
	var cols : int = cross_samples.size()

	var grid_pos : Array = []
	var grid_uv : Array = []
	var faces : PackedVector3Array = PackedVector3Array()

	for r in range(length_steps + 1):
		var along : float = lerpf(start_along, end_along, float(r) / float(length_steps))
		var slice : Transform2D = profile.cross_section(along)
		var end_taper : float = smoothstep(0.0, 1.2, minf(along, profile.length - along))
		var row_p : Array[Vector3] = []
		var row_u : Array[Vector2] = []
		for c in range(cols):
			var frac : float = cross_samples[c]
			var across : float = frac * half_span
			var world_xz : Vector2 = slice.origin + slice.y * across
			var base_y : float = profile.sample_surface(slice, along, across).x
			var abs_f : float = absf(frac)
			# Solid 3D asphalt slab thickness & crowned drainage camber above the weathered bricks!
			var crown_lift : float = 0.0
			if abs_f <= 0.82:
				crown_lift = (0.088 + 0.042 * cos(abs_f / 0.82 * PI * 0.5)) * lerpf(0.55, 1.0, end_taper)
			elif abs_f <= 0.92:
				var edge_t : float = (abs_f - 0.82) / 0.10
				crown_lift = lerpf(0.088, 0.018, edge_t) * lerpf(0.55, 1.0, end_taper)
			else:
				# Outer asphalt curb skirt tucks cleanly into the dirt shoulder (solid thickness during jump!)
				crown_lift = -0.085
			row_p.append(Vector3(world_xz.x, base_y + crown_lift, world_xz.y))
			row_u.append(Vector2(frac * 0.5 + 0.5, along / 8.2))
		grid_pos.append(row_p)
		grid_uv.append(row_u)

	profile.hollows = saved_hollows
	profile.works = saved_works

	var st : SurfaceTool = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for r in range(length_steps):
		var p0 : Array = grid_pos[r]
		var p1 : Array = grid_pos[r + 1]
		var u0 : Array = grid_uv[r]
		var u1 : Array = grid_uv[r + 1]
		for c in range(cols - 1):
			var a : Vector3 = p0[c]
			var b : Vector3 = p0[c + 1]
			var d : Vector3 = p1[c]
			var e : Vector3 = p1[c + 1]
			var ua : Vector2 = u0[c]
			var ub : Vector2 = u0[c + 1]
			var ud : Vector2 = u1[c]
			var ue : Vector2 = u1[c + 1]
			# Godot 4 front faces use CLOCKWISE winding from +Y -> (v1-v0).cross(v2-v0).y < 0!
			var n_check : Vector3 = (b - a).cross(d - a)
			if n_check.y < 0.0:
				st.set_uv(ua); st.add_vertex(a)
				st.set_uv(ub); st.add_vertex(b)
				st.set_uv(ud); st.add_vertex(d)
				st.set_uv(ub); st.add_vertex(b)
				st.set_uv(ue); st.add_vertex(e)
				st.set_uv(ud); st.add_vertex(d)
				if c >= 1 and c <= cols - 3:
					faces.append_array(PackedVector3Array([a, b, d, b, e, d]))
			else:
				st.set_uv(ua); st.add_vertex(a)
				st.set_uv(ud); st.add_vertex(d)
				st.set_uv(ub); st.add_vertex(b)
				st.set_uv(ub); st.add_vertex(b)
				st.set_uv(ud); st.add_vertex(d)
				st.set_uv(ue); st.add_vertex(e)
				if c >= 1 and c <= cols - 3:
					faces.append_array(PackedVector3Array([a, d, b, b, d, e]))

	st.generate_normals()
	st.generate_tangents()
	var road_mesh : ArrayMesh = st.commit()
	var mi : MeshInstance3D = MeshInstance3D.new()
	mi.name = "PitchMesh"
	mi.mesh = road_mesh
	mi.material_override = _get_pitch_material()
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	slab.add_child(mi)

	var skin : ConcavePolygonShape3D = ConcavePolygonShape3D.new()
	skin.set_faces(faces)
	var collision : CollisionShape3D = CollisionShape3D.new()
	collision.shape = skin
	collision.disabled = true
	slab.add_child(collision)


# Late joiners see completed work immediately; newly constructed spans & pitch road
# segments perform a crisp tactile pop-up jump and bouncy settle into place!
func sync_progress(count : int, age : float, road_grant_ready : bool = true):
	while stages < count and stages < parts.size():
		var seg_index : int = stages
		var body : StaticBody3D = parts[seg_index]
		var is_road_seg : bool = seg_index >= 5
		stages += 1
		body.show()
		var animate_now : bool = (stages == count and age < RISE_TIME)
		var remaining : float = maxf(0.18, RISE_TIME - maxf(0.0, age))
		if animate_now:
			var destination : float = body.position.y
			var rise : Tween = create_tween()
			if is_road_seg:
				# Tactile pitch-road construction jump: springs up +0.42m above the bricks, then slams & bounces cleanly!
				body.position.y = destination - 0.65
				var up_t : float = remaining * 0.44
				var down_t : float = remaining * 0.56
				rise.tween_property(body, "position:y", destination + 0.42, up_t).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
				rise.tween_property(body, "position:y", destination, down_t).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
			else:
				# Bridge span dramatic rise out of the river with a subtle tactile overshoot settle!
				body.position.y = destination - 3.0 * pow(remaining / RISE_TIME, 3)
				var up_b : float = remaining * 0.72
				var settle_b : float = remaining * 0.28
				rise.tween_property(body, "position:y", destination + 0.22, up_b).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
				rise.tween_property(body, "position:y", destination, settle_b).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
			rise.tween_callback(make_walkable.bind(body))
		else:
			make_walkable(body)

	grant_ready_for_current = true if stages < 5 else road_grant_ready
	_update_beacon_visibility()


func make_walkable(body : StaticBody3D):
	for child in body.get_children():
		if child is CollisionShape3D:
			child.disabled = false
	body.collision_layer = 1
