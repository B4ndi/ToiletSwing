extends SceneTree
## Exercises the shipped ClubMenu, widgets and touch dispatcher with a local
## game/save adapter. Run with --small or --literal to test narrower frames.
const Club := preload("res://ClubMenu.gd")
const Rewards := preload("res://PearlRewards.gd")
const Kit := preload("res://SwingTheme.gd")

class Career:
	extends RefCounted
	var pearls:=0
	var cleared_courses: Dictionary={}
	var enabled: Array[String]=[]
	var pearl_notice:=""
	var rejected:=false
	var attempts:=0
	var coins:=510
	var equipped:="Original"
	var toilet_skin:="Classic"
	var menu
	func chest_earned_balance()->int: return coins
	func pearl_reward_enabled(id: String)->bool:
		return id in enabled and Rewards.unlocked(id,pearls,cleared_courses)
	func toggle_pearl_reward(id: String)->bool:
		attempts+=1
		if not Rewards.unlocked(id,pearls,cleared_courses): return false
		pearl_notice="Couldn't save. Your cosmetics are unchanged." if rejected else ""
		if not rejected:
			if id in enabled: enabled.erase(id)
			else: enabled.append(id)
		menu.show_page("PearlCabinet")
		return not rejected

var menu:=Club.new()
var career:=Career.new()
var dims:=Vector2i(390,844)
var literal:=false
var check_dock:=false
var pictures:=""
var assertions:=0
var failures:=0

func _initialize() -> void:
	call_deferred("test")

func check(ok: bool, message: String) -> void:
	assertions+=1
	if not ok:
		failures+=1
		push_error(message)

func frames(n:=4) -> void:
	for i in n: await process_frame

func find(id: String) -> Node:
	return menu.find_child(id,true,false)

func page() -> void:
	menu.show_page("About")
	menu.show_page("PearlCabinet")
	await frames()

func tap(id: String) -> void:
	var b:=find(id) as Button
	check(is_instance_valid(b), "Present touch target: "+id)
	if not is_instance_valid(b): return
	if menu.scroller.is_ancestor_of(b):
		menu.scroller.ensure_control_visible(b)
		await frames()
	var pos:=b.get_global_rect().get_center()
	check(menu._menu_button_at(pos)==b, "Target not clipped or covered: "+id)
	for pressed in [true,false]:
		var evt:=InputEventScreenTouch.new()
		evt.index=0
		evt.position=pos
		evt.pressed=pressed
		root.push_input(evt,true)
	await frames()

func gesture(start: Vector2, amount: Vector2) -> void:
	var down:=InputEventScreenTouch.new()
	down.pressed=true
	down.position=start
	root.push_input(down,true)
	var drag:=InputEventScreenDrag.new()
	drag.position=start+amount
	drag.relative=amount
	root.push_input(drag,true)
	var up:=InputEventScreenTouch.new()
	up.pressed=false
	up.position=start+amount
	root.push_input(up,true)
	await frames()

func layout_checks() -> void:
	var sheet:=find("PearlCabinet") as VBoxContainer
	var sc:=menu.scroller.get_global_rect()
	var fits:=true
	var text_fits:=true
	for c:Control in sheet.find_children("*","Control",true,false):
		if not c.is_visible_in_tree(): continue
		var rect:=c.get_global_rect()
		if rect.position.x<sc.position.x-1 or rect.end.x>sc.end.x+1 or rect.size.x<1:
			fits=false
			printerr("Horizontal spill: ",c.name," ",rect," viewport ",sc)
		if c is Label and c.get_visible_line_count()<c.get_line_count():
			text_fits=false
			printerr("Cut label: ", c.name," ",c.text)
	check(fits,"Preview, shelf and copy all fit the portrait width")
	check(text_fits,"No label is vertically truncated")
	var shelf:=find("CabinetShelf") as GridContainer
	check(shelf.get_child_count()==4 and shelf.columns==2,"All four keepsakes have an inspectable shelf slot")
	for button:Button in shelf.get_children():
		check(not button.disabled and button.get_global_rect().size.y>=56 and button.accessibility_name.begins_with("Preview"),
			"Large accessible preview even when locked: "+button.name)

func capture(tag: String) -> void:
	if pictures.is_empty() or DisplayServer.get_name()=="headless": return
	await RenderingServer.frame_post_draw
	var frame:=root.get_texture().get_image()
	check(frame.get_size()==dims and frame.save_png(pictures.path_join(tag+".png"))==OK,"Native picture "+tag)

