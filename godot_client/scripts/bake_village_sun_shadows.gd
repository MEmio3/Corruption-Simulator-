# File: godot_client/scripts/bake_village_sun_shadows.gd
# Purpose: Offline headless baker that generates 3 static world-space directional sun
#          shadow maps matching VillageLightingController's 3 sky presets:
#            - Phase 1: Morning Briefing      (sun rot -28.0, -35.0, 0.0)
#            - Phase 2: Sunlit Afternoon      (sun rot -22.0, -52.0, 0.0)
#            - Phase 3: Golden Sunset         (sun rot -11.5, -68.0, 0.0)
#          Uses real 3D building meshes (excluding dynamic B05 bridge & flat ground slabs),
#          real TinFence roadside meshes, real village_groves.json palms/broadleafs/bamboo,
#          and village_shrubs.json bushes.
# Run: Godot_console --headless --path godot_client --script res://scripts/bake_village_sun_shadows.gd
extends SceneTree

const BUILDINGS_LOADER_SCRIPT = preload("res://scripts/village_buildings_loader.gd")
const ROAD_SCENE_PATH : String = "res://scenes/village_concrete_road.scn"
const GROVE_LAYOUT_PATH : String = "res://data/village_groves.json"
const SHRUB_LAYOUT_PATH : String = "res://data/village_shrubs.json"

const WORLD_X_MIN : float = -190.0
const WORLD_X_MAX : float = 190.0
const WORLD_Z_MIN : float = -115.0
const WORLD_Z_MAX : float = 115.0
const PIXELS_PER_METER : int = 3
const MAP_W : int = 380 * PIXELS_PER_METER + 1   # 1141
const MAP_H : int = 230 * PIXELS_PER_METER + 1   # 691

const BAMBOO_STAND : Array = [
	Vector3(0.02, -0.05, 1.05), Vector3(-0.36, 0.25, 0.95),
	Vector3(0.48, 0.13, 0.83), Vector3(0.10, 0.51, 0.89),
	Vector3(-0.32, -0.48, 0.74), Vector3(0.38, -0.43, 1.02),
	Vector3(-0.75, -0.14, 0.83), Vector3(-0.22, 0.86, 0.91)
]

const TREE_MESH_PATHS : Dictionary = {
	"coconut_palm_a": "res://meshes/trees/coconut_palm_a_hero_lod0.res",
	"coconut_palm_b": "res://meshes/trees/coconut_palm_a_hero_lod0.res",
	"betel_palm": "res://meshes/trees/betel_palm_hero_lod0.res",
	"broadleaf_a": "res://meshes/trees/broadleaf_a.res",
	"broadleaf_b": "res://meshes/trees/broadleaf_b.res",
	"broadleaf_c": "res://meshes/trees/broadleaf_c.res",
	"broadleaf_d": "res://meshes/trees/broadleaf_d.res",
	"bamboo_a": "res://meshes/trees/bamboo_a.res",
	"bamboo_b": "res://meshes/trees/bamboo_b.res",
	"hedgerow": "res://meshes/trees/hedgerow.res",
}

# Exact rotation_degrees from village_lighting_controller.gd!
const LIGHTING_PHASES : Array = [
	{
		"phase": 1,
		"name": "Morning",
		"rot_deg": Vector3(-28.0, -35.0, 0.0),
		"blur_passes": 1,
		"output": "res://textures/map_generated/sun_shadow_phase1.res",
	},
	{
		"phase": 2,
		"name": "Afternoon",
		"rot_deg": Vector3(-22.0, -52.0, 0.0),
		"blur_passes": 2,
		"output": "res://textures/map_generated/sun_shadow_phase2.res",
	},
	{
		"phase": 3,
		"name": "Sunset",
		"rot_deg": Vector3(-11.5, -68.0, 0.0),
		"blur_passes": 3,
		"output": "res://textures/map_generated/sun_shadow_phase3.res",
	},
]

var ground : VillageTerrainAndRoads = VillageTerrainAndRoads.new()
var baked_ground_heights : PackedFloat32Array = PackedFloat32Array()
var caster_world_aabbs : Array[AABB] = []
var tree_mesh_aabbs : Dictionary = {}
var bake_root : Node3D = null
var shadow_collider_body : StaticBody3D = null
var phase_index : int = 0
var frames_waited : int = 0
var scene_initialized : bool = false
var groves_sites : Array = []
var shrub_sites : Array = []
var bake_started_ms : int = 0


