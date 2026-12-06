extends ColorRect

const SwingTheme := preload("res://SwingTheme.gd")
const SkinLockerMenu := preload("res://SkinLockerMenu.gd")
const SkinCatalog := preload("res://SkinCatalog.gd")
const COIN := preload("res://assets/menu/coin.png")
const LEVEL_ART := preload("res://assets/menu/bathroom-hero.png")
const CREAM := SwingTheme.INK
const INK := SwingTheme.INK
const PINK := Color("#cb3378")
const GREEN := Color("#428442")
const TEAL := Color("#265665")
const CourseProgression := preload("res://CourseProgression.gd")
const COURSE_DETAILS := [
	{"hook": "840 m  /  Launch slide", "accent": Color("#64e6e1")},
	{"hook": "317 m  /  Container grind", "accent": Color("#f6d8a0")},
	{"hook": "425 m  /  Long glides", "accent": Color("#c4e3ed")},
	{"hook": "176 m  /  Quick cuts", "accent": Color("#f2dfcf")},
	{"hook": "Stage chicanes", "accent": Color("#f0ad98")},
	{"hook": "Short-rope sprint", "accent": Color("#f4dd9a")},
	{"hook": "Moving pendulum", "accent": Color("#dcc987")},
	{"hook": "Climb then dive", "accent": Color("#b9d6ea")},
	{"hook": "Open-space recatch", "accent": Color("#b8d8d5")},
]
var game
var page := "Levels"
var column: VBoxContainer
var scroller: ScrollContainer
var touch_id := -1
var touch_start := Vector2.ZERO
var touch_dragged := false
var previous_scroll := 0
var skin_wheel: Control

func _input(event: InputEvent):
	if not visible or not is_instance_valid(scroller): return
	if event is InputEventScreenTouch:
		if event.pressed and touch_id == -1 and scroller.get_global_rect().has_point(event.position):
			touch_id = event.index
			touch_start = event.position
			touch_dragged = false
		elif not event.pressed and event.index == touch_id:
			touch_id = -1
			call_deferred("clear_drag")
	elif event is InputEventScreenDrag and event.index == touch_id:
		if event.position.distance_to(touch_start) > 8:
			touch_dragged = true
		if touch_dragged:
			scroller.scroll_vertical -= roundi(event.relative.y)
			get_viewport().set_input_as_handled()

func clear_drag():
	touch_dragged = false

func handle_touch(event: InputEvent, control: Button):
	if event is InputEventScreenTouch and not event.pressed and not event.canceled and not touch_dragged:
		if Rect2(Vector2.ZERO, control.size).has_point(event.position) and not control.disabled:
			control.accept_event()
			control.pressed.emit()

func restore_scroll():
	if is_instance_valid(scroller): scroller.scroll_vertical = previous_scroll

func setup(owner_game):
	game = owner_game
	theme = SwingTheme.make_theme()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	show_page("Levels")

func label_on(parent: Control, words: String, size: int, tint: Color) -> Label:
	var l := Label.new()
	l.text = words
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", tint)
	parent.add_child(l)
	return l

func card(parent: Control, tint: Color, edge: Color) -> VBoxContainer:
	var p := PanelContainer.new()
	var style := SwingTheme.panel()
	style.border_color = SwingTheme.GROUT.lerp(edge, 0.26)
	style.bg_color = SwingTheme.PANEL.lerp(tint, 0.06)
	p.add_theme_stylebox_override("panel", style)
	parent.add_child(p)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 7)
	p.add_child(box)
	return box

func aligned_label(parent: Control, words: String, pt: int, tint: Color, strong: bool = false) -> Label:
	var line := label_on(parent, words, pt, tint)
	line.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	if strong:
		line.add_theme_font_override("font", SwingTheme.display_font())
	return line

func action(parent: Control, words: String, tint: Color, callback: Callable) -> Button:
	var b := Button.new()
	b.text = words
	var variant := "primary" if tint == GREEN else ("selected" if tint == PINK else "quiet")
	SwingTheme.button(b, variant)
	b.add_theme_font_size_override("font_size",18)
	b.pressed.connect(callback)
	b.gui_input.connect(handle_touch.bind(b))
	parent.add_child(b)
	return b

