extends SceneTree
## Test the load and existing atomic victory save, not an injected wallet.
const SAVE := "user://career.cfg"
const ROSTER := preload("res://CourseProgression.gd")
var failures := 0

func _initialize() -> void:
	call_deferred("run")

func require(ok: bool, reason: String) -> void:
	if not ok:
		failures += 1
		push_error(reason)

func finish_scene(game) -> void:
	game.ready_to_swing()
	game.begin()
	game.race_seconds = 26.0
	game.collect_roll()

func run() -> void:
	require(not FileAccess.file_exists(SAVE), "Use an empty Godot user-data directory")
	if failures:
		quit(2)
		return
	root.size = Vector2i(375,667)
	var old := ConfigFile.new()
	for course: Dictionary in ROSTER.COURSES.slice(0,5):
		old.set_value(course.key,"best_ms",18600)
	old.set_value("festival","best_ms",0)
	old.set_value("unknown_old_stage","best_ms",16000)
	old.set_value("player","coins",615)
	old.set_value("player","earned_coins",515)
	require(ROSTER.recovered_pearls(old,5)==5,"Missing Pearl field must recover all five unique clears")
	old.set_value("player","pearls",10)
	require(ROSTER.recovered_pearls(old,5)==10,"An older larger recorded balance must survive")
	old.set_value("player","pearls",1)
	require(ROSTER.recovered_pearls(old,5)==5,"A low value already saved by the old loader must be recoverable")
	old.erase_section_key("player","pearls")
	require(old.save(SAVE)==OK,"Write fixture")
	var original := FileAccess.get_file_as_bytes(SAVE)
	change_scene_to_file(ROSTER.COURSES[0].scene)
	await scene_changed
	var game := current_scene
	require(game.pearls==5 and game.wallet==615 and game.chest_earned_balance()==515,
		"Legacy known first clears, total and eligible balance are incorrect")
	require(FileAccess.get_file_as_bytes(SAVE)==original,"Loading or browsing the old career rewrote it")
	finish_scene(game)
	require(game.reward_saved and not game.first_bonus and game.pearls==5,
		"Replay must not grant a second Pearl")
	change_scene_to_file(ROSTER.campaign()[1].scene)
	await scene_changed
	game = current_scene
	require(game.pearls==5 and game.launch_level(),"Recovered career did not unlock the first unplayed course")
	finish_scene(game)
	require(game.reward_saved and game.first_bonus and game.pearls==6,"Next first clear must grant only the sixth Pearl")
	change_scene_to_file(ROSTER.COURSES[0].scene)
	await scene_changed
	game = current_scene
	require(game.pearls==6 and game.cleared_courses.size()==6 and game.course_is_unlocked("rainy_rooftops"),
		"Reopening must preserve the recovered and newly earned Pearl")
	var persisted := ConfigFile.new()
	require(persisted.load(SAVE)==OK and persisted.get_value("player","pearls",0)==6 and persisted.get_value("unknown_old_stage","best_ms",0)==16000,
		"Atomic victory save did not preserve existing data")
	print("Legacy pearl recovery: ",failures," failures")
	quit(int(failures>0))
