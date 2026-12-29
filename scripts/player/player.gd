class_name PlayerController
extends CharacterBody3D

## First-person survival horror player supporting Android touch controls + PC keyboard/mouse.

signal prompt_changed(text: String)
signal hide_state_changed(is_hiding: bool, spot_name: String)
signal damage_flash_triggered()

const WALK_SPEED := 3.6
const SPRINT_SPEED := 5.7
const CROUCH_SPEED := 1.95
const GRAVITY := 18.0
const STAND_EYE_Y := 1.62
const CROUCH_EYE_Y := 0.92
const INTERACT_DIST := 3.2

@onready var head: Node3D = $Head
@onready var camera: Camera3D = $Head/Camera3D
@onready var flashlight: SpotLight3D = $Head/Camera3D/Flashlight
@onready var interact_ray: RayCast3D = $Head/Camera3D/InteractRay
@onready var hand_weapon: Node3D = $Head/Camera3D/HandWeapon
@onready var collider: CollisionShape3D = $CollisionShape3D

var _yaw: float = 0.0
var _pitch: float = 0.0
var _touch_move: Vector2 = Vector2.ZERO
var _is_crouching: bool = false
var _is_sprinting: bool = false
var _step_timer: float = 0.0
var _bob_time: float = 0.0
var _swing_timer: float = 0.0

var _current_target: Interactable = null
var _active_hiding_spot: HidingSpot = null
var _pre_hide_pos: Vector3 = Vector3.ZERO
var _spotted_while_hiding: bool = false
var spawn_position: Vector3 = Vector3(0, 0.2, 0)
var spawn_yaw: float = 0.0


func _ready() -> void:
	add_to_group("player")
	spawn_position = global_position
	spawn_yaw = rotation.y
	_yaw = rotation.y
	interact_ray.target_position = Vector3(0, 0, -INTERACT_DIST)
	_apply_flashlight()
	GameState.inventory_changed.connect(_refresh_hand_visual)
	_refresh_hand_visual()


func reset_to_spawn(pos: Vector3, yaw_rad: float = 0.0) -> void:
	if _active_hiding_spot:
		exit_hide()
	spawn_position = pos
	spawn_yaw = yaw_rad
	global_position = pos
	velocity = Vector3.ZERO
	_yaw = yaw_rad
	_pitch = 0.0
	rotation.y = 0.0
	head.rotation = Vector3(0, _yaw, 0)
	camera.rotation = Vector3(_pitch, 0, 0)
	_is_crouching = false
	_is_sprinting = false
	GameState.is_hiding = false


func set_move_input(vec: Vector2) -> void:
	_touch_move = vec.limit_length(1.0)


func add_look_delta(dx: float, dy: float) -> void:
	if GameState.is_cutscene or GameState.is_paused:
		return
	var sens := GameState.sensitivity * 0.012
	_yaw -= dx * sens
	var limit := 0.55 if _active_hiding_spot else 1.25
	_pitch = clampf(_pitch - dy * sens, -limit, limit)


func trigger_crouch() -> void:
	if _active_hiding_spot or GameState.is_cutscene:
		return
	_is_crouching = not _is_crouching
	if _is_crouching:
		_is_sprinting = false


func trigger_sprint() -> void:
	if _active_hiding_spot or GameState.is_cutscene:
		return
	_is_sprinting = not _is_sprinting
	if _is_sprinting:
		_is_crouching = false


func trigger_flashlight() -> void:
	if GameState.flashlight_battery <= 0.2 and not GameState.flashlight_on:
		GameState.toast_requested.emit("Torch ki battery khatam! Nayi battery dhoondho.")
		return
	GameState.flashlight_on = not GameState.flashlight_on
	AudioManager.play_sfx("click", -6.0, 1.0 if GameState.flashlight_on else 0.85)
	_apply_flashlight()


func trigger_interact() -> void:
	if GameState.is_cutscene or GameState.is_paused:
		return
	if _active_hiding_spot:
		exit_hide()
		return
	if _current_target and is_instance_valid(_current_target):
		_current_target.interact(self)