func _initialize():
	bake_started_ms = Time.get_ticks_msec()
	print("[SunShadowBaker] Starting 3-preset village sun shadow bake (%dx%d)..." % [MAP_W, MAP_H])
	if not ground.load_terrain_height_data():
		push_error("[SunShadowBaker] Could not load terrain heightmap!")
		quit(1)
		return

	# Pre-sample ground elevation at every texel once
	baked_ground_heights.resize(MAP_W * MAP_H)
	for row in range(MAP_H):
		var wz : float = WORLD_Z_MIN + float(row) / float(PIXELS_PER_METER)
		var row_off : int = row * MAP_W
		for col in range(MAP_W):
			var wx : float = WORLD_X_MIN + float(col) / float(PIXELS_PER_METER)
			baked_ground_heights[row_off + col] = ground.sample_terrain_height(wx, wz)

	# Measure real artist tree mesh AABBs
	for model_key in TREE_MESH_PATHS.keys():
		var m_path : String = TREE_MESH_PATHS[model_key]
		if ResourceLoader.exists(m_path):
			var mesh : Mesh = load(m_path) as Mesh
			if mesh != null:
				var aabb : AABB = mesh.get_aabb()
				if model_key == "coconut_palm_b":
					aabb = AABB(aabb.position * 0.88, aabb.size * 0.88)
				tree_mesh_aabbs[model_key] = aabb

	# Load groves & shrubs JSON
	var groves_json : Variant = JSON.parse_string(FileAccess.get_file_as_string(GROVE_LAYOUT_PATH))
	if groves_json is Dictionary:
		groves_sites = groves_json.get("sites", [])
	var shrubs_json : Variant = JSON.parse_string(FileAccess.get_file_as_string(SHRUB_LAYOUT_PATH))
	if shrubs_json is Dictionary:
		shrub_sites = shrubs_json.get("shrubs", [])


func _setup_world_casters_in_tree():
	scene_initialized = true
	# Build temporary world root inside live SceneTree so _ready() & global_transform work 100%!
	bake_root = Node3D.new()
	bake_root.name = "ShadowBakeRoot"
	root.add_child(bake_root)

	shadow_collider_body = StaticBody3D.new()
	shadow_collider_body.name = "ShadowCastersBody"
	shadow_collider_body.collision_layer = 1
	shadow_collider_body.collision_mask = 0
	bake_root.add_child(shadow_collider_body)

	# 1. Spawn all 42 buildings cleanly via VillageBuildingsLoader (now inside live SceneTree!)
	var bldg_loader : Node3D = BUILDINGS_LOADER_SCRIPT.new()
	bldg_loader.name = "TempBuildings"
	bake_root.add_child(bldg_loader)

	var added_shapes : int = _extract_architectural_trimeshes(bldg_loader)
	# Remove visual/gameplay building nodes once their triangle shapes are registered
	bake_root.remove_child(bldg_loader)
	bldg_loader.free()

	# 2. Extract TinFence roadside panels from village_concrete_road.scn
	var road_scene : PackedScene = load(ROAD_SCENE_PATH) as PackedScene
	if road_scene != null:
		var road_inst : Node3D = road_scene.instantiate() as Node3D
		bake_root.add_child(road_inst)
		var fence_shapes : int = _extract_tin_fence_shapes(road_inst)
		added_shapes += fence_shapes
		bake_root.remove_child(road_inst)
		road_inst.free()

	print("[SunShadowBaker] Built %d architectural trimesh/fence shadow casters (%d AABBs) in %d ms" % [
		added_shapes, caster_world_aabbs.size(), Time.get_ticks_msec() - bake_started_ms
	])


func _physics_process(_delta : float) -> bool:
	if not scene_initialized:
		_setup_world_casters_in_tree()
		return false
	# Wait 2 physics ticks so GodotPhysics3D commits all newly-added ConcavePolygonShape3D BVHs
	frames_waited += 1
	if frames_waited < 3:
		return false

	if phase_index >= LIGHTING_PHASES.size():
		print("[SunShadowBaker] ALL 3 PHASES COMPLETE in %d ms!" % (Time.get_ticks_msec() - bake_started_ms))
		quit(0)
		return true

	var spec : Dictionary = LIGHTING_PHASES[phase_index]
	_bake_single_phase(spec)
	phase_index += 1
	return false


