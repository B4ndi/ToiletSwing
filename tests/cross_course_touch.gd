extends SceneTree
## Fresh-profile Android/iOS-style viewport input regression. Optional CLI width and height.
## Entry/clock, start, guarded miss, valid catch after miss, cancel, and Retry across the five courses.
const MAIN := "res://GiantBathroom.tscn"
const COURSES := [
	["level1", "Play level", "", "Giant Public Bathroom"],
	["level2", "Play level", "Play Water Park", "Water Park"],
	["level3", "Playtest Crane Yard", "", "Crane Yard"],
	["level4", "Playtest Cruise Ship", "", "Cruise Ship"],
	["level5", "Playtest Shopping Atrium", "", "Shopping Atrium"]
]
var failures := 0
func _initialize(): call_deferred("run")
func check(ok: bool, msg: String):
	if not ok:
		print("FAIL ", msg)
		failures += 1
func touch(p: Vector2, down: bool, canceled := false):
	var event := InputEventScreenTouch.new()
	event.index = 0
	event.position = p
	event.pressed = down
	event.canceled = canceled
	root.push_input(event, true)
func drag(p: Vector2, relative: Vector2):
	var event := InputEventScreenDrag.new()
	event.index = 0
	event.position = p
	event.relative = relative
	root.push_input(event, true)
func tap(p: Vector2):
	touch(p, true)
	touch(p, false)
func frames(n: int):
	for frame in range(n):
		await process_frame
func find_button(parent: Node, text: String, tip: String = "") -> Button:
	for button: Button in parent.find_children("*", "Button", true, false):
		if button.text == text and (tip.is_empty() or button.tooltip_text == tip):
			return button
	return null
func run():
	var sizes := OS.get_cmdline_user_args()
	root.size = Vector2i(390, 844) if sizes.is_empty() else Vector2i(int(sizes[0]), int(sizes[1]))
	for info in COURSES:
		change_scene_to_file(MAIN)
		await scene_changed
		await frames(4)
		var g = current_scene
		var button: Button = find_button(g.menu, info[1], info[2])
		if info[0] == "level2" and button == null:
			for candidate: Button in g.menu.find_children("*", "Button", true, false):
				if candidate.text == "Play level": button = candidate
		check(button != null, info[0] + " menu entry missing")
		if button == null: continue
		var scroller: ScrollContainer = g.menu.scroller
		var view := scroller.get_global_rect()
		# Real finger swipe, not an assigned scroll value.
		for trial in 3:
			if view.has_point(button.get_global_rect().get_center()): break
			var from := view.position + view.size * Vector2(.45, .84)
			var to := view.position + view.size * Vector2(.45, .24)
			touch(from, true)
			drag(to, to - from)
			touch(to, false)
			await frames(3)
		check(view.has_point(button.get_global_rect().get_center()), info[0] + " menu swipe could not reveal course")
		tap(button.get_global_rect().get_center())
		await frames(10)
		g = current_scene
		check(g.level_key() == info[0] and g.mode == "pullback" and not g.menu.visible, info[0] + " unexpected launch " + g.mode)
		if g.level_key() != info[0] or g.mode != "pullback": continue
		for i in 740:
			if g.mode == "ready": break
			await process_frame
		check(g.mode == "ready" and g.title.text == info[3], info[0] + " intro did not reach correct ready card")
		check(g.race_seconds == 0.0, info[0] + " intro charged race clock")
		g.learned = 2
		tap(g.button.get_global_rect().get_center())
		await frames(5)
		check(g.mode == "play" and g.race_seconds == 0.0 and g.waiting_for_first_shot and g.player.velocity.is_zero_approx(), info[0] + " waiting for the first touch consumed time or moved spawn")
		var rect: Rect2 = root.get_visible_rect()
		check(rect.encloses(g.race_bar.get_global_rect()) and rect.encloses(g.restart_button.get_global_rect()) and rect.encloses(g.home_button.get_global_rect()), info[0] + " clipped HUD")
		check(not g.race_bar.get_global_rect().intersects(g.restart_button.get_global_rect()), info[0] + " HUD overlaps Restart")
		var aim := Vector2.INF
		var miss := Vector2.INF
		for y in range(145, int(rect.size.y * .70), 8):
			for x in range(int(rect.size.x * .16), int(rect.size.x * .84), 8):
				var p := Vector2(x, y)
				var hit: Dictionary = g.aim_hit(p)
				if g.reachable_hit(hit):
					if not aim.is_finite(): aim = p
				elif not miss.is_finite() and g.lower_surface_catch(hit, p).is_empty():
					var clear_miss := true
					for ring in [1, 2]:
						for spoke in 8:
							var sample := p + Vector2.RIGHT.rotated(spoke * TAU / 8) * rect.size.x * .025 * float(ring)
							if rect.has_point(sample) and g.reachable_hit(g.aim_hit(sample)): clear_miss = false
					if clear_miss: miss = p
		check(aim.is_finite() and miss.is_finite(), info[0] + " no sampled hit or miss")
		if not aim.is_finite() or not miss.is_finite(): continue
		tap(miss)
		await frames(3)
		check(not g.attached and g.waiting_for_first_shot and g.race_seconds == 0.0 and g.aim_message_time > 0, info[0] + " missed touch unfreezes spawn/clock")
		touch(aim, true)
		check(g.attached, info[0] + " valid touch after miss did not catch")
		await frames(6)
		touch(aim, false, true)
		check(not g.attached and g.held == -2 and g.gesture_pointer == -2, info[0] + " cancel left input stuck")
		tap(g.restart_button.get_global_rect().get_center())
		await frames(5)
		check(g.mode == "play" and g.waiting_for_first_shot and g.race_seconds == 0.0 and g.player.position.is_equal_approx(g.spawn_point), info[0] + " portrait Retry did not reset to start")
		print(info[0], " actual touch complete; miss=", miss, " catch=", aim, " hud=", g.race_bar.get_global_rect(), " intro_clock=", g.race_seconds)
	quit(0 if failures == 0 else 1)
