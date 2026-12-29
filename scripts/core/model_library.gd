class_name ModelLibrary
extends RefCounted

## Loads, caches, auto-scales, and grounds CC0 .glb scenes for crisp Android-safe rendering.

static var _scene_cache: Dictionary = {}
static var _bounds_cache: Dictionary = {}


static func load_scene(res_path: String) -> PackedScene:
	if _scene_cache.has(res_path):
		return _scene_cache[res_path]
	if not ResourceLoader.exists(res_path):
		return null
	var ps := load(res_path) as PackedScene
	_scene_cache[res_path] = ps
	return ps


static func compute_local_aabb(root: Node3D) -> AABB:
	var combined := AABB()
	var found := false
	var stack: Array = [[root, Transform3D.IDENTITY]]
	while not stack.is_empty():
		var pair: Array = stack.pop_back()
		var n: Node = pair[0]
		var xf: Transform3D = pair[1]
		if n is Node3D and n != root:
			xf = xf * (n as Node3D).transform
		if n is MeshInstance3D:
			var mi := n as MeshInstance3D
			if mi.mesh:
				var a := mi.get_aabb()
				# Transform the 8 corners
				for cx in [0, 1]:
					for cy in [0, 1]:
						for cz in [0, 1]:
							var pt := Vector3(
								a.position.x + a.size.x * cx,
								a.position.y + a.size.y * cy,
								a.position.z + a.size.z * cz
							)
							var wpt := xf * pt
							if not found:
								combined = AABB(wpt, Vector3.ZERO)
								found = true
							else:
								combined = combined.expand(wpt)
		for child in n.get_children():
			stack.append([child, xf])
	return combined if found else AABB(Vector3(-0.25, 0, -0.25), Vector3(0.5, 0.5, 0.5))


static func spawn_prop(
	parent: Node3D,
	res_path: String,
	pos: Vector3,
	target_height: float = 0.0,
	rot_deg: Vector3 = Vector3.ZERO,
	target_max_dim: float = 0.0,
	cast_shadow: bool = false,
	ground_bottom: bool = true,
	center_xz: bool = true
) -> Node3D:
	var ps := load_scene(res_path)
	if ps == null:
		return null

	var holder := Node3D.new()
	holder.position = pos
	holder.rotation_degrees = rot_deg
	parent.add_child(holder)

	var inst := ps.instantiate() as Node3D
	if inst == null:
		holder.queue_free()
		return null
	holder.add_child(inst)

	# Compute AABB once and cache per asset
	var aabb: AABB
	if _bounds_cache.has(res_path):
		aabb = _bounds_cache[res_path]
	else:
		aabb = compute_local_aabb(inst)
		_bounds_cache[res_path] = aabb

	var s := 1.0
	if target_height > 0.0 and aabb.size.y > 0.001:
		s = target_height / aabb.size.y
	elif target_max_dim > 0.0:
		var md := maxf(aabb.size.x, maxf(aabb.size.y, aabb.size.z))
		if md > 0.001:
			s = target_max_dim / md

	inst.scale = Vector3(s, s, s)
	var offset := Vector3.ZERO
	if center_xz:
		offset.x = -(aabb.position.x + aabb.size.x * 0.5) * s
		offset.z = -(aabb.position.z + aabb.size.z * 0.5) * s
	if ground_bottom:
		offset.y = -aabb.position.y * s
	else:
		offset.y = -(aabb.position.y + aabb.size.y * 0.5) * s
	inst.position = offset

	_tune_meshes(inst, cast_shadow)
	return holder


static func _tune_meshes(node: Node, cast_shadow: bool) -> void:
	if node is MeshInstance3D:
		var mi := node as MeshInstance3D
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if cast_shadow else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		# Avoid excessive specular glare from glTF materials under mobile renderer
		var mesh := mi.mesh
		if mesh:
			for si in range(mesh.get_surface_count()):
				var mat := mi.get_active_material(si)
				if mat is StandardMaterial3D:
					var sm := mat as StandardMaterial3D
					sm.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	for child in node.get_children():
		_tune_meshes(child, cast_shadow)


static func find_animation_player(root: Node) -> AnimationPlayer:
	if root is AnimationPlayer:
		return root as AnimationPlayer
	for c in root.get_children():
		var res := find_animation_player(c)
		if res != null:
			return res
	return null


static func find_skeleton(root: Node) -> Skeleton3D:
	if root is Skeleton3D:
		return root as Skeleton3D
	for c in root.get_children():
		var res := find_skeleton(c)
		if res != null:
			return res
	return null


static func add_box_collider(parent: Node3D, size: Vector3, offset: Vector3 = Vector3.ZERO) -> StaticBody3D:
	var sb := StaticBody3D.new()
	sb.collision_layer = 1
	sb.collision_mask = 0
	sb.position = offset
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = size
	cs.shape = bs
	sb.add_child(cs)
	parent.add_child(sb)
	return sb
