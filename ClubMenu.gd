extends ColorRect

const COIN := preload("res://assets/menu/coin.png")
const LEVEL_ART := preload("res://assets/menu/bathroom.png")
const CREAM := Color("#fff1cf")
const INK := Color("#533326")
const PINK := Color("#cb3378")
const GREEN := Color("#428442")
const TEAL := Color("#265665")
const PLAYTEST_LEVELS := [
	{"slot": 3, "key": "level3", "title": "Crane Yard", "scene": "res://CraneYard.tscn",
	 "hook": "Climb the booms, then send it over the yard.", "card": Color("#f6d8a0"), "edge": Color("#a76024")},
	{"slot": 4, "key": "level4", "title": "Cruise Ship", "scene": "res://CruiseShip.tscn",
	 "hook": "Sweep the decks and swing out past the funnel.", "card": Color("#c4e3ed"), "edge": Color("#356c99")},
	{"slot": 5, "key": "level5", "title": "Shopping Atrium", "scene": "res://ShoppingAtrium.tscn",
	 "hook": "Cross the open atrium, balcony by balcony.", "card": Color("#f2dfcf"), "edge": Color("#9b5b83")},
]
var game
var page := "Levels"
var column: VBoxContainer
var scroller: ScrollContainer
var touch_id := -1
var touch_start := Vector2.ZERO
var touch_dragged := false
var previous_scroll := 0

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

func _draw():
	if page == "Victory":
		return
	# Subtle bubbles and tiles bring the bathroom into the menu.
	for i in 12:
		var x := fmod(float(i * 137 + 35), maxf(size.x, 1.0))
		var y := fmod(float(i * 197 + 80), maxf(size.y, 1.0))
		draw_circle(Vector2(x, y), 18.0 + (i % 3) * 10.0, Color("#76d8d01a"))
		draw_arc(Vector2(x, y), 18.0 + (i % 3) * 10.0, 0, TAU, 32, Color("#b8fff026"), 2.0)

func setup(owner_game):
	game = owner_game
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
	var style: StyleBoxFlat = game.menu_surface(tint, 18)
	style.border_color = edge
	style.set_border_width_all(3)
	style.border_width_bottom = 7
	style.shadow_color = Color("#081c29aa")
	style.shadow_size = 8
	style.shadow_offset = Vector2(0, 5)
	for side in [SIDE_LEFT,SIDE_RIGHT,SIDE_TOP,SIDE_BOTTOM]: style.set_content_margin(side, 12)
	p.add_theme_stylebox_override("panel",style)
	parent.add_child(p)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	p.add_child(box)
	return box

func action(parent: Control, words: String, tint: Color, callback: Callable) -> Button:
	var b := Button.new()
	b.text = words
	game.style_menu_button(b,tint,tint.lightened(.08),tint.darkened(.18),Color.WHITE)
	b.add_theme_font_size_override("font_size",18)
	b.pressed.connect(callback)
	b.gui_input.connect(handle_touch.bind(b))
	parent.add_child(b)
	return b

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

func toilet_preview(parent: Control, key: String):
	var container := SubViewportContainer.new()
	container.custom_minimum_size = Vector2(112, 108)
	container.stretch = true
	parent.add_child(container)
	var viewport := SubViewport.new()
	viewport.size = Vector2i(224, 216)
	viewport.transparent_bg = true
	viewport.render_target_update_mode = SubViewport.UPDATE_ONCE
	container.add_child(viewport)
	var root := Node3D.new()
	viewport.add_child(root)
	game.toilet(root, Vector3.ZERO, false)
	game.apply_toilet_skin(root.get_child(0), key)
	var light := DirectionalLight3D.new()
	light.rotation_degrees = Vector3(-45, -30, 0)
	light.light_energy = 1.5
	root.add_child(light)
	var camera := Camera3D.new()
	root.add_child(camera)
	camera.position = Vector3(1.4, 1.15, -2.0)
	camera.look_at(Vector3(0, 0.2, 0), Vector3.UP)
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = 1.55
	camera.current = true

func launch_playtest_level(scene_path: String, key: String):
	if game.level_key() == key:
		game.launch_level()
		return
	if not ResourceLoader.exists(scene_path):
		return
	var tree := get_tree()
	tree.set_meta("launch_selected_level", true)
	if tree.change_scene_to_file(scene_path) != OK:
		tree.remove_meta("launch_selected_level")


