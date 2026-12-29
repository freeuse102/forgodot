class_name HouseBuilder
extends RefCounted

## Utility helpers to construct textured architectural geometry with matching collision shapes.


static func add_box(
	parent: Node3D,
	size: Vector3,
	pos: Vector3,
	mat: Material,
	collide: bool = true,
	rot_deg: Vector3 = Vector3.ZERO,
	node_name: String = ""
) -> Node3D:
	var body: Node3D
	if collide:
		var sb := StaticBody3D.new()
		sb.collision_layer = 1
		sb.collision_mask = 0
		var col := CollisionShape3D.new()
		var bs := BoxShape3D.new()
		bs.size = size
		col.shape = bs
		sb.add_child(col)
		body = sb
	else:
		body = Node3D.new()

	if not node_name.is_empty():
		body.name = node_name
	body.position = pos
	body.rotation_degrees = rot_deg

	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.material_override = mat
	body.add_child(mi)

	parent.add_child(body)
	return body


static func add_cylinder(
	parent: Node3D,
	radius: float,
	height: float,
	pos: Vector3,
	mat: Material,
	collide: bool = true,
	rot_deg: Vector3 = Vector3.ZERO,
	segments: int = 12
) -> Node3D:
	var body: Node3D
	if collide:
		var sb := StaticBody3D.new()
		var col := CollisionShape3D.new()
		var cs := CylinderShape3D.new()
		cs.radius = radius
		cs.height = height
		col.shape = cs
		sb.add_child(col)
		body = sb
	else:
		body = Node3D.new()

	body.position = pos
	body.rotation_degrees = rot_deg

	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = radius
	cm.bottom_radius = radius
	cm.height = height
	cm.radial_segments = segments
	mi.mesh = cm
	mi.material_override = mat
	body.add_child(mi)
	parent.add_child(body)
	return body


static func add_wall_with_door(
	parent: Node3D,
	center: Vector3,
	length: float,
	height: float,
	thickness: float,
	axis_x: bool,
	door_offset: float,
	door_width: float,
	door_height: float,
	mat: Material
) -> void:
	## Builds a wall segment along X (if axis_x=true) or Z (if axis_x=false) with an open doorway cutout.
	var half_l := length * 0.5
	var left_start := -half_l
	var hole_start := door_offset - door_width * 0.5
	var hole_end := door_offset + door_width * 0.5
	var right_end := half_l

	var seg1_len := maxf(0.0, hole_start - left_start)
	var seg2_len := maxf(0.0, right_end - hole_end)
	var top_h := maxf(0.0, height - door_height)

	var make_seg := func(offset_along: float, seg_len: float, seg_y: float, seg_h: float):
		if seg_len <= 0.02 or seg_h <= 0.02:
			return
		var sz := Vector3(seg_len, seg_h, thickness) if axis_x else Vector3(thickness, seg_h, seg_len)
		var p := center + (Vector3(offset_along, seg_y, 0.0) if axis_x else Vector3(0.0, seg_y, offset_along))
		add_box(parent, sz, p, mat, true)

	if seg1_len > 0.05:
		make_seg.call(left_start + seg1_len * 0.5, seg1_len, height * 0.5, height)
	if seg2_len > 0.05:
		make_seg.call(hole_end + seg2_len * 0.5, seg2_len, height * 0.5, height)
	if top_h > 0.05:
		make_seg.call(door_offset, door_width, door_height + top_h * 0.5, top_h)

	# Dark wooden door frame trim
	var trim_mat := TextureFactory.get_pbr("wood_door", Vector3(1, 1, 1), 0.78)
	var frame_t := thickness + 0.08
	var jamb_sz := Vector3(0.11, door_height, frame_t) if axis_x else Vector3(frame_t, door_height, 0.11)
	var head_sz := Vector3(door_width + 0.22, 0.14, frame_t) if axis_x else Vector3(frame_t, 0.14, door_width + 0.22)
	if axis_x:
		add_box(parent, jamb_sz, center + Vector3(hole_start, door_height * 0.5, 0), trim_mat, false)
		add_box(parent, jamb_sz, center + Vector3(hole_end, door_height * 0.5, 0), trim_mat, false)
		add_box(parent, head_sz, center + Vector3(door_offset, door_height + 0.04, 0), trim_mat, false)
	else:
		add_box(parent, jamb_sz, center + Vector3(0, door_height * 0.5, hole_start), trim_mat, false)
		add_box(parent, jamb_sz, center + Vector3(0, door_height * 0.5, hole_end), trim_mat, false)
		add_box(parent, head_sz, center + Vector3(0, door_height + 0.04, door_offset), trim_mat, false)


