extends SceneTree
## 390×844 portrait screen touches through ordinary physics, through Victory.

const COURSE := preload("res://prototypes/Clocktower.tscn")
const TAPE := [Vector2(75, 3), Vector2(65, 6), Vector2(70, 6), Vector2(65, 4)]

func _initialize():
	call_deferred("run")

func touch(point: Vector2, pressed: bool):
	var e := InputEventScreenTouch.new()
	e.index = 0
	e.position = point
	e.pressed = pressed
	root.push_input(e, true)

func drag(point: Vector2):
	var e := InputEventScreenDrag.new()
	e.index = 0
	e.position = point
	root.push_input(e, true)

func shot(game, target: MeshInstance3D) -> Vector2:
	var size: Vector3 = target.mesh.size
	for x in [0.0, -0.2, 0.2, -0.36, 0.36, -0.46, 0.46]:
		for z in [0.0, -0.20, 0.20, 0.43, -0.43]:
			var world := target.to_global(Vector3(x * size.x, -0.49 * size.y, z * size.z))
			if not game.camera.is_position_in_frustum(world): continue
			var pixel: Vector2 = game.camera.unproject_position(world)
			var hit: Dictionary = game.aim_hit(pixel)
			if game.reachable_hit(hit) and hit.collider.get_parent() == target:
				return pixel
	return Vector2.INF

func run():
	if not preload("res://tests/course_prototype_fixture.gd").unlock_for_replay(self, "clock"):
		quit(1)
		return
	root.size = Vector2i(390, 844)
	var game = COURSE.instantiate()
	root.add_child(game)
	current_scene = game
	for i in range(550):
		await physics_frame
		if game.mode == "ready": break
	if game.mode != "ready":
		push_error("Clocktower did not reach Start")
		quit(1)
		return
	game.button.pressed.emit()
	for i in range(10): await physics_frame
	if game.mode != "play" or not game.waiting_for_first_shot or game.player.position != game.spawn_point:
		push_error("Clocktower start must wait for input")
		quit(1)
		return
	var opts := OS.get_cmdline_user_args()
	var fixed := "--fixed" in opts
	var early := "--early" in opts
	var delayed := "--delayed" in opts
	var trace := "--trace" in opts
	var route: Array[MeshInstance3D] = [
		game.get_node("ClockEntryTruss"), game.get_node("ClockGallery"),
		game.get_node("ClockBailout") if fixed else game.bob,
		game.get_node("BellExit"),
	]
	var grips := 0
	var anchor_move := 0.0
	var bob_start := Vector3.INF
	var catch_window := 0
	var catch_window_at_grip := 0
	var min_bob_x := INF
	var max_bob_x := -INF
	for tick in range(1500):
		await physics_frame
		var p: Vector3 = game.player.position
		min_bob_x = minf(min_bob_x, game.bob.global_position.x)
		max_bob_x = maxf(max_bob_x, game.bob.global_position.x)
		if game.roll_secured:
			for i in range(150): await physics_frame
			var enough: bool = (fixed and game.moving_anchor == null) or (not fixed and catch_window_at_grip >= (18 if delayed else 4) and anchor_move >= 8.0)
			print("CLOCK WIN fixed=%s early=%s catches=%d time=%.2fs bob travel=%.2fm attached translation=%.2fm window ticks=%d roll entry=%s" % [fixed, early, grips, game.race_seconds, max_bob_x - min_bob_x, anchor_move, catch_window_at_grip, p])
			var okay: bool = max_bob_x-min_bob_x > 11 and game.menu.page == "Victory" and grips == 4 and enough
			game.restart()
			await physics_frame
			quit(0 if okay and game.waiting_for_first_shot and is_zero_approx(game.clock_pivot.rotation.z) else 1)
			return
		if game.mode in ["crash", "end"]: break
		var next: Vector3 = route[grips].global_position if grips < route.size() else game.goal
		if game.attached:
			if game.moving_anchor == game.clock_pivot:
				var expected: Vector3 = game.clock_pivot.to_global(game.anchor_local)
				if not game.anchor.is_equal_approx(expected):
					push_error("Anchor no longer follows local point on clock pivot")
					quit(1)
					return
				anchor_move = maxf(anchor_move, game.anchor.distance_to(bob_start))
			var swing: Vector2 = TAPE[grips - 1]
			# The later grab alters the arrival at the exit. Carry that last
			# swing one metre farther instead of scripting the same release.
			if delayed and grips == 4: swing = Vector2(70, 5)
			if early and grips == 2: swing.y -= 1.0
			var aim_x: float = lerpf(game.anchor.x, next.x, smoothstep(19.0, 0.0, p.z - game.anchor.z))
			var steer := clampf((aim_x - p.x) * 4.6 - game.player.velocity.x * 4.2, -70.0, 70.0)
			drag(Vector2(game.touch_start + steer, game.touch_height + swing.x))
			if p.z < game.anchor.z - swing.y or game.shot_time > 3.8:
				if trace: print("release ", grips, " ", p, " v=", game.player.velocity)
				touch(Vector2.ZERO, false)
		elif grips < route.size():
			var tap := shot(game, route[grips])
			if not tap.is_finite():
				if grips == 2: catch_window = 0
				continue
			if not fixed and grips == 2:
				catch_window += 1
				var desired := 18 if delayed else 4
				if catch_window < desired:
					continue
			touch(tap, true)
			if game.attached:
				grips += 1
				if grips == 3:
					if not fixed and game.moving_anchor != game.clock_pivot:
						push_error("Bob was not registered as a moving swing target")
						quit(1)
						return
					if fixed and game.moving_anchor != null:
						push_error("Fixed bailout unexpectedly attaches to a moving body")
						quit(1)
						return
					if not fixed:
						bob_start = game.anchor
						catch_window_at_grip = catch_window
				if trace: print("catch ", grips, " ", p, " distance=", game.length_now, " anchor=", game.anchor)
			else:
				touch(Vector2.ZERO, false)
	push_error("Clocktower fixed=%s ended at %s after %d catches (%s)" % [fixed, game.player.position, grips, game.mode])
	quit(1)
