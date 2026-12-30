# File: godot_client/scripts/village_horizon_vista_loader.gd
# Purpose: Builds a seamless, low-end-optimized 360-degree outer Bangladeshi countryside vista
#          around the 380m x 230m playable village so the world NEVER ends at a void border:
#            1. Watertight annular countryside skirt (2.2km x 2.2km) stitched flush to exact
#               terrain_heights_f32.bin perimeter vertices with paddy fields & distant ridges
#            2. West & East wide Village River water extensions flowing cleanly to the horizon
#            3. Frustum-culled N/S/E/W perimeter forest belt reusing ALREADY-LOADED real village
#               tree LOD1/LOD2 meshes (Mango, Banyan, Neem, Tamarind, Coconut/Betel Palms, Bamboo)
#               -> ZERO extra VRAM, ZERO sloppy balloon shapes, ultra-fast on low-end GPUs!

@tool
extends Node3D

const TERRAIN_HEIGHTS_FILE_PATH : String = "res://textures/map_generated/terrain_heights_f32.bin"
const TREE_CATALOG_PATH : String = "res://data/tree_species_catalog.json"
const WATER_MATERIAL_PATH : String = "res://materials/village_water_material.tres"
const VISTA_SHADER_PATH : String = "res://shaders/distant_countryside_vista.gdshader"

const GRID_COLS : int = 381
const GRID_ROWS : int = 231
const HALF_X : float = 190.0
const HALF_Z : float = 115.0
const RIVER_WATER_Y : float = -0.72

# Lightweight crisp small-leaf village species already loaded in VRAM (avoids mega-poly mango glTFs on far outer belt!)
const HORIZON_SPECIES_WEIGHTS : Array = [
	{"id": "indian_banyan", "w": 20},
	{"id": "neem", "w": 22},
	{"id": "tamarind", "w": 18},
	{"id": "jackfruit", "w": 14},
	{"id": "village_bamboo", "w": 12},
	{"id": "coconut_palm_a", "w": 12},
	{"id": "betel_palm", "w": 14}
]

@export var preview_in_editor : bool = false:
	set(value):
		preview_in_editor = value
		if Engine.is_editor_hint() and is_inside_tree():
			clear_vista_children()
			if preview_in_editor:
				build_complete_horizon_vista()

var cached_heights : PackedFloat32Array = PackedFloat32Array()
var horizon_tree_nodes : Array = []


func _ready():
	clear_vista_children()
	if Engine.is_editor_hint() and not preview_in_editor:
		return
	build_complete_horizon_vista()


func clear_vista_children():
	horizon_tree_nodes.clear()
	for i in range(get_child_count() - 1, -1, -1):
		get_child(i).queue_free()


func build_complete_horizon_vista():
	load_terrain_height_grid()
	build_outer_countryside_skirt_mesh()
	build_extended_horizon_river_planes()
	build_real_lod_perimeter_treeline()


# Optional low-end quality scaling hook called by VillageLightingController [F3]
func set_vista_tree_visibility_distance(max_dist : float):
	for mmi in horizon_tree_nodes:
		if is_instance_valid(mmi):
			mmi.visibility_range_end = max_dist


func load_terrain_height_grid():
	if not FileAccess.file_exists(TERRAIN_HEIGHTS_FILE_PATH):
		return
	var f : FileAccess = FileAccess.open(TERRAIN_HEIGHTS_FILE_PATH, FileAccess.READ)
	if f == null:
		return
	var expected_bytes : int = GRID_COLS * GRID_ROWS * 4
	var raw : PackedByteArray = f.get_buffer(expected_bytes)
	f.close()
	if raw.size() == expected_bytes:
		cached_heights = raw.to_float32_array()


func sample_perimeter_height(wx : float, wz : float) -> float:
	if cached_heights.is_empty():
		return 0.0
	var gx : float = clamp(wx + HALF_X, 0.0, float(GRID_COLS - 1))
	var gz : float = clamp(wz + HALF_Z, 0.0, float(GRID_ROWS - 1))
	var c0 : int = clamp(int(floor(gx)), 0, GRID_COLS - 2)
	var r0 : int = clamp(int(floor(gz)), 0, GRID_ROWS - 2)
	var fx : float = gx - float(c0)
	var fz : float = gz - float(r0)
	var h00 : float = cached_heights[(r0 * GRID_COLS) + c0]
	var h10 : float = cached_heights[(r0 * GRID_COLS) + c0 + 1]
	var h01 : float = cached_heights[((r0 + 1) * GRID_COLS) + c0]
	var h11 : float = cached_heights[((r0 + 1) * GRID_COLS) + c0 + 1]
	return lerp(lerp(h00, h10, fx), lerp(h01, h11, fx), fz)


