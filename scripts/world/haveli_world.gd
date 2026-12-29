class_name HaveliWorld
extends Node3D

## Upgraded Purani Haveli World (CC0 Poly Haven + Quaternius GLBs, scanned 1k PBR textures,
## Android-friendly shadow/particle budgets, fixed stairwells/railings, and exact doorway-safe BFS graph).

var waypoint_graph: Dictionary = {}
var _car_headlights: Array[SpotLight3D] = []
var _moon_light: DirectionalLight3D
var _lightning_timer: float = 15.0
var _world_env: WorldEnvironment
var _altar_light: FlickeringLight
var _rohan_npc: Node3D
var _rohan_skel: Skeleton3D
var _rohan_arm_r: int = -1
var _rohan_base_r: Quaternion = Quaternion.IDENTITY
var _aarav_actor: Node3D
var _anim_t: float = 0.0
var _rain_particles: GPUParticles3D
var _front_door_ref: HaveliDoor = null


func _ready() -> void:
	add_to_group("world_root")
	_setup_environment()
	_build_ground_floor()
	_build_first_floor()
	_build_basement()
	_build_backyard_and_front()
	_build_stairs()
	_build_furniture_and_hiding()
	_build_decor_and_beams()
	_build_puzzles_and_items()
	_build_npcs()
	_build_atmosphere_particles()
	_build_waypoints()


func _process(delta: float) -> void:
	_anim_t += delta
	# Atmospheric lightning flash outside windows & backyard
	if _moon_light and not GameState.is_paused:
		_lightning_timer -= delta
		if _lightning_timer <= 0.0:
			if _lightning_timer > -0.14:
				_moon_light.light_energy = 2.4
			elif _lightning_timer > -0.30:
				_moon_light.light_energy = 0.45
			elif _lightning_timer > -0.40:
				_moon_light.light_energy = 1.8
			else:
				_moon_light.light_energy = 0.48
				_lightning_timer = randf_range(18.0, 34.0)

	# Subtle animated wave/breathing for Rohan inside the basement cell
	if _rohan_skel and _rohan_arm_r >= 0:
		var q := _rohan_base_r * Quaternion.from_euler(Vector3(-0.95, 0.0, 0.25 + sin(_anim_t * 3.8) * 0.25))
		_rohan_skel.set_bone_pose_rotation(_rohan_arm_r, q)


func set_car_headlights(on: bool) -> void:
	for l in _car_headlights:
		l.visible = on


func set_altar_glow(active: bool) -> void:
	if _altar_light:
		_altar_light.base_energy = 4.2 if active else 1.5
		_altar_light.light_color = Color(1.0, 0.72, 0.24) if active else Color(0.92, 0.3, 0.7)


func set_aarav_cutscene(visible_on: bool, pos: Vector3 = Vector3.ZERO, yaw_deg: float = 0.0) -> void:
	if _aarav_actor:
		_aarav_actor.visible = visible_on
		_aarav_actor.position = pos
		_aarav_actor.rotation_degrees = Vector3(0, yaw_deg, 0)


func set_rohan_cutscene(pos: Vector3, yaw_deg: float = 0.0) -> void:
	if _rohan_npc:
		_rohan_npc.position = pos
		_rohan_npc.rotation_degrees = Vector3(0, yaw_deg, 0)


func open_front_door_for_cutscene(open_it: bool) -> void:
	if _front_door_ref:
		_front_door_ref.is_open = open_it
		_front_door_ref._target_angle = _front_door_ref.open_angle_deg if open_it else 0.0


func set_sunrise_mood() -> void:
	if _world_env and _world_env.environment:
		var env := _world_env.environment
		env.background_color = Color(0.62, 0.44, 0.30)
		env.ambient_light_color = Color(0.92, 0.68, 0.46)
		env.ambient_light_energy = 0.95
		env.fog_light_color = Color(0.82, 0.58, 0.40)
		env.fog_density = 0.013
	if _moon_light:
		_moon_light.light_color = Color(1.0, 0.78, 0.45)
		_moon_light.light_energy = 2.1
	if _rain_particles:
		_rain_particles.emitting = false


func _setup_environment() -> void:
	_world_env = WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.025, 0.032, 0.058)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.16, 0.18, 0.25)
	env.ambient_light_energy = 0.58
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_exposure = 1.12
	env.glow_enabled = true
	env.glow_intensity = 0.48
	env.glow_bloom = 0.18
	env.fog_enabled = true
	env.fog_light_color = Color(0.045, 0.055, 0.088)
	env.fog_density = 0.021
	_world_env.environment = env
	add_child(_world_env)

	_moon_light = DirectionalLight3D.new()
	_moon_light.light_color = Color(0.48, 0.60, 0.90)
	_moon_light.light_energy = 0.52
	_moon_light.rotation_degrees = Vector3(-42, 28, 0)
	_moon_light.shadow_enabled = true
	add_child(_moon_light)


