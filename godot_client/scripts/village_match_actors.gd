# File: godot_client/scripts/village_match_actors.gd
# Physical actors, hand items, the B14B customer and B22B custody presentation.
extends Node3D

const Props = preload("res://scripts/village_match_props.gd")
const HOLO_CASH_SCENE_PATH : String = "res://models/props/holo_chanda_cash.glb"
const HOLO_RELIEF_SCENE_PATH : String = "res://models/props/holo_relief_voucher.glb"
const HOLO_CASH_SHADER : Shader = preload("res://shaders/builder_holo_hammer.gdshader")
const HOLO_RING_SHADER : Shader = preload("res://shaders/builder_holo_ring.gdshader")
const NPC_LAYER : int = 64
const CUSTOMER_TIMES : Array[float] = [2.8, 3.6, 3.1, 3.9]
var props : Props = Props.new()
var sync : Node
var world : Node3D
var player : CharacterBody3D
var villagers : VillageMarketVillagers
var local_id : int
var local_body : ClayCharacterAnimator
var down_camera : Camera3D
var jail : Node3D
var gate_open : bool = false
var leave_gate_until : float = 0
var in_cell : Dictionary = {}
var released : Dictionary = {}
var holding : Dictionary = {}
var models : Dictionary = {}
var npcs : Dictionary = {}
var customer : ClayCharacterAnimator
var customer_turn : int = -1
var away : bool = false
var station : Node3D
var racks : Array[Node3D] = []
var chanda_beacons : Array[Dictionary] = []
var chanda_holo_time : float = 0.0
var public_chanda_root : Node3D = null
var public_chanda_bills : Array[Node3D] = []
var public_chanda_time : float = 0.0
var stall_world_points : Array[Vector3] = []
var relief_beacons : Array[Dictionary] = []
var public_relief_root : Node3D = null
var public_relief_items : Array[Node3D] = []
var public_relief_time : float = 0.0
var vault_world_point : Vector3 = Vector3.ZERO
var vault_door_world_point : Vector3 = Vector3.ZERO
var evidence_until : Dictionary = {}


func prepare(controller : Node, uid : int, role : String, locations : Dictionary):
	sync = controller
	world = controller.get_parent()
	local_id = uid
	player = sync.local_player_controller
	villagers = sync.market_villagers_reference
	jail = world.find_child("ThanaLockupJail_B22B", true, false)
	station = world.find_child("WeighingStation_B14B", true, false)
	customer = villagers.create_clay_character("Villager02", "B14BCustomer", 315, 2, 0, 3)
	add_child(customer)
	customer.hide()
	local_body = villagers.create_clay_character(role, "LocalFall", 620)
	add_child(local_body)
	local_body.hide()
	local_body.process_mode = Node.PROCESS_MODE_DISABLED
	down_camera = Camera3D.new()
	down_camera.near = 0.05
	add_child(down_camera)
	props.counters(self, point(locations.desk), point(locations.vault))
	for material in ["steel", "bamboo", "credit"]:
		var stack : Node3D = Node3D.new()
		stack.name = "SupplyStack_" + material
		add_child(stack)
		racks.append(stack)
		# Authentic grounded timber construction skids resting solidly on the earth
		for z_skid in [-0.42, 0.42]:
			props.slab(stack, Vector3(0.86, 0.09, 0.11), Vector3(0.0, 0.045, z_skid), Props.WOOD, Color("#a98863"))
		# Pyramid stack of handcrafted Blender bundles (3 bottom + 2 upper)
		var pile_offsets : Array[Vector3] = [
			Vector3(-0.22, 0.16, 0.0), Vector3(0.0, 0.16, 0.03), Vector3(0.22, 0.16, -0.02),
			Vector3(-0.11, 0.28, -0.02), Vector3(0.11, 0.28, 0.02),
		]
		for p_i in range(pile_offsets.size()):
			var bundle : Node3D = props.make(material)
			stack.add_child(bundle)
			bundle.position = pile_offsets[p_i]
			bundle.scale = Vector3.ONE * (1.28 if material == "bamboo" else 1.38)
			bundle.rotation_degrees = Vector3(0.0, (p_i - 2) * 3.2, float(p_i) * 28.0)
		stack.hide()
	racks[2].global_position = point(locations.depot)
	_build_police_chanda_beacons(locations.stalls)
	_build_public_chanda_transfer()
	_build_chairman_relief_beacons(point(locations.desk), point(locations.vault))
	_build_public_relief_transfer()
	register_villagers()


