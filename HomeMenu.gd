extends RefCounted
## The campaign shell. Use the gameplay's exact launch gate; this menu does
## not grant access, rewrite a save, or infer clears from nonzero progress.
const Kit := preload("res://SwingTheme.gd")
const Roster := preload("res://CourseProgression.gd")
const Trail := preload("res://PaperTrailMap.gd")
const DailyRollCard := preload("res://DailyRollCard.gd")
const PearlRewards := preload("res://PearlRewards.gd")
const PAPER := Color("#f1e6d2")
const CREAM := Color("#fff7e7")
const EDGE := Color("#b2a486")
const MINT := Color("#a8dec9")
const RIM := Color("#2c5142")
const CORAL := Color("#ff8b78")
const MAP_EDGE := Color("#1b5261")
const MAP_CHAPTERS := [
	["First Flush","#8df3e2","#147e92"],["On a Roll","#ffdb74","#956722"],
	["Deep End","#a9c5ff","#453e97"],["Trouble in the Pipes","#ffa9bc","#a84063"],
	["Royal Run","#d2fa85","#466b31"],
]
const SHADOW := Color("#61584237")
const ICONS := {
	"plunger":"M15 3 18 5 11 13m-3-2 6 5-2 5-8-7 4-3zm-5 4 10 8",
	"course":"M4 19h3V9h5V5h8v14H9m6-10 2 2 3-3",
	"shirt":"M8 4 3 7l3 5 2-1v9h8v-9l2 1 3-5-5-3a4 4 0 0 1-8 0Z",
	"up":"m6 15 6-6 6 6",
	"info":"M12 3a9 9 0 1 1 0 18 9 9 0 1 1 0-18zm0 7v6m0-9h.01",
	"play":"m9 5 10 7-10 7Z",
	"replay":"M5 10a7 7 0 1 1 .8 6M5 5v5h5",
	"pearl":"M12 3a8 8 0 1 1-8 8 8 8 0 0 1 8-8zm-4 7c0-1 1-2 3-3m4 7h.02",
	"chevrons":"m6 5 7 7-7 7m6-14 7 7-7 7",
}
static var _icons := {}

static func icon(key: String, light := false) -> Texture2D:
	var cache_key := key + (":white" if light else ":ink")
	if _icons.has(cache_key): return _icons[cache_key]
	var color: Color = Kit.WHITE if light else Kit.INK
	var path: String = ICONS.get(key,"M5 12h13m-6-6 6 6-6 6")
	var svg := '<svg width="48" height="48" viewBox="0 0 24 24" xmlns="http://www.w3.org/2000/svg"><path d="%s" fill="none" stroke="#%s" stroke-width="1.9" stroke-linecap="round" stroke-linejoin="round"/></svg>' % [path,color.to_html(false)]
	var pixels := Image.new()
	pixels.load_svg_from_string(svg)
	var texture := ImageTexture.create_from_image(pixels)
	_icons[cache_key] = texture
	return texture

static func marker(parent: Control, what: Texture2D, edge: float) -> TextureRect:
	var mark := TextureRect.new()
	mark.texture = what
	mark.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	mark.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	mark.custom_minimum_size = Vector2.ONE*edge
	mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(mark)
	return mark

static func stack(parent: Control, gap := 4) -> VBoxContainer:
	var group := VBoxContainer.new()
	group.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	group.add_theme_constant_override("separation",gap)
	group.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(group)
	return group

static func row(parent: Control, gap := 8) -> HBoxContainer:
	var group := HBoxContainer.new()
	group.add_theme_constant_override("separation",gap)
	group.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(group)
	return group

static func backed(fill: Color, edge: Color, radius: int, pad: int, strength := 1) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = fill
	s.border_color = edge
	s.set_border_width_all(strength)
	s.set_corner_radius_all(radius)
	s.set_content_margin_all(pad)
	s.anti_aliasing = true
	return s

static func plate(parent: Control, fill: Color, edge: Color, radius: int, pad: int, strength := 1) -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel",backed(fill,edge,radius,pad,strength))
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(p)
	return p

static func text(menu, parent: Control, copy: String, size: int, weighty := false, tone := Kit.INK) -> Label:
	var what: Label = menu.aligned_label(parent,copy,size,tone,weighty)
	what.mouse_filter = Control.MOUSE_FILTER_IGNORE
	what.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	return what

