extends SceneTree
## Portrait touch replay and swept top-contact cases for the authored Crane Yard rail.
const DRAG := [Vector2(80, 3), Vector2(75, 6), Vector2(60, 6), Vector2(75, 8), Vector2(75, 3), Vector2(75, 8)]
var issues: Array[String] = []

func _initialize(): call_deferred("run")

func check(condition: bool, description: String):
	if not condition: issues.append(description)

func touch(point: Vector2, pressed: bool):
	var event := InputEventScreenTouch.new()
	event.index = 0
	event.position = point
	event.pressed = pressed
	root.push_input(event, true)

func drag(point: Vector2):
	var event := InputEventScreenDrag.new()
	event.index = 0
	event.position = point
	root.push_input(event, true)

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

func capture(name: String):
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("/tmp/Crane-AutoRail-%s.png" % name)

func play(game: Node, booms: Array[Node], first_release: float, last_release: float, capture_frames: bool, stop_after_recatch := false):
	game.restart()
	var guide = game.rail_grind
	var route := DRAG.duplicate()
	route[0].y = first_release
	route[5].y = last_release
	var count := 0
	var rode := false
	var launch := Vector3.INF
	var mount := Vector3.INF
	var prompt_seen := false
	var approach_captured := false
	var active_frames := 0
	for tick in 1600:
		await physics_frame
		var p: Vector3 = game.player.global_position
		if game.roll_secured:
			check(rode and launch.is_finite() and count == 6, "Expected one hands-free ride and six catches before finish")
			print("Auto rail finished in %.2fs, release +%.1fm; mount %s, end %s, catches %d" % [
				tick/60.0, first_release, mount, launch, count])
			return
		if game.mode != "play": break
		if capture_frames and count == 1 and not game.attached and p.z < -56 and not approach_captured:
			await capture("approach")
			approach_captured = true
		if not guide.active.is_empty():
			active_frames += 1
			if not rode:
				mount = p
				check(count == 1 and not game.attached and game.held == -2, "Mount required a held input")
				check(root.find_child("GrindAction", true, false) == null, "Old action button still mounted")
				# A real tap on the next boom can't pull us off half-way.
				var attempt := shot(game, booms[1])
				if attempt.is_finite():
					touch(attempt, true)
					touch(attempt, false)
					prompt_seen = true
					check(not game.attached and not guide.active.is_empty(), "Touch broke rail lock")
			if capture_frames and active_frames == 4: await capture("riding")
			rode = true
			check(game.player.velocity.length() <= 31.001 and p.y >= game.RAIL_START.y, "Rail movement escaped gameplay envelope")
			continue
		elif rode and not launch.is_finite():
			launch = p
			check(p.distance_to(game.RAIL_END + Vector3.UP * guide.ABOVE) < 0.25, "Did not lock to the authored end")
			check(game.player.velocity.y > 3.9 and game.player.velocity.z < -19.0, "Missing forward/upward end throw")
			if capture_frames: await capture("launch")
		var next: Vector3 = booms[count].position if count < booms.size() else game.goal - Vector3.RIGHT * 8.0
		if game.attached:
			var swing: Vector2 = route[count - 1]
			var steer := clampf((next.x - p.x) * 2.5 - game.player.velocity.x * 6.0, -65.0, 65.0)
			drag(Vector2(game.touch_start + steer, game.touch_height + swing.x))
			if p.z < game.anchor.z - swing.y or game.shot_time > 3.9: touch(Vector2.ZERO, false)
		elif count < booms.size():
			if count == 1 and not rode: continue
			var point := shot(game, booms[count])
			if not point.is_finite(): continue
			touch(point, true)
			if game.attached:
				count += 1
				if count == 2:
					check(game.length_now < 12.0, "Next boom unreadable/out of reach after the throw")
					check(prompt_seen, "Did not verify a plausible rope tap during lock")
					print("Post-rail real touch catch within %.2fm (+%.1fm first release)" % [game.length_now, first_release])
					if stop_after_recatch: return
			else:
				touch(point, false)
	check(false, "Auto grind %.1f did not complete (catches %s, %s, %s)" % [
		first_release, count, game.mode, game.player.position])

