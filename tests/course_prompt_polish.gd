extends SceneTree
## Check the shared HUD and sign visibility through the actual release scenes.
const Roster := preload("res://CourseProgression.gd")
const Ui := preload("res://SwingTheme.gd")
var failures := 0
var checks := 0
var hidden_signs := 0
var show_signs: Array[String] = []

func _initialize() -> void:
	call_deferred("run")

func expect(ok: bool, detail: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error(detail)

func settle() -> void:
	for frame in 4: await process_frame

func check_prompt(card: Label, game: Node, message: String, center_y := false) -> void:
	var rect := card.get_global_rect()
	var width := root.get_visible_rect().size.x
	var controls_bottom: float = maxf(game.race_bar.get_global_rect().end.y, game.restart_button.get_global_rect().end.y)
	var plate := card.get_theme_stylebox("normal") as StyleBoxFlat
	expect(card.visible and card.horizontal_alignment == HORIZONTAL_ALIGNMENT_CENTER and absf(rect.get_center().x - width * 0.5) <= 1.0, message + " is centered")
	var vertical_ok := absf(rect.get_center().y - root.get_visible_rect().size.y * 0.5) <= 1.0 if center_y else rect.position.y >= controls_bottom + 10.0 and rect.end.y < 220.0
	expect(rect.position.x >= 17.0 and rect.end.x <= width - 17.0 and vertical_ok,
		message + " is inside portrait margins in its intended zone: " + str(rect))
	expect(card.get_theme_color("font_color") == Ui.PROMPT_TEXT and plate != null and plate.bg_color == Ui.PROMPT_BACKGROUND
		and card.mouse_filter == Control.MOUSE_FILTER_IGNORE and card.get_line_count() == card.get_visible_line_count(),
		message + " is contrasted, fully visible and doesn't capture input")

func run() -> void:
	root.size = Vector2i(375,667) if "--compact" in OS.get_cmdline_user_args() else Vector2i(390,844)
	for course: Dictionary in Roster.COURSES:
		var key: String = course.key
		expect(change_scene_to_file(course.scene) == OK, "Load " + key)
		await scene_changed
		await settle()
		var game := current_scene
		for label: Label3D in game.find_children("*", "Label3D", true, false):
			var gameplay: bool = label.get_meta(&"gameplay_sign", false)
			if gameplay and label.visible: show_signs.append(label.text)
			if not gameplay and not label.visible: hidden_signs += 1
			expect(not label.visible or gameplay, key + " has no visible decorative lettering: " + label.text)
		if key in ["level1", "level2", "echo_cavern", "royal_throne"]:
			expect(not game.hud.visible and not game.instruction.visible, key + " hides empty/title-only prompt cards")
			game.ready_to_swing()
			if key != "level1": game.learned = 2
			game.begin()
			await settle()
			if key == "level1":
				check_prompt(game.instruction, game, "First-time lesson", true)
				expect(not game.hud.visible, "Lesson and main prompts don't overlap")
				game.lesson = ""
			else:
				check_prompt(game.hud, game, key + " first shot prompt")
			game.show_aim_message("AIM AT A CLEAR SURFACE WITHIN 40 M · HOLD TO ATTACH AGAIN")
			await settle()
			check_prompt(game.hud, game, key + " long feedback")
			expect(game.hud.get_line_count() > 1, key + " long feedback wraps")
	expect(hidden_signs > 30, "Decorative signs were suppressed across the roster")
	for cue: String in ["◎", "LAND HERE\nDROP SLIDE", "AUTO GRIND", "RIFT KEY", "J A C K P O T"]:
		expect(cue in show_signs, "Preserved gameplay sign: " + cue)
	print("Course signage and portrait HUD ",root.size,": ",checks," checks, ",failures," failures; ",hidden_signs," decorative labels hidden.")
	quit(1 if failures else 0)
