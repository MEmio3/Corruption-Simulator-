# File: godot_client/scripts/village_ferry_system.gd
# Purpose: Complete 2-Boat Rural Bangladeshi River Ferry System bridging B24 Village Ferry Ghat
#          (South Bank) and B27 North Bank Boatman's Hut (North Bank):
#          - Reuses our artist-sculpted clinker-planked wooden Dinghy/Nouka model & PBR materials
#            directly from VIPFishPondPavilion_B03 (zero extra VRAM, full curved ribs, thwarts,
#            tarred hull, forged mooring rings, jute rope & carved wooden paddle!).
#          - 2 dedicated boats on parallel non-colliding lanes (SouthBoat home = B24, NorthBoat
#            home = B27) so NEITHER ghat ever stays boatless!
#          - Visible mooring rope line + passenger boarding queue line & waiting villagers near
#            the ghat (because initially there is no bridge across the river!).
#          - Mandatory 500 BDT Ferry Ticket purchased from each ghat's Ticket Master NPC [E].
#          - Strict mid-river boarding lock: while a boat is crossing or returning empty home,
#            nobody else can board until it finishes delivering its rider and returns to dock!
class_name VillageFerrySystem
extends Node3D

const FERRY_TICKET_PRICE_BDT : int = 500
const RIVER_WATER_SURFACE_Y : float = -0.72
const BOAT_CROSS_DURATION_SEC : float = 10.5
const BOAT_UNLOAD_PAUSE_SEC : float = 1.25
const BOAT_RETURN_DURATION_SEC : float = 9.0
const INTERACT_RANGE_METERS : float = 4.6
const BOAT_MODEL_SCALE : float = 1.26

enum BoatState {
	DOCKED_AT_HOME,
	CROSSING_TO_FAR_SHORE,
	UNLOADING_AT_FAR_SHORE,
	RETURNING_TO_HOME,
}

# Local ferry ticket & wallet state (in live matches syncs with active pocket cash)
var free_explore_wallet_bdt : int = 5000
var has_south_ghat_ticket : bool = false
var has_north_ghat_ticket : bool = false
var active_riding_boat_id : String = ""

# Runtime references
var player_controller : CharacterBody3D = null
var villagers_manager : Node = null
var south_ghat_root : Node3D = null
var north_hut_root : Node3D = null
var b03_pavilion_root : Node3D = null

var ticket_npcs : Array[Dictionary] = []
var waiting_line_npcs : Array[Dictionary] = []
var ferry_boats : Dictionary = {}  # "SOUTH" | "NORTH" -> Dictionary state + 3D nodes

# Shared PBR materials for North Landing Jetty, mooring rope lines & queue posts
var hull_dark_wood_mat : StandardMaterial3D = null
var deck_plank_mat : StandardMaterial3D = null
var bamboo_pole_mat : StandardMaterial3D = null
var rope_jute_mat : StandardMaterial3D = null
var queue_stripe_mat : StandardMaterial3D = null

# Minimal bottom-center interaction prompt HUD (visible ONLY near ticket NPCs, docks, queue, or while riding!)
var ferry_hud_layer : CanvasLayer = null
var prompt_panel : PanelContainer = null
var prompt_label : Label = null
var status_toast_label : Label = null
var toast_timer : float = 0.0
var active_prompt_action : Dictionary = {}
var wave_clock_seconds : float = 0.0


func _ready():
	_build_ferry_prompt_hud()
	# Defer 2 frames so VillageBuildingsLoader & VillageMarketVillagers finish spawning B03, B24, B27 & clay scenes
	call_deferred("_initialize_ferry_system_deferred")


func _initialize_ferry_system_deferred():
	await get_tree().process_frame
	var root_scene : Node = get_parent()
	if root_scene == null:
		return

	var bldg : Node = root_scene.get_node_or_null("VillageBuildings")
	if bldg != null and bldg.get("is_buildings_ready") == false and bldg.has_signal("buildings_ready"):
		await bldg.buildings_ready
	var vmv : Node = root_scene.find_child("VillageMarketVillagers", true, false)
	if vmv != null and vmv.get("is_npcs_ready") == false and vmv.has_signal("npcs_ready"):
		await vmv.npcs_ready

	player_controller = root_scene.find_child("FirstPersonTestPlayer", true, false) as CharacterBody3D
	villagers_manager = vmv
	south_ghat_root = root_scene.find_child("VillageFerryGhat_B24", true, false) as Node3D
	north_hut_root = root_scene.find_child("NorthBankBoatmanHut_B27", true, false) as Node3D
	b03_pavilion_root = root_scene.find_child("VIPFishPondPavilion_B03", true, false) as Node3D

	if south_ghat_root == null or north_hut_root == null:
		push_warning("VillageFerrySystem: Could not locate B24 or B27 ghat landmarks.")
		return

	_build_shared_ghat_materials()
	_build_north_bank_wooden_landing_jetty()
	_spawn_both_ghat_ticket_npcs()
	_spawn_ghat_queue_lines_and_waiting_villagers()
	_spawn_both_river_ferry_boats()
	print("VillageFerrySystem: Ready! 2 sculpted B03 Dinghy ferry boats + 2 Ticket NPCs + ghat queue lines active.")


