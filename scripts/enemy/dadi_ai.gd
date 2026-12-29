class_name DadiAI
extends CharacterBody3D

## Granny-style multi-floor hunter AI using a deterministic waypoint graph spanning
## Basement, Ground Floor, First Floor, and Backyard — zero NavMesh baking failures!

signal player_caught()
signal danger_updated(danger: float, chasing: bool)

enum State { PATROL, INVESTIGATE, CHASE, SEARCH, STUNNED }

var state: State = State.PATROL
var player: PlayerController = null

# Waypoint graph: id -> { "pos": Vector3, "links": Array[String] }
var waypoints: Dictionary = {}
var _current_path: Array[Vector3] = []
var _path_idx: int = 0
var _target_node_id: String = ""
var _state_timer: float = 0.0
var _stun_timer: float = 0.0
var _step_timer: float = 0.0
var _walk_bob: float = 0.0
var _last_seen_pos: Vector3 = Vector3.ZERO
var _catch_cooldown: float = 0.0

var _visual_root: Node3D
var _lantern_light: OmniLight3D
var _left_leg: Node3D
var _right_leg: Node3D
var _head_node: Node3D


func _ready() -> void:
	add_to_group("dadi")
	_build_dadi_mesh()


func setup_ai(p: PlayerController, wp_graph: Dictionary, start_wp: String) -> void:
	player = p
	waypoints = wp_graph
	_target_node_id = start_wp
	if waypoints.has(start_wp):
		global_position = waypoints[start_wp]["pos"]
	_pick_new_patrol_target()


func _build_dadi_mesh() -> void:
	_visual_root = Node3D.new()
	add_child(_visual_root)

	var saree_mat := TextureFactory.get_solid(Color(0.24, 0.09, 0.11), 0.92, 0.0)
	var shawl_mat := TextureFactory.get_solid(Color(0.14, 0.12, 0.11), 0.95, 0.0)
	var skin_mat := TextureFactory.get_solid(Color(0.56, 0.50, 0.44), 0.85, 0.0)
	var hair_mat := TextureFactory.get_solid(Color(0.76, 0.75, 0.72), 0.95, 0.0)
	var eye_mat := TextureFactory.get_solid(Color(1.0, 0.9, 0.55), 0.1, 0.0, Color(1.0, 0.25, 0.12), 4.0)
	var wood_mat := TextureFactory.get_pbr("wood_wall_old", Vector3(1, 1, 1), 0.8)

	# Skirt / saree lower dress
	var dress := MeshInstance3D.new()
	var dm := CylinderMesh.new()
	dm.top_radius = 0.24
	dm.bottom_radius = 0.36
	dm.height = 1.05
	dress.mesh = dm
	dress.material_override = saree_mat
	dress.position = Vector3(0, 0.56, 0)
	_visual_root.add_child(dress)

	# Legs (subtle sway)
	_left_leg = Node3D.new()
	_left_leg.position = Vector3(-0.1, 0.22, 0)
	_right_leg = Node3D.new()
	_right_leg.position = Vector3(0.1, 0.22, 0)
	_visual_root.add_child(_left_leg)
	_visual_root.add_child(_right_leg)

	# Hunched torso + shawl
	var torso := MeshInstance3D.new()
	var tm := BoxMesh.new()
	tm.size = Vector3(0.46, 0.58, 0.32)
	torso.mesh = tm
	torso.material_override = shawl_mat
	torso.position = Vector3(0, 1.24, 0.06)
	torso.rotation_degrees = Vector3(18, 0, 0)
	_visual_root.add_child(torso)

	# Head
	_head_node = Node3D.new()
	_head_node.position = Vector3(0, 1.60, 0.14)
	_visual_root.add_child(_head_node)

	var skull := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.155
	sm.height = 0.33
	skull.mesh = sm
	skull.material_override = skin_mat
	_head_node.add_child(skull)

	# White hair bun
	var bun := MeshInstance3D.new()
	var bm := SphereMesh.new()
	bm.radius = 0.11
	bm.height = 0.20
	bun.mesh = bm
	bun.material_override = hair_mat
	bun.position = Vector3(0, 0.06, -0.14)
	_head_node.add_child(bun)

	# Glowing eerie eyes
	for sx in [-0.055, 0.055]:
		var eye := MeshInstance3D.new()
		var em := SphereMesh.new()
		em.radius = 0.025
		em.height = 0.05
		eye.mesh = em
		eye.material_override = eye_mat
		eye.position = Vector3(sx, 0.02, 0.135)
		_head_node.add_child(eye)

	# Right arm holding wooden cane/club
	var cane := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.028
	cm.bottom_radius = 0.036
	cm.height = 0.95
	cane.mesh = cm
	cane.material_override = wood_mat
	cane.position = Vector3(0.32, 0.88, 0.28)
	cane.rotation_degrees = Vector3(-42, 0, -10)
	_visual_root.add_child(cane)

	# Left arm holding eerie flickering lantern
	var lantern := MeshInstance3D.new()
	var lm := BoxMesh.new()
	lm.size = Vector3(0.12, 0.20, 0.12)
	lantern.mesh = lm
	lantern.material_override = TextureFactory.get_solid(Color(1.0, 0.55, 0.2), 0.2, 0.1, Color(1.0, 0.35, 0.08), 3.0)
	lantern.position = Vector3(-0.33, 1.05, 0.28)
	_visual_root.add_child(lantern)

	_lantern_light = FlickeringLight.new()
	_lantern_light.position = Vector3(-0.33, 1.05, 0.32)
	_lantern_light.light_color = Color(1.0, 0.42, 0.18)
	_lantern_light.light_energy = 1.9
	_lantern_light.omni_range = 7.5
	_lantern_light.omni_attenuation = 1.6
	_visual_root.add_child(_lantern_light)


