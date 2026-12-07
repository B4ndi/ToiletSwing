extends SceneTree

const ThemeKit := preload("res://SwingTheme.gd")
var issues := 0

func _initialize():
	call_deferred("run")

func linear(channel: float) -> float:
	return channel / 12.92 if channel <= 0.04045 else pow((channel + 0.055) / 1.055, 2.4)

func lightness(color: Color) -> float:
	return 0.2126 * linear(color.r) + 0.7152 * linear(color.g) + 0.0722 * linear(color.b)

func contrast(a: Color, b: Color) -> float:
	var l1 := lightness(a)
	var l2 := lightness(b)
	return (maxf(l1, l2) + 0.05) / (minf(l1, l2) + 0.05)

func expect(ok: bool, problem: String):
	if not ok:
		issues += 1
		push_error(problem)

func run():
	for variant: String in ["primary", "quiet", "selected", "locked", "hud"]:
		var button := Button.new()
		ThemeKit.button(button, variant)
		for state: String in ["normal", "hover", "pressed", "hover_pressed", "disabled"]:
			var font_key := "font_color" if state == "normal" else "font_" + state + "_color"
			var plate := button.get_theme_stylebox(state) as StyleBoxFlat
			var text_color := button.get_theme_color(font_key)
			expect(plate != null and contrast(plate.bg_color, text_color) >= 4.5, "Low text contrast: " + variant + "/" + state)
		button.free()
	for kind: String in ["levels", "skins", "shop", "lock", "play", "arrow"]:
		var glyph := ThemeKit.icon(kind)
		expect(glyph != null and glyph.get_width() == 24, "Missing glyph: " + kind)
	for dims: Vector2i in [Vector2i(320, 568), Vector2i(390, 844), Vector2i(430, 932)]:
		root.size = dims
		change_scene_to_file("res://GiantBathroom.tscn")
		await scene_changed
		for i in 5: await process_frame
		var game = current_scene
		for tab: String in ["Levels", "Skins", "SkinCollection"]:
			game.menu.show_page(tab)
			for i in 5: await process_frame
			var nav_count := 0
			for button: Button in game.menu.find_children("*", "Button", true, false):
				if button.text not in ["Levels", "Skins"]: continue
				nav_count += 1
				var labels := button.find_children("*", "Label", true, false)
				var marks := button.find_children("*", "TextureRect", true, false)
				expect(labels.size() == 1 and marks.size() == 1, "Nav caption or icon missing")
				if labels.size() != 1 or marks.size() != 1: continue
				var bounds := button.get_global_rect()
				var label_bounds: Rect2 = labels[0].get_global_rect()
				var mark_bounds: Rect2 = marks[0].get_global_rect()
				expect(bounds.encloses(label_bounds) and bounds.encloses(mark_bounds) and not label_bounds.intersects(mark_bounds), "Overlapping or clipped nav: " + button.text + " / " + str(dims))
				expect(game.menu.get_viewport_rect().encloses(bounds) and button.size.y >= 48.0, "Tab outside screen or too small")
			expect(nav_count == 2, "Missing navigation tabs")
	print("Poolside UI: contrast, glyphs and three portrait widths; failures=", issues)
	quit(0 if issues == 0 else 1)
