# File: godot_client/scripts/village_match_props.gd
# Shared village textures and small, instantly swappable hand props.
extends RefCounted

const STEEL = preload("res://textures/props/workshop_tools/tool_steel_blade_albedo.png")
const CANE = preload("res://textures/buildings/bamboo_harvest_shed/b10_bamboo_golden_albedo.png")
const ROPE = preload("res://textures/buildings/bamboo_harvest_shed/b10_jute_rope_albedo.png")
const LEATHER = preload("res://textures/props/scrap_yard_props/ledger_corner_leather_albedo.png")
const PAPER = preload("res://textures/props/scrap_yard_props/ledger_page_edges_albedo.png")
const LEDGER = preload("res://textures/buildings/wholesaler_station/b14a_open_ledger_spread_albedo.png")
const INK = preload("res://textures/props/union_parishad_props/b01_notice_papers_albedo.png")
const WOOD = preload("res://textures/buildings/wholesaler_main_stall/haat_raw_pallet_planks_albedo.png")
const OUTLINE = preload("res://shaders/village_evidence.gdshader")
const PISTOL_SCENE_PATH : String = "res://models/props/police_pistol.glb"
const BAMBOO_SCENE_PATH : String = "res://models/props/bamboo_bundle.glb"
const STEEL_SCENE_PATH : String = "res://models/props/steel_rebar_bundle.glb"
const CASH_SCENE_PATH : String = "res://models/props/holo_chanda_cash.glb"
const GOLD : Color = Color("#ffbb4e")
const TASER_YELLOW : Color = Color("#ffd000")
const DARK : Color = Color("#34343b")
const RED : Color = Color("#ef3029")
var materials : Dictionary = {}
var rim : ShaderMaterial = ShaderMaterial.new()
var cached_pistol_scene : PackedScene = null
var cached_bamboo_scene : PackedScene = null
var cached_steel_scene : PackedScene = null
var cached_cash_scene : PackedScene = null


func _init():
	rim.shader = OUTLINE


# Texture tint, roughness and metal response are shared across all instances.
func finish(texture : Texture2D, tint : Color) -> StandardMaterial3D:
	var key : String = texture.resource_path + tint.to_html()
	if not materials.has(key):
		var mat : StandardMaterial3D = StandardMaterial3D.new()
		mat.albedo_texture = texture
		mat.albedo_color = tint
		mat.roughness = 0.76
		if texture == STEEL:
			mat.metallic = 0.55
			mat.roughness = 0.32
		materials[key] = mat
	return materials[key]


func piece(parent : Node3D, mesh : Mesh, point : Vector3, texture : Texture2D, tint : Color) -> MeshInstance3D:
	var node : MeshInstance3D = MeshInstance3D.new()
	node.mesh = mesh
	node.position = point
	node.material_override = finish(texture, tint)
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(node)
	return node


func slab(parent : Node3D, size : Vector3, point : Vector3, texture : Texture2D, tint : Color) -> MeshInstance3D:
	var shape : BoxMesh = BoxMesh.new()
	shape.size = size
	return piece(parent, shape, point, texture, tint)


func rod(parent : Node3D, radius : float, length : float, point : Vector3, texture : Texture2D, tint : Color) -> MeshInstance3D:
	var shape : CylinderMesh = CylinderMesh.new()
	shape.top_radius = radius
	shape.bottom_radius = radius
	shape.height = length
	shape.radial_segments = 12
	shape.rings = 0
	var node : MeshInstance3D = piece(parent, shape, point, texture, tint)
	node.rotation.x = PI / 2
	return node


