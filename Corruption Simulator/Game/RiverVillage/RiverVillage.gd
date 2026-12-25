extends Node3D

# Builds the full 96 x 100 m River Village map from Placement.csv coordinates
# using the shared modular GodotKit assets under res://Assets/RiverVillage/.

const ASSET_ROOT := "res://Assets/RiverVillage/"
const WATER_LEVEL := -0.85
const RIVER_NORTH_Z := 22.0
const RIVER_SOUTH_Z := 42.0

var scene_cache := {}
var interactive_targets := []
var remote_avatars := {}
var building_nodes := {}
var current_bridge_state: String = "intact"
var swapped_deck_nodes: Array = []
var hidden_intact_decks: Array = []


func _ready() -> void:
	build_terrain_and_river()
	build_roads()
	build_buildings()
	build_spawn_gates()
	build_roadside_and_trees()
	build_world_boundaries()

	# Share the list of interactive stations with the player script
	var player := get_node_or_null("Player")
	if player != null and player.has_method("set_interactive_targets"):
		player.set_interactive_targets(interactive_targets)

	# Wire multiplayer peer spawning, prop animation sync, and live bridge/tide events
	setup_multiplayer_sync()


# ------------------------------------------------------------------------------
# 1. TERRAIN, SLOPED RIVERBANKS, RIVERBED, AND ANIMATED RIVER WATER
# ------------------------------------------------------------------------------
func build_terrain_and_river() -> void:
	var env_group := Node3D.new()
	env_group.name = "TerrainAndRiver"
	add_child(env_group)

	var grass_mat := make_textured_material(
		"Textures/LimeColor.png",
		"Textures/LimeNormal.png",
		Color(0.28, 0.37, 0.19),
		0.94,
		Vector3(64.0, 64.0, 1.0)
	)
	var bank_mat := make_textured_material(
		"Textures/LimeColor.png",
		"Textures/LimeNormal.png",
		Color(0.48, 0.39, 0.28),
		0.95,
		Vector3(56.0, 6.0, 1.0)
	)
	var bed_mat := make_textured_material(
		"Textures/LimeColor.png",
		"Textures/LimeNormal.png",
		Color(0.24, 0.22, 0.17),
		0.98,
		Vector3(48.0, 8.0, 1.0)
	)

	# Wide North & South countryside ground (340 m wide so no void edge is visible on the horizon)
	add_solid_ground_box(env_group, "NorthBank", Vector3(48.0, -0.52, -49.0), Vector3(340.0, 1.0, 142.0), grass_mat)
	add_solid_ground_box(env_group, "SouthBank", Vector3(48.0, -0.52, 112.0), Vector3(340.0, 1.0, 140.0), grass_mat)

	# Sloped sandy-mud riverbanks dropping from bank top (Y = -0.02) into the riverbed (Y = -2.40)
	add_sloped_bank(env_group, "NorthRiverSlope", Vector3(48.0, -1.21, 23.6), Vector3(340.0, 0.5, 4.0), 0.64, bank_mat)
	add_sloped_bank(env_group, "SouthRiverSlope", Vector3(48.0, -1.21, 40.4), Vector3(340.0, 0.5, 4.0), -0.64, bank_mat)

	# Flat riverbed floor beneath the water (Y = -2.40)
	add_solid_ground_box(env_group, "RiverBed", Vector3(48.0, -2.90, 32.0), Vector3(340.0, 1.0, 22.0), bed_mat)

	# Walkable earthen bank ramps leading gently down to the East Tidal Logs (X = 78)
	var ramp_mat := make_textured_material(
		"Textures/LimeColor.png",
		"Textures/LimeNormal.png",
		Color(0.50, 0.41, 0.30),
		0.94,
		Vector3(2.0, 2.0, 1.0)
	)
	add_sloped_bank(env_group, "TidalRampNorth", Vector3(78.0, -0.46, 21.8), Vector3(3.8, 0.25, 3.2), 0.28, ramp_mat)
	add_sloped_bank(env_group, "TidalRampSouth", Vector3(78.0, -0.46, 42.2), Vector3(3.8, 0.25, 3.2), -0.28, ramp_mat)

	# Animated shimmering turquoise river water plane at Y = WATER_LEVEL (-0.85 m)
	var water_mesh := PlaneMesh.new()
	water_mesh.size = Vector2(340.0, 21.5)
	water_mesh.subdivide_width = 72
	water_mesh.subdivide_depth = 16

	var water_mat := ShaderMaterial.new()
	water_mat.shader = load("res://Game/RiverVillage/RiverWater.gdshader")

	var water_node := MeshInstance3D.new()
	water_node.name = "RiverWater"
	water_node.mesh = water_mesh
	water_node.material_override = water_mat
	water_node.position = Vector3(48.0, WATER_LEVEL, 32.0)
	water_node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	env_group.add_child(water_node)


func add_solid_ground_box(parent: Node3D, node_name: String, pos: Vector3, sz: Vector3, mat: Material) -> void:
	var body := StaticBody3D.new()
	body.name = node_name
	body.position = pos

	var mesh_inst := MeshInstance3D.new()
	var box_mesh := BoxMesh.new()
	box_mesh.size = sz
	mesh_inst.mesh = box_mesh
	mesh_inst.material_override = mat
	body.add_child(mesh_inst)

	var col := CollisionShape3D.new()
	var box_shape := BoxShape3D.new()
	box_shape.size = sz
	col.shape = box_shape
	body.add_child(col)

	parent.add_child(body)


