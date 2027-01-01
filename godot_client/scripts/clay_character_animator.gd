# File: godot_client/scripts/clay_character_animator.gd
# Purpose: Reusable animation, vertex-color skin/dress variant, 3D speech bubble,
#          and Taser/Reverse-Ragdoll controller for all 8 rigged 23-bone clay characters
#          (Builder, Chairman, Police, Reporter, Wholesaler, Villager01..03).
class_name ClayCharacterAnimator
extends Node3D

signal ragdoll_fall_finished
signal ragdoll_getup_finished

enum AnimState {
	IDLE,
	WALK,
	RUN,
	PUSH,
	SIDESTEP,
	GLANCE,
	FLINCH,
	RAGDOLL_FALL,
	RAGDOLL_GETUP
}

const BLEND_DURATION : float = 0.24
const LOOPING_CLIPS : Array[String] = ["Idle", "Walk", "Run", "Push", "Sidestep"]
# Measured active Ragdoll fall window (0.0s -> 1.90s lands flat; 2.0s..3.42s is static hold)
const RAGDOLL_ACTIVE_END_SEC : float = 1.90
# Natural 1.0x Walk stride speed for 1.62m chibi clay legs (~0.92 m/s -> zero foot-sliding!)
const WALK_REFERENCE_SPEED_MPS : float = 0.92

# One shared rounded parchment speech-bubble texture with downward tail (~128 KB total for all villagers!)
static var _shared_bubble_tex : ImageTexture = null


# Runs strictly AFTER AnimationPlayer & BEFORE GPU skinning for organic independent head/chest turning!
class ClayHeadLookModifier extends SkeletonModifier3D:
	var head_bone_idx : int = -1
	var chest_bone_idx : int = -1
	var target_yaw : float = 0.0
	var target_pitch : float = 0.0
	var current_yaw : float = 0.0
	var current_pitch : float = 0.0
	var enabled_look : bool = true

	func _process_modification() -> void:
		if not enabled_look:
			return
		var skel : Skeleton3D = get_skeleton()
		if skel == null:
			return
		if head_bone_idx < 0:
			head_bone_idx = skel.find_bone("Head")
			chest_bone_idx = skel.find_bone("Chest")
		var dt : float = clampf(get_process_delta_time(), 0.001, 0.05)
		current_yaw = lerpf(current_yaw, target_yaw, clampf(dt * 5.2, 0.0, 1.0))
		current_pitch = lerpf(current_pitch, target_pitch, clampf(dt * 5.2, 0.0, 1.0))
		if absf(current_yaw) < 0.002 and absf(current_pitch) < 0.002:
			return
		if chest_bone_idx >= 0:
			var chest_q : Quaternion = skel.get_bone_pose_rotation(chest_bone_idx)
			var chest_add : Quaternion = Quaternion.from_euler(Vector3(current_pitch * 0.28, current_yaw * 0.30, 0.0))
			skel.set_bone_pose_rotation(chest_bone_idx, chest_q * chest_add)
		if head_bone_idx >= 0:
			var head_q : Quaternion = skel.get_bone_pose_rotation(head_bone_idx)
			var head_add : Quaternion = Quaternion.from_euler(Vector3(current_pitch * 0.72, current_yaw * 0.70, 0.0))
			skel.set_bone_pose_rotation(head_bone_idx, head_q * head_add)


var character_model : Node3D = null
var animation_player : AnimationPlayer = null
var skeleton_node : Skeleton3D = null
var _head_look_mod : ClayHeadLookModifier = null
var current_state : AnimState = AnimState.IDLE
var is_in_ragdoll_sequence : bool = false

# Optional shopkeeper ambient behavior (for barricaded Village Haat stall villagers)
var shopkeeper_mode : bool = false
var shopkeeper_base_yaw : float = 0.0
var shopkeeper_glance_timer : float = 3.0
var look_target_node : Node3D = null