func _extract_architectural_trimeshes(root_node : Node) -> int:
	var count : int = 0
	var stack : Array[Node] = [root_node]
	while not stack.is_empty():
		var cur : Node = stack.pop_back()
		# Skip dynamic B05 bridge (starts hidden in matches and builds segment-by-segment!)
		if cur.name.begins_with("VillageBridge_"):
			continue
		if cur is MeshInstance3D:
			var mi : MeshInstance3D = cur as MeshInstance3D
			var mesh : Mesh = mi.mesh
			if mesh != null and mi.visible:
				var local_aabb : AABB = mesh.get_aabb()
				var xf : Transform3D = mi.global_transform
				var w_aabb : AABB = _transform_aabb(xf, local_aabb)
				var longest : float = w_aabb.get_longest_axis_size()
				var center_ground_y : float = ground.sample_terrain_height(w_aabb.get_center().x, w_aabb.get_center().z)
				var max_above_ground : float = w_aabb.end.y - center_ground_y
				# Skip tiny decorative props (< 0.65m) and flat ground slabs/plinths (< 0.55m high)
				if longest >= 0.65 and max_above_ground >= 0.55 and not _is_transparent_mesh(mi):
					var faces : PackedVector3Array = mesh.get_faces()
					if faces.size() >= 3:
						var shape : ConcavePolygonShape3D = ConcavePolygonShape3D.new()
						shape.backface_collision = true
						shape.set_faces(faces)
						var cs : CollisionShape3D = CollisionShape3D.new()
						cs.shape = shape
						cs.transform = xf
						shadow_collider_body.add_child(cs)
						caster_world_aabbs.append(w_aabb)
						count += 1
		for child in cur.get_children():
			stack.append(child)
	return count


func _extract_tin_fence_shapes(road_inst : Node3D) -> int:
	var count : int = 0
	for child in road_inst.get_children():
		if child is StaticBody3D and child.name.begins_with("TinFence_"):
			var f_shape_node : CollisionShape3D = child.get_node_or_null("Fence") as CollisionShape3D
			if f_shape_node != null and f_shape_node.shape is BoxShape3D:
				var box : BoxShape3D = (f_shape_node.shape as BoxShape3D).duplicate() as BoxShape3D
				var cs : CollisionShape3D = CollisionShape3D.new()
				cs.shape = box
				var xf : Transform3D = f_shape_node.global_transform
				cs.transform = xf
				shadow_collider_body.add_child(cs)
				var half : Vector3 = box.size * 0.5
				caster_world_aabbs.append(_transform_aabb(xf, AABB(-half, box.size)))
				count += 1
	return count


func _is_transparent_mesh(mi : MeshInstance3D) -> bool:
	var mesh : Mesh = mi.mesh
	if mesh == null:
		return false
	var surf_count : int = mesh.get_surface_count()
	if surf_count == 0:
		return false
	for s in range(surf_count):
		var mat : Material = mi.get_surface_override_material(s)
		if mat == null:
			mat = mesh.surface_get_material(s)
		if mat is StandardMaterial3D:
			var st : StandardMaterial3D = mat as StandardMaterial3D
			if st.transparency == BaseMaterial3D.TRANSPARENCY_DISABLED:
				return false
		else:
			return false
	return true


func _transform_aabb(xf : Transform3D, aabb : AABB) -> AABB:
	var corners : Array[Vector3] = [
		aabb.position,
		aabb.position + Vector3(aabb.size.x, 0.0, 0.0),
		aabb.position + Vector3(0.0, aabb.size.y, 0.0),
		aabb.position + Vector3(0.0, 0.0, aabb.size.z),
		aabb.position + Vector3(aabb.size.x, aabb.size.y, 0.0),
		aabb.position + Vector3(aabb.size.x, 0.0, aabb.size.z),
		aabb.position + Vector3(0.0, aabb.size.y, aabb.size.z),
		aabb.end,
	]
	var out : AABB = AABB(xf * corners[0], Vector3.ZERO)
	for i in range(1, corners.size()):
		out = out.expand(xf * corners[i])
	return out