func add_sloped_bank(parent: Node3D, node_name: String, pos: Vector3, sz: Vector3, rot_x: float, mat: Material) -> void:
	var body := StaticBody3D.new()
	body.name = node_name
	body.position = pos
	body.rotation.x = rot_x

	var mesh_inst := MeshInstance3D.new()
	var box_mesh := BoxMesh.new()
	box_mesh.size = sz
	mesh_inst.mesh = box_mesh
	mesh_inst.material_override = mat
	body.add_child(mesh_inst)

	var col := CollisionShape3D.new()
	var box_shape := BoxShape3D.new()
	box_shape.size = sz
	col.shape = box_shape
	body.add_child(col)

	parent.add_child(body)


# ------------------------------------------------------------------------------
# 2. MODULAR VILLAGE ROAD NETWORK (4 E-W STREETS + 8m CENTRAL BRIDGE AVENUE)
# ------------------------------------------------------------------------------
func build_roads() -> void:
	var road_group := Node3D.new()
	road_group.name = "VillageRoads"
	add_child(road_group)

	# Four East-West 4 m streets (Civic, North Main, South Main, Market)
	var ew_streets := [
		{"name": "CivicStreet", "z": -7.5, "x_start": 6, "x_end": 90, "drains": false},
		{"name": "NorthMainStreet", "z": 12.0, "x_start": 6, "x_end": 90, "drains": true},
		{"name": "SouthMainStreet", "z": 52.0, "x_start": 6, "x_end": 90, "drains": true},
		{"name": "MarketStreet", "z": 70.0, "x_start": 6, "x_end": 90, "drains": false},
	]

	for street in ew_streets:
		var z_pos: float = street["z"]
		var x: int = street["x_start"]
		var tile_index := 0
		while x <= street["x_end"]:
			# Keep intersections with Central Avenue (46, 50) & Crossing Lanes (16, 78) flat using Yard_4m
			if x == 46 or x == 50 or x == 16 or x == 78:
				place_gltf(road_group, "Roads/Yard_4m.gltf", Vector3(float(x), 0.01, z_pos), 0.0)
			else:
				var road_file := "Roads/Lane_Packed.gltf"
				if tile_index % 4 == 1:
					road_file = "Roads/Lane_Monsoon.gltf"
				elif tile_index % 4 == 3:
					road_file = "Roads/Lane_Plain.gltf"
				place_gltf(road_group, road_file, Vector3(float(x), 0.0, z_pos), 0.0)

			# Add roadside drainage ditches along North & South Main Streets (skipping intersections)
			if street["drains"] and x >= 10 and x <= 86 and x != 16 and x != 46 and x != 50 and x != 78:
				var drain_z := z_pos - 2.45 if z_pos < 32.0 else z_pos + 2.45
				place_gltf(road_group, "Roads/Drain_Earth.gltf", Vector3(float(x), 0.0, drain_z), 0.0)
				place_gltf(road_group, "Roads/Drain_Water.gltf", Vector3(float(x), -0.13, drain_z), 0.0)

			x += 4
			tile_index += 1

		# Smooth invisible walking collider along the full street so ruts never snag player feet
		add_road_collider(road_group, str(street["name"]) + "_Col", Vector3(48.0, -0.07, z_pos), Vector3(92.0, 0.16, 4.2))

	# Concrete slab walkovers across the street drains in front of safe houses & stations
	for wx in [8.0, 30.0, 66.0, 88.0]:
		place_gltf(road_group, "Roads/Walkover_Slab.gltf", Vector3(wx, 0.02, 12.0 - 2.45), 0.0)
		place_gltf(road_group, "Roads/Walkover_Slab.gltf", Vector3(wx, 0.02, 52.0 + 2.45), 0.0)

	# 8.0 m Central Bridge Avenue (two 4 m lanes at X = 46 and X = 50, rotated 90 deg)
	# North stretch: Z = -4 .. +14 (stops cleanly before North Bridge Ramp at Z = 16)
	for nz in [-4.0, 0.0, 4.0, 8.0, 14.0]:
		place_gltf(road_group, "Roads/Lane_Packed.gltf", Vector3(46.0, 0.005, nz), PI * 0.5)
		place_gltf(road_group, "Roads/Lane_Packed.gltf", Vector3(50.0, 0.005, nz), PI * 0.5)
	add_road_collider(road_group, "CentralAveNorth_Col", Vector3(48.0, -0.07, 4.0), Vector3(8.2, 0.16, 24.0))

	# South stretch: Z = +50 .. +66 (starts cleanly after South Bridge Ramp at Z = 48)
	for sz in [50.0, 56.0, 60.0, 64.0, 66.0]:
		place_gltf(road_group, "Roads/Lane_Packed.gltf", Vector3(46.0, 0.005, sz), PI * 0.5)
		place_gltf(road_group, "Roads/Lane_Packed.gltf", Vector3(50.0, 0.005, sz), PI * 0.5)
	add_road_collider(road_group, "CentralAveSouth_Col", Vector3(48.0, -0.07, 59.0), Vector3(8.2, 0.16, 22.0))

	# West Rope Bridge connector lanes (X = 16) & East Tidal Log connector lanes (X = 78)
	for cx in [16.0, 78.0]:
		for cz in [16.0, 20.0, 44.0, 48.0]:
			place_gltf(road_group, "Roads/Lane_Plain.gltf", Vector3(cx, 0.005, cz), PI * 0.5)
		# Connector alleys linking main streets to Civic Street & Market Street
		for az in [-3.0, 1.0, 5.0, 8.0, 56.0, 60.0, 64.0, 66.0]:
			place_gltf(road_group, "Roads/Yard_4m.gltf", Vector3(cx, 0.004, az), 0.0)

	# Courtyard aprons cleanly tucked between road edges and building steps (zero overlap!)
	var plazas := [
		Vector3(64.0, 0.002, 15.2),
		Vector3(30.0, 0.002, 49.0),
		Vector3(65.0, 0.002, 49.0),
		Vector3(87.0, 0.002, 49.0),
		Vector3(12.0, 0.002, -10.5),
		Vector3(84.0, 0.002, -10.5),
		Vector3(84.0, 0.002, 72.6),
	]
	for p in plazas:
		place_gltf(road_group, "Roads/Yard_4m.gltf", p, 0.0)


