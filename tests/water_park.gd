extends SceneTree
## Portrait smoke test: load through the actual Levels entry, exercise first-shot
## touch handlers, sample aim windows on both sides of the turn, and fingerprint
## all world collision and aim geometry. Run with an isolated user-data directory.
const SPAWN_AIM := Vector3(0, 27, -25)
const PROBES := [
	["outside catch", Vector3(127, 29, -347), Vector3(26, 2, 0), Vector3(155, 31, -340)],
	["inside catch", Vector3(126, 30, -250), Vector3(26, 2, -3), Vector3(155, 31, -260)],
	["outer merge", Vector3(191, 20, -332), Vector3(25, 2, 11), Vector3(214, 28, -310)],
	["inner merge", Vector3(192, 20, -299), Vector3(25, 2, -12), Vector3(214, 28, -310)],
	["return catch", Vector3(232, 20, -298), Vector3(12, 2, 24), Vector3(240, 28, -265)],
]
var issues: Array[String] = []

func _initialize(): call_deferred("run")

func check(ok: bool, what: String):
	if not ok: issues.append(what)

func run():
	root.size = Vector2i(390, 844)
	if FileAccess.file_exists("user://career.cfg"):
		push_error("Use an empty Godot user-data directory")
		quit(1)
		return
	var data := ConfigFile.new()
	data.set_value("level1", "best_ms", 24000)
	data.set_value(preload("res://CourseProgression.gd").previous_on_path("level2"), "best_ms", 24000)
	data.save("user://career.cfg")
	change_scene_to_file("res://GiantBathroom.tscn")
	await scene_changed
	for frame in range(4): await process_frame
	var menu: ColorRect = current_scene.menu
	var park := menu.find_child("level2CourseButton", true, false) as Button
	if park == null or park.disabled:
		push_error("Water Park button missing or unexpectedly locked")
		quit(1)
		return
	menu.scroller.ensure_control_visible(park)
	for frame in range(3): await process_frame
	for pressed in [true, false]:
		var tap := InputEventScreenTouch.new()
		tap.position = park.get_global_rect().get_center()
		tap.pressed = pressed
		root.push_input(tap, true)
	for frame in range(16):
		await process_frame
		if current_scene != null and current_scene.scene_file_path == "res://WaterPark.tscn": break
	if current_scene == null or current_scene.scene_file_path != "res://WaterPark.tscn":
		push_error("Portrait tap did not enter Water Park")
		quit(1)
		return
	await physics_frame
	var game = current_scene
	check(game.level_key() == "level2", "Levels menu entry did not load the Water Park")
	game.menu.hide()
	game.learned = 2
	game.ready_to_swing()
	check(game.title.text == "Water Park" and "840 m" in game.detail.text and
		"50 s" in game.detail.text and "70 s" in game.detail.text, "Water Park shows the wrong start card")
	game.begin()
	await physics_frame
	check(game.player.position.is_equal_approx(Vector3(0, 4.38, 0)), "Unexpected launch position")
	check(game.player.velocity.is_zero_approx(), "Rider must be stationary before a shot")
	var picture: Vector2 = game.camera.unproject_position(SPAWN_AIM)
	var initial: Dictionary = game.aim_hit(picture)
	check(game.reachable_hit(initial), "First shower is not reachable")
	if not initial.is_empty():
		var metres: float = game.player.position.distance_to(initial.position)
		check(metres > 30 and metres < 35, "First catch is outside its 30–35 m design band")
		print("first catch %.3f m" % metres)
	game.pointer_down(picture, 0)
	check(game.attached, "First catch did not attach through pointer_down")
	var first_anchor: Vector3 = game.anchor
	for i in range(60):
		await physics_frame
		game.pointer_move(Vector2(game.touch_start, game.touch_height + 65), 0)
	var hold_position: Vector3 = game.player.position
	var hold_velocity: Vector3 = game.player.velocity
	game.pointer_up(0, false)
	check(not game.attached, "First catch did not release through pointer_up")
	check(hold_position.distance_to(game.spawn_point) > 2.0, "First swing never displaced the rider")
	print("first hold anchor=", first_anchor, " position=", hold_position, " velocity=", hold_velocity)
	game.set_physics_process(false)
	game.mode = "play"
	game.waiting_for_first_shot = false
	for probe in PROBES:
		var counts: Array[int] = []
		# Sample early, normal, and late approach states, keeping each lane fixed.
		for lead in [-4.0, 0.0, 4.0]:
			var travel: Vector3 = Vector3(probe[2].x, 0, probe[2].z).normalized()
			game.player.position = probe[1] + travel * lead
			game.player.velocity = probe[2]
			game.chase.reset()
			for tick in range(45): game.update_camera(1.0)
			counts.append(count_aim(game, probe[3]))
		print(probe[0], " early/normal/late clear rays=", counts)
		check(counts[1] > 0, "%s has no valid normal aim sample" % probe[0])
	print("collision fingerprint ", collision_fingerprint(game))
	await verify_merge_holds(game)
	await verify_finish_and_restart(game)
	for issue in issues: push_error(issue)
	quit(0 if issues.is_empty() else 1)

