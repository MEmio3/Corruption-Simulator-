extends Node2D

var people = []
var positions = [Vector2(714,595), Vector2(1242,527), Vector2(973,500)]
var times = [1.8, 1.36, 1.56]
var elapsed = 0.0
var notes = []

func _ready():
	var river = Sprite2D.new()
	river.texture = preload("Art/river.png")
	river.position = Vector2(720,405)
	river.scale = Vector2(1440,810) / river.texture.get_size()
	add_child(river)
	var logo = preload("Logo.gd").new()
	add_child(logo)
	logo.setup(river.texture)
	add_person(preload("Art/worker.png"), 634, 0)
	add_person(preload("Art/inspector.png"), 793, 1)
	add_person(preload("Art/contractor.png"), 795, 2)
	for i in range(13):
		var note = Sprite2D.new()
		note.texture = preload("Art/taka1000.png") if i%2 == 0 else preload("Art/taka200.png")
		add_child(note)
		notes.append(note)

func add_person(image, height, i):
	var person = Node2D.new()
	add_child(person)
	for j in range(4):
		var layer = Sprite2D.new()
		layer.texture = image
		layer.scale = Vector2.ONE * height / image.get_height()
		if j < 3:
			layer.position = Vector2(7 + 4*j, 7 + 3*j)
			layer.modulate = Color(0.08,0.025,0.14,0.14)
		person.add_child(layer)
	people.append(person)
	person.z_index = 2
	person.position = positions[i] + Vector2(0,900)
	var entrance = person.create_tween()
	entrance.tween_interval(0.09 + i*0.14)
	entrance.tween_property(person,"position",positions[i],0.64).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

func react(i):
	var person = people[i]
	var hop = person.create_tween()
	hop.tween_property(person,"scale",Vector2.ONE*1.055,0.12)
	hop.tween_property(person,"scale",Vector2.ONE,0.48).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)

func _process(delta):
	if not visible:
		return
	elapsed += delta
	var beat = fmod(elapsed,10.0)
	change_pose(0,beat > 1.45 and beat < 6.9)
	change_pose(1,beat > 3.4 and beat < 6.3)
	change_pose(2,beat > 6.55 and beat < 9.4)
	people[1].z_index = 4 if beat > 3.4 and beat < 6.3 else 2
	people[0].z_index = 3 if beat > 1.45 and beat < 9.4 else 2
	var pointer = get_global_mouse_position() - Vector2(720,405)
	for i in range(3):
		var phase = elapsed*times[i] + 2*i
		var person = people[i]
		if elapsed > 1.05:
			var offset = Vector2(6*sin(phase*0.6),8*cos(phase)) + pointer*(0.009 + i*0.009)
			if beat > 3.0 and beat < 6.3:
				if i == 1:
					offset += Vector2(12,99)
				if i == 2:
					offset += Vector2(-52,-13)
			person.position = person.position.lerp(positions[i]+offset,min(1.0,delta*7))
		person.rotation = sin(phase)*0.018
	for i in range(notes.size()):
		var age = elapsed*(0.65+0.07*i) + i*1.3
		var note = notes[i]
		note.position = Vector2(780+fmod(i*397,650)+58*sin(age),fmod(age*97,960)-90)
		note.rotation = age*0.9
		note.scale = Vector2(0.13+0.025*(i%3),0.17*cos(age*2))


var original = [preload("Art/worker.png"),preload("Art/inspector.png"),preload("Art/contractor.png")]
var alternate = [preload("Art/worker_cash.png"),preload("Art/inspector_cash.png"),preload("Art/contractor_caught.png")]

func change_pose(i,second):
	var image = original[i]
	if second:
		image = alternate[i]
	if people[i].get_child(0).texture == image:
		return
	for sprite in people[i].get_children():
		sprite.texture = image
		sprite.scale = Vector2.ONE * [634,793,795][i] / image.get_height()
	react(i)