func add_playtest_cards():
	for entry: Dictionary in PLAYTEST_LEVELS:
		var path: String = entry.scene
		if not ResourceLoader.exists(path):
			continue
		var c := card(column, entry.card, entry.edge)
		label_on(c, "✦  LEVEL %d  ·  PLAYTEST  ✦" % entry.slot, 16, entry.edge.darkened(0.25))
		label_on(c, entry.title, 25, INK)
		var hook := label_on(c, entry.hook, 18, INK)
		hook.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		var callback := launch_playtest_level.bind(path, String(entry.key))
		var play := action(c, "Playtest " + String(entry.title), GREEN, callback)
		play.custom_minimum_size.y = 44


func show_page(tab: String):
	previous_scroll = scroller.scroll_vertical if tab == page and is_instance_valid(scroller) else 0
	page = tab
	queue_redraw()
	show()
	for child in get_children():
		remove_child(child)
		child.queue_free()
	var victory := tab in ["Victory", "Wipeout"]
	color = Color("#142831ad") if victory else Color("#193744fa")
	var margin := MarginContainer.new()
	add_child(margin)
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side in ["left","right"]: margin.add_theme_constant_override("margin_"+side,22)
	var window_height := maxf(float(DisplayServer.window_get_size().y), 1.0)
	var safe_top := float(DisplayServer.get_display_safe_area().position.y) * get_viewport_rect().size.y / window_height
	margin.add_theme_constant_override("margin_top", maxi(80, ceili(safe_top + 16)))
	margin.add_theme_constant_override("margin_bottom",28)
	var layout := VBoxContainer.new()
	layout.add_theme_constant_override("separation",12)
	margin.add_child(layout)
	if not victory:
		var wallet_row := HBoxContainer.new()
		wallet_row.alignment = BoxContainer.ALIGNMENT_CENTER
		wallet_row.add_theme_constant_override("separation",24)
		layout.add_child(wallet_row)
		coin_row(wallet_row,str(game.wallet),CREAM,21)
		label_on(wallet_row,"◆  %d Pearls" % game.pearls,19,Color("#87ede4"))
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
			var heading := label_on(column,"TOILET SWING",38,CREAM)
			heading.add_theme_color_override("font_outline_color", Color("#9a3965"))
			heading.add_theme_constant_override("outline_size", 5)
			var c := card(column,Color("#f4cfa6"),Color("#ac7142"))
			var art := TextureRect.new()
			art.texture = LEVEL_ART
			art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
			art.custom_minimum_size.y = 136
			c.add_child(art)
			label_on(c,"✦  LEVEL 1  ✦",16,Color("#ad4c61"))
			label_on(c,"Giant Public Bathroom",25,INK)
			var career := ConfigFile.new()
			career.load(game.CAREER)
			var bathroom_best: int = game.best_ms if game.level_key() == "level1" else career.get_value("level1", "best_ms", 0)
			var rating: int = (3 if bathroom_best <= game.GOLD_MS else (2 if bathroom_best <= game.SILVER_MS else 1)) if bathroom_best > 0 else 0
			label_on(c,"★".repeat(rating)+"☆".repeat(3-rating),29,Color("#99591e"))
			label_on(c,"Best   %.2f s" % (bathroom_best/1000.0) if rating else "First clear   ◆ 1 Pearl",18,INK)
			action(c,"Play level",GREEN,game.launch_bathroom)
			var water := card(column,Color("#b6e7e1"),Color("#318c9b"))
			label_on(water,"✦  LEVEL 2  ✦",16,Color("#17727b"))
			label_on(water,"Water Park",25,INK)
			var water_hook := label_on(water,"840 m  ·  Long swings under crossing slides",18,INK)
			water_hook.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			if game.level_key() == "level2":
				action(water,"Play level",GREEN,game.launch_level)
			else:
				action(water,"Play level",GREEN,game.launch_water_park)
			add_playtest_cards()
		"Skins":
			label_on(column,"✦  SHITTER SKINS  ✦",30,CREAM)
			for key in game.COLOURS:
				var c := card(column,TEAL,game.COLOURS[key])
				var line := HBoxContainer.new()
				c.add_child(line)
				var preview := TextureRect.new()
				preview.texture = load("res://assets/menu/%s.png" % key.to_lower())
				preview.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
				preview.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
				preview.custom_minimum_size = Vector2(88, 88)
				line.add_child(preview)
				var info := VBoxContainer.new()
				info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				line.add_child(info)
				var owned: bool = key in game.owned_colours
				label_on(info,key,23,game.COLOURS[key].lightened(.4))
				var equipped: bool = key == game.equipped
				var caption := "Equipped" if equipped else ("Equip" if owned else ("Unlock · 1 Pearl" if key == "Pearl" else "Unlock · 100 coins"))
				var b := action(info,caption,GREEN,game.choose_colour.bind(key))
				b.disabled = equipped or (not owned and (game.pearls < 1 if key == "Pearl" else game.wallet < 100))
			label_on(column,"✦  TOILET SKINS  ✦",30,CREAM)
			for key in game.TOILET_SKINS:
				var c := card(column, TEAL, Color("#e6ad50"))
				var line := HBoxContainer.new()
				c.add_child(line)
				toilet_preview(line, key)
				var info := VBoxContainer.new()
				info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				line.add_child(info)
				var name_label := label_on(info, key, 21, CREAM)
				name_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
				var owned: bool = key in game.owned_toilet_skins
				var equipped: bool = key == game.toilet_skin
				var caption := "Equipped" if equipped else ("Equip" if owned else "Unlock · %d coins" % game.TOILET_SKINS[key])
				var b := action(info, caption, GREEN, game.choose_toilet_skin.bind(key))
				b.disabled = equipped or (not owned and game.wallet < game.TOILET_SKINS[key])
		"Shop":
			label_on(column,"✦  COIN SHOP  ✦",30,CREAM)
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
			var c := card(column,Color("#ffdbb4"),Color("#ab285f"))
			var ribbon := card(c,PINK,Color("#a62260"))
			label_on(ribbon,"WIPEOUT!",35,Color.WHITE)
			label_on(c,"THIS ATTEMPT",17,INK)
			label_on(c,"%d%%" % roundi(game.attempt_progress / game.LENGTH * 100),36,INK)
			label_on(c,"BEST ATTEMPT  %d%%" % roundi(game.best_attempt / game.LENGTH * 100),20,INK)
			action(c,"Try again",GREEN,game.restart)
			action(c,"Levels",TEAL,game.open_levels)
		"Victory":
			var gap := Control.new()
			gap.custom_minimum_size.y = 55
			column.add_child(gap)
			var c := card(column,Color("#ffdbb4"),Color("#ab285f"))
			var stars := HBoxContainer.new()
			stars.alignment = BoxContainer.ALIGNMENT_CENTER
			c.add_child(stars)
			for i in 3:
				var star := label_on(stars,"★",74 if i==1 else 57,Color("#ffbd3f") if i<game.earned_stars else Color("#bca699"))
				star.add_theme_color_override("font_outline_color",Color("#8b492b"))
				star.add_theme_constant_override("outline_size",5)
			var ribbon := card(c,PINK,Color("#a62260"))
			label_on(ribbon,"VICTORY",35,Color.WHITE)
			label_on(c,"FINISH TIME",15,INK)
			label_on(c,"%.2f s" % game.race_seconds,36,INK)
			if game.reward_saved:
				coin_row(c,"+%d" % game.PAYOUT[game.earned_stars],INK,26)
				if game.first_bonus: label_on(c,"◆  +1 Pearl · First clear",18,INK)
				label_on(c,"Personal best   %.2f s" % (game.best_ms/1000.0),16,INK)
			else: label_on(c,"Reward could not be saved",16,INK)
			var bathroom_victory: bool = game.level_key() == "level1"
			if bathroom_victory:
				action(c,"Next: Water Park",GREEN,game.launch_water_park)
			action(c,"Play again",TEAL if bathroom_victory else GREEN,game.restart)
			action(c,"Levels",TEAL,game.open_levels)
	if not victory:
		var nav := HBoxContainer.new()
		nav.add_theme_constant_override("separation", 8)
		layout.add_child(nav)
		for destination in ["Levels","Skins","Shop"]:
			var b := action(nav,destination,PINK if tab==destination else TEAL,show_page.bind(destination))
			b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	call_deferred("restore_scroll")
