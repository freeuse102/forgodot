class_name DadiAI
extends CharacterBody3D

## Upgraded Granny ("Dadi") AI:
## - Real CharacterBody3D physics (move_and_slide + gravity + floor snap) — ZERO wall/railing clipping!
## - Strict doorway/stairway BFS navigation graph + line-of-sight wall check before direct chasing!
## - Real CC0 Quaternius skeletal GLB (dadi.glb) with procedural horror bone animation:
##   hunched creepy walk, stalk/run, overhead cane ATTACK SLAM, stunned collapse, and cutscene poses!
## - Attached Poly Haven lantern.glb & gnarled wooden cane on Hand.L / Hand.R BoneAttachment3D!

signal player_caught()
signal danger_updated(danger: float, chasing: bool)

enum State { PATROL, INVESTIGATE, CHASE, SEARCH, STUNNED, ATTACKING, CUTSCENE }

const GRAVITY := 18.0

var state: State = State.PATROL
var player: PlayerController = null

var waypoints: Dictionary = {}
var _current_path: Array[Vector3] = []
var _path_idx: int = 0
var _target_node_id: String = ""
var _state_timer: float = 0.0
var _stun_timer: float = 0.0
var _attack_timer: float = 0.0
var _step_timer: float = 0.0
var _anim_t: float = 0.0
var _last_seen_pos: Vector3 = Vector3.ZERO
var _catch_cooldown: float = 0.0
var _stuck_timer: float = 0.0
var _stuck_check_pos: Vector3 = Vector3.ZERO
var _door_check_timer: float = 0.0

var _visual_root: Node3D
var _skeleton: Skeleton3D
var _lantern_light: FlickeringLight
var _bone_idx: Dictionary = {}
var _base_rot: Dictionary = {}
var _cutscene_anim: String = "idle"
var _attack_anim_phase: float = 0.0


func _ready() -> void:
	add_to_group("dadi")
	floor_max_angle = deg_to_rad(52.0)
	floor_snap_length = 0.45
	safe_margin = 0.05
	collision_layer = 4
	collision_mask = 1
	_build_dadi_model()


func setup_ai(p: PlayerController, wp_graph: Dictionary, start_wp: String) -> void:
	player = p
	waypoints = wp_graph
	_target_node_id = start_wp
	if waypoints.has(start_wp):
		global_position = waypoints[start_wp]["pos"]
	_stuck_check_pos = global_position
	_pick_new_patrol_target()


func get_face_world_pos() -> Vector3:
	return global_position + Vector3(0, 1.56, 0) + Vector3(sin(rotation.y), 0, cos(rotation.y)) * 0.14


func enter_cutscene_pose(world_pos: Vector3, yaw_rad: float, anim_mode: String = "idle") -> void:
	state = State.CUTSCENE
	_cutscene_anim = anim_mode
	global_position = world_pos
	rotation.y = yaw_rad
	velocity = Vector3.ZERO


func exit_cutscene_to_patrol(wp_id: String) -> void:
	state = State.PATROL
	_attack_anim_phase = 0.0
	_catch_cooldown = 4.5
	reset_for_new_night(wp_id)


func begin_attack_animation(face_target_pos: Vector3) -> void:
	state = State.ATTACKING
	_attack_timer = 1.65
	_attack_anim_phase = 0.0
	velocity = Vector3.ZERO
	# Step gently in front of player (ray-checked so never clipped inside a wall)
	var to_d := global_position - face_target_pos
	to_d.y = 0.0
	if to_d.length() < 0.1:
		to_d = Vector3(0, 0, 1)
	var desired := face_target_pos + to_d.normalized() * 1.15
	desired.y = face_target_pos.y
	var space := get_world_3d().direct_space_state
	var q := PhysicsRayQueryParameters3D.create(face_target_pos + Vector3(0, 1.0, 0), desired + Vector3(0, 1.0, 0))
	q.exclude = [self, player]
	var hit := space.intersect_ray(q)
	if not hit.is_empty():
		desired = hit["position"] - to_d.normalized() * 0.35
		desired.y = face_target_pos.y
	global_position = desired
	rotation.y = atan2(face_target_pos.x - global_position.x, face_target_pos.z - global_position.z)
	if _lantern_light:
		_lantern_light.light_energy = 3.2