# ==============================================================================
# 1. SHARED WEATHERED TIMBER, BAMBOO & MOORING ROPE MATERIALS
# ==============================================================================
func _build_shared_ghat_materials():
	hull_dark_wood_mat = StandardMaterial3D.new()
	hull_dark_wood_mat.albedo_color = Color(0.56, 0.37, 0.22)
	hull_dark_wood_mat.roughness = 0.78
	if ResourceLoader.exists("res://textures/buildings/wholesaler_main_stall/haat_weathered_sal_timber_albedo.png"):
		hull_dark_wood_mat.albedo_texture = load("res://textures/buildings/wholesaler_main_stall/haat_weathered_sal_timber_albedo.png") as Texture2D
		hull_dark_wood_mat.albedo_color = Color(0.76, 0.62, 0.48)
	if ResourceLoader.exists("res://textures/buildings/wholesaler_main_stall/haat_weathered_sal_timber_normal.png"):
		hull_dark_wood_mat.normal_enabled = true
		hull_dark_wood_mat.normal_texture = load("res://textures/buildings/wholesaler_main_stall/haat_weathered_sal_timber_normal.png") as Texture2D
	if ResourceLoader.exists("res://textures/buildings/wholesaler_main_stall/haat_weathered_sal_timber_roughness.png"):
		hull_dark_wood_mat.roughness = 1.0
		hull_dark_wood_mat.roughness_texture = load("res://textures/buildings/wholesaler_main_stall/haat_weathered_sal_timber_roughness.png") as Texture2D

	deck_plank_mat = StandardMaterial3D.new()
	deck_plank_mat.albedo_color = Color(0.68, 0.54, 0.38)
	deck_plank_mat.roughness = 0.84
	if ResourceLoader.exists("res://textures/buildings/wholesaler_main_stall/haat_raw_pallet_planks_albedo.png"):
		deck_plank_mat.albedo_texture = load("res://textures/buildings/wholesaler_main_stall/haat_raw_pallet_planks_albedo.png") as Texture2D
		deck_plank_mat.albedo_color = Color(0.84, 0.74, 0.62)

	bamboo_pole_mat = StandardMaterial3D.new()
	bamboo_pole_mat.albedo_color = Color(0.88, 0.78, 0.58)
	bamboo_pole_mat.roughness = 0.70
	if ResourceLoader.exists("res://textures/buildings/bamboo_harvest_shed/b10_bamboo_golden_albedo.png"):
		bamboo_pole_mat.albedo_texture = load("res://textures/buildings/bamboo_harvest_shed/b10_bamboo_golden_albedo.png") as Texture2D

	rope_jute_mat = StandardMaterial3D.new()
	rope_jute_mat.albedo_color = Color(0.68, 0.54, 0.34)
	rope_jute_mat.roughness = 0.90
	if ResourceLoader.exists("res://textures/buildings/bamboo_harvest_shed/b10_jute_rope_albedo.png"):
		rope_jute_mat.albedo_texture = load("res://textures/buildings/bamboo_harvest_shed/b10_jute_rope_albedo.png") as Texture2D

	queue_stripe_mat = StandardMaterial3D.new()
	queue_stripe_mat.albedo_color = Color(0.95, 0.78, 0.24)
	queue_stripe_mat.roughness = 0.75


# ==============================================================================
# 2. RUSTIC WOODEN LANDING JETTY AT B27 NORTH BANK SO BOTH SHORES HAVE DRY BOARDING
# ==============================================================================
func _build_north_bank_wooden_landing_jetty():
	var jetty_root : Node3D = Node3D.new()
	jetty_root.name = "B27_NorthBankLandingJetty"
	add_child(jetty_root)

	var shore_start : Vector3 = Vector3(-104.0, -0.04, -66.3)
	var water_end : Vector3 = Vector3(-97.2, -0.26, -59.8)
	var mid_pt : Vector3 = (shore_start + water_end) * 0.5
	var run_vec : Vector3 = water_end - shore_start
	var jetty_length : float = Vector2(run_vec.x, run_vec.z).length()
	var jetty_yaw : float = atan2(run_vec.x, run_vec.z)
	var pitch_rad : float = -atan2(run_vec.y, jetty_length)

	jetty_root.global_position = mid_pt
	jetty_root.rotation = Vector3(0.0, jetty_yaw, 0.0)

	var deck_mi : MeshInstance3D = MeshInstance3D.new()
	var deck_box : BoxMesh = BoxMesh.new()
	deck_box.size = Vector3(2.35, 0.14, jetty_length + 0.4)
	deck_mi.mesh = deck_box
	deck_mi.material_override = deck_plank_mat
	deck_mi.rotation.x = pitch_rad
	jetty_root.add_child(deck_mi)

	var plank_count : int = 20
	var plank_mesh : BoxMesh = BoxMesh.new()
	plank_mesh.size = Vector3(2.38, 0.04, 0.30)
	for i in range(plank_count):
		var frac : float = (float(i) / float(plank_count - 1)) - 0.5
		var local_z : float = frac * jetty_length
		var local_y : float = -local_z * sin(pitch_rad) + 0.075
		var p_mi : MeshInstance3D = MeshInstance3D.new()
		p_mi.mesh = plank_mesh
		p_mi.material_override = hull_dark_wood_mat
		p_mi.position = Vector3(0.0, local_y, local_z)
		p_mi.rotation.x = pitch_rad
		jetty_root.add_child(p_mi)

	var piling_mesh : CylinderMesh = CylinderMesh.new()
	piling_mesh.top_radius = 0.085
	piling_mesh.bottom_radius = 0.10
	piling_mesh.height = 2.6
	piling_mesh.radial_segments = 10
	for z_frac in [-0.45, -0.15, 0.15, 0.46]:
		var pz : float = z_frac * jetty_length
		for side_x in [-1.12, 1.12]:
			var pole_mi : MeshInstance3D = MeshInstance3D.new()
			pole_mi.mesh = piling_mesh
			pole_mi.material_override = bamboo_pole_mat
			var extra_top : float = 0.0
			if z_frac > 0.3:
				extra_top = 0.65
			pole_mi.position = Vector3(side_x, -0.85 + extra_top, pz)
			jetty_root.add_child(pole_mi)

	var jetty_body : StaticBody3D = StaticBody3D.new()
	jetty_body.name = "NorthLandingJetty_Collision"
	jetty_root.add_child(jetty_body)
	var col_shape : CollisionShape3D = CollisionShape3D.new()
	var col_box : BoxShape3D = BoxShape3D.new()
	col_box.size = Vector3(2.40, 0.18, jetty_length + 0.45)
	col_shape.shape = col_box
	col_shape.rotation.x = pitch_rad
	jetty_body.add_child(col_shape)


# ==============================================================================
# 3. TICKET MASTER NPCS + FERRY PASSENGER QUEUE LINE NEAR BOTH BOATS
# ==============================================================================
func _spawn_both_ghat_ticket_npcs():
	ticket_npcs.clear()

	# 1. South Ghat Ticket Master centered cleanly behind the barred Ticket Window of B24
	var south_npc_pos : Vector3 = south_ghat_root.to_global(Vector3(3.68, 0.72, -2.02))
	var south_interact_pos : Vector3 = south_ghat_root.to_global(Vector3(3.68, 0.58, -1.05))
	var south_npc_yaw : float = south_ghat_root.global_rotation.y
	var south_npc : ClayCharacterAnimator = _spawn_clay_npc(
		"Villager02", "SouthGhatTicketMaster", south_npc_pos, south_npc_yaw, 1, 1, 0, 101
	)
	ticket_npcs.append({
		"ghat_id": "SOUTH",
		"npc_name": "Rahim Ticket Master",
		"ghat_title": "B24 South Ferry Counter",
		"animator": south_npc,
		"interact_pos": south_interact_pos,
	})

	# 2. North Bank Ghat Master standing right beside B27's wooden boat landing
	var north_npc_pos : Vector3 = north_hut_root.to_global(Vector3(-1.35, 0.02, 3.65))
	var north_interact_pos : Vector3 = north_hut_root.to_global(Vector3(-0.35, 0.02, 4.10))
	var north_npc_yaw : float = north_hut_root.global_rotation.y + deg_to_rad(28.0)
	var north_npc : ClayCharacterAnimator = _spawn_clay_npc(
		"Villager03", "NorthGhatTicketMaster", north_npc_pos, north_npc_yaw, 3, 2, 3, 202
	)
	ticket_npcs.append({
		"ghat_id": "NORTH",
		"npc_name": "Jamal Ghat Master",
		"ghat_title": "B27 North Ferry Counter",
		"animator": north_npc,
		"interact_pos": north_interact_pos,
	})


