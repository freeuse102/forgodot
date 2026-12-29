class_name MobileHUD
extends CanvasLayer

## Full Android touch HUD + cinema letterbox bars + blackout night card +
## eyelid wakeup blink controls + horror shader post-process.

signal skip_cutscene_pressed()
signal restart_pressed()
signal menu_pressed()

var _player: PlayerController = null
var _overlay_mat: ShaderMaterial
var _look_touch_id: int = -1
var _damage_flash: float = 0.0
var _danger: float = 0.0
var _hide_mask_target: float = 0.0
var _hide_mask_cur: float = 0.0
var _blackout: float = 0.0
var _blink_close: float = 0.0
var _dizzy: float = 0.0

var _hud_root: Control
var _cutscene_bar: Control
var _letter_top: ColorRect
var _letter_bot: ColorRect
var _night_card: Control
var _night_card_title: Label
var _night_card_sub: Label
var _subtitle_panel: PanelContainer
var _subtitle_speaker: Label
var _subtitle_text: Label
var _subtitle_timer: float = 0.0
var _toast_label: Label
var _toast_timer: float = 0.0
var _prompt_btn: Button
var _night_label: Label
var _objective_label: Label
var _battery_bar: ProgressBar
var _ammo_label: Label
var _slot_buttons: Array[Button] = []
var _pause_panel: PanelContainer
var _diary_panel: PanelContainer
var _diary_body: Label
var _keypad: KeypadUI
var _end_panel: PanelContainer
var _end_title: Label
var _end_desc: Label
var _crosshair: ColorRect
var _crouch_btn: Button
var _sprint_btn: Button


func _ready() -> void:
	layer = 10
	_build_overlay()
	_build_letterbox_and_night_card()
	_build_look_zone()
	_build_gameplay_hud()
	_build_subtitles_and_toast()
	_build_modals()

	GameState.inventory_changed.connect(_refresh_inventory)
	GameState.objective_updated.connect(func(txt: String): _objective_label.text = txt)
	GameState.night_changed.connect(func(n: int): _night_label.text = "RAAT %d/5" % n)
	GameState.subtitle_requested.connect(_show_subtitle)
	GameState.toast_requested.connect(_show_toast)
	GameState.keypad_requested.connect(func(): _keypad.open())

	_refresh_inventory()
	GameState.update_objective()


func bind_player(p: PlayerController) -> void:
	_player = p
	_player.prompt_changed.connect(_on_prompt_changed)
	_player.hide_state_changed.connect(func(hiding: bool, _spot: String):
		_hide_mask_target = 1.0 if hiding else 0.0
	)
	_player.damage_flash_triggered.connect(func(): _damage_flash = 1.0)


func set_cutscene_mode(active: bool) -> void:
	_hud_root.visible = not active
	_cutscene_bar.visible = active
	_crosshair.visible = not active
	if active:
		_prompt_btn.visible = false


func set_letterbox(active: bool) -> void:
	_letter_top.visible = active
	_letter_bot.visible = active


func set_blackout(v: float) -> void:
	_blackout = clampf(v, 0.0, 1.0)


func set_blink(v: float) -> void:
	_blink_close = clampf(v, 0.0, 1.0)


func set_dizzy(v: float) -> void:
	_dizzy = clampf(v, 0.0, 1.0)


func show_night_card(title: String, sub: String) -> void:
	_night_card_title.text = title
	_night_card_sub.text = sub
	_night_card.visible = true


func hide_night_card() -> void:
	_night_card.visible = false


func set_danger(danger: float) -> void:
	_danger = danger


func show_end_screen(title: String, desc: String) -> void:
	_hud_root.visible = false
	_cutscene_bar.visible = false
	_night_card.visible = false
	set_letterbox(false)
	set_blackout(0.0)
	set_blink(0.0)
	set_dizzy(0.0)
	_end_title.text = title
	_end_desc.text = desc
	_end_panel.visible = true


