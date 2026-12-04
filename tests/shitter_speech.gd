extends SceneTree

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	root.size = Vector2i(390, 844)
	var game = load("res://GiantBathroom.tscn").instantiate()
	root.add_child(game)
	await process_frame
	game.launch_level()
	var bubble = game.hud.get_parent().get_node("ShitterSpeech")
	var seen := {}
	var prompt := false
	var can_tap: bool = bubble.mouse_filter == Control.MOUSE_FILTER_IGNORE and bubble.caption.mouse_filter == Control.MOUSE_FILTER_IGNORE
	for frame in range(730):
		await process_frame
		if game.mode == "reveal":
			prompt = prompt or (game.hud.text == "FIND THE LAST ROLL" and not bubble.visible)
		if bubble.visible:
			var line: String = bubble.caption.text
			seen[line] = int(seen.get(line, 0)) + 1
			if game.hud.text == line or not bubble.get_viewport_rect().encloses(bubble.face):
				push_error("Duplicate or clipped dialogue: " + line)
				quit(1)
				return
		if game.mode == "ready":
			break
	print("SPEECH: mode=", game.mode, " lines=", seen, " reveal HUD=", prompt, " touch passthrough=", can_tap)
	var all_spoken := seen.has("PAPER…?") and seen.has("OH NO. EMPTY.") and seen.has("THE PLUNGER")
	var finished: bool = game.mode == "ready" and not bubble.visible
	game.mode = "search"
	game.clock = 0.5
	game.camera.look_at(game.camera.global_position - (game.silhouette.head.global_position - game.camera.global_position))
	bubble._process(0.0)
	print("SPEECH: behind-camera hidden=", not bubble.visible)
	quit(0 if all_spoken and finished and prompt and can_tap and not bubble.visible else 1)
