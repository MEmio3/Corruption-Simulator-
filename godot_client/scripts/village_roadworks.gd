# File: godot_client/scripts/village_roadworks.gd
# Mark unfinished stretches with striped sawhorses and a partially depleted
# pallet. Build the small timber pieces into a single mesh per work site.
extends RefCounted

const RoadProfile = preload("res://scripts/village_road_profile.gd")
const PaverBatches = preload("res://scripts/village_paver_batches.gd")
const WOOD : float = 0.0
const IRON : float = 0.5
const PAINT : float = 1.0
var timber : SurfaceTool
var random : RandomNumberGenerator = RandomNumberGenerator.new()


# Keep the lane open. Only the sawhorse and pallet have collision boxes.
func add_site(road : Node3D, profile : RoadProfile, paving : PaverBatches, site : Vector4):
	random.seed = 124 + int(site.x * 20.0)
	timber = SurfaceTool.new()
	timber.begin(Mesh.PRIMITIVE_TRIANGLES)
	var body : StaticBody3D = StaticBody3D.new()
	body.name = "Roadworks_" + str(road.get_child_count())
	road.add_child(body)
	body.owner = road
	var side : float = signf(site.y)
	var front : Transform3D = standing_pose(profile, site.x + site.z - 0.78, site.y - side * 0.11)
	front.basis = front.basis.rotated(Vector3.UP, -side * 0.14)
	add_barrier(front)
	add_box(body, front, "Barrier", Vector3(1.71, 0.93, 0.52))
	var pallet : Transform3D = standing_pose(profile, site.x - site.z + 1.07, site.y + side * 0.30)
	pallet.basis = pallet.basis.rotated(Vector3.UP, side * 0.12)
	add_supplies(pallet, paving)
	paving.finish_section(road, true)
	add_box(body, pallet, "Stack", Vector3(1.08, 0.57, 0.76))

	var equipment : MeshInstance3D = MeshInstance3D.new()
	equipment.name = "WarningRailAndPallet"
	equipment.mesh = timber.commit()
	equipment.material_override = load("res://materials/village_roadworks.tres")
	body.add_child(equipment)
	equipment.owner = road


# Keep the supports upright. Foot ends are buried slightly in the gravel.
func standing_pose(profile : RoadProfile, along : float, across : float) -> Transform3D:
	var section : Transform2D = profile.cross_section(along)
	var position : Vector2 = section.origin + section.y * across
	var surface : Vector4 = profile.sample_surface(section, along, across)
	var side : Vector3 = Vector3(section.y.x, 0.0, section.y.y)
	var back : Vector3 = side.cross(Vector3.UP)
	return Transform3D(Basis(side, Vector3.UP, back), Vector3(position.x, surface.x - 0.018, position.y))


# Both the front and back faces are visible when approaching from either end.
func add_barrier(pose : Transform3D):
	for x in [-0.63, 0.63]:
		for side in [-1.0, 1.0]:
			var foot : Vector3 = Vector3(x, 0.46, side * 0.165)
			var turn : Basis = Basis(Vector3.RIGHT, -side * 0.285)
			add_board(pose * Transform3D(turn, foot), Vector3(0.088, 1.07, 0.068), WOOD)
			for y in [0.79, 0.90]:
				var bolt : Vector3 = Vector3(x, y, side * 0.164)
				add_board(pose.translated_local(bolt), Vector3(0.035, 0.035, 0.02), IRON)
		add_board(pose.translated_local(Vector3(x, 0.33, 0.0)), Vector3(0.058, 0.044, 0.49), WOOD)
	for side in [-1.0, 1.0]:
		var brace : Vector3 = Vector3(0.0, 0.28, side * 0.266)
		add_board(pose.translated_local(brace), Vector3(1.46, 0.084, 0.044), WOOD)
		var warning : Vector3 = Vector3(0.0, 0.84, side * 0.133)
		add_board(pose.translated_local(warning), Vector3(1.82, 0.235, 0.051), PAINT)


# Missing blocks on the top layer make the stack look in use.
func add_supplies(pose : Transform3D, paving : PaverBatches):
	for x in [-0.47, 0.0, 0.47]:
		add_board(pose.translated_local(Vector3(x, 0.033, 0.0)), Vector3(0.098, 0.13, 0.76), WOOD)
	for board in range(6):
		var center : Vector3 = Vector3(0.0, 0.114, (board - 2.5) * 0.136)
		add_board(pose.translated_local(center), Vector3(1.13, 0.03, 0.115), WOOD)
	for level in range(7):
		for row in range(4):
			for column in range(3):
				if level == 6 and (column == 2 or row < 2):
					continue
				if level == 5 and column == 2 and row < 2:
					continue
				var position : Vector3 = Vector3((column - 1) * 0.349, 0.129 + (level + 1) * 0.08, (row - 1.5) * 0.188)
				var angle : float = random.randf_range(-0.025, 0.025)
				var block : Transform3D = pose * Transform3D(Basis(Vector3.UP, angle), position)
				paving.add_block(block, Color(random.randf(), 0.06, 0.02, 0.0))


# The red vertex channel identifies timber, bolts or warning paint, and
# the others shift the wood grain independently along each board.
func add_board(pose : Transform3D, size : Vector3, treatment : float):
	var board : BoxMesh = BoxMesh.new()
	board.size = size
	var mesh : Array = board.get_mesh_arrays()
	var finish : Color = Color(treatment, random.randf(), random.randf())
	for index in mesh[Mesh.ARRAY_INDEX]:
		timber.set_color(finish)
		timber.set_normal(pose.basis * mesh[Mesh.ARRAY_NORMAL][index])
		timber.set_uv(mesh[Mesh.ARRAY_TEX_UV][index])
		timber.add_vertex(pose * mesh[Mesh.ARRAY_VERTEX][index])


# Keep collision local to the actual equipment, away from the traffic lane.
func add_box(body : StaticBody3D, pose : Transform3D, label : String, size : Vector3):
	var shape : BoxShape3D = BoxShape3D.new()
	shape.size = size
	var collider : CollisionShape3D = CollisionShape3D.new()
	collider.name = label
	collider.shape = shape
	collider.transform = pose.translated_local(Vector3.UP * size.y * 0.5)
	body.add_child(collider)
	collider.owner = body.owner