func _process(delta: float) -> void:
	if _subtitle_timer > 0.0:
		_subtitle_timer -= delta
		if _subtitle_timer <= 0.0:
			_subtitle_panel.visible = false

	if _toast_timer > 0.0:
		_toast_timer -= delta
		if _toast_timer <= 0.0:
			_toast_label.visible = false

	_damage_flash = maxf(0.0, _damage_flash - delta * 2.0)
	_hide_mask_cur = lerpf(_hide_mask_cur, _hide_mask_target, delta * 8.0)

	if _overlay_mat:
		_overlay_mat.set_shader_parameter("danger_pulse", _danger)
		_overlay_mat.set_shader_parameter("damage_flash", _damage_flash)
		_overlay_mat.set_shader_parameter("hide_mask", _hide_mask_cur)
		_overlay_mat.set_shader_parameter("blackout", _blackout)
		_overlay_mat.set_shader_parameter("blink_close", _blink_close)
		_overlay_mat.set_shader_parameter("dizzy_amount", _dizzy)

	if _battery_bar:
		_battery_bar.value = GameState.flashlight_battery
	if _ammo_label:
		_ammo_label.text = "Darts: %d | Bottles: %d" % [GameState.stun_ammo, GameState.decoy_count]


func _build_overlay() -> void:
	var rect := ColorRect.new()
	rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var shader: Shader = load("res://assets/shaders/horror_overlay.gdshader")
	if shader:
		_overlay_mat = ShaderMaterial.new()
		_overlay_mat.shader = shader
		rect.material = _overlay_mat
	add_child(rect)


func _build_letterbox_and_night_card() -> void:
	_letter_top = ColorRect.new()
	_letter_top.color = Color.BLACK
	_letter_top.anchor_left = 0.0
	_letter_top.anchor_right = 1.0
	_letter_top.anchor_top = 0.0
	_letter_top.anchor_bottom = 0.10
	_letter_top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_letter_top.visible = false
	add_child(_letter_top)

	_letter_bot = ColorRect.new()
	_letter_bot.color = Color.BLACK
	_letter_bot.anchor_left = 0.0
	_letter_bot.anchor_right = 1.0
	_letter_bot.anchor_top = 0.90
	_letter_bot.anchor_bottom = 1.0
	_letter_bot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_letter_bot.visible = false
	add_child(_letter_bot)

	_night_card = Control.new()
	_night_card.set_anchors_preset(Control.PRESET_FULL_RECT)
	_night_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_night_card.visible = false
	add_child(_night_card)

	var bg := ColorRect.new()
	bg.color = Color(0.0, 0.0, 0.0, 0.96)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_night_card.add_child(bg)

	var vb := VBoxContainer.new()
	vb.set_anchors_preset(Control.PRESET_CENTER)
	vb.position = Vector2(-340, -90)
	vb.custom_minimum_size = Vector2(680, 180)
	vb.add_theme_constant_override("separation", 14)
	_night_card.add_child(vb)

	_night_card_title = Label.new()
	_night_card_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_night_card_title.add_theme_font_size_override("font_size", 54)
	_night_card_title.add_theme_color_override("font_color", Color(0.88, 0.18, 0.16))
	vb.add_child(_night_card_title)

	_night_card_sub = Label.new()
	_night_card_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_night_card_sub.autowrap_mode = TextServer.AUTOWRAP_WORD
	_night_card_sub.add_theme_font_size_override("font_size", 18)
	_night_card_sub.add_theme_color_override("font_color", Color(0.92, 0.86, 0.78))
	vb.add_child(_night_card_sub)


func _build_look_zone() -> void:
	var look_area := Control.new()
	look_area.anchor_left = 0.38
	look_area.anchor_right = 1.0
	look_area.anchor_top = 0.0
	look_area.anchor_bottom = 1.0
	look_area.mouse_filter = Control.MOUSE_FILTER_PASS
	look_area.gui_input.connect(_on_look_input)
	add_child(look_area)


func _on_look_input(event: InputEvent) -> void:
	if _player == null or GameState.is_cutscene or GameState.is_paused:
		return
	if event is InputEventScreenTouch:
		if event.pressed and _look_touch_id == -1:
			_look_touch_id = event.index
		elif not event.pressed and event.index == _look_touch_id:
			_look_touch_id = -1
	elif event is InputEventScreenDrag and event.index == _look_touch_id:
		_player.add_look_delta(event.relative.x, event.relative.y)