func _build_dadi_model() -> void:
	_visual_root = Node3D.new()
	add_child(_visual_root)

	var ps := ModelLibrary.load_scene("res://assets/models/char/dadi.glb")
	if ps == null:
		return
	var holder := ModelLibrary.spawn_prop(_visual_root, "res://assets/models/char/dadi.glb", Vector3.ZERO, 1.72, Vector3.ZERO, 0.0, true, true, true)
	if holder == null:
		return

	_recolor_dadi_horror(holder)
	_skeleton = ModelLibrary.find_skeleton(holder)
	if _skeleton:
		var track_bones := [
			"Hips", "Abdomen", "Torso", "Chest", "Neck", "Head",
			"UpperArm.L", "LowerArm.L", "Hand.L",
			"UpperArm.R", "LowerArm.R", "Hand.R",
			"UpperLeg.L", "LowerLeg.L", "Foot.L",
			"UpperLeg.R", "LowerLeg.R", "Foot.R"
		]
		for bn in track_bones:
			var idx := _skeleton.find_bone(bn)
			if idx >= 0:
				_bone_idx[bn] = idx
				_base_rot[bn] = _skeleton.get_bone_pose_rotation(idx)

		# Attach gnarled wooden club/cane to right hand
		if _skeleton.find_bone("Hand.R") >= 0:
			var ba_r := BoneAttachment3D.new()
			ba_r.bone_name = "Hand.R"
			_skeleton.add_child(ba_r)
			var cane := MeshInstance3D.new()
			var cm := CylinderMesh.new()
			cm.top_radius = 0.036
			cm.bottom_radius = 0.022
			cm.height = 0.92
			cane.mesh = cm
			cane.material_override = TextureFactory.get_pbr("wood_wall_old", Vector3(1, 2, 1), 0.85, 0.0, Color(0.55, 0.42, 0.34))
			cane.position = Vector3(0.0, 0.34, 0.08)
			cane.rotation_degrees = Vector3(15, 0, 0)
			ba_r.add_child(cane)

		# Attach real Poly Haven Lantern GLB + flickering red-orange light to left hand
		if _skeleton.find_bone("Hand.L") >= 0:
			var ba_l := BoneAttachment3D.new()
			ba_l.bone_name = "Hand.L"
			_skeleton.add_child(ba_l)
			ModelLibrary.spawn_prop(ba_l, "res://assets/models/ph/lantern.glb", Vector3(0.0, -0.18, 0.08), 0.34, Vector3(0, 0, 0), 0.0, false, false, true)
			_lantern_light = FlickeringLight.new()
			_lantern_light.position = Vector3(0.0, -0.18, 0.14)
			_lantern_light.light_color = Color(1.0, 0.40, 0.16)
			_lantern_light.light_energy = 2.1
			_lantern_light.omni_range = 8.2
			_lantern_light.omni_attenuation = 1.55
			_lantern_light.base_energy = 2.1
			ba_l.add_child(_lantern_light)

		# Glowing haunted eyes attached to Head bone
		if _skeleton.find_bone("Head") >= 0:
			var ba_h := BoneAttachment3D.new()
			ba_h.bone_name = "Head"
			_skeleton.add_child(ba_h)
			var eye_mat := TextureFactory.get_solid(Color(1.0, 0.9, 0.4), 0.1, 0.0, Color(1.0, 0.22, 0.08), 5.0)
			for sx in [-0.045, 0.045]:
				var eye := MeshInstance3D.new()
				var sm := SphereMesh.new()
				sm.radius = 0.017
				sm.height = 0.034
				eye.mesh = sm
				eye.material_override = eye_mat
				eye.position = Vector3(sx, 0.10, 0.11)
				ba_h.add_child(eye)


func _recolor_dadi_horror(node: Node) -> void:
	if node is MeshInstance3D:
		var mi := node as MeshInstance3D
		if mi.mesh:
			for si in range(mi.mesh.get_surface_count()):
				var mat := mi.mesh.surface_get_material(si)
				if mat is StandardMaterial3D:
					var nm := (mat as StandardMaterial3D).resource_name.to_lower()
					var dup := (mat as StandardMaterial3D).duplicate() as StandardMaterial3D
					if "skin" in nm:
						dup.albedo_color = Color(0.56, 0.54, 0.49) # corpse-pale aged skin
						dup.roughness = 0.9
					elif "hair" in nm or "white" in nm:
						dup.albedo_color = Color(0.76, 0.76, 0.74) # ghostly silver-white hair
						dup.roughness = 0.95
					elif "darkbrown" in nm or "brown" in nm or "lightbrown" in nm:
						dup.albedo_color = Color(0.24, 0.07, 0.08) # dark blood-maroon saree/shawl
						dup.roughness = 0.94
					elif "black" in nm:
						dup.albedo_color = Color(0.11, 0.09, 0.10)
						dup.roughness = 0.95
					elif "gold" in nm:
						dup.albedo_color = Color(0.45, 0.34, 0.14)
					mi.set_surface_override_material(si, dup)
	for c in node.get_children():
		_recolor_dadi_horror(c)