static func stretch_text(menu, parent: Control, copy: String, size: int, weighty := false, tone := Kit.INK) -> Label:
	var what := text(menu,parent,copy,size,weighty,tone)
	what.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	what.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return what

static func landing_course(game) -> int:
	var tour := Roster.campaign()
	for index in tour.size():
		var c: Dictionary = tour[index]
		if not game.cleared_courses.has(c.key) and game.course_is_unlocked(c.key):
			return index
	return tour.size()-1

static func build(menu) -> void:
	var tour := Roster.campaign()
	var selected := landing_course(menu.game)
	var done := 0
	for course: Dictionary in tour:
		if menu.game.cleared_courses.has(course.key): done += 1
	menu.column.add_theme_constant_override("separation",0)
	tidy_scroll(menu.scroller)
	var gallery := stack(menu.column,0)
	gallery.name = "CoursePaperTrail"
	gallery.clip_contents = true
	# Nodes are created in logical order within each chapter, but laid out
	# from the bottom up. Adjacent chapters share the same ribbon endpoint.
	var selected_stop: Button
	for part in range(ceili(tour.size()/10.0)-1,-1,-1):
		var chapter: Array = MAP_CHAPTERS[part % MAP_CHAPTERS.size()]
		var trail := Trail.new()
		trail.name = "TrailChapter%d" % (part+1)
		trail.configure(part,mini(10,tour.size()-part*10),chapter)
		gallery.add_child(trail)
		for j in trail.stops:
			var index: int = part*10+j
			var stop := course_stop(menu,trail,tour[index],index,index==selected,selected==0)
			trail.place(stop,j)
			if index==selected: selected_stop=stop
		if selected/10 == part:
			var slot := selected % 10
			var ticket := play_ticket(menu,trail,selected,done,selected_stop)
			trail.insert_ticket(ticket,slot)
	# ClubMenu restores its page scroll in a deferred call. Initial framing
	# belongs to the map and must use the *laid-out* ScrollContainer, not 0.
	if is_instance_valid(selected_stop):
		var active_trail: Trail=selected_stop.get_parent()
		active_trail.schedule_focus(menu.scroller,false)

static func _read_map(scroller: ScrollContainer, stop: Button) -> void:
	if not is_instance_valid(stop) or not is_instance_valid(scroller): return
	var trail: Trail = stop.get_parent()
	trail.tuck_ticket()
	trail.schedule_focus(scroller,true)

static func masthead(menu, layout: Control, skins: bool) -> void:
	var cover := plate(layout,Color("#58ded5") if menu.page == "Levels" else Color("#f4be73"),MAP_EDGE if menu.page == "Levels" else Color("#af7b4d"),17,4)
	var cover_style: StyleBoxFlat = cover.get_theme_stylebox("panel")
	cover_style.shadow_color = SHADOW
	cover_style.shadow_size = 2
	cover_style.shadow_offset = Vector2(0,2)
	var mast := row(cover,7)
	mast.name = "CampaignMasthead"
	var enamel: bool = menu.page == "Levels" and menu.game.pearl_reward_enabled("enamel_nameplate")
	var maker := plate(mast,Color("#eefdf6") if enamel else CREAM,Color("#46a9a7") if enamel else Color("#b98659"),12,5,2 if enamel else 1)
	maker.name = "PearlEnamelNameplate" if enamel else "GameNameplate"
	if enamel:
		var glaze := maker.get_theme_stylebox("panel") as StyleBoxFlat
		glaze.border_width_bottom = 3
		glaze.shadow_color = Color("#1d5b622e")
		glaze.shadow_size = 2
	var imprint := row(maker,5)
	var logomark := marker(imprint,icon("plunger"),24)
	logomark.modulate = Color("#318585") if enamel else Color("#b35346")
	var logo := text(menu,imprint,"TOILET SWING",24,true)
	maker.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var balance: int = menu.game.chest_earned_balance()
	var purse := plate(mast,Color("#ffe6a1"),Color("#bb9559"),11,5)
	purse.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var coins := str(balance) if balance<1_000_000 else ("%dM+" % floori(float(balance)/1_000_000.0) if balance<100_000_000 else "99M+")
	menu.coin_row(purse,coins + " earned" if skins and coins.length()<7 else coins,Kit.INK,17)
	purse.accessibility_name = "%d earned coins" % balance
	var about: Button = menu.action(mast,"About",menu.TEAL,Callable(menu,"show_page").bind("About"))
	about.name = "AboutButton"
	about.accessibility_name = "About Toilet Swing and privacy"
	about.tooltip_text = "About and privacy"
	about.custom_minimum_size = Vector2(49,49)
	about.icon = icon("info")
	about.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	about.add_theme_constant_override("icon_max_width",24)
	about.add_theme_font_size_override("font_size",1)
	about.add_theme_stylebox_override("normal",backed(Color.TRANSPARENT,Color.TRANSPARENT,10,0,0))
	for state in ["font_color","font_hover_color","font_pressed_color","font_hover_pressed_color","font_focus_color"]:
		about.add_theme_color_override(state,Color.TRANSPARENT)

