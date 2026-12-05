extends SceneTree
## Replays screen touches through the portrait engine viewport; no teleporting
## or independent physics estimate. Use a throwaway XDG_DATA_HOME.

const COURSE := preload("res://prototypes/PortaPottyFestival.tscn")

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


# Evaluate a single swipe with the same camera-relative steering as the player.
# The line/gaps are real; the test never sets a player pose, velocity, or grip.
func flat(v: Vector3) -> Vector3:
	return Vector3(v.x, 0, v.z)

# Is any substantial part of the next structure in the clear through the
# portrait chase camera, regardless of whether the 40 m rope reaches yet?
func truss_visible(game, target: Array) -> bool:
	var size: Vector3 = target[2]
	for dx: float in [0.0, -0.24, 0.24]:
		var sample: Vector3 = target[1] + Vector3(dx * size.x, 0, 0)
		if not game.camera.is_position_in_frustum(sample): continue
		var mark: Vector2 = game.camera.unproject_position(sample) / root.get_visible_rect().size
		if mark.x < 0.05 or mark.x > 0.95 or mark.y < 0.06 or mark.y > 0.90: continue
		var line: Dictionary = game.surface_hit(game.camera.global_position, sample, 1 | game.START_STALL_LAYER | game.PLUNGE_SURFACE_LAYER)
		if not line.is_empty() and line.collider.get_parent().name == target[0]: return true
	return false

