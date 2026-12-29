class_name TouchJoystick
extends Control

## Smooth floating Android touch joystick outputting normalized Vector2 (-1..1).

signal moved(vec: Vector2)

@export var max_radius: float = 68.0
var _touch_index: int = -1
var _origin: Vector2 = Vector2.ZERO
var _knob: Vector2 = Vector2.ZERO
var _active: bool = false


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	_origin = size * 0.5
	_knob = _origin


func _draw() -> void:
	var base_c := _origin if _active else size * 0.5
	draw_circle(base_c, max_radius, Color(0.1, 0.1, 0.12, 0.42 if _active else 0.28))
	draw_arc(base_c, max_radius, 0, TAU, 36, Color(0.9, 0.78, 0.55, 0.55 if _active else 0.35), 2.5)
	draw_circle(_knob if _active else base_c, 26.0, Color(0.92, 0.76, 0.48, 0.72 if _active else 0.45))


func _gui_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if event.pressed and _touch_index == -1:
			_touch_index = event.index
			_active = true
			_origin = event.position
			_knob = event.position
			queue_redraw()
		elif not event.pressed and event.index == _touch_index:
			_reset()
	elif event is InputEventScreenDrag and event.index == _touch_index:
		var delta: Vector2 = event.position - _origin
		if delta.length() > max_radius:
			delta = delta.normalized() * max_radius
		_knob = _origin + delta
		moved.emit(delta / max_radius)
		queue_redraw()
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			_active = true
			_origin = event.position
			_knob = event.position
		else:
			_reset()
		queue_redraw()
	elif event is InputEventMouseMotion and _active and _touch_index == -1:
		var delta: Vector2 = event.position - _origin
		if delta.length() > max_radius:
			delta = delta.normalized() * max_radius
		_knob = _origin + delta
		moved.emit(delta / max_radius)
		queue_redraw()


func _reset() -> void:
	_touch_index = -1
	_active = false
	_knob = size * 0.5
	moved.emit(Vector2.ZERO)
	queue_redraw()