func _build_gameplay_hud() -> void:
	_hud_root = Control.new()
	_hud_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_hud_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_hud_root)

	_crosshair = ColorRect.new()
	_crosshair.color = Color(1, 0.92, 0.72, 0.8)
	_crosshair.size = Vector2(6, 6)
	_crosshair.set_anchors_preset(Control.PRESET_CENTER)
	_crosshair.position -= Vector2(3, 3)
	_crosshair.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_crosshair)

	var top_left := VBoxContainer.new()
	top_left.position = Vector2(20, 14)
	top_left.add_theme_constant_override("separation", 4)
	_hud_root.add_child(top_left)

	_night_label = Label.new()
	_night_label.text = "RAAT 1/5"
	_night_label.add_theme_font_size_override("font_size", 22)
	_night_label.add_theme_color_override("font_color", Color(0.95, 0.35, 0.28))
	top_left.add_child(_night_label)

	_objective_label = Label.new()
	_objective_label.text = "Main Door: 0/4 | Car: 0/4 | Notes: 0/5"
	_objective_label.add_theme_font_size_override("font_size", 14)
	_objective_label.add_theme_color_override("font_color", Color(0.92, 0.86, 0.74))
	top_left.add_child(_objective_label)

	_battery_bar = ProgressBar.new()
	_battery_bar.custom_minimum_size = Vector2(180, 12)
	_battery_bar.max_value = 100
	_battery_bar.value = 100
	_battery_bar.show_percentage = false
	top_left.add_child(_battery_bar)

	_ammo_label = Label.new()
	_ammo_label.text = "Darts: 2 | Bottles: 2"
	_ammo_label.add_theme_font_size_override("font_size", 13)
	_ammo_label.add_theme_color_override("font_color", Color(0.76, 0.88, 0.96))
	top_left.add_child(_ammo_label)

	var top_right := HBoxContainer.new()
	top_right.anchor_left = 1.0
	top_right.anchor_right = 1.0
	top_right.offset_left = -220
	top_right.offset_right = -16
	top_right.offset_top = 14
	top_right.add_theme_constant_override("separation", 8)
	_hud_root.add_child(top_right)

	var diary_btn := _make_btn("NOTES", Vector2(92, 42))
	diary_btn.pressed.connect(_open_diary)
	top_right.add_child(diary_btn)

	var pause_btn := _make_btn("PAUSE", Vector2(92, 42))
	pause_btn.pressed.connect(_toggle_pause)
	top_right.add_child(pause_btn)

	var joy := TouchJoystick.new()
	joy.anchor_top = 1.0
	joy.anchor_bottom = 1.0
	joy.offset_left = 26
	joy.offset_right = 216
	joy.offset_top = -216
	joy.offset_bottom = -26
	joy.moved.connect(func(v: Vector2):
		if _player:
			_player.set_move_input(v)
	)
	_hud_root.add_child(joy)

	_prompt_btn = _make_btn("", Vector2(260, 52), Color(0.68, 0.42, 0.14, 0.92))
	_prompt_btn.anchor_left = 0.5
	_prompt_btn.anchor_right = 0.5
	_prompt_btn.anchor_top = 0.62
	_prompt_btn.anchor_bottom = 0.62
	_prompt_btn.offset_left = -130
	_prompt_btn.offset_right = 130
	_prompt_btn.visible = false
	_prompt_btn.pressed.connect(func():
		if _player:
			_player.trigger_interact()
	)
	_hud_root.add_child(_prompt_btn)

	var right_cluster := Control.new()
	right_cluster.anchor_left = 1.0
	right_cluster.anchor_right = 1.0
	right_cluster.anchor_top = 1.0
	right_cluster.anchor_bottom = 1.0
	right_cluster.offset_left = -310
	right_cluster.offset_right = -16
	right_cluster.offset_top = -245
	right_cluster.offset_bottom = -16
	right_cluster.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hud_root.add_child(right_cluster)

	var use_btn := _make_btn("USE /\nHIT", Vector2(86, 86), Color(0.55, 0.15, 0.15, 0.88))
	use_btn.position = Vector2(204, 130)
	use_btn.pressed.connect(func():
		if _player:
			_player.trigger_use_item()
	)
	right_cluster.add_child(use_btn)

	var act_btn := _make_btn("PICK /\nOPEN", Vector2(86, 68), Color(0.28, 0.42, 0.22, 0.88))
	act_btn.position = Vector2(108, 148)
	act_btn.pressed.connect(func():
		if _player:
			_player.trigger_interact()
	)
	right_cluster.add_child(act_btn)

	_crouch_btn = _make_btn("CROUCH", Vector2(84, 52))
	_crouch_btn.position = Vector2(108, 86)
	_crouch_btn.pressed.connect(func():
		if _player:
			_player.trigger_crouch()
	)
	right_cluster.add_child(_crouch_btn)

	_sprint_btn = _make_btn("RUN", Vector2(86, 52))
	_sprint_btn.position = Vector2(204, 68)
	_sprint_btn.pressed.connect(func():
		if _player:
			_player.trigger_sprint()
	)
	right_cluster.add_child(_sprint_btn)

	var torch_btn := _make_btn("TORCH", Vector2(84, 52), Color(0.62, 0.50, 0.16, 0.88))
	torch_btn.position = Vector2(14, 158)
	torch_btn.pressed.connect(func():
		if _player:
			_player.trigger_flashlight()
	)
	right_cluster.add_child(torch_btn)

	var decoy_btn := _make_btn("DECOY", Vector2(84, 52))
	decoy_btn.position = Vector2(14, 96)
	decoy_btn.pressed.connect(func():
		if _player:
			_player.trigger_throw_decoy()
	)
	right_cluster.add_child(decoy_btn)

	var drop_btn := _make_btn("DROP", Vector2(84, 44))
	drop_btn.position = Vector2(108, 32)
	drop_btn.pressed.connect(func():
		if _player:
			_player.trigger_drop()
	)
	right_cluster.add_child(drop_btn)

	var bar := HBoxContainer.new()
	bar.anchor_left = 0.5
	bar.anchor_right = 0.5
	bar.anchor_top = 1.0
	bar.anchor_bottom = 1.0
	bar.offset_left = -225
	bar.offset_right = 225
	bar.offset_top = -66
	bar.offset_bottom = -12
	bar.add_theme_constant_override("separation", 6)
	_hud_root.add_child(bar)

	_slot_buttons.clear()
	for i in range(GameState.MAX_SLOTS):
		var sb := _make_btn("-", Vector2(84, 52))
		sb.add_theme_font_size_override("font_size", 11)
		sb.autowrap_mode = TextServer.AUTOWRAP_WORD
		var idx := i
		sb.pressed.connect(func(): GameState.select_slot(idx))
		bar.add_child(sb)
		_slot_buttons.append(sb)

	_cutscene_bar = Control.new()
	_cutscene_bar.set_anchors_preset(Control.PRESET_FULL_RECT)
	_cutscene_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cutscene_bar.visible = false
	add_child(_cutscene_bar)

	var skip_btn := _make_btn("SKIP >>", Vector2(120, 46), Color(0.22, 0.14, 0.14, 0.85))
	skip_btn.anchor_left = 1.0
	skip_btn.anchor_right = 1.0
	skip_btn.offset_left = -142
	skip_btn.offset_right = -22
	skip_btn.offset_top = 20
	skip_btn.pressed.connect(func(): skip_cutscene_pressed.emit())
	_cutscene_bar.add_child(skip_btn)