func test() -> void:
	if not Rewards.CABINET_ENABLED:
		print("Pearl Cabinet parked. Use the pearl_feature_parked test.")
		quit(0)
		return
	for arg in OS.get_cmdline_user_args():
		if arg=="--small": dims=Vector2i(375,667)
		if arg=="--literal": literal=true
		if arg=="--check-dock": check_dock=true
		if arg.begins_with("--pictures="): pictures=arg.trim_prefix("--pictures=")
	root.size=dims
	if literal: root.content_scale_mode=Window.CONTENT_SCALE_MODE_DISABLED
	root.add_child(menu)
	menu.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	menu.game=career
	menu.theme=Kit.make_theme()
	career.menu=menu
	if check_dock:
		menu.show_page("About")
		await frames()
		await tap("PearlCabinetButton")
	else: await page()
	check(menu.page=="PearlCabinet" and find("CabinetTitle")!=null,"Cabinet page routed in the actual menu")
	check((find("CabinetLifetimePearls") as Label).text=="0 Pearls","Lifetime balance visible")
	check(menu.pearl_preview_id=="enamel_nameplate" and "5 more Pearls" in find("PearlNextMilestone").text,
		"Fresh cabinet opens on the next milestone")
	check(menu.scroller.get_global_rect().has_point((find("PearlPreviewTitle") as Control).get_global_rect().get_center()),
		"Next sample title and progress start above the fold")
	layout_checks()
	await capture("pearl-cabinet-fresh")
	for id in Rewards.IDS:
		await tap("PearlPreview_"+id)
		check(find("LargePearlSample").sample==id and find("PearlPreviewTitle").text==Rewards.ITEMS[id].name,
			"Distinct locked sample and name for "+id)
		check(find("PearlToggle")==null and find("PearlPreviewLock")!=null,
			"Locked sample "+id+" never offers an equip or purchase")
		check(find("PearlPreview_"+id).get_meta("preview_selected"),"Visually distinct selected slot")
		layout_checks()
	check(career.attempts==0 and career.enabled.is_empty() and career.coins==510,"Browsing the whole shelf writes nothing")
	career.pearls=15
	await page()
	check(menu.pearl_preview_id=="pearl_cover" and "15 more Pearls" in find("PearlNextMilestone").text,
		"Returning player opens on their actual next reward")
	await tap("PearlPreview_pearl_bubbles")
	check(find("PearlToggle").text=="Turn on","Unlocked preview can be explicitly switched on")
	var before: int=career.attempts
	var toggle:=find("PearlToggle") as Button
	menu.scroller.ensure_control_visible(toggle)
	await frames()
	await gesture(toggle.get_global_rect().get_center(),Vector2(0,-24))
	check(career.attempts==before and career.enabled.is_empty(),"Swiping across the equip button cannot equip")
	await tap("PearlToggle")
	check(career.enabled==["pearl_bubbles"] and menu.pearl_preview_id=="pearl_bubbles" and find("PearlToggle").text=="Turn off",
		"One tap toggles one effect and retains its selected sample across rebuild")
	await tap("PearlPreview_enamel_nameplate")
	await tap("PearlToggle")
	check(career.enabled==["pearl_bubbles","enamel_nameplate"],"Nameplate and bubble trail can both be on")
	await tap("PearlToggle")
	check(career.enabled==["pearl_bubbles"] and career.pearls==15 and career.coins==510 and career.equipped=="Original" and career.toilet_skin=="Classic",
		"Turning one off leaves other cosmetics, wallet, lifetime Pearls and skins untouched")
	career.rejected=true
	await tap("PearlToggle")
	check(career.enabled==["pearl_bubbles"] and find("PearlToggle").text=="Turn on" and find("PearlSaveNotice").visible and
		find("PearlSaveNotice").text==career.pearl_notice,"Failed save leaves prior state and shows a visible message")
	career.rejected=false
	career.pearl_notice=""
	career.pearls=125
	for key in Rewards.LAUNCH_KEYS: career.cleared_courses[key]=true
	career.cleared_courses.erase("royal_throne")
	career.cleared_courses["future_extra"]=true
	await page()
	check(menu.pearl_preview_id=="royal_pearl" and "1 course left" in find("PearlNextMilestone").text and "49 / 50" in find("PearlPreviewLock").text
		and find("PearlToggle")==null,"49 actual courses plus an extra or legacy balance do not unlock Royal")
	career.cleared_courses["royal_throne"]=true
	await page()
	check("All four keepsakes unlocked" in find("PearlNextMilestone").text and menu.pearl_preview_id=="royal_pearl",
		"Complete release tour puts the Royal Pearl in the display window")
	await tap("PearlToggle")
	check(career.enabled==["pearl_bubbles","royal_pearl"] and "stamp" in find("PearlPreviewDescription").text.to_lower(),
		"Completion stamp / finish reward has independent explicit control")
	await capture("pearl-cabinet-royal")
	await tap("AboutButton")
	check(menu.page=="About" and find("PearlCabinet")==null,"Cabinet exits normally through the menu shell")
	menu.game=null
	career.menu=null
	menu.queue_free()
	await frames()
	print("Pearl Cabinet %s%s: %d/%d checks passed" % [dims," literal points" if literal else "",assertions-failures,assertions])
	quit(1 if failures else 0)
