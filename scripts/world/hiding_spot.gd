class_name HidingSpot
extends Interactable

## Under-bed, Almari (wardrobe), or Crate hiding spot with smooth camera transition.

@export var spot_name: String = "Almari"
@export var hide_offset: Vector3 = Vector3(0, 1.25, 0.0)
@export var exit_offset: Vector3 = Vector3(0, 0, 1.35)
@export var is_under_bed: bool = false

var occupied_by: Node = null


func setup_spot(label: String, hide_local: Vector3, exit_local: Vector3, under_bed: bool = false) -> void:
	spot_name = label
	hide_offset = hide_local
	exit_offset = exit_local
	is_under_bed = under_bed
	prompt_text = "Chhupo (%s)" % spot_name


func get_prompt(_player: Node) -> String:
	if occupied_by != null:
		return "Bahar niklo (%s)" % spot_name
	return "Chhupo (%s)" % spot_name


func get_hide_world_pos() -> Vector3:
	return global_transform * hide_offset


func get_exit_world_pos() -> Vector3:
	return global_transform * exit_offset


func get_look_forward() -> Vector3:
	return (global_transform.basis * exit_offset.normalized()).normalized()


func interact(player: Node) -> void:
	if player.has_method("toggle_hide"):
		player.toggle_hide(self)
