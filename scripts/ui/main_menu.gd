extends Control

## Atmospheric horror Main Menu for Purani Haveli (Android landscape).

var _selected_diff: int = GameState.Difficulty.NORMAL
var _diff_btn: Button
var _settings_panel: PanelContainer
var _t: float = 0.0
var _title_lbl: Label


func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	AudioManager.stop_all_loops()
	AudioManager.start_ambience()
	_build_ui()


func _process(delta: float) -> void:
	_t += delta
	if _title_lbl:
		_title_lbl.modulate.a = 0.86 + sin(_t * 2.1) * 0.14


func _build_ui() -> void:
	# Deep moody horror backdrop
	var bg := ColorRect.new()
	bg.color = Color(0.04, 0.03, 0.045)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)

	# Warm lantern glow accent behind title
	var glow := ColorRect.new()
	glow.color = Color(0.32, 0.06, 0.05, 0.45)
	glow.anchor_left = 0.2
	glow.anchor_right = 0.8
	glow.anchor_top = 0.08
	glow.anchor_bottom = 0.5
	add_child(glow)

	var center := VBoxContainer.new()
	center.set_anchors_preset(Control.PRESET_CENTER)
	center.position = Vector2(-260, -220)
	center.custom_minimum_size = Vector2(520, 440)
	center.add_theme_constant_override("separation", 16)
	add_child(center)

	_title_lbl = Label.new()
	_title_lbl.text = "PURANI HAVELI"
	_title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title_lbl.add_theme_font_size_override("font_size", 56)
	_title_lbl.add_theme_color_override("font_color", Color(0.95, 0.8, 0.56))
	center.add_child(_title_lbl)

	var sub := Label.new()
	sub.text = "Raat ki Kahani • 2 Floors • Basement • Backyard • 3 Endings"
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.add_theme_font_size_override("font_size", 16)
	sub.add_theme_color_override("font_color", Color(0.82, 0.46, 0.36))
	center.add_child(sub)

	var end_lbl := Label.new()
	end_lbl.text = "Unlocked Endings: %d / 3" % GameState.unlocked_endings.size()
	end_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	end_lbl.add_theme_font_size_override("font_size", 15)
	end_lbl.add_theme_color_override("font_color", Color(0.75, 0.92, 0.65))
	center.add_child(end_lbl)

	var play_btn := _make_menu_btn("KHELO (START GAME)", Color(0.56, 0.14, 0.12, 0.95))
	play_btn.pressed.connect(func():
		AudioManager.play_sfx("door_creak", -5.0)
		GameState.start_new_game(_selected_diff)
		get_tree().change_scene_to_file("res://scenes/game.tscn")
	)
	center.add_child(play_btn)

	_diff_btn = _make_menu_btn("MODE: NORMAL", Color(0.18, 0.16, 0.2, 0.9))
	_diff_btn.pressed.connect(_cycle_diff)
	center.add_child(_diff_btn)

	var set_btn := _make_menu_btn("SETTINGS (CONTROL & SOUND)", Color(0.18, 0.16, 0.2, 0.9))
	set_btn.pressed.connect(func(): _settings_panel.visible = true)
	center.add_child(set_btn)

	var tip := Label.new()
	tip.text = "Android Touch Controls • Headphones lagao best horror feel ke liye!"
	tip.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tip.add_theme_font_size_override("font_size", 13)
	tip.add_theme_color_override("font_color", Color(0.68, 0.65, 0.6))
	center.add_child(tip)

	# Settings modal
	_settings_panel = PanelContainer.new()
	_settings_panel.visible = false
	_settings_panel.custom_minimum_size = Vector2(440, 290)
	_settings_panel.set_anchors_preset(Control.PRESET_CENTER)
	_settings_panel.position = Vector2(-220, -145)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.08, 0.07, 0.09, 0.96)
	sb.border_color = Color(0.78, 0.56, 0.3, 0.85)
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(12)
	sb.content_margin_left = 24
	sb.content_margin_right = 24
	sb.content_margin_top = 18
	sb.content_margin_bottom = 18
	_settings_panel.add_theme_stylebox_override("panel", sb)
	add_child(_settings_panel)

	var svb := VBoxContainer.new()
	svb.add_theme_constant_override("separation", 12)
	_settings_panel.add_child(svb)

	var st := Label.new()
	st.text = "SETTINGS"
	st.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	st.add_theme_font_size_override("font_size", 22)
	svb.add_child(st)

	var sl_lbl := Label.new()
	sl_lbl.text = "Camera Touch Sensitivity"
	svb.add_child(sl_lbl)
	var sens_sl := HSlider.new()
	sens_sl.min_value = 0.08
	sens_sl.max_value = 0.55
	sens_sl.step = 0.02
	sens_sl.value = GameState.sensitivity
	sens_sl.value_changed.connect(func(v: float):
		GameState.sensitivity = v
		GameState.save_settings()
	)
	svb.add_child(sens_sl)

	var vl_lbl := Label.new()
	vl_lbl.text = "Sound Volume"
	svb.add_child(vl_lbl)
	var vol_sl := HSlider.new()
	vol_sl.min_value = 0.0
	vol_sl.max_value = 1.0
	vol_sl.step = 0.05
	vol_sl.value = GameState.master_volume
	vol_sl.value_changed.connect(func(v: float):
		GameState.master_volume = v
		AudioManager.apply_volume()
		GameState.save_settings()
	)
	svb.add_child(vol_sl)

	var close_b := _make_menu_btn("SAVE & BAND KARO", Color(0.32, 0.22, 0.14, 0.95))
	close_b.pressed.connect(func(): _settings_panel.visible = false)
	svb.add_child(close_b)


func _cycle_diff() -> void:
	_selected_diff = (_selected_diff + 1) % 3
	match _selected_diff:
		GameState.Difficulty.PRACTICE:
			_diff_btn.text = "MODE: PRACTICE (Dadi nahi pakdegi)"
		GameState.Difficulty.NORMAL:
			_diff_btn.text = "MODE: NORMAL"
		GameState.Difficulty.HARD:
			_diff_btn.text = "MODE: HARD (Tez Dadi!)"


func _make_menu_btn(txt: String, bg: Color) -> Button:
	var b := Button.new()
	b.text = txt
	b.custom_minimum_size = Vector2(360, 52)
	b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = Color(0.85, 0.68, 0.4, 0.75)
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(10)
	b.add_theme_stylebox_override("normal", sb)
	b.add_theme_font_size_override("font_size", 18)
	b.add_theme_color_override("font_color", Color(0.96, 0.93, 0.86))
	return b
