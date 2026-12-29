extends Node

## Central autoload storing progression, nights, inventory, puzzles, clues, endings, and settings.

signal inventory_changed()
signal objective_updated(text: String)
signal night_changed(night: int)
signal subtitle_requested(speaker: String, text: String, duration: float)
signal note_collected(note_id: String)
signal ending_triggered(ending_id: String)
signal game_over_triggered()
signal toast_requested(text: String)
signal keypad_requested()

enum Difficulty { PRACTICE, NORMAL, HARD }

const MAX_NIGHTS := 5
const MAX_SLOTS := 5

var difficulty: int = Difficulty.NORMAL
var sensitivity: float = 0.22
var master_volume: float = 0.85
var music_enabled: bool = true

var current_night: int = 1
var is_in_game: bool = false
var is_cutscene: bool = false
var is_paused: bool = false
var is_hiding: bool = false

var keypad_code: String = "4729"
var keypad_unlocked: bool = false
var safe_code: String = "1984"

# Inventory holds item IDs (max 5 slots)
var inventory: Array[String] = []
var selected_slot: int = 0
var flashlight_on: bool = false
var flashlight_battery: float = 100.0
var stun_ammo: int = 2
var decoy_count: int = 2

# Story & puzzles progression
var collected_notes: Array[String] = []

# Ending 1: Main Door (4 locks)
var main_lock_planks_removed: bool = false
var main_lock_chain_cut: bool = false
var main_lock_padlock_open: bool = false
var main_lock_power_on: bool = false # Fuse placed in basement + keypad unlocked

# Ending 2: Backyard Vintage Car (4 parts)
var car_battery_installed: bool = false
var car_fuel_added: bool = false
var car_engine_tightened: bool = false # Wrench used
var car_key_used: bool = false

# Ending 3: Secret Basement Ritual / True Ending (Rescue Rohan)
var altar_locket_placed: bool = false
var altar_lamp_placed: bool = false
var altar_rohan_cell_open: bool = false
var dadi_banished: bool = false

# Door & lock flags
var shed_unlocked: bool = false
var backyard_door_unlocked: bool = false
var cellar_door_unlocked: bool = false
var master_safe_open: bool = false
var study_drawer_open: bool = false
var basement_fuse_placed: bool = false

# Unlocked endings tracking (persisted in user://)
var unlocked_endings: Array[String] = []
var play_time_seconds: float = 0.0

const SAVE_PATH := "user://purani_haveli_save.cfg"


func _ready() -> void:
	load_settings()


func _process(delta: float) -> void:
	if is_in_game and not is_paused and not is_cutscene:
		play_time_seconds += delta


func start_new_game(diff: int = Difficulty.NORMAL) -> void:
	difficulty = diff
	current_night = 1
	is_in_game = true
	is_cutscene = false
	is_paused = false
	is_hiding = false
	play_time_seconds = 0.0

	# Slightly vary keypad code each run for replayability
	var codes := ["4729", "3816", "5942", "6274"]
	keypad_code = codes[randi() % codes.size()]
	keypad_unlocked = false
	safe_code = "1984"

	inventory.clear()
	selected_slot = 0
	flashlight_on = true
	flashlight_battery = 100.0
	stun_ammo = 2
	decoy_count = 2
	collected_notes.clear()

	main_lock_planks_removed = false
	main_lock_chain_cut = false
	main_lock_padlock_open = false
	main_lock_power_on = false

	car_battery_installed = false
	car_fuel_added = false
	car_engine_tightened = false
	car_key_used = false

	altar_locket_placed = false
	altar_lamp_placed = false
	altar_rohan_cell_open = false
	dadi_banished = false

	shed_unlocked = false
	backyard_door_unlocked = false
	cellar_door_unlocked = false
	master_safe_open = false
	study_drawer_open = false
	basement_fuse_placed = false

	inventory_changed.emit()