# Add visible boarding queue lines (deck boarding strip + bamboo-rope queue lane + waiting villagers)
# near the ferry boats because initially there is no bridge across the river!
func _spawn_ghat_queue_lines_and_waiting_villagers():
	waiting_line_npcs.clear()

	# A. Crisp painted yellow/ochre boarding wait-line strip across B24 pier right in front of the boat gap
	var b24_line : MeshInstance3D = MeshInstance3D.new()
	b24_line.name = "B24_BoardingQueueLine"
	var line_box : BoxMesh = BoxMesh.new()
	line_box.size = Vector3(1.65, 0.015, 0.14)
	b24_line.mesh = line_box
	b24_line.material_override = queue_stripe_mat
	b24_line.position = Vector3(6.95, 0.59, -0.96)
	south_ghat_root.add_child(b24_line)

	# B. Rustic bamboo & jute rope waiting-queue rail along the B24 shore approach leading onto the ghat!
	var queue_posts_local : Array[Vector3] = [
		Vector3(-2.65, 0.0, -1.55),
		Vector3(-4.45, 0.0, -1.75),
		Vector3(-6.25, 0.0, -1.95),
	]
	_build_bamboo_rope_queue_barrier(south_ghat_root, "B24_ShoreQueueBarrier", queue_posts_local)

	# C. 3 Waiting Village Passengers standing neatly in line near B24 Ferry Ghat & B27 North Landing!
	#    Grounded via downward terrain raycast & placed beside the shore approach so walkway stays 100% open!
	var b24_wait_1_pos : Vector3 = _snap_world_pos_to_ground(south_ghat_root.to_global(Vector3(-3.35, 0.20, -0.95)))
	var b24_wait_1_yaw : float = south_ghat_root.global_rotation.y + deg_to_rad(86.0)
	var w1 : ClayCharacterAnimator = _spawn_clay_npc("Villager01", "FerryQueuePassenger_South1", b24_wait_1_pos, b24_wait_1_yaw, 0, 5, 2, 501)
	if w1 != null:
		waiting_line_npcs.append({
			"npc_name": "Salma (Waiting in Line)",
			"animator": w1,
			"pos": b24_wait_1_pos,
			"dialogue": "Still no bridge across the river! We have to line up for the ferry boat every morning.",
		})

	var b24_wait_2_pos : Vector3 = _snap_world_pos_to_ground(south_ghat_root.to_global(Vector3(-4.85, 0.20, -1.12)))
	var b24_wait_2_yaw : float = south_ghat_root.global_rotation.y + deg_to_rad(82.0)
	var w2 : ClayCharacterAnimator = _spawn_clay_npc("Villager03", "FerryQueuePassenger_South2", b24_wait_2_pos, b24_wait_2_yaw, 4, 6, 1, 502)
	if w2 != null:
		waiting_line_npcs.append({
			"npc_name": "Karim (Waiting in Line)",
			"animator": w2,
			"pos": b24_wait_2_pos,
			"dialogue": "Buy your 500 BDT ticket at Rahim's window first — the Majhi won't let anyone on without a ticket!",
		})

	var b27_wait_pos : Vector3 = _snap_world_pos_to_ground(north_hut_root.to_global(Vector3(1.85, 0.20, 4.15)))
	var b27_wait_yaw : float = north_hut_root.global_rotation.y - deg_to_rad(32.0)
	var w3 : ClayCharacterAnimator = _spawn_clay_npc("Villager01", "FerryQueuePassenger_North1", b27_wait_pos, b27_wait_yaw, 2, 8, 5, 503)
	if w3 != null:
		waiting_line_npcs.append({
			"npc_name": "Mizan (North Bank Queue)",
			"animator": w3,
			"pos": b27_wait_pos,
			"dialogue": "Until the Contractor finishes the bridge, Jamal's boat is the only way back to the Haat market!",
		})


func _snap_world_pos_to_ground(world_pos : Vector3) -> Vector3:
	var ws : PhysicsDirectSpaceState3D = get_world_3d().direct_space_state
	if ws == null:
		return world_pos
	var q : PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(
		Vector3(world_pos.x, world_pos.y + 4.0, world_pos.z),
		Vector3(world_pos.x, world_pos.y - 4.0, world_pos.z)
	)
	var hit : Dictionary = ws.intersect_ray(q)
	if not hit.is_empty():
		return Vector3(world_pos.x, float(hit["position"].y), world_pos.z)
	return world_pos


func _build_bamboo_rope_queue_barrier(parent_node : Node3D, barrier_name : String, local_posts : Array[Vector3]):
	var holder : Node3D = Node3D.new()
	holder.name = barrier_name
	parent_node.add_child(holder)

	var post_cyl : CylinderMesh = CylinderMesh.new()
	post_cyl.top_radius = 0.045
	post_cyl.bottom_radius = 0.052
	post_cyl.height = 1.05
	post_cyl.radial_segments = 8

	for i in range(local_posts.size()):
		var p_loc : Vector3 = local_posts[i]
		var p_mi : MeshInstance3D = MeshInstance3D.new()
		p_mi.mesh = post_cyl
		p_mi.material_override = bamboo_pole_mat
		p_mi.position = p_loc + Vector3(0.0, 0.50, 0.0)
		holder.add_child(p_mi)

		if i < local_posts.size() - 1:
			var next_loc : Vector3 = local_posts[i + 1]
			var a_pt : Vector3 = p_loc + Vector3(0.0, 0.84, 0.0)
			var b_pt : Vector3 = next_loc + Vector3(0.0, 0.84, 0.0)
			var seg_len : float = a_pt.distance_to(b_pt)
			var seg_dir : Vector3 = (b_pt - a_pt).normalized()
			var side_ax : Vector3 = Vector3.UP.cross(seg_dir).normalized()
			var rope_basis : Basis = Basis(side_ax, seg_dir, Vector3.UP).orthonormalized()

			var rope_cyl : CylinderMesh = CylinderMesh.new()
			rope_cyl.top_radius = 0.018
			rope_cyl.bottom_radius = 0.018
			rope_cyl.height = seg_len
			rope_cyl.radial_segments = 8
			var rope_mi : MeshInstance3D = MeshInstance3D.new()
			rope_mi.mesh = rope_cyl
			rope_mi.material_override = rope_jute_mat
			rope_mi.transform = Transform3D(rope_basis, (a_pt + b_pt) * 0.5)
			holder.add_child(rope_mi)


