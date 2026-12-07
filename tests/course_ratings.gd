extends SceneTree

const Roster := preload("res://CourseProgression.gd")
const Ratings := preload("res://CourseRatings.gd")
const CAREER := "user://career.cfg"
var failures := 0
var checks := 0

func _initialize() -> void:
	call_deferred("run")

func expect(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error(message)

func scene(path: String) -> void:
	if change_scene_to_file(path) != OK:
		push_error("Could not load " + path)
		quit(2)
		return
	await scene_changed
	await process_frame
	await process_frame

func finish(g: Node, seconds: float) -> void:
	g.ready_to_swing()
	g.begin()
	g.race_seconds = seconds
	g.collect_roll()

func run() -> void:
	var old := ConfigFile.new()
	expect(not FileAccess.file_exists(CAREER), "Run in an empty user-data directory")
	if failures:
		quit(2)
		return
	old.set_value("player","coins",720)
	old.set_value("player","earned_coins",600)
	old.set_value("player","pearls",7)
	old.set_value("level1","best_ms",25000)
	old.set_value("level2","best_ms",60000)
	old.set_value("hotel","best_ms",8900)
	old.set_value("giant_dog_groomer","best_ms",15400)
	old.set_value("giant_dog_groomer","expanded_v1_best_ms",15400)
	old.set_value("laundry","best_ms",14000)
	old.set_value("laundry","expanded_v1_best_ms",14000)
	old.set_value("laundry","best_stars",2)
	old.set_value("level3","best_attempt",220.0)
	expect(old.save(CAREER)==OK,"Seed a 78.1 career")
	var original := FileAccess.get_file_as_bytes(CAREER)
	await scene("res://GiantBathroom.tscn")
	var g := current_scene
	expect(g.course_star_count("level1")==3 and g.course_star_count("level2")==2, "Backfill exact original-tier times")
	expect(g.course_star_count("hotel")==1 and g.course_star_count("giant_dog_groomer")==2,
		"Keep credit for an obsolete clear, and use the exact new-layout time where available")
	expect(g.course_star_count("laundry")==2, "Preserve an explicitly earned rank when thresholds differ")
	expect(g.course_star_count("level3")==0 and g.course_star_count("invalid")==0, "An attempt or missing course earns no stars")
	expect(g.wallet==720 and g.chest_earned_balance()==600 and g.pearls==7 and FileAccess.get_file_as_bytes(CAREER)==original,
		"Loading the map did not mutate progress or balances")
	for course: Dictionary in Roster.COURSES:
		await scene(course.scene)
		var rules: Array = Ratings.LIMITS[course.key]
		var level := current_scene
		expect(level.stars_for_time(rules[0])==3 and level.stars_for_time(rules[0]+1)==2
			and level.stars_for_time(rules[1])==2 and level.stars_for_time(rules[1]+1)==1,
			"Frozen compatibility snapshot matches the active 78.1 ranking for " + String(course.key))
	var rainy_path: String = Roster.COURSES[Roster.index_of("rainy_rooftops")].scene
	await scene(rainy_path)
	g = current_scene
	expect(g.launch_level(),"A real prior clear unlocked Rainy Rooftops")
	finish(g, 16.5)
	expect(g.reward_saved and g.course_star_count("rainy_rooftops")==2 and g.pearls==8,
		"First finish atomically persists its stars and one Pearl")
	await scene(rainy_path)
	g = current_scene
	expect(g.course_star_count("rainy_rooftops")==2,"Two stars survive a reload")
	finish(g, 22.0)
	expect(g.reward_saved and g.course_star_count("rainy_rooftops")==2 and g.pearls==8,
		"Slower replay does not downgrade stars or duplicate a Pearl")
	await scene(rainy_path)
	g = current_scene
	var wallet_before: int = g.wallet
	expect(DirAccess.make_dir_absolute(CAREER + ".tmp") == OK, "Block the temp write for a failed-save fixture")
	finish(g, 13.5)
	expect(not g.reward_saved and g.course_star_count("rainy_rooftops")==2 and g.wallet==wallet_before,
		"Failed save neither improves stars nor pays coins")
	expect(DirAccess.remove_absolute(CAREER + ".tmp") == OK, "Remove the blocked temp-write fixture")
	await scene(rainy_path)
	g = current_scene
	finish(g, 14.0)
	expect(g.reward_saved and g.course_star_count("rainy_rooftops")==3,"A better replay upgrades the rank")
	await scene("res://GiantBathroom.tscn")
	expect(current_scene.course_star_count("rainy_rooftops")==3 and current_scene.pearls==8,
		"Home sees the exact saved rank and original total")
	print("Course ratings: ",checks," checks, ",failures," failures.")
	quit(1 if failures else 0)
