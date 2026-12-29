extends Node

## Manages horror ambience, chase music, heartbeat, thunder, and one-shot SFX.

var _sfx_cache: Dictionary = {}
var _ambience_player: AudioStreamPlayer
var _chase_player: AudioStreamPlayer
var _heartbeat_player: AudioStreamPlayer
var _thunder_timer: float = 16.0
var _sfx_pool: Array[AudioStreamPlayer] = []

const SOUNDS := {
	"ambience": "res://assets/audio/ambience_haveli.wav",
	"chase": "res://assets/audio/chase_drone.wav",
	"heartbeat": "res://assets/audio/heartbeat.wav",
	"footstep": "res://assets/audio/footstep_wood.wav",
	"door_creak": "res://assets/audio/door_creak.wav",
	"door_slam": "res://assets/audio/door_slam.wav",
	"pickup": "res://assets/audio/pickup.wav",
	"unlock": "res://assets/audio/unlock.wav",
	"jumpscare": "res://assets/audio/jumpscare.wav",
	"thunder": "res://assets/audio/thunder.wav",
	"click": "res://assets/audio/click.wav",
	"weapon_hit": "res://assets/audio/weapon_hit.wav",
	"glass_break": "res://assets/audio/glass_break.wav",
	"whisper": "res://assets/audio/whisper.wav",
	"car_engine": "res://assets/audio/car_engine.wav",
	"ending_chord": "res://assets/audio/ending_chord.wav",
}


func _ready() -> void:
	for k in SOUNDS.keys():
		if ResourceLoader.exists(SOUNDS[k]):
			var s: AudioStream = load(SOUNDS[k])
			if s is AudioStreamWAV and k in ["ambience", "chase", "heartbeat"]:
				s.loop_mode = AudioStreamWAV.LOOP_FORWARD
			_sfx_cache[k] = s

	_ambience_player = AudioStreamPlayer.new()
	_chase_player = AudioStreamPlayer.new()
	_heartbeat_player = AudioStreamPlayer.new()
	add_child(_ambience_player)
	add_child(_chase_player)
	add_child(_heartbeat_player)

	if _sfx_cache.has("ambience"):
		_ambience_player.stream = _sfx_cache["ambience"]
		_ambience_player.volume_db = -14.0
	if _sfx_cache.has("chase"):
		_chase_player.stream = _sfx_cache["chase"]
		_chase_player.volume_db = -80.0
	if _sfx_cache.has("heartbeat"):
		_heartbeat_player.stream = _sfx_cache["heartbeat"]
		_heartbeat_player.volume_db = -80.0

	for _i in range(8):
		var p := AudioStreamPlayer.new()
		add_child(p)
		_sfx_pool.append(p)

	apply_volume()


func apply_volume() -> void:
	var bus_idx := AudioServer.get_bus_index("Master")
	if bus_idx >= 0:
		AudioServer.set_bus_volume_db(bus_idx, linear_to_db(max(0.001, GameState.master_volume)))


func start_ambience() -> void:
	if GameState.music_enabled and _ambience_player.stream and not _ambience_player.playing:
		_ambience_player.play()


func stop_all_loops() -> void:
	_ambience_player.stop()
	_chase_player.stop()
	_heartbeat_player.stop()


func set_tension(danger: float, chasing: bool) -> void:
	if not GameState.music_enabled:
		_chase_player.volume_db = -80.0
		_heartbeat_player.volume_db = -80.0
		return

	if danger > 0.08:
		if _heartbeat_player.stream and not _heartbeat_player.playing:
			_heartbeat_player.play()
		_heartbeat_player.volume_db = lerp(-34.0, -4.0, clamp(danger, 0.0, 1.0))
		_heartbeat_player.pitch_scale = lerp(0.9, 1.45, clamp(danger, 0.0, 1.0))
	else:
		_heartbeat_player.volume_db = -80.0

	if chasing:
		if _chase_player.stream and not _chase_player.playing:
			_chase_player.play()
		_chase_player.volume_db = lerp(_chase_player.volume_db, -10.0, 0.1)
	else:
		_chase_player.volume_db = lerp(_chase_player.volume_db, -80.0, 0.06)


func _process(delta: float) -> void:
	if GameState.is_in_game and not GameState.is_paused and GameState.music_enabled:
		_thunder_timer -= delta
		if _thunder_timer <= 0.0:
			_thunder_timer = randf_range(18.0, 38.0)
			play_sfx("thunder", -16.0, randf_range(0.85, 1.08))


func play_sfx(sound_key: String, volume_db: float = -6.0, pitch: float = 1.0) -> void:
	if not _sfx_cache.has(sound_key):
		return
	for p in _sfx_pool:
		if not p.playing:
			p.stream = _sfx_cache[sound_key]
			p.volume_db = volume_db
			p.pitch_scale = pitch
			p.play()
			return
	# Fallback reuse first
	var fb := _sfx_pool[0]
	fb.stream = _sfx_cache[sound_key]
	fb.volume_db = volume_db
	fb.pitch_scale = pitch
	fb.play()
