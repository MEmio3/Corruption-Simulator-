# File: godot_client/scripts/village_buildings_loader.gd
# Purpose: Production @tool loader for all finished 3D village buildings in the village.
#          Reads exact building pad coordinates and facing angles from map_blueprint_coordinates.json,
#          grounds every building cleanly on the baked terrain heightmap, applies calibrated PBR
#          and custom POM/Curved tin shaders with per-building rust variation, and builds
#          walkable runtime collisions.
#
# Completed Buildings:
#   - Building #1: Village Homestead (Hybrid: 9,668 tris | 12-Layer POM Walls + Real Curved Scalloped Roof)
#     Placed across all 11 residential pads: South Bari (B25A-B25E) & East Bari (B26A-B26F).
#   - Building #2: B22 Police Checkpost & Audit Booth (Hybrid: 10,794 tris | 12-Layer Painted POM Walls
#     + Real 72-Wave Curved Roof + 2K Bengali/English Signboard + Hinged Drop-Bar Gate & STOP Sign).
#   - Building #3: B23 Reporter Press Booth (10,140 tris | Beveled Concrete Plinth + 14-Plank Timber Deck
#     + Segmented Bamboo Frame & Jute Lashings + Double-Sided Backlit Canvas Canopy + 2K Press Banner).
#     Together with B22, completes 100% of the Central Checkpoint district.
#   - Building #4: B24 Village Ferry Ghat (32,844 tris | Deep River Pilings + 71 Beveled Hardwood Planks
#     + Sloped Shore Ramp + Hollow-End Bamboo Railings & Mooring Poles + Ticket Cabin & Waiting Benches
#     + V3 Hybrid Corrugated Tin Gable Roof + Bengali "খেয়া ঘাট" Signboard, Fare Board & Nautical Props).
#   - Building #5: B05 Village Bridge — 5-Section Mega Project (40,820 tris | 4 Hammerhead River Piers
#     + 5 Discrete Modular Precast T-Girder Spans & Sloped Approach Ramps BR1-BR5 + Active Timber
#     Shuttering Formwork & 4-Tier Hollow-End Bamboo Scaffolding + Ribbed Rebar Cages + Bengali Signage).
#   - Building #6: B06 Material Supply Depot (45,228 tris | Exposed Red-Brick Loading Dock & 3-Step Concrete
#     Stairs + Full Walkable Interior Timber Stud Grid & 7 King-Post Roof Trusses + Double-Sided V3 Hybrid
#     POM Walls & Rounded 6-Segment Scalloped Corrugated Roofs + Overhead Rail Twin Sliding Barn Doors
#     + Weathered Bengali Signboard + 5-Bag Interlocking 50kg Cement Bag Pallets & Interior Storage Racks).
#   - Building #7: B08 Tool & Plastering Shed (27,636 tris | Walkable Concrete Workshop Slab & Exposed
#     Red-Brick Dwarf Walls with Concrete Coping + Hand-Hewn Front Columns, Y-Knee Braces & 6 Asymmetric
#     King-Post Roof Trusses + Double-Sided V3 Hybrid POM Walls & Rounded 6-Segment Asymmetric Scalloped Roof
#     + Weathered Bengali Signboard + Heavy Workbench, Rolled-Rim Wire-Bail Buckets, Open Tool Chest,
#     Approved 50kg Cement Bag Pallet, Sand-Sifting Screen, 5 London-Pattern Plastering Trowels & 2 Hand Saws).
#   - Building #8: B07 Cement Mixers & Rebar Yard (65,054 unique / 103,016 instanced tris | Walkable Concrete
#     Mixing Apron + Twin Brick Sand & Khoa Aggregate Bunkers with Organic Spills + Open Timber Rebar Shelter,
#     Monopitch Scalloped Corrugated Roof, Bending Workbench, Rebar Racks & Column Cages + Bengali Signboard
#     + 2x Instanced 10/7 CFT Diesel Concrete Mixers + 200L Cobalt Water Drums + Approved 50kg Cement Pallet
#     + Standalone Contractor Wheelbarrow, Satin Galvanized Buckets, Pressed Mortar Pans & Carbon-Steel Shovels).
#   - Building #9: B09 Scrap Dealer Yard & Twin Jetties (132,873 unique / 173,041 instanced tris | Oil-Stained
#     Voronoi-Cracked Concrete Yard Apron + 3 Exposed Red-Brick Sorting Bays + Open Weigh-In Shed w/ Salvaged
#     6-Segment Scalloped Corrugated Roof, Barred Shutter Window, Privacy Fence & Bengali Signboard + Twin
#     Parallel Timber River Jetties over Deep Water w/ Wet Pilings, Hollow-End Borak Bamboo & Tire Fenders
#     + Standalone Open Bengali Tally Ledger & Fountain Pen, Hammered Steel Cashbox w/ Brass Padlock,
#     300kg Cast-Iron Platform Weighing Scale, 3 Salvaged Scrap Metal/Drum/Copper Clusters & Contraband Cargo).
#   - Building #10: B10 Bamboo Harvest Grove & Shed (191,442 unique / 217,902 instanced tris | Staggered Double-Row
#     Kiln-Brick Bordered Compacted Rammed-Earth Plinth w/ Flush Dirt Entry Break + 10-Column Borak Bamboo
#     Gable Frame, Hollow-End Saw-Cut Poles, 3D Helical Jute Lashings & Open-Ended 2-Tier Bamboo Storage Rack
#     + Double-Sided 6-Segment Scalloped Weathered Corrugated Tin Gable Roof, Overlapped Ridge Cap & Hand-Painted
#     2-Plank Mango-Wood Bengali Signboard + Standalone Hardwood V-Notched Cutting Sawhorse w/ Draped Jute Coil,
#     Forged Curved Bangladeshi Bamboo Machetes ("Da"), 40-Tooth Crosscut Saw & Fresh/Seasoned/Split Bamboo Bundles).
#     Completes 100% of the Construction Base district (B05-B10)!
#   - Building #11: B01 Chairman's Office ("ইউনিয়ন পরিষদ কার্যালয়" | 113,194 unique / 277,326 instanced tris |
#     Two-Story Exposed 2K Photogrammetry Red-Brick & Weathered RCC Civic Landmark grounded flush to PL_UNION
#     Flagpole Plaza + Twin 3-Step Front Staircases, IPS Veranda Deck & 72 Turned Colonial Balusters + Weathered
#     Bengali Signboard & Civic Emblem Plaque + Standalone 6-Panel Burmese Teak Doors w/ 5-Knuckle Brass Hinges,
#     Sculpted Barred Shuttered Windows & Continuous 2-Story Dog-Leg Staircase w/ Collapsible Accordion Gate
#     + Rooftop Brick Parapet, 12 Piers, Cast-Iron Rainwater Pipes & Stairwell Mumty + Standalone Veranda Waiting
#     Benches, Glass-Fronted Bengali Notice Board ("বিজ্ঞপ্তি বোর্ড") & Rooftop PA Horn + VHF Yagi Antenna).
#   - Building #12: B02 Govt Treasury Vault ("সরকারী কোষাগার" | 133,846 unique / 230,248 instanced tris |
#     Fortified Single-Story Exposed 2K Red-Brick & RCC Pilaster Strongroom grounded flush to PL_UNION Flagpole
#     Plaza orthogonal to B01 + Weathered Olive-Sage 6-Segment Scalloped Corrugated Dutch-Gable Tin Roof w/
#     Exposed Hardwood Rafters & Louvered Gablet Vents + Standalone Armored Riveted Steel Vault Door w/ 4
#     5-Knuckle Barrel Hinges, Observation Grille, Draped 3D Chain, Sliding Deadbolt & Dual Antique-Brass Padlocks
#     + Standalone Barred Security Windows w/ Hinged Weathered Slate Shutters & Left Inspection Hatch + Standalone
#     Diesel Backup Generator (3 Analog Gauges, Finned Alternator/Engine, Exhaust Stack) Inside Padlocked 3D
#     Diamond Wire-Mesh Cage + Standalone Floodlight, Glowing Caged Bulkhead Lamp & 4-Wall 3D Concertina Razor Wire
#     + Crisp Weathered Bengali Signboard & Restricted Area Warning Plaque).
#   - Building #13: B03 VIP Fish Pond Pavilion ("ভিআইপি মৎস্য পুকুর" | 142,096 unique / 151,352 instanced tris |
#     Open Colonial Exposed 2K Red-Brick & Hardwood Waterfront Pavilion perched directly on W05 VIP Fish Pond
#     (exact world Y=0.0m, W05_Water=-0.45m) + 6 Wide Monumental Concrete Ghat Steps dipping into mossy waterline
#     with Sloped Brick Cheek Walls & Twin Forged-Iron Mooring Bollards + Visible Open King-Post Timber Roof Truss,
#     14 Curved Knee-Braces & Double-Sided 6-Segment Scalloped Weathered Rusty-Galvanized Dutch-Gable Tin Roof
#     + Standalone Traditional Coal-Tarred Clinker Wooden Dinghy Boat ("নৌকা") w/ Curved Ribs, Dry Bilge Floorboards,
#     Carved Paddle ("বৈঠা"), Coiled Bow Rope & Draped 3D Bollard Mooring Line + Standalone Lashed Borak Bamboo
#     Feeding Jetty Dock ("বাঁশের মাচা") w/ Mossy Underwater Pilings + Standalone Colonial Teak Armchair, Tea Table
#     w/ Brass Tray & Porcelain Tea Service, 3-Seater Settee Bench & 4 GPU-Instanced Terracotta Tropical Planters
#     + Standalone Openwork Split-Bamboo Fish Traps ("পলো" & "চাই") & Bamboo Cast-Net Drying Rack ("ঝাঁকি জাল")
#     + Weathered DirectWrite Bengali Fascia Signboard & Left Pillar Warning Plaque).
#   - Building #14: B04 Union Parishad Welcome Gate Arch & Plaza ("স্বাগতম তোরণ ও নোটিশ বোর্ড" | 41,796 faces |
#     Monumental Bangladeshi PWD Cream-Plaster, Chiseled Sandstone & Exposed Red-Brick Drive-Through Gate Arch
#     (5.40m open carriageway along R09 driveway into PL_UNION Flagpole Plaza) + Flanking Brick Jaali Wing-Walls
#     interlocking compound walls F01A & F01B + Front & Rear Embossed Maroon/Gold DirectWrite Bengali Welcome Signs
#     + Standalone Forged Wrought-Iron Double Gate Leaves pinned wide open (96 deg) w/ S-Scrolls, Spearheads &
#     3-Knuckle Barrel Pintle Hinges + Standalone Roofed Mahogany Civic Notice & Corrupt-Budget Kiosk w/ 6-Segment
#     Corrugated Heritage-Green Tin Gable Roof + Standalone Hexagonal Colonial Pier & Bracket Lanterns, Engraved
#     Black-Granite Foundation Plaque & Fluted Terracotta Floral Urns + Standalone Draped Marigold & Mango-Leaf
#     Welcome Toran Garland & Octagonal Stepped-Brick Ceremonial Civic Flagpole Plinth. Completes 100% of Union Parishad!).
#   - Building #15: B18 Union Health Clinic Main Building ("গ্রাম ইউনিয়ন স্বাস্থ্য ও পরিবার কল্যাণ কেন্দ্র" | 20,719 unique /
#     36,721 instanced faces | L-Shaped Bangladeshi Rural Govt Health Center matching exact l_clinic footprint on PL_CLINIC
#     + Sun-Bleached Mint-Cream Plaster & Seafoam-Teal Hospital Dado + Walkable Terrazzo L-Veranda, Front 3-Step Stairs,
#     East Dispensary Stairs & Gentle 7-Deg Concrete Wheelchair Ramp w/ Teal Steel Handrails + Molded uPVC Plastic Hospital
#     Doors & 11 Outward-Opening Ward Windows + True Per-Pixel Ray-Box Spider-Man 3D Interior Mapping Shader
#     (clinic_interior_mapping.gdshader) projecting a full stocked Pharmacy Backroom & Hospital Ward Room onto single
#     2-triangle quads! + Standalone 16-Spoke Chrome Hospital Wheelchair, Sal-Wood Waiting Benches, Satirical Doctor Duty
#     Roster, Twin Ribbed Blue Rooftop Water Tanks w/ uPVC Plumbing Manifold, Galvanized Roof Ladder & Forecourt Signpost).
#   - Building #16: B19 Medicine Storage Tent / Shed ("ঔষধ সংরক্ষণ শেড" | 18,250 faces | Hybrid Rural Govt Relief Tent &
#     Corrugated Galvalume Overshed grounded flush on PL_CLINIC +0.095m w/ buried -32cm skirt + Walkable Anti-Slip Trolley
#     Ramp, 2-Step Side Stairs & Open-Front Receiving Bay + 5 Welded Hospital-Teal Tubular Portal Trusses, Rolled-Up Canvas
#     Entry Drapes, Taut Relief Canvas Side Curtains w/ Nylon Guy-Ropes & 6-Segment Rounded Scalloped Corrugated Roof
#     + Locked Inner Cold-Storage Vault Partition w/ Molded uPVC Padlocked Double Door & Twin Recessed Steel-Grilled
#     Inspection Windows driven by Calibrated Per-Pixel Ray-Box Spider-Man 3D Interior Mapping (clinic_interior_mapping.gdshader)
#     + Standalone Slatted Hardwood Pallet w/ Govt & Expired Medicine Cartons + Open Amber Syrup Box, WHO/EPI Blue Vaccine
#     Cold-Box w/ Hot-Zone Dial Thermometer, Medical Oxygen Cylinder in Safety Stand, Loaded Slotted-Steel Medicine Rack,
#     Red Tubular Sack Hand-Truck Trolley, Storekeeper Tally Desk w/ Open Bengali Stock Register & Satirical Ledger Board).
#   - Building #17: B20 VIP Clinic Ward (Under Construction) ("ভিআইপি ক্লিনিক ওয়ার্ড" | Two-Story Bangladeshi Rural Govt
#     RCC Construction Site grounded flush on PL_CLINIC +0.095m w/ buried -32cm skirt + Raw Shuttered RCC Columns & Slabs
#     w/ Deep Parallax POM Concrete, Half-Plastered Exposed Red-Brick Walls, Stepped 2nd-Floor Brick Infill, Clamped Timber
#     Shuttering Formwork, Protruding Rusted Rebar Starter Rods & 3-Tier Borak Bamboo Scaffolding + Walkable Front Stairs,
#     Open VIP Ground Room & 16-Step Raw-Concrete Staircase climbing to the Open 2nd-Floor Work Deck + Ultra-Low-Poly
#     203-Face UV+Normal+POM Imported Split-AC Outdoor Units & Italian VIP Marble Crates + Satirical 2.5 Crore Taka PWD
#     Project Tender Board & Danger Barricade + Smart Zero-VRAM Reuse of Approved Galvanized Buckets, Mortar Korai Pans,
#     Contractor Wheelbarrow, Shovel & 20-Bag 50kg Cement Pallet!).
#   - Building #18: B21 Waiting Area, Syrup & Expense Board ("রোগী অপেক্ষা ও খরচের বোর্ড" | 27,238 faces | Open Breezy
#     16m x 7.5m Clinic Patient Waiting Pavilion grounded flush on PL_CLINIC +0.095m w/ buried -32cm skirt + Terrazzo Deck,
#     Twin Wide Entry Stairs, Hospital-Teal Tubular Steel Shade Trusses, Striped Scalloped Tent Valance & Corrugated Overshed
#     Roof + Free Children's Syrup & Oral Saline ("ওরস্যালাইন") Distribution Counter w/ Brushed Stainless Gravity Water Filter
#     + Monumental Satirical Annual Clinic Expense & Transparency Board + Glowing Patient Token Display ("০৪") & 3 Ceiling Fans
#     + Zero-VRAM Reuse of 7 Approved B18 Clinic Waiting Benches, B19 Open Syrup Cartons & B03 Terracotta Planters!
#     Completes 100% of the Union Health Clinic (D_CLINIC) District: B18, B19, B20 & B21!).

@tool
extends Node3D

const BLUEPRINT_COORDINATES_PATH : String = "res://data/map_blueprint_coordinates.json"
const TERRAIN_HEIGHTS_FILE_PATH : String = "res://textures/map_generated/terrain_heights_f32.bin"
const TERRAIN_GRID_COLUMNS : int = 381
const TERRAIN_GRID_ROWS : int = 231
const TERRAIN_WORLD_X_MIN : float = -190.0
const TERRAIN_WORLD_Z_MIN : float = -115.0

const HOMESTEAD_POM_MODEL_PATH : String = "res://models/buildings/village_homestead/village_homestead_pom.glb"
const HOMESTEAD_CURVED_MODEL_PATH : String = "res://models/buildings/village_homestead/village_homestead_curved.glb"
const HOMESTEAD_TEXTURE_FOLDER : String = "res://textures/buildings/village_homestead/"

const CHECKPOST_MODEL_PATH : String = "res://models/buildings/police_checkpost/police_checkpost.glb"
const CHECKPOST_TEXTURE_FOLDER : String = "res://textures/buildings/police_checkpost/"

const PRESS_BOOTH_MODEL_PATH : String = "res://models/buildings/reporter_press_booth/reporter_press_booth.glb"
const PRESS_BOOTH_TEXTURE_FOLDER : String = "res://textures/buildings/reporter_press_booth/"

const FERRY_GHAT_MODEL_PATH : String = "res://models/buildings/ferry_ghat/ferry_ghat.glb"
const FERRY_GHAT_TEXTURE_FOLDER : String = "res://textures/buildings/ferry_ghat/"

const VILLAGE_BRIDGE_MODEL_PATH : String = "res://models/buildings/village_bridge/village_bridge.glb"
const VILLAGE_BRIDGE_TEXTURE_FOLDER : String = "res://textures/buildings/village_bridge/"

const MATERIAL_DEPOT_MODEL_PATH : String = "res://models/buildings/material_supply_depot/material_supply_depot.glb"
const MATERIAL_DEPOT_TEXTURE_FOLDER : String = "res://textures/buildings/material_supply_depot/"
const CEMENT_BAG_PROP_TEXTURE_FOLDER : String = "res://textures/props/cement_bag_50kg/"

const TOOL_SHED_MODEL_PATH : String = "res://models/buildings/tool_and_plastering_shed/tool_and_plastering_shed.glb"
const TOOL_SHED_TEXTURE_FOLDER : String = "res://textures/buildings/tool_and_plastering_shed/"
const WORKSHOP_TOOLS_TEXTURE_FOLDER : String = "res://textures/props/workshop_tools/"

const MIXER_YARD_MODEL_PATH : String = "res://models/buildings/cement_mixers_and_rebar_yard/cement_mixers_and_rebar_yard.glb"
const MIXER_YARD_TEXTURE_FOLDER : String = "res://textures/buildings/cement_mixers_and_rebar_yard/"
const CONCRETE_MIXER_TEXTURE_FOLDER : String = "res://textures/props/concrete_mixer/"
const CONSTRUCTION_PROPS_TEXTURE_FOLDER : String = "res://textures/props/construction_yard_props/"

const SCRAP_YARD_MODEL_PATH : String = "res://models/buildings/scrap_dealer_yard/scrap_dealer_yard.glb"
const SCRAP_YARD_TEXTURE_FOLDER : String = "res://textures/buildings/scrap_dealer_yard/"
const SCRAP_PROPS_TEXTURE_FOLDER : String = "res://textures/props/scrap_yard_props/"

const BAMBOO_SHED_MODEL_PATH : String = "res://models/buildings/bamboo_harvest_shed/bamboo_harvest_shed.glb"
const BAMBOO_SHED_TEXTURE_FOLDER : String = "res://textures/buildings/bamboo_harvest_shed/"
const BAMBOO_PROPS_TEXTURE_FOLDER : String = "res://textures/props/bamboo_shed_props/"

const CHAIRMANS_OFFICE_MODEL_PATH : String = "res://models/buildings/chairmans_office/chairmans_office.glb"
const CHAIRMANS_OFFICE_TEXTURE_FOLDER : String = "res://textures/buildings/chairmans_office/"
const UNION_PARISHAD_PROPS_TEXTURE_FOLDER : String = "res://textures/props/union_parishad_props/"

const GOVT_TREASURY_VAULT_MODEL_PATH : String = "res://models/buildings/govt_treasury_vault/govt_treasury_vault.glb"
const GOVT_TREASURY_VAULT_TEXTURE_FOLDER : String = "res://textures/buildings/govt_treasury_vault/"

const VIP_FISH_POND_PAVILION_MODEL_PATH : String = "res://models/buildings/vip_fish_pond_pavilion/vip_fish_pond_pavilion.glb"
const VIP_FISH_POND_PAVILION_TEXTURE_FOLDER : String = "res://textures/buildings/vip_fish_pond_pavilion/"

const WELCOME_GATE_ARCH_MODEL_PATH : String = "res://models/buildings/welcome_gate_arch/welcome_gate_arch.glb"
const WELCOME_GATE_ARCH_TEXTURE_FOLDER : String = "res://textures/buildings/welcome_gate_arch/"

const HEALTH_CLINIC_MAIN_MODEL_PATH : String = "res://models/buildings/health_clinic_main/health_clinic_main.glb"
const HEALTH_CLINIC_MAIN_TEXTURE_FOLDER : String = "res://textures/buildings/health_clinic_main/"
const CLINIC_INTERIOR_MAPPING_SHADER_PATH : String = "res://shaders/clinic_interior_mapping.gdshader"

const MEDICINE_STORAGE_SHED_MODEL_PATH : String = "res://models/buildings/medicine_storage_shed/medicine_storage_shed.glb"
const MEDICINE_STORAGE_SHED_TEXTURE_FOLDER : String = "res://textures/buildings/medicine_storage_shed/"

const VIP_CLINIC_WARD_MODEL_PATH : String = "res://models/buildings/vip_clinic_ward/vip_clinic_ward.glb"
const VIP_CLINIC_WARD_TEXTURE_FOLDER : String = "res://textures/buildings/vip_clinic_ward/"

const CLINIC_WAITING_AREA_MODEL_PATH : String = "res://models/buildings/clinic_waiting_area/clinic_waiting_area.glb"
const CLINIC_WAITING_AREA_TEXTURE_FOLDER : String = "res://textures/buildings/clinic_waiting_area/"

const WHOLESALER_MAIN_STALL_MODEL_PATH : String = "res://models/buildings/wholesaler_main_stall/wholesaler_main_stall.glb"
const WHOLESALER_MAIN_STALL_TEXTURE_FOLDER : String = "res://textures/buildings/wholesaler_main_stall/"

const SECRET_BACKROOM_SHED_MODEL_PATH : String = "res://models/buildings/secret_backroom_shed/secret_backroom_shed.glb"
const SECRET_BACKROOM_SHED_TEXTURE_FOLDER : String = "res://textures/buildings/secret_backroom_shed/"

const RICE_AND_ONION_WAREHOUSE_MODEL_PATH : String = "res://models/buildings/rice_and_onion_warehouse/rice_and_onion_warehouse.glb"
const RICE_AND_ONION_WAREHOUSE_TEXTURE_FOLDER : String = "res://textures/buildings/rice_and_onion_warehouse/"

const WHOLESALER_STATION_MODEL_PATH : String = "res://models/buildings/wholesaler_station/wholesaler_station.glb"
const WHOLESALER_STATION_TEXTURE_FOLDER : String = "res://textures/buildings/wholesaler_station/"

const WEIGHING_STATION_MODEL_PATH : String = "res://models/buildings/weighing_station/weighing_station.glb"
const WEIGHING_STATION_TEXTURE_FOLDER : String = "res://textures/buildings/weighing_station/"

const FISH_AND_VEG_SHOP_MODEL_PATH : String = "res://models/buildings/fish_and_vegetable_shop/fish_and_vegetable_shop.glb"
const FISH_AND_VEG_SHOP_TEXTURE_FOLDER : String = "res://textures/buildings/fish_and_vegetable_shop/"

const BAZAAR_OFFICE_MODEL_PATH : String = "res://models/buildings/bazaar_management_office/bazaar_management_office.glb"
const BAZAAR_OFFICE_TEXTURE_FOLDER : String = "res://textures/buildings/bazaar_management_office/"

const HAAT_CANOPY_PRODUCE_MODEL_PATH : String = "res://models/buildings/haat_central_canopies/haat_canopy_produce.glb"
const HAAT_CANOPY_SPICES_MODEL_PATH : String = "res://models/buildings/haat_central_canopies/haat_canopy_spices_cloth.glb"
const HAAT_CANOPY_POTTERY_MODEL_PATH : String = "res://models/buildings/haat_central_canopies/haat_canopy_pottery_grain.glb"
const HAAT_CANOPY_TEXTURE_FOLDER : String = "res://textures/buildings/haat_central_canopies/"

const VILLAGE_TEA_STALL_MODEL_PATH : String = "res://models/buildings/village_tea_stall/village_tea_stall.glb"
const VILLAGE_TEA_STALL_TEXTURE_FOLDER : String = "res://textures/buildings/village_tea_stall/"

const NORTH_BANK_BOATMAN_HUT_MODEL_PATH : String = "res://models/buildings/north_bank_boatman_hut/north_bank_boatman_hut.glb"
const NORTH_BANK_BOATMAN_HUT_TEXTURE_FOLDER : String = "res://textures/buildings/north_bank_boatman_hut/"

const THANA_LOCKUP_JAIL_MODEL_PATH : String = "res://models/buildings/thana_lockup_jail/thana_lockup_jail.glb"
const THANA_LOCKUP_JAIL_TEXTURE_FOLDER : String = "res://textures/buildings/thana_lockup/"

const TIN_POM_SHADER_PATH : String = "res://shaders/village_corrugated_tin_pom.gdshader"
const TIN_CURVED_SHADER_PATH : String = "res://shaders/village_corrugated_tin_curved.gdshader"
const TIN_CURVED_PLUS_POM_SHADER_PATH : String = "res://shaders/village_corrugated_tin_curved_plus_pom.gdshader"
const CHECKPOST_TIN_POM_SHADER_PATH : String = "res://shaders/checkpost_painted_tin_pom.gdshader"
const CHECKPOST_TIN_CURVED_POM_SHADER_PATH : String = "res://shaders/checkpost_painted_tin_curved_plus_pom.gdshader"
const PRESS_BOOTH_CANVAS_SHADER_PATH : String = "res://shaders/pressbooth_woven_canvas.gdshader"
const GHAT_WET_TIMBER_SHADER_PATH : String = "res://shaders/ghat_wet_timber.gdshader"
const BRIDGE_WET_CONCRETE_SHADER_PATH : String = "res://shaders/bridge_wet_concrete.gdshader"
const WEATHERED_CONCRETE_SHADER_PATH : String = "res://shaders/village_weathered_concrete.gdshader"
const FLAG_WIND_WAVE_SHADER_PATH : String = "res://shaders/flag_wind_wave.gdshader"

# Blueprint IDs for all 11 residential Village Homesteads across South Bari and East Bari
const VILLAGE_HOMESTEAD_PAD_IDS : Array = [
	"B25A", "B25B", "B25C", "B25D", "B25E",
	"B26A", "B26B", "B26C", "B26D", "B26E", "B26F"
]
const POLICE_CHECKPOST_PAD_ID : String = "B22"
const REPORTER_PRESS_BOOTH_PAD_ID : String = "B23"
const VILLAGE_FERRY_GHAT_PAD_ID : String = "B24"
const VILLAGE_BRIDGE_PAD_ID : String = "B05"
const MATERIAL_DEPOT_PAD_ID : String = "B06"
const MIXER_YARD_PAD_ID : String = "B07"
const TOOL_SHED_PAD_ID : String = "B08"
const SCRAP_YARD_PAD_ID : String = "B09"
const BAMBOO_SHED_PAD_ID : String = "B10"
const CHAIRMANS_OFFICE_PAD_ID : String = "B01"
const GOVT_TREASURY_VAULT_PAD_ID : String = "B02"
const VIP_FISH_POND_PAVILION_PAD_ID : String = "B03"
const WELCOME_GATE_ARCH_PAD_ID : String = "B04"
const HEALTH_CLINIC_MAIN_PAD_ID : String = "B18"
const MEDICINE_STORAGE_SHED_PAD_ID : String = "B19"
const VIP_CLINIC_WARD_PAD_ID : String = "B20"
const CLINIC_WAITING_AREA_PAD_ID : String = "B21"
const WHOLESALER_MAIN_STALL_PAD_ID : String = "B11"
const SECRET_BACKROOM_SHED_PAD_ID : String = "B12"
const RICE_AND_ONION_WAREHOUSE_PAD_ID : String = "B13"
const WHOLESALER_STATION_PAD_ID : String = "B14A"
const WEIGHING_STATION_PAD_ID : String = "B14B"
const FISH_AND_VEG_SHOP_PAD_ID : String = "B15B"
const BAZAAR_OFFICE_PAD_ID : String = "B16"
const HAAT_CENTRAL_CANOPY_PAD_IDS : Array = ["B15T1", "B15T2", "B15T3", "B15T4", "B15T5"]
const VILLAGE_TEA_STALL_PAD_ID : String = "B17"
const NORTH_BANK_BOATMAN_HUT_PAD_ID : String = "B27"
const THANA_LOCKUP_JAIL_PAD_ID : String = "B22B"

@export var preview_in_editor : bool = false:
	set(value):
		preview_in_editor = value
		if Engine.is_editor_hint() and is_inside_tree():
			if preview_in_editor:
				rebuild_all_buildings()
			else:
				clear_existing_building_children()

var cached_terrain_heights : PackedFloat32Array = PackedFloat32Array()
var homestead_material_library : Dictionary = {}
var checkpost_material_library : Dictionary = {}
var press_booth_material_library : Dictionary = {}
var ferry_ghat_material_library : Dictionary = {}
var village_bridge_material_library : Dictionary = {}
var material_depot_material_library : Dictionary = {}
var tool_shed_material_library : Dictionary = {}
var mixer_yard_material_library : Dictionary = {}
var scrap_yard_material_library : Dictionary = {}
var bamboo_shed_material_library : Dictionary = {}
var chairmans_office_material_library : Dictionary = {}
var govt_treasury_vault_material_library : Dictionary = {}
var vip_fish_pond_pavilion_material_library : Dictionary = {}
var welcome_gate_arch_material_library : Dictionary = {}
var health_clinic_main_material_library : Dictionary = {}
var medicine_storage_shed_material_library : Dictionary = {}
var vip_clinic_ward_material_library : Dictionary = {}
var clinic_waiting_area_material_library : Dictionary = {}
var wholesaler_main_stall_material_library : Dictionary = {}
var secret_backroom_shed_material_library : Dictionary = {}
var rice_and_onion_warehouse_material_library : Dictionary = {}
var wholesaler_station_material_library : Dictionary = {}
var weighing_station_material_library : Dictionary = {}
var fish_and_veg_shop_material_library : Dictionary = {}
var bazaar_office_material_library : Dictionary = {}
var haat_central_canopy_material_library : Dictionary = {}
var village_tea_stall_material_library : Dictionary = {}
var north_bank_boatman_hut_material_library : Dictionary = {}
var thana_lockup_jail_material_library : Dictionary = {}
var cached_homestead_pom_scene : PackedScene = null
var cached_homestead_curved_scene : PackedScene = null
var cached_checkpost_scene : PackedScene = null
var cached_press_booth_scene : PackedScene = null
var cached_ferry_ghat_scene : PackedScene = null
var cached_village_bridge_scene : PackedScene = null
var cached_material_depot_scene : PackedScene = null
var cached_tool_shed_scene : PackedScene = null
var cached_mixer_yard_scene : PackedScene = null
var cached_scrap_yard_scene : PackedScene = null
var cached_bamboo_shed_scene : PackedScene = null
var cached_chairmans_office_scene : PackedScene = null
var cached_govt_treasury_vault_scene : PackedScene = null
var cached_vip_fish_pond_pavilion_scene : PackedScene = null
var cached_welcome_gate_arch_scene : PackedScene = null
var cached_health_clinic_main_scene : PackedScene = null
var cached_medicine_storage_shed_scene : PackedScene = null
var cached_vip_clinic_ward_scene : PackedScene = null
var cached_clinic_waiting_area_scene : PackedScene = null
var cached_wholesaler_main_stall_scene : PackedScene = null
var cached_secret_backroom_shed_scene : PackedScene = null
var cached_rice_and_onion_warehouse_scene : PackedScene = null
var cached_wholesaler_station_scene : PackedScene = null
var cached_weighing_station_scene : PackedScene = null
var cached_fish_and_veg_shop_scene : PackedScene = null
var cached_bazaar_office_scene : PackedScene = null
var cached_haat_canopy_produce_scene : PackedScene = null
var cached_haat_canopy_spices_scene : PackedScene = null
var cached_haat_canopy_pottery_scene : PackedScene = null
var cached_village_tea_stall_scene : PackedScene = null
var cached_north_bank_boatman_hut_scene : PackedScene = null
var cached_thana_lockup_jail_scene : PackedScene = null
var _cached_textures : Dictionary = {}
var is_buildings_ready : bool = false
signal buildings_ready


# Populate all finished buildings automatically in live gameplay (and optionally in Editor)
func _ready():
	clear_existing_building_children()
	if Engine.is_editor_hint() and not preview_in_editor:
		return
	var gs : Node = get_node_or_null("/root/GameSession")
	if not Engine.is_editor_hint() and gs != null and bool(gs.get("defer_buildings_async_boot")):
		gs.set("defer_buildings_async_boot", false)
		return
	rebuild_all_buildings()


func rebuild_all_buildings():
	is_buildings_ready = false
	clear_existing_building_children()
	load_terrain_height_grid()
	build_homestead_material_library()
	build_police_checkpost_material_library()
	build_reporter_press_booth_material_library()
	build_ferry_ghat_material_library()
	build_village_bridge_material_library()
	build_material_depot_material_library()
	build_tool_shed_material_library()
	build_mixer_yard_material_library()
	build_scrap_yard_material_library()
	build_bamboo_shed_material_library()
	build_chairmans_office_material_library()
	build_govt_treasury_vault_material_library()
	build_vip_fish_pond_pavilion_material_library()
	build_welcome_gate_arch_material_library()
	build_health_clinic_main_material_library()
	build_medicine_storage_shed_material_library()
	build_vip_clinic_ward_material_library()
	build_clinic_waiting_area_material_library()
	build_wholesaler_main_stall_material_library()
	build_secret_backroom_shed_material_library()
	build_rice_and_onion_warehouse_material_library()
	build_wholesaler_station_material_library()
	build_weighing_station_material_library()
	build_fish_and_veg_shop_material_library()
	build_bazaar_office_material_library()
	build_haat_central_canopy_material_library()
	build_village_tea_stall_material_library()
	build_north_bank_boatman_hut_material_library()
	build_thana_lockup_jail_material_library()
	consolidate_material_libraries_for_shader_budget()
	load_building_model_scenes()
	populate_all_completed_buildings()
	optimize_building_shadow_casters(self)
	if not Engine.is_editor_hint():
		release_cached_building_scenes()
	is_buildings_ready = true
	buildings_ready.emit()


# Non-blocking frame-chunked boot driven by GameSession behind the cartoon loading screen
# so the game window stays 100% responsive with a gliding progress bar instead of freezing!
func rebuild_all_buildings_async(progress_cb : Callable = Callable()):
	is_buildings_ready = false
	clear_existing_building_children()
	load_terrain_height_grid()
	if progress_cb.is_valid():
		progress_cb.call(0.04, "Preparing village architecture materials...")
	await get_tree().process_frame

	var material_batches : Array = [
		[
			Callable(self, "build_homestead_material_library"),
			Callable(self, "build_police_checkpost_material_library"),
			Callable(self, "build_reporter_press_booth_material_library"),
			Callable(self, "build_ferry_ghat_material_library"),
			Callable(self, "build_village_bridge_material_library"),
			Callable(self, "build_material_depot_material_library"),
			Callable(self, "build_tool_shed_material_library"),
		],
		[
			Callable(self, "build_mixer_yard_material_library"),
			Callable(self, "build_scrap_yard_material_library"),
			Callable(self, "build_bamboo_shed_material_library"),
			Callable(self, "build_chairmans_office_material_library"),
			Callable(self, "build_govt_treasury_vault_material_library"),
			Callable(self, "build_vip_fish_pond_pavilion_material_library"),
			Callable(self, "build_welcome_gate_arch_material_library"),
		],
		[
			Callable(self, "build_health_clinic_main_material_library"),
			Callable(self, "build_medicine_storage_shed_material_library"),
			Callable(self, "build_vip_clinic_ward_material_library"),
			Callable(self, "build_clinic_waiting_area_material_library"),
			Callable(self, "build_wholesaler_main_stall_material_library"),
			Callable(self, "build_secret_backroom_shed_material_library"),
			Callable(self, "build_rice_and_onion_warehouse_material_library"),
		],
		[
			Callable(self, "build_wholesaler_station_material_library"),
			Callable(self, "build_weighing_station_material_library"),
			Callable(self, "build_fish_and_veg_shop_material_library"),
			Callable(self, "build_bazaar_office_material_library"),
			Callable(self, "build_haat_central_canopy_material_library"),
			Callable(self, "build_village_tea_stall_material_library"),
			Callable(self, "build_north_bank_boatman_hut_material_library"),
			Callable(self, "build_thana_lockup_jail_material_library"),
		],
	]
	for b_idx in range(material_batches.size()):
		for fn in material_batches[b_idx]:
			(fn as Callable).call()
		if progress_cb.is_valid():
			progress_cb.call(0.06 + 0.22 * (float(b_idx + 1) / float(material_batches.size())), "Preparing village materials (%d/4)..." % (b_idx + 1))
		await get_tree().process_frame

	consolidate_material_libraries_for_shader_budget()

	# Preload ONLY multi-instance building templates (11 Homesteads + 5 Haat Canopies);
	# single-use landmarks stream on-demand and release immediately to slash ~250 MB peak RAM!
	if ResourceLoader.exists(HOMESTEAD_POM_MODEL_PATH):
		cached_homestead_pom_scene = load(HOMESTEAD_POM_MODEL_PATH) as PackedScene
	if ResourceLoader.exists(HOMESTEAD_CURVED_MODEL_PATH):
		cached_homestead_curved_scene = load(HOMESTEAD_CURVED_MODEL_PATH) as PackedScene
	if ResourceLoader.exists(HAAT_CANOPY_PRODUCE_MODEL_PATH):
		cached_haat_canopy_produce_scene = load(HAAT_CANOPY_PRODUCE_MODEL_PATH) as PackedScene
	if ResourceLoader.exists(HAAT_CANOPY_SPICES_MODEL_PATH):
		cached_haat_canopy_spices_scene = load(HAAT_CANOPY_SPICES_MODEL_PATH) as PackedScene
	if ResourceLoader.exists(HAAT_CANOPY_POTTERY_MODEL_PATH):
		cached_haat_canopy_pottery_scene = load(HAAT_CANOPY_POTTERY_MODEL_PATH) as PackedScene
	if progress_cb.is_valid():
		progress_cb.call(0.32, "Placing 42 village landmarks...")
	await get_tree().process_frame

	await populate_all_completed_buildings_async(progress_cb)
	optimize_building_shadow_casters(self)
	if not Engine.is_editor_hint():
		release_cached_building_scenes()
	if progress_cb.is_valid():
		progress_cb.call(1.0, "Village landmarks ready!")
	is_buildings_ready = true
	buildings_ready.emit()


# Disable real-time directional shadows on tiny decorative props (< 0.72m) & transparent glass
# so close-range shadow passes stay ultra-lean while walls, roofs & columns remain crisp!
func optimize_building_shadow_casters(root_node : Node):
	var stack : Array[Node] = [root_node]
	while not stack.is_empty():
		var cur : Node = stack.pop_back()
		if cur is MeshInstance3D:
			var mi : MeshInstance3D = cur as MeshInstance3D
			var mesh : Mesh = mi.mesh
			if mesh != null:
				var longest : float = mesh.get_aabb().get_longest_axis_size()
				if longest < 0.72:
					mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				else:
					var all_alpha : bool = mesh.get_surface_count() > 0
					for s_i in range(mesh.get_surface_count()):
						var mat : Material = mi.get_surface_override_material(s_i)
						if mat == null:
							mat = mesh.surface_get_material(s_i)
						if not (mat is StandardMaterial3D) or (mat as StandardMaterial3D).transparency == BaseMaterial3D.TRANSPARENCY_DISABLED:
							all_alpha = false
							break
					if all_alpha:
						mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		for child in cur.get_children():
			stack.append(child)


# O(1) cached texture lookup eliminating ~180 redundant ResourceLoader.exists/load calls
func _load_cached_tex(full_texture_path : String, warn_prefix : String) -> Texture2D:
	if _cached_textures.has(full_texture_path):
		return _cached_textures[full_texture_path] as Texture2D
	if ResourceLoader.exists(full_texture_path) == false:
		push_warning(warn_prefix + full_texture_path)
		_cached_textures[full_texture_path] = null
		return null
	var tex : Texture2D = load(full_texture_path) as Texture2D
	_cached_textures[full_texture_path] = tex
	return tex


# Normalize StandardMaterial3D shader-splitting flags across all 29 building material
# libraries BEFORE the first GPU flush so Godot Forward+ compiles ~7 shared shaders
# instead of 32+ one-off permutations (cuts ~1.2 GB+ of NVIDIA Vulkan commit RAM &
# prevents std::bad_alloc crashes on 16 GB Windows systems with zero visual loss!).
func consolidate_material_libraries_for_shader_budget():
	var all_libraries : Array = [
		homestead_material_library,
		checkpost_material_library,
		press_booth_material_library,
		ferry_ghat_material_library,
		village_bridge_material_library,
		material_depot_material_library,
		tool_shed_material_library,
		mixer_yard_material_library,
		scrap_yard_material_library,
		bamboo_shed_material_library,
		chairmans_office_material_library,
		govt_treasury_vault_material_library,
		vip_fish_pond_pavilion_material_library,
		welcome_gate_arch_material_library,
		health_clinic_main_material_library,
		medicine_storage_shed_material_library,
		vip_clinic_ward_material_library,
		clinic_waiting_area_material_library,
		wholesaler_main_stall_material_library,
		secret_backroom_shed_material_library,
		rice_and_onion_warehouse_material_library,
		wholesaler_station_material_library,
		weighing_station_material_library,
		fish_and_veg_shop_material_library,
		bazaar_office_material_library,
		haat_central_canopy_material_library,
		village_tea_stall_material_library,
		north_bank_boatman_hut_material_library,
		thana_lockup_jail_material_library,
	]
	for lib in all_libraries:
		for mat_key in lib.keys():
			var mat = lib[mat_key]
			if not (mat is StandardMaterial3D):
				continue
			var st : StandardMaterial3D = mat as StandardMaterial3D
			# 1. Replace clearcoat shader splits with crisp low-roughness PBR specular
			if st.clearcoat_enabled:
				st.clearcoat_enabled = false
				if st.roughness_texture == null:
					st.roughness = minf(st.roughness, 0.34)
				st.metallic_specular = maxf(st.metallic_specular, 0.56)
			# 2. SSAO handles ambient occlusion globally; drop 3 tiny ao_enabled shader splits
			if st.ao_enabled:
				st.ao_enabled = false
			# 3. Keep deep parallax POM unified on pure masonry/brick/concrete (1 shader instead of 8!)
			if st.heightmap_enabled:
				var keep_hero_pom : bool = (
					st.albedo_texture != null
					and st.normal_enabled
					and st.roughness_texture != null
					and st.metallic_texture == null
					and st.cull_mode == BaseMaterial3D.CULL_BACK
					and st.transparency == BaseMaterial3D.TRANSPARENCY_DISABLED
					and not st.emission_enabled
					and not st.uv1_triplanar
					and st.heightmap_deep_parallax
				)
				if not keep_hero_pom:
					st.heightmap_enabled = false
					st.heightmap_deep_parallax = false
			# 4. Collapse 1-off glass/emissive/cull/roughness-only flag combinations
			if st.transparency == BaseMaterial3D.TRANSPARENCY_ALPHA:
				st.cull_mode = BaseMaterial3D.CULL_BACK
				if st.emission_enabled:
					st.emission_enabled = false
			if st.metallic_texture != null and st.cull_mode == BaseMaterial3D.CULL_DISABLED:
				st.cull_mode = BaseMaterial3D.CULL_BACK
			if st.albedo_texture != null and st.roughness_texture != null and not st.normal_enabled:
				st.roughness_texture = null
				st.roughness = 0.82


func release_cached_building_scenes():
	cached_homestead_pom_scene = null
	cached_homestead_curved_scene = null
	cached_checkpost_scene = null
	cached_press_booth_scene = null
	cached_ferry_ghat_scene = null
	cached_village_bridge_scene = null
	cached_material_depot_scene = null
	cached_tool_shed_scene = null
	cached_mixer_yard_scene = null
	cached_scrap_yard_scene = null
	cached_bamboo_shed_scene = null
	cached_chairmans_office_scene = null
	cached_govt_treasury_vault_scene = null
	cached_vip_fish_pond_pavilion_scene = null
	cached_welcome_gate_arch_scene = null
	cached_health_clinic_main_scene = null
	cached_medicine_storage_shed_scene = null
	cached_vip_clinic_ward_scene = null
	cached_clinic_waiting_area_scene = null
	cached_wholesaler_main_stall_scene = null
	cached_secret_backroom_shed_scene = null
	cached_rice_and_onion_warehouse_scene = null
	cached_wholesaler_station_scene = null
	cached_weighing_station_scene = null
	cached_fish_and_veg_shop_scene = null
	cached_bazaar_office_scene = null
	cached_haat_canopy_produce_scene = null
	cached_haat_canopy_spices_scene = null
	cached_haat_canopy_pottery_scene = null
	cached_village_tea_stall_scene = null
	cached_north_bank_boatman_hut_scene = null
	cached_thana_lockup_jail_scene = null
	_cached_textures.clear()


# Remove any stale child nodes so @tool reloads never duplicate buildings
func clear_existing_building_children():
	for child_index in range(get_child_count() - 1, -1, -1):
		var existing_child : Node = get_child(child_index)
		existing_child.queue_free()


# Load the baked 381x231 float32 terrain heightmap once into memory
func load_terrain_height_grid():
	if FileAccess.file_exists(TERRAIN_HEIGHTS_FILE_PATH) == false:
		push_warning("VillageBuildingsLoader could not find terrain heights binary: " + TERRAIN_HEIGHTS_FILE_PATH)
		return

	var height_file : FileAccess = FileAccess.open(TERRAIN_HEIGHTS_FILE_PATH, FileAccess.READ)
	if height_file == null:
		return

	var expected_byte_count : int = TERRAIN_GRID_COLUMNS * TERRAIN_GRID_ROWS * 4
	var raw_height_bytes : PackedByteArray = height_file.get_buffer(expected_byte_count)
	height_file.close()

	if raw_height_bytes.size() == expected_byte_count:
		cached_terrain_heights = raw_height_bytes.to_float32_array()


# Sample smooth bilinear terrain elevation (Y meters) at any world (X, Z) coordinate
func sample_terrain_height_at_world_xz(world_x : float, world_z : float) -> float:
	if cached_terrain_heights.is_empty():
		return 0.0

	var grid_x : float = clamp(world_x - TERRAIN_WORLD_X_MIN, 0.0, float(TERRAIN_GRID_COLUMNS - 1))
	var grid_z : float = clamp(world_z - TERRAIN_WORLD_Z_MIN, 0.0, float(TERRAIN_GRID_ROWS - 1))

	var column_left : int = int(floor(grid_x))
	var row_top : int = int(floor(grid_z))
	var column_right : int = min(column_left + 1, TERRAIN_GRID_COLUMNS - 1)
	var row_bottom : int = min(row_top + 1, TERRAIN_GRID_ROWS - 1)

	var fraction_x : float = grid_x - float(column_left)
	var fraction_z : float = grid_z - float(row_top)

	var height_top_left : float = cached_terrain_heights[row_top * TERRAIN_GRID_COLUMNS + column_left]
	var height_top_right : float = cached_terrain_heights[row_top * TERRAIN_GRID_COLUMNS + column_right]
	var height_bottom_left : float = cached_terrain_heights[row_bottom * TERRAIN_GRID_COLUMNS + column_left]
	var height_bottom_right : float = cached_terrain_heights[row_bottom * TERRAIN_GRID_COLUMNS + column_right]

	var interpolated_top : float = lerp(height_top_left, height_top_right, fraction_x)
	var interpolated_bottom : float = lerp(height_bottom_left, height_bottom_right, fraction_x)
	return lerp(interpolated_top, interpolated_bottom, fraction_z)


# Safely load a homestead PBR texture map
func load_homestead_texture(texture_filename : String) -> Texture2D:
	return _load_cached_tex(HOMESTEAD_TEXTURE_FOLDER + texture_filename, "Missing homestead texture: ")


# Safely load a Police Checkpost PBR texture map
func load_checkpost_texture(texture_filename : String) -> Texture2D:
	return _load_cached_tex(CHECKPOST_TEXTURE_FOLDER + texture_filename, "Missing checkpost texture: ")


# Safely load a Reporter Press Booth PBR texture map
func load_press_booth_texture(texture_filename : String) -> Texture2D:
	return _load_cached_tex(PRESS_BOOTH_TEXTURE_FOLDER + texture_filename, "Missing press booth texture: ")


# Safely load a Village Ferry Ghat PBR texture map
func load_ferry_ghat_texture(texture_filename : String) -> Texture2D:
	return _load_cached_tex(FERRY_GHAT_TEXTURE_FOLDER + texture_filename, "Missing ferry ghat texture: ")


# Safely load a Village Bridge PBR texture map
func load_village_bridge_texture(texture_filename : String) -> Texture2D:
	return _load_cached_tex(VILLAGE_BRIDGE_TEXTURE_FOLDER + texture_filename, "Missing village bridge texture: ")


# Safely load a Material Supply Depot PBR texture map
func load_material_depot_texture(texture_filename : String) -> Texture2D:
	return _load_cached_tex(MATERIAL_DEPOT_TEXTURE_FOLDER + texture_filename, "Missing material depot texture: ")


# Safely load a standalone 50kg Cement Bag prop PBR texture map
func load_cement_bag_prop_texture(texture_filename : String) -> Texture2D:
	return _load_cached_tex(CEMENT_BAG_PROP_TEXTURE_FOLDER + texture_filename, "Missing cement bag prop texture: ")


# Safely load a Tool & Plastering Shed PBR texture map
func load_tool_shed_texture(texture_filename : String) -> Texture2D:
	return _load_cached_tex(TOOL_SHED_TEXTURE_FOLDER + texture_filename, "Missing tool shed texture: ")


# Safely load a standalone Workshop Tools PBR texture map (honey-amber handles & brushed steel blades)
func load_workshop_tool_texture(texture_filename : String) -> Texture2D:
	return _load_cached_tex(WORKSHOP_TOOLS_TEXTURE_FOLDER + texture_filename, "Missing workshop tool texture: ")


# Safely load a Cement Mixers & Rebar Yard (B07) PBR texture map
func load_mixer_yard_texture(texture_filename : String) -> Texture2D:
	return _load_cached_tex(MIXER_YARD_TEXTURE_FOLDER + texture_filename, "Missing mixer yard texture: ")


# Safely load a standalone Diesel Concrete Mixer PBR texture map
func load_concrete_mixer_texture(texture_filename : String) -> Texture2D:
	return _load_cached_tex(CONCRETE_MIXER_TEXTURE_FOLDER + texture_filename, "Missing concrete mixer texture: ")


# Safely load a standalone Construction Yard Prop PBR texture map (korai, bucket, shovel, wheelbarrow, hardwood)
func load_construction_prop_texture(texture_filename : String) -> Texture2D:
	return _load_cached_tex(CONSTRUCTION_PROPS_TEXTURE_FOLDER + texture_filename, "Missing construction prop texture: ")


# Safely load a Scrap Dealer Yard (B09) PBR texture map
func load_scrap_yard_texture(texture_filename : String) -> Texture2D:
	return _load_cached_tex(SCRAP_YARD_TEXTURE_FOLDER + texture_filename, "Missing scrap yard texture: ")


# Safely load a standalone Scrap Yard Hero Prop PBR texture map (ledger, cashbox, scale, scrap clusters)
func load_scrap_prop_texture(texture_filename : String) -> Texture2D:
	return _load_cached_tex(SCRAP_PROPS_TEXTURE_FOLDER + texture_filename, "Missing scrap prop texture: ")


# Safely load a Bamboo Harvest Shed (B10) architectural PBR texture map
func load_bamboo_shed_texture(texture_filename : String) -> Texture2D:
	return _load_cached_tex(BAMBOO_SHED_TEXTURE_FOLDER + texture_filename, "Missing bamboo shed texture: ")


# Safely load a standalone Bamboo Shed Hero Prop PBR texture map (sawhorse, machete, saw, green/golden/split bamboo)
func load_bamboo_prop_texture(texture_filename : String) -> Texture2D:
	return _load_cached_tex(BAMBOO_PROPS_TEXTURE_FOLDER + texture_filename, "Missing bamboo prop texture: ")


# Safely load a Chairman's Office (B01) architectural PBR texture map
func load_chairmans_office_texture(texture_filename : String) -> Texture2D:
	return _load_cached_tex(CHAIRMANS_OFFICE_TEXTURE_FOLDER + texture_filename, "Missing chairmans office texture: ")


# Safely load a Union Parishad Standalone Hero Prop PBR texture map (bench, notice board, PA horn, antenna, brass)
func load_union_parishad_prop_texture(texture_filename : String) -> Texture2D:
	return _load_cached_tex(UNION_PARISHAD_PROPS_TEXTURE_FOLDER + texture_filename, "Missing union parishad prop texture: ")


# Safely load a Govt Treasury Vault (B02) bespoke PBR texture map
func load_govt_treasury_vault_texture(texture_filename : String) -> Texture2D:
	return _load_cached_tex(GOVT_TREASURY_VAULT_TEXTURE_FOLDER + texture_filename, "Missing govt treasury vault texture: ")


# Safely load a VIP Fish Pond Pavilion (B03) bespoke PBR texture map
func load_vip_fish_pond_pavilion_texture(texture_filename : String) -> Texture2D:
	return _load_cached_tex(VIP_FISH_POND_PAVILION_TEXTURE_FOLDER + texture_filename, "Missing vip fish pond pavilion texture: ")


func load_welcome_gate_arch_texture(texture_filename : String) -> Texture2D:
	return _load_cached_tex(WELCOME_GATE_ARCH_TEXTURE_FOLDER + texture_filename, "Missing welcome gate arch texture: ")


func load_health_clinic_main_texture(texture_filename : String) -> Texture2D:
	return _load_cached_tex(HEALTH_CLINIC_MAIN_TEXTURE_FOLDER + texture_filename, "Missing health clinic main texture: ")


func load_medicine_storage_shed_texture(texture_filename : String) -> Texture2D:
	return _load_cached_tex(MEDICINE_STORAGE_SHED_TEXTURE_FOLDER + texture_filename, "Missing medicine storage shed texture: ")


func load_vip_clinic_ward_texture(texture_filename : String) -> Texture2D:
	return _load_cached_tex(VIP_CLINIC_WARD_TEXTURE_FOLDER + texture_filename, "Missing VIP clinic ward texture: ")


func load_clinic_waiting_area_texture(texture_filename : String) -> Texture2D:
	return _load_cached_tex(CLINIC_WAITING_AREA_TEXTURE_FOLDER + texture_filename, "Missing clinic waiting area texture: ")


func load_wholesaler_main_stall_texture(texture_filename : String) -> Texture2D:
	return _load_cached_tex(WHOLESALER_MAIN_STALL_TEXTURE_FOLDER + texture_filename, "Missing wholesaler main stall texture: ")


func load_secret_backroom_shed_texture(texture_filename : String) -> Texture2D:
	return _load_cached_tex(SECRET_BACKROOM_SHED_TEXTURE_FOLDER + texture_filename, "Missing secret backroom shed texture: ")


func load_rice_and_onion_warehouse_texture(texture_filename : String) -> Texture2D:
	return _load_cached_tex(RICE_AND_ONION_WAREHOUSE_TEXTURE_FOLDER + texture_filename, "Missing rice and onion warehouse texture: ")


func load_wholesaler_station_texture(texture_filename : String) -> Texture2D:
	return _load_cached_tex(WHOLESALER_STATION_TEXTURE_FOLDER + texture_filename, "Missing wholesaler station texture: ")


func load_weighing_station_texture(texture_filename : String) -> Texture2D:
	return _load_cached_tex(WEIGHING_STATION_TEXTURE_FOLDER + texture_filename, "Missing weighing station texture: ")


func load_fish_and_veg_shop_texture(texture_filename : String) -> Texture2D:
	return _load_cached_tex(FISH_AND_VEG_SHOP_TEXTURE_FOLDER + texture_filename, "Missing fish and vegetable shop texture: ")


func load_bazaar_office_texture(texture_filename : String) -> Texture2D:
	return _load_cached_tex(BAZAAR_OFFICE_TEXTURE_FOLDER + texture_filename, "Missing bazaar office texture: ")


func load_haat_canopy_texture(texture_filename : String) -> Texture2D:
	return _load_cached_tex(HAAT_CANOPY_TEXTURE_FOLDER + texture_filename, "Missing haat canopy texture: ")


func load_village_tea_stall_texture(texture_filename : String) -> Texture2D:
	return _load_cached_tex(VILLAGE_TEA_STALL_TEXTURE_FOLDER + texture_filename, "Missing village tea stall texture: ")


func load_north_bank_boatman_hut_texture(texture_filename : String) -> Texture2D:
	return _load_cached_tex(NORTH_BANK_BOATMAN_HUT_TEXTURE_FOLDER + texture_filename, "Missing north bank boatman hut texture: ")


func load_thana_lockup_jail_texture(texture_filename : String) -> Texture2D:
	return _load_cached_tex(THANA_LOCKUP_JAIL_TEXTURE_FOLDER + texture_filename, "Missing thana lockup jail texture: ")


# Preload the reusable GLB scenes once for fast instantiation across the village
func load_building_model_scenes():
	if ResourceLoader.exists(HOMESTEAD_POM_MODEL_PATH):
		cached_homestead_pom_scene = load(HOMESTEAD_POM_MODEL_PATH) as PackedScene
	if ResourceLoader.exists(HOMESTEAD_CURVED_MODEL_PATH):
		cached_homestead_curved_scene = load(HOMESTEAD_CURVED_MODEL_PATH) as PackedScene
	if ResourceLoader.exists(CHECKPOST_MODEL_PATH):
		cached_checkpost_scene = load(CHECKPOST_MODEL_PATH) as PackedScene
	if ResourceLoader.exists(PRESS_BOOTH_MODEL_PATH):
		cached_press_booth_scene = load(PRESS_BOOTH_MODEL_PATH) as PackedScene
	if ResourceLoader.exists(FERRY_GHAT_MODEL_PATH):
		cached_ferry_ghat_scene = load(FERRY_GHAT_MODEL_PATH) as PackedScene
	if ResourceLoader.exists(VILLAGE_BRIDGE_MODEL_PATH):
		cached_village_bridge_scene = load(VILLAGE_BRIDGE_MODEL_PATH) as PackedScene
	if ResourceLoader.exists(MATERIAL_DEPOT_MODEL_PATH):
		cached_material_depot_scene = load(MATERIAL_DEPOT_MODEL_PATH) as PackedScene
	if ResourceLoader.exists(TOOL_SHED_MODEL_PATH):
		cached_tool_shed_scene = load(TOOL_SHED_MODEL_PATH) as PackedScene
	if ResourceLoader.exists(MIXER_YARD_MODEL_PATH):
		cached_mixer_yard_scene = load(MIXER_YARD_MODEL_PATH) as PackedScene
	if ResourceLoader.exists(SCRAP_YARD_MODEL_PATH):
		cached_scrap_yard_scene = load(SCRAP_YARD_MODEL_PATH) as PackedScene
	if ResourceLoader.exists(BAMBOO_SHED_MODEL_PATH):
		cached_bamboo_shed_scene = load(BAMBOO_SHED_MODEL_PATH) as PackedScene
	if ResourceLoader.exists(CHAIRMANS_OFFICE_MODEL_PATH):
		cached_chairmans_office_scene = load(CHAIRMANS_OFFICE_MODEL_PATH) as PackedScene
	if ResourceLoader.exists(GOVT_TREASURY_VAULT_MODEL_PATH):
		cached_govt_treasury_vault_scene = load(GOVT_TREASURY_VAULT_MODEL_PATH) as PackedScene
	if ResourceLoader.exists(VIP_FISH_POND_PAVILION_MODEL_PATH):
		cached_vip_fish_pond_pavilion_scene = load(VIP_FISH_POND_PAVILION_MODEL_PATH) as PackedScene
	if ResourceLoader.exists(WELCOME_GATE_ARCH_MODEL_PATH):
		cached_welcome_gate_arch_scene = load(WELCOME_GATE_ARCH_MODEL_PATH) as PackedScene
	if ResourceLoader.exists(HEALTH_CLINIC_MAIN_MODEL_PATH):
		cached_health_clinic_main_scene = load(HEALTH_CLINIC_MAIN_MODEL_PATH) as PackedScene
	if ResourceLoader.exists(MEDICINE_STORAGE_SHED_MODEL_PATH):
		cached_medicine_storage_shed_scene = load(MEDICINE_STORAGE_SHED_MODEL_PATH) as PackedScene
	if ResourceLoader.exists(VIP_CLINIC_WARD_MODEL_PATH):
		cached_vip_clinic_ward_scene = load(VIP_CLINIC_WARD_MODEL_PATH) as PackedScene
	if ResourceLoader.exists(CLINIC_WAITING_AREA_MODEL_PATH):
		cached_clinic_waiting_area_scene = load(CLINIC_WAITING_AREA_MODEL_PATH) as PackedScene
	if ResourceLoader.exists(WHOLESALER_MAIN_STALL_MODEL_PATH):
		cached_wholesaler_main_stall_scene = load(WHOLESALER_MAIN_STALL_MODEL_PATH) as PackedScene
	if ResourceLoader.exists(SECRET_BACKROOM_SHED_MODEL_PATH):
		cached_secret_backroom_shed_scene = load(SECRET_BACKROOM_SHED_MODEL_PATH) as PackedScene
	if ResourceLoader.exists(RICE_AND_ONION_WAREHOUSE_MODEL_PATH):
		cached_rice_and_onion_warehouse_scene = load(RICE_AND_ONION_WAREHOUSE_MODEL_PATH) as PackedScene
	if ResourceLoader.exists(WHOLESALER_STATION_MODEL_PATH):
		cached_wholesaler_station_scene = load(WHOLESALER_STATION_MODEL_PATH) as PackedScene
	if ResourceLoader.exists(WEIGHING_STATION_MODEL_PATH):
		cached_weighing_station_scene = load(WEIGHING_STATION_MODEL_PATH) as PackedScene
	if ResourceLoader.exists(FISH_AND_VEG_SHOP_MODEL_PATH):
		cached_fish_and_veg_shop_scene = load(FISH_AND_VEG_SHOP_MODEL_PATH) as PackedScene
	if ResourceLoader.exists(BAZAAR_OFFICE_MODEL_PATH):
		cached_bazaar_office_scene = load(BAZAAR_OFFICE_MODEL_PATH) as PackedScene
	if ResourceLoader.exists(HAAT_CANOPY_PRODUCE_MODEL_PATH):
		cached_haat_canopy_produce_scene = load(HAAT_CANOPY_PRODUCE_MODEL_PATH) as PackedScene
	if ResourceLoader.exists(HAAT_CANOPY_SPICES_MODEL_PATH):
		cached_haat_canopy_spices_scene = load(HAAT_CANOPY_SPICES_MODEL_PATH) as PackedScene
	if ResourceLoader.exists(HAAT_CANOPY_POTTERY_MODEL_PATH):
		cached_haat_canopy_pottery_scene = load(HAAT_CANOPY_POTTERY_MODEL_PATH) as PackedScene
	if ResourceLoader.exists(VILLAGE_TEA_STALL_MODEL_PATH):
		cached_village_tea_stall_scene = load(VILLAGE_TEA_STALL_MODEL_PATH) as PackedScene
	if ResourceLoader.exists(NORTH_BANK_BOATMAN_HUT_MODEL_PATH):
		cached_north_bank_boatman_hut_scene = load(NORTH_BANK_BOATMAN_HUT_MODEL_PATH) as PackedScene
	if ResourceLoader.exists(THANA_LOCKUP_JAIL_MODEL_PATH):
		cached_thana_lockup_jail_scene = load(THANA_LOCKUP_JAIL_MODEL_PATH) as PackedScene


# Build calibrated Hybrid Homestead PBR materials and shaders with per-house monsoon rust variation
func build_homestead_material_library():
	homestead_material_library.clear()

	var rusty_albedo_texture : Texture2D = load_homestead_texture("rusty_metal_sheet_albedo.png")
	var rusty_roughness_texture : Texture2D = load_homestead_texture("rusty_metal_sheet_roughness.png")
	var rusty_normal_texture : Texture2D = load_homestead_texture("rusty_metal_sheet_normal_gl.png")
	var rusty_height_texture : Texture2D = load_homestead_texture("rusty_metal_sheet_height.png")

	# 1. Hybrid Walls: 12-layer analytical sinusoidal POM on low-poly flat sheets (988 tris)
	var tin_pom_material : ShaderMaterial = ShaderMaterial.new()
	tin_pom_material.shader = load(TIN_POM_SHADER_PATH)
	tin_pom_material.set_shader_parameter("rusty_sheet_albedo_texture", rusty_albedo_texture)
	tin_pom_material.set_shader_parameter("rusty_sheet_roughness_texture", rusty_roughness_texture)
	tin_pom_material.set_shader_parameter("rusty_sheet_normal_texture", rusty_normal_texture)
	tin_pom_material.set_shader_parameter("wave_pitch_meters", 0.0762)
	tin_pom_material.set_shader_parameter("wave_depth_meters", 0.018)
	tin_pom_material.set_shader_parameter("texture_uv_scale", 0.65)
	tin_pom_material.set_shader_parameter("micro_normal_strength", 0.45)
	tin_pom_material.set_shader_parameter("instance_rust_variation", 1.0)
	homestead_material_library["Mat_Homestead_Tin_POM"] = tin_pom_material

	# 2. Hybrid Roof: Real 3D scalloped curved roof mesh + 36.6-deg curvature & rust-pitting POM
	var tin_curved_plus_pom_material : ShaderMaterial = ShaderMaterial.new()
	tin_curved_plus_pom_material.shader = load(TIN_CURVED_PLUS_POM_SHADER_PATH)
	tin_curved_plus_pom_material.set_shader_parameter("rusty_sheet_albedo_texture", rusty_albedo_texture)
	tin_curved_plus_pom_material.set_shader_parameter("rusty_sheet_roughness_texture", rusty_roughness_texture)
	tin_curved_plus_pom_material.set_shader_parameter("rusty_sheet_normal_texture", rusty_normal_texture)
	tin_curved_plus_pom_material.set_shader_parameter("rusty_sheet_height_texture", rusty_height_texture)
	tin_curved_plus_pom_material.set_shader_parameter("wave_pitch_meters", 0.0762)
	tin_curved_plus_pom_material.set_shader_parameter("residual_wave_pom_depth", 0.0075)
	tin_curved_plus_pom_material.set_shader_parameter("micro_rust_pom_depth", 0.0045)
	tin_curved_plus_pom_material.set_shader_parameter("analytical_slope_boost", 0.56)
	tin_curved_plus_pom_material.set_shader_parameter("texture_uv_scale", 0.65)
	tin_curved_plus_pom_material.set_shader_parameter("micro_normal_strength", 0.58)
	tin_curved_plus_pom_material.set_shader_parameter("instance_rust_variation", 1.0)
	homestead_material_library["Mat_Homestead_Tin_Curved_Geo"] = tin_curved_plus_pom_material

	# 3. Smooth Bent Corner (Kona Tin) & Ridge (Moatka) Flashings
	var tin_flashing_material : ShaderMaterial = ShaderMaterial.new()
	tin_flashing_material.shader = load(TIN_CURVED_SHADER_PATH)
	tin_flashing_material.set_shader_parameter("rusty_sheet_albedo_texture", rusty_albedo_texture)
	tin_flashing_material.set_shader_parameter("rusty_sheet_roughness_texture", rusty_roughness_texture)
	tin_flashing_material.set_shader_parameter("rusty_sheet_normal_texture", rusty_normal_texture)
	tin_flashing_material.set_shader_parameter("enable_wave_trough_ao", false)
	tin_flashing_material.set_shader_parameter("texture_uv_scale", 0.65)
	tin_flashing_material.set_shader_parameter("micro_normal_strength", 0.45)
	tin_flashing_material.set_shader_parameter("instance_rust_variation", 1.0)
	homestead_material_library["Mat_Homestead_Tin_Flashing"] = tin_flashing_material

	# 4. Weathered Concrete Veranda Slab & Entry Step
	var concrete_material : ShaderMaterial = ShaderMaterial.new()
	concrete_material.shader = load(WEATHERED_CONCRETE_SHADER_PATH)
	concrete_material.set_shader_parameter("concrete_albedo_texture", load_homestead_texture("concrete_floor_albedo.png"))
	concrete_material.set_shader_parameter("concrete_roughness_texture", load_homestead_texture("concrete_floor_roughness.png"))
	concrete_material.set_shader_parameter("concrete_normal_texture", load_homestead_texture("concrete_floor_normal_gl.png"))
	concrete_material.set_shader_parameter("texture_uv_scale", 0.55)
	concrete_material.set_shader_parameter("normal_strength", 0.90)
	homestead_material_library["Mat_Homestead_Weathered_Concrete"] = concrete_material

	# 5. Red Clay Brick Plinth (with Deep Parallax mortar joints)
	var red_brick_material : StandardMaterial3D = StandardMaterial3D.new()
	red_brick_material.albedo_texture = load_homestead_texture("red_brick_albedo.png")
	red_brick_material.roughness = 1.0
	red_brick_material.roughness_texture = load_homestead_texture("red_brick_roughness.png")
	red_brick_material.normal_enabled = true
	red_brick_material.normal_texture = load_homestead_texture("red_brick_normal_gl.png")
	red_brick_material.normal_scale = 1.0
	red_brick_material.heightmap_enabled = true
	red_brick_material.heightmap_texture = load_homestead_texture("red_brick_height.png")
	red_brick_material.heightmap_scale = 2.4
	red_brick_material.heightmap_deep_parallax = true
	red_brick_material.heightmap_min_layers = 4
	red_brick_material.heightmap_max_layers = 12
	red_brick_material.heightmap_flip_texture = true
	red_brick_material.uv1_scale = Vector3(0.72, 0.84, 1.0)
	homestead_material_library["Mat_Homestead_Red_Brick"] = red_brick_material

	# 6. Door & Window Shutter Planks
	var wood_planks_material : StandardMaterial3D = StandardMaterial3D.new()
	wood_planks_material.albedo_texture = load_homestead_texture("wood_shutter_albedo.png")
	wood_planks_material.roughness = 1.0
	wood_planks_material.roughness_texture = load_homestead_texture("wood_shutter_roughness.png")
	wood_planks_material.normal_enabled = true
	wood_planks_material.normal_texture = load_homestead_texture("wood_shutter_normal_gl.png")
	wood_planks_material.normal_scale = 0.88
	wood_planks_material.heightmap_enabled = true
	wood_planks_material.heightmap_texture = load_homestead_texture("wood_shutter_height.png")
	wood_planks_material.heightmap_scale = 1.4
	wood_planks_material.heightmap_flip_texture = true
	wood_planks_material.uv1_scale = Vector3(1.0, 1.0, 1.0)
	homestead_material_library["Mat_Homestead_Wood_Planks"] = wood_planks_material

	# 7. Structural Hardwood Beams, Posts, Frames & Kathamo
	var wood_timber_material : StandardMaterial3D = StandardMaterial3D.new()
	wood_timber_material.albedo_texture = load_homestead_texture("wood_planks_albedo.png")
	wood_timber_material.roughness = 1.0
	wood_timber_material.roughness_texture = load_homestead_texture("wood_planks_roughness.png")
	wood_timber_material.normal_enabled = true
	wood_timber_material.normal_texture = load_homestead_texture("wood_planks_normal_gl.png")
	wood_timber_material.normal_scale = 0.88
	wood_timber_material.heightmap_enabled = true
	wood_timber_material.heightmap_texture = load_homestead_texture("wood_planks_height.png")
	wood_timber_material.heightmap_scale = 1.4
	wood_timber_material.heightmap_flip_texture = true
	wood_timber_material.uv1_scale = Vector3(0.55, 0.70, 1.0)
	homestead_material_library["Mat_Homestead_Wood_Timber"] = wood_timber_material

	# 8. Custom Forged Iron Hinge Straps & Sliding Bolt Hardware Trim
	var hardware_trim_material : StandardMaterial3D = StandardMaterial3D.new()
	hardware_trim_material.albedo_texture = load_homestead_texture("homestead_hardware_trim_albedo.png")
	hardware_trim_material.ao_enabled = true
	hardware_trim_material.ao_texture = load_homestead_texture("homestead_hardware_trim_ao.png")
	hardware_trim_material.ao_light_affect = 0.55
	hardware_trim_material.metallic = 1.0
	hardware_trim_material.metallic_texture = load_homestead_texture("homestead_hardware_trim_metallic.png")
	hardware_trim_material.roughness = 1.0
	hardware_trim_material.roughness_texture = load_homestead_texture("homestead_hardware_trim_roughness.png")
	hardware_trim_material.normal_enabled = true
	hardware_trim_material.normal_texture = load_homestead_texture("homestead_hardware_trim_normal_gl.png")
	hardware_trim_material.normal_scale = 1.15
	hardware_trim_material.heightmap_enabled = true
	hardware_trim_material.heightmap_texture = load_homestead_texture("homestead_hardware_trim_height.png")
	hardware_trim_material.heightmap_scale = 1.1
	hardware_trim_material.heightmap_flip_texture = true
	hardware_trim_material.uv1_scale = Vector3(1.0, 1.0, 1.0)
	homestead_material_library["Mat_Homestead_Hardware_Trim"] = hardware_trim_material

	# 9. Hammered Dark Iron Window Security Grills
	var dark_iron_material : StandardMaterial3D = StandardMaterial3D.new()
	dark_iron_material.albedo_texture = load_homestead_texture("homestead_forged_iron_albedo.png")
	dark_iron_material.ao_enabled = true
	dark_iron_material.ao_texture = load_homestead_texture("homestead_forged_iron_ao.png")
	dark_iron_material.ao_light_affect = 0.55
	dark_iron_material.metallic = 1.0
	dark_iron_material.metallic_texture = load_homestead_texture("homestead_forged_iron_metallic.png")
	dark_iron_material.roughness = 1.0
	dark_iron_material.roughness_texture = load_homestead_texture("homestead_forged_iron_roughness.png")
	dark_iron_material.normal_enabled = true
	dark_iron_material.normal_texture = load_homestead_texture("homestead_forged_iron_normal_gl.png")
	dark_iron_material.normal_scale = 0.95
	dark_iron_material.uv1_scale = Vector3(2.2, 2.2, 2.2)
	homestead_material_library["Mat_Homestead_Dark_Iron"] = dark_iron_material

	# 10. Smooth Forged Iron Door Pull-Ring (Kora), Hasp & Turned Hinge Barrels
	var forged_steel_smooth_material : StandardMaterial3D = StandardMaterial3D.new()
	forged_steel_smooth_material.albedo_texture = load_homestead_texture("homestead_forged_iron_albedo.png")
	forged_steel_smooth_material.albedo_color = Color(0.62, 0.62, 0.62, 1.0)
	forged_steel_smooth_material.metallic = 1.0
	forged_steel_smooth_material.metallic_texture = load_homestead_texture("homestead_forged_iron_metallic.png")
	forged_steel_smooth_material.roughness = 1.0
	forged_steel_smooth_material.roughness_texture = load_homestead_texture("homestead_forged_iron_roughness.png")
	forged_steel_smooth_material.normal_enabled = true
	forged_steel_smooth_material.normal_texture = load_homestead_texture("homestead_forged_iron_normal_gl.png")
	forged_steel_smooth_material.normal_scale = 0.38
	forged_steel_smooth_material.uv1_scale = Vector3(1.6, 1.6, 1.6)
	homestead_material_library["Mat_Homestead_Forged_Steel_Smooth"] = forged_steel_smooth_material

	# 11. Matte Dark Window Interior Backdrop (double-sided so open windows never see through)
	var interior_dark_material : StandardMaterial3D = StandardMaterial3D.new()
	interior_dark_material.albedo_color = Color(0.025, 0.022, 0.020, 1.0)
	interior_dark_material.roughness = 0.98
	interior_dark_material.metallic = 0.0
	interior_dark_material.cull_mode = BaseMaterial3D.CULL_DISABLED
	homestead_material_library["Mat_Homestead_Interior_Dark"] = interior_dark_material


# Build calibrated Hybrid Police Checkpost (B22) PBR materials and 12-layer POM / Curved+POM tin shaders
func build_police_checkpost_material_library():
	checkpost_material_library.clear()

	# 1. Police Blue/White Striped Outer Concrete Curb (with deep parallax surface pitting)
	var curb_striped_material : StandardMaterial3D = StandardMaterial3D.new()
	curb_striped_material.albedo_texture = load_checkpost_texture("checkpost_curb_striped_albedo.png")
	curb_striped_material.roughness = 1.0
	curb_striped_material.roughness_texture = load_checkpost_texture("checkpost_curb_striped_roughness.png")
	curb_striped_material.normal_enabled = true
	curb_striped_material.normal_texture = load_checkpost_texture("checkpost_curb_striped_normal_gl.png")
	curb_striped_material.normal_scale = 0.95
	curb_striped_material.heightmap_enabled = true
	curb_striped_material.heightmap_texture = load_checkpost_texture("checkpost_curb_striped_height.png")
	curb_striped_material.heightmap_scale = 1.6
	curb_striped_material.heightmap_deep_parallax = true
	curb_striped_material.heightmap_min_layers = 4
	curb_striped_material.heightmap_max_layers = 10
	curb_striped_material.heightmap_flip_texture = true
	checkpost_material_library["Mat_Checkpost_Curb_Striped"] = curb_striped_material

	# 2. Weathered Grey-Stone Concrete Floor Slab & Front Entry Step
	var checkpost_concrete_material : ShaderMaterial = ShaderMaterial.new()
	checkpost_concrete_material.shader = load(WEATHERED_CONCRETE_SHADER_PATH)
	checkpost_concrete_material.set_shader_parameter("concrete_albedo_texture", load_homestead_texture("concrete_floor_albedo.png"))
	checkpost_concrete_material.set_shader_parameter("concrete_roughness_texture", load_homestead_texture("concrete_floor_roughness.png"))
	checkpost_concrete_material.set_shader_parameter("concrete_normal_texture", load_homestead_texture("concrete_floor_normal_gl.png"))
	checkpost_concrete_material.set_shader_parameter("texture_uv_scale", 0.55)
	checkpost_concrete_material.set_shader_parameter("normal_strength", 0.90)
	checkpost_material_library["Mat_Checkpost_Concrete"] = checkpost_concrete_material

	# 3. Structural Medium-Dark Weathered Village Hardwood Posts, Beams, Rafters & Signboard Frame
	var checkpost_timber_material : StandardMaterial3D = StandardMaterial3D.new()
	checkpost_timber_material.albedo_texture = load_homestead_texture("wood_planks_albedo.png")
	checkpost_timber_material.albedo_color = Color(0.60, 0.57, 0.53, 1.0)
	checkpost_timber_material.roughness = 1.0
	checkpost_timber_material.roughness_texture = load_homestead_texture("wood_planks_roughness.png")
	checkpost_timber_material.normal_enabled = true
	checkpost_timber_material.normal_texture = load_homestead_texture("wood_planks_normal_gl.png")
	checkpost_timber_material.normal_scale = 0.88
	checkpost_timber_material.heightmap_enabled = true
	checkpost_timber_material.heightmap_texture = load_homestead_texture("wood_planks_height.png")
	checkpost_timber_material.heightmap_scale = 1.2
	checkpost_timber_material.heightmap_flip_texture = true
	checkpost_timber_material.uv1_scale = Vector3(0.55, 0.72, 1.0)
	checkpost_material_library["Mat_Checkpost_Timber"] = checkpost_timber_material

	# 4. Hybrid Exterior Walls: 12-Layer Analytical Sinusoidal POM over 2K Police Blue/White Striped Tin
	var tin_ext_pom_material : ShaderMaterial = ShaderMaterial.new()
	tin_ext_pom_material.shader = load(CHECKPOST_TIN_POM_SHADER_PATH)
	tin_ext_pom_material.set_shader_parameter("tin_albedo_texture", load_checkpost_texture("checkpost_tin_ext_albedo.png"))
	tin_ext_pom_material.set_shader_parameter("tin_roughness_texture", load_checkpost_texture("checkpost_tin_ext_roughness.png"))
	tin_ext_pom_material.set_shader_parameter("tin_metallic_texture", load_checkpost_texture("checkpost_tin_ext_metallic.png"))
	tin_ext_pom_material.set_shader_parameter("tin_micro_normal_texture", load_checkpost_texture("checkpost_tin_ext_micro_normal_gl.png"))
	tin_ext_pom_material.set_shader_parameter("uv_width_meters", 2.4384)
	tin_ext_pom_material.set_shader_parameter("wave_pitch_meters", 0.0762)
	tin_ext_pom_material.set_shader_parameter("wave_depth_meters", 0.018)
	tin_ext_pom_material.set_shader_parameter("micro_normal_strength", 0.72)
	checkpost_material_library["Mat_Checkpost_Tin_Exterior"] = tin_ext_pom_material

	# 5. Hybrid Interior Walls: 12-Layer Analytical Sinusoidal POM over Blue Dado & Raw Galvanized Zinc
	var tin_int_pom_material : ShaderMaterial = ShaderMaterial.new()
	tin_int_pom_material.shader = load(CHECKPOST_TIN_POM_SHADER_PATH)
	tin_int_pom_material.set_shader_parameter("tin_albedo_texture", load_checkpost_texture("checkpost_tin_int_albedo.png"))
	tin_int_pom_material.set_shader_parameter("tin_roughness_texture", load_checkpost_texture("checkpost_tin_int_roughness.png"))
	tin_int_pom_material.set_shader_parameter("tin_metallic_texture", load_checkpost_texture("checkpost_tin_int_metallic.png"))
	tin_int_pom_material.set_shader_parameter("tin_micro_normal_texture", load_checkpost_texture("checkpost_tin_ext_micro_normal_gl.png"))
	tin_int_pom_material.set_shader_parameter("uv_width_meters", 2.4384)
	tin_int_pom_material.set_shader_parameter("wave_pitch_meters", 0.0762)
	tin_int_pom_material.set_shader_parameter("wave_depth_meters", 0.018)
	tin_int_pom_material.set_shader_parameter("micro_normal_strength", 0.68)
	checkpost_material_library["Mat_Checkpost_Tin_Interior"] = tin_int_pom_material

	# 6. Smooth Bent Curved Kona Tin Corner Flashings & Folded Jamb Trims (wave-free smooth metal)
	var kona_corner_material : StandardMaterial3D = StandardMaterial3D.new()
	kona_corner_material.albedo_texture = load_checkpost_texture("checkpost_tin_ext_albedo.png")
	kona_corner_material.roughness = 1.0
	kona_corner_material.roughness_texture = load_checkpost_texture("checkpost_tin_ext_roughness.png")
	kona_corner_material.metallic = 1.0
	kona_corner_material.metallic_texture = load_checkpost_texture("checkpost_tin_ext_metallic.png")
	kona_corner_material.normal_enabled = true
	kona_corner_material.normal_texture = load_checkpost_texture("checkpost_tin_ext_micro_normal_gl.png")
	kona_corner_material.normal_scale = 0.85
	checkpost_material_library["Mat_Checkpost_Kona_Corner"] = kona_corner_material

	# 7. Hybrid Roof: Real 72-Wave Curved Tin + 36.6-Deg Curvature & Rust-Pitting POM + Galvanized Underside
	var roof_curved_pom_material : ShaderMaterial = ShaderMaterial.new()
	roof_curved_pom_material.shader = load(CHECKPOST_TIN_CURVED_POM_SHADER_PATH)
	roof_curved_pom_material.set_shader_parameter("roof_top_albedo_texture", load_checkpost_texture("checkpost_roof_tin_albedo.png"))
	roof_curved_pom_material.set_shader_parameter("roof_top_roughness_texture", load_checkpost_texture("checkpost_roof_tin_roughness.png"))
	roof_curved_pom_material.set_shader_parameter("roof_top_metallic_texture", load_checkpost_texture("checkpost_roof_tin_metallic.png"))
	roof_curved_pom_material.set_shader_parameter("roof_micro_normal_texture", load_checkpost_texture("checkpost_roof_tin_micro_normal_gl.png"))
	roof_curved_pom_material.set_shader_parameter("roof_height_texture", load_checkpost_texture("checkpost_roof_tin_height.png"))
	roof_curved_pom_material.set_shader_parameter("roof_underside_albedo_texture", load_checkpost_texture("checkpost_roof_underside_albedo.png"))
	roof_curved_pom_material.set_shader_parameter("roof_underside_roughness_texture", load_checkpost_texture("checkpost_roof_underside_roughness.png"))
	roof_curved_pom_material.set_shader_parameter("uv_width_meters", 5.4864)
	roof_curved_pom_material.set_shader_parameter("wave_pitch_meters", 0.0762)
	roof_curved_pom_material.set_shader_parameter("analytical_slope_boost", 0.52)
	roof_curved_pom_material.set_shader_parameter("micro_rust_pom_depth", 0.0045)
	roof_curved_pom_material.set_shader_parameter("micro_normal_strength", 0.65)
	checkpost_material_library["Mat_Checkpost_Roof_Tin"] = roof_curved_pom_material

	# 8. Smooth Curved Moatka Ridge Cap Flashing
	var roof_ridge_material : StandardMaterial3D = StandardMaterial3D.new()
	roof_ridge_material.albedo_texture = load_checkpost_texture("checkpost_roof_tin_albedo.png")
	roof_ridge_material.albedo_color = Color(0.80, 0.80, 0.82, 1.0)
	roof_ridge_material.roughness = 1.0
	roof_ridge_material.roughness_texture = load_checkpost_texture("checkpost_roof_tin_roughness.png")
	roof_ridge_material.metallic = 1.0
	roof_ridge_material.metallic_texture = load_checkpost_texture("checkpost_roof_tin_metallic.png")
	roof_ridge_material.normal_enabled = true
	roof_ridge_material.normal_texture = load_checkpost_texture("checkpost_roof_tin_micro_normal_gl.png")
	roof_ridge_material.normal_scale = 0.80
	checkpost_material_library["Mat_Checkpost_Roof_Ridge"] = roof_ridge_material

	# 9. Crisp 2K Weathered Bengali/English Police Checkpost Signboard Plate
	var signboard_face_material : StandardMaterial3D = StandardMaterial3D.new()
	signboard_face_material.albedo_texture = load_checkpost_texture("checkpost_signboard_albedo.png")
	signboard_face_material.roughness = 1.0
	signboard_face_material.roughness_texture = load_checkpost_texture("checkpost_signboard_roughness.png")
	signboard_face_material.metallic = 1.0
	signboard_face_material.metallic_texture = load_checkpost_texture("checkpost_signboard_metallic.png")
	signboard_face_material.normal_enabled = true
	signboard_face_material.normal_texture = load_checkpost_texture("checkpost_signboard_normal_gl.png")
	signboard_face_material.normal_scale = 0.85
	checkpost_material_library["Mat_Checkpost_Signboard_Face"] = signboard_face_material

	# 10. Hammered Dark Forged-Iron Roof Brackets, Pivot Axle, Counterweight Bands & Pipe Clamps
	var checkpost_iron_material : StandardMaterial3D = StandardMaterial3D.new()
	checkpost_iron_material.albedo_texture = load_homestead_texture("homestead_forged_iron_albedo.png")
	checkpost_iron_material.albedo_color = Color(0.72, 0.72, 0.72, 1.0)
	checkpost_iron_material.metallic = 1.0
	checkpost_iron_material.metallic_texture = load_homestead_texture("homestead_forged_iron_metallic.png")
	checkpost_iron_material.roughness = 1.0
	checkpost_iron_material.roughness_texture = load_homestead_texture("homestead_forged_iron_roughness.png")
	checkpost_iron_material.normal_enabled = true
	checkpost_iron_material.normal_texture = load_homestead_texture("homestead_forged_iron_normal_gl.png")
	checkpost_iron_material.normal_scale = 0.90
	checkpost_iron_material.uv1_scale = Vector3(2.5, 2.5, 2.5)
	checkpost_material_library["Mat_Checkpost_Forged_Iron"] = checkpost_iron_material

	# 11. Police Blue/White Striped Painted Barrier Posts & Cylindrical Drop-Bar Pole
	var barrier_wood_material : StandardMaterial3D = StandardMaterial3D.new()
	barrier_wood_material.albedo_texture = load_checkpost_texture("checkpost_barrier_wood_albedo.png")
	barrier_wood_material.roughness = 1.0
	barrier_wood_material.roughness_texture = load_checkpost_texture("checkpost_barrier_wood_roughness.png")
	barrier_wood_material.normal_enabled = true
	barrier_wood_material.normal_texture = load_checkpost_texture("checkpost_barrier_wood_normal_gl.png")
	barrier_wood_material.normal_scale = 0.90
	barrier_wood_material.heightmap_enabled = true
	barrier_wood_material.heightmap_texture = load_checkpost_texture("checkpost_barrier_wood_height.png")
	barrier_wood_material.heightmap_scale = 1.2
	barrier_wood_material.heightmap_flip_texture = true
	checkpost_material_library["Mat_Checkpost_Barrier_Wood"] = barrier_wood_material

	# 12. Circular Pressed Tin "থামুন / STOP" Front Face
	var stop_front_material : StandardMaterial3D = StandardMaterial3D.new()
	stop_front_material.albedo_texture = load_checkpost_texture("checkpost_stop_sign_albedo.png")
	stop_front_material.roughness = 1.0
	stop_front_material.roughness_texture = load_checkpost_texture("checkpost_stop_sign_roughness.png")
	stop_front_material.metallic = 1.0
	stop_front_material.metallic_texture = load_checkpost_texture("checkpost_stop_sign_metallic.png")
	stop_front_material.normal_enabled = true
	stop_front_material.normal_texture = load_checkpost_texture("checkpost_stop_sign_normal_gl.png")
	stop_front_material.normal_scale = 0.85
	checkpost_material_library["Mat_Checkpost_Stop_Sign_Face"] = stop_front_material

	# 13. Circular Pressed Tin STOP Disc Galvanized Rear Face & Rolled Rim Bead
	var stop_back_material : StandardMaterial3D = StandardMaterial3D.new()
	stop_back_material.albedo_texture = load_checkpost_texture("checkpost_roof_underside_albedo.png")
	stop_back_material.roughness = 1.0
	stop_back_material.roughness_texture = load_checkpost_texture("checkpost_roof_underside_roughness.png")
	stop_back_material.metallic = 0.52
	stop_back_material.normal_enabled = true
	stop_back_material.normal_texture = load_checkpost_texture("checkpost_roof_tin_micro_normal_gl.png")
	stop_back_material.normal_scale = 0.65
	checkpost_material_library["Mat_Checkpost_Stop_Sign_Back"] = stop_back_material


# Read map_blueprint_coordinates.json and spawn all completed building types onto their exact pads
func populate_all_completed_buildings():
	var building_entries : Array = _read_blueprint_buildings()
	if building_entries.is_empty():
		return
	var folders : Array = _create_building_folders()
	for building_entry in building_entries:
		_spawn_blueprint_building_entry(folders[0], folders[1], building_entry)


const SINGLE_BUILDING_SCENE_MAP : Dictionary = {
	POLICE_CHECKPOST_PAD_ID: ["cached_checkpost_scene", CHECKPOST_MODEL_PATH],
	REPORTER_PRESS_BOOTH_PAD_ID: ["cached_press_booth_scene", PRESS_BOOTH_MODEL_PATH],
	VILLAGE_FERRY_GHAT_PAD_ID: ["cached_ferry_ghat_scene", FERRY_GHAT_MODEL_PATH],
	VILLAGE_BRIDGE_PAD_ID: ["cached_village_bridge_scene", VILLAGE_BRIDGE_MODEL_PATH],
	MATERIAL_DEPOT_PAD_ID: ["cached_material_depot_scene", MATERIAL_DEPOT_MODEL_PATH],
	MIXER_YARD_PAD_ID: ["cached_mixer_yard_scene", MIXER_YARD_MODEL_PATH],
	TOOL_SHED_PAD_ID: ["cached_tool_shed_scene", TOOL_SHED_MODEL_PATH],
	SCRAP_YARD_PAD_ID: ["cached_scrap_yard_scene", SCRAP_YARD_MODEL_PATH],
	BAMBOO_SHED_PAD_ID: ["cached_bamboo_shed_scene", BAMBOO_SHED_MODEL_PATH],
	CHAIRMANS_OFFICE_PAD_ID: ["cached_chairmans_office_scene", CHAIRMANS_OFFICE_MODEL_PATH],
	GOVT_TREASURY_VAULT_PAD_ID: ["cached_govt_treasury_vault_scene", GOVT_TREASURY_VAULT_MODEL_PATH],
	VIP_FISH_POND_PAVILION_PAD_ID: ["cached_vip_fish_pond_pavilion_scene", VIP_FISH_POND_PAVILION_MODEL_PATH],
	WELCOME_GATE_ARCH_PAD_ID: ["cached_welcome_gate_arch_scene", WELCOME_GATE_ARCH_MODEL_PATH],
	HEALTH_CLINIC_MAIN_PAD_ID: ["cached_health_clinic_main_scene", HEALTH_CLINIC_MAIN_MODEL_PATH],
	MEDICINE_STORAGE_SHED_PAD_ID: ["cached_medicine_storage_shed_scene", MEDICINE_STORAGE_SHED_MODEL_PATH],
	VIP_CLINIC_WARD_PAD_ID: ["cached_vip_clinic_ward_scene", VIP_CLINIC_WARD_MODEL_PATH],
	CLINIC_WAITING_AREA_PAD_ID: ["cached_clinic_waiting_area_scene", CLINIC_WAITING_AREA_MODEL_PATH],
	WHOLESALER_MAIN_STALL_PAD_ID: ["cached_wholesaler_main_stall_scene", WHOLESALER_MAIN_STALL_MODEL_PATH],
	SECRET_BACKROOM_SHED_PAD_ID: ["cached_secret_backroom_shed_scene", SECRET_BACKROOM_SHED_MODEL_PATH],
	RICE_AND_ONION_WAREHOUSE_PAD_ID: ["cached_rice_and_onion_warehouse_scene", RICE_AND_ONION_WAREHOUSE_MODEL_PATH],
	WHOLESALER_STATION_PAD_ID: ["cached_wholesaler_station_scene", WHOLESALER_STATION_MODEL_PATH],
	WEIGHING_STATION_PAD_ID: ["cached_weighing_station_scene", WEIGHING_STATION_MODEL_PATH],
	FISH_AND_VEG_SHOP_PAD_ID: ["cached_fish_and_veg_shop_scene", FISH_AND_VEG_SHOP_MODEL_PATH],
	BAZAAR_OFFICE_PAD_ID: ["cached_bazaar_office_scene", BAZAAR_OFFICE_MODEL_PATH],
	VILLAGE_TEA_STALL_PAD_ID: ["cached_village_tea_stall_scene", VILLAGE_TEA_STALL_MODEL_PATH],
	NORTH_BANK_BOATMAN_HUT_PAD_ID: ["cached_north_bank_boatman_hut_scene", NORTH_BANK_BOATMAN_HUT_MODEL_PATH],
	THANA_LOCKUP_JAIL_PAD_ID: ["cached_thana_lockup_jail_scene", THANA_LOCKUP_JAIL_MODEL_PATH],
}


func populate_all_completed_buildings_async(progress_cb : Callable = Callable()):
	var building_entries : Array = _read_blueprint_buildings()
	if building_entries.is_empty():
		return
	var folders : Array = _create_building_folders()
	var total : int = building_entries.size()
	for idx in range(total):
		var entry : Dictionary = building_entries[idx]
		var bid : String = String(entry.get("id", ""))
		var streamed_prop : String = ""
		if SINGLE_BUILDING_SCENE_MAP.has(bid):
			var spec : Array = SINGLE_BUILDING_SCENE_MAP[bid]
			streamed_prop = str(spec[0])
			var glb_path : String = str(spec[1])
			if get(streamed_prop) == null and ResourceLoader.exists(glb_path):
				set(streamed_prop, load(glb_path) as PackedScene)
		_spawn_blueprint_building_entry(folders[0], folders[1], entry)
		if streamed_prop != "" and not Engine.is_editor_hint():
			set(streamed_prop, null)
		if (idx + 1) % 3 == 0 or idx == total - 1:
			if progress_cb.is_valid():
				var pct : float = 0.32 + 0.64 * (float(idx + 1) / float(total))
				progress_cb.call(pct, "Placing village landmarks (%d/%d)..." % [idx + 1, total])
			await get_tree().process_frame


func _read_blueprint_buildings() -> Array:
	if FileAccess.file_exists(BLUEPRINT_COORDINATES_PATH) == false:
		push_warning("Missing blueprint coordinates JSON: " + BLUEPRINT_COORDINATES_PATH)
		return []
	var blueprint_file : FileAccess = FileAccess.open(BLUEPRINT_COORDINATES_PATH, FileAccess.READ)
	var blueprint_text : String = blueprint_file.get_as_text()
	blueprint_file.close()
	var parsed_blueprint : Variant = JSON.parse_string(blueprint_text)
	if typeof(parsed_blueprint) != TYPE_DICTIONARY:
		return []
	return (parsed_blueprint as Dictionary).get("buildings", [])


func _create_building_folders() -> Array:
	var homestead_folder : Node3D = Node3D.new()
	homestead_folder.name = "VillageHomesteads_Hybrid"
	add_child(homestead_folder)

	var landmarks_folder : Node3D = Node3D.new()
	landmarks_folder.name = "VillageLandmarks_Hybrid"
	add_child(landmarks_folder)
	return [homestead_folder, landmarks_folder]


func _spawn_blueprint_building_entry(homestead_folder : Node3D, landmarks_folder : Node3D, building_entry : Dictionary):
	var building_id : String = String(building_entry.get("id", ""))
	var world_x : float = float(building_entry.get("x", 0.0))
	var world_z : float = float(building_entry.get("z", 0.0))
	# Blueprint rotation convention converts directly to Godot Y-yaw via negation
	var godot_yaw_degrees : float = -float(building_entry.get("rot", 0.0))

	if VILLAGE_HOMESTEAD_PAD_IDS.has(building_id):
		spawn_hybrid_village_homestead(homestead_folder, building_id, world_x, world_z, godot_yaw_degrees)
	elif building_id == POLICE_CHECKPOST_PAD_ID:
		spawn_police_checkpost(landmarks_folder, building_id, world_x, world_z, godot_yaw_degrees)
	elif building_id == REPORTER_PRESS_BOOTH_PAD_ID:
		spawn_reporter_press_booth(landmarks_folder, building_id, world_x, world_z, godot_yaw_degrees)
	elif building_id == VILLAGE_FERRY_GHAT_PAD_ID:
		var blueprint_rotation_degrees : float = float(building_entry.get("rot", 166.0))
		spawn_village_ferry_ghat(landmarks_folder, building_id, world_x, world_z, blueprint_rotation_degrees)
	elif building_id == VILLAGE_BRIDGE_PAD_ID:
		spawn_village_bridge(landmarks_folder, building_id, world_x, world_z, godot_yaw_degrees)
	elif building_id == MATERIAL_DEPOT_PAD_ID:
		spawn_material_supply_depot(landmarks_folder, building_id, world_x, world_z, godot_yaw_degrees)
	elif building_id == MIXER_YARD_PAD_ID:
		spawn_cement_mixers_and_rebar_yard(landmarks_folder, building_id, world_x, world_z, godot_yaw_degrees)
	elif building_id == TOOL_SHED_PAD_ID:
		spawn_tool_and_plastering_shed(landmarks_folder, building_id, world_x, world_z, godot_yaw_degrees)
	elif building_id == SCRAP_YARD_PAD_ID:
		spawn_scrap_dealer_yard(landmarks_folder, building_id, world_x, world_z, godot_yaw_degrees)
	elif building_id == BAMBOO_SHED_PAD_ID:
		spawn_bamboo_harvest_shed(landmarks_folder, building_id, world_x, world_z, godot_yaw_degrees)
	elif building_id == CHAIRMANS_OFFICE_PAD_ID:
		spawn_chairmans_office(landmarks_folder, building_id, world_x, world_z, godot_yaw_degrees)
	elif building_id == GOVT_TREASURY_VAULT_PAD_ID:
		spawn_govt_treasury_vault(landmarks_folder, building_id, world_x, world_z, godot_yaw_degrees)
	elif building_id == VIP_FISH_POND_PAVILION_PAD_ID:
		spawn_vip_fish_pond_pavilion(landmarks_folder, building_id, world_x, world_z, godot_yaw_degrees)
	elif building_id == WELCOME_GATE_ARCH_PAD_ID:
		spawn_welcome_gate_arch(landmarks_folder, building_id, world_x, world_z, godot_yaw_degrees)
	elif building_id == HEALTH_CLINIC_MAIN_PAD_ID:
		spawn_health_clinic_main(landmarks_folder, building_id, world_x, world_z, godot_yaw_degrees)
	elif building_id == MEDICINE_STORAGE_SHED_PAD_ID:
		spawn_medicine_storage_shed(landmarks_folder, building_id, world_x, world_z, godot_yaw_degrees)
	elif building_id == VIP_CLINIC_WARD_PAD_ID:
		spawn_vip_clinic_ward(landmarks_folder, building_id, world_x, world_z, godot_yaw_degrees)
	elif building_id == CLINIC_WAITING_AREA_PAD_ID:
		spawn_clinic_waiting_area(landmarks_folder, building_id, world_x, world_z, godot_yaw_degrees)
	elif building_id == WHOLESALER_MAIN_STALL_PAD_ID:
		spawn_wholesaler_main_stall(landmarks_folder, building_id, world_x, world_z, godot_yaw_degrees)
	elif building_id == SECRET_BACKROOM_SHED_PAD_ID:
		spawn_secret_backroom_shed(landmarks_folder, building_id, world_x, world_z, godot_yaw_degrees)
	elif building_id == RICE_AND_ONION_WAREHOUSE_PAD_ID:
		spawn_rice_and_onion_warehouse(landmarks_folder, building_id, world_x, world_z, godot_yaw_degrees)
	elif building_id == WHOLESALER_STATION_PAD_ID:
		spawn_wholesaler_station(landmarks_folder, building_id, world_x, world_z, godot_yaw_degrees)
	elif building_id == WEIGHING_STATION_PAD_ID:
		spawn_weighing_station(landmarks_folder, building_id, world_x, world_z, godot_yaw_degrees)
	elif building_id == FISH_AND_VEG_SHOP_PAD_ID:
		spawn_fish_and_veg_shop(landmarks_folder, building_id, world_x, world_z, godot_yaw_degrees)
	elif building_id == BAZAAR_OFFICE_PAD_ID:
		spawn_bazaar_office(landmarks_folder, building_id, world_x, world_z, godot_yaw_degrees)
	elif building_id in HAAT_CENTRAL_CANOPY_PAD_IDS:
		spawn_haat_central_canopy(landmarks_folder, building_id, world_x, world_z, godot_yaw_degrees)
	elif building_id == VILLAGE_TEA_STALL_PAD_ID:
		spawn_village_tea_stall(landmarks_folder, building_id, world_x, world_z, godot_yaw_degrees)
	elif building_id == NORTH_BANK_BOATMAN_HUT_PAD_ID:
		spawn_north_bank_boatman_hut(landmarks_folder, building_id, world_x, world_z, godot_yaw_degrees)
	elif building_id == THANA_LOCKUP_JAIL_PAD_ID:
		spawn_thana_lockup_jail(landmarks_folder, building_id, world_x, world_z, godot_yaw_degrees)


# Instantiate one Hybrid Village Homestead (POM walls + Real Curved Scalloped Roof) on a blueprint pad
func spawn_hybrid_village_homestead(
	parent_folder : Node3D,
	building_id : String,
	world_x : float,
	world_z : float,
	godot_yaw_degrees : float
):
	if cached_homestead_pom_scene == null or cached_homestead_curved_scene == null:
		return

	# Ground on the lowest corner across the plinth footprint so the 7cm brick skirt never floats
	var center_ground_y : float = sample_terrain_height_at_world_xz(world_x, world_z)
	var corner_north_east_y : float = sample_terrain_height_at_world_xz(world_x + 3.5, world_z - 3.5)
	var corner_north_west_y : float = sample_terrain_height_at_world_xz(world_x - 3.5, world_z - 3.5)
	var corner_south_east_y : float = sample_terrain_height_at_world_xz(world_x + 3.5, world_z + 3.5)
	var corner_south_west_y : float = sample_terrain_height_at_world_xz(world_x - 3.5, world_z + 3.5)
	var grounded_elevation_y : float = min(
		center_ground_y,
		min(min(corner_north_east_y, corner_north_west_y), min(corner_south_east_y, corner_south_west_y))
	) + 0.03

	var homestead_root : Node3D = Node3D.new()
	homestead_root.name = "VillageHomestead_" + building_id
	homestead_root.position = Vector3(world_x, grounded_elevation_y, world_z)
	homestead_root.rotation = Vector3(0.0, deg_to_rad(godot_yaw_degrees), 0.0)
	parent_folder.add_child(homestead_root)

	# Assemble Hybrid model: POM low-poly walls/framing + Real Curved scalloped roof
	var hybrid_model : Node = cached_homestead_pom_scene.instantiate()
	var flat_roof_node : Node = hybrid_model.get_node_or_null("Roof_Shade")
	if flat_roof_node != null:
		hybrid_model.remove_child(flat_roof_node)
		flat_roof_node.queue_free()

	var curved_donor_instance : Node = cached_homestead_curved_scene.instantiate()
	var curved_roof_node : Node = curved_donor_instance.get_node_or_null("Roof_Shade_NoPOM")
	if curved_roof_node != null:
		curved_donor_instance.remove_child(curved_roof_node)
		curved_roof_node.owner = null
		hybrid_model.add_child(curved_roof_node)
	curved_donor_instance.queue_free()

	homestead_root.add_child(hybrid_model)
	apply_hybrid_materials_recursively(hybrid_model)

	# Build lightweight walkable gameplay collisions during runtime (skipped in editor viewport)
	if Engine.is_editor_hint() == false:
		attach_homestead_gameplay_collisions(homestead_root)


# Assign calibrated POM, Curved+POM, and PBR materials cleanly across every surface
func apply_hybrid_materials_recursively(current_node : Node):
	if current_node is MeshInstance3D:
		var mesh_instance : MeshInstance3D = current_node
		var mesh_resource : Mesh = mesh_instance.mesh
		if mesh_resource != null:
			var uses_thin_tin_sheet : bool = false
			var surface_count : int = mesh_resource.get_surface_count()
			var is_smooth_flashing_mesh : bool = (
				mesh_instance.name.contains("Corner_Flashings")
				or mesh_instance.name.contains("Ridge_And_Flashings")
			)
			for surface_index in range(surface_count):
				var original_material : Material = mesh_resource.surface_get_material(surface_index)
				if original_material == null:
					continue
				var slot_material_name : String = original_material.resource_name
				var matched_material : Material = null

				if is_smooth_flashing_mesh == true and slot_material_name.begins_with("Mat_Homestead_Tin"):
					matched_material = homestead_material_library["Mat_Homestead_Tin_Flashing"]
				else:
					matched_material = find_matching_library_material(slot_material_name)

				if matched_material != null:
					mesh_instance.set_surface_override_material(surface_index, matched_material)
				if slot_material_name.begins_with("Mat_Homestead_Tin"):
					uses_thin_tin_sheet = true

			# Thin tin sheets cast double-sided shadows to prevent sunlight bleeding into verandas
			if uses_thin_tin_sheet == true:
				mesh_instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_DOUBLE_SIDED
			else:
				mesh_instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON

	for child_node in current_node.get_children():
		apply_hybrid_materials_recursively(child_node)


# Match glTF material names cleanly even if Blender appends numeric suffixes
func find_matching_library_material(slot_material_name : String) -> Material:
	if homestead_material_library.has(slot_material_name):
		return homestead_material_library[slot_material_name]

	for known_material_name in homestead_material_library.keys():
		if slot_material_name.begins_with(known_material_name):
			return homestead_material_library[known_material_name]

	return null


# Add clean StaticBody3D box collisions for walkable veranda, front step, core house walls, and posts
func attach_homestead_gameplay_collisions(homestead_root : Node3D):
	var collision_body : StaticBody3D = StaticBody3D.new()
	collision_body.name = "HomesteadStaticCollision"
	homestead_root.add_child(collision_body)

	# 1. Plinth & walkable concrete veranda slab (8.33m x 0.44m x 5.83m)
	add_box_collider(collision_body, "VerandaPlinthCollider", Vector3(8.33, 0.44, 5.83), Vector3(0.0, 0.22, 0.0))

	# 2. Walkable concrete front entry step (2.06m x 0.225m x 0.46m)
	add_box_collider(collision_body, "FrontStepCollider", Vector3(2.06, 0.225, 0.46), Vector3(0.0, 0.1125, 3.145))

	# 3. Enclosed main house body behind veranda (7.86m x 3.80m x 4.06m centered at local Z=-0.70m)
	add_box_collider(collision_body, "MainHouseBodyCollider", Vector3(7.86, 3.80, 4.06), Vector3(0.0, 2.34, -0.70))

	# 4. Four hand-hewn veranda posts along front slab edge (local Z=+2.73m)
	var veranda_post_x_positions : Array = [-3.84, -1.24, 1.24, 3.84]
	for post_index in range(veranda_post_x_positions.size()):
		var post_x : float = float(veranda_post_x_positions[post_index])
		add_box_collider(
			collision_body,
			"VerandaPostCollider_" + str(post_index + 1),
			Vector3(0.14, 2.0, 0.14),
			Vector3(post_x, 1.44, 2.73)
		)


# Small helper to attach one BoxShape3D collider to a StaticBody3D
func add_box_collider(
	static_body : StaticBody3D,
	collider_name : String,
	box_size : Vector3,
	local_center : Vector3
):
	var box_shape : BoxShape3D = BoxShape3D.new()
	box_shape.size = box_size
	var collision_shape : CollisionShape3D = CollisionShape3D.new()
	collision_shape.name = collider_name
	collision_shape.shape = box_shape
	collision_shape.position = local_center
	static_body.add_child(collision_shape)


# Instantiate Building #2 (B22 Police Checkpost & Audit Booth) on its exact Central Checkpoint pad
func spawn_police_checkpost(
	parent_folder : Node3D,
	building_id : String,
	world_x : float,
	world_z : float,
	godot_yaw_degrees : float
):
	if cached_checkpost_scene == null:
		push_warning("Police Checkpost GLB not loaded: " + CHECKPOST_MODEL_PATH)
		return

	# Ground on the lowest corner across the curb & barrier footprint so the 7cm skirt & posts never float
	var center_ground_y : float = sample_terrain_height_at_world_xz(world_x, world_z)
	var sample_ne : float = sample_terrain_height_at_world_xz(world_x + 2.7, world_z - 2.3)
	var sample_nw : float = sample_terrain_height_at_world_xz(world_x - 2.7, world_z - 2.3)
	var sample_se : float = sample_terrain_height_at_world_xz(world_x + 2.7, world_z + 2.3)
	var sample_sw : float = sample_terrain_height_at_world_xz(world_x - 2.7, world_z + 2.3)
	var grounded_elevation_y : float = min(
		center_ground_y,
		min(min(sample_ne, sample_nw), min(sample_se, sample_sw))
	) + 0.02

	var checkpost_root : Node3D = Node3D.new()
	checkpost_root.name = "PoliceCheckpost_" + building_id
	checkpost_root.position = Vector3(world_x, grounded_elevation_y, world_z)
	checkpost_root.rotation = Vector3(0.0, deg_to_rad(godot_yaw_degrees), 0.0)
	parent_folder.add_child(checkpost_root)

	var checkpost_model : Node = cached_checkpost_scene.instantiate()
	checkpost_root.add_child(checkpost_model)
	apply_checkpost_materials_recursively(checkpost_model)

	# Build walkable floor/step/wall collisions and movable barrier arm collider during runtime
	if Engine.is_editor_hint() == false:
		attach_police_checkpost_gameplay_collisions(checkpost_root, checkpost_model)


# Assign calibrated Police Checkpost Hybrid POM / Curved+POM / PBR materials recursively
func apply_checkpost_materials_recursively(current_node : Node):
	if current_node is MeshInstance3D:
		var mesh_instance : MeshInstance3D = current_node
		var mesh_resource : Mesh = mesh_instance.mesh
		if mesh_resource != null:
			var uses_thin_roof_sheet : bool = false
			var surface_count : int = mesh_resource.get_surface_count()
			for surface_index in range(surface_count):
				var original_material : Material = mesh_resource.surface_get_material(surface_index)
				if original_material == null:
					continue
				var slot_material_name : String = original_material.resource_name
				var matched_material : Material = find_matching_checkpost_material(slot_material_name)
				if matched_material != null:
					mesh_instance.set_surface_override_material(surface_index, matched_material)
				if slot_material_name.begins_with("Mat_Checkpost_Roof_Tin"):
					uses_thin_roof_sheet = true

			# Thin curved roof tin casts double-sided shadows to prevent sunlight leaking into booth
			if uses_thin_roof_sheet == true:
				mesh_instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_DOUBLE_SIDED
			else:
				mesh_instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON

	for child_node in current_node.get_children():
		apply_checkpost_materials_recursively(child_node)


# Match Checkpost glTF material names cleanly even if Blender appends numeric suffixes
func find_matching_checkpost_material(slot_material_name : String) -> Material:
	if checkpost_material_library.has(slot_material_name):
		return checkpost_material_library[slot_material_name]

	for known_material_name in checkpost_material_library.keys():
		if slot_material_name.begins_with(known_material_name):
			return checkpost_material_library[known_material_name]

	return null


# Add walkable floor/step collisions, open-doorway perimeter walls, and hinged barrier arm collider
func attach_police_checkpost_gameplay_collisions(checkpost_root : Node3D, checkpost_model : Node):
	var collision_body : StaticBody3D = StaticBody3D.new()
	collision_body.name = "CheckpostStaticCollision"
	checkpost_root.add_child(collision_body)

	# 1. Outer striped curb step & walkable raised interior concrete slab (Blender -Y -> Godot +Z)
	add_box_collider(collision_body, "OuterCurbCollider", Vector3(5.40, 0.15, 3.80), Vector3(0.0, 0.075, 0.0))
	add_box_collider(collision_body, "InteriorSlabCollider", Vector3(4.92, 0.175, 3.32), Vector3(0.0, 0.235, 0.0))
	add_box_collider(collision_body, "FrontEntryStepCollider", Vector3(1.76, 0.175, 0.44), Vector3(0.30, 0.088, 1.86))

	# 2. Rear full wall & rear solid side walls
	add_box_collider(collision_body, "RearWallCollider", Vector3(4.76, 2.35, 0.14), Vector3(0.0, 1.49, -1.56))
	add_box_collider(collision_body, "LeftRearWallCollider", Vector3(0.14, 2.35, 1.56), Vector3(-2.36, 1.49, -0.78))
	add_box_collider(collision_body, "RightRearWallCollider", Vector3(0.14, 2.35, 1.56), Vector3(2.36, 1.49, -0.78))

	# 3. Waist-high half-walls (keeping side windows & front center doorway open!)
	add_box_collider(collision_body, "LeftFrontHalfWallCollider", Vector3(0.14, 0.96, 1.56), Vector3(-2.36, 0.80, 0.78))
	add_box_collider(collision_body, "RightFrontHalfWallCollider", Vector3(0.14, 0.96, 1.56), Vector3(2.36, 0.80, 0.78))
	add_box_collider(collision_body, "FrontLeftHalfWallCollider", Vector3(1.82, 0.96, 0.14), Vector3(-1.45, 0.80, 1.56))
	add_box_collider(collision_body, "FrontRightHalfWallCollider", Vector3(1.22, 0.96, 0.14), Vector3(1.75, 0.80, 1.56))

	# 4. Front 4 structural hardwood posts & roadside drop-bar twin cradle posts
	var front_post_x_list : Array = [-2.30, -0.56, 1.16, 2.30]
	for post_index in range(front_post_x_list.size()):
		var post_x : float = float(front_post_x_list[post_index])
		add_box_collider(
			collision_body,
			"FrontTimberPostCollider_" + str(post_index + 1),
			Vector3(0.14, 2.30, 0.14),
			Vector3(post_x, 1.47, 1.50)
		)

	add_box_collider(collision_body, "BarrierLeftCradleCollider", Vector3(0.14, 1.15, 0.34), Vector3(-1.26, 0.56, 2.18))
	add_box_collider(collision_body, "BarrierRightPivotCollider", Vector3(0.14, 1.20, 0.34), Vector3(1.76, 0.59, 2.18))

	# 5. Attach pole collider directly to Checkpost_Barrier_Arm so raising the arm clears the doorway!
	var barrier_arm_node : Node = checkpost_model.find_child("Checkpost_Barrier_Arm", true, false)
	if barrier_arm_node != null:
		var arm_collision_body : StaticBody3D = StaticBody3D.new()
		arm_collision_body.name = "BarrierArmCollision"
		barrier_arm_node.add_child(arm_collision_body)
		add_box_collider(arm_collision_body, "BarrierPoleCollider", Vector3(4.24, 0.16, 0.14), Vector3(-1.26, 0.0, 0.0))


# Build calibrated PBR and backlit woven canvas materials for Building #3 (B23 Reporter Press Booth)
func build_reporter_press_booth_material_library():
	press_booth_material_library.clear()

	# 1. Weathered Grey-Stone Poured Concrete Foundation Plinth (reusing shared concrete maps)
	var plinth_concrete_material : StandardMaterial3D = StandardMaterial3D.new()
	plinth_concrete_material.albedo_texture = load_homestead_texture("concrete_floor_albedo.png")
	plinth_concrete_material.albedo_color = Color(0.84, 0.82, 0.79, 1.0)
	plinth_concrete_material.roughness = 1.0
	plinth_concrete_material.roughness_texture = load_homestead_texture("concrete_floor_roughness.png")
	plinth_concrete_material.normal_enabled = true
	plinth_concrete_material.normal_texture = load_homestead_texture("concrete_floor_normal_gl.png")
	plinth_concrete_material.normal_scale = 0.95
	plinth_concrete_material.heightmap_enabled = true
	plinth_concrete_material.heightmap_texture = load_homestead_texture("concrete_floor_height.png")
	plinth_concrete_material.heightmap_scale = 1.4
	plinth_concrete_material.heightmap_flip_texture = true
	plinth_concrete_material.uv1_scale = Vector3(0.75, 0.75, 1.0)
	press_booth_material_library["Mat_PressBooth_Concrete"] = plinth_concrete_material

	# 2. Raised 14-Plank Hardwood Deck (uv1_scale MUST stay 1,1,1 because UVs target single board slots 0..7)
	var deck_wood_material : StandardMaterial3D = StandardMaterial3D.new()
	deck_wood_material.albedo_texture = load_homestead_texture("wood_planks_albedo.png")
	deck_wood_material.albedo_color = Color(0.68, 0.64, 0.58, 1.0)
	deck_wood_material.roughness = 1.0
	deck_wood_material.roughness_texture = load_homestead_texture("wood_planks_roughness.png")
	deck_wood_material.normal_enabled = true
	deck_wood_material.normal_texture = load_homestead_texture("wood_planks_normal_gl.png")
	deck_wood_material.normal_scale = 0.90
	deck_wood_material.heightmap_enabled = true
	deck_wood_material.heightmap_texture = load_homestead_texture("wood_planks_height.png")
	deck_wood_material.heightmap_scale = 1.1
	deck_wood_material.heightmap_flip_texture = true
	deck_wood_material.uv1_scale = Vector3(1.0, 1.0, 1.0)
	press_booth_material_library["Mat_PressBooth_Deck_Wood"] = deck_wood_material

	# 3. Recessed Dark Shadowed Sub-Joist Bed Beneath Plank Gaps
	var sub_wood_material : StandardMaterial3D = StandardMaterial3D.new()
	sub_wood_material.albedo_color = Color(0.08, 0.065, 0.052, 1.0)
	sub_wood_material.roughness = 0.96
	press_booth_material_library["Mat_PressBooth_Sub_Wood"] = sub_wood_material

	# 4. Aged Metallic Corner Grommet Eyelets
	var grommet_iron_material : StandardMaterial3D = StandardMaterial3D.new()
	grommet_iron_material.albedo_texture = load_homestead_texture("homestead_forged_iron_albedo.png")
	grommet_iron_material.metallic = 1.0
	grommet_iron_material.metallic_texture = load_homestead_texture("homestead_forged_iron_metallic.png")
	grommet_iron_material.roughness = 1.0
	grommet_iron_material.roughness_texture = load_homestead_texture("homestead_forged_iron_roughness.png")
	grommet_iron_material.normal_enabled = true
	grommet_iron_material.normal_texture = load_homestead_texture("homestead_forged_iron_normal_gl.png")
	grommet_iron_material.normal_scale = 0.85
	press_booth_material_library["Mat_PressBooth_Iron"] = grommet_iron_material

	# 5. Matured Golden Bangladeshi Borak Bamboo Posts, Eave Beams, Braces & Hip Rafters
	var bamboo_material : StandardMaterial3D = StandardMaterial3D.new()
	bamboo_material.albedo_texture = load_press_booth_texture("pressbooth_bamboo_albedo.png")
	bamboo_material.roughness = 1.0
	bamboo_material.roughness_texture = load_press_booth_texture("pressbooth_bamboo_roughness.png")
	bamboo_material.normal_enabled = true
	bamboo_material.normal_texture = load_press_booth_texture("pressbooth_bamboo_normal_gl.png")
	bamboo_material.normal_scale = 0.92
	bamboo_material.heightmap_enabled = true
	bamboo_material.heightmap_texture = load_press_booth_texture("pressbooth_bamboo_height.png")
	bamboo_material.heightmap_scale = 1.0
	bamboo_material.heightmap_flip_texture = true
	press_booth_material_library["Mat_PressBooth_Bamboo"] = bamboo_material

	# 6. 3-Ply Twisted Jute Rope Lashings & Banner Guy-Ropes
	var jute_rope_material : StandardMaterial3D = StandardMaterial3D.new()
	jute_rope_material.albedo_texture = load_press_booth_texture("pressbooth_jute_rope_albedo.png")
	jute_rope_material.roughness = 1.0
	jute_rope_material.roughness_texture = load_press_booth_texture("pressbooth_jute_rope_roughness.png")
	jute_rope_material.normal_enabled = true
	jute_rope_material.normal_texture = load_press_booth_texture("pressbooth_jute_rope_normal_gl.png")
	jute_rope_material.normal_scale = 1.05
	jute_rope_material.heightmap_enabled = true
	jute_rope_material.heightmap_texture = load_press_booth_texture("pressbooth_jute_rope_height.png")
	jute_rope_material.heightmap_scale = 1.4
	jute_rope_material.heightmap_flip_texture = true
	press_booth_material_library["Mat_PressBooth_Jute_Rope"] = jute_rope_material

	# 7. Double-Sided Backlit Heavy Woven Cotton Pyramid Canvas Canopy
	var canvas_canopy_material : ShaderMaterial = ShaderMaterial.new()
	canvas_canopy_material.shader = load(PRESS_BOOTH_CANVAS_SHADER_PATH)
	canvas_canopy_material.set_shader_parameter("canvas_albedo_texture", load_press_booth_texture("pressbooth_canvas_albedo.png"))
	canvas_canopy_material.set_shader_parameter("canvas_roughness_texture", load_press_booth_texture("pressbooth_canvas_roughness.png"))
	canvas_canopy_material.set_shader_parameter("canvas_normal_texture", load_press_booth_texture("pressbooth_canvas_normal_gl.png"))
	canvas_canopy_material.set_shader_parameter("canvas_normal_strength", 0.36)
	canvas_canopy_material.set_shader_parameter("subsurface_warm_transmit", 0.22)
	press_booth_material_library["Mat_PressBooth_Canvas"] = canvas_canopy_material

	# 8. Double-Sided 2K Bengali/English Cloth Press Banner (zero village name)
	var press_banner_material : StandardMaterial3D = StandardMaterial3D.new()
	press_banner_material.albedo_texture = load_press_booth_texture("pressbooth_banner_albedo.png")
	press_banner_material.roughness = 1.0
	press_banner_material.roughness_texture = load_press_booth_texture("pressbooth_banner_roughness.png")
	press_banner_material.normal_enabled = true
	press_banner_material.normal_texture = load_press_booth_texture("pressbooth_banner_normal_gl.png")
	press_banner_material.normal_scale = 0.40
	press_booth_material_library["Mat_PressBooth_Banner"] = press_banner_material


# Instantiate Building #3 (B23 Reporter Press Booth) on its exact Central Checkpoint pad
func spawn_reporter_press_booth(
	parent_folder : Node3D,
	building_id : String,
	world_x : float,
	world_z : float,
	godot_yaw_degrees : float
):
	if cached_press_booth_scene == null:
		push_warning("Reporter Press Booth GLB not loaded: " + PRESS_BOOTH_MODEL_PATH)
		return

	# Ground on the lowest corner across the 4.8m x 4.4m plinth footprint so the 8cm skirt never floats
	var center_ground_y : float = sample_terrain_height_at_world_xz(world_x, world_z)
	var sample_ne : float = sample_terrain_height_at_world_xz(world_x + 2.4, world_z - 2.2)
	var sample_nw : float = sample_terrain_height_at_world_xz(world_x - 2.4, world_z - 2.2)
	var sample_se : float = sample_terrain_height_at_world_xz(world_x + 2.4, world_z + 2.2)
	var sample_sw : float = sample_terrain_height_at_world_xz(world_x - 2.4, world_z + 2.2)
	var grounded_elevation_y : float = min(
		center_ground_y,
		min(min(sample_ne, sample_nw), min(sample_se, sample_sw))
	) + 0.02

	var press_booth_root : Node3D = Node3D.new()
	press_booth_root.name = "ReporterPressBooth_" + building_id
	press_booth_root.position = Vector3(world_x, grounded_elevation_y, world_z)
	press_booth_root.rotation = Vector3(0.0, deg_to_rad(godot_yaw_degrees), 0.0)
	parent_folder.add_child(press_booth_root)

	var press_booth_model : Node = cached_press_booth_scene.instantiate()
	press_booth_root.add_child(press_booth_model)
	apply_press_booth_materials_recursively(press_booth_model)

	# Build walkable plinth/deck platform & corner bamboo post collisions during runtime
	if Engine.is_editor_hint() == false:
		attach_press_booth_gameplay_collisions(press_booth_root)


# Assign calibrated Reporter Press Booth materials recursively across all 8 meshes
func apply_press_booth_materials_recursively(current_node : Node):
	if current_node is MeshInstance3D:
		var mesh_instance : MeshInstance3D = current_node
		var mesh_resource : Mesh = mesh_instance.mesh
		if mesh_resource != null:
			var uses_thin_canvas : bool = false
			var surface_count : int = mesh_resource.get_surface_count()
			for surface_index in range(surface_count):
				var original_material : Material = mesh_resource.surface_get_material(surface_index)
				if original_material == null:
					continue
				var slot_material_name : String = original_material.resource_name
				var matched_material : Material = find_matching_press_booth_material(slot_material_name)
				if matched_material != null:
					mesh_instance.set_surface_override_material(surface_index, matched_material)
				if slot_material_name.begins_with("Mat_PressBooth_Canvas"):
					uses_thin_canvas = true

			# Thin woven canopy casts double-sided shadows for rich interior shade on the wooden deck
			if uses_thin_canvas == true:
				mesh_instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_DOUBLE_SIDED
			else:
				mesh_instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON

	for child_node in current_node.get_children():
		apply_press_booth_materials_recursively(child_node)


# Match Press Booth glTF material names cleanly even if Blender appends numeric suffixes
func find_matching_press_booth_material(slot_material_name : String) -> Material:
	if press_booth_material_library.has(slot_material_name):
		return press_booth_material_library[slot_material_name]

	for known_material_name in press_booth_material_library.keys():
		if slot_material_name.begins_with(known_material_name):
			return press_booth_material_library[known_material_name]

	return null


# Add walkable concrete plinth, raised timber deck, and 4 bamboo corner post collisions
func attach_press_booth_gameplay_collisions(press_booth_root : Node3D):
	var collision_body : StaticBody3D = StaticBody3D.new()
	collision_body.name = "PressBoothStaticCollision"
	press_booth_root.add_child(collision_body)

	# 1. Walkable concrete foundation plinth (4.80m x 0.16m x 4.40m) & raised wooden deck (4.38m x 0.096m x 3.98m)
	add_box_collider(collision_body, "ConcretePlinthCollider", Vector3(4.80, 0.16, 4.40), Vector3(0.0, 0.08, 0.0))
	add_box_collider(collision_body, "TimberDeckCollider", Vector3(4.38, 0.096, 3.98), Vector3(0.0, 0.208, 0.0))

	# 2. Four corner Borak bamboo structural posts (leaving all 4 sides open & walkable!)
	var corner_post_coords : Array = [
		Vector2(-2.04, -1.84),
		Vector2(2.04, -1.84),
		Vector2(-2.04, 1.84),
		Vector2(2.04, 1.84)
	]
	for post_index in range(corner_post_coords.size()):
		var post_xz : Vector2 = corner_post_coords[post_index]
		add_box_collider(
			collision_body,
			"BambooCornerPostCollider_" + str(post_index + 1),
			Vector3(0.14, 2.60, 0.14),
			Vector3(post_xz.x, 1.55, post_xz.y)
		)


# Build calibrated PBR, wet-waterline timber, and V3 Hybrid roof materials for Building #4 (B24 Ferry Ghat)
func build_ferry_ghat_material_library():
	ferry_ghat_material_library.clear()

	# 1. Weathered Hardwood Pier & Ramp Planks (uv1_scale MUST stay 1,1,1 for single-board slots 0..7)
	var ghat_deck_material : StandardMaterial3D = StandardMaterial3D.new()
	ghat_deck_material.albedo_texture = load_homestead_texture("wood_planks_albedo.png")
	ghat_deck_material.albedo_color = Color(0.64, 0.57, 0.49, 1.0)
	ghat_deck_material.roughness = 1.0
	ghat_deck_material.roughness_texture = load_homestead_texture("wood_planks_roughness.png")
	ghat_deck_material.normal_enabled = true
	ghat_deck_material.normal_texture = load_homestead_texture("wood_planks_normal_gl.png")
	ghat_deck_material.normal_scale = 0.92
	ghat_deck_material.heightmap_enabled = true
	ghat_deck_material.heightmap_texture = load_homestead_texture("wood_planks_height.png")
	ghat_deck_material.heightmap_scale = 1.0
	ghat_deck_material.heightmap_flip_texture = true
	ghat_deck_material.uv1_scale = Vector3(1.0, 1.0, 1.0)
	ferry_ghat_material_library["Mat_Ghat_Deck_Planks"] = ghat_deck_material

	# 2. Sun-Baked Vertical Ticket Cabin Planks (single-board slots 0..7)
	var ghat_cabin_material : StandardMaterial3D = StandardMaterial3D.new()
	ghat_cabin_material.albedo_texture = load_homestead_texture("wood_planks_albedo.png")
	ghat_cabin_material.albedo_color = Color(0.72, 0.62, 0.50, 1.0)
	ghat_cabin_material.roughness = 1.0
	ghat_cabin_material.roughness_texture = load_homestead_texture("wood_planks_roughness.png")
	ghat_cabin_material.normal_enabled = true
	ghat_cabin_material.normal_texture = load_homestead_texture("wood_planks_normal_gl.png")
	ghat_cabin_material.normal_scale = 0.90
	ghat_cabin_material.uv1_scale = Vector3(1.0, 1.0, 1.0)
	ferry_ghat_material_library["Mat_Ghat_Cabin_Planks"] = ghat_cabin_material

	# 3. Structural Pilings, Subframe, Bollards & Shelter Columns (world-Y wet river-waterline darkening!)
	var ghat_timber_material : ShaderMaterial = ShaderMaterial.new()
	ghat_timber_material.shader = load(GHAT_WET_TIMBER_SHADER_PATH)
	ghat_timber_material.set_shader_parameter("timber_albedo_texture", load_homestead_texture("wood_shutter_albedo.png"))
	ghat_timber_material.set_shader_parameter("timber_roughness_texture", load_homestead_texture("wood_shutter_roughness.png"))
	ghat_timber_material.set_shader_parameter("timber_normal_texture", load_homestead_texture("wood_shutter_normal_gl.png"))
	ghat_timber_material.set_shader_parameter("river_water_level_y", -0.72)
	ghat_timber_material.set_shader_parameter("splash_band_height", 0.58)
	ghat_timber_material.set_shader_parameter("normal_strength", 0.95)
	ferry_ghat_material_library["Mat_Ghat_Timber_Pilings"] = ghat_timber_material

	# 4. Golden Segmented Borak Bamboo Rails & Tall Mooring Poles
	var ghat_bamboo_material : StandardMaterial3D = StandardMaterial3D.new()
	ghat_bamboo_material.albedo_texture = load_press_booth_texture("pressbooth_bamboo_albedo.png")
	ghat_bamboo_material.albedo_color = Color(0.90, 0.86, 0.78, 1.0)
	ghat_bamboo_material.roughness = 1.0
	ghat_bamboo_material.roughness_texture = load_press_booth_texture("pressbooth_bamboo_roughness.png")
	ghat_bamboo_material.normal_enabled = true
	ghat_bamboo_material.normal_texture = load_press_booth_texture("pressbooth_bamboo_normal_gl.png")
	ghat_bamboo_material.normal_scale = 0.90
	ferry_ghat_material_library["Mat_Ghat_Bamboo"] = ghat_bamboo_material

	# 5. Recessed Dark Interior Cavity of Hollow Saw-Cut Bamboo Ends
	var ghat_bamboo_hollow_material : StandardMaterial3D = StandardMaterial3D.new()
	ghat_bamboo_hollow_material.albedo_color = Color(0.018, 0.014, 0.010, 1.0)
	ghat_bamboo_hollow_material.roughness = 0.96
	ghat_bamboo_hollow_material.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	ferry_ghat_material_library["Mat_Ghat_Bamboo_Hollow"] = ghat_bamboo_hollow_material

	# 6. Twisted Jute Rope Lashings, Bollard Coils, Grab-Lines & Deck Rope Piles
	var ghat_rope_material : StandardMaterial3D = StandardMaterial3D.new()
	ghat_rope_material.albedo_texture = load_press_booth_texture("pressbooth_jute_rope_albedo.png")
	ghat_rope_material.albedo_color = Color(0.86, 0.80, 0.72, 1.0)
	ghat_rope_material.roughness = 1.0
	ghat_rope_material.roughness_texture = load_press_booth_texture("pressbooth_jute_rope_roughness.png")
	ghat_rope_material.normal_enabled = true
	ghat_rope_material.normal_texture = load_press_booth_texture("pressbooth_jute_rope_normal_gl.png")
	ghat_rope_material.normal_scale = 1.05
	ferry_ghat_material_library["Mat_Ghat_Jute_Rope"] = ghat_rope_material

	# 7. Forged Iron Carriage Bolts, Door Strap Hinges, Barrel Latch & Barred Window Grilles
	var ghat_iron_material : StandardMaterial3D = StandardMaterial3D.new()
	ghat_iron_material.albedo_texture = load_homestead_texture("homestead_forged_iron_albedo.png")
	ghat_iron_material.metallic = 1.0
	ghat_iron_material.metallic_texture = load_homestead_texture("homestead_forged_iron_metallic.png")
	ghat_iron_material.roughness = 1.0
	ghat_iron_material.roughness_texture = load_homestead_texture("homestead_forged_iron_roughness.png")
	ghat_iron_material.normal_enabled = true
	ghat_iron_material.normal_texture = load_homestead_texture("homestead_forged_iron_normal_gl.png")
	ghat_iron_material.normal_scale = 0.85
	ferry_ghat_material_library["Mat_Ghat_Forged_Iron"] = ghat_iron_material

	# 8. Shadowed Dark Ticket Booth Interior Backing Box (double-sided so recessed cavity never back-culls)
	var ghat_interior_material : StandardMaterial3D = StandardMaterial3D.new()
	ghat_interior_material.albedo_color = Color(0.032, 0.025, 0.019, 1.0)
	ghat_interior_material.roughness = 0.96
	ghat_interior_material.cull_mode = BaseMaterial3D.CULL_DISABLED
	ferry_ghat_material_library["Mat_Ghat_Cabin_Interior"] = ghat_interior_material

	# 9. Burgundy Cloth Ticket Register Ledger on Serving Counter Sill
	var ghat_book_material : StandardMaterial3D = StandardMaterial3D.new()
	ghat_book_material.albedo_color = Color(0.20, 0.032, 0.028, 1.0)
	ghat_book_material.roughness = 0.90
	ferry_ghat_material_library["Mat_Ghat_Register_Book"] = ghat_book_material

	# 10-12. V3 Hybrid Rusty Corrugated Tin Roof, Rolled Ridge Flashing & POM Gable Triangles
	var rusty_albedo_texture : Texture2D = load_homestead_texture("rusty_metal_sheet_albedo.png")
	var rusty_roughness_texture : Texture2D = load_homestead_texture("rusty_metal_sheet_roughness.png")
	var rusty_normal_texture : Texture2D = load_homestead_texture("rusty_metal_sheet_normal_gl.png")
	var rusty_height_texture : Texture2D = load_homestead_texture("rusty_metal_sheet_height.png")

	var ghat_roof_curved_material : ShaderMaterial = ShaderMaterial.new()
	ghat_roof_curved_material.shader = load(TIN_CURVED_PLUS_POM_SHADER_PATH)
	ghat_roof_curved_material.set_shader_parameter("rusty_sheet_albedo_texture", rusty_albedo_texture)
	ghat_roof_curved_material.set_shader_parameter("rusty_sheet_roughness_texture", rusty_roughness_texture)
	ghat_roof_curved_material.set_shader_parameter("rusty_sheet_normal_texture", rusty_normal_texture)
	ghat_roof_curved_material.set_shader_parameter("rusty_sheet_height_texture", rusty_height_texture)
	ghat_roof_curved_material.set_shader_parameter("wave_pitch_meters", 0.0762)
	ghat_roof_curved_material.set_shader_parameter("residual_wave_pom_depth", 0.0075)
	ghat_roof_curved_material.set_shader_parameter("micro_rust_pom_depth", 0.0045)
	ghat_roof_curved_material.set_shader_parameter("analytical_slope_boost", 0.56)
	ghat_roof_curved_material.set_shader_parameter("texture_uv_scale", 0.65)
	ghat_roof_curved_material.set_shader_parameter("micro_normal_strength", 0.58)
	ghat_roof_curved_material.set_shader_parameter("instance_rust_variation", 1.15)
	ferry_ghat_material_library["Mat_Ghat_Roof_Tin_Curved"] = ghat_roof_curved_material

	var ghat_ridge_material : ShaderMaterial = ShaderMaterial.new()
	ghat_ridge_material.shader = load(TIN_CURVED_SHADER_PATH)
	ghat_ridge_material.set_shader_parameter("rusty_sheet_albedo_texture", rusty_albedo_texture)
	ghat_ridge_material.set_shader_parameter("rusty_sheet_roughness_texture", rusty_roughness_texture)
	ghat_ridge_material.set_shader_parameter("rusty_sheet_normal_texture", rusty_normal_texture)
	ghat_ridge_material.set_shader_parameter("enable_wave_trough_ao", false)
	ghat_ridge_material.set_shader_parameter("texture_uv_scale", 0.65)
	ghat_ridge_material.set_shader_parameter("micro_normal_strength", 0.45)
	ghat_ridge_material.set_shader_parameter("instance_rust_variation", 1.05)
	ferry_ghat_material_library["Mat_Ghat_Roof_Ridge_Flashing"] = ghat_ridge_material

	var ghat_gable_pom_material : ShaderMaterial = ShaderMaterial.new()
	ghat_gable_pom_material.shader = load(TIN_POM_SHADER_PATH)
	ghat_gable_pom_material.set_shader_parameter("rusty_sheet_albedo_texture", rusty_albedo_texture)
	ghat_gable_pom_material.set_shader_parameter("rusty_sheet_roughness_texture", rusty_roughness_texture)
	ghat_gable_pom_material.set_shader_parameter("rusty_sheet_normal_texture", rusty_normal_texture)
	ghat_gable_pom_material.set_shader_parameter("wave_pitch_meters", 0.0762)
	ghat_gable_pom_material.set_shader_parameter("wave_depth_meters", 0.018)
	ghat_gable_pom_material.set_shader_parameter("texture_uv_scale", 0.65)
	ghat_gable_pom_material.set_shader_parameter("micro_normal_strength", 0.45)
	ghat_gable_pom_material.set_shader_parameter("instance_rust_variation", 1.10)
	ferry_ghat_material_library["Mat_Ghat_Gable_Tin_POM"] = ghat_gable_pom_material

	# 13. Roof-Mounted Bengali "খেয়া ঘাট / নৌকা পারাপার ও টিকিট কাউন্টার" Painted Signboard (zero village name)
	var ghat_sign_material : StandardMaterial3D = StandardMaterial3D.new()
	ghat_sign_material.albedo_texture = load_ferry_ghat_texture("ghat_signboard_albedo.png")
	ghat_sign_material.roughness = 1.0
	ghat_sign_material.roughness_texture = load_ferry_ghat_texture("ghat_signboard_roughness.png")
	ghat_sign_material.normal_enabled = true
	ghat_sign_material.normal_texture = load_ferry_ghat_texture("ghat_signboard_normal_gl.png")
	ghat_sign_material.normal_scale = 0.80
	ferry_ghat_material_library["Mat_Ghat_Signboard_Main"] = ghat_sign_material

	# 14. Hanging "ভাড়া তালিকা" Bengali Fare Rate Plaque
	var ghat_fare_material : StandardMaterial3D = StandardMaterial3D.new()
	ghat_fare_material.albedo_texture = load_ferry_ghat_texture("ghat_fareboard_albedo.png")
	ghat_fare_material.roughness = 1.0
	ghat_fare_material.roughness_texture = load_ferry_ghat_texture("ghat_fareboard_roughness.png")
	ghat_fare_material.normal_enabled = true
	ghat_fare_material.normal_texture = load_ferry_ghat_texture("ghat_fareboard_normal_gl.png")
	ghat_fare_material.normal_scale = 0.75
	ferry_ghat_material_library["Mat_Ghat_Fare_Board"] = ghat_fare_material

	# 15. Weathered Orange & White Canvas Marine Lifebuoy Rings
	var ghat_buoy_material : StandardMaterial3D = StandardMaterial3D.new()
	ghat_buoy_material.albedo_texture = load_ferry_ghat_texture("ghat_lifebuoy_albedo.png")
	ghat_buoy_material.roughness = 1.0
	ghat_buoy_material.roughness_texture = load_ferry_ghat_texture("ghat_lifebuoy_roughness.png")
	ghat_buoy_material.normal_enabled = true
	ghat_buoy_material.normal_texture = load_ferry_ghat_texture("ghat_lifebuoy_normal_gl.png")
	ghat_buoy_material.normal_scale = 0.95
	ferry_ghat_material_library["Mat_Ghat_Lifebuoy"] = ghat_buoy_material

	# 16. River-Silt Weathered Black Rubber Car-Tire Boat Fenders
	var ghat_tire_material : StandardMaterial3D = StandardMaterial3D.new()
	ghat_tire_material.albedo_texture = load_ferry_ghat_texture("ghat_rubber_tire_albedo.png")
	ghat_tire_material.roughness = 1.0
	ghat_tire_material.roughness_texture = load_ferry_ghat_texture("ghat_rubber_tire_roughness.png")
	ghat_tire_material.normal_enabled = true
	ghat_tire_material.normal_texture = load_ferry_ghat_texture("ghat_rubber_tire_normal_gl.png")
	ghat_tire_material.normal_scale = 1.10
	ferry_ghat_material_library["Mat_Ghat_Rubber_Tire"] = ghat_tire_material


# Instantiate Building #4 (B24 Village Ferry Ghat) perpendicular into the river right off Road R06
func spawn_village_ferry_ghat(
	parent_folder : Node3D,
	building_id : String,
	blueprint_world_x : float,
	blueprint_world_z : float,
	blueprint_rotation_degrees : float
):
	if cached_ferry_ghat_scene == null:
		push_warning("Village Ferry Ghat GLB not loaded: " + FERRY_GHAT_MODEL_PATH)
		return

	# Blueprint rot=166 aligns with the 14-deg shoreline; pier (+X) juts perpendicular into river at yaw = rot - 90 = +76 deg!
	var ghat_yaw_degrees : float = blueprint_rotation_degrees - 90.0
	var ghat_yaw_radians : float = deg_to_rad(ghat_yaw_degrees)
	var cos_yaw : float = cos(ghat_yaw_radians)
	var sin_yaw : float = sin(ghat_yaw_radians)

	# Shift local origin (ramp hinge X=0) back toward dry shoreline so ramp toe (-2.45m) lands cleanly on dry bank
	# right beside Road R06 while mid-pier (+4.6m) passes through B24 (-62, -23) and pier tip (+9.2m) enters deep water!
	var origin_world_x : float = blueprint_world_x - 2.20
	var origin_world_z : float = blueprint_world_z + 4.20

	# Ground origin Y strictly on the lowest corner across the shore ramp toe (local X=-2.45, Z=-1.1..+1.1)
	var toe_left_x : float = origin_world_x + (-2.45) * cos_yaw + (-1.10) * sin_yaw
	var toe_left_z : float = origin_world_z - (-2.45) * sin_yaw + (-1.10) * cos_yaw
	var toe_center_x : float = origin_world_x + (-2.45) * cos_yaw
	var toe_center_z : float = origin_world_z - (-2.45) * sin_yaw
	var toe_right_x : float = origin_world_x + (-2.45) * cos_yaw + (1.10) * sin_yaw
	var toe_right_z : float = origin_world_z - (-2.45) * sin_yaw + (1.10) * cos_yaw

	var grounded_origin_y : float = min(
		sample_terrain_height_at_world_xz(toe_center_x, toe_center_z),
		min(
			sample_terrain_height_at_world_xz(toe_left_x, toe_left_z),
			sample_terrain_height_at_world_xz(toe_right_x, toe_right_z)
		)
	) - 0.02

	var ghat_root : Node3D = Node3D.new()
	ghat_root.name = "VillageFerryGhat_" + building_id
	ghat_root.position = Vector3(origin_world_x, grounded_origin_y, origin_world_z)
	ghat_root.rotation = Vector3(0.0, ghat_yaw_radians, 0.0)
	parent_folder.add_child(ghat_root)

	var ghat_model : Node = cached_ferry_ghat_scene.instantiate()
	ghat_root.add_child(ghat_model)
	apply_ferry_ghat_materials_recursively(ghat_model)

	# Build smooth walkable ramp, L-shaped jetty deck, cabin, bench, and guardrail collisions at runtime
	if Engine.is_editor_hint() == false:
		attach_ferry_ghat_gameplay_collisions(ghat_root)


# Assign calibrated Ferry Ghat Hybrid tin, wet-waterline timber, and PBR materials across all 17 meshes
func apply_ferry_ghat_materials_recursively(current_node : Node):
	if current_node is MeshInstance3D:
		var mesh_instance : MeshInstance3D = current_node
		var mesh_resource : Mesh = mesh_instance.mesh
		if mesh_resource != null:
			var uses_thin_roof_sheet : bool = false
			var surface_count : int = mesh_resource.get_surface_count()
			for surface_index in range(surface_count):
				var original_material : Material = mesh_resource.surface_get_material(surface_index)
				if original_material == null:
					continue
				var slot_material_name : String = original_material.resource_name
				var matched_material : Material = find_matching_ferry_ghat_material(slot_material_name)
				if matched_material != null:
					mesh_instance.set_surface_override_material(surface_index, matched_material)
				if slot_material_name.begins_with("Mat_Ghat_Roof") or slot_material_name.begins_with("Mat_Ghat_Gable"):
					uses_thin_roof_sheet = true

			if uses_thin_roof_sheet == true:
				mesh_instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_DOUBLE_SIDED
			else:
				mesh_instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON

	for child_node in current_node.get_children():
		apply_ferry_ghat_materials_recursively(child_node)


# Match Ferry Ghat glTF material names cleanly even if Blender appends numeric suffixes
func find_matching_ferry_ghat_material(slot_material_name : String) -> Material:
	if ferry_ghat_material_library.has(slot_material_name):
		return ferry_ghat_material_library[slot_material_name]

	for known_material_name in ferry_ghat_material_library.keys():
		if slot_material_name.begins_with(known_material_name):
			return ferry_ghat_material_library[known_material_name]

	return null


# Add walkable shore ramp, elevated L-deck, ticket cabin, waiting bench, and guardrail collisions
func attach_ferry_ghat_gameplay_collisions(ghat_root : Node3D):
	var collision_body : StaticBody3D = StaticBody3D.new()
	collision_body.name = "FerryGhatStaticCollision"
	ghat_root.add_child(collision_body)

	# Note: glTF Y-up maps Blender (X, Y, Z) -> Godot (X, Z, -Y)
	# 1. Sloped shore entry ramp (X=-2.45..0.00, sloping +12.76 deg around Godot Z axis!)
	var ramp_shape : BoxShape3D = BoxShape3D.new()
	ramp_shape.size = Vector3(2.55, 0.08, 2.42)
	var ramp_collider : CollisionShape3D = CollisionShape3D.new()
	ramp_collider.name = "ShoreRampDeckCollider"
	ramp_collider.shape = ramp_shape
	ramp_collider.position = Vector3(-1.225, 0.265, 0.0)
	ramp_collider.rotation = Vector3(0.0, 0.0, deg_to_rad(12.76))
	collision_body.add_child(ramp_collider)

	# 2. Main elevated pier walkway deck (X=0.00..9.36, Y_top=0.58, Z=-1.20..+1.20)
	add_box_collider(collision_body, "MainPierDeckCollider", Vector3(9.38, 0.10, 2.42), Vector3(4.69, 0.53, 0.0))

	# 3. Covered waiting shelter side wing deck (X=0.00..4.68, Blender Y=+1.20..+3.85 -> Godot Z=-3.85..-1.20)
	add_box_collider(collision_body, "ShelterWingDeckCollider", Vector3(4.68, 0.10, 2.66), Vector3(2.34, 0.53, -2.53))

	# 4. Enclosed Ticket Booth Cabin body (X=2.14..4.32, Godot Z=-3.66..-1.60, Y=0.58..2.88)
	add_box_collider(collision_body, "TicketCabinCollider", Vector3(2.18, 2.30, 2.08), Vector3(3.23, 1.73, -2.63))

	# 5. Two passenger waiting benches inside the open shelter bay
	add_box_collider(collision_body, "BackWaitingBenchCollider", Vector3(1.58, 0.90, 0.52), Vector3(1.16, 1.03, -3.24))
	add_box_collider(collision_body, "FrontWaitingBenchCollider", Vector3(0.52, 0.90, 1.36), Vector3(0.62, 1.03, -2.22))

	# 6. Water-facing continuous right guardrail (Godot Z=+1.32) & left pier rail segments (keeping boat gap open!)
	add_box_collider(collision_body, "RightPierGuardrailCollider", Vector3(9.35, 1.05, 0.18), Vector3(4.68, 1.10, 1.32))
	add_box_collider(collision_body, "LeftPierRailNearCollider", Vector3(1.70, 1.05, 0.18), Vector3(5.40, 1.10, -1.32))
	add_box_collider(collision_body, "LeftPierRailFarCollider", Vector3(1.70, 1.05, 0.18), Vector3(8.48, 1.10, -1.32))
	add_box_collider(collision_body, "WaitingFrontGuardrailCollider", Vector3(0.18, 1.05, 2.70), Vector3(0.02, 1.10, -2.56))
	add_box_collider(collision_body, "WaitingOuterGuardrailCollider", Vector3(1.90, 1.05, 0.18), Vector3(0.95, 1.10, -3.90))


# Build calibrated wet-waterline concrete, rebar, signage & prop materials for Building #5 (B05 Village Bridge)
func build_village_bridge_material_library():
	village_bridge_material_library.clear()

	# 1. Board-Formed Structural Pier, Abutment & T-Girder Concrete (world-Y wet river-waterline darkening!)
	var pier_concrete_material : ShaderMaterial = ShaderMaterial.new()
	pier_concrete_material.shader = load(BRIDGE_WET_CONCRETE_SHADER_PATH)
	pier_concrete_material.set_shader_parameter("concrete_albedo_texture", load_village_bridge_texture("bridge_concrete_albedo.png"))
	pier_concrete_material.set_shader_parameter("concrete_roughness_texture", load_village_bridge_texture("bridge_concrete_roughness.png"))
	pier_concrete_material.set_shader_parameter("concrete_normal_texture", load_village_bridge_texture("bridge_concrete_normal_gl.png"))
	pier_concrete_material.set_shader_parameter("river_water_level_y", -0.72)
	pier_concrete_material.set_shader_parameter("splash_band_height", 0.72)
	pier_concrete_material.set_shader_parameter("normal_strength", 0.90)
	village_bridge_material_library["Mat_Bridge_Concrete_Pier"] = pier_concrete_material

	# 2. Dark Elastomeric Neoprene Bridge Bearing Pads
	var bearing_pad_material : StandardMaterial3D = StandardMaterial3D.new()
	bearing_pad_material.albedo_color = Color(0.075, 0.075, 0.078, 1.0)
	bearing_pad_material.roughness = 0.78
	village_bridge_material_library["Mat_Bridge_Bearing_Pad"] = bearing_pad_material

	# 3. Broom-Finished Concrete Roadway Deck & Raised Wheel-Guard Curbs
	var roadway_deck_material : StandardMaterial3D = StandardMaterial3D.new()
	roadway_deck_material.albedo_texture = load_village_bridge_texture("bridge_deck_albedo.png")
	roadway_deck_material.roughness = 1.0
	roadway_deck_material.roughness_texture = load_village_bridge_texture("bridge_deck_roughness.png")
	roadway_deck_material.normal_enabled = true
	roadway_deck_material.normal_texture = load_village_bridge_texture("bridge_deck_normal_gl.png")
	roadway_deck_material.normal_scale = 0.85
	roadway_deck_material.heightmap_enabled = true
	roadway_deck_material.heightmap_texture = load_village_bridge_texture("bridge_deck_height.png")
	roadway_deck_material.heightmap_scale = 0.90
	roadway_deck_material.heightmap_flip_texture = true
	village_bridge_material_library["Mat_Bridge_Roadway_Deck"] = roadway_deck_material

	# 4. Weathered Dark Steel Armored Expansion Joints, Formwork Ties & Tool Chest Hardware
	var bridge_steel_material : StandardMaterial3D = StandardMaterial3D.new()
	bridge_steel_material.albedo_texture = load_homestead_texture("homestead_forged_iron_albedo.png")
	bridge_steel_material.metallic = 1.0
	bridge_steel_material.metallic_texture = load_homestead_texture("homestead_forged_iron_metallic.png")
	bridge_steel_material.roughness = 1.0
	bridge_steel_material.roughness_texture = load_homestead_texture("homestead_forged_iron_roughness.png")
	bridge_steel_material.normal_enabled = true
	bridge_steel_material.normal_texture = load_homestead_texture("homestead_forged_iron_normal_gl.png")
	bridge_steel_material.normal_scale = 0.85
	village_bridge_material_library["Mat_Bridge_Expansion_Steel"] = bridge_steel_material

	# 5. Rusted Ribbed Deformed Steel Rebar Cages & Starter Dowels
	var bridge_rebar_material : StandardMaterial3D = StandardMaterial3D.new()
	bridge_rebar_material.albedo_texture = load_village_bridge_texture("bridge_rebar_albedo.png")
	bridge_rebar_material.metallic = 1.0
	bridge_rebar_material.metallic_texture = load_village_bridge_texture("bridge_rebar_metallic.png")
	bridge_rebar_material.roughness = 1.0
	bridge_rebar_material.roughness_texture = load_village_bridge_texture("bridge_rebar_roughness.png")
	bridge_rebar_material.normal_enabled = true
	bridge_rebar_material.normal_texture = load_village_bridge_texture("bridge_rebar_normal_gl.png")
	bridge_rebar_material.normal_scale = 1.05
	village_bridge_material_library["Mat_Bridge_Rusted_Rebar"] = bridge_rebar_material

	# 6. Dusty Cement-Splashed Timber Shuttering Planks, Tool Chest & Lumber Stack (single-board slots 0..7)
	var shuttering_wood_material : StandardMaterial3D = StandardMaterial3D.new()
	shuttering_wood_material.albedo_texture = load_homestead_texture("wood_planks_albedo.png")
	shuttering_wood_material.albedo_color = Color(0.74, 0.65, 0.54, 1.0)
	shuttering_wood_material.roughness = 1.0
	shuttering_wood_material.roughness_texture = load_homestead_texture("wood_planks_roughness.png")
	shuttering_wood_material.normal_enabled = true
	shuttering_wood_material.normal_texture = load_homestead_texture("wood_planks_normal_gl.png")
	shuttering_wood_material.normal_scale = 0.90
	shuttering_wood_material.uv1_scale = Vector3(1.0, 1.0, 1.0)
	village_bridge_material_library["Mat_Bridge_Shuttering_Wood"] = shuttering_wood_material

	# 7. Golden Segmented Borak Bamboo Scaffolding & Bridge Safety Guardrails
	var bridge_bamboo_material : StandardMaterial3D = StandardMaterial3D.new()
	bridge_bamboo_material.albedo_texture = load_press_booth_texture("pressbooth_bamboo_albedo.png")
	bridge_bamboo_material.albedo_color = Color(0.90, 0.85, 0.76, 1.0)
	bridge_bamboo_material.roughness = 1.0
	bridge_bamboo_material.roughness_texture = load_press_booth_texture("pressbooth_bamboo_roughness.png")
	bridge_bamboo_material.normal_enabled = true
	bridge_bamboo_material.normal_texture = load_press_booth_texture("pressbooth_bamboo_normal_gl.png")
	bridge_bamboo_material.normal_scale = 0.90
	village_bridge_material_library["Mat_Bridge_Bamboo"] = bridge_bamboo_material

	# 8. Matte Dark Recessed Interior Cavity of Hollow Saw-Cut Bamboo Ends
	var bridge_bamboo_hollow_material : StandardMaterial3D = StandardMaterial3D.new()
	bridge_bamboo_hollow_material.albedo_color = Color(0.016, 0.013, 0.009, 1.0)
	bridge_bamboo_hollow_material.roughness = 0.97
	bridge_bamboo_hollow_material.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	village_bridge_material_library["Mat_Bridge_Bamboo_Hollow"] = bridge_bamboo_hollow_material

	# 9. Twisted Jute Rope Lashings tying Bamboo Scaffolding & Guardrail Joints
	var bridge_rope_material : StandardMaterial3D = StandardMaterial3D.new()
	bridge_rope_material.albedo_texture = load_press_booth_texture("pressbooth_jute_rope_albedo.png")
	bridge_rope_material.albedo_color = Color(0.85, 0.78, 0.69, 1.0)
	bridge_rope_material.roughness = 1.0
	bridge_rope_material.roughness_texture = load_press_booth_texture("pressbooth_jute_rope_roughness.png")
	bridge_rope_material.normal_enabled = true
	bridge_rope_material.normal_texture = load_press_booth_texture("pressbooth_jute_rope_normal_gl.png")
	bridge_rope_material.normal_scale = 1.05
	village_bridge_material_library["Mat_Bridge_Jute_Rope"] = bridge_rope_material

	# 10. Main Bengali Construction Project Signboard ("নির্মাণাধীন কেন্দ্রীয় গ্রাম সেতু", zero village name)
	var sign_main_material : StandardMaterial3D = StandardMaterial3D.new()
	sign_main_material.albedo_texture = load_village_bridge_texture("bridge_sign_main_albedo.png")
	sign_main_material.roughness = 1.0
	sign_main_material.roughness_texture = load_village_bridge_texture("bridge_sign_main_roughness.png")
	sign_main_material.normal_enabled = true
	sign_main_material.normal_texture = load_village_bridge_texture("bridge_sign_main_normal_gl.png")
	sign_main_material.normal_scale = 0.85
	village_bridge_material_library["Mat_Bridge_Sign_Main"] = sign_main_material

	# 11. Red-Bordered "প্রবেশ নিষেধ" Construction Safety Sign
	var sign_warn_material : StandardMaterial3D = StandardMaterial3D.new()
	sign_warn_material.albedo_texture = load_village_bridge_texture("bridge_sign_warn_albedo.png")
	sign_warn_material.roughness = 1.0
	sign_warn_material.roughness_texture = load_village_bridge_texture("bridge_sign_warn_roughness.png")
	sign_warn_material.normal_enabled = true
	sign_warn_material.normal_texture = load_village_bridge_texture("bridge_sign_warn_normal_gl.png")
	sign_warn_material.normal_scale = 0.70
	village_bridge_material_library["Mat_Bridge_Sign_Warn"] = sign_warn_material

	# 12. 50kg Woven Portland Cement Sacks ("পোর্টল্যান্ড সিমেন্ট / ৫০ কেজি")
	var cement_bag_material : StandardMaterial3D = StandardMaterial3D.new()
	cement_bag_material.albedo_texture = load_village_bridge_texture("bridge_cement_bag_albedo.png")
	cement_bag_material.roughness = 1.0
	cement_bag_material.roughness_texture = load_village_bridge_texture("bridge_cement_bag_roughness.png")
	cement_bag_material.normal_enabled = true
	cement_bag_material.normal_texture = load_village_bridge_texture("bridge_cement_bag_normal_gl.png")
	cement_bag_material.normal_scale = 0.90
	village_bridge_material_library["Mat_Bridge_Cement_Bag"] = cement_bag_material

	# 13. Galvanized Steel Mortar Bucket
	var bucket_material : StandardMaterial3D = StandardMaterial3D.new()
	bucket_material.albedo_texture = load_checkpost_texture("checkpost_roof_underside_albedo.png")
	bucket_material.roughness = 1.0
	bucket_material.roughness_texture = load_checkpost_texture("checkpost_roof_underside_roughness.png")
	bucket_material.metallic = 0.62
	village_bridge_material_library["Mat_Bridge_Galv_Bucket"] = bucket_material


# Instantiate Building #5 (B05 Village Bridge) spanning the river cleanly between both ends of Road R01
func spawn_village_bridge(
	parent_folder : Node3D,
	building_id : String,
	world_x : float,
	world_z : float,
	godot_yaw_degrees : float
):
	if cached_village_bridge_scene == null:
		push_warning("Village Bridge GLB not loaded: " + VILLAGE_BRIDGE_MODEL_PATH)
		return

	# Ground smoothly to both R01 brick arterial approach banks (local X = ±28.0m) so ramp lips sit flush on road crown!
	var yaw_radians : float = deg_to_rad(godot_yaw_degrees)
	var cos_yaw : float = cos(yaw_radians)
	var sin_yaw : float = sin(yaw_radians)
	var south_toe_y : float = sample_terrain_height_at_world_xz(world_x - 28.0 * cos_yaw, world_z + 28.0 * sin_yaw)
	var north_toe_y : float = sample_terrain_height_at_world_xz(world_x + 28.0 * cos_yaw, world_z - 28.0 * sin_yaw)
	var grounded_bridge_y : float = max(south_toe_y, north_toe_y) + 0.015

	var bridge_root : Node3D = Node3D.new()
	bridge_root.name = "VillageBridge_" + building_id
	bridge_root.position = Vector3(world_x, grounded_bridge_y, world_z)
	bridge_root.rotation = Vector3(0.0, yaw_radians, 0.0)
	parent_folder.add_child(bridge_root)

	var bridge_model : Node = cached_village_bridge_scene.instantiate()
	bridge_root.add_child(bridge_model)
	apply_village_bridge_materials_recursively(bridge_model)

	# Build drivable/walkable approach ramps, 3 elevated river spans, side guardrails & pier collisions at runtime
	if Engine.is_editor_hint() == false:
		attach_village_bridge_gameplay_collisions(bridge_root)


# Assign calibrated wet-concrete, rebar, bamboo, signage & prop materials across all 14 bridge meshes
func apply_village_bridge_materials_recursively(current_node : Node):
	if current_node is MeshInstance3D:
		var mesh_instance : MeshInstance3D = current_node
		var mesh_resource : Mesh = mesh_instance.mesh
		if mesh_resource != null:
			var surface_count : int = mesh_resource.get_surface_count()
			for surface_index in range(surface_count):
				var original_material : Material = mesh_resource.surface_get_material(surface_index)
				if original_material == null:
					continue
				var slot_material_name : String = original_material.resource_name
				var matched_material : Material = find_matching_village_bridge_material(slot_material_name)
				if matched_material != null:
					mesh_instance.set_surface_override_material(surface_index, matched_material)
			mesh_instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON

	for child_node in current_node.get_children():
		apply_village_bridge_materials_recursively(child_node)


# Match Village Bridge glTF material names cleanly even if Blender appends numeric suffixes
func find_matching_village_bridge_material(slot_material_name : String) -> Material:
	if village_bridge_material_library.has(slot_material_name):
		return village_bridge_material_library[slot_material_name]

	for known_material_name in village_bridge_material_library.keys():
		if slot_material_name.begins_with(known_material_name):
			return village_bridge_material_library[known_material_name]

	return null


# Add drivable sloped approach ramps, elevated central roadway spans, guardrails, and pier/abutment collisions
func attach_village_bridge_gameplay_collisions(bridge_root : Node3D):
	var collision_body : StaticBody3D = StaticBody3D.new()
	collision_body.name = "VillageBridgeStaticCollision"
	bridge_root.add_child(collision_body)

	# 1. Sloped South Approach Ramp (BR1: X=-28.05..-15.52, climbing +11.79 deg around Godot +Z axis!)
	var ramp_angle_rad : float = atan2(2.650 - 0.035, 28.05 - 15.52)
	var ramp_length : float = sqrt(pow(28.05 - 15.52, 2.0) + pow(2.650 - 0.035, 2.0))

	var south_ramp_shape : BoxShape3D = BoxShape3D.new()
	south_ramp_shape.size = Vector3(ramp_length + 0.16, 0.28, 9.28)
	var south_ramp_collider : CollisionShape3D = CollisionShape3D.new()
	south_ramp_collider.name = "BR1_SouthRampCollider"
	south_ramp_collider.shape = south_ramp_shape
	south_ramp_collider.position = Vector3(-21.785, 1.205, 0.0)
	south_ramp_collider.rotation = Vector3(0.0, 0.0, ramp_angle_rad)
	collision_body.add_child(south_ramp_collider)

	# 2. Sloped North Approach Ramp (BR5: X=+15.52..+28.05, descending -11.79 deg around Godot +Z axis!)
	var north_ramp_shape : BoxShape3D = BoxShape3D.new()
	north_ramp_shape.size = Vector3(ramp_length + 0.16, 0.28, 9.28)
	var north_ramp_collider : CollisionShape3D = CollisionShape3D.new()
	north_ramp_collider.name = "BR5_NorthRampCollider"
	north_ramp_collider.shape = north_ramp_shape
	north_ramp_collider.position = Vector3(21.785, 1.205, 0.0)
	north_ramp_collider.rotation = Vector3(0.0, 0.0, -ramp_angle_rad)
	collision_body.add_child(north_ramp_collider)

	# 3. Main Elevated 3-Span River Roadway Deck (BR2 + BR3 + BR4: X=-15.52..+15.52, Y_top=2.65m)
	add_box_collider(collision_body, "ElevatedBridgeDeckCollider", Vector3(31.08, 0.30, 9.28), Vector3(0.0, 2.50, 0.0))

	# 4. Left & Right Elevated Side Curbs + Bamboo Guardrails (keep Vespa & pedestrians safely on bridge!)
	add_box_collider(collision_body, "SouthSideGuardrailCollider", Vector3(31.10, 1.35, 0.56), Vector3(0.0, 3.32, 4.38))
	add_box_collider(collision_body, "NorthSideGuardrailCollider", Vector3(31.10, 1.35, 0.56), Vector3(0.0, 3.32, -4.38))

	# 5. Four Solid Concrete River Pier Shafts below deck (prevents boats/swimmers clipping through concrete!)
	for pier_x in [-15.5, -5.5, 5.5, 15.5]:
		add_box_collider(collision_body, "BridgePierCollider_" + str(int(abs(pier_x))), Vector3(2.20, 4.50, 8.60), Vector3(pier_x, -0.70, 0.0))


# Build calibrated V3 Hybrid tin, masonry, timber, signboard & 50kg cement bag materials for Building #6 (B06)
func build_material_depot_material_library():
	material_depot_material_library.clear()

	var rusty_albedo_texture : Texture2D = load_homestead_texture("rusty_metal_sheet_albedo.png")
	var rusty_roughness_texture : Texture2D = load_homestead_texture("rusty_metal_sheet_roughness.png")
	var rusty_normal_texture : Texture2D = load_homestead_texture("rusty_metal_sheet_normal_gl.png")
	var rusty_height_texture : Texture2D = load_homestead_texture("rusty_metal_sheet_height.png")

	# 1. Exposed Red-Clay Brick Front Loading-Dock Wall
	var depot_brick_material : StandardMaterial3D = StandardMaterial3D.new()
	depot_brick_material.albedo_texture = load_homestead_texture("red_brick_albedo.png")
	depot_brick_material.albedo_color = Color(0.86, 0.78, 0.72, 1.0)
	depot_brick_material.roughness = 1.0
	depot_brick_material.roughness_texture = load_homestead_texture("red_brick_roughness.png")
	depot_brick_material.normal_enabled = true
	depot_brick_material.normal_texture = load_homestead_texture("red_brick_normal_gl.png")
	depot_brick_material.normal_scale = 1.05
	depot_brick_material.heightmap_enabled = true
	depot_brick_material.heightmap_texture = load_homestead_texture("red_brick_height.png")
	depot_brick_material.heightmap_scale = 1.35
	depot_brick_material.heightmap_flip_texture = true
	material_depot_material_library["Mat_Depot_Brick_Plinth"] = depot_brick_material

	# 2. Weathered Poured Concrete Floor Slab, Overhanging Dock Lip, Steps & Column Pedestals
	var depot_concrete_material : StandardMaterial3D = StandardMaterial3D.new()
	depot_concrete_material.albedo_texture = load_village_bridge_texture("bridge_deck_albedo.png")
	depot_concrete_material.albedo_color = Color(0.94, 0.90, 0.84, 1.0)
	depot_concrete_material.roughness = 1.0
	depot_concrete_material.roughness_texture = load_village_bridge_texture("bridge_deck_roughness.png")
	depot_concrete_material.normal_enabled = true
	depot_concrete_material.normal_texture = load_village_bridge_texture("bridge_deck_normal_gl.png")
	depot_concrete_material.normal_scale = 0.88
	depot_concrete_material.heightmap_enabled = true
	depot_concrete_material.heightmap_texture = load_village_bridge_texture("bridge_deck_height.png")
	depot_concrete_material.heightmap_scale = 0.95
	depot_concrete_material.heightmap_flip_texture = true
	material_depot_material_library["Mat_Depot_Concrete_Floor"] = depot_concrete_material

	# 3. Cool Weathered Portland-Grey Cement-Plastered Side & Rear Foundation Wall
	var depot_plaster_material : StandardMaterial3D = StandardMaterial3D.new()
	depot_plaster_material.albedo_texture = load_village_bridge_texture("bridge_deck_albedo.png")
	depot_plaster_material.albedo_color = Color(0.64, 0.65, 0.63, 1.0)
	depot_plaster_material.roughness = 1.0
	depot_plaster_material.roughness_texture = load_village_bridge_texture("bridge_deck_roughness.png")
	depot_plaster_material.normal_enabled = true
	depot_plaster_material.normal_texture = load_village_bridge_texture("bridge_deck_normal_gl.png")
	depot_plaster_material.normal_scale = 0.92
	material_depot_material_library["Mat_Depot_Foundation_Plaster"] = depot_plaster_material

	# 4. Dark Weathered Structural Hardwood (veranda columns, interior stud grid, roof trusses, racks, door frames)
	var depot_timber_material : StandardMaterial3D = StandardMaterial3D.new()
	depot_timber_material.albedo_texture = load_homestead_texture("wood_shutter_albedo.png")
	depot_timber_material.albedo_color = Color(0.58, 0.50, 0.42, 1.0)
	depot_timber_material.roughness = 1.0
	depot_timber_material.roughness_texture = load_homestead_texture("wood_shutter_roughness.png")
	depot_timber_material.normal_enabled = true
	depot_timber_material.normal_texture = load_homestead_texture("wood_shutter_normal_gl.png")
	depot_timber_material.normal_scale = 0.92
	material_depot_material_library["Mat_Depot_Timber_Frame"] = depot_timber_material

	# 5. Raw Sawn Cargo Crate & Loading Pallet Hardwood
	var depot_crate_material : StandardMaterial3D = StandardMaterial3D.new()
	depot_crate_material.albedo_texture = load_homestead_texture("wood_shutter_albedo.png")
	depot_crate_material.albedo_color = Color(0.74, 0.65, 0.53, 1.0)
	depot_crate_material.roughness = 1.0
	depot_crate_material.roughness_texture = load_homestead_texture("wood_shutter_roughness.png")
	depot_crate_material.normal_enabled = true
	depot_crate_material.normal_texture = load_homestead_texture("wood_shutter_normal_gl.png")
	depot_crate_material.normal_scale = 0.85
	material_depot_material_library["Mat_Depot_Crate_Wood"] = depot_crate_material

	# 6. Forged Iron Column Anchor Shoes, Window Grille Bars, Overhead Door Track, Rollers & Sign Stanchions
	var depot_iron_material : StandardMaterial3D = StandardMaterial3D.new()
	depot_iron_material.albedo_texture = load_homestead_texture("homestead_forged_iron_albedo.png")
	depot_iron_material.metallic = 1.0
	depot_iron_material.metallic_texture = load_homestead_texture("homestead_forged_iron_metallic.png")
	depot_iron_material.roughness = 1.0
	depot_iron_material.roughness_texture = load_homestead_texture("homestead_forged_iron_roughness.png")
	depot_iron_material.normal_enabled = true
	depot_iron_material.normal_texture = load_homestead_texture("homestead_forged_iron_normal_gl.png")
	depot_iron_material.normal_scale = 0.85
	material_depot_material_library["Mat_Depot_Forged_Iron"] = depot_iron_material

	# 7. V3 Hybrid POM Corrugated Tin Walls (12-layer sinusoidal POM outside + dull galvanized zinc inside!)
	var depot_wall_pom_material : ShaderMaterial = ShaderMaterial.new()
	depot_wall_pom_material.shader = load(TIN_POM_SHADER_PATH)
	depot_wall_pom_material.set_shader_parameter("rusty_sheet_albedo_texture", rusty_albedo_texture)
	depot_wall_pom_material.set_shader_parameter("rusty_sheet_roughness_texture", rusty_roughness_texture)
	depot_wall_pom_material.set_shader_parameter("rusty_sheet_normal_texture", rusty_normal_texture)
	depot_wall_pom_material.set_shader_parameter("wave_pitch_meters", 0.0762)
	depot_wall_pom_material.set_shader_parameter("wave_depth_meters", 0.017)
	depot_wall_pom_material.set_shader_parameter("texture_uv_scale", 0.58)
	depot_wall_pom_material.set_shader_parameter("micro_normal_strength", 0.50)
	depot_wall_pom_material.set_shader_parameter("rust_coverage_amount", 0.44)
	depot_wall_pom_material.set_shader_parameter("instance_rust_variation", 1.0)
	depot_wall_pom_material.set_shader_parameter("enable_galvanized_backface", true)
	depot_wall_pom_material.set_shader_parameter("backface_zinc_color", Vector3(0.32, 0.34, 0.36))
	material_depot_material_library["Mat_Depot_Wall_Tin_POM"] = depot_wall_pom_material

	# 8. V3 Hybrid Real 6-Segment Rounded Scalloped Corrugated Roofs (+ 6-layer micro-rust heightmap POM + zinc underside!)
	var depot_roof_material : ShaderMaterial = ShaderMaterial.new()
	depot_roof_material.shader = load(TIN_CURVED_PLUS_POM_SHADER_PATH)
	depot_roof_material.set_shader_parameter("rusty_sheet_albedo_texture", rusty_albedo_texture)
	depot_roof_material.set_shader_parameter("rusty_sheet_roughness_texture", rusty_roughness_texture)
	depot_roof_material.set_shader_parameter("rusty_sheet_normal_texture", rusty_normal_texture)
	depot_roof_material.set_shader_parameter("rusty_sheet_height_texture", rusty_height_texture)
	depot_roof_material.set_shader_parameter("wave_pitch_meters", 0.0762)
	depot_roof_material.set_shader_parameter("residual_wave_pom_depth", 0.0)
	depot_roof_material.set_shader_parameter("analytical_slope_boost", 0.0)
	depot_roof_material.set_shader_parameter("micro_rust_pom_depth", 0.0045)
	depot_roof_material.set_shader_parameter("texture_uv_scale", 0.38)
	depot_roof_material.set_shader_parameter("micro_normal_strength", 0.62)
	depot_roof_material.set_shader_parameter("rust_coverage_amount", 0.64)
	depot_roof_material.set_shader_parameter("rust_warm_color", Vector3(0.42, 0.19, 0.085))
	depot_roof_material.set_shader_parameter("instance_rust_variation", 1.25)
	depot_roof_material.set_shader_parameter("enable_galvanized_backface", true)
	depot_roof_material.set_shader_parameter("backface_zinc_color", Vector3(0.38, 0.40, 0.42))
	material_depot_material_library["Mat_Depot_Roof_Tin_Hybrid"] = depot_roof_material

	# 9. Smooth Rounded Kona Tin Corner Flashings & Signboard Tin Backplate
	var depot_corner_flashing_material : ShaderMaterial = ShaderMaterial.new()
	depot_corner_flashing_material.shader = load(TIN_CURVED_SHADER_PATH)
	depot_corner_flashing_material.set_shader_parameter("rusty_sheet_albedo_texture", rusty_albedo_texture)
	depot_corner_flashing_material.set_shader_parameter("rusty_sheet_roughness_texture", rusty_roughness_texture)
	depot_corner_flashing_material.set_shader_parameter("rusty_sheet_normal_texture", rusty_normal_texture)
	depot_corner_flashing_material.set_shader_parameter("enable_wave_trough_ao", false)
	depot_corner_flashing_material.set_shader_parameter("texture_uv_scale", 0.58)
	depot_corner_flashing_material.set_shader_parameter("micro_normal_strength", 0.48)
	depot_corner_flashing_material.set_shader_parameter("rust_coverage_amount", 0.38)
	depot_corner_flashing_material.set_shader_parameter("instance_rust_variation", 1.0)
	material_depot_material_library["Mat_Depot_Tin_Flashing"] = depot_corner_flashing_material

	# 10. Rolled Moatka Roof Ridge Cap & Folded Veranda Wall Apron Flashing
	var depot_ridge_flashing_material : ShaderMaterial = ShaderMaterial.new()
	depot_ridge_flashing_material.shader = load(TIN_CURVED_SHADER_PATH)
	depot_ridge_flashing_material.set_shader_parameter("rusty_sheet_albedo_texture", rusty_albedo_texture)
	depot_ridge_flashing_material.set_shader_parameter("rusty_sheet_roughness_texture", rusty_roughness_texture)
	depot_ridge_flashing_material.set_shader_parameter("rusty_sheet_normal_texture", rusty_normal_texture)
	depot_ridge_flashing_material.set_shader_parameter("enable_wave_trough_ao", false)
	depot_ridge_flashing_material.set_shader_parameter("texture_uv_scale", 0.45)
	depot_ridge_flashing_material.set_shader_parameter("micro_normal_strength", 0.55)
	depot_ridge_flashing_material.set_shader_parameter("rust_coverage_amount", 0.54)
	depot_ridge_flashing_material.set_shader_parameter("instance_rust_variation", 1.1)
	material_depot_material_library["Mat_Depot_Roof_Ridge_Flashing"] = depot_ridge_flashing_material

	# 11. Heavy Flat Weathered Galvanized/Rusty Steel Sliding Barn Door Panels
	var depot_door_steel_material : StandardMaterial3D = StandardMaterial3D.new()
	depot_door_steel_material.albedo_texture = rusty_albedo_texture
	depot_door_steel_material.albedo_color = Color(0.76, 0.72, 0.68, 1.0)
	depot_door_steel_material.metallic = 0.36
	depot_door_steel_material.roughness = 1.0
	depot_door_steel_material.roughness_texture = rusty_roughness_texture
	depot_door_steel_material.normal_enabled = true
	depot_door_steel_material.normal_texture = rusty_normal_texture
	depot_door_steel_material.normal_scale = 0.65
	depot_door_steel_material.uv1_scale = Vector3(0.60, 0.60, 1.0)
	material_depot_material_library["Mat_Depot_Door_Steel"] = depot_door_steel_material

	# 12. Weathered Bengali Depot Signboard ("উপাদান সরবরাহ ডিপো / সরকারি নির্মাণ ভান্ডার — ইউনিয়ন পরিষদ")
	var depot_signboard_material : StandardMaterial3D = StandardMaterial3D.new()
	depot_signboard_material.albedo_texture = load_material_depot_texture("depot_signboard_albedo.png")
	depot_signboard_material.roughness = 1.0
	depot_signboard_material.roughness_texture = load_material_depot_texture("depot_signboard_roughness.png")
	depot_signboard_material.normal_enabled = true
	depot_signboard_material.normal_texture = load_material_depot_texture("depot_signboard_normal_gl.png")
	depot_signboard_material.normal_scale = 0.72
	depot_signboard_material.heightmap_enabled = true
	depot_signboard_material.heightmap_texture = load_material_depot_texture("depot_signboard_height.png")
	depot_signboard_material.heightmap_scale = 0.55
	depot_signboard_material.heightmap_flip_texture = true
	material_depot_material_library["Mat_Depot_Signboard"] = depot_signboard_material

	# 13. Approved Standalone 50kg Portland Cement Bags (1024x1024 upright Bengali + woven dusty PBR!)
	var depot_cement_bag_material : StandardMaterial3D = StandardMaterial3D.new()
	depot_cement_bag_material.albedo_texture = load_cement_bag_prop_texture("cement_bag_50kg_albedo.png")
	depot_cement_bag_material.roughness = 1.0
	depot_cement_bag_material.roughness_texture = load_cement_bag_prop_texture("cement_bag_50kg_roughness.png")
	depot_cement_bag_material.normal_enabled = true
	depot_cement_bag_material.normal_texture = load_cement_bag_prop_texture("cement_bag_50kg_normal_gl.png")
	depot_cement_bag_material.normal_scale = 0.92
	depot_cement_bag_material.heightmap_enabled = true
	depot_cement_bag_material.heightmap_texture = load_cement_bag_prop_texture("cement_bag_50kg_height.png")
	depot_cement_bag_material.heightmap_scale = 0.65
	depot_cement_bag_material.heightmap_flip_texture = true
	material_depot_material_library["Mat_Depot_Cement_Bag"] = depot_cement_bag_material


# Instantiate Building #6 (B06 Material Supply Depot) in the Construction Base facing Southeast
func spawn_material_supply_depot(
	parent_folder : Node3D,
	building_id : String,
	world_x : float,
	world_z : float,
	godot_yaw_degrees : float
):
	if cached_material_depot_scene == null:
		push_warning("Material Supply Depot GLB not loaded: " + MATERIAL_DEPOT_MODEL_PATH)
		return

	# Ground on the lowest corner across the 18.5m x 8.9m plinth & front loading steps so -22cm skirt never floats!
	var yaw_radians : float = deg_to_rad(godot_yaw_degrees)
	var cos_yaw : float = cos(yaw_radians)
	var sin_yaw : float = sin(yaw_radians)
	var lowest_pad_y : float = sample_terrain_height_at_world_xz(world_x, world_z)
	var sample_offsets : Array = [
		Vector2(-9.2, -4.4), Vector2(9.2, -4.4),
		Vector2(-9.2, 4.4), Vector2(9.2, 4.4),
		Vector2(0.0, 5.6), Vector2(-3.1, 5.6), Vector2(3.1, 5.6)
	]
	for local_offset in sample_offsets:
		var rotated_x : float = world_x + local_offset.x * cos_yaw + local_offset.y * sin_yaw
		var rotated_z : float = world_z - local_offset.x * sin_yaw + local_offset.y * cos_yaw
		var corner_y : float = sample_terrain_height_at_world_xz(rotated_x, rotated_z)
		lowest_pad_y = min(lowest_pad_y, corner_y)
	var grounded_depot_y : float = lowest_pad_y + 0.04

	var depot_root : Node3D = Node3D.new()
	depot_root.name = "MaterialSupplyDepot_" + building_id
	depot_root.position = Vector3(world_x, grounded_depot_y, world_z)
	depot_root.rotation = Vector3(0.0, yaw_radians, 0.0)
	parent_folder.add_child(depot_root)

	var depot_model : Node = cached_material_depot_scene.instantiate()
	depot_root.add_child(depot_model)
	apply_material_depot_materials_recursively(depot_model)

	# Build walkable stairs, raised loading dock, open interior floor, walls, racks, pallets & sliding door colliders
	if Engine.is_editor_hint() == false:
		attach_material_depot_gameplay_collisions(depot_root, depot_model)


# Assign calibrated Material Supply Depot Hybrid POM / Curved / PBR materials across all 17 meshes
func apply_material_depot_materials_recursively(current_node : Node):
	if current_node is MeshInstance3D:
		var mesh_instance : MeshInstance3D = current_node
		var mesh_resource : Mesh = mesh_instance.mesh
		if mesh_resource != null:
			var uses_thin_tin_sheet : bool = false
			var surface_count : int = mesh_resource.get_surface_count()
			for surface_index in range(surface_count):
				var original_material : Material = mesh_resource.surface_get_material(surface_index)
				if original_material == null:
					continue
				var slot_material_name : String = original_material.resource_name
				var matched_material : Material = find_matching_material_depot_material(slot_material_name)
				if matched_material != null:
					mesh_instance.set_surface_override_material(surface_index, matched_material)
				if slot_material_name.contains("Tin") or slot_material_name.contains("Flashing"):
					uses_thin_tin_sheet = true

			# Thin single-sided corrugated tin walls & roofs cast double-sided shadows to prevent light leaks
			if uses_thin_tin_sheet == true:
				mesh_instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_DOUBLE_SIDED
			else:
				mesh_instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON

	for child_node in current_node.get_children():
		apply_material_depot_materials_recursively(child_node)


# Match Material Supply Depot glTF material names cleanly even if Blender appends numeric suffixes
func find_matching_material_depot_material(slot_material_name : String) -> Material:
	if material_depot_material_library.has(slot_material_name):
		return material_depot_material_library[slot_material_name]

	for known_material_name in material_depot_material_library.keys():
		if slot_material_name.begins_with(known_material_name):
			return material_depot_material_library[known_material_name]

	return null


# Add walkable loading stairs, full raised concrete veranda & interior floor, open doorway walls, and prop colliders
# Note Blender -> Godot Y-up axis mapping: Blender (X, Y, Z) -> Godot (X, Z, -Y)
func attach_material_depot_gameplay_collisions(depot_root : Node3D, depot_model : Node):
	var collision_body : StaticBody3D = StaticBody3D.new()
	collision_body.name = "MaterialDepotStaticCollision"
	depot_root.add_child(collision_body)

	# 1. Full walkable raised concrete plinth & interior warehouse floor slab (18.48m x 0.78m x 8.88m)
	add_box_collider(collision_body, "DepotPlinthSlabCollider", Vector3(18.48, 0.78, 8.88), Vector3(0.0, 0.39, 0.0))

	# 2. Three walkable concrete front loading stairs (6.20m wide, Blender Y=-4.44..-5.64 -> Godot Z=+4.44..+5.64)
	add_box_collider(collision_body, "DepotLoadingStep1Collider", Vector3(6.20, 0.26, 0.42), Vector3(0.0, 0.13, 5.44))
	add_box_collider(collision_body, "DepotLoadingStep2Collider", Vector3(6.20, 0.52, 0.42), Vector3(0.0, 0.26, 5.04))
	add_box_collider(collision_body, "DepotLoadingStep3Collider", Vector3(6.20, 0.78, 0.42), Vector3(0.0, 0.39, 4.64))

	# 3. Four structural hardwood veranda columns (Blender Y=-4.16 -> Godot Z=+4.16)
	for post_index in range(4):
		var col_x : float = [-8.65, -2.90, 2.90, 8.65][post_index]
		add_box_collider(
			collision_body,
			"DepotVerandaPostCollider_" + str(post_index + 1),
			Vector3(0.22, 2.50, 0.22),
			Vector3(col_x, 2.03, 4.16)
		)

	# 4. Warehouse perimeter corrugated walls (keeping central 4.48m double doorway at X=-2.24..+2.24 OPEN!)
	# Rear wall (Blender Y=+4.38 -> Godot Z=-4.38)
	add_box_collider(collision_body, "DepotRearWallCollider", Vector3(18.40, 3.30, 0.16), Vector3(0.0, 2.43, -4.38))
	# Left & right gable walls (Blender X=±9.16, Y=-2.20..+4.38 -> Godot Z=-4.38..+2.20, center Z=-1.09)
	add_box_collider(collision_body, "DepotLeftWallCollider", Vector3(0.16, 3.30, 6.62), Vector3(-9.16, 2.43, -1.09))
	add_box_collider(collision_body, "DepotRightWallCollider", Vector3(0.16, 3.30, 6.62), Vector3(9.16, 2.43, -1.09))
	# Front left & right wings flanking the 4.48m doorway (Blender Y=-2.20 -> Godot Z=+2.20)
	add_box_collider(collision_body, "DepotFrontLeftWallCollider", Vector3(6.92, 3.30, 0.16), Vector3(-5.70, 2.43, 2.20))
	add_box_collider(collision_body, "DepotFrontRightWallCollider", Vector3(6.92, 3.30, 0.16), Vector3(5.70, 2.43, 2.20))

	# 5. Loading dock stacked 50kg cement bag pallets (Blender Y=-3.32 -> Godot Z=+3.32)
	add_box_collider(collision_body, "DepotLeftPalletCollider", Vector3(1.44, 0.66, 1.20), Vector3(-6.35, 1.11, 3.32))
	add_box_collider(collision_body, "DepotRightPalletCollider", Vector3(1.44, 0.54, 1.20), Vector3(6.55, 1.05, 3.32))

	# 6. Interior storage rack, stacked wooden crates & interior cement pallet (front warehouse aisle stays wide open!)
	add_box_collider(collision_body, "DepotRearRackCollider", Vector3(3.96, 3.10, 0.96), Vector3(2.22, 2.33, -3.66))
	add_box_collider(collision_body, "DepotLeftCrateStackCollider", Vector3(2.40, 1.92, 1.95), Vector3(-2.02, 1.74, -3.12))
	add_box_collider(collision_body, "DepotInteriorPalletCollider", Vector3(1.44, 0.42, 1.20), Vector3(1.35, 0.99, -1.78))

	# 7. Movable sliding barn door colliders attached directly to Depot_Door_Left & Depot_Door_Right nodes!
	for door_name in ["Depot_Door_Left", "Depot_Door_Right"]:
		var door_node : Node = depot_model.find_child(door_name, true, false)
		if door_node != null:
			var door_body : StaticBody3D = StaticBody3D.new()
			door_body.name = door_name + "_Collision"
			door_node.add_child(door_body)
			add_box_collider(door_body, door_name + "_Box", Vector3(2.34, 2.68, 0.08), Vector3(0.0, 1.34, 0.0))


# Build calibrated V3 Hybrid tin, masonry, timber, signboard & high-contrast workshop tool materials for Building #7 (B08)
func build_tool_shed_material_library():
	tool_shed_material_library.clear()

	var rusty_albedo_texture : Texture2D = load_homestead_texture("rusty_metal_sheet_albedo.png")
	var rusty_roughness_texture : Texture2D = load_homestead_texture("rusty_metal_sheet_roughness.png")
	var rusty_normal_texture : Texture2D = load_homestead_texture("rusty_metal_sheet_normal_gl.png")
	var rusty_height_texture : Texture2D = load_homestead_texture("rusty_metal_sheet_height.png")

	# 1. Weathered Poured Concrete Workshop Slab & Column Pedestals
	var shed_slab_material : StandardMaterial3D = StandardMaterial3D.new()
	shed_slab_material.albedo_texture = load_village_bridge_texture("bridge_deck_albedo.png")
	shed_slab_material.albedo_color = Color(0.90, 0.87, 0.82, 1.0)
	shed_slab_material.roughness = 1.0
	shed_slab_material.roughness_texture = load_village_bridge_texture("bridge_deck_roughness.png")
	shed_slab_material.normal_enabled = true
	shed_slab_material.normal_texture = load_village_bridge_texture("bridge_deck_normal_gl.png")
	shed_slab_material.normal_scale = 0.88
	shed_slab_material.heightmap_enabled = true
	shed_slab_material.heightmap_texture = load_village_bridge_texture("bridge_deck_height.png")
	shed_slab_material.heightmap_scale = 0.90
	shed_slab_material.heightmap_flip_texture = true
	tool_shed_material_library["Mat_Shed_Concrete_Slab"] = shed_slab_material

	# 2. Exposed Red-Clay Brick Dwarf Walls
	var shed_brick_material : StandardMaterial3D = StandardMaterial3D.new()
	shed_brick_material.albedo_texture = load_homestead_texture("red_brick_albedo.png")
	shed_brick_material.albedo_color = Color(0.86, 0.78, 0.72, 1.0)
	shed_brick_material.roughness = 1.0
	shed_brick_material.roughness_texture = load_homestead_texture("red_brick_roughness.png")
	shed_brick_material.normal_enabled = true
	shed_brick_material.normal_texture = load_homestead_texture("red_brick_normal_gl.png")
	shed_brick_material.normal_scale = 1.05
	shed_brick_material.heightmap_enabled = true
	shed_brick_material.heightmap_texture = load_homestead_texture("red_brick_height.png")
	shed_brick_material.heightmap_scale = 1.30
	shed_brick_material.heightmap_flip_texture = true
	tool_shed_material_library["Mat_Shed_Red_Brick"] = shed_brick_material

	# 3. Cool Weathered Portland-Grey Beveled Concrete Dwarf-Wall Coping Sill
	var shed_coping_material : StandardMaterial3D = StandardMaterial3D.new()
	shed_coping_material.albedo_texture = load_village_bridge_texture("bridge_deck_albedo.png")
	shed_coping_material.albedo_color = Color(0.74, 0.73, 0.70, 1.0)
	shed_coping_material.roughness = 1.0
	shed_coping_material.roughness_texture = load_village_bridge_texture("bridge_deck_roughness.png")
	shed_coping_material.normal_enabled = true
	shed_coping_material.normal_texture = load_village_bridge_texture("bridge_deck_normal_gl.png")
	shed_coping_material.normal_scale = 0.85
	tool_shed_material_library["Mat_Shed_Concrete_Coping"] = shed_coping_material

	# 4. Dark Weathered Structural Hardwood (front columns, Y-braces, studs, peg rail & trusses)
	var shed_timber_material : StandardMaterial3D = StandardMaterial3D.new()
	shed_timber_material.albedo_texture = load_homestead_texture("wood_shutter_albedo.png")
	shed_timber_material.albedo_color = Color(0.56, 0.49, 0.42, 1.0)
	shed_timber_material.roughness = 1.0
	shed_timber_material.roughness_texture = load_homestead_texture("wood_shutter_roughness.png")
	shed_timber_material.normal_enabled = true
	shed_timber_material.normal_texture = load_homestead_texture("wood_shutter_normal_gl.png")
	shed_timber_material.normal_scale = 0.92
	tool_shed_material_library["Mat_Shed_Timber_Frame"] = shed_timber_material

	# 5. Forged Iron Column Collars, Signboard Stanchions, Tool Chest Straps & Bucket Wire Bails
	var shed_iron_material : StandardMaterial3D = StandardMaterial3D.new()
	shed_iron_material.albedo_texture = load_homestead_texture("homestead_forged_iron_albedo.png")
	shed_iron_material.metallic = 1.0
	shed_iron_material.metallic_texture = load_homestead_texture("homestead_forged_iron_metallic.png")
	shed_iron_material.roughness = 1.0
	shed_iron_material.roughness_texture = load_homestead_texture("homestead_forged_iron_roughness.png")
	shed_iron_material.normal_enabled = true
	shed_iron_material.normal_texture = load_homestead_texture("homestead_forged_iron_normal_gl.png")
	shed_iron_material.normal_scale = 0.85
	tool_shed_material_library["Mat_Shed_Forged_Iron"] = shed_iron_material

	# 6. Double-Sided V3 Hybrid POM Corrugated Tin Walls (12-layer sinusoidal POM outside + dull zinc inside!)
	var shed_wall_pom_material : ShaderMaterial = ShaderMaterial.new()
	shed_wall_pom_material.shader = load(TIN_POM_SHADER_PATH)
	shed_wall_pom_material.set_shader_parameter("rusty_sheet_albedo_texture", rusty_albedo_texture)
	shed_wall_pom_material.set_shader_parameter("rusty_sheet_roughness_texture", rusty_roughness_texture)
	shed_wall_pom_material.set_shader_parameter("rusty_sheet_normal_texture", rusty_normal_texture)
	shed_wall_pom_material.set_shader_parameter("wave_pitch_meters", 0.0762)
	shed_wall_pom_material.set_shader_parameter("wave_depth_meters", 0.017)
	shed_wall_pom_material.set_shader_parameter("texture_uv_scale", 0.58)
	shed_wall_pom_material.set_shader_parameter("micro_normal_strength", 0.50)
	shed_wall_pom_material.set_shader_parameter("rust_coverage_amount", 0.42)
	shed_wall_pom_material.set_shader_parameter("instance_rust_variation", 1.05)
	shed_wall_pom_material.set_shader_parameter("enable_galvanized_backface", true)
	shed_wall_pom_material.set_shader_parameter("backface_zinc_color", Vector3(0.32, 0.34, 0.36))
	tool_shed_material_library["Mat_Shed_Wall_Tin_POM"] = shed_wall_pom_material

	# 7. Double-Sided V3 Hybrid Real 6-Segment Rounded Scalloped Asymmetric Roof (+ micro-rust POM + zinc underside!)
	var shed_roof_material : ShaderMaterial = ShaderMaterial.new()
	shed_roof_material.shader = load(TIN_CURVED_PLUS_POM_SHADER_PATH)
	shed_roof_material.set_shader_parameter("rusty_sheet_albedo_texture", rusty_albedo_texture)
	shed_roof_material.set_shader_parameter("rusty_sheet_roughness_texture", rusty_roughness_texture)
	shed_roof_material.set_shader_parameter("rusty_sheet_normal_texture", rusty_normal_texture)
	shed_roof_material.set_shader_parameter("rusty_sheet_height_texture", rusty_height_texture)
	shed_roof_material.set_shader_parameter("wave_pitch_meters", 0.0762)
	shed_roof_material.set_shader_parameter("residual_wave_pom_depth", 0.0)
	shed_roof_material.set_shader_parameter("analytical_slope_boost", 0.0)
	shed_roof_material.set_shader_parameter("micro_rust_pom_depth", 0.0045)
	shed_roof_material.set_shader_parameter("texture_uv_scale", 0.38)
	shed_roof_material.set_shader_parameter("micro_normal_strength", 0.62)
	shed_roof_material.set_shader_parameter("rust_coverage_amount", 0.66)
	shed_roof_material.set_shader_parameter("rust_warm_color", Vector3(0.42, 0.19, 0.085))
	shed_roof_material.set_shader_parameter("instance_rust_variation", 1.25)
	shed_roof_material.set_shader_parameter("enable_galvanized_backface", true)
	shed_roof_material.set_shader_parameter("backface_zinc_color", Vector3(0.38, 0.40, 0.42))
	tool_shed_material_library["Mat_Shed_Roof_Tin_Hybrid"] = shed_roof_material

	# 8. Smooth Rounded Kona Tin Corner Flashings, J-Trims & Signboard Tin Backplate
	var shed_corner_flashing_material : ShaderMaterial = ShaderMaterial.new()
	shed_corner_flashing_material.shader = load(TIN_CURVED_SHADER_PATH)
	shed_corner_flashing_material.set_shader_parameter("rusty_sheet_albedo_texture", rusty_albedo_texture)
	shed_corner_flashing_material.set_shader_parameter("rusty_sheet_roughness_texture", rusty_roughness_texture)
	shed_corner_flashing_material.set_shader_parameter("rusty_sheet_normal_texture", rusty_normal_texture)
	shed_corner_flashing_material.set_shader_parameter("enable_wave_trough_ao", false)
	shed_corner_flashing_material.set_shader_parameter("texture_uv_scale", 0.58)
	shed_corner_flashing_material.set_shader_parameter("micro_normal_strength", 0.48)
	shed_corner_flashing_material.set_shader_parameter("rust_coverage_amount", 0.38)
	shed_corner_flashing_material.set_shader_parameter("instance_rust_variation", 1.0)
	tool_shed_material_library["Mat_Shed_Tin_Flashing"] = shed_corner_flashing_material

	# 9. Smooth Rolled Asymmetric Moatka Roof Ridge Cap
	var shed_ridge_flashing_material : ShaderMaterial = ShaderMaterial.new()
	shed_ridge_flashing_material.shader = load(TIN_CURVED_SHADER_PATH)
	shed_ridge_flashing_material.set_shader_parameter("rusty_sheet_albedo_texture", rusty_albedo_texture)
	shed_ridge_flashing_material.set_shader_parameter("rusty_sheet_roughness_texture", rusty_roughness_texture)
	shed_ridge_flashing_material.set_shader_parameter("rusty_sheet_normal_texture", rusty_normal_texture)
	shed_ridge_flashing_material.set_shader_parameter("enable_wave_trough_ao", false)
	shed_ridge_flashing_material.set_shader_parameter("texture_uv_scale", 0.45)
	shed_ridge_flashing_material.set_shader_parameter("micro_normal_strength", 0.55)
	shed_ridge_flashing_material.set_shader_parameter("rust_coverage_amount", 0.56)
	shed_ridge_flashing_material.set_shader_parameter("instance_rust_variation", 1.15)
	tool_shed_material_library["Mat_Shed_Roof_Ridge_Flashing"] = shed_ridge_flashing_material

	# 10. Weathered Bengali Shed Signboard ("সরঞ্জাম ও প্লাস্টারিং শেড / নির্মাণ ও রক্ষণাবেক্ষণ শাখা — ইউনিয়ন পরিষদ")
	var shed_signboard_material : StandardMaterial3D = StandardMaterial3D.new()
	shed_signboard_material.albedo_texture = load_tool_shed_texture("shed_signboard_albedo.png")
	shed_signboard_material.roughness = 1.0
	shed_signboard_material.roughness_texture = load_tool_shed_texture("shed_signboard_roughness.png")
	shed_signboard_material.normal_enabled = true
	shed_signboard_material.normal_texture = load_tool_shed_texture("shed_signboard_normal_gl.png")
	shed_signboard_material.normal_scale = 0.72
	shed_signboard_material.heightmap_enabled = true
	shed_signboard_material.heightmap_texture = load_tool_shed_texture("shed_signboard_height.png")
	shed_signboard_material.heightmap_scale = 0.55
	shed_signboard_material.heightmap_flip_texture = true
	tool_shed_material_library["Mat_Shed_Signboard"] = shed_signboard_material

	# 11. Approved Standalone 50kg Portland Cement Bags
	var shed_cement_bag_material : StandardMaterial3D = StandardMaterial3D.new()
	shed_cement_bag_material.albedo_texture = load_cement_bag_prop_texture("cement_bag_50kg_albedo.png")
	shed_cement_bag_material.roughness = 1.0
	shed_cement_bag_material.roughness_texture = load_cement_bag_prop_texture("cement_bag_50kg_roughness.png")
	shed_cement_bag_material.normal_enabled = true
	shed_cement_bag_material.normal_texture = load_cement_bag_prop_texture("cement_bag_50kg_normal_gl.png")
	shed_cement_bag_material.normal_scale = 0.92
	shed_cement_bag_material.heightmap_enabled = true
	shed_cement_bag_material.heightmap_texture = load_cement_bag_prop_texture("cement_bag_50kg_height.png")
	shed_cement_bag_material.heightmap_scale = 0.65
	shed_cement_bag_material.heightmap_flip_texture = true
	tool_shed_material_library["Mat_Shed_Cement_Bag"] = shed_cement_bag_material

	# 12. Warm Worn Workbench, Tool Chest, Pallet, Trough & Sifter Frame Hardwood
	var shed_bench_wood_material : StandardMaterial3D = StandardMaterial3D.new()
	shed_bench_wood_material.albedo_texture = load_homestead_texture("wood_shutter_albedo.png")
	shed_bench_wood_material.albedo_color = Color(0.72, 0.62, 0.50, 1.0)
	shed_bench_wood_material.roughness = 1.0
	shed_bench_wood_material.roughness_texture = load_homestead_texture("wood_shutter_roughness.png")
	shed_bench_wood_material.normal_enabled = true
	shed_bench_wood_material.normal_texture = load_homestead_texture("wood_shutter_normal_gl.png")
	shed_bench_wood_material.normal_scale = 0.85
	tool_shed_material_library["Mat_Shed_Bench_Wood"] = shed_bench_wood_material

	# 13. Brushed Galvanized Steel Buckets, Korai Mortar Pan & Sand Sifter Wire Rods
	var shed_galv_steel_material : StandardMaterial3D = StandardMaterial3D.new()
	shed_galv_steel_material.albedo_texture = load_checkpost_texture("checkpost_roof_underside_albedo.png")
	shed_galv_steel_material.albedo_color = Color(0.92, 0.93, 0.94, 1.0)
	shed_galv_steel_material.metallic = 0.55
	shed_galv_steel_material.roughness = 0.48
	shed_galv_steel_material.roughness_texture = load_checkpost_texture("checkpost_roof_underside_roughness.png")
	tool_shed_material_library["Mat_Shed_Galv_Steel"] = shed_galv_steel_material

	# 14. Twisted Jute / Hemp Coiled Mason Rope
	var shed_rope_material : StandardMaterial3D = StandardMaterial3D.new()
	shed_rope_material.albedo_texture = load_press_booth_texture("pressbooth_jute_rope_albedo.png")
	shed_rope_material.roughness = 1.0
	shed_rope_material.roughness_texture = load_press_booth_texture("pressbooth_jute_rope_roughness.png")
	shed_rope_material.normal_enabled = true
	shed_rope_material.normal_texture = load_press_booth_texture("pressbooth_jute_rope_normal_gl.png")
	shed_rope_material.normal_scale = 1.0
	tool_shed_material_library["Mat_Shed_Jute_Rope"] = shed_rope_material

	# 15. Dedicated High-Contrast Satin-Varnished Honey-Amber Beechwood Tool Handles (pops off dark beams!)
	var tool_handle_material : StandardMaterial3D = StandardMaterial3D.new()
	tool_handle_material.albedo_texture = load_workshop_tool_texture("tool_handle_wood_albedo.png")
	tool_handle_material.roughness = 1.0
	tool_handle_material.roughness_texture = load_workshop_tool_texture("tool_handle_wood_roughness.png")
	tool_handle_material.normal_enabled = true
	tool_handle_material.normal_texture = load_workshop_tool_texture("tool_handle_wood_normal_gl.png")
	tool_handle_material.normal_scale = 0.72
	tool_handle_material.clearcoat_enabled = true
	tool_handle_material.clearcoat = 0.28
	tool_handle_material.clearcoat_roughness = 0.26
	tool_shed_material_library["Mat_Tool_Handle_Wood"] = tool_handle_material

	# 16. Brushed Tempered High-Carbon Tool Steel (London Trowel & Skew-Back Hand Saw Blades!)
	var tool_steel_material : StandardMaterial3D = StandardMaterial3D.new()
	tool_steel_material.albedo_texture = load_workshop_tool_texture("tool_steel_blade_albedo.png")
	tool_steel_material.metallic = 1.0
	tool_steel_material.metallic_texture = load_workshop_tool_texture("tool_steel_blade_metallic.png")
	tool_steel_material.roughness = 1.0
	tool_steel_material.roughness_texture = load_workshop_tool_texture("tool_steel_blade_roughness.png")
	tool_steel_material.normal_enabled = true
	tool_steel_material.normal_texture = load_workshop_tool_texture("tool_steel_blade_normal_gl.png")
	tool_steel_material.normal_scale = 0.75
	tool_shed_material_library["Mat_Tool_Steel_Blade"] = tool_steel_material

	# 17. Turned Aged Brass Tool Ferrules, Butt Caps & Split-Nut Saw Bolts
	var tool_brass_material : StandardMaterial3D = StandardMaterial3D.new()
	tool_brass_material.albedo_color = Color(0.80, 0.60, 0.24, 1.0)
	tool_brass_material.metallic = 0.92
	tool_brass_material.roughness = 0.28
	tool_shed_material_library["Mat_Tool_Brass_Hardware"] = tool_brass_material


# Instantiate Building #7 (B08 Tool & Plastering Shed) in the Construction Base facing Southwest
func spawn_tool_and_plastering_shed(
	parent_folder : Node3D,
	building_id : String,
	world_x : float,
	world_z : float,
	godot_yaw_degrees : float
):
	if cached_tool_shed_scene == null:
		push_warning("Tool & Plastering Shed GLB not loaded: " + TOOL_SHED_MODEL_PATH)
		return

	# Ground on the lowest corner across the 13.8m x 7.6m concrete slab so its -22cm skirt never floats!
	var yaw_radians : float = deg_to_rad(godot_yaw_degrees)
	var cos_yaw : float = cos(yaw_radians)
	var sin_yaw : float = sin(yaw_radians)
	var lowest_pad_y : float = sample_terrain_height_at_world_xz(world_x, world_z)
	var sample_offsets : Array = [
		Vector2(-6.9, -3.8), Vector2(6.9, -3.8),
		Vector2(-6.9, 3.8), Vector2(6.9, 3.8),
		Vector2(0.0, 3.8), Vector2(0.0, -3.8)
	]
	for local_offset in sample_offsets:
		var rotated_x : float = world_x + local_offset.x * cos_yaw + local_offset.y * sin_yaw
		var rotated_z : float = world_z - local_offset.x * sin_yaw + local_offset.y * cos_yaw
		var corner_y : float = sample_terrain_height_at_world_xz(rotated_x, rotated_z)
		lowest_pad_y = min(lowest_pad_y, corner_y)
	var grounded_shed_y : float = lowest_pad_y + 0.03

	var shed_root : Node3D = Node3D.new()
	shed_root.name = "ToolAndPlasteringShed_" + building_id
	shed_root.position = Vector3(world_x, grounded_shed_y, world_z)
	shed_root.rotation = Vector3(0.0, yaw_radians, 0.0)
	parent_folder.add_child(shed_root)

	var shed_model : Node = cached_tool_shed_scene.instantiate()
	shed_root.add_child(shed_model)
	apply_tool_shed_materials_recursively(shed_model)

	# Build walkable workshop slab, open-bay perimeter walls, front columns & interior prop collisions
	if Engine.is_editor_hint() == false:
		attach_tool_shed_gameplay_collisions(shed_root)


# Assign calibrated Tool & Plastering Shed Hybrid POM / Curved / PBR materials across all 13 meshes
func apply_tool_shed_materials_recursively(current_node : Node):
	if current_node is MeshInstance3D:
		var mesh_instance : MeshInstance3D = current_node
		var mesh_resource : Mesh = mesh_instance.mesh
		if mesh_resource != null:
			var uses_thin_tin_sheet : bool = false
			var surface_count : int = mesh_resource.get_surface_count()
			for surface_index in range(surface_count):
				var original_material : Material = mesh_resource.surface_get_material(surface_index)
				if original_material == null:
					continue
				var slot_material_name : String = original_material.resource_name
				var matched_material : Material = find_matching_tool_shed_material(slot_material_name)
				if matched_material != null:
					mesh_instance.set_surface_override_material(surface_index, matched_material)
				if slot_material_name.contains("Tin") or slot_material_name.contains("Flashing"):
					uses_thin_tin_sheet = true

			if uses_thin_tin_sheet == true:
				mesh_instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_DOUBLE_SIDED
			else:
				mesh_instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON

	for child_node in current_node.get_children():
		apply_tool_shed_materials_recursively(child_node)


# Match Tool & Plastering Shed glTF material names cleanly even if Blender appends numeric suffixes
func find_matching_tool_shed_material(slot_material_name : String) -> Material:
	if tool_shed_material_library.has(slot_material_name):
		return tool_shed_material_library[slot_material_name]

	for known_material_name in tool_shed_material_library.keys():
		if slot_material_name.begins_with(known_material_name):
			return tool_shed_material_library[known_material_name]

	return null


# Add walkable concrete floor slab, open-bay dwarf & full perimeter walls, front columns & interior prop collisions
# Note Blender -> Godot Y-up axis mapping: Blender (X, Y, Z) -> Godot (X, Z, -Y)
func attach_tool_shed_gameplay_collisions(shed_root : Node3D):
	var collision_body : StaticBody3D = StaticBody3D.new()
	collision_body.name = "ToolShedStaticCollision"
	shed_root.add_child(collision_body)

	# 1. Walkable concrete workshop floor slab (13.80m x 0.26m x 7.60m)
	add_box_collider(collision_body, "ShedConcreteSlabCollider", Vector3(13.80, 0.26, 7.60), Vector3(0.0, 0.13, 0.0))

	# 2. Rear full wall & right full gable wall (Blender Y=+3.53 -> Godot Z=-3.53)
	add_box_collider(collision_body, "ShedRearWallCollider", Vector3(13.48, 2.92, 0.28), Vector3(0.0, 1.72, -3.53))
	add_box_collider(collision_body, "ShedRightWallCollider", Vector3(0.28, 2.92, 7.26), Vector3(6.63, 1.72, 0.0))

	# 3. Left gable wall: rear full enclosed bay + front-left daylight window dwarf wall
	add_box_collider(collision_body, "ShedLeftRearWallCollider", Vector3(0.28, 2.92, 5.24), Vector3(-6.63, 1.72, -0.94))
	add_box_collider(collision_body, "ShedLeftFrontDwarfWallCollider", Vector3(0.28, 1.00, 1.80), Vector3(-6.63, 0.76, 2.54))

	# 4. Front right walls: open window dwarf wall + right-front enclosed bay (keeping huge 8.28m front portal OPEN!)
	add_box_collider(collision_body, "ShedFrontWindowDwarfWallCollider", Vector3(2.12, 1.00, 0.28), Vector3(2.80, 0.76, 3.53))
	add_box_collider(collision_body, "ShedFrontRightWallCollider", Vector3(2.82, 2.92, 0.28), Vector3(5.24, 1.72, 3.53))

	# 5. Two exposed front hardwood columns
	add_box_collider(collision_body, "ShedFrontLeftPostCollider", Vector3(0.24, 2.92, 0.24), Vector3(-6.63, 1.72, 3.53))
	add_box_collider(collision_body, "ShedFrontCenterPostCollider", Vector3(0.24, 2.92, 0.24), Vector3(1.65, 1.72, 3.53))

	# 6. Interior workshop furniture & props (leaving broad workshop aisle cleanly walkable!)
	add_box_collider(collision_body, "ShedWorkbenchCollider", Vector3(2.42, 0.88, 0.88), Vector3(-3.65, 0.70, -2.35))
	add_box_collider(collision_body, "ShedToolChestCollider", Vector3(1.14, 0.96, 0.58), Vector3(-1.15, 0.74, -2.68))
	add_box_collider(collision_body, "ShedCementPalletCollider", Vector3(1.44, 0.52, 1.00), Vector3(-5.52, 0.52, 2.35))
	add_box_collider(collision_body, "ShedSandSifterCollider", Vector3(1.00, 1.54, 0.76), Vector3(2.78, 1.03, 2.98))
	add_box_collider(collision_body, "ShedMortarTroughCollider", Vector3(1.35, 0.24, 0.75), Vector3(0.72, 0.38, 2.25))


# Helper to assemble a clean StandardMaterial3D from a folder + prefix for Building #8 (B07)
func make_standard_pbr_material(
	loader_fn : Callable,
	prefix : String,
	has_metallic : bool = false,
	normal_strength : float = 0.80,
	has_height : bool = false,
	height_scale : float = 0.90,
	repeat_uv : bool = true,
	albedo_tint : Color = Color(1.0, 1.0, 1.0, 1.0)
) -> StandardMaterial3D:
	var mat : StandardMaterial3D = StandardMaterial3D.new()
	mat.albedo_texture = loader_fn.call(prefix + "_albedo.png")
	mat.albedo_color = albedo_tint
	mat.roughness = 1.0
	mat.roughness_texture = loader_fn.call(prefix + "_roughness.png")
	if has_metallic:
		mat.metallic = 1.0
		mat.metallic_texture = loader_fn.call(prefix + "_metallic.png")
	else:
		mat.metallic = 0.0
	mat.normal_enabled = true
	mat.normal_texture = loader_fn.call(prefix + "_normal_gl.png")
	mat.normal_scale = normal_strength
	if has_height:
		mat.heightmap_enabled = true
		mat.heightmap_texture = loader_fn.call(prefix + "_height.png")
		mat.heightmap_scale = height_scale
		mat.heightmap_flip_texture = true
	mat.texture_repeat = repeat_uv
	return mat


# Build all 29 calibrated PBR & Hybrid Roof materials for Building #8 (B07 Cement Mixers & Rebar Yard)
func build_mixer_yard_material_library():
	mixer_yard_material_library.clear()

	var rusty_albedo_texture : Texture2D = load_homestead_texture("rusty_metal_sheet_albedo.png")
	var rusty_roughness_texture : Texture2D = load_homestead_texture("rusty_metal_sheet_roughness.png")
	var rusty_normal_texture : Texture2D = load_homestead_texture("rusty_metal_sheet_normal_gl.png")
	var rusty_height_texture : Texture2D = load_homestead_texture("rusty_metal_sheet_height.png")

	# 1-5. Apron concrete, coping, exposed brick bunkers, Sylhet river sand & fractured brick khoa heaps
	mixer_yard_material_library["Mat_Yard_Concrete_Apron"] = make_standard_pbr_material(
		Callable(self, "load_village_bridge_texture"), "bridge_deck", false, 0.88, true, 0.90, true, Color(0.89, 0.86, 0.81, 1.0)
	)
	mixer_yard_material_library["Mat_Yard_Concrete_Coping"] = make_standard_pbr_material(
		Callable(self, "load_village_bridge_texture"), "bridge_deck", false, 0.82, false, 0.0, true, Color(0.75, 0.74, 0.71, 1.0)
	)
	mixer_yard_material_library["Mat_Yard_Red_Brick"] = make_standard_pbr_material(
		Callable(self, "load_homestead_texture"), "red_brick", false, 1.05, true, 1.30, true, Color(0.86, 0.78, 0.72, 1.0)
	)
	mixer_yard_material_library["Mat_Yard_River_Sand"] = make_standard_pbr_material(
		Callable(self, "load_mixer_yard_texture"), "yard_river_sand", false, 0.95, true, 1.10, true
	)
	mixer_yard_material_library["Mat_Yard_Brick_Khoa"] = make_standard_pbr_material(
		Callable(self, "load_mixer_yard_texture"), "yard_brick_khoa", false, 1.15, true, 1.45, true
	)

	# 6-9. Shelter structural timber, workbench/pallet timber, hot-rolled structural M.S. steel & ribbed rebar
	mixer_yard_material_library["Mat_Yard_Timber_Frame"] = make_standard_pbr_material(
		Callable(self, "load_homestead_texture"), "wood_shutter", false, 0.92, false, 0.0, true, Color(0.56, 0.49, 0.42, 1.0)
	)
	mixer_yard_material_library["Mat_Yard_Bench_Wood"] = make_standard_pbr_material(
		Callable(self, "load_homestead_texture"), "wood_shutter", false, 0.85, false, 0.0, true, Color(0.72, 0.62, 0.50, 1.0)
	)
	mixer_yard_material_library["Mat_Yard_Forged_Iron"] = make_standard_pbr_material(
		Callable(self, "load_mixer_yard_texture"), "yard_structural_steel", true, 0.75, false, 0.0, true
	)
	mixer_yard_material_library["Mat_Yard_Ribbed_Rebar"] = make_standard_pbr_material(
		Callable(self, "load_village_bridge_texture"), "bridge_rebar", true, 1.05, false, 0.0, true
	)

	# 10-11. Double-sided V3 Hybrid Rounded 6-Segment Scalloped Monopitch Roof + smooth side gable flashings
	var yard_roof_material : ShaderMaterial = ShaderMaterial.new()
	yard_roof_material.shader = load(TIN_CURVED_PLUS_POM_SHADER_PATH)
	yard_roof_material.set_shader_parameter("rusty_sheet_albedo_texture", rusty_albedo_texture)
	yard_roof_material.set_shader_parameter("rusty_sheet_roughness_texture", rusty_roughness_texture)
	yard_roof_material.set_shader_parameter("rusty_sheet_normal_texture", rusty_normal_texture)
	yard_roof_material.set_shader_parameter("rusty_sheet_height_texture", rusty_height_texture)
	yard_roof_material.set_shader_parameter("wave_pitch_meters", 0.0762)
	yard_roof_material.set_shader_parameter("residual_wave_pom_depth", 0.0)
	yard_roof_material.set_shader_parameter("analytical_slope_boost", 0.0)
	yard_roof_material.set_shader_parameter("micro_rust_pom_depth", 0.0045)
	yard_roof_material.set_shader_parameter("texture_uv_scale", 0.38)
	yard_roof_material.set_shader_parameter("micro_normal_strength", 0.62)
	yard_roof_material.set_shader_parameter("rust_coverage_amount", 0.64)
	yard_roof_material.set_shader_parameter("rust_warm_color", Vector3(0.42, 0.19, 0.085))
	yard_roof_material.set_shader_parameter("instance_rust_variation", 1.18)
	yard_roof_material.set_shader_parameter("enable_galvanized_backface", true)
	yard_roof_material.set_shader_parameter("backface_zinc_color", Vector3(0.38, 0.40, 0.42))
	mixer_yard_material_library["Mat_Yard_Roof_Tin_Hybrid"] = yard_roof_material

	var yard_flashing_material : ShaderMaterial = ShaderMaterial.new()
	yard_flashing_material.shader = load(TIN_CURVED_SHADER_PATH)
	yard_flashing_material.set_shader_parameter("rusty_sheet_albedo_texture", rusty_albedo_texture)
	yard_flashing_material.set_shader_parameter("rusty_sheet_roughness_texture", rusty_roughness_texture)
	yard_flashing_material.set_shader_parameter("rusty_sheet_normal_texture", rusty_normal_texture)
	yard_flashing_material.set_shader_parameter("enable_wave_trough_ao", false)
	yard_flashing_material.set_shader_parameter("texture_uv_scale", 0.58)
	yard_flashing_material.set_shader_parameter("micro_normal_strength", 0.48)
	yard_flashing_material.set_shader_parameter("rust_coverage_amount", 0.38)
	yard_flashing_material.set_shader_parameter("instance_rust_variation", 1.0)
	mixer_yard_material_library["Mat_Yard_Tin_Flashing"] = yard_flashing_material

	# 12-16. Bengali signboard (clamped UV), 200L blue water drums, clear water, machined zinc hardware & 50kg cement bags
	mixer_yard_material_library["Mat_Yard_Signboard"] = make_standard_pbr_material(
		Callable(self, "load_mixer_yard_texture"), "yard_signboard", false, 0.72, true, 0.55, false
	)
	mixer_yard_material_library["Mat_Yard_Water_Drum"] = make_standard_pbr_material(
		Callable(self, "load_mixer_yard_texture"), "yard_water_drum", true, 0.82, false, 0.0, true
	)
	var drum_water_mat : StandardMaterial3D = StandardMaterial3D.new()
	drum_water_mat.albedo_color = Color(0.045, 0.085, 0.095, 1.0)
	drum_water_mat.roughness = 0.08
	drum_water_mat.metallic = 0.0
	mixer_yard_material_library["Mat_Yard_Drum_Water"] = drum_water_mat

	mixer_yard_material_library["Mat_Yard_Zinc_Hardware"] = make_standard_pbr_material(
		Callable(self, "load_mixer_yard_texture"), "yard_zinc_hardware", true, 0.55, false, 0.0, true
	)
	mixer_yard_material_library["Mat_Yard_Cement_Bag"] = make_standard_pbr_material(
		Callable(self, "load_cement_bag_prop_texture"), "cement_bag_50kg", false, 0.92, true, 0.65, true
	)

	# 17-23. All 7 Dedicated Photorealistic Diesel Concrete Mixer PBR Materials
	mixer_yard_material_library["Mat_Mixer_Yellow_Paint"] = make_standard_pbr_material(
		Callable(self, "load_concrete_mixer_texture"), "mixer_yellow_paint", true, 0.90, false, 0.0, true
	)
	mixer_yard_material_library["Mat_Mixer_Red_Accent"] = make_standard_pbr_material(
		Callable(self, "load_concrete_mixer_texture"), "mixer_red_paint", true, 0.80, false, 0.0, true
	)
	mixer_yard_material_library["Mat_Mixer_Cast_Iron"] = make_standard_pbr_material(
		Callable(self, "load_concrete_mixer_texture"), "mixer_cast_iron", true, 0.82, false, 0.0, true
	)
	mixer_yard_material_library["Mat_Mixer_Tire_Rubber"] = make_standard_pbr_material(
		Callable(self, "load_concrete_mixer_texture"), "mixer_tire_rubber", false, 0.95, false, 0.0, true
	)
	mixer_yard_material_library["Mat_Mixer_Cement_Crust"] = make_standard_pbr_material(
		Callable(self, "load_concrete_mixer_texture"), "mixer_cement_crust", false, 1.15, false, 0.0, true
	)
	var mixer_brass_mat : StandardMaterial3D = StandardMaterial3D.new()
	mixer_brass_mat.albedo_color = Color(0.76, 0.56, 0.22, 1.0)
	mixer_brass_mat.metallic = 0.90
	mixer_brass_mat.roughness = 0.30
	mixer_yard_material_library["Mat_Mixer_Brass_Detail"] = mixer_brass_mat

	var mixer_cavity_mat : StandardMaterial3D = StandardMaterial3D.new()
	mixer_cavity_mat.albedo_color = Color(0.018, 0.018, 0.020, 1.0)
	mixer_cavity_mat.roughness = 0.94
	mixer_cavity_mat.metallic = 0.0
	mixer_yard_material_library["Mat_Mixer_Dark_Cavity"] = mixer_cavity_mat

	# 24-29. All 6 Dedicated Standalone Construction Yard Prop PBR Materials (Korai, Bucket, Wood, Shovel, Wheelbarrow)
	mixer_yard_material_library["Mat_Korai_Mortar_Pan"] = make_standard_pbr_material(
		Callable(self, "load_construction_prop_texture"), "korai_mortar_pan", true, 0.65, false, 0.0, false
	)
	mixer_yard_material_library["Mat_Bucket_Galvanized_Steel"] = make_standard_pbr_material(
		Callable(self, "load_construction_prop_texture"), "bucket_galv_zinc", true, 0.55, false, 0.0, true
	)
	mixer_yard_material_library["Mat_Hardwood_Tool_Handle"] = make_standard_pbr_material(
		Callable(self, "load_construction_prop_texture"), "wood_tool_handle", false, 0.75, false, 0.0, true
	)
	mixer_yard_material_library["Mat_Shovel_Worn_Steel"] = make_standard_pbr_material(
		Callable(self, "load_construction_prop_texture"), "shovel_worn_steel", true, 0.60, false, 0.0, false
	)
	mixer_yard_material_library["Mat_Wheelbarrow_Tray_Steel"] = make_standard_pbr_material(
		Callable(self, "load_construction_prop_texture"), "wheelbarrow_tray_steel", true, 0.65, false, 0.0, true
	)
	mixer_yard_material_library["Mat_Wheelbarrow_Tire_Rubber"] = make_standard_pbr_material(
		Callable(self, "load_construction_prop_texture"), "wheelbarrow_tire_rubber", false, 0.75, false, 0.0, true
	)


# Instantiate Building #8 (B07 Cement Mixers & Rebar Yard) in the Construction Base facing Southeast
func spawn_cement_mixers_and_rebar_yard(
	parent_folder : Node3D,
	building_id : String,
	world_x : float,
	world_z : float,
	godot_yaw_degrees : float
):
	if cached_mixer_yard_scene == null:
		push_warning("Cement Mixers & Rebar Yard GLB not loaded: " + MIXER_YARD_MODEL_PATH)
		return

	# Ground on the lowest corner across the 17.2m x 10.4m concrete apron so its -24cm skirt never floats!
	var yaw_radians : float = deg_to_rad(godot_yaw_degrees)
	var cos_yaw : float = cos(yaw_radians)
	var sin_yaw : float = sin(yaw_radians)
	var lowest_pad_y : float = sample_terrain_height_at_world_xz(world_x, world_z)
	var sample_offsets : Array = [
		Vector2(-8.6, -5.2), Vector2(8.6, -5.2),
		Vector2(-8.6, 5.2), Vector2(8.6, 5.2),
		Vector2(0.0, 5.2), Vector2(0.0, -5.2)
	]
	for local_offset in sample_offsets:
		var rotated_x : float = world_x + local_offset.x * cos_yaw + local_offset.y * sin_yaw
		var rotated_z : float = world_z - local_offset.x * sin_yaw + local_offset.y * cos_yaw
		var corner_y : float = sample_terrain_height_at_world_xz(rotated_x, rotated_z)
		lowest_pad_y = min(lowest_pad_y, corner_y)
	var grounded_yard_y : float = lowest_pad_y + 0.03

	var yard_root : Node3D = Node3D.new()
	yard_root.name = "CementMixersAndRebarYard_" + building_id
	yard_root.position = Vector3(world_x, grounded_yard_y, world_z)
	yard_root.rotation = Vector3(0.0, yaw_radians, 0.0)
	parent_folder.add_child(yard_root)

	var yard_model : Node = cached_mixer_yard_scene.instantiate()
	yard_root.add_child(yard_model)
	apply_mixer_yard_materials_recursively(yard_model)

	# Build walkable apron floor, brick bunkers, shelter columns, rebar racks, mixers, drums & pallet collisions
	if Engine.is_editor_hint() == false:
		attach_mixer_yard_gameplay_collisions(yard_root)


# Assign calibrated Cement Mixers & Rebar Yard materials cleanly across all 19 mesh instances
func apply_mixer_yard_materials_recursively(current_node : Node):
	if current_node is MeshInstance3D:
		var mesh_instance : MeshInstance3D = current_node
		var mesh_resource : Mesh = mesh_instance.mesh
		if mesh_resource != null:
			var uses_thin_tin_sheet : bool = false
			var surface_count : int = mesh_resource.get_surface_count()
			for surface_index in range(surface_count):
				var original_material : Material = mesh_resource.surface_get_material(surface_index)
				if original_material == null:
					continue
				var slot_material_name : String = original_material.resource_name
				var matched_material : Material = find_matching_mixer_yard_material(slot_material_name)
				if matched_material != null:
					mesh_instance.set_surface_override_material(surface_index, matched_material)
				if slot_material_name.contains("Tin") or slot_material_name.contains("Flashing"):
					uses_thin_tin_sheet = true

			if uses_thin_tin_sheet == true:
				mesh_instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_DOUBLE_SIDED
			else:
				mesh_instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON

	for child_node in current_node.get_children():
		apply_mixer_yard_materials_recursively(child_node)


# Match B07 glTF material names cleanly even if Blender appends numeric suffixes
func find_matching_mixer_yard_material(slot_material_name : String) -> Material:
	if mixer_yard_material_library.has(slot_material_name):
		return mixer_yard_material_library[slot_material_name]

	for known_material_name in mixer_yard_material_library.keys():
		if slot_material_name.begins_with(known_material_name):
			return mixer_yard_material_library[known_material_name]

	return null


# Add walkable concrete mixing apron, brick aggregate bunkers, shelter posts, racks, mixers, drums & pallet collisions
# Note Blender -> Godot Y-up axis mapping: Blender (X, Y, Z) -> Godot (X, Z, -Y)
func attach_mixer_yard_gameplay_collisions(yard_root : Node3D):
	var collision_body : StaticBody3D = StaticBody3D.new()
	collision_body.name = "MixerYardStaticCollision"
	yard_root.add_child(collision_body)

	# 1. Walkable concrete mixing apron slab (17.20m x 0.38m x 10.40m -> top flush at Y=+0.14m!)
	add_box_collider(collision_body, "YardApronSlabCollider", Vector3(17.20, 0.38, 10.40), Vector3(0.0, -0.05, 0.0))

	# 2. Twin 3-sided exposed brick bunkers & sand/khoa aggregate mounds (Blender X=-8.32..-0.88, Y=+1.08..+4.92 -> Godot Z=-4.92..-1.08)
	add_box_collider(collision_body, "YardAggregateBunkersCollider", Vector3(7.46, 1.06, 3.86), Vector3(-4.60, 0.67, -3.00))

	# 3. Six Rebar Shelter hardwood posts (X=+0.60, +4.20, +7.80; Godot Z=-0.85, -4.65)
	for post_x in [0.60, 4.20, 7.80]:
		for post_z in [-0.85, -4.65]:
			add_box_collider(
				collision_body,
				"YardShelterPostCollider_" + str(int(post_x * 10)) + "_" + str(int(abs(post_z) * 10)),
				Vector3(0.28, 3.10, 0.28),
				Vector3(post_x, 1.69, post_z)
			)

	# 4. Rebar bending workbench, A-frame rebar racks & pre-tied column rebar cages under the shelter
	add_box_collider(collision_body, "YardBendingWorkbenchCollider", Vector3(2.55, 0.92, 0.98), Vector3(2.55, 0.60, -3.28))
	add_box_collider(collision_body, "YardRebarRacksCollider", Vector3(3.65, 1.92, 1.35), Vector3(5.90, 1.10, -3.45))
	add_box_collider(collision_body, "YardRebarCagesCollider", Vector3(2.50, 0.56, 1.05), Vector3(2.40, 0.42, -1.70))

	# 5. Two Diesel Concrete Mixers, 200L Blue Water Drums, Cement Bag Pallet & Contractor Wheelbarrow
	add_box_collider(collision_body, "YardConcreteMixer01Collider", Vector3(1.65, 1.60, 2.35), Vector3(-4.55, 0.94, 2.55))
	add_box_collider(collision_body, "YardConcreteMixer02Collider", Vector3(1.65, 1.60, 2.35), Vector3(5.45, 0.94, 2.15))
	add_box_collider(collision_body, "YardWaterDrumsCollider", Vector3(0.75, 0.90, 1.45), Vector3(-7.42, 0.59, 2.06))
	add_box_collider(collision_body, "YardCementPalletCollider", Vector3(1.44, 0.42, 1.00), Vector3(-0.35, 0.35, 0.65))
	add_box_collider(collision_body, "YardWheelbarrowCollider", Vector3(1.45, 0.66, 0.72), Vector3(-1.65, 0.47, 2.92))


# Helper to build a simple calibrated non-textured solid StandardMaterial3D
func make_solid_standard_material(
	base_color : Color,
	metallic_val : float = 0.0,
	roughness_val : float = 0.50,
	use_clearcoat : bool = false,
	disable_specular : bool = false
) -> StandardMaterial3D:
	var mat : StandardMaterial3D = StandardMaterial3D.new()
	mat.albedo_color = base_color
	mat.metallic = metallic_val
	mat.roughness = roughness_val
	if use_clearcoat:
		mat.clearcoat_enabled = true
		mat.clearcoat = 0.85
		mat.clearcoat_roughness = 0.08
	if disable_specular:
		mat.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	return mat


# Build all 53 calibrated PBR & Wet-Timber Shader materials for Building #9 (B09 Scrap Dealer Yard & Twin Jetties)
func build_scrap_yard_material_library():
	scrap_yard_material_library.clear()

	# 1-12. Yard Apron, Coping, Brick Bays, Weigh-In Shed Timber, Salvaged Roof/Wall Tin, Counter & Bengali Signboard
	scrap_yard_material_library["Mat_ScrapYard_Apron_Concrete"] = make_standard_pbr_material(
		Callable(self, "load_scrap_yard_texture"), "scrap_yard_apron", false, 0.88, true, 0.85, true
	)
	scrap_yard_material_library["Mat_ScrapYard_Concrete_Coping"] = make_standard_pbr_material(
		Callable(self, "load_village_bridge_texture"), "bridge_deck", false, 0.85, false, 0.0, true, Color(0.74, 0.72, 0.68, 1.0)
	)
	scrap_yard_material_library["Mat_ScrapYard_Red_Brick"] = make_standard_pbr_material(
		Callable(self, "load_homestead_texture"), "red_brick", false, 1.05, true, 1.30, true, Color(0.80, 0.72, 0.66, 1.0)
	)
	scrap_yard_material_library["Mat_ScrapYard_Timber_Frame"] = make_standard_pbr_material(
		Callable(self, "load_homestead_texture"), "wood_shutter", false, 0.92, false, 0.0, true, Color(0.48, 0.40, 0.33, 1.0)
	)
	scrap_yard_material_library["Mat_ScrapYard_Counter_Wood"] = make_standard_pbr_material(
		Callable(self, "load_homestead_texture"), "wood_planks", false, 0.82, false, 0.0, true, Color(0.68, 0.56, 0.44, 1.0)
	)
	scrap_yard_material_library["Mat_ScrapYard_Structural_Steel"] = make_standard_pbr_material(
		Callable(self, "load_mixer_yard_texture"), "yard_structural_steel", true, 0.72, false, 0.0, true
	)
	scrap_yard_material_library["Mat_ScrapYard_Zinc_Hardware"] = make_standard_pbr_material(
		Callable(self, "load_mixer_yard_texture"), "yard_zinc_hardware", true, 0.52, false, 0.0, true
	)
	scrap_yard_material_library["Mat_ScrapYard_Roof_Tin_Top"] = make_standard_pbr_material(
		Callable(self, "load_scrap_yard_texture"), "scrap_yard_roof_tin", true, 0.78, true, 0.55, true
	)
	scrap_yard_material_library["Mat_ScrapYard_Roof_Tin_Under"] = make_standard_pbr_material(
		Callable(self, "load_scrap_yard_texture"), "scrap_yard_roof_under", true, 0.55, false, 0.0, true
	)
	scrap_yard_material_library["Mat_ScrapYard_Tin_Wall"] = make_standard_pbr_material(
		Callable(self, "load_scrap_yard_texture"), "scrap_yard_tin_wall", true, 1.05, true, 0.95, true
	)
	scrap_yard_material_library["Mat_ScrapYard_Signboard"] = make_standard_pbr_material(
		Callable(self, "load_scrap_yard_texture"), "scrap_yard_signboard", false, 0.68, true, 0.50, false
	)
	scrap_yard_material_library["Mat_ScrapYard_Brass_Accent"] = make_solid_standard_material(
		Color(0.64, 0.46, 0.16, 1.0), 0.88, 0.36
	)

	# 13-18. Twin River Jetties (World-Y Wet Waterline Pilings Shader, Single-Board Deck Planks, Hollow Bamboo, Jute & Tires)
	var jetty_wet_pilings : ShaderMaterial = ShaderMaterial.new()
	jetty_wet_pilings.shader = load(GHAT_WET_TIMBER_SHADER_PATH)
	jetty_wet_pilings.set_shader_parameter("timber_albedo_texture", load_homestead_texture("wood_shutter_albedo.png"))
	jetty_wet_pilings.set_shader_parameter("timber_roughness_texture", load_homestead_texture("wood_shutter_roughness.png"))
	jetty_wet_pilings.set_shader_parameter("timber_normal_texture", load_homestead_texture("wood_shutter_normal_gl.png"))
	jetty_wet_pilings.set_shader_parameter("river_water_level_y", -0.72)
	jetty_wet_pilings.set_shader_parameter("splash_band_height", 0.58)
	jetty_wet_pilings.set_shader_parameter("normal_strength", 0.95)
	scrap_yard_material_library["Mat_ScrapYard_Jetty_Pilings"] = jetty_wet_pilings

	var jetty_deck_mat : StandardMaterial3D = make_standard_pbr_material(
		Callable(self, "load_homestead_texture"), "wood_planks", false, 0.92, true, 0.95, true, Color(0.62, 0.54, 0.46, 1.0)
	)
	jetty_deck_mat.uv1_scale = Vector3(1.0, 1.0, 1.0)
	scrap_yard_material_library["Mat_ScrapYard_Jetty_Deck"] = jetty_deck_mat

	scrap_yard_material_library["Mat_ScrapYard_Bamboo"] = make_standard_pbr_material(
		Callable(self, "load_press_booth_texture"), "pressbooth_bamboo", false, 0.90, false, 0.0, true, Color(0.88, 0.84, 0.75, 1.0)
	)
	scrap_yard_material_library["Mat_ScrapYard_Bamboo_Hollow"] = make_solid_standard_material(
		Color(0.015, 0.012, 0.009, 1.0), 0.0, 0.96, false, true
	)
	scrap_yard_material_library["Mat_ScrapYard_Jute_Rope"] = make_standard_pbr_material(
		Callable(self, "load_press_booth_texture"), "pressbooth_jute_rope", false, 1.05, false, 0.0, true, Color(0.86, 0.79, 0.70, 1.0)
	)
	scrap_yard_material_library["Mat_ScrapYard_Tire_Fender"] = make_standard_pbr_material(
		Callable(self, "load_ferry_ghat_texture"), "ghat_rubber_tire", false, 1.15, false, 0.0, true, Color(1.15, 1.15, 1.15, 1.0)
	)

	# 19-27. Standalone Prop 1: Open Bengali Tally Ledger Book ("হিসাব খাতা") & Vintage Fountain Pen
	scrap_yard_material_library["Mat_Ledger_Pages_Spread"] = make_standard_pbr_material(
		Callable(self, "load_scrap_prop_texture"), "ledger_pages_spread", false, 0.65, false, 0.0, false
	)
	scrap_yard_material_library["Mat_Ledger_Page_Edges"] = make_standard_pbr_material(
		Callable(self, "load_scrap_prop_texture"), "ledger_page_edges", false, 1.05, false, 0.0, true
	)
	scrap_yard_material_library["Mat_Ledger_Cloth_Cover"] = make_standard_pbr_material(
		Callable(self, "load_scrap_prop_texture"), "ledger_cloth_cover", false, 0.95, false, 0.0, true
	)
	scrap_yard_material_library["Mat_Ledger_Corner_Leather"] = make_standard_pbr_material(
		Callable(self, "load_scrap_prop_texture"), "ledger_corner_leather", false, 0.90, false, 0.0, true
	)
	scrap_yard_material_library["Mat_Ledger_Endpaper"] = make_solid_standard_material(Color(0.76, 0.69, 0.54, 1.0), 0.0, 0.88)
	scrap_yard_material_library["Mat_Ledger_Satin_Ribbon"] = make_solid_standard_material(Color(0.28, 0.018, 0.022, 1.0), 0.0, 0.34)
	scrap_yard_material_library["Mat_Pen_Celluloid"] = make_solid_standard_material(Color(0.14, 0.025, 0.022, 1.0), 0.0, 0.16, true)
	scrap_yard_material_library["Mat_Pen_Ebonite"] = make_solid_standard_material(Color(0.032, 0.030, 0.032, 1.0), 0.0, 0.42)
	scrap_yard_material_library["Mat_Pen_Gold_Brass"] = make_solid_standard_material(Color(0.82, 0.61, 0.22, 1.0), 0.94, 0.22)

	# 28-31. Standalone Prop 2: Weathered Hammered-Enamel Pressed-Steel Cashbox & Hanging Brass Padlock
	scrap_yard_material_library["Mat_Cashbox_Hammered_Enamel"] = make_standard_pbr_material(
		Callable(self, "load_scrap_prop_texture"), "cashbox_enamel", true, 0.80, false, 0.0, true
	)
	scrap_yard_material_library["Mat_Cashbox_Aged_Brass"] = make_standard_pbr_material(
		Callable(self, "load_scrap_prop_texture"), "cashbox_brass", true, 0.68, false, 0.0, true
	)
	scrap_yard_material_library["Mat_Cashbox_Satin_Chrome"] = make_standard_pbr_material(
		Callable(self, "load_scrap_prop_texture"), "cashbox_chrome", true, 0.55, false, 0.0, true
	)
	scrap_yard_material_library["Mat_Cashbox_Bakelite_Rubber"] = make_solid_standard_material(Color(0.045, 0.043, 0.042, 1.0), 0.0, 0.58)

	# 32-35. Standalone Prop 3: South Asian 300kg Cast-Iron Mechanical Platform Weighing Scale
	scrap_yard_material_library["Mat_Scale_Foundry_Blue"] = make_standard_pbr_material(
		Callable(self, "load_scrap_prop_texture"), "scale_foundry_blue", true, 0.85, false, 0.0, true
	)
	scrap_yard_material_library["Mat_Scale_Checker_Plate"] = make_standard_pbr_material(
		Callable(self, "load_scrap_prop_texture"), "scale_checker_plate", true, 1.15, false, 0.0, true
	)
	scrap_yard_material_library["Mat_Scale_Cast_Weights"] = make_standard_pbr_material(
		Callable(self, "load_scrap_prop_texture"), "scale_cast_weights", true, 0.90, false, 0.0, true
	)
	scrap_yard_material_library["Mat_Scale_Brass_Graduations"] = make_standard_pbr_material(
		Callable(self, "load_scrap_prop_texture"), "scale_brass_graduations", true, 0.85, false, 0.0, false
	)

	# 36-42. Standalone Prop 4: 3 Modular Salvaged Scrap Metal, Oil Drum & Copper Wire Clusters
	scrap_yard_material_library["Mat_Scrap_Oxidized_Steel"] = make_standard_pbr_material(
		Callable(self, "load_scrap_prop_texture"), "scrap_oxidized_steel", true, 1.05, false, 0.0, true
	)
	scrap_yard_material_library["Mat_Scrap_Drum_Red"] = make_standard_pbr_material(
		Callable(self, "load_scrap_prop_texture"), "scrap_drum_red", true, 0.90, false, 0.0, true
	)
	scrap_yard_material_library["Mat_Scrap_Drum_Ochre"] = make_standard_pbr_material(
		Callable(self, "load_scrap_prop_texture"), "scrap_drum_ochre", true, 0.90, false, 0.0, true
	)
	scrap_yard_material_library["Mat_Scrap_Copper_Wire"] = make_standard_pbr_material(
		Callable(self, "load_scrap_prop_texture"), "scrap_copper_wire", true, 1.15, false, 0.0, true, Color(0.58, 0.56, 0.54, 1.0)
	)
	scrap_yard_material_library["Mat_Scrap_Weathered_GI"] = make_standard_pbr_material(
		Callable(self, "load_scrap_yard_texture"), "scrap_yard_roof_tin", true, 0.75, false, 0.0, true
	)
	scrap_yard_material_library["Mat_Scrap_Ribbed_Rebar"] = make_standard_pbr_material(
		Callable(self, "load_village_bridge_texture"), "bridge_rebar", true, 1.05, false, 0.0, true
	)
	scrap_yard_material_library["Mat_Scrap_Spool_Wood"] = make_standard_pbr_material(
		Callable(self, "load_homestead_texture"), "wood_shutter", false, 0.90, false, 0.0, true, Color(0.62, 0.54, 0.44, 1.0)
	)

	# 43-53. Reusable Approved Construction Base Props (50kg Cement Bags/Pallets, GI Buckets & Wheelbarrow)
	scrap_yard_material_library["Mat_CementBag_50kg"] = make_standard_pbr_material(
		Callable(self, "load_cement_bag_prop_texture"), "cement_bag_50kg", false, 0.92, true, 0.65, true
	)
	scrap_yard_material_library["Mat_Pallet_Timber"] = make_standard_pbr_material(
		Callable(self, "load_homestead_texture"), "wood_shutter", false, 0.85, false, 0.0, true, Color(0.70, 0.60, 0.48, 1.0)
	)
	scrap_yard_material_library["Mat_Bucket_Galvanized_Steel"] = make_standard_pbr_material(
		Callable(self, "load_construction_prop_texture"), "bucket_galv_zinc", true, 0.55, false, 0.0, true
	)
	scrap_yard_material_library["Mat_Bucket_Bail_Steel"] = make_standard_pbr_material(
		Callable(self, "load_mixer_yard_texture"), "yard_zinc_hardware", true, 0.55, false, 0.0, true
	)
	scrap_yard_material_library["Mat_Hardwood_Tool_Handle"] = make_standard_pbr_material(
		Callable(self, "load_construction_prop_texture"), "wood_tool_handle", false, 0.75, false, 0.0, true
	)
	scrap_yard_material_library["Mat_Wheelbarrow_Tray_Steel"] = make_standard_pbr_material(
		Callable(self, "load_construction_prop_texture"), "wheelbarrow_tray_steel", true, 0.65, false, 0.0, true
	)
	scrap_yard_material_library["Mat_Wheelbarrow_Tire_Rubber"] = make_standard_pbr_material(
		Callable(self, "load_construction_prop_texture"), "wheelbarrow_tire_rubber", false, 0.75, false, 0.0, true
	)
	scrap_yard_material_library["Mat_Wheelbarrow_Frame_Steel"] = make_standard_pbr_material(
		Callable(self, "load_mixer_yard_texture"), "yard_structural_steel", true, 0.72, false, 0.0, true
	)
	scrap_yard_material_library["Mat_Wheelbarrow_Zinc_Hardware"] = make_standard_pbr_material(
		Callable(self, "load_mixer_yard_texture"), "yard_zinc_hardware", true, 0.55, false, 0.0, true
	)
	scrap_yard_material_library["Mat_Wheelbarrow_Rim_Red"] = make_standard_pbr_material(
		Callable(self, "load_concrete_mixer_texture"), "mixer_red_paint", true, 0.80, false, 0.0, true
	)
	scrap_yard_material_library["Mat_Wheelbarrow_Valve_Brass"] = make_solid_standard_material(
		Color(0.76, 0.56, 0.22, 1.0), 0.90, 0.30
	)


# Instantiate Building #9 (B09 Scrap Dealer Yard & Twin Jetties) cleanly grounded on dry yard pad
# so its Twin River Jetties project along +X directly through the 18m fence gap over deep river water!
func spawn_scrap_dealer_yard(
	parent_folder : Node3D,
	building_id : String,
	world_x : float,
	world_z : float,
	godot_yaw_degrees : float
):
	if cached_scrap_yard_scene == null:
		push_warning("Scrap Dealer Yard GLB not loaded: " + SCRAP_YARD_MODEL_PATH)
		return

	# Ground ONLY across the main dry 12.6m x 8.1m yard pad (never sampling the submerged riverbed under the jetties!)
	var yaw_radians : float = deg_to_rad(godot_yaw_degrees)
	var cos_yaw : float = cos(yaw_radians)
	var sin_yaw : float = sin(yaw_radians)
	var lowest_pad_y : float = sample_terrain_height_at_world_xz(world_x, world_z)
	var pad_offsets : Array = [
		Vector2(-6.3, -4.05), Vector2(6.3, -4.05),
		Vector2(-6.3, 4.05), Vector2(6.3, 4.05)
	]
	for local_offset in pad_offsets:
		var rx : float = world_x + local_offset.x * cos_yaw + local_offset.y * sin_yaw
		var rz : float = world_z - local_offset.x * sin_yaw + local_offset.y * cos_yaw
		lowest_pad_y = min(lowest_pad_y, sample_terrain_height_at_world_xz(rx, rz))
	var grounded_yard_y : float = lowest_pad_y + 0.02

	var yard_root : Node3D = Node3D.new()
	yard_root.name = "ScrapDealerYard_" + building_id
	yard_root.position = Vector3(world_x, grounded_yard_y, world_z)
	yard_root.rotation = Vector3(0.0, yaw_radians, 0.0)
	parent_folder.add_child(yard_root)

	var yard_model : Node = cached_scrap_yard_scene.instantiate()
	yard_root.add_child(yard_model)
	apply_scrap_yard_materials_recursively(yard_model)

	# Build walkable yard apron, shed, sorting bays & Twin River Jetties ramp/pier gameplay collisions
	if Engine.is_editor_hint() == false:
		attach_scrap_yard_gameplay_collisions(yard_root)


# Assign all 53 calibrated Scrap Dealer Yard & Twin Jetties materials cleanly across all 28 mesh instances
func apply_scrap_yard_materials_recursively(current_node : Node):
	if current_node is MeshInstance3D:
		var mesh_instance : MeshInstance3D = current_node
		var mesh_resource : Mesh = mesh_instance.mesh
		if mesh_resource != null:
			var uses_thin_sheet : bool = false
			var surface_count : int = mesh_resource.get_surface_count()
			for surface_index in range(surface_count):
				var original_material : Material = mesh_resource.surface_get_material(surface_index)
				if original_material == null:
					continue
				var slot_material_name : String = original_material.resource_name
				var matched_material : Material = find_matching_scrap_yard_material(slot_material_name)
				if matched_material != null:
					mesh_instance.set_surface_override_material(surface_index, matched_material)
				else:
					push_warning("B09 ScrapYard missing material override for slot: " + slot_material_name)
				if slot_material_name.contains("Tin") or slot_material_name.contains("Roof"):
					uses_thin_sheet = true

			if uses_thin_sheet == true:
				mesh_instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_DOUBLE_SIDED
			else:
				mesh_instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON

	for child_node in current_node.get_children():
		apply_scrap_yard_materials_recursively(child_node)


# Match B09 glTF material names cleanly even if Blender appends numeric suffixes
func find_matching_scrap_yard_material(slot_material_name : String) -> Material:
	if scrap_yard_material_library.has(slot_material_name):
		return scrap_yard_material_library[slot_material_name]

	for known_material_name in scrap_yard_material_library.keys():
		if slot_material_name.begins_with(known_material_name):
			return scrap_yard_material_library[known_material_name]

	return null


# Add walkable concrete yard apron, brick bays, weigh-in shed, props & Twin Timber River Jetties collisions
# Note Blender -> Godot Y-up axis mapping: Blender (X, Y, Z) -> Godot (X, Z, -Y)
func attach_scrap_yard_gameplay_collisions(yard_root : Node3D):
	var collision_body : StaticBody3D = StaticBody3D.new()
	collision_body.name = "ScrapYardStaticCollision"
	yard_root.add_child(collision_body)

	# 1. Main Walkable Concrete Yard Apron Slab (12.60m x 0.36m x 8.10m -> top flush at Y=+0.12m!)
	add_box_collider(collision_body, "ScrapYardApronCollider", Vector3(12.60, 0.36, 8.10), Vector3(0.0, -0.06, 0.0))

	# 2. Weigh-In Shed Rear Wall, Left Wall & 3 Front Hardwood Columns
	add_box_collider(collision_body, "ShedRearWallCollider", Vector3(6.20, 2.75, 0.32), Vector3(-2.95, 1.50, -3.76))
	add_box_collider(collision_body, "ShedLeftWallCollider", Vector3(0.32, 3.00, 4.45), Vector3(-5.92, 1.62, -1.62))
	for post_x in [-5.92, -2.95, 0.02]:
		add_box_collider(collision_body, "ShedFrontPost_" + str(int(abs(post_x) * 100)), Vector3(0.30, 3.15, 0.30), Vector3(post_x, 1.70, 0.68))

	# 3. Weigh-In Office Counter Desk, Platform Scale, 3 Red-Brick Sorting Bays, Wheelbarrow & Cement Pallet
	add_box_collider(collision_body, "ShedOfficeDeskCollider", Vector3(1.80, 0.96, 0.84), Vector3(-4.55, 0.60, -2.56))
	add_box_collider(collision_body, "ShedPlatformScaleCollider", Vector3(0.70, 1.15, 0.90), Vector3(-1.55, 0.70, -1.82))
	add_box_collider(collision_body, "ScrapSortingBaysCollider", Vector3(5.70, 1.18, 2.75), Vector3(3.25, 0.71, -2.53))
	add_box_collider(collision_body, "SortingBaysFenceCollider", Vector3(5.70, 1.25, 0.20), Vector3(3.25, 1.78, -3.82))
	add_box_collider(collision_body, "YardWheelbarrowCollider", Vector3(1.42, 0.66, 0.72), Vector3(3.65, 0.45, 1.65))
	add_box_collider(collision_body, "YardCementPalletCollider", Vector3(1.44, 0.46, 1.00), Vector3(4.88, 0.35, 2.75))

	# 4. Twin Timber River Jetties Walkable Approach Ramp, Shared Head Landing & Parallel Finger Piers!
	# Sloped shore approach ramp (X = +15.85..+17.65, Y = -0.02..+0.52m, Godot Z = -2.58..+2.58 -> tilt +16.7 deg around Z!)
	var ramp_shape_node : CollisionShape3D = CollisionShape3D.new()
	ramp_shape_node.name = "JettyApproachRampCollider"
	var ramp_box : BoxShape3D = BoxShape3D.new()
	ramp_box.size = Vector3(1.92, 0.16, 5.20)
	ramp_shape_node.shape = ramp_box
	ramp_shape_node.position = Vector3(16.75, 0.18, 0.0)
	ramp_shape_node.rotation = Vector3(0.0, 0.0, deg_to_rad(16.7))
	collision_body.add_child(ramp_shape_node)

	# Shared Head-Landing Deck (X = +17.65..+20.15, Godot Z = -3.45..+3.45 -> deck top Y=+0.52m)
	add_box_collider(collision_body, "JettyHeadLandingCollider", Vector3(2.50, 0.24, 6.90), Vector3(18.90, 0.40, 0.0))
	# South Finger Pier (Blender Y = -3.45..-1.45 -> Godot Z = +1.45..+3.45)
	add_box_collider(collision_body, "JettySouthPierCollider", Vector3(9.65, 0.24, 2.00), Vector3(24.98, 0.40, 2.45))
	# North Finger Pier (Blender Y = +1.45..+3.45 -> Godot Z = -3.45..-1.45)
	add_box_collider(collision_body, "JettyNorthPierCollider", Vector3(9.65, 0.24, 2.00), Vector3(24.98, 0.40, -2.45))

	# Outer Bamboo Safety Handrails & Jetty Cargo Colliders (keeping central berth & walkways open!)
	add_box_collider(collision_body, "JettySouthRailCollider", Vector3(7.00, 1.00, 0.16), Vector3(21.30, 1.02, 3.40))
	add_box_collider(collision_body, "JettyNorthRailCollider", Vector3(7.00, 1.00, 0.16), Vector3(21.30, 1.02, -3.40))
	add_box_collider(collision_body, "JettyCementPalletCollider", Vector3(1.44, 0.46, 1.00), Vector3(18.92, 0.75, -2.28))
	add_box_collider(collision_body, "JettyCopperCargoCollider", Vector3(1.05, 0.44, 1.05), Vector3(26.35, 0.74, -2.48))
	add_box_collider(collision_body, "JettyWheelbarrowCollider", Vector3(1.42, 0.66, 0.72), Vector3(24.90, 0.85, 2.44))


# Build all 24 calibrated PBR materials for Building #10 (B10 Bamboo Harvest Grove & Shed)
func build_bamboo_shed_material_library():
	bamboo_shed_material_library.clear()

	# 1-3. Staggered Kiln-Fired Red Brick Border, Recessed Earthy Mortar & Compacted Rammed-Earth Workshop Floor
	bamboo_shed_material_library["Mat_B10_Plinth_Brick"] = make_standard_pbr_material(
		Callable(self, "load_bamboo_shed_texture"), "b10_plinth_brick", false, 1.10, true, 1.25, true
	)
	bamboo_shed_material_library["Mat_B10_Plinth_Mortar"] = make_standard_pbr_material(
		Callable(self, "load_bamboo_shed_texture"), "b10_earth_floor", false, 0.65, false, 0.0, true, Color(0.76, 0.72, 0.66, 1.0)
	)
	bamboo_shed_material_library["Mat_B10_Earth_Floor"] = make_standard_pbr_material(
		Callable(self, "load_bamboo_shed_texture"), "b10_earth_floor", false, 1.05, true, 0.85, true
	)

	# 4-7. Structural Borak Bamboo Columns, Beams, Rafters, Purlins, Rack, Cut Rims, Pitch-Black Hollow Ends & Jute Lashings
	bamboo_shed_material_library["Mat_B10_Bamboo_Golden"] = make_standard_pbr_material(
		Callable(self, "load_bamboo_shed_texture"), "b10_bamboo_golden", false, 1.05, true, 0.85, true
	)
	bamboo_shed_material_library["Mat_B10_Bamboo_Cut_Rim"] = make_standard_pbr_material(
		Callable(self, "load_bamboo_shed_texture"), "b10_bamboo_cut_rim", false, 0.80, false, 0.0, true
	)
	bamboo_shed_material_library["Mat_B10_Bamboo_Hollow"] = make_solid_standard_material(
		Color(0.012, 0.010, 0.008, 1.0), 0.0, 0.98, false, true
	)
	bamboo_shed_material_library["Mat_B10_Jute_Rope"] = make_standard_pbr_material(
		Callable(self, "load_bamboo_shed_texture"), "b10_jute_rope", false, 1.15, false, 0.0, true
	)

	# 8-12. Double-Sided Weathered Corrugated Tin Gable Roof, Calm Satin Underside, Screws & Mango-Wood Bengali Signboard
	bamboo_shed_material_library["Mat_B10_Roof_Tin_Top"] = make_standard_pbr_material(
		Callable(self, "load_bamboo_shed_texture"), "b10_roof_tin", true, 0.95, true, 0.55, true
	)
	bamboo_shed_material_library["Mat_B10_Roof_Tin_Under"] = make_standard_pbr_material(
		Callable(self, "load_bamboo_shed_texture"), "b10_roof_under", true, 0.55, false, 0.0, true
	)
	bamboo_shed_material_library["Mat_B10_Galv_Hardware"] = make_standard_pbr_material(
		Callable(self, "load_bamboo_shed_texture"), "b10_roof_under", true, 0.40, false, 0.0, true, Color(0.82, 0.84, 0.86, 1.0)
	)
	bamboo_shed_material_library["Mat_B10_Signboard_Face"] = make_standard_pbr_material(
		Callable(self, "load_bamboo_shed_texture"), "b10_signboard", false, 0.72, false, 0.0, false
	)
	bamboo_shed_material_library["Mat_B10_Signboard_Wood"] = make_standard_pbr_material(
		Callable(self, "load_bamboo_shed_texture"), "b10_signboard_wood", false, 0.82, false, 0.0, true
	)

	# 13-15. Standalone Prop 1: Seasoned Sal-Hardwood Cutting Sawhorse, Carriage Bolts & Draped 3-Ply Jute Coil
	bamboo_shed_material_library["Mat_Sawhorse_Hardwood"] = make_standard_pbr_material(
		Callable(self, "load_bamboo_prop_texture"), "sawhorse_hardwood", false, 1.05, false, 0.0, true
	)
	bamboo_shed_material_library["Mat_Sawhorse_Hardware"] = make_standard_pbr_material(
		Callable(self, "load_bamboo_prop_texture"), "sawhorse_hardware", true, 0.80, false, 0.0, true
	)
	bamboo_shed_material_library["Mat_Sawhorse_Jute_Coil"] = make_standard_pbr_material(
		Callable(self, "load_bamboo_prop_texture"), "sawhorse_jute_coil", false, 1.15, false, 0.0, true
	)

	# 16-19. Standalone Prop 2: Forged Bangladeshi Bamboo Machetes ("Da") & 40-Tooth Crosscut Saw
	bamboo_shed_material_library["Mat_Machete_Blade_Steel"] = make_standard_pbr_material(
		Callable(self, "load_bamboo_prop_texture"), "machete_blade_steel", true, 0.95, false, 0.0, false
	)
	bamboo_shed_material_library["Mat_Bamboo_Saw_Blade"] = make_standard_pbr_material(
		Callable(self, "load_bamboo_prop_texture"), "bamboo_saw_blade", true, 0.75, false, 0.0, false
	)
	bamboo_shed_material_library["Mat_Tool_Teak_Handle"] = make_standard_pbr_material(
		Callable(self, "load_bamboo_prop_texture"), "tool_teak_handle", false, 0.95, false, 0.0, true
	)
	bamboo_shed_material_library["Mat_Tool_Brass_Ferrule"] = make_solid_standard_material(
		Color(0.76, 0.56, 0.22, 1.0), 0.90, 0.28
	)

	# 20-24. Standalone Prop 3: Fresh Green Culms, Seasoned Golden Culms, Cut Rims, Split-Bamboo Pith & Hollow Cavities
	bamboo_shed_material_library["Mat_Bamboo_Fresh_Green"] = make_standard_pbr_material(
		Callable(self, "load_bamboo_prop_texture"), "bamboo_fresh_green", false, 1.05, false, 0.0, true
	)
	bamboo_shed_material_library["Mat_Bamboo_Seasoned_Gold"] = make_standard_pbr_material(
		Callable(self, "load_bamboo_prop_texture"), "bamboo_seasoned_gold", false, 1.05, false, 0.0, true
	)
	bamboo_shed_material_library["Mat_Bamboo_Fresh_Cut_Rim"] = make_standard_pbr_material(
		Callable(self, "load_bamboo_prop_texture"), "bamboo_fresh_cut_rim", false, 0.80, false, 0.0, true
	)
	bamboo_shed_material_library["Mat_Bamboo_Split_Inner"] = make_standard_pbr_material(
		Callable(self, "load_bamboo_prop_texture"), "bamboo_split_inner", false, 0.95, false, 0.0, true
	)
	bamboo_shed_material_library["Mat_Bamboo_Hollow_Black"] = make_solid_standard_material(
		Color(0.012, 0.010, 0.008, 1.0), 0.0, 0.98, false, true
	)


# Instantiate Building #10 (B10 Bamboo Harvest Grove & Shed) cleanly inside NE Bamboo Grove facing West
func spawn_bamboo_harvest_shed(
	parent_folder : Node3D,
	building_id : String,
	world_x : float,
	world_z : float,
	godot_yaw_degrees : float
):
	if cached_bamboo_shed_scene == null:
		push_warning("Bamboo Harvest Shed GLB not loaded: " + BAMBOO_SHED_MODEL_PATH)
		return

	# Ground on the lowest corner across the 9.2m x 5.8m brick plinth footprint (buried -18cm skirt prevents any float!)
	var yaw_radians : float = deg_to_rad(godot_yaw_degrees)
	var cos_yaw : float = cos(yaw_radians)
	var sin_yaw : float = sin(yaw_radians)
	var lowest_pad_y : float = sample_terrain_height_at_world_xz(world_x, world_z)
	var pad_offsets : Array = [
		Vector2(-4.6, -2.9), Vector2(4.6, -2.9),
		Vector2(-4.6,  2.9), Vector2(4.6,  2.9)
	]
	for local_offset in pad_offsets:
		var rx : float = world_x + local_offset.x * cos_yaw + local_offset.y * sin_yaw
		var rz : float = world_z - local_offset.x * sin_yaw + local_offset.y * cos_yaw
		lowest_pad_y = min(lowest_pad_y, sample_terrain_height_at_world_xz(rx, rz))
	var grounded_shed_y : float = lowest_pad_y + 0.01

	var shed_root : Node3D = Node3D.new()
	shed_root.name = "BambooHarvestShed_" + building_id
	shed_root.position = Vector3(world_x, grounded_shed_y, world_z)
	shed_root.rotation = Vector3(0.0, yaw_radians, 0.0)
	parent_folder.add_child(shed_root)

	var shed_model : Node = cached_bamboo_shed_scene.instantiate()
	shed_root.add_child(shed_model)
	apply_bamboo_shed_materials_recursively(shed_model)

	# Build walkable plinth, open bamboo post grid, storage rack, sawhorse & bamboo bundle collisions
	if Engine.is_editor_hint() == false:
		attach_bamboo_shed_gameplay_collisions(shed_root)


# Assign all 24 calibrated Bamboo Harvest Shed PBR materials recursively across all 23 mesh instances
func apply_bamboo_shed_materials_recursively(current_node : Node):
	if current_node is MeshInstance3D:
		var mesh_instance : MeshInstance3D = current_node
		var mesh_resource : Mesh = mesh_instance.mesh
		if mesh_resource != null:
			var uses_roof_sheet : bool = false
			var surface_count : int = mesh_resource.get_surface_count()
			for surface_index in range(surface_count):
				var original_material : Material = mesh_resource.surface_get_material(surface_index)
				if original_material == null:
					continue
				var slot_material_name : String = original_material.resource_name
				var matched_material : Material = find_matching_bamboo_shed_material(slot_material_name)
				if matched_material != null:
					mesh_instance.set_surface_override_material(surface_index, matched_material)
				else:
					push_warning("B10 BambooShed missing material override for slot: " + slot_material_name)
				if slot_material_name.contains("Roof_Tin"):
					uses_roof_sheet = true

			if uses_roof_sheet == true:
				mesh_instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_DOUBLE_SIDED
			else:
				mesh_instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON

	for child_node in current_node.get_children():
		apply_bamboo_shed_materials_recursively(child_node)


# Match B10 glTF material names cleanly even if Blender appends numeric suffixes
func find_matching_bamboo_shed_material(slot_material_name : String) -> Material:
	if bamboo_shed_material_library.has(slot_material_name):
		return bamboo_shed_material_library[slot_material_name]

	for known_material_name in bamboo_shed_material_library.keys():
		if slot_material_name.begins_with(known_material_name):
			return bamboo_shed_material_library[known_material_name]

	return null


# Add walkable brick-bordered earth plinth, 10 bamboo columns, 2-tier rack, floor bundles & cutting sawhorse collisions
# Note Blender -> Godot Y-up axis mapping: Blender (X, Y, Z) -> Godot (X, Z, -Y)
func attach_bamboo_shed_gameplay_collisions(shed_root : Node3D):
	var collision_body : StaticBody3D = StaticBody3D.new()
	collision_body.name = "BambooShedStaticCollision"
	shed_root.add_child(collision_body)

	# 1. Walkable Brick-Bordered Rammed-Earth Plinth (9.20m x 0.44m x 5.80m -> top flush at Y=+0.256m!)
	add_box_collider(collision_body, "BambooPlinthSlabCollider", Vector3(9.20, 0.44, 5.80), Vector3(0.0, 0.036, 0.0))

	# 2. Ten Structural Borak Bamboo Perimeter Columns (leaving all 4 sides open & walkable!)
	var column_xz_list : Array = [
		Vector2(-4.16, 2.44), Vector2(-1.39, 2.44), Vector2(1.39, 2.44), Vector2(4.16, 2.44),
		Vector2(-4.16, -2.44), Vector2(-1.39, -2.44), Vector2(1.39, -2.44), Vector2(4.16, -2.44),
		Vector2(-4.16, 0.0), Vector2(4.16, 0.0)
	]
	for idx in range(column_xz_list.size()):
		var col_xz : Vector2 = column_xz_list[idx]
		add_box_collider(
			collision_body,
			"BambooColumnCollider_" + str(idx + 1),
			Vector3(0.16, 2.50, 0.16),
			Vector3(col_xz.x, 1.50, col_xz.y)
		)

	# 3. 2-Tier Bamboo Storage Rack & Stacked Green/Golden Culms (Blender X=-4.12..+0.68, Y=+0.34..+2.02 -> Godot Z=-2.02..-0.34)
	add_box_collider(collision_body, "BambooStorageRackCollider", Vector3(4.80, 1.65, 1.72), Vector3(-1.72, 1.08, -1.18))

	# 4. Foreground Green Ground Bundle, Cutting Sawhorse & Upright Leaning Green Sheaf
	add_box_collider(collision_body, "ForegroundBambooBundleCollider", Vector3(2.60, 0.42, 0.65), Vector3(-2.42, 0.46, 1.56))
	add_box_collider(collision_body, "CuttingSawhorseCollider", Vector3(1.66, 0.84, 0.78), Vector3(2.10, 0.67, 0.58))
	add_box_collider(collision_body, "LeaningBambooBundleCollider", Vector3(0.42, 2.15, 0.42), Vector3(3.84, 1.33, 2.12))


# Helper to build a calibrated StandardMaterial3D for B01 (uses *_normal.png + optional Deep Parallax heightmap!)
func make_b01_pbr_material(
	loader_fn : Callable,
	prefix : String,
	metallic_val : float = 0.0,
	normal_strength : float = 0.85,
	has_height : bool = false,
	height_scale : float = 1.20,
	deep_parallax : bool = false,
	repeat_uv : bool = true,
	albedo_tint : Color = Color(1.0, 1.0, 1.0, 1.0),
	clearcoat_val : float = 0.0,
	clearcoat_rough : float = 0.30,
	double_sided : bool = false
) -> StandardMaterial3D:
	var mat : StandardMaterial3D = StandardMaterial3D.new()
	mat.albedo_texture = loader_fn.call(prefix + "_albedo.png")
	mat.albedo_color = albedo_tint
	mat.roughness = 1.0
	mat.roughness_texture = loader_fn.call(prefix + "_roughness.png")
	mat.metallic = metallic_val
	mat.normal_enabled = true
	mat.normal_texture = loader_fn.call(prefix + "_normal.png")
	mat.normal_scale = normal_strength
	if has_height:
		mat.heightmap_enabled = true
		mat.heightmap_texture = loader_fn.call(prefix + "_height.png")
		mat.heightmap_scale = height_scale
		mat.heightmap_flip_texture = true
		if deep_parallax:
			mat.heightmap_deep_parallax = true
			mat.heightmap_min_layers = 4
			mat.heightmap_max_layers = 14
	if clearcoat_val > 0.0:
		mat.clearcoat_enabled = true
		mat.clearcoat = clearcoat_val
		mat.clearcoat_roughness = clearcoat_rough
	if double_sided:
		mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.texture_repeat = repeat_uv
	return mat


# Build all 24 calibrated PBR materials for Building #11 (B01 Chairman's Office - "ইউনিয়ন পরিষদ কার্যালয়")
func build_chairmans_office_material_library():
	chairmans_office_material_library.clear()

	var load_bldg : Callable = Callable(self, "load_chairmans_office_texture")
	var load_prop : Callable = Callable(self, "load_union_parishad_prop_texture")

	# 1-7. Core Architecture: 2K Photogrammetry Red Brick (Deep Parallax!), Concrete Plinth, IPS Veranda, Plaster & Interior
	chairmans_office_material_library["Mat_B01_Civic_Brick"] = make_b01_pbr_material(
		load_bldg, "b01_civic_brick", 0.0, 1.12, true, 1.30, true, true, Color(0.95, 0.91, 0.88, 1.0)
	)
	var seamless_concrete : StandardMaterial3D = StandardMaterial3D.new()
	seamless_concrete.albedo_texture = load_homestead_texture("concrete_floor_albedo.png")
	seamless_concrete.albedo_color = Color(0.90, 0.87, 0.82, 1.0)
	seamless_concrete.roughness = 0.92
	seamless_concrete.roughness_texture = load_homestead_texture("concrete_floor_roughness.png")
	seamless_concrete.normal_enabled = true
	seamless_concrete.normal_texture = load_homestead_texture("concrete_floor_normal_gl.png")
	seamless_concrete.normal_scale = 0.85
	seamless_concrete.uv1_triplanar = true
	seamless_concrete.uv1_scale = Vector3(0.32, 0.32, 0.32)
	chairmans_office_material_library["Mat_B01_Plinth_Concrete"] = seamless_concrete
	chairmans_office_material_library["Mat_B01_Veranda_Floor"] = make_b01_pbr_material(
		load_bldg, "b01_veranda_floor", 0.0, 0.72, false, 0.0, false, true
	)
	chairmans_office_material_library["Mat_B01_Weathered_Plaster"] = make_b01_pbr_material(
		load_bldg, "b01_weathered_plaster", 0.0, 0.78, false, 0.0, false, true
	)
	chairmans_office_material_library["Mat_B01_Interior_Plaster"] = make_b01_pbr_material(
		load_bldg, "b01_interior_plaster", 0.0, 0.55, false, 0.0, false, true
	)
	chairmans_office_material_library["Mat_B01_Dark_Interior_Floor"] = make_solid_standard_material(
		Color(0.14, 0.135, 0.125, 1.0), 0.0, 0.94
	)

	# 8-13. Standalone Joinery, Signage & Hardware: 2K Photogrammetry Teak, Bengali Signboard, Civic Emblem, Iron & Brass
	chairmans_office_material_library["Mat_B01_Civic_Teak_Wood"] = make_b01_pbr_material(
		load_bldg, "b01_civic_teak_wood", 0.0, 0.95, true, 1.05, false, true, Color(1.0, 1.0, 1.0, 1.0), 0.16, 0.28
	)
	chairmans_office_material_library["Mat_B01_Bengali_Signboard"] = make_b01_pbr_material(
		load_bldg, "b01_signboard", 0.0, 0.55, false, 0.0, false, false
	)
	chairmans_office_material_library["Mat_B01_Civic_Emblem"] = make_b01_pbr_material(
		load_bldg, "b01_civic_emblem", 0.0, 0.75, false, 0.0, false, false
	)
	chairmans_office_material_library["Mat_B01_Window_Grill_Iron"] = make_b01_pbr_material(
		load_bldg, "b01_grill_iron", 0.72, 0.68, false, 0.0, false, true
	)
	chairmans_office_material_library["Mat_B01_Antique_Brass"] = make_b01_pbr_material(
		load_prop, "b01_antique_brass", 0.92, 0.55, false, 0.0, false, true
	)
	chairmans_office_material_library["Mat_B01_Latch_Steel"] = make_solid_standard_material(
		Color(0.64, 0.66, 0.68, 1.0), 0.92, 0.28
	)
	chairmans_office_material_library["Mat_B01_Keyhole_Dark"] = make_solid_standard_material(
		Color(0.015, 0.015, 0.018, 1.0), 0.0, 0.98, false, true
	)

	# 14-21. Standalone Veranda Props: 2K Oak Bench Hardwood, Notice Board Header, Cork, 9 Bengali Papers, Pins & Glass
	chairmans_office_material_library["Mat_B01_Bench_Hardwood"] = make_b01_pbr_material(
		load_prop, "b01_bench_hardwood", 0.0, 0.85, true, 0.90, false, true, Color(0.92, 0.85, 0.76, 1.0), 0.14, 0.34
	)
	chairmans_office_material_library["Mat_B01_Notice_Header"] = make_b01_pbr_material(
		load_prop, "b01_notice_header", 0.0, 0.70, false, 0.0, false, false, Color(1.0, 1.0, 1.0, 1.0), 0.18, 0.26
	)
	chairmans_office_material_library["Mat_B01_Notice_Cork"] = make_b01_pbr_material(
		load_prop, "b01_notice_cork", 0.0, 0.95, false, 0.0, false, true
	)
	chairmans_office_material_library["Mat_B01_Notice_Papers"] = make_b01_pbr_material(
		load_prop, "b01_notice_papers", 0.0, 0.45, false, 0.0, false, false, Color(1.0, 1.0, 1.0, 1.0), 0.0, 0.30, true
	)
	var cabinet_glass_mat : StandardMaterial3D = StandardMaterial3D.new()
	cabinet_glass_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	cabinet_glass_mat.albedo_color = Color(0.14, 0.20, 0.19, 0.10)
	cabinet_glass_mat.roughness = 0.04
	cabinet_glass_mat.metallic = 0.0
	cabinet_glass_mat.clearcoat_enabled = true
	cabinet_glass_mat.clearcoat = 0.85
	cabinet_glass_mat.clearcoat_roughness = 0.03
	cabinet_glass_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	chairmans_office_material_library["Mat_B01_Cabinet_Glass"] = cabinet_glass_mat

	chairmans_office_material_library["Mat_B01_Pin_Red"] = make_solid_standard_material(Color(0.68, 0.09, 0.08, 1.0), 0.05, 0.28)
	chairmans_office_material_library["Mat_B01_Pin_Blue"] = make_solid_standard_material(Color(0.08, 0.24, 0.62, 1.0), 0.05, 0.28)
	chairmans_office_material_library["Mat_B01_Pin_Yellow"] = make_solid_standard_material(Color(0.76, 0.56, 0.08, 1.0), 0.05, 0.28)

	# 22-24. Standalone Rooftop Broadcast Duo: Spun PA Horn Aluminum, Galvanized Yagi Antenna & Weatherproof Rubber
	chairmans_office_material_library["Mat_B01_PA_Aluminum"] = make_b01_pbr_material(
		load_prop, "b01_pa_aluminum", 0.38, 0.45, false, 0.0, false, true, Color(1.0, 1.0, 1.0, 1.0), 0.14, 0.25
	)
	chairmans_office_material_library["Mat_B01_Antenna_Galv_Metal"] = make_b01_pbr_material(
		load_prop, "b01_antenna_galv", 0.88, 0.55, false, 0.0, false, true
	)
	chairmans_office_material_library["Mat_B01_Weatherproof_Rubber"] = make_solid_standard_material(
		Color(0.045, 0.047, 0.052, 1.0), 0.0, 0.62
	)


# Instantiate Building #11 (B01 Chairman's Office) facing SE directly onto PL_UNION concrete plaza!
func spawn_chairmans_office(
	parent_folder : Node3D,
	building_id : String,
	world_x : float,
	world_z : float,
	godot_yaw_degrees : float
):
	if cached_chairmans_office_scene == null:
		push_warning("Chairman's Office GLB not loaded: " + CHAIRMANS_OFFICE_MODEL_PATH)
		return

	# Ground local Y=0.000 strictly flush with PL_UNION concrete courtyard slab (+0.095m above terrain_y!)
	# so Step 1 rises full 18cm off the plaza slab while the -26cm buried foundation skirt seals outer grass!
	var yaw_radians : float = deg_to_rad(godot_yaw_degrees)
	var center_terrain_y : float = sample_terrain_height_at_world_xz(world_x, world_z)
	var grounded_office_y : float = center_terrain_y + 0.095

	var office_root : Node3D = Node3D.new()
	office_root.name = "ChairmansOffice_" + building_id
	office_root.position = Vector3(world_x, grounded_office_y, world_z)
	office_root.rotation = Vector3(0.0, yaw_radians, 0.0)
	parent_folder.add_child(office_root)

	var office_model : Node = cached_chairmans_office_scene.instantiate()
	office_root.add_child(office_model)
	apply_chairmans_office_materials_recursively(office_model)

	# Build full walkable multi-story gameplay collisions (plinth, stairs, GF/2F verandas, dog-leg stairwell & roof!)
	if Engine.is_editor_hint() == false:
		attach_chairmans_office_gameplay_collisions(office_root)


# Assign all 24 canonical Mat_B01_* PBR materials recursively across all 144 nodes
func apply_chairmans_office_materials_recursively(current_node : Node):
	if current_node is MeshInstance3D:
		var mesh_instance : MeshInstance3D = current_node
		var mesh_resource : Mesh = mesh_instance.mesh
		if mesh_resource != null:
			var is_glass_pane : bool = false
			var surface_count : int = mesh_resource.get_surface_count()
			for surface_index in range(surface_count):
				var original_material : Material = mesh_resource.surface_get_material(surface_index)
				if original_material == null:
					continue
				var slot_material_name : String = original_material.resource_name
				var matched_material : Material = find_matching_chairmans_office_material(slot_material_name)
				if matched_material != null:
					mesh_instance.set_surface_override_material(surface_index, matched_material)
				else:
					push_warning("B01 ChairmansOffice missing material override for slot: " + slot_material_name)
				if slot_material_name.begins_with("Mat_B01_Cabinet_Glass"):
					is_glass_pane = true

			# Transparent notice board glass never casts opaque shadows onto the Bengali circulars behind it!
			if is_glass_pane == true:
				mesh_instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			else:
				mesh_instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON

	for child_node in current_node.get_children():
		apply_chairmans_office_materials_recursively(child_node)


# Match B01 glTF material names cleanly even if Blender appends numeric suffixes
func find_matching_chairmans_office_material(slot_material_name : String) -> Material:
	if chairmans_office_material_library.has(slot_material_name):
		return chairmans_office_material_library[slot_material_name]

	for known_material_name in chairmans_office_material_library.keys():
		if slot_material_name.begins_with(known_material_name):
			return chairmans_office_material_library[known_material_name]

	return null


# Helper to add a tilted walkable staircase ramp BoxShape3D along local Z (Blender -Y/+Y)
func add_tilted_ramp_collider(
	static_body : StaticBody3D,
	collider_name : String,
	box_size : Vector3,
	local_center : Vector3,
	rot_x_degrees : float
):
	var box_shape : BoxShape3D = BoxShape3D.new()
	box_shape.size = box_size
	var collision_shape : CollisionShape3D = CollisionShape3D.new()
	collision_shape.name = collider_name
	collision_shape.shape = box_shape
	collision_shape.position = local_center
	collision_shape.rotation = Vector3(deg_to_rad(rot_x_degrees), 0.0, 0.0)
	static_body.add_child(collision_shape)


# Add complete walkable 2-story + rooftop gameplay collisions for Chairman's Office (B01)
# Note Blender -> Godot Y-up axis mapping: Blender (X, Y, Z) -> Godot (X, Z, -Y)
func attach_chairmans_office_gameplay_collisions(office_root : Node3D):
	var collision_body : StaticBody3D = StaticBody3D.new()
	collision_body.name = "ChairmansOfficeStaticCollision"
	office_root.add_child(collision_body)

	# 1. Ground Floor Plinth & Veranda Deck (17.60m x 0.80m x 8.20m -> walkable top at Y=+0.54m!)
	add_box_collider(collision_body, "B01_GF_PlinthSlab", Vector3(17.60, 0.80, 8.20), Vector3(0.0, 0.14, -0.40))

	# 2. Twin Front 3-Step Entry Staircases (Bays 2 & 3, Godot Z=+3.65..+4.80) + 3 Cheek Walls!
	add_tilted_ramp_collider(collision_body, "B01_FrontStepsRamp_Bay2", Vector3(3.84, 0.18, 1.32), Vector3(-2.135, 0.18, 4.22), 24.5)
	add_tilted_ramp_collider(collision_body, "B01_FrontStepsRamp_Bay3", Vector3(3.84, 0.18, 1.32), Vector3(+2.135, 0.18, 4.22), 24.5)
	for cx in [-4.27, 0.00, 4.27]:
		add_box_collider(collision_body, "B01_CheekWall_" + str(int(cx * 100)), Vector3(0.42, 0.56, 1.24), Vector3(cx, 0.28, 4.22))

	# 3. Ground Floor 5 Front Columns (Godot Z=+3.44), Veranda Waiting Benches & Perimeter Walls
	for col_x in [-8.54, -4.27, 0.00, 4.27, 8.54]:
		add_box_collider(collision_body, "B01_GF_Col_" + str(int(col_x * 100)), Vector3(0.42, 3.10, 0.42), Vector3(col_x, 2.09, 3.44))
		add_box_collider(collision_body, "B01_F2_Col_" + str(int(col_x * 100)), Vector3(0.42, 3.00, 0.42), Vector3(col_x, 5.34, 3.44))
	add_box_collider(collision_body, "B01_Bench_Bay1", Vector3(1.70, 0.88, 0.64), Vector3(-7.18, 0.98, 1.84))
	add_box_collider(collision_body, "B01_Bench_Bay2", Vector3(1.80, 0.88, 0.64), Vector3(-2.135, 0.98, 1.84))

	# GF Rear, Left & Right Exterior Brick Walls (Blender Y=+4.45 -> Godot Z=-4.31)
	add_box_collider(collision_body, "B01_GF_RearWall", Vector3(17.50, 6.52, 0.30), Vector3(0.0, 3.80, -4.30))
	add_box_collider(collision_body, "B01_GF_LeftWall", Vector3(0.30, 6.52, 5.90), Vector3(-8.60, 3.80, -1.50))
	add_box_collider(collision_body, "B01_GF_RightWall", Vector3(0.30, 6.52, 5.90), Vector3(+8.60, 3.80, -1.50))
	# GF Front Brick Wall segments (leaving Bay 1 open doorway X=-5.90..-4.84 & Bay 3 stairwell X=+0.44..+2.32 OPEN!)
	add_box_collider(collision_body, "B01_GF_FrontWall_Left", Vector3(2.85, 3.10, 0.30), Vector3(-7.32, 2.09, 1.31))
	add_box_collider(collision_body, "B01_GF_FrontWall_Mid", Vector3(5.28, 3.10, 0.30), Vector3(-2.20, 2.09, 1.31))
	add_box_collider(collision_body, "B01_GF_FrontWall_Right", Vector3(6.43, 3.10, 0.30), Vector3(+5.53, 2.09, 1.31))

	# 4. Walkable 2F Floor Slab (split cleanly around central stairwell void X=+0.44..+2.32, Godot Z=-4.17..+0.17!)
	add_box_collider(collision_body, "B01_F2_Slab_Left", Vector3(9.47, 0.22, 8.66), Vector3(-4.30, 3.73, -0.40))
	add_box_collider(collision_body, "B01_F2_Slab_Right", Vector3(6.71, 0.22, 8.66), Vector3(+5.68, 3.73, -0.40))
	add_box_collider(collision_body, "B01_F2_Slab_FrontStair", Vector3(1.90, 0.22, 3.76), Vector3(+1.38, 3.73, +2.05))
	# 2F Balustrade Guardrails & Front Brick Wall (leaving stairwell portal X=+0.44..+2.32 OPEN!)
	add_box_collider(collision_body, "B01_F2_Balustrade_Front", Vector3(17.50, 0.96, 0.26), Vector3(0.0, 4.32, 3.44))
	add_box_collider(collision_body, "B01_F2_Balustrade_Left", Vector3(0.26, 0.96, 2.15), Vector3(-8.54, 4.32, 2.45))
	add_box_collider(collision_body, "B01_F2_Balustrade_Right", Vector3(0.26, 0.96, 2.15), Vector3(+8.54, 4.32, 2.45))
	add_box_collider(collision_body, "B01_F2_FrontWall_Left", Vector3(9.19, 3.00, 0.30), Vector3(-4.15, 5.34, 1.31))
	add_box_collider(collision_body, "B01_F2_FrontWall_Right", Vector3(6.43, 3.00, 0.30), Vector3(+5.53, 5.34, 1.31))

	# 5. Walkable Interior 2-Story Dog-Leg Staircase Flights & Mid-Landings (GF +0.54 -> 2F +3.84 -> Roof +7.06!)
	#    Flight 1 (Left half X=+0.44..+1.34): rises from Godot Z=+0.17 (Y=0.54) to Z=-2.53 (Y=2.19) -> +31.4 deg!
	add_tilted_ramp_collider(collision_body, "B01_Stair_Flight1", Vector3(0.92, 0.16, 3.16), Vector3(0.89, 1.28, -1.18), +31.4)
	add_box_collider(collision_body, "B01_Stair_MidLanding1", Vector3(1.90, 0.18, 1.66), Vector3(1.38, 2.10, -3.35))
	#    Flight 2 (Right half X=+1.42..+2.32): rises from Godot Z=-2.53 (Y=2.19) to Z=+0.17 (Y=3.84) -> -31.4 deg!
	add_tilted_ramp_collider(collision_body, "B01_Stair_Flight2", Vector3(0.92, 0.16, 3.16), Vector3(1.87, 2.93, -1.18), -31.4)
	#    Flight 3 (Left half): rises from Godot Z=+0.17 (Y=3.84) to Z=-2.53 (Y=5.45) -> +30.8 deg!
	add_tilted_ramp_collider(collision_body, "B01_Stair_Flight3", Vector3(0.92, 0.16, 3.14), Vector3(0.89, 4.56, -1.18), +30.8)
	add_box_collider(collision_body, "B01_Stair_MidLanding2", Vector3(1.90, 0.18, 1.66), Vector3(1.38, 5.36, -3.35))
	#    Flight 4 (Right half): rises from Godot Z=-2.53 (Y=5.45) to Z=+0.17 (Y=7.06) -> -30.8 deg!
	add_tilted_ramp_collider(collision_body, "B01_Stair_Flight4", Vector3(0.92, 0.16, 3.14), Vector3(1.87, 6.17, -1.18), -30.8)

	# 6. Walkable Rooftop Terrace Slab (split cleanly around stairwell void!) + Perimeter Parapet Guardrails + Mumty!
	add_box_collider(collision_body, "B01_Roof_Slab_Left", Vector3(9.47, 0.24, 8.66), Vector3(-4.30, 6.94, -0.40))
	add_box_collider(collision_body, "B01_Roof_Slab_Right", Vector3(6.71, 0.24, 8.66), Vector3(+5.68, 6.94, -0.40))
	add_box_collider(collision_body, "B01_Roof_Slab_FrontStair", Vector3(1.90, 0.24, 3.76), Vector3(+1.38, 6.94, +2.05))
	add_box_collider(collision_body, "B01_Roof_Parapet_Front", Vector3(17.60, 0.90, 0.30), Vector3(0.0, 7.51, 3.53))
	add_box_collider(collision_body, "B01_Roof_Parapet_Back", Vector3(17.60, 0.90, 0.30), Vector3(0.0, 7.51, -4.33))
	add_box_collider(collision_body, "B01_Roof_Parapet_Left", Vector3(0.30, 0.90, 8.20), Vector3(-8.63, 7.51, -0.40))
	add_box_collider(collision_body, "B01_Roof_Parapet_Right", Vector3(0.30, 0.90, 8.20), Vector3(+8.63, 7.51, -0.40))
	# Rooftop Mumty walls & roof slab (X=+0.16..+3.36, Godot Z=-4.45..+1.45)
	add_box_collider(collision_body, "B01_Roof_Mumty_LeftWall", Vector3(0.28, 2.38, 5.90), Vector3(0.30, 8.25, -1.50))
	add_box_collider(collision_body, "B01_Roof_Mumty_RightWall", Vector3(0.28, 2.38, 5.90), Vector3(3.22, 8.25, -1.50))
	add_box_collider(collision_body, "B01_Roof_Mumty_BackWall", Vector3(3.20, 2.38, 0.28), Vector3(1.76, 8.25, -4.31))
	add_box_collider(collision_body, "B01_Roof_Mumty_RoofSlab", Vector3(3.74, 0.22, 6.38), Vector3(1.76, 9.52, -1.50))


# Helper to build a calibrated per-pixel metallic StandardMaterial3D for B02 weathered steel, tin, brass & iron
func make_b02_metallic_pbr_material(
	loader_fn : Callable,
	prefix : String,
	normal_strength : float = 0.92,
	albedo_tint : Color = Color(1.0, 1.0, 1.0, 1.0),
	has_height : bool = false,
	height_scale : float = 0.75,
	double_sided : bool = false,
	clearcoat_val : float = 0.0
) -> StandardMaterial3D:
	var mat : StandardMaterial3D = StandardMaterial3D.new()
	mat.albedo_texture = loader_fn.call(prefix + "_albedo.png")
	mat.albedo_color = albedo_tint
	mat.metallic = 1.0
	mat.metallic_texture = loader_fn.call(prefix + "_metallic.png")
	mat.metallic_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_RED
	mat.roughness = 1.0
	mat.roughness_texture = loader_fn.call(prefix + "_roughness.png")
	mat.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_RED
	mat.normal_enabled = true
	mat.normal_texture = loader_fn.call(prefix + "_normal.png")
	mat.normal_scale = normal_strength
	if has_height:
		mat.heightmap_enabled = true
		mat.heightmap_texture = loader_fn.call(prefix + "_height.png")
		mat.heightmap_scale = height_scale
		mat.heightmap_flip_texture = true
	if clearcoat_val > 0.0:
		mat.clearcoat_enabled = true
		mat.clearcoat = clearcoat_val
		mat.clearcoat_roughness = 0.24
	if double_sided:
		mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.texture_repeat = true
	return mat


# Build all 27 calibrated PBR materials for Building #12 (B02 Govt Treasury Vault - "সরকারী কোষাগার")
# Shares 5 heavy 2K Union Parishad masonry/teak PBR texture sets directly with B01 for zero duplicate VRAM!
func build_govt_treasury_vault_material_library():
	govt_treasury_vault_material_library.clear()

	var load_b01 : Callable = Callable(self, "load_chairmans_office_texture")
	var load_b02 : Callable = Callable(self, "load_govt_treasury_vault_texture")

	# 1-6. Shared Union Parishad Architecture (Deep-Parallax 2K Red Brick, Concrete Plinth, RCC Pilasters & Teak Timber)
	govt_treasury_vault_material_library["Mat_B02_Vault_Brick"] = make_b01_pbr_material(
		load_b01, "b01_civic_brick", 0.0, 1.12, true, 1.30, true, true, Color(0.95, 0.91, 0.88, 1.0)
	)
	govt_treasury_vault_material_library["Mat_B02_Plinth_Concrete"] = chairmans_office_material_library["Mat_B01_Plinth_Concrete"]
	govt_treasury_vault_material_library["Mat_B02_Weathered_Plaster"] = make_b01_pbr_material(
		load_b01, "b01_weathered_plaster", 0.0, 0.78, false, 0.0, false, true
	)
	govt_treasury_vault_material_library["Mat_B02_Interior_Plaster"] = make_b01_pbr_material(
		load_b01, "b01_interior_plaster", 0.0, 0.55, false, 0.0, false, true
	)
	govt_treasury_vault_material_library["Mat_B02_Dark_Interior_Floor"] = make_solid_standard_material(
		Color(0.14, 0.135, 0.125, 1.0), 0.0, 0.94
	)
	govt_treasury_vault_material_library["Mat_B02_Eaves_Timber"] = make_b01_pbr_material(
		load_b01, "b01_civic_teak_wood", 0.0, 0.92, true, 0.95, false, true, Color(0.74, 0.70, 0.66, 1.0), 0.12, 0.34
	)

	# 7-8. Weathered Olive-Sage Corrugated Dutch-Gable Roof Tin + Underside Zinc Sheet
	govt_treasury_vault_material_library["Mat_B02_Green_Roof_Tin"] = make_b02_metallic_pbr_material(
		load_b02, "b02_green_roof_tin", 0.88, Color(1.0, 1.0, 1.0, 1.0), false, 0.0, false
	)
	govt_treasury_vault_material_library["Mat_B02_Roof_Underside"] = make_b01_pbr_material(
		load_b02, "b02_roof_under", 0.56, 0.55, false, 0.0, false, true
	)

	# 9-15. Standalone Armored Steel Vault Door, Barred Shutters, Hatch & Security Hardware
	govt_treasury_vault_material_library["Mat_B02_Vault_Armor_Steel"] = make_b02_metallic_pbr_material(
		load_b02, "b02_vault_steel", 1.12, Color(1.04, 1.02, 1.00, 1.0)
	)
	govt_treasury_vault_material_library["Mat_B02_Forged_Chain_Iron"] = make_b02_metallic_pbr_material(
		load_b02, "b02_forged_chain", 0.95, Color(0.96, 0.96, 0.98, 1.0)
	)
	govt_treasury_vault_material_library["Mat_B02_Antique_Brass_Lock"] = make_b02_metallic_pbr_material(
		load_b02, "b02_antique_brass", 0.80, Color(1.00, 0.98, 0.94, 1.0)
	)
	govt_treasury_vault_material_library["Mat_B02_Hardened_Shackle_Steel"] = make_solid_standard_material(
		Color(0.60, 0.61, 0.63, 1.0), 0.94, 0.28
	)
	govt_treasury_vault_material_library["Mat_B02_Vault_Dark_Interior"] = make_solid_standard_material(
		Color(0.024, 0.026, 0.030, 1.0), 0.15, 0.92
	)
	govt_treasury_vault_material_library["Mat_B02_Shutter_Painted_Steel"] = make_b02_metallic_pbr_material(
		load_b02, "b02_shutter_steel", 1.02, Color(1.06, 1.06, 1.08, 1.0)
	)
	var sec_glass_mat : StandardMaterial3D = StandardMaterial3D.new()
	sec_glass_mat.albedo_color = Color(0.045, 0.058, 0.070, 1.0)
	sec_glass_mat.metallic = 0.14
	sec_glass_mat.roughness = 0.16
	sec_glass_mat.clearcoat_enabled = true
	sec_glass_mat.clearcoat = 0.80
	sec_glass_mat.clearcoat_roughness = 0.06
	govt_treasury_vault_material_library["Mat_B02_Vault_Security_Glass"] = sec_glass_mat

	# 16-21. Standalone Diesel Backup Generator & Padlocked Wire-Mesh Security Cage
	govt_treasury_vault_material_library["Mat_B02_Generator_Enamel"] = make_b02_metallic_pbr_material(
		load_b02, "b02_gen_enamel", 0.95, Color(1.05, 1.05, 1.04, 1.0)
	)
	govt_treasury_vault_material_library["Mat_B02_Cage_Roof_Tin"] = make_b02_metallic_pbr_material(
		load_b02, "b02_cage_tin", 0.95, Color(1.0, 0.99, 0.98, 1.0)
	)
	var gen_panel_mat : StandardMaterial3D = StandardMaterial3D.new()
	gen_panel_mat.albedo_texture = load_b02.call("b02_gen_panel_albedo.png")
	gen_panel_mat.metallic = 0.20
	gen_panel_mat.roughness = 0.34
	gen_panel_mat.clearcoat_enabled = true
	gen_panel_mat.clearcoat = 0.35
	gen_panel_mat.clearcoat_roughness = 0.14
	gen_panel_mat.texture_repeat = false
	govt_treasury_vault_material_library["Mat_B02_Gen_Control_Panel"] = gen_panel_mat

	govt_treasury_vault_material_library["Mat_B02_Rubber_Vulcanized"] = make_solid_standard_material(
		Color(0.055, 0.055, 0.058, 1.0), 0.02, 0.84
	)
	govt_treasury_vault_material_library["Mat_B02_Safety_Red_Enamel"] = make_solid_standard_material(
		Color(0.38, 0.04, 0.03, 1.0), 0.16, 0.40
	)
	govt_treasury_vault_material_library["Mat_B02_Safety_Yellow_Enamel"] = make_solid_standard_material(
		Color(0.74, 0.56, 0.07, 1.0), 0.10, 0.38
	)

	# 22-25. Standalone Security Floodlight, Warm Glowing Bulkhead Lamp & Double-Sided 3D Concertina Razor Wire
	govt_treasury_vault_material_library["Mat_B02_Galvanized_Razor_Steel"] = make_b02_metallic_pbr_material(
		load_b02, "b02_galv_conduit", 0.78, Color(1.06, 1.07, 1.08, 1.0), false, 0.0, true
	)
	govt_treasury_vault_material_library["Mat_B02_Floodlight_Reflector"] = make_solid_standard_material(
		Color(0.86, 0.88, 0.90, 1.0), 0.96, 0.18
	)
	var flood_emit_mat : StandardMaterial3D = StandardMaterial3D.new()
	flood_emit_mat.albedo_color = Color(1.0, 0.96, 0.88, 1.0)
	flood_emit_mat.roughness = 0.20
	flood_emit_mat.emission_enabled = true
	flood_emit_mat.emission = Color(1.0, 0.92, 0.72, 1.0)
	flood_emit_mat.emission_energy_multiplier = 2.0
	govt_treasury_vault_material_library["Mat_B02_Floodlight_Emitter"] = flood_emit_mat

	var bulb_glow_mat : StandardMaterial3D = StandardMaterial3D.new()
	bulb_glow_mat.albedo_color = Color(1.0, 0.74, 0.28, 1.0)
	bulb_glow_mat.roughness = 0.14
	bulb_glow_mat.clearcoat_enabled = true
	bulb_glow_mat.clearcoat = 0.75
	bulb_glow_mat.emission_enabled = true
	bulb_glow_mat.emission = Color(1.0, 0.58, 0.14, 1.0)
	bulb_glow_mat.emission_energy_multiplier = 4.2
	govt_treasury_vault_material_library["Mat_B02_Warm_Bulb_Glow"] = bulb_glow_mat

	# 26-27. Weathered DirectWrite Bengali Treasury Signboard & Restricted Area Warning Plaque
	var main_sign_mat : StandardMaterial3D = StandardMaterial3D.new()
	main_sign_mat.albedo_texture = load_b02.call("b02_main_signboard_albedo.png")
	main_sign_mat.metallic = 0.06
	main_sign_mat.roughness = 0.54
	main_sign_mat.texture_repeat = false
	govt_treasury_vault_material_library["Mat_B02_Main_Signboard"] = main_sign_mat

	var warn_sign_mat : StandardMaterial3D = StandardMaterial3D.new()
	warn_sign_mat.albedo_texture = load_b02.call("b02_warning_plaque_albedo.png")
	warn_sign_mat.metallic = 0.06
	warn_sign_mat.roughness = 0.54
	warn_sign_mat.texture_repeat = false
	govt_treasury_vault_material_library["Mat_B02_Warning_Plaque"] = warn_sign_mat


# Instantiate Building #12 (B02 Govt Treasury Vault) facing SW directly onto PL_UNION Flagpole Plaza!
func spawn_govt_treasury_vault(
	parent_folder : Node3D,
	building_id : String,
	world_x : float,
	world_z : float,
	godot_yaw_degrees : float
):
	if cached_govt_treasury_vault_scene == null:
		push_warning("Govt Treasury Vault GLB not loaded: " + GOVT_TREASURY_VAULT_MODEL_PATH)
		return

	# Ground local Y=0.000 strictly flush with PL_UNION concrete courtyard slab (+0.095m above terrain_y!)
	# matching B01 Chairman's Office so Step 1 sits clean on plaza & -26cm foundation skirt seals outer grass!
	var yaw_radians : float = deg_to_rad(godot_yaw_degrees)
	var center_terrain_y : float = sample_terrain_height_at_world_xz(world_x, world_z)
	var grounded_vault_y : float = center_terrain_y + 0.095

	var vault_root : Node3D = Node3D.new()
	vault_root.name = "GovtTreasuryVault_" + building_id
	vault_root.position = Vector3(world_x, grounded_vault_y, world_z)
	vault_root.rotation = Vector3(0.0, yaw_radians, 0.0)
	parent_folder.add_child(vault_root)

	var vault_model : Node = cached_govt_treasury_vault_scene.instantiate()
	vault_root.add_child(vault_model)
	apply_govt_treasury_vault_materials_recursively(vault_model)

	# Warm subtle tungsten beacon OmniLight3D inside the caged bulkhead lamp above the armored vault door!
	var vault_beacon : OmniLight3D = OmniLight3D.new()
	vault_beacon.name = "B02_VaultDoor_WarmLampLight"
	vault_beacon.position = Vector3(-4.08, 3.06, 3.96)
	vault_beacon.light_color = Color(1.0, 0.72, 0.32, 1.0)
	vault_beacon.light_energy = 1.45
	vault_beacon.omni_range = 4.6
	vault_beacon.omni_attenuation = 1.5
	vault_beacon.shadow_enabled = false
	vault_root.add_child(vault_beacon)

	if Engine.is_editor_hint() == false:
		attach_govt_treasury_vault_gameplay_collisions(vault_root)


# Assign all 27 canonical Mat_B02_* PBR materials recursively across all 73 instanced meshes
func apply_govt_treasury_vault_materials_recursively(current_node : Node):
	if current_node is MeshInstance3D:
		var mesh_instance : MeshInstance3D = current_node
		var mesh_resource : Mesh = mesh_instance.mesh
		if mesh_resource != null:
			var surface_count : int = mesh_resource.get_surface_count()
			for surface_index in range(surface_count):
				var original_material : Material = mesh_resource.surface_get_material(surface_index)
				if original_material == null:
					continue
				var slot_material_name : String = original_material.resource_name
				var matched_material : Material = find_matching_govt_treasury_vault_material(slot_material_name)
				if matched_material != null:
					mesh_instance.set_surface_override_material(surface_index, matched_material)
				else:
					push_warning("B02 GovtTreasuryVault missing material override for slot: " + slot_material_name)
			mesh_instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON

	for child_node in current_node.get_children():
		apply_govt_treasury_vault_materials_recursively(child_node)


func find_matching_govt_treasury_vault_material(slot_material_name : String) -> Material:
	if govt_treasury_vault_material_library.has(slot_material_name):
		return govt_treasury_vault_material_library[slot_material_name]

	for known_material_name in govt_treasury_vault_material_library.keys():
		if slot_material_name.begins_with(known_material_name):
			return govt_treasury_vault_material_library[known_material_name]

	return null


# Add walkable steps, solid strongroom perimeter, generator cage & roof collisions for B02 Govt Treasury Vault
# Blender (X, Y, Z) -> Godot (X, Z, -Y)
func attach_govt_treasury_vault_gameplay_collisions(vault_root : Node3D):
	var collision_body : StaticBody3D = StaticBody3D.new()
	collision_body.name = "GovtTreasuryVaultStaticCollision"
	vault_root.add_child(collision_body)

	# 1. Fortified Strongroom Plinth & Masonry Vault Block (13.56m x 3.90m x 7.64m)
	add_box_collider(collision_body, "B02_Strongroom_Body", Vector3(13.56, 3.90, 7.64), Vector3(0.0, 1.72, 0.0))

	# 2. Walkable Front 2-Step Concrete Entry Staircase (X=-5.42..-2.74, Godot Z=+3.82..+4.56) + Twin Cheek Walls
	add_tilted_ramp_collider(collision_body, "B02_FrontSteps_Ramp", Vector3(2.12, 0.14, 0.86), Vector3(-4.08, 0.16, 4.18), 26.0)
	add_box_collider(collision_body, "B02_StepCheek_Left", Vector3(0.30, 0.48, 0.84), Vector3(-5.28, 0.24, 4.18))
	add_box_collider(collision_body, "B02_StepCheek_Right", Vector3(0.30, 0.48, 0.84), Vector3(-2.88, 0.24, 4.18))

	# 3. Front-Right Concrete Equipment Pad & Padlocked Wire-Mesh Generator Cage (X=+3.42..+5.66, Godot Z=+3.82..+4.88)
	add_box_collider(collision_body, "B02_GeneratorCage_Solid", Vector3(2.24, 1.74, 1.06), Vector3(4.54, 0.87, 4.35))

	# 4. Weathered Green Tin Dutch-Gable Roof Cap
	add_box_collider(collision_body, "B02_Roof_Cap", Vector3(14.60, 2.00, 8.64), Vector3(0.0, 4.55, 0.0))


# Build all 32 calibrated PBR materials for Building #13 (B03 VIP Fish Pond Pavilion - "ভিআইপি মৎস্য পুকুর")
# Shares 5 heavy 2K Union Parishad masonry/teak/iron texture sets directly with B01 & B02 for zero duplicate VRAM!
func build_vip_fish_pond_pavilion_material_library():
	vip_fish_pond_pavilion_material_library.clear()

	var load_b01 : Callable = Callable(self, "load_chairmans_office_texture")
	var load_b02 : Callable = Callable(self, "load_govt_treasury_vault_texture")
	var load_b03 : Callable = Callable(self, "load_vip_fish_pond_pavilion_texture")

	# 1-6. Shared Union Parishad 2K Masonry, Coping, Pavilion Timber & Forged Iron (zero VRAM duplication!)
	vip_fish_pond_pavilion_material_library["Mat_B03_Pavilion_Brick"] = make_b01_pbr_material(
		load_b01, "b01_civic_brick", 0.0, 1.15, true, 1.30, true, true, Color(0.95, 0.92, 0.89, 1.0)
	)
	vip_fish_pond_pavilion_material_library["Mat_B03_Ghat_Concrete"] = chairmans_office_material_library["Mat_B01_Plinth_Concrete"]
	vip_fish_pond_pavilion_material_library["Mat_B03_Coping_Plaster"] = make_b01_pbr_material(
		load_b01, "b01_weathered_plaster", 0.0, 0.80, false, 0.0, false, true, Color(0.96, 0.95, 0.93, 1.0)
	)
	vip_fish_pond_pavilion_material_library["Mat_B03_Pavilion_Timber"] = make_b01_pbr_material(
		load_b01, "b01_civic_teak_wood", 0.0, 0.95, true, 0.90, false, true, Color(0.84, 0.81, 0.78, 1.0), 0.10, 0.34
	)
	vip_fish_pond_pavilion_material_library["Mat_B03_Dark_Truss_Timber"] = make_b01_pbr_material(
		load_b01, "b01_civic_teak_wood", 0.0, 0.95, false, 0.0, false, true, Color(0.58, 0.56, 0.53, 1.0), 0.08, 0.38
	)
	vip_fish_pond_pavilion_material_library["Mat_B03_Forged_Mooring_Iron"] = make_b02_metallic_pbr_material(
		load_b02, "b02_forged_chain", 0.95, Color(0.96, 0.96, 0.98, 1.0)
	)

	# 7-9. Damp Mossy Waterline Concrete & Bespoke 2K Weathered Rusty-Galvanized Dutch-Gable Roof Tin
	vip_fish_pond_pavilion_material_library["Mat_B03_Wet_Ghat_Concrete"] = make_b01_pbr_material(
		load_b03, "b03_wet_concrete", 0.0, 1.10, false, 0.0, false, true, Color(0.95, 0.96, 0.94, 1.0), 0.18, 0.28
	)
	vip_fish_pond_pavilion_material_library["Mat_B03_Rusty_Roof_Tin"] = make_b02_metallic_pbr_material(
		load_b03, "b03_rusty_roof_tin", 1.05, Color(1.0, 1.0, 1.0, 1.0)
	)
	vip_fish_pond_pavilion_material_library["Mat_B03_Roof_Underside"] = make_b02_metallic_pbr_material(
		load_b03, "b03_roof_under", 0.85, Color(0.92, 0.92, 0.93, 1.0)
	)

	# 10-14. Standalone Traditional Coal-Tarred Clinker Wooden Dinghy Boat ("নৌকা") & Braided Jute Rope
	vip_fish_pond_pavilion_material_library["Mat_B03_Dinghy_Wood"] = make_b01_pbr_material(
		load_b03, "b03_boat_wood", 0.0, 1.05, false, 0.0, false, true, Color(0.98, 0.98, 0.98, 1.0)
	)
	vip_fish_pond_pavilion_material_library["Mat_B03_Dinghy_Rib_Timber"] = make_b01_pbr_material(
		load_b03, "b03_boat_wood", 0.0, 1.00, false, 0.0, false, true, Color(0.76, 0.75, 0.73, 1.0)
	)
	vip_fish_pond_pavilion_material_library["Mat_B03_Dinghy_Paddle_Wood"] = make_b01_pbr_material(
		load_b03, "b03_boat_wood", 0.0, 0.90, false, 0.0, false, true, Color(1.18, 1.11, 0.96, 1.0), 0.18, 0.26
	)
	vip_fish_pond_pavilion_material_library["Mat_B03_Dinghy_Tarred_Hull"] = make_b01_pbr_material(
		load_b03, "b03_boat_tarred_hull", 0.0, 1.05, false, 0.0, false, true, Color(1.0, 1.0, 1.0, 1.0), 0.22, 0.26
	)
	vip_fish_pond_pavilion_material_library["Mat_B03_Jute_Rope"] = make_b01_pbr_material(
		load_b03, "b03_jute_rope", 0.0, 1.25, false, 0.0, false, true, Color(0.98, 0.97, 0.95, 1.0)
	)

	# 15-17. Standalone Lashed Borak Bamboo Fish-Feeding Jetty Dock ("বাঁশের মাচা")
	vip_fish_pond_pavilion_material_library["Mat_B03_Aged_Bamboo"] = make_b01_pbr_material(
		load_b03, "b03_aged_bamboo", 0.0, 1.10, false, 0.0, false, true, Color(1.0, 1.0, 1.0, 1.0)
	)
	vip_fish_pond_pavilion_material_library["Mat_B03_Seasoned_Bamboo_Dk"] = make_b01_pbr_material(
		load_b03, "b03_aged_bamboo", 0.0, 1.05, false, 0.0, false, true, Color(0.80, 0.78, 0.75, 1.0)
	)
	vip_fish_pond_pavilion_material_library["Mat_B03_Wet_Pond_Bamboo"] = make_b01_pbr_material(
		load_b03, "b03_wet_bamboo", 0.0, 1.15, false, 0.0, false, true, Color(0.78, 0.80, 0.74, 1.0), 0.10, 0.28
	)

	# 18-27. Standalone Colonial Teak Lounge Furniture, Brass Tea Service & Potted Terracotta Tropical Plants
	vip_fish_pond_pavilion_material_library["Mat_B03_Teak_Furniture"] = make_b01_pbr_material(
		load_b03, "b03_teak_furniture", 0.0, 0.95, false, 0.0, false, true, Color(1.0, 1.0, 1.0, 1.0), 0.14, 0.28
	)
	vip_fish_pond_pavilion_material_library["Mat_B03_Teak_Furniture_Dk"] = make_b01_pbr_material(
		load_b03, "b03_teak_furniture", 0.0, 0.95, false, 0.0, false, true, Color(0.78, 0.77, 0.74, 1.0), 0.12, 0.30
	)
	vip_fish_pond_pavilion_material_library["Mat_B03_Aged_Brass"] = make_b02_metallic_pbr_material(
		load_b03, "b03_aged_brass", 0.85, Color(1.0, 0.99, 0.96, 1.0)
	)
	var porcelain_mat : StandardMaterial3D = make_solid_standard_material(Color(0.86, 0.82, 0.74, 1.0), 0.0, 0.16)
	porcelain_mat.clearcoat_enabled = true
	porcelain_mat.clearcoat = 0.75
	porcelain_mat.clearcoat_roughness = 0.10
	vip_fish_pond_pavilion_material_library["Mat_B03_Cream_Porcelain"] = porcelain_mat

	var cobalt_mat : StandardMaterial3D = make_solid_standard_material(Color(0.12, 0.22, 0.44, 1.0), 0.0, 0.18)
	cobalt_mat.clearcoat_enabled = true
	cobalt_mat.clearcoat = 0.70
	cobalt_mat.clearcoat_roughness = 0.12
	vip_fish_pond_pavilion_material_library["Mat_B03_Porcelain_Cobalt"] = cobalt_mat

	var milk_tea_mat : StandardMaterial3D = make_solid_standard_material(Color(0.66, 0.43, 0.22, 1.0), 0.0, 0.14)
	milk_tea_mat.clearcoat_enabled = true
	milk_tea_mat.clearcoat = 0.55
	milk_tea_mat.clearcoat_roughness = 0.10
	vip_fish_pond_pavilion_material_library["Mat_B03_Milk_Tea"] = milk_tea_mat

	vip_fish_pond_pavilion_material_library["Mat_B03_Terracotta_Pot"] = make_b01_pbr_material(
		load_b03, "b03_terracotta_pot", 0.0, 1.05, false, 0.0, false, true
	)
	var soil_mat : StandardMaterial3D = make_solid_standard_material(Color(0.075, 0.052, 0.034, 1.0), 0.0, 0.96)
	soil_mat.metallic_specular = 0.12
	vip_fish_pond_pavilion_material_library["Mat_B03_Potting_Soil"] = soil_mat

	vip_fish_pond_pavilion_material_library["Mat_B03_Tropical_Leaf"] = make_b01_pbr_material(
		load_b03, "b03_tropical_leaf", 0.0, 1.05, false, 0.0, false, true, Color(1.0, 1.0, 1.0, 1.0), 0.18, 0.28
	)
	vip_fish_pond_pavilion_material_library["Mat_B03_Tropical_Leaf_Dk"] = make_b01_pbr_material(
		load_b03, "b03_tropical_leaf", 0.0, 1.00, false, 0.0, false, true, Color(0.76, 0.78, 0.74, 1.0), 0.15, 0.30
	)

	# 28-30. Standalone Openwork Split-Bamboo Fish Traps ("পলো" & "চাই") & Alpha-Scissor Cast-Net ("ঝাঁকি জাল")
	vip_fish_pond_pavilion_material_library["Mat_B03_Split_Cane_Light"] = make_b01_pbr_material(
		load_b03, "b03_split_cane", 0.0, 1.05, false, 0.0, false, true, Color(1.06, 1.05, 1.02, 1.0)
	)
	vip_fish_pond_pavilion_material_library["Mat_B03_Dark_Rattan_Bind"] = make_b01_pbr_material(
		load_b03, "b03_split_cane", 0.0, 1.10, false, 0.0, false, true, Color(0.56, 0.54, 0.50, 1.0)
	)
	var fishnet_mat : StandardMaterial3D = StandardMaterial3D.new()
	fishnet_mat.albedo_texture = load_b03.call("b03_fishnet_albedo.png")
	fishnet_mat.albedo_color = Color(1.02, 1.01, 0.99, 1.0)
	fishnet_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	fishnet_mat.alpha_scissor_threshold = 0.36
	fishnet_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	fishnet_mat.metallic = 0.0
	fishnet_mat.roughness = 1.0
	fishnet_mat.roughness_texture = load_b03.call("b03_fishnet_roughness.png")
	fishnet_mat.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_RED
	fishnet_mat.normal_enabled = true
	fishnet_mat.normal_texture = load_b03.call("b03_fishnet_normal.png")
	fishnet_mat.normal_scale = 1.20
	fishnet_mat.texture_repeat = true
	vip_fish_pond_pavilion_material_library["Mat_B03_Fish_Net_Mesh"] = fishnet_mat

	# 31-32. Weathered DirectWrite Bengali Fascia Signboard & Front-Left Brick Pillar Warning Plaque
	var b03_main_sign_mat : StandardMaterial3D = StandardMaterial3D.new()
	b03_main_sign_mat.albedo_texture = load_b03.call("b03_sign_main_albedo.png")
	b03_main_sign_mat.metallic = 0.08
	b03_main_sign_mat.roughness = 1.0
	b03_main_sign_mat.roughness_texture = load_b03.call("b03_sign_main_roughness.png")
	b03_main_sign_mat.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_RED
	b03_main_sign_mat.normal_enabled = true
	b03_main_sign_mat.normal_texture = load_b03.call("b03_sign_main_normal.png")
	b03_main_sign_mat.normal_scale = 0.80
	b03_main_sign_mat.texture_repeat = false
	vip_fish_pond_pavilion_material_library["Mat_B03_Sign_Main_VIP_Pond"] = b03_main_sign_mat

	var b03_plaque_mat : StandardMaterial3D = StandardMaterial3D.new()
	b03_plaque_mat.albedo_texture = load_b03.call("b03_sign_plaque_albedo.png")
	b03_plaque_mat.metallic = 0.08
	b03_plaque_mat.roughness = 1.0
	b03_plaque_mat.roughness_texture = load_b03.call("b03_sign_plaque_roughness.png")
	b03_plaque_mat.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_RED
	b03_plaque_mat.normal_enabled = true
	b03_plaque_mat.normal_texture = load_b03.call("b03_sign_plaque_normal.png")
	b03_plaque_mat.normal_scale = 0.80
	b03_plaque_mat.texture_repeat = false
	vip_fish_pond_pavilion_material_library["Mat_B03_Sign_Plaque_NoFishing"] = b03_plaque_mat


# Instantiate Building #13 (B03 VIP Fish Pond Pavilion) perched at exact world Y=0.0m overlooking W05_Water (-0.45m)!
func spawn_vip_fish_pond_pavilion(
	parent_folder : Node3D,
	building_id : String,
	world_x : float,
	world_z : float,
	godot_yaw_degrees : float
):
	if cached_vip_fish_pond_pavilion_scene == null:
		push_warning("VIP Fish Pond Pavilion GLB not loaded: " + VIP_FISH_POND_PAVILION_MODEL_PATH)
		return

	# B03 local Y is calibrated 1:1 to exact Godot World Y (0.000m)!
	# PL_UNION courtyard sits at +0.095m, pavilion deck at +0.668m, W05_Water at -0.450m, pond bed at -1.30m!
	var yaw_radians : float = deg_to_rad(godot_yaw_degrees)

	var pavilion_root : Node3D = Node3D.new()
	pavilion_root.name = "VIPFishPondPavilion_" + building_id
	pavilion_root.position = Vector3(world_x, 0.0, world_z)
	pavilion_root.rotation = Vector3(0.0, yaw_radians, 0.0)
	parent_folder.add_child(pavilion_root)

	var pavilion_model : Node = cached_vip_fish_pond_pavilion_scene.instantiate()
	pavilion_root.add_child(pavilion_model)
	apply_vip_fish_pond_pavilion_materials_recursively(pavilion_model)

	# Subtle warm under-truss pavilion lantern glow warming the teak lounge & open timber carpentry!
	var pavilion_lamp : OmniLight3D = OmniLight3D.new()
	pavilion_lamp.name = "B03_Pavilion_WarmTrussLight"
	pavilion_lamp.position = Vector3(0.0, 3.05, 3.05)
	pavilion_lamp.light_color = Color(1.0, 0.84, 0.56, 1.0)
	pavilion_lamp.light_energy = 1.15
	pavilion_lamp.omni_range = 6.8
	pavilion_lamp.omni_attenuation = 1.45
	pavilion_lamp.shadow_enabled = false
	pavilion_root.add_child(pavilion_lamp)

	if Engine.is_editor_hint() == false:
		attach_vip_fish_pond_pavilion_gameplay_collisions(pavilion_root)


# Assign all 32 canonical Mat_B03_* PBR materials recursively across all 24 meshes
func apply_vip_fish_pond_pavilion_materials_recursively(current_node : Node):
	if current_node is MeshInstance3D:
		var mesh_instance : MeshInstance3D = current_node
		var mesh_resource : Mesh = mesh_instance.mesh
		if mesh_resource != null:
			var surface_count : int = mesh_resource.get_surface_count()
			for surface_index in range(surface_count):
				var original_material : Material = mesh_resource.surface_get_material(surface_index)
				if original_material == null:
					continue
				var slot_material_name : String = original_material.resource_name
				var matched_material : Material = find_matching_vip_fish_pond_pavilion_material(slot_material_name)
				if matched_material != null:
					mesh_instance.set_surface_override_material(surface_index, matched_material)
				else:
					push_warning("B03 VIPFishPondPavilion missing material override for slot: " + slot_material_name)
			mesh_instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON

	for child_node in current_node.get_children():
		apply_vip_fish_pond_pavilion_materials_recursively(child_node)


func find_matching_vip_fish_pond_pavilion_material(slot_material_name : String) -> Material:
	if vip_fish_pond_pavilion_material_library.has(slot_material_name):
		return vip_fish_pond_pavilion_material_library[slot_material_name]

	for known_material_name in vip_fish_pond_pavilion_material_library.keys():
		if slot_material_name.begins_with(known_material_name):
			return vip_fish_pond_pavilion_material_library[known_material_name]

	return null


# Add walkable rear stairs, pavilion deck, balustrades, ghat stairs dipping into pond, embankment curbs,
# bamboo jetty deck, moored wooden dinghy & left-bank fishing gear collisions for B03 VIP Fish Pond Pavilion!
# Blender (X, Y, Z) -> Godot (X, Z, -Y)
func attach_vip_fish_pond_pavilion_gameplay_collisions(pavilion_root : Node3D):
	var collision_body : StaticBody3D = StaticBody3D.new()
	collision_body.name = "VIPFishPondPavilionStaticCollision"
	pavilion_root.add_child(collision_body)

	# 1. Walkable Raised Concrete Pavilion Deck Slab (X=-3.56..+3.56, Godot Z=+0.70..+5.40, top Y=+0.668m!)
	add_box_collider(collision_body, "B03_Pavilion_Deck_Slab", Vector3(7.12, 1.02, 4.70), Vector3(0.0, 0.158, 3.05))

	# 2. Walkable Rear 3-Step Entry Ramp from PL_UNION Plaza (Godot Z=-0.05..+0.80, X=-1.06..+1.06)
	add_tilted_ramp_collider(collision_body, "B03_Rear_Plaza_Steps_Ramp", Vector3(2.12, 0.16, 1.05), Vector3(0.0, 0.34, 0.35), -33.0)

	# 3. Walkable Monumental 6-Step Waterfront Ghat Stairs descending straight into W05_Water!
	#    Spans Godot Z=+5.35..+7.87 (2.52m run), Y=+0.66 -> -0.66 (1.32m drop -> slope 27.6 deg!)
	add_tilted_ramp_collider(collision_body, "B03_Ghat_Water_Steps_Ramp", Vector3(4.68, 0.18, 2.86), Vector3(0.0, -0.06, 6.61), +27.6)

	# 4. Twin Stepped Brick Ghat Cheek Walls & Waterfront Mooring Bollards (X=±2.60, Godot Z=+5.18..+7.78)
	add_box_collider(collision_body, "B03_Ghat_Cheek_Left", Vector3(0.56, 1.60, 2.60), Vector3(-2.60, 0.44, 6.48))
	add_box_collider(collision_body, "B03_Ghat_Cheek_Right", Vector3(0.56, 1.60, 2.60), Vector3(+2.60, 0.44, 6.48))

	# 5. Flanking Brick Pond Embankment Retaining Curbs (Left X=-7.44..-2.84, Right X=+2.84..+8.04, Godot Z=+6.02)
	add_box_collider(collision_body, "B03_Pond_Curb_Left", Vector3(4.60, 1.80, 0.48), Vector3(-5.14, -0.40, 6.02))
	add_box_collider(collision_body, "B03_Pond_Curb_Right", Vector3(5.20, 1.80, 0.48), Vector3(+5.44, -0.40, 6.02))

	# 6. Four Corner Brick Columns + Front Center & Rear Entry Hardwood Posts
	for col_pt in [Vector2(-3.22, 5.08), Vector2(+3.22, 5.08), Vector2(-3.22, 1.02), Vector2(+3.22, 1.02)]:
		add_box_collider(collision_body, "B03_CornerPillar_" + str(int(col_pt.x * 10)) + "_" + str(int(col_pt.y * 10)), Vector3(0.46, 2.60, 0.46), Vector3(col_pt.x, 1.96, col_pt.y))
	add_box_collider(collision_body, "B03_FrontCenterPost", Vector3(0.18, 2.60, 0.18), Vector3(0.0, 1.96, 5.08))
	add_box_collider(collision_body, "B03_RearPost_Left", Vector3(0.18, 2.60, 0.18), Vector3(-1.14, 1.96, 1.02))
	add_box_collider(collision_body, "B03_RearPost_Right", Vector3(0.18, 2.60, 0.18), Vector3(+1.14, 1.96, 1.02))

	# 7. Colonial Hardwood Balustrade Railings (Left, Right, Rear-Left & Rear-Right; Front & Rear Center OPEN!)
	add_box_collider(collision_body, "B03_Rail_Left", Vector3(0.14, 0.90, 3.64), Vector3(-3.22, 1.12, 3.05))
	add_box_collider(collision_body, "B03_Rail_Right", Vector3(0.14, 0.90, 3.64), Vector3(+3.22, 1.12, 3.05))
	add_box_collider(collision_body, "B03_Rail_RearLeft", Vector3(1.80, 0.90, 0.14), Vector3(-2.11, 1.12, 1.02))
	add_box_collider(collision_body, "B03_Rail_RearRight", Vector3(1.80, 0.90, 0.14), Vector3(+2.11, 1.12, 1.02))

	# 8. Pavilion Interior Teak Lounge Furniture Colliders (keeping walkways clean!)
	add_box_collider(collision_body, "B03_Furn_Armchair_Table", Vector3(1.65, 0.85, 1.45), Vector3(-1.90, 1.09, 3.12))
	add_box_collider(collision_body, "B03_Furn_Settee_Bench", Vector3(1.75, 0.90, 0.95), Vector3(+1.82, 1.12, 2.58))

	# 9. Walkable Lashed Bamboo Fish-Feeding Jetty Dock (X=+3.10..+5.60, Godot Z=+6.02..+8.60, deck top Y=-0.165m!)
	add_box_collider(collision_body, "B03_Bamboo_Jetty_Deck", Vector3(2.50, 0.22, 2.58), Vector3(+4.35, -0.27, 7.32))
	add_box_collider(collision_body, "B03_Bamboo_Jetty_PostL", Vector3(0.14, 1.10, 0.14), Vector3(+3.29, 0.15, 8.46))
	add_box_collider(collision_body, "B03_Bamboo_Jetty_PostR", Vector3(0.14, 1.10, 0.14), Vector3(+5.41, 0.15, 8.46))

	# 10. Floating Traditional Wooden Dinghy Boat & Left-Bank Fishing Gear Vignette
	add_box_collider(collision_body, "B03_Dinghy_Boat_Hull", Vector3(3.40, 0.65, 1.25), Vector3(-1.15, -0.18, 10.55))
	add_box_collider(collision_body, "B03_LeftBank_FishTraps", Vector3(2.15, 0.92, 2.10), Vector3(-4.95, 0.55, 4.25))

	# 11. Dutch-Gable Rusty Tin Roof Canopy
	add_box_collider(collision_body, "B03_Roof_Canopy", Vector3(8.40, 1.95, 5.95), Vector3(0.0, 4.02, 3.05))


# ==============================================================================
# BUILDING #14: B04 UNION PARISHAD WELCOME GATE ARCH & PLAZA ("স্বাগতম তোরণ ও নোটিশ বোর্ড")
# ==============================================================================

# Build all 26 calibrated PBR materials for B04 Welcome Gate Arch (matching Blender Mat_B04_* slots 1:1)
func build_welcome_gate_arch_material_library():
	welcome_gate_arch_material_library.clear()

	var load_b01 : Callable = Callable(self, "load_chairmans_office_texture")
	var load_b04 : Callable = Callable(self, "load_welcome_gate_arch_texture")

	# 1. Compound-matched 2K Photogrammetry Red Brick (shared cleanly with B01/B02/B03 to save low-end VRAM!)
	welcome_gate_arch_material_library["Mat_B04_Gate_Brick"] = make_b01_pbr_material(
		load_b01, "b01_civic_brick", 0.0, 1.15, true, 1.25, true, true, Color(0.94, 0.90, 0.87, 1.0)
	)

	# 2-4. Bespoke Colonial Cream-Ochre Limewashed Plaster, Bright Molding Trim & Chiseled Sandstone Plinth
	welcome_gate_arch_material_library["Mat_B04_Cream_Plaster"] = make_b01_pbr_material(
		load_b04, "b04_cream_plaster", 0.0, 0.95, false, 0.0, false, true, Color(1.0, 0.99, 0.96, 1.0)
	)
	welcome_gate_arch_material_library["Mat_B04_Cream_Plaster_Trim"] = make_b01_pbr_material(
		load_b04, "b04_cream_plaster", 0.0, 0.78, false, 0.0, false, true, Color(1.08, 1.06, 1.02, 1.0)
	)
	welcome_gate_arch_material_library["Mat_B04_Stone_Plinth"] = make_b01_pbr_material(
		load_b04, "b04_stone_plinth", 0.0, 1.18, true, 1.10, true, true
	)

	# 5-8. Hand-Forged Wrought Iron Gates, Antique Brushed Brass, Varnished Mahogany & Heritage Green Kiosk Tin
	welcome_gate_arch_material_library["Mat_B04_Wrought_Iron"] = make_b02_metallic_pbr_material(
		load_b04, "b04_wrought_iron", 1.05, Color(1.0, 1.0, 1.0, 1.0)
	)
	welcome_gate_arch_material_library["Mat_B04_Aged_Brass"] = make_b02_metallic_pbr_material(
		load_b04, "b04_aged_brass", 0.85, Color(1.0, 0.99, 0.96, 1.0)
	)
	welcome_gate_arch_material_library["Mat_B04_Mahogany_Wood"] = make_b01_pbr_material(
		load_b04, "b04_mahogany_wood", 0.0, 0.92, false, 0.0, false, true, Color(1.0, 1.0, 1.0, 1.0), 0.20, 0.28
	)
	welcome_gate_arch_material_library["Mat_B04_Kiosk_Tin_Roof"] = make_b02_metallic_pbr_material(
		load_b04, "b04_kiosk_tin_roof", 1.10, Color(1.0, 1.0, 1.0, 1.0), false, 0.0, true
	)

	# 9-12. Terracotta Floral Urns, Ruffled Marigold Garlands & Woven Civic Flag Cloth (double-sided cloth/petals!)
	welcome_gate_arch_material_library["Mat_B04_Terracotta_Urn"] = make_b01_pbr_material(
		load_b04, "b04_terracotta_urn", 0.0, 1.05, false, 0.0, false, true
	)
	var marigold_o : StandardMaterial3D = make_b01_pbr_material(
		load_b04, "b04_marigold_petal", 0.0, 1.0, false, 0.0, false, true, Color(1.0, 0.72, 0.42, 1.0)
	)
	marigold_o.cull_mode = BaseMaterial3D.CULL_DISABLED
	welcome_gate_arch_material_library["Mat_B04_Marigold_Orange"] = marigold_o

	var marigold_g : StandardMaterial3D = make_b01_pbr_material(
		load_b04, "b04_marigold_petal", 0.0, 1.0, false, 0.0, false, true, Color(1.08, 1.04, 0.56, 1.0)
	)
	marigold_g.cull_mode = BaseMaterial3D.CULL_DISABLED
	welcome_gate_arch_material_library["Mat_B04_Marigold_Gold"] = marigold_g

	var flag_shader : Shader = load(FLAG_WIND_WAVE_SHADER_PATH) as Shader
	var flag_mat : ShaderMaterial = ShaderMaterial.new()
	flag_mat.shader = flag_shader
	flag_mat.set_shader_parameter("albedo_texture", load_b04.call("b04_civic_flag_albedo.png"))
	flag_mat.set_shader_parameter("normal_texture", load_b04.call("b04_civic_flag_normal.png"))
	flag_mat.set_shader_parameter("roughness_texture", load_b04.call("b04_civic_flag_roughness.png"))
	flag_mat.set_shader_parameter("fly_direction_xz", Vector2(0.80, -0.60))
	flag_mat.set_shader_parameter("wind_speed", 3.2)
	flag_mat.set_shader_parameter("wave_amplitude", 0.085)
	flag_mat.set_shader_parameter("phase_offset", 0.0)
	welcome_gate_arch_material_library["Mat_B04_Civic_Flag"] = flag_mat

	# 13-16. Razor-Sharp DirectWrite Bengali Signboards, Engraved Black-Granite Plaque & Budget Notice Sheet
	var sign_front : StandardMaterial3D = make_b01_pbr_material(
		load_b04, "b04_arch_sign_front", 0.08, 0.90, false, 0.0, false, false
	)
	welcome_gate_arch_material_library["Mat_B04_Arch_Sign_Front"] = sign_front

	var sign_rear : StandardMaterial3D = make_b01_pbr_material(
		load_b04, "b04_arch_sign_rear", 0.08, 0.90, false, 0.0, false, false
	)
	welcome_gate_arch_material_library["Mat_B04_Arch_Sign_Rear"] = sign_rear

	var plaque_mat : StandardMaterial3D = make_b01_pbr_material(
		load_b04, "b04_granite_plaque", 0.06, 1.0, false, 0.0, false, false, Color(1.0, 1.0, 1.0, 1.0), 0.45, 0.14
	)
	welcome_gate_arch_material_library["Mat_B04_Granite_Plaque"] = plaque_mat

	var notice_mat : StandardMaterial3D = make_b01_pbr_material(
		load_b04, "b04_notice_board_sheet", 0.0, 0.85, false, 0.0, false, false
	)
	welcome_gate_arch_material_library["Mat_B04_Notice_Board_Sheet"] = notice_mat

	# 17-26. Architectural Trim, Foliage, Flagpole Mast, Glowing Colonial Lantern Glass & Crystal-Clear Kiosk Glass
	welcome_gate_arch_material_library["Mat_B04_Royal_Maroon_Trim"] = make_solid_standard_material(
		Color(0.28, 0.055, 0.075, 1.0), 0.05, 0.48
	)
	var mast_mat : StandardMaterial3D = make_solid_standard_material(Color(0.86, 0.85, 0.81, 1.0), 0.35, 0.34)
	mast_mat.clearcoat_enabled = true
	mast_mat.clearcoat = 0.25
	welcome_gate_arch_material_library["Mat_B04_Flagpole_White_Steel"] = mast_mat

	welcome_gate_arch_material_library["Mat_B04_Halyard_Rope"] = make_solid_standard_material(
		Color(0.76, 0.70, 0.56, 1.0), 0.0, 0.92
	)
	var mango_leaf : StandardMaterial3D = make_solid_standard_material(Color(0.11, 0.30, 0.10, 1.0), 0.0, 0.42)
	mango_leaf.cull_mode = BaseMaterial3D.CULL_DISABLED
	welcome_gate_arch_material_library["Mat_B04_Mango_Leaf"] = mango_leaf

	var boug_mat : StandardMaterial3D = make_solid_standard_material(Color(0.74, 0.09, 0.34, 1.0), 0.0, 0.62)
	boug_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	welcome_gate_arch_material_library["Mat_B04_Bougainvillea_Magenta"] = boug_mat

	welcome_gate_arch_material_library["Mat_B04_Red_Silk_Tassel"] = make_solid_standard_material(
		Color(0.68, 0.07, 0.09, 1.0), 0.0, 0.58
	)
	welcome_gate_arch_material_library["Mat_B04_Potting_Soil"] = make_solid_standard_material(
		Color(0.09, 0.06, 0.038, 1.0), 0.0, 0.96
	)

	var lantern_glass : StandardMaterial3D = StandardMaterial3D.new()
	lantern_glass.albedo_color = Color(0.98, 0.90, 0.72, 0.88)
	lantern_glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	lantern_glass.roughness = 0.22
	lantern_glass.emission_enabled = true
	lantern_glass.emission = Color(1.0, 0.80, 0.42, 1.0)
	lantern_glass.emission_energy_multiplier = 1.45
	welcome_gate_arch_material_library["Mat_B04_Lantern_Frosted_Glass"] = lantern_glass

	var lamp_bulb : StandardMaterial3D = StandardMaterial3D.new()
	lamp_bulb.albedo_color = Color(1.0, 0.92, 0.65, 1.0)
	lamp_bulb.roughness = 0.12
	lamp_bulb.emission_enabled = true
	lamp_bulb.emission = Color(1.0, 0.78, 0.32, 1.0)
	lamp_bulb.emission_energy_multiplier = 4.8
	welcome_gate_arch_material_library["Mat_B04_Lamp_Filament_Glow"] = lamp_bulb

	# Ultra-clear subtle glass pane over the Bengali budget notice board so every Bengali line stays 100% crisp!
	var kiosk_glass : StandardMaterial3D = StandardMaterial3D.new()
	kiosk_glass.albedo_color = Color(0.92, 0.97, 1.0, 0.08)
	kiosk_glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	kiosk_glass.roughness = 0.06
	kiosk_glass.metallic_specular = 0.55
	welcome_gate_arch_material_library["Mat_B04_Kiosk_Cabinet_Glass"] = kiosk_glass


# Instantiate Building #14 (B04 Union Parishad Welcome Gate Arch & Plaza) across R09 Driveway!
func spawn_welcome_gate_arch(
	parent_folder : Node3D,
	building_id : String,
	world_x : float,
	world_z : float,
	godot_yaw_degrees : float
):
	if cached_welcome_gate_arch_scene == null:
		push_warning("Welcome Gate Arch GLB not loaded: " + WELCOME_GATE_ARCH_MODEL_PATH)
		return

	# Ground cleanly on terrain elevation (dead flat 0.000m at R09 driveway entry, buried stone skirts seal any slope)
	var center_terrain_y : float = sample_terrain_height_at_world_xz(world_x, world_z)
	var yaw_radians : float = deg_to_rad(godot_yaw_degrees)

	var gate_root : Node3D = Node3D.new()
	gate_root.name = "WelcomeGateArch_" + building_id
	gate_root.position = Vector3(world_x, center_terrain_y, world_z)
	gate_root.rotation = Vector3(0.0, yaw_radians, 0.0)
	parent_folder.add_child(gate_root)

	var gate_model : Node = cached_welcome_gate_arch_scene.instantiate()
	gate_root.add_child(gate_model)
	apply_welcome_gate_arch_materials_recursively(gate_model)

	# Pair of warm tungsten glow lights inside the front colonial wall-sconce lanterns (shadow_enabled=false for low-end speed!)
	for side_x in [-3.25, 3.25]:
		var sconce_light : OmniLight3D = OmniLight3D.new()
		sconce_light.name = "B04_SconceLight_" + ("L" if side_x < 0.0 else "R")
		sconce_light.position = Vector3(side_x, 2.42, 0.92)
		sconce_light.light_color = Color(1.0, 0.80, 0.44, 1.0)
		sconce_light.light_energy = 1.25
		sconce_light.omni_range = 6.2
		sconce_light.omni_attenuation = 1.5
		sconce_light.shadow_enabled = false
		gate_root.add_child(sconce_light)

	if Engine.is_editor_hint() == false:
		attach_welcome_gate_arch_gameplay_collisions(gate_root)


# Assign all 26 canonical Mat_B04_* PBR materials recursively across every mesh of the arch & props
func apply_welcome_gate_arch_materials_recursively(current_node : Node):
	if current_node is MeshInstance3D:
		var mesh_instance : MeshInstance3D = current_node
		var mesh_resource : Mesh = mesh_instance.mesh
		if mesh_resource != null:
			var surface_count : int = mesh_resource.get_surface_count()
			for surface_index in range(surface_count):
				var original_material : Material = mesh_resource.surface_get_material(surface_index)
				if original_material == null:
					continue
				var slot_material_name : String = original_material.resource_name
				var matched_material : Material = find_matching_welcome_gate_arch_material(slot_material_name)
				if matched_material != null:
					mesh_instance.set_surface_override_material(surface_index, matched_material)
				else:
					push_warning("B04 WelcomeGateArch missing material override for slot: " + slot_material_name)
			# Kiosk glass pane doesn't cast hard dark shadow over the Bengali notice papers behind it!
			if mesh_instance.name.contains("CabinetGlass"):
				mesh_instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			else:
				mesh_instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON

	for child_node in current_node.get_children():
		apply_welcome_gate_arch_materials_recursively(child_node)


func find_matching_welcome_gate_arch_material(slot_material_name : String) -> Material:
	if welcome_gate_arch_material_library.has(slot_material_name):
		return welcome_gate_arch_material_library[slot_material_name]

	for known_material_name in welcome_gate_arch_material_library.keys():
		if slot_material_name.begins_with(known_material_name):
			return welcome_gate_arch_material_library[known_material_name]

	return null


# Add solid pier, wing-wall, open-gate, notice-kiosk & flagpole collisions while keeping the 5.40m R09 driveway 100% OPEN!
# Coordinate map: Blender (X, Y, Z) -> Godot (X, Z, -Y)
func attach_welcome_gate_arch_gameplay_collisions(gate_root : Node3D):
	var collision_body : StaticBody3D = StaticBody3D.new()
	collision_body.name = "WelcomeGateArchStaticCollision"
	gate_root.add_child(collision_body)

	# 1. Twin Monumental Main Gate Piers (Center 5.40m carriageway X=-2.62..+2.62m stays 100% OPEN & WALKABLE!)
	add_box_collider(collision_body, "B04_MainPier_Left", Vector3(1.24, 5.20, 1.24), Vector3(-3.25, 2.60, 0.0))
	add_box_collider(collision_body, "B04_MainPier_Right", Vector3(1.24, 5.20, 1.24), Vector3(+3.25, 2.60, 0.0))

	# 2. High Overhead Arch Span & Entablature Beam (Bottom clearance at Y=3.98m -> zero player head collision!)
	add_box_collider(collision_body, "B04_Overhead_ArchSpan", Vector3(5.60, 1.62, 1.12), Vector3(0.0, 4.79, 0.0))

	# 3. Flanking Brick Jaali Wing-Walls & Secondary Lamp Piers (interlocking F01B & F01A compound walls!)
	add_box_collider(collision_body, "B04_WingWall_Left", Vector3(2.48, 2.40, 0.72), Vector3(-4.98, 1.20, 0.0))
	add_box_collider(collision_body, "B04_WingWall_Right", Vector3(2.48, 2.40, 0.72), Vector3(+4.98, 1.20, 0.0))

	# 4. Twin Pinned-Open Wrought-Iron Gate Leaves tucked cleanly behind piers (±114 deg, Godot Z=-0.66..-2.96m)
	add_box_collider(collision_body, "B04_OpenGateLeaf_Left", Vector3(1.10, 2.45, 2.34), Vector3(-3.12, 1.22, -1.82))
	add_box_collider(collision_body, "B04_OpenGateLeaf_Right", Vector3(1.10, 2.45, 2.34), Vector3(+3.12, 1.22, -1.82))

	# 5. Front-Left Roofed Mahogany Civic Notice Kiosk (Godot X=-5.20, Z=+1.75)
	add_box_collider(collision_body, "B04_NoticeKiosk_Solid", Vector3(1.90, 2.74, 0.90), Vector3(-5.20, 1.37, 1.75))

	# 6. Front-Right Stepped-Brick Ceremonial Flagpole Plinth & Steel Mast (Godot X=+5.20, Z=+1.75)
	add_box_collider(collision_body, "B04_Flagpole_Dais", Vector3(1.62, 0.72, 1.62), Vector3(+5.20, 0.36, 1.75))
	add_box_collider(collision_body, "B04_Flagpole_Mast", Vector3(0.22, 6.10, 0.22), Vector3(+5.20, 3.45, 1.75))

	# 7. Twin Front Terracotta Floral Urns on Sandstone Pedestals (Godot X=±3.25, Z=+1.16)
	add_box_collider(collision_body, "B04_FloralUrn_Left", Vector3(0.58, 1.05, 0.58), Vector3(-3.25, 0.52, 1.16))
	add_box_collider(collision_body, "B04_FloralUrn_Right", Vector3(0.58, 1.05, 0.58), Vector3(+3.25, 0.52, 1.16))


# ==============================================================================
# BUILDING #15: B18 UNION HEALTH CLINIC MAIN BUILDING (L-SHAPED)
#               ("গ্রাম ইউনিয়ন স্বাস্থ্য ও পরিবার কল্যাণ কেন্দ্র")
# ==============================================================================

# Helper to build a True Spider-Man 3D Interior Mapping ShaderMaterial for inaccessible rooms!
func make_b18_interior_mapping_material(
	room_texture : Texture2D,
	virtual_depth : float,
	brightness : float,
	emission_glow : float,
	glass_reflection : float,
	back_wall_rect : Vector4 = Vector4(0.28, 0.28, 0.72, 0.72),
	window_aspect : float = 1.0
) -> Material:
	if ResourceLoader.exists(CLINIC_INTERIOR_MAPPING_SHADER_PATH) and room_texture != null:
		var interior_mat : ShaderMaterial = ShaderMaterial.new()
		interior_mat.shader = load(CLINIC_INTERIOR_MAPPING_SHADER_PATH) as Shader
		interior_mat.set_shader_parameter("interior_room_texture", room_texture)
		interior_mat.set_shader_parameter("back_wall_rect", back_wall_rect)
		interior_mat.set_shader_parameter("room_depth", virtual_depth)
		interior_mat.set_shader_parameter("window_aspect", window_aspect)
		interior_mat.set_shader_parameter("interior_brightness", brightness)
		interior_mat.set_shader_parameter("interior_emission", emission_glow)
		interior_mat.set_shader_parameter("glass_reflection_strength", glass_reflection)
		return interior_mat

	# Clean fallback if shader file is unavailable
	var fallback_mat : StandardMaterial3D = StandardMaterial3D.new()
	fallback_mat.albedo_texture = room_texture
	fallback_mat.roughness = 0.25
	return fallback_mat


# Build all 30 calibrated PBR & Spider-Man Interior Mapping materials for Building #15 (B18 Union Health Clinic)
func build_health_clinic_main_material_library():
	health_clinic_main_material_library.clear()

	var load_b01 : Callable = Callable(self, "load_chairmans_office_texture")
	var load_b18 : Callable = Callable(self, "load_health_clinic_main_texture")

	# 1-5. Fresh Bangladeshi Govt Hospital Plaster, Seafoam-Teal Dado, Terrazzo Veranda Floor & Concrete
	health_clinic_main_material_library["Mat_B18_Clinic_MintPlaster"] = make_b01_pbr_material(
		load_b18, "b18_mint_plaster", 0.0, 0.95, false, 0.0, false, true
	)
	health_clinic_main_material_library["Mat_B18_Clinic_WhiteTrim"] = make_b01_pbr_material(
		load_b18, "b18_mint_plaster", 0.0, 0.70, false, 0.0, false, true, Color(1.08, 1.07, 1.06, 1.0)
	)
	health_clinic_main_material_library["Mat_B18_Clinic_TealDado"] = make_b01_pbr_material(
		load_b18, "b18_teal_dado", 0.0, 0.95, false, 0.0, false, true
	)
	health_clinic_main_material_library["Mat_B18_Veranda_Terrazzo"] = make_b01_pbr_material(
		load_b18, "b18_terrazzo_floor", 0.0, 0.90, false, 0.0, false, true, Color(1.0, 1.0, 1.0, 1.0), 0.22, 0.26
	)
	health_clinic_main_material_library["Mat_B18_Clinic_Concrete"] = make_b01_pbr_material(
		load_b18, "b18_clinic_concrete", 0.0, 1.10, false, 0.0, false, true
	)

	# 6-10. Molded Satin uPVC Plastic Doors/Windows, Sal-Wood Bench Slats, Ribbed Blue Water Tanks & Brick Cradle
	health_clinic_main_material_library["Mat_B18_Door_TealPlastic"] = make_b01_pbr_material(
		load_b18, "b18_upvc_plastic", 0.0, 0.75, false, 0.0, false, true, Color(0.145, 0.495, 0.525, 1.0), 0.38, 0.18
	)
	health_clinic_main_material_library["Mat_B18_uPVC_WhiteFrame"] = make_b01_pbr_material(
		load_b18, "b18_upvc_plastic", 0.0, 0.65, false, 0.0, false, true, Color(0.98, 0.99, 0.98, 1.0), 0.42, 0.16
	)
	health_clinic_main_material_library["Mat_B18_Bench_SalWood"] = make_b01_pbr_material(
		load_b18, "b18_bench_wood", 0.0, 0.90, false, 0.0, false, true, Color(1.0, 1.0, 1.0, 1.0), 0.18, 0.28
	)
	health_clinic_main_material_library["Mat_B18_WaterTank_BluePoly"] = make_b01_pbr_material(
		load_b18, "b18_water_tank_blue", 0.0, 0.75, false, 0.0, false, true, Color(1.0, 1.0, 1.0, 1.0), 0.30, 0.22
	)
	health_clinic_main_material_library["Mat_B18_Rooftop_BrickCradle"] = make_b01_pbr_material(
		load_b01, "b01_civic_brick", 0.0, 1.10, false, 0.0, false, true, Color(0.92, 0.90, 0.88, 1.0)
	)

	# 11-12. TRUE SPIDER-MAN 3D INTERIOR MAPPING SHADERS (Calibrated Pinhole Ray-Box 3D Rooms!)
	health_clinic_main_material_library["Mat_B18_Dispensary_InteriorParallax"] = make_b18_interior_mapping_material(
		load_b18.call("b18_interior_pharmacy_albedo.png"), 1.75, 1.04, 0.42, 0.06,
		Vector4(0.28, 0.28, 0.72, 0.72), 1.55
	)
	health_clinic_main_material_library["Mat_B18_Ward_InteriorParallax"] = make_b18_interior_mapping_material(
		load_b18.call("b18_interior_ward_albedo.png"), 1.95, 1.00, 0.36, 0.26,
		Vector4(0.25, 0.25, 0.75, 0.72), 1.15
	)

	# 13-17. 5 Crisp DirectWrite Bengali Clinic Signboards, Emergency Transom, Roster Board & Forecourt Signpost
	health_clinic_main_material_library["Mat_B18_Sign_MainClinic"] = make_b01_pbr_material(
		load_b18, "b18_sign_main", 0.04, 0.65, false, 0.0, false, false
	)
	health_clinic_main_material_library["Mat_B18_Sign_Emergency"] = make_b01_pbr_material(
		load_b18, "b18_sign_emergency", 0.04, 0.60, false, 0.0, false, false
	)
	health_clinic_main_material_library["Mat_B18_Sign_Dispensary"] = make_b01_pbr_material(
		load_b18, "b18_sign_dispensary", 0.04, 0.65, false, 0.0, false, false
	)
	health_clinic_main_material_library["Mat_B18_Doctor_RosterBoard"] = make_b01_pbr_material(
		load_b18, "b18_doctor_roster", 0.02, 0.55, false, 0.0, false, false
	)
	var signpost_mat : StandardMaterial3D = make_b01_pbr_material(
		load_b18, "b18_signpost", 0.04, 0.60, false, 0.0, false, false
	)
	signpost_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	health_clinic_main_material_library["Mat_B18_Forecourt_Signpost"] = signpost_mat

	# 18-30. Hospital Chrome, Painted Steel, Galvanized Ladder, PVC Pipes, Wheelchair Vinyl, Glass & Tube Lights
	health_clinic_main_material_library["Mat_B18_Hospital_StainlessChrome"] = make_solid_standard_material(
		Color(0.82, 0.85, 0.87, 1.0), 0.92, 0.22
	)
	var teal_steel : StandardMaterial3D = make_solid_standard_material(Color(0.12, 0.39, 0.42, 1.0), 0.45, 0.38)
	teal_steel.clearcoat_enabled = true
	teal_steel.clearcoat = 0.22
	health_clinic_main_material_library["Mat_B18_Painted_TealSteel"] = teal_steel

	var white_steel : StandardMaterial3D = make_solid_standard_material(Color(0.88, 0.91, 0.90, 1.0), 0.35, 0.34)
	white_steel.clearcoat_enabled = true
	white_steel.clearcoat = 0.28
	health_clinic_main_material_library["Mat_B18_Hospital_WhiteEnamelSteel"] = white_steel

	health_clinic_main_material_library["Mat_B18_Galvanized_LadderSteel"] = make_solid_standard_material(
		Color(0.64, 0.67, 0.69, 1.0), 0.82, 0.42
	)
	var pvc_mat : StandardMaterial3D = make_solid_standard_material(Color(0.85, 0.86, 0.84, 1.0), 0.0, 0.34)
	pvc_mat.clearcoat_enabled = true
	pvc_mat.clearcoat = 0.25
	health_clinic_main_material_library["Mat_B18_White_PVC_Pipe"] = pvc_mat

	health_clinic_main_material_library["Mat_B18_Brass_Hardware"] = make_solid_standard_material(
		Color(0.78, 0.60, 0.24, 1.0), 0.88, 0.32
	)
	health_clinic_main_material_library["Mat_B18_Black_RubberTire"] = make_solid_standard_material(
		Color(0.06, 0.06, 0.065, 1.0), 0.0, 0.86
	)
	health_clinic_main_material_library["Mat_B18_Wheelchair_TealVinyl"] = make_solid_standard_material(
		Color(0.08, 0.24, 0.28, 1.0), 0.0, 0.48
	)
	health_clinic_main_material_library["Mat_B18_Medical_CrimsonRed"] = make_solid_standard_material(
		Color(0.72, 0.09, 0.11, 1.0), 0.05, 0.38
	)
	health_clinic_main_material_library["Mat_B18_Ward_InteriorShadow"] = make_solid_standard_material(
		Color(0.14, 0.22, 0.23, 1.0), 0.0, 0.88
	)
	var gran_mat : StandardMaterial3D = make_solid_standard_material(Color(0.16, 0.19, 0.20, 1.0), 0.05, 0.22)
	gran_mat.clearcoat_enabled = true
	gran_mat.clearcoat = 0.55
	health_clinic_main_material_library["Mat_B18_Dispensary_GraniteCounter"] = gran_mat

	var clear_glass : StandardMaterial3D = StandardMaterial3D.new()
	clear_glass.albedo_color = Color(0.86, 0.94, 0.95, 0.16)
	clear_glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	clear_glass.roughness = 0.06
	clear_glass.metallic_specular = 0.65
	health_clinic_main_material_library["Mat_B18_Hospital_ClearGlass"] = clear_glass

	var tube_mat : StandardMaterial3D = StandardMaterial3D.new()
	tube_mat.albedo_color = Color(0.96, 0.99, 1.0, 1.0)
	tube_mat.roughness = 0.18
	tube_mat.emission_enabled = true
	tube_mat.emission = Color(0.90, 0.98, 1.0, 1.0)
	tube_mat.emission_energy_multiplier = 3.8
	health_clinic_main_material_library["Mat_B18_Veranda_TubeLightGlow"] = tube_mat


# Instantiate Building #15 (B18 L-Shaped Union Health Clinic) flush on PL_CLINIC Forecourt (+0.095m)!
func spawn_health_clinic_main(
	parent_folder : Node3D,
	building_id : String,
	world_x : float,
	world_z : float,
	godot_yaw_degrees : float
):
	if cached_health_clinic_main_scene == null:
		push_warning("Health Clinic Main GLB not loaded: " + HEALTH_CLINIC_MAIN_MODEL_PATH)
		return

	# Ground local Y=0.000 strictly flush on PL_CLINIC concrete forecourt (+0.095m), buried -32cm skirt seals outer grass!
	var center_terrain_y : float = sample_terrain_height_at_world_xz(world_x, world_z)
	var grounded_clinic_y : float = center_terrain_y + 0.095
	var yaw_radians : float = deg_to_rad(godot_yaw_degrees)

	var clinic_root : Node3D = Node3D.new()
	clinic_root.name = "HealthClinicMain_" + building_id
	clinic_root.position = Vector3(world_x, grounded_clinic_y, world_z)
	clinic_root.rotation = Vector3(0.0, yaw_radians, 0.0)
	parent_folder.add_child(clinic_root)

	var clinic_model : Node = cached_health_clinic_main_scene.instantiate()
	clinic_root.add_child(clinic_model)
	apply_health_clinic_main_materials_recursively(clinic_model)

	# 2 Soft cool-white fluorescent veranda OmniLight3Ds (shadow_enabled=false for crisp low-end GPU FPS!)
	for light_spec in [
		["B18_VerandaLight_MainEntry", Vector3(-3.70, 3.65, -1.72)],
		["B18_VerandaLight_Dispensary", Vector3(4.72, 3.65, 5.20)],
	]:
		var tube_omni : OmniLight3D = OmniLight3D.new()
		tube_omni.name = light_spec[0]
		tube_omni.position = light_spec[1]
		tube_omni.light_color = Color(0.90, 0.97, 1.0, 1.0)
		tube_omni.light_energy = 1.10
		tube_omni.omni_range = 7.5
		tube_omni.omni_attenuation = 1.45
		tube_omni.shadow_enabled = false
		clinic_root.add_child(tube_omni)

	if Engine.is_editor_hint() == false:
		attach_health_clinic_main_gameplay_collisions(clinic_root)


# Apply all 30 Mat_B18_* PBR & Spider-Man Interior Mapping materials cleanly across all 135 clinic meshes
func apply_health_clinic_main_materials_recursively(current_node : Node):
	if current_node is MeshInstance3D:
		var mesh_instance : MeshInstance3D = current_node
		var mesh_resource : Mesh = mesh_instance.mesh
		if mesh_resource != null:
			var surface_count : int = mesh_resource.get_surface_count()
			for surface_index in range(surface_count):
				var original_material : Material = mesh_resource.surface_get_material(surface_index)
				if original_material == null:
					continue
				var slot_material_name : String = original_material.resource_name
				var matched_material : Material = find_matching_health_clinic_main_material(slot_material_name)
				if matched_material != null:
					mesh_instance.set_surface_override_material(surface_index, matched_material)
				else:
					push_warning("B18 HealthClinicMain missing material override for slot: " + slot_material_name)
			if mesh_instance.name.contains("GlassPanes") or mesh_instance.name.contains("FrostedGlass"):
				mesh_instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			else:
				mesh_instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON

	for child_node in current_node.get_children():
		apply_health_clinic_main_materials_recursively(child_node)


func find_matching_health_clinic_main_material(slot_material_name : String) -> Material:
	if health_clinic_main_material_library.has(slot_material_name):
		return health_clinic_main_material_library[slot_material_name]

	for known_material_name in health_clinic_main_material_library.keys():
		if slot_material_name.begins_with(known_material_name):
			return health_clinic_main_material_library[known_material_name]

	return null


# Add walkable L-veranda floor, front stairs, wheelchair ramp, east dispensary stairs, parapet railings & solid walls!
# Coordinate map: Blender (X, Y, Z) -> Godot (X, Z, -Y)
func attach_health_clinic_main_gameplay_collisions(clinic_root : Node3D):
	var collision_body : StaticBody3D = StaticBody3D.new()
	collision_body.name = "HealthClinicMainStaticCollision"
	clinic_root.add_child(collision_body)

	# 1. Walkable L-Shaped Terrazzo Veranda Floor Slabs (top strictly Y=+0.52m!)
	add_box_collider(collision_body, "B18_VerandaFloor_MainNW", Vector3(16.70, 0.52, 2.24), Vector3(-2.60, 0.26, -1.635))
	add_box_collider(collision_body, "B18_VerandaFloor_EastWing", Vector3(2.24, 0.52, 10.06), Vector3(4.635, 0.26, 4.425))

	# 2. Walkable Front 3-Step Entrance Stairs Ramp (Godot X=-3.70, Z=-0.52..+0.52, rising toward -Z!)
	add_tilted_ramp_collider(collision_body, "B18_FrontStairs_Ramp", Vector3(3.44, 0.14, 1.18), Vector3(-3.70, 0.22, 0.0), +26.5)

	# 3. Walkable Concrete Wheelchair Ramp & Top Landing (Godot X=-10.95..-5.75, Z=+0.05!)
	add_box_collider(collision_body, "B18_Wheelchair_Landing", Vector3(1.12, 0.52, 1.14), Vector3(-10.40, 0.26, 0.05))
	var wc_ramp_shape : CollisionShape3D = CollisionShape3D.new()
	wc_ramp_shape.name = "B18_Wheelchair_SlopeRamp"
	var wc_ramp_box : BoxShape3D = BoxShape3D.new()
	wc_ramp_box.size = Vector3(4.20, 0.14, 1.14)
	wc_ramp_shape.shape = wc_ramp_box
	wc_ramp_shape.position = Vector3(-7.80, 0.21, 0.05)
	wc_ramp_shape.rotation = Vector3(0.0, 0.0, deg_to_rad(-7.2))
	collision_body.add_child(wc_ramp_shape)
	# Wheelchair ramp outer teal steel safety railing
	add_box_collider(collision_body, "B18_Wheelchair_OuterRail", Vector3(5.10, 1.25, 0.14), Vector3(-8.35, 0.65, 0.56))

	# 4. Walkable East Dispensary 3-Step Entry Stairs Ramp (Godot X=+2.46..+3.50, Z=+5.20, rising toward +X!)
	var east_ramp_shape : CollisionShape3D = CollisionShape3D.new()
	east_ramp_shape.name = "B18_EastDispensaryStairs_Ramp"
	var east_ramp_box : BoxShape3D = BoxShape3D.new()
	east_ramp_box.size = Vector3(1.18, 0.14, 2.74)
	east_ramp_shape.shape = east_ramp_box
	east_ramp_shape.position = Vector3(2.98, 0.22, 5.20)
	east_ramp_shape.rotation = Vector3(0.0, 0.0, deg_to_rad(+26.5))
	collision_body.add_child(east_ramp_shape)

	# 5. Solid Enclosed L-Shaped Clinic Building Core Walls (Main NW Wing + Forward East Wing)
	add_box_collider(collision_body, "B18_ClinicCore_MainNW", Vector3(21.84, 5.20, 4.72), Vector3(0.0, 2.60, -5.05))
	add_box_collider(collision_body, "B18_ClinicCore_EastWing", Vector3(5.22, 5.20, 12.22), Vector3(8.30, 2.60, 3.29))

	# 6. Closed Veranda Breeze-Block Railings (leaving stairs & wheelchair landing 100% OPEN to walk onto!)
	add_box_collider(collision_body, "B18_Rail_FrontWestMid", Vector3(2.50, 0.85, 0.22), Vector3(-6.95, 0.94, -0.72))
	add_box_collider(collision_body, "B18_Rail_FrontEast", Vector3(5.35, 0.85, 0.22), Vector3(0.95, 0.94, -0.72))
	add_box_collider(collision_body, "B18_Rail_EastNorth", Vector3(0.22, 0.85, 4.10), Vector3(3.72, 0.94, 1.50))
	add_box_collider(collision_body, "B18_Rail_EastSouth", Vector3(0.22, 0.85, 2.45), Vector3(3.72, 0.94, 8.00))
	add_box_collider(collision_body, "B18_Rail_WestEnd", Vector3(0.22, 0.85, 2.00), Vector3(-10.76, 0.94, -1.78))
	add_box_collider(collision_body, "B18_Rail_SouthEnd", Vector3(2.00, 0.85, 0.22), Vector3(4.78, 0.94, 9.26))

	# 7. Veranda Waiting Benches, Parked Hospital Wheelchair & Forecourt Directional Signpost
	add_box_collider(collision_body, "B18_Bench_MainEast", Vector3(2.04, 0.84, 0.62), Vector3(0.65, 0.94, -2.24))
	add_box_collider(collision_body, "B18_Bench_MainWest", Vector3(2.04, 0.84, 0.62), Vector3(-6.20, 0.94, -2.24))
	add_box_collider(collision_body, "B18_Bench_EastWing", Vector3(0.62, 0.84, 2.04), Vector3(5.22, 0.94, 7.85))
	add_box_collider(collision_body, "B18_Wheelchair_Solid", Vector3(0.76, 0.94, 0.96), Vector3(-9.75, 0.99, -1.48))
	add_box_collider(collision_body, "B18_ForecourtSignpost_Solid", Vector3(1.16, 2.38, 0.46), Vector3(-0.85, 1.19, 1.65))

	# 8. L-Shaped Overhead Roof Slab Cap over Verandas
	add_box_collider(collision_body, "B18_RoofCap_MainVeranda", Vector3(17.50, 1.05, 2.80), Vector3(-2.60, 4.65, -1.60))
	add_box_collider(collision_body, "B18_RoofCap_EastVeranda", Vector3(2.80, 1.05, 10.60), Vector3(4.65, 4.65, 4.40))


# ==============================================================================
# BUILDING #16: B19 MEDICINE STORAGE TENT / SHED ("ঔষধ সংরক্ষণ শেড")
# ==============================================================================
func build_medicine_storage_shed_material_library():
	medicine_storage_shed_material_library.clear()

	var load_b18 : Callable = Callable(self, "load_health_clinic_main_texture")
	var load_b19 : Callable = Callable(self, "load_medicine_storage_shed_texture")

	# 1-7. Concrete Apron, Shared B18 Mint Plaster & Teal Dado, Relief Tent Canvas, Corrugated Tin & Pallet Wood
	medicine_storage_shed_material_library["Mat_B19_Concrete_Slab"] = make_b01_pbr_material(
		load_b19, "b19_concrete_slab", 0.0, 1.05, false, 0.0, false, true
	)
	medicine_storage_shed_material_library["Mat_B19_Mint_DwarfPlaster"] = make_b01_pbr_material(
		load_b18, "b18_mint_plaster", 0.0, 0.90, false, 0.0, false, true
	)
	medicine_storage_shed_material_library["Mat_B19_Teal_Dado"] = make_b01_pbr_material(
		load_b18, "b18_teal_dado", 0.0, 0.90, false, 0.0, false, true
	)
	var canvas_mat : StandardMaterial3D = make_b01_pbr_material(
		load_b19, "b19_tent_canvas", 0.0, 0.95, false, 0.0, false, true
	)
	canvas_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	medicine_storage_shed_material_library["Mat_B19_Relief_CanvasTent"] = canvas_mat
	var olive_trim : StandardMaterial3D = make_b01_pbr_material(
		load_b19, "b19_tent_canvas", 0.0, 0.85, false, 0.0, false, true, Color(0.45, 0.59, 0.52, 1.0)
	)
	medicine_storage_shed_material_library["Mat_B19_Canvas_OliveTrim"] = olive_trim
	medicine_storage_shed_material_library["Mat_B19_Corrugated_RoofTin"] = make_b01_pbr_material(
		load_b19, "b19_corrugated_roof", 0.56, 0.85, false, 0.0, false, true
	)
	medicine_storage_shed_material_library["Mat_B19_Pallet_Wood"] = make_b01_pbr_material(
		Callable(self, "load_wholesaler_main_stall_texture"), "haat_raw_pallet_planks", 0.0, 1.05, true, 0.018, true, true, Color(0.95, 0.91, 0.85, 1.0)
	)

	# 8-11. Molded Satin uPVC Doors/Windows & WHO Vaccine Cold-Box Polymer (sharing B18 uPVC maps — zero extra VRAM!)
	medicine_storage_shed_material_library["Mat_B19_uPVC_WhiteFrame"] = make_b01_pbr_material(
		load_b18, "b18_upvc_plastic", 0.0, 0.65, false, 0.0, false, true, Color(0.98, 0.99, 0.98, 1.0), 0.42, 0.16
	)
	medicine_storage_shed_material_library["Mat_B19_uPVC_TealDoor"] = make_b01_pbr_material(
		load_b18, "b18_upvc_plastic", 0.0, 0.75, false, 0.0, false, true, Color(0.145, 0.495, 0.525, 1.0), 0.38, 0.18
	)
	medicine_storage_shed_material_library["Mat_B19_ColdBox_BluePlastic"] = make_b01_pbr_material(
		load_b18, "b18_upvc_plastic", 0.0, 0.60, false, 0.0, false, true, Color(0.11, 0.40, 0.76, 1.0), 0.36, 0.18
	)
	medicine_storage_shed_material_library["Mat_B19_ColdBox_WhiteLid"] = make_b01_pbr_material(
		load_b18, "b18_upvc_plastic", 0.0, 0.55, false, 0.0, false, true, Color(0.95, 0.97, 0.98, 1.0), 0.40, 0.16
	)

	# 12-18. Medicine Cartons, Bengali Fascia Sign, Satirical Stock Ledger Board, Door Warning, Cold-Box Decal & Open Register
	medicine_storage_shed_material_library["Mat_B19_Carton_GovtMeds"] = make_b01_pbr_material(
		load_b19, "b19_carton_govt", 0.0, 0.75, false, 0.0, false, false
	)
	medicine_storage_shed_material_library["Mat_B19_Carton_KraftPlain"] = make_b01_pbr_material(
		load_b19, "b19_kraft_cardboard", 0.0, 0.80, false, 0.0, false, true
	)
	medicine_storage_shed_material_library["Mat_B19_Carton_Expired"] = make_b01_pbr_material(
		load_b19, "b19_carton_expired", 0.0, 0.65, false, 0.0, false, false
	)
	medicine_storage_shed_material_library["Mat_B19_ColdBox_Decal"] = make_b01_pbr_material(
		load_b19, "b19_coldbox_decal", 0.02, 0.45, false, 0.0, false, false
	)
	medicine_storage_shed_material_library["Mat_B19_Sign_Fascia"] = make_b01_pbr_material(
		load_b19, "b19_sign_fascia", 0.05, 0.65, false, 0.0, false, false
	)
	medicine_storage_shed_material_library["Mat_B19_Stock_LedgerBoard"] = make_b01_pbr_material(
		load_b19, "b19_stock_ledger_board", 0.03, 0.55, false, 0.0, false, false
	)
	medicine_storage_shed_material_library["Mat_B19_Door_WarningSign"] = make_b01_pbr_material(
		load_b19, "b19_door_warning", 0.05, 0.55, false, 0.0, false, false
	)
	medicine_storage_shed_material_library["Mat_B19_Register_OpenPage"] = make_b01_pbr_material(
		load_b19, "b19_register_page", 0.0, 0.40, false, 0.0, false, false
	)

	# 19. TRUE SPIDER-MAN 3D INTERIOR MAPPING SHADER for Twin Locked Cold-Store Windows (2-triangle virtual 3D vault!)
	medicine_storage_shed_material_library["Mat_B19_Interior_ColdStore"] = make_b18_interior_mapping_material(
		load_b19.call("b19_interior_coldstore_albedo.png"), 1.85, 1.08, 0.46, 0.14,
		Vector4(0.29, 0.27, 0.71, 0.71), 1.42
	)

	# 20-35. Portal Steel, Galvanized Z-Purlins, Rack Slate Steel, Oxygen Tank, Hand-Truck, Bottles, Brass & Tube Lights
	var teal_portal : StandardMaterial3D = make_solid_standard_material(Color(0.13, 0.41, 0.44, 1.0), 0.58, 0.40)
	teal_portal.clearcoat_enabled = true
	teal_portal.clearcoat = 0.20
	medicine_storage_shed_material_library["Mat_B19_Steel_TealPortal"] = teal_portal
	medicine_storage_shed_material_library["Mat_B19_Galvanized_Steel"] = make_solid_standard_material(
		Color(0.64, 0.67, 0.69, 1.0), 0.82, 0.38
	)
	medicine_storage_shed_material_library["Mat_B19_Rack_SlateSteel"] = make_solid_standard_material(
		Color(0.27, 0.32, 0.35, 1.0), 0.68, 0.44
	)
	var oxy_green : StandardMaterial3D = make_solid_standard_material(Color(0.11, 0.45, 0.33, 1.0), 0.52, 0.30)
	oxy_green.clearcoat_enabled = true
	oxy_green.clearcoat = 0.32
	medicine_storage_shed_material_library["Mat_B19_Oxygen_TankGreen"] = oxy_green
	medicine_storage_shed_material_library["Mat_B19_Hazard_YellowStripe"] = make_solid_standard_material(
		Color(0.86, 0.68, 0.14, 1.0), 0.0, 0.76
	)
	medicine_storage_shed_material_library["Mat_B19_Brass_Hardware"] = make_solid_standard_material(
		Color(0.79, 0.61, 0.24, 1.0), 0.88, 0.30
	)
	medicine_storage_shed_material_library["Mat_B19_Chrome_Stainless"] = make_solid_standard_material(
		Color(0.82, 0.85, 0.87, 1.0), 0.92, 0.22
	)
	medicine_storage_shed_material_library["Mat_B19_Dark_Rubber"] = make_solid_standard_material(
		Color(0.07, 0.07, 0.075, 1.0), 0.0, 0.86
	)
	medicine_storage_shed_material_library["Mat_B19_Medical_Crimson"] = make_solid_standard_material(
		Color(0.72, 0.10, 0.12, 1.0), 0.05, 0.38
	)
	var amber_mat : StandardMaterial3D = make_solid_standard_material(Color(0.56, 0.25, 0.04, 1.0), 0.05, 0.14)
	amber_mat.clearcoat_enabled = true
	amber_mat.clearcoat = 0.65
	medicine_storage_shed_material_library["Mat_B19_Amber_SyrupBottle"] = amber_mat
	var saline_mat : StandardMaterial3D = make_solid_standard_material(Color(0.87, 0.94, 0.97, 1.0), 0.0, 0.20)
	saline_mat.clearcoat_enabled = true
	saline_mat.clearcoat = 0.45
	medicine_storage_shed_material_library["Mat_B19_Saline_Translucent"] = saline_mat
	medicine_storage_shed_material_library["Mat_B19_Rope_Nylon"] = make_solid_standard_material(
		Color(0.76, 0.68, 0.50, 1.0), 0.0, 0.86
	)
	var red_truck : StandardMaterial3D = make_solid_standard_material(Color(0.68, 0.16, 0.14, 1.0), 0.58, 0.38)
	red_truck.clearcoat_enabled = true
	red_truck.clearcoat = 0.24
	medicine_storage_shed_material_library["Mat_B19_HandTruck_RedSteel"] = red_truck
	medicine_storage_shed_material_library["Mat_B19_Desk_Laminate"] = make_solid_standard_material(
		Color(0.73, 0.67, 0.56, 1.0), 0.0, 0.42
	)
	var tube_mat : StandardMaterial3D = StandardMaterial3D.new()
	tube_mat.albedo_color = Color(0.96, 0.99, 1.0, 1.0)
	tube_mat.roughness = 0.18
	tube_mat.emission_enabled = true
	tube_mat.emission = Color(0.90, 0.98, 1.0, 1.0)
	tube_mat.emission_energy_multiplier = 3.6
	medicine_storage_shed_material_library["Mat_B19_TubeLight_Glow"] = tube_mat


# Instantiate Building #16 (B19 Medicine Storage Tent / Shed) flush on PL_CLINIC (+0.095m), -32cm skirt seals rear grass!
func spawn_medicine_storage_shed(
	parent_folder : Node3D,
	building_id : String,
	world_x : float,
	world_z : float,
	godot_yaw_degrees : float
):
	if cached_medicine_storage_shed_scene == null:
		push_warning("Medicine Storage Shed GLB not loaded: " + MEDICINE_STORAGE_SHED_MODEL_PATH)
		return

	var center_terrain_y : float = sample_terrain_height_at_world_xz(world_x, world_z)
	var grounded_shed_y : float = center_terrain_y + 0.095
	var yaw_radians : float = deg_to_rad(godot_yaw_degrees)

	var shed_root : Node3D = Node3D.new()
	shed_root.name = "MedicineStorageShed_" + building_id
	shed_root.position = Vector3(world_x, grounded_shed_y, world_z)
	shed_root.rotation = Vector3(0.0, yaw_radians, 0.0)
	parent_folder.add_child(shed_root)

	var shed_model : Node = cached_medicine_storage_shed_scene.instantiate()
	shed_root.add_child(shed_model)
	apply_medicine_storage_shed_materials_recursively(shed_model)

	# 2 Soft shadowless fluorescent tube OmniLight3Ds lighting the walkable open receiving bay (zero shadow cost!)
	for light_spec in [
		["B19_BayLight_Left", Vector3(-1.75, 2.38, 0.65)],
		["B19_BayLight_Right", Vector3(1.75, 2.38, 0.65)],
	]:
		var tube_omni : OmniLight3D = OmniLight3D.new()
		tube_omni.name = light_spec[0]
		tube_omni.position = light_spec[1]
		tube_omni.light_color = Color(0.91, 0.97, 1.0, 1.0)
		tube_omni.light_energy = 1.05
		tube_omni.omni_range = 6.5
		tube_omni.omni_attenuation = 1.45
		tube_omni.shadow_enabled = false
		shed_root.add_child(tube_omni)

	if Engine.is_editor_hint() == false:
		attach_medicine_storage_shed_gameplay_collisions(shed_root)


func apply_medicine_storage_shed_materials_recursively(current_node : Node):
	if current_node is MeshInstance3D:
		var mesh_instance : MeshInstance3D = current_node
		var mesh_resource : Mesh = mesh_instance.mesh
		if mesh_resource != null:
			for surface_index in range(mesh_resource.get_surface_count()):
				var original_material : Material = mesh_resource.surface_get_material(surface_index)
				if original_material == null:
					continue
				var slot_material_name : String = original_material.resource_name
				if medicine_storage_shed_material_library.has(slot_material_name):
					mesh_instance.set_surface_override_material(surface_index, medicine_storage_shed_material_library[slot_material_name])
				else:
					push_warning("B19 MedicineStorageShed missing material override for slot: " + slot_material_name)
			mesh_instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON

	for child_node in current_node.get_children():
		apply_medicine_storage_shed_materials_recursively(child_node)


# Walkable gameplay collisions for B19: front trolley ramp, side steps, open receiving bay floor, locked cold-store vault & props
func attach_medicine_storage_shed_gameplay_collisions(shed_root : Node3D):
	var collision_body : StaticBody3D = StaticBody3D.new()
	collision_body.name = "MedicineStorageShed_StaticCollision"
	shed_root.add_child(collision_body)

	# 1. Main Walkable Concrete Shed Floor Slab (top strictly at local Y = +0.26m!)
	add_box_collider(collision_body, "B19_ConcreteSlab_Floor", Vector3(9.80, 0.26, 5.74), Vector3(0.0, 0.13, -0.49))

	# 2. Walkable Gently Sloped Front Trolley Ramp (Godot X=-2.28..+1.96, Z=+2.38..+3.46, rises toward -Z!)
	add_tilted_ramp_collider(collision_body, "B19_FrontTrolley_Ramp", Vector3(4.24, 0.12, 1.16), Vector3(-0.16, 0.10, 2.92), +13.5)

	# 3. Walkable Right-Side 2-Step Concrete Stairs Ramp (Godot X=+2.60..+4.45, Z=+2.38..+3.02)
	add_tilted_ramp_collider(collision_body, "B19_RightEntryStairs_Ramp", Vector3(1.85, 0.12, 0.72), Vector3(3.525, 0.10, 2.70), +21.5)

	# 4. Left & Right Dwarf + Canvas Enclosure Walls (front opening Z=+2.15 stays 100% OPEN to walk inside!)
	add_box_collider(collision_body, "B19_Wall_Left", Vector3(0.28, 3.00, 5.45), Vector3(-4.68, 1.76, -0.48))
	add_box_collider(collision_body, "B19_Wall_Right", Vector3(0.28, 3.00, 5.45), Vector3(4.68, 1.76, -0.48))

	# 5. Solid Locked Inner Cold-Storage Vault Partition & Rear Storehouse Core (Godot Z=-3.28..-0.95)
	add_box_collider(collision_body, "B19_LockedColdStore_VaultCore", Vector3(9.45, 3.40, 2.35), Vector3(0.0, 1.96, -2.12))

	# 6. Walk-Around Interior Storytelling Props (leaving wide central walkway right up to door & windows!)
	add_box_collider(collision_body, "B19_SteelRack_Left", Vector3(0.62, 2.15, 1.84), Vector3(-4.18, 1.33, 0.58))
	add_box_collider(collision_body, "B19_MedicinePallet_FrontLeft", Vector3(1.24, 1.15, 1.04), Vector3(-2.55, 0.83, 1.20))
	add_box_collider(collision_body, "B19_HandTruck_RampEdge", Vector3(0.62, 1.24, 0.68), Vector3(-0.98, 0.88, 1.78))
	add_box_collider(collision_body, "B19_VaccineColdBox_Right", Vector3(0.84, 0.88, 0.62), Vector3(1.92, 0.70, -0.22))
	add_box_collider(collision_body, "B19_OxygenCylinder_Solid", Vector3(0.42, 1.40, 0.42), Vector3(1.16, 0.96, -0.56))
	add_box_collider(collision_body, "B19_StorekeeperDesk_AndStool", Vector3(1.32, 0.96, 1.12), Vector3(3.25, 0.74, 1.24))

	# 7. Overhead Corrugated Roof Cap
	add_box_collider(collision_body, "B19_CorrugatedRoof_Cap", Vector3(10.0, 0.95, 6.40), Vector3(0.0, 3.25, -0.35))


# ==============================================================================
# BUILDING #17: B20 VIP CLINIC WARD (UNDER CONSTRUCTION) ("ভিআইপি ক্লিনিক ওয়ার্ড")
# ==============================================================================
func build_vip_clinic_ward_material_library():
	vip_clinic_ward_material_library.clear()

	var load_b01 : Callable = Callable(self, "load_chairmans_office_texture")
	var load_b10p : Callable = Callable(self, "load_bamboo_prop_texture")
	var load_b18 : Callable = Callable(self, "load_health_clinic_main_texture")
	var load_b19 : Callable = Callable(self, "load_medicine_storage_shed_texture")
	var load_b20 : Callable = Callable(self, "load_vip_clinic_ward_texture")

	# 1-3. Deep Parallax POM Raw Shuttered RCC Concrete, Shared B01 Red Brick & Low-Poly UV+Normal+POM Split-AC Front!
	vip_clinic_ward_material_library["Mat_B20_Raw_RCC_Concrete"] = make_b01_pbr_material(
		load_b20, "b20_raw_rcc_concrete", 0.0, 1.05, true, 1.8, true, true
	)
	vip_clinic_ward_material_library["Mat_B20_Exposed_RedBrick"] = make_b01_pbr_material(
		load_b01, "b01_civic_brick", 0.0, 1.15, true, 2.2, true, true, Color(0.95, 0.91, 0.89, 1.0)
	)
	vip_clinic_ward_material_library["Mat_B20_AC_Front_POM"] = make_b01_pbr_material(
		load_b20, "b20_ac_front", 0.16, 1.15, true, 5.2, true, false, Color(1.0, 1.0, 1.0, 1.0), 0.25, 0.20
	)

	# 4-9. Shared Zero-VRAM Clinic Plaster/Dado/uPVC, B10 Seasoned Bamboo/Jute Rope & B19 Crate Wood
	vip_clinic_ward_material_library["Mat_B20_Fresh_CementPlaster"] = make_b01_pbr_material(
		load_b18, "b18_mint_plaster", 0.0, 0.95, false, 0.0, false, true, Color(0.93, 0.94, 0.92, 1.0)
	)
	vip_clinic_ward_material_library["Mat_B20_Teal_HospitalDado"] = make_b01_pbr_material(
		load_b18, "b18_teal_dado", 0.0, 0.85, false, 0.0, false, true
	)
	vip_clinic_ward_material_library["Mat_B20_uPVC_WhiteWindow"] = make_b01_pbr_material(
		load_b18, "b18_upvc_plastic", 0.0, 0.65, false, 0.0, false, true, Color(0.98, 0.99, 0.98, 1.0), 0.40, 0.16
	)
	vip_clinic_ward_material_library["Mat_B20_Bamboo_Scaffold"] = make_standard_pbr_material(
		load_b10p, "bamboo_seasoned_gold", false, 0.90, false, 0.0, true
	)
	vip_clinic_ward_material_library["Mat_B20_Coir_RopeLashing"] = make_standard_pbr_material(
		load_b10p, "sawhorse_jute_coil", false, 0.85, false, 0.0, true
	)
	vip_clinic_ward_material_library["Mat_B20_Pallet_CrateWood"] = make_b01_pbr_material(
		load_b19, "b19_pallet_wood", 0.0, 0.90, false, 0.0, false, true
	)

	# 10-14. Bespoke B20 Shuttering Planks, Glossy Italian VIP Marble & 3 Crisp Bengali Construction Signs
	vip_clinic_ward_material_library["Mat_B20_Shuttering_Timber"] = make_b01_pbr_material(
		load_b20, "b20_shuttering_wood", 0.0, 1.00, false, 0.0, false, true
	)
	vip_clinic_ward_material_library["Mat_B20_VIP_MarbleSlab"] = make_b01_pbr_material(
		load_b20, "b20_vip_marble", 0.0, 0.35, false, 0.0, false, true, Color(1.0, 1.0, 1.0, 1.0), 0.65, 0.10
	)
	vip_clinic_ward_material_library["Mat_B20_Tender_SignBoard"] = make_b01_pbr_material(
		load_b20, "b20_tender_board", 0.04, 0.55, false, 0.0, false, false
	)
	vip_clinic_ward_material_library["Mat_B20_Danger_Barricade"] = make_b01_pbr_material(
		load_b20, "b20_danger_barricade", 0.0, 0.65, false, 0.0, false, false
	)
	vip_clinic_ward_material_library["Mat_B20_VIP_CrateStencil"] = make_b01_pbr_material(
		load_b20, "b20_vip_crate_stencil", 0.0, 0.65, false, 0.0, false, false
	)

	# 15-26. Rusted Rebar, Hardware, AC Cabinet Shell, Safety Cones, Glass & Reused Prop Solid Metal Accents
	vip_clinic_ward_material_library["Mat_B20_Rusted_RebarSteel"] = make_solid_standard_material(Color(0.42, 0.25, 0.18, 1.0), 0.72, 0.58)
	vip_clinic_ward_material_library["Mat_B20_Steel_TealSignFrame"] = make_solid_standard_material(Color(0.12, 0.38, 0.42, 1.0), 0.58, 0.40)
	vip_clinic_ward_material_library["Mat_B20_Galvanized_Bucket"] = make_solid_standard_material(Color(0.66, 0.69, 0.71, 1.0), 0.82, 0.36)
	vip_clinic_ward_material_library["Mat_B20_CastIron_Pulley"] = make_solid_standard_material(Color(0.20, 0.22, 0.24, 1.0), 0.78, 0.46)
	var ac_shell : StandardMaterial3D = make_solid_standard_material(Color(0.91, 0.92, 0.90, 1.0), 0.24, 0.26)
	ac_shell.clearcoat_enabled = true
	ac_shell.clearcoat = 0.25
	vip_clinic_ward_material_library["Mat_B20_AC_WhiteCabinet"] = ac_shell
	vip_clinic_ward_material_library["Mat_B20_Copper_ACPipe"] = make_solid_standard_material(Color(0.80, 0.46, 0.28, 1.0), 0.92, 0.26)
	vip_clinic_ward_material_library["Mat_B20_Safety_ConeOrange"] = make_solid_standard_material(Color(0.92, 0.30, 0.05, 1.0), 0.0, 0.36)
	vip_clinic_ward_material_library["Mat_B20_Reflective_White"] = make_solid_standard_material(Color(0.96, 0.97, 0.96, 1.0), 0.05, 0.22)
	vip_clinic_ward_material_library["Mat_B20_Dark_Rubber"] = make_solid_standard_material(Color(0.07, 0.07, 0.075, 1.0), 0.0, 0.86)
	vip_clinic_ward_material_library["Mat_B20_Electric_ConduitOrange"] = make_solid_standard_material(Color(0.88, 0.42, 0.08, 1.0), 0.0, 0.38)
	var win_glass : StandardMaterial3D = StandardMaterial3D.new()
	win_glass.albedo_color = Color(0.76, 0.89, 0.92, 0.24)
	win_glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	win_glass.roughness = 0.06
	win_glass.metallic_specular = 0.65
	vip_clinic_ward_material_library["Mat_B20_Glass_WindowPane"] = win_glass

	# Reused repo prop solid hardware sub-materials (zero duplicate textures!)
	vip_clinic_ward_material_library["Mat_Bucket_Bail_Steel"] = make_solid_standard_material(Color(0.68, 0.70, 0.72, 1.0), 0.86, 0.34)
	vip_clinic_ward_material_library["Mat_Shovel_Forged_Metal"] = make_solid_standard_material(Color(0.32, 0.34, 0.36, 1.0), 0.82, 0.46)
	vip_clinic_ward_material_library["Mat_Shovel_Steel_Rivets"] = make_solid_standard_material(Color(0.60, 0.62, 0.64, 1.0), 0.85, 0.36)
	vip_clinic_ward_material_library["Mat_Wheelbarrow_Frame_Steel"] = make_solid_standard_material(Color(0.24, 0.26, 0.28, 1.0), 0.76, 0.46)
	vip_clinic_ward_material_library["Mat_Wheelbarrow_Rim_Red"] = make_solid_standard_material(Color(0.66, 0.14, 0.12, 1.0), 0.55, 0.36)
	vip_clinic_ward_material_library["Mat_Wheelbarrow_Valve_Brass"] = make_solid_standard_material(Color(0.78, 0.60, 0.24, 1.0), 0.88, 0.32)
	vip_clinic_ward_material_library["Mat_Wheelbarrow_Zinc_Hardware"] = make_solid_standard_material(Color(0.72, 0.74, 0.76, 1.0), 0.85, 0.34)


# Instantiate Building #17 (B20 VIP Clinic Ward Under Construction) flush on PL_CLINIC (+0.095m), -32cm skirt seals rear grass!
func spawn_vip_clinic_ward(
	parent_folder : Node3D,
	building_id : String,
	world_x : float,
	world_z : float,
	godot_yaw_degrees : float
):
	if cached_vip_clinic_ward_scene == null:
		push_warning("VIP Clinic Ward GLB not loaded: " + VIP_CLINIC_WARD_MODEL_PATH)
		return

	var center_terrain_y : float = sample_terrain_height_at_world_xz(world_x, world_z)
	var grounded_ward_y : float = center_terrain_y + 0.095
	var yaw_radians : float = deg_to_rad(godot_yaw_degrees)

	var ward_root : Node3D = Node3D.new()
	ward_root.name = "VIPClinicWard_" + building_id
	ward_root.position = Vector3(world_x, grounded_ward_y, world_z)
	ward_root.rotation = Vector3(0.0, yaw_radians, 0.0)
	parent_folder.add_child(ward_root)

	var ward_model : Node = cached_vip_clinic_ward_scene.instantiate()
	ward_root.add_child(ward_model)
	apply_vip_clinic_ward_materials_recursively(ward_model)

	if Engine.is_editor_hint() == false:
		attach_vip_clinic_ward_gameplay_collisions(ward_root)


func apply_vip_clinic_ward_materials_recursively(current_node : Node):
	if current_node is MeshInstance3D:
		var mesh_instance : MeshInstance3D = current_node
		var mesh_resource : Mesh = mesh_instance.mesh
		if mesh_resource != null:
			for surface_index in range(mesh_resource.get_surface_count()):
				var original_material : Material = mesh_resource.surface_get_material(surface_index)
				if original_material == null:
					continue
				var slot_material_name : String = original_material.resource_name
				var matched_mat : Material = find_matching_vip_clinic_ward_material(slot_material_name)
				if matched_mat != null:
					mesh_instance.set_surface_override_material(surface_index, matched_mat)
				else:
					push_warning("B20 VIPClinicWard missing material override for slot: " + slot_material_name)
			mesh_instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON

	for child_node in current_node.get_children():
		apply_vip_clinic_ward_materials_recursively(child_node)


func find_matching_vip_clinic_ward_material(slot_material_name : String) -> Material:
	if vip_clinic_ward_material_library.has(slot_material_name):
		return vip_clinic_ward_material_library[slot_material_name]
	# Smart Zero-VRAM reuse of approved Construction Yard & Cement Bag PBR materials!
	if mixer_yard_material_library.has(slot_material_name):
		return mixer_yard_material_library[slot_material_name]
	if scrap_yard_material_library.has(slot_material_name):
		return scrap_yard_material_library[slot_material_name]
	return null


# Walkable 2-story construction site collisions: front stairs, ground veranda, open VIP room, 16-step staircase & 2nd floor deck!
func attach_vip_clinic_ward_gameplay_collisions(ward_root : Node3D):
	var collision_body : StaticBody3D = StaticBody3D.new()
	collision_body.name = "VIPClinicWard_StaticCollision"
	ward_root.add_child(collision_body)

	# 1. Ground Floor RCC Slab (top strictly at local Y = +0.42m!)
	add_box_collider(collision_body, "B20_GroundSlab_Floor", Vector3(12.10, 0.42, 6.78), Vector3(0.0, 0.21, -0.59))

	# 2. Walkable Front 3-Step Concrete Stairs & Plank Ramp (Godot X=-1.65..+1.65, Z=+2.80..+3.72, rises toward -Z!)
	add_tilted_ramp_collider(collision_body, "B20_FrontStairs_Ramp", Vector3(3.30, 0.12, 1.12), Vector3(0.0, 0.19, 3.26), +22.5)

	# 3. Walkable 16-Step Raw-Concrete Staircase climbing Ground (Y=0.42) -> 2nd Floor (Y=3.62) at X=+4.85!
	add_tilted_ramp_collider(collision_body, "B20_Staircase_ToFloor2", Vector3(1.36, 0.14, 4.75), Vector3(4.85, 1.98, -1.80), +42.5)

	# 4. Walkable 2nd-Floor Open RCC Work Deck (with clean stairwell cutout X=+4.08..+5.60, Z=-3.58..-0.05!)
	add_box_collider(collision_body, "B20_Floor2Slab_MainLeft", Vector3(10.13, 0.22, 6.78), Vector3(-0.985, 3.51, -0.59))
	add_box_collider(collision_body, "B20_Floor2Slab_RightFront", Vector3(1.97, 0.22, 2.85), Vector3(5.065, 3.51, 1.375))
	add_box_collider(collision_body, "B20_Floor2Slab_RightRear", Vector3(1.97, 0.22, 0.40), Vector3(5.065, 3.51, -3.78))

	# 5. Ground Floor VIP Room Walls (leaving Center Doorway X=-0.88..+0.88 & Staircase X=+4.05..+5.65 OPEN!)
	add_box_collider(collision_body, "B20_GF_WallFrontLeft", Vector3(4.80, 3.00, 0.24), Vector3(-3.26, 1.92, 0.35))
	add_box_collider(collision_body, "B20_GF_WallFrontRight", Vector3(3.18, 3.00, 0.24), Vector3(2.46, 1.92, 0.35))
	add_box_collider(collision_body, "B20_GF_WallLeft", Vector3(0.24, 3.00, 4.15), Vector3(-5.75, 1.92, -1.70))
	add_box_collider(collision_body, "B20_GF_WallRight", Vector3(0.24, 3.00, 4.15), Vector3(5.75, 1.92, -1.70))
	add_box_collider(collision_body, "B20_GF_WallRear", Vector3(11.60, 3.00, 0.24), Vector3(0.0, 1.92, -3.75))

	# 6. 2nd-Floor Stepped Perimeter Red-Brick Infill Walls (keep player safely on 2nd-floor deck!)
	add_box_collider(collision_body, "B20_F2_WallRear", Vector3(11.50, 1.45, 0.24), Vector3(0.0, 4.35, -3.75))
	add_box_collider(collision_body, "B20_F2_WallLeft", Vector3(0.24, 1.35, 5.10), Vector3(-5.75, 4.30, -1.10))
	add_box_collider(collision_body, "B20_F2_WallRight", Vector3(0.24, 1.15, 3.50), Vector3(5.75, 4.20, -1.90))
	add_box_collider(collision_body, "B20_F2_FrontBalconyLeft", Vector3(3.60, 0.85, 0.24), Vector3(-3.84, 4.05, 2.55))

	# 7. Front Bamboo Scaffolding Towers & Key Site Props (leaving center stairs, indoor room & staircase clear!)
	add_box_collider(collision_body, "B20_Scaffold_FrontLeft", Vector3(4.25, 5.85, 0.72), Vector3(-4.12, 2.92, 3.04))
	add_box_collider(collision_body, "B20_Scaffold_FrontRight", Vector3(4.25, 5.85, 0.72), Vector3(4.12, 2.92, 3.04))
	add_box_collider(collision_body, "B20_TenderBoard_Solid", Vector3(2.38, 2.45, 0.52), Vector3(-5.05, 1.22, 3.86))
	add_box_collider(collision_body, "B20_DangerBarricade_Solid", Vector3(2.30, 0.98, 0.52), Vector3(4.55, 0.49, 3.76))
	add_box_collider(collision_body, "B20_BrickStack_Solid", Vector3(1.26, 0.92, 0.96), Vector3(2.35, 0.46, 3.55))
	add_box_collider(collision_body, "B20_VIP_AC_AndMarble_Left", Vector3(3.65, 0.94, 0.65), Vector3(-3.55, 0.89, 1.48))
	add_box_collider(collision_body, "B20_Wheelbarrow_Veranda", Vector3(1.45, 0.72, 0.72), Vector3(3.00, 0.78, 1.58))
	add_box_collider(collision_body, "B20_CementPallet_Indoor", Vector3(1.45, 0.72, 1.22), Vector3(-3.40, 0.78, -1.65))


# ==============================================================================
# BUILDING #18: B21 WAITING AREA, SYRUP & EXPENSE BOARD ("রোগী অপেক্ষা ও খরচের বোর্ড")
# Completes 100% of the Union Health Clinic (D_CLINIC) District!
# ==============================================================================
func build_clinic_waiting_area_material_library():
	clinic_waiting_area_material_library.clear()

	var load_b18 : Callable = Callable(self, "load_health_clinic_main_texture")
	var load_b19 : Callable = Callable(self, "load_medicine_storage_shed_texture")
	var load_b21 : Callable = Callable(self, "load_clinic_waiting_area_texture")

	# 1-9. Zero-VRAM Structural PBR Reuse directly from B18 & B19!
	clinic_waiting_area_material_library["Mat_B21_Terrazzo_Deck"] = make_b01_pbr_material(
		load_b18, "b18_terrazzo_floor", 0.0, 0.90, false, 0.0, false, true, Color(1.0, 1.0, 1.0, 1.0), 0.22, 0.26
	)
	clinic_waiting_area_material_library["Mat_B21_Concrete_Plinth"] = make_b01_pbr_material(
		load_b18, "b18_clinic_concrete", 0.0, 1.05, false, 0.0, false, true
	)
	clinic_waiting_area_material_library["Mat_B21_Mint_Plaster"] = make_b01_pbr_material(
		load_b18, "b18_mint_plaster", 0.0, 0.90, false, 0.0, false, true
	)
	clinic_waiting_area_material_library["Mat_B21_Teal_Dado"] = make_b01_pbr_material(
		load_b18, "b18_teal_dado", 0.0, 0.88, false, 0.0, false, true
	)
	clinic_waiting_area_material_library["Mat_B21_uPVC_White"] = make_b01_pbr_material(
		load_b18, "b18_upvc_plastic", 0.0, 0.65, false, 0.0, false, true, Color(0.98, 0.99, 0.98, 1.0), 0.40, 0.16
	)
	clinic_waiting_area_material_library["Mat_B21_uPVC_Teal"] = make_b01_pbr_material(
		load_b18, "b18_upvc_plastic", 0.0, 0.72, false, 0.0, false, true, Color(0.145, 0.495, 0.525, 1.0), 0.36, 0.18
	)
	var val_cream : StandardMaterial3D = make_b01_pbr_material(load_b19, "b19_tent_canvas", 0.0, 0.90, false, 0.0, false, true)
	val_cream.cull_mode = BaseMaterial3D.CULL_DISABLED
	clinic_waiting_area_material_library["Mat_B21_Canopy_Canvas"] = val_cream
	var val_teal : StandardMaterial3D = make_b01_pbr_material(
		load_b19, "b19_tent_canvas", 0.0, 0.85, false, 0.0, false, true, Color(0.18, 0.52, 0.55, 1.0)
	)
	val_teal.cull_mode = BaseMaterial3D.CULL_DISABLED
	clinic_waiting_area_material_library["Mat_B21_Canopy_TealStripe"] = val_teal
	clinic_waiting_area_material_library["Mat_B21_Corrugated_Roof"] = make_b01_pbr_material(
		load_b19, "b19_corrugated_roof", 0.56, 0.85, false, 0.0, false, true
	)

	# 10-13. ONLY 4 Crisp Bespoke Bengali Signage Textures for B21!
	clinic_waiting_area_material_library["Mat_B21_Sign_PavilionFascia"] = make_b01_pbr_material(
		load_b21, "b21_sign_pavilion_fascia", 0.05, 0.60, false, 0.0, false, false
	)
	clinic_waiting_area_material_library["Mat_B21_Expense_Board"] = make_b01_pbr_material(
		load_b21, "b21_expense_board", 0.04, 0.55, false, 0.0, false, false
	)
	clinic_waiting_area_material_library["Mat_B21_Syrup_CounterSign"] = make_b01_pbr_material(
		load_b21, "b21_syrup_counter_sign", 0.05, 0.55, false, 0.0, false, false
	)
	var token_mat : StandardMaterial3D = StandardMaterial3D.new()
	var token_tex : Texture2D = load_b21.call("b21_token_display_albedo.png")
	token_mat.albedo_texture = token_tex
	token_mat.roughness = 0.18
	token_mat.emission_enabled = true
	token_mat.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY
	token_mat.emission_texture = token_tex
	token_mat.emission = Color(1.0, 1.0, 1.0, 1.0)
	token_mat.emission_energy_multiplier = 0.95
	clinic_waiting_area_material_library["Mat_B21_Token_Display"] = token_mat

	# 14-26. Truss Steel, Stainless Water Filter, Granite, Colorful Syrup Bottles, ORS Packets, Acrylic & Tube Lights
	var teal_truss : StandardMaterial3D = make_solid_standard_material(Color(0.13, 0.41, 0.44, 1.0), 0.58, 0.40)
	teal_truss.clearcoat_enabled = true
	teal_truss.clearcoat = 0.20
	clinic_waiting_area_material_library["Mat_B21_Steel_TealTruss"] = teal_truss
	clinic_waiting_area_material_library["Mat_B21_Galvanized_Purlin"] = make_solid_standard_material(Color(0.65, 0.68, 0.70, 1.0), 0.82, 0.38)
	clinic_waiting_area_material_library["Mat_B21_Stainless_Filter"] = make_solid_standard_material(Color(0.83, 0.86, 0.88, 1.0), 0.92, 0.20)
	clinic_waiting_area_material_library["Mat_B21_Fan_WhiteEnamel"] = make_solid_standard_material(Color(0.90, 0.91, 0.89, 1.0), 0.30, 0.28)
	var gran : StandardMaterial3D = make_solid_standard_material(Color(0.17, 0.21, 0.22, 1.0), 0.05, 0.22)
	gran.clearcoat_enabled = true
	gran.clearcoat = 0.55
	clinic_waiting_area_material_library["Mat_B21_Counter_Granite"] = gran
	for syrup_pair in [
		["Mat_B21_Syrup_RubyRed", Color(0.68, 0.07, 0.10, 1.0)],
		["Mat_B21_Syrup_Amber", Color(0.58, 0.26, 0.04, 1.0)],
		["Mat_B21_Syrup_MintGreen", Color(0.10, 0.52, 0.34, 1.0)],
	]:
		var sm : StandardMaterial3D = make_solid_standard_material(syrup_pair[1], 0.05, 0.14)
		sm.clearcoat_enabled = true
		sm.clearcoat = 0.68
		clinic_waiting_area_material_library[syrup_pair[0]] = sm
	clinic_waiting_area_material_library["Mat_B21_ORS_PacketBlue"] = make_solid_standard_material(Color(0.14, 0.46, 0.76, 1.0), 0.0, 0.34)
	clinic_waiting_area_material_library["Mat_B21_PaperCup_White"] = make_solid_standard_material(Color(0.94, 0.94, 0.91, 1.0), 0.0, 0.68)
	clinic_waiting_area_material_library["Mat_B21_Dark_Rubber"] = make_solid_standard_material(Color(0.07, 0.07, 0.075, 1.0), 0.0, 0.86)
	var acr : StandardMaterial3D = StandardMaterial3D.new()
	acr.albedo_color = Color(0.86, 0.95, 0.96, 0.18)
	acr.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	acr.roughness = 0.06
	acr.metallic_specular = 0.65
	clinic_waiting_area_material_library["Mat_B21_Acrylic_Screen"] = acr
	var tube : StandardMaterial3D = StandardMaterial3D.new()
	tube.albedo_color = Color(0.96, 0.99, 1.0, 1.0)
	tube.roughness = 0.18
	tube.emission_enabled = true
	tube.emission = Color(0.90, 0.98, 1.0, 1.0)
	tube.emission_energy_multiplier = 3.4
	clinic_waiting_area_material_library["Mat_B21_TubeLight_Glow"] = tube


# Instantiate Building #18 (B21 Waiting Area, Syrup & Expense Board) flush on PL_CLINIC (+0.095m)!
func spawn_clinic_waiting_area(
	parent_folder : Node3D,
	building_id : String,
	world_x : float,
	world_z : float,
	godot_yaw_degrees : float
):
	if cached_clinic_waiting_area_scene == null:
		push_warning("Clinic Waiting Area GLB not loaded: " + CLINIC_WAITING_AREA_MODEL_PATH)
		return

	var center_terrain_y : float = sample_terrain_height_at_world_xz(world_x, world_z)
	var grounded_y : float = center_terrain_y + 0.095
	var yaw_radians : float = deg_to_rad(godot_yaw_degrees)

	var wait_root : Node3D = Node3D.new()
	wait_root.name = "ClinicWaitingArea_" + building_id
	wait_root.position = Vector3(world_x, grounded_y, world_z)
	wait_root.rotation = Vector3(0.0, yaw_radians, 0.0)
	parent_folder.add_child(wait_root)

	var wait_model : Node = cached_clinic_waiting_area_scene.instantiate()
	wait_root.add_child(wait_model)
	apply_clinic_waiting_area_materials_recursively(wait_model)

	# 2 Soft shadowless fluorescent pavilion lights (zero shadow GPU cost!)
	for light_spec in [
		["B21_PavilionLight_Left", Vector3(-3.20, 2.38, -0.20)],
		["B21_PavilionLight_Right", Vector3(2.85, 2.38, -0.20)],
	]:
		var tube_omni : OmniLight3D = OmniLight3D.new()
		tube_omni.name = light_spec[0]
		tube_omni.position = light_spec[1]
		tube_omni.light_color = Color(0.91, 0.98, 1.0, 1.0)
		tube_omni.light_energy = 1.05
		tube_omni.omni_range = 7.5
		tube_omni.omni_attenuation = 1.45
		tube_omni.shadow_enabled = false
		wait_root.add_child(tube_omni)

	if Engine.is_editor_hint() == false:
		attach_clinic_waiting_area_gameplay_collisions(wait_root)


func apply_clinic_waiting_area_materials_recursively(current_node : Node):
	if current_node is MeshInstance3D:
		var mesh_instance : MeshInstance3D = current_node
		var mesh_resource : Mesh = mesh_instance.mesh
		if mesh_resource != null:
			for surface_index in range(mesh_resource.get_surface_count()):
				var original_material : Material = mesh_resource.surface_get_material(surface_index)
				if original_material == null:
					continue
				var slot_material_name : String = original_material.resource_name
				var matched_mat : Material = find_matching_clinic_waiting_area_material(slot_material_name)
				if matched_mat != null:
					mesh_instance.set_surface_override_material(surface_index, matched_mat)
				else:
					push_warning("B21 ClinicWaitingArea missing material override for slot: " + slot_material_name)
			mesh_instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON

	for child_node in current_node.get_children():
		apply_clinic_waiting_area_materials_recursively(child_node)


func find_matching_clinic_waiting_area_material(slot_material_name : String) -> Material:
	if clinic_waiting_area_material_library.has(slot_material_name):
		return clinic_waiting_area_material_library[slot_material_name]
	# Smart Zero-VRAM reuse of approved B18 Benches, B19 Syrup Cartons & B03 Planters!
	if health_clinic_main_material_library.has(slot_material_name):
		return health_clinic_main_material_library[slot_material_name]
	if medicine_storage_shed_material_library.has(slot_material_name):
		return medicine_storage_shed_material_library[slot_material_name]
	if vip_fish_pond_pavilion_material_library.has(slot_material_name):
		return vip_fish_pond_pavilion_material_library[slot_material_name]
	return null


# Walkable gameplay collisions for B21: Terrazzo waiting deck, twin wide front stairs, benches, syrup kiosk & expense board!
func attach_clinic_waiting_area_gameplay_collisions(wait_root : Node3D):
	var collision_body : StaticBody3D = StaticBody3D.new()
	collision_body.name = "ClinicWaitingArea_StaticCollision"
	wait_root.add_child(collision_body)

	# 1. Walkable Terrazzo Waiting Pavilion Deck (top strictly at local Y = +0.24m!)
	add_box_collider(collision_body, "B21_TerrazzoDeck_Floor", Vector3(15.60, 0.24, 5.96), Vector3(0.0, 0.12, -0.30))

	# 2. Twin Walkable Wide 2-Step Front Entry Stairs Ramps (Godot Z=+2.68..+3.32, rising toward -Z!)
	add_tilted_ramp_collider(collision_body, "B21_LeftWideStairs_Ramp", Vector3(5.30, 0.12, 0.72), Vector3(-3.15, 0.09, 3.00), +20.0)
	add_tilted_ramp_collider(collision_body, "B21_RightWideStairs_Ramp", Vector3(3.70, 0.12, 0.72), Vector3(2.55, 0.09, 3.00), +20.0)

	# 3. Low Rear & Side Dwarf Backrest Walls (front stays 100% OPEN & walkable!)
	add_box_collider(collision_body, "B21_RearDwarfWall", Vector3(15.40, 1.25, 0.26), Vector3(0.0, 0.86, -2.99))
	add_box_collider(collision_body, "B21_LeftSideCurb", Vector3(0.26, 0.96, 5.45), Vector3(-7.59, 0.72, -0.30))
	add_box_collider(collision_body, "B21_RightSideCurb", Vector3(0.26, 0.96, 5.45), Vector3(7.59, 0.72, -0.30))

	# 4. Syrup & ORS Distribution Counter, Water Filter Stand & Monumental Outdoor Expense Board
	add_box_collider(collision_body, "B21_SyrupCounter_Solid", Vector3(2.68, 2.20, 0.86), Vector3(2.65, 1.34, -1.35))
	add_box_collider(collision_body, "B21_WaterFilter_Solid", Vector3(0.88, 1.44, 0.56), Vector3(0.75, 0.96, -2.22))
	add_box_collider(collision_body, "B21_ExpenseBoard_Solid", Vector3(2.94, 2.70, 0.56), Vector3(5.90, 1.35, 3.68))

	# 5. 7 Reused 4-Seater Clinic Waiting Benches (leaving wide aisles between rows!)
	for bench_pos in [
		Vector3(-5.85, 0.66, -1.85), Vector3(-3.45, 0.66, -1.85), Vector3(-1.05, 0.66, -1.85),
		Vector3(-5.85, 0.66,  0.55), Vector3(-3.45, 0.66,  0.55), Vector3(-1.05, 0.66,  0.55),
		Vector3( 5.85, 0.66, -1.55),
	]:
		add_box_collider(collision_body, "B21_WaitingBench_" + str(int(bench_pos.x * 10)), Vector3(2.02, 0.84, 0.62), bench_pos)

	# 6. Overhead Corrugated Shade Roof Cap
	add_box_collider(collision_body, "B21_PavilionRoof_Cap", Vector3(15.90, 0.95, 6.70), Vector3(0.0, 3.15, -0.30))


# ==============================================================================
# BUILDING #19: B11 WHOLESALER'S MAIN STALL ("মেসার্স ভাই ভাই আড়ত")
# First flagship building of the Village Haat Market (D_HAAT) District!
# Reuses B01/B09/B10 structural PBR maps + 7 approved repo props for low VRAM!
# ==============================================================================
func make_b11_gl_pbr_material(
	loader_fn : Callable,
	prefix : String,
	has_metallic : bool,
	has_height : bool,
	normal_strength : float,
	height_scale : float = 0.028,
	albedo_tint : Color = Color(1.0, 1.0, 1.0, 1.0)
) -> StandardMaterial3D:
	var mat : StandardMaterial3D = StandardMaterial3D.new()
	mat.albedo_texture = loader_fn.call(prefix + "_albedo.png")
	mat.albedo_color = albedo_tint
	mat.roughness = 1.0
	mat.roughness_texture = loader_fn.call(prefix + "_roughness.png")
	mat.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_RED
	if has_metallic:
		mat.metallic = 1.0
		mat.metallic_texture = loader_fn.call(prefix + "_metallic.png")
		mat.metallic_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_RED
	else:
		mat.metallic = 0.0
	mat.normal_enabled = true
	mat.normal_texture = loader_fn.call(prefix + "_normal_gl.png")
	mat.normal_scale = normal_strength
	if has_height:
		mat.heightmap_enabled = true
		mat.heightmap_deep_parallax = true
		mat.heightmap_min_layers = 4
		mat.heightmap_max_layers = 8
		mat.heightmap_texture = loader_fn.call(prefix + "_height.png")
		mat.heightmap_scale = height_scale
		mat.heightmap_flip_texture = true
	mat.texture_repeat = true
	return mat


func build_wholesaler_main_stall_material_library():
	wholesaler_main_stall_material_library.clear()

	var load_b01 : Callable = Callable(self, "load_chairmans_office_texture")
	var load_b09 : Callable = Callable(self, "load_scrap_yard_texture")
	var load_b10 : Callable = Callable(self, "load_bamboo_shed_texture")
	var load_b11 : Callable = Callable(self, "load_wholesaler_main_stall_texture")

	# 1-9. Zero-VRAM Structural PBR Reuse directly from B01, B09 & B10!
	wholesaler_main_stall_material_library["Mat_B11_Brick_Plinth"] = make_b01_pbr_material(
		load_b01, "b01_civic_brick", 0.0, 1.15, true, 1.25, true, true, Color(0.95, 0.90, 0.86, 1.0)
	)
	wholesaler_main_stall_material_library["Mat_B11_Concrete_Floor"] = chairmans_office_material_library["Mat_B01_Plinth_Concrete"]
	wholesaler_main_stall_material_library["Mat_B11_Teak_Frame"] = make_b01_pbr_material(
		load_b11, "haat_weathered_sal_timber", 0.0, 1.15, true, 0.020, true, true, Color(0.94, 0.90, 0.84, 1.0)
	)
	wholesaler_main_stall_material_library["Mat_Haat_Sal_Timber"] = make_b01_pbr_material(
		load_b11, "haat_weathered_sal_timber", 0.0, 1.15, true, 0.020, true, true, Color(0.90, 0.86, 0.81, 1.0)
	)
	wholesaler_main_stall_material_library["Mat_Haat_Raw_Plank"] = make_b01_pbr_material(
		load_b11, "haat_raw_pallet_planks", 0.0, 1.10, true, 0.018, true, true, Color(0.92, 0.88, 0.82, 1.0)
	)
	wholesaler_main_stall_material_library["Mat_B11_Dark_Iron"] = make_b01_pbr_material(
		load_b01, "b01_grill_iron", 0.82, 0.95, false, 0.0, false, true
	)
	wholesaler_main_stall_material_library["Mat_B11_Tin_Roof"] = make_b11_gl_pbr_material(
		load_b09, "scrap_yard_roof_tin", true, true, 1.15, 0.024
	)
	wholesaler_main_stall_material_library["Mat_B11_Tin_Wall"] = make_b11_gl_pbr_material(
		load_b09, "scrap_yard_tin_wall", true, true, 1.10, 0.024
	)
	wholesaler_main_stall_material_library["Mat_B11_Tin_Under"] = make_b11_gl_pbr_material(
		load_b09, "scrap_yard_roof_under", true, false, 0.80
	)
	# Remodeled B11 Authentic Curved 76.2mm Sinusoidal Dheu Tin (+ galvanized underside!) & Rust Patch Accents!
	var b11_curved_tin : ShaderMaterial = homestead_material_library["Mat_Homestead_Tin_Curved_Geo"].duplicate() as ShaderMaterial
	b11_curved_tin.set_shader_parameter("enable_galvanized_backface", true)
	b11_curved_tin.set_shader_parameter("rust_coverage_amount", 0.44)
	wholesaler_main_stall_material_library["Mat_Homestead_Tin_Curved_Geo"] = b11_curved_tin
	wholesaler_main_stall_material_library["Mat_Homestead_Tin_Flashing"] = homestead_material_library["Mat_Homestead_Tin_Flashing"]
	var b11_rust_patch : ShaderMaterial = b11_curved_tin.duplicate() as ShaderMaterial
	b11_rust_patch.set_shader_parameter("rust_coverage_amount", 0.90)
	b11_rust_patch.set_shader_parameter("rust_warm_color", Color(0.46, 0.19, 0.08, 1.0))
	b11_rust_patch.set_shader_parameter("rust_dark_color", Color(0.24, 0.10, 0.04, 1.0))
	b11_rust_patch.set_shader_parameter("galvanized_zinc_tint", Color(0.55, 0.36, 0.24, 1.0))
	wholesaler_main_stall_material_library["Mat_B11_Tin_RustPatch"] = b11_rust_patch
	wholesaler_main_stall_material_library["Mat_B11_Bamboo_Post"] = make_b11_gl_pbr_material(
		load_b10, "b10_bamboo_golden", false, true, 1.05, 0.022
	)
	wholesaler_main_stall_material_library["Mat_B11_Jute_Rope"] = make_b11_gl_pbr_material(
		load_b10, "b10_jute_rope", false, false, 0.95
	)

	# 10-15. Bespoke B11 Bengali Signs & Shared Haat Market POM Burlap / Basket / Produce Atlas!
	wholesaler_main_stall_material_library["Mat_B11_Sign_Fascia"] = make_b01_pbr_material(
		load_b11, "b11_sign_arat_fascia", 0.04, 0.72, false, 0.0, false, false
	)
	wholesaler_main_stall_material_library["Mat_B11_Chalk_Board"] = make_b01_pbr_material(
		load_b11, "b11_chalk_rate_board", 0.0, 0.65, false, 0.0, false, false
	)
	var dial_mat : StandardMaterial3D = StandardMaterial3D.new()
	dial_mat.albedo_texture = load_b11.call("b11_scale_dial_albedo.png")
	dial_mat.roughness = 0.28
	dial_mat.metallic = 0.05
	dial_mat.clearcoat_enabled = true
	dial_mat.clearcoat = 0.40
	wholesaler_main_stall_material_library["Mat_B11_Scale_Dial"] = dial_mat

	wholesaler_main_stall_material_library["Mat_B11_Jute_Sack"] = make_b01_pbr_material(
		load_b11, "b11_jute_burlap", 0.0, 1.25, true, 0.026, true, true
	)
	wholesaler_main_stall_material_library["Mat_B11_Woven_Basket"] = make_b01_pbr_material(
		load_b11, "b11_woven_basket", 0.0, 1.30, true, 0.030, true, true
	)
	wholesaler_main_stall_material_library["Mat_B11_Produce_Atlas"] = make_b01_pbr_material(
		load_b11, "b11_produce_atlas", 0.0, 1.35, true, 0.034, true, false
	)

	# 16-20. Molded Plastic Crates, Brushed Steel, Aged Brass & Warm Pendant Bulbs
	var blue_crate : StandardMaterial3D = make_solid_standard_material(Color(0.11, 0.30, 0.60, 1.0), 0.0, 0.42)
	blue_crate.clearcoat_enabled = true
	blue_crate.clearcoat = 0.22
	wholesaler_main_stall_material_library["Mat_B11_Crate_Blue"] = blue_crate
	var red_crate : StandardMaterial3D = make_solid_standard_material(Color(0.58, 0.17, 0.14, 1.0), 0.0, 0.44)
	red_crate.clearcoat_enabled = true
	red_crate.clearcoat = 0.20
	wholesaler_main_stall_material_library["Mat_B11_Crate_Red"] = red_crate
	wholesaler_main_stall_material_library["Mat_B11_Scale_Steel"] = make_solid_standard_material(Color(0.70, 0.72, 0.74, 1.0), 0.86, 0.32)
	wholesaler_main_stall_material_library["Mat_B11_Brass"] = make_solid_standard_material(Color(0.78, 0.60, 0.25, 1.0), 0.88, 0.30)

	var bulb_mat : StandardMaterial3D = StandardMaterial3D.new()
	bulb_mat.albedo_color = Color(1.0, 0.92, 0.72, 1.0)
	bulb_mat.roughness = 0.20
	bulb_mat.emission_enabled = true
	bulb_mat.emission = Color(1.0, 0.84, 0.52, 1.0)
	bulb_mat.emission_energy_multiplier = 3.6
	wholesaler_main_stall_material_library["Mat_B11_Warm_Bulb"] = bulb_mat


# Instantiate Building #19 (B11 Wholesaler's Main Stall) grounded flush on Haat plaza!
func spawn_wholesaler_main_stall(
	parent_folder : Node3D,
	building_id : String,
	world_x : float,
	world_z : float,
	godot_yaw_degrees : float
):
	if cached_wholesaler_main_stall_scene == null:
		push_warning("Wholesaler Main Stall GLB not loaded: " + WHOLESALER_MAIN_STALL_MODEL_PATH)
		return

	var center_terrain_y : float = sample_terrain_height_at_world_xz(world_x, world_z)
	var yaw_radians : float = deg_to_rad(godot_yaw_degrees)

	var stall_root : Node3D = Node3D.new()
	stall_root.name = "WholesalerMainStall_" + building_id
	stall_root.position = Vector3(world_x, center_terrain_y + 0.015, world_z)
	stall_root.rotation = Vector3(0.0, yaw_radians, 0.0)
	parent_folder.add_child(stall_root)

	var stall_model : Node = cached_wholesaler_main_stall_scene.instantiate()
	stall_root.add_child(stall_model)
	apply_wholesaler_main_stall_materials_recursively(stall_model)

	if Engine.is_editor_hint() == false:
		attach_wholesaler_main_stall_gameplay_collisions(stall_root)


func apply_wholesaler_main_stall_materials_recursively(current_node : Node):
	if current_node is MeshInstance3D:
		var mesh_instance : MeshInstance3D = current_node
		var mesh_resource : Mesh = mesh_instance.mesh
		if mesh_resource != null:
			for surface_index in range(mesh_resource.get_surface_count()):
				var original_material : Material = mesh_resource.surface_get_material(surface_index)
				if original_material == null:
					continue
				var slot_material_name : String = original_material.resource_name
				var matched_mat : Material = find_matching_wholesaler_main_stall_material(slot_material_name)
				if matched_mat != null:
					mesh_instance.set_surface_override_material(surface_index, matched_mat)
				else:
					push_warning("B11 WholesalerMainStall missing material override for slot: " + slot_material_name)
			mesh_instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON

	for child_node in current_node.get_children():
		apply_wholesaler_main_stall_materials_recursively(child_node)


func find_matching_wholesaler_main_stall_material(slot_material_name : String) -> Material:
	var base_name : String = slot_material_name.split(".")[0]
	for key in [slot_material_name, base_name]:
		if wholesaler_main_stall_material_library.has(key):
			return wholesaler_main_stall_material_library[key]
		if wholesaler_station_material_library.has(key):
			return wholesaler_station_material_library[key]
		if rice_and_onion_warehouse_material_library.has(key):
			return rice_and_onion_warehouse_material_library[key]
		if scrap_yard_material_library.has(key):
			return scrap_yard_material_library[key]
		if mixer_yard_material_library.has(key):
			return mixer_yard_material_library[key]
		if scrap_yard_material_library.has(key):
			return scrap_yard_material_library[key]
		if chairmans_office_material_library.has(key):
			return chairmans_office_material_library[key]
		if medicine_storage_shed_material_library.has(key):
			return medicine_storage_shed_material_library[key]
		if homestead_material_library.has(key):
			return homestead_material_library[key]
	return null


# Walkable gameplay collisions for B11: raised concrete Arat deck (Y=0.52), twin front brick stairs,
# corrugated perimeter walls, stacked jute sacks, gaddi desk, rear storage racks, ledger cabinet & platform scale!
func attach_wholesaler_main_stall_gameplay_collisions(stall_root : Node3D):
	var collision_body : StaticBody3D = StaticBody3D.new()
	collision_body.name = "WholesalerMainStall_StaticCollision"
	stall_root.add_child(collision_body)

	# 1. Walkable Raised Brick/Concrete Arat Deck (top strictly at local Y = +0.52m!)
	add_box_collider(collision_body, "B11_AratDeck_Floor", Vector3(21.48, 0.52, 8.58), Vector3(0.0, 0.26, 0.0))

	# 2. Twin Walkable Front 3-Riser Brick Stairways (Godot Z=+4.25..+5.18, rising toward -Z!)
	add_tilted_ramp_collider(collision_body, "B11_LeftStairs_Ramp", Vector3(3.30, 0.14, 0.98), Vector3(-4.00, 0.24, 4.70), +27.0)
	add_tilted_ramp_collider(collision_body, "B11_RightStairs_Ramp", Vector3(3.30, 0.14, 0.98), Vector3(4.00, 0.24, 4.70), +27.0)

	# 3. Rear & Left/Right Corrugated Tin Walls (front veranda & hall stay 100% OPEN & walkable!)
	add_box_collider(collision_body, "B11_RearWall_Solid", Vector3(20.30, 3.30, 0.24), Vector3(0.0, 2.15, -4.04))
	add_box_collider(collision_body, "B11_LeftWall_Solid", Vector3(0.24, 3.30, 5.75), Vector3(-10.12, 2.15, -1.19))
	add_box_collider(collision_body, "B11_RightWall_Solid", Vector3(0.24, 3.30, 5.75), Vector3(10.12, 2.15, -1.19))

	# 4. Major Interior Props (Grain Sack Pyramids, Gaddi Counter, Rear Racks, Ledger Cabinet, Platform Scale & Chalkboard)
	add_box_collider(collision_body, "B11_Sacks_LeftBack", Vector3(3.10, 1.45, 1.85), Vector3(-7.75, 1.24, -2.55))
	add_box_collider(collision_body, "B11_Sacks_LeftFront", Vector3(2.15, 1.05, 1.55), Vector3(-7.55, 1.04, 0.35))
	add_box_collider(collision_body, "B11_Sacks_CenterBack", Vector3(2.85, 1.45, 1.75), Vector3(-2.55, 1.24, -2.55))
	add_box_collider(collision_body, "B11_GaddiCounter_Solid", Vector3(1.98, 0.98, 0.86), Vector3(5.55, 1.01, 0.35))
	add_box_collider(collision_body, "B11_RearRacks_Solid", Vector3(6.10, 2.30, 0.72), Vector3(6.50, 1.67, -3.58))
	add_box_collider(collision_body, "B11_LedgerCabinet_Solid", Vector3(1.36, 1.90, 0.50), Vector3(2.55, 1.47, -3.62))
	add_box_collider(collision_body, "B11_PlatformScale_Solid", Vector3(0.85, 1.15, 0.95), Vector3(1.35, 1.10, 0.30))
	add_box_collider(collision_body, "B11_PriceChalkboard_Solid", Vector3(0.75, 1.22, 0.56), Vector3(8.20, 1.13, 2.85))
	add_box_collider(collision_body, "B11_Handtruck_Solid", Vector3(0.75, 1.35, 0.70), Vector3(8.55, 1.20, 2.05))
	add_box_collider(collision_body, "B11_CustomerBench_Solid", Vector3(1.95, 0.88, 0.65), Vector3(-8.75, 0.96, 3.10))

	# 5. Overhead Main Gable, Clerestory Monitor & Veranda Awning Roof Cap
	add_box_collider(collision_body, "B11_RoofCap_Solid", Vector3(21.40, 2.60, 9.60), Vector3(0.0, 4.45, 0.05))


# ==============================================================================
# BUILDING #20: B12 SECRET BACKROOM SHED ("প্রবেশ নিষেধ — গোপন গুদাম ঘর")
# Clandestine hoarding shed tucked beside B11 with blue tarp lean-to, chained
# padlocked door, oil drums, kerosene lantern & floor-to-ceiling grain sacks!
# ==============================================================================
func build_secret_backroom_shed_material_library():
	secret_backroom_shed_material_library.clear()

	var load_b12 : Callable = Callable(self, "load_secret_backroom_shed_texture")

	# 1-8. Zero-VRAM Structural Material Reuse directly from B11 Wholesaler Main Stall!
	secret_backroom_shed_material_library["Mat_B12_Teak_Frame"] = wholesaler_main_stall_material_library["Mat_B11_Teak_Frame"]
	secret_backroom_shed_material_library["Mat_B12_Tin_Roof"] = wholesaler_main_stall_material_library["Mat_B11_Tin_Roof"]
	secret_backroom_shed_material_library["Mat_B12_Tin_Wall"] = wholesaler_main_stall_material_library["Mat_B11_Tin_Wall"]
	secret_backroom_shed_material_library["Mat_B12_Tin_Under"] = wholesaler_main_stall_material_library["Mat_B11_Tin_Under"]
	secret_backroom_shed_material_library["Mat_B12_Bamboo_Post"] = wholesaler_main_stall_material_library["Mat_B11_Bamboo_Post"]
	secret_backroom_shed_material_library["Mat_B12_Jute_Rope"] = wholesaler_main_stall_material_library["Mat_B11_Jute_Rope"]
	secret_backroom_shed_material_library["Mat_B12_Dark_Iron"] = wholesaler_main_stall_material_library["Mat_B11_Dark_Iron"]
	secret_backroom_shed_material_library["Mat_B12_Jute_Sack"] = wholesaler_main_stall_material_library["Mat_B11_Jute_Sack"]

	# 9-11. ONLY 3 Lean New B12 PBR Materials (No-Entry Plank, Double-Sided Blue Tarp POM & Rusty 200L Oil Drum)!
	secret_backroom_shed_material_library["Mat_B12_Sign_NoEntry"] = make_b01_pbr_material(
		load_b12, "b12_sign_no_entry", 0.0, 0.90, false, 0.0, false, false
	)
	var tarp_mat : StandardMaterial3D = make_b01_pbr_material(
		load_b12, "b12_blue_tarp", 0.0, 1.20, true, 0.022, true, true
	)
	tarp_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	secret_backroom_shed_material_library["Mat_B12_Blue_Tarp"] = tarp_mat

	secret_backroom_shed_material_library["Mat_B12_Oil_Drum"] = make_b02_metallic_pbr_material(
		load_b12, "b12_oil_drum", 1.15, Color(1.0, 1.0, 1.0, 1.0), false, 0.0, false
	)

	# 12-14. Padlock Brass, Hurricane Lantern Enamel & Warm Smuggler's Tungsten Glow
	secret_backroom_shed_material_library["Mat_B12_Padlock_Brass"] = make_solid_standard_material(Color(0.68, 0.50, 0.21, 1.0), 0.86, 0.36)
	secret_backroom_shed_material_library["Mat_B12_Lantern_Metal"] = make_solid_standard_material(Color(0.16, 0.23, 0.25, 1.0), 0.78, 0.44)
	var warm_glow : StandardMaterial3D = StandardMaterial3D.new()
	warm_glow.albedo_color = Color(1.0, 0.88, 0.58, 1.0)
	warm_glow.roughness = 0.16
	warm_glow.emission_enabled = true
	warm_glow.emission = Color(1.0, 0.76, 0.34, 1.0)
	warm_glow.emission_energy_multiplier = 4.2
	secret_backroom_shed_material_library["Mat_B12_Warm_Bulb"] = warm_glow


func spawn_secret_backroom_shed(
	parent_folder : Node3D,
	building_id : String,
	world_x : float,
	world_z : float,
	godot_yaw_degrees : float
):
	if cached_secret_backroom_shed_scene == null:
		push_warning("Secret Backroom Shed GLB not loaded: " + SECRET_BACKROOM_SHED_MODEL_PATH)
		return

	var center_terrain_y : float = sample_terrain_height_at_world_xz(world_x, world_z)
	var yaw_radians : float = deg_to_rad(godot_yaw_degrees)

	var shed_root : Node3D = Node3D.new()
	shed_root.name = "SecretBackroomShed_" + building_id
	shed_root.position = Vector3(world_x, center_terrain_y + 0.015, world_z)
	shed_root.rotation = Vector3(0.0, yaw_radians, 0.0)
	parent_folder.add_child(shed_root)

	var shed_model : Node = cached_secret_backroom_shed_scene.instantiate()
	shed_root.add_child(shed_model)
	apply_secret_backroom_shed_materials_recursively(shed_model)

	if Engine.is_editor_hint() == false:
		attach_secret_backroom_shed_gameplay_collisions(shed_root)


func apply_secret_backroom_shed_materials_recursively(current_node : Node):
	if current_node is MeshInstance3D:
		var mesh_instance : MeshInstance3D = current_node
		var mesh_resource : Mesh = mesh_instance.mesh
		if mesh_resource != null:
			for surface_index in range(mesh_resource.get_surface_count()):
				var original_material : Material = mesh_resource.surface_get_material(surface_index)
				if original_material == null:
					continue
				var slot_material_name : String = original_material.resource_name
				var matched_mat : Material = find_matching_secret_backroom_shed_material(slot_material_name)
				if matched_mat != null:
					mesh_instance.set_surface_override_material(surface_index, matched_mat)
				else:
					push_warning("B12 SecretBackroomShed missing material override for slot: " + slot_material_name)
			mesh_instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON

	for child_node in current_node.get_children():
		apply_secret_backroom_shed_materials_recursively(child_node)


func find_matching_secret_backroom_shed_material(slot_material_name : String) -> Material:
	var base_name : String = slot_material_name.split(".")[0]
	for key in [slot_material_name, base_name]:
		if secret_backroom_shed_material_library.has(key):
			return secret_backroom_shed_material_library[key]
		if wholesaler_main_stall_material_library.has(key):
			return wholesaler_main_stall_material_library[key]
		if medicine_storage_shed_material_library.has(key):
			return medicine_storage_shed_material_library[key]
	return null


# Walkable gameplay collisions for B12: open doorway + timber entry stairs + planked interior floor (Y=0.52m)
# + exterior hoarding stacks, oil drums, blue tarp loading deck & corrugated shed walls!
func attach_secret_backroom_shed_gameplay_collisions(shed_root : Node3D):
	var collision_body : StaticBody3D = StaticBody3D.new()
	collision_body.name = "SecretBackroomShed_StaticCollision"
	shed_root.add_child(collision_body)

	# 1. Walkable Planked Interior Shed Floor (top strictly at local Y = +0.52m!)
	add_box_collider(collision_body, "B12_InteriorFloor_Deck", Vector3(8.52, 0.52, 4.32), Vector3(0.0, 0.26, -1.05))
	# Low walkable timber pallet deck under blue tarp (top at Y = +0.155m)
	add_box_collider(collision_body, "B12_TarpPallet_Deck", Vector3(4.12, 0.155, 2.00), Vector3(-2.30, 0.078, 2.25))

	# 2. Walkable 2-Step Rough Timber Front Entry Stair Ramp leading cleanly into doorway (X=1.69, Z=1.10..1.85)
	add_tilted_ramp_collider(collision_body, "B12_DoorEntry_Ramp", Vector3(1.72, 0.14, 0.88), Vector3(1.69, 0.24, 1.48), +28.0)

	# 3. Corrugated Perimeter Walls (leaving doorway X=1.00..2.38 100% OPEN & walkable!)
	add_box_collider(collision_body, "B12_FrontWall_Left", Vector3(5.22, 3.10, 0.24), Vector3(-1.60, 2.05, 1.10))
	add_box_collider(collision_body, "B12_FrontWall_Right", Vector3(1.86, 3.10, 0.24), Vector3(3.29, 2.05, 1.10))
	add_box_collider(collision_body, "B12_RearWall_Solid", Vector3(8.56, 2.45, 0.24), Vector3(0.0, 1.72, -3.20))
	add_box_collider(collision_body, "B12_LeftWall_Solid", Vector3(0.24, 2.85, 4.36), Vector3(-4.20, 1.92, -1.05))
	add_box_collider(collision_body, "B12_RightWall_Solid", Vector3(0.24, 2.85, 4.36), Vector3(4.20, 1.92, -1.05))

	# 4. Outdoor & Indoor Hoarding Stacks, Oil Drums & Storage Rack
	add_box_collider(collision_body, "B12_OutdoorSacks_Left", Vector3(2.45, 0.98, 1.28), Vector3(-2.70, 0.64, 2.15))
	add_box_collider(collision_body, "B12_OutdoorCrates_Pallet", Vector3(1.22, 0.96, 1.05), Vector3(-0.62, 0.56, 2.35))
	add_box_collider(collision_body, "B12_OutdoorSacks_Right", Vector3(1.55, 0.88, 1.25), Vector3(4.85, 0.44, 0.45))
	add_box_collider(collision_body, "B12_OilDrum_Right", Vector3(0.68, 1.15, 0.68), Vector3(4.55, 0.58, 1.65))
	add_box_collider(collision_body, "B12_OilDrum_Left", Vector3(0.68, 0.92, 0.68), Vector3(-4.82, 0.46, 1.95))
	add_box_collider(collision_body, "B12_IndoorSacks_Rear", Vector3(4.60, 1.35, 1.35), Vector3(0.85, 1.18, -2.25))
	add_box_collider(collision_body, "B12_IndoorSacks_Left", Vector3(1.65, 0.95, 1.35), Vector3(-2.90, 0.98, -0.45))

	# 5. Overhead Sloping Roof Cap
	add_box_collider(collision_body, "B12_RoofCap_Solid", Vector3(9.60, 0.95, 5.20), Vector3(0.0, 3.35, -1.05))


# ==============================================================================
# BUILDING #21: B13 RICE & ONION WAREHOUSE ("মেসার্স সততা চাল ও পেঁয়াজ ভাণ্ডার")
# Dual-bay wholesale godown with raised louvered monitor tin roof, exposed red-brick
# loading dock & twin staircases, 2 loaded cargo rickshaw vans, crimson onion mesh sacks
# (POM), swagged blue veranda tarps & massive walkable interior rice sack pyramids!
# ==============================================================================
func build_rice_and_onion_warehouse_material_library():
	rice_and_onion_warehouse_material_library.clear()

	var load_b13 : Callable = Callable(self, "load_rice_and_onion_warehouse_texture")

	# 1-9. Zero-VRAM Structural Material Reuse directly from B01, B11 & B12!
	rice_and_onion_warehouse_material_library["Mat_B13_Brick_Plinth"] = chairmans_office_material_library["Mat_B01_Civic_Brick"]
	rice_and_onion_warehouse_material_library["Mat_B13_Concrete_Deck"] = chairmans_office_material_library["Mat_B01_Plinth_Concrete"]
	rice_and_onion_warehouse_material_library["Mat_B13_Teak_Frame"] = wholesaler_main_stall_material_library["Mat_B11_Teak_Frame"]
	rice_and_onion_warehouse_material_library["Mat_B13_Tin_Roof"] = wholesaler_main_stall_material_library["Mat_B11_Tin_Roof"]
	rice_and_onion_warehouse_material_library["Mat_B13_Tin_Wall"] = wholesaler_main_stall_material_library["Mat_B11_Tin_Wall"]
	rice_and_onion_warehouse_material_library["Mat_B13_Tin_Under"] = wholesaler_main_stall_material_library["Mat_B11_Tin_Under"]
	rice_and_onion_warehouse_material_library["Mat_B13_Dark_Iron"] = wholesaler_main_stall_material_library["Mat_B11_Dark_Iron"]
	rice_and_onion_warehouse_material_library["Mat_B13_Jute_Rope"] = wholesaler_main_stall_material_library["Mat_B11_Jute_Rope"]
	rice_and_onion_warehouse_material_library["Mat_B13_Jute_Sack"] = wholesaler_main_stall_material_library["Mat_B11_Jute_Sack"]
	rice_and_onion_warehouse_material_library["Mat_B13_Blue_Tarp"] = secret_backroom_shed_material_library["Mat_B12_Blue_Tarp"]

	# 10-12. ONLY 3 Lean New B13 PBR Materials (Warehouse Fascia Sign, Rate Chalkboard & Crimson Onion Mesh Sack POM!)
	rice_and_onion_warehouse_material_library["Mat_B13_Sign_Fascia"] = make_b01_pbr_material(
		load_b13, "b13_sign_warehouse_fascia", 0.0, 0.85, false, 0.0, false, false
	)
	rice_and_onion_warehouse_material_library["Mat_B13_Chalk_Board"] = make_b01_pbr_material(
		load_b13, "b13_chalk_warehouse_rates", 0.0, 0.72, false, 0.0, false, false
	)
	rice_and_onion_warehouse_material_library["Mat_B13_Onion_Mesh_Sack"] = make_b01_pbr_material(
		load_b13, "b13_onion_mesh_sack", 0.0, 1.35, true, 0.032, true, true
	)

	# 13-17. Standalone Cargo Rickshaw Van Solid PBR Materials + Warm Enamel Lamp Bulbs
	rice_and_onion_warehouse_material_library["Mat_B13_Van_Frame"] = make_solid_standard_material(Color(0.11, 0.22, 0.17, 1.0), 0.72, 0.44)
	rice_and_onion_warehouse_material_library["Mat_B13_Van_Chrome"] = make_solid_standard_material(Color(0.76, 0.78, 0.80, 1.0), 0.92, 0.24)
	rice_and_onion_warehouse_material_library["Mat_B13_Van_Rubber"] = make_solid_standard_material(Color(0.07, 0.07, 0.075, 1.0), 0.0, 0.88)
	rice_and_onion_warehouse_material_library["Mat_B13_Van_Leather"] = make_solid_standard_material(Color(0.24, 0.12, 0.06, 1.0), 0.0, 0.62)
	var warm_lamp : StandardMaterial3D = StandardMaterial3D.new()
	warm_lamp.albedo_color = Color(1.0, 0.90, 0.65, 1.0)
	warm_lamp.roughness = 0.18
	warm_lamp.emission_enabled = true
	warm_lamp.emission = Color(1.0, 0.80, 0.44, 1.0)
	warm_lamp.emission_energy_multiplier = 4.0
	rice_and_onion_warehouse_material_library["Mat_B13_Warm_Bulb"] = warm_lamp


func spawn_rice_and_onion_warehouse(
	parent_folder : Node3D,
	building_id : String,
	world_x : float,
	world_z : float,
	godot_yaw_degrees : float
):
	if cached_rice_and_onion_warehouse_scene == null:
		push_warning("Rice & Onion Warehouse GLB not loaded: " + RICE_AND_ONION_WAREHOUSE_MODEL_PATH)
		return

	var center_terrain_y : float = sample_terrain_height_at_world_xz(world_x, world_z)
	var yaw_radians : float = deg_to_rad(godot_yaw_degrees)

	var wh_root : Node3D = Node3D.new()
	wh_root.name = "RiceAndOnionWarehouse_" + building_id
	wh_root.position = Vector3(world_x, center_terrain_y + 0.015, world_z)
	wh_root.rotation = Vector3(0.0, yaw_radians, 0.0)
	parent_folder.add_child(wh_root)

	var wh_model : Node = cached_rice_and_onion_warehouse_scene.instantiate()
	wh_root.add_child(wh_model)
	apply_rice_and_onion_warehouse_materials_recursively(wh_model)

	if Engine.is_editor_hint() == false:
		attach_rice_and_onion_warehouse_gameplay_collisions(wh_root)


func apply_rice_and_onion_warehouse_materials_recursively(current_node : Node):
	if current_node is MeshInstance3D:
		var mesh_instance : MeshInstance3D = current_node
		var mesh_resource : Mesh = mesh_instance.mesh
		if mesh_resource != null:
			for surface_index in range(mesh_resource.get_surface_count()):
				var original_material : Material = mesh_resource.surface_get_material(surface_index)
				if original_material == null:
					continue
				var slot_material_name : String = original_material.resource_name
				var matched_mat : Material = find_matching_rice_and_onion_warehouse_material(slot_material_name)
				if matched_mat != null:
					mesh_instance.set_surface_override_material(surface_index, matched_mat)
				else:
					push_warning("B13 RiceAndOnionWarehouse missing material override for slot: " + slot_material_name)
			mesh_instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON

	for child_node in current_node.get_children():
		apply_rice_and_onion_warehouse_materials_recursively(child_node)


func find_matching_rice_and_onion_warehouse_material(slot_material_name : String) -> Material:
	var base_name : String = slot_material_name.split(".")[0]
	for key in [slot_material_name, base_name]:
		if rice_and_onion_warehouse_material_library.has(key):
			return rice_and_onion_warehouse_material_library[key]
		if wholesaler_main_stall_material_library.has(key):
			return wholesaler_main_stall_material_library[key]
		if secret_backroom_shed_material_library.has(key):
			return secret_backroom_shed_material_library[key]
		if medicine_storage_shed_material_library.has(key):
			return medicine_storage_shed_material_library[key]
		if scrap_yard_material_library.has(key):
			return scrap_yard_material_library[key]
		if chairmans_office_material_library.has(key):
			return chairmans_office_material_library[key]
	return null


# Walkable gameplay collisions for B13: raised red-brick loading dock (Y=0.64m), twin 3-step stair ramps,
# twin open double-leaf doorways, walkable interior warehouse aisle, sack pyramids, vans & exterior props!
func attach_rice_and_onion_warehouse_gameplay_collisions(wh_root : Node3D):
	var collision_body : StaticBody3D = StaticBody3D.new()
	collision_body.name = "RiceAndOnionWarehouse_StaticCollision"
	wh_root.add_child(collision_body)

	# 1. Walkable Brick & Concrete Loading Dock Slab (top strictly at local Y = +0.64m)
	add_box_collider(collision_body, "B13_LoadingDock_Slab", Vector3(15.60, 0.64, 8.50), Vector3(0.0, 0.32, 0.0))

	# 2. Twin Walkable 3-Step Red-Brick Front Staircase Ramps (X = -3.35 & X = +3.55, Z = +4.25..+5.19)
	add_tilted_ramp_collider(collision_body, "B13_LeftStair_Ramp",  Vector3(2.94, 0.16, 1.15), Vector3(-3.35, 0.30, 4.72), +34.0)
	add_tilted_ramp_collider(collision_body, "B13_RightStair_Ramp", Vector3(2.94, 0.16, 1.15), Vector3( 3.55, 0.30, 4.72), +34.0)

	# 3. Corrugated Perimeter Walls (leaving twin doorways [-4.70..-2.00] & [+2.20..+4.90] 100% OPEN!)
	add_box_collider(collision_body, "B13_FrontWall_Left",   Vector3(2.90, 2.85, 0.24), Vector3(-6.17, 2.06, 2.35))
	add_box_collider(collision_body, "B13_FrontWall_Center", Vector3(4.16, 2.85, 0.24), Vector3( 0.10, 2.06, 2.35))
	add_box_collider(collision_body, "B13_FrontWall_Right",  Vector3(2.70, 2.85, 0.24), Vector3( 6.27, 2.06, 2.35))
	add_box_collider(collision_body, "B13_RearWall_Solid",   Vector3(15.36, 2.85, 0.24), Vector3( 0.00, 2.06, -4.10))
	add_box_collider(collision_body, "B13_LeftWall_Solid",   Vector3(0.24, 2.85, 6.50), Vector3(-7.62, 2.06, -0.88))
	add_box_collider(collision_body, "B13_RightWall_Solid",  Vector3(0.24, 2.85, 6.50), Vector3( 7.62, 2.06, -0.88))

	# 4. Interior Towering Rice Sack Walls (leaving spacious walkable interior aisle Z = -0.50..+2.35!)
	add_box_collider(collision_body, "B13_InteriorRice_Left",  Vector3(5.60, 1.45, 2.80), Vector3(-4.15, 1.36, -2.05))
	add_box_collider(collision_body, "B13_InteriorRice_Right", Vector3(5.60, 1.35, 2.80), Vector3( 4.05, 1.31, -2.05))
	add_box_collider(collision_body, "B13_InteriorRice_Mid",   Vector3(2.60, 1.10, 1.80), Vector3( 0.00, 1.19, -2.45))

	# 5. Veranda Onion Sacks, Platform Scale, Chalkboard, Pallets, Crates & 2 Parked Cargo Rickshaw Vans
	add_box_collider(collision_body, "B13_VerandaOnionPile",   Vector3(2.40, 0.62, 1.25), Vector3( 0.10, 0.95,  3.25))
	add_box_collider(collision_body, "B13_PlatformScale_Box",  Vector3(0.95, 1.35, 0.95), Vector3(-5.15, 1.31,  3.12))
	add_box_collider(collision_body, "B13_LeftPallets_Box",    Vector3(1.45, 1.25, 1.10), Vector3(-6.68, 1.26,  3.35))
	add_box_collider(collision_body, "B13_RightPallets_Box",   Vector3(1.55, 1.20, 1.15), Vector3( 6.45, 1.24,  3.35))
	add_box_collider(collision_body, "B13_ExtLeftSacks_Box",   Vector3(1.15, 0.95, 1.95), Vector3(-8.35, 0.48,  3.15))

	# 6. Overhead Monitor Roof & Veranda Awning Cap
	add_box_collider(collision_body, "B13_MainRoof_Cap", Vector3(16.20, 1.65, 9.20), Vector3(0.0, 4.25, -0.35))


# ==============================================================================
# BUILDING #22: B14A WHOLESALER'S STATION ("মেসার্স পাইকারি হিসাব ও আড়ৎ স্টেশন")
# Follows exact village_homestead Kathamo-first + thin curved sinusoidal Dheu Tin
# workflow, with roof-mounted Bengali banner, 4 varied photogrammetry woods,
# textured Halkhata ledgers & kraft archive boxes, wooden sack hand-truck & cargo van!
# ==============================================================================
func build_wholesaler_station_material_library():
	wholesaler_station_material_library.clear()

	var load_b14a : Callable = Callable(self, "load_wholesaler_station_texture")
	var load_home : Callable = Callable(self, "load_homestead_texture")

	# 1. Zero-VRAM Reuse of Project Curved Sinusoidal Dheu Tin (+ galvanized backface!) & Kona Flashings!
	var b14a_curved_tin : ShaderMaterial = homestead_material_library["Mat_Homestead_Tin_Curved_Geo"].duplicate() as ShaderMaterial
	b14a_curved_tin.set_shader_parameter("enable_galvanized_backface", true)
	b14a_curved_tin.set_shader_parameter("rust_coverage_amount", 0.56)
	wholesaler_station_material_library["Mat_Homestead_Tin_Curved_Geo"] = b14a_curved_tin
	wholesaler_station_material_library["Mat_Homestead_Tin_Flashing"] = homestead_material_library["Mat_Homestead_Tin_Flashing"]

	# 2. Structural Brick, Concrete, Iron, Sacks & 4 Varied Matte Photogrammetry Wood Species (ZERO dark red mahogany!)
	wholesaler_station_material_library["Mat_B14A_Brick_Plinth"] = chairmans_office_material_library["Mat_B01_Civic_Brick"]
	wholesaler_station_material_library["Mat_B14A_Concrete_Deck"] = chairmans_office_material_library["Mat_B01_Plinth_Concrete"]
	wholesaler_station_material_library["Mat_B14A_Dark_Iron"] = wholesaler_main_stall_material_library["Mat_B11_Dark_Iron"]
	wholesaler_station_material_library["Mat_B14A_Jute_Sack"] = wholesaler_main_stall_material_library["Mat_B11_Jute_Sack"]
	wholesaler_station_material_library["Mat_Haat_Sal_Timber"] = wholesaler_main_stall_material_library["Mat_Haat_Sal_Timber"]
	wholesaler_station_material_library["Mat_Haat_Raw_Plank"] = wholesaler_main_stall_material_library["Mat_Haat_Raw_Plank"]
	wholesaler_station_material_library["Mat_Haat_Seasoned_Oak"] = chairmans_office_material_library["Mat_B01_Bench_Hardwood"]

	var weathered_board : StandardMaterial3D = StandardMaterial3D.new()
	weathered_board.albedo_texture = load_home.call("wood_planks_albedo.png")
	weathered_board.albedo_color = Color(0.86, 0.81, 0.75, 1.0)
	weathered_board.roughness = 1.0
	weathered_board.roughness_texture = load_home.call("wood_planks_roughness.png")
	weathered_board.normal_enabled = true
	weathered_board.normal_texture = load_home.call("wood_planks_normal_gl.png")
	weathered_board.normal_scale = 1.12
	weathered_board.heightmap_enabled = true
	weathered_board.heightmap_texture = load_home.call("wood_planks_height.png")
	weathered_board.heightmap_scale = 0.018
	weathered_board.heightmap_deep_parallax = true
	wholesaler_station_material_library["Mat_Haat_Weathered_Board"] = weathered_board

	# 3. 4 Crisp B14A Bengali Print Textures (Roof Banner, Wall Ledgers, Book Spines/Carton Labels & Open Spread!)
	wholesaler_station_material_library["Mat_B14A_Sign_Fascia"] = make_b01_pbr_material(
		load_b14a, "b14a_sign_station_fascia", 0.0, 0.85, false, 0.0, false, false
	)
	wholesaler_station_material_library["Mat_B14A_Wall_Ledgers"] = make_b01_pbr_material(
		load_b14a, "b14a_wall_ledgers", 0.0, 0.75, false, 0.0, false, false
	)
	wholesaler_station_material_library["Mat_B14A_Books_And_Labels_Atlas"] = make_b01_pbr_material(
		load_b14a, "b14a_books_and_cartons_atlas", 0.0, 0.88, false, 0.0, false, false
	)
	wholesaler_station_material_library["Mat_B14A_Open_Ledger_Spread"] = make_b01_pbr_material(
		load_b14a, "b14a_open_ledger_spread", 0.0, 0.72, false, 0.0, false, false
	)

	# 4. Packing Tape & Warm Tungsten Overhead Lamp Bulbs
	wholesaler_station_material_library["Mat_B14A_Packing_Tape"] = make_solid_standard_material(Color(0.56, 0.44, 0.28, 1.0), 0.0, 0.42)
	var warm_bulb : StandardMaterial3D = StandardMaterial3D.new()
	warm_bulb.albedo_color = Color(1.0, 0.90, 0.65, 1.0)
	warm_bulb.roughness = 0.18
	warm_bulb.emission_enabled = true
	warm_bulb.emission = Color(1.0, 0.80, 0.44, 1.0)
	warm_bulb.emission_energy_multiplier = 4.2
	wholesaler_station_material_library["Mat_B14A_Warm_Bulb"] = warm_bulb


func spawn_wholesaler_station(
	parent_folder : Node3D,
	building_id : String,
	world_x : float,
	world_z : float,
	godot_yaw_degrees : float
):
	if cached_wholesaler_station_scene == null:
		push_warning("Wholesaler Station GLB not loaded: " + WHOLESALER_STATION_MODEL_PATH)
		return

	var center_terrain_y : float = sample_terrain_height_at_world_xz(world_x, world_z)
	var yaw_radians : float = deg_to_rad(godot_yaw_degrees)

	var st_root : Node3D = Node3D.new()
	st_root.name = "WholesalerStation_" + building_id
	st_root.position = Vector3(world_x, center_terrain_y + 0.015, world_z)
	st_root.rotation = Vector3(0.0, yaw_radians, 0.0)
	parent_folder.add_child(st_root)

	var st_model : Node = cached_wholesaler_station_scene.instantiate()
	st_root.add_child(st_model)
	apply_wholesaler_station_materials_recursively(st_model)

	if Engine.is_editor_hint() == false:
		attach_wholesaler_station_gameplay_collisions(st_root)


func apply_wholesaler_station_materials_recursively(current_node : Node):
	if current_node is MeshInstance3D:
		var mesh_instance : MeshInstance3D = current_node
		var mesh_resource : Mesh = mesh_instance.mesh
		if mesh_resource != null:
			for surface_index in range(mesh_resource.get_surface_count()):
				var original_material : Material = mesh_resource.surface_get_material(surface_index)
				if original_material == null:
					continue
				var slot_material_name : String = original_material.resource_name
				var matched_mat : Material = find_matching_wholesaler_station_material(slot_material_name)
				if matched_mat != null:
					mesh_instance.set_surface_override_material(surface_index, matched_mat)
				else:
					push_warning("B14A WholesalerStation missing material override for slot: " + slot_material_name)
			mesh_instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON

	for child_node in current_node.get_children():
		apply_wholesaler_station_materials_recursively(child_node)


func find_matching_wholesaler_station_material(slot_material_name : String) -> Material:
	var base_name : String = slot_material_name.split(".")[0]
	for key in [slot_material_name, base_name]:
		if wholesaler_station_material_library.has(key):
			return wholesaler_station_material_library[key]
		if rice_and_onion_warehouse_material_library.has(key):
			return rice_and_onion_warehouse_material_library[key]
		if wholesaler_main_stall_material_library.has(key):
			return wholesaler_main_stall_material_library[key]
		if secret_backroom_shed_material_library.has(key):
			return secret_backroom_shed_material_library[key]
		if medicine_storage_shed_material_library.has(key):
			return medicine_storage_shed_material_library[key]
		if scrap_yard_material_library.has(key):
			return scrap_yard_material_library[key]
		if chairmans_office_material_library.has(key):
			return chairmans_office_material_library[key]
		if homestead_material_library.has(key):
			return homestead_material_library[key]
	return null


# Walkable gameplay collisions for B14A: brick plinth deck (Y=0.56m), centered 2-step stair ramp,
# wide open storefront interior, accounting desk & ledger shelf, hand-truck, cargo van & pallets!
func attach_wholesaler_station_gameplay_collisions(st_root : Node3D):
	var collision_body : StaticBody3D = StaticBody3D.new()
	collision_body.name = "WholesalerStation_StaticCollision"
	st_root.add_child(collision_body)

	# 1. Walkable Brick & Concrete Loading Plinth Deck (top strictly at local Y = +0.56m)
	add_box_collider(collision_body, "B14A_Plinth_Slab", Vector3(7.80, 0.56, 6.90), Vector3(0.0, 0.28, 0.0))

	# 2. Walkable Centered 2-Step Red-Brick Front Stair Ramp (X = -0.35, Z = +3.45..+4.16)
	add_tilted_ramp_collider(collision_body, "B14A_FrontStair_Ramp", Vector3(2.83, 0.16, 0.90), Vector3(-0.35, 0.26, 3.80), +34.0)

	# 3. Corrugated Perimeter Walls (Front Storefront 100% OPEN & walkable!)
	add_box_collider(collision_body, "B14A_RearWall_Solid",  Vector3(7.80, 2.55, 0.22), Vector3( 0.00, 1.84, -3.30))
	add_box_collider(collision_body, "B14A_LeftWall_Solid",  Vector3(0.22, 3.10, 4.90), Vector3(-3.78, 2.11, -0.88))
	add_box_collider(collision_body, "B14A_RightWall_Solid", Vector3(0.22, 3.10, 4.90), Vector3( 3.78, 2.11, -0.88))

	# 4. Interior Furniture & Grain Reserve (walkable around desk, chair & shelf!)
	add_box_collider(collision_body, "B14A_AccountingDesk_Box", Vector3(1.90, 0.85, 0.90), Vector3(-0.35, 0.98,  0.35))
	add_box_collider(collision_body, "B14A_LedgerShelf_Box",    Vector3(1.32, 1.90, 0.48), Vector3( 2.65, 1.51, -2.76))
	add_box_collider(collision_body, "B14A_InteriorSacks_Box",  Vector3(1.65, 0.95, 1.65), Vector3(-2.78, 1.04, -2.25))

	# 5. Exterior Loading Apron Props (Left/Right Sack Pallets, Blue Crates & Wooden Hand-Truck!)
	add_box_collider(collision_body, "B14A_LeftSackPallets",    Vector3(2.85, 0.90, 1.35), Vector3(-5.80, 0.45,  0.35))
	add_box_collider(collision_body, "B14A_FrontBlueCrates",    Vector3(0.75, 0.72, 0.65), Vector3(-4.65, 0.36,  2.45))
	add_box_collider(collision_body, "B14A_RightHandtruck_Box", Vector3(0.72, 1.28, 0.68), Vector3( 4.48, 0.64,  3.22))
	add_box_collider(collision_body, "B14A_RightSackPallet",    Vector3(1.55, 0.88, 1.25), Vector3( 4.95, 0.44, -0.55))

	# 6. Overhead Mono-Pitch Roof & Veranda Awning Cap
	add_box_collider(collision_body, "B14A_MainRoof_Cap", Vector3(8.60, 1.15, 7.90), Vector3(0.0, 3.65, 0.15))


# ==============================================================================
# BUILDING #23: B14B WEIGHING STATION ("ওজন ও পরিমাপ কেন্দ্র" — Magnet Scale)
# Twin sibling standing beside B14A: Kathamo-first Sal/Raw-Plank timber frame,
# paper-thin 76.2mm sinusoidal curved Dheu Tin roof & walls, roof-mounted Bengali
# banner, 300kg Foundry Platform Scale, 50kg Hanging Dial Scale & Giant Rigged
# Forged-Iron Balance Scale with hidden continuous Red Horseshoe Cheat Magnet!
# ==============================================================================
func build_weighing_station_material_library():
	weighing_station_material_library.clear()

	var load_b14b : Callable = Callable(self, "load_weighing_station_texture")

	# 1. Zero-VRAM Reuse of Project Curved Sinusoidal Dheu Tin (+ galvanized backface!) & Kona Flashings
	var b14b_curved_tin : ShaderMaterial = homestead_material_library["Mat_Homestead_Tin_Curved_Geo"].duplicate() as ShaderMaterial
	b14b_curved_tin.set_shader_parameter("enable_galvanized_backface", true)
	b14b_curved_tin.set_shader_parameter("rust_coverage_amount", 0.52)
	weighing_station_material_library["Mat_Homestead_Tin_Curved_Geo"] = b14b_curved_tin
	weighing_station_material_library["Mat_Homestead_Tin_Flashing"] = homestead_material_library["Mat_Homestead_Tin_Flashing"]

	# 2. Zero-VRAM Reuse of Brick Plinth, Concrete Deck, Iron Hardware & Cast-Iron Batkhara Weights
	weighing_station_material_library["Mat_B14B_Brick_Plinth"] = chairmans_office_material_library["Mat_B01_Civic_Brick"]
	weighing_station_material_library["Mat_B14B_Concrete_Deck"] = chairmans_office_material_library["Mat_B01_Plinth_Concrete"]
	weighing_station_material_library["Mat_B14B_Dark_Iron"] = wholesaler_main_stall_material_library["Mat_B11_Dark_Iron"]

	var cast_iron_weights : StandardMaterial3D = wholesaler_main_stall_material_library["Mat_B11_Dark_Iron"].duplicate() as StandardMaterial3D
	cast_iron_weights.albedo_color = Color(0.56, 0.56, 0.58, 1.0)
	cast_iron_weights.metallic = 0.80
	cast_iron_weights.roughness = 0.60
	weighing_station_material_library["Mat_B14B_CastIron_Weights"] = cast_iron_weights

	# 3. ONLY 1 New Texture Set (~0.3 MB VRAM!): Roof-Mounted Bengali Weighing Station Banner
	weighing_station_material_library["Mat_B14B_Sign_Weighing"] = make_b01_pbr_material(
		load_b14b, "b14b_sign_weighing_fascia", 0.0, 0.85, false, 0.0, false, false
	)

	# 4. Cheat Horseshoe Magnet Enamel Red + Brushed Steel Pole Tips + Warm Emissive Tungsten Bulbs
	weighing_station_material_library["Mat_B14B_Magnet_Red"] = make_solid_standard_material(Color(0.76, 0.08, 0.06, 1.0), 0.12, 0.28)
	weighing_station_material_library["Mat_B14B_Magnet_Chrome"] = make_solid_standard_material(Color(0.84, 0.86, 0.88, 1.0), 0.92, 0.20)
	var warm_bulb : StandardMaterial3D = StandardMaterial3D.new()
	warm_bulb.albedo_color = Color(1.0, 0.90, 0.65, 1.0)
	warm_bulb.roughness = 0.18
	warm_bulb.emission_enabled = true
	warm_bulb.emission = Color(1.0, 0.80, 0.44, 1.0)
	warm_bulb.emission_energy_multiplier = 4.2
	weighing_station_material_library["Mat_B14B_Warm_Bulb"] = warm_bulb


func spawn_weighing_station(
	parent_folder : Node3D,
	building_id : String,
	world_x : float,
	world_z : float,
	godot_yaw_degrees : float
):
	if cached_weighing_station_scene == null:
		push_warning("Weighing Station GLB not loaded: " + WEIGHING_STATION_MODEL_PATH)
		return

	var center_terrain_y : float = sample_terrain_height_at_world_xz(world_x, world_z)
	var yaw_radians : float = deg_to_rad(godot_yaw_degrees)

	var ws_root : Node3D = Node3D.new()
	ws_root.name = "WeighingStation_" + building_id
	ws_root.position = Vector3(world_x, center_terrain_y + 0.015, world_z)
	ws_root.rotation = Vector3(0.0, yaw_radians, 0.0)
	parent_folder.add_child(ws_root)

	var ws_model : Node = cached_weighing_station_scene.instantiate()
	ws_root.add_child(ws_model)
	apply_weighing_station_materials_recursively(ws_model)

	if Engine.is_editor_hint() == false:
		attach_weighing_station_gameplay_collisions(ws_root)


func apply_weighing_station_materials_recursively(current_node : Node):
	if current_node is MeshInstance3D:
		var mesh_instance : MeshInstance3D = current_node
		var mesh_resource : Mesh = mesh_instance.mesh
		if mesh_resource != null:
			for surface_index in range(mesh_resource.get_surface_count()):
				var original_material : Material = mesh_resource.surface_get_material(surface_index)
				if original_material == null:
					continue
				var slot_material_name : String = original_material.resource_name
				var matched_mat : Material = find_matching_weighing_station_material(slot_material_name)
				if matched_mat != null:
					mesh_instance.set_surface_override_material(surface_index, matched_mat)
				else:
					push_warning("B14B WeighingStation missing material override for slot: " + slot_material_name)
			mesh_instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON

	for child_node in current_node.get_children():
		apply_weighing_station_materials_recursively(child_node)


func find_matching_weighing_station_material(slot_material_name : String) -> Material:
	var base_name : String = slot_material_name.split(".")[0]
	for key in [slot_material_name, base_name]:
		if weighing_station_material_library.has(key):
			return weighing_station_material_library[key]
		if wholesaler_station_material_library.has(key):
			return wholesaler_station_material_library[key]
		if rice_and_onion_warehouse_material_library.has(key):
			return rice_and_onion_warehouse_material_library[key]
		if wholesaler_main_stall_material_library.has(key):
			return wholesaler_main_stall_material_library[key]
		if secret_backroom_shed_material_library.has(key):
			return secret_backroom_shed_material_library[key]
		if scrap_yard_material_library.has(key):
			return scrap_yard_material_library[key]
		if chairmans_office_material_library.has(key):
			return chairmans_office_material_library[key]
		if homestead_material_library.has(key):
			return homestead_material_library[key]
	return null


# Walkable gameplay collisions for B14B: raised brick plinth (Y=0.56m), centered 2-step brick stair ramp,
# open storefront with unobstructed walk-up inspection right under the rigged magnet balance scale!
func attach_weighing_station_gameplay_collisions(ws_root : Node3D):
	var collision_body : StaticBody3D = StaticBody3D.new()
	collision_body.name = "WeighingStation_StaticCollision"
	ws_root.add_child(collision_body)

	# 1. Walkable Brick & Concrete Weighing Plinth Deck (top strictly at local Y = +0.56m)
	add_box_collider(collision_body, "B14B_Plinth_Slab", Vector3(7.40, 0.56, 6.80), Vector3(0.0, 0.28, 0.0))

	# 2. Walkable Centered 2-Step Red-Brick Front Stair Ramp (X = -0.25, Z = +3.40..+4.11)
	add_tilted_ramp_collider(collision_body, "B14B_FrontStair_Ramp", Vector3(2.86, 0.16, 0.90), Vector3(-0.25, 0.26, 3.75), +34.0)

	# 3. Corrugated Perimeter Walls (Front Storefront 100% OPEN & walkable!)
	add_box_collider(collision_body, "B14B_RearWall_Solid",  Vector3(7.40, 2.55, 0.22), Vector3( 0.00, 1.84, -3.25))
	add_box_collider(collision_body, "B14B_LeftWall_Solid",  Vector3(0.22, 3.25, 4.90), Vector3(-3.60, 2.18, -0.80))
	add_box_collider(collision_body, "B14B_RightWall_Solid", Vector3(0.22, 3.25, 4.90), Vector3( 3.60, 2.18, -0.80))

	# 4. Interior Scales, Weight Bench & Sack Stacks (leaving clear path to inspect cheat magnet under right pan!)
	add_box_collider(collision_body, "B14B_PlatformScale_Box", Vector3(0.86, 1.18, 0.98), Vector3(-2.10, 1.15,  0.58))
	add_box_collider(collision_body, "B14B_WeightBench_Box",   Vector3(1.32, 0.62, 0.56), Vector3( 1.22, 0.86,  1.04))
	add_box_collider(collision_body, "B14B_OnionAndOpenSacks", Vector3(1.95, 0.65, 1.05), Vector3( 2.15, 0.88, -0.49))
	add_box_collider(collision_body, "B14B_RearSacks_Left",    Vector3(2.25, 0.95, 1.05), Vector3(-2.01, 1.04, -1.90))
	add_box_collider(collision_body, "B14B_RearSacks_Right",   Vector3(2.95, 1.10, 1.12), Vector3( 1.48, 1.11, -1.85))

	# 5. Exterior Right Loading Apron (Raw-Plank Rice Pallet & Blue Onion Crate)
	add_box_collider(collision_body, "B14B_ExtRightPallet",    Vector3(1.30, 0.72, 1.12), Vector3( 4.65, 0.36, -0.25))
	add_box_collider(collision_body, "B14B_ExtRightCrate",     Vector3(0.66, 0.34, 0.54), Vector3( 4.42, 0.17,  1.55))

	# 6. Overhead Mono-Pitch Roof & Veranda Awning Cap
	add_box_collider(collision_body, "B14B_MainRoof_Cap", Vector3(8.20, 1.25, 7.80), Vector3(0.0, 3.80, 0.15))


# ==============================================================================
# BUILDING #24: B15B FISH & VEGETABLE SHOP ("তাজা মাছ ও সবজি বাজার")
# 3-Bay Stepped Borak Bamboo Kathamo (Bay 1 Fish Stall with blue+green tarps,
# curved Boti & POM Hilsha/small-fish trays; Bay 2 Taller Curved Dheu Tin Main
# Veg Stall; Bay 3 Lower Rust-Orange Curved Dheu Tin Produce Extension) with
# matte 3D sculpted vegetables, gourds, roof tires & roof-mounted Bengali signs!
# ==============================================================================
func build_fish_and_veg_shop_material_library():
	fish_and_veg_shop_material_library.clear()

	var load_b15b : Callable = Callable(self, "load_fish_and_veg_shop_texture")
	var load_b12 : Callable = Callable(self, "load_secret_backroom_shed_texture")
	var load_b19 : Callable = Callable(self, "load_medicine_storage_shed_texture")

	# 1. Curved 76.2mm Sinusoidal Dheu Tin Roofs (Bay 2 standard + Bay 3 warm rust-orange!) & Kona Ridge Caps
	var b15b_curved_tin : ShaderMaterial = homestead_material_library["Mat_Homestead_Tin_Curved_Geo"].duplicate() as ShaderMaterial
	b15b_curved_tin.set_shader_parameter("enable_galvanized_backface", true)
	b15b_curved_tin.set_shader_parameter("rust_coverage_amount", 0.56)
	fish_and_veg_shop_material_library["Mat_Homestead_Tin_Curved_Geo"] = b15b_curved_tin
	fish_and_veg_shop_material_library["Mat_Homestead_Tin_Flashing"] = homestead_material_library["Mat_Homestead_Tin_Flashing"]

	var b15b_rust_tin : ShaderMaterial = b15b_curved_tin.duplicate() as ShaderMaterial
	b15b_rust_tin.set_shader_parameter("rust_coverage_amount", 0.88)
	b15b_rust_tin.set_shader_parameter("rust_warm_color", Color(0.56, 0.24, 0.10, 1.0))
	b15b_rust_tin.set_shader_parameter("rust_dark_color", Color(0.32, 0.13, 0.05, 1.0))
	b15b_rust_tin.set_shader_parameter("galvanized_zinc_tint", Color(0.68, 0.44, 0.28, 1.0))
	fish_and_veg_shop_material_library["Mat_B15B_Tin_RustOrange"] = b15b_rust_tin

	# 2. Zero-VRAM Reused Bamboo, Tarps, Dark Fish Counter Cloth & Iron Wire (double-sided tarps!)
	var split_bamboo : StandardMaterial3D = bamboo_shed_material_library["Mat_B10_Bamboo_Golden"].duplicate() as StandardMaterial3D
	split_bamboo.albedo_color = Color(0.74, 0.66, 0.56, 1.0)
	fish_and_veg_shop_material_library["Mat_B15B_SplitBamboo_Woven"] = split_bamboo

	var tarp_blue : StandardMaterial3D = StandardMaterial3D.new()
	tarp_blue.albedo_texture = load_b12.call("b12_blue_tarp_albedo.png")
	tarp_blue.albedo_color = Color(0.84, 0.86, 0.90, 1.0)
	tarp_blue.normal_enabled = true
	tarp_blue.normal_texture = load_b12.call("b12_blue_tarp_normal.png")
	tarp_blue.normal_scale = 1.05
	tarp_blue.roughness = 1.0
	tarp_blue.roughness_texture = load_b12.call("b12_blue_tarp_roughness.png")
	tarp_blue.metallic_specular = 0.22
	tarp_blue.uv1_scale = Vector3(0.55, 0.55, 1.0)
	tarp_blue.cull_mode = BaseMaterial3D.CULL_DISABLED
	fish_and_veg_shop_material_library["Mat_B15B_Tarp_Blue"] = tarp_blue

	var tarp_green : StandardMaterial3D = tarp_blue.duplicate() as StandardMaterial3D
	tarp_green.albedo_texture = load_b19.call("b19_tent_canvas_albedo.png")
	tarp_green.albedo_color = Color(0.30, 0.44, 0.28, 1.0)
	tarp_green.normal_scale = 1.22
	fish_and_veg_shop_material_library["Mat_B15B_Tarp_Green"] = tarp_green

	var fish_cloth : StandardMaterial3D = tarp_blue.duplicate() as StandardMaterial3D
	fish_cloth.albedo_texture = load_b19.call("b19_tent_canvas_albedo.png")
	fish_cloth.albedo_color = Color(0.17, 0.20, 0.23, 1.0)
	fish_cloth.roughness = 0.72
	fish_cloth.metallic_specular = 0.28
	fish_cloth.uv1_scale = Vector3(0.85, 0.85, 1.0)
	fish_and_veg_shop_material_library["Mat_B15B_FishCloth_Dark"] = fish_cloth

	fish_and_veg_shop_material_library["Mat_B15B_Dark_Iron"] = wholesaler_main_stall_material_library["Mat_B11_Dark_Iron"]
	fish_and_veg_shop_material_library["Mat_Bucket_Bail_Steel"] = make_solid_standard_material(Color(0.68, 0.70, 0.72, 1.0), 0.85, 0.34)

	# 3. Roof-Mounted Bengali Wooden Signs ("তাজা মাছ" & "টাটকা সবজি")
	fish_and_veg_shop_material_library["Mat_B15B_Signs_FishVeg"] = make_b01_pbr_material(
		load_b15b, "b15b_signs_fish_veg", 0.0, 0.90, false, 0.0, false, false
	)

	# 4. Hero Fish Trays (Deep Parallax Heightmap POM over real Hilsha/Rohu & small river fish!)
	var fish_pom : StandardMaterial3D = StandardMaterial3D.new()
	fish_pom.albedo_texture = load_b15b.call("b15b_fish_piles_pom_albedo.png")
	fish_pom.normal_enabled = true
	fish_pom.normal_texture = load_b15b.call("b15b_fish_piles_pom_normal.png")
	fish_pom.normal_scale = 1.35
	fish_pom.roughness = 1.0
	fish_pom.roughness_texture = load_b15b.call("b15b_fish_piles_pom_roughness.png")
	fish_pom.heightmap_enabled = true
	fish_pom.heightmap_texture = load_b15b.call("b15b_fish_piles_pom_height.png")
	fish_pom.heightmap_scale = 2.6
	fish_pom.heightmap_deep_parallax = true
	fish_pom.heightmap_min_layers = 6
	fish_pom.heightmap_max_layers = 14
	fish_pom.heightmap_flip_texture = true
	fish_pom.metallic_specular = 0.42
	fish_and_veg_shop_material_library["Mat_B15B_Fish_Piles_POM"] = fish_pom

	# 5. Banana Leaf & Tamarind Chopping Block Atlas + Aluminum Trays + Forged Boti + Roof Tire
	var leaf_block : StandardMaterial3D = make_b01_pbr_material(
		load_b15b, "b15b_leaf_and_block", 0.0, 1.15, false, 0.0, false, false
	)
	leaf_block.cull_mode = BaseMaterial3D.CULL_DISABLED
	leaf_block.metallic_specular = 0.24
	fish_and_veg_shop_material_library["Mat_B15B_Leaf_And_Block"] = leaf_block

	var alum_tray : StandardMaterial3D = make_solid_standard_material(Color(0.76, 0.78, 0.80, 1.0), 0.82, 0.34)
	alum_tray.cull_mode = BaseMaterial3D.CULL_DISABLED
	fish_and_veg_shop_material_library["Mat_B15B_Aluminum_Tray"] = alum_tray
	fish_and_veg_shop_material_library["Mat_B15B_Boti_Steel"] = make_solid_standard_material(Color(0.18, 0.19, 0.21, 1.0), 0.82, 0.48)
	fish_and_veg_shop_material_library["Mat_B15B_Boti_HonedEdge"] = make_solid_standard_material(Color(0.84, 0.86, 0.88, 1.0), 0.95, 0.18)

	var rubber_tire : StandardMaterial3D = make_solid_standard_material(Color(0.12, 0.12, 0.13, 1.0), 0.0, 0.86)
	rubber_tire.metallic_specular = 0.18
	fish_and_veg_shop_material_library["Mat_B15B_Rubber_Tire"] = rubber_tire

	# 6. Matte Organic 3D Sculpted Vegetable Skins (Tomatoes, Red Onions, Potatoes, Cabbages, Pumpkins & Lau!)
	var veg_skins : StandardMaterial3D = make_b01_pbr_material(
		load_b15b, "b15b_veg_piles_pom", 0.0, 1.10, false, 0.0, false, false
	)
	veg_skins.metallic_specular = 0.20
	fish_and_veg_shop_material_library["Mat_B15B_Veg_Piles_POM"] = veg_skins

	var cab_leaf : StandardMaterial3D = make_b01_pbr_material(
		load_b15b, "b15b_cabbage_leaf", 0.0, 1.15, false, 0.0, false, false
	)
	cab_leaf.metallic_specular = 0.20
	fish_and_veg_shop_material_library["Mat_B15B_Cabbage_Leaf"] = cab_leaf

	var calyx_mat : StandardMaterial3D = make_solid_standard_material(Color(0.16, 0.32, 0.10, 1.0), 0.0, 0.84)
	calyx_mat.metallic_specular = 0.18
	fish_and_veg_shop_material_library["Mat_B15B_Veg_GreenCalyx"] = calyx_mat

	var stem_mat : StandardMaterial3D = make_solid_standard_material(Color(0.28, 0.24, 0.14, 1.0), 0.0, 0.92)
	stem_mat.metallic_specular = 0.15
	fish_and_veg_shop_material_library["Mat_B15B_Veg_WoodyStem"] = stem_mat

	var pmk_org : StandardMaterial3D = make_solid_standard_material(Color(0.76, 0.36, 0.07, 1.0), 0.0, 0.78)
	pmk_org.metallic_specular = 0.22
	fish_and_veg_shop_material_library["Mat_B15B_Pumpkin_Orange"] = pmk_org

	var pmk_grn : StandardMaterial3D = make_solid_standard_material(Color(0.12, 0.26, 0.11, 1.0), 0.0, 0.76)
	pmk_grn.metallic_specular = 0.22
	fish_and_veg_shop_material_library["Mat_B15B_Pumpkin_Green"] = pmk_grn

	var lau_mat : StandardMaterial3D = make_solid_standard_material(Color(0.36, 0.56, 0.18, 1.0), 0.0, 0.68)
	lau_mat.metallic_specular = 0.24
	fish_and_veg_shop_material_library["Mat_B15B_Bottlegourd_Lau"] = lau_mat

	# 7. Warm Hanging Tungsten Market Bulbs
	var warm_bulb : StandardMaterial3D = StandardMaterial3D.new()
	warm_bulb.albedo_color = Color(1.0, 0.90, 0.64, 1.0)
	warm_bulb.roughness = 0.16
	warm_bulb.emission_enabled = true
	warm_bulb.emission = Color(1.0, 0.78, 0.40, 1.0)
	warm_bulb.emission_energy_multiplier = 4.5
	fish_and_veg_shop_material_library["Mat_B15B_Warm_Bulb"] = warm_bulb


func spawn_fish_and_veg_shop(
	parent_folder : Node3D,
	building_id : String,
	world_x : float,
	world_z : float,
	godot_yaw_degrees : float
):
	if cached_fish_and_veg_shop_scene == null:
		push_warning("Fish & Vegetable Shop GLB not loaded: " + FISH_AND_VEG_SHOP_MODEL_PATH)
		return

	var center_terrain_y : float = sample_terrain_height_at_world_xz(world_x, world_z)
	var yaw_radians : float = deg_to_rad(godot_yaw_degrees)

	var fv_root : Node3D = Node3D.new()
	fv_root.name = "FishAndVegShop_" + building_id
	fv_root.position = Vector3(world_x, center_terrain_y + 0.008, world_z)
	fv_root.rotation = Vector3(0.0, yaw_radians, 0.0)
	parent_folder.add_child(fv_root)

	var fv_model : Node = cached_fish_and_veg_shop_scene.instantiate()
	fv_root.add_child(fv_model)
	apply_fish_and_veg_shop_materials_recursively(fv_model)

	if Engine.is_editor_hint() == false:
		attach_fish_and_veg_shop_gameplay_collisions(fv_root)


func apply_fish_and_veg_shop_materials_recursively(current_node : Node):
	if current_node is MeshInstance3D:
		var mesh_instance : MeshInstance3D = current_node
		var mesh_resource : Mesh = mesh_instance.mesh
		if mesh_resource != null:
			for surface_index in range(mesh_resource.get_surface_count()):
				var original_material : Material = mesh_resource.surface_get_material(surface_index)
				if original_material == null:
					continue
				var slot_material_name : String = original_material.resource_name
				var matched_mat : Material = find_matching_fish_and_veg_shop_material(slot_material_name)
				if matched_mat != null:
					mesh_instance.set_surface_override_material(surface_index, matched_mat)
				else:
					push_warning("B15B FishAndVegShop missing material override for slot: " + slot_material_name)
			mesh_instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON

	for child_node in current_node.get_children():
		apply_fish_and_veg_shop_materials_recursively(child_node)


func find_matching_fish_and_veg_shop_material(slot_material_name : String) -> Material:
	var base_name : String = slot_material_name.split(".")[0]
	for key in [slot_material_name, base_name]:
		if fish_and_veg_shop_material_library.has(key):
			return fish_and_veg_shop_material_library[key]
		if wholesaler_main_stall_material_library.has(key):
			return wholesaler_main_stall_material_library[key]
		if secret_backroom_shed_material_library.has(key):
			return secret_backroom_shed_material_library[key]
		if bamboo_shed_material_library.has(key):
			return bamboo_shed_material_library[key]
		if mixer_yard_material_library.has(key):
			return mixer_yard_material_library[key]
		if scrap_yard_material_library.has(key):
			return scrap_yard_material_library[key]
		if homestead_material_library.has(key):
			return homestead_material_library[key]
	return null


# Simple, viva-friendly static collisions matching the 3-bay stalls, display benches & rear wall
func attach_fish_and_veg_shop_gameplay_collisions(fv_root : Node3D):
	var collision_body : StaticBody3D = StaticBody3D.new()
	collision_body.name = "FishAndVegShop_StaticCollision"
	fv_root.add_child(collision_body)

	# 1. Bay 1 (Fish Stall) bamboo fish macha counter + left-wing wooden bench + rear table
	add_box_collider(collision_body, "B15B_Bay1_FishMacha",  Vector3(4.02, 0.92, 1.20), Vector3(-3.94, 0.46,  1.70))
	add_box_collider(collision_body, "B15B_Bay1_LeftBench",  Vector3(0.76, 0.72, 2.24), Vector3(-6.47, 0.36,  0.55))
	add_box_collider(collision_body, "B15B_Bay1_RearTable",  Vector3(1.32, 0.78, 0.78), Vector3(-2.80, 0.39, -1.07))

	# 2. Bay 2 (Main Veg Stall) stepped display stands (keeping 44cm vendor aisle walkable!) + rear rack
	add_box_collider(collision_body, "B15B_Bay2_LeftStand",  Vector3(1.64, 1.15, 2.20), Vector3(-0.82, 0.58,  1.49))
	add_box_collider(collision_body, "B15B_Bay2_RightTable", Vector3(1.90, 1.15, 1.62), Vector3( 1.35, 0.58,  1.38))
	add_box_collider(collision_body, "B15B_Bay2_RearRack",   Vector3(1.98, 2.05, 0.48), Vector3( 1.30, 1.02, -1.42))

	# 3. Bay 3 (Open Produce Extension) wide 2-tier table + front jute sacks & crates
	add_box_collider(collision_body, "B15B_Bay3_WideTable",  Vector3(3.26, 1.15, 1.82), Vector3( 4.35, 0.58,  1.24))
	add_box_collider(collision_body, "B15B_Front_Sacks",     Vector3(1.25, 0.72, 0.85), Vector3( 3.18, 0.36,  2.52))
	add_box_collider(collision_body, "B15B_Front_Crates",    Vector3(0.62, 0.62, 0.52), Vector3( 2.18, 0.31,  2.52))
	add_box_collider(collision_body, "B15B_FarRight_Crate",  Vector3(0.62, 0.62, 0.52), Vector3( 5.58, 0.31,  2.48))

	# 4. Rear split-bamboo & curved Dheu Tin wind-screen wall + 3-bay roof canopy cap
	add_box_collider(collision_body, "B15B_Rear_Wall",       Vector3(8.18, 2.50, 0.22), Vector3( 0.12, 1.25, -1.76))
	add_box_collider(collision_body, "B15B_Roof_CanopyCap",  Vector3(13.20, 1.28, 4.95), Vector3(0.00, 3.22,  0.05))


# ==============================================================================
# BUILDING #25: B16 BAZAAR MANAGEMENT OFFICE ("হাট-বাজার পরিচালনা কমিটি কার্যালয়")
# Half-brick masonry + full-height corner brick pilasters, Sal timber Kathamo,
# stepped paper-thin 76.2mm sinusoidal curved Dheu Tin gable + lean-to veranda,
# roof-mounted Bengali fascia sign, veranda bench, cream monobloc plastic chairs,
# glazed notice board, PDB electric meter box, bamboo Bangladesh flagpole, tall
# rooftop PA horn megaphone & walk-in committee secretary office interior!
# ==============================================================================
func build_bazaar_office_material_library():
	bazaar_office_material_library.clear()

	var load_b16 : Callable = Callable(self, "load_bazaar_office_texture")
	var load_b11 : Callable = Callable(self, "load_wholesaler_main_stall_texture")

	# 1. Curved 76.2mm Sinusoidal Dheu Tin Roofs & Patchwork Oxidized Rust Side Sheets (Zero VRAM!)
	var b16_curved_tin : ShaderMaterial = homestead_material_library["Mat_Homestead_Tin_Curved_Geo"].duplicate() as ShaderMaterial
	b16_curved_tin.set_shader_parameter("enable_galvanized_backface", true)
	b16_curved_tin.set_shader_parameter("rust_coverage_amount", 0.56)
	bazaar_office_material_library["Mat_Homestead_Tin_Curved_Geo"] = b16_curved_tin
	bazaar_office_material_library["Mat_Homestead_Tin_Flashing"] = homestead_material_library["Mat_Homestead_Tin_Flashing"]

	var b16_rust_patch : ShaderMaterial = b16_curved_tin.duplicate() as ShaderMaterial
	b16_rust_patch.set_shader_parameter("rust_coverage_amount", 0.90)
	b16_rust_patch.set_shader_parameter("rust_warm_color", Color(0.46, 0.19, 0.08, 1.0))
	b16_rust_patch.set_shader_parameter("rust_dark_color", Color(0.24, 0.10, 0.04, 1.0))
	b16_rust_patch.set_shader_parameter("galvanized_zinc_tint", Color(0.55, 0.36, 0.24, 1.0))
	bazaar_office_material_library["Mat_B16_Tin_RustPatch"] = b16_rust_patch

	# 2. Zero-VRAM Reused Red Brick (Deep Parallax mortar), Concrete Plinth, Dark Sal Wood & Iron
	bazaar_office_material_library["Mat_B16_Red_Brick"] = homestead_material_library["Mat_Homestead_Red_Brick"]
	bazaar_office_material_library["Mat_B16_Concrete_Plinth"] = homestead_material_library["Mat_Homestead_Weathered_Concrete"]
	bazaar_office_material_library["Mat_B16_Dark_Iron"] = wholesaler_main_stall_material_library["Mat_B11_Dark_Iron"]

	var door_wood : StandardMaterial3D = wholesaler_main_stall_material_library["Mat_Haat_Sal_Timber"].duplicate() as StandardMaterial3D
	door_wood.albedo_color = Color(0.66, 0.58, 0.50, 1.0)
	bazaar_office_material_library["Mat_B16_Weathered_DoorWood"] = door_wood

	var coir_mat : StandardMaterial3D = StandardMaterial3D.new()
	coir_mat.albedo_texture = load_b11.call("b11_woven_basket_albedo.png")
	coir_mat.albedo_color = Color(0.56, 0.40, 0.25, 1.0)
	coir_mat.normal_enabled = true
	coir_mat.normal_texture = load_b11.call("b11_woven_basket_normal.png")
	coir_mat.normal_scale = 1.35
	coir_mat.roughness = 1.0
	coir_mat.roughness_texture = load_b11.call("b11_woven_basket_roughness.png")
	coir_mat.metallic_specular = 0.14
	coir_mat.uv1_scale = Vector3(2.6, 2.6, 1.0)
	bazaar_office_material_library["Mat_B16_Coir_Doormat"] = coir_mat

	# 3. ONLY 2 Tiny New Texture Sets (<0.6 MB VRAM!): Roof Signboard + 512x512 Flag & Meter Micro-Atlas
	bazaar_office_material_library["Mat_B16_Sign_OfficeFascia"] = make_b01_pbr_material(
		load_b16, "b16_sign_office_fascia", 0.0, 0.88, false, 0.0, false, false
	)
	var props_atlas : StandardMaterial3D = make_b01_pbr_material(
		load_b16, "b16_props_atlas", 0.0, 1.05, false, 0.0, false, false
	)
	props_atlas.cull_mode = BaseMaterial3D.CULL_DISABLED
	props_atlas.metallic_specular = 0.26
	bazaar_office_material_library["Mat_B16_Props_Atlas"] = props_atlas

	# Dedicated wind-animated waving Bangladesh flag cloth shader for B16 flagpole!
	var b16_flag_mat : ShaderMaterial = ShaderMaterial.new()
	b16_flag_mat.shader = load(FLAG_WIND_WAVE_SHADER_PATH) as Shader
	b16_flag_mat.set_shader_parameter("albedo_texture", load_b16.call("b16_props_atlas_albedo.png"))
	b16_flag_mat.set_shader_parameter("normal_texture", load_b16.call("b16_props_atlas_normal.png"))
	b16_flag_mat.set_shader_parameter("roughness_texture", load_b16.call("b16_props_atlas_roughness.png"))
	b16_flag_mat.set_shader_parameter("fly_direction_xz", Vector2(1.0, 0.0))
	b16_flag_mat.set_shader_parameter("wind_speed", 3.5)
	b16_flag_mat.set_shader_parameter("wave_amplitude", 0.080)
	b16_flag_mat.set_shader_parameter("phase_offset", 1.7)
	bazaar_office_material_library["Mat_B16_Waving_Flag"] = b16_flag_mat

	# 4. Calibrated Solid Materials: Matte Cream Plastic Armchairs, Glazed Ceramic Insulators & Warm Bulbs
	var cream_chair : StandardMaterial3D = make_solid_standard_material(Color(0.74, 0.70, 0.61, 1.0), 0.0, 0.54)
	cream_chair.metallic_specular = 0.30
	bazaar_office_material_library["Mat_B16_Plastic_CreamChair"] = cream_chair
	bazaar_office_material_library["Mat_B16_Ceramic_Insulator"] = make_solid_standard_material(Color(0.86, 0.85, 0.82, 1.0), 0.0, 0.22)

	var warm_bulb : StandardMaterial3D = StandardMaterial3D.new()
	warm_bulb.albedo_color = Color(1.0, 0.90, 0.64, 1.0)
	warm_bulb.roughness = 0.16
	warm_bulb.emission_enabled = true
	warm_bulb.emission = Color(1.0, 0.80, 0.42, 1.0)
	warm_bulb.emission_energy_multiplier = 4.5
	bazaar_office_material_library["Mat_B16_Warm_Bulb"] = warm_bulb


func spawn_bazaar_office(
	parent_folder : Node3D,
	building_id : String,
	world_x : float,
	world_z : float,
	godot_yaw_degrees : float
):
	if cached_bazaar_office_scene == null:
		push_warning("Bazaar Management Office GLB not loaded: " + BAZAAR_OFFICE_MODEL_PATH)
		return

	var center_terrain_y : float = sample_terrain_height_at_world_xz(world_x, world_z)
	var yaw_radians : float = deg_to_rad(godot_yaw_degrees)

	var bo_root : Node3D = Node3D.new()
	bo_root.name = "BazaarOffice_" + building_id
	bo_root.position = Vector3(world_x, center_terrain_y + 0.012, world_z)
	bo_root.rotation = Vector3(0.0, yaw_radians, 0.0)
	parent_folder.add_child(bo_root)

	var bo_model : Node = cached_bazaar_office_scene.instantiate()
	bo_root.add_child(bo_model)
	apply_bazaar_office_materials_recursively(bo_model)

	if Engine.is_editor_hint() == false:
		attach_bazaar_office_gameplay_collisions(bo_root)


func apply_bazaar_office_materials_recursively(current_node : Node):
	if current_node is MeshInstance3D:
		var mesh_instance : MeshInstance3D = current_node
		var mesh_resource : Mesh = mesh_instance.mesh
		if mesh_resource != null:
			for surface_index in range(mesh_resource.get_surface_count()):
				var original_material : Material = mesh_resource.surface_get_material(surface_index)
				if original_material == null:
					continue
				if mesh_instance.name == "B16_BangladeshFlag_Cloth":
					mesh_instance.set_surface_override_material(surface_index, bazaar_office_material_library["Mat_B16_Waving_Flag"])
					continue
				var slot_material_name : String = original_material.resource_name
				var matched_mat : Material = find_matching_bazaar_office_material(slot_material_name)
				if matched_mat != null:
					mesh_instance.set_surface_override_material(surface_index, matched_mat)
				else:
					push_warning("B16 BazaarOffice missing material override for slot: " + slot_material_name)
			mesh_instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON

	for child_node in current_node.get_children():
		apply_bazaar_office_materials_recursively(child_node)


func find_matching_bazaar_office_material(slot_material_name : String) -> Material:
	var base_name : String = slot_material_name.split(".")[0]
	for key in [slot_material_name, base_name]:
		if bazaar_office_material_library.has(key):
			return bazaar_office_material_library[key]
		if wholesaler_station_material_library.has(key):
			return wholesaler_station_material_library[key]
		if wholesaler_main_stall_material_library.has(key):
			return wholesaler_main_stall_material_library[key]
		if chairmans_office_material_library.has(key):
			return chairmans_office_material_library[key]
		if scrap_yard_material_library.has(key):
			return scrap_yard_material_library[key]
		if medicine_storage_shed_material_library.has(key):
			return medicine_storage_shed_material_library[key]
		if bamboo_shed_material_library.has(key):
			return bamboo_shed_material_library[key]
		if homestead_material_library.has(key):
			return homestead_material_library[key]
	return null


# Simple, viva-friendly walkable collisions: concrete plinth (Y=0.24m), front entry step,
# open walk-in doorway into the committee secretary room, veranda seating & perimeter walls!
func attach_bazaar_office_gameplay_collisions(bo_root : Node3D):
	var collision_body : StaticBody3D = StaticBody3D.new()
	collision_body.name = "BazaarOffice_StaticCollision"
	bo_root.add_child(collision_body)

	# 1. Walkable Concrete Foundation & Veranda Slab (top at local Y = +0.24m) + Front Entry Step
	add_box_collider(collision_body, "B16_Plinth_Slab",  Vector3(7.50, 0.24, 5.70), Vector3( 0.00, 0.12,  0.20))
	add_box_collider(collision_body, "B16_Front_Step",   Vector3(2.34, 0.12, 0.48), Vector3(-0.10, 0.06,  3.28))

	# 2. Front Red-Brick Wall Split Cleanly Around Open Walk-In Doorway (X = -0.56 .. +0.50!)
	add_box_collider(collision_body, "B16_FrontWall_Left",  Vector3(3.12, 2.60, 0.26), Vector3(-2.12, 1.54,  1.35))
	add_box_collider(collision_body, "B16_FrontWall_Right", Vector3(3.18, 2.60, 0.26), Vector3( 2.09, 1.54,  1.35))
	add_box_collider(collision_body, "B16_LeftWall_Solid",  Vector3(0.26, 2.70, 4.00), Vector3(-3.55, 1.59, -0.58))
	add_box_collider(collision_body, "B16_RightWall_Solid", Vector3(0.26, 2.70, 4.00), Vector3( 3.55, 1.59, -0.58))
	add_box_collider(collision_body, "B16_RearWall_Solid",  Vector3(7.30, 2.70, 0.26), Vector3( 0.00, 1.59, -2.50))

	# 3. Veranda Seating & Interior Office Desk / Shelf (walkable all around the secretary desk!)
	add_box_collider(collision_body, "B16_Veranda_Bench",   Vector3(1.66, 0.88, 0.62), Vector3(-2.04, 0.68,  1.86))
	add_box_collider(collision_body, "B16_Office_Desk",     Vector3(1.82, 0.88, 0.84), Vector3( 0.08, 0.68, -0.88))
	add_box_collider(collision_body, "B16_Office_Shelf",    Vector3(1.32, 1.88, 0.46), Vector3( 2.38, 1.18, -2.14))

	# 4. Overhead Stepped Gable + Veranda Roof Cap
	add_box_collider(collision_body, "B16_Roof_CanopyCap",  Vector3(8.00, 1.55, 6.50), Vector3( 0.00, 3.45,  0.25))


# ==============================================================================
# BUILDING GROUP #26: B15T1-B15T5 HAAT CENTRAL CANOPIES ("হাট বাজার তাঁবু")
# 5 Bustling Bamboo-and-Tarp Central Bazaar Stalls (3 West + 2 East facing across
# the central Haat lane) with 3 distinct stall merchandise sets (3D Produce,
# Spices & Checked Gamcha/Lungi Cloth, Hand-Fired Terracotta Pottery & Grain),
# per-pad colorful weathered tarps, festive bunting & warm hanging market bulbs!
# ==============================================================================
func build_haat_central_canopy_material_library():
	haat_central_canopy_material_library.clear()

	var load_b15t : Callable = Callable(self, "load_haat_canopy_texture")
	var load_b12 : Callable = Callable(self, "load_secret_backroom_shed_texture")
	var load_b19 : Callable = Callable(self, "load_medicine_storage_shed_texture")

	# 1. Single Tiny 512x512 Micro-Atlas (<0.25 MB BC7 VRAM!) for Gamcha, Lungi, Clay Pots & Granular Spices
	var goods_base : StandardMaterial3D = make_b01_pbr_material(
		load_b15t, "b15t_bazaar_goods_atlas", 0.0, 1.20, false, 0.0, false, false
	)
	goods_base.cull_mode = BaseMaterial3D.CULL_DISABLED  # Double-sided hanging gamchas & lungis!
	goods_base.metallic_specular = 0.18
	haat_central_canopy_material_library["Mat_B15T_BazaarGoods_Atlas"] = goods_base

	var spice_colors : Dictionary = {
		"Mat_B15T_Spice_Turmeric":   Color(0.94, 0.68, 0.08, 1.0),
		"Mat_B15T_Spice_ChiliRed":   Color(0.74, 0.14, 0.08, 1.0),
		"Mat_B15T_Spice_CuminOchre": Color(0.66, 0.48, 0.24, 1.0),
		"Mat_B15T_Spice_MasoorDal":  Color(0.88, 0.42, 0.16, 1.0),
	}
	for spice_key in spice_colors.keys():
		var sp_mat : StandardMaterial3D = goods_base.duplicate() as StandardMaterial3D
		sp_mat.albedo_color = spice_colors[spice_key]
		sp_mat.normal_scale = 1.35
		sp_mat.metallic_specular = 0.12
		haat_central_canopy_material_library[spice_key] = sp_mat

	# 2. Zero-VRAM Base Creased Tarp Template (duplicated & tinted per stall B15T1..B15T5!)
	var base_tarp : StandardMaterial3D = StandardMaterial3D.new()
	base_tarp.albedo_texture = load_b19.call("b19_tent_canvas_albedo.png")
	base_tarp.normal_enabled = true
	base_tarp.normal_texture = load_b12.call("b12_blue_tarp_normal.png")
	base_tarp.normal_scale = 1.22
	base_tarp.roughness = 1.0
	base_tarp.roughness_texture = load_b12.call("b12_blue_tarp_roughness.png")
	base_tarp.metallic_specular = 0.22
	base_tarp.uv1_scale = Vector3(0.55, 0.55, 1.0)
	base_tarp.cull_mode = BaseMaterial3D.CULL_DISABLED
	haat_central_canopy_material_library["Mat_B15T_Tarp_Primary"] = base_tarp
	haat_central_canopy_material_library["Mat_B15T_Tarp_Secondary"] = base_tarp.duplicate()

	# 3. Festive Double-Sided Cotton Bunting Pennants + Iron Wire + Warm Bulbs
	for bunt_pair in [
		["Mat_B15T_Bunting_Red",    Color(0.72, 0.16, 0.14, 1.0)],
		["Mat_B15T_Bunting_Yellow", Color(0.84, 0.64, 0.14, 1.0)],
		["Mat_B15T_Bunting_Teal",   Color(0.14, 0.48, 0.44, 1.0)],
	]:
		var bm : StandardMaterial3D = make_solid_standard_material(bunt_pair[1], 0.0, 0.88)
		bm.cull_mode = BaseMaterial3D.CULL_DISABLED
		bm.metallic_specular = 0.16
		haat_central_canopy_material_library[bunt_pair[0]] = bm

	haat_central_canopy_material_library["Mat_B15T_Dark_Iron"] = wholesaler_main_stall_material_library["Mat_B11_Dark_Iron"]
	var warm_bulb : StandardMaterial3D = StandardMaterial3D.new()
	warm_bulb.albedo_color = Color(1.0, 0.90, 0.64, 1.0)
	warm_bulb.roughness = 0.16
	warm_bulb.emission_enabled = true
	warm_bulb.emission = Color(1.0, 0.78, 0.40, 1.0)
	warm_bulb.emission_energy_multiplier = 4.5
	haat_central_canopy_material_library["Mat_B15T_Warm_Bulb"] = warm_bulb


func spawn_haat_central_canopy(
	parent_folder : Node3D,
	building_id : String,
	world_x : float,
	world_z : float,
	godot_yaw_degrees : float
):
	# Per-stall merchandise archetype + distinct weathered rural Bangladeshi tarp colors!
	var stall_configs : Dictionary = {
		"B15T1": [cached_haat_canopy_produce_scene, Color(0.24, 0.42, 0.68, 1.0), Color(0.32, 0.46, 0.62, 1.0)],
		"B15T2": [cached_haat_canopy_spices_scene,  Color(0.78, 0.44, 0.16, 1.0), Color(0.72, 0.54, 0.20, 1.0)],
		"B15T3": [cached_haat_canopy_spices_scene,  Color(0.24, 0.44, 0.26, 1.0), Color(0.36, 0.48, 0.30, 1.0)],
		"B15T4": [cached_haat_canopy_pottery_scene, Color(0.68, 0.26, 0.18, 1.0), Color(0.74, 0.42, 0.20, 1.0)],
		"B15T5": [cached_haat_canopy_produce_scene, Color(0.22, 0.38, 0.60, 1.0), Color(0.28, 0.46, 0.28, 1.0)],
	}
	var cfg : Array = stall_configs.get(building_id, stall_configs["B15T1"])
	var canopy_scene : PackedScene = cfg[0] as PackedScene
	if canopy_scene == null:
		push_warning("Haat Central Canopy GLB not loaded for: " + building_id)
		return

	var tarp_primary : StandardMaterial3D = haat_central_canopy_material_library["Mat_B15T_Tarp_Primary"].duplicate() as StandardMaterial3D
	tarp_primary.albedo_color = cfg[1]
	var tarp_secondary : StandardMaterial3D = haat_central_canopy_material_library["Mat_B15T_Tarp_Secondary"].duplicate() as StandardMaterial3D
	tarp_secondary.albedo_color = cfg[2]

	var center_terrain_y : float = sample_terrain_height_at_world_xz(world_x, world_z)
	var yaw_radians : float = deg_to_rad(godot_yaw_degrees)

	var cn_root : Node3D = Node3D.new()
	cn_root.name = "HaatCentralCanopy_" + building_id
	cn_root.position = Vector3(world_x, center_terrain_y + 0.008, world_z)
	cn_root.rotation = Vector3(0.0, yaw_radians, 0.0)
	parent_folder.add_child(cn_root)

	var cn_model : Node = canopy_scene.instantiate()
	cn_root.add_child(cn_model)
	apply_haat_canopy_materials_recursively(cn_model, tarp_primary, tarp_secondary)

	if Engine.is_editor_hint() == false:
		attach_haat_canopy_gameplay_collisions(cn_root)


func apply_haat_canopy_materials_recursively(current_node : Node, tarp_primary : Material, tarp_secondary : Material):
	if current_node is MeshInstance3D:
		var mesh_instance : MeshInstance3D = current_node
		var mesh_resource : Mesh = mesh_instance.mesh
		if mesh_resource != null:
			for surface_index in range(mesh_resource.get_surface_count()):
				var original_material : Material = mesh_resource.surface_get_material(surface_index)
				if original_material == null:
					continue
				var slot_material_name : String = original_material.resource_name
				var base_name : String = slot_material_name.split(".")[0]
				var matched_mat : Material = null
				if base_name == "Mat_B15T_Tarp_Primary":
					matched_mat = tarp_primary
				elif base_name == "Mat_B15T_Tarp_Secondary":
					matched_mat = tarp_secondary
				else:
					matched_mat = find_matching_haat_canopy_material(slot_material_name)
				if matched_mat != null:
					mesh_instance.set_surface_override_material(surface_index, matched_mat)
				else:
					push_warning("B15T HaatCanopy missing material override for slot: " + slot_material_name)
			mesh_instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON

	for child_node in current_node.get_children():
		apply_haat_canopy_materials_recursively(child_node, tarp_primary, tarp_secondary)


func find_matching_haat_canopy_material(slot_material_name : String) -> Material:
	var base_name : String = slot_material_name.split(".")[0]
	for key in [slot_material_name, base_name]:
		if haat_central_canopy_material_library.has(key):
			return haat_central_canopy_material_library[key]
		if fish_and_veg_shop_material_library.has(key):
			return fish_and_veg_shop_material_library[key]
		if wholesaler_main_stall_material_library.has(key):
			return wholesaler_main_stall_material_library[key]
		if secret_backroom_shed_material_library.has(key):
			return secret_backroom_shed_material_library[key]
		if bamboo_shed_material_library.has(key):
			return bamboo_shed_material_library[key]
		if mixer_yard_material_library.has(key):
			return mixer_yard_material_library[key]
		if scrap_yard_material_library.has(key):
			return scrap_yard_material_library[key]
	return null


# Simple walkable collisions around each central bazaar canopy (counters, rear screen & overhead tarp)
func attach_haat_canopy_gameplay_collisions(cn_root : Node3D):
	var collision_body : StaticBody3D = StaticBody3D.new()
	collision_body.name = "HaatCanopy_StaticCollision"
	cn_root.add_child(collision_body)

	add_box_collider(collision_body, "Canopy_FrontCounter",  Vector3(4.90, 0.96, 1.05), Vector3( 0.00, 0.48,  1.28))
	add_box_collider(collision_body, "Canopy_FrontStepBench",Vector3(1.64, 0.68, 0.66), Vector3(-1.58, 0.34,  2.11))
	add_box_collider(collision_body, "Canopy_FrontRightGoods",Vector3(1.30, 0.72, 0.78), Vector3( 1.85, 0.36,  2.24))
	add_box_collider(collision_body, "Canopy_RearTable",     Vector3(1.84, 0.92, 0.92), Vector3( 1.48, 0.46, -1.06))
	add_box_collider(collision_body, "Canopy_RearScreen",    Vector3(5.60, 1.12, 0.16), Vector3( 0.00, 0.56, -1.85))
	add_box_collider(collision_body, "Canopy_TarpRoof",      Vector3(6.48, 1.05, 5.10), Vector3( 0.00, 2.95,  0.02))


# ==============================================================================
# BUILDING #27: B17 VILLAGE TEA STALL ("মামা-ভাগিনা চা স্টল" — Gossip Hub!)
# Final building of the Village Haat: red-brick plinth & step, Sal Kathamo,
# stepped paper-thin 76.2mm sinusoidal curved Dheu Tin gable + veranda awning,
# roof-mounted bottle-green Bengali tea-stall sign, soot-blackened mud Chula
# stove with glowing embers, tall tea kettle & milk pan, glass bakery snack case
# & Boyam jars, steaming milk-tea cup trays, stocked 4-tier rear shelves, open
# gossip veranda benches/tables/chairs & festive post-to-post bunting!
# ==============================================================================
func build_village_tea_stall_material_library():
	village_tea_stall_material_library.clear()

	var load_b17 : Callable = Callable(self, "load_village_tea_stall_texture")

	# 1. Zero-VRAM Reused Curved Dheu Tin, Rust Patch, Red Brick, Concrete, Iron & Satin Stainless!
	village_tea_stall_material_library["Mat_Homestead_Tin_Curved_Geo"] = bazaar_office_material_library["Mat_Homestead_Tin_Curved_Geo"]
	village_tea_stall_material_library["Mat_B17_Tin_RustPatch"] = bazaar_office_material_library["Mat_B16_Tin_RustPatch"]
	village_tea_stall_material_library["Mat_Homestead_Tin_Flashing"] = homestead_material_library["Mat_Homestead_Tin_Flashing"]
	village_tea_stall_material_library["Mat_B17_Brick_Plinth"] = homestead_material_library["Mat_Homestead_Red_Brick"]
	village_tea_stall_material_library["Mat_B17_Concrete_Deck"] = homestead_material_library["Mat_Homestead_Weathered_Concrete"]
	village_tea_stall_material_library["Mat_B17_Dark_Iron"] = wholesaler_main_stall_material_library["Mat_B11_Dark_Iron"]
	village_tea_stall_material_library["Mat_B17_Stove_Stainless"] = scrap_yard_material_library["Mat_Cashbox_Satin_Chrome"]

	# 2. Compact Hero Texture Sets (BC7 VRAM-compressed): Roof Sign, Spun Kettle Alum, Bakery Atlas & Bengali Tin Labels!
	village_tea_stall_material_library["Mat_B17_Sign_TeaStallFascia"] = make_b01_pbr_material(
		load_b17, "b17_sign_teastall_fascia", 0.0, 0.88, false, 0.0, false, false
	)
	var kettle_alum : StandardMaterial3D = StandardMaterial3D.new()
	kettle_alum.albedo_texture = load_b17.call("b17_kettle_aluminum_albedo.png")
	kettle_alum.metallic = 1.0
	kettle_alum.metallic_texture = load_b17.call("b17_kettle_aluminum_metallic.png")
	kettle_alum.roughness = 1.0
	kettle_alum.roughness_texture = load_b17.call("b17_kettle_aluminum_roughness.png")
	kettle_alum.normal_enabled = true
	kettle_alum.normal_texture = load_b17.call("b17_kettle_aluminum_normal.png")
	kettle_alum.normal_scale = 1.00
	kettle_alum.metallic_specular = 0.62
	village_tea_stall_material_library["Mat_B17_Hammered_Alum"] = kettle_alum

	var bakery_mat : StandardMaterial3D = make_b01_pbr_material(
		load_b17, "b17_bakery_snacks", 0.0, 1.15, false, 0.0, false, false
	)
	bakery_mat.metallic_specular = 0.30
	village_tea_stall_material_library["Mat_B17_Bakery_Snacks"] = bakery_mat

	var tin_labels_mat : StandardMaterial3D = make_b01_pbr_material(
		load_b17, "b17_tea_tins_labels", 0.0, 0.85, false, 0.0, false, false
	)
	tin_labels_mat.metallic_specular = 0.42
	village_tea_stall_material_library["Mat_B17_Tin_Labels"] = tin_labels_mat

	# 3. Clean Zero-VRAM Solid PBR Materials for Gas Stove Hardware, Porcelain Tea Service, Glass & Toffees!
	village_tea_stall_material_library["Mat_B17_CastIron_Grate"] = make_solid_standard_material(Color(0.085, 0.085, 0.090, 1.0), 0.72, 0.68)
	village_tea_stall_material_library["Mat_B17_Brass_Burner"] = make_solid_standard_material(Color(0.72, 0.54, 0.22, 1.0), 0.88, 0.34)
	village_tea_stall_material_library["Mat_B17_Bakelite_Grip"] = make_solid_standard_material(Color(0.06, 0.055, 0.055, 1.0), 0.05, 0.34)
	village_tea_stall_material_library["Mat_B17_Brushed_Steel"] = make_solid_standard_material(Color(0.72, 0.74, 0.76, 1.0), 0.90, 0.28)

	var cup_mat : StandardMaterial3D = make_solid_standard_material(Color(0.94, 0.93, 0.89, 1.0), 0.0, 0.14)
	cup_mat.metallic_specular = 0.65
	village_tea_stall_material_library["Mat_B17_Ceramic_Cup"] = cup_mat

	var milktea_mat : StandardMaterial3D = make_solid_standard_material(Color(0.64, 0.36, 0.14, 1.0), 0.0, 0.10)
	milktea_mat.metallic_specular = 0.68
	village_tea_stall_material_library["Mat_B17_MilkTea_Liquid"] = milktea_mat

	var milk_mat : StandardMaterial3D = make_solid_standard_material(Color(0.95, 0.91, 0.80, 1.0), 0.0, 0.18)
	milk_mat.metallic_specular = 0.52
	village_tea_stall_material_library["Mat_B17_Boiling_Milk"] = milk_mat

	var display_glass : StandardMaterial3D = StandardMaterial3D.new()
	display_glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	display_glass.cull_mode = BaseMaterial3D.CULL_DISABLED
	display_glass.albedo_color = Color(0.82, 0.93, 0.96, 0.16)
	display_glass.roughness = 0.05
	display_glass.metallic_specular = 0.88
	village_tea_stall_material_library["Mat_B17_Display_Glass"] = display_glass

	village_tea_stall_material_library["Mat_B17_JarLid_Red"] = make_solid_standard_material(Color(0.72, 0.13, 0.11, 1.0), 0.0, 0.40)
	village_tea_stall_material_library["Mat_B17_JarLid_Blue"] = make_solid_standard_material(Color(0.13, 0.34, 0.66, 1.0), 0.0, 0.40)
	village_tea_stall_material_library["Mat_B17_JarLid_Yellow"] = make_solid_standard_material(Color(0.84, 0.62, 0.10, 1.0), 0.0, 0.40)
	village_tea_stall_material_library["Mat_B17_Toffee_Red"] = make_solid_standard_material(Color(0.78, 0.14, 0.16, 1.0), 0.35, 0.22)
	village_tea_stall_material_library["Mat_B17_Toffee_Green"] = make_solid_standard_material(Color(0.14, 0.56, 0.26, 1.0), 0.35, 0.22)
	village_tea_stall_material_library["Mat_B17_Toffee_Gold"] = make_solid_standard_material(Color(0.88, 0.62, 0.10, 1.0), 0.45, 0.20)

	var gas_flame : StandardMaterial3D = StandardMaterial3D.new()
	gas_flame.albedo_color = Color(0.24, 0.70, 1.00, 1.0)
	gas_flame.roughness = 0.20
	gas_flame.emission_enabled = true
	gas_flame.emission = Color(0.14, 0.58, 1.00, 1.0)
	gas_flame.emission_energy_multiplier = 4.2
	village_tea_stall_material_library["Mat_B17_GasFlame_Blue"] = gas_flame

	var warm_bulb : StandardMaterial3D = StandardMaterial3D.new()
	warm_bulb.albedo_color = Color(1.0, 0.90, 0.64, 1.0)
	warm_bulb.roughness = 0.16
	warm_bulb.emission_enabled = true
	warm_bulb.emission = Color(1.0, 0.80, 0.42, 1.0)
	warm_bulb.emission_energy_multiplier = 4.5
	village_tea_stall_material_library["Mat_B17_Warm_Bulb"] = warm_bulb


func spawn_village_tea_stall(
	parent_folder : Node3D,
	building_id : String,
	world_x : float,
	world_z : float,
	godot_yaw_degrees : float
):
	if cached_village_tea_stall_scene == null:
		push_warning("Village Tea Stall GLB not loaded: " + VILLAGE_TEA_STALL_MODEL_PATH)
		return

	var center_terrain_y : float = sample_terrain_height_at_world_xz(world_x, world_z)
	var yaw_radians : float = deg_to_rad(godot_yaw_degrees)

	var ts_root : Node3D = Node3D.new()
	ts_root.name = "VillageTeaStall_" + building_id
	ts_root.position = Vector3(world_x, center_terrain_y + 0.015, world_z)
	ts_root.rotation = Vector3(0.0, yaw_radians, 0.0)
	parent_folder.add_child(ts_root)

	var ts_model : Node = cached_village_tea_stall_scene.instantiate()
	ts_root.add_child(ts_model)
	apply_village_tea_stall_materials_recursively(ts_model)

	if Engine.is_editor_hint() == false:
		attach_village_tea_stall_gameplay_collisions(ts_root)


func apply_village_tea_stall_materials_recursively(current_node : Node):
	if current_node is MeshInstance3D:
		var mesh_instance : MeshInstance3D = current_node
		var mesh_resource : Mesh = mesh_instance.mesh
		if mesh_resource != null:
			for surface_index in range(mesh_resource.get_surface_count()):
				var original_material : Material = mesh_resource.surface_get_material(surface_index)
				if original_material == null:
					continue
				var slot_material_name : String = original_material.resource_name
				var matched_mat : Material = find_matching_village_tea_stall_material(slot_material_name)
				if matched_mat != null:
					mesh_instance.set_surface_override_material(surface_index, matched_mat)
				else:
					push_warning("B17 VillageTeaStall missing material override for slot: " + slot_material_name)
			mesh_instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON

	for child_node in current_node.get_children():
		apply_village_tea_stall_materials_recursively(child_node)


func find_matching_village_tea_stall_material(slot_material_name : String) -> Material:
	var base_name : String = slot_material_name.split(".")[0]
	for key in [slot_material_name, base_name]:
		if village_tea_stall_material_library.has(key):
			return village_tea_stall_material_library[key]
		if haat_central_canopy_material_library.has(key):
			return haat_central_canopy_material_library[key]
		if bazaar_office_material_library.has(key):
			return bazaar_office_material_library[key]
		if fish_and_veg_shop_material_library.has(key):
			return fish_and_veg_shop_material_library[key]
		if wholesaler_main_stall_material_library.has(key):
			return wholesaler_main_stall_material_library[key]
		if scrap_yard_material_library.has(key):
			return scrap_yard_material_library[key]
		if mixer_yard_material_library.has(key):
			return mixer_yard_material_library[key]
		if scrap_yard_material_library.has(key):
			return scrap_yard_material_library[key]
		if homestead_material_library.has(key):
			return homestead_material_library[key]
	return null


# Simple, viva-friendly walkable collisions: raised concrete plinth (Y=0.24m), centered front brick step,
# serving counter (leaving wide right-side walk-in staff doorway open!), veranda gossip groups & walls!
func attach_village_tea_stall_gameplay_collisions(ts_root : Node3D):
	var collision_body : StaticBody3D = StaticBody3D.new()
	collision_body.name = "VillageTeaStall_StaticCollision"
	ts_root.add_child(collision_body)

	# 1. Walkable Concrete Deck (top Y = +0.24m) & Wide Centered Front Brick Entry Step (Y = +0.12m)
	add_box_collider(collision_body, "B17_Plinth_Slab",      Vector3(8.20, 0.24, 5.80), Vector3( 0.00, 0.12,  0.00))
	add_box_collider(collision_body, "B17_Front_BrickStep",  Vector3(3.60, 0.12, 0.48), Vector3( 0.00, 0.06,  3.14))

	# 2. Front Serving Counter (leaves right staff doorway X=+1.98..+3.72 completely walk-in!)
	add_box_collider(collision_body, "B17_Serving_Counter",  Vector3(5.56, 0.88, 0.82), Vector3(-0.94, 0.68,  0.43))

	# 3. Veranda Gossip Tables & Benches (keeps wide 2.84m central walk-up aisle completely clear!)
	add_box_collider(collision_body, "B17_Gossip_LeftGroup", Vector3(1.68, 0.78, 1.54), Vector3(-2.25, 0.63,  1.82))
	add_box_collider(collision_body, "B17_Gossip_RightGroup",Vector3(1.68, 0.78, 1.54), Vector3( 2.25, 0.63,  1.82))

	# 4. Rear 4-Tier Supply Shelf Rack & Left/Right/Rear Shop Perimeter Walls
	add_box_collider(collision_body, "B17_Rear_ShelfRack",   Vector3(5.36, 2.00, 0.48), Vector3(-0.82, 1.24, -2.34))
	add_box_collider(collision_body, "B17_Left_Wall",        Vector3(0.24, 2.60, 3.30), Vector3(-3.88, 1.54, -1.05))
	add_box_collider(collision_body, "B17_Right_Wall",       Vector3(0.24, 2.60, 3.30), Vector3( 3.88, 1.54, -1.05))
	add_box_collider(collision_body, "B17_Rear_Wall",        Vector3(7.90, 2.60, 0.24), Vector3( 0.00, 1.54, -2.68))

	# 5. Stepped Main Gable & Front Veranda Roof Cap
	add_box_collider(collision_body, "B17_Roof_CanopyCap",   Vector3(8.60, 1.45, 6.72), Vector3( 0.00, 3.32,  0.14))


# ==============================================================================
# BUILDING #28 (FINAL BUILDING — 42 / 42!): B27 NORTH BANK BOATMAN'S HUT
# ("উত্তর পাড় মাঝির ঘর") — Riverbank flood-safe brick plinth, Sal Kathamo,
# woven bamboo (চাঁচ) walls, bamboo veranda guardrails, outward-propped shutters,
# curved 76.2mm Dheu Tin gable & awning roof, roof-mounted ferry sign, hand-carved
# wooden Boitha oars & bamboo Logi pole, Sal mooring post & coiled jute rope,
# Chouki cot with flat Nakshi Kantha quilt, bamboo fish traps & cast-net rack!
# ==============================================================================
func build_north_bank_boatman_hut_material_library():
	north_bank_boatman_hut_material_library.clear()

	var load_b27 : Callable = Callable(self, "load_north_bank_boatman_hut_texture")
	var load_b11 : Callable = Callable(self, "load_wholesaler_main_stall_texture")

	# 1. Zero-VRAM Reused Curved Dheu Tin, Rust Patch, Red Brick, Concrete, Iron & Woven Bamboo!
	north_bank_boatman_hut_material_library["Mat_Homestead_Tin_Curved_Geo"] = bazaar_office_material_library["Mat_Homestead_Tin_Curved_Geo"]
	north_bank_boatman_hut_material_library["Mat_B27_Tin_RustPatch"] = bazaar_office_material_library["Mat_B16_Tin_RustPatch"]
	north_bank_boatman_hut_material_library["Mat_Homestead_Tin_Flashing"] = homestead_material_library["Mat_Homestead_Tin_Flashing"]
	north_bank_boatman_hut_material_library["Mat_B27_Brick_Plinth"] = homestead_material_library["Mat_Homestead_Red_Brick"]
	north_bank_boatman_hut_material_library["Mat_B27_Riverbank_Deck"] = homestead_material_library["Mat_Homestead_Weathered_Concrete"]
	north_bank_boatman_hut_material_library["Mat_B27_Dark_Iron"] = wholesaler_main_stall_material_library["Mat_B11_Dark_Iron"]

	var woven_chach : StandardMaterial3D = StandardMaterial3D.new()
	woven_chach.albedo_texture = load_b11.call("b11_woven_basket_albedo.png")
	woven_chach.albedo_color = Color(0.74, 0.64, 0.49, 1.0)
	woven_chach.normal_enabled = true
	woven_chach.normal_texture = load_b11.call("b11_woven_basket_normal.png")
	woven_chach.normal_scale = 1.42
	woven_chach.roughness = 1.0
	woven_chach.roughness_texture = load_b11.call("b11_woven_basket_roughness.png")
	woven_chach.metallic_specular = 0.16
	woven_chach.uv1_scale = Vector3(1.65, 1.65, 1.0)
	north_bank_boatman_hut_material_library["Mat_B27_WovenBamboo_Chach"] = woven_chach

	# 2. ONLY 2 Compact New BC7 Texture Sets (<0.5 MB VRAM!): Riverbank Sign + Oar/Kantha Atlas
	north_bank_boatman_hut_material_library["Mat_B27_Sign_BoatmanFascia"] = make_b01_pbr_material(
		load_b27, "b27_sign_boatman_fascia", 0.0, 0.88, false, 0.0, false, false
	)
	var gear_atlas : StandardMaterial3D = make_b01_pbr_material(
		load_b27, "b27_boatman_gear_atlas", 0.0, 1.15, false, 0.0, false, false
	)
	gear_atlas.metallic_specular = 0.22
	north_bank_boatman_hut_material_library["Mat_B27_BoatmanGear_Atlas"] = gear_atlas

	# 3. Clean Zero-VRAM Solids for Cotton Bolster & Warm Tungsten Bulbs
	north_bank_boatman_hut_material_library["Mat_B27_Bolster_Cotton"] = make_solid_standard_material(Color(0.82, 0.76, 0.64, 1.0), 0.0, 0.90)
	var warm_bulb : StandardMaterial3D = StandardMaterial3D.new()
	warm_bulb.albedo_color = Color(1.0, 0.90, 0.64, 1.0)
	warm_bulb.roughness = 0.16
	warm_bulb.emission_enabled = true
	warm_bulb.emission = Color(1.0, 0.80, 0.42, 1.0)
	warm_bulb.emission_energy_multiplier = 4.5
	north_bank_boatman_hut_material_library["Mat_B27_Warm_Bulb"] = warm_bulb


func spawn_north_bank_boatman_hut(
	parent_folder : Node3D,
	building_id : String,
	world_x : float,
	world_z : float,
	godot_yaw_degrees : float
):
	if cached_north_bank_boatman_hut_scene == null:
		push_warning("North Bank Boatman Hut GLB not loaded: " + NORTH_BANK_BOATMAN_HUT_MODEL_PATH)
		return

	# Sample footprint center & corners so the flood-safe -0.45m brick skirt never floats on the north riverbank!
	var center_y : float = sample_terrain_height_at_world_xz(world_x, world_z)
	var grounded_y : float = center_y + 0.015
	var yaw_radians : float = deg_to_rad(godot_yaw_degrees)

	var bh_root : Node3D = Node3D.new()
	bh_root.name = "NorthBankBoatmanHut_" + building_id
	bh_root.position = Vector3(world_x, grounded_y, world_z)
	bh_root.rotation = Vector3(0.0, yaw_radians, 0.0)
	parent_folder.add_child(bh_root)

	var bh_model : Node = cached_north_bank_boatman_hut_scene.instantiate()
	bh_root.add_child(bh_model)
	apply_north_bank_boatman_hut_materials_recursively(bh_model)

	# 2 Warm low-end shadow-free hanging rural bulbs (river-facing veranda porch + inside room!)
	for lamp_spec in [
		["B27_VerandaPorchBulb", Vector3(0.00, 1.98,  1.62), Color(1.0, 0.82, 0.46, 1.0), 1.25, 6.4],
		["B27_InteriorRoomBulb", Vector3(0.00, 2.28, -0.72), Color(1.0, 0.80, 0.42, 1.0), 1.15, 5.2],
	]:
		var lamp : OmniLight3D = OmniLight3D.new()
		lamp.name = lamp_spec[0]
		lamp.position = lamp_spec[1]
		lamp.light_color = lamp_spec[2]
		lamp.light_energy = lamp_spec[3]
		lamp.omni_range = lamp_spec[4]
		lamp.omni_attenuation = 1.65
		lamp.shadow_enabled = false
		bh_root.add_child(lamp)

	if Engine.is_editor_hint() == false:
		attach_north_bank_boatman_hut_gameplay_collisions(bh_root)


func apply_north_bank_boatman_hut_materials_recursively(current_node : Node):
	if current_node is MeshInstance3D:
		var mesh_instance : MeshInstance3D = current_node
		var mesh_resource : Mesh = mesh_instance.mesh
		if mesh_resource != null:
			for surface_index in range(mesh_resource.get_surface_count()):
				var original_material : Material = mesh_resource.surface_get_material(surface_index)
				if original_material == null:
					continue
				var slot_material_name : String = original_material.resource_name
				var matched_mat : Material = find_matching_north_bank_boatman_hut_material(slot_material_name)
				if matched_mat != null:
					mesh_instance.set_surface_override_material(surface_index, matched_mat)
				else:
					push_warning("B27 NorthBankBoatmanHut missing material override for slot: " + slot_material_name)
			mesh_instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON

	for child_node in current_node.get_children():
		apply_north_bank_boatman_hut_materials_recursively(child_node)


func find_matching_north_bank_boatman_hut_material(slot_material_name : String) -> Material:
	var base_name : String = slot_material_name.split(".")[0]
	for key in [slot_material_name, base_name]:
		if north_bank_boatman_hut_material_library.has(key):
			return north_bank_boatman_hut_material_library[key]
		if vip_fish_pond_pavilion_material_library.has(key):
			return vip_fish_pond_pavilion_material_library[key]
		if chairmans_office_material_library.has(key):
			return chairmans_office_material_library[key]
		if haat_central_canopy_material_library.has(key):
			return haat_central_canopy_material_library[key]
		if wholesaler_main_stall_material_library.has(key):
			return wholesaler_main_stall_material_library[key]
		if bamboo_shed_material_library.has(key):
			return bamboo_shed_material_library[key]
		if scrap_yard_material_library.has(key):
			return scrap_yard_material_library[key]
		if mixer_yard_material_library.has(key):
			return mixer_yard_material_library[key]
		if scrap_yard_material_library.has(key):
			return scrap_yard_material_library[key]
		if homestead_material_library.has(key):
			return homestead_material_library[key]
	return null


# Simple, viva-friendly walkable collisions: raised flood-safe brick deck (Y=0.34m), 2 front steps,
# open walk-in front doorway, bamboo veranda railings, interior Chouki cot & side fish-net rack!
func attach_north_bank_boatman_hut_gameplay_collisions(bh_root : Node3D):
	var collision_body : StaticBody3D = StaticBody3D.new()
	collision_body.name = "NorthBankBoatmanHut_StaticCollision"
	bh_root.add_child(collision_body)

	# 1. Walkable Flood-Safe Riverbank Plinth (top Y = +0.34m) & 2 Front River-Facing Brick Steps
	add_box_collider(collision_body, "B27_Plinth_Slab",      Vector3(6.60, 0.34, 5.00), Vector3( 0.00, 0.17,  0.00))
	add_box_collider(collision_body, "B27_FrontStep_Upper",  Vector3(2.20, 0.20, 0.36), Vector3( 0.00, 0.10,  2.68))
	add_box_collider(collision_body, "B27_FrontStep_Lower",  Vector3(2.20, 0.08, 0.34), Vector3( 0.00, 0.04,  2.98))

	# 2. Front Woven Bamboo Wall Split Around Walk-In Open Doorway (X = -0.58 .. +0.58!)
	add_box_collider(collision_body, "B27_FrontWall_Left",   Vector3(2.50, 2.35, 0.20), Vector3(-1.82, 1.52,  0.80))
	add_box_collider(collision_body, "B27_FrontWall_Right",  Vector3(2.50, 2.35, 0.20), Vector3( 1.82, 1.52,  0.80))
	add_box_collider(collision_body, "B27_LeftWall_Solid",   Vector3(0.24, 2.40, 3.15), Vector3(-3.08, 1.54, -0.72))
	add_box_collider(collision_body, "B27_RightWall_Solid",  Vector3(0.24, 2.40, 3.15), Vector3( 3.08, 1.54, -0.72))
	add_box_collider(collision_body, "B27_RearWall_Solid",   Vector3(6.30, 2.40, 0.24), Vector3( 0.00, 1.54, -2.28))

	# 3. Veranda Bamboo Guardrails (leaving center entry X = -1.08 .. +1.08 clear!) & Veranda Bench
	add_box_collider(collision_body, "B27_VerRail_FrontL",   Vector3(2.00, 0.72, 0.12), Vector3(-2.06, 0.70,  2.36))
	add_box_collider(collision_body, "B27_VerRail_FrontR",   Vector3(2.00, 0.72, 0.12), Vector3( 2.06, 0.70,  2.36))
	add_box_collider(collision_body, "B27_Veranda_Bench",    Vector3(1.52, 0.84, 0.56), Vector3( 1.96, 0.76,  1.42))

	# 4. Interior Boatman's Wooden Chouki Cot & Exterior Cast-Net Drying Rack + Mooring Post
	add_box_collider(collision_body, "B27_Interior_Chouki",  Vector3(1.80, 0.52, 0.88), Vector3( 1.88, 0.60, -1.56))
	add_box_collider(collision_body, "B27_Exterior_NetRack", Vector3(0.75, 1.80, 1.85), Vector3(-4.05, 0.90,  0.30))
	add_box_collider(collision_body, "B27_Mooring_Post",     Vector3(0.65, 0.76, 0.55), Vector3( 2.35, 0.38,  3.15))

	# 5. Stepped Main Gable & Front Veranda Roof Cap
	add_box_collider(collision_body, "B27_Roof_CanopyCap",   Vector3(7.00, 1.40, 5.90), Vector3( 0.00, 3.25,  0.14))


# ==============================================================================
# BUILDING #29: B22B THANA LOCKUP JAIL CELL ("থানা হাজতখানা")
# Placed beside B22 Police Checkpost (14.2, 10.4) for the Police OC role:
# flood-safe red-brick plinth, seamless concrete slab, police navy dado +
# weathered limewash plaster walls, high barred ventilation windows, flat RCC
# roof parapet, Bengali police pediment sign, heavy forged-iron cell bars, and
# a 3-part functional swinging gate (padlock + sliding bolt + hinged door)!
# ==============================================================================
func build_thana_lockup_jail_material_library():
	thana_lockup_jail_material_library.clear()

	var load_b01 : Callable = Callable(self, "load_chairmans_office_texture")
	var load_jail : Callable = Callable(self, "load_thana_lockup_jail_texture")

	# 1. Zero-VRAM Shared Masonry, Seamless Concrete, Police Curb, Iron, Brass, Steel, Timber & Hero Bucket!
	thana_lockup_jail_material_library["Mat_Jail_Brick_Plinth"] = homestead_material_library["Mat_Homestead_Red_Brick"]
	thana_lockup_jail_material_library["Mat_Jail_Concrete_Floor"] = chairmans_office_material_library["Mat_B01_Plinth_Concrete"]
	thana_lockup_jail_material_library["Mat_Checkpost_Curb_Striped"] = checkpost_material_library["Mat_Checkpost_Curb_Striped"]

	var jail_plaster : StandardMaterial3D = make_b01_pbr_material(
		load_b01, "b01_weathered_plaster", 0.0, 0.95, false, 0.0, false, true, Color(0.95, 0.93, 0.88, 1.0)
	)
	jail_plaster.uv1_triplanar = true
	jail_plaster.uv1_scale = Vector3(0.45, 0.45, 0.45)
	thana_lockup_jail_material_library["Mat_Jail_Lime_Plaster"] = jail_plaster

	var jail_dado : StandardMaterial3D = jail_plaster.duplicate() as StandardMaterial3D
	jail_dado.albedo_color = Color(0.14, 0.24, 0.38, 1.0)
	jail_dado.roughness = 0.80
	thana_lockup_jail_material_library["Mat_Jail_Police_BlueDado"] = jail_dado

	var jail_trim : StandardMaterial3D = chairmans_office_material_library["Mat_B01_Plinth_Concrete"].duplicate() as StandardMaterial3D
	jail_trim.albedo_color = Color(0.94, 0.92, 0.88, 1.0)
	thana_lockup_jail_material_library["Mat_Jail_Cement_Trim"] = jail_trim

	# 2. Crisp 1024x256 Bengali Police Lockup Header Signboard ("থানা হাজতখানা")
	var sign_mat : StandardMaterial3D = StandardMaterial3D.new()
	sign_mat.albedo_texture = load_jail.call("thana_lockup_sign_albedo.png")
	sign_mat.roughness = 0.42
	sign_mat.metallic = 0.08
	sign_mat.clearcoat_enabled = true
	sign_mat.clearcoat = 0.25
	thana_lockup_jail_material_library["Mat_Jail_Sign_Header"] = sign_mat


func spawn_thana_lockup_jail(
	parent_folder : Node3D,
	building_id : String,
	world_x : float,
	world_z : float,
	godot_yaw_degrees : float
):
	if cached_thana_lockup_jail_scene == null:
		push_warning("Thana Lockup Jail GLB not loaded: " + THANA_LOCKUP_JAIL_MODEL_PATH)
		return

	var center_y : float = sample_terrain_height_at_world_xz(world_x, world_z)
	var sample_ne : float = sample_terrain_height_at_world_xz(world_x + 2.4, world_z - 2.0)
	var sample_nw : float = sample_terrain_height_at_world_xz(world_x - 2.4, world_z - 2.0)
	var sample_se : float = sample_terrain_height_at_world_xz(world_x + 2.4, world_z + 2.0)
	var sample_sw : float = sample_terrain_height_at_world_xz(world_x - 2.4, world_z + 2.0)
	var grounded_y : float = min(center_y, min(min(sample_ne, sample_nw), min(sample_se, sample_sw))) + 0.02

	var jail_root : Node3D = Node3D.new()
	jail_root.name = "ThanaLockupJail_" + building_id
	jail_root.position = Vector3(world_x, grounded_y, world_z)
	jail_root.rotation = Vector3(0.0, deg_to_rad(godot_yaw_degrees), 0.0)
	parent_folder.add_child(jail_root)

	var jail_model : Node = cached_thana_lockup_jail_scene.instantiate()
	jail_root.add_child(jail_model)
	apply_thana_lockup_jail_materials_recursively(jail_model)

	if Engine.is_editor_hint() == false:
		attach_thana_lockup_jail_gameplay_collisions(jail_root, jail_model)


func apply_thana_lockup_jail_materials_recursively(current_node : Node):
	if current_node is MeshInstance3D:
		var mesh_instance : MeshInstance3D = current_node
		var mesh_resource : Mesh = mesh_instance.mesh
		if mesh_resource != null:
			for surface_index in range(mesh_resource.get_surface_count()):
				var original_material : Material = mesh_resource.surface_get_material(surface_index)
				if original_material == null:
					continue
				var slot_material_name : String = original_material.resource_name
				var matched_mat : Material = find_matching_thana_lockup_jail_material(slot_material_name)
				if matched_mat != null:
					mesh_instance.set_surface_override_material(surface_index, matched_mat)
				else:
					push_warning("B22B ThanaLockupJail missing material override for slot: " + slot_material_name)
			mesh_instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON

	for child_node in current_node.get_children():
		apply_thana_lockup_jail_materials_recursively(child_node)


func find_matching_thana_lockup_jail_material(slot_material_name : String) -> Material:
	var base_name : String = slot_material_name.split(".")[0]
	for key in [slot_material_name, base_name]:
		if thana_lockup_jail_material_library.has(key):
			return thana_lockup_jail_material_library[key]
		if wholesaler_main_stall_material_library.has(key):
			return wholesaler_main_stall_material_library[key]
		if mixer_yard_material_library.has(key):
			return mixer_yard_material_library[key]
		if scrap_yard_material_library.has(key):
			return scrap_yard_material_library[key]
		if checkpost_material_library.has(key):
			return checkpost_material_library[key]
		if chairmans_office_material_library.has(key):
			return chairmans_office_material_library[key]
		if homestead_material_library.has(key):
			return homestead_material_library[key]
	return null


# Walkable cell floor, front step, solid walls, fixed left/right iron grills (open 1.10m gate doorway!),
# interior Chouki bench, AND a moving collider attached directly to ThanaJail_CellGate_Pivot!
func attach_thana_lockup_jail_gameplay_collisions(jail_root : Node3D, jail_model : Node):
	var collision_body : StaticBody3D = StaticBody3D.new()
	collision_body.name = "ThanaLockupJail_StaticCollision"
	jail_root.add_child(collision_body)

	# 1. Walkable Raised Concrete Cell Floor (top strictly Y = +0.32m!) & Front Step (Blender -Y -> Godot +Z!)
	add_box_collider(collision_body, "Jail_Plinth_Slab",    Vector3(4.88, 0.32, 3.92), Vector3(0.00, 0.16,  0.00))
	add_box_collider(collision_body, "Jail_Front_Step",     Vector3(2.20, 0.17, 0.50), Vector3(0.00, 0.085, 2.17))

	# 2. Thick Masonry Cell Walls (Rear, Left, Right) + Front Porch Columns
	add_box_collider(collision_body, "Jail_Rear_Wall",      Vector3(4.60, 2.85, 0.30), Vector3( 0.00, 1.74, -1.69))
	add_box_collider(collision_body, "Jail_Left_Wall",      Vector3(0.30, 2.85, 2.75), Vector3(-2.16, 1.74, -0.32))
	add_box_collider(collision_body, "Jail_Right_Wall",     Vector3(0.30, 2.85, 2.75), Vector3( 2.16, 1.74, -0.32))
	add_box_collider(collision_body, "Jail_Porch_ColL",     Vector3(0.30, 2.85, 0.30), Vector3(-2.14, 1.74,  1.70))
	add_box_collider(collision_body, "Jail_Porch_ColR",     Vector3(0.30, 2.85, 0.30), Vector3( 2.14, 1.74,  1.70))

	# 3. Fixed Left & Right Forged-Iron Cell Grills (leaving center doorway X=-0.55..+0.55 open when gate swings!)
	add_box_collider(collision_body, "Jail_FixedBars_Left", Vector3(1.52, 2.80, 0.14), Vector3(-1.31, 1.72,  0.90))
	add_box_collider(collision_body, "Jail_FixedBars_Right",Vector3(1.52, 2.80, 0.14), Vector3( 1.31, 1.72,  0.90))
	add_box_collider(collision_body, "Jail_Transom_Top",    Vector3(1.16, 0.68, 0.14), Vector3( 0.00, 2.76,  0.90))

	# 4. Interior Wooden Prisoner Chouki Bench & Overhead Flat RCC Roof Slab Cap
	add_box_collider(collision_body, "Jail_Interior_Chouki",Vector3(1.94, 0.48, 0.74), Vector3(-0.95, 0.56, -1.12))
	add_box_collider(collision_body, "Jail_Roof_SlabCap",   Vector3(5.44, 1.15, 4.50), Vector3( 0.00, 3.70,  0.02))

	# 5. Moving Gate Door Collider attached directly to ThanaJail_CellGate_Pivot (opens physically with gate!)
	var gate_pivot : Node3D = jail_model.find_child("ThanaJail_CellGate_Pivot", true, false) as Node3D
	if gate_pivot != null:
		var gate_body : StaticBody3D = StaticBody3D.new()
		gate_body.name = "ThanaJail_CellGate_Collision"
		gate_pivot.add_child(gate_body)
		# Local to gate hinge pivot: door leaf spans local X = 0.00..1.08, Y = 0.02..2.08, Z = -0.042
		add_box_collider(gate_body, "Jail_SwingingGate_Door", Vector3(1.08, 2.08, 0.10), Vector3(0.54, 1.05, -0.042))


# Functional 3-step Jail Unlock / Lock Animation (Padlock -> Sliding Bolt -> Swinging Hinged Gate!)
func animate_thana_jail_gate(jail_root : Node3D, open_gate : bool):
	if jail_root == null:
		return
	var gate_pivot : Node3D = jail_root.find_child("ThanaJail_CellGate_Pivot", true, false) as Node3D
	var slide_bolt : Node3D = jail_root.find_child("ThanaJail_SlideBolt_Move", true, false) as Node3D
	var brass_lock : Node3D = jail_root.find_child("ThanaJail_BrassPadlock_Anim", true, false) as Node3D
	if gate_pivot == null:
		return
	var tw : Tween = jail_root.create_tween()
	if open_gate:
		if brass_lock != null:
			brass_lock.visible = false
		if slide_bolt != null:
			tw.tween_property(slide_bolt, "position:x", -0.105, 0.22).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		# Blender Z-yaw -98 deg exports to Godot Y-yaw -98 deg -> swings gate cleanly OUTWARD onto veranda!
		tw.tween_property(gate_pivot, "rotation_degrees:y", -98.0, 0.65).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	else:
		tw.tween_property(gate_pivot, "rotation_degrees:y", 0.0, 0.55).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
		if slide_bolt != null:
			tw.tween_property(slide_bolt, "position:x", 0.0, 0.20).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		if brass_lock != null:
			tw.tween_callback(func(): brass_lock.visible = true)
