extends SceneTree

func _initialize(): call_deferred("run")

func find_text(parent: Node, text: String, type: String) -> Control:
	for child: Control in parent.find_children("*", type, true, false):
		if child.text == text: return child
	return null

func tap_at(point: Vector2, pressed: bool):
	var tap := InputEventScreenTouch.new()
	tap.position = point
	tap.pressed = pressed
	root.push_input(tap, true)

func run():
	root.size = Vector2i(390, 844)
	change_scene_to_file(ProjectSettings.get_setting("application/run/main_scene"))
	await scene_changed
	await process_frame
	var bathroom = current_scene
	var hook := find_text(bathroom.menu, "840 m  ·  Long swings under crossing slides", "Label")
	var ok: bool = hook != null and bathroom.level_key() == "level1"
	bathroom.ready_to_swing()
	bathroom.begin()
	bathroom.race_seconds = 24.0
	bathroom.collect_roll()
	bathroom.end_run(true, "")
	for n in 4: await process_frame
	var next := find_text(bathroom.menu, "Next: Water Park", "Button")
	ok = ok and bathroom.menu.page == "Victory" and next != null
	ok = ok and find_text(bathroom.menu, "Play again", "Button") != null
	ok = ok and find_text(bathroom.menu, "Levels", "Button") != null
	if not ok:
		push_error("Bathroom victory or level card unexpectedly missing")
		quit(1)
		return
	var point := next.get_global_rect().get_center()
	if not bathroom.menu.scroller.get_global_rect().has_point(point):
		push_error("Next level button is offscreen at portrait resolution")
		quit(1)
		return
	tap_at(point, true)
	tap_at(point, false)
	for n in 16:
		await process_frame
		if current_scene != null and current_scene.scene_file_path == "res://WaterPark.tscn": break
	var park = current_scene
	ok = park != null and park.scene_file_path == "res://WaterPark.tscn"
	ok = ok and park.level_key() == "level2" and park.mode == "pullback" and not park.menu.visible
	if ok:
		park.menu.show_page("Victory")
		ok = find_text(park.menu, "Next: Water Park", "Button") == null
	print("Level cards and portrait victory touch handoff: ", ok)
	quit(0 if ok else 1)