func add_item(item_id: String) -> bool:
	if item_id == "battery":
		flashlight_battery = min(100.0, flashlight_battery + 55.0)
		toast_requested.emit("Battery charge hui! (+55%)")
		inventory_changed.emit()
		return true
	if item_id == "stun_dart":
		stun_ammo += 2
		toast_requested.emit("Stun Darts mile! (+2)")
		inventory_changed.emit()
		return true
	if item_id == "decoy_bottle":
		decoy_count += 2
		toast_requested.emit("Khaali Bottle mili! (+2 decoy)")
		inventory_changed.emit()
		return true

	if inventory.size() >= MAX_SLOTS:
		toast_requested.emit("Bag bhar gaya! Pehle kuch drop karo ya use karo.")
		return false
	inventory.append(item_id)
	selected_slot = inventory.size() - 1
	inventory_changed.emit()
	return true


func remove_item(item_id: String) -> bool:
	var idx := inventory.find(item_id)
	if idx == -1:
		return false
	inventory.remove_at(idx)
	if selected_slot >= inventory.size():
		selected_slot = max(0, inventory.size() - 1)
	inventory_changed.emit()
	return true


func has_item(item_id: String) -> bool:
	return inventory.has(item_id)


func get_selected_item() -> String:
	if selected_slot >= 0 and selected_slot < inventory.size():
		return inventory[selected_slot]
	return ""


func select_slot(idx: int) -> void:
	if idx >= 0 and idx < MAX_SLOTS:
		selected_slot = idx
		inventory_changed.emit()


func collect_note(note_id: String) -> void:
	if not collected_notes.has(note_id):
		collected_notes.append(note_id)
		note_collected.emit(note_id)
		update_objective()


func get_main_door_progress() -> int:
	var c := 0
	if main_lock_planks_removed:
		c += 1
	if main_lock_chain_cut:
		c += 1
	if main_lock_padlock_open:
		c += 1
	if main_lock_power_on and keypad_unlocked:
		c += 1
	return c


func get_car_progress() -> int:
	var c := 0
	if car_battery_installed:
		c += 1
	if car_fuel_added:
		c += 1
	if car_engine_tightened:
		c += 1
	if car_key_used:
		c += 1
	return c


func get_ritual_progress() -> int:
	var c := 0
	if altar_locket_placed:
		c += 1
	if altar_lamp_placed:
		c += 1
	if collected_notes.size() >= 5:
		c += 1
	return c


func update_objective() -> void:
	var md := get_main_door_progress()
	var cp := get_car_progress()
	var rp := get_ritual_progress()
	var msg := "Main Door: %d/4  |  Car: %d/4  |  Notes: %d/5" % [md, cp, collected_notes.size()]
	if rp >= 2:
		msg += "  |  Basement Altar ready!"
	objective_updated.emit(msg)


func record_ending(ending_id: String) -> void:
	if not unlocked_endings.has(ending_id):
		unlocked_endings.append(ending_id)
	save_settings()


func get_dadi_speed() -> float:
	match difficulty:
		Difficulty.PRACTICE:
			return 0.0
		Difficulty.HARD:
			return 4.35
		_:
			return 3.45


func get_dadi_stun_duration() -> float:
	match difficulty:
		Difficulty.HARD:
			return 18.0
		_:
			return 28.0


func save_settings() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("settings", "sensitivity", sensitivity)
	cfg.set_value("settings", "master_volume", master_volume)
	cfg.set_value("settings", "music_enabled", music_enabled)
	cfg.set_value("progress", "unlocked_endings", unlocked_endings)
	cfg.save(SAVE_PATH)


func load_settings() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(SAVE_PATH) == OK:
		sensitivity = float(cfg.get_value("settings", "sensitivity", 0.22))
		master_volume = float(cfg.get_value("settings", "master_volume", 0.85))
		music_enabled = bool(cfg.get_value("settings", "music_enabled", true))
		var saved_endings: Variant = cfg.get_value("progress", "unlocked_endings", [])
		if saved_endings is Array:
			unlocked_endings.clear()
			for e in saved_endings:
				unlocked_endings.append(str(e))
