extends SceneTree
## Pressure tests the optional lane with real park motion and collision.
var problems: Array[String] = []

func _initialize(): call_deferred("run")

func check(condition: bool, message: String):
	if not condition: problems.append(message)

func prepare(game, at: Vector3, motion: Vector3):
	game.learned = 2
	game.restart()
	game.waiting_for_first_shot = false
	game.player.position = at
	game.player.velocity = motion

func run():
	root.size = Vector2i(390, 844)
	change_scene_to_file("res://WaterPark.tscn")
	await scene_changed
	await physics_frame
	var game = current_scene
	var slide = game.slide_shortcut
	var backings: Array = slide.find_children("*","CollisionObject3D",true,false)
	check(not backings.is_empty(), "Open chute has no physical backing")
	for solid: CollisionObject3D in backings:
		check(solid.collision_layer == slide.STRUCTURE_LAYER and (solid.collision_layer & (1 | game.PLUNGE_SURFACE_LAYER)) == 0,
			"Chute backing must be rider-only, not a new plunger target")
	for mesh in slide.find_children("*","MeshInstance3D",true,false):
		check(mesh.get_meta("solid_fixture",false), "Shortcut art becomes an aim surface")
	var lip: Vector3 = slide.course_point(0.0)
	var exit: Vector3 = slide.course_point(slide.EXIT_S)
	var entry := lip + Vector3(0.5, 2.7, 2.5)
	var velocity := Vector3(-0.75, -8.0, -22.0)
	prepare(game,entry,velocity)
	var began := false
	var elapsed := 0
	for tick in 390:
		var prev: Vector3 = game.player.position
		await physics_frame
		began = began or slide.active
		if slide.active:
			check(game.mode == "play" and not game.attached, "Slide state competes with normal swing")
			check(prev.distance_to(game.player.position) < 0.59, "Slide moved via unswept jump")
			check(game.player.position.z <= prev.z + 0.025, "Slide reversed direction")
			var s: float = slide.ENTRY_Z - game.player.position.z
			var cross: Vector3 = slide.course_point(s)
			check(absf(game.player.position.x - cross.x) < 5.0, "Rider left the bank during slide")
			elapsed += 1
		if slide.launch_count > 0 or game.mode != "play": break
	check(began and slide.launch_count == 1 and not slide.active, "Aligned downward approach did not enter and launch once")
	check(game.mode == "play" and game.player.position.distance_to(exit) < 0.8, "Slide hit world geometry or left at wrong position")
	check(game.player.velocity.y >= 7.0 and game.player.velocity.z <= -18.0, "Kicker did not launch up and forward")
	check(elapsed > 150, "Shortcut ride did not carry the player continuously")
	if began:
		print("Slide ",elapsed," physics ticks; launch ",game.player.position," ",game.player.velocity)
	# A genuine post-launch rejoin can catch the next shower through the stock
	# portrait aim system without crossing the lifeguard catch during the ride.
	var rejoined := false
	for tick in 32:
		await physics_frame
		for probe_y in [26.0,28.0,30.0]:
			for probe_x in [-3.0,0.0,3.0]:
				var point := Vector3(probe_x,probe_y,-265)
				if not game.camera.is_position_in_frustum(point): continue
				var tap: Vector2 = game.camera.unproject_position(point)
				var hit: Dictionary = game.aim_hit(tap)
				if game.reachable_hit(hit) and hit.position.distance_to(Vector3(0,28,-265)) < 8.0:
					game.pointer_down(tap, 0)
					rejoined = game.attached
					if rejoined: break
			if rejoined: break
		if rejoined or game.mode != "play": break
	check(rejoined, "No actual next-shower touch catch after launch")
	prepare(game,entry + Vector3(15,0,0),velocity)
	for tick in 30: await physics_frame
	check(slide.entry_count == 0, "Ordinary outside-lip route was captured")
	prepare(game,lip + Vector3(0,1,-5),Vector3(0,-7,22))
	for tick in 16: await physics_frame
	check(slide.entry_count == 0, "Backward motion entered the chute")
	prepare(game,lip + Vector3(0,1,-5),Vector3(0,12,-22))
	for tick in 18: await physics_frame
	check(slide.entry_count == 0, "Upward motion entered the chute")
	prepare(game,entry,velocity)
	for tick in 70:
		await physics_frame
		if slide.active: break
	check(slide.active, "Restart trial never entered chute")
	game.restart()
	check(not slide.active and slide.launch_count == 0 and slide.entry_count == 0
		and game.player.position.is_equal_approx(game.spawn_point), "Restart left shortcut state active")
	await natural_approach(game)
	for problem in problems: push_error(problem)
	print("Shortcut enter/launch/rejoin/opt-out/restart: ", problems.is_empty())
	quit(0 if problems.is_empty() else 1)

func tap_target(game, anchor: Vector3, depth: float) -> Vector2:
	for y in [0, -3, 3]:
		for x in [0, -3, 3]:
			var point := anchor + Vector3(x, y, 0)
			if not game.camera.is_position_in_frustum(point): continue
			var tap: Vector2 = game.camera.unproject_position(point)
			var hit: Dictionary = game.aim_hit(tap)
			if game.reachable_hit(hit) and absf(hit.position.z - depth) < 6.0:
				return tap
	return Vector2.INF

func natural_approach(game):
	# Real recorded inputs from spawn, with no imposed position or velocity.
	# Use the outside edge of the second bucket, drift left, release into the lip.
	game.learned = 2
	game.restart()
	await physics_frame
	var tap := tap_target(game, Vector3(0, 27, -25), -25.0)
	check(tap.is_finite(), "Natural route lost first shower aim")
	if not tap.is_finite(): return
	game.pointer_down(tap, 0)
	for i in 140:
		await physics_frame
		game.pointer_move(Vector2(game.touch_start, game.touch_height + 65), 0)
		if game.player.position.z < -30.0 or game.mode != "play": break
	game.pointer_up(0, false)
	for i in 130:
		await physics_frame
		if game.mode != "play": break
		tap = tap_target(game, Vector3(0, 28, -105), -105.0)
		if tap.is_finite():
			game.pointer_down(tap, 0)
			break
	check(game.attached, "Natural route did not grab the second bucket")
	if not game.attached: return
	for i in 114:
		await physics_frame
		game.pointer_move(Vector2(game.touch_start - 55, game.touch_height + 100), 0)
		if game.mode != "play": break
	game.pointer_up(0, false)
	for i in 360:
		await physics_frame
		if game.slide_shortcut.launch_count or game.mode != "play": break
	check(game.mode == "play" and game.slide_shortcut.entry_count == 1 and game.slide_shortcut.launch_count == 1,
		"Natural two-catch route did not ride and launch")
	if game.slide_shortcut.launch_count == 1:
		print("Natural two-catch route launched at ", game.player.position, " with ", game.player.velocity)
