extends SceneTree
const Rewards := preload("res://PearlRewards.gd")
const SAVE := "user://career.cfg"
var checks := 0
var failures := 0

func _initialize() -> void:
	call_deferred("run")

func check(ok: bool, detail: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error(detail)

func open() -> Node:
	change_scene_to_file("res://GiantBathroom.tscn")
	await scene_changed
	for i in 6: await process_frame
	return current_scene

func run() -> void:
	root.size = Vector2i(375,667) if "--compact" in OS.get_cmdline_user_args() else Vector2i(390,844)
	if FileAccess.file_exists(SAVE):
		push_error("Run with a fresh XDG_DATA_HOME")
		quit(2)
		return
	var g := await open()
	check(not Rewards.CABINET_ENABLED, "Cabinet is disabled in the shipping scene")
	check(not g.menu.find_child("PearlCabinetButton",true,false) and not g.menu.find_child("CampaignPearlCount",true,false), "Fresh players see no pearl tab or count")
	check(not FileAccess.file_exists(SAVE), "Opening the menu never writes the career")
	g.menu.show_page("PearlCabinet")
	check(g.menu.page=="Levels", "Stale cabinet entry returns to Levels")
	var data := ConfigFile.new()
	data.set_value("player","pearls",32)
	data.set_value("player","coins",720)
	data.set_value("player","earned_coins",510)
	data.set_value("player","toilet_skins",["Classic","Duck Pond"])
	data.set_value("player","toilet_skin","Duck Pond")
	data.set_value("pearl_cabinet","enabled",["enamel_nameplate","pearl_cover","pearl_bubbles","royal_pearl"])
	check(data.save(SAVE)==OK,"Existing save fixture")
	g=await open()
	check(g.pearls==32 and g.pearl_equipped.size()==4 and g.wallet==720 and g.toilet_skin=="Duck Pond","Update retains old cabinet data, wallet and skin")
	for id in Rewards.IDS:
		check(not g.pearl_reward_enabled(id) and not g.toggle_pearl_reward(id),"Parked effect cannot run or be equipped: "+id)
	check(not g.menu.find_child("PearlEnamelNameplate",true,false),"No legacy nameplate on the map")
	g.ready_to_swing()
	g.learned=2
	g.begin()
	g.race_seconds=22.0
	g.collect_roll()
	for i in 150: await physics_frame
	for i in 4: await process_frame
	check(g.menu.page=="Victory" and g.reward_saved and g.wallet>720,"Victory saves the coin reward")
	var pearl_line := false
	for label: Label in g.menu.find_children("*","Label",true,false):
		if "+1 Pearl" in label.text: pearl_line=true
	check(not pearl_line and not is_instance_valid(g.pearl_finish_effect),"Victory has no pearl reward copy or effect")
	data=ConfigFile.new()
	check(data.load(SAVE)==OK and data.get_value("player","pearls",0)==33 and data.get_value("pearl_cabinet","enabled",[]).size()==4,"Saving a new clear preserves existing pearl data")
	print("Parked Pearl Cabinet / ",root.size,": ",checks," checks; ",failures," issues")
	quit(1 if failures else 0)
