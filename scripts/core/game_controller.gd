extends Node3D

## Orchestrates HaveliWorld, PlayerController, DadiAI, CutsceneDirector, and MobileHUD,
## including the full Dadi ATTACK -> Player FAINT (behos) -> Night Card -> Bed WAKEUP sequence!

@onready var world: HaveliWorld = $HaveliWorld
@onready var player: PlayerController = $Player
@onready var dadi: DadiAI = $Dadi
@onready var cutscenes: CutsceneDirector = $CutsceneDirector
@onready var hud: MobileHUD = $MobileHUD

const GUEST_BED_POS := Vector3(-9.75, 4.18, 6.8)
const PLAYER_SPAWN := Vector3(-8.0, 3.7, 5.2)
const PLAYER_SPAWN_YAW := -1.52 # Facing toward Guest Room doorway (+X)
const DADI_START_WP := "g_foyer"
const DADI_RESET_WP := "g_dining"

var _handling_catch: bool = false


func _ready() -> void:
	hud.bind_player(player)
	hud.skip_cutscene_pressed.connect(func(): cutscenes.skip())
	hud.restart_pressed.connect(func():
		GameState.start_new_game(GameState.difficulty)
		get_tree().change_scene_to_file("res://scenes/game.tscn")
	)
	hud.menu_pressed.connect(func():
		GameState.is_in_game = false
		get_tree().change_scene_to_file("res://scenes/main_menu.tscn")
	)

	cutscenes.setup(world, dadi, hud)
	cutscenes.cutscene_finished.connect(_on_cutscene_finished)

	dadi.setup_ai(player, world.waypoint_graph, DADI_START_WP)
	dadi.player_caught.connect(_on_player_caught)
	dadi.danger_updated.connect(func(danger: float, chasing: bool):
		if not _handling_catch:
			hud.set_danger(danger)
			AudioManager.set_tension(danger, chasing)
	)

	GameState.ending_triggered.connect(_on_ending_triggered)
	AudioManager.start_ambience()

	player.reset_to_spawn(PLAYER_SPAWN, PLAYER_SPAWN_YAW)
	hud.set_cutscene_mode(true)
	cutscenes.play_intro()


func _on_cutscene_finished(tag: String) -> void:
	if tag == "intro":
		hud.set_cutscene_mode(false)
		dadi.exit_cutscene_to_patrol(DADI_START_WP)
		GameState.night_changed.emit(GameState.current_night)
		hud.set_blink(1.0)
		await player.play_wakeup_from_bed(PLAYER_SPAWN, GUEST_BED_POS, PLAYER_SPAWN_YAW, _apply_wakeup_blink)
		hud.set_blink(0.0)
		hud.set_dizzy(0.0)
		var wk := StoryData.get_night_wakeup_lines(GameState.current_night)
		GameState.subtitle_requested.emit(str(wk["speaker"]), str(wk["text"]), 5.2)
	elif tag == "game_over":
		hud.show_end_screen(
			"GAME OVER — RAAT 5/5",
			"Dadi ne tumhe hamesha ke liye Haveli mein kaid kar liya.\nNotes padho, crouch karke chalo aur Bed/Almari mein chhupo!"
		)
	elif tag == "main_door":
		hud.show_end_screen(
			"ENDING 1/3: BHAAG NIKLO",
			"Tum Main Door tod kar zinda nikal gaye!\nUnlocked Endings: %d/3\n(Hint: Backyard Car aur Basement Ritual endings try karo!)" % GameState.unlocked_endings.size()
		)
	elif tag == "car_escape":
		hud.show_end_screen(
			"ENDING 2/3: AAKHIRI SAFAR",
			"Purani car start karke gate tod diya!\nUnlocked Endings: %d/3\n(Hint: True Ending ke liye Basement mein Rohan ko bachao!)" % GameState.unlocked_endings.size()
		)
	elif tag == "true_ritual":
		hud.show_end_screen(
			"ENDING 3/3: TRUE ENDING — ROHAN KA SACH",
			"SHABAASH! Tumne Dadi ka shraap tod kar apne bhai Rohan ko zinda bacha liya!\nUnlocked Endings: %d/3" % GameState.unlocked_endings.size()
		)