func on_sound_heard(sound_pos: Vector3, radius: float, tag: String = "") -> void:
	if state in [State.STUNNED, State.ATTACKING, State.CUTSCENE] or GameState.difficulty == GameState.Difficulty.PRACTICE:
		return
	var dist := global_position.distance_to(sound_pos)
	if dist <= radius and state != State.CHASE:
		_last_seen_pos = sound_pos
		state = State.INVESTIGATE
		_state_timer = 11.0
		_build_path_to_position(sound_pos)
		if tag == "decoy":
			GameState.toast_requested.emit("Dadi ne bottle ki awaaz suni!")


func did_see_player_hide(hide_pos: Vector3) -> bool:
	if state in [State.STUNNED, State.ATTACKING, State.CUTSCENE]:
		return false
	return _can_see_point(hide_pos, 11.0)


func stun_for(seconds: float) -> void:
	state = State.STUNNED
	_stun_timer = seconds
	velocity = Vector3.ZERO
	AudioManager.play_sfx("dadi_groan", -3.0, 0.85)
	danger_updated.emit(0.0, false)


func reset_for_new_night(wp_id: String) -> void:
	state = State.PATROL
	_stun_timer = 0.0
	_attack_timer = 0.0
	_catch_cooldown = 6.0
	_visual_root.rotation_degrees = Vector3.ZERO
	_visual_root.position = Vector3.ZERO
	if _lantern_light:
		_lantern_light.light_energy = 2.1
	if waypoints.has(wp_id):
		global_position = waypoints[wp_id]["pos"]
		_target_node_id = wp_id
	_stuck_check_pos = global_position
	_stuck_timer = 0.0
	_pick_new_patrol_target()


