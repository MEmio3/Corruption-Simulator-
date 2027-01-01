# File: godot_client/scripts/village_trees_loader.gd
# Purpose: Place the village's imported palms, broadleaf trees, bamboo and bushes.
# All distance levels use the same trunk, crown, textures and wind animation.
@tool
extends Node3D

const TreeBatches = preload("res://scripts/village_tree_batches.gd")
const TREE_LAYOUT_PATH : String = "res://data/village_groves.json"
const SHRUB_LAYOUT_PATH : String = "res://data/village_shrubs.json"
const TRUNK_RADIUS : Dictionary = {
	"coconut_palm_a": 0.22, "coconut_palm_b": 0.20, "betel_palm": 0.13,
	"broadleaf_a": 0.19, "broadleaf_b": 0.18, "broadleaf_c": 0.31, "broadleaf_d": 0.20,
	"bamboo_a": 0.14, "bamboo_b": 0.13
}
# Offsets within one stand. The first two columns are relative X and Z,
# the third is the stem's height multiplier.
const BAMBOO_STAND : Array = [
	Vector3(0.02, -0.05, 1.05), Vector3(-0.36, 0.25, 0.95),
	Vector3(0.48, 0.13, 0.83), Vector3(0.10, 0.51, 0.89),
	Vector3(-0.32, -0.48, 0.74), Vector3(0.38, -0.43, 1.02),
	Vector3(-0.75, -0.14, 0.83), Vector3(-0.22, 0.86, 0.91)
]

@export var preview_in_editor : bool = false:
	set(value):
		preview_in_editor = value
		if Engine.is_editor_hint() and is_inside_tree():
			clear_existing_tree_children()
			if preview_in_editor:
				load_and_populate_village_trees()


# Editor preview is optional. A running map always has its trees.
func _ready():
	clear_existing_tree_children()
	if Engine.is_editor_hint() and not preview_in_editor:
		return
	load_and_populate_village_trees()


# Discard the previous preview before populating it again.
func clear_existing_tree_children():
	for child in get_children():
		remove_child(child)
		child.queue_free()


# Sample the same heightfield as the grass at each root, including on banks.
func load_and_populate_village_trees():
	var layout : Variant = JSON.parse_string(FileAccess.get_file_as_string(TREE_LAYOUT_PATH))
	if not layout is Dictionary or not layout.has("sites"):
		push_error("Invalid village planting sites in " + TREE_LAYOUT_PATH)
		return
	var ground : VillageTerrainAndRoads = VillageTerrainAndRoads.new()
	if not ground.load_terrain_height_data():
		return
	var batches = TreeBatches.new()
	var trunks : StaticBody3D = null
	if not Engine.is_editor_hint():
		trunks = StaticBody3D.new()
		trunks.name = "VillageTreeTrunkCollisions"
		add_child(trunks)

	for site in layout.sites:
		var center : Vector2 = Vector2(site.x, site.z)
		var angle : float = deg_to_rad(site.yaw_deg)
		var size : float = site.scale
		var count : int = 1
		if site.model == "bamboo":
			count = clampi(int(site.stems), 1, BAMBOO_STAND.size())
		for index in range(count):
			var model : String = site.model
			var point : Vector2 = center
			var height : float = size
			var basis : Basis = Basis(Vector3.UP, angle)
			if model == "bamboo":
				model = "bamboo_a"
				if index % 2 == 1:
					model = "bamboo_b"
				var stem : Vector3 = BAMBOO_STAND[index]
				height *= stem.z
				var offset : Vector2 = Vector2(stem.x, stem.y).rotated(-angle)
				point += offset * size
				var up : Vector3 = Vector3(offset.x * 0.18, 1.0, offset.y * 0.18).normalized()
				basis = Basis(Quaternion(Vector3.UP, up)) * Basis(Vector3.UP, angle + index * 2.4)
			var level : float = ground.sample_terrain_height(point.x, point.y)
			var origin : Vector3 = Vector3(point.x, level - 0.09, point.y)
			var placement : Transform3D = Transform3D(basis.scaled(Vector3.ONE * height), origin)
			batches.add_tree(model, placement)
			if trunks != null and TRUNK_RADIUS.has(model):
				add_trunk(trunks, model, placement, height)
	add_shrubs(batches, ground)
	batches.populate(self, false)


# Clusters of soft shrubs can be walked through. Each record carries root
# position, yaw and independent width and height so the outlines vary.
func add_shrubs(batches : TreeBatches, ground : VillageTerrainAndRoads):
	var layout : Variant = JSON.parse_string(FileAccess.get_file_as_string(SHRUB_LAYOUT_PATH))
	if not layout is Dictionary or not layout.has("shrubs"):
		push_error("Invalid shrub locations. Run bake_village_shrubs.gd.")
		return
	for site in layout.shrubs:
		var height : float = ground.sample_terrain_height(site.x, site.z)
		var origin : Vector3 = Vector3(site.x, height - 0.065, site.z)
		var orientation : Basis = Basis(Vector3.UP, deg_to_rad(site.yaw_deg))
		var scale : Vector3 = Vector3(site.width, site.height, site.width)
		batches.add_tree("hedgerow", Transform3D(orientation.scaled(scale), origin))


# Follow the lower trunk where it leans. A narrow capsule per bamboo stem
# leaves the ground between separate clumps fully walkable.
func add_trunk(body : StaticBody3D, model : String, placement : Transform3D, size : float):
	var axis : Vector3 = placement.basis.y.normalized()
	if model == "broadleaf_b":
		axis = (placement.basis * Vector3(-0.06, 1.0, 0.13)).normalized()
	var capsule : CapsuleShape3D = CapsuleShape3D.new()
	capsule.radius = TRUNK_RADIUS[model] * size
	capsule.height = 3.25
	var collider : CollisionShape3D = CollisionShape3D.new()
	collider.shape = capsule
	collider.transform = Transform3D(Basis(Quaternion(Vector3.UP, axis)), placement.origin + axis * 1.5)
	body.add_child(collider)