func _bake_single_phase(spec : Dictionary):
	var t0 : int = Time.get_ticks_msec()
	var phase_num : int = int(spec["phase"])
	var rot_deg : Vector3 = spec["rot_deg"]
	var blur_passes : int = int(spec["blur_passes"])
	var output_path : String = str(spec["output"])

	# Use an actual Node3D transform so Euler order (YXZ) matches DirectionalLight3D 100%!
	var sun_probe : Node3D = Node3D.new()
	bake_root.add_child(sun_probe)
	sun_probe.rotation_degrees = rot_deg
	# DirectionalLight3D shines along -Z; vector pointing TOWARD the sun is +Z!
	var to_sun : Vector3 = sun_probe.global_basis.z.normalized()
	bake_root.remove_child(sun_probe)
	sun_probe.free()

	print("[SunShadowBaker] Phase %d (%s): rot=%s -> to_sun=%s" % [phase_num, spec["name"], str(rot_deg), str(to_sun)])

	var total_px : int = MAP_W * MAP_H
	var buf : PackedFloat32Array = PackedFloat32Array()
	buf.resize(total_px)
	buf.fill(0.0)

	# 1. Mark candidate pixels inside sun-projected 2D footprint of all buildings & fences
	var mask : PackedByteArray = PackedByteArray()
	mask.resize(total_px)
	mask.fill(0)

	var inv_sy : float = 1.0 / maxf(to_sun.y, 0.08)
	var proj_x : float = -to_sun.x * inv_sy
	var proj_z : float = -to_sun.z * inv_sy

	for aabb in caster_world_aabbs:
		var min_x : float = aabb.position.x
		var max_x : float = aabb.end.x
		var min_z : float = aabb.position.z
		var max_z : float = aabb.end.z
		var max_h : float = clampf(aabb.end.y + 1.2, 1.0, 26.0)
		var sx0 : float = min_x + proj_x * max_h
		var sx1 : float = max_x + proj_x * max_h
		var sz0 : float = min_z + proj_z * max_h
		var sz1 : float = max_z + proj_z * max_h
		var b_x0 : float = minf(min_x, minf(sx0, sx1)) - 1.5
		var b_x1 : float = maxf(max_x, maxf(sx0, sx1)) + 1.5
		var b_z0 : float = minf(min_z, minf(sz0, sz1)) - 1.5
		var b_z1 : float = maxf(max_z, maxf(sz0, sz1)) + 1.5

		var c0 : int = clampi(int(floor((b_x0 - WORLD_X_MIN) * PIXELS_PER_METER)), 0, MAP_W - 1)
		var c1 : int = clampi(int(ceil((b_x1 - WORLD_X_MIN) * PIXELS_PER_METER)), 0, MAP_W - 1)
		var r0 : int = clampi(int(floor((b_z0 - WORLD_Z_MIN) * PIXELS_PER_METER)), 0, MAP_H - 1)
		var r1 : int = clampi(int(ceil((b_z1 - WORLD_Z_MIN) * PIXELS_PER_METER)), 0, MAP_H - 1)
		for row in range(r0, r1 + 1):
			var row_off : int = row * MAP_W
			for col in range(c0, c1 + 1):
				mask[row_off + col] = 1

	# 2. Raycast real 3D architectural trimeshes & fences ONLY inside candidate mask
	var space_state : PhysicsDirectSpaceState3D = bake_root.get_world_3d().direct_space_state
	var ray_params : PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.new()
	ray_params.collision_mask = 1
	ray_params.hit_from_inside = true
	ray_params.hit_back_faces = true

	var ray_vec : Vector3 = to_sun * 75.0
	var rays_fired : int = 0
	var rays_hit : int = 0
	for row in range(MAP_H):
		var wz : float = WORLD_Z_MIN + float(row) / float(PIXELS_PER_METER)
		var row_off : int = row * MAP_W
		for col in range(MAP_W):
			var idx : int = row_off + col
			if mask[idx] == 0:
				continue
			var gy : float = baked_ground_heights[idx]
			if gy < -0.78:
				continue  # Deep riverbed under water
			var wx : float = WORLD_X_MIN + float(col) / float(PIXELS_PER_METER)
			var origin : Vector3 = Vector3(wx, gy + 0.22, wz)
			ray_params.from = origin
			ray_params.to = origin + ray_vec
			rays_fired += 1
			var hit : Dictionary = space_state.intersect_ray(ray_params)
			if not hit.is_empty():
				buf[idx] = 1.0
				rays_hit += 1

	# 3. Project all 338+ Village Trees, Palms, Bamboo Groves & 400+ Shrubs along exact sun ray!
	_splat_all_trees_and_shrubs(buf, to_sun, proj_x, proj_z)

	# 4. Subtle terrain ridge self-shadowing (only noticeable on steep riverbanks at Sunset)
	if to_sun.y < 0.30:
		_apply_terrain_bank_shadow(buf, to_sun)

	# 5. Soft phase-matched separable penumbra blur (eliminates texel aliasing, matches soft sunlight!)
	var temp : PackedFloat32Array = PackedFloat32Array()
	temp.resize(total_px)
	for _p in range(blur_passes):
		_blur_horizontal(buf, temp)
		_blur_vertical(temp, buf)

	# 6. Encode to compact R8 ImageTexture and save compressed .res + scratch preview PNG
	var img : Image = Image.create_empty(MAP_W, MAP_H, false, Image.FORMAT_R8)
	var bytes : PackedByteArray = PackedByteArray()
	bytes.resize(total_px)
	for i in range(total_px):
		bytes[i] = clampi(int(round(clampf(buf[i], 0.0, 1.0) * 255.0)), 0, 255)
	img.set_data(MAP_W, MAP_H, false, Image.FORMAT_R8, bytes)

	var tex : ImageTexture = ImageTexture.create_from_image(img)
	var save_err : int = ResourceSaver.save(tex, output_path, ResourceSaver.FLAG_COMPRESS)
	if save_err != OK:
		push_error("[SunShadowBaker] Failed saving %s (err=%d)" % [output_path, save_err])
	else:
		print("[SunShadowBaker] Saved %s | rays=%d hits=%d | %d ms" % [
			output_path, rays_fired, rays_hit, Time.get_ticks_msec() - t0
		])

	# Also export an inverted visual preview PNG (white=sunlit, dark=shadow) to scratch for inspection
	var preview : Image = Image.create_empty(MAP_W, MAP_H, false, Image.FORMAT_RGB8)
	var p_bytes : PackedByteArray = PackedByteArray()
	p_bytes.resize(total_px * 3)
	for i in range(total_px):
		var sh : float = clampf(buf[i], 0.0, 1.0)
		var lit : float = 1.0 - sh * 0.78
		p_bytes[i * 3 + 0] = clampi(int(lit * 248.0), 0, 255)
		p_bytes[i * 3 + 1] = clampi(int(lit * 242.0), 0, 255)
		p_bytes[i * 3 + 2] = clampi(int((lit * 232.0) + sh * 26.0), 0, 255)
	preview.set_data(MAP_W, MAP_H, false, Image.FORMAT_RGB8, p_bytes)
	var scratch_dir : String = "C:/Users/maruf/.gemini/antigravity/brain/1ea10a91-115b-496b-a947-90af4f40f1ae/scratch"
	if DirAccess.dir_exists_absolute(scratch_dir):
		preview.save_png("%s/baked_shadow_phase%d.png" % [scratch_dir, phase_num])


