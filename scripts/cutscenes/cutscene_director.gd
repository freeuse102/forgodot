class_name CutsceneDirector
extends Node3D

## Upgraded cinematic director driving:
## - Smooth cross-fades via HUD blackout shader
## - Cinema letterbox bars
## - Visible animated CC0 characters (Dadi, Aarav, Rohan)
## - Intro storm + porch + door slam + Dadi balcony reveal
## - Dramatic 3 Endings (Main Door storm, Vintage Car headlights escape, True Altar Sunrise Reunion)
## - Terrifying Game Over closeup!

signal cutscene_finished(tag: String)

var _cam: Camera3D
var _active: bool = false
var _skip_requested: bool = false
var _tag: String = ""
var _world: HaveliWorld = null
var _dadi: DadiAI = null
var _hud: MobileHUD = null


func _ready() -> void:
	_cam = Camera3D.new()
	_cam.fov = 62.0
	add_child(_cam)


func setup(world: HaveliWorld, dadi: DadiAI, hud: MobileHUD) -> void:
	_world = world
	_dadi = dadi
	_hud = hud


func skip() -> void:
	if _active:
		_skip_requested = true


func play_intro() -> void:
	_tag = "intro"
	_active = true
	_skip_requested = false
	GameState.is_cutscene = true
	_cam.current = true
	if _hud:
		_hud.set_letterbox(true)
		_hud.set_blackout(1.0)
	if _world:
		_world.set_aarav_cutscene(true, Vector3(0.0, 0.0, 16.5), 180.0)
		_world.open_front_door_for_cutscene(false)
	if _dadi:
		_dadi.enter_cutscene_pose(Vector3(0.0, 3.6, 4.9), 0.0, "idle")

	var lines := StoryData.get_intro_cutscene()
	var shots: Array[Dictionary] = [
		{"from": Vector3(-5.8, 2.8, 23.0), "to": Vector3(-1.8, 2.1, 17.5), "look": Vector3(0, 2.4, 9.5), "sfx": "thunder", "fov": 64.0},
		{"from": Vector3(1.8, 1.75, 16.2), "to": Vector3(0.3, 1.7, 11.4), "look": Vector3(0, 1.65, 9.0), "sfx": "door_creak", "door_open": true, "fov": 58.0},
		{"from": Vector3(0.0, 1.65, 9.2), "to": Vector3(0.0, 1.65, 5.6), "look": Vector3(0, 2.7, -2.0), "sfx": "wood_creak_1", "hide_aarav": true, "fov": 64.0},
		{"from": Vector3(0.0, 1.65, 5.4), "to": Vector3(0.0, 1.72, 5.8), "look": Vector3(0, 1.4, 10.0), "sfx": "door_slam", "door_open": false, "fov": 56.0},
		{"from": Vector3(-0.8, 1.75, 7.6), "to": Vector3(0.5, 2.8, 6.2), "look": Vector3(0.0, 4.95, 4.8), "sfx": "dadi_laugh", "fov": 44.0},
		{"from": Vector3(-6.8, 5.2, 6.6), "to": Vector3(-6.0, 5.2, 5.5), "look": Vector3(-8.2, 4.2, 3.0), "sfx": "whisper", "fov": 60.0},
	]
	await _run_sequence(lines, shots)
	if _world:
		_world.set_aarav_cutscene(false)
		_world.open_front_door_for_cutscene(false)
	_finish()


