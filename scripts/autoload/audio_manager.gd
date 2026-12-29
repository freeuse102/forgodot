extends Node

## Manages layered studio horror ambience (Oculus Audio Pack 1 OGGs + WAV heartbeat/thunder),
## chase tension drone, randomized footsteps, distant creepy events, and attack/faint/wakeup cues.

var _sfx_cache: Dictionary = {}
var _rain_player: AudioStreamPlayer
var _ambience_player: AudioStreamPlayer
var _chase_player: AudioStreamPlayer
var _heartbeat_player: AudioStreamPlayer
var _sfx_pool: Array[AudioStreamPlayer] = []
var _event_timer: float = 14.0
var _thunder_timer: float = 20.0
var _chase_target_db: float = -80.0
var _master_duck_db: float = 0.0

const SINGLE_SOUNDS := {
	"amb_night": "res://assets/audio/sfx/amb_night.ogg",
	"amb_rain": "res://assets/audio/sfx/amb_rain.ogg",
	"amb_room": "res://assets/audio/sfx/amb_room.ogg",
	"drone_1": "res://assets/audio/sfx/drone_creepy_1.ogg",
	"drone_2": "res://assets/audio/sfx/drone_creepy_2.ogg",
	"heartbeat": "res://assets/audio/heartbeat.wav",
	"thunder": "res://assets/audio/thunder.wav",
	"impact_creepy": "res://assets/audio/sfx/impact_creepy.ogg",
	"strings_creepy": "res://assets/audio/sfx/strings_creepy.ogg",
	"organ_creepy": "res://assets/audio/sfx/organ_creepy.ogg",
	"wood_creak_1": "res://assets/audio/sfx/wood_creak_1.ogg",
	"wood_creak_2": "res://assets/audio/sfx/wood_creak_2.ogg",
	"chains_creepy": "res://assets/audio/sfx/chains_creepy.ogg",
	"clock_creepy": "res://assets/audio/sfx/clock_creepy.ogg",
	"whisper": "res://assets/audio/sfx/whisper_reverb.ogg",
	"dadi_groan": "res://assets/audio/sfx/dadi_groan.ogg",
	"dadi_laugh": "res://assets/audio/sfx/dadi_laugh.ogg",
	"dadi_scream": "res://assets/audio/sfx/dadi_scream.ogg",
	"player_hurt": "res://assets/audio/sfx/player_hurt.ogg",
	"player_breath": "res://assets/audio/sfx/player_breath.ogg",
	"door_creak": "res://assets/audio/sfx/door_open.ogg",
	"door_slam": "res://assets/audio/sfx/door_slam.ogg",
	"door_locked": "res://assets/audio/sfx/door_locked.ogg",
	"drawer_open": "res://assets/audio/sfx/drawer_open.ogg",
	"drawer_close": "res://assets/audio/sfx/drawer_close.ogg",
	"unlock": "res://assets/audio/sfx/unlock.ogg",
	"click": "res://assets/audio/sfx/click.ogg",
	"glass_break": "res://assets/audio/sfx/glass_break.ogg",
	"weapon_hit": "res://assets/audio/sfx/hit_hard.ogg",
	"metal_hit": "res://assets/audio/sfx/metal_hit.ogg",
	"pickup": "res://assets/audio/sfx/key_pickup.ogg",
	"note_pickup": "res://assets/audio/sfx/note_pickup.ogg",
	"swoosh": "res://assets/audio/sfx/swoosh.ogg",
	"car_engine": "res://assets/audio/sfx/car_start.ogg",
	"car_drive": "res://assets/audio/sfx/car_drive.ogg",
	"ending_chord": "res://assets/audio/sfx/ending_victory.ogg",
	"ending_loss": "res://assets/audio/sfx/ending_loss.ogg",
	"ritual_magic": "res://assets/audio/sfx/ritual_magic.ogg",
	"jumpscare": "res://assets/audio/sfx/impact_creepy.ogg",
}

const STEP_VARIANTS := {
	"wood_walk": [
		"res://assets/audio/sfx/step_wood_1.ogg",
		"res://assets/audio/sfx/step_wood_2.ogg",
		"res://assets/audio/sfx/step_wood_3.ogg",
	],
	"wood_run": [
		"res://assets/audio/sfx/run_wood_1.ogg",
		"res://assets/audio/sfx/run_wood_2.ogg",
	],
	"stone": [
		"res://assets/audio/sfx/step_stone_1.ogg",
		"res://assets/audio/sfx/step_stone_2.ogg",
	],
	"grass": [
		"res://assets/audio/sfx/step_grass_1.ogg",
	],
}

var _step_streams: Dictionary = {}