func _splat_all_trees_and_shrubs(buf : PackedFloat32Array, to_sun : Vector3, proj_x : float, proj_z : float):
	# Clamp extreme horizon stretch slightly so Sunset palm shadows stay crisp & artistic (~24m max reach)
	var reach_scale : float = minf(1.0, 3.6 / maxf(sqrt(proj_x * proj_x + proj_z * proj_z), 0.01))
	var px_dir : float = proj_x * reach_scale
	var pz_dir : float = proj_z * reach_scale

	var rng : RandomNumberGenerator = RandomNumberGenerator.new()

	for site in groves_sites:
		var model : String = str(site.get("model", "broadleaf_a"))
		var cx : float = float(site.get("x", 0.0))
		var cz : float = float(site.get("z", 0.0))
		var yaw_rad : float = deg_to_rad(float(site.get("yaw_deg", 0.0)))
		var scl : float = float(site.get("scale", 1.0))
		rng.seed = int(round(cx * 37.0 + cz * 91.0))

		if model == "bamboo":
			var stems : int = clampi(int(site.get("stems", 5)), 1, BAMBOO_STAND.size())
			var aabb : AABB = tree_mesh_aabbs.get("bamboo_a", AABB(Vector3(-1.4, 0.0, -1.4), Vector3(2.8, 9.5, 2.8)))
			var base_h : float = aabb.size.y * scl
			for s_i in range(stems):
				var sv : Vector3 = BAMBOO_STAND[s_i]
				var off : Vector2 = Vector2(sv.x, sv.y).rotated(-yaw_rad) * scl
				var bx : float = cx + off.x
				var bz : float = cz + off.y
				var stem_h : float = base_h * sv.z
				# Slender bamboo culm shadow
				_splat_trunk_segment(buf, bx, bz, stem_h * 0.80, 0.14 * scl, px_dir, pz_dir, 0.56)
				# Airy feathery upper bamboo leaf canopy
				for f_k in range(2):
					var h_f : float = stem_h * (0.58 + 0.24 * float(f_k))
					var sx : float = bx + px_dir * h_f + rng.randf_range(-0.35, 0.35)
					var sz : float = bz + pz_dir * h_f + rng.randf_range(-0.35, 0.35)
					_splat_soft_disc(buf, sx, sz, (1.45 + 0.35 * float(f_k)) * scl, 0.44)

		elif model.begins_with("coconut_palm"):
			var aabb : AABB = tree_mesh_aabbs.get(model, AABB(Vector3(-3.2, 0.0, -3.2), Vector3(6.4, 11.5, 6.4)))
			var top_h : float = aabb.size.y * scl
			var crown_r : float = maxf(aabb.size.x, aabb.size.z) * 0.44 * scl
			# Tall curving coconut trunk shadow
			_splat_trunk_segment(buf, cx, cz, top_h * 0.86, 0.24 * scl, px_dir, pz_dir, 0.74)
			# Starburst of 7 radiating tropical palm fronds projected onto the ground!
			var crown_x : float = cx + px_dir * (top_h * 0.88)
			var crown_z : float = cz + pz_dir * (top_h * 0.88)
			_splat_soft_disc(buf, crown_x, crown_z, crown_r * 0.34, 0.70)
			for frond in range(7):
				var f_ang : float = yaw_rad + float(frond) * (TAU / 7.0) + rng.randf_range(-0.14, 0.14)
				var f_len : float = crown_r * rng.randf_range(0.82, 1.08)
				var dir_x : float = cos(f_ang)
				var dir_z : float = sin(f_ang)
				_splat_oriented_ellipse(
					buf,
					crown_x + dir_x * (f_len * 0.52),
					crown_z + dir_z * (f_len * 0.52),
					f_len * 0.52,
					0.56 * scl,
					f_ang,
					0.58
				)

		elif model == "betel_palm":
			var aabb : AABB = tree_mesh_aabbs.get("betel_palm", AABB(Vector3(-1.8, 0.0, -1.8), Vector3(3.6, 10.5, 3.6)))
			var top_h : float = aabb.size.y * scl
			var crown_r : float = maxf(aabb.size.x, aabb.size.z) * 0.45 * scl
			_splat_trunk_segment(buf, cx, cz, top_h * 0.90, 0.16 * scl, px_dir, pz_dir, 0.66)
			var crown_x : float = cx + px_dir * (top_h * 0.90)
			var crown_z : float = cz + pz_dir * (top_h * 0.90)
			_splat_soft_disc(buf, crown_x, crown_z, crown_r * 0.42, 0.62)
			for frond in range(5):
				var f_ang : float = yaw_rad + float(frond) * (TAU / 5.0)
				_splat_oriented_ellipse(
					buf,
					crown_x + cos(f_ang) * crown_r * 0.45,
					crown_z + sin(f_ang) * crown_r * 0.45,
					crown_r * 0.48,
					0.42 * scl,
					f_ang,
					0.52
				)

		else:
			# Broadleaf mango / jackfruit / banyan trees: solid trunk + multi-lobe dense crown!
			var aabb : AABB = tree_mesh_aabbs.get(model, AABB(Vector3(-3.2, 0.0, -3.2), Vector3(6.4, 8.2, 6.4)))
			var top_h : float = aabb.size.y * scl
			var base_r : float = maxf(aabb.size.x, aabb.size.z) * 0.45 * scl
			var crown_mid_h : float = top_h * 0.60
			_splat_trunk_segment(buf, cx, cz, crown_mid_h, 0.28 * scl, px_dir, pz_dir, 0.80)
			# Elongate crown slightly along sun direction (since 3D sphere projects to an ellipse!)
			var sun_yaw : float = atan2(pz_dir, px_dir)
			var stretch : float = clampf(1.0 + sqrt(px_dir * px_dir + pz_dir * pz_dir) * 0.22, 1.0, 2.05)
			var mx : float = cx + px_dir * crown_mid_h
			var mz : float = cz + pz_dir * crown_mid_h
			_splat_oriented_ellipse(buf, mx, mz, base_r * stretch, base_r * 0.92, sun_yaw, 0.78)
			# 3 secondary organic foliage lobes so tree shadows never look like boring circles
			for lobe in range(3):
				var l_ang : float = yaw_rad + float(lobe) * (TAU / 3.0) + rng.randf_range(-0.3, 0.3)
				var l_h : float = top_h * rng.randf_range(0.50, 0.78)
				var l_rad : float = base_r * rng.randf_range(0.52, 0.74)
				var lx : float = cx + cos(l_ang) * base_r * 0.38 + px_dir * l_h
				var lz : float = cz + sin(l_ang) * base_r * 0.38 + pz_dir * l_h
				_splat_oriented_ellipse(buf, lx, lz, l_rad * stretch * 0.88, l_rad * 0.86, sun_yaw, 0.66)

	# Low hedgerow bushes: subtle directional mini-shadow on the ground beside each bush
	for sh in shrub_sites:
		var sx : float = float(sh.get("x", 0.0))
		var sz : float = float(sh.get("z", 0.0))
		var sw : float = float(sh.get("width", 1.0))
		var sh_h : float = float(sh.get("height", 0.9))
		var sun_yaw : float = atan2(pz_dir, px_dir)
		var off_h : float = sh_h * 0.55
		_splat_oriented_ellipse(
			buf,
			sx + px_dir * off_h,
			sz + pz_dir * off_h,
			maxf(sw * 0.68, off_h * sqrt(px_dir * px_dir + pz_dir * pz_dir) * 0.65),
			sw * 0.58,
			sun_yaw,
			0.44
		)