func _physics_process(delta: float) -> void:
	_anim_t += delta

	if state == State.CUTSCENE:
		_update_skeleton_pose(delta, 0.0, _cutscene_anim)
		return

	if state == State.ATTACKING:
		_attack_timer -= delta
		_attack_anim_phase += delta
		_update_skeleton_pose(delta, 0.0, "attack")
		return

	if GameState.is_cutscene or GameState.is_paused or player == null:
		return

	if _catch_cooldown > 0.0:
		_catch_cooldown -= delta

	if GameState.difficulty == GameState.Difficulty.PRACTICE:
		danger_updated.emit(0.0, false)
		_update_skeleton_pose(delta, 0.0, "idle")
		return

	if state == State.STUNNED:
		_stun_timer -= delta
		_visual_root.rotation_degrees.x = lerpf(_visual_root.rotation_degrees.x, -84.0, delta * 5.0)
		_visual_root.position.y = lerpf(_visual_root.position.y, 0.25, delta * 5.0)
		if _lantern_light:
			_lantern_light.light_energy = 0.35
		_update_skeleton_pose(delta, 0.0, "stunned")
		if _stun_timer <= 0.0:
			state = State.PATROL
			if _lantern_light:
				_lantern_light.light_energy = 2.1
			_pick_new_patrol_target()
			GameState.toast_requested.emit("Khabardaar! Dadi phir se hosh mein aa gayi!")
		return
	else:
		_visual_root.rotation_degrees.x = lerpf(_visual_root.rotation_degrees.x, 0.0, delta * 6.0)
		_visual_root.position.y = lerpf(_visual_root.position.y, 0.0, delta * 6.0)

	var dist_to_player := global_position.distance_to(player.global_position)
	var sees_player := false
	if not player.is_hiding_safe():
		var sight_range := 14.5 if GameState.flashlight_on else 9.5
		if GameState.difficulty == GameState.Difficulty.HARD:
			sight_range += 3.0
		sees_player = _can_see_point(player.global_position + Vector3(0, 1.15, 0), sight_range)

	if sees_player:
		if state != State.CHASE:
			AudioManager.play_sfx("dadi_laugh" if randf() < 0.45 else "dadi_groan", -5.0, randf_range(0.85, 1.0))
		state = State.CHASE
		_last_seen_pos = player.global_position
		_state_timer = 5.5
	elif state == State.CHASE:
		_state_timer -= delta
		if _state_timer <= 0.0:
			state = State.SEARCH
			_state_timer = 5.5
			_build_path_to_position(_last_seen_pos)

	var danger := clampf(1.0 - (dist_to_player / 18.0), 0.0, 1.0)
	if state == State.CHASE:
		danger = maxf(danger, 0.76)
	danger_updated.emit(danger, state == State.CHASE)

	var base_spd := GameState.get_dadi_speed()
	var spd := base_spd * 0.65
	var move_target := global_position
	var pose_mode := "walk"

	match state:
		State.CHASE:
			spd = base_spd * 1.08
			pose_mode = "run"
			var same_floor := absf(global_position.y - player.global_position.y) < 0.9
			var direct_clear := same_floor and _has_clear_body_line(player.global_position)
			if direct_clear:
				move_target = player.global_position
			else:
				if _current_path.is_empty() or _path_idx >= _current_path.size() or randf() < 0.05:
					_build_path_to_position(player.global_position)
				move_target = _get_next_path_point()
		State.INVESTIGATE:
			spd = base_spd * 0.85
			_state_timer -= delta
			move_target = _get_next_path_point()
			if _state_timer <= 0.0 or global_position.distance_to(_last_seen_pos) < 1.35:
				state = State.SEARCH
				_state_timer = 4.2
		State.SEARCH:
			spd = 0.0
			pose_mode = "idle"
			_state_timer -= delta
			rotation.y += sin(_state_timer * 2.4) * delta * 1.9
			if _state_timer <= 0.0:
				state = State.PATROL
				_pick_new_patrol_target()
		State.PATROL:
			spd = base_spd * 0.68
			move_target = _get_next_path_point()
			if _current_path.is_empty() or _path_idx >= _current_path.size():
				_pick_new_patrol_target()

	# REAL CharacterBody3D physics movement with move_and_slide() — CANNOT pass through walls or railings!
	var move_horiz := Vector3.ZERO
	if spd > 0.01:
		var delta_pos := move_target - global_position
		var horiz := Vector3(delta_pos.x, 0, delta_pos.z)
		var dist_h := horiz.length()
		var dist_y := absf(delta_pos.y)
		if dist_h <= 0.48 and dist_y <= 1.25:
			if _path_idx < _current_path.size():
				_path_idx += 1
		elif dist_h > 0.08:
			var dir := horiz / dist_h
			move_horiz = dir * spd
			var target_yaw := atan2(dir.x, dir.z)
			rotation.y = lerp_angle(rotation.y, target_yaw, minf(1.0, delta * 7.0))

	velocity.x = lerpf(velocity.x, move_horiz.x, minf(1.0, delta * 9.0))
	velocity.z = lerpf(velocity.z, move_horiz.z, minf(1.0, delta * 9.0))
	if not is_on_floor():
		velocity.y -= GRAVITY * delta
	elif velocity.y < 0.0:
		velocity.y = -0.6

	move_and_slide()

	# Actual horizontal speed for animation & footsteps
	var actual_spd := Vector2(velocity.x, velocity.z).length()
	if actual_spd > 0.25:
		_step_timer -= delta
		if _step_timer <= 0.0 and dist_to_player < 17.0:
			_step_timer = 0.40 if state == State.CHASE else 0.72
			var vol := lerpf(-6.0, -24.0, clampf(dist_to_player / 17.0, 0.0, 1.0))
			var surf := "stone" if global_position.y < -1.5 else ("grass" if global_position.z < -10.3 else "wood_walk")
			AudioManager.play_step(surf, vol, 0.78 if state != State.CHASE else 0.9)
	else:
		pose_mode = "idle" if spd <= 0.01 else pose_mode

	# Stuck recovery if Dadi gets wedged behind a chair or corner
	if spd > 0.5:
		_stuck_timer += delta
		if _stuck_timer >= 0.75:
			if global_position.distance_to(_stuck_check_pos) < 0.22:
				_pick_new_patrol_target()
			_stuck_check_pos = global_position
			_stuck_timer = 0.0
	else:
		_stuck_timer = 0.0

	# Automatically swing open unlocked doors BEFORE touching them
	_door_check_timer -= delta
	if _door_check_timer <= 0.0:
		_door_check_timer = 0.22
		for node in get_tree().get_nodes_in_group("interactable"):
			if node is HaveliDoor and global_position.distance_to(node.global_position) < 2.55:
				node.force_open_by_ai()

	_update_skeleton_pose(delta, actual_spd, pose_mode)

	# Catch check
	if _catch_cooldown <= 0.0 and not player.is_hiding_safe():
		if dist_to_player < 1.65 and absf(global_position.y - player.global_position.y) < 1.45:
			_catch_cooldown = 6.0
			player_caught.emit()


