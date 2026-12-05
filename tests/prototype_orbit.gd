extends SceneTree

## Actual 390×844 portrait tap/drag/release run; no synthetic pose or velocity
## is used to verify the gap. Run again with --early for a release variation.
const SCENE := "res://prototypes/OrbitalRestroom.tscn"
const GAP_FROM := 2
const GAP_TO := 3

var issues: Array[String] = []

func _initialize():
	call_deferred("run")

func require(ok: bool, issue: String):
	if not ok: issues.append(issue)

func run():
	if not preload("res://tests/course_prototype_fixture.gd").unlock_for_replay(self, "orbit"):
		quit(1)
		return
	root.size = Vector2i(390, 844)
	if change_scene_to_file(SCENE) != OK:
		push_error("Orbital Restroom scene could not open")
		quit(1)
		return
	await scene_changed
	await physics_frame
	var game = current_scene
	var route: Array = game.TARGETS
	var reels := [63.0, 60.0, 60.0, 57.0, 55.0, 50.0]
	var releases := [4.0, 8.0, 5.5, 5.0, 4.0, 7.0]
	var early := "--early" in OS.get_cmdline_user_args()
	if early: releases[GAP_FROM] -= 1.0
	require(game.mode == "pullback", "direct-scene entry did not start the course intro")
	for tick in 670:
		if game.mode == "ready": break
		await physics_frame
	require(game.mode == "ready" and game.title.text == "Orbital Restroom", "intro did not reach the right Start card")
	var start: Vector2 = game.button.get_global_rect().get_center()
	touch(start, true)
	await process_frame
	touch(start, false)
	await physics_frame
	require(game.mode == "play", "portrait touch on Start did not begin play")
	var empty_bay: Dictionary = game.surface_hit(Vector3(0, 46, -124), Vector3(0, -42, -124), 1)
	require(empty_bay.is_empty(), "open bay gained an imaginary grip or floor")
	var initial: Vector3 = game.player.position
	await physics_frame
	require(game.player.position == initial and game.player.velocity.is_zero_approx(), "spawn moved before first tap")
	var gap_tick := -1
	var gap_start := Vector3.INF
	var gap_verified := false
	var catches := 0
	var grace := 0
	var trace := "--trace" in OS.get_cmdline_user_args()
	for tick in 2400:
		await physics_frame
		if game.roll_secured: break
		if game.mode != "play": break
		var pos: Vector3 = game.player.position
		var velocity: Vector3 = game.player.velocity
		var target: Vector3 = route[catches][1] if catches < route.size() else game.goal
		if game.attached:
			var index := catches - 1
			if index < 0: continue
			var relative_steer: Vector3 = game.steering_right()
			var aim := clampf(((target.x - pos.x) * 2.1 - velocity.x * 5.0) * relative_steer.x, -65.0, 65.0)
			drag(Vector2(game.touch_start + aim, game.touch_height + reels[index]))
			if pos.z < float(route[index][1].z) - releases[index] or game.shot_time > 3.7:
				if index == GAP_FROM:
					gap_tick = tick
					gap_start = pos
					require(velocity.y > 2.0 and -velocity.z > 16.0, "bay departure did not preserve rising forward momentum")
					require(pos.z > -106.5 if early else pos.z < -106.5, "did not exercise the intended earlier or later release")
				if trace: print("Release ", route[index][0], " p=", pos, " v=", velocity)
				touch(Vector2.ZERO, false)
		elif catches < route.size():
			var limit := 38.0 if catches == GAP_TO else 40.0
			var tap := find_tap(game, route[catches], limit)
			if not tap.is_finite(): continue
			touch(tap, true)
			if not game.attached:
				grace += 1
				touch(Vector2.ZERO, false)
				continue
			var length: float = game.anchor.distance_to(pos)
			if trace: print("Catch ", route[catches][0], " p=", pos, " v=", velocity, " rope=", length)
			if catches == GAP_TO:
				var coast := float(tick - gap_tick) / 60
				var forward := gap_start.z - pos.z
				require(gap_tick >= 0 and coast >= 0.35 and forward >= 10.0, "exterior transfer lacks a proper detached coast")
				require(length < 38.1 and -velocity.z > 12.0, "exterior recatch lacks reserve rope/forward speed")
				gap_verified = true
				print("Orbital coast %.2fs, %.2fm forward, %.2fm recatch" % [coast, forward, length])
			catches += 1
	require(game.roll_secured, "playtest failed after %d catches (rejected %d), %s at %s" % [catches, grace, game.mode, game.player.position])
	require(gap_verified, "did not verify the exterior transfer")
	require(catches == route.size(), "finished without playing the authored beats")
	if game.roll_secured:
		print("Orbital %s WIN %.2fs, %d catches" % ["early" if early else "standard", game.race_seconds, catches])
		for tick in 160:
			await physics_frame
			if game.mode == "end": break
		require(game.mode == "end", "victory screen did not appear")
		game.restart()
		require(game.mode == "play" and game.player.position.is_equal_approx(initial) and not game.attached and not game.roll_secured, "retry did not restore initial state")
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