func _splat_trunk_segment(
	buf : PackedFloat32Array,
	x0 : float, z0 : float,
	height : float,
	radius : float,
	px_dir : float, pz_dir : float,
	opacity : float
):
	var x1 : float = x0 + px_dir * height
	var z1 : float = z0 + pz_dir * height
	var seg_len : float = Vector2(x1 - x0, z1 - z0).length()
	if seg_len < 0.08:
		_splat_soft_disc(buf, x0, z0, radius * 1.4, opacity)
		return
	var steps : int = maxi(2, int(ceil(seg_len * float(PIXELS_PER_METER) * 1.25)))
	for s in range(steps + 1):
		var t : float = float(s) / float(steps)
		_splat_soft_disc(buf, lerpf(x0, x1, t), lerpf(z0, z1, t), radius * lerpf(1.25, 0.85, t), opacity)


func _splat_soft_disc(buf : PackedFloat32Array, wx : float, wz : float, radius : float, opacity : float):
	if radius <= 0.05:
		return
	var c0 : int = clampi(int(floor((wx - radius - WORLD_X_MIN) * PIXELS_PER_METER)), 0, MAP_W - 1)
	var c1 : int = clampi(int(ceil((wx + radius - WORLD_X_MIN) * PIXELS_PER_METER)), 0, MAP_W - 1)
	var r0 : int = clampi(int(floor((wz - radius - WORLD_Z_MIN) * PIXELS_PER_METER)), 0, MAP_H - 1)
	var r1 : int = clampi(int(ceil((wz + radius - WORLD_Z_MIN) * PIXELS_PER_METER)), 0, MAP_H - 1)
	var inv_r : float = 1.0 / radius
	for row in range(r0, r1 + 1):
		var dz : float = (WORLD_Z_MIN + float(row) / float(PIXELS_PER_METER)) - wz
		var row_off : int = row * MAP_W
		for col in range(c0, c1 + 1):
			var dx : float = (WORLD_X_MIN + float(col) / float(PIXELS_PER_METER)) - wx
			var d_norm : float = sqrt(dx * dx + dz * dz) * inv_r
			if d_norm < 1.0:
				var w : float = (1.0 - smoothstep(0.35, 1.0, d_norm)) * opacity
				var idx : int = row_off + col
				if w > buf[idx]:
					buf[idx] = w


