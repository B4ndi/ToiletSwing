extends SceneTree


func _initialize():
	call_deferred("run")


func find_button(parent: Node, words: String) -> Button:
	for child: Button in parent.find_children("*", "Button", true, false):
		if child.text == words:
			return child
	return null


func tap_at(point: Vector2, pressed: bool):
	var tap := InputEventScreenTouch.new()
	tap.position = point
	tap.pressed = pressed
	root.push_input(tap, true)


func run():
	root.size = Vector2i(390, 844)
	var checked := 0
	for entry: Dictionary in preload("res://ClubMenu.gd").PLAYTEST_LEVELS:
		if not ResourceLoader.exists(entry.scene):
			continue
		change_scene_to_file("res://GiantBathroom.tscn")
		await scene_changed
		for n in 4:
			await process_frame
		var home = current_scene
		var launch := find_button(home.menu, "Playtest " + String(entry.title))
		if launch == null:
			push_error("Missing level selector button for " + String(entry.title))
			quit(1)
			return
		home.menu.scroller.ensure_control_visible(launch)
		for n in 3:
			await process_frame
		var point := launch.get_global_rect().get_center()
		if not home.menu.scroller.get_global_rect().has_point(point):
			push_error("Level button is offscreen for " + String(entry.title))
			quit(1)
			return
		tap_at(point, true)
		tap_at(point, false)
		for n in 16:
			await process_frame
			if current_scene != null and current_scene.scene_file_path == entry.scene:
				break
		var level = current_scene
		if level == null or level.scene_file_path != entry.scene or level.level_key() != entry.key or level.menu.visible:
			push_error("Portrait touch did not open " + String(entry.title))
			quit(1)
			return
		checked += 1
		print("PASS portrait menu → ", entry.title)
	print("playtest level menu checked=", checked)
	quit(0 if checked > 0 else 1)
