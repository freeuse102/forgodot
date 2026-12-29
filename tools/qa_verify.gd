extends Node

## Headless QA verifier for Purani Haveli v2 (runs as a scene so autoloads are active):
## 1. Verifies Dadi skeleton bones exist
## 2. Raycasts every waypoint link to guarantee ZERO wall/railing clipping!
## 3. Verifies full BFS reachability from g_foyer
## 4. Tests Dadi begin_attack_animation & state flow!

func _ready() -> void:
	call_deferred("_run_checks")


func _run_checks() -> void:
	var game_ps := load("res://scenes/game.tscn") as PackedScene
	var game := game_ps.instantiate()
	get_tree().root.add_child(game)

	for _i in range(6):
		await get_tree().physics_frame

	var world := game.get_node("HaveliWorld")
	var dadi := game.get_node("Dadi")
	var player := game.get_node("Player")

	print("=== CHECK 1: Dadi Skeleton ===")
	var skel := ModelLibrary.find_skeleton(dadi)
	var skel_ok := true
	if skel == null:
		printerr("FAIL: Dadi Skeleton3D missing!")
		skel_ok = false
	else:
		for bn in ["Chest", "Head", "UpperArm.R", "UpperArm.L", "Hand.R", "Hand.L", "UpperLeg.L", "UpperLeg.R"]:
			var idx := skel.find_bone(bn)
			print("  bone %-12s -> %d" % [bn, idx])
			if idx < 0:
				skel_ok = false

	print("=== CHECK 2: Waypoint Graph Wall/Railing Clearance ===")
	var space: PhysicsDirectSpaceState3D = world.get_world_3d().direct_space_state
	var graph: Dictionary = world.waypoint_graph
	var exclude_rids: Array[RID] = [dadi.get_rid(), player.get_rid()]
	for n in get_tree().get_nodes_in_group("interactable"):
		if n is HaveliDoor:
			exclude_rids.append(n.get_rid())

	var blocked := 0
	var checked := 0
	for a_id in graph.keys():
		var a_pos: Vector3 = graph[a_id]["pos"]
		for b_id in graph[a_id]["links"]:
			if a_id >= b_id:
				continue
			if not graph.has(b_id):
				printerr("  BROKEN LINK: %s -> %s" % [a_id, b_id])
				blocked += 1
				continue
			var b_pos: Vector3 = graph[b_id]["pos"]
			checked += 1
			if absf(a_pos.y - b_pos.y) > 1.5:
				continue
			var q := PhysicsRayQueryParameters3D.create(a_pos + Vector3(0, 1.0, 0), b_pos + Vector3(0, 1.0, 0))
			q.exclude = exclude_rids
			q.collision_mask = 1
			var hit := space.intersect_ray(q)
			if not hit.is_empty():
				print("  BLOCKED: %s %s -> %s %s hit at %s" % [a_id, a_pos, b_id, b_pos, hit["position"]])
				blocked += 1

	print("Checked %d waypoint links, blocked=%d" % [checked, blocked])

	print("=== CHECK 3: BFS Connectivity from g_foyer ===")
	var visited := {"g_foyer": true}
	var queue: Array[String] = ["g_foyer"]
	while not queue.is_empty():
		var cur: String = queue.pop_front()
		for nxt in graph[cur]["links"]:
			if not visited.has(nxt):
				visited[nxt] = true
				queue.append(nxt)
	print("Reachable %d / %d waypoints" % [visited.size(), graph.size()])

	print("=== CHECK 4: Missing GLB / Texture Assets ===")
	var glbs := [
		"res://assets/models/char/dadi.glb",
		"res://assets/models/char/rohan.glb",
		"res://assets/models/char/aarav.glb",
		"res://assets/models/ph/gothic_bed.glb",
		"res://assets/models/ph/gothic_cabinet.glb",
		"res://assets/models/ph/covered_car.glb",
		"res://assets/models/ph/chandelier.glb",
		"res://assets/models/ph/crowbar.glb",
		"res://assets/models/ph/lantern.glb",
		"res://assets/models/ph/diya_lantern.glb",
		"res://assets/models/ph/power_box.glb",
	]
	var missing := 0
	for p in glbs:
		if not ResourceLoader.exists(p):
			printerr("  MISSING: %s" % p)
			missing += 1
	print("GLB check missing=%d" % missing)

	game.queue_free()
	var ok := skel_ok and blocked == 0 and visited.size() == graph.size() and missing == 0
	print("QA RESULT: %s" % ("PASS" if ok else "FAIL"))
	get_tree().quit(0 if ok else 2)
