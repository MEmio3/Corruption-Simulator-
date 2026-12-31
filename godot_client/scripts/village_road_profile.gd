# File: godot_client/scripts/village_road_profile.gd
# Survey a dry bank of R01 in metres along and across its centreline.
# These heights drive both the visible road and the player's walking surface.
extends RefCounted

# Each hollow has a centre along the road, an offset across it and two radii.
# Clusters follow the wheel tracks. Leave the bridge ends and turns passable.
const NORTH_HOLES : Array[Vector4] = [
	Vector4(7.7, -1.1, 1.23, 0.79), Vector4(9.2, -1.52, 0.74, 0.56),
	Vector4(23.5, 2.66, 0.87, 0.63), Vector4(29.1, 0.82, 1.18, 0.77),
	Vector4(46.7, -3.22, 1.61, 0.94), Vector4(48.1, -2.54, 0.71, 0.42),
	Vector4(53.2, 1.07, 1.50, 0.85), Vector4(62.3, 3.04, 0.80, 0.52)
]
const SOUTH_HOLES : Array[Vector4] = [
	Vector4(10.5, -2.81, 1.17, 0.70), Vector4(20.7, 1.16, 1.02, 0.74),
	Vector4(28.4, -0.91, 1.14, 0.77), Vector4(32.1, -3.0, 1.75, 0.86),
	Vector4(40.9, -0.72, 1.63, 0.92), Vector4(42.3, -1.45, 0.78, 0.59),
	Vector4(46.3, 1.65, 1.39, 0.91), Vector4(47.2, 2.44, 0.73, 0.56),
	Vector4(52.9, -2.52, 1.63, 1.00), Vector4(55.1, -2.17, 0.71, 0.54),
	Vector4(58.2, 0.61, 1.11, 0.78), Vector4(66.7, 2.6, 1.72, 0.95),
	Vector4(70.8, -0.88, 0.78, 0.68), Vector4(82.2, -2.86, 1.70, 1.02),
	Vector4(84.3, -2.73, 1.09, 0.67), Vector4(92.6, 0.80, 1.39, 0.83),
	Vector4(100.1, 3.48, 1.72, 0.95), Vector4(105.8, -0.90, 1.23, 0.68),
	Vector4(116.3, 1.21, 1.19, 0.72), Vector4(124.9, -3.24, 0.80, 0.68),
	Vector4(132.2, 2.85, 1.81, 1.08), Vector4(133.5, 2.18, 0.92, 0.65),
	Vector4(144.4, -1.14, 1.07, 0.72), Vector4(150.3, -2.97, 1.19, 0.92),
	Vector4(168.4, 1.13, 1.52, 0.97), Vector4(171.5, 1.65, 0.83, 0.67),
	Vector4(182.3, -2.75, 1.24, 0.80), Vector4(186.1, 0.58, 0.85, 0.64)
]
const NORTH_WORKS : Array[Vector4] = [Vector4(33.0, -3.17, 3.48, 1.35)]
const SOUTH_WORKS : Array[Vector4] = [
	Vector4(40.0, 3.21, 3.31, 1.38), Vector4(113.0, -3.29, 4.56, 1.31)
]

var terrain : VillageTerrainAndRoads
var centerline : Curve2D = Curve2D.new()
var half_width : float
var length : float
var hollows : Array[Vector4]
var works : Array[Vector4]
var grain : FastNoiseLite = FastNoiseLite.new()


# Reuse the same Catmull-Rom samples as the planting plan. Resampling at
# fixed intervals keeps the blocks the same size on long and short segments.
func _init(ground : VillageTerrainAndRoads, points : Array, width : float, north : bool):
	terrain = ground
	half_width = width * 0.5
	for point in points:
		centerline.add_point(point)
	length = centerline.get_baked_length()
	grain.seed = 517
	grain.frequency = 1.0
	grain.fractal_octaves = 2
	hollows = SOUTH_HOLES
	works = SOUTH_WORKS
	if north:
		hollows = NORTH_HOLES
		works = NORTH_WORKS


# Return the road centre and its crosswise unit vector at this distance.
func cross_section(along : float) -> Transform2D:
	var center : Vector2 = centerline.sample_baked(along)
	var behind : Vector2 = centerline.sample_baked(maxf(0.0, along - 1.05))
	var ahead : Vector2 = centerline.sample_baked(minf(length, along + 1.05))
	var direction : Vector2 = (ahead - behind).normalized()
	return Transform2D(direction, Vector2(-direction.y, direction.x), center)


# Excavations have a sawn edge, while rain has broken the potholes outwards
# in irregular lobes. A little loose material also washes off the road edge.
func wear_at(along : float, across : float) -> Vector2:
	var noise : float = grain.get_noise_2d(along * 1.78, across * 1.78)
	var edge : float = absf(across) - half_width
	var missing : float = smoothstep(-0.36, 0.21, edge + noise * 0.28)
	var excavation : float = 0.0
	for hole in hollows:
		var offset : float = along - hole.x
		if absf(offset) > hole.z * 1.4:
			continue
		var radius : float = Vector2(offset / hole.z, (across - hole.y) / hole.w).length()
		var broken : float = 1.0 - smoothstep(0.33, 1.14, radius + noise * 0.27)
		missing = maxf(missing, broken)
	for site in works:
		var outside : float = maxf(absf(along - site.x) - site.z, absf(across - site.y) - site.w)
		excavation = maxf(excavation, 1.0 - smoothstep(-0.30, 0.25, outside + noise * 0.22))
	return Vector2(maxf(missing, excavation), excavation)


# Return walking height, missing paving, unfinished works and worn wheel track.
# Keep the road above the original landscape even at the bottom of a hole.
func sample_surface(section : Transform2D, along : float, across : float) -> Vector4:
	var point : Vector2 = section.origin + section.y * across
	var base : float = terrain.sample_terrain_height(point.x, point.y)
	var side : float = absf(across)
	var shoulder : float = side - half_width
	var fade : float = smoothstep(0.0, 4.0, minf(along, length - along))
	var damage : Vector2 = wear_at(along, across) * fade
	var fraction : float = minf(1.0, side / half_width)
	var drift : float = grain.get_noise_2d(along * 0.14, across * 0.47)
	var track : float = absf(across + drift * 0.16)
	var rut : float = 1.0 - smoothstep(0.08, 0.51, minf(absf(track - 1.02), absf(track - 2.85)))
	var crown : float = 0.212 - 0.083 * fraction * fraction
	crown += drift * 0.027 + grain.get_noise_2d(along * 0.91, across * 0.98) * 0.009
	crown -= rut * (0.018 + drift * 0.011)
	crown = lerpf(0.130 - fraction * fraction * 0.062, crown, fade)
	var hollow : float = damage.x * lerpf(0.122, 0.088, damage.y)
	crown = maxf(0.027, crown - hollow * (1.0 - smoothstep(-0.50, 0.10, shoulder)))
	# The earth ramps down beyond the last course and tucks beneath the grass.
	crown = lerpf(crown, -0.046, smoothstep(-0.17, 0.89, shoulder))
	return Vector4(base + crown, damage.x, damage.y, rut)
