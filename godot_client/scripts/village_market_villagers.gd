# File: godot_client/scripts/village_market_villagers.gd
# Purpose:
#   1. Spawns 9 barricaded Haat market stall clay villagers (B15T1..T5, B15B x3 bays, B17)
#      each with distinct skin/dress tints, full solid stall barricades, and unique speech bubbles!
#   2. Spawns 10 roaming clay road villagers with diverse skin tones & Bangladeshi rural outfits
#      walking along village roads (R01, R05, R06, R07, R10, R12/13) and looking here & there!
#   3. Provides live [E] Talk interaction + compact bottom HUD prompt for ALL 19 villagers!
#   4. Provides universal 4-slot B22B Thana Lockup Jail arrest pipeline working on EVERY role
#      (Builder, Chairman, Wholesaler, Reporter — anyone can be Tased & jailed!).
class_name VillageMarketVillagers
extends Node3D

const CHARACTER_MODEL_PATHS : Dictionary = {
	"Builder":    "res://models/characters/Builder.glb",
	"Chairman":   "res://models/characters/Chairman.glb",
	"Police":     "res://models/characters/Police.glb",
	"Reporter":   "res://models/characters/Reporter.glb",
	"Wholesaler": "res://models/characters/Wholesaler.glb",
	"Villager01": "res://models/characters/Villager01.glb",
	"Villager02": "res://models/characters/Villager02.glb",
	"Villager03": "res://models/characters/Villager03.glb",
}

# Authentic linear clay skin-tone palette (light wheat -> golden -> honey -> caramel -> deep bronze)
const SKIN_PALETTE : Array[Color] = [
	Color(0.84, 0.44, 0.20),
	Color(0.71, 0.27, 0.09),
	Color(0.60, 0.19, 0.065),
	Color(0.47, 0.14, 0.048),
	Color(0.35, 0.095, 0.032),
	Color(0.26, 0.068, 0.022),
]

# Vibrant Bangladeshi rural shirt/panjabi colors (linear RGB)
const SHIRT_PALETTE : Array[Color] = [
	Color(0.11, 0.30, 0.68),  # 0 Royal Blue
	Color(0.88, 0.62, 0.08),  # 1 Mustard Gold
	Color(0.08, 0.42, 0.19),  # 2 Emerald Green
	Color(0.68, 0.10, 0.06),  # 3 Brick Red
	Color(0.22, 0.56, 0.78),  # 4 Sky Blue
	Color(0.46, 0.06, 0.14),  # 5 Maroon Wine
	Color(0.90, 0.84, 0.70),  # 6 Cream Panjabi
	Color(0.86, 0.32, 0.05),  # 7 Terracotta Orange
	Color(0.36, 0.44, 0.14),  # 8 Olive Sage
	Color(0.34, 0.14, 0.54),  # 9 Indigo Violet
]

# Authentic lungi / trouser colors (linear RGB)
const PANTS_PALETTE : Array[Color] = [
	Color(0.04, 0.06, 0.18),  # 0 Deep Navy
	Color(0.04, 0.18, 0.08),  # 1 Forest Green
	Color(0.10, 0.11, 0.13),  # 2 Charcoal Slate
	Color(0.04, 0.19, 0.24),  # 3 Deep Teal
	Color(0.22, 0.04, 0.06),  # 4 Dark Maroon
	Color(0.14, 0.08, 0.26),  # 5 Indigo Lungi
	Color(0.20, 0.14, 0.07),  # 6 Khaki Brown
]

var _cached_character_scenes : Dictionary = {}
var spawned_stalls : Array[Dictionary] = []
var spawned_road_villagers : Array[RoadVillagerController] = []
var is_npcs_ready : bool = false
signal npcs_ready

var _barricade_rail_mat : StandardMaterial3D = null
var _interact_hud_layer : CanvasLayer = null
var _interact_prompt_panel : PanelContainer = null
var _interact_prompt_label : Label = null
var _active_interact_target : Dictionary = {}
var _player_ref : Node3D = null


func _ready():
	_preload_character_scenes()
	_build_interact_prompt_hud()
	# Defer 1 frame so VillageBuildingsLoader finishes spawning all buildings & terrain heights first
	call_deferred("populate_all_village_npcs")


