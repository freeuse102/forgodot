class_name PickupItem
extends Interactable

## Collectible CC0 GLB tool, key, weapon, supply, or story note with gentle hover/rotation.

@export var item_id: String = ""
@export var note_id: String = ""
@export var is_note: bool = false

var _visual: Node3D
var _base_y: float = 0.0
var _t: float = 0.0


func setup_item(id: String, visual: Node3D) -> void:
	item_id = id
	is_note = false
	_visual = visual
	_base_y = visual.position.y
	prompt_text = "Uthao: %s" % StoryData.get_item_name(id)


func setup_note(nid: String, title: String, visual: Node3D) -> void:
	note_id = nid
	is_note = true
	_visual = visual
	_base_y = visual.position.y
	prompt_text = "Padho: %s" % title


func _ready() -> void:
	super._ready()
	_t = randf() * 6.28


func _process(delta: float) -> void:
	if _visual:
		_t += delta * 2.1
		_visual.position.y = _base_y + sin(_t) * 0.028
		_visual.rotation.y += delta * 0.55


func interact(_player: Node) -> void:
	if is_note:
		AudioManager.play_sfx("note_pickup", -4.0, randf_range(0.95, 1.06))
		GameState.collect_note(note_id)
		var notes := StoryData.get_notes()
		if notes.has(note_id):
			var info: Dictionary = notes[note_id]
			GameState.subtitle_requested.emit(str(info["title"]), str(info["body"]), 9.0)
		queue_free()
		return

	if GameState.add_item(item_id):
		if "key" in item_id:
			AudioManager.play_sfx("pickup", -3.0, randf_range(0.95, 1.12))
		else:
			AudioManager.play_sfx("metal_hit", -12.0, randf_range(1.15, 1.35))
		GameState.toast_requested.emit("Mila: %s — %s" % [StoryData.get_item_name(item_id), StoryData.get_item_hint(item_id)])
		emit_sound(global_position, 5.5, "pickup")
		queue_free()
