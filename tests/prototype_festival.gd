extends SceneTree
## Replays screen touches through the portrait engine viewport; no teleporting
## or independent physics estimate. Use a throwaway XDG_DATA_HOME.

const COURSE := preload("res://prototypes/PortaPottyFestival.tscn")
const TAPE := [Vector2(75, 3), Vector2(65, 6), Vector2(60, 6), Vector2(60, 5), Vector2(60, 6), Vector2(76, 9)]

func _initialize():
	call_deferred("run")

func send_touch(point: Vector2, pressed: bool):
	var touch := InputEventScreenTouch.new()
	touch.index = 0
	touch.position = point
	touch.pressed = pressed
	root.push_input(touch, true)

func send_drag(point: Vector2):
	var drag := InputEventScreenDrag.new()
	drag.index = 0
	drag.position = point
	root.push_input(drag, true)

func find_tap(game, target: Array) -> Vector2:
	var mid: Vector3 = target[1]
	var size: Vector3 = target[2]
	for dx in [0.0, -0.2, 0.2, -0.35, 0.35, -0.47, 0.47]:
		for dz in [0.0, -0.2, 0.2, 0.425]:
			var world := mid + Vector3(dx * size.x, -size.y * 0.49, dz * size.z)
			if not game.camera.is_position_in_frustum(world): continue
			var tap: Vector2 = game.camera.unproject_position(world)
			var hit: Dictionary = game.aim_hit(tap)
			if game.reachable_hit(hit) and hit.collider.get_parent().name == target[0]:
				return tap
	return Vector2.INF

func run():
	if not preload("res://tests/course_prototype_fixture.gd").unlock_for_replay(self, "festival"):
		quit(1)
		return
	root.size = Vector2i(390, 844)
	var game = COURSE.instantiate()
	root.add_child(game)
	current_scene = game
	for i in range(560):
		await physics_frame
		if game.mode == "ready": break
	if game.mode != "ready" or game.title.text != "Porta-Potty Festival":
		push_error("Festival intro must reveal its own Start card")
		quit(1)
		return
	game.button.pressed.emit()
	var gate_checks := [
		[Vector3(-7, 9, -44), Vector3(6, 9, -44)],
		[Vector3(7, 2, -124), Vector3(-10, 2, -124)],
		[Vector3(-5, 1, -166), Vector3(5, 1, -166)],
	]
	for pair: Array in gate_checks:
		var blocked: Dictionary = game.surface_hit(pair[0] + Vector3.BACK * 3.0, pair[0] + Vector3.FORWARD * 3.0, 1)
		var open: Dictionary = game.surface_hit(pair[1] + Vector3.BACK * 3.0, pair[1] + Vector3.FORWARD * 3.0, 1)
		if blocked.is_empty() or not open.is_empty():
			push_error("Festival chicane must block one side and expose the other")
			quit(1)
			return
	if game.crossed_free_swing_goal(game.goal + Vector3(0, -4.4, 3), game.goal + Vector3(0, -4.4, -3)):
		push_error("Passing underneath the Festival stage must not capture the roll")
		quit(1)
		return
	for i in range(10): await physics_frame
	if game.mode != "play" or not game.waiting_for_first_shot or game.player.position != game.spawn_point:
		push_error("Festival start must wait for the first grab")
		quit(1)
		return
	var trace := "--trace" in OS.get_cmdline_user_args()
	var early := "--early" in OS.get_cmdline_user_args()
	var route: Array = game.prototype_spec().reach_targets
	var grips := 0
	var westmost := INF
	var east_before_west := -INF
	var east_after_west := -INF
	for tick in range(1500):
		await physics_frame
		var p: Vector3 = game.player.position
		if p.z < -25.0 and p.z > -77.0: east_before_west = maxf(east_before_west, p.x)
		if p.z < -91.0 and p.z > -142.0: westmost = minf(westmost, p.x)
		if p.z < -151.0: east_after_west = maxf(east_after_west, p.x)
		if game.roll_secured:
			print("FEST WIN: %d catches, %.2fs; east %.2f > west %.2f > east %.2f; roll entry %s" % [grips, game.race_seconds, east_before_west, westmost, east_after_west, p])
			for i in range(150): await physics_frame
			var result: bool = grips == route.size() and east_before_west > 2.5 and westmost < -5.0 and east_after_west > 4.0 and game.menu.page == "Victory"
			game.restart()
			await physics_frame
			var restart_ok: bool = game.mode == "play" and game.waiting_for_first_shot and game.player.position == game.spawn_point and find_tap(game, route[0]).is_finite()
			if not result or not restart_ok: push_error("Festival must win through all three bends and cleanly restart")
			quit(0 if result and restart_ok else 1)
			return
		if game.mode in ["crash", "end"]: break
		var next: Vector3 = route[grips][1] if grips < route.size() else game.goal
		if game.attached:
			var current: Vector2 = TAPE[grips - 1]
			if early and grips == 3: current.y -= 1.0
			var blend := smoothstep(19.0, 0.0, p.z - game.anchor.z)
			var aim_x: float = next.x if grips in [3, 4] or grips == route.size() else lerpf(game.anchor.x, next.x, blend)
			var steer := clampf((aim_x - p.x) * 4.6 - game.player.velocity.x * 4.2, -70.0, 70.0)
			send_drag(Vector2(game.touch_start + steer, game.touch_height + current.x))
			if p.z < game.anchor.z - current.y or game.shot_time > 3.8:
				if trace: print("release ", grips, " ", p, " v=", game.player.velocity)
				send_touch(Vector2.ZERO, false)
		elif grips < route.size():
			var tap := find_tap(game, route[grips])
			if not tap.is_finite(): continue
			send_touch(tap, true)
			if game.attached:
				grips += 1
				if trace: print("catch ", grips, " ", p, " len=", game.length_now, " anchor=", game.anchor)
			else:
				send_touch(Vector2.ZERO, false)
	push_error("Festival ended at %s after %d catches (%s)" % [game.player.position, grips, game.mode])
	quit(1)