# Floating 3D Speech Bubble nodes (created lazily on first dialogue)
var _bubble_root : Node3D = null
var _bubble_bg : Sprite3D = null
var _bubble_speaker_label : Label3D = null
var _bubble_body_label : Label3D = null
var _bubble_timer : float = 0.0
var _bubble_tween : Tween = null

var _rng : RandomNumberGenerator = RandomNumberGenerator.new()
var _pending_fall_callback : Callable = Callable()
var _pending_getup_callback : Callable = Callable()
var _taser_flash_tween : Tween = null


# Attach an already-instantiated clay GLB model as child and configure all 8 animations cleanly
func setup_character_model(model_instance : Node3D, random_seed_offset : int = 0) -> bool:
	if model_instance == null:
		return false
	character_model = model_instance
	if character_model.get_parent() != self:
		add_child(character_model)

	_rng.seed = hash(name) + random_seed_offset * 7919
	animation_player = _find_animation_player(character_model)
	if animation_player == null:
		push_warning("ClayCharacterAnimator: No AnimationPlayer found in " + model_instance.name)
		return false

	_configure_animation_loop_modes()
	_tune_clay_surface_materials(character_model)
	_attach_head_look_modifier()

	if not animation_player.animation_finished.is_connected(_on_animation_finished):
		animation_player.animation_finished.connect(_on_animation_finished)

	# Start in Idle with a subtle random time offset so groups of villagers never bob identically
	play_idle(true)
	return true


func _find_skeleton(root_node : Node) -> Skeleton3D:
	if root_node is Skeleton3D:
		return root_node as Skeleton3D
	for child in root_node.get_children():
		var found : Skeleton3D = _find_skeleton(child)
		if found != null:
			return found
	return null


func _attach_head_look_modifier():
	skeleton_node = _find_skeleton(character_model)
	if skeleton_node == null:
		return
	_head_look_mod = ClayHeadLookModifier.new()
	_head_look_mod.name = "ClayHeadLookModifier"
	skeleton_node.add_child(_head_look_mod)


func set_head_look_angles(yaw_rad : float, pitch_rad : float = 0.0):
	if _head_look_mod == null:
		return
	_head_look_mod.enabled_look = not is_in_ragdoll_sequence
	_head_look_mod.target_yaw = clampf(yaw_rad, deg_to_rad(-52.0), deg_to_rad(52.0))
	_head_look_mod.target_pitch = clampf(pitch_rad, deg_to_rad(-18.0), deg_to_rad(18.0))


func _find_animation_player(root_node : Node) -> AnimationPlayer:
	if root_node is AnimationPlayer:
		return root_node as AnimationPlayer
	for child in root_node.get_children():
		var found : AnimationPlayer = _find_animation_player(child)
		if found != null:
			return found
	return null


func _find_first_mesh_instance(root_node : Node) -> MeshInstance3D:
	if root_node is MeshInstance3D:
		return root_node as MeshInstance3D
	for child in root_node.get_children():
		var found : MeshInstance3D = _find_first_mesh_instance(child)
		if found != null:
			return found
	return null