func _spawn_clay_npc(
	model_key : String,
	node_name : String,
	world_pos : Vector3,
	world_yaw : float,
	skin_idx : int,
	shirt_idx : int,
	pants_idx : int,
	seed_offset : int
) -> ClayCharacterAnimator:
	var npc : ClayCharacterAnimator = null
	if villagers_manager != null and villagers_manager.has_method("create_clay_character"):
		npc = villagers_manager.create_clay_character(model_key, node_name, seed_offset, skin_idx, shirt_idx, pants_idx)
	if npc == null:
		return null
	add_child(npc)
	npc.global_position = world_pos
	npc.global_rotation = Vector3(0.0, world_yaw, 0.0)
	npc.enable_market_shopkeeper_mode(world_yaw)
	return npc


# ==============================================================================
# 4. REUSE PROPER ARTIST-SCULPTED B03 CLINKER WOODEN DINGHY BOAT MODEL!
# ==============================================================================
func _clone_b03_dinghy_mesh_part(target_parent : Node3D, part_name : String) -> MeshInstance3D:
	if b03_pavilion_root == null:
		return null
	var src_mi : MeshInstance3D = b03_pavilion_root.find_child(part_name, true, false) as MeshInstance3D
	if src_mi == null or src_mi.mesh == null:
		return null

	var dst_mi : MeshInstance3D = MeshInstance3D.new()
	dst_mi.name = part_name + "_Clone"
	dst_mi.mesh = src_mi.mesh
	dst_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON

	# Copy every calibrated PBR surface override material directly from B03 (zero extra VRAM!)
	for surf_idx in range(src_mi.mesh.get_surface_count()):
		var ov_mat : Material = src_mi.get_surface_override_material(surf_idx)
		if ov_mat != null:
			dst_mi.set_surface_override_material(surf_idx, ov_mat)

	target_parent.add_child(dst_mi)
	return dst_mi


func _create_sculpted_ferry_boat_assembly(boat_name : String, majhi_seed : int) -> Dictionary:
	var boat_root : Node3D = Node3D.new()
	boat_root.name = boat_name
	add_child(boat_root)

	var hull_pivot : Node3D = Node3D.new()
	hull_pivot.name = "BoatHullPivot"
	boat_root.add_child(hull_pivot)

	# Align B03 Dinghy's -X pointed bow (+ mooring iron & rope) straight along +Z forward!
	var model_holder : Node3D = Node3D.new()
	model_holder.name = "SculptedDinghyModelHolder"
	model_holder.rotation.y = deg_to_rad(90.0)
	model_holder.scale = Vector3.ONE * BOAT_MODEL_SCALE
	model_holder.position = Vector3(0.0, -0.05, 0.0)
	hull_pivot.add_child(model_holder)

	_clone_b03_dinghy_mesh_part(model_holder, "Dinghy_Clinker_Hull_Shell")
	_clone_b03_dinghy_mesh_part(model_holder, "Dinghy_Ribs_Gunwales_And_Thwarts")
	_clone_b03_dinghy_mesh_part(model_holder, "Dinghy_Mooring_Hardware_And_Rope")

	# Clay Boatman (Majhi) standing cleanly at the stern thwart facing forward (+Z)
	var majhi_model : String = "Villager01"
	var shirt_color_idx : int = 7
	if majhi_seed % 2 == 1:
		majhi_model = "Villager02"
		shirt_color_idx = 4
	var majhi_anim : ClayCharacterAnimator = null
	if villagers_manager != null and villagers_manager.has_method("create_clay_character"):
		majhi_anim = villagers_manager.create_clay_character(
			majhi_model, boat_name + "_Majhi", majhi_seed, 2, shirt_color_idx, 1
		)
	if majhi_anim != null:
		hull_pivot.add_child(majhi_anim)
		majhi_anim.position = Vector3(0.0, 0.14, -1.42)
		majhi_anim.rotation.y = 0.0

	# Seated passenger position right on the sculpted mid-front thwart with crystal-clear open river view!
	var passenger_seat : Marker3D = Marker3D.new()
	passenger_seat.name = "PassengerSeatMarker"
	passenger_seat.position = Vector3(0.0, 0.04, 0.72)
	hull_pivot.add_child(passenger_seat)

	# Bow mooring attachment point for the live jute mooring rope line!
	var bow_tie_marker : Marker3D = Marker3D.new()
	bow_tie_marker.name = "BowMooringRingMarker"
	bow_tie_marker.position = Vector3(0.0, 0.72, 2.38)
	hull_pivot.add_child(bow_tie_marker)

	return {
		"root": boat_root,
		"hull_pivot": hull_pivot,
		"majhi": majhi_anim,
		"seat_marker": passenger_seat,
		"bow_tie_marker": bow_tie_marker,
	}


# Create a visible taut braided jute mooring line stretching from the ghat mooring bollard to the docked boat!
func _create_dynamic_mooring_line(line_name : String) -> MeshInstance3D:
	var line_mi : MeshInstance3D = MeshInstance3D.new()
	line_mi.name = line_name
	var cyl : CylinderMesh = CylinderMesh.new()
	cyl.top_radius = 0.020
	cyl.bottom_radius = 0.020
	cyl.height = 1.0
	cyl.radial_segments = 8
	line_mi.mesh = cyl
	line_mi.material_override = rope_jute_mat
	add_child(line_mi)
	return line_mi


