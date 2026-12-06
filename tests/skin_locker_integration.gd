extends SceneTree

const Catalog := preload("res://SkinCatalog.gd")
const Chest := preload("res://SkinChest.gd")
const CAREER := "user://career.cfg"
var failed := 0

func _initialize(): call_deferred("run")

func expect(pass_check: bool, issue: String):
	if pass_check: return
	failed += 1
	push_error(issue)

func tap(b: Button) -> bool:
	if b == null or b.disabled: return false
	var menu = current_scene.menu
	menu.scroller.ensure_control_visible(b)
	for i in 5: await process_frame
	var p := b.get_global_rect().get_center()
	if not menu.scroller.get_global_rect().has_point(p): return false
	for pressed in [true,false]:
		var event := InputEventScreenTouch.new()
		event.index = 0
		event.pressed = pressed
		event.position = p
		root.push_input(event,true)
	for i in 4: await process_frame
	return true

func button_named(n: StringName) -> Button:
	return current_scene.menu.find_child(n, true, false) as Button

func open_home() -> void:
	change_scene_to_file("res://GiantBathroom.tscn")
	await scene_changed
	for i in 6: await process_frame

func run():
	root.size = Vector2i(390,844)
	if FileAccess.file_exists(CAREER):
		push_error("Use a clean XDG_DATA_HOME")
		quit(1); return
	var legacy := ConfigFile.new()
	legacy.set_value("player","coins",580)
	legacy.set_value("player","earned_coins",360)
	legacy.set_value("player","pearls",7)
	legacy.set_value("player","colours",["Original","Ocean","Frostbite"])
	legacy.set_value("player","toilet_skins",["Classic","Duck Pond"])
	legacy.set_value("player","equipped","Frostbite")
	legacy.set_value("player","toilet_skin","Duck Pond")
	legacy.set_value("orbit","best_ms",29970)
	legacy.set_value("store","delivered",["previous-test-pack"])
	expect(legacy.save(CAREER)==OK,"Could not seed wallet/cosmetics")
	await open_home()
	var g = current_scene
	expect(g.wallet == 580 and g.skin_earned_coins == 360 and g.pearls == 7,"Balance not preserved")
	expect(g.equipped == "Frostbite" and g.toilet_skin == "Duck Pond" and g.course_is_unlocked("pinball"),
		"Existing equip or unlock lost")
	g.menu.show_page("SkinCollection")
	for frame in 4: await process_frame
	var item: Dictionary = Catalog.entries("rider","common")[0]
	expect(await tap(button_named("FocusSkin_" + String(item.id))),"Could not select a skin by a portrait touch")
	expect(g.menu.page == "SkinCollection" and button_named("PinFocusedSkinButton") != null,"Selection didn't show a pin action")
	expect(await tap(button_named("PinFocusedSkinButton")),"Could not pin the previewed skin")
	expect(g.menu.page == "Chest" and g.skin_focus == item.id and button_named("OpenSkinChestButton") != null,"Pin didn't open the real chest page")
	var odds: Dictionary = g.skin_odds()
	expect(odds.ok and odds.per_item.size()==20 and is_equal_approx(odds.per_tier.royal_flush,3.0),"Odds differ from published pool")
	var opened := 0
	for n in 3:
		if g.skin_owns(item.id): break
		expect(await tap(button_named("OpenSkinChestButton")),"The buy button didn't accept a legal touch")
		opened += 1
		expect(g.skin_last_open.awards.size()==3 and g.skin_last_open.awards[0].source=="focus" and g.skin_last_open.awards[0].id==item.id,
			"Purchased chest missed its guarantee or random count")
		expect(await tap(button_named("SkipSkinWheelButton")),"Could not skip the saved card reveal by touch")
	expect(g.skin_owns(item.id) and opened > 0,"A pinned common failed its guaranteed unlock cap")
	expect(g.wallet==580-Chest.CHEST_PRICE*opened and g.skin_earned_coins==360-Chest.CHEST_PRICE*opened,
		"Wallet charged the wrong amount")
	expect(button_named("OpenSkinChestButton").disabled,"An owned focus can buy another chest")
	expect(await tap(button_named("EquipFocusedSkinButton")),"Newly unlocked cosmetic can't be equipped by touch")
	expect(g.equipped==item.id,"Equip selected the wrong skin")
	await open_home()
	g=current_scene
	expect(g.equipped==item.id and g.skin_owns(item.id) and g.skin_earned_coins==360-Chest.CHEST_PRICE*opened,
		"Restart lost equipped card skin or chest funds")
	expect(g.toilet_skin == "Duck Pond" and g.pearls == 7 and g.course_is_unlocked("pinball"),
		"Reload changed old cosmetics, pearl balance or progression")
	expect(g.cosmetic_trail._selected_trail().is_empty(), "Common cosmetic unexpectedly created a trail")
	var royal_toilet: Dictionary = Catalog.entries("toilet","royal_flush")[0]
	var old_collider_count: int = g.find_children("*","CollisionShape3D",true,false).size()
	var owned_before_preview: String = g.toilet_skin
	g.toilet_skin = royal_toilet.id
	g.apply_toilet_skin(g.rider, g.toilet_skin, true)
	expect(g.cosmetic_trail._selected_trail() == royal_toilet.id, "Top-tier toilet did not get a trail")
	expect(g.find_children("*","CollisionShape3D",true,false).size() == old_collider_count,
		"Applying a card skin changed gameplay collision")
	g.toilet_skin = owned_before_preview
	g.apply_toilet_skin(g.rider, g.toilet_skin, true)

	# The local fixture imitates the receipt handler, without App Store calls.
	var eligible: int = g.skin_earned_coins
	var total: int = g.wallet
	g.deliver_purchase({"productId":"com.b4ndi.toiletswing.coins250","transactionId":"test-only-new-pack","purchaseState":"purchased"})
	expect(g.wallet==total+250 and g.skin_earned_coins==eligible,"Bought coin pack became eligible for random pulls")
	g.deliver_purchase({"productId":"com.b4ndi.toiletswing.coins250","transactionId":"test-only-new-pack","purchaseState":"purchased"})
	expect(g.wallet==total+250 and g.skin_earned_coins==eligible,"Duplicate receipt granted more coins")

	# Simulate a disk failure without touching any actual user's save or money.
	var target: Dictionary = Catalog.entries("toilet","royal_flush")[0]
	g.menu.show_page("SkinCollection")
	g.pin_skin_focus(target.id)
	g.skin_earned_coins = Chest.CHEST_PRICE
	var state_before: Dictionary = g.skin_state.duplicate(true)
	var ownership: Array = g.skin_owned_ids().duplicate()
	var wallet_before: int = g.wallet
	var receipt_before: Dictionary = g.skin_last_open.duplicate(true)
	var made := DirAccess.make_dir_absolute(ProjectSettings.globalize_path(CAREER + ".tmp"))
	expect(made == OK,"Could not set up save failure")
	if made == OK:
		g.open_skin_chest()
		expect(g.wallet==wallet_before and g.skin_earned_coins==Chest.CHEST_PRICE and g.skin_state==state_before and g.skin_owned_ids()==ownership,
			"Failed atomic save lost coins, skin cards or prior ownership")
		expect(g.skin_last_open==receipt_before and not g.menu.skin_wheel_revealing(),
			"Failed transaction replaced the last receipt or kicked off a reveal")
		DirAccess.remove_absolute(ProjectSettings.globalize_path(CAREER + ".tmp"))
	print("Chest, portrait tap, rollback, old saves and receipt isolation: ",failed," failures")
	quit(0 if failed==0 else 1)