# ==============================================================================
# VERTEX-COLOR SKIN & DRESS VARIANT RECOLORING (ZERO EXTRA GLBs / ZERO TEXTURES!)
# Surgically shifts skin tone, shirt/panjabi color, and lungi/pants color while
# preserving smooth baked clay AO and leaving eyes, hair, mustache & mouth untouched!
# ==============================================================================
func apply_clay_color_variant(
	base_role_key : String,
	target_skin : Color,
	target_shirt : Color,
	target_pants : Color
):
	if character_model == null:
		return
	var mi : MeshInstance3D = _find_first_mesh_instance(character_model)
	if mi == null or not (mi.mesh is ArrayMesh):
		return

	var src_mesh : ArrayMesh = mi.mesh as ArrayMesh
	var dst_mesh : ArrayMesh = ArrayMesh.new()
	# Rebuilding only the nearest triangles drops the imported distance
	# levels and facial shapes. Keep the mesh data and change colour bytes.
	var surfaces : Array = src_mesh.get("_surfaces")
	dst_mesh.blend_shape_mode = src_mesh.blend_shape_mode
	for shape_index in range(src_mesh.get_blend_shape_count()):
		dst_mesh.add_blend_shape(src_mesh.get_blend_shape_name(shape_index))

	# Measured linear base-cluster centers for each villager GLB
	var base_skin : Color = Color(0.69, 0.22, 0.07)
	var base_shirt : Color = Color(0.69, 0.09, 0.04)
	var base_pants : Color = Color(0.04, 0.05, 0.13)
	if base_role_key == "Villager02":
		base_skin = Color(0.68, 0.21, 0.08)
		base_shirt = Color(0.92, 0.72, 0.46)
		base_pants = Color(0.04, 0.14, 0.06)
	elif base_role_key == "Villager03":
		base_skin = Color(0.60, 0.17, 0.06)
		base_shirt = Color(0.91, 0.39, 0.02)
		base_pants = Color(0.10, 0.04, 0.02)

	for s_idx in range(src_mesh.get_surface_count()):
		var arrays : Array = src_mesh.surface_get_arrays(s_idx)
		var cols : PackedColorArray = arrays[Mesh.ARRAY_COLOR]
		var verts : PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		if cols.size() == verts.size() and cols.size() > 0:
			var packed : PackedByteArray = surfaces[s_idx].attribute_data
			var format : int = src_mesh.surface_get_format(s_idx)
			var stride : int = RenderingServer.mesh_surface_get_format_attribute_stride(format, verts.size())
			var offset : int = RenderingServer.mesh_surface_get_format_offset(format, verts.size(), Mesh.ARRAY_COLOR)
			for i in range(cols.size()):
				var c : Color = cols[i]
				var vy : float = verts[i].y

				# Keep eye sclera (near-white) untouched!
				if c.r > 0.85 and c.g > 0.80 and c.b > 0.76:
					continue

				# 1. SHIRT / KURTA zone (y in 0.42..1.08)
				var is_shirt : bool = false
				if vy >= 0.42 and vy <= 1.08:
					if base_role_key == "Villager01":
						is_shirt = (c.r > 0.48 and c.g < 0.14 and c.b < 0.09)
					elif base_role_key == "Villager02":
						is_shirt = (c.r > 0.72 and c.g > 0.50 and c.b > 0.30)
					elif base_role_key == "Villager03":
						is_shirt = (c.r > 0.72 and c.g > 0.28 and c.b < 0.10)

				if is_shirt:
					packed.encode_u32(offset + i * stride, _remap_zone_color(c, base_shirt, target_shirt).to_abgr32())
					continue

				# 2. PANTS / LUNGI zone (y in 0.10..0.52)
				var is_pants : bool = false
				if vy >= 0.10 and vy <= 0.52:
					if base_role_key == "Villager01":
						is_pants = (c.b > c.r * 1.8 and c.b > 0.08)
					elif base_role_key == "Villager02":
						is_pants = (c.g > c.r * 1.8 and c.g > 0.08)
					elif base_role_key == "Villager03":
						is_pants = (vy <= 0.46 and c.r >= 0.06 and c.r <= 0.24 and c.g <= 0.10 and c.b <= 0.06)

				if is_pants:
					packed.encode_u32(offset + i * stride, _remap_zone_color(c, base_pants, target_pants).to_abgr32())
					continue

				# 3. SKIN zone (head, neck, arms, hands, ankles — excludes hair/mustache/pupils/mouth!)
				var is_skin : bool = (
					c.r >= 0.45 and c.r <= 0.82
					and c.g >= 0.12 and c.g <= 0.32
					and c.b >= 0.02 and c.b <= 0.14
					and (c.g / maxf(c.r, 0.001)) >= 0.21
				)
				if is_skin:
					packed.encode_u32(offset + i * stride, _remap_zone_color(c, base_skin, target_skin).to_abgr32())
			surfaces[s_idx].attribute_data = packed

		var orig_mat : Material = mi.get_active_material(s_idx)
		if orig_mat != null:
			surfaces[s_idx].material = orig_mat

	dst_mesh.set("_surfaces", surfaces)
	mi.mesh = dst_mesh
	_tune_clay_surface_materials(character_model)


