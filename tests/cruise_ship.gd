extends SceneTree
## Actual portrait input pilot and recovery/finish smoke test.
const SCENE := "res://CruiseShip.tscn"
const FIRST_AIM := Vector3(0, 25, -25)
var issues: Array[String] = []

func _initialize(): call_deferred("run")

func check(ok: bool, what: String):
	if not ok: issues.append(what)

func tap_for(game, center: Vector3, max_distance := 40.0) -> Vector2:
	for dx in [0.0, -5.0, 5.0, -9.0, 9.0]:
		for dy in [-1.7, -0.9, 0.0, 1.2]:
			for dz in [0.0, -2.8, 2.8]:
				var p := center + Vector3(dx, dy, dz)
				if not game.camera.is_position_in_frustum(p): continue
				var tap: Vector2 = game.camera.unproject_position(p)
				var hit: Dictionary = game.aim_hit(tap)
				if not game.reachable_hit(hit) or game.player.position.distance_to(hit.position) > max_distance: continue
				var surface: Node3D = hit.collider.get_parent()
				if surface.is_in_group("cruise_gantry") and surface.get_meta("catch_center").is_equal_approx(center):
					return tap
	return Vector2.INF

func run():
	root.size = Vector2i(390,844)
	change_scene_to_file(SCENE)
	await scene_changed
	await physics_frame
	var game = current_scene
	game.learned = 2
	game.ready_to_swing()
	check(game.level_key() == "level4" and game.title.text == "Cruise Ship", "Cruise Ship identity/start card")
	game.begin()
	await physics_frame
	check(game.player.velocity.is_zero_approx(), "spawn must start still")
	var first_hit: Dictionary = game.aim_hit(game.camera.unproject_position(FIRST_AIM))
	check(game.reachable_hit(first_hit), "first catch should be visible and reachable from spawn")
	if game.reachable_hit(first_hit):
		var reach: float = game.player.position.distance_to(first_hit.position)
		check(reach > 29.0 and reach < 35.0, "first catch out of 29–35 m band")
		print("initial reach: %.2f m" % reach)
	var quick := "--port-cut" in OS.get_cmdline_user_args()
	var sheltered := "--sheltered" in OS.get_cmdline_user_args() or quick
	var anchors: Array = game.CATCHES
	if sheltered:
		anchors = anchors.slice(0, 6) + game.SHELTER_CATCHES + anchors.slice(8)
	if quick: anchors.insert(8, game.PORTHOLE_DAVIT)
	var catches := 0
	var finished := false
	var peak := 0.0
	var long_release_tick := -1
	var bow_release := Vector3.INF
	var early := "--early" in OS.get_cmdline_user_args()
	var release_thresholds := [6.0, 9.0, 1.0 if early else 2.0, 6.0, 5.0, 5.0, 7.0 if early else 4.0, 5.0, 4.0 if early else 8.0]
	var down_drag := [75.0, 60.0, 55.0, 53.0, 55.0, 45.0 if early else 35.0, 55.0, 55.0 if early else 45.0, 45.0]
	var gap_early := "--gap-early" in OS.get_cmdline_user_args()
	if sheltered:
		# This variant changes only the first low release, three metres earlier.
		release_thresholds = [6.0, 9.0, 2.0, 6.0, 5.0, 5.0, 9.0 if early and not quick else 12.0, 9.0, 11.0, 4.0]
		down_drag = [75.0, 60.0, 55.0, 53.0, 55.0, 35.0, 95.0, 85.0, 90.0, 45.0]
	elif gap_early:
		# Whole-pilot --early historically releases THIS swing later.
		release_thresholds[6] = 2.0
		# The earlier arc comes off the bow davit lower; hold into its next rise.
		release_thresholds[8] = 13.0
	if quick:
		release_thresholds[7] = 5.0 if early else 6.0
		down_drag[7] = 68.0
		release_thresholds.insert(8, 5.0)
		release_thresholds[9] = 5.0
		down_drag.insert(8, 65.0)
		down_drag[9] = 45.0
		# With the bow now physically solid, the very early port line needs to
		# hold the final davit 3 m longer instead of finishing underneath it.
		if early: release_thresholds[10] = 7.0
	var port_cut_tick := -1
	var low_east := -100.0
	var low_first_release := Vector3.INF
	for tick in 3600:
		await physics_frame
		if game.roll_secured:
			finished = true
			print("finished with %d catches in %.2fs; peak %.2f m/s" % [catches, tick/60.0, peak])
			check(bow_release.is_finite() and bow_release.distance_to(game.goal) >= 18.0,
				"Bow must be secured after an actual released glide")
			print("bow release to ring %.2f m" % bow_release.distance_to(game.goal))
			break
		if game.mode != "play": break
		var p: Vector3 = game.player.position
		var velocity: Vector3 = game.player.velocity
		if sheltered and p.z < -306.0 and p.z > -351.0:
			low_east = maxf(low_east, p.x)
		peak = maxf(peak, velocity.length())
		var target: Vector3 = anchors[catches] if catches < anchors.size() else game.goal
		if game.attached:
			var index := catches-1
			var steer_axis: Vector3 = game.steering_right()
			var lateral := (target.x-p.x)*2.0-velocity.x*5.0
			var steer := clampf(lateral * steer_axis.x, -60.0, 60.0)
			var at := Vector2(game.touch_start + steer, game.touch_height + down_drag[index])
			if quick: touch(at, true, true)
			else: game.pointer_move(at, 0)
			if p.z < anchors[index].z - release_thresholds[index] or game.shot_time > 3.7:
				if quick: touch(Vector2.ZERO, false)
				else: game.pointer_up(0,false)
				if catches == 7:
					long_release_tick = tick
					low_first_release = p
				if catches == anchors.size(): bow_release = p
				print("release %d at %s, %s" % [catches,str(p),str(velocity)])
		elif catches < anchors.size():
			var reach_cap := 37.7 if not sheltered and catches == 7 else 40.0
			var tap := tap_for(game, target, reach_cap)
			if not tap.is_finite(): continue
			if quick: touch(tap, true)
			else: game.pointer_down(tap, 0)
			if game.attached:
				catches += 1
				var reach: float = game.anchor.distance_to(p)
				check(reach <= game.MAX_ROPE_REACH + 0.01, "catch outside the stock reach")
				if quick and catches == 9:
					port_cut_tick = tick
					check(reach < 22.0 and p.y < 2.0, "Port cut must use a genuinely short, low catch")
				if quick and catches == 10:
					check(port_cut_tick >= 0 and tick - port_cut_tick < 90 and reach < 22.0,
						"Port cut must make two short catches in quick rhythm")
					print("port cut interval %.2fs, rejoin reach %.2fm" % [(tick-port_cut_tick)/60.0, reach])
				if not sheltered and catches == 8:
					check(long_release_tick >= 0 and tick-long_release_tick >= 18 and reach < 37.8,
						"The exposed transfer needs an actual coast and reach margin")
					print("open-water coast %.2fs, next catch at %.2f m with %.2f m/s forward" %
						[(tick-long_release_tick)/60.0, reach, -velocity.z])
				if gap_early and catches == 8:
					check(low_first_release.z > -287.5, "Gulf release was not earlier than baseline")
				print("catch %d at %s, %s (%.2f m reach)" % [catches,str(p),str(velocity),reach])
			else:
				if quick: touch(Vector2.ZERO, false)
				else: game.pointer_up(0,false)
	check(finished and catches == anchors.size(), "pilot failed after %d catches at %s mode=%s" %
		[catches, str(game.player.position),game.mode])
	if sheltered:
		if not quick: check(low_east > 5.0, "Shelter pilot did not move visibly inside the hull contour")
		check(low_first_release.is_finite() and (low_first_release.z > -280.0 if early and not quick else low_first_release.z < -281.0),
			"Test did not execute the intended sheltered release")
	if finished:
		await validate_recovery(game)
	else:
		# Independently exercise the finish on failures so the test reports
		# whether the problem was route flow or the finish trigger.
		game.restart()
		game.waiting_for_first_shot = false
		game.player.position = game.goal + Vector3(0, 0.7, 12)
		game.player.velocity = Vector3(0, 0, -24)
		for tick in 100:
			await physics_frame
			if game.roll_secured: break
		check(game.roll_secured, "approaching the raised bow did not secure roll")
	for issue in issues: push_error(issue)
	quit(0 if issues.is_empty() else 1)