func _build_police_chanda_beacons(stall_points : Array):
	chanda_beacons.clear()
	stall_world_points.clear()
	var cash_scene : PackedScene = load(HOLO_CASH_SCENE_PATH) as PackedScene if ResourceLoader.exists(HOLO_CASH_SCENE_PATH) else null
	var cash_mat : ShaderMaterial = ShaderMaterial.new()
	cash_mat.shader = HOLO_CASH_SHADER
	cash_mat.set_shader_parameter("holo_color", Color(0.10, 0.96, 0.48, 0.62))
	cash_mat.set_shader_parameter("rim_color", Color(0.88, 1.00, 0.64, 0.98))

	var ring_mat : ShaderMaterial = ShaderMaterial.new()
	ring_mat.shader = HOLO_RING_SHADER
	ring_mat.set_shader_parameter("ring_color", Color(0.14, 0.98, 0.52, 0.92))
	ring_mat.set_shader_parameter("fill_color", Color(0.12, 0.94, 0.48, 0.22))
	ring_mat.set_shader_parameter("pulse_speed", 2.6)

	for idx in range(stall_points.size()):
		var pt : Vector3 = point(stall_points[idx])
		stall_world_points.append(pt)
		var root_node : Node3D = Node3D.new()
		root_node.name = "PoliceChandaBeacon_" + str(idx)
		root_node.visible = false
		add_child(root_node)
		root_node.global_position = pt

		# Small animated translucent golden-green ground circle right OUTSIDE the stall counter!
		var ring_mesh : MeshInstance3D = MeshInstance3D.new()
		var disc : PlaneMesh = PlaneMesh.new()
		disc.size = Vector2(2.6, 2.6)
		ring_mesh.mesh = disc
		ring_mesh.material_override = ring_mat
		ring_mesh.position = Vector3(0.0, 0.08, 0.0)
		ring_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root_node.add_child(ring_mesh)

		# Floating small holographic cartoon Taka cash stack bobbing smoothly above the ring!
		var pivot : Node3D = Node3D.new()
		pivot.position = Vector3(0.0, 1.38, 0.0)
		root_node.add_child(pivot)
		if cash_scene != null:
			var inst : Node3D = cash_scene.instantiate() as Node3D
			inst.scale = Vector3.ONE * 1.42
			inst.rotation_degrees = Vector3(-16.0, 0.0, 10.0)
			for m in inst.find_children("*", "MeshInstance3D", true, false):
				var mi : MeshInstance3D = m as MeshInstance3D
				mi.material_override = cash_mat
				mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			pivot.add_child(inst)

		chanda_beacons.append({"root": root_node, "pivot": pivot, "ring": ring_mesh, "phase": float(idx) * 0.7})


func set_active_police_chanda_stall(active_idx : int):
	for i in range(chanda_beacons.size()):
		(chanda_beacons[i]["root"] as Node3D).visible = (i == active_idx)