func _remap_zone_color(orig : Color, base_ref : Color, target_col : Color) -> Color:
	var orig_lum : float = maxf(0.02, orig.r * 0.30 + orig.g * 0.59 + orig.b * 0.11)
	var base_lum : float = maxf(0.02, base_ref.r * 0.30 + base_ref.g * 0.59 + base_ref.b * 0.11)
	var shade_ratio : float = clampf(orig_lum / base_lum, 0.62, 1.25)
	return Color(
		clampf(target_col.r * shade_ratio, 0.0, 1.0),
		clampf(target_col.g * shade_ratio, 0.0, 1.0),
		clampf(target_col.b * shade_ratio, 0.0, 1.0),
		orig.a
	)


# ==============================================================================
# FLOATING 3D SPEECH BUBBLE (CRISP PARCHMENT CARD + TAIL + CAMERA FACING!)
# ==============================================================================
static func _get_shared_bubble_texture() -> ImageTexture:
	if _shared_bubble_tex != null:
		return _shared_bubble_tex
	var w : int = 256
	var h : int = 136
	var img : Image = Image.create(w, h, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))

	var body_bottom : int = 112
	var radius : float = 22.0
	var border_px : float = 4.5
	var fill_col : Color = Color(0.99, 0.965, 0.90, 0.96)
	var border_col : Color = Color(0.18, 0.14, 0.10, 0.98)

	for y in range(h):
		for x in range(w):
			# 1. Rounded rectangle body (y in 4..body_bottom)
			var in_body : bool = false
			var dist_edge : float = 999.0
			if y >= 4 and y <= body_bottom and x >= 4 and x <= w - 5:
				var cx : float = clampf(float(x), 4.0 + radius, float(w - 5) - radius)
				var cy : float = clampf(float(y), 4.0 + radius, float(body_bottom) - radius)
				var d : float = Vector2(float(x) - cx, float(y) - cy).length()
				if d <= radius:
					in_body = true
					dist_edge = radius - d
			# 2. Downward speech pointer triangle centered at x = w/2, y in body_bottom-2..h-4
			var in_tail : bool = false
			var on_tail_border : bool = false
			if y >= body_bottom - 3 and y <= h - 4:
				var progress : float = float(y - (body_bottom - 3)) / float((h - 4) - (body_bottom - 3))
				var half_span : float = (1.0 - progress) * 18.0
				var dx : float = absf(float(x) - float(w) * 0.5)
				if dx <= half_span:
					in_tail = true
					if dx >= half_span - border_px or y >= h - 7:
						on_tail_border = true

			if in_body:
				if dist_edge < border_px and not in_tail:
					img.set_pixel(x, y, border_col)
				else:
					img.set_pixel(x, y, fill_col)
			elif in_tail:
				img.set_pixel(x, y, border_col if on_tail_border else fill_col)

	_shared_bubble_tex = ImageTexture.create_from_image(img)
	return _shared_bubble_tex