static func add_stairs(
	parent: Node3D,
	start_pos: Vector3,
	step_count: int,
	step_width: float,
	total_rise: float,
	total_run: float,
	dir_vec: Vector3,
	mat: Material
) -> void:
	var dir := dir_vec.normalized()
	var step_h := total_rise / float(step_count)
	var step_d := total_run / float(step_count)
	var rot_y := rad_to_deg(atan2(dir.x, dir.z))

	# Smooth invisible ramp collider so player walks effortlessly without snagging steps
	var ramp_len := sqrt(total_rise * total_rise + total_run * total_run)
	var pitch_deg := rad_to_deg(atan2(total_rise, total_run))
	var mid := start_pos + dir * (total_run * 0.5) + Vector3(0, total_rise * 0.5 - 0.12, 0)
	var sb := StaticBody3D.new()
	sb.position = mid
	sb.rotation_degrees = Vector3(-pitch_deg, rot_y, 0)
	var col := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(step_width, 0.24, ramp_len + 0.25)
	col.shape = bs
	sb.add_child(col)
	parent.add_child(sb)

	# Visual steps (no collision so ramp handles smooth motion)
	for i in range(step_count):
		var h_cur := step_h * float(i + 1)
		var p := start_pos + dir * (step_d * (float(i) + 0.5)) + Vector3(0, h_cur * 0.5 - step_h * 0.15, 0)
		add_box(parent, Vector3(step_width, step_h, step_d + 0.05), p, mat, false, Vector3(0, rot_y, 0))


static func add_window_frame(
	parent: Node3D,
	pos: Vector3,
	width: float,
	height: float,
	rot_y: float = 0.0
) -> void:
	var grp := Node3D.new()
	grp.position = pos
	grp.rotation_degrees = Vector3(0, rot_y, 0)
	parent.add_child(grp)

	var glass_mat := TextureFactory.get_solid(Color(0.18, 0.25, 0.36, 0.65), 0.15, 0.2, Color(0.16, 0.26, 0.42), 0.65)
	var frame_mat := TextureFactory.get_pbr("wood_wall_old", Vector3(1, 1, 1), 0.85)
	add_box(grp, Vector3(width, height, 0.05), Vector3.ZERO, glass_mat, false)
	add_box(grp, Vector3(width + 0.16, 0.1, 0.14), Vector3(0, height * 0.5, 0), frame_mat, false)
	add_box(grp, Vector3(width + 0.16, 0.1, 0.14), Vector3(0, -height * 0.5, 0), frame_mat, false)
	add_box(grp, Vector3(0.1, height, 0.14), Vector3(-width * 0.5, 0, 0), frame_mat, false)
	add_box(grp, Vector3(0.1, height, 0.14), Vector3(width * 0.5, 0, 0), frame_mat, false)
	# Crossbars
	add_box(grp, Vector3(0.06, height, 0.09), Vector3.ZERO, frame_mat, false)
	add_box(grp, Vector3(width, 0.06, 0.09), Vector3.ZERO, frame_mat, false)


static func add_lantern(
	parent: Node3D,
	pos: Vector3,
	color: Color = Color(1.0, 0.72, 0.38),
	energy: float = 1.8,
	range_m: float = 9.5,
	cast_shadow: bool = false,
	hanging_len: float = 0.35
) -> OmniLight3D:
	var grp := Node3D.new()
	grp.position = pos
	parent.add_child(grp)

	var metal_mat := TextureFactory.get_pbr("rusted_metal", Vector3(1, 1, 1), 0.7, 0.6)
	var bulb_mat := TextureFactory.get_solid(color, 0.2, 0.0, color, 2.6)

	if hanging_len > 0.05:
		add_cylinder(grp, 0.012, hanging_len, Vector3(0, hanging_len * 0.5 + 0.14, 0), metal_mat, false, Vector3.ZERO, 6)
	var lmesh := ModelLibrary.spawn_prop(grp, "res://assets/models/ph/lantern.glb", Vector3(0, -0.14, 0), 0.34, Vector3.ZERO, 0.0, false, false, true)
	if lmesh == null:
		add_cylinder(grp, 0.14, 0.06, Vector3(0, 0.08, 0), metal_mat, false, Vector3.ZERO, 8)
		add_cylinder(grp, 0.075, 0.18, Vector3(0, -0.04, 0), bulb_mat, false, Vector3.ZERO, 8)
	else:
		add_cylinder(grp, 0.045, 0.10, Vector3(0, -0.15, 0), bulb_mat, false, Vector3.ZERO, 8)

	var light := FlickeringLight.new()
	light.position = Vector3(0, -0.18, 0)
	light.light_color = color
	light.light_energy = energy
	light.omni_range = range_m
	light.omni_attenuation = 1.45
	light.shadow_enabled = cast_shadow
	light.base_energy = energy
	grp.add_child(light)
	return light
