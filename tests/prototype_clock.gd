extends SceneTree
## 390×844 portrait screen touches through ordinary physics, through Victory.

const TAPE := [Vector2(75, 3), Vector2(65, 6), Vector2(70, 6), Vector2(65, 3), Vector2(64, 3), Vector2(64, 2), Vector2(64, 3), Vector2(65, 3), Vector2(66, 2), Vector2(67, 2), Vector2(66, 3), Vector2(66, 2), Vector2(65, 2), Vector2(88, 9)]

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

func projected_grip(game, target: MeshInstance3D) -> Vector2:
	# Scan the projected solid shape; the center can be offscreen while a
	# meaningful part of the slab remains in view. Reach is not required yet.
	var size: Vector3 = target.mesh.size
	var crop := Rect2(Vector2(14, 93), Vector2(362, 662))
	for x in [0.0, -.35, .35]:
		for y in [-.49, 0.0]:
			for z in [0.0, .35, -.35]:
				var world := target.to_global(Vector3(size.x*x,size.y*y,size.z*z))
				if not game.camera.is_position_in_frustum(world): continue
				var pixel: Vector2 = game.camera.unproject_position(world)
				if not crop.has_point(pixel): continue
				var hit: Dictionary = game.aim_hit(pixel)
				if not hit.is_empty() and hit.collider.get_parent() == target:
					return pixel
	return Vector2.INF

# A human can release sooner when arriving high. Sweep nearby free-flight
# positions to locate that window with regular 390×844 input, never moving
# the character or injecting a velocity.
func viable_final_release(game) -> bool:
	var p: Vector3 = game.player.position
	var v: Vector3 = game.player.velocity
	for step in range(2, 61):
		var seconds := step / 60.0
		var arc := p + v * seconds + Vector3.DOWN * (7.25 * seconds * (seconds + 1.0/60.0))
		if arc.y >= game.goal.y - 3.0 and arc.distance_to(game.goal) < 5.8:
			return true
	return false

