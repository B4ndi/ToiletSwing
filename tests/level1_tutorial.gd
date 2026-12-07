extends SceneTree
var failures := 0
var checks := 0
var pictures := ""

func _initialize() -> void: call_deferred("run")

func expect(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error(message)

func ticks(count: int) -> void:
	for i in count: await physics_frame
	await process_frame
	await process_frame

func touch(p: Vector2, down: bool, cancel := false) -> void:
	var e := InputEventScreenTouch.new()
	e.index = 0
	e.position = p
	e.pressed = down
	e.canceled = cancel
	root.push_input(e, true)

func drag(p: Vector2, id := 0) -> void:
	var e := InputEventScreenDrag.new()
	e.index = id
	e.position = p
	root.push_input(e, true)

func card_centered(g: Node, message: String) -> void:
	var c: Label = g.instruction
	expect(c.is_visible_in_tree() and c.text == message and c.mouse_filter == Control.MOUSE_FILTER_IGNORE
		and c.get_global_rect().get_center().distance_to(root.get_visible_rect().get_center()) < 2.0
		and c.get_line_count() == c.get_visible_line_count(), "Centered, fully visible and touch-through: %s / %s / %d:%d" % [message,c.get_global_rect(),c.get_visible_line_count(),c.get_line_count()])

func saved_step(g: Node) -> int:
	var f := ConfigFile.new()
	return int(f.get_value("controls", "completed", 0)) if f.load(g.PROGRESS) == OK else 0

func capture(name: String) -> void:
	if pictures.is_empty() or DisplayServer.get_name() == "headless": return
	await RenderingServer.frame_post_draw
	var frame := root.get_texture().get_image()
	expect(frame.save_png(pictures.path_join(name + ".png")) == OK, "Render " + name)

func run() -> void:
	var args := OS.get_cmdline_user_args()
	root.size = Vector2i(375,667) if "--compact" in args else Vector2i(390,844)
	for arg: String in args:
		if arg.begins_with("--pictures="): pictures = arg.trim_prefix("--pictures=")
	change_scene_to_file("res://GiantBathroom.tscn")
	await scene_changed
	await ticks(4)
	var g := current_scene
	expect(g.learned == 0, "Use an empty data directory")
	g.ready_to_swing()
	touch(g.button.get_global_rect().get_center(), true)
	touch(g.button.get_global_rect().get_center(), false)
	await ticks(15)
	var start: Vector3 = g.player.position
	var guide: Vector3 = g.spawn_point + Vector3(0,19.12,-28)
	var p: Vector2 = g.camera.unproject_position(guide)
	expect(g.mode == "play" and g.waiting_for_first_shot and g.race_seconds == 0.0, "Start waits at the platform")
	card_centered(g,g.ATTACH)
	await capture("01-touch-to-shoot")
	touch(p,true)
	await ticks(18)
	expect(g.attached and g.anchor.distance_to(guide) < 3.0 and g.rope.visible, "Touched the real first beam and established a rope")
	expect(g.player.position == start and g.player.velocity == Vector3.ZERO and g.race_seconds == 0.0, "The shot registers without advancing the race or swing")
	card_centered(g,g.DRAG)
	drag(p + Vector2(32,0))
	await ticks(4)
	expect(g.lesson == g.DRAG and g.player.position == start and saved_step(g) == 0, "Wrong axis can't dismiss rope lesson")
	touch(p,false,true)
	await ticks(3)
	expect(g.lesson == g.ATTACH and not g.attached and g.race_seconds == 0.0, "Lifted finger can reattach without softlocking or moving")
	touch(p,true)
	await ticks(12)
	await capture("02-change-rope-length")
	drag(p + Vector2(0,70),1)
	expect(g.lesson == g.DRAG, "The unrelated finger can't pass the lesson")
	drag(p + Vector2(0,75))
	var initial_rope: float = g.length_now
	await ticks(25)
	expect(g.lesson.is_empty() and g.learned == 1 and saved_step(g) == 1 and g.player.position != start and g.length_now < initial_rope, "Vertical drag resumes play, applies reel input and stores first lesson")
	touch(p,false)
	await ticks(4)
	var next: Vector2 = g.camera.unproject_position(guide + Vector3(2.0,0.0,0.0))
	touch(next,true)
	await ticks(18)
	expect(g.attached and g.tutorial_grips == 2, "Second successful live grab triggers steering lesson")
	card_centered(g,g.STEER)
	await capture("03-steer")
	var frozen: Vector3 = g.player.position
	var race: float = g.race_seconds
	drag(next + Vector2(0,38))
	await ticks(9)
	expect(g.lesson == g.STEER and g.player.position == frozen and g.race_seconds == race and saved_step(g) == 1, "Wrong axis leaves second swing and timer paused")
	touch(next,false)
	await ticks(6)
	expect(g.lesson == g.STEER and not g.attached and g.player.position == frozen, "Early release stays paused; regrip is available")
	touch(next,true)
	await ticks(4)
	drag(next + Vector2(-35,0))
	expect(g.lesson.is_empty() and g.steer < 0.0 and g.learned == 2 and saved_step(g) == 2, "Sideways swipe passes real steering and saves completion")
	await ticks(12)
	expect(g.player.position != frozen and g.race_seconds > race and not g.instruction.visible, "The game resumes without more lesson cards")
	touch(next,false)
	g.restart_button.pressed.emit()
	await ticks(5)
	expect(g.mode == "play" and g.player.position == start and g.lesson.is_empty(), "Retry doesn't teach completed lessons again")
	change_scene_to_file("res://GiantBathroom.tscn")
	await scene_changed
	await ticks(5)
	expect(current_scene.learned == 2, "Completed lessons survive a new scene")
	print("Touch tutorial ",root.size,": ",checks," checks, ",failures," failures.")
	quit(1 if failures else 0)
