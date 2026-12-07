extends SceneTree
## A populated 70.1, 71.1, 72.1 or 73.1 save, with equips and a saved wheel result.
const ROSTER := preload("res://CourseProgression.gd")
const STAMP := preload("res://CourseStamp.gd")
const SAVE := "user://career.cfg"
const RIDER := "locker_r_spooder_swing"
const TOILET := "locker_t_moonlit_lotus"
var failures := 0

func _initialize() -> void:
	call_deferred("run")

func require(ok: bool, reason: String) -> void:
	if not ok:
		failures += 1
		push_error(reason)

func run() -> void:
	root.size = Vector2i(390,844) if "--tall" in OS.get_cmdline_user_args() else Vector2i(375,667)
	require(not FileAccess.file_exists(SAVE), "Use an isolated save directory")
	if failures: quit(2); return
	var args := OS.get_cmdline_user_args()
	var forty := "--batch40" in args
	var forty_five := "--batch45" in args
	var fifty := "--batch50" in args
	var split: int = ROSTER.BATCH_50_START if fifty else (ROSTER.BATCH_45_START if forty_five else (ROSTER.BATCH_40_START if forty else ROSTER.BATCH_35_START))
	var limit: int = ROSTER.COURSES.size() if fifty else (ROSTER.BATCH_50_START if forty_five else (ROSTER.BATCH_45_START if forty else ROSTER.BATCH_40_START))
	var build: String = "73.1" if fifty else ("72.1" if forty_five else ("71.1" if forty else "70.1"))
	var old := ConfigFile.new()
	old.set_value("player","coins",715)
	old.set_value("player","earned_coins",540)
	old.set_value("player","pearls",split)
	old.set_value("player","colours",["Original","Ocean",RIDER])
	old.set_value("player","toilet_skins",["Classic",TOILET])
	old.set_value("player","equipped",RIDER)
	old.set_value("player","toilet_skin",TOILET)
	old.set_value("locker","wheel_version",1)
	old.set_value("locker","last_skin",TOILET)
	var previous_art := STAMP.glyph("level1").get_image().get_data()
	var glyphs := {}
	for entry: Dictionary in ROSTER.COURSES.slice(split,limit):
		var hash := STAMP.glyph(entry.key).get_image().get_data().hex_encode().sha256_text()
		require(not glyphs.has(hash) and hash != previous_art.hex_encode().sha256_text(),"Sticker fallback or repetition: "+entry.key)
		glyphs[hash] = true
	for count: int in [split-1,split]:
		for i in count:
			var entry: Dictionary = ROSTER.COURSES[i]
			var time: int = 24000+i
			old.set_value(entry.key,"best_ms",time)
			if i >= ROSTER.NEXT_TEN_START:
				old.set_value(entry.key,"expanded_v1_best_ms",time)
				old.set_value(entry.key,"expanded_v1_best_attempt",320.0)
		require(old.save(SAVE) == OK, "Write "+build+" upgrade fixture")
		var bytes := FileAccess.get_file_as_bytes(SAVE)
		change_scene_to_file("res://GiantBathroom.tscn")
		await scene_changed
		for f in 6: await process_frame
		var game := current_scene
		var continue_button := game.menu.find_child("ContinueCourseButton",true,false) as Button
		require(game.cleared_courses.size()==count and game.wallet==715 and game.chest_earned_balance()==540 and game.pearls==split,
			build+" clears or currencies did not survive")
		require(game.equipped==RIDER and game.toilet_skin==TOILET and game.skin_owns(RIDER) and game.skin_owns(TOILET)
			and game.skin_last_spin.get("id","")==TOILET, build+" outfit/toilet ownership, equip or last spin changed")
		var expected_next: Dictionary = {}
		for candidate: Dictionary in ROSTER.campaign():
			if not old.has_section_key(candidate.key,"best_ms") and old.has_section_key(ROSTER.previous_on_path(candidate.key),"best_ms"):
				expected_next = candidate
				break
		require(continue_button!=null and not expected_next.is_empty() and continue_button.get_meta("course_key","")==expected_next.get("key",""), "Continue points to the first uncleared and available course in the new order")
		for slot in range(split, ROSTER.COURSES.size()):
			var entry: Dictionary = ROSTER.COURSES[slot]
			var row := game.menu.find_child(entry.key+"CourseButton",true,false) as Button
			var locked: bool = not old.has_section_key(entry.key,"best_ms") and not old.has_section_key(ROSTER.previous_on_path(entry.key),"best_ms")
			require(row!=null and row.disabled==locked and game.course_is_unlocked(entry.key)==(not locked),"Wrong launch state: "+entry.key)
			if locked: require(not game.launch_course(entry.key), "Locked course bypass: "+entry.key)
		require(FileAccess.get_file_as_bytes(SAVE)==bytes, "Browsing changed the upgrade save")
		if count == split and continue_button != null:
			var pos := continue_button.get_global_rect().get_center()
			require(game.menu.scroller.get_global_rect().has_point(pos), "Continue was not reachable in portrait")
			for pressed in [true,false]:
				var input := InputEventScreenTouch.new()
				input.index = 0
				input.position = pos
				input.pressed = pressed
				root.push_input(input,true)
			for f in 25:
				await process_frame
				if current_scene!=null and current_scene.scene_file_path==expected_next.scene: break
			require(current_scene!=null and current_scene.scene_file_path==expected_next.scene and current_scene.get("mode")=="pullback",
				"Touch Continue did not enter "+expected_next.title)
			require(FileAccess.get_file_as_bytes(SAVE)==bytes, "Entering new course changed the upgrade save")
	print(build," upgrade / ",root.size,": ",failures," failures")
	quit(0 if failures==0 else 1)
