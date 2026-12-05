extends SceneTree

## Native portrait touch tape through the low service chases.
const SCENE := "res://prototypes/Laundromat.tscn"
var issues: Array[String] = []

func _initialize(): call_deferred("run")

func require(ok: bool, issue: String):
	if not ok: issues.append(issue)

func run():
	if not preload("res://tests/course_prototype_fixture.gd").unlock_for_replay(self, "laundry"):
		quit(1)
		return
	root.size = Vector2i(390, 844)
	if change_scene_to_file(SCENE) != OK:
		push_error("Laundromat scene could not open")
		quit(1)
		return
	await scene_changed
	await physics_frame
	var game = current_scene
	var route: Array = game.TARGETS
	var reels := [22.0, 22.0, 23.0, 32.0, 27.0]
	var releases := [3.5, 3.0, 3.0, 3.0, 6.0]
	var early := "--early" in OS.get_cmdline_user_args()
	if early: releases[1] -= 1.0
	var delayed := "--delayed" in OS.get_cmdline_user_args()
	var trace := "--trace" in OS.get_cmdline_user_args()
	require(game.mode == "pullback", "direct-scene entry skipped intro")
	for tick in 670:
		if game.mode == "ready": break
		if game.mode == "pullback":
			require(game.camera.position.y < 9.5, "intro camera climbed through the roof")
		await physics_frame
	require(game.mode == "ready" and game.title.text == "Laundromat", "intro did not reach correct Start card")
	var start: Vector2 = game.button.get_global_rect().get_center()
	touch(start, true)
	await process_frame
	touch(start, false)
	await physics_frame
	require(game.mode == "play", "portrait start tap failed")
	var initial: Vector3 = game.player.position
	await physics_frame
	require(game.player.position == initial and game.player.velocity.is_zero_approx(), "spawn drifted before first tap")
	var blocker: Dictionary = game.surface_hit(Vector3(0, 14, -30), Vector3(0, 25, -30), game.player.collision_mask)
	var aimable: Dictionary = game.surface_hit(Vector3(0, 14, -30), Vector3(0, 25, -30), 1)
	require(not blocker.is_empty() and absf(blocker.position.y - 16.8) < 0.1 and aimable.is_empty(), "duct roof does not enforce real clearance separately from aim")
	var hit := KinematicCollision3D.new()
	var low: bool = game.player.test_move(Transform3D(Basis.IDENTITY, Vector3(0, 12, -30)), Vector3.UP * 7.0, hit)
	require(low and hit.get_collider().get_parent().name == "LowDuct0", "an upward rider sweep passed through a low duct")
	require(not game.crossed_free_swing_goal(Vector3(7, 1.6, -107), Vector3(7, 1.6, -118)), "bypassing the shelf sideways secured the roll")
	var catches := 0
	var max_transfer_reach := 0.0
	var next_catch_tick := 0
	var max_coast := 0
	var trace_x_min := INF
	var trace_x_max := -INF
	var peak := -INF
	for tick in 1800:
		await physics_frame
		if game.roll_secured or game.mode != "play": break
		var pos: Vector3 = game.player.position
		if pos.z <= -31.0 and pos.z >= -100.0:
			peak = maxf(peak, pos.y)
			trace_x_min = minf(trace_x_min, pos.x)
			trace_x_max = maxf(trace_x_max, pos.x)
		var velocity: Vector3 = game.player.velocity
		var target: Vector3 = route[catches][1] if catches < route.size() else game.goal
		if game.attached:
			var index := catches - 1
			if index < 0: continue
			var aim := clampf((target.x - pos.x) * 2.8 - velocity.x * 5.2, -58.0, 58.0)
			drag(Vector2(game.touch_start + aim * game.steering_right().x, game.touch_height + reels[index]))
			if pos.z < float(route[index][1].z) - releases[index] or game.shot_time > 2.2:
				next_catch_tick = tick
				if trace: print("Release ", route[index][0], " p=", pos, " v=", velocity)
				touch(Vector2.ZERO, false)
		elif catches < route.size():
			if delayed and catches > 0 and tick - next_catch_tick < 6: continue
			var tap := find_tap(game, route[catches], 30.0 if catches == 0 else 24.5)
			if not tap.is_finite(): continue
			touch(tap, true)
			if not game.attached:
				touch(Vector2.ZERO, false)
				continue
			var length: float = game.anchor.distance_to(pos)
			if trace: print("Catch ", route[catches][0], " p=", pos, " v=", velocity, " rope=", length)
			if catches > 0:
				max_coast = maxi(max_coast, tick-next_catch_tick)
				max_transfer_reach = maxf(max_transfer_reach, length)
			catches += 1
	require(game.roll_secured, "playtest failed after %d catches, %s at %s" % [catches, game.mode, game.player.position])
	require(catches == route.size(), "finished without playing the authored quick recatches")
	if game.roll_secured:
		require(game.race_seconds < 6.5, "quick line no longer qualifies for gold")
		require(peak < 9.0 and max_transfer_reach < 22.0 and max_coast <= 8, "winning tape lost its low, short-rope cadence")
		print("Laundry %s WIN %.2fs, %d catches; peak %.2fm, x %.2f..%.2f, transfers up to %.2fm and %.2fs" % ["delayed" if delayed else ("early" if early else "nominal"), game.race_seconds, catches, peak, trace_x_min, trace_x_max, max_transfer_reach, max_coast/60.0])
		for tick in 160:
			await physics_frame
			if game.mode == "end": break
		require(game.mode == "end", "Victory screen did not appear")
		game.restart()
		require(game.mode == "play" and game.player.position.is_equal_approx(initial) and not game.attached and not game.roll_secured, "Retry did not reset the course")
	for issue in issues: push_error(issue)
	quit(0 if issues.is_empty() else 1)

func touch(position: Vector2, pressed: bool):
	var event := InputEventScreenTouch.new()
	event.position = position
	event.pressed = pressed
	root.push_input(event, true)

func drag(position: Vector2):
	var event := InputEventScreenDrag.new()
	event.position = position
	root.push_input(event, true)

func find_tap(game, datum: Array, limit: float) -> Vector2:
	var center: Vector3 = datum[1]
	var scale: Vector3 = datum[2]
	for tx in [0.0, -0.27, 0.27, -0.44, 0.44]:
		for tz in [0.0, 0.30, -0.30, 0.44]:
			for ty in [-0.49, 0.0]:
				var marker := center + scale * Vector3(tx, ty, tz)
				if not game.camera.is_position_in_frustum(marker): continue
				var tap: Vector2 = game.camera.unproject_position(marker)
				var hit: Dictionary = game.aim_hit(tap)
				if not game.reachable_hit(hit) or game.player.position.distance_to(hit.position) > limit: continue
				if hit.collider.get_parent().name == datum[0]: return tap
	return Vector2.INF