func play_ending(ending_id: String) -> void:
	_tag = ending_id
	_active = true
	_skip_requested = false
	GameState.is_cutscene = true
	GameState.record_ending(ending_id)
	_cam.current = true
	AudioManager.set_tension(0.0, false)
	if _hud:
		_hud.set_letterbox(true)

	var lines := StoryData.get_ending_cutscene(ending_id)
	var shots: Array[Dictionary] = []

	match ending_id:
		"main_door":
			if _world:
				_world.open_front_door_for_cutscene(true)
				_world.set_aarav_cutscene(true, Vector3(0.0, 0.0, 12.2), 0.0)
			if _dadi:
				_dadi.enter_cutscene_pose(Vector3(0.0, 3.6, 8.6), 0.0, "idle")
			shots = [
				{"from": Vector3(0.0, 1.7, 8.0), "to": Vector3(0.0, 1.85, 13.0), "look": Vector3(0, 1.6, 22.0), "sfx": "door_creak", "fov": 64.0},
				{"from": Vector3(-2.0, 2.0, 14.5), "to": Vector3(2.4, 2.8, 21.0), "look": Vector3(0, 2.6, 10.0), "sfx": "thunder", "fov": 62.0},
				{"from": Vector3(1.5, 2.2, 18.8), "to": Vector3(0.5, 3.2, 16.5), "look": Vector3(0.0, 5.2, 8.8), "sfx": "dadi_groan", "fov": 42.0},
				{"from": Vector3(0.0, 4.2, 22.0), "to": Vector3(-4.2, 5.8, 26.0), "look": Vector3(0, 3.4, 9.0), "sfx": "ending_chord", "fov": 60.0},
			]
		"car_escape":
			if _world:
				_world.set_car_headlights(true)
			shots = [
				{"from": Vector3(3.6, 1.6, -18.0), "to": Vector3(6.0, 1.65, -19.2), "look": Vector3(6.0, 1.0, -28.0), "sfx": "car_engine", "fov": 58.0},
				{"from": Vector3(6.0, 1.45, -22.2), "to": Vector3(6.0, 1.7, -30.5), "look": Vector3(6.0, 1.4, -38.0), "sfx": "door_slam", "fov": 66.0},
				{"from": Vector3(9.8, 2.8, -26.0), "to": Vector3(11.4, 4.2, -24.0), "look": Vector3(2.0, 2.0, -14.0), "sfx": "thunder", "fov": 60.0},
				{"from": Vector3(8.0, 4.6, -28.0), "to": Vector3(1.8, 5.6, -30.5), "look": Vector3(0, 2.2, -10.0), "sfx": "ending_chord", "fov": 58.0},
			]
		"true_ritual":
			if _world:
				_world.set_altar_glow(true)
			if _dadi:
				_dadi.enter_cutscene_pose(Vector3(-4.0, -3.6, -11.6), PI, "stunned")
			shots = [
				{"from": Vector3(-4.0, -1.9, -11.4), "to": Vector3(-4.0, -1.7, -12.6), "look": Vector3(-4.0, -2.55, -14.4), "sfx": "ritual_magic", "fov": 56.0},
				{"from": Vector3(-6.2, -1.85, -13.2), "to": Vector3(-2.6, -1.8, -12.8), "look": Vector3(-4.0, -2.5, -11.8), "sfx": "dadi_scream", "fov": 58.0},
				{"from": Vector3(-4.0, -2.05, -14.6), "to": Vector3(-4.0, -2.2, -15.3), "look": Vector3(-4.0, -2.35, -17.0), "sfx": "unlock", "fov": 54.0},
				{"from": Vector3(-2.4, 2.2, 16.0), "to": Vector3(1.8, 3.6, 21.8), "look": Vector3(0, 1.5, 11.8), "sfx": "ending_chord", "sunrise": true, "reunion": true, "fov": 56.0},
				{"from": Vector3(3.0, 4.8, 22.0), "to": Vector3(-2.4, 6.2, 25.0), "look": Vector3(0, 3.2, 8.5), "sfx": "", "fov": 62.0},
			]
		_:
			if _dadi:
				_dadi.enter_cutscene_pose(Vector3(0.0, 0.0, 4.4), 0.0, "attack")
			shots = [
				{"from": Vector3(0.0, 1.35, 6.2), "to": Vector3(0.0, 1.55, 5.2), "look": Vector3(0.0, 1.55, 4.2), "sfx": "dadi_scream", "fov": 46.0},
				{"from": Vector3(-3.2, 3.8, 7.6), "to": Vector3(-1.8, 4.4, 9.0), "look": Vector3(0.0, 1.4, 4.4), "sfx": "ending_loss", "fov": 58.0},
			]

	await _run_sequence(lines, shots)
	if _world:
		_world.set_aarav_cutscene(false)
	_finish()


func _run_sequence(lines: Array[Dictionary], shots: Array[Dictionary]) -> void:
	for i in range(lines.size()):
		if _skip_requested:
			break
		var ln: Dictionary = lines[i]
		var dur := float(ln.get("duration", 3.5))
		var speaker := str(ln.get("speaker", ""))
		var text := str(ln.get("text", ""))
		var shot: Dictionary = shots[min(i, shots.size() - 1)]

		# Trigger shot-specific world events
		if shot.get("door_open") != null and _world:
			_world.open_front_door_for_cutscene(bool(shot["door_open"]))
		if shot.get("hide_aarav", false) and _world:
			_world.set_aarav_cutscene(false)
		if shot.get("sunrise", false) and _world:
			_world.set_sunrise_mood()
		if shot.get("reunion", false) and _world:
			_world.set_aarav_cutscene(true, Vector3(-0.6, 0.0, 12.6), 0.0)
			_world.set_rohan_cutscene(Vector3(0.6, 0.0, 12.6), 0.0)

		_cam.fov = float(shot.get("fov", 62.0))
		GameState.subtitle_requested.emit(speaker, text, dur)

		var sfx := str(shot.get("sfx", ""))
		if not sfx.is_empty():
			AudioManager.play_sfx(sfx, -3.5)

		var from_p: Vector3 = shot.get("from", Vector3(0, 2, 12))
		var to_p: Vector3 = shot.get("to", from_p)
		var look_p: Vector3 = shot.get("look", Vector3.ZERO)

		var elapsed := 0.0
		while elapsed < dur and not _skip_requested:
			var t := clampf(elapsed / maxf(0.01, dur), 0.0, 1.0)
			var smooth_t := t * t * (3.0 - 2.0 * t)
			_cam.global_position = from_p.lerp(to_p, smooth_t)
			_cam.look_at(look_p, Vector3.UP)
			# Smooth fade in/out at shot boundaries
			if _hud:
				var fade := 0.0
				if elapsed < 0.35:
					fade = 1.0 - (elapsed / 0.35)
				elif dur - elapsed < 0.30:
					fade = 1.0 - ((dur - elapsed) / 0.30)
				_hud.set_blackout(fade)
			await get_tree().process_frame
			elapsed += get_process_delta_time()

	if _hud:
		_hud.set_blackout(0.0)


func _finish() -> void:
	_active = false
	_cam.current = false
	if _hud:
		_hud.set_letterbox(false)
		_hud.set_blackout(0.0)
	GameState.is_cutscene = false
	cutscene_finished.emit(_tag)
