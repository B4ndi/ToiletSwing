extends SceneTree
## Real wheel, roll, reveal, equip, relaunch. Fixture owns everything except
## Spooder Swing so the final random draw is guaranteed without mock signals.
const TARGET := "locker_r_spooder_swing"
var failures := 0
var shot := ""

func _initialize() -> void: call_deferred("run")

func check(ok: bool, reason: String) -> void:
	if not ok:
		failures += 1
		push_error(reason)

func frames(count := 6) -> void:
	for i in count: await process_frame

func button(name: String) -> Button:
	return current_scene.menu.find_child(name,true,false) as Button

func tap(b: Button) -> bool:
	if not is_instance_valid(b) or not b.is_visible_in_tree() or b.disabled: return false
	for down in [true,false]:
		var evt := InputEventScreenTouch.new()
		evt.pressed = down
		evt.position = b.get_global_rect().get_center()
		root.push_input(evt,true)
	await frames()
	return true

func run() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--picture="): shot = arg.trim_prefix("--picture=")
	if FileAccess.file_exists("user://career.cfg"):
		push_error("Use a new XDG_DATA_HOME.")
		quit(2)
		return
	root.size = Vector2i(390,844)
	change_scene_to_file("res://GiantBathroom.tscn")
	await scene_changed
	await frames()
	var g := current_scene
	for entry in g.skin_reward_entries():
		if entry.id == TARGET or g.skin_owns(entry.id): continue
		var owned: Array = g.owned_colours if entry.kind=="rider" else g.owned_toilet_skins
		owned.append(entry.id)
	g.wallet = 120
	g.skin_earned_coins = 120
	check(g.save_career(), "test fixture saved")
	check(g.skin_spin_odds().per_item == {TARGET:100.0}, "Spooder Swing is the only eligible prize")
	check(await tap(button("SkinsNavButton")), "open Skins from the album")
	check(await tap(button("SpinSkinButton")), "real portrait spin")
	check(g.skin_last_spin.get("id","") == TARGET and g.skin_owns(TARGET) and g.wallet == 0, "the exact grab cost and ownership were saved")
	if is_instance_valid(button("SkipSkinRevealButton")):
		check(await tap(button("SkipSkinRevealButton")), "skip still reveals the saved look")
	var prize: Node = g.menu.find_child("SkinPrizeReveal",true,false)
	check(prize != null and prize.get_meta("skin_id","")==TARGET, "show the saved Spooder Swing reveal")
	if not shot.is_empty() and DisplayServer.get_name()!="headless":
		await RenderingServer.frame_post_draw
		await RenderingServer.frame_post_draw
		check(root.get_texture().get_image().save_png(shot)==OK,"saved native game preview")
	check(await tap(button("EquipPrizeButton")), "equip the selected prize by touch")
	check(g.equipped == TARGET and g.rider.find_child("RiderEditionHat",true,false)!=null, "actual gameplay rig wears the cap")
	reload_current_scene()
	await scene_changed
	await frames()
	g = current_scene
	check(g.equipped == TARGET and g.skin_owns(TARGET) and g.wallet == 0, "Spooder Swing persists after relaunch")
	print("Spooder Swing on the real full-skin wheel: ",failures," failures")
	quit(0 if failures == 0 else 1)