func _update_skeleton_pose(delta: float, horiz_spd: float, mode: String) -> void:
	if _skeleton == null:
		return
	var s := _skeleton
	var t := _anim_t

	if mode == "attack":
		# Terrifying overhead raise -> violent slam down!
		var p := _attack_anim_phase
		var arm_pitch := -1.85 if p < 0.35 else lerpf(-1.85, 0.85, clampf((p - 0.35) / 0.16, 0.0, 1.0))
		var torso_lean := -0.22 if p < 0.35 else lerpf(-0.22, 0.48, clampf((p - 0.35) / 0.16, 0.0, 1.0))
		_apply_bone_euler(s, "Chest", Vector3(torso_lean, 0, sin(t * 25.0) * 0.06), delta * 18.0)
		_apply_bone_euler(s, "Head", Vector3(-0.1, sin(t * 30.0) * 0.12, 0.12), delta * 18.0)
		_apply_bone_euler(s, "UpperArm.R", Vector3(arm_pitch, 0.1, 0.25), delta * 24.0)
		_apply_bone_euler(s, "LowerArm.R", Vector3(-0.35 if p < 0.35 else 0.1, 0, 0), delta * 24.0)
		_apply_bone_euler(s, "UpperArm.L", Vector3(-0.85, 0, -0.22), delta * 14.0)
		return

	if mode == "stunned":
		_apply_bone_euler(s, "Chest", Vector3(0.15, 0, 0), delta * 8.0)
		_apply_bone_euler(s, "UpperArm.R", Vector3(-0.4, 0, 0.65), delta * 8.0)
		_apply_bone_euler(s, "UpperArm.L", Vector3(-0.4, 0, -0.65), delta * 8.0)
		_apply_bone_euler(s, "UpperLeg.L", Vector3(-0.45, 0, 0), delta * 8.0)
		_apply_bone_euler(s, "UpperLeg.R", Vector3(-0.35, 0, 0), delta * 8.0)
		return

	if mode == "wave":
		_apply_bone_euler(s, "UpperArm.R", Vector3(-1.3, 0, 0.3 + sin(t * 7.0) * 0.4), delta * 10.0)
		return

	var moving := horiz_spd > 0.25
	var cycle_spd := 9.2 if mode == "run" else 5.2
	var ph := t * cycle_spd
	var leg_amp := (0.62 if mode == "run" else 0.42) if moving else 0.0
	var hunch := 0.34 if mode == "run" else 0.24

	# Hunched spine + creepy head tilt
	_apply_bone_euler(s, "Abdomen", Vector3(hunch * 0.5, 0, sin(ph) * (0.04 if moving else 0.0)), delta * 9.0)
	_apply_bone_euler(s, "Chest", Vector3(hunch, sin(ph) * (0.06 if moving else 0.0), 0.0), delta * 9.0)
	_apply_bone_euler(s, "Head", Vector3(-0.18, sin(t * 1.9) * 0.16, 0.14 + sin(t * 0.9) * 0.08), delta * 7.0)

	# Alternating limping legs
	_apply_bone_euler(s, "UpperLeg.L", Vector3(sin(ph) * leg_amp, 0, 0), delta * 12.0)
	_apply_bone_euler(s, "LowerLeg.L", Vector3(maxf(0.0, -sin(ph)) * leg_amp * 0.95, 0, 0), delta * 12.0)
	_apply_bone_euler(s, "UpperLeg.R", Vector3(-sin(ph) * leg_amp, 0, 0), delta * 12.0)
	_apply_bone_euler(s, "LowerLeg.R", Vector3(maxf(0.0, sin(ph)) * leg_amp * 0.95, 0, 0), delta * 12.0)

	# Left arm holds flickering lantern steady in front
	_apply_bone_euler(s, "UpperArm.L", Vector3(-0.92 + sin(ph) * 0.08, 0, -0.18), delta * 10.0)
	_apply_bone_euler(s, "LowerArm.L", Vector3(-0.52, 0, 0), delta * 10.0)

	# Right arm holds cane ready (raised higher while chasing!)
	var cane_raise := -1.15 if mode == "run" else (-0.42 + sin(ph) * 0.22)
	_apply_bone_euler(s, "UpperArm.R", Vector3(cane_raise, 0, 0.18), delta * 10.0)
	_apply_bone_euler(s, "LowerArm.R", Vector3(-0.35, 0, 0), delta * 10.0)