func add_road_collider(parent: Node3D, node_name: String, pos: Vector3, sz: Vector3) -> void:
	var body := StaticBody3D.new()
	body.name = node_name
	body.position = pos
	var col := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = sz
	col.shape = shape
	body.add_child(col)
	parent.add_child(body)


# ------------------------------------------------------------------------------
# 3. ALL 29 BUILDINGS & RIVER CROSSINGS FROM Placement.csv
# ------------------------------------------------------------------------------
func build_buildings() -> void:
	var bldg_group := Node3D.new()
	bldg_group.name = "Buildings"
	add_child(bldg_group)

	# Coordinates directly follow Placement.csv (X east, Z south; Market row at Z = 76 per 02-Town.png)
	var placements := [
		# --- Safe Houses H1 - H8 ---
		{"id": "H1", "file": "Buildings/H1_MangoHouse.glb", "x": 8.0, "y": 0.0, "z": 4.0, "faces": "S", "label": "Mango Safe House (H1)"},
		{"id": "H2", "file": "Buildings/H2_Rose.gltf", "x": 88.0, "y": 0.0, "z": 60.0, "faces": "N", "label": "Rose Safe House (H2)"},
		{"id": "H3", "file": "Buildings/H3_Lagoon.gltf", "x": 88.0, "y": 0.0, "z": 4.0, "faces": "S", "label": "Lagoon Safe House (H3)"},
		{"id": "H4", "file": "Buildings/H4_Sage.gltf", "x": 8.0, "y": 0.0, "z": 60.0, "faces": "N", "label": "Sage Safe House (H4)"},
		{"id": "H5", "file": "Buildings/H5_Honey.gltf", "x": 30.0, "y": 0.0, "z": 4.0, "faces": "S", "label": "Honey Safe House (H5)"},
		{"id": "H6", "file": "Buildings/H6_Chalk.gltf", "x": 66.0, "y": 0.0, "z": 60.0, "faces": "N", "label": "Chalk Safe House (H6)"},
		{"id": "H7", "file": "Buildings/H7_Ochre.gltf", "x": 66.0, "y": 0.0, "z": 4.0, "faces": "S", "label": "Ochre Safe House (H7)"},
		{"id": "H8", "file": "Buildings/H8_Mist.gltf", "x": 30.0, "y": 0.0, "z": 60.0, "faces": "N", "label": "Mist Safe House (H8)"},

		# --- North Waterfront Stations ---
		{"id": "I", "file": "Buildings/I_Inspection.gltf", "x": 30.0, "y": 0.0, "z": 18.0, "faces": "N", "label": "Inspection Shed"},
		{"id": "T", "file": "Buildings/T_Tea.gltf", "x": 64.0, "y": 0.0, "z": 18.0, "faces": "N", "label": "Tea & Tender Stall"},
		{"id": "Y", "file": "Buildings/Y_DemoYard.gltf", "x": 88.0, "y": 0.0, "z": 18.0, "faces": "N", "label": "Material Testing Yard"},

		# --- South Waterfront Stations ---
		{"id": "D", "file": "Buildings/D_Depot.gltf", "x": 30.0, "y": 0.0, "z": 46.0, "faces": "S", "label": "Construction Depot"},
		{"id": "P", "file": "Buildings/P_Hotline.gltf", "x": 65.0, "y": 0.0, "z": 46.0, "faces": "S", "label": "Hotline 106 Booth"},
		{"id": "S", "file": "Buildings/S_ScrapYard.gltf", "x": 87.0, "y": 0.0, "z": 46.0, "faces": "S", "label": "Scrap Yard"},
		{"id": "G", "file": "Buildings/G_BambooGrove.gltf", "x": 20.0, "y": 0.0, "z": 58.0, "faces": "N", "label": "Bamboo Grove"},

		# --- Three River Crossings (B_Bridge includes Main Span + North & South Ramps) ---
		{"id": "B", "file": "Buildings/B_Bridge.gltf", "x": 48.0, "y": 0.0, "z": 32.0, "faces": "S", "label": "River Village Bridge"},
		{"id": "W", "file": "Buildings/W_RopeCrossing.gltf", "x": 16.0, "y": 0.0, "z": 32.0, "faces": "S", "label": "West Rope Bridge"},
		{"id": "E", "file": "Buildings/E_TidalLogs.gltf", "x": 78.0, "y": WATER_LEVEL, "z": 32.0, "faces": "S", "label": "East Tidal Logs"},

		# --- North Civic Row (C1 - C4) ---
		{"id": "C1", "file": "Buildings/C1.gltf", "x": 12.0, "y": 0.0, "z": -14.0, "faces": "S", "label": "Union Council Hall"},
		{"id": "C2", "file": "Buildings/C2.gltf", "x": 34.0, "y": 0.0, "z": -14.0, "faces": "S", "label": "Records & Clerk Office"},
		{"id": "C3", "file": "Buildings/C3.gltf", "x": 62.0, "y": 0.0, "z": -14.0, "faces": "S", "label": "Press Room"},
		{"id": "C4", "file": "Buildings/C4_HearingHall.gltf", "x": 84.0, "y": 0.0, "z": -14.0, "faces": "S", "label": "Public Hearing Hall"},

		# --- South Market Row (M1 - M4) ---
		{"id": "M1", "file": "Buildings/M1_Market.gltf", "x": 12.0, "y": 0.0, "z": 76.0, "faces": "N", "label": "Relief Market"},
		{"id": "M2", "file": "Buildings/M2.gltf", "x": 34.0, "y": 0.0, "z": 76.0, "faces": "N", "label": "Labour Hall"},
		{"id": "M3", "file": "Buildings/M3_Bank.gltf", "x": 62.0, "y": 0.0, "z": 76.0, "faces": "N", "label": "Treasury Bank"},
		{"id": "M4", "file": "Buildings/M4_AuditVIP.gltf", "x": 84.0, "y": 0.0, "z": 76.0, "faces": "N", "label": "Audit Office & VIP Garage"},

		# --- Four Team Vaults (V1 - V4 reusing V1_TeamVault + unique team plates) ---
		{"id": "V1", "file": "Buildings/V1_TeamVault.gltf", "x": 20.0, "y": 0.0, "z": -2.0, "faces": "N", "label": "Team Vault 01", "vault_plate": "Vault_Plate_V1"},
		{"id": "V2", "file": "Buildings/V1_TeamVault.gltf", "x": 76.0, "y": 0.0, "z": 66.0, "faces": "S", "label": "Team Vault 02", "vault_plate": "Vault_Plate_V2"},
		{"id": "V3", "file": "Buildings/V1_TeamVault.gltf", "x": 76.0, "y": 0.0, "z": -2.0, "faces": "N", "label": "Team Vault 03", "vault_plate": "Vault_Plate_V3"},
		{"id": "V4", "file": "Buildings/V1_TeamVault.gltf", "x": 20.0, "y": 0.0, "z": 66.0, "faces": "S", "label": "Team Vault 04", "vault_plate": "Vault_Plate_V4"},
	]

	for entry in placements:
		var rot_y: float = facing_to_radians(str(entry["faces"]))
		var pos := Vector3(float(entry["x"]), float(entry["y"]), float(entry["z"]))
		var inst: Node3D = place_gltf(bldg_group, str(entry["file"]), pos, rot_y)
		if inst == null:
			continue
		inst.name = str(entry["id"])
		building_nodes[inst.name] = inst

		# Add door colliders (same logic as DoorCollisions.gd)
		attach_door_colliders(inst)

		# Swap the removable team plate on Vaults V2, V3, V4
		if entry.has("vault_plate") and str(entry["vault_plate"]) != "Vault_Plate_V1":
			swap_vault_plate(inst, str(entry["vault_plate"]))

		# Wire animations: start ambient loops and register interactive clips
		setup_building_animations(inst, str(entry["id"]), str(entry["label"]))


