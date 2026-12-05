extends SceneTree
# Scripted mobile input, not a teleport or a simulated physics model.
# Run with a clean XDG_DATA_HOME when validating progression.
const LOW := ["EntranceCanopy", "EastArcade", "SkybridgeLow", "WestArcade", "EastBalcony", "FinishCanopy", "ShopLift"]
const HIGH := ["EntranceCanopy", "EastArcade", "SkybridgeHigh", "EastLoft", "LoftExit", "ShopLift", "PaperShopAwning"]
const LOW_TAPE := [Vector2(75, 3), Vector2(65, 6), Vector2(60, 6), Vector2(60, 5), Vector2(60, 6), Vector2(95, 14), Vector2(75, 5)]
const HIGH_TAPE := [Vector2(75, 3), Vector2(65, 6), Vector2(82, 3), Vector2(95, 6), Vector2(100, 12), Vector2(70, 9), Vector2(100, 8)]

func _initialize(): call_deferred("run")

func run():
	root.size = Vector2i(390,844)
	change_scene_to_file("res://ShoppingAtrium.tscn")
	await scene_changed
	await physics_frame
	var game = current_scene
	var high := "--high" in OS.get_cmdline_user_args()
	var early := "--early" in OS.get_cmdline_user_args()
	var upper_imperfect := high and early
	var route := HIGH if high else LOW
	var tape := (HIGH_TAPE if high else LOW_TAPE).duplicate()
	# Retiming the last release is allowed after taking the earlier bridge line.
	if upper_imperfect: tape[-2] = Vector2(70, 8)
	if not high and early: tape[-1] = Vector2(70, 6)
	var checks: Array[String] = []
	if game.roll.position != game.goal or game.goal.y < 32.0 or game.goal.x < 18.0:
		checks.append("the actual paper roll is not on the upper level")
	for y in [0.38, 10.0, 23.0, game.SHOP_FLOOR - 0.11]:
		if game.crossed_free_swing_goal(Vector3(8, y, game.goal.z), Vector3(24, y, game.goal.z)):
			checks.append("a ground or below-floor trajectory can cheese the finish")
	if game.crossed_free_swing_goal(Vector3(0, 33, -150), Vector3(0, 33, -183)):
		checks.append("a trajectory outside the storefront can finish")
	if not game.crossed_free_swing_goal(Vector3(8, 33, game.goal.z), Vector3(24, 33, game.goal.z)):
		checks.append("an actual upper-level crossing does not enter the shop")
	var floor_hit: Dictionary = game.surface_hit(game.goal, game.goal - Vector3.UP * 5.0, 1)
	if floor_hit.is_empty() or absf(floor_hit.position.y - game.SHOP_FLOOR) > 0.02:
		checks.append("the paper shop is not supported by the top-floor balcony")
	# At three bends the visible deck is solid and the adjacent void is empty.
	for z in [-35.0, -72.0, -139.0]:
		for side in [-1.0, 1.0]:
			var edge: float = game.rim_at(side, z)
			var deck_at := Vector3(edge + side * 2.0, 29, z)
			var void_at := Vector3(edge - side * 2.0, 29, z)
			var deck_hit: Dictionary = game.surface_hit(deck_at + Vector3.UP * 2.0, deck_at - Vector3.UP * 2.0, 1)
			var void_hit: Dictionary = game.surface_hit(void_at + Vector3.UP * 2.0, void_at - Vector3.UP * 2.0, 1)
			if deck_hit.is_empty() or not void_hit.is_empty():
				checks.append("curved balcony collision disagrees with the visible rim")
	game.learned = 2
	game.ready_to_swing()
	if game.title.text != "Shopping Atrium" or "176 m" not in game.detail.text:
		checks.append("wrong ready card")
	game.begin()
	var initial: Vector3 = game.player.position
	for i in 12: await physics_frame
	if game.player.position != initial or not game.player.velocity.is_zero_approx():
		checks.append("first shot did not wait for player")
	var catches := 0
	var escaped_catches := 0
	var bridge_x := INF
	var westmost := INF
	var exit_cross_speed := 0.0
	for tick in range(2900):
		await physics_frame
		var p: Vector3 = game.player.position
		if p.z <= -79.0 and is_inf(bridge_x): bridge_x = p.x
		if p.z < -102.0 and p.z > -150.0: westmost = minf(westmost, p.x)
		if p.z < -145.0 and p.z > -161.0: exit_cross_speed = maxf(exit_cross_speed, game.player.velocity.x)
		if game.roll_secured:
			if p.y < game.SHOP_FLOOR + 0.37:
				checks.append("run won without entering the upper floor")
			if absf(game.touchdown_at.y - game.SHOP_FLOOR - 0.37) > 0.014:
				checks.append("victory animation does not stay on the shop floor")
			print("Upper storefront entry ",p,", roll at ",game.goal)
			if p.x < game.SHOP_FRONT: checks.append("won without reaching the side storefront")
			if game.race_seconds > (11.0 if high else 15.0): checks.append("tested routes no longer hit their target star times")
			if catches != route.size():
				checks.append("won without prescribed route")
			print("Shopping Atrium ", ("high-early" if upper_imperfect else "high") if high else ("low-early" if early else "low"),
				" WIN ", catches, " catches ", game.race_seconds, " s",
				"; bridge x=%.2f westmost x=%.2f eastward exit=%.2f" % [bridge_x, westmost, exit_cross_speed])
			if high and bridge_x < 8.5: checks.append("lofted route did not stay on the east balcony")
			if not high and (bridge_x < 2.5 or westmost > -8.5 or exit_cross_speed < 4.0):
				checks.append("low route lost its east-west-east swing")
			break
		if game.mode == "crash" or game.mode == "end": break
		var target: Vector3 = game.CATCHES[route[catches]] if catches < route.size() else game.goal
		if game.attached:
			var controls: Vector2 = tape[catches - 1]
			# Release the under-bridge swing 1.5m earlier on the low line.
			if not high and early and catches == 3: controls.y -= 1.5
			# On the loft line, recover from an early bridge release by
			# carrying the last loft swing slightly farther before the lift.
			if upper_imperfect and catches == 5: controls.y += 1.5
			if upper_imperfect and catches == 3: controls.y -= 1.0
			var aim_x: float = lerpf(game.anchor.x, target.x, smoothstep(19.0, 0.0, p.z - game.anchor.z))
			if catches in [3,4] or catches == route.size() or (high and catches == route.size() - 1): aim_x = target.x + (1.0 if catches == route.size() else 0.0)
			var steer := clampf((aim_x-p.x)*4.6-game.player.velocity.x*4.2,-70,70)
			drag(Vector2(game.touch_start+steer,game.touch_height+controls.x))
			if p.z < game.anchor.z-controls.y or game.shot_time>3.8:
				if "--trace" in OS.get_cmdline_user_args(): print("RELEASE ",route[catches-1],": ",p," velocity ",game.player.velocity)
				touch(Vector2.ZERO, false)
		elif catches < route.size():
			var tap := find_tap(game, route[catches], target)
			if tap.is_finite():
				touch(tap, true)
				if game.attached:
					if "--trace" in OS.get_cmdline_user_args(): print("CATCH ",route[catches],": ",p," len ",game.length_now," target ",game.anchor)
					if catches == 0 and (game.length_now < 29 or game.length_now > 36):
						checks.append("opening grip is outside normal reach band")
					if high and catches >= 3 and game.length_now > 36.0:
						checks.append("upper route depends on edge-of-range aiming")
					catches += 1
				else:
					escaped_catches += 1
					touch(Vector2.ZERO, false)
	if not game.roll_secured:
		checks.append("failed %s at %s after %d catches; %d rejected taps" % [game.mode,game.player.position,catches,escaped_catches])
	else:
		for i in range(150):
			await physics_frame
			if game.mode == "end": break
		if game.mode != "end": checks.append("victory card did not appear")
		game.restart()
		if game.mode != "play" or game.attached or game.roll_secured or game.player.position != initial:
			checks.append("restart did not restore original playable state")
	for issue in checks: push_error(issue)
	quit(0 if checks.is_empty() else 1)

func touch(point: Vector2, pressed: bool):
	var event := InputEventScreenTouch.new()
	event.index = 0
	event.position = point
	event.pressed = pressed
	root.push_input(event, true)

func drag(point: Vector2):
	var event := InputEventScreenDrag.new()
	event.index = 0
	event.position = point
	root.push_input(event, true)

func find_tap(game, name_of_mesh: String, target: Vector3) -> Vector2:
	for x in [0.0, -1.8, 1.8, -3.5, 3.5]:
		for z in [0.0, -1.3, 1.3]:
			var s := target + Vector3(x, -0.72, z)
			if not game.camera.is_position_in_frustum(s): continue
			var picture: Vector2 = game.camera.unproject_position(s)
			var hit: Dictionary = game.aim_hit(picture)
			if game.reachable_hit(hit) and hit.collider.get_parent().name == name_of_mesh:
				return picture
	return Vector2.INF
