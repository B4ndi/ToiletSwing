extends ColorRect

const SwingTheme := preload("res://SwingTheme.gd")
const SkinLockerMenu := preload("res://SkinLockerMenu.gd")
const PearlCabinet := preload("res://PearlCabinet.gd")
const PearlRewards := preload("res://PearlRewards.gd")
const AboutMenu := preload("res://AboutMenu.gd")
const SkinCatalog := preload("res://SkinCatalog.gd")
const COIN := preload("res://assets/menu/coin.png")
const HomeMenu := preload("res://HomeMenu.gd")
const DailyRollCard := preload("res://DailyRollCard.gd")
const PhoneSafeArea := preload("res://PhoneSafeArea.gd")
const CREAM := SwingTheme.INK
const INK := SwingTheme.INK
const PINK := Color("#cb3378")
const GREEN := Color("#428442")
const TEAL := Color("#265665")
const CourseProgression := preload("res://CourseProgression.gd")
var game
var page := "Levels"
var column: VBoxContainer
var scroller: ScrollContainer
var touch_id := -1
var touch_contacts := {}
var touch_start := Vector2.ZERO
var touch_dragged := false
var touch_scrolling := false
var touch_remainder := 0.0
var touch_button: Button
var touch_scroller: ScrollContainer
const TAP_SLOP := 10.0
var previous_scroll := 0
var skin_wheel: Control
var skin_collection_kind := "rider"
var pearl_preview_id := ""

# One pointer owns a complete menu gesture. Selecting from release position
# alone lets a swipe, interrupted gesture, or second finger click a skin.
func _input(event: InputEvent) -> void:
	if not is_visible_in_tree() or not is_instance_valid(scroller):
		return
	if not (event is InputEventScreenTouch or event is InputEventScreenDrag):
		return  # Keyboard, mouse, and accessibility use normal Button signals.
	get_viewport().set_input_as_handled()
	if event is InputEventScreenTouch:
		if event.canceled:
			_cancel_menu_touch()
			return
		if event.pressed:
			var held_contacts := not touch_contacts.is_empty()
			touch_contacts[event.index] = true
			if held_contacts:
				touch_dragged = true # No menu action during a multi-finger gesture.
				return
			touch_id = event.index
			touch_start = event.position
			touch_scroller = scroller
			touch_scrolling = scroller.get_global_rect().has_point(event.position)
			touch_button = _menu_button_at(event.position)
			return
		if not touch_contacts.erase(event.index) or event.index != touch_id:
			return
		var starting_button := touch_button
		var is_tap := touch_scroller == scroller and not touch_dragged \
			and touch_start.distance_to(event.position) <= TAP_SLOP \
			and is_instance_valid(starting_button) and _menu_button_at(event.position) == starting_button
		_reset_gesture()
		if is_tap:
			starting_button.pressed.emit()
	elif event is InputEventScreenDrag and event.index == touch_id and touch_scroller == scroller:
		if event.position.distance_to(touch_start) > TAP_SLOP:
			touch_dragged = true
		if touch_dragged and touch_scrolling:
			touch_remainder -= event.relative.y
			var dy := int(touch_remainder)
			touch_remainder -= dy
			scroller.scroll_vertical += dy

func _menu_button_at(point: Vector2) -> Button:
	var controls := find_children("*", "Button", true, false)
	controls.reverse()
	for button: Button in controls:
		if button.disabled or not button.is_visible_in_tree() or not button.get_global_rect().has_point(point):
			continue
		# A row may exist below the fold or underneath the fixed navigation.
		if scroller.is_ancestor_of(button) and not scroller.get_global_rect().has_point(point):
			continue
		var ancestor := button.get_parent()
		var clipped := false
		while ancestor != self and ancestor is Control:
			if ancestor.clip_contents and not ancestor.get_global_rect().has_point(point):
				clipped = true
				break
			ancestor = ancestor.get_parent()
		if not clipped:
			return button
	return null

func _cancel_menu_touch() -> void:
	touch_contacts.clear()
	_reset_gesture()

func _reset_gesture() -> void:
	touch_id = -1
	touch_dragged = false
	touch_scrolling = false
	touch_remainder = 0.0
	touch_button = null
	touch_scroller = null

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		_cancel_menu_touch()

func restore_scroll():
	if is_instance_valid(scroller): scroller.scroll_vertical = previous_scroll

func setup(owner_game):
	game = owner_game
	visibility_changed.connect(_cancel_menu_touch)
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