func center_icon_caption(control: Button, glyph: String, light: bool = false):
	# Keep Button.text as the accessible label and render the centered
	# glyph and caption together so they never overlap in a narrow tab.
	for state in ["font_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color", "font_focus_color"]:
		control.add_theme_color_override(state, Color.TRANSPARENT)
	var center := CenterContainer.new()
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	control.add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var group := HBoxContainer.new()
	group.mouse_filter = Control.MOUSE_FILTER_IGNORE
	group.add_theme_constant_override("separation", 6)
	center.add_child(group)
	var mark := TextureRect.new()
	mark.texture = SwingTheme.icon(glyph, light)
	mark.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	mark.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	mark.custom_minimum_size = Vector2(20, 20)
	mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	group.add_child(mark)
	var caption := label_on(group, control.text, 17, SwingTheme.WHITE if light else INK)
	caption.mouse_filter = Control.MOUSE_FILTER_IGNORE

func coin_row(parent: Control, words: String, text_color: Color, size: int):
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	parent.add_child(row)
	var icon := TextureRect.new()
	icon.texture = COIN
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.custom_minimum_size = Vector2(size+8,size+8)
	row.add_child(icon)
	label_on(row,words,size,text_color)

func cosmetic_preview(parent: Control, key: String, rider_preview := false):
	var container := SubViewportContainer.new()
	container.custom_minimum_size = Vector2(112, 108)
	container.stretch = true
	parent.add_child(container)
	var viewport := SubViewport.new()
	viewport.size = Vector2i(136, 132)
	viewport.transparent_bg = true
	viewport.own_world_3d = true
	viewport.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE if game.SKIN_EFFECTS.has(key) or SkinCatalog.lookup(key).get("animated",false) else SubViewport.UPDATE_ONCE
	container.add_child(viewport)
	var root := Node3D.new()
	viewport.add_child(root)
	var environment := Environment.new()
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color("#d1e6ee")
	environment.ambient_light_energy = 0.46
	var ambience := WorldEnvironment.new()
	ambience.environment = environment
	root.add_child(ambience)
	if rider_preview:
		game.build_rider_skin_preview(root, key)
	else:
		game.toilet(root, Vector3.ZERO, false)
		game.apply_toilet_skin(root.get_child(root.get_child_count() - 1), key)
	var light := DirectionalLight3D.new()
	light.rotation_degrees = Vector3(-45, -30, 0)
	light.light_energy = 1.5
	root.add_child(light)
	var camera := Camera3D.new()
	root.add_child(camera)
	camera.position = Vector3(1.4, 1.30, -2.0) if rider_preview else Vector3(1.4, 1.15, -2.0)
	camera.look_at(Vector3(0, 0.63 if rider_preview else 0.2, 0), Vector3.UP)
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = 2.16 if rider_preview else 1.63
	camera.current = true

func course_row(index_in_roster: int, course: Dictionary, subtitle: String, accent: Color):
	var key: String = course.key
	var name_text: String = course.title
	var slot := index_in_roster + 1
	var unlocked: bool = game.course_is_unlocked(key)
	var c := card(column, accent, accent)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	c.add_child(row)
	var index := label_on(row, "%02d" % slot, 23, accent.darkened(0.57))
	index.custom_minimum_size.x = 36
	index.add_theme_font_override("font", SwingTheme.display_font())
	var info := VBoxContainer.new()
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info.add_theme_constant_override("separation", 1)
	row.add_child(info)
	var name_label := aligned_label(info, name_text, 21, CREAM, true)
	name_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var status := subtitle if unlocked else "Clear " + String(CourseProgression.COURSES[index_in_roster - 1].title) + " to unlock"
	var meta := aligned_label(info, status, 14, SwingTheme.MUTED)
	meta.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var play := action(row, ("Play " if unlocked else "Locked: ") + name_text, TEAL, game.launch_course.bind(key))
	play.name = key + "CourseButton"
	play.disabled = not unlocked
	if not unlocked:
		play.focus_mode = Control.FOCUS_NONE
		play.custom_minimum_size.x = 50
		play.tooltip_text = status
		play.text = ""
		play.icon = SwingTheme.icon("lock")
		play.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		return
	# Draw a compact arrow; keep the full label for keyboard and automated navigation.
	play.add_theme_color_override("font_color", Color.TRANSPARENT)
	play.add_theme_color_override("font_hover_color", Color.TRANSPARENT)
	play.add_theme_color_override("font_pressed_color", Color.TRANSPARENT)
	play.add_theme_color_override("font_hover_pressed_color", Color.TRANSPARENT)
	play.add_theme_color_override("font_focus_color", Color.TRANSPARENT)
	play.icon = SwingTheme.arrow_icon()
	play.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	play.add_theme_font_size_override("font_size", 1)
	play.custom_minimum_size.x = 50
	play.tooltip_text = "Play " + name_text