func _build_ground_floor() -> void:
	var g := Node3D.new()
	g.name = "GroundFloor"
	add_child(g)

	var mat_floor_dark := TextureFactory.get_pbr("wood_floor_dark", Vector3(6, 5, 1), 0.85, 0.0, Color(0.76, 0.68, 0.60))
	var mat_floor_warm := TextureFactory.get_pbr("wood_floor_warm", Vector3(4, 4, 1), 0.82, 0.0, Color(0.92, 0.78, 0.66))
	var mat_kitchen_tile := TextureFactory.get_pbr("tile_kitchen", Vector3(5, 5, 1), 0.62)
	var mat_concrete := TextureFactory.get_pbr("concrete_floor", Vector3(4, 3, 1), 0.92)
	var mat_wall_wood := TextureFactory.get_pbr("wood_wall_old", Vector3(6, 2, 1), 0.88, 0.0, Color(0.72, 0.62, 0.54))
	var mat_wall_dining := TextureFactory.get_pbr("wallpaper_dining", Vector3(4, 2, 1), 0.88, 0.0, Color(0.78, 0.44, 0.42))
	var mat_wall_kitchen := TextureFactory.get_pbr("wallpaper_kitchen", Vector3(4, 2, 1), 0.88, 0.0, Color(0.70, 0.76, 0.62))
	var mat_carpet := TextureFactory.get_pbr("carpet_royal", Vector3(1, 3, 1), 0.95, 0.0, Color(0.72, 0.16, 0.16))
	var mat_ceiling := TextureFactory.get_pbr("plaster_old", Vector3(6, 5, 1), 0.94, 0.0, Color(0.68, 0.64, 0.58))
	var h := 3.45

	# Floor slabs leaving stairwell cutout for Basement at x=[4.8..7.6], z=[-7.8..-1.2]
	HouseBuilder.add_box(g, Vector3(16.8, 0.2, 20.0), Vector3(-3.6, -0.1, 0), mat_floor_dark, true)
	HouseBuilder.add_box(g, Vector3(4.4, 0.2, 20.0), Vector3(9.8, -0.1, 0), mat_floor_dark, true)
	HouseBuilder.add_box(g, Vector3(2.8, 0.2, 11.2), Vector3(6.2, -0.1, 4.4), mat_floor_dark, true)
	HouseBuilder.add_box(g, Vector3(2.8, 0.2, 2.2), Vector3(6.2, -0.1, -8.9), mat_floor_dark, true)

	# Distinct room floor overlays
	HouseBuilder.add_box(g, Vector3(8.0, 0.02, 10.0), Vector3(-8.0, 0.01, -5.0), mat_kitchen_tile, false)
	HouseBuilder.add_box(g, Vector3(8.0, 0.02, 10.0), Vector3(8.0, 0.01, 5.0), mat_floor_warm, false)
	HouseBuilder.add_box(g, Vector3(8.6, 0.02, 9.8), Vector3(0.3, 0.01, -5.0), mat_concrete, false)
	HouseBuilder.add_box(g, Vector3(2.4, 0.03, 8.6), Vector3(0.0, 0.02, 5.6), mat_carpet, false)

	# Ground Floor Ceiling leaving central Main Stairwell cutout x=[-1.8..1.8], z=[-4.0..2.0]
	HouseBuilder.add_box(g, Vector3(10.2, 0.18, 20.0), Vector3(-6.9, 3.51, 0), mat_ceiling, true)
	HouseBuilder.add_box(g, Vector3(10.2, 0.18, 20.0), Vector3(6.9, 3.51, 0), mat_ceiling, true)
	HouseBuilder.add_box(g, Vector3(3.6, 0.18, 8.0), Vector3(0, 3.51, 6.0), mat_ceiling, true)
	HouseBuilder.add_box(g, Vector3(3.6, 0.18, 6.0), Vector3(0, 3.51, -7.0), mat_ceiling, true)

	# Exterior walls
	HouseBuilder.add_wall_with_door(g, Vector3(0, 0, 10.0), 24.0, h, 0.3, true, 0.0, 1.85, 2.45, mat_wall_wood)
	HouseBuilder.add_wall_with_door(g, Vector3(0, 0, -10.0), 24.0, h, 0.3, true, 0.0, 1.5, 2.35, mat_wall_wood)
	HouseBuilder.add_box(g, Vector3(0.3, h, 20.0), Vector3(-12.0, h * 0.5, 0), mat_wall_wood, true)
	HouseBuilder.add_box(g, Vector3(0.3, h, 20.0), Vector3(12.0, h * 0.5, 0), mat_wall_wood, true)

	# Interior room dividers (wide 1.6m doorways for smooth AI & player navigation)
	HouseBuilder.add_wall_with_door(g, Vector3(-4.0, 0, 5.0), 10.0, h, 0.22, false, 0.0, 1.6, 2.35, mat_wall_wood)
	HouseBuilder.add_wall_with_door(g, Vector3(4.0, 0, 5.0), 10.0, h, 0.22, false, 0.0, 1.6, 2.35, mat_wall_dining)
	HouseBuilder.add_wall_with_door(g, Vector3(-4.0, 0, -5.0), 10.0, h, 0.22, false, 0.0, 1.6, 2.35, mat_wall_kitchen)
	HouseBuilder.add_wall_with_door(g, Vector3(-8.0, 0, 0.0), 8.0, h, 0.22, true, 0.0, 1.55, 2.3, mat_wall_kitchen)
	HouseBuilder.add_wall_with_door(g, Vector3(8.0, 0, 0.0), 8.0, h, 0.22, true, 0.0, 1.55, 2.3, mat_wall_dining)

	# Basement stairwell side/north guardrails (SOUTH end z=-1.2 stays WIDE OPEN!)
	var rail_mat := TextureFactory.get_pbr("wood_door", Vector3(2, 1, 1), 0.8)
	HouseBuilder.add_box(g, Vector3(0.14, 1.05, 6.7), Vector3(4.75, 0.525, -4.55), rail_mat, true)
	HouseBuilder.add_box(g, Vector3(0.14, 1.05, 6.7), Vector3(7.65, 0.525, -4.55), rail_mat, true)
	HouseBuilder.add_box(g, Vector3(3.04, 1.05, 0.14), Vector3(6.2, 0.525, -7.85), rail_mat, true)

	# Windows + atmospheric moonlight
	HouseBuilder.add_window_frame(g, Vector3(-8.0, 1.9, 9.82), 2.1, 1.5, 0)
	HouseBuilder.add_window_frame(g, Vector3(8.0, 1.9, 9.82), 2.1, 1.5, 0)
	HouseBuilder.add_window_frame(g, Vector3(-11.82, 1.9, 5.0), 2.0, 1.4, 90)
	HouseBuilder.add_window_frame(g, Vector3(11.82, 1.9, 5.0), 2.0, 1.4, 90)
	HouseBuilder.add_window_frame(g, Vector3(-8.0, 1.9, -9.82), 1.8, 1.3, 0)

	# Real Poly Haven Chandeliers & Lanterns
	ModelLibrary.spawn_prop(g, "res://assets/models/ph/chandelier.glb", Vector3(0, 2.58, 5.8), 0.85, Vector3.ZERO, 0.0, false, false, true)
	var fl := FlickeringLight.new()
	fl.position = Vector3(0, 2.7, 5.8)
	fl.light_color = Color(1.0, 0.72, 0.36)
	fl.light_energy = 2.8
	fl.base_energy = 2.8
	fl.omni_range = 12.5
	fl.shadow_enabled = true
	g.add_child(fl)

	ModelLibrary.spawn_prop(g, "res://assets/models/ph/chandelier.glb", Vector3(8.0, 2.6, 5.2), 0.72, Vector3.ZERO, 0.0, false, false, true)
	var dl := FlickeringLight.new()
	dl.position = Vector3(8.0, 2.65, 5.2)
	dl.light_color = Color(1.0, 0.66, 0.30)
	dl.light_energy = 2.3
	dl.base_energy = 2.3
	dl.omni_range = 11.0
	g.add_child(dl)

	HouseBuilder.add_lantern(g, Vector3(-8.0, 2.95, 5.2), Color(1.0, 0.62, 0.28), 2.2, 10.5, false, 0.45)
	HouseBuilder.add_lantern(g, Vector3(-8.0, 2.95, -5.0), Color(0.80, 0.94, 0.70), 2.0, 10.5, false, 0.45)
	HouseBuilder.add_lantern(g, Vector3(0.0, 2.95, -5.5), Color(0.96, 0.66, 0.34), 1.9, 10.5, false, 0.45)
	HouseBuilder.add_lantern(g, Vector3(6.2, 2.85, -1.6), Color(1.0, 0.42, 0.18), 1.7, 8.5, false, 0.5)

	# Hinged Doors
	_front_door_ref = _add_hinged_door(g, Vector3(0.0, 0.0, 9.9), 1.85, 2.45, false, "Main Exit Door", "", "", true)
	_add_hinged_door(g, Vector3(0.0, 0.0, -9.9), 1.5, 2.35, false, "Backyard Door", "backyard_key", "backyard_door_unlocked", false)
	_add_hinged_door(g, Vector3(-4.0, 0.0, 5.0), 1.6, 2.35, true, "Living Room Door")
	_add_hinged_door(g, Vector3(4.0, 0.0, 5.0), 1.6, 2.35, true, "Dining Room Door")
	_add_hinged_door(g, Vector3(-4.0, 0.0, -5.0), 1.6, 2.35, true, "Kitchen Door")
	_add_hinged_door(g, Vector3(-8.0, 0.0, 0.0), 1.55, 2.3, false, "Kitchen-Living Door")
	_add_hinged_door(g, Vector3(8.0, 0.0, 0.0), 1.55, 2.3, false, "Dining-Hall Door")


func _build_first_floor() -> void:
	var f := Node3D.new()
	f.name = "FirstFloor"
	add_child(f)

	var y := 3.6
	var h := 3.4
	var mat_wall_guest := TextureFactory.get_pbr("wallpaper_guest", Vector3(4, 2, 1), 0.88, 0.0, Color(0.84, 0.90, 0.88))
	var mat_wall_master := TextureFactory.get_pbr("wallpaper_master", Vector3(4, 2, 1), 0.88, 0.0, Color(0.76, 0.34, 0.38))
	var mat_wall_study := TextureFactory.get_pbr("wood_wall_old", Vector3(5, 2, 1), 0.82, 0.0, Color(0.76, 0.64, 0.54))
	var mat_tile_bath := TextureFactory.get_pbr("tile_bathroom", Vector3(4, 4, 1), 0.55)
	var mat_roof := TextureFactory.get_pbr("wood_wall_old", Vector3(7, 6, 1), 0.92, 0.0, Color(0.55, 0.48, 0.42))
	var mat_trim := TextureFactory.get_pbr("wood_door", Vector3(2, 1, 1), 0.82)

	# Room floor overlays
	HouseBuilder.add_box(f, Vector3(8.0, 0.02, 10.0), Vector3(8.0, y + 0.01, -5.0), mat_tile_bath, false)

	# Ceiling & pitched roof exterior
	HouseBuilder.add_box(f, Vector3(24.8, 0.25, 20.8), Vector3(0, y + h + 0.12, 0), mat_roof, true)
	HouseBuilder.add_box(f, Vector3(25.4, 0.5, 11.8), Vector3(0, y + h + 2.2, -4.6), mat_roof, false, Vector3(20, 0, 0))
	HouseBuilder.add_box(f, Vector3(25.4, 0.5, 11.8), Vector3(0, y + h + 2.2, 4.6), mat_roof, false, Vector3(-20, 0, 0))

	# Exterior walls
	HouseBuilder.add_box(f, Vector3(24.0, h, 0.3), Vector3(0, y + h * 0.5, 10.0), mat_wall_study, true)
	HouseBuilder.add_box(f, Vector3(24.0, h, 0.3), Vector3(0, y + h * 0.5, -10.0), mat_wall_study, true)
	HouseBuilder.add_box(f, Vector3(0.3, h, 20.0), Vector3(-12.0, y + h * 0.5, 0), mat_wall_study, true)
	HouseBuilder.add_box(f, Vector3(0.3, h, 20.0), Vector3(12.0, y + h * 0.5, 0), mat_wall_study, true)

	# Interior room dividers (wide 1.6m doorways onto upper balcony hallways)
	HouseBuilder.add_wall_with_door(f, Vector3(-4.0, y, 5.0), 10.0, h, 0.22, false, 0.0, 1.6, 2.3, mat_wall_guest)
	HouseBuilder.add_wall_with_door(f, Vector3(-4.0, y, -5.0), 10.0, h, 0.22, false, 0.0, 1.6, 2.3, mat_wall_study)
	HouseBuilder.add_wall_with_door(f, Vector3(4.0, y, 5.0), 10.0, h, 0.22, false, 0.0, 1.6, 2.3, mat_wall_master)
	HouseBuilder.add_wall_with_door(f, Vector3(4.0, y, -5.0), 10.0, h, 0.22, false, 0.0, 1.6, 2.3, mat_tile_bath)
	HouseBuilder.add_box(f, Vector3(8.0, h, 0.22), Vector3(-8.0, y + h * 0.5, 0.0), mat_wall_guest, true)
	HouseBuilder.add_box(f, Vector3(8.0, h, 0.22), Vector3(8.0, y + h * 0.5, 0.0), mat_wall_master, true)

	# Balcony safety railings around stairwell cutout x=[-1.8..1.8], z=[-4.0..2.0]
	# Leaves generous 2.15m wide hallways on BOTH West (x=-2.9) and East (x=+2.9)!
	HouseBuilder.add_box(f, Vector3(0.14, 1.05, 6.1), Vector3(-1.85, y + 0.525, -1.0), mat_trim, true)
	HouseBuilder.add_box(f, Vector3(0.14, 1.05, 6.1), Vector3(1.85, y + 0.525, -1.0), mat_trim, true)
	HouseBuilder.add_box(f, Vector3(3.84, 1.05, 0.14), Vector3(0.0, y + 0.525, 2.05), mat_trim, true)
	# Rail posts for realistic wooden craft look
	for pz in [-3.9, -2.0, 0.0, 2.05]:
		HouseBuilder.add_box(f, Vector3(0.22, 1.2, 0.22), Vector3(-1.85, y + 0.6, pz), mat_trim, false)
		HouseBuilder.add_box(f, Vector3(0.22, 1.2, 0.22), Vector3(1.85, y + 0.6, pz), mat_trim, false)

	# Windows
	HouseBuilder.add_window_frame(f, Vector3(0, y + 1.85, 9.82), 2.2, 1.5, 0)
	HouseBuilder.add_window_frame(f, Vector3(-8.0, y + 1.85, 9.82), 2.0, 1.4, 0)
	HouseBuilder.add_window_frame(f, Vector3(8.0, y + 1.85, 9.82), 2.0, 1.4, 0)
	HouseBuilder.add_window_frame(f, Vector3(0, y + 1.85, -9.82), 2.2, 1.5, 0)

	# Room lighting
	HouseBuilder.add_lantern(f, Vector3(0, y + 2.95, 5.2), Color(1.0, 0.65, 0.30), 2.2, 11.0, false, 0.4)
	HouseBuilder.add_lantern(f, Vector3(-8.0, y + 2.85, 5.0), Color(0.96, 0.80, 0.52), 2.4, 10.5, false, 0.45)
	HouseBuilder.add_lantern(f, Vector3(-8.0, y + 2.85, -5.0), Color(1.0, 0.68, 0.32), 2.2, 10.0, false, 0.45)
	HouseBuilder.add_lantern(f, Vector3(8.0, y + 2.85, 5.0), Color(0.98, 0.36, 0.25), 2.0, 10.0, false, 0.45)
	HouseBuilder.add_lantern(f, Vector3(8.0, y + 2.85, -5.0), Color(0.68, 0.92, 0.88), 1.9, 9.5, false, 0.45)

	# Hinged doors
	_add_hinged_door(f, Vector3(-4.0, y, 5.0), 1.6, 2.3, true, "Guest Room Door")
	_add_hinged_door(f, Vector3(-4.0, y, -5.0), 1.6, 2.3, true, "Study Room Door")
	_add_hinged_door(f, Vector3(4.0, y, 5.0), 1.6, 2.3, true, "Master Bedroom Door")
	_add_hinged_door(f, Vector3(4.0, y, -5.0), 1.6, 2.3, true, "Bathroom Door")


