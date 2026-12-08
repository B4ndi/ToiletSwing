extends SceneTree

const Insets := preload("res://PhoneSafeArea.gd")
const Privacy := preload("res://AboutMenu.gd")
var failures := 0

func _initialize() -> void:
	call_deferred("run")

func check(ok: bool, why: String) -> void:
	if not ok:
		failures += 1
		push_error(why)

func frames() -> void:
	for i in 6: await process_frame

func press(b: Button) -> bool:
	if not is_instance_valid(b) or not b.is_visible_in_tree() or b.disabled: return false
	var point := b.get_global_rect().get_center()
	for state in [true,false]:
		var e := InputEventScreenTouch.new()
		e.pressed = state
		e.position = point
		root.push_input(e,true)
	await frames()
	return true

func run() -> void:
	check(Insets.from_rect(844, 844.0, 0, Rect2i(0,47,390,763)) == Vector2(47,34),
		"notch and home indicator are both excluded")
	check(Insets.from_rect(1688, 844.0, 12, Rect2i(0,106,780,1526)) == Vector2(47,34),
		"physical safe rectangle maps to canvas coordinates with window offset")
	check(Insets.from_rect(844, 844.0, 0, Rect2i()) == Vector2.ZERO,
		"invalid device inset doesn't displace controls")
	check(Privacy.POLICY_URL == "https://toilet-swing-support.lavishbench5.chatgpt.site/privacy/" and Privacy.SUPPORT_URL == "https://toilet-swing-support.lavishbench5.chatgpt.site/support/",
		"public privacy and support URLs are configured")
	for dims in [Vector2i(390,844),Vector2i(375,667)]:
		root.size = dims
		change_scene_to_file("res://GiantBathroom.tscn")
		await scene_changed
		await frames()
		var menu = current_scene.menu
		var about: Button = menu.find_child("AboutButton", true, false) as Button
		check(await press(about) and menu.page == "About", "privacy accessible from home on " + str(dims))
		var link: Button = menu.find_child("PrivacyPolicyLinkButton", true, false) as Button
		check(is_instance_valid(link) and link.is_visible_in_tree() and not link.disabled,
			"app exposes working privacy link without opening outside browser in test")
		var support: Button = menu.find_child("SupportLinkButton", true, false) as Button
		if support != null: menu.scroller.ensure_control_visible(support)
		await frames()
		check(is_instance_valid(support) and support.is_visible_in_tree() and not support.disabled
			and menu.scroller.get_global_rect().has_point(support.get_global_rect().get_center()),
			"app exposes a reachable support link")
		var licenses: Button = menu.find_child("LicensesButton", true, false) as Button
		if licenses != null: menu.scroller.ensure_control_visible(licenses)
		await frames()
		check(await press(licenses) and menu.find_child("LicenseTexts", true, false) != null,
			"open-source notices accessible in app")
		var level_button: Button = menu.find_child("PrivacyBackButton", true, false) as Button
		if level_button != null: menu.scroller.ensure_control_visible(level_button)
		await frames()
		check(await press(level_button) and menu.page == "Levels", "return from privacy to home")
	print("Release menu links, licenses, and safe insets: ",failures," failures")
	quit(0 if failures == 0 else 1)
