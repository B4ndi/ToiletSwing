extends SceneTree

const Tour := preload("res://CourseProgression.gd")
const CAREER := "user://career.cfg"
const BATH := "res://GiantBathroom.tscn"
var checks := 0
var failures := 0

func _initialize() -> void:
	call_deferred("run")

func expect(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error(label)

func open_scene(path: String) -> void:
	if change_scene_to_file(path) != OK:
		push_error("Could not load " + path)
		quit(2)
		return
	await scene_changed
	for i in 5: await process_frame

func finish(game: Node) -> void:
	game.ready_to_swing()
	game.learned = 2
	game.begin()
	game.race_seconds = 22.0
	game.collect_roll()

func tap(control: Control) -> void:
	for down: bool in [true,false]:
		var press := InputEventScreenTouch.new()
		press.position = control.get_global_rect().get_center()
		press.pressed = down
		root.push_input(press,true)
	for i in 4: await process_frame

func run() -> void:
	if not preload("res://PearlRewards.gd").CABINET_ENABLED:
		print("Pearl Cabinet parked. Use the pearl_feature_parked test.")
		quit(0)
		return
	root.size = Vector2i(375,667) if "--compact" in OS.get_cmdline_user_args() else Vector2i(390,844)
	expect(not FileAccess.file_exists(CAREER), "Run with an empty XDG_DATA_HOME")
	if failures:
		quit(2)
		return
	await open_scene(BATH)
	var game := current_scene
	expect(not game.pearl_reward_unlocked("enamel_nameplate") and not game.toggle_pearl_reward("enamel_nameplate"),
		"Fresh career cannot turn on a locked milestone")
	expect(not FileAccess.file_exists(CAREER), "Browsing and rejected toggle did not create a career")
	var entry := game.menu.find_child("PearlCabinetButton",true,false) as Button
	expect(is_instance_valid(entry) and entry.is_visible_in_tree(), "The campaign dock presents Pearls")
	if is_instance_valid(entry): await tap(entry)
	expect(game.menu.page == "PearlCabinet", "Actual portrait input opens the cabinet from the dock")

	var old := ConfigFile.new()
	for i in 4:
		old.set_value(Tour.PATH[i], "best_ms", 23000)
	old.set_value("player","coins",720)
	old.set_value("player","earned_coins",510)
	old.set_value("player","toilet_skins",["Classic","Duck Pond"])
	old.set_value("player","toilet_skin","Duck Pond")
	expect(old.save(CAREER)==OK, "Old fixture with four genuine clears")
	var fifth: String = Tour.campaign()[4].scene
	await open_scene(fifth)
	game = current_scene
	expect(game.pearls==4 and game.wallet==720 and game.toilet_skin=="Duck Pond", "Old progress, coins and equipment recovered")
	expect(game.launch_level(), "Fifth level uses the normal progression gate")
	finish(game)
	expect(game.reward_saved and game.pearls==5 and game.pearl_reward_unlocked("enamel_nameplate"),
		"The fifth first clear unlocks the nameplate atomically")
	await open_scene(fifth)
	game = current_scene
	finish(game)
	expect(game.pearls==5 and not game.first_bonus and game.pearl_reward_unlocked("enamel_nameplate"),
		"Replay cannot grant another Pearl")
	await open_scene(BATH)
	game = current_scene
	var old_wallet: int = game.wallet
	var old_earned: int = game.chest_earned_balance()
	expect(game.toggle_pearl_reward("enamel_nameplate"), "Equip an earned cosmetic without spending")
	expect(game.pearl_reward_enabled("enamel_nameplate") and game.pearls==5 and game.wallet==old_wallet
		and game.chest_earned_balance()==old_earned and game.toilet_skin=="Duck Pond","Equipping does not cost currency or replace a selected skin")
	await open_scene(BATH)
	game = current_scene
	expect(game.pearl_reward_enabled("enamel_nameplate") and game.menu.find_child("PearlEnamelNameplate",true,false)!=null,
		"The actual enamel masthead appears after reopening")
	expect(DirAccess.make_dir_absolute(CAREER+".tmp")==OK, "Block a save")
	expect(not game.toggle_pearl_reward("enamel_nameplate") and game.pearl_reward_enabled("enamel_nameplate") and not game.pearl_notice.is_empty(),
		"Failed save keeps the previous cosmetic")
	expect(DirAccess.remove_absolute(CAREER+".tmp")==OK, "Remove the test-only write obstacle")

	expect(old.load(CAREER)==OK, "Reuse legitimate career data")
	for course: Dictionary in Tour.COURSES: old.set_value(course.key,"best_ms",24000)
	old.set_value("pearl_cabinet","enabled",["enamel_nameplate","bogus","pearl_bubbles","pearl_cover","royal_pearl"])
	expect(old.save(CAREER)==OK, "Seed exact launch travel plus chosen effects")
	await open_scene(BATH)
	game = current_scene
	expect(game.pearls==50 and game.pearl_reward_enabled("royal_pearl") and not game.pearl_reward_enabled("bogus"),
		"Completion uses known course keys and discards unknown cosmetic IDs")
	expect(game.menu.find_child("RoyalPearlStamp",true,false)!=null, "Completion mark appears beside the current level")
	game.menu.show_page("SkinCollection")
	for i in 4: await process_frame
	var backdrop: Node = game.menu.find_child("AlbumPaper",true,false)
	expect(backdrop != null and backdrop.get("pearl_cover")==true, "The chosen cover is visible in the sticker album")
	var streak := game.get_node_or_null("CosmeticTrail")
	expect(streak != null and streak._selected_trail()=="pearl_bubbles", "The earned bubble effect is the selected trail")
	finish(game)
	var spray: Node3D = game.pearl_finish_effect
	for i in 24: await process_frame
	expect(is_instance_valid(spray) and spray.get_child_count()==15 and spray.find_children("*","CollisionObject3D",true,false).is_empty(),
		"Royal finish animates fifteen purely cosmetic pearls")
	game.restart()
	for i in 4: await process_frame
	expect(not is_instance_valid(spray),"Retry clears the finish effect")
	print("Persistent Pearl Cabinet / ",root.size,": ",checks," checks, ",failures," failures.")
	quit(1 if failures else 0)
