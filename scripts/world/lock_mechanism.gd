class_name LockMechanism
extends Interactable

## Handles multi-step escape puzzles:
## - Main Door locks (planks/chain/padlock/keypad)
## - Basement Fuse Box
## - Backyard Vintage Car repair slots (battery/fuel/wrench/key)
## - Secret Basement Altar & Rohan Cell (Ending 3)

enum Kind {
	MAIN_PLANKS,
	MAIN_CHAIN,
	MAIN_PADLOCK,
	MAIN_KEYPAD,
	BASEMENT_FUSE,
	CAR_BATTERY,
	CAR_FUEL,
	CAR_WRENCH,
	CAR_KEY_START,
	ALTAR_LOCKET,
	ALTAR_LAMP,
	ROHAN_CELL,
}

@export var kind: Kind = Kind.MAIN_PLANKS
var linked_visual: Node3D = null
var completed: bool = false


func setup(k: Kind, visual: Node3D = null) -> void:
	kind = k
	linked_visual = visual
	_refresh_prompt()


func _refresh_prompt() -> void:
	if completed:
		prompt_text = ""
		is_enabled = false
		return
	match kind:
		Kind.MAIN_PLANKS:
			prompt_text = "Lakdi ke Planks todo [Crowbar]"
		Kind.MAIN_CHAIN:
			prompt_text = "Chain kaato [Bolt Cutters]"
		Kind.MAIN_PADLOCK:
			prompt_text = "Padlock kholo [Padlock Key]"
		Kind.MAIN_KEYPAD:
			if not GameState.basement_fuse_placed:
				prompt_text = "Keypad BAND hai (Basement mein Fuse lagao)"
			elif GameState.keypad_unlocked:
				prompt_text = "Keypad UNLOCKED"
			else:
				prompt_text = "Keypad Code daalo"
		Kind.BASEMENT_FUSE:
			prompt_text = "Fuse lagao [Main Fuse]"
		Kind.CAR_BATTERY:
			prompt_text = "Car Battery lagao [Car Battery]"
		Kind.CAR_FUEL:
			prompt_text = "Petrol bharo [Petrol Can]"
		Kind.CAR_WRENCH:
			prompt_text = "Engine tight karo [Wrench]"
		Kind.CAR_KEY_START:
			prompt_text = "Car start karke Bhaago! [Car Key]"
		Kind.ALTAR_LOCKET:
			prompt_text = "Altar par Locket rakho [Rohan Ka Locket]"
		Kind.ALTAR_LAMP:
			prompt_text = "Altar par Purana Diya jalao [Purana Diya]"
		Kind.ROHAN_CELL:
			if not GameState.dadi_banished:
				prompt_text = "Pehle Altar Ritual poora karo (Locket + Diya)!"
			else:
				prompt_text = "Rohan ka pinjra kholo! [Tunnel Cell Key]"


func get_prompt(_player: Node) -> String:
	_refresh_prompt()
	return prompt_text


