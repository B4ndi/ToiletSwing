extends SceneTree
## Actual portrait input pilot and recovery/finish smoke test.
const SCENE := "res://CruiseShip.tscn"
const FIRST_AIM := Vector3(0, 25, -25)
var issues: Array[String] = []

func _initialize(): call_deferred("run")

func check(ok: bool, what: String):
	if not ok: issues.append(what)

func tap_for(game, center: Vector3) -> Vector2:
	for dx in [0.0, -5.0, 5.0, -9.0, 9.0]:
		for dy in [-1.7, -0.9, 0.0, 1.2]:
			for dz in [0.0, -2.8, 2.8]:
				var p := center + Vector3(dx, dy, dz)
				if not game.camera.is_position_in_frustum(p): continue
				var tap: Vector2 = game.camera.unproject_position(p)
				var hit: Dictionary = game.aim_hit(tap)
				if not game.reachable_hit(hit): continue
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
	var anchors: Array = game.CATCHES
	var catches := 0
	var finished := false
	var peak := 0.0
	var early := "--early" in OS.get_cmdline_user_args()
	var release_thresholds := [6.0, 9.0, 1.0 if early else 2.0, 6.0, 5.0, 5.0]
	var down_drag := [75.0, 60.0, 55.0, 53.0, 55.0, 45.0 if early else 35.0]
	for tick in 3600:
		await physics_frame
		if game.roll_secured:
			finished = true
			print("finished with %d catches in %.2fs; peak %.2f m/s" % [catches, tick/60.0, peak])
			break
		if game.mode != "play": break
		var p: Vector3 = game.player.position
		var velocity: Vector3 = game.player.velocity
		peak = maxf(peak, velocity.length())
		var target: Vector3 = anchors[catches] if catches < anchors.size() else game.goal
		if game.attached:
			var index := catches-1
			var steer_axis: Vector3 = game.steering_right()
			var lateral := (target.x-p.x)*2.0-velocity.x*5.0
			var steer := clampf(lateral * steer_axis.x, -60.0, 60.0)
			game.pointer_move(Vector2(game.touch_start + steer, game.touch_height + down_drag[index]), 0)
			if p.z < anchors[index].z - release_thresholds[index] or game.shot_time > 3.7:
				game.pointer_up(0,false)
				print("release %d at %s, %s" % [catches,str(p),str(velocity)])
		elif catches < anchors.size():
			var tap := tap_for(game, target)
			if not tap.is_finite(): continue
			game.pointer_down(tap, 0)
			if game.attached:
				catches += 1
				var reach: float = game.anchor.distance_to(p)
				check(reach <= game.MAX_ROPE_REACH + 0.01, "catch outside the stock reach")
				print("catch %d at %s, %s (%.2f m reach)" % [catches,str(p),str(velocity),reach])
			else: game.pointer_up(0,false)
	check(finished and catches == anchors.size(), "pilot failed after %d catches at %s mode=%s" %
		[catches, str(game.player.position),game.mode])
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
	# Drop onto the middle dry deck and use a real camera/tap to relaunch.
	game.restart()
	game.waiting_for_first_shot = false
	game.player.position = Vector3(-8, -0.9, -44)
	game.player.velocity = Vector3(0, -5, 0)
	for tick in 45:
		await physics_frame
		if game.dry_landing: break
	check(game.mode == "play" and game.dry_landing,
		"Promenade could not catch a dropped rider")
	var tap: Vector2 = tap_for(game, game.RECOVERY_CATCH)
	check(tap.is_finite(), "promenade had no visible recovery catch")
	if tap.is_finite():
		game.pointer_down(tap, 0)
		check(game.attached, "could not relaunch from the deck via pointer_down")
	print("dry deck recovery checked")
