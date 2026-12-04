extends "res://tests/water_park_live_rejoin.gd"
## The whole visible chute, not only the first lip, accepts swept top contact.

func screen_touch(p: Vector2, down: bool):
	var event := InputEventScreenTouch.new()
	event.pressed = down
	event.position = p
	root.push_input(event, true)

func screen_drag(p: Vector2):
	var event := InputEventScreenDrag.new()
	event.position = p
	root.push_input(event, true)

func natural_approach(game):
	# Repeat the original two-catch approach through the actual viewport,
	# rather than calling the game input handlers directly.
	game.learned = 2
	game.restart()
	await physics_frame
	var tap := tap_target(game, Vector3(0,27,-25), -25.0)
	check(tap.is_finite(), "Viewport launch shot is unavailable")
	if not tap.is_finite(): return
	screen_touch(tap, true)
	check(game.attached, "Viewport first touch did not attach")
	for i in 140:
		await physics_frame
		screen_drag(tap + Vector2(0,65))
		if game.player.position.z < -30.0: break
	screen_touch(tap + Vector2(0,65), false)
	tap = Vector2.INF
	for i in 130:
		await physics_frame
		tap = tap_target(game, Vector3(0,28,-105), -105.0)
		if tap.is_finite(): break
	check(tap.is_finite(), "Viewport second touch has no aim")
	if not tap.is_finite(): return
	screen_touch(tap, true)
	check(game.attached, "Viewport second touch did not attach")
	for i in 114:
		await physics_frame
		screen_drag(tap + Vector2(-55,100))
	screen_touch(tap + Vector2(-55,100), false)
	for i in 360:
		await physics_frame
		if game.slide_shortcut.launch_count > 0 or game.mode != "play": break
	check(game.slide_shortcut.entry_count == 1 and game.slide_shortcut.launch_count == 1,
		"Viewport route did not automatically lock and launch")
	tap = Vector2.INF
	for i in 32:
		await physics_frame
		tap = tap_target(game, Vector3(0,27,-265), -265.0)
		if tap.is_finite(): break
	if tap.is_finite(): screen_touch(tap, true)
	check(game.attached and game.anchor.distance_to(Vector3(0,27,-265)) < 5.0,
		"Viewport aim did not regain the next shower after launch")
	if game.attached: screen_touch(tap, false)
	await check_contact_variants(game)

func check_contact_variants(game):
	var slide = game.slide_shortcut
	for item in [
		["center vertical", 48.0, 0.0, Vector3(0,-24,0), false],
		["bank diagonal", 58.0, 2.55, Vector3(-4,-14,-17), false],
		["shallow bank skim", 61.0, -4.15, Vector3(1,-8,-27), false],
		["late high-speed drop", 97.0, 0.75, Vector3(0,-26,-4), false],
		["lightly tethered drop", 45.0, 0.0, Vector3(0,-20,-5), true],
	]:
		var s: float = item[1]
		var center: Vector3 = slide.course_point(s)
		var x: float = item[2]
		prepare(game, center + Vector3(x, slide.bank_height(x, s) + 0.42 + 0.82, 0), item[3])
		if item[4]:
			game.attached = true
			game.held = 2
			game.anchor = center + Vector3.UP * 17.0
			game.length_now = 30.0
		var mounted := false
		var prior: Vector3 = game.player.position
		for tick in 440:
			await physics_frame
			if slide.active and not mounted:
				mounted = true
				check(not game.attached and game.held == -2, "Slide did not release existing rope")
				# Stray screen contact on the ride does not detach or consume
				# the rider's first input after exit.
				screen_touch(Vector2(250,420), true)
				screen_drag(Vector2(310,500))
				screen_touch(Vector2(310,500), false)
				check(slide.active and not game.attached and game.gesture_pointer == -2, "Touch interrupted slide lock")
			if slide.active:
				check(prior.distance_to(game.player.position) < 0.57, "Captured rider snapped across a frame")
			prior = game.player.position
			if slide.launch_count or game.mode != "play": break
		check(mounted and slide.entry_count == 1 and slide.launch_count == 1
			and game.mode == "play" and not slide.active
			and game.player.position.z <= -239.9 and game.player.velocity.y >= 7.0
			and game.player.velocity.z <= -18.0, "Landing case failed: %s" % item[0])
		print("Auto-lock ", item[0], " : mounted=", mounted, ", launches=", slide.launch_count, ", mode=", game.mode, ", at=", game.player.position, ", exit=", game.player.velocity)
	var center: Vector3 = slide.course_point(54.0)
	for bad in [
		["outside", center + Vector3(7.5,1.72,0), Vector3(0,-17,-9)],
		["from under", center - Vector3.UP * 2.0, Vector3(0,21,-9)],
		["reverse", center + Vector3.UP * 1.1, Vector3(0,-17,10)],
		["air above", center + Vector3.UP * 9.0, Vector3(0,2,-21)],
	]:
		prepare(game, bad[1], bad[2])
		for i in 18: await physics_frame
		check(slide.entry_count == 0 and not slide.active, "False positive: %s" % bad[0])
	# A thin existing collider above the flume wins, rather than a fake
	# landing through it. The fixture is test-only.
	var obstacle := StaticBody3D.new()
	game.add_child(obstacle)
	obstacle.position = center + Vector3.UP * 0.9
	var shape := BoxShape3D.new()
	shape.size = Vector3(2,0.23,2)
	var collider := CollisionShape3D.new()
	collider.shape = shape
	obstacle.add_child(collider)
	prepare(game, center + Vector3.UP * 1.8, Vector3(0,-24,0))
	for i in 15: await physics_frame
	check(slide.entry_count == 0, "Auto-lock stole a collision with solid world geometry")
	obstacle.queue_free()