func _build_subtitles_and_toast() -> void:
	_toast_label = Label.new()
	_toast_label.anchor_left = 0.5
	_toast_label.anchor_right = 0.5
	_toast_label.offset_left = -320
	_toast_label.offset_right = 320
	_toast_label.offset_top = 74
	_toast_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_toast_label.autowrap_mode = TextServer.AUTOWRAP_WORD
	_toast_label.add_theme_font_size_override("font_size", 16)
	_toast_label.add_theme_color_override("font_color", Color(1.0, 0.9, 0.58))
	_toast_label.visible = false
	add_child(_toast_label)

	_subtitle_panel = PanelContainer.new()
	_subtitle_panel.anchor_left = 0.5
	_subtitle_panel.anchor_right = 0.5
	_subtitle_panel.anchor_top = 1.0
	_subtitle_panel.anchor_bottom = 1.0
	_subtitle_panel.offset_left = -410
	_subtitle_panel.offset_right = 410
	_subtitle_panel.offset_top = -175
	_subtitle_panel.offset_bottom = -78
	_subtitle_panel.visible = false

	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.03, 0.03, 0.04, 0.84)
	sb.border_color = Color(0.75, 0.55, 0.3, 0.65)
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(8)
	sb.content_margin_left = 18
	sb.content_margin_right = 18
	sb.content_margin_top = 10
	sb.content_margin_bottom = 10
	_subtitle_panel.add_theme_stylebox_override("panel", sb)

	var vb := VBoxContainer.new()
	_subtitle_panel.add_child(vb)

	_subtitle_speaker = Label.new()
	_subtitle_speaker.add_theme_font_size_override("font_size", 14)
	_subtitle_speaker.add_theme_color_override("font_color", Color(1.0, 0.68, 0.35))
	vb.add_child(_subtitle_speaker)

	_subtitle_text = Label.new()
	_subtitle_text.autowrap_mode = TextServer.AUTOWRAP_WORD
	_subtitle_text.add_theme_font_size_override("font_size", 17)
	_subtitle_text.add_theme_color_override("font_color", Color(0.96, 0.94, 0.9))
	vb.add_child(_subtitle_text)

	add_child(_subtitle_panel)