func on_sound_heard(sound_pos: Vector3, radius: float, tag: String = "") -> void:
	if state == State.STUNNED or GameState.difficulty == GameState.Difficulty.PRACTICE:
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
	if state == State.STUNNED:
		return false
	return _can_see_point(hide_pos, 11.0)


func stun_for(seconds: float) -> void:
	state = State.STUNNED
	_stun_timer = seconds
	velocity = Vector3.ZERO
	danger_updated.emit(0.0, false)


func reset_for_new_night(wp_id: String) -> void:
	state = State.PATROL
	_stun_timer = 0.0
	_catch_cooldown = 3.0
	_visual_root.rotation_degrees = Vector3.ZERO
	_visual_root.position = Vector3.ZERO
	if waypoints.has(wp_id):
		global_position = waypoints[wp_id]["pos"]
		_target_node_id = wp_id
	_pick_new_patrol_target()


func _physics_process(delta: float) -> void:
	if GameState.is_cutscene or GameState.is_paused or player == null:
		return

	if _catch_cooldown > 0.0:
		_catch_cooldown -= delta

	if GameState.difficulty == GameState.Difficulty.PRACTICE:
		danger_updated.emit(0.0, false)
		return

	if state == State.STUNNED:
		_stun_timer -= delta
		_visual_root.rotation_degrees.x = lerpf(_visual_root.rotation_degrees.x, -86.0, delta * 6.0)
		_visual_root.position.y = lerpf(_visual_root.position.y, 0.2, delta * 6.0)
		_lantern_light.light_energy = 0.3
		if _stun_timer <= 0.0:
			state = State.PATROL
			_lantern_light.light_energy = 1.9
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
		sees_player = _can_see_point(player.global_position + Vector3(0, 1.1, 0), sight_range)

	# State transitions
	if sees_player:
		if state != State.CHASE:
			AudioManager.play_sfx("whisper", -5.0, 0.85)
		state = State.CHASE
		_last_seen_pos = player.global_position
		_state_timer = 5.5
	elif state == State.CHASE:
		_state_timer -= delta
		if _state_timer <= 0.0:
			state = State.SEARCH
			_state_timer = 6.0
			_build_path_to_position(_last_seen_pos)

	# Danger tension value for heartbeat/vignette
	var danger := clampf(1.0 - (dist_to_player / 18.0), 0.0, 1.0)
	if state == State.CHASE:
		danger = maxf(danger, 0.72)
	danger_updated.emit(danger, state == State.CHASE)

	# Movement decision
	var base_spd := GameState.get_dadi_speed()
	var move_target := global_position
	var spd := base_spd * 0.65

	match state:
		State.CHASE:
			spd = base_spd * 1.05
			if absf(global_position.y - player.global_position.y) < 1.8:
				move_target = player.global_position
			else:
				# Different floor: path via stairs!
				if _current_path.is_empty() or randf() < 0.04:
					_build_path_to_position(player.global_position)
				move_target = _get_next_path_point()
		State.INVESTIGATE:
			spd = base_spd * 0.86
			_state_timer -= delta
			move_target = _get_next_path_point()
			if _state_timer <= 0.0 or global_position.distance_to(_last_seen_pos) < 1.6:
				state = State.SEARCH
				_state_timer = 4.5
		State.SEARCH:
			spd = base_spd * 0.5
			_state_timer -= delta
			rotation.y += sin(_state_timer * 2.5) * delta * 1.8
			if _state_timer <= 0.0:
				state = State.PATROL
				_pick_new_patrol_target()
		State.PATROL:
			spd = base_spd * 0.66
			move_target = _get_next_path_point()
			if _current_path.is_empty() or _path_idx >= _current_path.size():
				_pick_new_patrol_target()

	# Move smoothly toward target (also transitions Y across stairs cleanly!)
	if state != State.SEARCH:
		var delta_pos := move_target - global_position
		var horiz := Vector3(delta_pos.x, 0, delta_pos.z)
		var dist_h := horiz.length()
		if dist_h > 0.25:
			var dir := horiz / dist_h
			global_position.x += dir.x * spd * delta
			global_position.z += dir.z * spd * delta
			# Smooth vertical interpolation so Dadi glides naturally up/down stair ramps
			global_position.y = lerpf(global_position.y, move_target.y, minf(1.0, delta * 3.8))
			var target_yaw := atan2(dir.x, dir.z)
			rotation.y = lerp_angle(rotation.y, target_yaw, minf(1.0, delta * 6.0))

			# Creepy limping bob
			_walk_bob += delta * (9.5 if state == State.CHASE else 6.0)
			_visual_root.position.y = absf(sin(_walk_bob)) * 0.06
			_visual_root.rotation_degrees.z = sin(_walk_bob * 0.5) * 4.5
			_step_timer -= delta
			if _step_timer <= 0.0 and dist_to_player < 15.0:
				_step_timer = 0.42 if state == State.CHASE else 0.72
				var vol := lerpf(-6.0, -24.0, clampf(dist_to_player / 15.0, 0.0, 1.0))
				AudioManager.play_sfx("footstep", vol, 0.62)
		elif _path_idx < _current_path.size():
			_path_idx += 1

	# Open unlocked doors near Dadi
	if _step_timer < 0.05:
		for node in get_tree().get_nodes_in_group("interactable"):
			if node is HaveliDoor and global_position.distance_to(node.global_position) < 2.2:
				node.force_open_by_ai()

	# Catch check
	if _catch_cooldown <= 0.0 and not player.is_hiding_safe():
		if dist_to_player < 1.55 and absf(global_position.y - player.global_position.y) < 1.6:
			_catch_cooldown = 4.0
			player_caught.emit()


