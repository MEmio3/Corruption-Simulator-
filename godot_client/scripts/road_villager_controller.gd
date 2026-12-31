# File: godot_client/scripts/road_villager_controller.gd
# Purpose: Organic, collision-solid roaming clay road villager AI:
#          - Real solid capsule collider so players never walk through villagers
#          - Smooth peer-to-peer right-shoulder avoidance + hard separation (NEVER pass through each other!)
#          - Stride-matched natural strolling speeds with acceleration/deceleration inertia & lane meander
#          - Independent SkeletonModifier3D Head/Chest scanning ("looking here and there") while walking & resting
#          - Smooth corner-rounding, natural endpoint rests, social passing glances, and [E] speech bubble chat!
class_name RoadVillagerController
extends Node3D

const PEER_DETECT_RADIUS : float = 3.0
const PEER_MIN_SEPARATION : float = 1.05
const PLAYER_YIELD_RADIUS : float = 2.05
const WAYPOINT_ROUND_DIST : float = 1.85

var animator : ClayCharacterAnimator = null
var villager_name : String = "Villager"
var villager_title : String = "Village Walker"
var dialogue_lines : Array[String] = []
var dialogue_cursor : int = 0

var waypoints : PackedVector3Array = PackedVector3Array()
var current_wp_idx : int = 0
var walk_direction : int = 1
var base_walk_speed : float = 1.18
var road_side_offset : float = 0.0
var road_height_pad : float = 0.025

static var _all_walker_collider_rids : Array[RID] = []

var _buildings_loader : Node = null
var _player_node : Node3D = null
var _body_collider : AnimatableBody3D = null
var _rng : RandomNumberGenerator = RandomNumberGenerator.new()

# Smooth organic locomotion physics state (zero instant speed/angle snapping!)
var _velocity_xz : Vector2 = Vector2.ZERO
var _current_speed : float = 0.0
var _stroll_time : float = 0.0
var _meander_phase : float = 0.0
var _pace_phase : float = 0.0
var _smoothed_yaw_rate : float = 0.0

# Independent head/chest look-around & scenic pause state
var _is_scenic_pause : bool = false
var _pause_timer : float = 0.0
var _next_pause_countdown : float = 7.0
var _head_scan_timer : float = 1.5
var _desired_head_yaw : float = 0.0
var _desired_head_pitch : float = 0.0
var _pause_body_base_yaw : float = 0.0
var _pause_body_target_yaw : float = 0.0
var _talk_pause_timer : float = 0.0
var _talk_face_yaw : float = 0.0
var _ground_sample_accum : float = 0.0
var _cached_ground_y : float = 0.0


func _enter_tree():
	add_to_group("road_villager_walkers")


func setup_road_walker(
	clay_anim : ClayCharacterAnimator,
	v_name : String,
	v_title : String,
	lines : Array[String],
	route_points_xz : Array,
	start_segment_idx : int,
	start_t : float,
	speed_mps : float,
	side_offset_m : float,
	buildings_loader_ref : Node,
	seed_offset : int
):
	animator = clay_anim
	villager_name = v_name
	villager_title = v_title
	dialogue_lines = lines
	# Match clay chibi stride naturally (0.95..1.38 m/s — crisp grounded steps, zero robotic skating!)
	base_walk_speed = clampf(speed_mps, 0.94, 1.38)
	road_side_offset = side_offset_m
	_buildings_loader = buildings_loader_ref
	_rng.seed = hash(v_name) + seed_offset * 9973
	_meander_phase = _rng.randf_range(0.0, TAU)
	_pace_phase = _rng.randf_range(0.0, TAU)
	_stroll_time = _rng.randf_range(0.0, 20.0)

	add_child(animator)
	_attach_solid_body_collider()

	# Build smooth lane-offset road polyline
	waypoints.clear()
	for i in range(route_points_xz.size()):
		var p : Vector2 = route_points_xz[i]
		var prev_p : Vector2 = route_points_xz[maxi(0, i - 1)]
		var next_p : Vector2 = route_points_xz[mini(route_points_xz.size() - 1, i + 1)]
		var dir2 : Vector2 = (next_p - prev_p).normalized()
		if dir2.length_squared() < 0.001:
			dir2 = Vector2(1.0, 0.0)
		var right2 : Vector2 = Vector2(-dir2.y, dir2.x) * road_side_offset
		var wx : float = p.x + right2.x
		var wz : float = p.y + right2.y
		waypoints.append(Vector3(wx, _sample_ground_y(wx, wz), wz))

	if waypoints.size() >= 2:
		var seg_i : int = clampi(start_segment_idx, 0, waypoints.size() - 2)
		var p0 : Vector3 = waypoints[seg_i]
		var p1 : Vector3 = waypoints[seg_i + 1]
		var spawn_pos : Vector3 = p0.lerp(p1, clampf(start_t, 0.0, 1.0))
		_cached_ground_y = _sample_ground_y(spawn_pos.x, spawn_pos.z)
		spawn_pos.y = _cached_ground_y
		global_position = spawn_pos
		current_wp_idx = seg_i + 1
		var face_dir : Vector3 = p1 - p0
		face_dir.y = 0.0
		if face_dir.length_squared() > 0.001:
			rotation.y = atan2(face_dir.x, face_dir.z)
			var f2 : Vector2 = Vector2(face_dir.x, face_dir.z).normalized()
			_velocity_xz = f2 * (base_walk_speed * 0.7)
			_current_speed = _velocity_xz.length()

	_next_pause_countdown = _rng.randf_range(5.0, 12.0)
	_head_scan_timer = _rng.randf_range(0.8, 2.6)
	animator.update_locomotion(_current_speed)


