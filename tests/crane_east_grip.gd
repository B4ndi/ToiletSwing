extends SceneTree
## Actual portrait input, replacing only the West spreader with the lower East load.
const COURSE := "res://CraneYard.tscn"
const TAPE := [Vector2(80, 3), Vector2(90, 8), Vector2(60, 6), Vector2(75, 6), Vector2(75, 3), Vector2(75, 11)]

func _initialize(): call_deferred("run")

func touch(at: Vector2, pressed: bool) -> void:
	var event := InputEventScreenTouch.new()
	event.position = at
	event.index = 0
	event.pressed = pressed
	root.push_input(event, true)

func drag(at: Vector2) -> void:
	var event := InputEventScreenDrag.new()
	event.position = at
	event.index = 0
	root.push_input(event, true)

func find_grip(game: Node, surface: Node3D) -> Vector2:
	for delta: Vector3 in [Vector3(0, -1.28, 1.2), Vector3(0, -0.2, 2.57),
		Vector3(4.0, -1.28, 1.2), Vector3(-4.0, -1.28, 1.2), Vector3.ZERO]:
		var sample: Vector3 = surface.position + delta
		if not game.camera.is_position_in_frustum(sample): continue
		var point: Vector2 = game.camera.unproject_position(sample)
		var hit: Dictionary = game.aim_hit(point)
		if game.reachable_hit(hit) and hit.collider.get_parent() == surface:
			return point
	return Vector2.INF

func run() -> void:
	root.size = Vector2i(390, 844)
	change_scene_to_file(COURSE)
	await scene_changed
	for i in 3: await physics_frame
	var game := current_scene
	game.learned = 2
	var waypoints := get_nodes_in_group("course_anchors")
	waypoints.sort_custom(func(a, b): return int(a.get_meta("yard_index")) < int(b.get_meta("yard_index")))
	var west: Vector3 = waypoints[3].position
	waypoints[3] = get_nodes_in_group("yard_crate_shortcut")[0].get_parent()
	game.ready_to_swing()
	game.begin()
	var count := 0
	var east_grip := Vector3.INF
	var launch := Vector3.INF
	for tick in 1200:
		await physics_frame
		var p: Vector3 = game.player.position
		if game.roll_secured:
			print("Crane east load: %.2fs, %d catches, alternate anchor %s, %.2fm final coast" %
				[game.race_seconds, count, east_grip, launch.z - p.z])
			var valid := count == waypoints.size() and east_grip.is_finite() 				and east_grip.x - west.x > 24.0 and west.y - east_grip.y > 8.0 				and launch.is_finite() and launch.z - p.z > 65.0
			for i in 150: await physics_frame
			quit(0 if valid and game.menu.page == "Victory" else 1)
			return
		if game.mode in ["crash", "end"]: break
		var target: Vector3 = waypoints[count].position if count < waypoints.size() else game.goal - Vector3.RIGHT * 8.0
		if game.attached:
			var swing: Vector2 = TAPE[count - 1]
			var steer := clampf((target.x - p.x) * 2.5 - game.player.velocity.x * 6.0, -65.0, 65.0)
			drag(Vector2(game.touch_start + steer, game.touch_height + swing.x))
			if p.z < game.anchor.z - swing.y or game.shot_time > 3.9:
				touch(Vector2.ZERO, false)
				if count == waypoints.size(): launch = p
		elif count < waypoints.size():
			var point := find_grip(game, waypoints[count])
			if not point.is_finite(): continue
			touch(point, true)
			if game.attached:
				if count == 3: east_grip = game.anchor
				count += 1
			else:
				touch(Vector2.ZERO, false)
	push_error("East load route ended after %d catches (%s at %s)" % [count, game.mode, game.player.position])
	quit(1)
