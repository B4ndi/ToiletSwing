extends SceneTree
## Run with a new XDG_DATA_HOME. Optional --small and --pictures=DIR.
const CAREER := "user://career.cfg"
const PRICE := 500
const Catalog := preload("res://SkinCatalog.gd")
const LEGACY_CARDS := {"locker_r_pool_shift": 2, "locker_t_last_roll": 4, "garbage": 100}
var failures := 0
var checks := 0
var pictures := ""
var dims := Vector2i(390, 844)

func _initialize() -> void:
	call_deferred("run")

func expect(ok: bool, msg: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error(msg)

func frames(count := 6) -> void:
	for i in count:
		await process_frame

func button(id: String) -> Button:
	return current_scene.menu.find_child(id, true, false) as Button

func nav(title: String) -> Button:
	var menu = current_scene.menu
	for b: Button in menu.find_children("*", "Button", true, false):
		if b.text == title and not menu.scroller.is_ancestor_of(b): return b
	return null

func tap(b: Button, allow_scroll := false) -> bool:
	if not is_instance_valid(b) or b.disabled or not b.is_visible_in_tree(): return false
	var menu = current_scene.menu
	if allow_scroll and menu.scroller.is_ancestor_of(b):
		menu.scroller.ensure_control_visible(b)
		await frames()
	if not is_instance_valid(b): return false
	var p := b.get_global_rect().get_center()
	if menu.scroller.is_ancestor_of(b) and not menu.scroller.get_global_rect().has_point(p): return false
	for pressed in [true, false]:
		var event := InputEventScreenTouch.new()
		event.index = 0
		event.pressed = pressed
		event.position = p
		root.push_input(event, true)
	await frames()
	return true

func capture(name: String) -> void:
	if pictures.is_empty() or DisplayServer.get_name() == "headless": return
	for i in 2:
		RenderingServer.force_draw(false)
	var shot := root.get_texture().get_image()
	expect(shot.get_size() == dims and shot.save_png(pictures.path_join(name + ".png")) == OK, "native screenshot " + name)

func open_home() -> void:
	change_scene_to_file("res://GiantBathroom.tscn")
	await scene_changed
	await frames()

func read_save() -> ConfigFile:
	var c := ConfigFile.new()
	expect(c.load(CAREER) == OK, "career is readable")
	return c

func check_rarity_order(kind: String) -> void:
	var game = current_scene
	var pool: Array = game.skin_reward_entries(kind)
	for owned: bool in [true, false]:
		var shelf := "OwnedSkinGrid" if owned else "LockedSkinGrid"
		var grid := game.menu.find_child(shelf, true, false) as GridContainer
		var expected: Array[String] = []
		for tier: String in Catalog.TIERS:
			for item: Dictionary in pool:
				if item.tier == tier and game.skin_owns(item.id) == owned:
					expected.append("SkinChoice_" + String(item.id))
		var actual: Array[String] = []
		if grid != null:
			for child: Node in grid.get_children():
				actual.append(String(child.name))
		expect(not expected.is_empty() and actual == expected,
			"%s %s shows every sticker in rarity order, with stable ties" % [kind, shelf])

func run() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg == "--small": dims = Vector2i(375, 667)
		if arg.begins_with("--pictures="): pictures = arg.trim_prefix("--pictures=")
	if FileAccess.file_exists(CAREER):
		push_error("Use a new XDG_DATA_HOME")
		quit(1)
		return
	root.size = dims
	var old := ConfigFile.new()
	old.set_value("player", "coins", 551)
	old.set_value("player", "earned_coins", 331)
	old.set_value("player", "pearls", 7)
	old.set_value("player", "colours", ["Original", "Ocean", "Frostbite"])
	old.set_value("player", "toilet_skins", ["Classic", "Duck Pond"])
	old.set_value("player", "equipped", "Frostbite")
	old.set_value("player", "toilet_skin", "Duck Pond")
	old.set_value("store", "delivered", ["legacy-paid-pack"])
	old.set_value("locker", "state", {"cards": LEGACY_CARDS, "wildcards": 3})
	old.set_value("orbit", "best_ms", 29970)
	expect(old.save(CAREER) == OK, "legacy fixture")
	await open_home()
	var g = current_scene
	var migrated := read_save()
	expect(migrated.get_value("locker", "wheel_version") == 1 and not migrated.has_section_key("locker", "state"),
		"legacy cards and the one-time migration marker are replaced atomically")
	var credited: int = g.chest_earned_balance() - 331
	expect(credited == 168 and g.wallet == 551 + credited, "legacy credit is earned, bounded, and doesn't erase paid coins")
	expect(g.equipped == "Frostbite" and g.toilet_skin == "Duck Pond" and g.pearls == 7 and g.course_is_unlocked("salt_flats"),
		"migration keeps existing equips, pearls and clears")
	g.choose_colour("Mint")
	g.choose_colour("Pearl")
	g.choose_toilet_skin("Golden Throne")
	expect(g.equipped == "Frostbite" and g.toilet_skin == "Duck Pond" and g.pearls == 7 and g.wallet == 551 + credited
		and not g.skin_owns("Mint") and not g.skin_owns("Pearl") and not g.skin_owns("Golden Throne"),
		"no direct purchase through old coin and pearl callbacks")
	expect(await tap(nav("Skins")), "Skins opens from actual bottom nav")
	expect(g.menu.page == "Skins" and button("SpinSkinButton") != null, "Skins opens directly to spin")
	expect(nav("Shop") == null, "no paid pack storefront remains")
	var hidden_odds: Control = g.menu.find_child("SkinOddsPanel", true, false)
	expect(hidden_odds == null or not hidden_odds.is_visible_in_tree(), "odds not dumped into first screen")
	capture("01-spin")
	expect(await tap(button("ViewSkinOddsButton")), "odds open from first screen")
	var odds_panel: Control = g.menu.find_child("SkinOddsPanel", true, false)
	expect(odds_panel != null and odds_panel.is_visible_in_tree(), "odds are viewable before paying")
	capture("02-odds")
	expect(await tap(button("CloseSkinOddsButton")), "odds close")
	expect(await tap(button("CollectionTabButton")), "collection opens")
	expect(g.menu.page == "SkinCollection", "collection is a separate view")
	check_rarity_order("rider")
	expect(await tap(button("SkinChoice_Mint"), true), "can inspect a locked legacy skin")
	var locked_equip := button("EquipSelectedSkinButton")
	expect(locked_equip == null or locked_equip.disabled, "locked legacy skin cannot be bought/equipped from collection")
	capture("03-rider")
	expect(await tap(button("ToiletCategoryButton")), "toilet category reachable from rider preview")
	check_rarity_order("toilet")
	expect(g.menu.skin_collection_kind == "toilet", "category state uses toilet")
	expect(await tap(button("SkinChoice_Duck Pond"), true), "owned toilet present")
	capture("04-toilet")
	expect(await tap(button("TrailsButton"), true) and not g.trails_enabled, "collection trails setting works by touch")
	expect(g.menu.skin_collection_kind == "toilet" and await tap(button("TrailsButton"), true) and g.trails_enabled,
		"trail setting preserves the choice of category")
	await frames()
	g.menu.scroller.scroll_vertical = 0
	await frames()
	expect(await tap(button("SpinTabButton")), "return directly to spin")
	var blocked := button("SpinSkinButton")
	expect(g.chest_earned_balance() == 499 and g.wallet == 719 and blocked != null and blocked.disabled
		and blocked.text.contains("500 coins"), "499 earned coins cannot spin, even though paid balance brings the total to 719")
	var shortfall := g.menu.find_child("SkinSpinHint", true, false) as Label
	expect(shortfall != null and shortfall.text == "Earn 1 more from courses to spin.", "499 shows the one-coin shortfall")
	var save_499 := FileAccess.get_file_as_bytes(CAREER)
	var owns_499: Array = g.skin_owned_ids().duplicate()
	var rng_499: int = g.skin_rng.state
	if blocked != null:
		var p := blocked.get_global_rect().get_center()
		expect(g.menu.scroller.get_global_rect().has_point(p), "disabled spin is visible in portrait")
		for pressed in [true, false]:
			var e := InputEventScreenTouch.new()
			e.pressed = pressed
			e.position = p
			root.push_input(e, true)
		await frames()
	g.open_skin_spin()
	expect(g.wallet == 719 and g.chest_earned_balance() == 499 and g.skin_owned_ids() == owns_499
		and g.skin_last_spin.is_empty() and g.skin_rng.state == rng_499 and not g.menu.skin_wheel_revealing()
		and FileAccess.get_file_as_bytes(CAREER) == save_499,
		"both touch and the backend leave funds, prize, RNG and save alone at 499")
	g.skin_earned_coins += 1
	g.wallet += 1
	expect(g.save_career(), "set up the exact 500 earned balance")
	g.menu.show_page("Skins")
	await frames()
	var priced := button("SpinSkinButton")
	expect(g.chest_earned_balance() == 500 and g.wallet == 720 and priced != null and not priced.disabled and priced.text.contains("500 coins"),
		"500 earned coins enable the priced spin button before any charge")
	var cost_before: int = g.chest_earned_balance()
	var total_before: int = g.wallet
	var owned_before: Array = g.skin_owned_ids().duplicate()
	var published: Dictionary = g.skin_spin_odds()
	expect(published.per_item.size() == 62 and not published.per_item.has("Frostbite"), "only the 62 still-locked skins are in odds")
	g.skin_rng.seed = 273
	expect(await tap(button("SpinSkinButton")), "500 coin spin tappable without scrolling")
	var id: String = g.skin_last_spin.get("id", "")
	expect(not id.is_empty() and published.per_item.has(id) and not id in owned_before and g.skin_owns(id), "spin immediately grants one distinct full skin")
	expect(g.skin_owned_ids().size() == owned_before.size() + 1 and g.chest_earned_balance() == cost_before - PRICE and g.wallet == total_before - PRICE,
		"exactly one prize and one earned debit")
	var receipt := read_save()
	expect(g.chest_earned_balance() == 0 and g.wallet == 220 and receipt.get_value("player", "coins", -1) == 220
		and receipt.get_value("player", "earned_coins", -1) == 0 and receipt.get_value("store", "delivered", []) == ["legacy-paid-pack"],
		"exactly 500 earned coins are debited durably, leaving paid funds and old receipts intact")
	expect(g.menu.skin_wheel_revealing(), "paid spin animates")
	g.open_skin_spin() # A second entry while revealing must be ignored.
	expect(g.skin_last_spin.get("id", "") == id and g.wallet == total_before - PRICE, "double-spin guard")
	if not pictures.is_empty(): capture("05-spinning")
	if dims.x == 390:
		expect(await tap(button("SkipSkinRevealButton")), "can skip to the saved prize")
	else:
		for i in 220:
			if not g.menu.skin_wheel_revealing(): break
			await process_frame
		expect(not g.menu.skin_wheel_revealing(), "normal animation completes and reveals without input")
	await frames()
	var prize: Control = g.menu.find_child("SkinPrizeReveal", true, false)
	expect(prize != null and prize.get_meta("skin_id", "") == id, "wheel reveals the exact saved skin")
	capture("06-reveal")
	expect(await tap(button("EquipPrizeButton")), "equip prize directly")
	expect(id in [g.equipped, g.toilet_skin] and g.wallet == total_before - PRICE, "equip is free")
	await open_home()
	g = current_scene
	expect(id in [g.equipped, g.toilet_skin] and g.skin_last_spin.get("id", "") == id and g.wallet == total_before - PRICE,
		"equip, most recent prize and credit survive relaunch without a second migration")
	expect(await tap(nav("Skins")) and await tap(button("LastSkinButton")), "last prize reopens after reload")
	var reopened: Control = g.menu.find_child("SkinPrizeReveal", true, false)
	expect(reopened != null and reopened.get_meta("skin_id", "") == id, "reopened correct saved prize")
	expect(await tap(button("PrizeDoneButton")), "return to wheel after viewing prize")
	g.skin_earned_coins = PRICE
	g.wallet = 720
	expect(g.save_career(), "test fixture replenishes 500 earned coins before a simulated write failure")
	g.menu.show_page("Skins")
	await frames()
	var rng_before: int = g.skin_rng.state
	var save_before := FileAccess.get_file_as_bytes(CAREER)
	total_before = g.wallet
	cost_before = g.chest_earned_balance()
	owned_before = g.skin_owned_ids().duplicate()
	var made := DirAccess.make_dir_absolute(ProjectSettings.globalize_path(CAREER + ".tmp"))
	expect(made == OK, "isolated simulated disk failure")
	if made == OK:
		expect(await tap(button("SpinSkinButton")), "a real touch attempts to spend 500 before the simulated disk failure")
		expect(g.wallet == total_before and g.chest_earned_balance() == cost_before and g.skin_owned_ids() == owned_before
			and g.skin_last_spin.get("id", "") == id and g.skin_rng.state == rng_before and FileAccess.get_file_as_bytes(CAREER) == save_before,
			"failed save costs zero and preserves ownership, receipt, RNG, and existing save")
		expect(not g.menu.skin_wheel_revealing(), "failed save does not start a prize animation")
		DirAccess.remove_absolute(ProjectSettings.globalize_path(CAREER + ".tmp"))
	g.skin_earned_coins = 499
	g.wallet = 999
	g.menu.show_page("Skins")
	await frames()
	expect(button("SpinSkinButton") != null and button("SpinSkinButton").disabled, "paid balance cannot cover an earned-coin shortfall")
	g.open_skin_spin()
	expect(g.wallet == 999 and g.skin_last_spin.get("id", "") == id, "backend blocks paid coin spin too")
	await frames()
	capture("07-insufficient")
	var current: Array = g.skin_owned_ids()
	for item in g.skin_reward_entries():
		if item.id in current: continue
		if item.kind == "rider": g.owned_colours.append(item.id)
		else: g.owned_toilet_skins.append(item.id)
	g.skin_earned_coins = 500
	g.menu.show_page("Skins")
	await frames()
	expect(g.skin_spin_odds().per_item.is_empty() and button("SpinSkinButton") != null and button("SpinSkinButton").disabled
		and not button("SpinSkinButton").is_visible_in_tree() and button("CompleteCollectionButton") != null,
		"complete collection offers browsing, never another spin")
	g.open_skin_spin()
	expect(g.wallet == 999 and g.skin_last_spin.get("id", "") == id, "a complete collection cannot be charged by backend either")
	await frames()
	capture("08-complete")
	print("Skin reward wheel / real portrait taps ", dims, ": ", checks, " checks, ", failures, " failures")
	quit(0 if failures == 0 else 1)