static func dock(menu, parent: Control, tab: String, skins: bool) -> void:
	var shell := plate(parent,Color("#b3dcca"),Color("#819a88"),18,4)
	shell.name = "GameDock"
	var panel_style: StyleBoxFlat = shell.get_theme_stylebox("panel")
	panel_style.shadow_color = SHADOW
	panel_style.shadow_size = 2
	panel_style.shadow_offset = Vector2(0,2)
	var nav := row(shell,4)
	var tabs := [["Levels","course",tab in ["Levels","About"]],["Skins","shirt",skins]]
	if PearlRewards.CABINET_ENABLED:
		tabs.append(["Pearls","pearl",tab=="PearlCabinet"])
	for item in tabs:
		var active: bool = item[2]
		var b: Button = menu.action(nav,item[0],menu.PINK if active else menu.TEAL,Callable(menu,"show_page").bind("PearlCabinet" if item[0] == "Pearls" else item[0]))
		match String(item[0]):
			"Levels": b.name = "LevelsNavButton"
			"Skins": b.name = "SkinsNavButton"
			"Pearls": b.name = "PearlCabinetButton"
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.custom_minimum_size.y = 57
		b.accessibility_name = item[0]+(", selected" if active else "")
		if item[0]=="Pearls":
			b.accessibility_name = "Pearl Cabinet. %d earned.%s" % [menu.game.pearls, " Selected." if active else ""]
		var idle := backed(Color("#216b5a") if active else Color("#fff1cc"),
			Kit.SELECTION_EDGE if active else Color("#b4aa81"),13,6,1)
		idle.border_width_bottom = 3 if active else 2
		b.add_theme_stylebox_override("normal",idle)
		b.add_theme_stylebox_override("hover",backed(Color("#2c7967") if active else Color("#fff5df"),
			idle.border_color,13,6,idle.border_width_left))
		b.add_theme_stylebox_override("pressed",backed(Color("#195649") if active else Color("#e7d6b9"),
			idle.border_color,13,6,idle.border_width_left))
		b.add_theme_stylebox_override("hover_pressed",b.get_theme_stylebox("pressed"))
		caption(menu,b,item[0],icon(item[1],active),18,Kit.WHITE if active else Kit.INK)

static func caption(menu, b: Button, copy: String, texture: Texture2D, pt: int, tone: Color) -> void:
	# The concise front label is grouped with its icon. Retain the full
	# Button.text for keyboard/accessibility and old regression selectors.
	for state in ["font_color","font_hover_color","font_pressed_color","font_hover_pressed_color","font_focus_color","font_disabled_color"]:
		b.add_theme_color_override(state,Color.TRANSPARENT)
	b.add_theme_font_size_override("font_size",1)
	var center := CenterContainer.new()
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var inline := row(center,7)
	marker(inline,texture,21)
	text(menu,inline,copy,pt,true,tone)

static func tidy_scroll(scroller: ScrollContainer) -> void:
	var rail := scroller.get_v_scroll_bar()
	var track := backed(Color.TRANSPARENT,Color.TRANSPARENT,2,0,0)
	var thumb := backed(Color("#b7a68a"),Color.TRANSPARENT,2,0,0)
	for box in [track,thumb]:
		box.content_margin_left = 2
		box.content_margin_right = 2
		box.content_margin_top = 2
		box.content_margin_bottom = 2
	rail.add_theme_stylebox_override("scroll",track)
	for state in ["grabber","grabber_highlight","grabber_pressed"]: rail.add_theme_stylebox_override(state,thumb)

