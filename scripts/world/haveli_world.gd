class_name HaveliWorld
extends Node3D

## Builds the entire Purani Haveli: 2 full floors + Basement + Secret Ritual Chamber + Backyard,
## with distinct PBR room designs, furniture, hiding spots, locks, weapons, notes, and AI graph.

var waypoint_graph: Dictionary = {}
var _car_headlights: Array[SpotLight3D] = []
var _moon_light: DirectionalLight3D
var _lightning_timer: float = 14.0
var _world_env: WorldEnvironment


func _ready() -> void:
	add_to_group("world_root")
	_setup_environment()
	_build_ground_floor()
	_build_first_floor()
	_build_basement()
	_build_backyard_and_front()
	_build_stairs()
	_build_furniture_and_hiding()
	_build_puzzles_and_items()
	_build_rohan_npc()
	_build_waypoints()


func _process(delta: float) -> void:
	# Atmospheric lightning flash outside windows & backyard
	if _moon_light and not GameState.is_paused:
		_lightning_timer -= delta
		if _lightning_timer <= 0.0:
			if _lightning_timer > -0.16:
				_moon_light.light_energy = 2.6
			elif _lightning_timer > -0.32:
				_moon_light.light_energy = 0.48
			elif _lightning_timer > -0.44:
				_moon_light.light_energy = 1.9
			else:
				_moon_light.light_energy = 0.48
				_lightning_timer = randf_range(16.0, 32.0)


func set_car_headlights(on: bool) -> void:
	for l in _car_headlights:
		l.visible = on


func set_sunrise_mood() -> void:
	if _world_env and _world_env.environment:
		var env := _world_env.environment
		env.background_color = Color(0.55, 0.42, 0.32)
		env.ambient_light_color = Color(0.85, 0.65, 0.48)
		env.ambient_light_energy = 0.9
		env.fog_light_color = Color(0.75, 0.55, 0.40)
		env.fog_density = 0.015
	if _moon_light:
		_moon_light.light_color = Color(1.0, 0.78, 0.45)
		_moon_light.light_energy = 2.0


func _setup_environment() -> void:
	_world_env = WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.025, 0.032, 0.055)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.14, 0.16, 0.22)
	env.ambient_light_energy = 0.55
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_exposure = 1.08
	env.glow_enabled = true
	env.glow_intensity = 0.45
	env.glow_bloom = 0.18
	env.fog_enabled = true
	env.fog_light_color = Color(0.05, 0.06, 0.09)
	env.fog_density = 0.022
	_world_env.environment = env
	add_child(_world_env)

	_moon_light = DirectionalLight3D.new()
	_moon_light.light_color = Color(0.45, 0.58, 0.85)
	_moon_light.light_energy = 0.48
	_moon_light.rotation_degrees = Vector3(-42, 28, 0)
	_moon_light.shadow_enabled = true
	add_child(_moon_light)


func _build_ground_floor() -> void:
	var g := Node3D.new()
	g.name = "GroundFloor"
	add_child(g)

	var mat_floor_dark := TextureFactory.get_pbr("wood_floor_dark", Vector3(6, 5, 1), 0.82)
	var mat_floor_warm := TextureFactory.get_pbr("wood_floor_warm", Vector3(4, 4, 1), 0.78)
	var mat_kitchen_tile := TextureFactory.get_pbr("tile_kitchen", Vector3(4, 4, 1), 0.65)
	var mat_concrete := TextureFactory.get_pbr("concrete_floor", Vector3(4, 3, 1), 0.9)
	var mat_wall_wood := TextureFactory.get_pbr("wood_wall_old", Vector3(5, 2, 1), 0.86)
	var mat_wall_dining := TextureFactory.get_pbr("wallpaper_dining", Vector3(4, 2, 1), 0.85)
	var mat_wall_kitchen := TextureFactory.get_pbr("wallpaper_kitchen", Vector3(4, 2, 1), 0.88)
	var mat_carpet := TextureFactory.get_pbr("carpet_royal", Vector3(1, 3, 1), 0.95)
	var mat_ceiling := TextureFactory.get_pbr("plaster_old", Vector3(6, 5, 1), 0.92)
	var h := 3.45

	# Floor slabs leaving stairwell cutout for Basement at x=[4.6..7.8], z=[-8.2..-1.2]
	HouseBuilder.add_box(g, Vector3(16.6, 0.2, 20.0), Vector3(-3.7, -0.1, 0), mat_floor_dark, true)
	HouseBuilder.add_box(g, Vector3(4.2, 0.2, 20.0), Vector3(9.9, -0.1, 0), mat_floor_dark, true)
	HouseBuilder.add_box(g, Vector3(3.2, 0.2, 11.2), Vector3(6.2, -0.1, 4.4), mat_floor_dark, true)
	HouseBuilder.add_box(g, Vector3(3.2, 0.2, 1.8), Vector3(6.2, -0.1, -9.1), mat_floor_dark, true)

	# Distinct room floor overlays (no collision, slight y offset)
	HouseBuilder.add_box(g, Vector3(8.0, 0.02, 10.0), Vector3(-8.0, 0.01, -5.0), mat_kitchen_tile, false)
	HouseBuilder.add_box(g, Vector3(8.0, 0.02, 10.0), Vector3(8.0, 0.01, 5.0), mat_floor_warm, false)
	HouseBuilder.add_box(g, Vector3(8.6, 0.02, 9.8), Vector3(0.3, 0.01, -5.0), mat_concrete, false)
	# Royal Foyer Carpet Runner
	HouseBuilder.add_box(g, Vector3(2.4, 0.03, 8.6), Vector3(0.0, 0.02, 5.6), mat_carpet, false)

	# Ground Floor Ceiling (forms 1st floor under-slab, leaving Main Stairwell cutout x=[-2.4..2.4], z=[-4.5..2.3])
	HouseBuilder.add_box(g, Vector3(9.6, 0.18, 20.0), Vector3(-7.2, 3.51, 0), mat_ceiling, true)
	HouseBuilder.add_box(g, Vector3(9.6, 0.18, 20.0), Vector3(7.2, 3.51, 0), mat_ceiling, true)
	HouseBuilder.add_box(g, Vector3(4.8, 0.18, 7.7), Vector3(0, 3.51, 6.15), mat_ceiling, true)
	HouseBuilder.add_box(g, Vector3(4.8, 0.18, 5.5), Vector3(0, 3.51, -7.25), mat_ceiling, true)

	# Exterior walls
	HouseBuilder.add_wall_with_door(g, Vector3(0, 0, 10.0), 24.0, h, 0.3, true, 0.0, 1.8, 2.45, mat_wall_wood)
	HouseBuilder.add_wall_with_door(g, Vector3(0, 0, -10.0), 24.0, h, 0.3, true, 0.0, 1.4, 2.35, mat_wall_wood)
	HouseBuilder.add_box(g, Vector3(0.3, h, 20.0), Vector3(-12.0, h * 0.5, 0), mat_wall_wood, true)
	HouseBuilder.add_box(g, Vector3(0.3, h, 20.0), Vector3(12.0, h * 0.5, 0), mat_wall_wood, true)

	# Interior room dividers
	# Living / Foyer divider at x=-4 (door at z=5)
	HouseBuilder.add_wall_with_door(g, Vector3(-4.0, 0, 5.0), 10.0, h, 0.22, false, 0.0, 1.5, 2.35, mat_wall_wood)
	# Dining / Foyer divider at x=+4 (door at z=5)
	HouseBuilder.add_wall_with_door(g, Vector3(4.0, 0, 5.0), 10.0, h, 0.22, false, 0.0, 1.6, 2.35, mat_wall_dining)
	# Kitchen / Mudroom divider at x=-4 (door at z=-5)
	HouseBuilder.add_wall_with_door(g, Vector3(-4.0, 0, -5.0), 10.0, h, 0.22, false, 0.0, 1.5, 2.35, mat_wall_kitchen)
	# Front / Back divider at z=0
	HouseBuilder.add_wall_with_door(g, Vector3(-8.0, 0, 0.0), 8.0, h, 0.22, true, 0.0, 1.4, 2.3, mat_wall_kitchen)
	HouseBuilder.add_wall_with_door(g, Vector3(8.0, 0, 0.0), 8.0, h, 0.22, true, 0.0, 1.4, 2.3, mat_wall_dining)
	# Basement stairwell side guard rails
	HouseBuilder.add_box(g, Vector3(0.14, 1.0, 7.0), Vector3(4.65, 0.5, -4.7), mat_wall_wood, true)
	HouseBuilder.add_box(g, Vector3(0.14, 1.0, 7.0), Vector3(7.75, 0.5, -4.7), mat_wall_wood, true)

	# Windows for atmospheric moonlight
	HouseBuilder.add_window_frame(g, Vector3(-8.0, 1.9, 9.82), 2.1, 1.5, 0)
	HouseBuilder.add_window_frame(g, Vector3(8.0, 1.9, 9.82), 2.1, 1.5, 0)
	HouseBuilder.add_window_frame(g, Vector3(-11.82, 1.9, 5.0), 2.0, 1.4, 90)
	HouseBuilder.add_window_frame(g, Vector3(11.82, 1.9, 5.0), 2.0, 1.4, 90)
	HouseBuilder.add_window_frame(g, Vector3(-8.0, 1.9, -9.82), 1.8, 1.3, 0)

	# Distinct room lighting
	HouseBuilder.add_lantern(g, Vector3(0, 3.05, 5.8), Color(1.0, 0.72, 0.35), 2.6, 12.0, true, 0.4)   # Foyer
	HouseBuilder.add_lantern(g, Vector3(-8.0, 2.95, 5.2), Color(1.0, 0.62, 0.28), 2.1, 10.5, false, 0.5) # Living
	HouseBuilder.add_lantern(g, Vector3(8.0, 2.95, 5.2), Color(1.0, 0.68, 0.32), 2.2, 10.5, false, 0.5)  # Dining
	HouseBuilder.add_lantern(g, Vector3(-8.0, 2.95, -5.0), Color(0.82, 0.92, 0.72), 1.9, 10.0, false, 0.5) # Kitchen eerie green-white
	HouseBuilder.add_lantern(g, Vector3(0.0, 2.95, -5.5), Color(0.95, 0.66, 0.34), 1.8, 10.0, false, 0.45) # Back hall
	HouseBuilder.add_lantern(g, Vector3(6.2, 2.85, -2.5), Color(1.0, 0.45, 0.20), 1.5, 8.0, false, 0.55) # Basement entry glow

	# Hinged doors
	_add_hinged_door(g, Vector3(0.0, 0.0, 9.9), 1.8, 2.45, false, "Main Exit Door", "", "", true)
	_add_hinged_door(g, Vector3(0.0, 0.0, -9.9), 1.4, 2.35, false, "Backyard Door", "backyard_key", "backyard_door_unlocked", false)
	_add_hinged_door(g, Vector3(-4.0, 0.0, 5.0), 1.5, 2.35, true, "Living Room Door")
	_add_hinged_door(g, Vector3(4.0, 0.0, 5.0), 1.6, 2.35, true, "Dining Room Door")
	_add_hinged_door(g, Vector3(-4.0, 0.0, -5.0), 1.5, 2.35, true, "Kitchen Door")
	_add_hinged_door(g, Vector3(-8.0, 0.0, 0.0), 1.4, 2.3, false, "Kitchen-Living Door")
	_add_hinged_door(g, Vector3(8.0, 0.0, 0.0), 1.4, 2.3, false, "Dining-Hall Door")