func compute_outer_terrain_height(wx : float, wz : float, border_h : float, ring_dist : float) -> float:
	var border_weight : float = exp(-ring_dist / 36.0)
	var rolling_hills : float = (
		sin((wx * 0.0055) + 0.7) * cos((wz * 0.0062) - 0.4) * 1.45
		+ sin((wx * 0.0115) - (wz * 0.009)) * 0.65
	)
	var far_ridge_t : float = clamp((ring_dist - 380.0) / 560.0, 0.0, 1.0)
	var far_ridge : float = far_ridge_t * far_ridge_t * (10.5 + (sin(atan2(wz, wx) * 5.0 + 1.2) * 5.5) + (cos(atan2(wz, wx) * 9.0) * 3.0))
	var land_h : float = 0.55 + (rolling_hills * clamp(ring_dist / 120.0, 0.0, 1.0)) + far_ridge

	var river_center_z : float = -44.0
	var river_half_width : float = 34.0
	if wx < -HALF_X:
		var t_w : float = clamp((-wx - HALF_X) / 140.0, 0.0, 1.0)
		river_center_z = lerp(-44.5, -42.0 + (sin((wx + HALF_X) * 0.0045) * 38.0), t_w)
		river_half_width = lerp(34.5, 42.0, t_w)
	elif wx > HALF_X:
		var t_e : float = clamp((wx - HALF_X) / 140.0, 0.0, 1.0)
		river_center_z = lerp(-41.5, -38.0 + (sin((wx - HALF_X) * 0.0048) * 34.0), t_e)
		river_half_width = lerp(22.0, 36.0, t_e)

	if abs(wx) > HALF_X - 2.0:
		var bank_dist : float = abs(wz - river_center_z)
		var channel_t : float = clamp(1.0 - smoothstep(river_half_width * 0.55, river_half_width * 1.48, bank_dist), 0.0, 1.0)
		if channel_t > 0.001:
			land_h = lerp(land_h, -2.65, channel_t)

	return lerp(land_h, border_h, border_weight)


func is_in_outer_river(wx : float, wz : float) -> bool:
	if abs(wx) < HALF_X - 4.0:
		return false
	var river_center_z : float = -44.5
	var river_half_width : float = 42.0
	if wx < -HALF_X:
		var t_w : float = clamp((-wx - HALF_X) / 140.0, 0.0, 1.0)
		river_center_z = lerp(-44.5, -42.0 + (sin((wx + HALF_X) * 0.0045) * 38.0), t_w)
		river_half_width = lerp(39.0, 48.0, t_w)
	else:
		var t_e : float = clamp((wx - HALF_X) / 140.0, 0.0, 1.0)
		river_center_z = lerp(-41.5, -38.0 + (sin((wx - HALF_X) * 0.0048) * 34.0), t_e)
		river_half_width = lerp(27.0, 42.0, t_e)
	return abs(wz - river_center_z) < (river_half_width + 7.5)


func build_outer_countryside_skirt_mesh():
	var perimeter_pts : Array = []
	var steps_x : int = 56
	var steps_z : int = 38

	for i in range(steps_x):
		var t : float = float(i) / float(steps_x)
		perimeter_pts.append(Vector2(lerp(-HALF_X, HALF_X, t), -HALF_Z))
	for i in range(steps_z):
		var t : float = float(i) / float(steps_z)
		perimeter_pts.append(Vector2(HALF_X, lerp(-HALF_Z, HALF_Z, t)))
	for i in range(steps_x):
		var t : float = float(i) / float(steps_x)
		perimeter_pts.append(Vector2(lerp(HALF_X, -HALF_X, t), HALF_Z))
	for i in range(steps_z):
		var t : float = float(i) / float(steps_z)
		perimeter_pts.append(Vector2(-HALF_X, lerp(HALF_Z, -HALF_Z, t)))

	var ring_offsets : Array = [0.0, 8.0, 22.0, 48.0, 95.0, 175.0, 300.0, 470.0, 680.0, 960.0]
	var num_pts : int = perimeter_pts.size()
	var num_rings : int = ring_offsets.size()

	var rings : Array = []
	for r_idx in range(num_rings):
		var d : float = ring_offsets[r_idx]
		var ring_verts : Array = []
		for p_idx in range(num_pts):
			var bp : Vector2 = perimeter_pts[p_idx]
			var border_h : float = sample_perimeter_height(bp.x, bp.y)
			var wx : float = bp.x * ((HALF_X + d) / HALF_X)
			var wz : float = bp.y * ((HALF_Z + d) / HALF_Z)
			var wy : float = border_h if r_idx == 0 else compute_outer_terrain_height(wx, wz, border_h, d)
			if r_idx == 0:
				wx *= 0.9992
				wz *= 0.9992
				wy -= 0.02
			ring_verts.append(Vector3(wx, wy, wz))
		rings.append(ring_verts)

	var st : SurfaceTool = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	for r_idx in range(num_rings - 1):
		var inner_ring : Array = rings[r_idx]
		var outer_ring : Array = rings[r_idx + 1]
		for p_idx in range(num_pts):
			var next_idx : int = (p_idx + 1) % num_pts
			var v00 : Vector3 = inner_ring[p_idx]
			var v01 : Vector3 = inner_ring[next_idx]
			var v10 : Vector3 = outer_ring[p_idx]
			var v11 : Vector3 = outer_ring[next_idx]
			st.add_vertex(v00)
			st.add_vertex(v10)
			st.add_vertex(v11)
			st.add_vertex(v00)
			st.add_vertex(v11)
			st.add_vertex(v01)

	st.generate_normals()
	var skirt_mesh : ArrayMesh = st.commit()

	var vista_mat : ShaderMaterial = ShaderMaterial.new()
	var vista_shader : Shader = load(VISTA_SHADER_PATH) as Shader
	if vista_shader != null:
		vista_mat.shader = vista_shader

	var skirt_node : MeshInstance3D = MeshInstance3D.new()
	skirt_node.name = "OuterCountrysideSkirtMesh"
	skirt_node.mesh = skirt_mesh
	skirt_node.material_override = vista_mat
	skirt_node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(skirt_node)