func feature_course():
	var hero := PanelContainer.new()
	var style := SwingTheme.panel()
	style.set_content_margin_all(0)
	hero.add_theme_stylebox_override("panel", style)
	hero.clip_contents = true
	column.add_child(hero)
	var art := TextureRect.new()
	art.texture = LEVEL_ART
	art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hero.add_child(art)
	var stops := Gradient.new()
	stops.offsets = PackedFloat32Array([0.0, 0.23, 0.62, 1.0])
	stops.colors = PackedColorArray([Color("#0b312f9c"), Color("#0b312f00"), Color("#0b312fd1"), Color("#0b312f")])
	var gradient := GradientTexture2D.new()
	gradient.gradient = stops
	gradient.fill_from = Vector2(0.5, 0)
	gradient.fill_to = Vector2(0.5, 1)
	var shade := TextureRect.new()
	shade.texture = gradient
	shade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hero.add_child(shade)
	var inset := MarginContainer.new()
	inset.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for side in ["left", "right", "top", "bottom"]:
		inset.add_theme_constant_override("margin_" + side, 18)
	hero.add_child(inset)
	var content := VBoxContainer.new()
	content.mouse_filter = Control.MOUSE_FILTER_IGNORE
	content.add_theme_constant_override("separation", 7)
	inset.add_child(content)
	aligned_label(content, "01  /  FIRST COURSE", 15, SwingTheme.GOLD, true)
	var open_space := Control.new()
	open_space.custom_minimum_size.y = 140
	open_space.mouse_filter = Control.MOUSE_FILTER_IGNORE
	content.add_child(open_space)
	var hero_title := aligned_label(content, "GIANT PUBLIC\nBATHROOM", 38, SwingTheme.IVORY, true)
	hero_title.add_theme_constant_override("line_spacing", -8)
	var career := ConfigFile.new()
	career.load(game.CAREER)
	var best: int = game.best_ms if game.level_key() == "level1" else career.get_value("level1", "best_ms", 0)
	var rating: int = (3 if best <= game.GOLD_MS else (2 if best <= game.SILVER_MS else 1)) if best > 0 else 0
	var finish := "Best %.2f s  %s" % [best / 1000.0, "★".repeat(rating)] if rating else "1 Pearl on first clear"
	aligned_label(content, "600 m  /  " + finish, 16, SwingTheme.HUD_MUTED)
	var play := action(content, "Play level", GREEN, game.launch_bathroom)
	play.custom_minimum_size.y = 58
	center_icon_caption(play, "play")
	play.name = "level1CourseButton"

# A long level list shouldn't make repeat testers scroll past nineteen cards.
# Only pick a course allowed by the exact same sequential launch gate.
func latest_unlocked_course() -> void:
	for index in range(CourseProgression.COURSES.size() - 1, 0, -1):
		var candidate: Dictionary = CourseProgression.COURSES[index]
		if game.course_is_unlocked(candidate.key):
			var play := action(column, "Continue: " + String(candidate.title), GREEN,
				game.launch_course.bind(candidate.key))
			play.name = "ContinueCourseButton"
			play.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			return

func skin_wheel_revealing() -> bool:
	return is_instance_valid(skin_wheel) and skin_wheel.is_inside_tree() and bool(skin_wheel.get("revealing"))