func _splat_oriented_ellipse(
	buf : PackedFloat32Array,
	wx : float, wz : float,
	rx : float, rz : float,
	angle_rad : float,
	opacity : float
):
	var max_r : float = maxf(rx, rz)
	if max_r <= 0.05:
		return
	var ca : float = cos(angle_rad)
	var sa : float = sin(angle_rad)
	var inv_rx : float = 1.0 / maxf(rx, 0.08)
	var inv_rz : float = 1.0 / maxf(rz, 0.08)
	var c0 : int = clampi(int(floor((wx - max_r - WORLD_X_MIN) * PIXELS_PER_METER)), 0, MAP_W - 1)
	var c1 : int = clampi(int(ceil((wx + max_r - WORLD_X_MIN) * PIXELS_PER_METER)), 0, MAP_W - 1)
	var r0 : int = clampi(int(floor((wz - max_r - WORLD_Z_MIN) * PIXELS_PER_METER)), 0, MAP_H - 1)
	var r1 : int = clampi(int(ceil((wz + max_r - WORLD_Z_MIN) * PIXELS_PER_METER)), 0, MAP_H - 1)
	for row in range(r0, r1 + 1):
		var dz : float = (WORLD_Z_MIN + float(row) / float(PIXELS_PER_METER)) - wz
		var row_off : int = row * MAP_W
		for col in range(c0, c1 + 1):
			var dx : float = (WORLD_X_MIN + float(col) / float(PIXELS_PER_METER)) - wx
			var lx : float = (dx * ca + dz * sa) * inv_rx
			var lz : float = (-dx * sa + dz * ca) * inv_rz
			var d_norm : float = sqrt(lx * lx + lz * lz)
			if d_norm < 1.0:
				var w : float = (1.0 - smoothstep(0.32, 1.0, d_norm)) * opacity
				var idx : int = row_off + col
				if w > buf[idx]:
					buf[idx] = w


