extends SceneTree
## 65.1 career migration smoke test, through the shipped portrait Levels menu.
const ROSTER := preload("res://CourseProgression.gd")
const SAVE := "user://career.cfg"
var failures := 0

func _initialize() -> void:
	call_deferred("run")

func require(ok: bool, reason: String) -> void:
	if ok: return
	failures += 1
	push_error(reason)

func tap(button: Button) -> void:
	for down in [true, false]:
		var touch := InputEventScreenTouch.new()
		touch.index = 0
		touch.position = button.get_global_rect().get_center()
		touch.pressed = down
		root.push_input(touch, true)

func run() -> void:
	root.size = Vector2i(375, 667)
	require(not FileAccess.file_exists(SAVE), "Must run with an isolated, empty save directory")
	if failures: quit(1); return
	var old_save := ConfigFile.new()
	for entry: Dictionary in ROSTER.COURSES.slice(0, ROSTER.NEW_COURSES_START):
		old_save.set_value(entry.key, "best_ms", 24000)
	old_save.set_value("player", "coins", 715)
	old_save.set_value("player", "pearls", 25)
	require(old_save.save(SAVE) == OK, "Unable to write old career fixture")
	var bytes := FileAccess.get_file_as_bytes(SAVE)
	change_scene_to_file("res://GiantBathroom.tscn")
	await scene_changed
	for frame in range(5): await process_frame
	var game := current_scene
	var entries: Array = ROSTER.COURSES.slice(ROSTER.NEW_COURSES_START, ROSTER.BATCH_35_START)
	require(entries.size() == 5, "Expected five new courses")
	for i in range(entries.size()):
		var entry: Dictionary = entries[i]
		var actual := game.menu.find_child(entry.key + "CourseButton", true, false) as Button
		var locked := not old_save.has_section_key(ROSTER.previous_on_path(entry.key),"best_ms")
		require(actual != null and actual.disabled == locked, "Incorrect 65.1 upgrade state for " + entry.key)
		if locked: require(not game.launch_course(entry.key), "Advanced course bypass: " + entry.key)
	require(FileAccess.get_file_as_bytes(SAVE) == bytes, "Inspecting the new roster mutated the existing save")
	var go := game.menu.find_child("ContinueCourseButton", true, false) as Button
	var next: Dictionary = ROSTER.campaign()[1]
	require(go != null and go.text == "Continue: Giant Dog Groomer", "Continue did not offer the first new-order stop")
	if go != null:
		require(game.menu.scroller.get_global_rect().has_point(go.get_global_rect().get_center()), "Continue button was offscreen on small portrait device")
		tap(go)
		for frame in range(20):
			await process_frame
			if current_scene != null and current_scene.scene_file_path == next.scene: break
		require(current_scene != null and current_scene.scene_file_path == next.scene and current_scene.get("mode") == "pullback", "Touch Continue did not launch Groomer intro")
	print("Batch 30: 65.1 save migration and small portrait menu; failures=", failures)
	quit(0 if failures == 0 else 1)
