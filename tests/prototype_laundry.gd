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
	# Use the shipped course picker, not direct scene construction. The fixture
	# writes only the preceding clear to this test's isolated save directory.
	change_scene_to_file("res://GiantBathroom.tscn")
	await scene_changed
	for n in 4: await process_frame
	var home = current_scene
	var row := home.menu.find_child("laundryCourseButton", true, false) as Button
	if row == null or row.disabled:
		push_error("No enabled Laundromat tile after Festival clear")
		quit(1)
		return
	home.menu.scroller.ensure_control_visible(row)
	for n in 3: await process_frame
	var select := row.get_global_rect().get_center()
	require(home.menu.scroller.get_global_rect().has_point(select), "course tile offscreen")
	touch(select,true)
	touch(select,false)
	for n in 30:
		await process_frame
		if current_scene != null and current_scene.scene_file_path == SCENE: break
	await physics_frame
	var game = current_scene
	if game == null or game.scene_file_path != SCENE:
		push_error("Laundromat tile opened the wrong scene")
		quit(1)
		return
	var vent_coast := "--vent-coast" in OS.get_cmdline_user_args()
	var linen_line := "--linen-line" in OS.get_cmdline_user_args()
	var spin_line := "--spin-cycle" in OS.get_cmdline_user_args() or "--spin-early" in OS.get_cmdline_user_args()
	var spin_miss := "--spin-miss" in OS.get_cmdline_user_args()
	var spin_early := "--spin-early" in OS.get_cmdline_user_args()
	var gentle := "--gentle" in OS.get_cmdline_user_args()
	var route: Array = []
	for datum: Array in game.TARGETS:
		if vent_coast and datum[0] == "FilterHatch": continue
		if linen_line and datum[0] == "LinenTrolley": continue
		if spin_miss and datum[0] in ["DryerRack","SteamShutoff"]: continue
		if spin_line and datum[0] in ["DryerRack","SteamShutoff","LinenTrolley"]: continue
		route.append(datum)
	var reels: Array = []
	var releases: Array = []
	for i in route.size():
		reels.append(25.0 if i < 2 else (70.0 if gentle else 100.0))
		releases.append(3.0)
	var early := "--early" in OS.get_cmdline_user_args()
	if early: releases[1] -= 1.0
	if spin_early: releases[9] -= 0.52
	if spin_miss: releases[9] = 4.5
	var delayed := "--delayed" in OS.get_cmdline_user_args()
	var trace := "--trace" in OS.get_cmdline_user_args()
	require(game.mode == "pullback", "menu entry skipped intro")
	var first_eye: Vector3 = game.camera.position
	var first_view: Vector3 = -game.camera.basis.z
	var opening_distance: float = game.route_distance_at(first_eye)
	require(opening_distance > 73 and opening_distance < 83 and first_eye.x > 19.0 and first_view.z > 0.35,
		"intro should preview the first bend and look back up the aisle")
	var scenery: Node3D = game.get_node("Laundry Scenery")
	var blockers := scenery.find_children("*", "MeshInstance3D", true, false)
	for child in game.get_children():
		if child is MeshInstance3D and child.name.begins_with("LowDuct"): blockers.append(child)
	var last_eye := first_eye
	var max_intro_speed := 0.0
	var clipping := ""
	for tick in 670:
		if game.mode == "ready": break
		if game.mode == "pullback":
			var eye: Vector3 = game.camera.position
			max_intro_speed = maxf(max_intro_speed,eye.distance_to(last_eye)*60.0)
			var near_eye: Vector3 = eye - game.camera.basis.z * 0.30
			for mesh: MeshInstance3D in blockers:
				if crosses_near_plane(mesh,last_eye,near_eye):
					clipping = str(mesh.get_path())
					break
			last_eye = eye
		await physics_frame
	require(max_intro_speed < 42.0 and last_eye.distance_to(game.spawn_point) < 2.3,
		"flyback is too fast or does not settle beside Shitter")
	require(clipping.is_empty(), "intro camera crossed scenery at " + clipping)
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
	require(not game.crossed_free_swing_goal(game.goal+Vector3(8,0,6), game.goal+Vector3(8,0,-6)), "bypassing the shelf sideways secured the roll")
	var wall: Node3D = game.get_node("WashIslandBack5")
	var crossbank: Vector3 = wall.global_basis.x * 3.0
	var island: Dictionary = game.surface_hit(wall.position+crossbank,wall.position-crossbank,game.player.collision_mask)
	require(not island.is_empty() and island.collider.get_parent() == wall, "washer island corner can be cut through")
	var empty_floor: Dictionary = game.surface_hit(Vector3(-25,-10,-130),Vector3(-25,-22,-130),game.player.collision_mask)
	var real_floor: Dictionary = game.surface_hit(Vector3(67,-10,-130),Vector3(67,-22,-130),game.player.collision_mask)
	require(empty_floor.is_empty() and not real_floor.is_empty() and real_floor.collider.is_in_group("break_floor"), "floor should follow S-curve instead of filling its bounding rectangle")
	require(game.route_length > 390 and game.route_length < 410, "HUD distance doesn't follow the curved aisle")
	# Swept opening: fast front approach is accepted, backwards traversal,
	# a vanishingly close rim miss and riding through the whole volume are not.
	var n: Vector3 = game.spin_entry_direction()
	var mouth: Vector3 = game.SPIN_MOUTH
	require(is_equal_approx(game.spin_crossing(mouth-n*10,mouth+n*10),0.5), "washer lost a fast crossing")
	require(game.spin_crossing(mouth+n,mouth-n) < 0.0, "washer caught backwards travel")
	var rim := mouth+Vector3.UP*(float(game.SPIN_RADIUS)+0.05)
	require(game.spin_crossing(rim-n,rim+n) < 0.0, "washer pulled in a rim miss")
	require(game.spin_crossing(mouth+n,mouth+2*n) < 0.0, "washer pulled from behind its face")
	var spin_ticks := 0
	var spin_up := -INF
	var spin_down := INF
	var attempted_midtap := false
	var saw_exit := false
	var miss_distance := -1.0
	var catches := 0
	var max_transfer_reach := 0.0
	var next_catch_tick := 0
	var max_coast := 0
	var trace_x_min := INF
	var trace_x_max := -INF
	var peak := -INF
	var east_turn := false
	var west_turn := false
	var loading_turn := false
	for tick in 1800:
		await physics_frame
		if game.roll_secured or game.mode != "play": break
		var pos: Vector3 = game.player.position
		if pos.z <= -31.0:
			peak = maxf(peak, pos.y)
			trace_x_min = minf(trace_x_min, pos.x)
			trace_x_max = maxf(trace_x_max, pos.x)
		var velocity: Vector3 = game.player.velocity
		if pos.z < -45 and pos.z > -116 and velocity.x > 12: east_turn = true
		if pos.z < -154 and pos.z > -233 and velocity.x < -12: west_turn = true
		if pos.z < -289 and velocity.x > 11: loading_turn = true
		if spin_line and game.spin_active:
			spin_ticks += 1
			var dy: float = pos.y - game.spin_axis_point(game.spin_phase).y
			spin_up = maxf(spin_up,dy)
			spin_down = minf(spin_down,dy)
			if game.spin_phase >= 0.5 and not attempted_midtap:
				touch(Vector2(195,280),true)
				touch(Vector2(195,280),false)
				require(not game.attached and game.spin_active, "tap stole the rider in mid-spin")
				attempted_midtap = true
			continue
		if spin_line and catches == 10 and not game.attached and game.spin_exit_count == 0:
			# Let go under the Return Flange, deliberately declining the next grip.
			continue
		if spin_line and game.spin_exit_count > 0 and not saw_exit:
			saw_exit = true
			require(pos.distance_to(game.SPIN_OUTLET)<0.12 and not game.attached and velocity.y>4.0 and velocity.z < -18.0, "no real upright airborne dispatch exit")
			require(game.rider_pivot.basis.is_equal_approx(Basis.IDENTITY), "seat stayed tilted at the outlet")
			if trace: print("Spin Cycle eject p=",pos," v=",velocity)
		if spin_miss and not game.attached and catches == 10 and miss_distance < 0:
			# Release four frames later than the centre hit. Cross the door plane
			# above the rim, then immediately shoot the real Linen Trolley.
			if (pos-mouth).dot(n) < 0: continue
			miss_distance = pos.distance_to(mouth)
		var target: Vector3 = route[catches][1] if catches < route.size() else game.goal
		if (spin_line or spin_miss) and game.attached and catches == 10:
			target = game.TARGETS[10][1] # Same stock Return Flange steer for both routes.
		if game.attached:
			var index := catches - 1
			if index < 0: continue
			var grip_center: Vector3 = route[index][1]
			var along := (target - grip_center) * Vector3(1,0,1)
			along = along.normalized()
			var right := Vector3(-along.z, 0, along.x)
			var aim := clampf((target-pos).dot(right)*4.2 - velocity.dot(right)*5.3, -66.0, 66.0)
			drag(Vector2(game.touch_start + aim * right.dot(game.steering_right()), game.touch_height + reels[index]))
			if (pos-grip_center).dot(along) > releases[index] or game.shot_time > 2.2:
				next_catch_tick = tick
				if trace: print("Release ", route[index][0], " p=", pos, " v=", velocity)
				touch(Vector2.ZERO, false)
		elif catches < route.size():
			if delayed and catches > 0 and tick - next_catch_tick < 6: continue
			var tap := find_tap(game, route[catches], 30.0 if catches == 0 else 34.0)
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
		require(game.race_seconds > 13.0 and game.race_seconds < float(game.prototype.gold)/1000, "full line is short again or misses gold")
		require(peak < 10.0 and max_transfer_reach < 35.0, "winning tape lost its low, short-rope cadence")
		require(east_turn and west_turn and loading_turn and trace_x_max - trace_x_min > 80.0, "winning line no longer makes three actual changes of direction")
		if spin_line:
			require(game.spin_entry_count == 1 and game.spin_exit_count == 1 and spin_ticks >= 95 and spin_ticks <= 105 and attempted_midtap and saw_exit, "spin trigger/travel/release not played exactly once")
			require(spin_up > 2.0 and spin_down < -2.0, "rider traveled straight instead of tumbling above and below the barrel")
			print("Spin Cycle coast + single %.2fs drum spin; vertical arcs %.2f / %.2fm" % [spin_ticks/60.0,spin_up,spin_down])
		else:
			require(game.spin_entry_count == 0 and game.spin_exit_count == 0, "ordinary swing line was pulled into the washer")
		if spin_miss:
			require(miss_distance > game.SPIN_RADIUS and miss_distance < game.SPIN_RADIUS+4.0 and not saw_exit,"real rim miss did not resume with a stock grapple")
			print("Spin Cycle miss %.2fm from door centre; recovered via Linen Trolley" % miss_distance)
		if vent_coast or linen_line or spin_line or spin_miss:
			require(max_coast >= 9, "missed the open-air transfer over the service bay")
		else:
			require(max_coast <= 9, "regular line no longer supports quick recatches")
		var tape_name := "nominal"
		if vent_coast: tape_name = "vent coast"
		elif linen_line: tape_name = "linen line"
		elif spin_early: tape_name = "spin cycle (early)"
		elif spin_line: tape_name = "spin cycle"
		elif spin_miss: tape_name = "recovered washer miss"
		elif gentle: tape_name = "gentle"
		elif early: tape_name = "early"
		elif delayed: tape_name = "delayed"
		print("Laundry %s WIN %.2fs, %d catches; peak %.2fm, x %.2f..%.2f, transfers up to %.2fm and %.2fs" % [tape_name, game.race_seconds, catches, peak, trace_x_min, trace_x_max, max_transfer_reach, max_coast/60.0])
		for tick in 160:
			await physics_frame
			if game.mode == "end": break
		require(game.mode == "end", "Victory screen did not appear")
		game.restart()
		require(game.mode == "play" and game.player.position.is_equal_approx(initial) and not game.attached and not game.roll_secured, "Retry did not reset the course")
		require(game.spin_entry_count == 0 and game.spin_exit_count == 0 and not game.spin_active and is_zero_approx(game.spin_phase),"Retry carried washer progress")
	for issue in issues: push_error(issue)
	quit(0 if issues.is_empty() else 1)

# The combined roof's bounding box covers the entire room. Refine candidates
# against their actual triangles or it reads as a solid block around the camera.
func crosses_near_plane(mesh: MeshInstance3D, from: Vector3, to: Vector3) -> bool:
	var a := mesh.to_local(from)
	var b := mesh.to_local(to)
	var bounds := mesh.get_aabb()
	if bounds.intersects_segment(a,b) == null: return false
	if mesh.mesh is BoxMesh and bounds.has_point(a): return true
	var faces := mesh.mesh.get_faces()
	for i in range(0,faces.size(),3):
		if Geometry3D.segment_intersects_triangle(a,b,faces[i],faces[i+1],faces[i+2]) != null: return true
	return false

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
