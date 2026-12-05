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

func wheel_in_view(game) -> bool:
	for i in game.wheel_carriers.size():
		var car: Node3D = game.wheel_carriers[i]
		if car.position.y >= game.WHEEL_HUB.y + 3.0 and truss_visible(game, ["SunwheelRoof%d" % i, car.position, game.CAR_SIZE]): return true
	return false

# Try a nearby gap, clear even of the standard assist radius. A real screen
# press in that gap must miss; it must not snap the rider onto the wheel.
func near_wheel_miss(game, roof_tap: Vector2) -> Vector2:
	var viewport := root.get_visible_rect()
	var assist := viewport.size.x * 0.025
	for amount in [36, 48, 60, 72]:
		for direction in [Vector2.UP, Vector2.RIGHT, Vector2.LEFT, Vector2.DOWN, Vector2(1,-1).normalized()]:
			var at: Vector2 = roof_tap + direction * amount
			if not viewport.grow(-21).has_point(at): continue
			var hit: Dictionary = game.aim_hit(at)
			if game.reachable_hit(hit) or not game.lower_surface_catch(hit, at).is_empty(): continue
			var blocked := false
			for ring in [1, 2]:
				for spoke in 8:
					var sample: Vector2 = at + Vector2.RIGHT.rotated(spoke * TAU / 8) * assist * ring
					if viewport.has_point(sample) and game.reachable_hit(game.aim_hit(sample)): blocked = true
			if not blocked: return at
	return Vector2.INF

func best_wheel_target(game) -> Array:
	var best: Array = []
	var weight := -INF
	for i in game.wheel_carriers.size():
		var mount: Node3D = game.wheel_carriers[i]
		var target := ["SunwheelRoof%d" % i, mount.global_position, game.CAR_SIZE]
		if mount.position.y < game.WHEEL_HUB.y + 3.0: continue
		var touch := find_tap(game, target)
		if not touch.is_finite(): continue
		var score: float = -absf(mount.position.z - (game.WHEEL_HUB.z + 9.0)) + mount.position.y * 0.2
		if score > weight:
			weight = score
			best = [target, touch, mount]
	return best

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
	var wheel_line := "--wheel" in OS.get_cmdline_user_args()
	var miss_requested := wheel_line and "--near-miss" in OS.get_cmdline_user_args()
	var missed_wheel := false
	var wheel_grips := 0
	var car_at_rest: Vector3 = game.wheel_carriers[0].position
	var route: Array = spec.reach_targets.duplicate()
	var wheel_index := 4
	var carrier: Node3D
	var first_anchor := Vector3.ZERO
	var max_anchor_move := 0.0
	var wheel_engaged := false
	var wheel_ticks := 0
	if wheel_line:
		route.remove_at(5)
		route[wheel_index] = ["SunwheelWaiting", game.WHEEL_HUB + Vector3(0, 10, 10), game.CAR_SIZE]
	if not wheel_line and "--crowd-cut" in OS.get_cmdline_user_args():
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
		if wheel_line and is_instance_valid(carrier) and game.attached and game.moving_anchor == carrier:
			route[wheel_index] = ["SunwheelRoof%d" % game.wheel_carriers.find(carrier), carrier.global_position, game.CAR_SIZE]
			max_anchor_move = maxf(max_anchor_move, game.anchor.distance_to(first_anchor))
			wheel_ticks += 1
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
			if wheel_line:
				print("FEST WHEEL: carried %.2fm for %.2fs; moving grabs %d; intentional near miss %s" % [max_anchor_move, wheel_ticks / 60.0, wheel_grips, missed_wheel])
				result = result and wheel_engaged and wheel_grips == 1 and max_anchor_move > 18.0 and wheel_ticks >= 60
				result = result and (not miss_requested or missed_wheel)
			else:
				result = result and wheel_grips == 0
			game.restart()
			await physics_frame
			var restart_ok: bool = game.mode == "play" and game.waiting_for_first_shot and game.player.position == game.spawn_point and find_tap(game, route[0]).is_finite()
			restart_ok = restart_ok and not game.attached and game.moving_anchor == null and is_zero_approx(game.wheel_time) and game.wheel_carriers[0].position.is_equal_approx(car_at_rest)
			if not result or not restart_ok: push_error("Festival must win beyond both headlands and cleanly restart")
			quit(0 if result and restart_ok else 1)
			return
		if game.mode in ["crash", "end"]: break
		if grips > 0 and grips < route.size():
			var visible := wheel_in_view(game) if wheel_line and grips == wheel_index else truss_visible(game, route[grips])
			visible_run = visible_run + 1 if visible else 0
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
				if wheel_line:
					# This ride can send us to the last truss on a much lower arc.
					# Wait to actually climb towards the raised stage on that run.
					passed = passed and p.y > game.goal.y - 8.0
			if wheel_line and i == wheel_index:
				# The late/rejoin read is easier after crossing the upper arc; a
				# slightly different release also clears without changing physics.
				passed = p.z < (-150.0 if early else -151.0)
			if passed or game.shot_time > 3.8:
				delay_remaining = delay_ticks if grips in [4, 6, 10, 13] else 0
				if trace: print("release ", grips, " ", p, " v=", game.player.velocity)
				send_touch(Vector2.ZERO, false)
				missed = 0
		elif grips < route.size():
			if delay_remaining > 0:
				delay_remaining -= 1
				continue
			var tap := Vector2.INF
			if wheel_line and grips == wheel_index:
				var available := best_wheel_target(game)
				if not available.is_empty():
					route[wheel_index] = available[0]
					tap = available[1]
					carrier = available[2]
			else:
				tap = find_tap(game, route[grips])
			if not tap.is_finite():
				missed += 1
				if trace and missed % 20 == 0: print("seeking ", grips + 1, " at=", p, " dist=", p.distance_to(route[grips][1]), " vel=", game.player.velocity)
				continue
			if miss_requested and not missed_wheel and grips == wheel_index:
				var gap := near_wheel_miss(game, tap)
				var before: int = game.missed_shots
				if not gap.is_finite():
					push_error("Wheel approach needs a nearby clear spot to test a miss")
					quit(1)
					return
				send_touch(gap, true)
				missed_wheel = not game.attached and before + 1 == game.missed_shots
				send_touch(Vector2.ZERO, false)
				if not missed_wheel:
					push_error("A near miss pulled Shitter into the ride")
					quit(1)
					return
				continue
			send_touch(tap, true)
			if game.attached:
				if game.moving_anchor and game.wheel_carriers.has(game.moving_anchor): wheel_grips += 1
				if wheel_line and grips == wheel_index:
					wheel_engaged = game.moving_anchor == carrier
					first_anchor = game.anchor
				if grips > 0:
					minimum_preview = mini(minimum_preview, long_preview)
					if trace: print("preview ", grips," ", long_preview)
				visible_run = 0
				long_preview = 0
				grips += 1
				max_rope = maxf(max_rope, game.length_now)
				if trace: print("catch ", grips, " ", p, " len=", game.length_now, " anchor=", game.anchor)
			else:
				send_touch(Vector2.ZERO, false)
	push_error("Festival ended at %s v=%s after %d catches (%s)" % [game.player.position, game.player.velocity, grips, game.mode])
	quit(1)