func _apply_terrain_bank_shadow(buf : PackedFloat32Array, to_sun : Vector3):
	var horiz : Vector2 = Vector2(to_sun.x, to_sun.z)
	var h_len : float = horiz.length()
	if h_len < 0.001:
		return
	var step_dir : Vector2 = horiz / h_len
	var slope_tan : float = to_sun.y / h_len
	for row in range(1, MAP_H - 1):
		var wz : float = WORLD_Z_MIN + float(row) / float(PIXELS_PER_METER)
		var row_off : int = row * MAP_W
		for col in range(1, MAP_W - 1):
			var idx : int = row_off + col
			var h0 : float = baked_ground_heights[idx]
			if h0 < -0.78:
				continue
			var wx : float = WORLD_X_MIN + float(col) / float(PIXELS_PER_METER)
			# Quick 4-step terrain march up to 8m toward the sun for sunken riverbanks
			for dist in [1.5, 3.0, 5.0, 7.5]:
				var sx : float = wx + step_dir.x * dist
				var sz : float = wz + step_dir.y * dist
				var sh : float = ground.sample_terrain_height(sx, sz)
				if sh > h0 + slope_tan * dist + 0.14:
					buf[idx] = maxf(buf[idx], 0.52)
					break


func _blur_horizontal(src : PackedFloat32Array, dst : PackedFloat32Array):
	for row in range(MAP_H):
		var off : int = row * MAP_W
		dst[off] = src[off]
		dst[off + MAP_W - 1] = src[off + MAP_W - 1]
		for col in range(1, MAP_W - 1):
			var i : int = off + col
			var v0 : float = src[i - 2] if col >= 2 else src[i - 1]
			var v4 : float = src[i + 2] if col <= MAP_W - 3 else src[i + 1]
			dst[i] = v0 * 0.06 + src[i - 1] * 0.24 + src[i] * 0.40 + src[i + 1] * 0.24 + v4 * 0.06


func _blur_vertical(src : PackedFloat32Array, dst : PackedFloat32Array):
	for col in range(MAP_W):
		dst[col] = src[col]
		dst[(MAP_H - 1) * MAP_W + col] = src[(MAP_H - 1) * MAP_W + col]
	for row in range(1, MAP_H - 1):
		var off : int = row * MAP_W
		var off_m2 : int = (row - 2) * MAP_W if row >= 2 else (row - 1) * MAP_W
		var off_m1 : int = (row - 1) * MAP_W
		var off_p1 : int = (row + 1) * MAP_W
		var off_p2 : int = (row + 2) * MAP_W if row <= MAP_H - 3 else (row + 1) * MAP_W
		for col in range(MAP_W):
			dst[off + col] = (
				src[off_m2 + col] * 0.06
				+ src[off_m1 + col] * 0.24
				+ src[off + col] * 0.40
				+ src[off_p1 + col] * 0.24
				+ src[off_p2 + col] * 0.06
			)
