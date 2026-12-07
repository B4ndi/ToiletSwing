extends SceneTree
## Portrait touch gesture QA: no selecting from a release alone or a drag.
var failed := 0
var checks := 0
var dims := Vector2i(390, 844)

func _initialize() -> void:
	call_deferred("run")

func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failed += 1
		push_error(label)

func frames(n := 5) -> void:
	for i in n: await process_frame

func button(id: String) -> Button:
	return current_scene.menu.find_child(id,true,false) as Button

func phase(down: bool, p: Vector2, finger := 0, cancel := false) -> void:
	var e := InputEventScreenTouch.new()
	e.index = finger
	e.pressed = down
	e.canceled = cancel
	e.position = p
	root.push_input(e,true)

func drag(a: Vector2, b: Vector2, finger := 0) -> void:
	var e := InputEventScreenDrag.new()
	e.index = finger
	e.position = b
	e.relative = b-a
	root.push_input(e,true)

func tap(b: Button) -> void:
	var p := b.get_global_rect().get_center()
	phase(true,p)
	phase(false,p)
	await frames()

func current_choice() -> String:
	var card: Control = current_scene.menu.find_child("SkinPreview",true,false)
	return String(card.get_meta("skin_id","")) if is_instance_valid(card) else ""

func run() -> void:
	if "--small" in OS.get_cmdline_user_args(): dims = Vector2i(375,667)
	root.size = dims
	change_scene_to_file("res://GiantBathroom.tscn")
	await scene_changed
	var menu = current_scene.menu
	await frames()
	var skins: Button
	for b: Button in menu.find_children("*","Button",true,false):
		if b.text == "Skins" and not menu.scroller.is_ancestor_of(b): skins = b
	check(skins != null, "real bottom Skins navigation")
	if skins == null: quit(1); return
	await tap(skins)
	check(menu.page == "Skins", "exact tap opens Skins")
	await tap(button("CollectionTabButton"))
	check(current_choice() == "Original", "initial collection selection")
	var ocean: Button = button("SkinChoice_Ocean")
	if ocean == null: quit(1); return
	var rect: Rect2 = ocean.get_global_rect()
	var a := rect.get_center()
	check(menu.scroller.get_global_rect().has_point(a), "Ocean row in viewport")
	phase(false,a)
	await frames()
	check(current_choice() == "Original", "a release without press neither selects nor buys")
	phase(true, a-Vector2(30,0))
	phase(false, a)
	await frames()
	check(current_choice() == "Original", "the motion between press and release alone counts")
	phase(true, a)
	drag(a,a+Vector2(36,0))
	drag(a+Vector2(36,0),a)
	phase(false,a)
	await frames()
	check(current_choice() == "Original", "horizontal swipe back onto same tile does not select")
	var start_scroll: int = menu.scroller.scroll_vertical
	phase(true, a)
	drag(a,a-Vector2(0,72))
	phase(false,a-Vector2(0,72))
	await frames()
	check(menu.scroller.scroll_vertical > start_scroll + 40, "a swipe beginning on a skin still scrolls")
	check(current_choice() == "Original", "scroll release over other tile doesn't select")
	menu.scroller.scroll_vertical = 0
	await frames()
	a = button("SkinChoice_Ocean").get_global_rect().get_center()
	phase(true,a)
	phase(true,a+Vector2(1,0),1)
	phase(false,a+Vector2(1,0),1)
	phase(false,a)
	await frames()
	check(current_choice() == "Original", "two fingers cannot select or equip")
	phase(true,a)
	phase(true,a,1)
	phase(false,a)
	phase(true,a,2)
	phase(false,a,2)
	phase(false,a,1)
	await frames()
	check(current_choice() == "Original", "overlapping contacts remain suppressed until every finger lifts")
	phase(true,a)
	phase(false,a,0,true)
	phase(false,a)
	await frames()
	check(current_choice() == "Original", "canceled gesture cannot select on following release")
	phase(true,a)
	menu.show_page("SkinCollection")
	await frames()
	phase(false,button("SkinChoice_Ocean").get_global_rect().get_center())
	await frames()
	check(current_choice() == "Original", "a rebuilt page cannot inherit a held gesture")
	await tap(button("SkinChoice_Ocean"))
	check(current_choice() == "Ocean" and current_scene.equipped == "Original", "a clean tap selects without equipping")
	await tap(button("EquipSelectedSkinButton"))
	check(current_scene.equipped == "Ocean", "explicit tap allows equip")
	print("Portrait menu gestures ",dims,": ",checks," checks, ",failed," failures")
	quit(0 if failed==0 else 1)