func facing_to_radians(faces: String) -> float:
	if faces == "N":
		return PI
	elif faces == "E":
		return PI * 0.5
	elif faces == "W":
		return -PI * 0.5
	return 0.0


func attach_door_colliders(building: Node3D) -> void:
	for door in building.find_children("Door_HingeLeft*", "MeshInstance3D", true, false):
		if door.has_node("DoorBody"):
			continue
		var body := AnimatableBody3D.new()
		body.name = "DoorBody"
		body.sync_to_physics = false
		door.add_child(body)

		var panel := BoxShape3D.new()
		panel.size = Vector3(1.386, 2.31, 0.06)
		var collider := CollisionShape3D.new()
		collider.shape = panel
		collider.position = Vector3(0.693, 1.155, 0.0)
		body.add_child(collider)


func swap_vault_plate(vault_root: Node3D, plate_name: String) -> void:
	var old_plate := vault_root.find_child("Vault_TeamPlate", true, false)
	if old_plate == null or not (old_plate is Node3D):
		return
	var plate_scene := load_gltf_scene("Parts/" + plate_name + ".gltf")
	if plate_scene == null:
		return
	var new_plate := plate_scene.instantiate() as Node3D
	new_plate.name = plate_name
	new_plate.transform = (old_plate as Node3D).transform
	old_plate.get_parent().add_child(new_plate)
	old_plate.queue_free()