func _exit_tree():
	if _body_collider != null and is_instance_valid(_body_collider):
		_all_walker_collider_rids.erase(_body_collider.get_rid())


# Solid capsule body on layer 1 so FirstPersonPlayer CANNOT walk through villagers!
func _attach_solid_body_collider():
	if _body_collider != null:
		return
	_body_collider = AnimatableBody3D.new()
	_body_collider.name = "VillagerSolidBody"
	_body_collider.sync_to_physics = false
	_body_collider.collision_layer = 1
	_body_collider.collision_mask = 0
	var cs : CollisionShape3D = CollisionShape3D.new()
	var cap : CapsuleShape3D = CapsuleShape3D.new()
	cap.radius = 0.34
	cap.height = 1.62
	cs.shape = cap
	cs.position = Vector3(0.0, 0.81, 0.0)
	_body_collider.add_child(cs)
	add_child(_body_collider)
	_all_walker_collider_rids.append(_body_collider.get_rid())


func _sample_ground_y(world_x : float, world_z : float) -> float:
	var base_y : float = 0.0
	if _buildings_loader != null and _buildings_loader.has_method("sample_terrain_height_at_world_xz"):
		base_y = float(_buildings_loader.call("sample_terrain_height_at_world_xz", world_x, world_z))
	if is_inside_tree() and get_world_3d() != null:
		var space : PhysicsDirectSpaceState3D = get_world_3d().direct_space_state
		if space != null:
			var q : PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(
				Vector3(world_x, base_y + 2.4, world_z),
				Vector3(world_x, base_y - 0.8, world_z),
				1
			)
			q.exclude = _all_walker_collider_rids
			var hit : Dictionary = space.intersect_ray(q)
			if not hit.is_empty():
				var hit_y : float = (hit["position"] as Vector3).y
				if hit_y >= base_y - 0.15 and hit_y <= base_y + 0.65:
					return hit_y + 0.015
	return base_y + road_height_pad


# Called when player presses [E] nearby
func trigger_talk_interaction(speaker_pos : Vector3 = Vector3.INF) -> String:
	if animator == null or dialogue_lines.is_empty():
		return ""
	var line : String = dialogue_lines[dialogue_cursor % dialogue_lines.size()]
	dialogue_cursor = (dialogue_cursor + 1) % dialogue_lines.size()

	_talk_pause_timer = 5.4
	_is_scenic_pause = false
	if speaker_pos != Vector3.INF:
		var to_player : Vector3 = speaker_pos - global_position
		to_player.y = 0.0
		if to_player.length_squared() > 0.01:
			_talk_face_yaw = atan2(to_player.x, to_player.z)
	else:
		_talk_face_yaw = rotation.y

	_desired_head_yaw = 0.0
	_desired_head_pitch = deg_to_rad(-4.0)
	animator.play_glance()
	animator.show_speech_bubble(villager_name, line, 6.2)
	return line