func _build_basement() -> void:
	var b := Node3D.new()
	b.name = "Basement"
	add_child(b)

	var y := -3.6
	var h := 3.55
	var mat_stone := TextureFactory.get_pbr("stone_basement", Vector3(5, 2, 1), 0.92)
	var mat_concrete := TextureFactory.get_pbr("concrete_floor", Vector3(5, 3, 1), 0.94)
	var mat_metal := TextureFactory.get_pbr("rusted_metal", Vector3(2, 2, 1), 0.7, 0.55)
	var mat_altar := TextureFactory.get_pbr("stone_basement", Vector3(2, 1, 1), 0.85, 0.0, Color(0.55, 0.32, 0.28))

	HouseBuilder.add_box(b, Vector3(24.0, 0.25, 11.0), Vector3(0, y - 0.12, -5.0), mat_concrete, true)
	HouseBuilder.add_box(b, Vector3(24.0, h, 0.35), Vector3(0, y + h * 0.5, 0.2), mat_stone, true)
	HouseBuilder.add_box(b, Vector3(0.35, h, 11.0), Vector3(-12.0, y + h * 0.5, -5.0), mat_stone, true)
	HouseBuilder.add_box(b, Vector3(0.35, h, 11.0), Vector3(12.0, y + h * 0.5, -5.0), mat_stone, true)
	HouseBuilder.add_wall_with_door(b, Vector3(0, y, -10.0), 24.0, h, 0.35, true, -4.0, 1.6, 2.35, mat_stone)
	HouseBuilder.add_wall_with_door(b, Vector3(2.0, y, -5.0), 10.0, h, 0.28, false, 0.0, 2.6, 2.6, mat_stone)

	# Secret Ritual & Rohan Chamber
	HouseBuilder.add_box(b, Vector3(12.4, 0.25, 8.2), Vector3(-4.0, y - 0.12, -14.1), mat_concrete, true)
	HouseBuilder.add_box(b, Vector3(12.4, 0.25, 8.2), Vector3(-4.0, y + h + 0.12, -14.1), mat_stone, true)
	HouseBuilder.add_box(b, Vector3(12.4, h, 0.35), Vector3(-4.0, y + h * 0.5, -18.1), mat_stone, true)
	HouseBuilder.add_box(b, Vector3(0.35, h, 8.2), Vector3(-10.1, y + h * 0.5, -14.1), mat_stone, true)
	HouseBuilder.add_box(b, Vector3(0.35, h, 8.2), Vector3(2.1, y + h * 0.5, -14.1), mat_stone, true)

	# Real CC0 Barrel Stove Furnace + Glowing Fire
	var stv := ModelLibrary.spawn_prop(b, "res://assets/models/ph/barrel_stove.glb", Vector3(9.5, y, -5.5), 1.9, Vector3(0, -90, 0), 0.0, false, true, true)
	if stv != null:
		ModelLibrary.add_box_collider(stv, Vector3(1.1, 1.9, 1.1), Vector3(0, 0.95, 0))
	else:
		HouseBuilder.add_cylinder(b, 1.15, 2.7, Vector3(9.5, y + 1.35, -5.5), mat_metal, true, Vector3.ZERO, 16)
	HouseBuilder.add_cylinder(b, 0.12, 11.0, Vector3(7.0, y + 2.95, -5.5), mat_metal, false, Vector3(0, 0, 90), 8)

	# Real CC0 Wooden Barrels in Cold Storage
	for bp in [Vector3(-9.8, y, -2.5), Vector3(-8.9, y, -2.2), Vector3(-10.2, y, -4.1), Vector3(-9.5, y, -7.8)]:
		var br := ModelLibrary.spawn_prop(b, "res://assets/models/ph/barrel.glb", bp, 1.05, Vector3(0, randf() * 360.0, 0), 0.0, false, true, true)
		if br != null:
			ModelLibrary.add_box_collider(br, Vector3(0.75, 1.05, 0.75), Vector3(0, 0.525, 0))

	# Secret Ritual Altar + Skulls + Diya ring
	HouseBuilder.add_box(b, Vector3(2.2, 0.95, 1.2), Vector3(-4.0, y + 0.48, -14.2), mat_altar, true)
	HouseBuilder.add_cylinder(b, 2.25, 0.03, Vector3(-4.0, y + 0.02, -14.2), TextureFactory.get_solid(Color(0.56, 0.06, 0.06), 0.85), false, Vector3.ZERO, 24)
	ModelLibrary.spawn_prop(b, "res://assets/models/props/skull.glb", Vector3(-4.95, y + 0.96, -14.2), 0.28, Vector3(0, 22, 0))
	ModelLibrary.spawn_prop(b, "res://assets/models/props/skull.glb", Vector3(-3.05, y + 0.96, -14.2), 0.28, Vector3(0, -25, 0))

	# Basement Lighting
	HouseBuilder.add_lantern(b, Vector3(7.5, y + 2.9, -4.5), Color(1.0, 0.34, 0.12), 2.3, 11.0, false, 0.45)
	HouseBuilder.add_lantern(b, Vector3(-5.0, y + 2.9, -4.5), Color(0.95, 0.78, 0.45), 2.0, 11.0, false, 0.45)
	_altar_light = HouseBuilder.add_lantern(b, Vector3(-4.0, y + 2.9, -14.0), Color(0.95, 0.35, 0.75), 1.9, 10.5, false, 0.45) as FlickeringLight

	_add_hinged_door(b, Vector3(-4.0, y, -10.0), 1.6, 2.35, false, "Secret Cellar Door", "cellar_key", "cellar_door_unlocked", false)