# Publicly visible to ALL nearby players while Police holds [E] for 3.5s:
# Crisp Taka banknote stacks float in an unmistakable arc from the stall vendor to Police!
func _build_public_chanda_transfer():
	public_chanda_bills.clear()
	public_chanda_root = Node3D.new()
	public_chanda_root.name = "PublicChandaMoneyTransfer"
	public_chanda_root.visible = false
	add_child(public_chanda_root)

	var cash_scene : PackedScene = load(HOLO_CASH_SCENE_PATH) as PackedScene if ResourceLoader.exists(HOLO_CASH_SCENE_PATH) else null
	for i in range(3):
		var bill : Node3D = Node3D.new()
		bill.name = "FloatingChandaStack_" + str(i)
		public_chanda_root.add_child(bill)
		if cash_scene != null:
			var inst : Node3D = cash_scene.instantiate() as Node3D
			inst.scale = Vector3.ONE * 1.15
			for m in inst.find_children("*", "MeshInstance3D", true, false):
				var mi : MeshInstance3D = m as MeshInstance3D
				mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				var src_mat : StandardMaterial3D = mi.get_active_material(0) as StandardMaterial3D
				if src_mat != null:
					var dup_mat : StandardMaterial3D = src_mat.duplicate() as StandardMaterial3D
					dup_mat.emission_enabled = true
					dup_mat.emission = dup_mat.albedo_color
					dup_mat.emission_energy_multiplier = 0.48
					mi.material_override = dup_mat
			bill.add_child(inst)
		else:
			var fallback : Node3D = props.make("cash")
			fallback.scale = Vector3.ONE * 1.15
			bill.add_child(fallback)
		public_chanda_bills.append(bill)


func update_public_chanda_transfer(active : bool, police_pos : Vector3, delta : float):
	if public_chanda_root == null:
		return
	if not active:
		public_chanda_root.visible = false
		return

	# Locate the nearest stall vendor standing behind the counter!
	var vendor_pt : Vector3 = Vector3.ZERO
	var best_d : float = 6.5
	if villagers != null:
		for st in villagers.spawned_stalls:
			var v : Node3D = st.get("villager", null) as Node3D
			if v == null or not is_instance_valid(v):
				continue
			var d : float = police_pos.distance_to(v.global_position)
			if d < best_d:
				best_d = d
				vendor_pt = v.global_position + Vector3(0.0, 1.12, 0.0)
	if vendor_pt == Vector3.ZERO:
		for spt in stall_world_points:
			var d2 : float = police_pos.distance_to(spt)
			if d2 < best_d:
				best_d = d2
				vendor_pt = spt + Vector3(0.0, 1.12, 0.0)
	if vendor_pt == Vector3.ZERO:
		public_chanda_root.visible = false
		return

	public_chanda_root.visible = true
	public_chanda_time += delta
	var target_pt : Vector3 = police_pos + Vector3(0.0, 1.14, 0.0)
	var span_dir : Vector3 = (target_pt - vendor_pt)
	var side_vec : Vector3 = Vector3(-span_dir.z, 0.0, span_dir.x).normalized()
	if side_vec.length_squared() < 0.01:
		side_vec = Vector3.RIGHT

	for i in range(public_chanda_bills.size()):
		var t : float = fposmod(public_chanda_time * 0.68 + float(i) / float(public_chanda_bills.size()), 1.0)
		var pos : Vector3 = vendor_pt.lerp(target_pt, t)
		# Crisp parabolic arc soaring right over the counter between vendor and Police!
		pos.y += sin(t * PI) * 0.42
		pos += side_vec * (sin(t * PI * 2.0 + float(i) * 2.1) * 0.08)
		var bill : Node3D = public_chanda_bills[i]
		bill.global_position = pos
		bill.rotation = Vector3(
			sin(public_chanda_time * 3.0 + float(i)) * 0.25,
			public_chanda_time * 2.4 + float(i) * 2.094,
			cos(public_chanda_time * 2.6 + float(i)) * 0.22
		)
		var pulse_scl : float = 0.72 + sin(t * PI) * 0.42
		bill.scale = Vector3.ONE * pulse_scl