func _preload_character_scenes():
	# Always load base villager GLBs; only preload the 5 role GLBs during live matches
	# (Explore mode lazy-loads role GLBs on demand, saving ~400ms & ~30 MB on village boot!).
	var gs : Node = get_node_or_null("/root/GameSession")
	var need_roles : bool = (gs == null) or bool(gs.get("is_active_match_session"))
	for key in CHARACTER_MODEL_PATHS.keys():
		if not need_roles and not str(key).begins_with("Villager"):
			continue
		var path : String = CHARACTER_MODEL_PATHS[key]
		if ResourceLoader.exists(path):
			_cached_character_scenes[key] = load(path) as PackedScene


# Factory helper reusable by multiplayer avatars, Police Taser demo, market stalls & road walkers!
func create_clay_character(
	role_key : String,
	instance_name : String = "",
	seed_offset : int = 0,
	skin_idx : int = -1,
	shirt_idx : int = -1,
	pants_idx : int = -1
) -> ClayCharacterAnimator:
	var scene : PackedScene = _cached_character_scenes.get(role_key, null) as PackedScene
	if scene == null and CHARACTER_MODEL_PATHS.has(role_key):
		var lazy_path : String = CHARACTER_MODEL_PATHS[role_key]
		if ResourceLoader.exists(lazy_path):
			scene = load(lazy_path) as PackedScene
			_cached_character_scenes[role_key] = scene
	if scene == null:
		push_warning("VillageMarketVillagers: Missing character GLB for role " + role_key)
		return null
	var anim_root : ClayCharacterAnimator = ClayCharacterAnimator.new()
	anim_root.name = instance_name if instance_name != "" else ("ClayChar_" + role_key)
	var model : Node3D = scene.instantiate() as Node3D
	var use_color_variant : bool = role_key.begins_with("Villager") and (skin_idx >= 0 or shirt_idx >= 0 or pants_idx >= 0)
	anim_root.setup_character_model(model, seed_offset, use_color_variant)

	# Optional skin & dress recoloring for Villager variants!
	if use_color_variant:
		var s_col : Color = SKIN_PALETTE[posmod(skin_idx if skin_idx >= 0 else 1, SKIN_PALETTE.size())]
		var sh_col : Color = SHIRT_PALETTE[posmod(shirt_idx if shirt_idx >= 0 else 0, SHIRT_PALETTE.size())]
		var p_col : Color = PANTS_PALETTE[posmod(pants_idx if pants_idx >= 0 else 0, PANTS_PALETTE.size())]
		anim_root.apply_clay_color_variant(role_key, s_col, sh_col, p_col)

	return anim_root


func populate_all_village_npcs():
	var parent_scene : Node = get_parent()
	if parent_scene != null:
		var bldg : Node = parent_scene.get_node_or_null("VillageBuildings")
		if bldg != null and bldg.get("is_buildings_ready") == false and bldg.has_signal("buildings_ready"):
			await bldg.buildings_ready
	populate_market_stall_villagers()
	populate_roaming_road_villagers()
	is_npcs_ready = true
	npcs_ready.emit()
	print("VillageMarketVillagers: Total live village NPCs = ",
		spawned_stalls.size(), " barricaded stall vendors + ",
		spawned_road_villagers.size(), " roaming road villagers!")


