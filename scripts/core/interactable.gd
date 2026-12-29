class_name Interactable
extends StaticBody3D

## Base class for all interactive props (doors, drawers, items, hiding spots, locks, notes).

@export var prompt_text: String = "Interact"
@export var is_enabled: bool = true


func _ready() -> void:
	add_to_group("interactable")


func get_prompt(_player: Node) -> String:
	return prompt_text if is_enabled else ""


func interact(_player: Node) -> void:
	pass


func emit_sound(pos: Vector3, radius: float, tag: String = "object") -> void:
	get_tree().call_group("dadi", "on_sound_heard", pos, radius, tag)