func _build_first_floor() -> void:
	var f := Node3D.new()
	f.name = "FirstFloor"
	add_child(f)

	var y := 3.6
	var h := 3.4
	var mat_wall_guest := TextureFactory.get_pbr("wallpaper_guest", Vector3(4, 2, 1), 0.88)
	var mat_wall_master := TextureFactory.get_pbr("wallpaper_master", Vector3(4, 2, 1), 0.88)
	var mat_wall_study := TextureFactory.get_pbr("wood_wall_old", Vector3(4, 2, 1), 0.8)
	var mat_tile_bath := TextureFactory.get_pbr("tile_bathroom", Vector3(4, 4, 1), 0.55)
	var mat_roof := TextureFactory.get_pbr("wood_wall_old", Vector3(7, 6, 1), 0.9)
	var mat_trim := TextureFactory.get_pbr("wood_door", Vector3(2, 1, 1), 0.82)

	# Room floor overlays
	HouseBuilder.add_box(f, Vector3(8.0, 0.02, 10.0), Vector3(8.0, y + 0.01, -5.0), mat_tile_bath, false)

	# Roof / ceiling slab (flat interior ceiling + pitched exterior gable look!)
	HouseBuilder.add_box(f, Vector3(24.8, 0.25, 20.8), Vector3(0, y + h + 0.12, 0), mat_roof, true)
	HouseBuilder.add_box(f, Vector3(25.2, 0.5, 11.5), Vector3(0, y + h + 2.1, -4.6), mat_roof, false, Vector3(20, 0, 0))
	HouseBuilder.add_box(f, Vector3(25.2, 0.5, 11.5), Vector3(0, y + h + 2.1, 4.6), mat_roof, false, Vector3(-20, 0, 0))

	# Exterior walls
	HouseBuilder.add_box(f, Vector3(24.0, h, 0.3), Vector3(0, y + h * 0.5, 10.0), mat_wall_study, true)
	HouseBuilder.add_box(f, Vector3(24.0, h, 0.3), Vector3(0, y + h * 0.5, -10.0), mat_wall_study, true)
	HouseBuilder.add_box(f, Vector3(0.3, h, 20.0), Vector3(-12.0, y + h * 0.5, 0), mat_wall_study, true)
	HouseBuilder.add_box(f, Vector3(0.3, h, 20.0), Vector3(12.0, y + h * 0.5, 0), mat_wall_study, true)

	# Interior room dividers (doors open onto central upper landing)
	HouseBuilder.add_wall_with_door(f, Vector3(-4.0, y, 5.0), 10.0, h, 0.22, false, 0.0, 1.4, 2.3, mat_wall_guest)
	HouseBuilder.add_wall_with_door(f, Vector3(-4.0, y, -5.0), 10.0, h, 0.22, false, 0.0, 1.4, 2.3, mat_wall_study)
	HouseBuilder.add_wall_with_door(f, Vector3(4.0, y, 5.0), 10.0, h, 0.22, false, 0.0, 1.4, 2.3, mat_wall_master)
	HouseBuilder.add_wall_with_door(f, Vector3(4.0, y, -5.0), 10.0, h, 0.22, false, 0.0, 1.4, 2.3, mat_tile_bath)
	HouseBuilder.add_box(f, Vector3(8.0, h, 0.22), Vector3(-8.0, y + h * 0.5, 0.0), mat_wall_guest, true)
	HouseBuilder.add_box(f, Vector3(8.0, h, 0.22), Vector3(8.0, y + h * 0.5, 0.0), mat_wall_master, true)

	# Balcony safety railings around stairwell cutout x=[-2.4..2.4], z=[-4.5..2.3]
	HouseBuilder.add_box(f, Vector3(0.14, 1.0, 6.8), Vector3(-2.45, y + 0.5, -1.1), mat_trim, true)
	HouseBuilder.add_box(f, Vector3(0.14, 1.0, 6.8), Vector3(2.45, y + 0.5, -1.1), mat_trim, true)
	HouseBuilder.add_box(f, Vector3(4.9, 1.0, 0.14), Vector3(0.0, y + 0.5, 2.35), mat_trim, true)

	# Windows
	HouseBuilder.add_window_frame(f, Vector3(0, y + 1.85, 9.82), 2.2, 1.5, 0)
	HouseBuilder.add_window_frame(f, Vector3(-8.0, y + 1.85, 9.82), 2.0, 1.4, 0)
	HouseBuilder.add_window_frame(f, Vector3(8.0, y + 1.85, 9.82), 2.0, 1.4, 0)
	HouseBuilder.add_window_frame(f, Vector3(0, y + 1.85, -9.82), 2.2, 1.5, 0)

	# Distinct room lighting
	HouseBuilder.add_lantern(f, Vector3(0, y + 2.95, 5.2), Color(1.0, 0.65, 0.30), 2.0, 10.5, false, 0.4)   # Upper Landing
	HouseBuilder.add_lantern(f, Vector3(-8.0, y + 2.85, 5.0), Color(0.95, 0.80, 0.52), 2.2, 9.5, false, 0.45) # Guest Room (warm start)
	HouseBuilder.add_lantern(f, Vector3(-8.0, y + 2.85, -5.0), Color(1.0, 0.68, 0.32), 2.0, 9.5, false, 0.45) # Study
	HouseBuilder.add_lantern(f, Vector3(8.0, y + 2.85, 5.0), Color(0.98, 0.36, 0.25), 1.85, 9.5, false, 0.45) # Master eerie crimson
	HouseBuilder.add_lantern(f, Vector3(8.0, y + 2.85, -5.0), Color(0.68, 0.92, 0.88), 1.8, 9.0, false, 0.45) # Bathroom cold cyan

	# Hinged doors
	_add_hinged_door(f, Vector3(-4.0, y, 5.0), 1.4, 2.3, true, "Guest Room Door")
	_add_hinged_door(f, Vector3(-4.0, y, -5.0), 1.4, 2.3, true, "Study Room Door")
	_add_hinged_door(f, Vector3(4.0, y, 5.0), 1.4, 2.3, true, "Master Bedroom Door")
	_add_hinged_door(f, Vector3(4.0, y, -5.0), 1.4, 2.3, true, "Bathroom Door")