func _ensure_speech_bubble_nodes():
	if _bubble_root != null:
		return
	_bubble_root = Node3D.new()
	_bubble_root.name = "SpeechBubbleRoot"
	_bubble_root.position = Vector3(0.0, 2.06, 0.0)
	_bubble_root.visible = false
	add_child(_bubble_root)

	_bubble_bg = Sprite3D.new()
	_bubble_bg.name = "BubbleCard"
	_bubble_bg.texture = _get_shared_bubble_texture()
	_bubble_bg.pixel_size = 0.0072
	_bubble_bg.shaded = false
	_bubble_bg.transparent = true
	_bubble_bg.double_sided = true
	_bubble_bg.no_depth_test = true
	_bubble_bg.render_priority = 10
	_bubble_root.add_child(_bubble_bg)

	_bubble_speaker_label = Label3D.new()
	_bubble_speaker_label.name = "SpeakerHeader"
	_bubble_speaker_label.position = Vector3(0.0, 0.31, 0.015)
	_bubble_speaker_label.pixel_size = 0.0029
	_bubble_speaker_label.font_size = 28
	_bubble_speaker_label.width = 500.0
	_bubble_speaker_label.modulate = Color(0.62, 0.16, 0.04, 1.0)
	_bubble_speaker_label.outline_size = 0
	_bubble_speaker_label.shaded = false
	_bubble_speaker_label.no_depth_test = true
	_bubble_speaker_label.render_priority = 12
	_bubble_root.add_child(_bubble_speaker_label)

	_bubble_body_label = Label3D.new()
	_bubble_body_label.name = "DialogueBody"
	_bubble_body_label.position = Vector3(0.0, 0.02, 0.015)
	_bubble_body_label.pixel_size = 0.0028
	_bubble_body_label.font_size = 28
	_bubble_body_label.width = 500.0
	_bubble_body_label.line_spacing = 2.0
	_bubble_body_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_bubble_body_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_bubble_body_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_bubble_body_label.modulate = Color(0.06, 0.05, 0.04, 1.0)
	_bubble_body_label.outline_size = 0
	_bubble_body_label.shaded = false
	_bubble_body_label.no_depth_test = true
	_bubble_body_label.render_priority = 12
	_bubble_root.add_child(_bubble_body_label)


func show_speech_bubble(speaker_title : String, dialogue_text : String, duration_sec : float = 6.5):
	_ensure_speech_bubble_nodes()
	_bubble_speaker_label.text = speaker_title
	_bubble_body_label.text = dialogue_text
	_bubble_timer = duration_sec

	# Generous bubble sizing so header + 2-3 lines of dialogue ALWAYS sit comfortably inside border!
	var char_count : int = dialogue_text.length()
	var card_scale_x : float = 1.06 if char_count > 55 else 0.96
	var card_scale_y : float = 1.12 if char_count > 64 else 1.00
	_bubble_bg.scale = Vector3(card_scale_x, card_scale_y, 1.0)
	_bubble_speaker_label.position.y = 0.305 * card_scale_y
	_bubble_body_label.position.y = 0.03 * card_scale_y

	_bubble_root.visible = true
	if _bubble_tween != null and _bubble_tween.is_running():
		_bubble_tween.kill()
	_bubble_root.scale = Vector3(0.05, 0.05, 0.05)
	_bubble_tween = create_tween()
	_bubble_tween.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_bubble_tween.tween_property(_bubble_root, "scale", Vector3.ONE, 0.24)


func hide_speech_bubble():
	if _bubble_root == null or not _bubble_root.visible:
		return
	_bubble_timer = 0.0
	if _bubble_tween != null and _bubble_tween.is_running():
		_bubble_tween.kill()
	_bubble_tween = create_tween()
	_bubble_tween.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	_bubble_tween.tween_property(_bubble_root, "scale", Vector3(0.02, 0.02, 0.02), 0.14)
	_bubble_tween.tween_callback(func(): _bubble_root.visible = false)


func is_speech_bubble_visible() -> bool:
	return _bubble_root != null and _bubble_root.visible


# Ensure continuous locomotion animations loop seamlessly while reaction/ragdoll clips play once
func _configure_animation_loop_modes():
	for anim_name in animation_player.get_animation_list():
		var anim : Animation = animation_player.get_animation(anim_name)
		if anim == null:
			continue
		if LOOPING_CLIPS.has(anim_name):
			anim.loop_mode = Animation.LOOP_LINEAR
		else:
			anim.loop_mode = Animation.LOOP_NONE