func _process(delta : float):
	if animator == null or waypoints.size() < 2 or animator.is_in_ragdoll_sequence:
		return

	var dt : float = clampf(delta, 0.001, 0.06)
	_stroll_time += dt

	if _player_node == null:
		_player_node = get_tree().root.find_child("FirstPersonTestPlayer", true, false) as Node3D

	# Always enforce hard peer personal-space separation even while stopped so nobody EVER overlaps!
	var hard_push_xz : Vector2 = _resolve_peer_overlap_and_glance()

	# 1. Chatting politely with player
	if _talk_pause_timer > 0.0:
		_talk_pause_timer -= dt
		_smooth_decelerate_and_settle(dt, _talk_face_yaw, 0.0, deg_to_rad(-3.0), hard_push_xz)
		return

	# 2. Politely slow down & glance at player if they step directly into personal space
	if _player_node != null and is_instance_valid(_player_node):
		var to_p : Vector3 = _player_node.global_position - global_position
		to_p.y = 0.0
		var p_dist : float = to_p.length()
		if p_dist < PLAYER_YIELD_RADIUS and p_dist > 0.05:
			var p_yaw : float = atan2(to_p.x, to_p.z)
			var rel_p : float = wrapf(p_yaw - rotation.y, -PI, PI)
			# Body turns subtly while head tracks the player naturally!
			var gentle_body_yaw : float = rotation.y + clampf(rel_p * 0.45, deg_to_rad(-30.0), deg_to_rad(30.0))
			_smooth_decelerate_and_settle(dt, gentle_body_yaw, clampf(rel_p, deg_to_rad(-44.0), deg_to_rad(44.0)), deg_to_rad(-3.0), hard_push_xz)
			return

	# 3. Scenic village pause ("looking here and there" with organic head + subtle torso turns!)
	if _is_scenic_pause:
		_pause_timer -= dt
		_head_scan_timer -= dt
		if _head_scan_timer <= 0.0:
			# Turn HEAD first (large natural glance) and body slightly later (never turret-snapping!)
			var glance_side : float = 1.0 if _rng.randf() > 0.5 else -1.0
			_desired_head_yaw = deg_to_rad(_rng.randf_range(26.0, 48.0) * glance_side)
			_desired_head_pitch = deg_to_rad(_rng.randf_range(-8.0, 7.0))
			_pause_body_target_yaw = _pause_body_base_yaw + deg_to_rad(_rng.randf_range(8.0, 22.0) * glance_side)
			if _rng.randf() < 0.55:
				animator.play_glance()
			_head_scan_timer = _rng.randf_range(1.1, 2.1)
		_smooth_decelerate_and_settle(dt, _pause_body_target_yaw, _desired_head_yaw, _desired_head_pitch, hard_push_xz)
		if _pause_timer <= 0.0:
			_is_scenic_pause = false
			_next_pause_countdown = _rng.randf_range(7.0, 14.5)
			_desired_head_yaw = 0.0
			_desired_head_pitch = 0.0
		return

	# 4. Periodic natural curious pause along the road
	_next_pause_countdown -= dt
	if _next_pause_countdown <= 0.0:
		_begin_scenic_pause(_rng.randf_range(2.2, 4.0))
		return

	# 5. Smooth corner-rounding waypoint steering + gentle lane meander + peer right-shoulder passing!
	var target_wp : Vector3 = waypoints[current_wp_idx]
	var to_wp_xz : Vector2 = Vector2(target_wp.x - global_position.x, target_wp.z - global_position.z)
	var dist_wp : float = to_wp_xz.length()

	# Smoothly advance waypoint slightly before arriving so turns arc naturally instead of sharp robot pivots!
	var is_endpoint : bool = (current_wp_idx == 0 and walk_direction < 0) or (current_wp_idx == waypoints.size() - 1 and walk_direction > 0)
	var advance_dist : float = 0.75 if is_endpoint else WAYPOINT_ROUND_DIST
	if dist_wp < advance_dist:
		if is_endpoint:
			# Pause naturally at the road end, look around, then stroll back!
			walk_direction = -walk_direction
			current_wp_idx = clampi(current_wp_idx + walk_direction, 0, waypoints.size() - 1)
			_begin_scenic_pause(_rng.randf_range(1.8, 3.4))
			return
		else:
			current_wp_idx = clampi(current_wp_idx + walk_direction, 0, waypoints.size() - 1)
			target_wp = waypoints[current_wp_idx]
			to_wp_xz = Vector2(target_wp.x - global_position.x, target_wp.z - global_position.z)
			dist_wp = maxf(0.01, to_wp_xz.length())

	var desired_dir : Vector2 = to_wp_xz / maxf(0.001, dist_wp)

	# Gentle human lane meander (breaks dead-straight ruler lines!)
	var right_perp : Vector2 = Vector2(-desired_dir.y, desired_dir.x)
	var meander : float = sin(_stroll_time * 0.55 + _meander_phase) * 0.14
	desired_dir = (desired_dir + right_perp * meander).normalized()

	# Organic peer-to-peer right-shoulder avoidance + social glance when passing another villager!
	var avoid_steer : Vector2 = _compute_peer_avoidance_steer(desired_dir)
	var combined_dir : Vector2 = desired_dir + avoid_steer
	if combined_dir.length_squared() > 0.001:
		combined_dir = combined_dir.normalized()
	else:
		combined_dir = desired_dir

	# Organic strolling rhythm (gentle breathing speed variation ±10%, slowing softly around tight turns)
	var forward_now : Vector2 = Vector2(sin(rotation.y), cos(rotation.y))
	var turn_alignment : float = clampf(forward_now.dot(combined_dir), 0.35, 1.0)
	var pace_wave : float = 1.0 + 0.09 * sin(_stroll_time * 0.43 + _pace_phase)
	var target_speed : float = base_walk_speed * pace_wave * lerpf(0.68, 1.0, turn_alignment)

	# Smooth human velocity inertia (accel ~2.2 m/s^2, never snapping instantly!)
	var desired_vel : Vector2 = combined_dir * target_speed
	_velocity_xz = _velocity_xz.move_toward(desired_vel, 2.15 * dt)
	_current_speed = _velocity_xz.length()

	# Apply movement + any micro separation push
	var move_step : Vector2 = _velocity_xz * dt + hard_push_xz
	global_position.x += move_step.x
	global_position.z += move_step.y

	# Re-sample road paver / terrain height smoothly every ~0.08s
	_ground_sample_accum += dt
	if _ground_sample_accum >= 0.08:
		_ground_sample_accum = 0.0
		_cached_ground_y = _sample_ground_y(global_position.x, global_position.z)
	global_position.y = lerpf(global_position.y, _cached_ground_y, clampf(dt * 14.0, 0.0, 1.0))

	# Smooth yaw turn + subtle organic turn bank (gentle human lean into curves!)
	if _current_speed > 0.12:
		var target_yaw : float = atan2(_velocity_xz.x, _velocity_xz.y)
		var prev_yaw : float = rotation.y
		rotation.y = lerp_angle(rotation.y, target_yaw, clampf(dt * 4.2, 0.0, 1.0))
		var yaw_rate : float = wrapf(rotation.y - prev_yaw, -PI, PI) / dt
		_smoothed_yaw_rate = lerpf(_smoothed_yaw_rate, yaw_rate, clampf(dt * 6.0, 0.0, 1.0))
		animator.rotation.z = clampf(-_smoothed_yaw_rate * 0.032, deg_to_rad(-5.5), deg_to_rad(5.5))
		# Subtle natural walking forward pitch lean (~2.5 deg)
		animator.rotation.x = lerpf(animator.rotation.x, deg_to_rad(2.4), clampf(dt * 5.0, 0.0, 1.0))

	# Casual head-scanning while strolling (glancing at roadside houses, stalls, palms & passersby!)
	_head_scan_timer -= dt
	if _head_scan_timer <= 0.0:
		if _rng.randf() < 0.62:
			_desired_head_yaw = deg_to_rad(_rng.randf_range(-34.0, 34.0))
			_desired_head_pitch = deg_to_rad(_rng.randf_range(-6.0, 5.0))
		else:
			_desired_head_yaw = 0.0
			_desired_head_pitch = 0.0
		_head_scan_timer = _rng.randf_range(1.6, 3.6)

	animator.set_head_look_angles(_desired_head_yaw, _desired_head_pitch)
	animator.update_locomotion(_current_speed)