func _build_basement() -> void:
	var b := Node3D.new()
	b.name = "Basement"
	add_child(b)

	var y := -3.6
	var h := 3.55
	var mat_stone := TextureFactory.get_pbr("stone_basement", Vector3(5, 2, 1), 0.92)
	var mat_concrete := TextureFactory.get_pbr("concrete_floor", Vector3(5, 3, 1), 0.94)
	var mat_metal := TextureFactory.get_pbr("rusted_metal", Vector3(2, 2, 1), 0.7, 0.6)
	var mat_altar := TextureFactory.get_pbr("stone_basement", Vector3(2, 1, 1), 0.85, 0.0, Color(0.55, 0.32, 0.28))

	# Main basement floor (Boiler + Cold Storage)
	HouseBuilder.add_box(b, Vector3(24.0, 0.25, 11.0), Vector3(0, y - 0.12, -5.0), mat_concrete, true)
	# Outer stone walls
	HouseBuilder.add_box(b, Vector3(24.0, h, 0.35), Vector3(0, y + h * 0.5, 0.2), mat_stone, true)
	HouseBuilder.add_box(b, Vector3(0.35, h, 11.0), Vector3(-12.0, y + h * 0.5, -5.0), mat_stone, true)
	HouseBuilder.add_box(b, Vector3(0.35, h, 11.0), Vector3(12.0, y + h * 0.5, -5.0), mat_stone, true)
	# Wall between main basement & Secret Ritual Chamber (door at x=-4)
	HouseBuilder.add_wall_with_door(b, Vector3(0, y, -10.0), 24.0, h, 0.35, true, -4.0, 1.5, 2.35, mat_stone)
	# Divider between Boiler & Cold Storage (open archway)
	HouseBuilder.add_wall_with_door(b, Vector3(2.0, y, -5.0), 10.0, h, 0.28, false, 0.0, 2.4, 2.6, mat_stone)

	# Secret Ritual & Rohan Chamber (x=-10..+2, z=-18..-10)
	HouseBuilder.add_box(b, Vector3(12.4, 0.25, 8.2), Vector3(-4.0, y - 0.12, -14.1), mat_concrete, true)
	HouseBuilder.add_box(b, Vector3(12.4, 0.25, 8.2), Vector3(-4.0, y + h + 0.12, -14.1), mat_stone, true)
	HouseBuilder.add_box(b, Vector3(12.4, h, 0.35), Vector3(-4.0, y + h * 0.5, -18.1), mat_stone, true)
	HouseBuilder.add_box(b, Vector3(0.35, h, 8.2), Vector3(-10.1, y + h * 0.5, -14.1), mat_stone, true)
	HouseBuilder.add_box(b, Vector3(0.35, h, 8.2), Vector3(2.1, y + h * 0.5, -14.1), mat_stone, true)

	# Rusted Boiler Cylinder + glowing furnace door
	HouseBuilder.add_cylinder(b, 1.15, 2.7, Vector3(9.5, y + 1.35, -5.5), mat_metal, true, Vector3.ZERO, 16)
	HouseBuilder.add_box(b, Vector3(0.65, 0.65, 0.12), Vector3(9.5, y + 0.9, -4.32), TextureFactory.get_solid(Color(1.0, 0.25, 0.05), 0.3, 0.0, Color(1.0, 0.22, 0.04), 3.0), false)
	# Overhead pipes
	HouseBuilder.add_cylinder(b, 0.12, 11.0, Vector3(7.0, y + 2.95, -5.5), mat_metal, false, Vector3(0, 0, 90), 8)
	# Wine/Storage Barrels in Cold Storage
	for bp in [Vector3(-9.8, y + 0.55, -2.5), Vector3(-9.0, y + 0.55, -2.2), Vector3(-10.2, y + 0.55, -4.0), Vector3(-9.5, y + 0.55, -7.8)]:
		HouseBuilder.add_cylinder(b, 0.42, 1.1, bp, TextureFactory.get_pbr("wood_door", Vector3(1, 1, 1), 0.85), true, Vector3.ZERO, 12)

	# Secret Ritual Altar
	HouseBuilder.add_box(b, Vector3(2.2, 0.95, 1.2), Vector3(-4.0, y + 0.48, -14.2), mat_altar, true)
	HouseBuilder.add_cylinder(b, 2.2, 0.03, Vector3(-4.0, y + 0.02, -14.2), TextureFactory.get_solid(Color(0.58, 0.08, 0.08), 0.85), false, Vector3.ZERO, 24)

	# Basement lighting
	HouseBuilder.add_lantern(b, Vector3(7.5, y + 2.9, -4.5), Color(1.0, 0.34, 0.12), 2.1, 10.5, false, 0.45)  # Boiler red glow
	HouseBuilder.add_lantern(b, Vector3(-5.0, y + 2.9, -4.5), Color(0.95, 0.78, 0.45), 1.85, 10.5, false, 0.5) # Cold Storage
	HouseBuilder.add_lantern(b, Vector3(-4.0, y + 2.9, -14.0), Color(0.95, 0.35, 0.75), 1.9, 10.0, false, 0.45) # Ritual chamber

	# Locked Cellar Door
	_add_hinged_door(b, Vector3(-4.0, y, -10.0), 1.5, 2.35, false, "Secret Cellar Door", "cellar_key", "cellar_door_unlocked", false)