static func play_ticket(menu, trail: Control, index: int, done: int, stop: Button) -> PanelContainer:
	var game = menu.game
	var course: Dictionary = Roster.campaign()[index]
	var finished := done>=Roster.COURSES.size()
	var shell := plate(trail,CREAM,MAP_EDGE,20,11,2)
	shell.name = "FeaturedCourse"
	shell.set_meta("course_key",course.key)
	var box_style: StyleBoxFlat = shell.get_theme_stylebox("panel")
	box_style.border_width_bottom = 4
	box_style.shadow_size = 3
	box_style.shadow_color = Color("#26495337")
	box_style.shadow_offset = Vector2(0,2)
	var body := stack(shell,6)
	var head := row(body,8)
	var art := Control.new()
	art.name = "MascotStage"
	art.custom_minimum_size = Vector2(60,60)
	art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	head.add_child(art)
	var badge := Panel.new()
	badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	badge.add_theme_stylebox_override("panel",backed(Color("#8fe4d6"),MAP_EDGE,28,0,1))
	art.add_child(badge)
	badge.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	menu.cosmetic_preview(art,game.equipped,true,game.toilet_skin)
	var model: Control = art.get_child(1)
	model.custom_minimum_size = Vector2.ZERO
	model.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var copy := stack(head,0)
	copy.alignment=BoxContainer.ALIGNMENT_CENTER
	var info := row(copy,6)
	var cue := "TOUR COMPLETE" if finished else "YOUR NEXT STOP"
	stretch_text(menu,info,cue,13,true,MAP_EDGE)
	var count := text(menu,info,"%d / %d cleared" % [done,Roster.COURSES.size()],13,false,Kit.MUTED)
	count.name="CampaignProgressCount"
	if PearlRewards.CABINET_ENABLED:
		if finished and game.pearl_reward_enabled("royal_pearl"):
			var seal := marker(info,icon("pearl"),19)
			seal.name = "RoyalPearlStamp"
			seal.accessibility_name = "Royal Pearl tour-completion mark"
		else:
			var pearls: int = game.pearls
			var p := text(menu, info, "◆ %s" % (str(pearls) if pearls < 1000 else "999+"), 13, true, MAP_EDGE)
			p.name = "CampaignPearlCount"
			p.accessibility_name = "%d Pearls earned" % pearls
			var next := PearlRewards.next_locked(pearls, game.cleared_courses)
			if not next.is_empty():
				var prize: Dictionary = PearlRewards.ITEMS[next]
				var requirement := "%d Pearls" % int(prize.goal) if next != "royal_pearl" else "all original 50 courses"
				p.accessibility_name += ". Next: %s at %s." % [prize.name,requirement]
				p.tooltip_text = p.accessibility_name
	var title := stretch_text(menu,copy,course.title,25,true)
	title.name="FeaturedCourseTitle"
	title.add_theme_constant_override("line_spacing",-5)
	var actions := row(body,8)
	var action_label := "Replay" if finished else ("Play" if index==0 else "Continue")
	var button_copy := ("%s: %s" % [action_label,course.title]) if index!=0 else "Play level"
	var launch: Button = menu.action(actions,button_copy,menu.GREEN,Callable(game,"launch_course").bind(course.key))
	launch.name = "level1CourseButton" if index==0 else "ContinueCourseButton"
	launch.accessibility_name = "%s %s" % [action_label,course.title]
	launch.set_meta("course_key",course.key)
	launch.custom_minimum_size = Vector2(88,57)
	launch.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	raised_button(launch,CORAL,Color("#a95a49"))
	caption(menu,launch,action_label,icon("replay" if finished else "play"),22,Kit.INK)
	var browse: Button = menu.action(actions,"Browse courses",menu.TEAL,_read_map.bind(menu.scroller,stop))
	browse.name="BrowseCoursesButton"
	browse.custom_minimum_size=Vector2(121,57)
	browse.accessibility_name="Browse the map starting at level %d" % [index+1]
	raised_button(browse,Color("#a2eade"),Color("#548c85"))
	caption(menu,browse,"See map",icon("up"),17,Kit.INK)
	DailyRollCard.build(menu,body)
	return shell