func populate_market_stall_villagers():
	spawned_stalls.clear()
	for child in get_children():
		if child != _interact_hud_layer:
			child.queue_free()

	var root_scene : Node = get_parent()
	if root_scene == null:
		return

	# 1. All 5 Central Haat Canopy Stalls (B15T1 .. B15T5): EVERY vendor has distinct colors & unique text!
	var canopy_specs : Array = [
		[
			"HaatCentralCanopy_B15T1", "B15T1", "Produce Canopy", "Villager01", "Rahim Mia",
			1, 3, 0,
			[
				"Fresh red potatoes & winter cabbages! Honest weight here—no secret magnets!",
				"Wholesaler Bhai keeps eyeing my stall... tell him I won't sell cheap!",
				"Buy a kilo of tomatoes before the afternoon sun wilts them!"
			]
		],
		[
			"HaatCentralCanopy_B15T2", "B15T2", "Spice Canopy", "Villager02", "Karim Bepari",
			3, 1, 1,
			[
				"Pure turmeric, cumin & dried chilies! One sniff wakes up the whole Haat!",
				"Careful, Police OC walked by twice today asking for 'bazaar security' Chanda...",
				"Don't buy brick-dust chili powder from the big depot—mine is 100% pure!"
			]
		],
		[
			"HaatCentralCanopy_B15T3", "B15T3", "Pottery & Clay Canopy", "Villager03", "Jalil Sheikh",
			4, 0, 2,
			[
				"Hand-fired clay pots & water pitchers! Keeps pond water ice-cold all summer.",
				"Stay behind the bamboo rail, bhai—last week a clumsy runner broke three jars!",
				"Heard the new bridge uses bamboo instead of steel rods... Allah save us!"
			]
		],
		[
			"HaatCentralCanopy_B15T4", "B15T4", "Cloth & Lungi Canopy", "Villager02", "Majnu Mia",
			0, 5, 3,
			[
				"Soft Sirajganj checkered lungis & cotton gamchas—best deal in the district!",
				"The Chairman ordered ten crisp white panjabis right after the grant arrived!",
				"Step up to the counter, bhai—no stepping inside my fabric booth!"
			]
		],
		[
			"HaatCentralCanopy_B15T5", "B15T5", "Grain & Dal Canopy", "Villager01", "Sattar Chacha",
			2, 2, 6,
			[
				"Aromatic Miniket rice & red masoor dal straight from the morning harvest!",
				"My cousin swears he saw the Builder sneaking bamboo near the river at dawn.",
				"Need 50 kg sacks? Talk to me across the counter, I never leave my cashbox!"
			]
		],
	]
	for idx in range(canopy_specs.size()):
		var spec : Array = canopy_specs[idx]
		var canopy_node : Node3D = root_scene.find_child(spec[0], true, false) as Node3D
		if canopy_node == null:
			continue
		var lines : Array[String] = []
		for l in spec[8]:
			lines.append(str(l))
		_spawn_stall_villager_and_counter(
			canopy_node, spec[1], spec[2], spec[3], spec[4],
			Vector3(-0.45, 0.0, -0.10), 0.0,
			Vector3(0.0, 1.0, 2.55), Vector3(4.6, 2.0, 1.7),
			idx + 1, spec[5], spec[6], spec[7], lines
		)
		_attach_stall_barricade(canopy_node, "Barricade_" + spec[1], [
			["FrontCounterWall", Vector3(5.20, 2.45, 0.45), Vector3( 0.00, 1.22,  1.28)],
			["LeftEntryWall",    Vector3(0.35, 2.45, 3.30), Vector3(-2.50, 1.22, -0.25)],
			["RightEntryWall",   Vector3(0.35, 2.45, 3.30), Vector3( 2.50, 1.22, -0.25)],
			["RearScreenWall",   Vector3(5.60, 2.45, 0.35), Vector3( 0.00, 1.22, -1.85)],
		])
		_attach_visual_barricade_rails(canopy_node, "VisualRails_" + spec[1], [
			[Vector3(-2.46, 0.92, -0.25), Vector3(0.07, 0.07, 3.10)],
			[Vector3(-2.46, 0.50, -0.25), Vector3(0.06, 0.06, 3.10)],
			[Vector3( 2.46, 0.92, -0.25), Vector3(0.07, 0.07, 3.10)],
			[Vector3( 2.46, 0.50, -0.25), Vector3(0.06, 0.06, 3.10)],
		])

	# 2. B15B Fish & Vegetable Shop (3 distinct vendor bays: Fish, Vegetables, Produce!)
	var b15b_node : Node3D = root_scene.find_child("FishAndVegShop_B15B", true, false) as Node3D
	if b15b_node != null:
		_spawn_stall_villager_and_counter(
			b15b_node, "B15B_FISH", "Fresh River Fish", "Villager01", "Haripada Majhi",
			Vector3(-4.10, 0.0, 0.15), 0.0,
			Vector3(-4.00, 1.0, 3.00), Vector3(4.0, 2.0, 1.6),
			11, 4, 4, 0,
			[
				"Silver Padma Ilish & fresh Rui caught before sunrise! Smell that river breeze!",
				"Check the hanging scale yourself—unlike the Aroth next door, mine swings true!",
				"If the ferry boatman charges extra today, blame the Reporter running back and forth!"
			]
		)
		_spawn_stall_villager_and_counter(
			b15b_node, "B15B_VEG", "Fresh Vegetables", "Villager02", "Rafiq Mia",
			Vector3(0.15, 0.0, -0.28), 0.0,
			Vector3(0.25, 1.0, 3.00), Vector3(3.6, 2.0, 1.6),
			12, 2, 6, 1,
			[
				"Crisp green gourds, red onions & garden tomatoes—picked with morning dew!",
				"The Police OC's new taser sparks like monsoon lightning! Don't get caught cheating!",
				"Wholesaler tried offering me 2,000 Taka to lease my counter. No chance!"
			]
		)
		_spawn_stall_villager_and_counter(
			b15b_node, "B15B_PRODUCE", "Produce & Gourds", "Villager03", "Monir Uddin",
			Vector3(4.35, 0.0, -0.45), 0.0,
			Vector3(4.35, 1.0, 2.95), Vector3(3.5, 2.0, 1.6),
			13, 0, 8, 5,
			[
				"Sweet pumpkins & farm-fresh greens—two for the price of one before evening!",
				"Psst! That Press Reporter with the big camera was hiding behind the palm trees!",
				"Stay on your side of the baskets, friend—muddy boots ruin my produce!"
			]
		)
		_attach_stall_barricade(b15b_node, "Barricade_B15B", [
			["FrontCountersWall", Vector3(13.20, 2.45, 0.45), Vector3(-0.10, 1.22,  1.45)],
			["LeftSideWall",      Vector3( 0.40, 2.45, 3.60), Vector3(-6.55, 1.22, -0.20)],
			["RightSideWall",     Vector3( 0.40, 2.45, 3.60), Vector3( 6.30, 1.22, -0.20)],
			["RearFullWall",      Vector3(13.20, 2.45, 0.35), Vector3(-0.10, 1.22, -1.76)],
		])
		_attach_visual_barricade_rails(b15b_node, "VisualRails_B15B", [
			[Vector3(-6.45, 0.92, -0.15), Vector3(0.07, 0.07, 3.25)],
			[Vector3(-6.45, 0.50, -0.15), Vector3(0.06, 0.06, 3.25)],
			[Vector3( 6.22, 0.92, -0.15), Vector3(0.07, 0.07, 3.25)],
			[Vector3( 6.22, 0.50, -0.15), Vector3(0.06, 0.06, 3.25)],
		])

	# 3. B17 Village Tea Stall ("Mama-Bhagina Cha Stall")
	var b17_node : Node3D = root_scene.find_child("VillageTeaStall_B17", true, false) as Node3D
	if b17_node != null:
		_spawn_stall_villager_and_counter(
			b17_node, "B17_TEA", "Mama-Bhagina Cha Stall", "Villager03", "Mama Cha-Wala",
			Vector3(-2.25, 0.24, -0.85), 0.0,
			Vector3(-0.60, 1.24, 1.45), Vector3(5.2, 2.0, 1.4),
			14, 1, 7, 4,
			[
				"Steaming hot malai dudh-cha & crispy toast biscuits! Grab a bench, bhai!",
				"Every village secret passes through my tea stall—someone just snitched to the Police!",
				"Two cups of ginger tea and I'll tell you who skimmed the Chairman's bridge fund!"
			]
		)
		_attach_stall_barricade(b17_node, "Barricade_B17_Counter", [
			["CounterUpperBarricade", Vector3(7.60, 2.25, 0.42), Vector3(0.00, 1.38, 0.43)],
		])
		_attach_visual_barricade_rails(b17_node, "VisualRails_B17", [
			[Vector3(2.80, 1.08, 0.43), Vector3(1.55, 0.07, 0.07)],
			[Vector3(2.80, 0.68, 0.43), Vector3(1.55, 0.06, 0.06)],
		])