func trigger_use_item() -> void:
	if GameState.is_cutscene or GameState.is_paused or _active_hiding_spot:
		return
	var item := GameState.get_selected_item()
	if item == "crowbar":
		_swing_timer = 0.28
		AudioManager.play_sfx("footstep", -4.0, 0.55)
		_emit_noise(12.0, "weapon")
		var hit_dadi := _ray_find_dadi(3.1)
		if hit_dadi:
			AudioManager.play_sfx("weapon_hit", -1.0, 0.92)
			hit_dadi.stun_for(GameState.get_dadi_stun_duration())
			GameState.toast_requested.emit("BOOM! Dadi %d second ke liye behosh ho gayi!" % int(GameState.get_dadi_stun_duration()))
		else:
			GameState.toast_requested.emit("Crowbar ghumaya — Dadi paas nahi thi.")
	elif item == "stun_gun":
		if GameState.stun_ammo <= 0:
			GameState.toast_requested.emit("Stun Darts khatam! Ghar mein dhoondho.")
			AudioManager.play_sfx("click", -5.0, 0.6)
			return
		GameState.stun_ammo -= 1
		GameState.inventory_changed.emit()
		_swing_timer = 0.22
		AudioManager.play_sfx("weapon_hit", -2.0, 1.45)
		_emit_noise(20.0, "gunshot")
		var target := _ray_find_dadi(16.0)
		if target:
			target.stun_for(GameState.get_dadi_stun_duration() + 10.0)
			GameState.toast_requested.emit("DIRECT HIT! Dadi behosh ho gayi! Bhaago!")
		else:
			GameState.toast_requested.emit("Dart miss ho gaya! (%d bache)" % GameState.stun_ammo)
	elif not item.is_empty():
		# Convenience: if looking at an interactable, use triggers it
		trigger_interact()


func trigger_throw_decoy() -> void:
	if GameState.is_cutscene or GameState.is_paused or _active_hiding_spot:
		return
	if GameState.decoy_count <= 0:
		GameState.toast_requested.emit("Koi bottle nahi bachi! Kitchen ya Basement mein dekho.")
		return
	GameState.decoy_count -= 1
	GameState.inventory_changed.emit()
	var fwd := -camera.global_transform.basis.z.normalized()
	var land_pos := global_position + fwd * 8.0
	var space := get_world_3d().direct_space_state
	var q := PhysicsRayQueryParameters3D.create(camera.global_position, camera.global_position + fwd * 9.5)
	q.exclude = [self]
	var hit := space.intersect_ray(q)
	if not hit.is_empty():
		land_pos = hit["position"]
	AudioManager.play_sfx("glass_break", -2.0, randf_range(0.9, 1.15))
	get_tree().call_group("dadi", "on_sound_heard", land_pos, 26.0, "decoy")
	GameState.toast_requested.emit("Bottle phenki! Dadi us awaaz ki taraf jayegi.")


func trigger_drop() -> void:
	if GameState.is_cutscene or GameState.is_paused:
		return
	var item := GameState.get_selected_item()
	if item.is_empty():
		return
	GameState.remove_item(item)
	_emit_noise(15.0, "drop")
	AudioManager.play_sfx("door_slam", -14.0, 1.6)
	# Notify world to respawn dropped item at feet
	get_tree().call_group("world_root", "spawn_dropped_item", item, global_position + (-camera.global_transform.basis.z * 0.9) + Vector3(0, 0.35, 0))
	GameState.toast_requested.emit("Chhod diya: %s (awaaz hui!)" % StoryData.get_item_name(item))


func toggle_hide(spot: HidingSpot) -> void:
	if _active_hiding_spot == spot:
		exit_hide()
		return
	if _active_hiding_spot != null:
		return
	_active_hiding_spot = spot
	spot.occupied_by = self
	_pre_hide_pos = global_position
	GameState.is_hiding = true
	collider.disabled = true
	global_position = spot.get_hide_world_pos()
	var look_dir := spot.get_look_forward()
	_yaw = atan2(-look_dir.x, -look_dir.z)
	_pitch = -0.05 if spot.is_under_bed else 0.0
	AudioManager.play_sfx("door_creak", -12.0, 1.2)
	# Check if Dadi actively had line-of-sight
	_spotted_while_hiding = false
	var dadis := get_tree().get_nodes_in_group("dadi")
	for d in dadis:
		if d.has_method("did_see_player_hide") and d.did_see_player_hide(global_position):
			_spotted_while_hiding = true
	hide_state_changed.emit(true, spot.spot_name)
	if _spotted_while_hiding:
		GameState.toast_requested.emit("Khatra! Dadi ne shayad tumhe chhupte dekh liya!")
	else:
		GameState.toast_requested.emit("Chhup gaye (%s). Shaant raho!" % spot.spot_name)