func validate_recovery(game):
	await validate_deck(game, Vector3(-8, -0.9, -44), game.RECOVERY_CATCH)
	await validate_deck(game, Vector3(4, -0.9, -174), Vector3(9, 12, -192))
	await validate_deck(game, Vector3(-5, -0.9, -248), game.PORT_RECOVERY)
	await validate_deck(game, Vector3(4.0, -0.9, -283.7), game.SHELTER_CATCHES[1])

func validate_deck(game, drop: Vector3, recovery_catch: Vector3):
	# Drop onto each dry deck and use the actual camera/tap to relaunch.
	game.restart()
	game.waiting_for_first_shot = false
	game.player.position = drop
	game.player.velocity = Vector3(0, -5, 0)
	for tick in 45:
		await physics_frame
		if game.dry_landing: break
	check(game.mode == "play" and game.dry_landing,
		"Promenade could not catch a dropped rider")
	for tick in 22: await physics_frame
	var tap: Vector2 = tap_for(game, recovery_catch)
	check(tap.is_finite(), "promenade had no visible recovery catch at %s" % str(recovery_catch))
	if tap.is_finite():
		game.pointer_down(tap, 0)
		check(game.attached, "could not relaunch from the deck via pointer_down")
	print("dry deck recovery checked at %s" % str(recovery_catch))

func touch(at: Vector2, down: bool, drag := false):
	if drag:
		var move := InputEventScreenDrag.new()
		move.index = 0
		move.position = at
		root.push_input(move, true)
	else:
		var press := InputEventScreenTouch.new()
		press.index = 0
		press.position = at
		press.pressed = down
		root.push_input(press, true)