func setup_building_animations(building: Node3D, bldg_id: String, bldg_label: String) -> void:
	var anim_player := building.find_child("AnimationPlayer", true, false) as AnimationPlayer
	if anim_player == null:
		return

	var clip_list := anim_player.get_animation_list()

	# Ambient background motion (wind sway, water bobbing)
	for ambient_clip in ["Bamboo_Sway", "RopeDeck_Sway", "Tidal_Bob"]:
		if clip_list.has(ambient_clip):
			var anim := anim_player.get_animation(ambient_clip)
			if anim != null:
				anim.loop_mode = Animation.LOOP_LINEAR
			anim_player.play(ambient_clip)

	# Register every player-triggerable animation clip on its exact door/prop child node
	var clip_info := {
		"Open_Front": {"text": "Open / Close Front Door", "anchor": "Door_HingeLeft"},
		"Open_Rear": {"text": "Open / Close Rear Door", "anchor": "Door_HingeLeft_Rear"},
		"Open_West": {"text": "Open / Close West Side Door", "anchor": "Door_HingeLeft_West"},
		"Open_East": {"text": "Open / Close East Side Door", "anchor": "Door_HingeLeft_East"},
		"Open_Exit": {"text": "Open / Close Escape Exit Door", "anchor": "Door_HingeLeft_Exit"},
		"Cell_Open": {"text": "Open / Close VIP Cell Gate", "anchor": "M4_CellDoor"},
		"Shutter_Open": {"text": "Roll VIP Garage Shutter", "anchor": "M4_GarageShutter"},
		"Handset_Ring": {"text": "Ring Payphone (Hotline 106)", "anchor": "Handset"},
		"Handset_Pickup": {"text": "Pick Up Hotline Handset", "anchor": "Hotline_PhoneBox"},
		"Vault_Unlock": {"text": "Spin Vault Combination Wheel", "anchor": "Vault_SafeWheel"},
		"Cash_Deposit": {"text": "Open Cash Deposit Chute", "anchor": "Vault_CashFlap"},
		"Lever_Pull": {"text": "Pull Testing Yard Reset Lever", "anchor": "ResetLever_Handle"},
		"Mixer_DrumSpin": {"text": "Spin Concrete Mixer Drum", "anchor": "ConcreteMixer_Drum"},
		"Hoist_Slide": {"text": "Slide Depot Overhead Hoist", "anchor": "HoistHook"},
		"Scale_Weigh": {"text": "Weigh Scrap on Brass Scale", "anchor": "ScrapScale_Beam"},
		"Gavel_Strike": {"text": "Strike Magistrate Gavel", "anchor": "C4_Gavel"},
		"Gate_Open_South": {"text": "Raise / Lower South Bridge Barrier", "anchor": "Barrier_Arm_South"},
		"Gate_Open_North": {"text": "Raise / Lower North Bridge Barrier", "anchor": "Barrier_Arm_North"},
	}

	for clip_name in clip_list:
		if clip_info.has(clip_name):
			var info: Dictionary = clip_info[clip_name]
			var anchor: Node3D = find_anchor_node(building, info["anchor"])
			interactive_targets.append({
				"building_id": bldg_id,
				"building_label": bldg_label,
				"clip": clip_name,
				"action_text": info["text"],
				"player": anim_player,
				"node": anchor,
			})


func find_anchor_node(root_node: Node3D, keyword: String) -> Node3D:
	var exact := root_node.find_child(keyword, true, false)
	if exact is Node3D:
		return exact as Node3D
	var matches := root_node.find_children("*" + keyword + "*", "Node3D", true, false)
	if matches.size() > 0:
		return matches[0] as Node3D
	return root_node


# ------------------------------------------------------------------------------
# 4. FOUR SPAWN GATES (Gate A, B, C, D)
# ------------------------------------------------------------------------------
func build_spawn_gates() -> void:
	var gate_group := Node3D.new()
	gate_group.name = "SpawnGates"
	add_child(gate_group)

	var post_mat := make_textured_material("Textures/WoodColor.png", "Textures/WoodNormal.png", Color(0.45, 0.30, 0.18), 0.78, Vector3(1, 2, 1))
	var brick_mat := make_textured_material("Textures/BrickColor.png", "Textures/BrickNormal.png", Color(1, 1, 1), 0.88, Vector3(1, 1, 1))
	var sign_mat := make_textured_material("Textures/TinColor.png", "Textures/TinNormal.png", Color(0.18, 0.42, 0.44), 0.50, Vector3(2, 1, 1))

	var gates := [
		{"name": "Gate_A", "pos": Vector3(5.0, 0.0, 12.0), "rot": PI * 0.5},
		{"name": "Gate_B", "pos": Vector3(91.0, 0.0, 12.0), "rot": -PI * 0.5},
		{"name": "Gate_C", "pos": Vector3(5.0, 0.0, 52.0), "rot": PI * 0.5},
		{"name": "Gate_D", "pos": Vector3(91.0, 0.0, 52.0), "rot": -PI * 0.5},
	]

	for g in gates:
		var arch := Node3D.new()
		arch.name = g["name"]
		arch.position = g["pos"]
		arch.rotation.y = g["rot"]

		for side_x in [-2.25, 2.25]:
			add_solid_ground_box(arch, "BrickBase", Vector3(side_x, 0.30, 0.0), Vector3(0.42, 0.60, 0.42), brick_mat)
			add_solid_ground_box(arch, "TimberPost", Vector3(side_x, 1.85, 0.0), Vector3(0.22, 3.10, 0.22), post_mat)

		var header := MeshInstance3D.new()
		var header_mesh := BoxMesh.new()
		header_mesh.size = Vector3(5.1, 0.42, 0.28)
		header.mesh = header_mesh
		header.material_override = sign_mat
		header.position = Vector3(0.0, 3.45, 0.0)
		arch.add_child(header)

		gate_group.add_child(arch)