func _build_backyard_and_front() -> void:
	var out := Node3D.new()
	out.name = "Exterior"
	add_child(out)

	var mat_grass := TextureFactory.get_pbr("yard_ground", Vector3(12, 10, 1), 0.96)
	var mat_wood := TextureFactory.get_pbr("wood_wall_old", Vector3(4, 1, 1), 0.9)
	var mat_metal := TextureFactory.get_pbr("rusted_metal", Vector3(2, 2, 1), 0.65, 0.7)
	var mat_stone := TextureFactory.get_pbr("stone_basement", Vector3(3, 2, 1), 0.9)

	# Large exterior ground (backyard + front road/porch)
	HouseBuilder.add_box(out, Vector3(34.0, 0.2, 22.0), Vector3(0, -0.1, -21.0), mat_grass, true)
	HouseBuilder.add_box(out, Vector3(34.0, 0.2, 18.0), Vector3(0, -0.1, 19.0), mat_grass, true)
	# Front wooden porch
	HouseBuilder.add_box(out, Vector3(7.5, 0.22, 3.0), Vector3(0, 0.02, 11.4), mat_wood, true)
	HouseBuilder.add_box(out, Vector3(0.22, 3.4, 0.22), Vector3(-3.3, 1.7, 12.6), mat_wood, false)
	HouseBuilder.add_box(out, Vector3(0.22, 3.4, 0.22), Vector3(3.3, 1.7, 12.6), mat_wood, false)
	HouseBuilder.add_box(out, Vector3(7.8, 0.24, 3.4), Vector3(0, 3.45, 11.4), mat_wood, false)
	HouseBuilder.add_lantern(out, Vector3(0, 3.0, 11.8), Color(1.0, 0.68, 0.28), 2.5, 12.0, false, 0.4)

	# Backyard perimeter wooden fences (leaving iron gate opening at x=6, z=-28)
	HouseBuilder.add_box(out, Vector3(0.35, 2.8, 19.0), Vector3(-14.0, 1.4, -19.0), mat_wood, true)
	HouseBuilder.add_box(out, Vector3(0.35, 2.8, 19.0), Vector3(14.0, 1.4, -19.0), mat_wood, true)
	HouseBuilder.add_box(out, Vector3(18.0, 2.8, 0.35), Vector3(-5.0, 1.4, -28.0), mat_wood, true)
	HouseBuilder.add_box(out, Vector3(6.0, 2.8, 0.35), Vector3(11.0, 1.4, -28.0), mat_wood, true)
	# Iron Exit Gate at (6, 0, -28)
	for gx in range(-2, 3):
		HouseBuilder.add_cylinder(out, 0.05, 2.7, Vector3(6.0 + gx * 0.75, 1.35, -28.0), mat_metal, true, Vector3.ZERO, 6)
	HouseBuilder.add_box(out, Vector3(4.2, 0.14, 0.14), Vector3(6.0, 2.1, -28.0), mat_metal, false)
	HouseBuilder.add_box(out, Vector3(4.2, 0.14, 0.14), Vector3(6.0, 0.8, -28.0), mat_metal, false)

	# Tool Shed in backyard (x=-12..-6, z=-24..-18)
	HouseBuilder.add_box(out, Vector3(6.0, 0.14, 6.0), Vector3(-9.0, 0.02, -21.0), mat_wood, true)
	HouseBuilder.add_box(out, Vector3(6.2, 0.2, 6.2), Vector3(-9.0, 2.85, -21.0), mat_metal, true)
	HouseBuilder.add_box(out, Vector3(0.25, 2.8, 6.0), Vector3(-12.0, 1.4, -21.0), mat_wood, true)
	HouseBuilder.add_box(out, Vector3(6.0, 2.8, 0.25), Vector3(-9.0, 1.4, -24.0), mat_wood, true)
	HouseBuilder.add_box(out, Vector3(6.0, 2.8, 0.25), Vector3(-9.0, 1.4, -18.0), mat_wood, true)
	HouseBuilder.add_wall_with_door(out, Vector3(-6.0, 0, -21.0), 6.0, 2.8, 0.25, false, 0.0, 1.35, 2.2, mat_wood)
	_add_hinged_door(out, Vector3(-6.0, 0.0, -21.0), 1.35, 2.2, true, "Tool Shed Door", "shed_key", "shed_unlocked", false)
	HouseBuilder.add_lantern(out, Vector3(-9.0, 2.45, -21.0), Color(1.0, 0.72, 0.38), 2.0, 8.5, false, 0.3)

	# Old Stone Well at (-1, 0, -19)
	HouseBuilder.add_cylinder(out, 1.15, 0.95, Vector3(-1.0, 0.48, -19.0), mat_stone, true, Vector3.ZERO, 14)
	HouseBuilder.add_box(out, Vector3(0.14, 2.2, 0.14), Vector3(-2.1, 1.35, -19.0), mat_wood, false)
	HouseBuilder.add_box(out, Vector3(0.14, 2.2, 0.14), Vector3(0.1, 1.35, -19.0), mat_wood, false)
	HouseBuilder.add_box(out, Vector3(2.8, 0.18, 1.4), Vector3(-1.0, 2.5, -19.0), mat_wood, false)
	HouseBuilder.add_lantern(out, Vector3(0.0, 2.8, -14.0), Color(1.0, 0.68, 0.32), 2.2, 12.0, false, 0.0)

	# Vintage Rusted Car (Ending 2 escape vehicle!) at (6, 0, -22) facing -Z toward gate
	var car := Node3D.new()
	car.name = "VintageCar"
	car.position = Vector3(6.0, 0.0, -21.5)
	out.add_child(car)
	var body_mat := TextureFactory.get_solid(Color(0.28, 0.12, 0.11), 0.55, 0.55)
	var glass_mat := TextureFactory.get_solid(Color(0.16, 0.24, 0.32), 0.18, 0.4)
	var tire_mat := TextureFactory.get_solid(Color(0.07, 0.07, 0.07), 0.95, 0.0)
	HouseBuilder.add_box(car, Vector3(2.05, 0.72, 4.4), Vector3(0, 0.68, 0), body_mat, true)
	HouseBuilder.add_box(car, Vector3(1.85, 0.68, 2.1), Vector3(0, 1.32, 0.25), body_mat, true)
	HouseBuilder.add_box(car, Vector3(1.75, 0.48, 0.08), Vector3(0, 1.32, -0.82), glass_mat, false)
	for wx in [-1.02, 1.02]:
		for wz in [-1.35, 1.35]:
			HouseBuilder.add_cylinder(car, 0.38, 0.28, Vector3(wx, 0.38, wz), tire_mat, false, Vector3(0, 0, 90), 12)
	for hx in [-0.65, 0.65]:
		var hl := SpotLight3D.new()
		hl.position = Vector3(hx, 0.78, -2.28)
		hl.light_color = Color(1.0, 0.92, 0.72)
		hl.light_energy = 5.0
		hl.spot_range = 24.0
		hl.spot_angle = 32.0
		hl.visible = false
		car.add_child(hl)
		_car_headlights.append(hl)
	HouseBuilder.add_lantern(out, Vector3(6.0, 3.0, -21.0), Color(0.75, 0.85, 1.0), 1.8, 12.0, false, 0.0)

	# Gnarled dead trees around yard & front
	var bark_mat := TextureFactory.get_pbr("wood_wall_old", Vector3(1, 3, 1), 0.96, 0.0, Color(0.55, 0.48, 0.42))
	for tp in [Vector3(-12, 0, -13), Vector3(11.5, 0, -14), Vector3(-11, 0, 15.5), Vector3(10, 0, 16.5), Vector3(-4.5, 0, -26)]:
		HouseBuilder.add_cylinder(out, 0.32, 6.0, tp + Vector3(0, 3.0, 0), bark_mat, true, Vector3(randf_range(-4, 4), 0, randf_range(-4, 4)), 8)
		HouseBuilder.add_cylinder(out, 0.14, 2.8, tp + Vector3(0.8, 4.6, 0), bark_mat, false, Vector3(12, 0, -45), 6)
		HouseBuilder.add_cylinder(out, 0.12, 2.4, tp + Vector3(-0.7, 5.0, 0.3), bark_mat, false, Vector3(-18, 0, 42), 6)


