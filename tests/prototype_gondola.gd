extends SceneTree
## Real 390×844 portrait touchscreen input through the standalone Alps scene.
## Run: godot --headless --fixed-fps 120 -s tests/prototype_gondola.gd

const COURSE_PATH := "res://prototypes/AlpineGondolas.tscn"
const MAIN := ["ValleyGrip", "PineLift", "SwitchbackLift", "HighRidgeLift", "SaddleLift"]
const MAIN_TAPE := [Vector2(70, 4), Vector2(80, 7), Vector2(90, 6), Vector2(84, 8), Vector2(85, 8)]

func _initialize(): call_deferred("run")

func tick_touch(at: Vector2, down: bool) -> void:
	var action := InputEventScreenTouch.new()
	action.position = at
	action.index = 0
	action.pressed = down
	root.push_input(action, true)

func tick_drag(at: Vector2) -> void:
	var action := InputEventScreenDrag.new()
	action.position = at
	action.index = 0
	root.push_input(action, true)

func aim(game: Node, anchor: Array) -> Vector2:
	var center: Vector3 = anchor[1]
	var size: Vector3 = anchor[2]
	for dx: float in [0.0, size.x * 0.37, -size.x * 0.37, size.x * 0.45, -size.x * 0.45]:
		for dz: float in [0.0, size.z * 0.35, -size.z * 0.35, size.z * 0.45]:
			var world := center + Vector3(dx, -size.y * 0.5, dz)
			if not game.camera.is_position_in_frustum(world): continue
			var tap: Vector2 = game.camera.unproject_position(world)
			var hit: Dictionary = game.aim_hit(tap)
			if game.reachable_hit(hit) and hit.collider.get_parent().name == anchor[0]:
				return tap
	return Vector2.INF

func replay(game: Node, variant: String) -> bool:
	game.restart()
	var start: Vector3 = game.player.position
	for n in 12: await physics_frame
	if not game.waiting_for_first_shot or not game.player.position.is_equal_approx(start):
		push_error("Alpine Gondolas did not wait for first press.")
		return false
	var targets := {}
	for anchor: Array in game.prototype_spec()["reach_targets"]:
		targets[anchor[0]] = anchor
	var tape := MAIN_TAPE.duplicate()
	var route := MAIN.duplicate()
	if variant == "early":
		tape[2].y -= 1.0
	elif variant == "cutback":
		route.append("RescueLift")
		tape[-1] = Vector2(79, 1)
		tape.append(Vector2(88, 8))
	var catches := 0
	var peak := -INF
	var launch := Vector3.INF
	var descent_speed := 0.0
	for tick in 1260:
		await physics_frame
		var p: Vector3 = game.player.position
		peak = maxf(peak, p.y)
		if game.roll_secured:
			print("Gondolas ", variant, ": ", snaps(game.race_seconds), " s, ", catches,
				" catches; peak ", snaps(peak), " m, detached ", snaps(launch.z - p.z),
				" m, descending ", snaps(descent_speed), " m/s")
			var won := catches == route.size() and peak > 37.0 and launch.is_finite() and descent_speed < -7.0
			if variant != "cutback":
				won = won and peak - p.y > 12.0 and launch.z - p.z > 52.0
			else:
				won = won and peak < 45.0 and launch.z - p.z > 12.0
			for n in 150:
				await physics_frame
				if game.mode == "end": break
			return won and game.mode == "end" and game.player.position.distance_to(game.touchdown_at) < 1.0
		descent_speed = game.player.velocity.y
		if game.mode == "end" or game.mode == "crash": break
		var next: Vector3 = game.goal
		if catches < route.size():
			next = targets[route[catches]][1]
		elif variant != "cutback":
			# Build an eastward tangent without pointing directly at the lodge:
			# the last 65 metres are coast, not a direct aim assist.
			next.x = 6.0
		if game.attached:
			var controls: Vector2 = tape[catches - 1]
			var steer := clampf((next.x - p.x) * 4.5 - game.player.velocity.x * 4.3, -70.0, 70.0)
			tick_drag(Vector2(game.touch_start + steer, game.touch_height + controls.x))
			if p.z < game.anchor.z - controls.y or game.shot_time > 3.4:
				if catches == route.size(): launch = p
				tick_touch(Vector2.ZERO, false)
		elif catches < route.size():
			var point := aim(game, targets[route[catches]])
			if not point.is_finite(): continue
			tick_touch(point, true)
			if game.attached and game.length_now <= 40.0:
				catches += 1
			else: tick_touch(Vector2.ZERO, false)
	push_error("Gondolas (%s) stopped after %d catches at %s (%s), max y %s." %
		[variant, catches, game.player.position, game.mode, peak])
	return false

func snaps(n: float) -> float:
	return snappedf(n, 0.01)

func run():
	if not preload("res://tests/course_prototype_fixture.gd").unlock_for_replay(self, "gondola"):
		quit(1)
		return
	root.size = Vector2i(390, 844)
	change_scene_to_file(COURSE_PATH)
	await scene_changed
	for n in 3: await physics_frame
	var game := current_scene
	game.learned = 2
	var gate: Vector3 = game.goal
	if game.MAX_ROPE_REACH != 40.0 or not game.crossed_free_swing_goal(gate + Vector3(0, 3, 6), gate - Vector3.UP * 0.5) \
			or game.crossed_free_swing_goal(gate - Vector3.UP, gate + Vector3.UP) \
			or game.crossed_free_swing_goal(gate + Vector3(10, 3, 3), gate + Vector3(10, -3, 0)):
		push_error("Alpine goal gate must catch a real descent into the marked lodge only.")
		quit(1)
		return
	for variant: String in ["nominal", "early", "cutback"]:
		if not await replay(game, variant):
			push_error("Alpine outcome, descent or final landing invalid: " + variant)
			quit(1)
			return
	game.restart()
	await physics_frame
	quit(0 if game.waiting_for_first_shot and game.player.position.is_equal_approx(game.spawn_point) else 1)