# ------------------------------------------------------------------------------
# 5. ROADSIDE STORYTELLING PROPS & BANGLADESHI TREES / VEGETATION
# ------------------------------------------------------------------------------
func build_roadside_and_trees() -> void:
	var props_group := Node3D.new()
	props_group.name = "RoadsideProps"
	add_child(props_group)

	# Optimized Cycle Rickshaws (Tea Stall corner & Market Street)
	place_gltf(props_group, "Roadside/CycleRickshaw.gltf", Vector3(57.5, 0.0, 15.2), 0.35)
	place_gltf(props_group, "Roadside/CycleRickshaw.gltf", Vector3(22.5, 0.0, 72.8), -2.75)

	# Black Bicycles + Stands (Inspector Shed & Council Hall)
	place_gltf(props_group, "Roadside/BlackBicycle.gltf", Vector3(25.2, 0.0, 15.6), 0.55)
	place_gltf(props_group, "Roadside/BicycleStand.gltf", Vector3(25.2, 0.0, 15.6), 0.55)
	place_gltf(props_group, "Roadside/BlackBicycle.gltf", Vector3(20.8, 0.0, -9.8), -0.40)
	place_gltf(props_group, "Roadside/BicycleStand.gltf", Vector3(20.8, 0.0, -9.8), -0.40)

	# Village Tube Wells + Platforms (North & South neighborhoods)
	for tw in [Vector3(41.0, 0.0, 16.2), Vector3(56.2, 0.0, 48.0)]:
		place_gltf(props_group, "Roadside/PumpPlatform.gltf", tw, 0.0)
		place_gltf(props_group, "Roadside/TubeWell.gltf", tw + Vector3(0.0, 0.14, 0.0), 0.4)

	# Community Notice Boards with Bengali posters (east of Tea Stall & beside Council Hall)
	place_notice_board(props_group, Vector3(70.5, 0.0, 16.0), 0.0)
	place_notice_board(props_group, Vector3(24.5, 0.0, -10.5), 0.0)

	# Power Poles along North & South Main Streets
	for px in [12.0, 24.0, 38.0, 58.0, 72.0, 84.0]:
		place_gltf(props_group, "Parts/PowerPole.gltf", Vector3(px, 0.0, 9.4), 0.0)
		place_gltf(props_group, "Parts/PowerPole.gltf", Vector3(px, 0.0, 54.6), PI)

	# Bamboo Yard Fences between houses & alleys
	for fx in [20.0, 76.0]:
		place_gltf(props_group, "Parts/BambooFence.gltf", Vector3(fx, 0.0, 4.0), 0.0)
		place_gltf(props_group, "Parts/BambooFence.gltf", Vector3(fx, 0.0, 60.0), 0.0)

	# Curated Bangladeshi Trees (Mango, Krishnachura, Coconut, Betel) along yards & outer skyline
	var tree_group := Node3D.new()
	tree_group.name = "Vegetation"
	add_child(tree_group)

	var tree_spots := [
		# Inside village yard gaps (matching 06-Bridge-district.png, keeping all roads & sightlines clear)
		{"f": "Vegetation/Krishnachura_A.gltf", "p": Vector3(39.0, 0.0, 4.0), "r": 0.4, "s": 0.90},
		{"f": "Vegetation/Mango_A.gltf", "p": Vector3(57.0, 0.0, 4.0), "r": 1.2, "s": 0.85},
		{"f": "Vegetation/Mango_B.gltf", "p": Vector3(39.0, 0.0, 18.0), "r": 2.1, "s": 0.82},
		{"f": "Vegetation/Krishnachura_B.gltf", "p": Vector3(56.0, 0.0, 18.0), "r": 0.8, "s": 0.86},
		{"f": "Vegetation/Coconut.gltf", "p": Vector3(2.5, 0.0, 4.0), "r": 0.5, "s": 0.82},
		{"f": "Vegetation/Betel.gltf", "p": Vector3(2.5, 0.0, 18.0), "r": 1.6, "s": 0.88},
		{"f": "Vegetation/Coconut.gltf", "p": Vector3(94.0, 0.0, 4.0), "r": 2.4, "s": 0.78},
		{"f": "Vegetation/Mango_A.gltf", "p": Vector3(94.5, 0.0, 19.0), "r": 0.9, "s": 0.80},
		{"f": "Vegetation/Mango_B.gltf", "p": Vector3(39.0, 0.0, 60.0), "r": 1.8, "s": 0.84},
		{"f": "Vegetation/Krishnachura_A.gltf", "p": Vector3(57.0, 0.0, 60.0), "r": 2.5, "s": 0.88},
		{"f": "Vegetation/Coconut.gltf", "p": Vector3(56.0, 0.0, 46.0), "r": 0.3, "s": 0.76},
		{"f": "Vegetation/Betel.gltf", "p": Vector3(39.5, 0.0, 46.5), "r": 1.1, "s": 0.84},
		{"f": "Vegetation/Mango_A.gltf", "p": Vector3(2.5, 0.0, 46.5), "r": 2.2, "s": 0.80},
		{"f": "Vegetation/Coconut.gltf", "p": Vector3(94.5, 0.0, 46.0), "r": 1.5, "s": 0.80},
		{"f": "Vegetation/Mango_B.gltf", "p": Vector3(2.5, 0.0, 60.0), "r": 0.7, "s": 0.84},
		{"f": "Vegetation/Krishnachura_C.gltf", "p": Vector3(94.5, 0.0, 60.0), "r": 1.9, "s": 0.86},
		{"f": "Vegetation/Betel.gltf", "p": Vector3(23.0, 0.0, -14.0), "r": 0.4, "s": 0.85},
		{"f": "Vegetation/Coconut.gltf", "p": Vector3(48.0, 0.0, -15.5), "r": 1.3, "s": 0.86},
		{"f": "Vegetation/Mango_A.gltf", "p": Vector3(73.0, 0.0, -14.0), "r": 2.7, "s": 0.80},
		{"f": "Vegetation/Coconut.gltf", "p": Vector3(48.0, 0.0, 77.0), "r": 0.6, "s": 0.84},
		{"f": "Vegetation/Betel.gltf", "p": Vector3(23.5, 0.0, 76.0), "r": 1.9, "s": 0.86},
		{"f": "Vegetation/Mango_B.gltf", "p": Vector3(73.0, 0.0, 76.0), "r": 2.3, "s": 0.80},
	]

	# Add outer perimeter green backdrop treeline so the village feels nestled in rural Bangladesh
	var backdrop_models := [
		"Vegetation/Mango_A.gltf",
		"Vegetation/Mango_B.gltf",
		"Vegetation/Coconut.gltf",
		"Vegetation/Betel.gltf",
		"Vegetation/Krishnachura_A.gltf",
	]
	var idx := 0
	for bx in range(-8, 108, 12):
		tree_spots.append({"f": backdrop_models[idx % backdrop_models.size()], "p": Vector3(float(bx), 0.0, -25.0 - float((idx * 3) % 5)), "r": float(idx) * 0.9, "s": 0.92})
		tree_spots.append({"f": backdrop_models[(idx + 2) % backdrop_models.size()], "p": Vector3(float(bx), 0.0, 86.0 + float((idx * 2) % 5)), "r": float(idx) * 1.1, "s": 0.90})
		idx += 1
	for bz in [-12, 0, 12, 48, 60, 72]:
		tree_spots.append({"f": backdrop_models[idx % backdrop_models.size()], "p": Vector3(-7.0, 0.0, float(bz)), "r": float(idx) * 0.7, "s": 0.88})
		tree_spots.append({"f": backdrop_models[(idx + 1) % backdrop_models.size()], "p": Vector3(103.0, 0.0, float(bz)), "r": float(idx) * 1.3, "s": 0.88})
		idx += 1

	for spot in tree_spots:
		var t: Node3D = place_gltf(tree_group, str(spot["f"]), spot["p"], float(spot["r"]))
		if t != null:
			var sc: float = float(spot["s"])
			t.scale = Vector3(sc, sc, sc)

	# Roadside grass verge clusters along street edges
	var verge_files := ["Vegetation/Verge1.gltf", "Vegetation/Verge2.gltf", "Vegetation/Verge3.gltf"]
	var vi := 0
	for vx in [13.0, 22.0, 36.0, 56.0, 70.0, 83.0]:
		place_gltf(tree_group, verge_files[vi % 3], Vector3(vx, 0.0, 9.2), float(vi) * 0.7)
		place_gltf(tree_group, verge_files[(vi + 1) % 3], Vector3(vx, 0.0, 54.8), float(vi) * 1.2)
		vi += 1


