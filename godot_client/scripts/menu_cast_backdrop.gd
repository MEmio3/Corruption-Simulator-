# File: godot_client/scripts/menu_cast_backdrop.gd
# Purpose: Full-bleed 1920x1080 illustrated river village hero art with animated pose-swapping
#          characters (worker, inspector, contractor) and fluttering Bangladeshi Taka banknotes!
class_name MenuCastBackdrop
extends Node2D

const DESIGN_WIDTH : float = 1920.0
const DESIGN_HEIGHT : float = 1080.0

var character_nodes : Array[Node2D] = []
var character_anchor_positions : Array[Vector2] = [
	Vector2(980.0, 790.0),
	Vector2(1660.0, 705.0),
	Vector2(1310.0, 670.0),
]
var bob_frequencies : Array[float] = [1.75, 1.35, 1.55]
var base_textures : Array[Texture2D] = []
var alt_textures : Array[Texture2D] = []
var current_alt_states : Array[bool] = [false, false, false]

var banknote_sprites : Array[Sprite2D] = []
var elapsed_seconds : float = 0.0
# Shifts ONLY the 3 foreground characters right on wider lobby pages (background stays 100% full-bleed!)
var cast_horizontal_shift : float = 0.0


func _ready():
	var river_texture : Texture2D = load("res://ui/art/river.png") as Texture2D
	if river_texture != null:
		var river_sprite : Sprite2D = Sprite2D.new()
		river_sprite.name = "RiverHeroBackground"
		river_sprite.texture = river_texture
		river_sprite.position = Vector2(DESIGN_WIDTH * 0.5, DESIGN_HEIGHT * 0.5)
		river_sprite.scale = Vector2(DESIGN_WIDTH, DESIGN_HEIGHT) / river_texture.get_size()
		add_child(river_sprite)

	base_textures = [
		load("res://ui/art/worker.png") as Texture2D,
		load("res://ui/art/inspector.png") as Texture2D,
		load("res://ui/art/contractor.png") as Texture2D,
	]
	alt_textures = [
		load("res://ui/art/worker_cash.png") as Texture2D,
		load("res://ui/art/inspector_cash.png") as Texture2D,
		load("res://ui/art/contractor_caught.png") as Texture2D,
	]

	var target_heights : Array[float] = [840.0, 1050.0, 1055.0]
	for i in range(3):
		_spawn_illustrated_character(base_textures[i], target_heights[i], i)

	var taka_1000_texture : Texture2D = load("res://ui/art/taka1000.png") as Texture2D
	var taka_200_texture : Texture2D = load("res://ui/art/taka200.png") as Texture2D
	for i in range(13):
		var note_sprite : Sprite2D = Sprite2D.new()
		if i % 2 == 0:
			note_sprite.texture = taka_1000_texture
		else:
			note_sprite.texture = taka_200_texture
		note_sprite.z_index = 1
		add_child(note_sprite)
		banknote_sprites.append(note_sprite)


func _spawn_illustrated_character(character_texture : Texture2D, target_pixel_height : float, character_index : int):
	var person_root : Node2D = Node2D.new()
	add_child(person_root)
	if character_texture != null:
		var sprite_scale : float = target_pixel_height / float(character_texture.get_height())
		for layer_idx in range(4):
			var sprite_layer : Sprite2D = Sprite2D.new()
			sprite_layer.texture = character_texture
			sprite_layer.scale = Vector2(sprite_scale, sprite_scale)
			if layer_idx < 3:
				sprite_layer.position = Vector2(9.0 + 5.0 * float(layer_idx), 9.0 + 4.0 * float(layer_idx))
				sprite_layer.modulate = Color(0.08, 0.025, 0.14, 0.14)
			person_root.add_child(sprite_layer)

	character_nodes.append(person_root)
	person_root.z_index = 2
	person_root.position = character_anchor_positions[character_index] + Vector2(0.0, 1100.0)
	var entrance_tween : Tween = person_root.create_tween()
	entrance_tween.tween_interval(0.08 + float(character_index) * 0.13)
	entrance_tween.tween_property(person_root, "position", character_anchor_positions[character_index], 0.62).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _swap_character_pose(character_index : int, show_alternate_pose : bool):
	if current_alt_states[character_index] == show_alternate_pose:
		return
	current_alt_states[character_index] = show_alternate_pose
	var person_root : Node2D = character_nodes[character_index]
	var chosen_texture : Texture2D = base_textures[character_index]
	if show_alternate_pose and alt_textures[character_index] != null:
		chosen_texture = alt_textures[character_index]
	for child_sprite in person_root.get_children():
		if child_sprite is Sprite2D:
			(child_sprite as Sprite2D).texture = chosen_texture
	var hop_tween : Tween = person_root.create_tween()
	hop_tween.tween_property(person_root, "scale", Vector2(1.05, 1.05), 0.12)
	hop_tween.tween_property(person_root, "scale", Vector2.ONE, 0.45).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)


func _process(delta_seconds : float):
	if not visible:
		return
	elapsed_seconds = elapsed_seconds + delta_seconds
	var loop_beat : float = fmod(elapsed_seconds, 10.0)

	if character_nodes.size() >= 3:
		_swap_character_pose(0, loop_beat > 1.45 and loop_beat < 6.9)
		_swap_character_pose(1, loop_beat > 3.4 and loop_beat < 6.3)
		_swap_character_pose(2, loop_beat > 6.55 and loop_beat < 9.4)
		if loop_beat > 3.4 and loop_beat < 6.3:
			character_nodes[1].z_index = 4
		else:
			character_nodes[1].z_index = 2
		if loop_beat > 1.45 and loop_beat < 9.4:
			character_nodes[0].z_index = 3
		else:
			character_nodes[0].z_index = 2

		var mouse_offset : Vector2 = get_global_mouse_position() - Vector2(DESIGN_WIDTH * 0.5, DESIGN_HEIGHT * 0.5)
		for i in range(3):
			var phase_angle : float = elapsed_seconds * bob_frequencies[i] + 2.0 * float(i)
			var person_root : Node2D = character_nodes[i]
			if elapsed_seconds > 0.95:
				var drift_offset : Vector2 = Vector2(8.0 * sin(phase_angle * 0.6), 10.0 * cos(phase_angle)) + mouse_offset * (0.008 + float(i) * 0.008)
				if loop_beat > 3.0 and loop_beat < 6.3:
					if i == 1:
						drift_offset = drift_offset + Vector2(16.0, 120.0)
					elif i == 2:
						drift_offset = drift_offset + Vector2(-64.0, -16.0)
				person_root.position = person_root.position.lerp(
					character_anchor_positions[i] + Vector2(cast_horizontal_shift, 0.0) + drift_offset,
					minf(1.0, delta_seconds * 7.0)
				)
			person_root.rotation = sin(phase_angle) * 0.017

	for i in range(banknote_sprites.size()):
		var note_age : float = elapsed_seconds * (0.65 + 0.07 * float(i)) + float(i) * 1.3
		var note_sprite : Sprite2D = banknote_sprites[i]
		note_sprite.position = Vector2(
			1020.0 + fmod(float(i) * 430.0, 860.0) + 72.0 * sin(note_age),
			fmod(note_age * 124.0, 1240.0) - 100.0
		)
		note_sprite.rotation = note_age * 0.85
		note_sprite.scale = Vector2(0.16 + 0.03 * float(i % 3), 0.21 * cos(note_age * 2.0))