# Chairman-only floating holographic Relief Voucher & Cash Beacon + pulsing circle
# (Stage 1 = B01 Desk to stamp fake voucher, Stage 2 = B02 Treasury Vault for 4.0s hold!)
func _build_chairman_relief_beacons(desk_pt : Vector3, vault_pt : Vector3):
	relief_beacons.clear()
	vault_world_point = vault_pt
	vault_door_world_point = vault_pt + Vector3(0.0, 1.55, -0.65)
	var b02_node : Node3D = world.find_child("GovtTreasuryVault_B02", true, false) as Node3D
	if b02_node != null:
		# Place the ground circle cleanly on the flat paved courtyard plaza right in front of the 2-step stairs!
		vault_world_point = b02_node.to_global(Vector3(-4.08, 0.02, 6.25))
		vault_door_world_point = b02_node.to_global(Vector3(-4.08, 1.55, 3.85))
	var rel_scene : PackedScene = load(HOLO_RELIEF_SCENE_PATH) as PackedScene if ResourceLoader.exists(HOLO_RELIEF_SCENE_PATH) else null
	var holo_mat : ShaderMaterial = ShaderMaterial.new()
	holo_mat.shader = HOLO_CASH_SHADER
	holo_mat.set_shader_parameter("holo_color", Color(0.10, 0.96, 0.48, 0.62))
	holo_mat.set_shader_parameter("rim_color", Color(1.00, 0.90, 0.42, 0.98))

	var ring_mat : ShaderMaterial = ShaderMaterial.new()
	ring_mat.shader = HOLO_RING_SHADER
	ring_mat.set_shader_parameter("ring_color", Color(0.14, 0.98, 0.52, 0.92))
	ring_mat.set_shader_parameter("fill_color", Color(0.12, 0.94, 0.48, 0.22))
	ring_mat.set_shader_parameter("pulse_speed", 2.6)

	var pts : Array[Vector3] = [desk_pt, vault_world_point]
	for idx in range(pts.size()):
		var root_node : Node3D = Node3D.new()
		root_node.name = "ChairmanReliefBeacon_" + str(idx + 1)
		root_node.visible = false
		add_child(root_node)
		root_node.global_position = pts[idx]

		var ring_mesh : MeshInstance3D = MeshInstance3D.new()
		var disc : PlaneMesh = PlaneMesh.new()
		disc.size = Vector2(2.7, 2.7)
		ring_mesh.mesh = disc
		ring_mesh.material_override = ring_mat
		ring_mesh.position = Vector3(0.0, 0.08, 0.0)
		ring_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root_node.add_child(ring_mesh)

		var pivot : Node3D = Node3D.new()
		pivot.position = Vector3(0.0, 1.48, 0.0)
		root_node.add_child(pivot)
		if rel_scene != null:
			var inst : Node3D = rel_scene.instantiate() as Node3D
			inst.scale = Vector3.ONE * 1.48
			for m in inst.find_children("*", "MeshInstance3D", true, false):
				var mi : MeshInstance3D = m as MeshInstance3D
				mi.material_override = holo_mat
				mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			pivot.add_child(inst)

		relief_beacons.append({"root": root_node, "pivot": pivot, "ring": ring_mesh, "phase": float(idx) * 1.3})


# stage: 0 = hidden, 1 = B01 Desk, 2 = B02 Treasury Vault
func set_chairman_relief_beacon(stage : int):
	for i in range(relief_beacons.size()):
		(relief_beacons[i]["root"] as Node3D).visible = ((i + 1) == stage)


# Publicly visible to ALL players while Chairman holds [E] for 4.0s outside B02 Vault!
func _build_public_relief_transfer():
	public_relief_items.clear()
	public_relief_root = Node3D.new()
	public_relief_root.name = "PublicReliefFundTransfer"
	public_relief_root.visible = false
	add_child(public_relief_root)

	var rel_scene : PackedScene = load(HOLO_RELIEF_SCENE_PATH) as PackedScene if ResourceLoader.exists(HOLO_RELIEF_SCENE_PATH) else null
	for i in range(3):
		var item_node : Node3D = Node3D.new()
		item_node.name = "FloatingReliefPacket_" + str(i)
		public_relief_root.add_child(item_node)
		if rel_scene != null:
			var inst : Node3D = rel_scene.instantiate() as Node3D
			inst.scale = Vector3.ONE * 1.18
			for m in inst.find_children("*", "MeshInstance3D", true, false):
				var mi : MeshInstance3D = m as MeshInstance3D
				mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				var src_mat : StandardMaterial3D = mi.get_active_material(0) as StandardMaterial3D
				if src_mat != null:
					var dup_mat : StandardMaterial3D = src_mat.duplicate() as StandardMaterial3D
					dup_mat.emission_enabled = true
					dup_mat.emission = dup_mat.albedo_color
					dup_mat.emission_energy_multiplier = 0.48
					mi.material_override = dup_mat
			item_node.add_child(inst)
		public_relief_items.append(item_node)


