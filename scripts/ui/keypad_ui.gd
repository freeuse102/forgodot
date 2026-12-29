class_name KeypadUI
extends PanelContainer

## Touch-friendly 4-digit keypad modal for unlocking the Main Door electronic lock.

signal code_accepted()
signal closed()

var _entered: String = ""
var _display: Label


func _ready() -> void:
	visible = false
	custom_minimum_size = Vector2(300, 380)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.08, 0.08, 0.1, 0.96)
	sb.border_color = Color(0.75, 0.58, 0.3, 0.9)
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(12)
	add_theme_stylebox_override("panel", sb)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 10)
	add_child(vb)

	var title := Label.new()
	title.text = "MAIN DOOR KEYPAD"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 18)
	title.add_theme_color_override("font_color", Color(0.95, 0.82, 0.52))
	vb.add_child(title)

	_display = Label.new()
	_display.text = "_ _ _ _"
	_display.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_display.add_theme_font_size_override("font_size", 28)
	_display.add_theme_color_override("font_color", Color(0.35, 1.0, 0.52))
	vb.add_child(_display)

	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 8)
	grid.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	vb.add_child(grid)

	for lbl in ["1", "2", "3", "4", "5", "6", "7", "8", "9", "CLR", "0", "OK"]:
		var btn := Button.new()
		btn.text = lbl
		btn.custom_minimum_size = Vector2(76, 54)
		btn.pressed.connect(func(): _on_key(lbl))
		grid.add_child(btn)

	var close_btn := Button.new()
	close_btn.text = "BAND KARO"
	close_btn.custom_minimum_size = Vector2(180, 42)
	close_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	close_btn.pressed.connect(func():
		visible = false
		closed.emit()
	)
	vb.add_child(close_btn)


func open() -> void:
	_entered = ""
	_update_display()
	visible = true


func _on_key(k: String) -> void:
	AudioManager.play_sfx("click", -6.0, randf_range(0.95, 1.15))
	if k == "CLR":
		_entered = ""
	elif k == "OK":
		if _entered == GameState.keypad_code:
			GameState.keypad_unlocked = true
			AudioManager.play_sfx("unlock", -2.0, 1.15)
			GameState.toast_requested.emit("CODE SAHI HAI! Keypad UNLOCK ho gaya!")
			GameState.update_objective()
			visible = false
			code_accepted.emit()
		else:
			AudioManager.play_sfx("door_slam", -14.0, 1.8)
			GameState.toast_requested.emit("Galat Code! Study Room ka Note #2 padho.")
			_entered = ""
	elif _entered.length() < 4:
		_entered += k
	_update_display()


func _update_display() -> void:
	var chars := []
	for i in range(4):
		chars.append(_entered[i] if i < _entered.length() else "_")
	_display.text = " ".join(chars)