func _build_backyard_and_front() -> void:
	var out := Node3D.new()
	out.name = "Exterior"
	add_child(out)

	var mat_grass := TextureFactory.get_pbr("yard_ground", Vector3(14, 12, 1), 0.96)
	var mat_wood := TextureFactory.get_pbr("wood_wall_old", Vector3(4, 1, 1), 0.9, 0.0, Color(0.68, 0.58, 0.48))
	var mat_metal := TextureFactory.get_pbr("rusted_metal", Vector3(2, 2, 1), 0.65, 0.7)
	var mat_stone := TextureFactory.get_pbr("stone_basement", Vector3(3, 2, 1), 0.92)

	# Large exterior ground
	HouseBuilder.add_box(out, Vector3(40.0, 0.2, 26.0), Vector3(0, -0.1, -23.0), mat_grass, true)
	HouseBuilder.add_box(out, Vector3(40.0, 0.2, 22.0), Vector3(0, -0.1, 21.0), mat_grass, true)
	# Front wooden porch
	HouseBuilder.add_box(out, Vector3(8.0, 0.22, 3.2), Vector3(0, 0.02, 11.5), mat_wood, true)
	HouseBuilder.add_box(out, Vector3(0.24, 3.4, 0.24), Vector3(-3.5, 1.7, 12.8), mat_wood, false)
	HouseBuilder.add_box(out, Vector3(0.24, 3.4, 0.24), Vector3(3.5, 1.7, 12.8), mat_wood, false)
	HouseBuilder.add_box(out, Vector3(8.4, 0.26, 3.6), Vector3(0, 3.48, 11.5), mat_wood, false)
	HouseBuilder.add_lantern(out, Vector3(0, 3.0, 12.1), Color(1.0, 0.68, 0.28), 2.8, 13.0, false, 0.4)

	# Backyard fences
	HouseBuilder.add_box(out, Vector3(0.35, 2.8, 19.0), Vector3(-14.0, 1.4, -19.0), mat_wood, true)
	HouseBuilder.add_box(out, Vector3(0.35, 2.8, 19.0), Vector3(14.0, 1.4, -19.0), mat_wood, true)
	HouseBuilder.add_box(out, Vector3(18.0, 2.8, 0.35), Vector3(-5.0, 1.4, -28.0), mat_wood, true)
	HouseBuilder.add_box(out, Vector3(6.0, 2.8, 0.35), Vector3(11.0, 1.4, -28.0), mat_wood, true)
	# Iron Exit Gate at (6, 0, -28)
	for gx in range(-2, 3):
		HouseBuilder.add_cylinder(out, 0.05, 2.7, Vector3(6.0 + gx * 0.75, 1.35, -28.0), mat_metal, true, Vector3.ZERO, 6)
	HouseBuilder.add_box(out, Vector3(4.2, 0.14, 0.14), Vector3(6.0, 2.1, -28.0), mat_metal, false)
	HouseBuilder.add_box(out, Vector3(4.2, 0.14, 0.14), Vector3(6.0, 0.8, -28.0), mat_metal, false)

	# Tool Shed
	HouseBuilder.add_box(out, Vector3(6.0, 0.14, 6.0), Vector3(-9.0, 0.02, -21.0), mat_wood, true)
	HouseBuilder.add_box(out, Vector3(6.2, 0.2, 6.2), Vector3(-9.0, 2.85, -21.0), mat_metal, true)
	HouseBuilder.add_box(out, Vector3(0.25, 2.8, 6.0), Vector3(-12.0, 1.4, -21.0), mat_wood, true)
	HouseBuilder.add_box(out, Vector3(6.0, 2.8, 0.25), Vector3(-9.0, 1.4, -24.0), mat_wood, true)
	HouseBuilder.add_box(out, Vector3(6.0, 2.8, 0.25), Vector3(-9.0, 1.4, -18.0), mat_wood, true)
	HouseBuilder.add_wall_with_door(out, Vector3(-6.0, 0, -21.0), 6.0, 2.8, 0.25, false, 0.0, 1.5, 2.2, mat_wood)
	_add_hinged_door(out, Vector3(-6.0, 0.0, -21.0), 1.5, 2.2, true, "Tool Shed Door", "shed_key", "shed_unlocked", false)
	HouseBuilder.add_lantern(out, Vector3(-9.0, 2.45, -21.0), Color(1.0, 0.72, 0.38), 2.1, 8.8, false, 0.3)

	# Old Stone Well + decorative Bear Trap
	HouseBuilder.add_cylinder(out, 1.15, 0.95, Vector3(-1.0, 0.48, -19.0), mat_stone, true, Vector3.ZERO, 14)
	HouseBuilder.add_box(out, Vector3(0.14, 2.2, 0.14), Vector3(-2.1, 1.35, -19.0), mat_wood, false)
	HouseBuilder.add_box(out, Vector3(0.14, 2.2, 0.14), Vector3(0.1, 1.35, -19.0), mat_wood, false)
	HouseBuilder.add_box(out, Vector3(2.8, 0.18, 1.4), Vector3(-1.0, 2.5, -19.0), mat_wood, false)
	HouseBuilder.add_lantern(out, Vector3(0.0, 2.8, -14.0), Color(1.0, 0.68, 0.32), 2.2, 12.0, false, 0.0)
	ModelLibrary.spawn_prop(out, "res://assets/models/props/bear_trap.glb", Vector3(-4.2, 0.0, -18.5), 0.16, Vector3(0, 18, 0))

	# Real CC0 Poly Haven Covered Vintage Car (Ending 2 escape vehicle!)
	var car := Node3D.new()
	car.name = "VintageCar"
	car.position = Vector3(6.0, 0.0, -21.5)
	out.add_child(car)
	var car_m := ModelLibrary.spawn_prop(car, "res://assets/models/ph/covered_car.glb", Vector3.ZERO, 0.0, Vector3(0, 0, 0), 4.7, false, true, true)
	if car_m != null:
		ModelLibrary.add_box_collider(car, Vector3(2.1, 1.5, 4.5), Vector3(0, 0.75, 0))
	else:
		HouseBuilder.add_box(car, Vector3(2.05, 0.72, 4.4), Vector3(0, 0.68, 0), TextureFactory.get_solid(Color(0.28, 0.12, 0.11)), true)
	for hx in [-0.68, 0.68]:
		var hl := SpotLight3D.new()
		hl.position = Vector3(hx, 0.85, -2.35)
		hl.light_color = Color(1.0, 0.92, 0.72)
		hl.light_energy = 7.0
		hl.spot_range = 28.0
		hl.spot_angle = 36.0
		hl.visible = false
		car.add_child(hl)
		_car_headlights.append(hl)
	HouseBuilder.add_lantern(out, Vector3(6.0, 3.0, -21.0), Color(0.75, 0.85, 1.0), 1.9, 12.0, false, 0.0)

	# Real CC0 Spooky Dead Trees & Bushes surrounding the Haveli
	var tree_spots := [
		[Vector3(-12.5, 0, -13), "dead_tree_1", 7.5],
		[Vector3(11.8, 0, -14), "dead_tree_2", 7.8],
		[Vector3(-10.5, 0, 16.5), "dead_tree_1", 8.2],
		[Vector3(9.8, 0, 17.5), "dead_tree_2", 7.6],
		[Vector3(-4.5, 0, -26.5), "dead_tree_1", 6.8],
		[Vector3(14.5, 0, 12.0), "dead_tree_2", 8.4],
		[Vector3(-15.5, 0, 11.0), "dead_tree_1", 8.0],
	]
	for t in tree_spots:
		var holder := ModelLibrary.spawn_prop(out, "res://assets/models/props/%s.glb" % t[1], t[0], t[2], Vector3(0, randf() * 360.0, 0), 0.0, false, true, true)
		if holder != null:
			ModelLibrary.add_box_collider(holder, Vector3(0.65, 3.5, 0.65), Vector3(0, 1.75, 0))
	for bp in [Vector3(-5.8, 0, 13.8), Vector3(6.2, 0, 13.4), Vector3(-11.0, 0, -16.0), Vector3(11.5, 0, -18.5)]:
		ModelLibrary.spawn_prop(out, "res://assets/models/props/bush.glb", bp, 1.15, Vector3(0, randf() * 360.0, 0), 0.0, false, true, true)


func _build_stairs() -> void:
	var s := Node3D.new()
	s.name = "Stairs"
	add_child(s)
	var mat_stair := TextureFactory.get_pbr("wood_door", Vector3(2, 1, 1), 0.82)
	var mat_stone := TextureFactory.get_pbr("stone_basement", Vector3(2, 1, 1), 0.9)

	# Ground (0.0, y=0.0, z=2.0) -> 1st Floor (0.0, y=3.6, z=-4.0), width 2.9m inside [-1.8..1.8] cutout!
	HouseBuilder.add_stairs(s, Vector3(0.0, 0.0, 2.0), 14, 2.9, 3.6, 6.0, Vector3(0, 0, -1), mat_stair)

	# Ground (6.2, y=0.0, z=-1.2) -> Basement (6.2, y=-3.6, z=-7.2), width 2.3m inside [4.8..7.6] cutout!
	HouseBuilder.add_stairs(s, Vector3(6.2, -3.6, -7.2), 14, 2.3, 3.6, 6.0, Vector3(0, 0, 1), mat_stone)