func _instantiate_prop_glb(scene_path : String, cache_slot : String, rot_euler : Vector3, scl : float) -> Node3D:
	var packed : PackedScene = null
	if cache_slot == "bamboo":
		if cached_bamboo_scene == null and ResourceLoader.exists(scene_path):
			cached_bamboo_scene = load(scene_path) as PackedScene
		packed = cached_bamboo_scene
	elif cache_slot == "steel":
		if cached_steel_scene == null and ResourceLoader.exists(scene_path):
			cached_steel_scene = load(scene_path) as PackedScene
		packed = cached_steel_scene
	elif cache_slot == "cash":
		if cached_cash_scene == null and ResourceLoader.exists(scene_path):
			cached_cash_scene = load(scene_path) as PackedScene
		packed = cached_cash_scene
	if packed == null:
		return null
	var inst : Node3D = packed.instantiate() as Node3D
	inst.rotation = rot_euler
	inst.scale = Vector3.ONE * scl
	for mesh_node in inst.find_children("*", "MeshInstance3D", true, false):
		(mesh_node as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return inst


func make(item : String) -> Node3D:
	var root : Node3D = Node3D.new()
	root.name = "Held_" + item
	match item:
		"steel", "credit":
			var steel_glb : Node3D = _instantiate_prop_glb(STEEL_SCENE_PATH, "steel", Vector3(PI * 0.5, 0.0, 0.0), 1.0)
			if steel_glb != null:
				root.add_child(steel_glb)
			else:
				rod(root, 0.027, 1.18, Vector3.ZERO, STEEL, Color("#495057"))
		"bamboo":
			var bamboo_glb : Node3D = _instantiate_prop_glb(BAMBOO_SCENE_PATH, "bamboo", Vector3(PI * 0.5, 0.0, 0.0), 1.0)
			if bamboo_glb != null:
				root.add_child(bamboo_glb)
			else:
				rod(root, 0.032, 1.08, Vector3.ZERO, CANE, Color("#9bb349"))
		"voucher":
			slab(root, Vector3(0.21, 0.018, 0.29), Vector3.ZERO, LEATHER, Color("#da9f5e"))
			slab(root, Vector3(0.198, 0.012, 0.271), Vector3(0, 0.014, 0), LEDGER, Color.WHITE)
			slab(root, Vector3(0.022, 0.033, 0.29), Vector3(-0.09, 0.003, 0), LEATHER, RED)
			rod(root, 0.039, 0.003, Vector3(0.044, 0.022, 0.053), PAPER, RED).rotation.x = 0
			var seal : Label3D = Label3D.new()
			seal.text = "RELIEF"
			seal.rotation = Vector3(-PI / 2, -0.25, 0)
			seal.font_size = 32
			seal.pixel_size = 0.00051
			seal.position = Vector3(0.044, 0.025, 0.053)
			root.add_child(seal)
		"magnet":
			var arc : TorusMesh = TorusMesh.new()
			arc.inner_radius = 0.033
			arc.outer_radius = 0.071
			arc.rings = 20
			arc.ring_segments = 8
			piece(root, arc, Vector3(0, 0, 0.025), PAPER, RED)
			for x in [-0.052, 0.052]:
				rod(root, 0.019, 0.115, Vector3(x, 0, -0.033), PAPER, RED)
				rod(root, 0.019, 0.038, Vector3(x, 0, -0.101), STEEL, Color.WHITE)
		"cash":
			var cash_glb : Node3D = _instantiate_prop_glb(CASH_SCENE_PATH, "cash", Vector3(0.0, PI * 0.5, 0.0), 0.72)
			if cash_glb != null:
				root.add_child(cash_glb)
			else:
				for i in 3:
					slab(root, Vector3(0.171, 0.016, 0.082), Vector3(0, i * 0.017, 0), PAPER, Color("#7cb999")).rotation.y = i * 0.045
				slab(root, Vector3(0.16, 0.002, 0.078), Vector3(0, 0.044, 0), INK, Color("#78c488"))
				slab(root, Vector3(0.032, 0.058, 0.09), Vector3(0, 0.018, 0), PAPER, GOLD)
		"taser", "pistol":
			make_tool(root, item)
	return root


func make_tool(parent : Node3D, item : String):
	if item == "camera":
		return

	# Use the handcrafted Roblox Colt 1911 GLB for Service Pistol & Two-Tone Tactical Yellow Taser!
	if cached_pistol_scene == null and ResourceLoader.exists(PISTOL_SCENE_PATH):
		cached_pistol_scene = load(PISTOL_SCENE_PATH) as PackedScene
	if cached_pistol_scene != null:
		var gun : Node3D = cached_pistol_scene.instantiate() as Node3D
		gun.name = "Colt1911_" + item
		# Barrel in GLB runs along +X -> rotate +90 deg around Y to point dead forward along -Z!
		gun.rotation = Vector3(0.0, PI * 0.5, 0.0)
		gun.scale = Vector3.ONE * 0.036
		gun.position = Vector3(0.0, -0.02, -0.02)
		parent.add_child(gun)

		var yellow_slide_mat : StandardMaterial3D = null
		var dark_frame_mat : StandardMaterial3D = null
		var gunmetal_slide_mat : StandardMaterial3D = null
		if item == "taser":
			yellow_slide_mat = StandardMaterial3D.new()
			yellow_slide_mat.albedo_color = TASER_YELLOW
			yellow_slide_mat.roughness = 0.34
			yellow_slide_mat.metallic = 0.14
			dark_frame_mat = StandardMaterial3D.new()
			dark_frame_mat.albedo_color = Color("#1f2126")
			dark_frame_mat.roughness = 0.58
			dark_frame_mat.metallic = 0.22
		else:
			gunmetal_slide_mat = StandardMaterial3D.new()
			gunmetal_slide_mat.albedo_color = Color("#2c3038")
			gunmetal_slide_mat.roughness = 0.34
			gunmetal_slide_mat.metallic = 0.72

		for mesh_node in gun.find_children("*", "MeshInstance3D", true, false):
			var mi : MeshInstance3D = mesh_node as MeshInstance3D
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			var nm : String = str(mi.name).to_lower()
			# Hide thick Roblox cel-ink outline meshes so the gun blends cleanly into the 3D village!
			if nm.contains("ink"):
				mi.visible = false
				continue
			if item == "taser":
				if nm.contains("slide"):
					mi.material_override = yellow_slide_mat
				elif nm.contains("receiver") or nm.contains("magazine") or nm.contains("hammer"):
					mi.material_override = dark_frame_mat
			else:
				if nm.contains("slide"):
					mi.material_override = gunmetal_slide_mat
		return

	# Fallback procedural pistol if GLB missing
	var casing : Color = TASER_YELLOW if item == "taser" else Color("#4e5666")
	slab(parent, Vector3(0.049, 0.144, 0.061), Vector3(0, -0.036, 0.023), LEATHER, DARK).rotation.x = -0.23
	slab(parent, Vector3(0.06, 0.066, 0.237), Vector3(0, 0.042, -0.051), STEEL, casing)


# Third-person right-hand prop (ALWAYS visible to other players & Reporter camera — never spawns a 3D camera!).
func in_hand(actor : ClayCharacterAnimator, item : String) -> Node3D:
	var hold : BoneAttachment3D = BoneAttachment3D.new()
	hold.name = "RightHandItem"
	actor.skeleton_node.add_child(hold)
	hold.bone_name = "RightHand"
	if item == "camera":
		return hold
	var tool : Node3D = make(item)
	hold.add_child(tool)
	tool.rotation = Vector3(0.12, PI, -0.08)
	tool.position = Vector3(-0.015, 0.015, 0.085)
	tool.scale = Vector3.ONE * 1.2
	return hold


# Close-to-screen FPS viewmodel framing: the bottom grip/base extends cleanly off the
# lower-right edge of the viewport so the player NEVER sees floating air under the handle
# and cannot tell whether a hand mesh is drawn (zero ugly sausage arm!).
func first_person(camera : Camera3D, item : String) -> Node3D:
	var hand : Node3D = Node3D.new()
	hand.name = "FirstPersonItem"
	camera.add_child(hand)
	# Keep lowered press camera cleanly stowed out of sight
	if item == "camera":
		return hand
	var tool : Node3D = make(item)
	hand.add_child(tool)
	if item in ["taser", "pistol"]:
		# True FPS close-in stance: grip crops cleanly past the bottom edge, clear of bottom-right HUD!
		hand.position = Vector3(0.142, -0.176, -0.34)
		tool.rotation_degrees = Vector3(2.0, 3.5, -1.5)
		tool.scale = Vector3.ONE * 1.10
	elif item in ["steel", "credit"]:
		# Handcrafted 7-bar dark TMT rebar bundle carried cleanly off lower-right viewport edge!
		hand.position = Vector3(0.185, -0.175, -0.44)
		tool.rotation_degrees = Vector3(14.0, 15.0, -6.0)
		tool.scale = Vector3.ONE * 0.92
	elif item == "bamboo":
		# Handcrafted 5-culm Bangladeshi bamboo bundle with jute rope wraps off lower-right edge!
		hand.position = Vector3(0.195, -0.185, -0.46)
		tool.rotation_degrees = Vector3(15.0, 16.0, -6.0)
		tool.scale = Vector3.ONE * 0.88
	elif item == "magnet":
		# Horseshoe magnet tucked close at bottom edge, cleanly clear of bottom-right HUD!
		hand.position = Vector3(0.155, -0.195, -0.36)
		tool.rotation_degrees = Vector3(28.0, 12.0, -10.0)
		tool.scale = Vector3.ONE * 0.90
	elif item == "voucher":
		hand.position = Vector3(0.165, -0.19, -0.37)
		tool.rotation_degrees = Vector3(32.0, 10.0, -8.0)
		tool.scale = Vector3.ONE * 0.90
	elif item == "cash":
		hand.position = Vector3(0.18, -0.175, -0.40)
		tool.rotation_degrees = Vector3(18.0, -24.0, -8.0)
		tool.scale = Vector3.ONE * 0.42
	return hand


func outline(node : Node3D, active : bool):
	for mesh in node.find_children("*", "MeshInstance3D", true, false):
		if active:
			mesh.material_overlay = rim
		elif mesh.material_overlay == rim:
			mesh.material_overlay = null


# Freeze an evidence silhouette at the hand's last world pose. The original
# is detached immediately, so it can neither move with the player nor be used.
func evidence(world : Node3D, hold : Node3D, duration : float):
	if hold.get_child_count() == 0:
		return
	var evidence_node : Node3D = hold.get_child(0)
	evidence_node.reparent(world, true)
	outline(evidence_node, true)
	for mesh in evidence_node.find_children("*", "MeshInstance3D", true, false):
		mesh.transparency = 0.25
	var timer : Tween = evidence_node.create_tween()
	timer.tween_interval(duration)
	timer.tween_callback(evidence_node.queue_free)


# Reuse the local ledger desk from B14A and add a small paper slot at B02.
func counters(world : Node3D, desk_position : Vector3, vault_position : Vector3):
	var desk : StaticBody3D = StaticBody3D.new()
	desk.name = "VoucherDesk"
	world.add_child(desk)
	desk.global_position = desk_position
	desk.rotation_degrees.y = 26
	var original : Node3D = world.find_child("Haat_WholesalerDesk_Root", true, false)
	if original != null:
		var copy : Node3D = original.duplicate()
		desk.add_child(copy)
		copy.transform = Transform3D.IDENTITY
	else:
		slab(desk, Vector3(1.7, 0.11, 0.78), Vector3(0, 0.8, 0), WOOD, Color.WHITE)
		for x in [-0.75, 0.75]:
			slab(desk, Vector3(0.1, 0.8, 0.72), Vector3(x, 0.4, 0), WOOD, Color.WHITE)
	var solid : CollisionShape3D = CollisionShape3D.new()
	var surface : BoxShape3D = BoxShape3D.new()
	surface.size = Vector3(1.74, 0.86, 0.8)
	solid.shape = surface
	solid.position.y = 0.43
	desk.add_child(solid)
	var paper : Node3D = make("voucher")
	desk.add_child(paper)
	paper.position = Vector3(0.37, 0.87, 0.06)
	paper.rotation.y = 0.3
	# B02 Govt Treasury Vault already has its armored padlocked steel door directly in front of the plaza circle.
	var _unused_vault : Vector3 = vault_position
