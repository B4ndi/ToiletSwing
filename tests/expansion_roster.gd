extends SceneTree
## Test the shipped Levels menu, not a hidden course selector. The fixture
## models a tester who already cleared Orbital and has untouched cosmetics.
const Progression := preload("res://CourseProgression.gd")
const CAREER := "user://career.cfg"
var failures := 0

func _initialize():
	call_deferred("run")

func require(check: bool, detail: String):
	if check: return
	failures += 1
	push_error(detail)

func tap(button: Button) -> void:
	for pressed in [true,false]:
		var e := InputEventScreenTouch.new()
		e.index = 0
		e.position = button.get_global_rect().get_center()
		e.pressed = pressed
		root.push_input(e, true)

func measure(course: Node, entry: Dictionary) -> void:
	if not course.has_method("prototype_spec") or not course.has_method("level_key"):
		require(false,"Script failed to load for " + entry.key)
		return
	var points: PackedVector3Array = course.route_points
	require(course.level_key() == entry.key and course.prototype.get("title") == entry.title,
		"Wrong roster title or key: " + entry.key)
	require(bool(course.prototype.get("custom_ground",false)) or bool(course.prototype.get("open_void",false)),
		"Default rectangular floor escaped into " + entry.key)
	require(points.size() >= 5 and course.route_length >= 110.0 and course.route_length < 1150.0,
		"Course is too small or lacks a measurable path: " + entry.key)
	var accumulated_angle := 0.0
	var previous := Vector3.ZERO
	for i in range(1,points.size()):
		var segment := (points[i]-points[i-1]).slide(Vector3.UP)
		if segment.length() < 9.0: continue
		var heading := segment.normalized()
		if not previous.is_zero_approx(): accumulated_angle += previous.angle_to(heading)
		previous = heading
	require(accumulated_angle >= deg_to_rad(23.0), "No meaningful turn sketched in " + entry.key)
	print(entry.key, ": ",roundi(course.route_length),"m, ",roundi(rad_to_deg(accumulated_angle)),"° combined course turns")

func run():
	root.size = Vector2i(390,844)
	require(not FileAccess.file_exists(CAREER),"Use an isolated replay save")
	if failures > 0:
		quit(1)
		return
	require(Progression.COURSES.size() == 50 and Progression.NEXT_TEN_START == 10 and Progression.NEXT_FIVE_START == 20 and Progression.NEW_COURSES_START == 25 and Progression.BATCH_35_START == 30 and Progression.BATCH_40_START == 35 and Progression.BATCH_45_START == 40 and Progression.BATCH_50_START == 45,"Expected 45 existing and five additional courses")
	var new_keys: Array[String] = []
	for entry: Dictionary in Progression.COURSES.slice(Progression.NEW_COURSES_START, Progression.BATCH_35_START):
		new_keys.append(entry.key)
	require(new_keys == ["mail_train", "backstage", "rainy_rooftops", "sushi_bar", "radio_array"], "Unexpected course order or save keys for courses 26–30")
	# The save keys are part of the upgrade contract, not display names.
	var batch_35_keys: Array[String] = []
	for entry: Dictionary in Progression.COURSES.slice(Progression.BATCH_35_START,Progression.BATCH_40_START):
		batch_35_keys.append(entry.key)
	require(batch_35_keys == ["bakery", "fossil_dig", "movie_backlot", "kite_beach", "after_hours_library"],
		"Unexpected course order or save keys for courses 31–35")
	var batch_40_keys: Array[String] = []
	for entry: Dictionary in Progression.COURSES.slice(Progression.BATCH_40_START,Progression.BATCH_45_START):
		batch_40_keys.append(entry.key)
	require(batch_40_keys == ["sewing_studio", "salt_flats", "skate_bowl", "phone_repair", "lantern_canal_market"],
		"Unexpected course order or save keys for courses 36–40")
	var batch_45_keys: Array[String] = []
	for entry: Dictionary in Progression.COURSES.slice(Progression.BATCH_45_START,Progression.BATCH_50_START):
		batch_45_keys.append(entry.key)
	require(batch_45_keys == ["dragon_parade", "ice_sculpture_trail", "paper_city_blueprint", "wind_up_toy_workshop", "lake_buoy_regatta"],
		"Unexpected course order or save keys for courses 41–45")
	var batch_50_keys: Array[String] = []
	for entry: Dictionary in Progression.COURSES.slice(Progression.BATCH_50_START):
		batch_50_keys.append(entry.key)
	require(batch_50_keys == ["giant_dog_groomer", "echo_cavern", "plumbing_dispatch_hq", "last_roll_warehouse", "royal_throne"],
		"Unexpected course order or save keys for courses 46–50")
	require(Progression.next_after("royal_throne").is_empty(), "Finale should not offer a nonexistent course")
	var boot := ConfigFile.new()
	boot.set_value("orbit","best_ms",29970)
	boot.set_value("player","coins",750)
	boot.set_value("player","pearls",4)
	boot.set_value("player","equipped","Original")
	require(boot.save(CAREER) == OK,"Could not seed career fixture")
	change_scene_to_file("res://GiantBathroom.tscn")
	await scene_changed
	for frame in 5: await process_frame
	var home := current_scene
	var next_button := home.menu.find_child("ContinueCourseButton",true,false) as Button
	require(next_button != null and next_button.text == "Continue: Neon Pinball","Tester with Orbital clear should see the new next course")
	for entry in Progression.COURSES.slice(Progression.NEXT_TEN_START):
		var button := home.menu.find_child(entry.key+"CourseButton",true,false) as Button
		require(button != null and button.disabled != (entry.key == "pinball"),"Incorrect initial lock: "+entry.key)
		require(ResourceLoader.exists(entry.scene),"Scene missing: "+entry.scene)
	if next_button != null:
		require(home.menu.scroller.get_global_rect().has_point(next_button.get_global_rect().get_center()),"Continue shortcut is not tappable in portrait")
		tap(next_button)
		for frame in 12: await process_frame
		require(current_scene != null and current_scene.scene_file_path == "res://expansion/Pinball.tscn" and
			current_scene.has_method("prototype_spec") and current_scene.mode == "pullback","Continue did not launch the first new course")
	if failures > 0:
		quit(1)
		return
	for entry: Dictionary in Progression.COURSES.slice(Progression.NEXT_TEN_START):
		change_scene_to_file(entry.scene)
		await scene_changed
		await process_frame
		measure(current_scene,entry)
	var preserved := ConfigFile.new()
	require(preserved.load(CAREER) == OK and preserved.get_value("orbit","best_ms",0) == 29970 and
		preserved.get_value("player","coins",0) == 750 and preserved.get_value("player","pearls",0) == 4,
		"Loading the expansion changed existing unlock, balance, or rewards")
	print("Expansion roster checks: ", failures, " failures")
	quit(0 if failures == 0 else 1)