func _build_furniture_and_hiding() -> void:
	var f := Node3D.new()
	f.name = "Furniture"
	add_child(f)

	# --- GROUND FLOOR ---
	# Foyer: Rocking Chair + Almari Hiding Spot
	_place_solid_glb(f, "res://assets/models/ph/rocking_chair.glb", Vector3(-3.0, 0.0, 8.2), 1.08, Vector3(0, 145, 0), Vector3(0.75, 1.0, 0.85))
	_add_almari_hide(f, Vector3(3.1, 0.0, 8.6), -90.0, "Foyer Almari")

	# Living Room: Fireplace, Sofa, Gothic Coffee Table, Armchair, Almari, Rug
	var fp := ModelLibrary.spawn_prop(f, "res://assets/models/props/fireplace.glb", Vector3(-11.2, 0.0, 5.0), 1.9, Vector3(0, 90, 0), 0.0, false, true, true)
	if fp != null:
		ModelLibrary.add_box_collider(fp, Vector3(2.2, 1.9, 0.75), Vector3(0, 0.95, 0))
	HouseBuilder.add_box(f, Vector3(0.65, 0.4, 0.25), Vector3(-10.85, 0.35, 5.0), TextureFactory.get_solid(Color(1.0, 0.34, 0.05), 0.4, 0.0, Color(1.0, 0.28, 0.04), 3.0), false, Vector3(0, 90, 0))

	_place_solid_glb(f, "res://assets/models/ph/old_sofa.glb", Vector3(-8.0, 0.0, 7.6), 0.92, Vector3(0, 180, 0), Vector3(2.2, 0.85, 0.9))
	_place_solid_glb(f, "res://assets/models/ph/coffee_table.glb", Vector3(-8.0, 0.0, 5.4), 0.48, Vector3.ZERO, Vector3(1.5, 0.48, 0.85))
	_place_solid_glb(f, "res://assets/models/ph/arm_chair.glb", Vector3(-5.5, 0.0, 6.2), 0.96, Vector3(0, -110, 0), Vector3(0.85, 0.9, 0.85))
	ModelLibrary.spawn_prop(f, "res://assets/models/props/rug.glb", Vector3(-8.0, 0.01, 5.8), 0.0, Vector3.ZERO, 4.2, false, true, true)
	_add_almari_hide(f, Vector3(-10.6, 0.0, 8.6), 0.0, "Living Room Almari")

	# Dining Room: Real Dining Table + 6 Dining Chairs + Console
	_place_solid_glb(f, "res://assets/models/ph/dining_table.glb", Vector3(8.0, 0.0, 5.2), 0.82, Vector3(0, 90, 0), Vector3(3.4, 0.82, 1.35))
	for cx in [6.8, 8.0, 9.2]:
		_place_solid_glb(f, "res://assets/models/ph/dining_chair.glb", Vector3(cx, 0.0, 3.95), 0.95, Vector3(0, 0, 0), Vector3(0.45, 0.8, 0.45))
		_place_solid_glb(f, "res://assets/models/ph/dining_chair.glb", Vector3(cx, 0.0, 6.45), 0.95, Vector3(0, 180, 0), Vector3(0.45, 0.8, 0.45))
	_place_solid_glb(f, "res://assets/models/ph/wooden_table.glb", Vector3(11.1, 0.0, 8.0), 0.86, Vector3(0, 90, 0), Vector3(1.8, 0.85, 0.7))

	# Kitchen: Real Fridge, Oven, Sink, Cabinets
	_place_solid_glb(f, "res://assets/models/props/fridge.glb", Vector3(-5.2, 0.0, -9.1), 1.98, Vector3(0, 0, 0), Vector3(0.9, 1.95, 0.85))
	_place_solid_glb(f, "res://assets/models/props/oven.glb", Vector3(-7.6, 0.0, -9.15), 0.95, Vector3(0, 0, 0), Vector3(1.1, 0.95, 0.8))
	_place_solid_glb(f, "res://assets/models/props/kitchen_sink.glb", Vector3(-11.1, 0.0, -6.2), 0.95, Vector3(0, 90, 0), Vector3(1.4, 0.95, 0.8))
	_place_solid_glb(f, "res://assets/models/props/kitchen_cabinet.glb", Vector3(-9.5, 0.0, -9.15), 0.92, Vector3(0, 0, 0), Vector3(1.5, 0.92, 0.8))
	_place_solid_glb(f, "res://assets/models/ph/wooden_table.glb", Vector3(-8.4, 0.0, -5.0), 0.84, Vector3.ZERO, Vector3(1.4, 0.84, 0.9))

	# Mudroom Almari
	_add_almari_hide(f, Vector3(-2.6, 0.0, -8.8), 0.0, "Back Hall Almari")

	# --- FIRST FLOOR (y = 3.6) ---
	var y := 3.6
	# Guest Room (Spawn & Wakeup Bed!)
	_add_bed_hide(f, Vector3(-10.0, y, 6.8), 90.0, "Guest Bed")
	_add_almari_hide(f, Vector3(-5.5, y, 8.9), 180.0, "Guest Almari")
	_place_solid_glb(f, "res://assets/models/ph/nightstand.glb", Vector3(-10.8, y, 4.7), 0.68, Vector3(0, 90, 0), Vector3(0.55, 0.68, 0.55))
	_place_solid_glb(f, "res://assets/models/ph/wooden_table.glb", Vector3(-7.6, y, 1.4), 0.78, Vector3.ZERO, Vector3(1.6, 0.78, 0.8))
	ModelLibrary.spawn_prop(f, "res://assets/models/props/rug.glb", Vector3(-7.8, y + 0.01, 5.2), 0.0, Vector3.ZERO, 3.6, false, true, true)

	# Study / Library
	for bx in [-10.6, -8.5, -6.4]:
		_place_solid_glb(f, "res://assets/models/props/bookshelf.glb", Vector3(bx, y, -9.25), 2.35, Vector3.ZERO, Vector3(1.6, 2.35, 0.55))
	_place_solid_glb(f, "res://assets/models/ph/wooden_table.glb", Vector3(-8.5, y, -4.8), 0.80, Vector3.ZERO, Vector3(1.9, 0.80, 0.9))
	_place_solid_glb(f, "res://assets/models/ph/arm_chair.glb", Vector3(-8.5, y, -6.1), 0.95, Vector3.ZERO, Vector3(0.8, 0.9, 0.8))

	# Master Bedroom (Dadi's Room): Gothic Bed, Nightstand, Rocking Chair, Chest Safe
	_add_bed_hide(f, Vector3(9.6, y, 6.6), -90.0, "Master Bed")
	_place_solid_glb(f, "res://assets/models/ph/nightstand.glb", Vector3(10.8, y, 8.7), 0.68, Vector3(0, -90, 0), Vector3(0.55, 0.68, 0.55))
	_place_solid_glb(f, "res://assets/models/ph/rocking_chair.glb", Vector3(6.2, y, 8.6), 1.05, Vector3(0, -145, 0), Vector3(0.75, 1.0, 0.8))
	_place_solid_glb(f, "res://assets/models/ph/wooden_table.glb", Vector3(6.6, y, 8.9), 0.82, Vector3.ZERO, Vector3(1.5, 0.82, 0.65))

	# Locked Chest / Safe in Master Bedroom
	var safe_vis := ModelLibrary.spawn_prop(f, "res://assets/models/props/chest.glb", Vector3(10.8, y, 1.4), 0.92, Vector3(0, -90, 0), 0.0, false, true, true)
	if safe_vis != null:
		ModelLibrary.add_box_collider(safe_vis, Vector3(0.95, 0.92, 0.75), Vector3(0, 0.46, 0))
	var safe_lid_dummy := Node3D.new()
	safe_lid_dummy.position = Vector3(10.8, y + 0.5, 1.75)
	f.add_child(safe_lid_dummy)
	var safe_trig := HaveliDrawer.new()
	safe_trig.position = Vector3(10.8, y + 0.55, 1.85)
	var sc := CollisionShape3D.new()
	var sbs := BoxShape3D.new()
	sbs.size = Vector3(1.1, 1.1, 0.55)
	sc.shape = sbs
	safe_trig.add_child(sc)
	f.add_child(safe_trig)
	safe_trig.setup_drawer(safe_vis if safe_vis else safe_lid_dummy, "Master Bedroom Safe", Vector3(0.0, 0, -0.75), "safe_key")

	# Old Bathroom: Real Bathtub, Sink, Toilet
	_place_solid_glb(f, "res://assets/models/props/bathtub.glb", Vector3(10.4, y, -8.3), 0.78, Vector3(0, -90, 0), Vector3(1.8, 0.78, 0.9))
	_place_solid_glb(f, "res://assets/models/props/bath_sink.glb", Vector3(6.8, y, -8.9), 0.92, Vector3(0, 0, 0), Vector3(0.85, 0.92, 0.6))
	_place_solid_glb(f, "res://assets/models/props/toilet.glb", Vector3(10.9, y, -4.8), 0.85, Vector3(0, -90, 0), Vector3(0.55, 0.85, 0.75))

	# --- BASEMENT & SHED HIDING ---
	_add_crate_hide(f, Vector3(-6.8, -3.6, -2.0), "Basement Crate")
	_add_almari_hide(f, Vector3(-11.0, 0.0, -22.5), 90.0, "Shed Locker")


