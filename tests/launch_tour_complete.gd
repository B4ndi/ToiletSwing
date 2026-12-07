extends SceneTree
## Freeze the 50-course upgrade and completed-campaign menu contract.
const Roster := preload("res://CourseProgression.gd")
const SAVE := "user://career.cfg"
var failures := 0

func _initialize() -> void:
	call_deferred("run")

func expect(ok: bool, detail: String) -> void:
	if not ok:
		failures += 1
		push_error(detail)

func run() -> void:
	root.size = Vector2i(375,667) if "--compact" in OS.get_cmdline_user_args() else Vector2i(390,844)
	if FileAccess.file_exists(SAVE):
		push_error("Run against an empty XDG_DATA_HOME.")
		quit(2)
		return
	var seed := ConfigFile.new()
	for entry: Dictionary in Roster.COURSES:
		seed.set_value(entry.key,"best_ms",26000)
	if seed.save(SAVE) != OK:
		quit(2)
		return
	var bytes := FileAccess.get_file_as_bytes(SAVE)
	change_scene_to_file("res://GiantBathroom.tscn")
	await scene_changed
	for i in 12: await process_frame
	var g := current_scene
	expect(Roster.COURSES.size() == 50 and g.cleared_courses.size() == 50,"Expected 50 genuine stored clears")
	expect(g.pearls == 50, "Loaded first-clear Pearl history did not include the entire tour")
	expect(Roster.next_after("royal_throne").is_empty(), "Finale is not the last course")
	var progress := g.menu.find_child("CampaignProgressCount",true,false) as Label
	expect(progress != null and progress.text == "50 / 50 cleared", "Completed tour count is missing")
	var replay := g.menu.find_child("ContinueCourseButton",true,false) as Button
	expect(replay != null and replay.text == "Replay: The Royal Throne" and replay.get_meta("course_key","") == "royal_throne",
		"Completed campaign must feature Replay of the finale, not a nonexistent course")
	expect(replay != null and g.menu.scroller.get_global_rect().has_point(replay.get_global_rect().get_center()),
		"Finale replay is outside the opening portrait viewport")
	expect(FileAccess.get_file_as_bytes(SAVE)==bytes,"Tour browsing mutated the old save")
	print("Tour complete at ",root.size,": ",failures," failures")
	quit(1 if failures else 0)