func run():
	if not preload("res://tests/course_prototype_fixture.gd").unlock_for_replay(self, "clock"):
		quit(1)
		return
	root.size = Vector2i(390, 844)
	# Enter from the actual iPhone-format Levels screen. The generated
	# predecessor clear unlocks Clocktower, but never launches it for us.
	remove_meta("launch_selected_level")
	change_scene_to_file("res://GiantBathroom.tscn")
	await scene_changed
	for frame in range(3): await process_frame
	var select := current_scene.menu.find_child("clockCourseButton", true, false) as Button
	if select == null or select.disabled:
		push_error("Clocktower was not selectable after clearing Laundromat")
		quit(1)
		return
	current_scene.menu.scroller.ensure_control_visible(select)
	for frame in range(4): await process_frame
	var select_at := select.get_global_rect().get_center()
	touch(select_at, true)
	touch(select_at, false)
	for frame in range(20):
		await process_frame
		if current_scene != null and current_scene.scene_file_path == "res://prototypes/Clocktower.tscn": break
	var game = current_scene
	if game == null or game.scene_file_path != "res://prototypes/Clocktower.tscn":
		push_error("Portrait Levels touch did not open the Clocktower")
		quit(1)
		return
	for i in range(550):
		await physics_frame
		if game.mode == "ready": break
	if game.mode != "ready":
		push_error("Clocktower did not reach Start")
		quit(1)
		return
	var start_at: Vector2 = game.button.get_global_rect().get_center()
	touch(start_at, true)
	touch(start_at, false)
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
	var scan := "--visibility" in opts
	var first_seen := {}
	var visible_streaks := {}
	var last_projected := {}
	var corner_readable := false
	var late_exit := "--late-exit" in opts
	var late_corner := "--late-corner" in opts
	var final_prompt_ticks := 0
	var corner_ticks := 0
	var drum: Dictionary = game.surface_hit(Vector3(99, 10, -193), Vector3(0, 10, -193), 1)
	if drum.is_empty() or drum.collider.get_parent().name != "SolidClockDrum":
		push_error("The solid clock drum must block a straight flight between its faces.")
		quit(1)
		return
	var route: Array[MeshInstance3D] = [
		game.get_node("ClockEntryTruss"), game.get_node("ClockGallery"),
		game.get_node("ClockBailout") if fixed else game.bob,
		game.get_node("BellExit"),
	]
	for i in range(4, game.TARGETS.size()):
		route.append(game.get_node(game.TARGETS[i][0]))
	var grips := 0
	var max_x := 0.0
	var min_z := 0.0
	var player_path := 0.0
	var last_p: Vector3 = game.spawn_point
	var anchor_move := 0.0
	var bob_start := Vector3.INF
	var catch_window := 0
	var catch_window_at_grip := 0
	var min_bob_x := INF
	var max_bob_x := -INF
	for tick in range(1500):
		await physics_frame
		var p: Vector3 = game.player.position
		max_x = maxf(max_x, p.x)
		min_z = minf(min_z, p.z)
		player_path += Vector2(p.x-last_p.x, p.z-last_p.z).length()
		last_p = p
		min_bob_x = minf(min_bob_x, game.bob.global_position.x)
		max_bob_x = maxf(max_bob_x, game.bob.global_position.x)
		if game.roll_secured:
			for i in range(150): await physics_frame
			var enough: bool = (fixed and game.moving_anchor == null) or (not fixed and catch_window_at_grip >= (18 if delayed else 4) and anchor_move >= 8.0)
			print("CLOCK WIN fixed=%s early=%s catches=%d time=%.2fs bob travel=%.2fm attached translation=%.2fm window ticks=%d roll entry=%s" % [fixed, early, grips, game.race_seconds, max_bob_x - min_bob_x, anchor_move, catch_window_at_grip, p])
			print("CLOCK ROUTE card=%.0fm traveled=%.2fm xmax=%.2f zmin=%.2f turnaround=%.2f" % [game.route_length, player_path, max_x, min_z, p.z-min_z])
			var okay: bool = max_bob_x-min_bob_x > 11 and game.menu.page == "Victory" and grips == route.size() and enough and max_x > 77 and min_z < -219 and p.z-min_z > 12 and player_path > 280 and corner_readable
			if not corner_readable: push_error("Clocktower east turn did not show the next two grips before release.")
			game.restart()
			await physics_frame
			quit(0 if okay and game.waiting_for_first_shot and is_zero_approx(game.clock_pivot.rotation.z) else 1)
			return
		if game.mode in ["crash", "end"]: break
		var next: Vector3 = route[grips].global_position if grips < route.size() else game.goal
		if game.attached:
			if grips == 9 or (scan and grips in [8, 10, 11]):
				for i in range(grips, mini(grips+2, route.size())):
					var target := route[i]
					var projected := projected_grip(game, target)
					last_projected[i] = projected
					if projected.is_finite():
						if not first_seen.has(i): first_seen[i] = game.shot_time
						visible_streaks[i] = (visible_streaks.get(i, 0) as int) + 1
					else:
						visible_streaks[i] = 0
			if game.moving_anchor == game.clock_pivot:
				var expected: Vector3 = game.clock_pivot.to_global(game.anchor_local)
				if not game.anchor.is_equal_approx(expected):
					push_error("Anchor no longer follows local point on clock pivot")
					quit(1)
					return
				anchor_move = maxf(anchor_move, game.anchor.distance_to(bob_start))
			var swing: Vector2 = TAPE[grips - 1]
			if early and grips == 2: swing.y -= 1.0
			var to_next := Vector3(next.x - game.anchor.x, 0.0, next.z - game.anchor.z).normalized()
			var right := Vector3(-to_next.z, 0.0, to_next.x)
			var past := (p - Vector3(game.anchor)).dot(to_next)
			var side_error := (next - p).dot(right)
			var lateral_speed := Vector3(game.player.velocity).dot(right)
			var steer := clampf(side_error * 4.6 - lateral_speed * 4.2, -70.0, 70.0)
			# Keep the original timing squeeze and lead on the moving weight.
			if grips <= 3:
				var aim_x: float = lerpf(game.anchor.x, next.x, smoothstep(19.0, 0.0, p.z - game.anchor.z))
				steer = clampf((aim_x - p.x) * 4.6 - game.player.velocity.x * 4.2, -70.0, 70.0)
				past = game.anchor.z - p.z
			drag(Vector2(game.touch_start + steer, game.touch_height + swing.x))
			var release_now: bool = past > swing.y or game.shot_time > 3.8
			if grips == route.size():
				if game.shot_time > 0.15 and viable_final_release(game):
					final_prompt_ticks += 1
				else:
					final_prompt_ticks = 0
				release_now = final_prompt_ticks >= (6 if late_exit else 1) or game.shot_time > 3.8
			if release_now:
				if trace: print("release ", grips, " ", p, " v=", game.player.velocity)
				if grips == 9:
					# Roughly 0.85s to decide on the next grip, plus a preview
					# of the turn beyond it. These are physics ticks, not render frames.
					corner_readable = visible_streaks.get(9, 0) >= 51 and visible_streaks.get(10, 0) >= 11 \
						and shot(game, route[9]).is_finite()
				if scan and grips in [8, 9, 10, 11]:
					print("CLOCK APPROACH ",grips," release t=", snappedf(game.shot_time, .001), " p=", p, " first=",first_seen," streak=",visible_streaks," pixels=",last_projected, " ready=", shot(game, route[grips]).is_finite())
				first_seen.clear()
				visible_streaks.clear()
				last_projected.clear()
				touch(Vector2.ZERO, false)
		elif grips < route.size():
			var tap := shot(game, route[grips])
			if not tap.is_finite():
				if grips == 2: catch_window = 0
				if grips == 8: corner_ticks = 0
				continue
			if late_corner and grips == 8:
				corner_ticks += 1
				if corner_ticks < 6: continue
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