func run():
	if not preload("res://tests/course_prototype_fixture.gd").unlock_for_replay(self, "festival"):
		quit(1)
		return
	root.size = Vector2i(390, 844)
	var game = COURSE.instantiate()
	root.add_child(game)
	current_scene = game
	for i in range(620):
		await physics_frame
		if game.mode == "ready": break
	if game.mode != "ready" or game.title.text != "Porta-Potty Festival":
		push_error("Festival intro must reveal its own Start card")
		quit(1)
		return
	game.button.pressed.emit()
	var spec: Dictionary = game.prototype_spec()
	for g in range(spec.fixtures.size()):
		var fixture: Array = spec.fixtures[g]
		var center: Vector3 = fixture[0]
		var open: Vector3 = center + Vector3.RIGHT * spec.gate_openings[g] * (fixture[1].x / 2.0 + 1.5)
		var solid: Dictionary = game.surface_hit(center + Vector3.BACK * 3, center + Vector3.FORWARD * 3, 1)
		var passage: Dictionary = game.surface_hit(open + Vector3.BACK * 3, open + Vector3.FORWARD * 3, 1)
		if solid.is_empty() or not passage.is_empty():
			push_error("Missing opening in stage scrim %d" % g)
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
	var route: Array = spec.reach_targets.duplicate()
	if "--crowd-cut" in OS.get_cmdline_user_args():
		route.remove_at(5)  # Coast the inside of Sunset Bowl; no new mechanic.
	var delay_ticks := 8 if "--delayed" in OS.get_cmdline_user_args() else 0
	var delay_remaining := 0
	var visible_run := 0
	var long_preview := 0
	var minimum_preview := 1000
	var gate_crossings := 0
	var gate_margin := INF
	var grips := 0
	var westmost := INF
	var east_before_west := -INF
	var east_after_west := -INF
	var max_rope := 0.0
	var traveled := 0.0
	var prev: Vector3 = game.player.position
	var missed := 0
	for tick in range(3000):
		await physics_frame
		var p: Vector3 = game.player.position
		traveled += flat(prev).distance_to(flat(p))
		for gate_index in range(gate_crossings, spec.fixtures.size()):
			var center: Vector3 = spec.fixtures[gate_index][0]
			if not (prev.z >= center.z and p.z < center.z): continue
			var x_cross := lerpf(prev.x, p.x, inverse_lerp(prev.z, p.z, center.z))
			var side: float = spec.gate_openings[gate_index]
			var edge: float = center.x + side * spec.fixtures[gate_index][1].x * 0.5
			gate_margin = minf(gate_margin, (x_cross - edge) * side)
			gate_crossings += 1
		prev = p
		if p.z > -195: east_before_west = maxf(east_before_west, p.x)
		if p.z < -195 and p.z > -332: westmost = minf(westmost, p.x)
		if p.z < -350: east_after_west = maxf(east_after_west, p.x)
		if game.roll_secured:
			print("FEST WIN: %d catches, %.2fs, %.1fm traveled, widest rope %.2f; east %.2f > west %.2f > east %.2f" % [grips, game.race_seconds, traveled, max_rope, east_before_west, westmost, east_after_west])
			print("FEST GATES: ", gate_crossings, " cleared, minimum side clearance %.2fm; shortest unobstructed preview %.2fs" % [gate_margin, minimum_preview / float(Engine.physics_ticks_per_second)])
			for i in range(150): await physics_frame
			var result: bool = grips == route.size() and east_before_west > 50 and westmost < -35 and east_after_west > 35 and traveled > 440 and max_rope <= 40.0 and game.menu.page == "Victory"
			result = result and gate_crossings == 3 and gate_margin > 2.0 and minimum_preview >= 12
			game.restart()
			await physics_frame
			var restart_ok: bool = game.mode == "play" and game.waiting_for_first_shot and game.player.position == game.spawn_point and find_tap(game, route[0]).is_finite()
			if not result or not restart_ok: push_error("Festival must win beyond both headlands and cleanly restart")
			quit(0 if result and restart_ok else 1)
			return
		if game.mode in ["crash", "end"]: break
		if grips > 0 and grips < route.size():
			visible_run = visible_run + 1 if truss_visible(game, route[grips]) else 0
			long_preview = maxi(long_preview, visible_run)
		if game.attached:
			var i := grips - 1
			var at := flat(route[i][1])
			var next := flat(route[grips][1] if grips < route.size() else game.goal)
			var last := flat(route[i-1][1] if i else game.spawn_point)
			var incoming := last.direction_to(at)
			var outgoing := at.direction_to(next)
			# Follow a soft tangent into each bend rather than forcing the seat
			# to turn perpendicular at the face of a truss.
			var along := (flat(p) - at).dot(incoming)
			var aim := at + outgoing * maxf(4.0, along + 15.0)
			var direction := flat(p).direction_to(aim)
			var right: Vector3 = game.steering_right()
			var steer := clampf((direction * maxf(12.0, flat(game.player.velocity).length()) - flat(game.player.velocity)).dot(right) * 6.0, -70.0, 70.0)
			var reel := 75.0 if i == 0 else 62.0
			send_drag(Vector2(game.touch_start + steer, game.touch_height + reel))
			var overshoot := 5.2 - (1.2 if early and i in [4, 10, 13] else 0.0)
			var passed := (flat(p) - flat(game.anchor)).dot(incoming.lerp(outgoing, 0.5).normalized()) >= overshoot
			# For the raised stage, release on the upswing if approaching low.
			# Fixed releases on a downstroke are allowed to miss the stage.
			if grips == route.size():
				passed = passed and ((p.y >= game.goal.y + 2.0 and game.player.velocity.y >= -1.0) or game.player.velocity.y > 8.0)
			if passed or game.shot_time > 3.8:
				delay_remaining = delay_ticks if grips in [4, 6, 10, 13] else 0
				if trace: print("release ", grips, " ", p, " v=", game.player.velocity)
				send_touch(Vector2.ZERO, false)
				missed = 0
		elif grips < route.size():
			if delay_remaining > 0:
				delay_remaining -= 1
				continue
			var tap := find_tap(game, route[grips])
			if not tap.is_finite():
				missed += 1
				if trace and missed % 20 == 0: print("seeking ", grips + 1, " at=", p, " dist=", p.distance_to(route[grips][1]), " vel=", game.player.velocity)
				continue
			send_touch(tap, true)
			if game.attached:
				if grips > 0: minimum_preview = mini(minimum_preview, long_preview)
				visible_run = 0
				long_preview = 0
				grips += 1
				max_rope = maxf(max_rope, game.length_now)
				if trace: print("catch ", grips, " ", p, " len=", game.length_now, " anchor=", game.anchor)
			else:
				send_touch(Vector2.ZERO, false)
	push_error("Festival ended at %s v=%s after %d catches (%s)" % [game.player.position, game.player.velocity, grips, game.mode])
	quit(1)