func interact(_player: Node) -> void:
	if completed:
		return

	match kind:
		Kind.MAIN_PLANKS:
			if GameState.has_item("crowbar"):
				GameState.main_lock_planks_removed = true
				completed = true
				if linked_visual:
					linked_visual.visible = false
				AudioManager.play_sfx("weapon_hit", -3.0, 0.85)
				GameState.toast_requested.emit("Planks toot gaye! (Main Door progress: %d/4)" % GameState.get_main_door_progress())
				emit_sound(global_position, 22.0, "planks")
			else:
				GameState.toast_requested.emit("Chahiye: Crowbar (Sariya)!")
		Kind.MAIN_CHAIN:
			if GameState.has_item("bolt_cutters"):
				GameState.main_lock_chain_cut = true
				completed = true
				if linked_visual:
					linked_visual.visible = false
				AudioManager.play_sfx("unlock", -2.0, 0.85)
				GameState.toast_requested.emit("Chain kat gayi! (Main Door: %d/4)" % GameState.get_main_door_progress())
				emit_sound(global_position, 18.0, "chain")
			else:
				GameState.toast_requested.emit("Chahiye: Bolt Cutters!")
		Kind.MAIN_PADLOCK:
			if GameState.has_item("padlock_key"):
				GameState.main_lock_padlock_open = true
				GameState.remove_item("padlock_key")
				completed = true
				if linked_visual:
					linked_visual.visible = false
				AudioManager.play_sfx("unlock", -2.0, 1.05)
				GameState.toast_requested.emit("Padlock khul gaya! (Main Door: %d/4)" % GameState.get_main_door_progress())
				emit_sound(global_position, 14.0, "padlock")
			else:
				GameState.toast_requested.emit("Chahiye: Padlock Key!")
		Kind.MAIN_KEYPAD:
			if not GameState.basement_fuse_placed:
				GameState.toast_requested.emit("Power band hai! Pehle Basement ke Boiler Room mein Fuse lagao.")
				AudioManager.play_sfx("click", -4.0, 0.6)
			elif not GameState.keypad_unlocked:
				GameState.keypad_requested.emit()
		Kind.BASEMENT_FUSE:
			if GameState.has_item("fuse"):
				GameState.basement_fuse_placed = true
				GameState.main_lock_power_on = true
				GameState.remove_item("fuse")
				completed = true
				if linked_visual:
					linked_visual.visible = true
				AudioManager.play_sfx("unlock", -3.0, 1.25)
				GameState.toast_requested.emit("Power ON ho gayi! Ab Main Door Keypad chalu hai!")
				emit_sound(global_position, 16.0, "power")
			else:
				GameState.toast_requested.emit("Chahiye: Main Fuse!")
		Kind.CAR_BATTERY:
			if GameState.has_item("car_battery"):
				GameState.car_battery_installed = true
				GameState.remove_item("car_battery")
				completed = true
				AudioManager.play_sfx("unlock", -4.0, 0.9)
				GameState.toast_requested.emit("Car Battery lag gayi! (Car: %d/4)" % GameState.get_car_progress())
				emit_sound(global_position, 14.0, "car")
			else:
				GameState.toast_requested.emit("Chahiye: Car Battery!")
		Kind.CAR_FUEL:
			if GameState.has_item("fuel_can"):
				GameState.car_fuel_added = true
				GameState.remove_item("fuel_can")
				completed = true
				AudioManager.play_sfx("pickup", -4.0, 0.7)
				GameState.toast_requested.emit("Petrol bhar diya! (Car: %d/4)" % GameState.get_car_progress())
			else:
				GameState.toast_requested.emit("Chahiye: Petrol Can!")
		Kind.CAR_WRENCH:
			if GameState.has_item("wrench"):
				GameState.car_engine_tightened = true
				completed = true
				AudioManager.play_sfx("unlock", -3.0, 0.75)
				GameState.toast_requested.emit("Engine tight ho gaya! (Car: %d/4)" % GameState.get_car_progress())
				emit_sound(global_position, 16.0, "car")
			else:
				GameState.toast_requested.emit("Chahiye: Wrench (Pana)!")
		Kind.CAR_KEY_START:
			if not (GameState.car_battery_installed and GameState.car_fuel_added and GameState.car_engine_tightened):
				GameState.toast_requested.emit("Pehle Battery, Petrol aur Wrench ka kaam poora karo! (%d/3)" % [int(GameState.car_battery_installed) + int(GameState.car_fuel_added) + int(GameState.car_engine_tightened)])
			elif GameState.has_item("car_key"):
				GameState.car_key_used = true
				GameState.remove_item("car_key")
				completed = true
				AudioManager.play_sfx("car_engine", -1.0)
				GameState.ending_triggered.emit("car_escape")
			else:
				GameState.toast_requested.emit("Chahiye: Car Key!")
		Kind.ALTAR_LOCKET:
			if GameState.has_item("old_locket"):
				GameState.altar_locket_placed = true
				GameState.remove_item("old_locket")
				completed = true
				if linked_visual:
					linked_visual.visible = true
				AudioManager.play_sfx("ending_chord", -9.0, 0.9)
				GameState.toast_requested.emit("Rohan ka Locket Altar par rakh diya!")
				_check_ritual_complete()
			else:
				GameState.toast_requested.emit("Chahiye: Rohan Ka Locket!")
		Kind.ALTAR_LAMP:
			if GameState.has_item("ritual_lamp"):
				GameState.altar_lamp_placed = true
				GameState.remove_item("ritual_lamp")
				completed = true
				if linked_visual:
					linked_visual.visible = true
				AudioManager.play_sfx("ending_chord", -8.0, 1.05)
				GameState.toast_requested.emit("Purana Diya jal utha!")
				_check_ritual_complete()
			else:
				GameState.toast_requested.emit("Chahiye: Purana Diya!")
		Kind.ROHAN_CELL:
			if not GameState.dadi_banished:
				GameState.toast_requested.emit("Pehle Altar par Locket aur Purana Diya rakho!")
			elif GameState.has_item("rohan_cell_key"):
				GameState.altar_rohan_cell_open = true
				completed = true
				AudioManager.play_sfx("unlock", -2.0)
				GameState.ending_triggered.emit("true_ritual")
			else:
				GameState.toast_requested.emit("Chahiye: Tunnel Cell Key!")

	GameState.update_objective()
	_refresh_prompt()


func _check_ritual_complete() -> void:
	if GameState.altar_locket_placed and GameState.altar_lamp_placed:
		GameState.dadi_banished = true
		AudioManager.play_sfx("whisper", -2.0, 0.72)
		GameState.subtitle_requested.emit("Dadi", "AAHHH! Mera shraap toot raha hai...!!", 4.5)
		GameState.toast_requested.emit("Altar jal utha! Dadi kamzor ho gayi — ab Rohan ka pinjra kholo!")
		get_tree().call_group("dadi", "stun_for", 45.0)