static func raised_button(b: Button, fill: Color, edge: Color, dark_text := true) -> void:
	for state in ["normal","hover","pressed","hover_pressed","disabled"]:
		var tint := fill
		if state=="hover": tint=tint.lightened(.065)
		elif state in ["pressed","hover_pressed"]: tint=tint.darkened(.095)
		elif state=="disabled": tint=Color("#e8e5d6")
		var look := backed(tint,edge if state!="disabled" else Color("#b7b1a0"),13,8)
		look.border_width_bottom = 2 if state in ["pressed","hover_pressed","disabled"] else 4
		b.add_theme_stylebox_override(state,look)
	var tone := Kit.INK if dark_text else Kit.IVORY
	for state in ["font_color","font_hover_color","font_pressed_color","font_hover_pressed_color","font_focus_color"]:
		b.add_theme_color_override(state,tone)

static func course_stop(menu, trail: Control, c: Dictionary, index: int, featured: bool, first_is_hero: bool) -> Button:
	var game = menu.game
	var available: bool = game.course_is_unlocked(c.key)
	var cleared: bool = game.cleared_courses.has(c.key)
	var stars: int = game.course_star_count(c.key)
	var action_word := "Replay" if cleared else ("Play" if available else "Locked")
	var b: Button = menu.action(trail,"%s %s" % [action_word,c.title],menu.TEAL,Callable(game,"launch_course").bind(c.key))
	b.name = "FirstCourseSticker" if index==0 and first_is_hero else String(c.key)+"CourseButton"
	b.disabled = not available
	if not available: b.focus_mode=Control.FOCUS_NONE
	b.set_meta(&"course_key",c.key)
	b.set_meta(&"course_index",index)
	b.accessibility_name="Level %d. %s %s." % [index+1,action_word,c.title]
	if cleared: b.accessibility_name+=" %d of 3 stars." % stars
	if not available and index>0: b.accessibility_name+=" Clear %s to unlock." % Roster.campaign()[index-1].title
	# Preserve the full title for keyboards and screen readers. The painted
	# stop itself is just its number, plus the rating if it was cleared.
	for state in ["normal","hover","pressed","hover_pressed","disabled","focus"]:
		b.add_theme_stylebox_override(state,StyleBoxEmpty.new())
	for color_name in ["font_color","font_hover_color","font_pressed_color","font_hover_pressed_color","font_focus_color","font_disabled_color"]:
		b.add_theme_color_override(color_name,Color.TRANSPARENT)
	b.add_theme_font_size_override("font_size",1)
	var face := Trail.Puck.new()
	face.name="Puck"
	face.number=index+1
	face.earned=stars
	face.current=featured
	face.available=available
	b.add_child(face)
	face.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	return b

static func backdrop(menu) -> void:
	var album := AlbumLining.new()
	album.name = "AlbumPaper"
	album.map_page = menu.page == "Levels"
	album.pearl_cover = menu.page == "SkinCollection" and menu.game.pearl_reward_enabled("pearl_cover")
	menu.add_child(album)
	album.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

class AlbumLining extends Control:
	var map_page := false
	var pearl_cover := false
	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		resized.connect(queue_redraw)
	func _draw() -> void:
		draw_rect(Rect2(Vector2.ZERO,size),Color("#b8f6f4") if map_page else PAPER)
		if pearl_cover:
			for row_id in 48:
				var t := float(row_id) / 47.0
				var band := Color("#b6f0e2").lerp(Color("#efd5ec"),smoothstep(0.0,1.0,t))
				var y0 := size.y * row_id / 48.0
				draw_rect(Rect2(0,y0,size.x,ceilf(size.y/48.0)+1.0),band)
			var glint := Color("#fff9e8")
			draw_line(Vector2(10,0),Vector2(10,size.y),glint,2.0,true)
			draw_line(Vector2(size.x-10,0),Vector2(size.x-10,size.y),glint,2.0,true)
		for y in range(17,int(size.y),31):
			var shift := 7 if (y/31)%2==0 else 0
			for x in range(9,int(size.x),31):
				draw_circle(Vector2(x+shift,y),.82,Color("#b79f7426"),true,-1,true)
		var crease := Color("#2e8f9b39") if map_page else Color("#b2996d38")
		draw_line(Vector2(7,0),Vector2(7,size.y),crease,1.6,true)
		draw_line(Vector2(size.x-7,0),Vector2(size.x-7,size.y),crease,1.6,true)
