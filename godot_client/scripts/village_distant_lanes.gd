# File: godot_client/scripts/village_distant_lanes.gd
# Continue each dry road exit over the fields beyond the playable map.
# The far side of the boundary is decorative and needs no collision.
@tool
extends RefCounted

const BLUEPRINT : String = "res://data/map_blueprint_coordinates.json"
const LANE_SHADER = preload("res://shaders/village_distant_lane.gdshader")
const SOIL = preload("res://textures/polyhaven/dirt_floor/albedo.jpg")
const PAVING = preload("res://materials/village_concrete_pavers.tres")
const ACROSS : Array[float] = [-1.14, -0.98, -0.55, 0.0, 0.55, 0.98, 1.14]
var center_samples : PackedVector3Array = PackedVector3Array()


# Use the original route direction and width. A trail ending below the
# waterline is a bank, not a road across the river.
func extend_roads(parent : Node3D, height_at : Callable):
	var map : Dictionary = JSON.parse_string(FileAccess.get_file_as_string(BLUEPRINT))
	var surface : SurfaceTool = SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for road in map.roads:
		var points : Array = road.points
		for end in [0, -1]:
			var start : Vector2 = Vector2(points[end][0], points[end][1])
			if absf(start.x) < 190.0 and absf(start.y) < 115.0:
				continue
			if height_at.call(start) < -0.40:
				continue
			var previous : int = 1
			if end == -1:
				previous = -2
			var behind : Vector2 = Vector2(points[previous][0], points[previous][1])
			add_lane(surface, start, (start - behind).normalized(), road.width_m, road.id == "R01", height_at)
	var material : ShaderMaterial = ShaderMaterial.new()
	material.shader = LANE_SHADER
	material.set_shader_parameter("soil", SOIL)
	material.set_shader_parameter("cement", PAVING.get_shader_parameter("cement_albedo"))
	var lanes : MeshInstance3D = MeshInstance3D.new()
	lanes.name = "FieldLanes"
	lanes.mesh = surface.commit()
	lanes.material_override = material
	lanes.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(lanes)


# The old scenery had no exits. Keep the nearest trees off the lanes.
func on_lane(point : Vector2) -> bool:
	for sample in center_samples:
		if point.distance_squared_to(Vector2(sample.x, sample.z)) < sample.y * sample.y:
			return true
	return false


# A small crown meets the last row of concrete. Narrow bends lead into the
# next village. The soil tracks blend into the clamped ground by the edge.
func add_lane(surface : SurfaceTool, start : Vector2, heading : Vector2, width : float, paved : bool, height_at : Callable):
	var side : Vector2 = Vector2(-heading.y, heading.x)
	var previous : PackedVector3Array = PackedVector3Array()
	var sign_of_bend : float = signf(start.x)
	if start.y > 0.0:
		sign_of_bend *= -1.0
	for row in range(94):
		var distance : float = float(row)
		var bend : float = sign_of_bend * (smoothstep(8.0, 53.0, distance) * 16.0 - smoothstep(46.0, 98.0, distance) * 9.0)
		var center : Vector2 = start + heading * distance + side * bend
		var current : PackedVector3Array = PackedVector3Array()
		var half_width : float = width * 0.5 * (1.0 - smoothstep(4.0, 75.0, distance) * 0.37)
		if row % 3 == 0:
			center_samples.append(Vector3(center.x, half_width + 1.8, center.y))
		if not paved and row < 7:
			continue
		for fraction in ACROSS:
			var location : Vector2 = center + side * fraction * half_width
			var level : float = height_at.call(location)
			var crown : float = 0.052
			if paved:
				crown = 0.130 - fraction * fraction * 0.062
			level += lerpf(crown, -0.035, smoothstep(0.95, 1.14, absf(fraction)))
			current.append(Vector3(location.x, level, location.y))
		if not previous.is_empty():
			for column in range(1, ACROSS.size()):
				for corner in [0, 2, 1, 2, 3, 1]:
					var index : int = column - 1 + corner % 2
					var position : Vector3 = previous[index]
					var along : float = distance - 1.0
					if corner >= 2:
						position = current[index]
						along = distance
					surface.set_color(Color(float(paved), 0.0, 0.0))
					surface.set_normal(Vector3.UP)
					surface.set_uv(Vector2(ACROSS[index], along))
					surface.add_vertex(position)
		previous = current
