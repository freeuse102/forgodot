class_name FlickeringLight
extends OmniLight3D

@export var base_energy: float = 1.6
@export var flicker_intensity: float = 0.25
@export var flicker_speed: float = 3.5

var _t: float = 0.0
var _dip_timer: float = 0.0


func _ready() -> void:
	_t = randf() * 100.0
	_dip_timer = randf_range(3.0, 9.0)


func _process(delta: float) -> void:
	_t += delta * flicker_speed
	_dip_timer -= delta
	var n := sin(_t * 1.7) * 0.5 + sin(_t * 4.3) * 0.35 + sin(_t * 9.1) * 0.15
	var energy := base_energy * (1.0 + n * flicker_intensity * 0.45)
	if _dip_timer <= 0.0:
		if _dip_timer > -0.18:
			energy *= 0.22
		else:
			_dip_timer = randf_range(4.0, 11.0)
	light_energy = maxf(0.05, energy)