# Tune clay vertex-colored PBR materials for crisp matte hand-sculpted softness under SSIL
func _tune_clay_surface_materials(node : Node):
	if node is MeshInstance3D:
		var mi : MeshInstance3D = node as MeshInstance3D
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		if mi.mesh != null:
			for s_idx in range(mi.mesh.get_surface_count()):
				var mat : Material = mi.get_active_material(s_idx)
				if mat is StandardMaterial3D:
					var clay_mat : StandardMaterial3D = (mat as StandardMaterial3D).duplicate() as StandardMaterial3D
					clay_mat.vertex_color_use_as_albedo = true
					clay_mat.roughness = clampf(clay_mat.roughness, 0.68, 0.86)
					clay_mat.metallic = 0.0
					clay_mat.metallic_specular = 0.28
					mi.set_surface_override_material(s_idx, clay_mat)
	for child in node.get_children():
		_tune_clay_surface_materials(child)


# Enable stationary counter shopkeeper mode: organic Idle + Glance + subtle turn toward nearby player
func enable_market_shopkeeper_mode(facing_yaw_rad : float):
	shopkeeper_mode = true
	shopkeeper_base_yaw = facing_yaw_rad
	rotation.y = facing_yaw_rad
	shopkeeper_glance_timer = _rng.randf_range(2.2, 6.0)


func _process(delta : float):
	if animation_player == null:
		return

	# Keep floating speech bubble cleanly facing the active camera & hide if camera moves far away
	if _bubble_root != null and _bubble_root.visible:
		var cam : Camera3D = get_viewport().get_camera_3d()
		if cam != null:
			var cam_dist : float = cam.global_position.distance_to(_bubble_root.global_position)
			var near_enough : bool = cam_dist < 13.5
			_bubble_bg.visible = near_enough
			_bubble_speaker_label.visible = near_enough
			_bubble_body_label.visible = near_enough
			var to_cam : Vector3 = cam.global_position - _bubble_root.global_position
			to_cam.y = 0.0
			if to_cam.length_squared() > 0.001:
				_bubble_root.global_rotation = Vector3(0.0, atan2(to_cam.x, to_cam.z), 0.0)
		if _bubble_timer > 0.0:
			_bubble_timer -= delta
			if _bubble_timer <= 0.0:
				hide_speech_bubble()

	if is_in_ragdoll_sequence:
		# Cut off trailing static hold after 1.90s so Taser fall triggers immediate Jail TP cleanly!
		if current_state == AnimState.RAGDOLL_FALL and animation_player.is_playing():
			if animation_player.current_animation_position >= RAGDOLL_ACTIVE_END_SEC:
				animation_player.pause()
				_complete_ragdoll_fall()
		return

	if shopkeeper_mode:
		_update_shopkeeper_ambient(delta)


func _update_shopkeeper_ambient(delta : float):
	var target_body_yaw : float = shopkeeper_base_yaw
	var target_head_yaw : float = 0.0
	if look_target_node == null:
		look_target_node = get_tree().root.find_child("FirstPersonTestPlayer", true, false) as Node3D

	if look_target_node != null and is_instance_valid(look_target_node):
		var to_player : Vector3 = look_target_node.global_position - global_position
		to_player.y = 0.0
		var dist : float = to_player.length()
		if dist > 0.35 and dist < 6.0:
			var desired_yaw : float = atan2(to_player.x, to_player.z)
			var delta_angle : float = wrapf(desired_yaw - shopkeeper_base_yaw, -PI, PI)
			if absf(delta_angle) < deg_to_rad(78.0):
				# Head turns first & faster; body follows subtly so shopkeepers feel organic!
				target_body_yaw = shopkeeper_base_yaw + clampf(delta_angle * 0.42, deg_to_rad(-24.0), deg_to_rad(24.0))
				target_head_yaw = clampf(delta_angle * 0.65, deg_to_rad(-42.0), deg_to_rad(42.0))

	rotation.y = lerp_angle(rotation.y, target_body_yaw, clampf(delta * 3.4, 0.0, 1.0))
	set_head_look_angles(target_head_yaw, 0.0)

	if current_state == AnimState.IDLE:
		shopkeeper_glance_timer -= delta
		if shopkeeper_glance_timer <= 0.0:
			play_glance()
			shopkeeper_glance_timer = _rng.randf_range(4.0, 8.5)


