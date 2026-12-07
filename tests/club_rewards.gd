extends SceneTree

func _initialize(): call_deferred("run")

func run():
	# Run under an isolated XDG_DATA_HOME. Seed an older wallet only in an empty profile.
	var legacy := ConfigFile.new()
	if FileAccess.file_exists("user://career.cfg"):
		push_error("Use an empty test profile")
		quit(1)
		return
	legacy.set_value("player","cash",125)
	legacy.save("user://career.cfg")
	change_scene_to_file(ProjectSettings.get_setting("application/run/main_scene"))
	await scene_changed
	var g=current_scene
	var ok: bool = g.menu.visible and g.mode == "home" and g.wallet == 125
	g.menu.show_page("Skins")
	g.choose_colour("Mint")
	ok = ok and g.equipped == "Original" and g.wallet == 125 and not "Mint" in g.owned_colours
	g.choose_colour("Mint")
	g.launch_level()
	ok = ok and g.mode == "pullback" and not g.menu.visible
	g.ready_to_swing()
	g.begin()
	g.race_seconds = 24
	g.collect_roll()
	g.collect_roll()
	g.end_run(true,"")
	ok = ok and g.menu.page == "Victory" and g.pearls == 1 and g.wallet == 245
	g.choose_colour("Pearl")
	g.restart()
	g.race_seconds = 30
	g.collect_roll()
	ok = ok and g.pearls == 1 and g.wallet == 320 and not g.first_bonus and not "Pearl" in g.owned_colours
	var receipt := {"productId":"com.b4ndi.toiletswing.coins250","transactionId":"test","purchaseState":"purchased"}
	g.deliver_purchase(receipt)
	reload_current_scene()
	await scene_changed
	g=current_scene
	g.deliver_purchase(receipt)
	ok = ok and g.wallet == 570 and g.equipped == "Original" and g.best_ms == 24000
	print("Level selection, locked skin guards, first clear, receipt dedupe and reload: ",ok)
	quit(0 if ok else 1)