func place_notice_board(parent: Node3D, pos: Vector3, rot_y: float) -> void:
	var board := Node3D.new()
	board.name = "NoticeBoard"
	board.position = pos
	board.rotation.y = rot_y
	place_gltf(board, "Roadside/NoticeLeg.gltf", Vector3.ZERO, 0.0)
	place_gltf(board, "Roadside/NoticeFrame.gltf", Vector3.ZERO, 0.0)
	place_gltf(board, "Roadside/RainCap.gltf", Vector3.ZERO, 0.0)
	place_gltf(board, "Roadside/Poster_Bridge.gltf", Vector3.ZERO, 0.0)
	place_gltf(board, "Roadside/Poster_Chai.gltf", Vector3.ZERO, 0.0)
	place_gltf(board, "Roadside/PosterPins.gltf", Vector3.ZERO, 0.0)
	parent.add_child(board)


# ------------------------------------------------------------------------------
# 6. INVISIBLE TOWN BOUNDARIES (KEEP PLAYERS INSIDE THE 96 x 100 m VILLAGE)
# ------------------------------------------------------------------------------
func build_world_boundaries() -> void:
	var bounds := StaticBody3D.new()
	bounds.name = "TownBoundaries"
	add_child(bounds)

	var walls := [
		{"pos": Vector3(48.0, 4.0, -23.0), "sz": Vector3(120.0, 10.0, 1.0)},
		{"pos": Vector3(48.0, 4.0, 85.0), "sz": Vector3(120.0, 10.0, 1.0)},
		{"pos": Vector3(-5.0, 4.0, 31.0), "sz": Vector3(1.0, 10.0, 112.0)},
		{"pos": Vector3(101.0, 4.0, 31.0), "sz": Vector3(1.0, 10.0, 112.0)},
	]
	for w in walls:
		var col := CollisionShape3D.new()
		var shape := BoxShape3D.new()
		shape.size = w["sz"]
		col.shape = shape
		col.position = w["pos"]
		bounds.add_child(col)


# ------------------------------------------------------------------------------
# SHARED ASSET & MATERIAL HELPERS
# ------------------------------------------------------------------------------
func load_gltf_scene(rel_path: String) -> PackedScene:
	if scene_cache.has(rel_path):
		return scene_cache[rel_path]
	var full_path := ASSET_ROOT + rel_path
	var packed := load(full_path) as PackedScene
	if packed == null:
		push_warning("RiverVillage: Could not load asset: " + full_path)
	scene_cache[rel_path] = packed
	return packed


func place_gltf(parent: Node3D, rel_path: String, pos: Vector3, rot_y: float) -> Node3D:
	var packed := load_gltf_scene(rel_path)
	if packed == null:
		return null
	var inst := packed.instantiate() as Node3D
	inst.position = pos
	inst.rotation.y = rot_y
	parent.add_child(inst)
	return inst


func make_textured_material(color_rel: String, normal_rel: String, tint: Color, rough: float, uv_scale: Vector3) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = tint
	mat.roughness = rough
	mat.uv1_scale = uv_scale

	var col_tex := load(ASSET_ROOT + color_rel) as Texture2D
	if col_tex != null:
		mat.albedo_texture = col_tex

	var norm_tex := load(ASSET_ROOT + normal_rel) as Texture2D
	if norm_tex != null:
		mat.normal_enabled = true
		mat.normal_texture = norm_tex
		mat.normal_scale = 0.7

	return mat