func update_public_relief_transfer(active : bool, chair_pos : Vector3, delta : float):
	if public_relief_root == null:
		return
	if not active or chair_pos == Vector3.ZERO:
		public_relief_root.visible = false
		return

	public_relief_root.visible = true
	public_relief_time += delta
	# Arc right out of the armored B02 Treasury Vault door across the steps into the Chairman's hands!
	var door_pt : Vector3 = vault_door_world_point
	var target_pt : Vector3 = chair_pos + Vector3(0.0, 1.16, 0.0)
	var span_dir : Vector3 = target_pt - door_pt
	var side_vec : Vector3 = Vector3(-span_dir.z, 0.0, span_dir.x).normalized()
	if side_vec.length_squared() < 0.01:
		side_vec = Vector3.RIGHT

	for i in range(public_relief_items.size()):
		var t : float = fposmod(public_relief_time * 0.62 + float(i) / float(public_relief_items.size()), 1.0)
		var pos : Vector3 = door_pt.lerp(target_pt, t)
		pos.y += sin(t * PI) * 0.46
		pos += side_vec * (sin(t * PI * 2.0 + float(i) * 2.1) * 0.12)
		var pkt : Node3D = public_relief_items[i]
		pkt.global_position = pos
		pkt.rotation = Vector3(
			sin(public_relief_time * 2.8 + float(i)) * 0.24,
			public_relief_time * 2.2 + float(i) * 2.094,
			cos(public_relief_time * 2.4 + float(i)) * 0.20
		)
		pkt.scale = Vector3.ONE * (0.76 + sin(t * PI) * 0.42)


func _process(delta : float):
	var any_vis : bool = false
	for b in chanda_beacons:
		if (b["root"] as Node3D).visible:
			any_vis = true
			break
	if not any_vis:
		for rb in relief_beacons:
			if (rb["root"] as Node3D).visible:
				any_vis = true
				break
	if not any_vis:
		return
	chanda_holo_time += delta
	for b in chanda_beacons:
		if not (b["root"] as Node3D).visible:
			continue
		var ph : float = float(b["phase"])
		var piv : Node3D = b["pivot"] as Node3D
		var rng : MeshInstance3D = b["ring"] as MeshInstance3D
		piv.position.y = 1.38 + sin(chanda_holo_time * 2.8 + ph) * 0.11
		piv.rotation.y += delta * 1.35
		var s : float = 0.90 + 0.14 * (0.5 + 0.5 * sin(chanda_holo_time * 2.6 + ph))
		rng.scale = Vector3(s, 1.0, s)
	for rb in relief_beacons:
		if not (rb["root"] as Node3D).visible:
			continue
		var rph : float = float(rb["phase"])
		var rpiv : Node3D = rb["pivot"] as Node3D
		var rrng : MeshInstance3D = rb["ring"] as MeshInstance3D
		rpiv.position.y = 1.48 + sin(chanda_holo_time * 2.6 + rph) * 0.11
		rpiv.rotation.y += delta * 1.25
		var rs : float = 0.90 + 0.14 * (0.5 + 0.5 * sin(chanda_holo_time * 2.6 + rph))
		rrng.scale = Vector3(rs, 1.0, rs)


static func point(values : Array) -> Vector3:
	return Vector3(values[0], values[1], values[2])