func _can_see_point(pt: Vector3, max_dist: float) -> bool:
	var origin := global_position + Vector3(0, 1.55, 0)
	var to_pt := pt - origin
	var dist := to_pt.length()
	if dist > max_dist:
		return false
	if absf(to_pt.y) > 2.6:
		return false
	var fwd := Vector3(sin(rotation.y), 0, cos(rotation.y))
	if dist > 2.5 and fwd.dot(Vector3(to_pt.x, 0, to_pt.z).normalized()) < -0.15:
		return false
	var space := get_world_3d().direct_space_state
	var q := PhysicsRayQueryParameters3D.create(origin, pt)
	q.exclude = [self, player]
	var hit := space.intersect_ray(q)
	return hit.is_empty()


func _nearest_waypoint(pos: Vector3) -> String:
	var best := ""
	var best_d := 99999.0
	for id in waypoints.keys():
		var wp_pos: Vector3 = waypoints[id]["pos"]
		var dy := absf(wp_pos.y - pos.y)
		var d := wp_pos.distance_to(pos) + dy * 2.5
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
	_current_path.append(dest)


func _build_path_between(start_id: String, end_id: String) -> void:
	_current_path.clear()
	_path_idx = 0
	if start_id.is_empty() or end_id.is_empty() or not waypoints.has(start_id):
		return
	# BFS over connected room/stair graph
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