# ==============================================================================
# ROAMING ROAD VILLAGERS (10 DISTINCT SKIN & DRESS VARIANTS WALKING & GLANCING!)
# ==============================================================================
func populate_roaming_road_villagers():
	spawned_road_villagers.clear()
	var root_scene : Node = get_parent()
	if root_scene == null:
		return
	var buildings_loader : Node = root_scene.find_child("VillageBuildingsLoader", true, false)

	# 10 verified dry South-Village road routes (R01, R05, R06, R07, R10, R12/13) with natural stride speeds!
	var walker_specs : Array = [
		[
			"RoadWalker_01", "Villager01", "Babul Mia", "Morning Commuter",
			0, 0, 2,  # Light wheat skin, Royal Blue shirt, Charcoal pants
			[Vector2(-24.0, 7.0), Vector2(-14.0, 22.0), Vector2(14.0, 25.0), Vector2(46.0, 32.0)],
			1, 0.45, 1.18, 1.35,
			[
				"Walking past the Thana Lockup always gives me chills—hope nobody gets tased today!",
				"When is that river bridge finally going to be built? My feet are tired!"
			]
		],
		[
			"RoadWalker_02", "Villager02", "Abul Kashem", "Retired Schoolteacher",
			3, 6, 0,  # Caramel skin, Cream Panjabi, Deep Navy lungi
			[Vector2(48.0, 32.0), Vector2(14.0, 25.0), Vector2(-14.0, 22.0), Vector2(-24.0, 7.0)],
			0, 0.35, 1.00, -1.35,
			[
				"Good day, young man! Keep your eyes open—corruption hides behind polite smiles.",
				"I always stroll this concrete road to inspect whether the Chairman fixed the potholes!"
			]
		],
		[
			"RoadWalker_03", "Villager03", "Mizanur Rahman", "Haat Shopper",
			5, 1, 3,  # Deep earth skin, Mustard Gold shirt, Deep Teal pants
			[Vector2(-26.0, 6.0), Vector2(-42.0, 22.0), Vector2(-50.0, 48.0), Vector2(-78.0, 58.0)],
			1, 0.50, 1.24, 1.25,
			[
				"Heading to the Haat for hilsa fish before the Wholesaler jacks up the price again!",
				"Did you see all the villagers barricaded behind their counters? Smart move!"
			]
		],
		[
			"RoadWalker_04", "Villager01", "Sohel Rana", "Village Youth",
			2, 2, 4,  # Honey skin, Emerald Green shirt, Dark Maroon pants
			[Vector2(-78.0, 58.0), Vector2(-50.0, 48.0), Vector2(-42.0, 22.0), Vector2(-26.0, 6.0)],
			0, 0.55, 1.34, -1.25,
			[
				"Just had two cups at Mama-Bhagina Cha Stall! Best gossip spot in the whole union!",
				"If the Reporter snaps your photo doing something shady, you're toast!"
			]
		],
		[
			"RoadWalker_05", "Villager02", "Haji Mokbul", "Parishad Visitor",
			1, 5, 6,  # Golden skin, Maroon shirt, Khaki pants
			[Vector2(-50.0, 48.0), Vector2(-50.0, 74.0), Vector2(-34.0, 98.0), Vector2(-8.0, 109.0), Vector2(28.0, 108.0)],
			2, 0.40, 0.98, 1.30,
			[
				"Walking up to the Union Parishad—Chairman promised road lamps six months ago!",
				"Look around at this lovely breeze from the VIP fish pond... must be nice to be Chairman!"
			]
		],
		[
			"RoadWalker_06", "Villager03", "Tarek Hasan", "Ferry Passenger",
			4, 4, 5,  # Deep bronze skin, Sky Blue shirt, Indigo pants
			[Vector2(-93.7, 13.0), Vector2(-97.0, -0.6), Vector2(-82.0, -14.0), Vector2(-66.0, -15.0)],
			1, 0.40, 1.26, 1.15,
			[
				"Off to the Ferry Ghat! Until the Contractor finishes the bridge, boats rule the river.",
				"Sometimes I spot the Builder's supply cart moving across the far north bank!"
			]
		],
		[
			"RoadWalker_07", "Villager01", "Liton Sarkar", "Paddy Farmer",
			3, 8, 1,  # Caramel skin, Olive Sage shirt, Forest Green pants
			[Vector2(28.0, 108.0), Vector2(54.0, 92.0), Vector2(78.0, 80.0), Vector2(70.0, 52.0)],
			1, 0.35, 1.12, 1.25,
			[
				"Paddy fields are glowing gold today! Just hope nobody dumps scrap cement in my canal.",
				"I heard sirens near the Police Checkpost earlier—must be a 40-second chase!"
			]
		],
		[
			"RoadWalker_08", "Villager02", "Kamal Uddin", "East Bari Elder",
			0, 9, 2,  # Light wheat skin, Indigo Violet shirt, Charcoal pants
			[Vector2(70.0, 52.0), Vector2(96.0, 56.0), Vector2(124.0, 52.0), Vector2(126.0, 82.0)],
			0, 0.65, 1.04, 1.25,
			[
				"Heading past the Union Health Clinic—quiet today, everyone is busy at the Haat!",
				"Always look both ways on the East Bari road; speeding couriers never ring their bell!"
			]
		],
		[
			"RoadWalker_09", "Villager03", "Nizam Chowdhury", "Tea Enthusiast",
			2, 3, 0,  # Honey skin, Brick Red shirt, Deep Navy pants
			[Vector2(-86.0, 44.0), Vector2(-93.0, 32.0), Vector2(-98.0, 22.0), Vector2(-93.7, 13.0)],
			1, 0.30, 1.10, -1.05,
			[
				"Just window-shopping around the central Haat canopies—those spice scents are heavenly!",
				"Watch your wallet near the Aroth weighing station, friend!"
			]
		],
		[
			"RoadWalker_10", "Villager01", "Faruk Hossain", "Village Messenger",
			5, 7, 6,  # Deep earth skin, Terracotta Orange shirt, Khaki pants
			[Vector2(14.0, 25.0), Vector2(48.0, 32.0), Vector2(70.0, 52.0), Vector2(80.0, 82.0)],
			1, 0.50, 1.32, -1.35,
			[
				"Delivering letters between the Checkpost and South Bari! Busy day in this village!",
				"Police OC told me the new jail padlock is unbreakable—unless you pay a fat bribe!"
			]
		],
	]

	for idx in range(walker_specs.size()):
		var ws : Array = walker_specs[idx]
		var anim : ClayCharacterAnimator = create_clay_character(
			ws[1], "Clay_" + ws[0], 100 + idx, ws[4], ws[5], ws[6]
		)
		if anim == null:
			continue
		var walker : RoadVillagerController = RoadVillagerController.new()
		walker.name = ws[0]
		add_child(walker)
		var lines : Array[String] = []
		for l in ws[12]:
			lines.append(str(l))
		walker.setup_road_walker(
			anim, ws[2], ws[3], lines,
			ws[7], ws[8], ws[9], ws[10], ws[11],
			buildings_loader, 200 + idx
		)
		spawned_road_villagers.append(walker)