func _build_modals() -> void:
	_keypad = KeypadUI.new()
	_keypad.set_anchors_preset(Control.PRESET_CENTER)
	_keypad.position -= Vector2(150, 190)
	add_child(_keypad)

	_diary_panel = _make_modal_panel(Vector2(660, 420))
	var dvb := VBoxContainer.new()
	dvb.add_theme_constant_override("separation", 10)
	_diary_panel.add_child(dvb)
	var dt := Label.new()
	dt.text = "COLLECTED STORY NOTES & CLUES"
	dt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	dt.add_theme_font_size_override("font_size", 20)
	dt.add_theme_color_override("font_color", Color(0.95, 0.8, 0.45))
	dvb.add_child(dt)
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(610, 290)
	dvb.add_child(scroll)
	_diary_body = Label.new()
	_diary_body.autowrap_mode = TextServer.AUTOWRAP_WORD
	_diary_body.custom_minimum_size = Vector2(580, 0)
	_diary_body.add_theme_font_size_override("font_size", 14)
	scroll.add_child(_diary_body)
	var dclose := _make_btn("BAND KARO", Vector2(180, 44))
	dclose.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	dclose.pressed.connect(func():
		_diary_panel.visible = false
		GameState.is_paused = false
	)
	dvb.add_child(dclose)
	add_child(_diary_panel)

	_pause_panel = _make_modal_panel(Vector2(380, 320))
	var pvb := VBoxContainer.new()
	pvb.add_theme_constant_override("separation", 14)
	_pause_panel.add_child(pvb)
	var pt := Label.new()
	pt.text = "GAME PAUSED"
	pt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	pt.add_theme_font_size_override("font_size", 24)
	pvb.add_child(pt)
	var res_b := _make_btn("WAPAS KHELO (RESUME)", Vector2(260, 48))
	res_b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	res_b.pressed.connect(_toggle_pause)
	pvb.add_child(res_b)
	var rst_b := _make_btn("RESTART", Vector2(260, 48))
	rst_b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	rst_b.pressed.connect(func():
		GameState.is_paused = false
		restart_pressed.emit()
	)
	pvb.add_child(rst_b)
	var mn_b := _make_btn("MAIN MENU", Vector2(260, 48))
	mn_b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	mn_b.pressed.connect(func():
		GameState.is_paused = false
		menu_pressed.emit()
	)
	pvb.add_child(mn_b)
	add_child(_pause_panel)

	_end_panel = _make_modal_panel(Vector2(580, 340))
	var evb := VBoxContainer.new()
	evb.add_theme_constant_override("separation", 14)
	_end_panel.add_child(evb)
	_end_title = Label.new()
	_end_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_end_title.add_theme_font_size_override("font_size", 28)
	_end_title.add_theme_color_override("font_color", Color(1.0, 0.82, 0.42))
	evb.add_child(_end_title)
	_end_desc = Label.new()
	_end_desc.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_end_desc.autowrap_mode = TextServer.AUTOWRAP_WORD
	_end_desc.add_theme_font_size_override("font_size", 16)
	evb.add_child(_end_desc)
	var er_b := _make_btn("DUBARA KHELO", Vector2(240, 48))
	er_b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	er_b.pressed.connect(func(): restart_pressed.emit())
	evb.add_child(er_b)
	var em_b := _make_btn("MAIN MENU", Vector2(240, 48))
	em_b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	em_b.pressed.connect(func(): menu_pressed.emit())
	evb.add_child(em_b)
	add_child(_end_panel)