func cosmetic_preview(parent: Control, key: String, rider_preview := false, seat_key := ""):
	var container := SubViewportContainer.new()
	container.custom_minimum_size = Vector2(112, 108)
	container.stretch = true
	container.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(container)
	var viewport := SubViewport.new()
	viewport.size = Vector2i(136, 132)
	viewport.transparent_bg = true
	viewport.own_world_3d = true
	viewport.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE if game.SKIN_EFFECTS.has(key) or game.skin_reward_lookup(key).get("animated",false) or game.SKIN_EFFECTS.has(seat_key) or game.skin_reward_lookup(seat_key).get("animated",false) else SubViewport.UPDATE_ONCE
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
		var preview_rider: Node3D = game.build_rider_skin_preview(root, key)
		if not seat_key.is_empty(): game.apply_toilet_skin(preview_rider,seat_key)
	else:
		game.toilet(root, Vector3.ZERO, false)
		game.apply_toilet_skin(root.get_child(root.get_child_count() - 1), key)
	var light := DirectionalLight3D.new()
	light.rotation_degrees = Vector3(-45, -30, 0)
	light.light_energy = 1.5
	root.add_child(light)
	var camera := Camera3D.new()
	root.add_child(camera)
	camera.position = Vector3(1.17, 1.44, -2.32) if not seat_key.is_empty() else (Vector3(1.4, 1.30, -2.0) if rider_preview else Vector3(1.4, 1.15, -2.0))
	camera.look_at(Vector3(0, 0.63 if rider_preview else 0.2, 0), Vector3.UP)
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = 2.02 if not seat_key.is_empty() else (2.16 if rider_preview else 1.63)
	camera.current = true

func skin_wheel_revealing() -> bool:
	return is_instance_valid(skin_wheel) and skin_wheel.is_inside_tree() and bool(skin_wheel.get("revealing"))

func show_page(tab: String, reveal_saved_spin: Dictionary = {}):
	_cancel_menu_touch()
	# Old entry points land on the new wheel. There is no paid-coin sink in
	# this build; keep saved paid balances, but don't sell unusable packs.
	if tab in ["Chest", "Shop"]: tab = "Skins"
	if tab == "PearlCabinet":
		if not PearlRewards.CABINET_ENABLED: tab = "Levels"
		elif page != tab: pearl_preview_id = ""
	var skins_page := tab in ["Skins", "SkinCollection"]
	previous_scroll = scroller.scroll_vertical if reveal_saved_spin.is_empty() and tab == page and is_instance_valid(scroller) else 0
	skin_wheel = null
	page = tab
	show()
	for child in get_children():
		remove_child(child)
		child.queue_free()
	var victory := tab in ["Victory", "Wipeout"]
	color = Color("#113d37d4") if victory else HomeMenu.PAPER
	if not victory: HomeMenu.backdrop(self)
	var margin := MarginContainer.new()
	add_child(margin)
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var gutter := maxi(22, roundi((get_viewport_rect().size.x - 632.0) * .5))
	for side in ["left","right"]: margin.add_theme_constant_override("margin_"+side,gutter)
	var safe := PhoneSafeArea.vertical(get_viewport())
	margin.add_theme_constant_override("margin_top", maxi(56 if not victory else 63, ceili(safe.x + 12)))
	margin.add_theme_constant_override("margin_bottom",maxi(25,ceili(safe.y+10)))
	var layout := VBoxContainer.new()
	layout.add_theme_constant_override("separation",11)
	margin.add_child(layout)
	if not victory:
		HomeMenu.masthead(self,layout,skins_page)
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
			HomeMenu.build(self)
		"PearlCabinet":
			PearlCabinet.build(self)
		"About":
			AboutMenu.build(self)
		"Skins", "SkinCollection":
			SkinLockerMenu.build(self, tab, reveal_saved_spin)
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
				coin_row(c,"+%d" % game.course_coins_this_run,CREAM,26)
				var daily_line := DailyRollCard.win_line(game.daily_earned_this_run)
				if not daily_line.is_empty():
					var note := label_on(c,daily_line,17,CREAM)
					note.name = "DailyRollWinReward"
				if PearlRewards.CABINET_ENABLED and game.first_bonus: label_on(c,"◆  +1 Pearl · First clear",18,CREAM)
				label_on(c,"Personal best   %.2f s" % (game.best_ms/1000.0),16,CREAM)
			else: label_on(c,"Reward could not be saved",16,CREAM)
			var next := CourseProgression.next_after(game.level_key())
			var next_available: bool = game.roll_secured and not next.is_empty() and game.course_is_unlocked(next.key)
			if next_available:
				action(c,"Next: " + String(next.title),GREEN,game.launch_course.bind(next.key))
			action(c,"Play again",TEAL if next_available else GREEN,game.restart)
			action(c,"Levels",TEAL,game.open_levels)
	if not victory:
		HomeMenu.dock(self,layout,tab,skins_page)
	call_deferred("restore_scroll")
