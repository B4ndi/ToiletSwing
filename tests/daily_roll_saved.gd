extends SceneTree

const Daily := preload("res://DailyRoll.gd")
const CAREER := "user://career.cfg"
const BATH := "res://GiantBathroom.tscn"
var failures := 0
var checks := 0

func _initialize() -> void:
	call_deferred("run")

func expect(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error(message)

func open_game() -> void:
	change_scene_to_file(BATH)
	await scene_changed
	for i in 5: await process_frame

func win(game: Node, seconds := 24.0) -> void:
	game.ready_to_swing()
	game.learned = 2
	game.begin()
	game.race_seconds = seconds
	game.collect_roll()

func run() -> void:
	root.size = Vector2i(375,667) if "--compact" in OS.get_cmdline_user_args() else Vector2i(390,844)
	if FileAccess.file_exists(CAREER):
		push_error("Use an empty data root")
		quit(2)
		return
	await open_game()
	var g := current_scene
	var date := Daily.today()
	var source := ConfigFile.new()
	var card := g.menu.find_child("DailyRollCard",true,false) as PanelContainer
	var play := g.menu.find_child("level1CourseButton",true,false) as Button
	expect(is_instance_valid(card) and card.is_visible_in_tree() and card.size.y < 60.0 and is_instance_valid(play)
		and g.menu.scroller.get_global_rect().has_point(play.get_global_rect().get_center()),"The Daily Roll sits below a still-tappable Play button")
	expect(not FileAccess.file_exists(CAREER) and g.daily_reward_quote().coins==20, "Viewing the card never pays or creates a save")
	var wallet0: int = g.wallet
	var earned0: int = g.chest_earned_balance()
	win(g)
	expect(g.reward_saved and g.wallet==wallet0+120 and g.chest_earned_balance()==earned0+120 and g.daily_earned_this_run==20 and g.pearls==1,
		"First qualifying win atomically pays ordinary coins and +20 Daily Roll")
	expect(source.load(CAREER)==OK and source.get_value("daily_roll","ledger",{}).get("claims")==1
		and source.get_value("daily_roll","ledger",{}).get("last_day")==date, "Wallet and day appear in the same saved record")
	await open_game()
	g = current_scene
	expect(g.daily_reward_quote().status==&"claimed","Reopening does not reset the daily stamp")
	var paid: int = g.wallet
	win(g,29.0)
	expect(g.reward_saved and g.wallet==paid+75 and g.daily_earned_this_run==0 and g.pearls==1,"A same-day replay still earns ordinary coins, not another day or Pearl")
	await open_game()
	g = current_scene
	expect(g.daily_reward_quote().claims==1, "Reload retained the old number of claimed days")
	source = ConfigFile.new()
	expect(source.load(CAREER)==OK, "Load a real win's save for the upgrade fixture")
	source.set_value("player","coins",880)
	source.set_value("player","earned_coins",660)
	source.set_value("daily_roll","ledger",{"last_day":date-3,"claims":6})
	expect(source.save(CAREER)==OK, "Seed a valid sixth claim with skipped days")
	await open_game()
	g = current_scene
	expect(g.daily_reward_quote().claims==6 and g.daily_reward_quote().coins==80, "Missing days does not erase the seventh-claim bonus")
	expect(DirAccess.make_dir_absolute(CAREER+".tmp")==OK,"Block a temporary save")
	win(g)
	expect(not g.reward_saved and g.wallet==880 and g.chest_earned_balance()==660 and g.daily_earned_this_run==0
		and g.daily_reward_quote().coins==80 and g.daily_reward_quote().claims==6,
		"Failure rolls back the base, bonus, count and timestamp together")
	expect(DirAccess.remove_absolute(CAREER+".tmp")==OK,"Restore file access")
	await open_game()
	g = current_scene
	win(g)
	expect(g.reward_saved and g.wallet==1060 and g.chest_earned_balance()==840 and g.daily_earned_this_run==80
		and g.wallet-g.chest_earned_balance()==220 and g.daily_reward_quote().claims==7,
		"Successful retry gives the full seventh-day bonus once and preserves paid coin separation")
	for i in 145: await physics_frame
	for i in 3: await process_frame
	var message := g.menu.find_child("DailyRollWinReward",true,false) as Label
	expect(g.menu.page=="Victory" and is_instance_valid(message) and "+80 coins" in message.text,
		"Victory shows the saved bonus, separately from ordinary course coins")
	await open_game()
	g = current_scene
	expect(g.daily_reward_quote().coins==0 and g.daily_reward_quote().claims==7,"Force-out/reload cannot pay the bonus a second time")
	source = ConfigFile.new()
	expect(source.load(CAREER)==OK, "Read saved bonus record")
	source.set_value("daily_roll","ledger",{"last_day":date+1,"claims":7})
	expect(source.save(CAREER)==OK, "Simulate a clock moved backward")
	await open_game()
	g = current_scene
	var prior: int = g.wallet
	expect(g.daily_reward_quote().status==&"clock","The existing anti-repeat stamp blocks date rollback")
	win(g)
	expect(g.reward_saved and g.wallet==prior+100 and g.daily_earned_this_run==0 and g.daily_reward_quote().claims==7,
		"Clock issues never block ordinary play or change past reward progress")
	print("Saved Daily Roll / ",root.size,": ",checks," checks, ",failures," failures.")
	quit(1 if failures else 0)