func _build_stairs() -> void:
	var s := Node3D.new()
	s.name = "Stairs"
	add_child(s)
	var mat_stair := TextureFactory.get_pbr("wood_door", Vector3(2, 1, 1), 0.82)
	var mat_stone := TextureFactory.get_pbr("stone_basement", Vector3(2, 1, 1), 0.9)

	# Ground (0.0, z=2.0) -> 1st Floor (3.6, z=-4.0) inside central stairwell
	HouseBuilder.add_stairs(s, Vector3(0.0, 0.0, 2.0), 14, 3.2, 3.6, 6.0, Vector3(0, 0, -1), mat_stair)

	# Ground (6.2, y=0.0, z=-1.5) -> Basement (6.2, y=-3.6, z=-7.5)
	HouseBuilder.add_stairs(s, Vector3(6.2, -3.6, -7.5), 14, 2.6, 3.6, 6.0, Vector3(0, 0, 1), mat_stone)


func _build_furniture_and_hiding() -> void:
	var f := Node3D.new()
	f.name = "Furniture"
	add_child(f)

	var mat_wood := TextureFactory.get_pbr("wood_door", Vector3(1, 1, 1), 0.8)
	var mat_bed := TextureFactory.get_solid(Color(0.38, 0.14, 0.16), 0.95)
	var mat_bed_guest := TextureFactory.get_solid(Color(0.18, 0.30, 0.28), 0.95)
	var mat_sofa := TextureFactory.get_solid(Color(0.28, 0.16, 0.14), 0.95)
	var mat_white := TextureFactory.get_solid(Color(0.68, 0.66, 0.62), 0.45, 0.1)
	var mat_metal := TextureFactory.get_pbr("rusted_metal", Vector3(1, 1, 1), 0.6, 0.7)

	# --- GROUND FLOOR ---
	# Foyer: Grandfather Clock
	HouseBuilder.add_box(f, Vector3(0.75, 2.4, 0.55), Vector3(-3.2, 1.2, 8.6), mat_wood, true)
	HouseBuilder.add_box(f, Vector3(0.45, 0.45, 0.08), Vector3(-3.2, 1.95, 8.3), TextureFactory.get_solid(Color(0.85, 0.78, 0.55), 0.3, 0.0, Color(0.55, 0.42, 0.2), 0.4), false)
	# Foyer Almari Hiding Spot
	_add_almari_hide(f, Vector3(3.1, 0.0, 8.6), -90.0, "Foyer Almari")

	# Living Room: Fireplace, Sofa, Coffee Table, Almari
	HouseBuilder.add_box(f, Vector3(2.2, 1.8, 0.8), Vector3(-11.4, 0.9, 5.0), TextureFactory.get_pbr("stone_basement"), true, Vector3(0, 90, 0))
	HouseBuilder.add_box(f, Vector3(0.9, 0.55, 0.35), Vector3(-10.95, 0.35, 5.0), TextureFactory.get_solid(Color(1.0, 0.32, 0.05), 0.4, 0.0, Color(1.0, 0.28, 0.04), 2.8), false, Vector3(0, 90, 0))
	HouseBuilder.add_box(f, Vector3(2.6, 0.85, 0.95), Vector3(-8.0, 0.42, 7.6), mat_sofa, true)
	HouseBuilder.add_box(f, Vector3(1.8, 0.45, 0.95), Vector3(-8.0, 0.22, 5.4), mat_wood, true)
	_add_almari_hide(f, Vector3(-10.6, 0.0, 8.6), 0.0, "Living Room Almari")

	# Dining Room: Long Mahogany Table + Chairs + Sideboard
	HouseBuilder.add_box(f, Vector3(4.2, 0.82, 1.6), Vector3(8.0, 0.41, 5.2), mat_wood, true)
	for cx in [6.6, 8.0, 9.4]:
		for cz in [4.0, 6.4]:
			HouseBuilder.add_box(f, Vector3(0.45, 0.85, 0.45), Vector3(cx, 0.42, cz), mat_wood, true)
	HouseBuilder.add_box(f, Vector3(2.6, 0.95, 0.65), Vector3(11.3, 0.48, 8.0), mat_wood, true, Vector3(0, 90, 0))

	# Kitchen: Counters, Stove, Fridge
	HouseBuilder.add_box(f, Vector3(5.6, 0.92, 0.85), Vector3(-8.6, 0.46, -9.3), mat_wood, true)
	HouseBuilder.add_box(f, Vector3(0.85, 0.92, 4.0), Vector3(-11.3, 0.46, -6.2), mat_wood, true)
	HouseBuilder.add_box(f, Vector3(0.9, 1.95, 0.85), Vector3(-5.2, 0.98, -9.2), mat_white, true)

	# Mudroom Almari Hiding Spot
	_add_almari_hide(f, Vector3(-2.6, 0.0, -8.8), 0.0, "Back Hall Almari")

	# --- FIRST FLOOR (y = 3.6) ---
	var y := 3.6
	# Guest Room (Spawn): Bed (hiding spot), Almari (hiding spot), Desk
	_add_bed_hide(f, Vector3(-10.0, y, 6.8), 90.0, mat_bed_guest, "Guest Bed")
	_add_almari_hide(f, Vector3(-5.5, y, 8.9), 180.0, "Guest Almari")
	HouseBuilder.add_box(f, Vector3(1.8, 0.78, 0.85), Vector3(-7.6, y + 0.39, 1.4), mat_wood, true)

	# Study / Library: Tall Bookshelves + Reading Desk
	for bx in [-10.8, -8.5, -6.2]:
		HouseBuilder.add_box(f, Vector3(1.8, 2.5, 0.55), Vector3(bx, y + 1.25, -9.4), mat_wood, true)
	HouseBuilder.add_box(f, Vector3(2.1, 0.8, 0.95), Vector3(-8.5, y + 0.4, -4.8), mat_wood, true)

	# Master Bedroom (Dadi's Room): Four-poster Bed (hiding spot) + Safe + Vanity
	_add_bed_hide(f, Vector3(9.6, y, 6.6), -90.0, mat_bed, "Master Bed")
	HouseBuilder.add_box(f, Vector3(1.6, 0.82, 0.65), Vector3(6.6, y + 0.41, 8.9), mat_wood, true)
	# Locked Iron Safe in Master Bedroom
	var safe_body := HouseBuilder.add_box(f, Vector3(0.9, 1.0, 0.7), Vector3(10.8, y + 0.5, 1.4), mat_metal, true)
	var safe_door := HouseBuilder.add_box(f, Vector3(0.84, 0.9, 0.1), Vector3(10.8, y + 0.5, 1.78), TextureFactory.get_solid(Color(0.22, 0.22, 0.24), 0.4, 0.85), false)
	var safe_trig := HaveliDrawer.new()
	safe_trig.position = Vector3(10.8, y + 0.55, 1.85)
	var sc := CollisionShape3D.new()
	var sbs := BoxShape3D.new()
	sbs.size = Vector3(1.0, 1.1, 0.45)
	sc.shape = sbs
	safe_trig.add_child(sc)
	f.add_child(safe_trig)
	safe_trig.setup_drawer(safe_door, "Master Bedroom Safe", Vector3(0.8, 0, 0.35), "safe_key")
	safe_body.visible = true

	# Old Bathroom: Clawfoot Bathtub + Sink
	HouseBuilder.add_box(f, Vector3(1.85, 0.65, 0.95), Vector3(10.4, y + 0.33, -8.5), mat_white, true)
	HouseBuilder.add_box(f, Vector3(0.9, 0.82, 0.6), Vector3(6.8, y + 0.41, -8.9), mat_white, true)

	# --- BASEMENT (y = -3.6) ---
	_add_crate_hide(f, Vector3(-6.8, -3.6, -2.0), "Basement Crate")
	# Shed hiding locker in Backyard
	_add_almari_hide(f, Vector3(-11.0, 0.0, -22.5), 90.0, "Shed Locker")


