# File: godot_client/scripts/bake_village_grass.gd
# Rebuild ground coverage after changing the paths, foundations, heights or blades.
# Run from godot_client with Godot --headless --script res://scripts/bake_village_grass.gd.
extends SceneTree


# Check the terrain before writing the field, dirt tracks and blade patches.
func _initialize():
	var terrain : VillageTerrainAndRoads = VillageTerrainAndRoads.new()
	if not terrain.load_terrain_height_data():
		quit(1)
		return
	var builder : VillageGrassAndMarkers = VillageGrassAndMarkers.new()
	var result : Error = builder.bake_grass_assets(terrain)
	if result != OK:
		push_error("Grass bake failed. " + error_string(result))
		quit(1)
		return
	print("Saved the village meadow field and three blade patches.")
	quit()