# Ferry passengers and boatmen spawn two frames after the map. Give every NPC
# a ray-only capsule without introducing new movement blockers at stalls.
func register_villagers():
	await get_tree().process_frame
	await get_tree().process_frame
	await get_tree().process_frame
	for node in world.find_children("*", "Node3D", true, false):
		if not node is ClayCharacterAnimator or node == local_body or node.has_node("RoleAvatarBody"):
			continue
		var actor : ClayCharacterAnimator = node
		npcs[str(actor.name)] = actor
		if actor.get_parent() is RoadVillagerController:
			var body : Node = actor.get_parent().get_node_or_null("VillagerSolidBody")
			if body != null:
				body.set_meta("village_npc", str(actor.name))
				continue
		var hit : Area3D = Area3D.new()
		hit.name = "AimCapsule"
		hit.collision_layer = NPC_LAYER
		hit.collision_mask = 0
		hit.monitoring = false
		hit.set_meta("village_npc", str(actor.name))
		var collider : CollisionShape3D = CollisionShape3D.new()
		var capsule : CapsuleShape3D = CapsuleShape3D.new()
		capsule.radius = 0.36
		capsule.height = 1.6
		collider.shape = capsule
		collider.position.y = 0.8
		hit.add_child(collider)
		actor.add_child(hit)


func avatar(uid : int) -> ClayCharacterAnimator:
	if uid == local_id:
		return local_body
	return sync.get_role_avatar_animator(uid)


func show_supplies(positions : Array, builder : Dictionary):
	var idle : bool = positions.size() == 2 and builder.item == ""
	racks[2].visible = idle and int(builder.pocket_cash) < 1500
	for i in 2:
		racks[i].visible = idle
		if idle:
			racks[i].global_position = point(positions[i])


func display_item(uid : int, item : String):
	if holding.get(uid, "") == item:
		return
	if models.has(uid):
		var old : Node3D = models[uid]
		old.hide()
		old.queue_free()
		models.erase(uid)
	holding[uid] = item
	if item.is_empty() or item == "camera":
		return
	if uid == local_id:
		models[uid] = props.first_person(player.fp_camera, item)
	else:
		models[uid] = props.in_hand(avatar(uid), item)


# Keep the seized prop at the shot location, never in the moving hand.
func show_evidence(uid : int, item : String, until : float, now : float):
	if until <= now:
		return
	var actor : ClayCharacterAnimator = avatar(uid)
	props.outline(actor.character_model, true)
	evidence_until[uid] = until
	if uid != local_id:
		display_item(uid, item)
		props.evidence(self, models[uid], until - now)
	display_item(uid, "")


# Time comes from the match clock. Every client sees the same turn and glance.
func update_counter(elapsed : float, served : int):
	if customer.is_in_ragdoll_sequence:
		return
	var turn : int = floori(elapsed / 10.0)
	var phase : float = fposmod(elapsed, 10.0)
	var away_now : bool = phase >= 4 and phase < 4 + CUSTOMER_TIMES[turn % 4] and turn != served
	if turn != customer_turn:
		customer_turn = turn
		customer.visible = true
		customer.set_meta("departed", 9.0)
	if served == turn:
		customer.set_meta("departed", minf(phase, float(customer.get_meta("departed"))))
	var departure : float = float(customer.get_meta("departed"))
	var walking_off : bool = phase >= departure
	var travel : float = clampf(1.0 - phase, 0, 1)
	if walking_off:
		travel = clampf(phase - departure, 0, 1)
	customer.visible = not walking_off or travel < 1
	var area : Area3D = customer.get_node_or_null("AimCapsule")
	if area != null:
		area.collision_layer = NPC_LAYER * int(customer.visible)
	if not customer.visible:
		away = false
		return
	var path : Vector3 = Vector3(-0.92, 0.56, 2.0 + travel * 1.96)
	path.y -= maxf(0, path.z - 3.36) * 0.54
	customer.global_position = station.to_global(path)
	customer.rotation.y = station.global_rotation.y + PI
	if walking_off:
		customer.rotation.y += PI
	if phase < 1 or walking_off:
		customer.update_locomotion(1.9)
	else:
		customer.update_locomotion(0)
	if away_now and not away:
		customer.play_glance()
	away = away_now
	customer.set_head_look_angles(deg_to_rad(52.0) * float(away), 0)