func _add_almari_hide(parent: Node3D, pos: Vector3, rot_y: float, label: String) -> void:
	var grp := Node3D.new()
	grp.position = pos
	grp.rotation_degrees = Vector3(0, rot_y, 0)
	parent.add_child(grp)

	var mat_wood := TextureFactory.get_pbr("wood_door", Vector3(1, 2, 1), 0.78)
	HouseBuilder.add_box(grp, Vector3(1.35, 2.25, 0.85), Vector3(0, 1.125, 0), mat_wood, true)
	# Slit door visual accent
	HouseBuilder.add_box(grp, Vector3(0.06, 2.0, 0.06), Vector3(0, 1.1, 0.44), TextureFactory.get_solid(Color(0.05, 0.03, 0.02)), false)

	var spot := HidingSpot.new()
	spot.position = Vector3(0, 1.0, 0.48)
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(1.25, 2.0, 0.45)
	cs.shape = bs
	spot.add_child(cs)
	grp.add_child(spot)
	spot.setup_spot(label, Vector3(0, -0.5, -0.55), Vector3(0, -0.8, 1.05), false)


func _add_bed_hide(parent: Node3D, pos: Vector3, rot_y: float, blanket_mat: Material, label: String) -> void:
	var grp := Node3D.new()
	grp.position = pos
	grp.rotation_degrees = Vector3(0, rot_y, 0)
	parent.add_child(grp)

	var mat_wood := TextureFactory.get_pbr("wood_door", Vector3(1, 1, 1), 0.8)
	HouseBuilder.add_box(grp, Vector3(1.6, 0.35, 2.3), Vector3(0, 0.56, 0), blanket_mat, true)
	HouseBuilder.add_box(grp, Vector3(1.68, 1.1, 0.14), Vector3(0, 0.55, -1.18), mat_wood, true)
	HouseBuilder.add_box(grp, Vector3(1.68, 0.65, 0.14), Vector3(0, 0.33, 1.18), mat_wood, true)
	# Pillow
	HouseBuilder.add_box(grp, Vector3(1.1, 0.18, 0.5), Vector3(0, 0.82, -0.78), TextureFactory.get_solid(Color(0.82, 0.78, 0.72), 0.9), false)

	var spot := HidingSpot.new()
	spot.position = Vector3(0, 0.45, 0.0)
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(1.85, 0.9, 2.35)
	cs.shape = bs
	spot.add_child(cs)
	grp.add_child(spot)
	spot.setup_spot(label, Vector3(0, -0.22, 0.0), Vector3(1.55, -0.25, 0.0), true)


func _add_crate_hide(parent: Node3D, pos: Vector3, label: String) -> void:
	var grp := Node3D.new()
	grp.position = pos
	parent.add_child(grp)
	var mat := TextureFactory.get_pbr("wood_wall_old", Vector3(1, 1, 1), 0.88)
	HouseBuilder.add_box(grp, Vector3(1.3, 1.5, 1.3), Vector3(0, 0.75, 0), mat, true)

	var spot := HidingSpot.new()
	spot.position = Vector3(0, 0.75, 0.72)
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(1.3, 1.5, 0.45)
	cs.shape = bs
	spot.add_child(cs)
	grp.add_child(spot)
	spot.setup_spot(label, Vector3(0, -0.35, -0.72), Vector3(0, -0.55, 1.05), false)


