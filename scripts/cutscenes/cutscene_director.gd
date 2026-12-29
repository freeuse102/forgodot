class_name CutsceneDirector
extends Node3D

## Drives smooth 3D camera rail cutscenes with Hindi/Hinglish dialogue subtitles,
## sound effects, fades, and a Skip option for Intro, Night Wakeup, Game Over, and 3 Endings.

signal cutscene_finished(tag: String)

var _cam: Camera3D
var _active: bool = false
var _skip_requested: bool = false
var _tag: String = ""
var _world: HaveliWorld = null


func _ready() -> void:
	_cam = Camera3D.new()
	_cam.fov = 64.0
	add_child(_cam)


func setup(world: HaveliWorld) -> void:
	_world = world


func skip() -> void:
	if _active:
		_skip_requested = true


func play_intro() -> void:
	_tag = "intro"
	_active = true
	_skip_requested = false
	GameState.is_cutscene = true
	_cam.current = true
	var lines := StoryData.get_intro_cutscene()
	var shots: Array[Dictionary] = [
		{"from": Vector3(-5.0, 2.6, 22.0), "to": Vector3(-1.5, 2.2, 16.5), "look": Vector3(0, 2.4, 9.5), "sfx": "thunder"},
		{"from": Vector3(1.5, 1.8, 15.5), "to": Vector3(0.0, 1.7, 11.4), "look": Vector3(0, 1.6, 8.0), "sfx": "door_creak"},
		{"from": Vector3(0.0, 1.65, 9.0), "to": Vector3(0.0, 1.65, 5.2), "look": Vector3(0, 2.6, -2.0), "sfx": ""},
		{"from": Vector3(0.0, 1.65, 5.0), "to": Vector3(0.0, 1.75, 5.5), "look": Vector3(0, 1.4, 10.0), "sfx": "door_slam"},
		{"from": Vector3(-1.2, 1.8, 6.0), "to": Vector3(1.2, 2.2, 4.8), "look": Vector3(0.5, 4.9, 1.0), "sfx": "whisper"},
		{"from": Vector3(-7.0, 5.1, 6.5), "to": Vector3(-6.2, 5.2, 5.4), "look": Vector3(-7.6, 4.5, 1.8), "sfx": ""},
	]
	await _run_sequence(lines, shots)
	_finish()


func play_ending(ending_id: String) -> void:
	_tag = ending_id
	_active = true
	_skip_requested = false
	GameState.is_cutscene = true
	GameState.record_ending(ending_id)
	_cam.current = true
	AudioManager.set_tension(0.0, false)

	var lines := StoryData.get_ending_cutscene(ending_id)
	var shots: Array[Dictionary] = []

	match ending_id:
		"main_door":
			shots = [
				{"from": Vector3(0.0, 1.7, 8.2), "to": Vector3(0.0, 1.8, 12.6), "look": Vector3(0, 1.6, 20.0), "sfx": "door_creak"},
				{"from": Vector3(0.0, 2.0, 14.5), "to": Vector3(2.8, 2.8, 21.0), "look": Vector3(0, 2.5, 10.0), "sfx": "thunder"},
				{"from": Vector3(1.8, 2.2, 19.5), "to": Vector3(0.6, 3.2, 17.5), "look": Vector3(0.0, 5.4, 9.8), "sfx": "whisper"},
				{"from": Vector3(0.0, 4.0, 22.0), "to": Vector3(-4.0, 5.5, 25.0), "look": Vector3(0, 3.2, 9.0), "sfx": "ending_chord"},
			]
		"car_escape":
			if _world:
				_world.set_car_headlights(true)
			shots = [
				{"from": Vector3(4.0, 1.6, -18.0), "to": Vector3(6.0, 1.7, -19.5), "look": Vector3(6.0, 1.0, -28.0), "sfx": "car_engine"},
				{"from": Vector3(6.0, 1.4, -22.5), "to": Vector3(6.0, 1.6, -29.0), "look": Vector3(6.0, 1.4, -36.0), "sfx": "door_slam"},
				{"from": Vector3(9.5, 2.8, -26.0), "to": Vector3(11.0, 4.0, -24.0), "look": Vector3(2.0, 2.0, -14.0), "sfx": "thunder"},
				{"from": Vector3(8.0, 4.5, -28.0), "to": Vector3(2.0, 5.5, -30.0), "look": Vector3(0, 2.2, -10.0), "sfx": "ending_chord"},
			]
		"true_ritual":
			if _world:
				_world.set_sunrise_mood()
			shots = [
				{"from": Vector3(-4.0, -2.0, -11.8), "to": Vector3(-4.0, -1.8, -12.6), "look": Vector3(-4.0, -2.6, -14.5), "sfx": "ending_chord"},
				{"from": Vector3(-6.2, -1.9, -13.2), "to": Vector3(-2.5, -1.8, -13.0), "look": Vector3(-4.0, -2.4, -14.8), "sfx": "whisper"},
				{"from": Vector3(-4.0, -2.1, -14.8), "to": Vector3(-4.0, -2.2, -15.4), "look": Vector3(-4.0, -2.4, -17.0), "sfx": "unlock"},
				{"from": Vector3(0.0, 2.4, 15.0), "to": Vector3(0.0, 4.2, 22.0), "look": Vector3(0, 3.0, 9.0), "sfx": "ending_chord"},
				{"from": Vector3(3.0, 5.0, 22.0), "to": Vector3(-2.0, 6.2, 24.0), "look": Vector3(0, 3.5, 8.0), "sfx": ""},
			]
		_:
			shots = [
				{"from": Vector3(0.0, 1.8, 3.0), "to": Vector3(0.0, 1.5, 1.5), "look": Vector3(0, 1.4, -3.0), "sfx": "jumpscare"},
				{"from": Vector3(-3.0, 3.5, 6.0), "to": Vector3(-2.0, 4.2, 8.0), "look": Vector3(0, 1.5, 0), "sfx": "whisper"},
			]

	await _run_sequence(lines, shots)
	_finish()


func _run_sequence(lines: Array[Dictionary], shots: Array[Dictionary]) -> void:
	for i in range(lines.size()):
		if _skip_requested:
			break
		var ln: Dictionary = lines[i]
		var dur := float(ln.get("duration", 3.5))
		var speaker := str(ln.get("speaker", ""))
		var text := str(ln.get("text", ""))
		GameState.subtitle_requested.emit(speaker, text, dur)

		var shot: Dictionary = shots[min(i, shots.size() - 1)]
		var sfx := str(shot.get("sfx", ""))
		if not sfx.is_empty():
			AudioManager.play_sfx(sfx, -4.0)
		var from_p: Vector3 = shot.get("from", Vector3(0, 2, 12))
		var to_p: Vector3 = shot.get("to", from_p)
		var look_p: Vector3 = shot.get("look", Vector3.ZERO)

		var elapsed := 0.0
		while elapsed < dur and not _skip_requested:
			var t := clampf(elapsed / maxf(0.01, dur), 0.0, 1.0)
			_cam.global_position = from_p.lerp(to_p, t)
			_cam.look_at(look_p, Vector3.UP)
			await get_tree().process_frame
			elapsed += get_process_delta_time()


func _finish() -> void:
	_active = false
	_cam.current = false
	GameState.is_cutscene = false
	cutscene_finished.emit(_tag)
