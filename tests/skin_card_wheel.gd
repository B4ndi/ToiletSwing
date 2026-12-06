extends SceneTree
## Run in an isolated XDG_DATA_HOME. Uses the real Godot portrait GUI and real
## touch release events, not signals from the test. Optional --pictures=DIR
## forces stills in a native Godot window; --small also exercises 375×667.
const Wheel := preload("res://SkinCardWheel.gd")
const Chest := preload("res://SkinChest.gd")
const Catalog := preload("res://SkinCatalog.gd")
const CAREER := "user://career.cfg"
const PIN := "locker_r_two_ply"
const SEED := 19

var failed := 0
var assertions := 0
var photos := ""
var screen_size := Vector2i(390,844)

func _initialize() -> void:
	call_deferred("run")

func expect(condition: bool, reason: String) -> void:
	assertions += 1
	if condition: return
	failed += 1
	push_error(reason)

func frames(count := 5) -> void:
	for i in count: await process_frame

func button(id: String) -> Button:
	return current_scene.menu.find_child(id,true,false) as Button

func touch(p: Vector2) -> void:
	for down in [true,false]:
		var event := InputEventScreenTouch.new()
		event.index = 0
		event.position = p
		event.pressed = down
		root.push_input(event,true)

func tap(target: Button, scroll := true) -> bool:
	if not is_instance_valid(target) or target.disabled or not target.is_visible_in_tree(): return false
	var menu = current_scene.menu
	await frames(2) # Let the rebuilt page restore its previous scroll first.
	if not is_instance_valid(target): return false
	if scroll: menu.scroller.ensure_control_visible(target)
	await frames(4)
	if not is_instance_valid(target): return false
	var p := target.get_global_rect().get_center()
	if scroll and not menu.scroller.get_global_rect().has_point(p): return false
	touch(p)
	await frames(4)
	return true

func nav(title: String) -> Button:
	var menu = current_scene.menu
	for b: Button in menu.find_children("*","Button",true,false):
		if b.text == title and not menu.scroller.is_ancestor_of(b): return b
	return null

func open_wheel_from_levels() -> void:
	expect(await tap(nav("Skins"),false),"Could not tap Skins in the live bottom nav")
	expect(await tap(button("SkinCardWheelEntry")),"Could not tap the actual Card Wheel entry")
	expect(current_scene.menu.page=="Chest","Wheel entry did not open the card wheel")

func read_config() -> ConfigFile:
	var cfg := ConfigFile.new()
	expect(cfg.load(CAREER)==OK,"Expected an atomic on-disk career at the current scene")
	return cfg

func open_home() -> void:
	change_scene_to_file("res://GiantBathroom.tscn")
	await scene_changed
	await frames()

func capture(stem: String) -> void:
	if photos.is_empty() or DisplayServer.get_name()=="headless": return
	RenderingServer.force_draw(false)
	RenderingServer.force_draw(false) # Flush the pinned SubViewport as well.
	var im := root.get_texture().get_image()
	expect(im != null and not im.is_empty() and im.get_size()==screen_size,"Wrong native viewport for "+stem)
	if im != null and not im.is_empty():
		expect(im.save_png(photos.path_join(stem+".png"))==OK,"Could not save native wheel "+stem)

func visible(id: String, gui: Control) -> void:
	var scroller: ScrollContainer = current_scene.menu.scroller
	expect(gui != null and gui.is_visible_in_tree(), id+" hidden")
	if gui == null: return
	var bounds := scroller.get_global_rect().grow(0.1)
	var rect := gui.get_global_rect()
	expect(bounds.encloses(rect),id+" not entirely in the first viewport: " + str(rect))
	expect(rect.size.x > 0.0 and rect.size.y > 0.0,id+" collapsed")

func displayed_awards() -> Array:
	var menu = current_scene.menu
	var shown: Array = []
	for i in 3:
		var tile: Control = menu.find_child("WheelAward%d"%i,true,false)
		if tile == null: continue
		shown.append(tile.get_meta("saved_card_id",""))
	return shown

func award_ids(pack: Dictionary) -> Array:
	var ids: Array = []
	for award in pack.awards: ids.append(award.id)
	return ids

