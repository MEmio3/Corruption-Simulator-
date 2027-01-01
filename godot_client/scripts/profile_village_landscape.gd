# File: godot_client/scripts/profile_village_landscape.gd
# Time the complete map on repeatable walks. Run with a graphics driver:
# godot --disable-vsync --fixed-fps 60 --script res://scripts/profile_village_landscape.gd
extends SceneTree

const WARMUP_FRAMES : int = 40
const FRAMES_PER_WALK : int = 150
const ROUTES : Array = [
	{
		"name": "Union meadow",
		"start": Vector3(2.3, 1.63, 37.0), "finish": Vector3(8.4, 1.63, 39.7),
		"look_at": Vector3(23.0, -0.2, 44.7)
	},
	{
		"name": "Tin fences",
		"start": Vector3(40.6, 1.81, 29.65), "finish": Vector3(28.7, 1.81, 27.7),
		"look_at": Vector3(3.0, -2.3, 19.7)
	},
	{
		"name": "Checkpoint repairs",
		"start": Vector3(1.5, 1.80, 26.7), "finish": Vector3(-5.6, 1.80, 26.1),
		"look_at": Vector3(-9.4, -1.42, 26.63)
	},
	{
		"name": "Palms across the verge",
		"start": Vector3(-37.1, 1.64, 31.2), "finish": Vector3(-24.0, 1.64, 30.9),
		"look_at": Vector3(19.0, 5.2, 38.0)
	}
]

var terrain : VillageTerrainAndRoads = VillageTerrainAndRoads.new()
var camera : Camera3D


# A headless run has no display frames to time.
func _initialize():
	if DisplayServer.get_name() == "headless":
		push_error("Run the landscape profile with a graphics driver.")
		quit(1)
		return
	call_deferred("run_profile")


# Use the normal building, NPC, lighting and foliage systems. Create a camera
# for the test so the walk never captures the mouse or depends on player input.
func run_profile():
	if not terrain.load_terrain_height_data():
		quit(1)
		return
	var village : Node3D = load("res://scenes/Village_Map_corruption.tscn").instantiate()
	village.get_node("FirstPersonTestPlayer").start_active_on_play = false
	# Keep this local camera test independent of sign-in and networking.
	# Do this before entering the tree so the lobby never takes the camera.
	for child_name in ["VillageLobbyUI", "VillageMultiplayerSync"]:
		var session_node : Node = village.get_node_or_null(child_name)
		if session_node != null:
			session_node.free()
	root.add_child(village)
	village.get_node("GroundLayoutMarkers").hide()
	village.get_node("InspectorHudLayer").hide()
	camera = Camera3D.new()
	camera.fov = 68.0
	camera.far = 2400.0
	village.add_child(camera)
	camera.make_current()
	var lighting : Node = village.get_node("VillageLightingController")
	print("Village profile at ", root.size, " on ", RenderingServer.get_video_adapter_name())
	for tier in [1, 0]:
		lighting.apply_quality_tier(tier)
		lighting.apply_lighting_phase(2)
		for route in ROUTES:
			await measure_route(route, lighting.QUALITY_TIER_NAMES[tier])
	quit()


# Follow the terrain and pan slightly as the camera moves.
func move_camera(route : Dictionary, progress : float):
	var start : Vector3 = route.start
	var position : Vector3 = start.lerp(route.finish, progress)
	var ground : float = terrain.sample_terrain_height(position.x, position.z)
	camera.position = position + Vector3.UP * ground
	camera.look_at(route.look_at + (position - start) * 0.43 + Vector3.UP * ground)


# The fixed step makes camera movement repeatable. Use wall time for the
# measurements and let materials and temporal filters settle before sampling.
func measure_route(route : Dictionary, quality : String):
	move_camera(route, 0.0)
	for frame in range(WARMUP_FRAMES):
		await RenderingServer.frame_post_draw
	var times : PackedFloat64Array = PackedFloat64Array()
	var previous : int = Time.get_ticks_usec()
	for frame in range(FRAMES_PER_WALK):
		move_camera(route, float(frame) / float(FRAMES_PER_WALK - 1))
		await RenderingServer.frame_post_draw
		var now : int = Time.get_ticks_usec()
		times.append((now - previous) * 0.001)
		previous = now
	times.sort()
	var median : float = (times[FRAMES_PER_WALK / 2 - 1] + times[FRAMES_PER_WALK / 2]) * 0.5
	var slow : float = times[ceili(0.95 * times.size()) - 1]
	print("%s | %s | median %.2f ms (%.1f FPS) | 95th percentile %.2f ms" % [
		quality, route.name, median, 1000.0 / maxf(median, 0.001), slow
	])