func play_idle(randomize_phase : bool = false):
	if animation_player == null or not animation_player.has_animation("Idle"):
		return
	is_in_ragdoll_sequence = false
	current_state = AnimState.IDLE
	animation_player.speed_scale = 1.0
	animation_player.play("Idle", BLEND_DURATION)
	if randomize_phase:
		var idle_len : float = animation_player.get_animation("Idle").length
		animation_player.seek(_rng.randf_range(0.0, maxf(0.1, idle_len)), true)


# Smooth speed-matched locomotion controller for playable characters & roaming villagers
func update_locomotion(horizontal_speed : float, is_pushing : bool = false, is_sidestepping : bool = false):
	if animation_player == null or is_in_ragdoll_sequence:
		return
	if current_state == AnimState.FLINCH:
		return

	if horizontal_speed < 0.20:
		if current_state != AnimState.IDLE and current_state != AnimState.GLANCE:
			play_idle(false)
		return

	if is_pushing and animation_player.has_animation("Push"):
		if current_state != AnimState.PUSH:
			current_state = AnimState.PUSH
			animation_player.play("Push", BLEND_DURATION)
		animation_player.speed_scale = clampf(horizontal_speed / 2.6, 0.75, 1.55)
		return

	if is_sidestepping and animation_player.has_animation("Sidestep"):
		if current_state != AnimState.SIDESTEP:
			current_state = AnimState.SIDESTEP
			animation_player.play("Sidestep", BLEND_DURATION)
		animation_player.speed_scale = clampf(horizontal_speed / 2.4, 0.80, 1.45)
		return

	if horizontal_speed >= 3.2 and animation_player.has_animation("Run"):
		if current_state != AnimState.RUN:
			current_state = AnimState.RUN
			animation_player.play("Run", BLEND_DURATION)
		animation_player.speed_scale = clampf(horizontal_speed / 3.8, 0.85, 1.55)
	elif animation_player.has_animation("Walk"):
		if current_state != AnimState.WALK:
			current_state = AnimState.WALK
			animation_player.play("Walk", BLEND_DURATION)
			var walk_len : float = animation_player.get_animation("Walk").length
			animation_player.seek(_rng.randf_range(0.0, maxf(0.1, walk_len)), false)
		# Stride-matched to 1.62m chibi clay legs (~0.92 m/s at 1.0x) so feet plant with zero sliding!
		animation_player.speed_scale = clampf(horizontal_speed / WALK_REFERENCE_SPEED_MPS, 0.72, 1.75)


func play_glance():
	if animation_player == null or is_in_ragdoll_sequence:
		return
	if not animation_player.has_animation("Glance"):
		return
	current_state = AnimState.GLANCE
	animation_player.speed_scale = 1.0
	animation_player.play("Glance", 0.20)


func play_flinch():
	if animation_player == null or is_in_ragdoll_sequence:
		return
	if not animation_player.has_animation("Flinch"):
		return
	current_state = AnimState.FLINCH
	animation_player.speed_scale = 1.15
	animation_player.play("Flinch", 0.08)


func play_shopkeeper_react(scared : bool = false):
	if scared:
		play_flinch()
	else:
		play_glance()