func _build_decor_and_beams() -> void:
	var d := Node3D.new()
	d.name = "Decor"
	add_child(d)

	var beam_mat := TextureFactory.get_pbr("wood_wall_old", Vector3(4, 1, 1), 0.92, 0.0, Color(0.45, 0.35, 0.28))
	# Ceiling exposed wooden rafters for realistic old Indian haveli structure
	for bz in [-7.5, -3.5, 0.5, 4.5, 8.2]:
		HouseBuilder.add_box(d, Vector3(23.6, 0.22, 0.26), Vector3(0, 3.36, bz), beam_mat, false)
		HouseBuilder.add_box(d, Vector3(23.6, 0.22, 0.26), Vector3(0, 6.86, bz), beam_mat, false)

	# Haunted ornate picture frames & mirrors on walls
	ModelLibrary.spawn_prop(d, "res://assets/models/ph/picture_frame.glb", Vector3(-3.82, 1.9, 8.2), 0.92, Vector3(0, 90, 0), 0.0, false, false, true)
	ModelLibrary.spawn_prop(d, "res://assets/models/ph/picture_frame.glb", Vector3(3.82, 1.9, 2.2), 0.92, Vector3(0, -90, 0), 0.0, false, false, true)
	ModelLibrary.spawn_prop(d, "res://assets/models/ph/picture_frame.glb", Vector3(-11.78, 5.4, 5.2), 0.98, Vector3(0, 90, 0), 0.0, false, false, true)
	ModelLibrary.spawn_prop(d, "res://assets/models/ph/ornate_mirror.glb", Vector3(6.8, 5.3, -9.76), 1.1, Vector3(0, 0, 0), 0.0, false, false, true)
	ModelLibrary.spawn_prop(d, "res://assets/models/ph/ornate_mirror.glb", Vector3(11.78, 5.4, 6.6), 1.2, Vector3(0, -90, 0), 0.0, false, false, true)

	# Curtains beside front windows
	ModelLibrary.spawn_prop(d, "res://assets/models/props/curtains.glb", Vector3(-8.0, 0.9, 9.65), 2.15, Vector3(0, 180, 0), 0.0, false, false, true)
	ModelLibrary.spawn_prop(d, "res://assets/models/props/curtains.glb", Vector3(8.0, 0.9, 9.65), 2.15, Vector3(0, 180, 0), 0.0, false, false, true)
	ModelLibrary.spawn_prop(d, "res://assets/models/props/curtains.glb", Vector3(0.0, 4.5, 9.65), 2.15, Vector3(0, 180, 0), 0.0, false, false, true)

	# Potted plants for organic silhouette
	ModelLibrary.spawn_prop(d, "res://assets/models/props/plant.glb", Vector3(-3.3, 0.0, 2.8), 1.1, Vector3.ZERO, 0.0, false, true, true)
	ModelLibrary.spawn_prop(d, "res://assets/models/props/plant.glb", Vector3(3.3, 0.0, 2.8), 1.1, Vector3.ZERO, 0.0, false, true, true)


func _place_solid_glb(parent: Node3D, path: String, pos: Vector3, target_h: float, rot_deg: Vector3, col_size: Vector3) -> Node3D:
	var h := ModelLibrary.spawn_prop(parent, path, pos, target_h, rot_deg, 0.0, false, true, true)
	if h != null:
		ModelLibrary.add_box_collider(h, col_size, Vector3(0, col_size.y * 0.5, 0))
	else:
		HouseBuilder.add_box(parent, col_size, pos + Vector3(0, col_size.y * 0.5, 0), TextureFactory.get_pbr("wood_door"), true, rot_deg)
	return h


func _add_almari_hide(parent: Node3D, pos: Vector3, rot_y: float, label: String) -> void:
	var grp := Node3D.new()
	grp.position = pos
	grp.rotation_degrees = Vector3(0, rot_y, 0)
	parent.add_child(grp)

	var cab := ModelLibrary.spawn_prop(grp, "res://assets/models/ph/gothic_cabinet.glb", Vector3.ZERO, 2.25, Vector3.ZERO, 0.0, false, true, true)
	if cab != null:
		ModelLibrary.add_box_collider(grp, Vector3(1.3, 2.2, 0.78), Vector3(0, 1.1, 0))
	else:
		HouseBuilder.add_box(grp, Vector3(1.35, 2.25, 0.85), Vector3(0, 1.125, 0), TextureFactory.get_pbr("wood_door"), true)

	var spot := HidingSpot.new()
	spot.position = Vector3(0, 1.0, 0.52)
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(1.3, 2.0, 0.45)
	cs.shape = bs
	spot.add_child(cs)
	grp.add_child(spot)
	spot.setup_spot(label, Vector3(0, -0.45, -0.5), Vector3(0, -0.8, 1.15), false)


func _add_bed_hide(parent: Node3D, pos: Vector3, rot_y: float, label: String) -> void:
	var grp := Node3D.new()
	grp.position = pos
	grp.rotation_degrees = Vector3(0, rot_y, 0)
	parent.add_child(grp)

	var bed := ModelLibrary.spawn_prop(grp, "res://assets/models/ph/gothic_bed.glb", Vector3.ZERO, 1.48, Vector3.ZERO, 0.0, false, true, true)
	if bed != null:
		ModelLibrary.add_box_collider(grp, Vector3(1.65, 0.72, 2.25), Vector3(0, 0.55, 0))
	else:
		HouseBuilder.add_box(grp, Vector3(1.6, 0.35, 2.3), Vector3(0, 0.56, 0), TextureFactory.get_solid(Color(0.38, 0.14, 0.16)), true)

	var spot := HidingSpot.new()
	spot.position = Vector3(0, 0.45, 0.0)
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(1.85, 0.9, 2.35)
	cs.shape = bs
	spot.add_child(cs)
	grp.add_child(spot)
	spot.setup_spot(label, Vector3(0, -0.22, 0.0), Vector3(1.65, -0.25, 0.0), true)


func _add_crate_hide(parent: Node3D, pos: Vector3, label: String) -> void:
	var grp := Node3D.new()
	grp.position = pos
	parent.add_child(grp)
	var cr := ModelLibrary.spawn_prop(grp, "res://assets/models/ph/military_crate.glb", Vector3.ZERO, 1.25, Vector3.ZERO, 0.0, false, true, true)
	if cr != null:
		ModelLibrary.add_box_collider(grp, Vector3(1.35, 1.25, 1.05), Vector3(0, 0.625, 0))
	else:
		HouseBuilder.add_box(grp, Vector3(1.3, 1.5, 1.3), Vector3(0, 0.75, 0), TextureFactory.get_pbr("wood_wall_old"), true)

	var spot := HidingSpot.new()
	spot.position = Vector3(0, 0.68, 0.62)
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(1.3, 1.3, 0.45)
	cs.shape = bs
	spot.add_child(cs)
	grp.add_child(spot)
	spot.setup_spot(label, Vector3(0, -0.35, -0.62), Vector3(0, -0.5, 1.05), false)