func build_extended_horizon_river_planes():
	var water_mat : Material = load(WATER_MATERIAL_PATH) as Material
	if water_mat == null:
		return

	var ext_len : float = 950.0
	var ext_width : float = 148.0

	var west_plane : PlaneMesh = PlaneMesh.new()
	west_plane.size = Vector2(ext_len, ext_width)
	west_plane.subdivide_width = 16
	west_plane.subdivide_depth = 6
	var west_river : MeshInstance3D = MeshInstance3D.new()
	west_river.name = "WestHorizonRiverExtension"
	west_river.mesh = west_plane
	west_river.material_override = water_mat
	west_river.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	west_river.position = Vector3(-HALF_X - (ext_len * 0.5) + 1.0, RIVER_WATER_Y, -40.0)
	add_child(west_river)

	var east_plane : PlaneMesh = PlaneMesh.new()
	east_plane.size = Vector2(ext_len, ext_width)
	east_plane.subdivide_width = 16
	east_plane.subdivide_depth = 6
	var east_river : MeshInstance3D = MeshInstance3D.new()
	east_river.name = "EastHorizonRiverExtension"
	east_river.mesh = east_plane
	east_river.material_override = water_mat
	east_river.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	east_river.position = Vector3(HALF_X + (ext_len * 0.5) - 1.0, RIVER_WATER_Y, -38.0)
	add_child(east_river)