func _open_diary() -> void:
	GameState.is_paused = true
	var notes := StoryData.get_notes()
	var text := ""
	if GameState.collected_notes.is_empty():
		text = "Abhi koi story note nahi mila!\n\nGuest Room desk, Kitchen, Study, Master Bedroom aur Backyard Shed check karo."
	else:
		for nid in GameState.collected_notes:
			if notes.has(nid):
				text += "=== %s ===\n%s\n\n" % [str(notes[nid]["title"]), str(notes[nid]["body"])]
	text += "--- ESCAPE PROGRESS ---\nMain Door Locks: %d/4\nBackyard Car: %d/4\nRitual Altar: %d/2\nUnlocked Endings: %d/3" % [
		GameState.get_main_door_progress(),
		GameState.get_car_progress(),
		int(GameState.altar_locket_placed) + int(GameState.altar_lamp_placed),
		GameState.unlocked_endings.size(),
	]
	_diary_body.text = text
	_diary_panel.visible = true


func _toggle_pause() -> void:
	GameState.is_paused = not GameState.is_paused
	_pause_panel.visible = GameState.is_paused


func _on_prompt_changed(txt: String) -> void:
	_prompt_btn.visible = not txt.is_empty() and not GameState.is_cutscene
	_prompt_btn.text = txt


func _show_subtitle(speaker: String, text: String, dur: float) -> void:
	_subtitle_speaker.text = speaker
	_subtitle_text.text = text
	_subtitle_panel.visible = true
	_subtitle_timer = maxf(2.0, dur)


func _show_toast(text: String) -> void:
	_toast_label.text = text
	_toast_label.visible = true
	_toast_timer = 3.8


func _refresh_inventory() -> void:
	for i in range(_slot_buttons.size()):
		var b := _slot_buttons[i]
		if i < GameState.inventory.size():
			b.text = StoryData.get_item_name(GameState.inventory[i])
		else:
			b.text = "[ %d ]" % (i + 1)
		var is_sel := (i == GameState.selected_slot)
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(0.55, 0.36, 0.14, 0.92) if is_sel else Color(0.12, 0.12, 0.15, 0.78)
		sb.border_color = Color(1.0, 0.85, 0.45) if is_sel else Color(0.45, 0.4, 0.35, 0.5)
		sb.set_border_width_all(2 if is_sel else 1)
		sb.set_corner_radius_all(8)
		b.add_theme_stylebox_override("normal", sb)


func _make_btn(txt: String, sz: Vector2, bg: Color = Color(0.14, 0.14, 0.18, 0.82)) -> Button:
	var b := Button.new()
	b.text = txt
	b.custom_minimum_size = sz
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = Color(0.75, 0.62, 0.4, 0.6)
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(10)
	b.add_theme_stylebox_override("normal", sb)
	b.add_theme_color_override("font_color", Color(0.96, 0.92, 0.85))
	return b


func _make_modal_panel(sz: Vector2) -> PanelContainer:
	var p := PanelContainer.new()
	p.visible = false
	p.custom_minimum_size = sz
	p.set_anchors_preset(Control.PRESET_CENTER)
	p.position -= sz * 0.5
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.06, 0.05, 0.07, 0.95)
	sb.border_color = Color(0.78, 0.55, 0.3, 0.85)
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(12)
	sb.content_margin_left = 22
	sb.content_margin_right = 22
	sb.content_margin_top = 18
	sb.content_margin_bottom = 18
	p.add_theme_stylebox_override("panel", sb)
	return p