# ==============================================================================
# LIVE [E] TALK INTERACTION & PROMPT HUD FOR ALL 19 VILLAGERS (9 STALLS + 10 ROAD)
# ==============================================================================
func _build_interact_prompt_hud():
	_interact_hud_layer = CanvasLayer.new()
	_interact_hud_layer.name = "VillagerInteractHUD"
	_interact_hud_layer.layer = 12
	add_child(_interact_hud_layer)

	_interact_prompt_panel = PanelContainer.new()
	_interact_prompt_panel.visible = false
	_interact_prompt_panel.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_interact_prompt_panel.offset_left = -250
	_interact_prompt_panel.offset_right = 250
	_interact_prompt_panel.offset_top = -98
	_interact_prompt_panel.offset_bottom = -46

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
	_interact_prompt_panel.add_theme_stylebox_override("panel", style)

	_interact_prompt_label = Label.new()
	_interact_prompt_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_interact_prompt_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_interact_prompt_label.add_theme_font_size_override("font_size", 17)
	_interact_prompt_label.add_theme_color_override("font_color", Color("#241712"))
	_interact_prompt_panel.add_child(_interact_prompt_label)
	_interact_hud_layer.add_child(_interact_prompt_panel)


func _process(_delta : float):
	# During live 5-player matches, match interactions (e.g. Police Hold [E] for Chanda) own [E] and bottom HUD!
	var gs : Node = get_tree().root.get_node_or_null("GameSession")
	if gs != null and bool(gs.get("is_active_match_session")):
		_active_interact_target = {}
		if _interact_prompt_panel != null:
			_interact_prompt_panel.visible = false
		return

	if _player_ref == null:
		_player_ref = get_tree().root.find_child("FirstPersonTestPlayer", true, false) as Node3D
	if _player_ref == null or not is_instance_valid(_player_ref):
		return

	var p_pos : Vector3 = _player_ref.global_position
	var best_dist : float = 999.0
	var best_target : Dictionary = {}

	# Check all 9 barricaded market stall shopkeepers (across the counter <= 4.3m)
	for st in spawned_stalls:
		var v : ClayCharacterAnimator = st["villager"] as ClayCharacterAnimator
		if v == null or not is_instance_valid(v):
			continue
		var d : float = p_pos.distance_to(v.global_position)
		if d < 4.35 and d < best_dist:
			best_dist = d
			best_target = {"kind": "stall", "data": st}

	# Check all 10 roaming road villagers (<= 3.8m)
	for rw in spawned_road_villagers:
		if rw == null or not is_instance_valid(rw):
			continue
		var d2 : float = p_pos.distance_to(rw.global_position)
		if d2 < 3.85 and d2 < best_dist:
			best_dist = d2
			best_target = {"kind": "road", "data": rw}

	_active_interact_target = best_target
	if _interact_prompt_panel != null:
		if best_target.is_empty():
			_interact_prompt_panel.visible = false
		else:
			_interact_prompt_panel.visible = true
			if best_target["kind"] == "stall":
				var st_d : Dictionary = best_target["data"]
				_interact_prompt_label.text = "[E] Talk to %s  •  %s" % [st_d["vendor_name"], st_d["stall_title"]]
			else:
				var rw_d : RoadVillagerController = best_target["data"]
				_interact_prompt_label.text = "[E] Talk to %s  •  %s" % [rw_d.villager_name, rw_d.villager_title]