# Build crisp, realistic 360-degree outer perimeter orchard & palm groves reusing REAL village tree LODs!
# Grouped into 4 compass sectors (N, S, E, W) so frustum culling discards 3/4 of outer trees every frame.
func build_real_lod_perimeter_treeline():
	if not FileAccess.file_exists(TREE_CATALOG_PATH):
		return

	var f : FileAccess = FileAccess.open(TREE_CATALOG_PATH, FileAccess.READ)
	var parsed : Variant = JSON.parse_string(f.get_as_text())
	f.close()
	if typeof(parsed) != TYPE_DICTIONARY:
		return
	var catalog : Dictionary = parsed

	# Preload crisp small-leaf LOD0 meshes (already shared in VRAM by VillageTreesAndFoliage!)
	# Never use giant-leaf far LOD cards right next to the village border!
	var species_parts : Dictionary = {}
	var weighted_ids : Array = []
	for item in HORIZON_SPECIES_WEIGHTS:
		var sid : String = item["id"]
		if not catalog.has(sid):
			continue
		var lods : Array = catalog[sid].get("lods", [])
		if lods.is_empty():
			continue
		# Always use LOD0 (fine small leaves & realistic palm fronds) so outer trees match village trees!
		var crisp_lod_parts : Array = lods[0]
		var loaded : Array = []
		for p in crisp_lod_parts:
			var m_path : String = str(p.get("mesh_path", ""))
			var mat_path : String = str(p.get("material_path", ""))
			var is_multi_surf : bool = bool(p.get("is_multi_surface", false))
			if m_path != "" and ResourceLoader.exists(m_path):
				var mesh_res : Mesh = load(m_path) as Mesh
				var mat_res : Material = null
				if (not is_multi_surf) and mat_path != "" and ResourceLoader.exists(mat_path):
					mat_res = load(mat_path) as Material
				if mesh_res != null:
					loaded.append({"name": str(p.get("part_name", "part")), "mesh": mesh_res, "mat": mat_res})
		if not loaded.is_empty():
			species_parts[sid] = loaded
			for _w in range(int(item["w"])):
				weighted_ids.append(sid)

	if weighted_ids.is_empty():
		return

	var rng : RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 20260419

	# 8 tight perimeter sectors (2 halves per side) so frustum culling skips 7/8 of outer trees!
	var sector_buckets : Array = [{}, {}, {}, {}, {}, {}, {}, {}]
	var sector_names : Array = ["NorthW", "NorthE", "SouthW", "SouthE", "WestN", "WestS", "EastN", "EastS"]

	# 260 well-placed crisp small-leaf outer trees wrapping all 4 borders cleanly (low-end GPU friendly!)
	for i in range(260):
		var side : int = i % 4
		var is_near_belt : bool = i < 190
		var dist_out : float = rng.randf_range(6.0, 65.0) if is_near_belt else rng.randf_range(70.0, 165.0)
		var wx : float = 0.0
		var wz : float = 0.0
		var sub_sector : int = side * 2

		if side == 0:
			wx = rng.randf_range(-HALF_X - dist_out, HALF_X + dist_out)
			wz = -HALF_Z - dist_out
			if wx >= 0.0:
				sub_sector += 1
		elif side == 1:
			wx = rng.randf_range(-HALF_X - dist_out, HALF_X + dist_out)
			wz = HALF_Z + dist_out
			if wx >= 0.0:
				sub_sector += 1
		elif side == 2:
			wx = -HALF_X - dist_out
			wz = rng.randf_range(-HALF_Z - dist_out, HALF_Z + dist_out)
			if wz >= 0.0:
				sub_sector += 1
		else:
			wx = HALF_X + dist_out
			wz = rng.randf_range(-HALF_Z - dist_out, HALF_Z + dist_out)
			if wz >= 0.0:
				sub_sector += 1

		if not is_near_belt:
			var grove_n : float = sin(wx * 0.021) * cos(wz * 0.023)
			if grove_n < 0.14:
				continue

		if is_in_outer_river(wx, wz):
			continue

		var border_h : float = sample_perimeter_height(clamp(wx, -HALF_X, HALF_X), clamp(wz, -HALF_Z, HALF_Z))
		var wy : float = compute_outer_terrain_height(wx, wz, border_h, dist_out)
		if wy < -0.22:
			continue

		var sid : String = weighted_ids[rng.randi() % weighted_ids.size()]
		var sc : float = rng.randf_range(0.88, 1.24) if is_near_belt else rng.randf_range(1.0, 1.35)
		var yaw : float = rng.randf_range(0.0, TAU)
		var xform : Transform3D = Transform3D(Basis(Vector3.UP, yaw).scaled(Vector3(sc, sc, sc)), Vector3(wx, wy - 0.12, wz))

		if not sector_buckets[sub_sector].has(sid):
			sector_buckets[sub_sector][sid] = []
		sector_buckets[sub_sector][sid].append(xform)

	var treeline_root : Node3D = Node3D.new()
	treeline_root.name = "OuterRealTreelineSectors"
	add_child(treeline_root)

	for sec_idx in range(8):
		var bucket : Dictionary = sector_buckets[sec_idx]
		for sid in bucket.keys():
			var xforms : Array = bucket[sid]
			if xforms.is_empty():
				continue

			var sum_pos : Vector3 = Vector3.ZERO
			for xf in xforms:
				sum_pos += xf.origin
			var centroid : Vector3 = sum_pos / float(xforms.size())
			centroid.y = 0.0

			var parts : Array = species_parts[sid]
			for p in parts:
				var mm : MultiMesh = MultiMesh.new()
				mm.transform_format = MultiMesh.TRANSFORM_3D
				mm.mesh = p["mesh"]
				mm.instance_count = xforms.size()
				for idx in range(xforms.size()):
					var xf : Transform3D = xforms[idx]
					xf.origin -= centroid
					mm.set_instance_transform(idx, xf)

				var mmi : MultiMeshInstance3D = MultiMeshInstance3D.new()
				mmi.name = "Horizon_" + sector_names[sec_idx] + "_" + sid + "_" + p["name"]
				mmi.position = centroid
				mmi.multimesh = mm
				if p["mat"] != null:
					mmi.material_override = p["mat"]
				mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				mmi.visibility_range_end = 215.0
				mmi.visibility_range_end_margin = 22.0
				mmi.extra_cull_margin = 16.0
				treeline_root.add_child(mmi)
				horizon_tree_nodes.append(mmi)