func _build_puzzles_and_items() -> void:
	var p := Node3D.new()
	p.name = "ItemsAndLocks"
	add_child(p)

	# --- MAIN DOOR 4 LOCKS ---
	var plank_vis := HouseBuilder.add_box(p, Vector3(2.15, 0.24, 0.09), Vector3(0, 1.45, 9.62), TextureFactory.get_pbr("wood_door"), false, Vector3(0, 0, -14))
	_add_lock(p, Vector3(0, 1.45, 9.52), Vector3(1.5, 0.45, 0.35), LockMechanism.Kind.MAIN_PLANKS, plank_vis)

	var chain_vis := HouseBuilder.add_box(p, Vector3(1.85, 0.14, 0.09), Vector3(0, 1.05, 9.60), TextureFactory.get_pbr("rusted_metal"), false)
	_add_lock(p, Vector3(-0.35, 1.05, 9.50), Vector3(0.8, 0.35, 0.35), LockMechanism.Kind.MAIN_CHAIN, chain_vis)

	var pad_vis := ModelLibrary.spawn_prop(p, "res://assets/models/props/padlock.glb", Vector3(0.65, 1.0, 9.56), 0.34, Vector3.ZERO, 0.0, false, false, true)
	_add_lock(p, Vector3(0.65, 1.15, 9.48), Vector3(0.45, 0.45, 0.35), LockMechanism.Kind.MAIN_PADLOCK, pad_vis)

	var kp_vis := HouseBuilder.add_box(p, Vector3(0.26, 0.38, 0.1), Vector3(1.22, 1.4, 9.66), TextureFactory.get_solid(Color(0.18, 0.72, 0.38), 0.3, 0.4, Color(0.15, 0.85, 0.35), 1.4), false)
	_add_lock(p, Vector3(1.22, 1.4, 9.55), Vector3(0.45, 0.55, 0.35), LockMechanism.Kind.MAIN_KEYPAD, kp_vis)

	# --- BASEMENT FUSE BOX (Real Poly Haven power_box.glb!) ---
	ModelLibrary.spawn_prop(p, "res://assets/models/ph/power_box.glb", Vector3(11.65, -2.55, -2.4), 0.95, Vector3(0, -90, 0), 0.0, false, false, true)
	var fuse_on_vis := HouseBuilder.add_box(p, Vector3(0.16, 0.16, 0.08), Vector3(11.42, -1.9, -2.4), TextureFactory.get_solid(Color(0.15, 1.0, 0.35), 0.2, 0.0, Color(0.15, 1.0, 0.35), 3.4), false, Vector3(0, 90, 0))
	fuse_on_vis.visible = false
	_add_lock(p, Vector3(11.35, -2.1, -2.4), Vector3(0.6, 0.95, 0.85), LockMechanism.Kind.BASEMENT_FUSE, fuse_on_vis)

	# --- BACKYARD CAR REPAIR SLOTS ---
	_add_lock(p, Vector3(6.0, 0.95, -23.75), Vector3(1.5, 0.8, 0.65), LockMechanism.Kind.CAR_BATTERY, null)
	_add_lock(p, Vector3(7.25, 0.95, -20.4), Vector3(0.7, 0.8, 0.9), LockMechanism.Kind.CAR_FUEL, null)
	_add_lock(p, Vector3(4.75, 0.95, -22.9), Vector3(0.7, 0.8, 0.9), LockMechanism.Kind.CAR_WRENCH, null)
	_add_lock(p, Vector3(4.75, 1.15, -21.2), Vector3(0.8, 0.9, 1.2), LockMechanism.Kind.CAR_KEY_START, null)

	# --- BASEMENT SECRET ALTAR (Ending 3) ---
	var locket_vis := ModelLibrary.spawn_prop(p, "res://assets/models/props/locket.glb", Vector3(-4.45, -2.48, -14.2), 0.26, Vector3.ZERO, 0.0, false, false, true)
	if locket_vis:
		locket_vis.visible = false
	_add_lock(p, Vector3(-4.45, -2.6, -14.2), Vector3(0.7, 0.7, 0.7), LockMechanism.Kind.ALTAR_LOCKET, locket_vis)

	var lamp_vis := ModelLibrary.spawn_prop(p, "res://assets/models/ph/diya_lantern.glb", Vector3(-3.55, -2.42, -14.2), 0.34, Vector3.ZERO, 0.0, false, false, true)
	if lamp_vis:
		lamp_vis.visible = false
	_add_lock(p, Vector3(-3.55, -2.5, -14.2), Vector3(0.7, 0.7, 0.7), LockMechanism.Kind.ALTAR_LAMP, lamp_vis)

	# --- ROHAN IRON CELL ---
	for bx in range(-2, 3):
		HouseBuilder.add_cylinder(p, 0.04, 2.5, Vector3(-4.0 + bx * 0.52, -2.35, -16.1), TextureFactory.get_pbr("rusted_metal"), true, Vector3.ZERO, 6)
	_add_lock(p, Vector3(-4.0, -2.2, -16.0), Vector3(1.8, 1.6, 0.6), LockMechanism.Kind.ROHAN_CELL, null)

	# --- COLLECTIBLE CC0 GLB ITEMS ---
	# Guest Room
	_spawn_note(p, "note_1", Vector3(-7.6, 4.46, 1.4))
	_spawn_item(p, "battery", Vector3(-7.05, 4.46, 1.4))
	_spawn_item(p, "decoy_bottle", Vector3(-8.1, 4.46, 1.4))
	# Living Room
	_spawn_item(p, "crowbar", Vector3(-8.0, 0.58, 5.4))
	_spawn_item(p, "decoy_bottle", Vector3(-9.2, 0.42, 7.6))
	# Dining Room
	_spawn_item(p, "safe_key", Vector3(8.0, 0.96, 5.2))
	_spawn_item(p, "stun_dart", Vector3(11.1, 1.05, 8.0))
	# Kitchen
	_spawn_item(p, "backyard_key", Vector3(-8.4, 1.04, -5.0))
	_spawn_note(p, "note_3", Vector3(-11.0, 1.04, -6.2))
	_spawn_item(p, "battery", Vector3(-9.5, 1.04, -9.1))
	_spawn_item(p, "decoy_bottle", Vector3(-8.0, 1.04, -5.2))
	# Study
	_spawn_note(p, "note_2", Vector3(-8.5, 4.52, -4.8))
	_spawn_item(p, "fuse", Vector3(-9.1, 4.52, -4.8))
	_spawn_item(p, "stun_gun", Vector3(-7.9, 4.52, -4.8))
	# Master Bedroom
	_spawn_note(p, "note_5", Vector3(6.6, 4.52, 8.9))
	_spawn_item(p, "padlock_key", Vector3(6.1, 4.52, 8.9))
	_spawn_item(p, "shed_key", Vector3(10.6, 4.18, 1.42))
	_spawn_item(p, "old_locket", Vector3(11.0, 4.18, 1.42))
	# Bathroom
	_spawn_item(p, "wrench", Vector3(6.8, 4.58, -8.9))
	_spawn_item(p, "battery", Vector3(10.2, 4.18, -8.3))
	# Basement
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


func _build_npcs() -> void:
	# Animated CC0 Rohan NPC trapped inside the basement cell
	_rohan_npc = ModelLibrary.spawn_prop(self, "res://assets/models/char/rohan.glb", Vector3(-4.0, -3.6, -17.0), 1.62, Vector3(0, 0, 0), 0.0, false, true, true)
	if _rohan_npc:
		_rohan_skel = ModelLibrary.find_skeleton(_rohan_npc)
		if _rohan_skel:
			_rohan_arm_r = _rohan_skel.find_bone("UpperArm.R")
			if _rohan_arm_r >= 0:
				_rohan_base_r = _rohan_skel.get_bone_pose_rotation(_rohan_arm_r)

	# Cutscene actor Aarav (visible only during Intro / Ending 3 shots!)
	_aarav_actor = ModelLibrary.spawn_prop(self, "res://assets/models/char/aarav.glb", Vector3(0, 0, 18.0), 1.72, Vector3(0, 180, 0), 0.0, false, true, true)
	if _aarav_actor:
		_aarav_actor.visible = false


func _build_atmosphere_particles() -> void:
	# 1. Exterior Storm Rain (mobile-friendly lightweight count)
	_rain_particles = GPUParticles3D.new()
	_rain_particles.position = Vector3(0, 12.0, 16.0)
	_rain_particles.amount = 180
	_rain_particles.lifetime = 1.6
	_rain_particles.visibility_aabb = AABB(Vector3(-25, -15, -20), Vector3(50, 18, 40))
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = Vector3(18.0, 0.5, 10.0)
	pm.direction = Vector3(0.08, -1.0, 0.0)
	pm.spread = 3.0
	pm.initial_velocity_min = 12.0
	pm.initial_velocity_max = 15.0
	pm.gravity = Vector3(0, -4, 0)
	_rain_particles.process_material = pm
	var bm := BoxMesh.new()
	bm.size = Vector3(0.02, 0.55, 0.02)
	var rm := StandardMaterial3D.new()
	rm.albedo_color = Color(0.68, 0.78, 0.95, 0.42)
	rm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	rm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	bm.material = rm
	_rain_particles.draw_pass_1 = bm
	add_child(_rain_particles)

	# 2. Floating Haunted Dust Motes inside Grand Foyer
	var dust := GPUParticles3D.new()
	dust.position = Vector3(0, 2.0, 5.5)
	dust.amount = 36
	dust.lifetime = 5.5
	var dm := ParticleProcessMaterial.new()
	dm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	dm.emission_box_extents = Vector3(5.5, 2.0, 4.5)
	dm.direction = Vector3(0, 1, 0)
	dm.spread = 180.0
	dm.initial_velocity_min = 0.06
	dm.initial_velocity_max = 0.16
	dm.gravity = Vector3(0, 0.02, 0)
	dust.process_material = dm
	var sm := SphereMesh.new()
	sm.radius = 0.022
	sm.height = 0.044
	var dmat := StandardMaterial3D.new()
	dmat.albedo_color = Color(1.0, 0.85, 0.58, 0.45)
	dmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	dmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sm.material = dmat
	dust.draw_pass_1 = sm
	add_child(dust)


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
	var path := ""
	var max_dim := 0.42
	if item_id == "crowbar":
		path = "res://assets/models/ph/crowbar.glb"
		max_dim = 0.65
	elif item_id == "wrench":
		path = "res://assets/models/ph/wrench.glb"
		max_dim = 0.48
	elif item_id == "bolt_cutters":
		path = "res://assets/models/ph/crowbar.glb"
		max_dim = 0.58
	elif item_id == "fuel_can":
		path = "res://assets/models/props/gas_can.glb"
		max_dim = 0.52
	elif item_id == "car_battery":
		path = "res://assets/models/props/car_battery.glb"
		max_dim = 0.48
	elif item_id == "battery":
		path = "res://assets/models/props/torch_battery.glb"
		max_dim = 0.30
	elif item_id == "stun_gun":
		path = "res://assets/models/props/stun_gun.glb"
		max_dim = 0.44
	elif item_id == "stun_dart":
		path = "res://assets/models/props/dart.glb"
		max_dim = 0.32
	elif "key" in item_id:
		path = "res://assets/models/props/key_gold.glb"
		max_dim = 0.34
	elif item_id == "old_locket":
		path = "res://assets/models/props/locket.glb"
		max_dim = 0.30
	elif item_id == "ritual_lamp":
		path = "res://assets/models/ph/diya_lantern.glb"
		max_dim = 0.36
	elif item_id == "decoy_bottle":
		path = "res://assets/models/props/bottle.glb"
		max_dim = 0.32
	elif item_id == "fuse":
		path = "res://assets/models/props/torch_battery.glb"
		max_dim = 0.34

	var spawned := ModelLibrary.spawn_prop(vis, path, Vector3.ZERO, 0.0, Vector3.ZERO, max_dim, false, false, true) if not path.is_empty() else null
	if spawned == null:
		var mi := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(0.24, 0.16, 0.32)
		mi.mesh = bm
		mi.material_override = TextureFactory.get_solid(Color(0.95, 0.78, 0.22), 0.25, 0.85, Color(0.9, 0.7, 0.2), 0.5)
		vis.add_child(mi)

	# Subtle warm glint halo so pickups remain easy to spot in dark horror rooms on Android
	var glint := OmniLight3D.new()
	glint.light_color = Color(1.0, 0.86, 0.52) if "key" in item_id or item_id in ["old_locket", "ritual_lamp"] else Color(0.75, 0.88, 1.0)
	glint.light_energy = 0.45
	glint.omni_range = 1.65
	vis.add_child(glint)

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
	var spawned := ModelLibrary.spawn_prop(vis, "res://assets/models/props/parchment.glb", Vector3.ZERO, 0.0, Vector3(0, 25, 0), 0.44, false, false, true)
	if spawned == null:
		var mi := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(0.32, 0.03, 0.40)
		mi.mesh = bm
		mi.material_override = TextureFactory.get_solid(Color(0.95, 0.89, 0.72), 0.75, 0.0, Color(0.95, 0.82, 0.5), 0.55)
		vis.add_child(mi)
	var glint := OmniLight3D.new()
	glint.light_color = Color(1.0, 0.86, 0.5)
	glint.light_energy = 0.5
	glint.omni_range = 1.6
	vis.add_child(glint)

	pk.add_child(vis)
	parent.add_child(pk)
	var notes := StoryData.get_notes()
	var title: String = str(notes[note_id]["title"]) if notes.has(note_id) else "Story Note"
	pk.setup_note(note_id, title, vis)