func _begin_scenic_pause(duration_sec : float):
	_is_scenic_pause = true
	_pause_timer = duration_sec
	_pause_body_base_yaw = rotation.y
	var first_side : float = 1.0 if _rng.randf() > 0.5 else -1.0
	_desired_head_yaw = deg_to_rad(_rng.randf_range(24.0, 44.0) * first_side)
	_desired_head_pitch = deg_to_rad(_rng.randf_range(-6.0, 6.0))
	_pause_body_target_yaw = _pause_body_base_yaw + deg_to_rad(_rng.randf_range(8.0, 18.0) * first_side)
	_head_scan_timer = _rng.randf_range(1.0, 1.8)


func _smooth_decelerate_and_settle(
	dt : float,
	target_body_yaw : float,
	head_yaw : float,
	head_pitch : float,
	hard_push_xz : Vector2
):
	_velocity_xz = _velocity_xz.move_toward(Vector2.ZERO, 2.8 * dt)
	_current_speed = _velocity_xz.length()
	var step : Vector2 = _velocity_xz * dt + hard_push_xz
	if step.length_squared() > 0.000001:
		global_position.x += step.x
		global_position.z += step.y
		global_position.y = lerpf(global_position.y, _sample_ground_y(global_position.x, global_position.z), clampf(dt * 12.0, 0.0, 1.0))

	rotation.y = lerp_angle(rotation.y, target_body_yaw, clampf(dt * 3.2, 0.0, 1.0))
	animator.rotation.z = lerpf(animator.rotation.z, 0.0, clampf(dt * 6.0, 0.0, 1.0))
	animator.rotation.x = lerpf(animator.rotation.x, 0.0, clampf(dt * 6.0, 0.0, 1.0))
	animator.set_head_look_angles(head_yaw, head_pitch)
	animator.update_locomotion(_current_speed)