func contacts(game: Node):
	var guide = game.rail_grind
	var rail: Dictionary = guide.ledges[0]
	var samples := [
		["straight down", 4.5, 0.0, 0.75, Vector3(0,-26,0), true],
		["diagonal", 5.0, 0.35, 1.08, Vector3(-2,-10,-14), true],
		["fast near end", 8.0, 0.0, 1.08, Vector3(0,-23,-15), true],
		["near far tip", rail.length - 0.35, 0.24, 0.64, Vector3(0,-21,0), true],
		["off the side", 5.0, 2.1, 0.75, Vector3(0,-17,-9), false],
		["from below", 4.5, 0.0, -0.65, Vector3(0,0,-20), false],
		["ascending through", 4.5, 0.0, -0.65, Vector3(0,15,-2), false],
		["backwards", 5.0, 0.0, 0.75, Vector3(0,-14,17), false],
	]
	for item in samples:
		game.restart()
		game.waiting_for_first_shot = false
		game.player.global_position = rail.start + rail.direction * item[1] + Vector3(item[2], item[3], 0)
		game.player.velocity = item[4]
		var rode := false
		var launch := false
		for tick in 100:
			await physics_frame
			rode = rode or not guide.active.is_empty() or guide.suspended_ledge == rail
			if game.mode != "play": break
			if rode and guide.active.is_empty():
				launch = game.player.velocity.y > 3.9 and game.player.velocity.z < -12.0
				break
		check(rode == item[5], "Wrong top-contact result for %s" % item[0])
		if item[5]: check(launch, "No safe launch for %s" % item[0])
		print("Rail contact ",item[0],": ",rode,", launch=",launch)
	# A genuinely slack, arrived tether behind the ledge can touch down.
	game.restart()
	game.waiting_for_first_shot = false
	game.player.global_position = rail.start + rail.direction * 3.0 + Vector3.UP * 0.65
	game.player.velocity = Vector3(0,-18,-13)
	game.anchor = rail.start + Vector3.UP * 7.0
	game.shot_time = 1.0
	game.flight = 0.2
	game.length_now = 26.0
	game.attached = true
	game.held = 0
	for i in 10:
		await physics_frame
		if not guide.active.is_empty(): break
	check(not guide.active.is_empty() and not game.attached and game.held == -2, "Physical top contact did not clear permissible slack tether")
	# Restart and crash clear a genuinely mounted ride immediately.
	for should_crash in [false, true]:
		game.restart()
		game.waiting_for_first_shot = false
		game.player.global_position = rail.start + rail.direction * 3.0 + Vector3.UP * 0.7
		game.player.velocity = Vector3(0,-18,-18)
		for i in 10:
			await physics_frame
			if not guide.active.is_empty(): break
		check(not guide.active.is_empty(), "Reset probe never rode")
		if should_crash: game.crash(Vector3.UP)
		else: game.restart()
		check(guide.active.is_empty(), "Restart/crash failed to clear ride")
	# The real swept movement must not grab through a blocker at contact.
	game.restart()
	game.waiting_for_first_shot = false
	var station: Vector3 = rail.start + rail.direction * 4.0
	game.player.global_position = station + Vector3.UP * 1.7
	game.player.velocity = Vector3(0,-18,0)
	var solid := StaticBody3D.new()
	var contact := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(4.0,0.2,2.0)
	contact.shape = box
	solid.add_child(contact)
	game.add_child(solid)
	solid.global_position = station + Vector3.UP * 0.68
	for i in 12: await physics_frame
	check(guide.active.is_empty() and guide.suspended_ledge.is_empty(), "Swept contact crossed a blocker")
	solid.queue_free()

func run():
	root.size = Vector2i(390, 844)
	change_scene_to_file("res://CraneYard.tscn")
	await scene_changed
	for i in 3: await physics_frame
	var game := current_scene
	game.learned = 2
	var booms: Array[Node] = get_nodes_in_group("course_anchors")
	booms.sort_custom(func(a, b): return int(a.get_meta("yard_index")) < int(b.get_meta("yard_index")))
	check(game.rail_grind.ledges.size() == 1, "Expected exactly one automatic rail")
	await play(game, booms, 3.0, 8.0, OS.get_environment("RAIL_CAPTURE") == "1")
	await play(game, booms, 2.4, 8.0, false, true)
	await contacts(game)
	for issue in issues: push_error(issue)
	quit(0 if issues.is_empty() else 1)