func verify_settled_tiles(pack: Dictionary) -> void:
	var menu = current_scene.menu
	expect(displayed_awards()==award_ids(pack),"Receipt did not list the saved pin and draws in order")
	for i in pack.awards.size():
		var actual_card: Dictionary = pack.awards[i]
		var tile: Control = menu.find_child("WheelAward%d"%i,true,false)
		if tile == null: continue
		var shown_name: String = tile.find_child("CardSkinName",true,false).text
		var outcome: String = tile.find_child("CardOutcome",true,false).text
		expect(shown_name==Catalog.lookup(actual_card.id).name,"Presented card name differs from the saved card")
		var expected_outcome := "+1 ticket" if actual_card.result=="duplicate" else ("Unlocked" if actual_card.result=="unlock" else "%d / %d cards" % [actual_card.cards,actual_card.needed])
		expect(outcome==expected_outcome,"Displayed wrong card outcome for "+actual_card.id)

func verify_disc_math() -> void:
	var disc := Wheel.new()
	var weights: Dictionary = Chest.odds(Catalog.entries()).per_tier
	disc.configure(weights)
	expect(disc.bands.size()==5,"Wheel does not have all five wedges")
	for band in disc.bands:
		expect(absf((band.end-band.start)/TAU*100.0 - weights[band.tier])<.0001,"Wedge width embellishes odds for "+band.tier)
		disc.at = disc.final_offset(band.tier)
		expect(disc.tier_at_pointer()==band.tier,"Pointer cannot truthfully land on "+band.tier)
		expect(absf(angle_difference(0.0,disc.at + (band.start+band.end)*.5 + PI*.5))<.0001,"Pointer aimed for an edge instead of the center")
	disc.free()

func seeded() -> Dictionary:
	var fixture := ConfigFile.new()
	fixture.set_value("player","coins",620)
	fixture.set_value("player","earned_coins",360)
	fixture.set_value("player","pearls",7)
	fixture.set_value("player","equipped","Frostbite")
	fixture.set_value("player","toilet_skin","Duck Pond")
	fixture.set_value("player","colours",["Original","Ocean","Frostbite","locker_r_night_janitor"])
	fixture.set_value("player","toilet_skins",["Classic","Duck Pond"])
	fixture.set_value("store","delivered",["previous-pack"])
	fixture.set_value("orbit","best_ms",29970)
	fixture.set_value("locker","state",{"cards":{PIN:6,"locker_t_spin_cycle":5,"locker_t_koi_basin":1},"wildcards":2})
	# Existing 63.1 receipt has no wheel state; it should still reopen without animating.
	var awards := [{"id":"locker_t_koi_basin", "tier":"rare", "source":"wildcard", "result":"card", "cards":1, "needed":6, "ticket_delta":-3, "wildcards":2}]
	fixture.set_value("locker","last_open",{"awards":awards})
	expect(fixture.save(CAREER)==OK,"Could not write the isolated 63.1 save fixture")
	return {"awards":awards}