# Smooth predictive right-shoulder passing steering so approaching villagers sidestep gracefully!
func _compute_peer_avoidance_steer(desired_dir : Vector2) -> Vector2:
	var steer : Vector2 = Vector2.ZERO
	var my_pos : Vector2 = Vector2(global_position.x, global_position.z)
	var right_dir : Vector2 = Vector2(-desired_dir.y, desired_dir.x)

	for node in get_tree().get_nodes_in_group("road_villager_walkers"):
		if node == self or not (node is Node3D):
			continue
		var other : Node3D = node as Node3D
		var diff : Vector2 = my_pos - Vector2(other.global_position.x, other.global_position.z)
		var dist : float = diff.length()
		if dist >= PEER_DETECT_RADIUS or dist < 0.001:
			continue

		var away : Vector2 = diff / dist
		var weight : float = clampf((PEER_DETECT_RADIUS - dist) / PEER_DETECT_RADIUS, 0.0, 1.0)

		# Stronger smooth push away + consistent right-shoulder bias so head-on walkers never deadlock!
		steer += away * (weight * weight * 2.4)
		var to_other : Vector2 = -away
		if desired_dir.dot(to_other) > 0.15:
			steer += right_dir * (weight * 1.45)
			# Glance naturally toward the villager we're passing!
			var other_yaw : float = atan2(to_other.x, to_other.y)
			var rel : float = wrapf(other_yaw - rotation.y, -PI, PI)
			if absf(rel) < deg_to_rad(65.0):
				_desired_head_yaw = clampf(rel * 0.75, deg_to_rad(-38.0), deg_to_rad(38.0))
				_head_scan_timer = maxf(_head_scan_timer, 0.85)

	# Also gently curve around player if player stands near our lane
	if _player_node != null and is_instance_valid(_player_node):
		var p_diff : Vector2 = my_pos - Vector2(_player_node.global_position.x, _player_node.global_position.z)
		var p_dist : float = p_diff.length()
		if p_dist < 2.6 and p_dist > 0.01:
			var p_weight : float = (2.6 - p_dist) / 2.6
			steer += (p_diff / p_dist) * (p_weight * 1.6)

	return steer


# Hard minimum-distance personal-space resolver (100% guarantees ZERO villagers ever pass through each other!)
func _resolve_peer_overlap_and_glance() -> Vector2:
	var push : Vector2 = Vector2.ZERO
	var my_pos : Vector2 = Vector2(global_position.x, global_position.z)

	for node in get_tree().get_nodes_in_group("road_villager_walkers"):
		if node == self or not (node is Node3D):
			continue
		var other : Node3D = node as Node3D
		var diff : Vector2 = my_pos - Vector2(other.global_position.x, other.global_position.z)
		var dist : float = diff.length()
		if dist < PEER_MIN_SEPARATION:
			var dir : Vector2 = (diff / dist) if dist > 0.001 else Vector2(cos(float(get_instance_id() % 360)), sin(float(get_instance_id() % 360)))
			var overlap : float = (PEER_MIN_SEPARATION - dist) * 0.52
			push += dir * overlap

	return push