func _build_puzzles_and_items() -> void:
	var p := Node3D.new()
	p.name = "ItemsAndLocks"
	add_child(p)

	# --- MAIN DOOR 4 LOCKS (at z = 9.65) ---
	var plank_vis := HouseBuilder.add_box(p, Vector3(2.1, 0.24, 0.09), Vector3(0, 1.45, 9.62), TextureFactory.get_pbr("wood_door"), false, Vector3(0, 0, -14))
	_add_lock(p, Vector3(0, 1.45, 9.52), Vector3(1.5, 0.45, 0.35), LockMechanism.Kind.MAIN_PLANKS, plank_vis)

	var chain_vis := HouseBuilder.add_box(p, Vector3(1.8, 0.14, 0.09), Vector3(0, 1.05, 9.60), TextureFactory.get_pbr("rusted_metal"), false)
	_add_lock(p, Vector3(-0.35, 1.05, 9.50), Vector3(0.8, 0.35, 0.35), LockMechanism.Kind.MAIN_CHAIN, chain_vis)

	var pad_vis := HouseBuilder.add_box(p, Vector3(0.24, 0.32, 0.12), Vector3(0.65, 1.15, 9.58), TextureFactory.get_solid(Color(0.85, 0.68, 0.18), 0.35, 0.85), false)
	_add_lock(p, Vector3(0.65, 1.15, 9.48), Vector3(0.45, 0.45, 0.35), LockMechanism.Kind.MAIN_PADLOCK, pad_vis)

	var kp_vis := HouseBuilder.add_box(p, Vector3(0.26, 0.38, 0.1), Vector3(1.22, 1.4, 9.66), TextureFactory.get_solid(Color(0.18, 0.72, 0.38), 0.3, 0.4, Color(0.15, 0.85, 0.35), 1.4), false)
	_add_lock(p, Vector3(1.22, 1.4, 9.55), Vector3(0.45, 0.55, 0.35), LockMechanism.Kind.MAIN_KEYPAD, kp_vis)

	# --- BASEMENT FUSE BOX ---
	HouseBuilder.add_box(p, Vector3(0.6, 0.75, 0.25), Vector3(11.65, -2.1, -2.4), TextureFactory.get_pbr("rusted_metal"), false, Vector3(0, 90, 0))
	var fuse_on_vis := HouseBuilder.add_box(p, Vector3(0.22, 0.22, 0.08), Vector3(11.48, -1.9, -2.4), TextureFactory.get_solid(Color(0.15, 1.0, 0.35), 0.2, 0.0, Color(0.15, 1.0, 0.35), 3.0), false, Vector3(0, 90, 0))
	fuse_on_vis.visible = false
	_add_lock(p, Vector3(11.35, -2.1, -2.4), Vector3(0.55, 0.9, 0.8), LockMechanism.Kind.BASEMENT_FUSE, fuse_on_vis)

	# --- BACKYARD CAR REPAIR SLOTS (VintageCar at 6, 0, -21.5) ---
	_add_lock(p, Vector3(6.0, 0.95, -23.75), Vector3(1.5, 0.8, 0.65), LockMechanism.Kind.CAR_BATTERY, null)
	_add_lock(p, Vector3(7.25, 0.95, -20.4), Vector3(0.7, 0.8, 0.9), LockMechanism.Kind.CAR_FUEL, null)
	_add_lock(p, Vector3(4.75, 0.95, -22.9), Vector3(0.7, 0.8, 0.9), LockMechanism.Kind.CAR_WRENCH, null)
	_add_lock(p, Vector3(4.75, 1.15, -21.2), Vector3(0.8, 0.9, 1.2), LockMechanism.Kind.CAR_KEY_START, null)

	# --- BASEMENT SECRET ALTAR (Ending 3) ---
	var locket_vis := HouseBuilder.add_cylinder(p, 0.14, 0.06, Vector3(-4.45, -2.6, -14.2), TextureFactory.get_solid(Color(1.0, 0.82, 0.22), 0.2, 0.9, Color(1.0, 0.78, 0.2), 2.5), false)
	locket_vis.visible = false
	_add_lock(p, Vector3(-4.45, -2.6, -14.2), Vector3(0.7, 0.7, 0.7), LockMechanism.Kind.ALTAR_LOCKET, locket_vis)

	var lamp_vis := HouseBuilder.add_cylinder(p, 0.16, 0.28, Vector3(-3.55, -2.5, -14.2), TextureFactory.get_solid(Color(1.0, 0.48, 0.12), 0.2, 0.0, Color(1.0, 0.55, 0.12), 3.6), false)
	lamp_vis.visible = false
	_add_lock(p, Vector3(-3.55, -2.5, -14.2), Vector3(0.7, 0.7, 0.7), LockMechanism.Kind.ALTAR_LAMP, lamp_vis)

	# --- ROHAN IRON CELL ---
	for bx in range(-2, 3):
		HouseBuilder.add_cylinder(p, 0.04, 2.5, Vector3(-4.0 + bx * 0.52, -2.35, -16.1), TextureFactory.get_pbr("rusted_metal"), true, Vector3.ZERO, 6)
	_add_lock(p, Vector3(-4.0, -2.2, -16.0), Vector3(1.8, 1.6, 0.6), LockMechanism.Kind.ROHAN_CELL, null)

	# --- COLLECTIBLE ITEMS (balanced across all 4 zones, zero softlocks!) ---
	# Guest Room (Spawn)
	_spawn_note(p, "note_1", Vector3(-7.6, 4.46, 1.4))
	_spawn_item(p, "battery", Vector3(-7.1, 4.46, 1.4))
	_spawn_item(p, "decoy_bottle", Vector3(-8.0, 4.46, 1.4))

	# Living Room
	_spawn_item(p, "crowbar", Vector3(-8.0, 0.6, 5.4))
	_spawn_item(p, "decoy_bottle", Vector3(-9.2, 0.25, 7.6))

	# Dining Room
	_spawn_item(p, "safe_key", Vector3(8.0, 0.96, 5.2))
	_spawn_item(p, "stun_dart", Vector3(11.1, 1.05, 8.0))

	# Kitchen
	_spawn_item(p, "backyard_key", Vector3(-8.4, 1.04, -9.2))
	_spawn_note(p, "note_3", Vector3(-11.1, 1.04, -6.2))
	_spawn_item(p, "battery", Vector3(-6.8, 1.04, -9.2))
	_spawn_item(p, "decoy_bottle", Vector3(-11.1, 1.04, -5.2))

	# Study Room (1st floor)
	_spawn_note(p, "note_2", Vector3(-8.5, 4.52, -4.8))
	_spawn_item(p, "fuse", Vector3(-9.1, 4.52, -4.8))
	_spawn_item(p, "stun_gun", Vector3(-7.9, 4.52, -4.8))

	# Master Bedroom (1st floor)
	_spawn_note(p, "note_5", Vector3(6.6, 4.52, 8.9))
	_spawn_item(p, "padlock_key", Vector3(6.0, 4.52, 8.9))
	# Inside/right behind Safe (safe door slides open using safe_key!)
	_spawn_item(p, "shed_key", Vector3(10.6, 4.18, 1.42))
	_spawn_item(p, "old_locket", Vector3(11.0, 4.18, 1.42))

	# Bathroom (1st floor)
	_spawn_item(p, "wrench", Vector3(6.8, 4.54, -8.9))
	_spawn_item(p, "battery", Vector3(10.2, 4.12, -8.5))

	# Basement Boiler & Cold Storage
	_spawn_item(p, "fuel_can", Vector3(8.0, -3.15, -2.5))
	_spawn_item(p, "cellar_key", Vector3(9.8, -3.15, -7.8))
	_spawn_item(p, "ritual_lamp", Vector3(-6.2, -3.1, -6.8))
	_spawn_item(p, "rohan_cell_key", Vector3(-2.0, -3.1, -7.5))
	_spawn_item(p, "stun_dart", Vector3(-3.0, -3.1, -2.5))

	# Backyard Tool Shed & Well
	_spawn_note(p, "note_4", Vector3(-9.0, 0.9, -22.5))
	_spawn_item(p, "bolt_cutters", Vector3(-8.2, 0.9, -22.5))
	_spawn_item(p, "car_battery", Vector3(-9.8, 0.9, -22.5))
	_spawn_item(p, "car_key", Vector3(-8.8, 0.9, -19.8))
	_spawn_item(p, "battery", Vector3(-1.0, 1.15, -19.0))


func _build_rohan_npc() -> void:
	# Trapped brother Rohan inside the secret basement cell (Ending 3 emotional payoff!)
	var r := Node3D.new()
	r.name = "RohanNPC"
	r.position = Vector3(-4.0, -3.6, -17.0)
	add_child(r)
	var shirt := TextureFactory.get_solid(Color(0.22, 0.42, 0.68), 0.9)
	var skin := TextureFactory.get_solid(Color(0.76, 0.58, 0.45), 0.85)
	HouseBuilder.add_cylinder(r, 0.22, 1.1, Vector3(0, 0.55, 0), shirt, false, Vector3.ZERO, 10)
	var head := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.16
	sm.height = 0.32
	head.mesh = sm
	head.material_override = skin
	head.position = Vector3(0, 1.28, 0)
	r.add_child(head)


func _add_lock(parent: Node3D, pos: Vector3, sz: Vector3, kind: LockMechanism.Kind, vis: Node3D) -> void:
	var lk := LockMechanism.new()
	lk.position = pos
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = sz
	cs.shape = bs
	lk.add_child(cs)
	parent.add_child(lk)
	lk.setup(kind, vis)