func exit_hide() -> void:
	if not _active_hiding_spot:
		return
	var spot := _active_hiding_spot
	spot.occupied_by = null
	_active_hiding_spot = null
	GameState.is_hiding = false
	collider.disabled = false
	global_position = spot.get_exit_world_pos()
	_spotted_while_hiding = false
	hide_state_changed.emit(false, "")
	AudioManager.play_sfx("door_creak", -13.0, 1.0)


func is_hiding_safe() -> bool:
	return _active_hiding_spot != null and not _spotted_while_hiding


func on_caught_by_dadi() -> void:
	if _active_hiding_spot:
		exit_hide()
	damage_flash_triggered.emit()
	AudioManager.play_sfx("jumpscare", -1.0)


func _ray_find_dadi(max_dist: float) -> Node:
	var origin := camera.global_position
	var fwd := -camera.global_transform.basis.z.normalized()
	var dadis := get_tree().get_nodes_in_group("dadi")
	for d in dadis:
		if d is Node3D:
			var target_pos: Vector3 = d.global_position + Vector3(0, 1.25, 0)
			var to_d := target_pos - origin
			var dist := to_d.length()
			if dist <= max_dist:
				var dot := fwd.dot(to_d.normalized())
				if dot > 0.86:
					return d
	return null


func _apply_flashlight() -> void:
	if flashlight:
		flashlight.visible = GameState.flashlight_on and GameState.flashlight_battery > 0.0


func _refresh_hand_visual() -> void:
	if not hand_weapon:
		return
	for c in hand_weapon.get_children():
		c.queue_free()
	var item := GameState.get_selected_item()
	if item.is_empty():
		return
	var mi := MeshInstance3D.new()
	if item == "crowbar":
		var bm := BoxMesh.new()
		bm.size = Vector3(0.05, 0.05, 0.62)
		mi.mesh = bm
		mi.material_override = TextureFactory.get_solid(Color(0.55, 0.16, 0.12), 0.45, 0.7)
		mi.rotation_degrees = Vector3(-18, 12, 0)
	elif item == "stun_gun":
		var bm := BoxMesh.new()
		bm.size = Vector3(0.07, 0.11, 0.34)
		mi.mesh = bm
		mi.material_override = TextureFactory.get_solid(Color(0.22, 0.24, 0.28), 0.35, 0.85, Color(0.2, 0.75, 1.0), 0.4)
	else:
		var bm := BoxMesh.new()
		bm.size = Vector3(0.11, 0.09, 0.18)
		mi.mesh = bm
		var col := Color(0.85, 0.72, 0.28) if "key" in item else Color(0.65, 0.62, 0.56)
		mi.material_override = TextureFactory.get_solid(col, 0.45, 0.5)
	hand_weapon.add_child(mi)


func _emit_noise(radius: float, tag: String) -> void:
	get_tree().call_group("dadi", "on_sound_heard", global_position, radius, tag)


func _input(event: InputEvent) -> void:
	if GameState.is_cutscene or GameState.is_paused:
		return
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		add_look_delta(event.relative.x * 1.4, event.relative.y * 1.4)
	elif event.is_action_pressed("interact"):
		trigger_interact()
	elif event.is_action_pressed("use_item"):
		trigger_use_item()
	elif event.is_action_pressed("flashlight"):
		trigger_flashlight()
	elif event.is_action_pressed("crouch"):
		trigger_crouch()
	elif event.is_action_pressed("drop_item"):
		trigger_drop()


