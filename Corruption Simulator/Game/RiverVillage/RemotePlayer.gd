extends Node3D

# Stylized remote multiplayer avatar with smooth position interpolation and a floating name badge.

const PALETTE := [
	Color(0.16, 0.54, 0.54), # Village Teal
	Color(0.84, 0.44, 0.22), # Terracotta
	Color(0.28, 0.52, 0.30), # Paddy Green
	Color(0.76, 0.60, 0.18), # Mustard Gold
	Color(0.54, 0.32, 0.60), # Jamdani Purple
	Color(0.26, 0.40, 0.62), # Indigo
	Color(0.74, 0.28, 0.32), # Gamcha Red
	Color(0.46, 0.36, 0.26), # Jute Brown
]

var target_pos: Vector3 = Vector3.ZERO
var target_yaw: float = 0.0


func setup(display_name: String, color_index: int, start_pos: Vector3) -> void:
	name = "Remote_" + display_name
	position = start_pos
	target_pos = start_pos

	var shirt_col: Color = PALETTE[color_index % PALETTE.size()]

	# Stylized torso/lungi capsule
	var body := MeshInstance3D.new()
	var cap := CapsuleMesh.new()
	cap.radius = 0.30
	cap.height = 1.25
	body.mesh = cap
	body.position = Vector3(0.0, 0.65, 0.0)
	var bmat := StandardMaterial3D.new()
	bmat.albedo_color = shirt_col
	bmat.roughness = 0.72
	body.material_override = bmat
	add_child(body)

	# Expressive slightly stylized head
	var head := MeshInstance3D.new()
	var sph := SphereMesh.new()
	sph.radius = 0.24
	sph.height = 0.48
	head.mesh = sph
	head.position = Vector3(0.0, 1.48, 0.0)
	var hmat := StandardMaterial3D.new()
	hmat.albedo_color = Color(0.68, 0.48, 0.35)
	hmat.roughness = 0.78
	head.material_override = hmat
	add_child(head)

	# Floating username label visible across the street
	var tag := Label3D.new()
	tag.text = display_name
	tag.position = Vector3(0.0, 1.98, 0.0)
	tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	tag.font_size = 38
	tag.outline_size = 10
	tag.modulate = Color(1.0, 0.96, 0.84)
	add_child(tag)


func apply_network_pose(pos: Vector3, yaw: float) -> void:
	target_pos = pos
	target_yaw = yaw


func _process(delta: float) -> void:
	position = position.lerp(target_pos, clamp(delta * 14.0, 0.0, 1.0))
	rotation.y = lerp_angle(rotation.y, target_yaw, clamp(delta * 14.0, 0.0, 1.0))