# ------------------------------------------------------------------------------
# 7. LIVE 3D BRIDGE FAILURE SWAPPING (INTACT -> CRACKED -> COLLAPSED BAMBOO!)
# ------------------------------------------------------------------------------
func update_bridge_visuals(integrity_percent: int) -> void:
	var wanted := "intact"
	if integrity_percent < 40:
		wanted = "broken"
	elif integrity_percent < 60:
		wanted = "cracked"

	if wanted == current_bridge_state:
		return
	current_bridge_state = wanted

	# Remove any previously swapped failure deck meshes & restore original intact decks
	for old_swap in swapped_deck_nodes:
		if is_instance_valid(old_swap):
			old_swap.queue_free()
	swapped_deck_nodes.clear()
	for intact_node in hidden_intact_decks:
		if is_instance_valid(intact_node):
			intact_node.visible = true
	hidden_intact_decks.clear()

	if wanted == "intact":
		return

	var bridge_root: Node3D = building_nodes.get("B", null)
	if bridge_root == null:
		return

	var part_file := "Parts/Bridge_Deck_2x4m_Cracked.gltf"
	if wanted == "broken":
		part_file = "Parts/Bridge_Deck_2x4m_Broken.gltf"
	var replacement_scene := load_gltf_scene(part_file)
	if replacement_scene == null:
		return

	# Swap the center span deck strips (rows R2, R3, R4) in-place so cracks & bamboo poles burst right across the river!
	for deck in bridge_root.find_children("Bridge_Deck_R*", "Node3D", true, false):
		var dname: String = deck.name
		if dname.begins_with("Bridge_Deck_R2") or dname.begins_with("Bridge_Deck_R3") or dname.begins_with("Bridge_Deck_R4"):
			deck.visible = false
			hidden_intact_decks.append(deck)
			var swap_inst := replacement_scene.instantiate() as Node3D
			swap_inst.name = dname + "_" + wanted
			swap_inst.transform = (deck as Node3D).transform
			deck.get_parent().add_child(swap_inst)
			swapped_deck_nodes.append(swap_inst)


func trigger_monsoon_tide() -> void:
	var logs_root: Node3D = building_nodes.get("E", null)
	if logs_root == null:
		return
	var anim_player := logs_root.find_child("AnimationPlayer", true, false) as AnimationPlayer
	if anim_player != null and anim_player.has_animation("Tidal_DriftAway"):
		anim_player.stop()
		anim_player.play("Tidal_DriftAway")


# ------------------------------------------------------------------------------
# 8. MULTIPLAYER REMOTE PLAYER AVATARS & LIVE PROP/BRIDGE SYNC
# ------------------------------------------------------------------------------
func setup_multiplayer_sync() -> void:
	NetworkManager.lobby_updated.connect(_refresh_remote_players)
	NetworkManager.peer_transform_received.connect(_on_peer_transform_received)
	NetworkManager.prop_animation_received.connect(_on_prop_animation_received)
	NetworkManager.bridge_state_received.connect(update_bridge_visuals)
	NetworkManager.tide_event_received.connect(trigger_monsoon_tide)

	if NetworkManager.is_multiplayer_active:
		_refresh_remote_players(NetworkManager.players)


func _refresh_remote_players(roster: Dictionary) -> void:
	var my_id := multiplayer.get_unique_id() if NetworkManager.is_multiplayer_active else 1
	var remote_script = preload("res://Game/RiverVillage/RemotePlayer.gd")
	var spawn_spots := [
		Vector3(54.5, 0.25, 12.0),
		Vector3(8.0, 0.25, 12.0),
		Vector3(88.0, 0.25, 12.0),
		Vector3(8.0, 0.25, 52.0),
		Vector3(88.0, 0.25, 52.0),
		Vector3(48.0, 0.25, 12.0),
		Vector3(48.0, 0.25, 52.0),
		Vector3(64.0, 0.25, 14.0),
	]

	# Spawn any newly connected peer
	for pid in roster:
		var peer_id := int(pid)
		if peer_id == my_id or remote_avatars.has(peer_id):
			continue
		var info: Dictionary = roster[pid]
		var color_idx: int = int(info.get("color_index", 0))
		var avatar = remote_script.new()
		add_child(avatar)
		avatar.setup(str(info.get("username", "Friend")), color_idx, spawn_spots[color_idx % spawn_spots.size()])
		remote_avatars[peer_id] = avatar

	# Clean up disconnected peers
	for existing_id in remote_avatars.keys():
		if not roster.has(existing_id):
			var old_av: Node = remote_avatars[existing_id]
			if is_instance_valid(old_av):
				old_av.queue_free()
			remote_avatars.erase(existing_id)


func _on_peer_transform_received(peer_id: int, pos: Vector3, yaw: float) -> void:
	if not remote_avatars.has(peer_id):
		if NetworkManager.players.has(peer_id):
			_refresh_remote_players(NetworkManager.players)
		else:
			return
	var avatar = remote_avatars.get(peer_id, null)
	if avatar != null and is_instance_valid(avatar):
		avatar.apply_network_pose(pos, yaw)


func _on_prop_animation_received(building_id: String, clip_name: String) -> void:
	var bldg: Node3D = building_nodes.get(building_id, null)
	if bldg == null:
		return
	var anim_player := bldg.find_child("AnimationPlayer", true, false) as AnimationPlayer
	if anim_player != null and anim_player.has_animation(clip_name):
		anim_player.stop()
		anim_player.play(clip_name)