func _update_mooring_line_transform(line_mi : MeshInstance3D, post_world : Vector3, boat_ring_world : Vector3, is_tied : bool):
	if line_mi == null:
		return
	line_mi.visible = is_tied
	if not is_tied:
		return
	var diff_vec : Vector3 = boat_ring_world - post_world
	var dist_m : float = diff_vec.length()
	if dist_m < 0.05:
		line_mi.visible = false
		return
	var dir_n : Vector3 = diff_vec / dist_m
	var ref_up : Vector3 = Vector3.UP
	if absf(dir_n.dot(ref_up)) > 0.95:
		ref_up = Vector3.RIGHT
	var side_ax : Vector3 = ref_up.cross(dir_n).normalized()
	var ortho_z : Vector3 = side_ax.cross(dir_n).normalized()
	var rope_basis : Basis = Basis(side_ax, dir_n, ortho_z).orthonormalized()
	rope_basis = rope_basis.scaled(Vector3(1.0, dist_m, 1.0))
	line_mi.global_transform = Transform3D(rope_basis, (post_world + boat_ring_world) * 0.5)


func _spawn_both_river_ferry_boats():
	ferry_boats.clear()

	# --- BOAT 1: SOUTH BOAT (Home = B24 South Ferry Ghat, East Crossing Lane) ---
	var south_home_dock : Vector3 = south_ghat_root.to_global(Vector3(8.10, 0.0, -3.45))
	south_home_dock.y = RIVER_WATER_SURFACE_Y
	var south_far_dock : Vector3 = Vector3(-95.8, RIVER_WATER_SURFACE_Y, -60.6)
	var south_board_trigger : Vector3 = south_ghat_root.to_global(Vector3(7.15, 0.58, -1.15))
	var south_drop_on_north : Vector3 = Vector3(-98.4, -0.06, -61.0)
	var south_bollard_world : Vector3 = south_ghat_root.to_global(Vector3(9.28, 1.25, -1.30))

	var south_parts : Dictionary = _create_sculpted_ferry_boat_assembly("SouthFerryNouka_B24", 301)
	var south_forward_dir : Vector3 = (south_far_dock - south_home_dock).normalized()
	var south_forward_yaw : float = atan2(south_forward_dir.x, south_forward_dir.z)
	var south_docked_yaw : float = south_ghat_root.global_rotation.y + deg_to_rad(90.0)
	south_parts["root"].global_position = south_home_dock
	south_parts["root"].rotation.y = south_docked_yaw

	ferry_boats["SOUTH"] = {
		"boat_id": "SOUTH",
		"boat_title": "South Ghat Nouka",
		"home_ghat_name": "B24 South Ferry Ghat",
		"far_ghat_name": "B27 North Bank Landing",
		"root": south_parts["root"],
		"hull_pivot": south_parts["hull_pivot"],
		"majhi": south_parts["majhi"],
		"seat_marker": south_parts["seat_marker"],
		"bow_tie_marker": south_parts["bow_tie_marker"],
		"mooring_line": _create_dynamic_mooring_line("SouthBoatMooringLine"),
		"home_bollard_pos": south_bollard_world,
		"home_dock_pos": south_home_dock,
		"far_dock_pos": south_far_dock,
		"board_trigger_pos": south_board_trigger,
		"far_disembark_pos": south_drop_on_north,
		"docked_yaw": south_docked_yaw,
		"forward_yaw": south_forward_yaw,
		"return_yaw": south_forward_yaw + PI,
		"state": BoatState.DOCKED_AT_HOME,
		"progress": 0.0,
		"state_timer": 0.0,
		"ripple_cooldown": 0.0,
		"has_local_rider": false,
		"wave_phase": 0.0,
	}

	# --- BOAT 2: NORTH BOAT (Home = B27 North Bank Landing, Parallel West Lane — ZERO Collision!) ---
	var north_home_dock : Vector3 = Vector3(-98.4, RIVER_WATER_SURFACE_Y, -57.6)
	var north_far_dock : Vector3 = south_ghat_root.to_global(Vector3(11.35, 0.0, 0.65))
	north_far_dock.y = RIVER_WATER_SURFACE_Y
	var north_board_trigger : Vector3 = Vector3(-97.8, -0.14, -60.4)
	var north_drop_on_south : Vector3 = south_ghat_root.to_global(Vector3(8.45, 0.68, 0.0))
	var north_bollard_world : Vector3 = Vector3(-98.05, 0.72, -59.15)

	var north_parts : Dictionary = _create_sculpted_ferry_boat_assembly("NorthFerryNouka_B27", 402)
	var north_forward_dir : Vector3 = (north_far_dock - north_home_dock).normalized()
	var north_forward_yaw : float = atan2(north_forward_dir.x, north_forward_dir.z)
	var north_docked_yaw : float = north_forward_yaw
	north_parts["root"].global_position = north_home_dock
	north_parts["root"].rotation.y = north_docked_yaw

	ferry_boats["NORTH"] = {
		"boat_id": "NORTH",
		"boat_title": "North Bank Nouka",
		"home_ghat_name": "B27 North Bank Landing",
		"far_ghat_name": "B24 South Ferry Ghat",
		"root": north_parts["root"],
		"hull_pivot": north_parts["hull_pivot"],
		"majhi": north_parts["majhi"],
		"seat_marker": north_parts["seat_marker"],
		"bow_tie_marker": north_parts["bow_tie_marker"],
		"mooring_line": _create_dynamic_mooring_line("NorthBoatMooringLine"),
		"home_bollard_pos": north_bollard_world,
		"home_dock_pos": north_home_dock,
		"far_dock_pos": north_far_dock,
		"board_trigger_pos": north_board_trigger,
		"far_disembark_pos": north_drop_on_south,
		"docked_yaw": north_docked_yaw,
		"forward_yaw": north_forward_yaw,
		"return_yaw": north_forward_yaw + PI,
		"state": BoatState.DOCKED_AT_HOME,
		"progress": 0.0,
		"state_timer": 0.0,
		"ripple_cooldown": 0.0,
		"has_local_rider": false,
		"wave_phase": 2.1,
	}