# The same first hit blocks both camera and weapon rays, including the bars,
# walls and the visible NPCs in front of a suspect.
func aim() -> Dictionary:
	var eye : Camera3D = player.fp_camera
	var origin : Vector3 = eye.global_position
	var direction : Vector3 = -eye.global_basis.z
	var query : PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(origin, origin + direction * 100.0, 1 | NPC_LAYER, [player.get_rid()])
	query.collide_with_areas = true
	var hit : Dictionary = get_world_3d().direct_space_state.intersect_ray(query)
	var result : Dictionary = {"uid": -1, "npc": "", "distance": 100.0, "end": origin + direction * 100.0}
	if not hit.is_empty():
		result.end = hit.position
		result.distance = origin.distance_to(hit.position)
		var body : Node = hit.collider
		result.uid = int(body.get_meta("player_user_id", -1))
		result.npc = str(body.get_meta("village_npc", ""))
		if int(result.uid) > 0:
			var actor : ClayCharacterAnimator = avatar(result.uid)
			result.distance = origin.distance_to(actor.global_position + Vector3.UP)
			result.end = actor.global_position + Vector3.UP
	return result


func spark(endpoint : Vector3):
	var beam : MeshInstance3D = MeshInstance3D.new()
	var mesh : ImmediateMesh = ImmediateMesh.new()
	var mat : StandardMaterial3D = StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color("#abedff")
	var start : Vector3 = player.fp_camera.to_global(Vector3(0.195, -0.134, -0.68))
	mesh.surface_begin(Mesh.PRIMITIVE_LINE_STRIP, mat)
	for i in 9:
		var next : Vector3 = start.lerp(endpoint, i / 8.0)
		if i > 0 and i < 8:
			next.y += 0.041 * sin(i * 17.0)
		mesh.surface_add_vertex(next)
	mesh.surface_end()
	beam.mesh = mesh
	add_child(beam)
	var timer : Tween = beam.create_tween()
	timer.tween_interval(0.11)
	timer.tween_callback(beam.queue_free)


# A player hit and an NPC hit share the existing forward and reverse clips.
func stumble(victim : ClayCharacterAnimator):
	if victim == null or victim.is_in_ragdoll_sequence:
		return
	if victim == local_body:
		start_local_fall()
	victim.play_tased_ragdoll_fall(func():
		var pause : Tween = victim.create_tween()
		pause.tween_interval(0.62)
		pause.tween_callback(func():
			if not victim.has_meta("custody"):
				victim.play_ragdoll_reverse_getup(Callable(), 1.6)
		)
	, 1.58)


func start_local_fall():
	local_body.process_mode = Node.PROCESS_MODE_INHERIT
	local_body.global_position = player.global_position
	local_body.rotation.y = player.rotation.y + PI
	local_body.show()
	down_camera.current = true
	player.velocity = Vector3.ZERO
	player.movement_locked = true


func arrest(uid : int, record : Dictionary, at : float, now : float):
	var actor : ClayCharacterAnimator = avatar(uid)
	if actor == null or float(record.jail) <= now:
		return
	var slot : int = int(record.slot)
	actor.set_meta("custody", true)
	released.erase(uid)
	if uid == local_id:
		var ferry : VillageFerrySystem = world.get_node("VillageFerrySystem")
		if player.is_riding_ferry_boat:
			ferry.ferry_boats[ferry.active_riding_boat_id].has_local_rider = false
			ferry.active_riding_boat_id = ""
			player.set_boat_ride_lock(false, player.global_position, player.rotation.y)
		start_local_fall()
	if now >= at + 1.2:
		place_in_cell(uid, slot)
		if record.ko:
			actor.play_tased_ragdoll_fall(Callable(), 1.58)
			actor.animation_player.seek(ClayCharacterAnimator.RAGDOLL_ACTIVE_END_SEC, true)
		else:
			actor.play_ragdoll_reverse_getup(Callable(), 1.6)
	elif record.ko:
		actor.play_tased_ragdoll_fall(func(): place_in_cell(uid, slot), 1.58)
	else:
		villagers.arrest_character_to_jail(actor, slot, Callable(), 1.58, 1.6)
	in_cell[uid] = at + 1.2