func verify_merge_holds(game):
	var fixture := Vector3(214, 28, -310)
	for index in [2, 3]:
		var probe: Array = PROBES[index]
		game.set_physics_process(false)
		game.restart()
		game.waiting_for_first_shot = false
		game.player.position = probe[1]
		game.player.velocity = probe[2]
		game.chase.reset()
		for tick in range(45): game.update_camera(1.0)
		var tap: Vector2 = Vector2.INF
		for dy in [-2.0, -4.0, 0.0, 2.0]:
			for dx in [0.0, 2.0, -2.0, 5.0, -5.0]:
				if tap.is_finite(): break
				var p := fixture + Vector3(dx, dy, 0)
				if not game.camera.is_position_in_frustum(p): continue
				var candidate: Vector2 = game.camera.unproject_position(p)
				var hit: Dictionary = game.aim_hit(candidate)
				if game.reachable_hit(hit) and hit.position.distance_to(fixture) < 10.0:
					tap = candidate
		check(tap.is_finite(), "%s could not find an actual touch point" % probe[0])
		if not tap.is_finite(): continue
		game.pointer_down(tap, 0)
		check(game.attached, "%s could not attach with portrait touch" % probe[0])
		game.set_physics_process(true)
		for tick in 18:
			await physics_frame
			game.pointer_move(Vector2(game.touch_start, game.touch_height + 55), 0)
		check(game.mode == "play" and game.attached, "%s snagged after the catch" % probe[0])
		game.pointer_up(0, false)
		check(not game.attached, "%s did not release" % probe[0])
		print(probe[0], " actual hold/release speed %.2f m/s" % game.player.velocity.length())

func verify_finish_and_restart(game):
	# Reproduce the last few metres in flight, to exercise the real finish
	# trigger, landing, result card, and replay handler without a bot route.
	game.restart()
	game.waiting_for_first_shot = false
	game.player.position = game.goal + Vector3(0, 1, -12)
	game.player.velocity = Vector3(0, 0, 24)
	game.set_physics_process(true)
	for i in range(110):
		await physics_frame
		if game.roll_secured: break
	check(game.roll_secured, "Crossing the physical finish at speed did not award the roll")
	for i in range(200):
		await physics_frame
		if game.mode == "end": break
	check(game.mode == "end", "Finish never reached its results card")
	game.begin()
	check(game.mode == "play" and not game.roll_secured and not game.attached,
		"Play again after winning did not reset to a playable state")
	# Force only the approach state over an otherwise empty part of the
	# pool; stock water/impact processing must handle the actual crash.
	game.waiting_for_first_shot = false
	game.player.position = Vector3(-40, -14.6, -40)
	game.player.velocity = Vector3(0, -10, 0)
	for i in range(80):
		await physics_frame
		if game.mode == "crash": break
	check(game.mode == "crash", "Water fall did not enter a wipeout")
	for i in range(250):
		await physics_frame
		if game.mode == "end": break
	check(game.mode == "end", "Water wipeout never reached its results card")
	game.begin()
	check(game.mode == "play" and game.player.position.is_equal_approx(game.spawn_point)
		and game.waiting_for_first_shot, "Play again after a wipeout did not reset to spawn")
	print("finish and wipeout replay checks complete")

func count_aim(game, fixture: Vector3) -> int:
	var available := 0
	# Requiring the actual target hit matters: a pole or another shape in
	# foreground is not accepted even if there is something within range.
	for dx in [-5.0, -2.0, 0.0, 2.0, 5.0]:
		for dy in [-4.0, -2.0, 0.0, 2.0]:
			for dz in [-2.0, 0.0, 2.0]:
				var p := fixture + Vector3(dx, dy, dz)
				if not game.camera.is_position_in_frustum(p): continue
				var hit: Dictionary = game.aim_hit(game.camera.unproject_position(p))
				if game.reachable_hit(hit) and hit.position.distance_to(fixture) < 10.0:
					available += 1
	return available

func collision_fingerprint(game) -> String:
	var entries: Array[String] = []
	for item in game.find_children("*", "StaticBody3D", true, false):
		var body := item as StaticBody3D
		for child in body.get_children():
			if child is not CollisionShape3D: continue
			var shape: Shape3D = child.shape
			var dimensions := str(shape.get_debug_mesh().get_aabb()) if shape else "-"
			if shape is ConcavePolygonShape3D:
				dimensions += "/%s" % hash(shape.get_faces())
			entries.append("%d|%d|%s|%s|%s" % [body.collision_layer, body.collision_mask,
				str(child.global_transform), shape.get_class() if shape else "-", dimensions])
	entries.sort()
	return "%d bodies; %s" % [entries.size(), "\n".join(entries).sha256_text()]