# ==============================================================================
# 5. MINIMAL INTERACTION PROMPT HUD (ONLY VISIBLE NEAR GHATS / WHILE RIDING!)
# ==============================================================================
func _build_ferry_prompt_hud():
	ferry_hud_layer = CanvasLayer.new()
	ferry_hud_layer.name = "VillageFerryHudLayer"
	ferry_hud_layer.layer = 11
	add_child(ferry_hud_layer)

	prompt_panel = PanelContainer.new()
	prompt_panel.name = "FerryInteractPrompt"
	prompt_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	prompt_panel.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	prompt_panel.offset_left = -280.0
	prompt_panel.offset_right = 280.0
	prompt_panel.offset_top = -126.0
	prompt_panel.offset_bottom = -74.0
	prompt_panel.visible = false

	var style : StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = Color("#fffaf0")
	style.border_color = Color("#241712")
	style.set_border_width_all(3)
	style.border_width_bottom = 6
	style.set_corner_radius_all(16)
	style.shadow_color = Color(0.08, 0.04, 0.02, 0.36)
	style.shadow_size = 5
	style.shadow_offset = Vector2(0, 4)
	style.content_margin_left = 22
	style.content_margin_right = 22
	style.content_margin_top = 10
	style.content_margin_bottom = 10
	prompt_panel.add_theme_stylebox_override("panel", style)
	ferry_hud_layer.add_child(prompt_panel)

	prompt_label = Label.new()
	prompt_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	prompt_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	prompt_label.add_theme_font_size_override("font_size", 18)
	prompt_label.add_theme_color_override("font_color", Color("#241712"))
	prompt_panel.add_child(prompt_label)

	status_toast_label = Label.new()
	status_toast_label.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	status_toast_label.offset_left = -360.0
	status_toast_label.offset_right = 360.0
	status_toast_label.offset_top = -168.0
	status_toast_label.offset_bottom = -132.0
	status_toast_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	status_toast_label.add_theme_font_size_override("font_size", 18)
	status_toast_label.add_theme_color_override("font_color", Color("#74ff92"))
	status_toast_label.add_theme_constant_override("outline_size", 4)
	status_toast_label.add_theme_color_override("font_outline_color", Color("#1b102c"))
	status_toast_label.visible = false
	ferry_hud_layer.add_child(status_toast_label)


func _show_ferry_toast(message_text : String, text_color : Color = Color("#74ff92")):
	if status_toast_label == null:
		return
	status_toast_label.text = message_text
	status_toast_label.add_theme_color_override("font_color", text_color)
	status_toast_label.visible = true
	toast_timer = 3.2


# ==============================================================================
# 6. TICKET PURCHASE, QUEUE CHAT & STRICT BOARDING / MID-RIVER LOCK LOGIC ([E])
# ==============================================================================
func _unhandled_input(event : InputEvent):
	if event is InputEventKey and event.pressed and not event.echo:
		var key_ev : InputEventKey = event as InputEventKey
		if key_ev.keycode == KEY_E:
			_handle_interact_key_pressed()


func _handle_interact_key_pressed():
	if active_riding_boat_id != "" or active_prompt_action.is_empty():
		return

	var action_type : String = str(active_prompt_action.get("type", ""))
	if action_type == "BUY_TICKET":
		var ghat_id : String = str(active_prompt_action["ghat_id"])
		var npc_entry : Dictionary = active_prompt_action["npc_entry"]
		buy_ferry_ticket_from_npc(ghat_id, npc_entry)
	elif action_type == "BOARD_BOAT":
		var boat_id : String = str(active_prompt_action["boat_id"])
		attempt_board_ferry_boat(boat_id)
	elif action_type == "TALK_QUEUE_NPC":
		var q_npc : Dictionary = active_prompt_action["queue_npc"]
		var anim : ClayCharacterAnimator = q_npc.get("animator", null) as ClayCharacterAnimator
		if anim != null:
			anim.show_speech_bubble(str(q_npc["npc_name"]), str(q_npc["dialogue"]), 5.2)


func _get_player_available_cash() -> int:
	var game_session : Node = get_node_or_null("/root/GameSession")
	if game_session != null and game_session.is_active_match_session and game_session.api_client != null:
		var state_data : Dictionary = game_session.api_client.latest_match_state
		var players_list : Array = state_data.get("players", [])
		var my_uid : int = game_session.api_client.current_user_id
		for row in players_list:
			if int(row.get("user_id", -1)) == my_uid:
				return int(row.get("pocket_cash", free_explore_wallet_bdt))
	return free_explore_wallet_bdt


func _deduct_ticket_fare_bdt(fare_amount : int) -> bool:
	var current_cash : int = _get_player_available_cash()
	if current_cash < fare_amount:
		return false
	free_explore_wallet_bdt = maxi(0, free_explore_wallet_bdt - fare_amount)

	var game_session : Node = get_node_or_null("/root/GameSession")
	if game_session != null and game_session.is_active_match_session and game_session.api_client != null:
		var state_data : Dictionary = game_session.api_client.latest_match_state
		var players_list : Array = state_data.get("players", [])
		var my_uid : int = game_session.api_client.current_user_id
		for row in players_list:
			if int(row.get("user_id", -1)) == my_uid:
				row["pocket_cash"] = maxi(0, int(row.get("pocket_cash", 0)) - fare_amount)
				break
	return true


func buy_ferry_ticket_from_npc(ghat_id : String, npc_entry : Dictionary) -> bool:
	var npc_anim : ClayCharacterAnimator = npc_entry.get("animator", null) as ClayCharacterAnimator
	var speaker_title : String = str(npc_entry.get("npc_name", "Ghat Master"))

	if ghat_id == "SOUTH" and has_south_ghat_ticket:
		if npc_anim != null:
			npc_anim.show_speech_bubble(speaker_title, "You already have a ticket! Step to the boarding line and press [E] on the boat.", 4.5)
		_show_ferry_toast("You already hold a South Ghat Ferry Ticket!", Color("#ffe37d"))
		return true

	if ghat_id == "NORTH" and has_north_ghat_ticket:
		if npc_anim != null:
			npc_anim.show_speech_bubble(speaker_title, "You already have a ticket! Step down the jetty to board the boat.", 4.5)
		_show_ferry_toast("You already hold a North Bank Ferry Ticket!", Color("#ffe37d"))
		return true

	if not _deduct_ticket_fare_bdt(FERRY_TICKET_PRICE_BDT):
		if npc_anim != null:
			npc_anim.show_speech_bubble(speaker_title, "No bridge yet and no free rides! Ferry ticket is 500 BDT.", 5.0)
		_show_ferry_toast("Not enough cash for a 500 BDT Ferry Ticket!", Color("#ff7676"))
		return false

	if ghat_id == "SOUTH":
		has_south_ghat_ticket = true
	else:
		has_north_ghat_ticket = true

	var remaining_cash : int = _get_player_available_cash()
	if npc_anim != null:
		npc_anim.show_speech_bubble(speaker_title, "No bridge in the river yet — ticket stamped! Board the Nouka at the line.", 5.2)
	_show_ferry_toast("Ferry Ticket bought (-500 BDT)  |  Cash: %d BDT" % remaining_cash, Color("#74ff92"))
	return true


