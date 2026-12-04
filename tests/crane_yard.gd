extends SceneTree
## Actual 390×844 Godot gameplay, with synthetic touches aimed only at real visible boom faces.

const COURSE := "res://CraneYard.tscn"
# Recorded downward drag and release metres beyond the current boom. The underpass
# replay releases four metres earlier without changing any other control inputs.
const NORMAL := [Vector2(80, 3), Vector2(90, 8), Vector2(60, 6), Vector2(75, 8), Vector2(75, 3), Vector2(75, 11)]

func _initialize(): call_deferred("run")

func shot(game: Node, intended: MeshInstance3D, require_reach := true) -> Vector2:
	for delta in [Vector3(0, -1.28, 1.2), Vector3(0, -0.2, 2.57),
		Vector3(4.0, -1.28, 1.2), Vector3(-4.0, -1.28, 1.2), Vector3.ZERO]:
		var world: Vector3 = intended.position + delta
		if not game.camera.is_position_in_frustum(world): continue
		var point: Vector2 = game.camera.unproject_position(world)
		var hit: Dictionary = game.aim_hit(point)
		if hit.is_empty() or hit.collider.get_parent() != intended: continue
		if require_reach and not game.reachable_hit(hit): continue
		return point
	return Vector2.INF

func replay(game: Node, booms: Array[Node], early_underpass: bool) -> bool:
	game.restart()
	var route := NORMAL.duplicate()
	if early_underpass: route[1] = Vector2(route[1].x, 4)
	var count := 0
	var saw_after_gantry := false
	var launch := Vector3.INF
	var launch_speed_y := 0.0
	var peak := -INF
	var approach_speed_y := 0.0
	var saw_delivery := false
	var stack_clearance := INF
	var first_berth_line := Vector2.INF
	var west_catch := Vector3.INF
	for tick in 2400:
		await physics_frame
		var p: Vector3 = game.player.position
		if game.roll_secured:
			var glide := launch.z - p.z
			print("Crane Yard early=", early_underpass, " complete in ", tick / 60.0,
				" seconds, real catches=", count, ", previewed underpass exit=", saw_after_gantry,
				", delivery visible=", saw_delivery, ", peak=", peak, ", launch=", launch, ", launch y/s=",
				launch_speed_y, ", capture=", p, ", approach y/s=", approach_speed_y,
				", forward glide=", glide, ", stack clearance=", stack_clearance)
			for i in 140: await physics_frame
			return west_catch.x < -10.0 and west_catch.x < first_berth_line.x - 10.0 and count == booms.size() and saw_after_gantry and saw_delivery and game.menu.page == "Victory" 				and launch.is_finite() and launch.y > 19 and launch_speed_y > 10 and peak - launch.y > 6 				and p.y < launch.y - 10 and approach_speed_y < -10 and glide > 65 				and is_finite(stack_clearance) and stack_clearance > 8
		if launch.is_finite():
			peak = maxf(peak, p.y)
			approach_speed_y = game.player.velocity.y
			if p.z < -257 and p.z > -279:
				stack_clearance = minf(stack_clearance, p.y - 11)
			if game.camera.is_position_in_frustum(game.goal):
				var arrival_ray: Dictionary = game.surface_hit(game.camera.position, game.goal, 1)
				if arrival_ray.is_empty(): saw_delivery = true
		if game.mode == "crash" or game.mode == "end": break
		var next: Vector3 = booms[count].position if count < booms.size() else game.goal - Vector3.RIGHT * 8.0
		if game.attached:
			var swing: Vector2 = route[count - 1]
			if count == 2 and shot(game, booms[2], false).is_finite():
				saw_after_gantry = true
			var steer := clampf((next.x - p.x) * 2.5 - game.player.velocity.x * 6.0, -65.0, 65.0)
			game.pointer_move(Vector2(game.touch_start + steer, game.touch_height + swing.x), 0)
			if p.z < game.anchor.z - swing.y or game.shot_time > 3.9:
				game.pointer_up(0, false)
				if count == booms.size():
					launch = p
					launch_speed_y = game.player.velocity.y
		elif count < booms.size():
			var point: Vector2 = shot(game, booms[count])
			if not point.is_finite(): continue
			game.pointer_down(point, 0)
			if game.attached and game.length_now <= game.MAX_ROPE_REACH:
				count += 1
				if count == 3: first_berth_line = Vector2(game.anchor.x, game.anchor.z)
				if count == 4:
					west_catch = game.anchor
					print("New west berth target: ", west_catch, ", previous x=", first_berth_line.x)
				print("Catch ", count, " ", p, ", reach=", game.length_now, ", speed=", game.player.velocity.length())
			else:
				game.pointer_up(0, true)
	push_error("Crane Yard early=%s ended after %d catches at %s (%s)" % [
		early_underpass, count, game.player.position, game.mode])
	return false

func run():
	root.size = Vector2i(390, 844)
	if FileAccess.file_exists("user://career.cfg"):
		push_error("Use an isolated Godot user profile; this test exercises normal victory rewards")
		quit(1)
		return
	change_scene_to_file(COURSE)
	await scene_changed
	for n in 3: await physics_frame
	var game := current_scene
	game.learned = 2
	game.restart()
	var booms: Array[Node] = get_nodes_in_group("course_anchors")
	booms.sort_custom(func(a, b): return int(a.get_meta("yard_index")) < int(b.get_meta("yard_index")))
	if booms.size() != NORMAL.size():
		push_error("Crane Yard must keep the six deliberate booms")
		quit(1)
		return
	var first := shot(game, booms[0])
	if not first.is_finite() or game.MAX_ROPE_REACH != 40.0:
		push_error("Initial intended catch not visible and within the unchanged 40 m limit")
		quit(1)
		return
	for n in 12: await physics_frame
	if not game.waiting_for_first_shot or not game.player.position.is_equal_approx(game.spawn_point):
		push_error("Launch must wait for the player's first shot")
		quit(1)
		return
	if not await replay(game, booms, false) or not await replay(game, booms, true):
		quit(1)
		return
	# Even after a normal win, the same course can be cleanly restarted and played.
	game.restart()
	await physics_frame
	var retry := shot(game, booms[0])
	if not game.waiting_for_first_shot or not game.player.position.is_equal_approx(game.spawn_point) 		or not game.rider.visible or game.player.collision_layer != 1 or not retry.is_finite():
		push_error("Restart from the result screen did not restore the launch")
		quit(1)
		return
	game.pointer_down(retry, 0)
	print("Crane Yard first catch after restart: ", game.length_now, " m")
	quit(0 if game.attached and game.length_now <= game.MAX_ROPE_REACH else 1)