func _unhandled_input(event : InputEvent):
	if event is InputEventKey:
		var kev : InputEventKey = event as InputEventKey
		if kev.pressed and not kev.echo and kev.keycode == KEY_E:
			if not _active_interact_target.is_empty():
				interact_with_target(_active_interact_target)


func interact_with_target(target : Dictionary) -> String:
	var p_pos : Vector3 = _player_ref.global_position if (_player_ref != null and is_instance_valid(_player_ref)) else Vector3.INF
	if target.get("kind", "") == "stall":
		return trigger_stall_villager_dialogue(target["data"])
	elif target.get("kind", "") == "road":
		var rw : RoadVillagerController = target["data"] as RoadVillagerController
		if rw != null:
			return rw.trigger_talk_interaction(p_pos)
	return ""


func trigger_stall_villager_dialogue(stall_dict : Dictionary, duration_sec : float = 6.5) -> String:
	var v : ClayCharacterAnimator = stall_dict.get("villager", null) as ClayCharacterAnimator
	var lines : Array = stall_dict.get("dialogue_lines", [])
	if v == null or lines.is_empty():
		return ""
	var cursor : int = int(stall_dict.get("dialogue_cursor", 0))
	var text : String = str(lines[cursor % lines.size()])
	stall_dict["dialogue_cursor"] = (cursor + 1) % lines.size()
	v.play_shopkeeper_react(false)
	v.show_speech_bubble(
		str(stall_dict["vendor_name"]),
		text,
		duration_sec
	)
	return text


