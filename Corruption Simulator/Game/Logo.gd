extends Node2D

# Trace the white border on the original 1672 x 941 artwork.
var edge = PackedVector2Array([
	Vector2(29,218),Vector2(66,131),Vector2(79,120),Vector2(127,96),
	Vector2(192,92),Vector2(211,109),Vector2(236,104),Vector2(250,110),
	Vector2(261,105),Vector2(311,95),Vector2(326,103),Vector2(337,98),
	Vector2(380,91),Vector2(392,96),Vector2(404,89),Vector2(433,85),
	Vector2(475,77),Vector2(483,80),Vector2(524,74),Vector2(537,77),
	Vector2(544,72),Vector2(563,75),Vector2(589,73),Vector2(595,66),
	Vector2(639,65),Vector2(646,73),Vector2(663,65),Vector2(689,67),
	Vector2(704,54),Vector2(733,51),Vector2(743,57),Vector2(755,49),
	Vector2(798,45),Vector2(816,78),Vector2(795,199),Vector2(765,213),
	Vector2(769,228),Vector2(759,249),Vector2(770,267),Vector2(766,281),
	Vector2(723,316),Vector2(703,309),Vector2(662,311),Vector2(631,317),
	Vector2(605,306),Vector2(596,316),Vector2(533,325),Vector2(522,323),
	Vector2(434,339),Vector2(425,334),Vector2(397,345),Vector2(374,342),
	Vector2(339,352),Vector2(325,345),Vector2(296,362),Vector2(276,360),
	Vector2(263,367),Vector2(238,373),Vector2(225,368),Vector2(175,401),
	Vector2(106,391),Vector2(87,368),Vector2(86,354),Vector2(115,306),
	Vector2(78,312),Vector2(50,294),Vector2(28,233)
])
var logo = Polygon2D.new()
var elapsed = 0.0
var stars = []
var focus = false

func setup(image):
	scale = Vector2(1440,810) / image.get_size()
	position = Vector2(423,224) * scale
	var sky = Polygon2D.new()
	sky.texture = image
	logo.texture = image
	var shape = PackedVector2Array()
	var sky_uv = PackedVector2Array()
	for point in edge:
		var local = point - Vector2(423,224)
		shape.append(local)

	sky.polygon = Geometry2D.offset_polygon(shape,6.0)[0]

	for point in sky.polygon:
		sky_uv.append(Vector2(845 + (point.x+423)*0.36,point.y+224))
	sky.uv = sky_uv
	logo.polygon = shape
	logo.uv = edge
	add_child(sky)
	add_child(logo)
	logo.material = ShaderMaterial.new()
	logo.material.shader = preload("Effects/Glint.gdshader")
	for place in [Vector2(-297,-112),Vector2(314,83),Vector2(362,-151)]:
		var star = Polygon2D.new()
		star.polygon = PackedVector2Array([Vector2(0,-31),Vector2(5,-5),Vector2(24,0),
			Vector2(5,5),Vector2(0,31),Vector2(-5,5),Vector2(-24,0),Vector2(-5,-5)])
		star.position = place
		logo.add_child(star)
		stars.append(star)
	logo.scale = Vector2.ONE*0.44
	logo.rotation = -0.12
	var arrival = create_tween()
	arrival.set_parallel(true)
	arrival.tween_property(logo,"scale",Vector2.ONE,0.63).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	arrival.tween_property(logo,"rotation",0.0,0.58).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

func _process(delta):
	elapsed += delta
	if elapsed > 0.68:
		var mouse = get_local_mouse_position()
		focus = Geometry2D.is_point_in_polygon(mouse,logo.polygon)
		var size = 1.0 + 0.012*sin(elapsed*2.5)
		if focus:
			size += 0.03
		logo.scale = logo.scale.lerp(Vector2.ONE*size,min(delta*8,1))
		logo.position.y = -6*sin(elapsed*2.15)
		logo.rotation = sin(elapsed*1.6)*0.012
	var cycle = fmod(elapsed,4.5)
	logo.material.set_shader_parameter("sweep",cycle*0.66-0.38)
	for i in range(3):
		var pulse = max(0.0,1.0-abs(cycle-0.8-i*0.48)*3.2)
		stars[i].scale = Vector2.ONE*pulse
		stars[i].rotation = elapsed*2.5
