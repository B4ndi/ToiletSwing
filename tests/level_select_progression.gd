extends SceneTree
## Use empty XDG_DATA_HOME: validates the real save/scene/menu before seeding legacy data.
const Progression := preload("res://CourseProgression.gd")
const CAREER := "user://career.cfg"

func _initialize(): call_deferred("run")

func check(ok: bool, message: String) -> bool:
	if not ok:
		push_error(message)
		quit(1)
	return ok

func find_button(parent: Node, caption: String) -> Button:
	for button: Button in parent.find_children("*", "Button", true, false):
		if button.text == caption: return button
	return null

func tap(button: Button):
	for pressed in [true, false]:
		var event := InputEventScreenTouch.new()
		event.position = button.get_global_rect().get_center()
		event.pressed = pressed
		root.push_input(event, true)

func load_home(index: int = 0):
	change_scene_to_file(Progression.campaign()[index].scene)
	await scene_changed
	for n in range(4): await process_frame

func roster_states(game, expected: Array) -> bool:
	expected = expected.duplicate()
	while expected.size() < Progression.campaign().size(): expected.append(false)
	for index in Progression.campaign().size():
		var course: Dictionary = Progression.campaign()[index]
		var button := game.menu.find_child(course.key + "CourseButton", true, false) as Button
		if not check(button != null and button.disabled != expected[index] and
			game.course_is_unlocked(course.key) == expected[index], "Incorrect menu/gate state: " + String(course.title)):
			return false
	return true

func run():
	root.size = Vector2i(390, 844)
	if not check(not FileAccess.file_exists(CAREER), "Use an empty Godot user-data directory"): return
	await load_home()
	var game = current_scene
	if not roster_states(game, [true, false, false, false, false]): return
	var locked := game.menu.find_child("level2CourseButton", true, false) as Button
	game.menu.scroller.ensure_control_visible(locked)
	for n in range(3): await process_frame
	tap(locked)
	locked.pressed.emit() # Even a direct activation must be gated.
	if not check(not game.launch_course("level2") and not game.launch_course("level5") and not game.launch_course("festival") and
		not game.launch_course("missing"), "Locked launch passed the shared gate"): return
	for n in range(3): await process_frame
	if not check(game == current_scene and game.mode == "home", "Locked button navigated"): return
	# Pretend a stale transition marker points to an inaccessible destination.
	set_meta("launch_selected_level", "level5")
	await load_home(Progression.PATH.find("level5"))
	if not check(current_scene.mode == "home" and not current_scene.launch_level(),
		"A direct scene transition started a locked course"): return
	await load_home()
	game = current_scene
	var first := game.menu.find_child("level1CourseButton", true, false) as Button
	tap(first)
	if not check(game.mode == "pullback", "First level failed a portrait touch"): return
	var earned := 0
	var daily_expected := maxi(0, int(preload("res://DailyRoll.gd").quote(null,preload("res://DailyRoll.gd").today()).coins))
	for index in Progression.campaign().size():
		var course: Dictionary = Progression.campaign()[index]
		if not check(game.level_key() == course.key, "Wrong course scene"): return
		game.ready_to_swing()
		game.begin()
		game.race_seconds = 24.0
		# Same ordinary roll collection and rewards path used by collision.
		game.collect_roll()
		for n in range(155): await physics_frame
		if not check(game.menu.page == "Victory" and game.reward_saved and game.first_bonus,
			"Real victory reward did not persist: " + String(course.title)): return
		earned += game.PAYOUT[game.stars_for_time(24000)] + (daily_expected if index == 0 else 0)
		if not check(game.daily_earned_this_run == (daily_expected if index == 0 else 0), "Daily reward must not repeat on the campaign chain"): return
		var save := ConfigFile.new()
		if not check(save.load(CAREER) == OK and save.get_value(course.key, "best_ms", 0) == 24000 and
			save.get_value("player", "pearls", 0) == index + 1 and save.get_value("player", "coins", 0) == earned,
			"Clear or first-win reward not preserved"): return
		var next := Progression.next_after(course.key)
		if next.is_empty():
			for button: Button in game.menu.find_children("*", "Button", true, false):
				if not check(not button.text.begins_with("Next:"), "Final victory exposes nonexistent next level"): return
			break
		var go := find_button(game.menu, "Next: " + String(next.title))
		if not check(go != null, "Missing next course from victory"): return
		game.menu.scroller.ensure_control_visible(go)
		for n in range(3): await process_frame
		tap(go)
		for n in range(16):
			await process_frame
			if current_scene != null and current_scene.scene_file_path == next.scene: break
		game = current_scene
		if not check(game != null and game.scene_file_path == next.scene and game.mode == "pullback",
			"Portrait Next did not open intro: " + String(next.title)): return
		var allowed: Array = []
		for slot in Progression.campaign().size(): allowed.append(slot <= index + 1)
		game.open_levels()
		if not roster_states(game, allowed): return
		print("PASS ", course.title, " unlocks ", next.title)
	await load_home()
	var all_unlocked: Array[bool] = []
	all_unlocked.resize(Progression.campaign().size())
	all_unlocked.fill(true)
	if not roster_states(current_scene, all_unlocked): return

	# A pre-gate profile cleared Cruise only. Preserve its real credit and rewards,
	# open its new successor Sushi, and keep unplayed Park and Crane locked.
	var legacy := ConfigFile.new()
	legacy.set_value("level4", "best_ms", 19500)
	legacy.set_value("level2", "best_attempt", 330.0)
	legacy.set_value("player", "coins", 1234)
	legacy.set_value("player", "pearls", 5)
	legacy.set_value("player", "toilet_skins", ["Classic", "Porcelain Pop"])
	legacy.set_value("player", "toilet_skin", "Porcelain Pop")
	legacy.set_value("store", "delivered", ["existing-item"])
	legacy.save(CAREER)
	var before := FileAccess.get_file_as_string(CAREER)
	await load_home()
	game = current_scene
	var sparse: Array = []
	for key: String in Progression.PATH: sparse.append(key in ["level1","level4","sushi_bar"])
	if not roster_states(game, sparse): return
	if not check(game.wallet == 1234 and game.pearls == 5 and game.toilet_skin == "Porcelain Pop" and
		game.transactions == ["existing-item"] and FileAccess.get_file_as_string(CAREER) == before,
		"Migration rewrote an existing save, balance, selection, or receipt"): return
	await load_home(Progression.PATH.find("level4"))
	game = current_scene
	if not check(game.best_ms == 19500 and game.launch_level(), "Previously cleared Cruise was not replayable"): return
	# Prior tester clears retain access but their short prototype times should
	# not beat a new record on an expanded course or earn a second first-clear bonus.
	legacy.set_value("festival", "best_ms", 7100)
	legacy.save(CAREER)
	await load_home(Progression.PATH.find("festival"))
	game = current_scene
	if not check(game.course_is_unlocked("laundry") and game.best_ms == 0 and game.launch_level(),
		"Old Festival clear, access, or revision-timed record is wrong"): return
	game.ready_to_swing()
	game.begin()
	game.race_seconds = 20.0
	game.collect_roll()
	var expanded := ConfigFile.new()
	if not check(expanded.load(CAREER) == OK and game.reward_saved and not game.first_bonus and
		game.pearls == 5 and game.best_ms == 20000 and expanded.get_value("festival", "best_ms") == 7100 and
		expanded.get_value("festival", "expanded_v1_best_ms") == 20000,
		"Expanded Festival clear rewrote old credit or granted a duplicate pearl"): return
	print("PASS all ", Progression.campaign().size(), " progression states, denied bypass, final cap, and both legacy save cases")
	quit()