func _spawn_stall_villager_and_counter(
	building_node : Node3D,
	stall_id : String,
	stall_title : String,
	villager_role : String,
	vendor_name : String,
	local_stand_pos : Vector3,
	local_yaw_rad : float,
	local_interact_pos : Vector3,
	interact_box_size : Vector3,
	seed_offset : int,
	skin_idx : int,
	shirt_idx : int,
	pants_idx : int,
	dialogue_lines : Array[String]
):
	var villager : ClayCharacterAnimator = create_clay_character(
		villager_role, "MarketVillager_" + stall_id, seed_offset, skin_idx, shirt_idx, pants_idx
	)
	if villager == null:
		return

	add_child(villager)
	var world_pos : Vector3 = building_node.to_global(local_stand_pos)
	var world_yaw : float = building_node.global_rotation.y + local_yaw_rad
	villager.global_position = world_pos
	villager.enable_market_shopkeeper_mode(world_yaw)

	var interact_area : Area3D = Area3D.new()
	interact_area.name = "CounterInteract_" + stall_id
	interact_area.add_to_group("haat_npc_stall")
	interact_area.collision_layer = 4
	interact_area.collision_mask = 1
	interact_area.set_meta("stall_id", stall_id)
	interact_area.set_meta("stall_title", stall_title)
	interact_area.set_meta("vendor_name", vendor_name)
	interact_area.set_meta("is_bought_out", false)
	interact_area.set_meta("chanda_collected_cycle", 0)
	interact_area.set_meta("villager_node", villager)

	var shape_node : CollisionShape3D = CollisionShape3D.new()
	var box : BoxShape3D = BoxShape3D.new()
	box.size = interact_box_size
	shape_node.shape = box
	interact_area.add_child(shape_node)
	add_child(interact_area)
	interact_area.global_position = building_node.to_global(local_interact_pos)
	interact_area.global_rotation.y = building_node.global_rotation.y

	spawned_stalls.append({
		"stall_id": stall_id,
		"stall_title": stall_title,
		"vendor_name": vendor_name,
		"villager": villager,
		"interact_area": interact_area,
		"building": building_node,
		"dialogue_lines": dialogue_lines,
		"dialogue_cursor": 0,
	})


