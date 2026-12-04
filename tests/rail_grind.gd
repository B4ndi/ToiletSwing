extends SceneTree
## 390 × 844 Crane Yard test: opt-in rail through a real gui touch, then pan/aim as usual.
const DRAG := [Vector2(80, 3), Vector2(90, 8), Vector2(60, 6), Vector2(75, 8), Vector2(75, 3), Vector2(90, 12)]
var issues: Array[String] = []

func _initialize(): call_deferred("run")

func check(passed: bool, description: String):
	if not passed: issues.append(description)

func touch(button: Button):
	var press := InputEventScreenTouch.new()
	press.index = 2
	press.position = button.get_global_rect().get_center()
	press.pressed = true
	root.push_input(press, true)
	var up := press.duplicate() as InputEventScreenTouch
	up.pressed = false
	root.push_input(up, true)

func shot(game: Node, target: MeshInstance3D) -> Vector2:
	for delta in [Vector3(0, -1.28, 1.2), Vector3(0, -0.2, 2.57),
		Vector3(4, -1.28, 1.2), Vector3(-4, -1.28, 1.2), Vector3.ZERO]:
		var world: Vector3 = target.global_position + delta
		if not game.camera.is_position_in_frustum(world): continue
		var point: Vector2 = game.camera.unproject_position(world)
		var hit: Dictionary = game.aim_hit(point)
		if hit.is_empty() or hit.collider.get_parent() != target or not game.reachable_hit(hit): continue
		return point
	return Vector2.INF

func play(game: Node, booms: Array[Node], variant: String):
	game.restart()
	var guide = game.rail_grind
	var count := 0
	var selected := false
	var rode := false
	var prompted := false
	var prompt_frames := 0
	var entry_speed := 0.0
	var captures := OS.get_environment("RAIL_CAPTURE") == "1"
	for tick in 1600:
		await physics_frame
		var p: Vector3 = game.player.global_position
		if game.mode == "crash" or game.mode == "end": break
		if game.roll_secured:
			check(variant == "auto" and rode and count == 6, "Expected six catches and optional grind before finish")
			print("Grind route finished after %s seconds and %s catches." % [tick / 60.0, count])
			return
		if count == 1 and not game.attached:
			if guide.button.visible: prompt_frames += 1
			if guide.button.visible and not prompted:
				prompted = true
				var bounds: Rect2 = root.get_final_transform() * guide.button.get_global_rect()
				check(bounds.end.x <= 374 and bounds.end.y <= 810 and bounds.size.y >= 46, "Action outside portrait safe margins: %s" % bounds)
				check(guide.active.is_empty(), "Proximity activated grind without input")
				if captures and variant == "auto":
					await RenderingServer.frame_post_draw
					root.get_texture().get_image().save_png("/tmp/Crane-Grind-available.png")
				if variant != "ignore":
					entry_speed = -game.player.velocity.z
					check(guide._candidate().is_empty(), "First prompt was not advanced ahead of the strict entry")
					touch(guide.button)
					selected = true
					check(game.gesture_pointer == -2 and game.held == -2, "Grind touch leaked into aiming")
					continue
			if not guide.active.is_empty():
				if not rode:
					rode = true
					check(is_equal_approx(entry_speed, -game.player.velocity.z), "Grind changed forward momentum")
				check(p.x > -0.1 and p.x < 2.1 and game.player.velocity.length() <= 31.001, "Rider moved outside the rail envelope")
				if captures and variant == "auto" and p.z < -60 and not FileAccess.file_exists("/tmp/Crane-Grind-active.png"):
					await RenderingServer.frame_post_draw
					root.get_texture().get_image().save_png("/tmp/Crane-Grind-active.png")
				if variant == "restart":
					game.restart()
					await process_frame
					await physics_frame
					check(guide.active.is_empty() and not guide.button.visible, "Restart did not clear active grind")
					check(game.waiting_for_first_shot and game.player.position.distance_to(game.spawn_point) < 0.01, "Restart moved off the normal start")
					return
				if variant == "crash":
					game.crash(Vector3.UP)
					await process_frame
					await physics_frame
					check(guide.active.is_empty() and not guide.button.visible, "Crash did not clear active grind")
					return
				if variant == "manual" and p.z < -58.0: touch(guide.button)
				continue
			if variant == "ignore":
				check(not rode and not selected, "Ignored ledge incorrectly started")
				if p.z < -66.0:
					check(prompted and prompt_frames >= 33 and p.x < 0.6, "Unselected line was steered or prompt was too brief")
					print("Action available for ", prompt_frames, " frames along nominal coast.")
					return
			if variant == "manual" and rode:
				check(p.z > -63.0 and game.player.velocity.y > 0.0 and absf(entry_speed + game.player.velocity.z) < 0.15, "Manual dismount lost carry")
				return
			if rode:
				check(-p.z >= 66.0 and -p.z < 68.0 and game.player.velocity.y > 0.0, "Rail did not kick cleanly at the end")
			else:
				if tick > 650: break
				continue
		var next: Vector3 = booms[count].position if count < booms.size() else game.goal - Vector3.RIGHT * 8.0
		if game.attached:
			var swing: Vector2 = DRAG[count - 1]
			var steer := clampf((next.x - p.x) * 2.5 - game.player.velocity.x * 6.0, -65.0, 65.0)
			game.pointer_move(Vector2(game.touch_start + steer, game.touch_height + swing.x), 0)
			if p.z < game.anchor.z - swing.y or game.shot_time > 3.9: game.pointer_up(0, false)
		elif count < booms.size():
			var point := shot(game, booms[count])
			if not point.is_finite(): continue
			game.pointer_down(point, 0)
			if game.attached:
				count += 1
				if count == 2: check(game.length_now < 16.0, "Grind didn't lead to the easy second catch")
			else:
				game.pointer_up(0, true)
	check(false, "%s did not complete (catches %s, %s, %s)" % [variant, count, game.mode, game.player.position])

