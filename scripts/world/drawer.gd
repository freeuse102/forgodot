class_name HaveliDrawer
extends Interactable

## Interactive drawer, cabinet, or locked safe that slides/opens to reveal hidden items.

@export var label: String = "Drawer"
@export var required_key: String = ""
@export var requires_safe_code: bool = false
@export var slide_offset: Vector3 = Vector3(0, 0, 0.42)

var is_open: bool = false
var _closed_pos: Vector3
var _target_pos: Vector3
var _mesh_root: Node3D
var _is_locked: bool = false


func setup_drawer(mesh_root: Node3D, drawer_label: String, slide: Vector3, key_id: String = "") -> void:
	_mesh_root = mesh_root
	label = drawer_label
	slide_offset = slide
	required_key = key_id
	_closed_pos = mesh_root.position
	_target_pos = _closed_pos
	_is_locked = not required_key.is_empty()
	_refresh()


func _process(delta: float) -> void:
	if _mesh_root:
		_mesh_root.position = _mesh_root.position.lerp(_target_pos, minf(1.0, delta * 6.5))


func _refresh() -> void:
	if _is_locked:
		prompt_text = "%s [LOCKED: %s]" % [label, StoryData.get_item_name(required_key)]
	else:
		prompt_text = "%s (%s)" % [label, "Band karo" if is_open else "Kholo"]


func get_prompt(_player: Node) -> String:
	_refresh()
	return prompt_text


func interact(_player: Node) -> void:
	if _is_locked:
		if GameState.has_item(required_key):
			_is_locked = false
			GameState.remove_item(required_key)
			AudioManager.play_sfx("unlock", -5.0)
			GameState.toast_requested.emit("%s khul gaya!" % label)
			emit_sound(global_position, 13.0, "safe")
		else:
			GameState.toast_requested.emit("Locked! Chahiye: %s" % StoryData.get_item_name(required_key))
			AudioManager.play_sfx("click", -6.0, 0.7)
			return
	is_open = not is_open
	_target_pos = (_closed_pos + slide_offset) if is_open else _closed_pos
	AudioManager.play_sfx("door_creak", -12.0, 1.45 if is_open else 1.2)
	emit_sound(global_position, 7.5, "drawer")
	_refresh()
