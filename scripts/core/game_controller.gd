extends Node3D

## Orchestrates the HaveliWorld, PlayerController, DadiAI, CutsceneDirector, and MobileHUD.

@onready var world: HaveliWorld = $HaveliWorld
@onready var player: PlayerController = $Player
@onready var dadi: DadiAI = $Dadi
@onready var cutscenes: CutsceneDirector = $CutsceneDirector
@onready var hud: MobileHUD = $MobileHUD

const PLAYER_SPAWN := Vector3(-8.2, 3.7, 3.8)
const PLAYER_SPAWN_YAW := 0.25
const DADI_START_WP := "g_foyer"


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

	cutscenes.setup(world)
	cutscenes.cutscene_finished.connect(_on_cutscene_finished)

	dadi.setup_ai(player, world.waypoint_graph, DADI_START_WP)
	dadi.player_caught.connect(_on_player_caught)
	dadi.danger_updated.connect(func(danger: float, chasing: bool):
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
		player.camera.current = true
		GameState.night_changed.emit(GameState.current_night)
		var wk := StoryData.get_night_wakeup_lines(GameState.current_night)
		GameState.subtitle_requested.emit(str(wk["speaker"]), str(wk["text"]), 5.0)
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
	if GameState.is_cutscene:
		return
	player.on_caught_by_dadi()
	GameState.current_night += 1
	if GameState.current_night > GameState.MAX_NIGHTS:
		hud.set_cutscene_mode(true)
		cutscenes.play_ending("game_over")
		return

	GameState.night_changed.emit(GameState.current_night)
	player.reset_to_spawn(PLAYER_SPAWN, PLAYER_SPAWN_YAW)
	dadi.reset_for_new_night(DADI_START_WP)
	var wk := StoryData.get_night_wakeup_lines(GameState.current_night)
	GameState.subtitle_requested.emit(str(wk["speaker"]), str(wk["text"]), 5.2)
	GameState.toast_requested.emit("Pakde gaye! Ab Raat %d/5 shuru hui!" % GameState.current_night)


func _on_ending_triggered(ending_id: String) -> void:
	if GameState.is_cutscene:
		return
	hud.set_cutscene_mode(true)
	cutscenes.play_ending(ending_id)