func place_in_cell(uid : int, slot : int):
	var pose : Dictionary = villagers.get_thana_jail_cell_tp_pose(slot)
	var actor : ClayCharacterAnimator = avatar(uid)
	actor.global_position = pose.position
	actor.global_rotation.y = pose.yaw
	if uid == local_id:
		player.teleport_to_custom_spawn(pose.position + Vector3.UP * 0.02, rad_to_deg(pose.yaw) + 180)
	else:
		sync.spawned_role_avatars[uid].target_position = pose.position


# An open gate for one person is not an escape for a second locked prisoner.
# A bribed prisoner starts the five-second interval only when crossing z=0.90.
func update_custody(seats : Dictionary, now : float) -> bool:
	var request_exit : bool = false
	var open : bool = false
	for uid in seats:
		var seat : Dictionary = seats[uid]
		var actor : ClayCharacterAnimator = avatar(uid)
		if evidence_until.has(uid) and now >= evidence_until[uid]:
			props.outline(actor.character_model, false)
			evidence_until.erase(uid)
		if seat.unlocked and float(seat.jail) > now:
			open = true
		# Leave the door open for a released player who has not walked out
		# yet, including someone still lying down or reading their phone.
		if released.has(uid):
			var feet : Vector3 = actor.global_position
			if uid == local_id:
				feet = player.global_position
			var outside : Vector3 = jail.to_local(feet)
			if outside.z > 1.5 or absf(outside.x) > 2.5:
				released.erase(uid)
			else:
				open = true
		if not in_cell.has(uid):
			continue
		if float(seat.escape) > 0 or now >= float(seat.jail):
			if float(seat.escape) > 0:
				leave_gate_until = maxf(leave_gate_until, now + 1.1)
			else:
				leave_gate_until = maxf(leave_gate_until, now + 5.0)
				released[uid] = true
				if actor.is_in_ragdoll_sequence:
					actor.play_ragdoll_reverse_getup(Callable(), 1.6)
			in_cell.erase(uid)
			actor.remove_meta("custody")
			continue
		if now < float(in_cell[uid]):
			continue
		if float(in_cell[uid]) > 0:
			place_in_cell(uid, int(seat.slot))
			in_cell[uid] = 0.0
		if uid == local_id:
			var point_in_jail : Vector3 = jail.to_local(player.global_position)
			if seat.unlocked:
				request_exit = point_in_jail.z >= 0.90
			elif point_in_jail.z > 0.64:
				point_in_jail.z = 0.60
				player.global_position = jail.to_global(point_in_jail)
				player.velocity = Vector3.ZERO
	open = open or now < leave_gate_until
	if open != gate_open:
		gate_open = open
		sync.buildings_loader_reference.animate_thana_jail_gate(jail, open)
	update_fall_view()
	return request_exit


# Reuse the player's clay model while down. Keep the fall camera inside walls.
func update_fall_view():
	if not local_body.visible:
		return
	if not local_body.is_in_ragdoll_sequence:
		local_body.hide()
		local_body.process_mode = Node.PROCESS_MODE_DISABLED
		player.fp_camera.current = true
		return
	var focus : Vector3 = local_body.global_position + Vector3.UP * 0.57
	var desired : Vector3 = focus + local_body.global_basis * Vector3(1.42, 1.36, 1.75)
	var query : PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(focus, desired, 1, [player.get_rid()])
	var result : Dictionary = get_world_3d().direct_space_state.intersect_ray(query)
	if not result.is_empty():
		desired = focus.lerp(result.position, 0.86)
	if focus.distance_to(desired) > 0.05:
		down_camera.global_position = desired
		down_camera.look_at(focus)