func _ready() -> void:
	for k in SINGLE_SOUNDS.keys():
		var path: String = SINGLE_SOUNDS[k]
		if ResourceLoader.exists(path):
			var s := load(path) as AudioStream
			if s:
				if k in ["amb_night", "amb_rain", "amb_room", "drone_1", "drone_2", "car_drive"]:
					if s is AudioStreamOggVorbis:
						s.loop = true
				if k == "heartbeat" and s is AudioStreamWAV:
					s.loop_mode = AudioStreamWAV.LOOP_FORWARD
				_sfx_cache[k] = s

	for cat in STEP_VARIANTS.keys():
		var arr: Array[AudioStream] = []
		for p in STEP_VARIANTS[cat]:
			if ResourceLoader.exists(p):
				var st := load(p) as AudioStream
				if st:
					arr.append(st)
		_step_streams[cat] = arr

	_ambience_player = AudioStreamPlayer.new()
	_rain_player = AudioStreamPlayer.new()
	_chase_player = AudioStreamPlayer.new()
	_heartbeat_player = AudioStreamPlayer.new()
	add_child(_ambience_player)
	add_child(_rain_player)
	add_child(_chase_player)
	add_child(_heartbeat_player)

	if _sfx_cache.has("amb_night"):
		_ambience_player.stream = _sfx_cache["amb_night"]
		_ambience_player.volume_db = -17.0
	elif _sfx_cache.has("amb_room"):
		_ambience_player.stream = _sfx_cache["amb_room"]
		_ambience_player.volume_db = -15.0

	if _sfx_cache.has("amb_rain"):
		_rain_player.stream = _sfx_cache["amb_rain"]
		_rain_player.volume_db = -21.0

	if _sfx_cache.has("drone_1"):
		_chase_player.stream = _sfx_cache["drone_1"]
		_chase_player.volume_db = -80.0

	if _sfx_cache.has("heartbeat"):
		_heartbeat_player.stream = _sfx_cache["heartbeat"]
		_heartbeat_player.volume_db = -80.0

	for _i in range(12):
		var p := AudioStreamPlayer.new()
		add_child(p)
		_sfx_pool.append(p)

	apply_volume()


func apply_volume() -> void:
	var bus_idx := AudioServer.get_bus_index("Master")
	if bus_idx >= 0:
		AudioServer.set_bus_volume_db(bus_idx, linear_to_db(maxf(0.001, GameState.master_volume)))


func start_ambience() -> void:
	if not GameState.music_enabled:
		return
	if _ambience_player.stream and not _ambience_player.playing:
		_ambience_player.play()
	if _rain_player.stream and not _rain_player.playing:
		_rain_player.play()


func stop_all_loops() -> void:
	_ambience_player.stop()
	_rain_player.stop()
	_chase_player.stop()
	_heartbeat_player.stop()


func set_indoor_rain_muffle(indoor: bool) -> void:
	if _rain_player:
		_rain_player.volume_db = -23.0 if indoor else -14.0


func set_tension(danger: float, chasing: bool) -> void:
	if not GameState.music_enabled:
		_chase_target_db = -80.0
		_heartbeat_player.volume_db = -80.0
		return

	if danger > 0.12:
		if _heartbeat_player.stream and not _heartbeat_player.playing:
			_heartbeat_player.play()
		_heartbeat_player.volume_db = lerpf(-32.0, -4.5, clampf(danger, 0.0, 1.0))
		_heartbeat_player.pitch_scale = lerpf(0.88, 1.48, clampf(danger, 0.0, 1.0))
	else:
		_heartbeat_player.volume_db = -80.0

	_chase_target_db = -9.0 if chasing else (-24.0 if danger > 0.55 else -80.0)
	if _chase_target_db > -70.0 and _chase_player.stream and not _chase_player.playing:
		_chase_player.play()


func _process(delta: float) -> void:
	_chase_player.volume_db = lerpf(_chase_player.volume_db, _chase_target_db + _master_duck_db, minf(1.0, delta * 3.5))
	if _chase_player.volume_db < -76.0 and _chase_player.playing and _chase_target_db < -70.0:
		_chase_player.stop()

	if GameState.is_in_game and not GameState.is_paused and not GameState.is_cutscene and GameState.music_enabled:
		_thunder_timer -= delta
		if _thunder_timer <= 0.0:
			_thunder_timer = randf_range(22.0, 42.0)
			play_sfx("thunder", -16.0, randf_range(0.85, 1.06))

		# Subtle distant haunted house events (wood creaks, chains, clock, whisper)
		_event_timer -= delta
		if _event_timer <= 0.0:
			_event_timer = randf_range(16.0, 32.0)
			var pool := ["wood_creak_1", "wood_creak_2", "chains_creepy", "clock_creepy", "whisper"]
			var pick: String = pool[randi() % pool.size()]
			play_sfx(pick, -19.0, randf_range(0.82, 1.08))


func play_step(surface: String = "wood_walk", volume_db: float = -12.0, pitch_override: float = -1.0) -> void:
	var arr: Array = _step_streams.get(surface, _step_streams.get("wood_walk", []))
	if arr.is_empty():
		play_sfx("click", volume_db - 6.0, 0.5)
		return
	var stream: AudioStream = arr[randi() % arr.size()]
	var p := _get_free_player()
	p.stream = stream
	p.volume_db = volume_db
	p.pitch_scale = pitch_override if pitch_override > 0.0 else randf_range(0.88, 1.12)
	p.play()


func play_dadi_attack() -> void:
	play_sfx("dadi_scream", -2.0, randf_range(0.9, 1.02))
	play_sfx("impact_creepy", -3.0, 0.95)
	play_sfx("weapon_hit", -1.5, 0.8)


func play_player_faint() -> void:
	play_sfx("player_hurt", -3.0, 0.92)
	play_sfx("drone_2", -12.0, 0.72)


func play_player_wakeup() -> void:
	play_sfx("player_breath", -5.0, 0.95)
	play_sfx("wood_creak_1", -15.0, 0.9)


func play_sfx(sound_key: String, volume_db: float = -6.0, pitch: float = 1.0) -> void:
	if not _sfx_cache.has(sound_key):
		return
	var p := _get_free_player()
	p.stream = _sfx_cache[sound_key]
	p.volume_db = volume_db
	p.pitch_scale = pitch
	p.play()


func _get_free_player() -> AudioStreamPlayer:
	for p in _sfx_pool:
		if not p.playing:
			return p
	return _sfx_pool[0]
