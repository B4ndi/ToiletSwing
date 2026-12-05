extends SceneTree

## Actual 390×844 portrait tap/drag/release run; no synthetic pose or velocity
## is used to verify the gap. Repeat with --early or --late for other release windows.
const SCENE := "res://prototypes/OrbitalRestroom.tscn"
const GAP_FROM := 6
const GAP_TO := 7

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
	remove_meta("launch_selected_level")
	if change_scene_to_file("res://GiantBathroom.tscn") != OK:
		push_error("Levels could not open")
		quit(1)
		return
	await scene_changed
	for frame in 4: await process_frame
	var menu = current_scene.menu
	var entry := menu.find_child("orbitCourseButton", true, false) as Button
	if entry == null or entry.disabled:
		push_error("Predecessor clear did not unlock Orbital")
		quit(1)
		return
	menu.scroller.ensure_control_visible(entry)
	for frame in 4: await process_frame
	var center := entry.get_global_rect().get_center()
	require(menu.scroller.get_global_rect().has_point(center), "Orbital menu button outside viewport")
	touch(center, true)
	touch(center, false)
	await scene_changed
	await physics_frame
	var game = current_scene
	require(game.scene_file_path == SCENE, "Orbital menu button launched wrong scene")
	var route: Array = game.TARGETS
	# Down-drag to reel in while low; ease the drag while rising. Offsets below
	# are measured along each incoming segment, never along the old world-Z axis.
	var releases := [4.0, 4.0, 4.0, 5.0, 6.0, 6.0, 5.0, 5.0, 5.0, 6.0, 6.0, -8.0, 6.0, 6.0, -2.0]
	var variant := "normal"
	if "--early" in OS.get_cmdline_user_args():
		variant = "early"
		releases[GAP_FROM] = 4.5
	elif "--late" in OS.get_cmdline_user_args():
		variant = "late"
		releases[GAP_FROM] = 6.0
	require(game.mode == "pullback", "menu entry did not start the course intro")
	require(game.route_length >= 640 and game.route_length >= game.spawn_point.distance_to(game.goal) * 1.2,
		"station rim no longer winds around the station")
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
	var middle: Vector3 = (Vector3(route[GAP_FROM][1]) + Vector3(route[GAP_TO][1])) * 0.5
	var empty_bay: Dictionary = game.surface_hit(middle + Vector3.UP * 30, middle - Vector3.UP * 70, 1 | game.PLUNGE_SURFACE_LAYER)
	require(empty_bay.is_empty(), "open bay gained an imaginary grip or floor")
	var initial: Vector3 = game.player.position
	await physics_frame
	require(game.player.position == initial and game.player.velocity.is_zero_approx(), "spawn moved before first tap")
	var gap_visible_frames := 0
	var gap_total_frames := 0
	var gap_tick := -1
	var gap_start := Vector3.INF
	var gap_verified := false
	var catches := 0
	var min_x := 0.0
	var max_x := 0.0
	var grace := 0
	var trace := "--trace" in OS.get_cmdline_user_args()
	for tick in 2400:
		await physics_frame
		if game.roll_secured: break
		if game.mode != "play": break
		var pos: Vector3 = game.player.position
		min_x = minf(min_x,pos.x)
		max_x = maxf(max_x,pos.x)
		var velocity: Vector3 = game.player.velocity
		var target: Vector3 = route[catches][1] if catches < route.size() else game.goal
		if game.attached:
			var index := catches - 1
			if index < 0: continue
			var relative_steer: Vector3 = game.steering_right()
			var steer_to := Vector3(target.x - pos.x, 0, target.z - pos.z).normalized()
			var desired_velocity := steer_to * maxf(15.0, Vector2(velocity.x, velocity.z).length())
			var aim := clampf((desired_velocity - velocity).dot(relative_steer) * 5.8, -65.0, 65.0)
			var reel_amount := 63.0
			if index > 0:
				reel_amount = clampf(((game.anchor.y - 16.0) - pos.y) * 1.5 - velocity.y * 1.8 + 45.0, -35.0, 84.0)
			drag(Vector2(game.touch_start + aim, game.touch_height + reel_amount))
			var incoming := Vector3(route[index][1]) - (Vector3(route[index - 1][1]) if index > 0 else initial)
			incoming.y = 0.0
			var projected := (pos - Vector3(route[index][1])).dot(incoming.normalized())
			if index == GAP_FROM:
				gap_total_frames += 1
				var visible: bool = game.camera.is_position_in_frustum(target)
				if visible:
					var view: Rect2 = game.get_viewport().get_visible_rect()
					var coord: Vector2 = game.camera.unproject_position(target) / view.size
					visible = coord.x > 0.04 and coord.x < 0.96 and coord.y > 0.10 and coord.y < 0.90
				var hit: Dictionary = game.surface_hit(game.camera.position, target, 1 | game.PLUNGE_SURFACE_LAYER)
				if visible and not hit.is_empty() and hit.collider.get_parent().name == route[GAP_TO][0]:
					gap_visible_frames += 1
				else:
					gap_visible_frames = 0
			var offset: float = releases[index]
			# If this swing bottoms out below the spar, carry into the upswing.
			if index == 11 and pos.y < 6.0 and velocity.y < 9.35:
				offset = maxf(offset, -2.0)
			if projected > offset or game.shot_time > 3.7:
				if index == GAP_FROM:
					gap_tick = tick
					gap_start = pos
					require(velocity.y > 2.0 and Vector2(velocity.x,velocity.z).length() > 16.0, "bay departure did not preserve rising forward momentum")
					print("Gap release projection=%.2f; clear preview %d frames from %d" % [projected,gap_visible_frames,gap_total_frames])
					require(gap_visible_frames >= 30, "solar landing was not visible before release")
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
				var forward := Vector2(gap_start.x - pos.x, gap_start.z - pos.z).length()
				require(gap_tick >= 0 and coast >= 0.35 and forward >= 10.0, "exterior transfer lacks a proper detached coast")
				require(length < 38.1 and Vector2(velocity.x,velocity.z).length() > 12.0, "exterior recatch lacks reserve rope/forward speed")
				gap_verified = true
				print("Orbital coast %.2fs, %.2fm forward, %.2fm recatch" % [coast, forward, length])
			catches += 1
	require(game.roll_secured, "playtest failed after %d catches (rejected %d), %s at %s" % [catches, grace, game.mode, game.player.position])
	require(gap_verified, "did not verify the exterior transfer")
	require(min_x < -73 and max_x > 60, "tour did not play opposite faces of the station")
	require(catches == route.size(), "finished without playing the authored beats")
	if game.roll_secured:
		print("Orbital %s WIN %.2fs, %d catches" % [variant, game.race_seconds, catches])
		for tick in 160:
			await physics_frame
			if game.mode == "end": break
		require(game.mode == "end", "victory screen did not appear")
		require(game.race_seconds >= 24.0, "route duration collapsed back to short prototype")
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
