extends SceneTree

const HOME := "res://GiantBathroom.tscn"
const PARK := "res://WaterPark.tscn"
var capture := ""


func _initialize():
	call_deferred("run")


func expect(ok: bool, message: String) -> bool:
	if not ok:
		push_error(message)
		quit(1)
	return ok


func portrait_tap(at: Vector2):
	for pressed in [true, false]:
		var event := InputEventScreenTouch.new()
		event.position = at
		event.pressed = pressed
		root.push_input(event, true)


func capture_frame(label: String):
	if capture.is_empty() or DisplayServer.get_name() == "headless":
		return
	await RenderingServer.frame_post_draw
	var result := root.get_texture().get_image().save_png(capture + "-" + label + ".png")
	expect(result == OK, "Screenshot write failed: " + label)


func run():
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--capture="): capture = arg.trim_prefix("--capture=")
	root.size = Vector2i(390, 844)
	var save := ConfigFile.new()
	if not expect(not FileAccess.file_exists("user://career.cfg"), "Use an empty Godot user-data directory"): return
	save.set_value("level1", "best_ms", 24000)
	save.set_value(preload("res://CourseProgression.gd").previous_on_path("level2"), "best_ms", 24000)
	if not expect(save.save("user://career.cfg") == OK, "Could not seed cleared Bathroom"): return
	for index in range(2):
		change_scene_to_file(HOME)
		await scene_changed
		for n in range(4): await process_frame
		var game = current_scene
		var label := "bathroom" if index == 0 else "park"
		var launch := game.menu.find_child("level%dCourseButton" % (index + 1), true, false) as Button
		if not expect(launch != null and not launch.disabled, "Missing actual portrait launch button: " + label): return
		game.menu.scroller.ensure_control_visible(launch)
		for n in range(3): await process_frame
		portrait_tap(launch.get_global_rect().get_center())
		if index == 1:
			for n in range(16):
				await process_frame
				if current_scene != null and current_scene.scene_file_path == PARK: break
		game = current_scene
		if not expect(game.scene_file_path == (HOME if index == 0 else PARK) and game.mode == "pullback",
			"Portrait tap failed to start the " + label + " intro."): return
		var prior: Transform3D = game.camera.transform
		var search_handoff := false
		var captured := 0
		var peaks := [0.20, 2.40, 3.72]
		var peak_step_angle := 0.0
		for frame in range(620):
			await physics_frame
			var cam: Camera3D = game.camera
			if game.mode == "pullback":
				var aim := -cam.basis.z
				var to_shitter := cam.position.direction_to(game.spawn_point + Vector3(-0.16, 0.68, 0.0))
				if not expect(aim.z > 0.85 and aim.dot(to_shitter) > 0.999,
					"Intro camera veered sideways in " + label): return
				var angle := prior.basis.get_rotation_quaternion().angle_to(cam.quaternion)
				peak_step_angle = maxf(peak_step_angle, angle)
				if captured < peaks.size() and game.clock >= peaks[captured]:
					await capture_frame("%s-%d" % [label, captured])
					captured += 1
			elif game.mode == "search" and not search_handoff:
				search_handoff = true
				if not expect(prior.origin.distance_to(cam.position) < 0.25 and
					prior.basis.get_rotation_quaternion().angle_to(cam.quaternion) < 0.08,
					"Visible jump from pullback into Shitter close-up: " + label): return
				await capture_frame(label + "-close")
			elif game.mode == "ready":
				break
			prior = cam.transform
		if not expect(search_handoff and game.mode == "ready" and peak_step_angle < 0.09,
			"Intro did not smoothly complete in " + label): return
		var ready_camera: Transform3D = game.camera.transform
		var start_button: Button = game.button
		portrait_tap(start_button.get_global_rect().get_center())
		if not expect(game.mode == "play" and ready_camera.is_equal_approx(game.camera.transform),
			"Intro changed stock camera when entering play: " + label): return
		print("PASS ", label, " backwards-facing 3.95s pullback → close-up → Start; peak interim camera turn ",
			snappedf(rad_to_deg(peak_step_angle), 0.01), " degrees per physics frame")
	quit()