# ==============================================================================
# TASER HIT -> RAGDOLL FALL -> JAIL TP -> REVERSE RAGDOLL GET-UP SEQUENCE!
# Works universally for EVERY playable role (Builder, Chairman, Wholesaler, Reporter!)
# ==============================================================================
func play_tased_ragdoll_fall(on_finished : Callable = Callable(), fall_speed : float = 1.45):
	if animation_player == null or not animation_player.has_animation("Ragdoll"):
		if on_finished.is_valid():
			on_finished.call()
		return
	is_in_ragdoll_sequence = true
	current_state = AnimState.RAGDOLL_FALL
	_pending_fall_callback = on_finished
	if _head_look_mod != null:
		_head_look_mod.enabled_look = false

	_flash_taser_electric_jolt()
	animation_player.speed_scale = fall_speed
	animation_player.play("Ragdoll", 0.08)


func play_ragdoll_reverse_getup(on_finished : Callable = Callable(), getup_speed : float = 1.35):
	if animation_player == null or not animation_player.has_animation("Ragdoll"):
		is_in_ragdoll_sequence = false
		if on_finished.is_valid():
			on_finished.call()
		return
	is_in_ragdoll_sequence = true
	current_state = AnimState.RAGDOLL_GETUP
	_pending_getup_callback = on_finished

	var ragdoll_len : float = animation_player.get_animation("Ragdoll").length
	var start_pos : float = minf(RAGDOLL_ACTIVE_END_SEC, ragdoll_len)
	animation_player.speed_scale = 1.0
	animation_player.play("Ragdoll", 0.0)
	animation_player.seek(start_pos, true)
	animation_player.play_backwards("Ragdoll")
	animation_player.speed_scale = getup_speed


func _flash_taser_electric_jolt():
	if character_model == null:
		return
	var clay_mats : Array[StandardMaterial3D] = []
	_collect_clay_mats(character_model, clay_mats)
	if clay_mats.is_empty():
		return
	if _taser_flash_tween != null and _taser_flash_tween.is_running():
		_taser_flash_tween.kill()
	_taser_flash_tween = create_tween()
	for _pulse in range(3):
		_taser_flash_tween.tween_callback(func():
			for m in clay_mats:
				m.emission_enabled = true
				m.emission = Color(0.45, 0.85, 1.0, 1.0)
				m.emission_energy_multiplier = 2.4
		)
		_taser_flash_tween.tween_interval(0.08)
		_taser_flash_tween.tween_callback(func():
			for m in clay_mats:
				m.emission_enabled = false
				m.emission_energy_multiplier = 0.0
		)
		_taser_flash_tween.tween_interval(0.07)


func _collect_clay_mats(node : Node, out_mats : Array[StandardMaterial3D]):
	if node is MeshInstance3D:
		var mi : MeshInstance3D = node as MeshInstance3D
		if mi.mesh != null:
			for s_idx in range(mi.mesh.get_surface_count()):
				var m : Material = mi.get_surface_override_material(s_idx)
				if m is StandardMaterial3D:
					out_mats.append(m as StandardMaterial3D)
	for child in node.get_children():
		_collect_clay_mats(child, out_mats)


func _complete_ragdoll_fall():
	if current_state != AnimState.RAGDOLL_FALL:
		return
	current_state = AnimState.IDLE
	ragdoll_fall_finished.emit()
	var cb : Callable = _pending_fall_callback
	_pending_fall_callback = Callable()
	if cb.is_valid():
		cb.call()


func _on_animation_finished(anim_name : StringName):
	if anim_name == &"Ragdoll":
		if current_state == AnimState.RAGDOLL_FALL:
			_complete_ragdoll_fall()
		elif current_state == AnimState.RAGDOLL_GETUP:
			is_in_ragdoll_sequence = false
			if _head_look_mod != null:
				_head_look_mod.enabled_look = true
			play_idle(false)
			ragdoll_getup_finished.emit()
			var cb2 : Callable = _pending_getup_callback
			_pending_getup_callback = Callable()
			if cb2.is_valid():
				cb2.call()
	elif anim_name == &"Glance" or anim_name == &"Flinch":
		if not is_in_ragdoll_sequence:
			play_idle(false)