func _spawn_item(parent: Node3D, item_id: String, pos: Vector3) -> void:
	var pk := PickupItem.new()
	pk.position = pos
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(0.55, 0.55, 0.55)
	cs.shape = bs
	pk.add_child(cs)

	var vis := Node3D.new()
	var mi := MeshInstance3D.new()
	if item_id in ["crowbar", "bolt_cutters", "wrench"]:
		var bm := BoxMesh.new()
		bm.size = Vector3(0.12, 0.08, 0.55)
		mi.mesh = bm
		mi.material_override = TextureFactory.get_solid(Color(0.75, 0.22, 0.18) if item_id == "crowbar" else Color(0.72, 0.74, 0.78), 0.35, 0.78, Color(0.35, 0.15, 0.05), 0.25)
	elif "key" in item_id:
		var bm := BoxMesh.new()
		bm.size = Vector3(0.24, 0.06, 0.36)
		mi.mesh = bm
		mi.material_override = TextureFactory.get_solid(Color(0.95, 0.78, 0.22), 0.25, 0.9, Color(0.95, 0.78, 0.2), 0.55)
	elif item_id == "stun_gun":
		var bm := BoxMesh.new()
		bm.size = Vector3(0.14, 0.16, 0.38)
		mi.mesh = bm
		mi.material_override = TextureFactory.get_solid(Color(0.25, 0.3, 0.38), 0.3, 0.85, Color(0.2, 0.85, 1.0), 0.95)
	elif item_id in ["old_locket", "ritual_lamp"]:
		var sm := SphereMesh.new()
		sm.radius = 0.14
		sm.height = 0.28
		mi.mesh = sm
		mi.material_override = TextureFactory.get_solid(Color(1.0, 0.65, 0.18), 0.2, 0.5, Color(1.0, 0.58, 0.12), 1.6)
	elif item_id in ["fuel_can", "car_battery"]:
		var bm := BoxMesh.new()
		bm.size = Vector3(0.34, 0.34, 0.28)
		mi.mesh = bm
		var c := Color(0.78, 0.16, 0.14) if item_id == "fuel_can" else Color(0.2, 0.24, 0.3)
		mi.material_override = TextureFactory.get_solid(c, 0.45, 0.4, c * 0.6, 0.3)
	else:
		var cm := CylinderMesh.new()
		cm.top_radius = 0.08
		cm.bottom_radius = 0.09
		cm.height = 0.26
		mi.mesh = cm
		mi.material_override = TextureFactory.get_solid(Color(0.35, 0.85, 0.45) if item_id == "battery" else Color(0.6, 0.82, 0.95), 0.25, 0.3, Color(0.3, 0.75, 0.4), 0.45)

	vis.add_child(mi)
	pk.add_child(vis)
	parent.add_child(pk)
	pk.setup_item(item_id, vis)


func _spawn_note(parent: Node3D, note_id: String, pos: Vector3) -> void:
	var pk := PickupItem.new()
	pk.position = pos
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(0.55, 0.45, 0.55)
	cs.shape = bs
	pk.add_child(cs)

	var vis := Node3D.new()
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(0.32, 0.03, 0.40)
	mi.mesh = bm
	mi.material_override = TextureFactory.get_solid(Color(0.95, 0.89, 0.72), 0.75, 0.0, Color(0.95, 0.82, 0.5), 0.55)
	vis.add_child(mi)
	pk.add_child(vis)
	parent.add_child(pk)
	var notes := StoryData.get_notes()
	var title: String = str(notes[note_id]["title"]) if notes.has(note_id) else "Story Note"
	pk.setup_note(note_id, title, vis)


func spawn_dropped_item(item_id: String, pos: Vector3) -> void:
	_spawn_item(self, item_id, pos)


func _add_hinged_door(parent: Node3D, center: Vector3, width: float, height: float, along_z: bool, label: String, key_id: String = "", flag_name: String = "", main_exit: bool = false) -> HaveliDoor:
	var pivot := Node3D.new()
	if along_z:
		pivot.position = center + Vector3(0, 0, -width * 0.5)
	else:
		pivot.position = center + Vector3(-width * 0.5, 0, 0)
	parent.add_child(pivot)

	var mat_door := TextureFactory.get_pbr("wood_door", Vector3(1, 1, 1), 0.76)
	var sz := Vector3(0.11, height, width) if along_z else Vector3(width, height, 0.11)
	var offset := Vector3(0, height * 0.5, width * 0.5) if along_z else Vector3(width * 0.5, height * 0.5, 0)

	var door := HaveliDoor.new()
	door.position = offset
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = sz
	cs.shape = bs
	door.add_child(cs)

	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = sz
	mi.mesh = bm
	mi.material_override = mat_door
	door.add_child(mi)

	# Brass door knob
	var knob := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.055
	sm.height = 0.11
	knob.mesh = sm
	knob.material_override = TextureFactory.get_solid(Color(0.85, 0.68, 0.25), 0.25, 0.9)
	knob.position = Vector3(0.08, -0.1, width * 0.34) if along_z else Vector3(width * 0.34, -0.1, -0.08)
	door.add_child(knob)

	pivot.add_child(door)
	door.is_main_exit = main_exit
	door.setup_door(pivot, label, key_id, flag_name, 88.0)
	return door


func _build_waypoints() -> void:
	# Connected multi-floor graph spanning Ground, 1st Floor, Basement, and Backyard!
	waypoint_graph = {
		# Ground Floor
		"g_foyer": {"pos": Vector3(0, 0.0, 5.2), "links": ["g_living", "g_dining", "g_stair_bot", "g_hall"]},
		"g_living": {"pos": Vector3(-7.6, 0.0, 5.0), "links": ["g_foyer", "g_kitchen"]},
		"g_dining": {"pos": Vector3(7.6, 0.0, 5.0), "links": ["g_foyer", "g_hall"]},
		"g_kitchen": {"pos": Vector3(-7.6, 0.0, -5.0), "links": ["g_living", "g_hall"]},
		"g_hall": {"pos": Vector3(0.0, 0.0, -5.0), "links": ["g_foyer", "g_kitchen", "g_dining", "g_base_top", "by_entry"]},
		"g_stair_bot": {"pos": Vector3(0.0, 0.0, 2.2), "links": ["g_foyer", "u_stair_top"]},
		"g_base_top": {"pos": Vector3(6.2, 0.0, -1.2), "links": ["g_hall", "b_stair_bot"]},
		# First Floor
		"u_stair_top": {"pos": Vector3(0.0, 3.6, -4.6), "links": ["g_stair_bot", "u_landing", "u_study", "u_bath"]},
		"u_landing": {"pos": Vector3(0.0, 3.6, 5.0), "links": ["u_stair_top", "u_guest", "u_master"]},
		"u_guest": {"pos": Vector3(-6.2, 3.6, 5.0), "links": ["u_landing"]},
		"u_master": {"pos": Vector3(6.2, 3.6, 5.0), "links": ["u_landing"]},
		"u_study": {"pos": Vector3(-6.2, 3.6, -5.0), "links": ["u_stair_top"]},
		"u_bath": {"pos": Vector3(6.2, 3.6, -5.0), "links": ["u_stair_top"]},
		# Basement
		"b_stair_bot": {"pos": Vector3(6.2, -3.6, -7.8), "links": ["g_base_top", "b_boiler"]},
		"b_boiler": {"pos": Vector3(6.5, -3.6, -4.2), "links": ["b_stair_bot", "b_cellar"]},
		"b_cellar": {"pos": Vector3(-4.0, -3.6, -5.0), "links": ["b_boiler"]},
		# Backyard
		"by_entry": {"pos": Vector3(0.0, 0.0, -13.0), "links": ["g_hall", "by_well", "by_car"]},
		"by_well": {"pos": Vector3(-3.5, 0.0, -19.0), "links": ["by_entry"]},
		"by_car": {"pos": Vector3(3.5, 0.0, -21.0), "links": ["by_entry"]},
	}
