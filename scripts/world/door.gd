class_name HaveliDoor
extends Interactable

## Hinged wooden door with smooth swing animation, key locking, studio SFX,
## and automatic collision release when open so neither Player nor Dadi snags on hinges.

@export var door_label: String = "Darwaza"
@export var required_key: String = ""
@export var unlock_flag: String = ""
@export var is_open: bool = false
@export var open_angle_deg: float = 92.0
@export var is_main_exit: bool = false

var _pivot: Node3D
var _col_shape: CollisionShape3D = null
var _target_angle: float = 0.0
var _is_locked: bool = false


func setup_door(pivot: Node3D, label: String, key_id: String = "", flag_name: String = "", open_deg: float = 92.0) -> void:
	_pivot = pivot
	door_label = label
	required_key = key_id
	unlock_flag = flag_name
	open_angle_deg = open_deg
	_is_locked = not required_key.is_empty()
	_col_shape = get_node_or_null("CollisionShape3D") as CollisionShape3D
	_refresh_prompt()


func _process(delta: float) -> void:
	if _pivot:
		var cur := _pivot.rotation_degrees.y
		_pivot.rotation_degrees.y = lerpf(cur, _target_angle, minf(1.0, delta * 5.8))


func _refresh_prompt() -> void:
	if is_main_exit:
		prompt_text = "Main Door (%d/4 Locks khule)" % GameState.get_main_door_progress()
	elif _is_locked:
		prompt_text = "%s [LOCKED: %s]" % [door_label, StoryData.get_item_name(required_key)]
	else:
		prompt_text = "%s (%s)" % [door_label, "Band karo" if is_open else "Kholo"]


func get_prompt(_player: Node) -> String:
	_refresh_prompt()
	return prompt_text


func is_locked() -> bool:
	return _is_locked


func interact(_player: Node) -> void:
	if is_main_exit:
		if GameState.get_main_door_progress() >= 4:
			AudioManager.play_sfx("door_creak", -2.5)
			GameState.ending_triggered.emit("main_door")
		else:
			AudioManager.play_sfx("door_locked", -6.0, randf_range(0.92, 1.05))
			GameState.toast_requested.emit("Main Door abhi band hai! (%d/4 taale khule)" % GameState.get_main_door_progress())
		return

	if _is_locked:
		if GameState.has_item(required_key):
			_is_locked = false
			if not unlock_flag.is_empty() and unlock_flag in GameState:
				GameState.set(unlock_flag, true)
			GameState.remove_item(required_key)
			AudioManager.play_sfx("unlock", -3.0)
			GameState.toast_requested.emit("%s khul gaya!" % door_label)
			emit_sound(global_position, 14.0, "unlock")
			toggle_open()
		else:
			AudioManager.play_sfx("door_locked", -6.0, 0.92)
			GameState.toast_requested.emit("Iske liye chahiye: %s" % StoryData.get_item_name(required_key))
			return
	else:
		toggle_open()


func toggle_open() -> void:
	is_open = not is_open
	_target_angle = open_angle_deg if is_open else 0.0
	if _col_shape:
		# Keep raycast selectable when closed; allow clean pass-through when swung open
		collision_layer = 1 if not is_open else 8
	AudioManager.play_sfx("door_creak" if is_open else "door_slam", -6.5 if is_open else -11.0, randf_range(0.88, 1.12))
	emit_sound(global_position, 11.0, "door")
	_refresh_prompt()


func force_open_by_ai() -> void:
	if not _is_locked and not is_open and not is_main_exit:
		is_open = true
		_target_angle = open_angle_deg
		collision_layer = 8
		AudioManager.play_sfx("door_creak", -9.0, 0.8)