func _physics_process(delta: float) -> void:
	if GameState.is_cutscene or GameState.is_paused:
		return

	# Flashlight battery drain
	if GameState.flashlight_on:
		GameState.flashlight_battery = maxf(0.0, GameState.flashlight_battery - delta * 0.42)
		if GameState.flashlight_battery <= 0.0:
			GameState.flashlight_on = false
			AudioManager.play_sfx("click", -6.0, 0.7)
			GameState.toast_requested.emit("Torch ki battery khatam ho gayi!")
		_apply_flashlight()

	# Smooth camera orientation
	head.rotation = Vector3(0, _yaw, 0)
	camera.rotation = Vector3(_pitch, 0, 0)

	# Weapon swing feedback
	if _swing_timer > 0.0:
		_swing_timer = maxf(0.0, _swing_timer - delta)
		hand_weapon.rotation_degrees.x = -sin(_swing_timer * 12.0) * 32.0
	else:
		hand_weapon.rotation_degrees.x = lerpf(hand_weapon.rotation_degrees.x, 0.0, delta * 10.0)

	# Update raycast prompt
	_update_interact_target()

	if _active_hiding_spot:
		head.position.y = lerpf(head.position.y, 0.15 if _active_hiding_spot.is_under_bed else 0.05, delta * 8.0)
		return

	# Movement input (merge touch joystick + keyboard)
	var input_vec := _touch_move
	var kb := Input.get_vector("move_left", "move_right", "move_forward", "move_backward")
	if kb.length() > 0.05:
		input_vec = kb
	var sprinting := _is_sprinting or Input.is_action_pressed("sprint")
	if _is_crouching:
		sprinting = false

	var basis_fwd := Vector3(-sin(_yaw), 0, -cos(_yaw))
	var basis_right := Vector3(cos(_yaw), 0, -sin(_yaw))
	var move_dir := (basis_right * input_vec.x + basis_fwd * (-input_vec.y)).normalized()

	var spd := CROUCH_SPEED if _is_crouching else (SPRINT_SPEED if sprinting else WALK_SPEED)
	if input_vec.length() > 0.05:
		var strength := clampf(input_vec.length(), 0.25, 1.0)
		velocity.x = move_dir.x * spd * strength
		velocity.z = move_dir.z * spd * strength
	else:
		velocity.x = move_toward(velocity.x, 0.0, delta * 18.0)
		velocity.z = move_toward(velocity.z, 0.0, delta * 18.0)

	if not is_on_floor():
		velocity.y -= GRAVITY * delta
	elif velocity.y < 0.0:
		velocity.y = -0.5

	move_and_slide()

	# Smooth eye height & head bob
	var target_eye := CROUCH_EYE_Y if _is_crouching else STAND_EYE_Y
	var horiz_spd := Vector2(velocity.x, velocity.z).length()
	var bob_y := 0.0
	if horiz_spd > 0.35 and is_on_floor():
		_bob_time += delta * (10.5 if sprinting else (5.0 if _is_crouching else 7.8))
		bob_y = sin(_bob_time) * (0.055 if sprinting else 0.032)
		_step_timer -= delta
		if _step_timer <= 0.0:
			_step_timer = 0.33 if sprinting else (0.68 if _is_crouching else 0.48)
			AudioManager.play_sfx("footstep", -8.0 if sprinting else (-19.0 if _is_crouching else -13.0), randf_range(0.82, 1.16))
			if sprinting:
				_emit_noise(16.0, "sprint")
			elif not _is_crouching:
				_emit_noise(6.2, "walk")
	else:
		_bob_time = 0.0
		_step_timer = 0.1

	head.position.y = lerpf(head.position.y, target_eye + bob_y, delta * 9.0)


func _update_interact_target() -> void:
	if _active_hiding_spot:
		_current_target = null
		prompt_changed.emit("Bahar niklo (%s)" % _active_hiding_spot.spot_name)
		return
	var found: Interactable = null
	if interact_ray.is_colliding():
		var col := interact_ray.get_collider()
		if col is Interactable and col.is_enabled:
			found = col
	_current_target = found
	prompt_changed.emit(found.get_prompt(self) if found else "")