func _on_player_caught() -> void:
	if GameState.is_cutscene or _handling_catch:
		return
	_handling_catch = true
	GameState.is_cutscene = true
	hud.set_cutscene_mode(true)
	hud.set_letterbox(true)
	hud.set_danger(1.0)
	AudioManager.set_tension(0.95, true)

	# 1. Dadi steps right in front of Aarav and performs overhead CANE ATTACK SLAM!
	dadi.begin_attack_animation(player.global_position)
	player.on_caught_by_dadi()

	# 2. Player camera snaps toward Dadi's glowing eyes, shakes violently, then COLLAPSES (behos)!
	await player.play_attack_and_faint(dadi.get_face_world_pos(), func():
		hud.set_dizzy(0.9)
	)

	# 3. Fade smoothly to pure blackout
	var ft := 0.0
	while ft < 0.7:
		var dt := get_process_delta_time()
		ft += dt
		hud.set_blackout(clampf(ft / 0.7, 0.0, 1.0))
		await get_tree().process_frame

	AudioManager.set_tension(0.0, false)
	hud.set_danger(0.0)
	GameState.current_night += 1

	if GameState.current_night > GameState.MAX_NIGHTS:
		hud.set_dizzy(0.0)
		hud.set_blackout(0.0)
		_handling_catch = false
		cutscenes.play_ending("game_over")
		return

	# 4. Show dramatic Blackout Night Card ("RAAT X / 5")
	GameState.night_changed.emit(GameState.current_night)
	hud.show_night_card(
		"RAAT %d / 5" % GameState.current_night,
		StoryData.get_faint_card_line(GameState.current_night)
	)
	AudioManager.play_sfx("organ_creepy", -11.0, 0.9)
	await get_tree().create_timer(2.6).timeout
	hud.hide_night_card()

	# 5. Reset Dadi downstairs & wake player up RIGHT IN THE GUEST ROOM BED with eyelid blink!
	dadi.reset_for_new_night(DADI_RESET_WP)
	hud.set_letterbox(false)
	hud.set_blackout(0.0)
	hud.set_dizzy(0.65)
	hud.set_blink(1.0)
	await player.play_wakeup_from_bed(PLAYER_SPAWN, GUEST_BED_POS, PLAYER_SPAWN_YAW, _apply_wakeup_blink)

	hud.set_dizzy(0.0)
	hud.set_blink(0.0)
	hud.set_cutscene_mode(false)
	GameState.is_cutscene = false
	_handling_catch = false

	var wk := StoryData.get_night_wakeup_lines(GameState.current_night)
	GameState.subtitle_requested.emit(str(wk["speaker"]), str(wk["text"]), 5.2)


func _apply_wakeup_blink(k: float) -> void:
	# Realistic double-blink waking curve driven cleanly by wakeup progress 0..1
	var blink := 0.0
	if k < 0.24:
		blink = lerpf(1.0, 0.36, k / 0.24)
	elif k < 0.36:
		blink = lerpf(0.36, 0.88, (k - 0.24) / 0.12)
	elif k < 0.62:
		blink = lerpf(0.88, 0.18, (k - 0.36) / 0.26)
	elif k < 0.72:
		blink = lerpf(0.18, 0.52, (k - 0.62) / 0.10)
	else:
		blink = lerpf(0.52, 0.0, (k - 0.72) / 0.28)
	hud.set_blink(blink)
	hud.set_dizzy(lerpf(0.65, 0.0, clampf(k, 0.0, 1.0)))


func _on_ending_triggered(ending_id: String) -> void:
	if GameState.is_cutscene or _handling_catch:
		return
	hud.set_cutscene_mode(true)
	cutscenes.play_ending(ending_id)