func _apply_bone_euler(s: Skeleton3D, bone_name: String, euler_rad: Vector3, weight: float) -> void:
	if not _bone_idx.has(bone_name):
		return
	var idx: int = _bone_idx[bone_name]
	var base: Quaternion = _base_rot[bone_name]
	var delta_q := Quaternion.from_euler(euler_rad)
	var target := base * delta_q
	var cur := s.get_bone_pose_rotation(idx)
	s.set_bone_pose_rotation(idx, cur.slerp(target, minf(1.0, weight)))


func _has_clear_body_line(target_pos: Vector3) -> bool:
	var space := get_world_3d().direct_space_state
	for y_off in [0.55, 1.2]:
		var a := global_position + Vector3(0, y_off, 0)
		var b := target_pos + Vector3(0, y_off, 0)
		var q := PhysicsRayQueryParameters3D.create(a, b)
		q.exclude = [self, player]
		q.collision_mask = 1
		if not space.intersect_ray(q).is_empty():
			return false
	return true


func _can_see_point(pt: Vector3, max_dist: float) -> bool:
	var origin := global_position + Vector3(0, 1.52, 0)
	var to_pt := pt - origin
	var dist := to_pt.length()
	if dist > max_dist or absf(to_pt.y) > 2.4:
		return false
	var fwd := Vector3(sin(rotation.y), 0, cos(rotation.y))
	if dist > 2.5 and fwd.dot(Vector3(to_pt.x, 0, to_pt.z).normalized()) < -0.15:
		return false
	var space := get_world_3d().direct_space_state
	var q := PhysicsRayQueryParameters3D.create(origin, pt)
	q.exclude = [self, player]
	q.collision_mask = 1
	return space.intersect_ray(q).is_empty()


func _nearest_waypoint(pos: Vector3) -> String:
	var best := ""
	var best_d := 99999.0
	for id in waypoints.keys():
		var wp_pos: Vector3 = waypoints[id]["pos"]
		var dy := absf(wp_pos.y - pos.y)
		var d := wp_pos.distance_to(pos) + dy * 3.0
		if d < best_d:
			best_d = d
			best = id
	return best


func _pick_new_patrol_target() -> void:
	if waypoints.is_empty():
		return
	var keys := waypoints.keys()
	var target: String = keys[randi() % keys.size()]
	if target == _target_node_id and keys.size() > 1:
		target = keys[(keys.find(target) + 1) % keys.size()]
	_target_node_id = target
	_build_path_between(_nearest_waypoint(global_position), target)


func _build_path_to_position(dest: Vector3) -> void:
	var start_wp := _nearest_waypoint(global_position)
	var end_wp := _nearest_waypoint(dest)
	_build_path_between(start_wp, end_wp)
	# Append final exact position only if it is on the same floor and directly visible from last waypoint!
	if not _current_path.is_empty():
		var last_wp := _current_path[_current_path.size() - 1]
		if absf(last_wp.y - dest.y) < 0.8:
			var space := get_world_3d().direct_space_state
			var q := PhysicsRayQueryParameters3D.create(last_wp + Vector3(0, 0.9, 0), dest + Vector3(0, 0.9, 0))
			q.exclude = [self, player]
			q.collision_mask = 1
			if space.intersect_ray(q).is_empty():
				_current_path.append(dest)


func _build_path_between(start_id: String, end_id: String) -> void:
	_current_path.clear()
	_path_idx = 0
	if start_id.is_empty() or end_id.is_empty() or not waypoints.has(start_id):
		return
	var queue: Array[String] = [start_id]
	var came_from: Dictionary = {start_id: ""}
	while not queue.is_empty():
		var cur: String = queue.pop_front()
		if cur == end_id:
			break
		var links: Array = waypoints[cur]["links"]
		for nxt in links:
			if not came_from.has(nxt) and waypoints.has(nxt):
				came_from[nxt] = cur
				queue.append(nxt)
	if not came_from.has(end_id):
		_current_path.append(waypoints[end_id]["pos"])
		return
	var rev: Array[Vector3] = []
	var step := end_id
	while not step.is_empty():
		rev.append(waypoints[step]["pos"])
		step = came_from[step]
	rev.reverse()
	_current_path = rev


func _get_next_path_point() -> Vector3:
	if _path_idx < _current_path.size():
		return _current_path[_path_idx]
	return global_position