func spawn_dropped_item(item_id: String, pos: Vector3) -> void:
	_spawn_item(self, item_id, pos)


func _add_hinged_door(parent: Node3D, center: Vector3, width: float, height: float, along_z: bool, label: String, key_id: String = "", flag_name: String = "", main_exit: bool = false) -> HaveliDoor:
	var pivot := Node3D.new()
	pivot.position = center + (Vector3(0, 0, -width * 0.5) if along_z else Vector3(-width * 0.5, 0, 0))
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

	# Panel molding strips for classic vintage wooden door craft look
	var trim := TextureFactory.get_solid(Color(0.16, 0.10, 0.06), 0.85)
	for py in [-0.52, 0.45]:
		var ps := Vector3(0.14, 0.65, width * 0.68) if along_z else Vector3(width * 0.68, 0.65, 0.14)
		HouseBuilder.add_box(door, ps, Vector3(0, py, 0), trim, false)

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
	door.setup_door(pivot, label, key_id, flag_name, 92.0)
	return door


func _build_waypoints() -> void:
	# Doorway-centered, railing-safe, stair-slope-safe multi-floor BFS graph!
	# Verified via headless raycast QA (tools/qa_verify.tscn): 0 blocked links!
	waypoint_graph = {
		# === GROUND FLOOR ===
		"g_foyer": {"pos": Vector3(0.0, 0.0, 5.2), "links": ["d_living", "d_dining", "g_stair_entry", "g_hall_s"]},
		"g_stair_entry": {"pos": Vector3(0.0, 0.0, 2.3), "links": ["g_foyer", "u_stair_top"]},
		"d_living": {"pos": Vector3(-4.0, 0.0, 5.0), "links": ["g_foyer", "g_living"]},
		"g_living": {"pos": Vector3(-7.6, 0.0, 3.6), "links": ["d_living", "d_liv_kit"]},
		"d_liv_kit": {"pos": Vector3(-8.0, 0.0, 0.0), "links": ["g_living", "g_kitchen"]},
		"g_kitchen": {"pos": Vector3(-7.0, 0.0, -3.5), "links": ["d_liv_kit", "d_kitchen"]},
		"d_kitchen": {"pos": Vector3(-4.0, 0.0, -5.0), "links": ["g_kitchen", "g_hall"]},
		"d_dining": {"pos": Vector3(4.0, 0.0, 5.0), "links": ["g_foyer", "g_dining"]},
		"g_dining": {"pos": Vector3(8.0, 0.0, 2.6), "links": ["d_dining", "d_din_hall"]},
		"d_din_hall": {"pos": Vector3(8.0, 0.0, 0.0), "links": ["g_dining", "g_base_land"]},
		"g_hall_s": {"pos": Vector3(2.9, 0.0, 1.0), "links": ["g_foyer", "g_hall_east", "g_hall"]},
		"g_hall_east": {"pos": Vector3(3.3, 0.0, -0.72), "links": ["g_hall_s", "g_hall", "g_base_top"]},
		"g_hall": {"pos": Vector3(0.0, 0.0, -5.0), "links": ["d_kitchen", "g_hall_s", "g_hall_east", "d_backyard"]},
		# North of Dining wall (z=0.0) & clear of Basement guardrails (z <= -1.2)!
		"g_base_land": {"pos": Vector3(8.0, 0.0, -0.72), "links": ["d_din_hall", "g_base_top"]},
		"g_base_top": {"pos": Vector3(6.2, 0.0, -0.72), "links": ["g_base_land", "g_hall_east", "b_stair_bot"]},

		# === FIRST FLOOR (Routes AROUND stairwell cutout x=[-1.8..1.8], z=[-4.0..2.0]!) ===
		"u_stair_top": {"pos": Vector3(0.0, 3.6, -4.8), "links": ["g_stair_entry", "u_west_n", "u_east_n"]},
		"u_west_n": {"pos": Vector3(-2.9, 3.6, -5.0), "links": ["u_stair_top", "d_study", "u_west_s"]},
		"u_west_s": {"pos": Vector3(-2.9, 3.6, 5.0), "links": ["u_west_n", "d_guest", "u_landing"]},
		"u_east_n": {"pos": Vector3(2.9, 3.6, -5.0), "links": ["u_stair_top", "d_bath", "u_east_s"]},
		"u_east_s": {"pos": Vector3(2.9, 3.6, 5.0), "links": ["u_east_n", "d_master", "u_landing"]},
		"u_landing": {"pos": Vector3(0.0, 3.6, 5.0), "links": ["u_west_s", "u_east_s"]},
		"d_guest": {"pos": Vector3(-4.0, 3.6, 5.0), "links": ["u_west_s", "u_guest"]},
		"u_guest": {"pos": Vector3(-6.4, 3.6, 5.0), "links": ["d_guest"]},
		"d_master": {"pos": Vector3(4.0, 3.6, 5.0), "links": ["u_east_s", "u_master"]},
		"u_master": {"pos": Vector3(6.4, 3.6, 5.0), "links": ["d_master"]},
		"d_study": {"pos": Vector3(-4.0, 3.6, -5.0), "links": ["u_west_n", "u_study"]},
		"u_study": {"pos": Vector3(-6.2, 3.6, -5.0), "links": ["d_study"]},
		"d_bath": {"pos": Vector3(4.0, 3.6, -5.0), "links": ["u_east_n", "u_bath"]},
		"u_bath": {"pos": Vector3(6.2, 3.6, -5.0), "links": ["d_bath"]},

		# === BASEMENT (Steps WEST around stair ramp instead of clipping through slope!) ===
		"b_stair_bot": {"pos": Vector3(6.2, -3.6, -8.35), "links": ["g_base_top", "b_turn"]},
		"b_turn": {"pos": Vector3(3.8, -3.6, -8.35), "links": ["b_stair_bot", "b_boiler"]},
		"b_boiler": {"pos": Vector3(3.8, -3.6, -5.0), "links": ["b_turn", "b_arch"]},
		"b_arch": {"pos": Vector3(2.0, -3.6, -5.0), "links": ["b_boiler", "b_cellar"]},
		"b_cellar": {"pos": Vector3(-4.0, -3.6, -5.0), "links": ["b_arch"]},

		# === BACKYARD ===
		"d_backyard": {"pos": Vector3(0.0, 0.0, -9.9), "links": ["g_hall", "by_entry"]},
		"by_entry": {"pos": Vector3(0.0, 0.0, -13.5), "links": ["d_backyard", "by_well", "by_car"]},
		"by_well": {"pos": Vector3(-3.5, 0.0, -19.5), "links": ["by_entry"]},
		"by_car": {"pos": Vector3(3.0, 0.0, -21.0), "links": ["by_entry"]},
	}