func show_page(tab: String, reveal_saved_spin := false):
	previous_scroll = scroller.scroll_vertical if not reveal_saved_spin and tab == page and is_instance_valid(scroller) else 0
	skin_wheel = null
	page = tab
	show()
	for child in get_children():
		remove_child(child)
		child.queue_free()
	var victory := tab in ["Victory", "Wipeout"]
	color = Color("#113d37d4") if victory else SwingTheme.SKY
	var margin := MarginContainer.new()
	add_child(margin)
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side in ["left","right"]: margin.add_theme_constant_override("margin_"+side,22)
	var window_height := maxf(float(DisplayServer.window_get_size().y), 1.0)
	var safe_top := float(DisplayServer.get_display_safe_area().position.y) * get_viewport_rect().size.y / window_height
	margin.add_theme_constant_override("margin_top", maxi(63, ceili(safe_top + 12)))
	margin.add_theme_constant_override("margin_bottom",28)
	var layout := VBoxContainer.new()
	layout.add_theme_constant_override("separation",12)
	margin.add_child(layout)
	if not victory:
		var masthead := HBoxContainer.new()
		masthead.add_theme_constant_override("separation", 8)
		layout.add_child(masthead)
		var logo := aligned_label(masthead, "TOILET SWING", 25, CREAM, true)
		logo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		coin_row(masthead, str(game.wallet), CREAM, 18)
		label_on(masthead, "◆ %d" % game.pearls, 17, SwingTheme.PETROL)
	scroller = ScrollContainer.new()
	scroller.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroller.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	layout.add_child(scroller)
	column = VBoxContainer.new()
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	column.add_theme_constant_override("separation",12)
	scroller.add_child(column)
	match tab:
		"Levels":
			feature_course()
			latest_unlocked_course()
			aligned_label(column, "MORE COURSES", 15, SwingTheme.MUTED, true)
			for index in range(1, CourseProgression.COURSES.size()):
				if index == CourseProgression.ORIGINAL_COURSE_COUNT:
					aligned_label(column, "NEW COURSES · PROTOTYPES", 15, SwingTheme.MUTED, true)
				elif index == CourseProgression.NEXT_TEN_START:
					aligned_label(column, "NEXT TEN · PLAYTEST", 15, SwingTheme.MUTED, true)
				elif index == CourseProgression.NEXT_FIVE_START:
					aligned_label(column, "WORKSHOP COURSES", 15, SwingTheme.MUTED, true)
				elif index == CourseProgression.NEW_COURSES_START:
					aligned_label(column, "NEWEST COURSES", 15, SwingTheme.MUTED, true)
				var course: Dictionary = CourseProgression.COURSES[index]
				var description: Dictionary = COURSE_DETAILS[index - 1] if index - 1 < COURSE_DETAILS.size() else course
				course_row(index, course, description.get("hook", "Swing for the roll."), description.get("accent", Color("#b8d8d5")))
		"SkinCollection", "Chest":
			SkinLockerMenu.build(self,tab,reveal_saved_spin)
		"Skins":
			aligned_label(column, "LOCKER", 36, CREAM, true)
			action(column, "Skin collection · 5 rarities", GREEN, show_page.bind("SkinCollection"))
			action(column, "Card wheel · earned coins", TEAL, show_page.bind("Chest")).name = "SkinCardWheelEntry"
			aligned_label(column, "SHITTER · ORIGINAL SKINS", 15, SwingTheme.MUTED, true)
			action(column, "Trails: " + ("On" if game.trails_enabled else "Off"), TEAL, game.toggle_cosmetic_trails)
			for key in game.COLOURS:
				var c := card(column,TEAL,game.COLOURS[key])
				var line := HBoxContainer.new()
				c.add_child(line)
				var art_path := "res://assets/menu/%s.png" % key.to_lower()
				if ResourceLoader.exists(art_path):
					var preview := TextureRect.new()
					preview.texture = load(art_path)
					preview.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
					preview.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
					preview.custom_minimum_size = Vector2(88, 88)
					line.add_child(preview)
				else:
					cosmetic_preview(line, key, true)
				var info := VBoxContainer.new()
				info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				line.add_child(info)
				var owned: bool = key in game.owned_colours
				label_on(info,key,21,CREAM)
				var effect: String = game.SKIN_EFFECTS.get(key, "")
				if not effect.is_empty():
					label_on(info, effect, 13, CREAM).autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
				var equipped: bool = key == game.equipped
				var price: int = game.RIDER_PRICES.get(key, 0)
				var unlock := "Unlock · 1 Pearl" if key == "Pearl" else "Unlock · %d coins" % price
				var caption := "Equipped" if equipped else ("Equip" if owned else unlock)
				var b := action(info,caption,GREEN,game.choose_colour.bind(key))
				b.disabled = equipped or (not owned and (game.pearls < 1 if key == "Pearl" else game.wallet < price))
			aligned_label(column, "TOILETS", 23, CREAM, true)
			for key in game.TOILET_SKINS:
				var c := card(column, TEAL, Color("#e6ad50"))
				var line := HBoxContainer.new()
				c.add_child(line)
				cosmetic_preview(line, key)
				var info := VBoxContainer.new()
				info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				line.add_child(info)
				var name_label := label_on(info, key, 21, CREAM)
				name_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
				var effect: String = game.SKIN_EFFECTS.get(key, "")
				if not effect.is_empty():
					label_on(info, effect, 13, CREAM).autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
				var owned: bool = key in game.owned_toilet_skins
				var equipped: bool = key == game.toilet_skin
				var caption := "Equipped" if equipped else ("Equip" if owned else "Unlock · %d coins" % game.TOILET_SKINS[key])
				var b := action(info, caption, GREEN, game.choose_toilet_skin.bind(key))
				b.disabled = equipped or (not owned and game.wallet < game.TOILET_SKINS[key])
		"Shop":
			aligned_label(column, "COIN SHOP", 36, CREAM, true)
			for sku in game.PACKS:
				var c := card(column,TEAL,Color("#d5a64d"))
				coin_row(c,"%d coins" % game.PACKS[sku],CREAM,26)
				var b := action(c,game.prices.get(sku,"Unavailable"),GREEN,game.buy_pack.bind(sku))
				b.disabled = not game.prices.has(sku) or game.payment_pending
			label_on(column,game.shop_status,15,CREAM).autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		"Wipeout":
			var gap := Control.new()
			gap.custom_minimum_size.y = 100
			column.add_child(gap)
			var c := card(column,Color("#eaddba"),Color("#b7604f"))
			var ribbon := card(c,Color("#204345"),Color("#a75a45"))
			label_on(ribbon,"WIPEOUT!",35,CREAM)
			label_on(c,"THIS ATTEMPT",17,CREAM)
			label_on(c,"%d%%" % roundi(game.attempt_progress / game.LENGTH * 100),36,CREAM)
			label_on(c,"BEST ATTEMPT  %d%%" % roundi(game.best_attempt / game.LENGTH * 100),20,CREAM)
			action(c,"Try again",GREEN,game.restart)
			action(c,"Levels",TEAL,game.open_levels)
		"Victory":
			var gap := Control.new()
			gap.custom_minimum_size.y = 55
			column.add_child(gap)
			var c := card(column,Color("#eaddba"),Color("#b7604f"))
			var stars := HBoxContainer.new()
			stars.alignment = BoxContainer.ALIGNMENT_CENTER
			c.add_child(stars)
			for i in 3:
				var star := label_on(stars,"★",74 if i==1 else 57,Color("#ffbd3f") if i<game.earned_stars else Color("#bca699"))
				star.add_theme_color_override("font_outline_color",Color("#8b492b"))
				star.add_theme_constant_override("outline_size",5)
			var ribbon := card(c,Color("#204345"),Color("#a75a45"))
			label_on(ribbon,"VICTORY",31,CREAM)
			label_on(c,"FINISH TIME",15,CREAM)
			label_on(c,"%.2f s" % game.race_seconds,36,CREAM)
			if game.reward_saved:
				coin_row(c,"+%d" % game.PAYOUT[game.earned_stars],CREAM,26)
				if game.first_bonus: label_on(c,"◆  +1 Pearl · First clear",18,CREAM)
				label_on(c,"Personal best   %.2f s" % (game.best_ms/1000.0),16,CREAM)
			else: label_on(c,"Reward could not be saved",16,CREAM)
			var next := CourseProgression.next_after(game.level_key())
			var next_available: bool = game.roll_secured and not next.is_empty() and game.course_is_unlocked(next.key)
			if next_available:
				action(c,"Next: " + String(next.title),GREEN,game.launch_course.bind(next.key))
			action(c,"Play again",TEAL if next_available else GREEN,game.restart)
			action(c,"Levels",TEAL,game.open_levels)
	if not victory:
		var nav := HBoxContainer.new()
		nav.add_theme_constant_override("separation", 8)
		layout.add_child(nav)
		for destination in ["Levels","Skins","Shop"]:
			var selected: bool = tab==destination or (destination=="Skins" and tab in ["SkinCollection","Chest"])
			var b := action(nav,destination,PINK if selected else TEAL,show_page.bind(destination))
			b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			center_icon_caption(b, String(destination).to_lower(), selected)
	call_deferred("restore_scroll")
