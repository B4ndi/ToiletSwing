extends SceneTree
## Drive actual wall, floor, and water impacts while checking the world-camera
## ray to the red passenger. Use isolated Godot user data.
const HOME := "res://GiantBathroom.tscn"
const PARK := "res://WaterPark.tscn"
var fails := 0
var capture := ""

func _initialize(): call_deferred("run")

func check(ok: bool, why: String):
	if not ok:
		push_error(why)
		fails += 1

func tap(button: Button):
	for held in [true, false]:
		var event := InputEventScreenTouch.new()
		event.position = button.get_global_rect().get_center()
		event.pressed = held
		root.push_input(event, true)

func find_button(menu: Node, words: String) -> Button:
	for button: Button in menu.find_children("*", "Button", true, false):
		if button.text == words: return button
	return null

func run():
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--capture="): capture = arg.trim_prefix("--capture=")
	if not capture.is_empty(): RenderingServer.render_loop_enabled = false
	root.size = Vector2i(390, 844)
	change_scene_to_file(HOME)
	await scene_changed
	await replay("bathroom-floor", Vector3(0, -7, -215), Vector3(0, -22, -8), false)
	await replay("bathroom-wall", Vector3(64, 5, -218), Vector3(23, -1, -4), false)
	change_scene_to_file(PARK)
	await scene_changed
	await replay("park-water", Vector3(52, -8, -210), Vector3(8, -18, -17), true)
	await replay("park-water-near-wall", Vector3(89, -8, -210), Vector3(3, -18, -12), true)
	quit(int(fails > 0))

func replay(label: String, pos: Vector3, speed: Vector3, wet: bool):
	var game = current_scene
	game.learned = 2
	game.restart()
	var clean_camera: Transform3D = game.camera.global_transform
	game.waiting_for_first_shot = false
	game.player.position = pos
	game.player.velocity = speed
	for i in range(80):
		await physics_frame
		if game.mode == "crash": break
	check(game.mode == "crash", label + ": no physical crash")
	if game.mode != "crash": return
	check(game.wreck_water.has_volume() == wet, label + ": wrong impact source")
	var effect: Node3D = game.wreck.get_node_or_null("LiquidImpact")
	check(is_instance_valid(effect) == wet, label + ": surface spray implied a fake water crash")
	if wet and is_instance_valid(effect):
		check(effect.get_child_count() == 5 and absf(effect.global_position.y - game.wreck_water.end.y) < 0.001,
			label + ": missing or misplaced directional spray/rings")
	check(game.rag_center != game.rag_head and game.rag_center.get_parent() == game.wreck and
		game.rag_head.get_parent() == game.wreck and not game.rider.visible, label + ": tracking intact model or wrong pieces")
	var max_distance := 0.0
	var least_distance := INF
	var max_center_error := 0.0
	var max_relative_step := 0.0
	var previous_offset := Vector3.INF
	var count := 0
	while count < 195 and game.mode == "crash":
		var focus: Vector3 = game.crash_focus()
		var cam: Camera3D = game.camera
		var offset := cam.global_position - focus
		max_distance = maxf(max_distance, offset.length())
		least_distance = minf(least_distance, offset.length())
		if previous_offset.is_finite():
			max_relative_step = maxf(max_relative_step, offset.distance_to(previous_offset))
		previous_offset = offset
		max_center_error = maxf(max_center_error, cam.unproject_position(focus).distance_to(root.get_visible_rect().get_center()))
		check(cam.is_position_in_frustum(game.rag_center.global_position), label + ": torso left frame")
		var obstruction: Dictionary = game.surface_hit(cam.global_position, focus, 1 | game.START_STALL_LAYER | game.PLUNGE_SURFACE_LAYER)
		check(obstruction.is_empty(), label + ": world geometry blocks Shitter")
		if wet:
			check(cam.global_position.y >= game.wreck_water.end.y + 0.18, label + ": underwater lens")
		if not capture.is_empty() and count in [10, 45, 100] and DisplayServer.get_name() != "headless":
			RenderingServer.force_draw()
			root.get_texture().get_image().save_png("%s-%s-%d.png" % [capture, label, count])
		count += 1
		await physics_frame
	check(game.mode == "end" and game.menu.page == "Wipeout", label + ": missing actual Wipeout")
	check(max_distance < 5.0 and least_distance > 1.0 and max_center_error < 65.0 and max_relative_step < 1.75,
		label + ": unstable or distant composition")
	var retry := find_button(game.menu, "Try again")
	check(retry != null, label + ": missing retry")
	if retry != null:
		for i in range(3): await process_frame
		game.menu.scroller.ensure_control_visible(retry)
		for i in range(3): await process_frame
		tap(retry)
		await physics_frame
		check(game.mode == "play" and game.rider.visible and game.player.collision_layer == 1 and
			not is_instance_valid(game.rag_center) and game.camera.global_transform.is_equal_approx(clean_camera),
			label + ": Retry did not restore ordinary riding or camera")
	print(label, ": ", count, " frames, distance ", snappedf(least_distance, 0.01), "–", snappedf(max_distance, 0.01),
		"m; max center error ", snappedf(max_center_error, 0.01), "px; max relative step ", snappedf(max_relative_step, 0.01), "m")