func negative_checks(game: Node):
	var guide = game.rail_grind
	var mount := Vector3(1.75, 12.97, -55)
	game.set_physics_process(false)
	game.restart()
	game.waiting_for_first_shot = false
	for bad in [
		[mount, Vector3(0,0,-6), false],
		[mount, Vector3(0,0,20), false],
		[mount, Vector3(15,0,-18), false],
		[mount + Vector3(2,0,0), Vector3(0,0,-25), false],
		[mount - Vector3.UP * 0.7, Vector3(0,0,-25), false],
		[mount, Vector3(0,0,-25), true],
	]:
		game.player.global_position = bad[0]
		game.player.velocity = bad[1]
		game.attached = bad[2]
		check(guide._candidate().is_empty(), "Grind available for unsuitable entry: %s" % [bad])
	game.attached = false
	game.player.global_position = mount - Vector3.RIGHT * 0.9
	game.player.velocity = Vector3(0, 0, -25)
	var obstacle := StaticBody3D.new()
	game.add_child(obstacle)
	obstacle.global_position = mount - Vector3.RIGHT * 0.45
	var shape := CollisionShape3D.new()
	var solid := BoxShape3D.new()
	solid.size = Vector3(0.1, 1, 1)
	shape.shape = solid
	obstacle.add_child(shape)
	await physics_frame
	await physics_frame
	check(guide._candidate().is_empty(), "Rail allowed lateral alignment across a collider")
	obstacle.queue_free()
	game.set_physics_process(true)

func run():
	root.size = Vector2i(390, 844)
	change_scene_to_file("res://CraneYard.tscn")
	await scene_changed
	var game := current_scene
	game.learned = 2
	var guide = game.get("rail_grind")
	if guide == null or guide.ledges.size() != 1:
		push_error("Expected exactly one authored Crane Yard ledge")
		quit(1)
		return
	var booms: Array[Node] = get_nodes_in_group("course_anchors")
	booms.sort_custom(func(a, b): return int(a.get_meta("yard_index")) < int(b.get_meta("yard_index")))
	for variant in ["ignore", "manual", "restart", "crash", "auto"]:
		await play(game, booms, variant)
	await negative_checks(game)
	for issue in issues: push_error(issue)
	quit(0 if issues.is_empty() else 1)