func run() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg == "--small": screen_size = Vector2i(375,667)
		if arg.begins_with("--pictures="): photos=arg.trim_prefix("--pictures=")
	root.size = screen_size
	if not photos.is_empty(): DirAccess.make_dir_recursive_absolute(photos)
	if FileAccess.file_exists(CAREER):
		push_error("Use a clean, disposable XDG_DATA_HOME")
		quit(1); return
	verify_disc_math()
	var legacy := seeded()
	await open_home()
	await open_wheel_from_levels()
	var g = current_scene
	expect(g.wallet==620 and g.skin_earned_coins==360 and g.pearls==7 and g.course_is_unlocked("pinball"),"The old wallet/career changed")
	expect(not g.menu.skin_wheel_revealing() and button("OpenSkinChestButton").disabled,"Old save was treated as a purchase or lacked a pin gate")
	verify_settled_tiles(legacy)

	# Inspect and pin the real Royal Flush item; on selection returning to
	# the wheel, the guaranteed name/progress and purchase sit above the fold.
	expect(await tap(button("ChooseFocusButton")),"Pin selector did not open")
	expect(await tap(button("FocusSkin_"+PIN)),"Could not inspect the actual Royal Flush collection item")
	expect(await tap(button("PinFocusedSkinButton")),"Could not pin the inspected skin")
	expect(g.skin_focus==PIN and g.menu.page=="Chest","Pin was not saved back to the wheel")
	var stage: Control = g.menu.find_child("WheelStage",true,false)
	visible("Wheel and exact tier odds",stage)
	visible("Buy",button("OpenSkinChestButton"))
	visible("Guaranteed pin",g.menu.find_child("PinnedSkinPreview",true,false))
	visible("Earned-coin disclosure",g.menu.find_child("WheelPurchaseDisclosure",true,false))
	for tier: String in Chest.TIERS:
		var label: Label = g.menu.find_child("WheelOdds_"+tier,true,false)
		visible(tier+" odds",label)
		expect(label.text=="%d%%" % Chest.TIER_WEIGHTS[tier],"Wrong probability printed for "+tier)
	capture("01-wheel-ready")
	expect(await tap(button("ViewSkinOddsButton")),"Exact per-item odds did not open")
	var exact: Control=g.menu.find_child("SkinOddsHeader",true,false)
	visible("Exact item odds heading",exact)
	var odds_text := PackedStringArray()
	for l: Label in g.menu.column.find_children("*","Label",true,false): odds_text.append(l.text)
	expect(odds_text.has("Two-Ply Pharaoh (Shitter): 0.75%") and odds_text.has("Spin Cycle (Toilet): 4%"),"Exact item disclosure absent or changed")
	g.menu.scroller.scroll_vertical=0
	await frames()

	var mirror_rng := RandomNumberGenerator.new()
	mirror_rng.seed = SEED
	g.skin_rng.seed = SEED
	var first := Chest.open_chest(g.skin_state,PIN,Catalog.entries(),g.skin_owned_ids(),mirror_rng)
	expect(first.awards[1].result=="unlock" and first.awards[2].result=="duplicate","Seed no longer proves both result types")
	var buy_pos := button("OpenSkinChestButton").get_global_rect().get_center()
	expect(await tap(button("OpenSkinChestButton")),"First purchase did not accept a touch")
	expect(g.menu.skin_wheel_revealing(),"Successful purchase showed no two-step reveal")
	expect(button("OpenSkinChestButton").disabled and button("RedeemSkinTicketsButton").disabled,"A commerce action was active while revealing")
	expect(displayed_awards()==[PIN,"",""],"Guaranteed pin and two unrevealed slots not staged correctly")
	expect(g.wallet==500 and g.skin_earned_coins==240 and g.skin_state==first.state and g.skin_rng.state==mirror_rng.state,"First purchase did not apply exactly one old-style transaction")
	var first_cfg := read_config()
	expect(first_cfg.get_value("locker","last_open",{}).get("awards",[])==first.awards and first_cfg.get_value("player","earned_coins")==240,"Cards not persisted before the cosmetic reveal")
	touch(buy_pos); touch(buy_pos)
	g.open_skin_chest()
	g.redeem_skin_wildcard()
	expect(g.wallet==500 and g.skin_rng.state==mirror_rng.state and g.skin_last_open.awards==first.awards,"Double tap or ticket trade disrupted a live spin")

	var live = g.menu.skin_wheel
	var seen: Array[Dictionary] = []
	live.draw_revealed.connect(func(index: int, award: Dictionary):
		seen.append({"number":index,"award":award.duplicate(),"tier":live.tier_at_pointer(),"offset":live.at})
	)
	capture("02-wheel-spinning")
	var first_still := false
	for tick in 290:
		if not live.revealing: break
		await process_frame
		if seen.size()==1 and not first_still:
			first_still = true
			capture("03-first-draw")
	expect(not live.revealing and seen.size()==2,"Wheel did not naturally reveal two draws")
	for landed in seen:
		var saved_award: Dictionary = first.awards[landed.number+1]
		expect(landed.award==saved_award and landed.tier==saved_award.tier and is_equal_approx(landed.offset,live.final_offset(saved_award.tier)),
			"An animated stop did not settle on the exact saved tier and card")
	expect(g.skin_rng.state==mirror_rng.state,"Cosmetic animation consumed randomness")
	verify_settled_tiles(first)
	visible("Saved cards after the wheel stops",g.menu.find_child("SkinWheelReceipt",true,false))
	capture("04-wheel-revealed")
	print("Wheel ",screen_size,": exact 45/28/16/8/3 arcs; two honest stops: ",seen.map(func(x): return x.tier),"; 120 earned charged once; unlocked Spin Cycle and +1 ticket.")

	var second := Chest.open_chest(g.skin_state,PIN,Catalog.entries(),g.skin_owned_ids(),mirror_rng)
	expect(await tap(button("OpenSkinChestButton")),"Second deliberate purchase did not register")
	visible("Skip button",button("SkipSkinWheelButton"))
	expect(await tap(button("SkipSkinWheelButton")),"Skip wasn't a real reachable touch target")
	expect(not g.menu.skin_wheel_revealing() and g.wallet==380 and g.skin_earned_coins==120 and g.skin_rng.state==mirror_rng.state,"Skip altered or delayed the committed result")
	verify_settled_tiles(second)
	expect(g.skin_last_open.awards==second.awards and g.skin_state==second.state,"Skip re-rolled or missed a card")

	var third := Chest.open_chest(g.skin_state,PIN,Catalog.entries(),g.skin_owned_ids(),mirror_rng)
	expect(await tap(button("OpenSkinChestButton")),"Third deliberate purchase did not register")
	expect(g.menu.skin_wheel_revealing() and g.wallet==260 and g.skin_earned_coins==0,"Third purchase charged multiple times or did not start")
	expect(await tap(nav("Levels"),false),"Leaving during a spin did not work")
	expect(g.menu.page=="Levels" and not g.menu.skin_wheel_revealing() and g.skin_last_open.awards==third.awards,"Leaving lost a receipt or left a reveal lock")
	if DisplayServer.get_name()!="headless": g.wind.stop(); OS.delay_msec(70)
	await open_home()
	g = current_scene
	await open_wheel_from_levels()
	expect(not g.menu.skin_wheel_revealing() and button("OpenSkinChestButton").disabled,"Reload replayed an old purchase or accepted only purchased coins")
	expect(g.wallet==260 and g.skin_earned_coins==0 and g.skin_state==third.state and g.skin_owns("locker_t_spin_cycle"),"Restart lost cards, balance or ownership")
	expect(g.equipped=="Frostbite" and g.toilet_skin=="Duck Pond" and g.pearls==7 and g.course_is_unlocked("pinball"),"Restart changed an old cosmetic or level unlock")
	verify_settled_tiles(third)
	visible("Saved cards after restart",g.menu.find_child("SkinWheelReceipt",true,false))
	capture("05-wheel-reopened")
	var frozen: int = g.skin_rng.state
	g.open_skin_chest()
	expect(g.skin_rng.state==frozen and g.skin_last_open.awards==third.awards and g.wallet==260 and not g.menu.skin_wheel_revealing(),"Insufficient earned coins changed saved result or RNG")
	expect(await tap(button("RedeemSkinTicketsButton")),"Earned duplicate tickets could not be traded")
	expect(g.wallet==260 and g.skin_earned_coins==0 and int(g.skin_state.wildcards)==0 and g.skin_owns(PIN),"Ticket trade no longer grants exactly one pinned card")
	expect(g.skin_last_open.awards.size()==1 and g.skin_last_open.awards[0].source=="wildcard" and not g.menu.skin_wheel_revealing(),"A ticket trade kicked off a paid wheel animation")
	expect(await tap(button("EquipFocusedSkinButton")),"Newly won pin cannot be equipped")
	expect(g.equipped==PIN,"Equip selected the wrong result")
	print("Wheel skip, navigation/reload, insufficient earned coins, legacy cosmetics, and ticket trade checked: ",assertions," checks, ",failed," failures.")
	if DisplayServer.get_name()!="headless": g.wind.stop(); OS.delay_msec(80)
	quit(0 if failed==0 else 1)