func attempt_board_ferry_boat(boat_id : String) -> bool:
	if not ferry_boats.has(boat_id):
		return false
	var boat : Dictionary = ferry_boats[boat_id]
	var majhi : ClayCharacterAnimator = boat.get("majhi", null) as ClayCharacterAnimator

	if int(boat["state"]) != BoatState.DOCKED_AT_HOME:
		_show_ferry_toast("Boat is out on the river! Wait until it reaches the other shore and returns.", Color("#ffd56b"))
		return false

	var has_valid_ticket : bool = false
	if boat_id == "SOUTH":
		has_valid_ticket = has_south_ghat_ticket
	else:
		has_valid_ticket = has_north_ghat_ticket

	if not has_valid_ticket:
		if majhi != null:
			majhi.show_speech_bubble("Boatman (Majhi)", "Buy your 500 BDT ticket from the Ghat Master first before boarding!", 4.8)
		_show_ferry_toast("Ticket required! Buy a 500 BDT ticket from the Ghat Master first.", Color("#ff8a65"))
		return false

	if boat_id == "SOUTH":
		has_south_ghat_ticket = false
	else:
		has_north_ghat_ticket = false

	boat["state"] = BoatState.CROSSING_TO_FAR_SHORE
	boat["progress"] = 0.0
	boat["state_timer"] = 0.0
	boat["has_local_rider"] = true
	active_riding_boat_id = boat_id

	if majhi != null:
		majhi.show_speech_bubble("Boatman (Majhi)", "Untying the mooring line — crossing to " + str(boat["far_ghat_name"]) + "!", 3.5)

	if player_controller != null and player_controller.has_method("set_boat_ride_lock"):
		var seat_marker : Marker3D = boat["seat_marker"] as Marker3D
		player_controller.set_boat_ride_lock(true, seat_marker.global_position, float(boat["forward_yaw"]) + PI)

	_show_ferry_toast("Crossing river to " + str(boat["far_ghat_name"]) + "...", Color("#58dcff"))
	return true


# ==============================================================================
# 7. LIVE SIMULATION LOOP (2 SCULPTED BOATS, MOORING LINE, PADDLE, WAKE & PROMPTS)
# ==============================================================================
func _process(delta_seconds : float):
	wave_clock_seconds = wave_clock_seconds + delta_seconds

	if toast_timer > 0.0:
		toast_timer = toast_timer - delta_seconds
		if toast_timer <= 0.0 and status_toast_label != null:
			status_toast_label.visible = false

	for boat_id in ferry_boats.keys():
		_update_single_ferry_boat(ferry_boats[boat_id], delta_seconds)

	_update_proximity_interaction_prompt()


func _update_single_ferry_boat(boat : Dictionary, delta_seconds : float):
	var boat_root : Node3D = boat["root"] as Node3D
	var hull_pivot : Node3D = boat["hull_pivot"] as Node3D
	var seat_marker : Marker3D = boat["seat_marker"] as Marker3D
	var bow_tie_marker : Marker3D = boat["bow_tie_marker"] as Marker3D
	var mooring_line : MeshInstance3D = boat["mooring_line"] as MeshInstance3D
	var state_val : int = int(boat["state"])
	var phase : float = wave_clock_seconds * 1.85 + float(boat["wave_phase"])

	var is_moving_now : bool = false
	if state_val == BoatState.DOCKED_AT_HOME:
		boat_root.global_position = boat["home_dock_pos"]
		boat_root.rotation.y = lerp_angle(boat_root.rotation.y, float(boat["docked_yaw"]), clampf(delta_seconds * 3.5, 0.0, 1.0))

	elif state_val == BoatState.CROSSING_TO_FAR_SHORE:
		is_moving_now = true
		boat["progress"] = minf(1.0, float(boat["progress"]) + (delta_seconds / BOAT_CROSS_DURATION_SEC))
		var eased_t : float = smoothstep(0.0, 1.0, float(boat["progress"]))
		var start_p : Vector3 = boat["home_dock_pos"]
		var end_p : Vector3 = boat["far_dock_pos"]
		boat_root.global_position = start_p.lerp(end_p, eased_t)
		boat_root.rotation.y = lerp_angle(boat_root.rotation.y, float(boat["forward_yaw"]), clampf(delta_seconds * 5.0, 0.0, 1.0))

		if float(boat["progress"]) >= 1.0:
			boat["state"] = BoatState.UNLOADING_AT_FAR_SHORE
			boat["state_timer"] = 0.0
			_disembark_rider_onto_far_shore(boat)

	elif state_val == BoatState.UNLOADING_AT_FAR_SHORE:
		boat_root.global_position = boat["far_dock_pos"]
		boat["state_timer"] = float(boat["state_timer"]) + delta_seconds
		boat_root.rotation.y = lerp_angle(boat_root.rotation.y, float(boat["return_yaw"]), clampf(delta_seconds * 2.4, 0.0, 1.0))
		if float(boat["state_timer"]) >= BOAT_UNLOAD_PAUSE_SEC:
			boat["state"] = BoatState.RETURNING_TO_HOME
			boat["progress"] = 0.0

	elif state_val == BoatState.RETURNING_TO_HOME:
		is_moving_now = true
		boat["progress"] = minf(1.0, float(boat["progress"]) + (delta_seconds / BOAT_RETURN_DURATION_SEC))
		var eased_ret : float = smoothstep(0.0, 1.0, float(boat["progress"]))
		var far_p : Vector3 = boat["far_dock_pos"]
		var home_p : Vector3 = boat["home_dock_pos"]
		boat_root.global_position = far_p.lerp(home_p, eased_ret)
		boat_root.rotation.y = lerp_angle(boat_root.rotation.y, float(boat["return_yaw"]), clampf(delta_seconds * 4.5, 0.0, 1.0))

		if float(boat["progress"]) >= 1.0:
			boat["state"] = BoatState.DOCKED_AT_HOME
			boat["progress"] = 0.0

	var wave_heave : float = sin(phase) * 0.042
	var wave_roll : float = sin(phase * 0.92 + 0.6) * deg_to_rad(2.0)
	var wave_pitch : float = cos(phase * 0.78) * deg_to_rad(1.2)
	if is_moving_now:
		wave_pitch = wave_pitch + sin(wave_clock_seconds * 4.6) * deg_to_rad(1.0)

	hull_pivot.position.y = wave_heave
	hull_pivot.rotation = Vector3(wave_pitch, 0.0, wave_roll)

	# Keep mooring rope visibly tied between ghat bollard & bow ring whenever docked at home!
	var is_tied_home : bool = (state_val == BoatState.DOCKED_AT_HOME)
	_update_mooring_line_transform(mooring_line, boat["home_bollard_pos"], bow_tie_marker.global_position, is_tied_home)

	if boat["has_local_rider"] == true and player_controller != null and player_controller.has_method("update_boat_ride_pose"):
		player_controller.update_boat_ride_pose(seat_marker.global_position, wave_pitch, wave_roll)

	if is_moving_now and player_controller != null and player_controller.has_method("emit_water_ripple"):
		boat["ripple_cooldown"] = float(boat["ripple_cooldown"]) - delta_seconds
		if float(boat["ripple_cooldown"]) <= 0.0:
			boat["ripple_cooldown"] = 0.42
			var stern_world : Vector3 = boat_root.to_global(Vector3(0.0, 0.0, -2.1))
			player_controller.emit_water_ripple(Vector2(stern_world.x, stern_world.z), 0.78)