func _attach_stall_barricade(building_node : Node3D, body_name : String, boxes : Array):
	if building_node.get_node_or_null(body_name) != null:
		return
	var barricade : StaticBody3D = StaticBody3D.new()
	barricade.name = body_name
	barricade.add_to_group("stall_barricade")
	building_node.add_child(barricade)
	for b in boxes:
		var cs : CollisionShape3D = CollisionShape3D.new()
		cs.name = b[0]
		var shape : BoxShape3D = BoxShape3D.new()
		shape.size = b[1]
		cs.shape = shape
		cs.position = b[2]
		barricade.add_child(cs)


func _get_barricade_rail_material() -> StandardMaterial3D:
	if _barricade_rail_mat != null:
		return _barricade_rail_mat
	_barricade_rail_mat = StandardMaterial3D.new()
	_barricade_rail_mat.albedo_color = Color(0.56, 0.43, 0.26, 1.0)
	_barricade_rail_mat.roughness = 0.88
	_barricade_rail_mat.metallic = 0.0
	var wood_tex_path : String = "res://textures/buildings/village_tea_stall/b17_sal_timber_albedo.png"
	if ResourceLoader.exists(wood_tex_path):
		_barricade_rail_mat.albedo_texture = load(wood_tex_path) as Texture2D
		_barricade_rail_mat.albedo_color = Color(0.86, 0.80, 0.72, 1.0)
	return _barricade_rail_mat


# ==============================================================================
# UNIVERSAL B22B THANA LOCKUP JAIL ARREST PIPELINE (ALL ROLES: BUILDER, CHAIRMAN,
# WHOLESALER, REPORTER — 4 SAFE MULTI-PRISONER CELL SLOTS WITH ZERO BAR CLIPPING!)
# ==============================================================================
func get_thana_jail_cell_tp_pose(slot_index : int = 0) -> Dictionary:
	var root_scene : Node = get_parent()
	if root_scene == null:
		return {}
	var jail_node : Node3D = root_scene.find_child("ThanaLockupJail_B22B", true, false) as Node3D
	if jail_node == null:
		return {}
	# 4 well-spaced interior cell slots in front of the Chouki bench & safely behind the iron bars!
	var cell_slots : Array[Vector3] = [
		Vector3( 0.42, 0.32, -0.74),  # Slot 0: Center-right
		Vector3(-0.42, 0.32, -0.74),  # Slot 1: Center-left
		Vector3( 1.24, 0.32, -0.74),  # Slot 2: Far right
		Vector3(-1.24, 0.32, -0.74),  # Slot 3: Far left
	]
	var local_slot : Vector3 = cell_slots[posmod(slot_index, cell_slots.size())]
	return {
		"position": jail_node.to_global(local_slot),
		"yaw": jail_node.global_rotation.y,
	}


# One-call universal Police Taser arrest pipeline usable on ANY corrupt player character!
func arrest_character_to_jail(
	suspect : ClayCharacterAnimator,
	slot_index : int = 0,
	on_jailed_and_stood : Callable = Callable(),
	fall_speed : float = 1.55,
	getup_speed : float = 1.45
):
	if suspect == null:
		return
	var tp_pose : Dictionary = get_thana_jail_cell_tp_pose(slot_index)
	if tp_pose.is_empty():
		return
	suspect.play_tased_ragdoll_fall(func():
		if not is_instance_valid(suspect):
			return
		suspect.global_position = tp_pose["position"]
		suspect.global_rotation.y = tp_pose["yaw"]
		suspect.play_ragdoll_reverse_getup(on_jailed_and_stood, getup_speed)
	, fall_speed)


func _attach_visual_barricade_rails(building_node : Node3D, group_name : String, rails : Array):
	if building_node.get_node_or_null(group_name) != null:
		return
	var holder : Node3D = Node3D.new()
	holder.name = group_name
	building_node.add_child(holder)
	var mat : StandardMaterial3D = _get_barricade_rail_material()
	for i in range(rails.size()):
		var mi : MeshInstance3D = MeshInstance3D.new()
		mi.name = "Rail_%d" % i
		var bm : BoxMesh = BoxMesh.new()
		bm.size = rails[i][1]
		mi.mesh = bm
		mi.material_override = mat
		mi.position = rails[i][0]
		holder.add_child(mi)