func _disembark_rider_onto_far_shore(boat : Dictionary):
	if boat["has_local_rider"] != true:
		return
	boat["has_local_rider"] = false
	if active_riding_boat_id == str(boat["boat_id"]):
		active_riding_boat_id = ""

	if player_controller != null and player_controller.has_method("set_boat_ride_lock"):
		var land_pos : Vector3 = boat["far_disembark_pos"]
		player_controller.set_boat_ride_lock(false, land_pos, float(boat["forward_yaw"]) + PI)
	_show_ferry_toast("Arrived at " + str(boat["far_ghat_name"]) + "! The Nouka is returning home.", Color("#74ff92"))


func _get_boat_remaining_wait_seconds(boat : Dictionary) -> int:
	var st : int = int(boat["state"])
	if st == BoatState.CROSSING_TO_FAR_SHORE:
		var left_out : float = (1.0 - float(boat["progress"])) * BOAT_CROSS_DURATION_SEC
		return int(ceil(left_out + BOAT_UNLOAD_PAUSE_SEC + BOAT_RETURN_DURATION_SEC))
	elif st == BoatState.UNLOADING_AT_FAR_SHORE:
		var left_pause : float = maxf(0.0, BOAT_UNLOAD_PAUSE_SEC - float(boat["state_timer"]))
		return int(ceil(left_pause + BOAT_RETURN_DURATION_SEC))
	elif st == BoatState.RETURNING_TO_HOME:
		var left_back : float = (1.0 - float(boat["progress"])) * BOAT_RETURN_DURATION_SEC
		return int(ceil(left_back))
	return 0


func _update_proximity_interaction_prompt():
	if prompt_panel == null or player_controller == null:
		return

	if active_riding_boat_id != "" and ferry_boats.has(active_riding_boat_id):
		var ride_boat : Dictionary = ferry_boats[active_riding_boat_id]
		var pct : int = int(round(float(ride_boat["progress"]) * 100.0))
		prompt_label.text = "Riding %s to %s  (%d%%)" % [str(ride_boat["boat_title"]), str(ride_boat["far_ghat_name"]), pct]
		prompt_panel.visible = true
		active_prompt_action = {}
		return

	var player_pos : Vector3 = player_controller.global_position
	var best_dist : float = INTERACT_RANGE_METERS
	var best_action : Dictionary = {}

	# 1. Check nearby Ghat Ticket Master NPCs
	for npc_entry in ticket_npcs:
		var interact_pt : Vector3 = npc_entry["interact_pos"]
		var d : float = player_pos.distance_to(interact_pt)
		if d < best_dist:
			best_dist = d
			best_action = {
				"type": "BUY_TICKET",
				"ghat_id": npc_entry["ghat_id"],
				"npc_entry": npc_entry,
			}

	# 2. Check nearby Boat Boarding Points (Home ghat pier edge & moving hull)
	for boat_id in ferry_boats.keys():
		var boat : Dictionary = ferry_boats[boat_id]
		var trigger_pt : Vector3 = boat["board_trigger_pos"]
		var d_dock : float = player_pos.distance_to(trigger_pt)
		var boat_root : Node3D = boat["root"] as Node3D
		var d_hull : float = player_pos.distance_to(boat_root.global_position + Vector3(0.0, 0.7, 0.0))
		var d_near : float = minf(d_dock, d_hull)
		if d_near < best_dist:
			best_dist = d_near
			best_action = {
				"type": "BOARD_BOAT",
				"boat_id": boat_id,
			}

	# 3. Check nearby queued waiting passengers near the ghat
	for q_npc in waiting_line_npcs:
		var q_pos : Vector3 = q_npc["pos"]
		var d_q : float = player_pos.distance_to(q_pos)
		if d_q < 2.8 and d_q < best_dist:
			best_dist = d_q
			best_action = {
				"type": "TALK_QUEUE_NPC",
				"queue_npc": q_npc,
			}

	active_prompt_action = best_action
	if best_action.is_empty():
		prompt_panel.visible = false
		return

	prompt_panel.visible = true
	var act_type : String = str(best_action["type"])
	if act_type == "BUY_TICKET":
		var g_id : String = str(best_action["ghat_id"])
		var has_tkt : bool = has_south_ghat_ticket
		if g_id == "NORTH":
			has_tkt = has_north_ghat_ticket
		if has_tkt:
			prompt_label.text = "Ticket Ready! Step to the boarding line and press [E] on the Nouka"
		else:
			prompt_label.text = "[E] Buy Ferry Ticket (%d BDT)  |  Cash: %d BDT" % [FERRY_TICKET_PRICE_BDT, _get_player_available_cash()]
	elif act_type == "TALK_QUEUE_NPC":
		var q_data : Dictionary = best_action["queue_npc"]
		prompt_label.text = "[E] Talk to %s" % str(q_data["npc_name"])
	else:
		var b_id : String = str(best_action["boat_id"])
		var boat_data : Dictionary = ferry_boats[b_id]
		var st_val : int = int(boat_data["state"])
		if st_val != BoatState.DOCKED_AT_HOME:
			var wait_s : int = _get_boat_remaining_wait_seconds(boat_data)
			prompt_label.text = "%s is crossing the river — returns in %ds (wait at ghat)" % [str(boat_data["boat_title"]), wait_s]
		else:
			var has_tkt2 : bool = has_south_ghat_ticket
			if b_id == "NORTH":
				has_tkt2 = has_north_ghat_ticket
			if has_tkt2:
				prompt_label.text = "[E] Board %s -> %s" % [str(boat_data["boat_title"]), str(boat_data["far_ghat_name"])]
			else:
				prompt_label.text = "Ticket required (%d BDT) — Talk to the Ghat Master first [E]" % FERRY_TICKET_PRICE_BDT
