extends RefCounted
## The campaign shell. Use the gameplay's exact launch gate; this menu does
## not grant access, rewrite a save, or infer clears from nonzero progress.
const Kit := preload("res://SwingTheme.gd")
const Roster := preload("res://CourseProgression.gd")
const Stamp := preload("res://CourseStamp.gd")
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
# Variety matters in the album even before the courses unlock: neighboring
# stickers alternate pool blues, lemon, coral, fern, and violet.
const TOUR_SWATCHES := [
	"#83cfb2","#67cce6","#f5c367","#8ca8e6","#ee9eae",
	"#ef916f","#f5d45e","#cf9edc","#9acffa","#9ad8b9",
	"#efa9dc","#aedd76","#73c7dc","#8cd2a6","#f3be70",
	"#c299e2","#ecb67b","#eb9881","#72c9c0","#f5bf7d",
	"#e6ba6d","#f39881","#edadd0","#a9d47c","#bda2dc",
	"#eeb282","#e89bb6","#91baf0","#faab88","#a6d6ad",
]
const ICONS := {
	"plunger":"M15 3 18 5 11 13m-3-2 6 5-2 5-8-7 4-3zm-5 4 10 8",
	"course":"M4 19h3V9h5V5h8v14H9m6-10 2 2 3-3",
	"shirt":"M8 4 3 7l3 5 2-1v9h8v-9l2 1 3-5-5-3a4 4 0 0 1-8 0Z",
	"down":"m6 9 6 6 6-6",
	"info":"M12 3a9 9 0 1 1 0 18 9 9 0 1 1 0-18zm0 7v6m0-9h.01",
	"play":"m9 5 10 7-10 7Z",
	"replay":"M5 10a7 7 0 1 1 .8 6M5 5v5h5",
	"chevrons":"m6 5 7 7-7 7m6-14 7 7-7 7",
}
const DETAILS := [
	["600 m · First swings",Color("#a5ccc3"),"Bowl to bowl. Find the last roll."],
	["840 m · Slide shortcut",Color("#92d7cd"),"Catch the showers or take the big slide."],
	["317 m · Container grind",Color("#f1c982"),"Chain the cranes or grind a container edge."],
	["425 m · Long glides",Color("#a6cddb"),"Take the deck, or swing below the railings."],
	["176 m · High and low",Color("#edb9aa"),"Climb to the paper shop above the atrium."],
	["Stage chicanes",Color("#e8a48c"),"Swing between the stages and ride the Ferris wheel."],
	["Short-rope sprint",Color("#efd189"),"Skim the washers or dive into the spin cycle."],
	["Moving pendulum",Color("#d3be7e"),"Wake the bell to open a route through the tower."],
	["Climb then dive",Color("#acc7df"),"Climb to the gondolas and drop into the snow chute."],
	["Open-space recatch",Color("#aecac6"),"A wormhole is faster than the airlock route."],
]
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

static func details(slot: int) -> Dictionary:
	var item: Dictionary = Roster.campaign()[slot]
	var original := Roster.index_of(item.key)
	if original < DETAILS.size():
		var legacy: Array = DETAILS[original]
		return {"hint":legacy[0],"tone":Color(TOUR_SWATCHES[original]),"summary":legacy[2]}
	return {"hint":String(item.get("hook","Swing for the roll.")),
		"tone":Color(TOUR_SWATCHES[slot]) if slot < TOUR_SWATCHES.size() else item.get("accent", MINT),
		"summary":String(item.get("hook","Swing for the roll")) + "."}

static func landing_course(game) -> int:
	var tour := Roster.campaign()
	for index in tour.size():
		var c: Dictionary = tour[index]
		if not game.cleared_courses.has(c.key) and game.course_is_unlocked(c.key):
			return index
	return tour.size()-1

static func build(menu) -> void:
	var game = menu.game
	var tour := Roster.campaign()
	var selected := landing_course(game)
	var done := 0
	for item: Dictionary in tour:
		if game.cleared_courses.has(item.key): done += 1
	menu.column.add_theme_constant_override("separation",14)
	tidy_scroll(menu.scroller)
	hero(menu,selected,done>=tour.size())
	var anchor := Control.new()
	progress_panel(menu,selected,done,anchor)
	var gateway := row(menu.column)
	gateway.name = "CourseBrowserAnchor"
	stretch_text(menu,gateway,"Follow the roll",27,true)
	text(menu,gateway,"%d stops" % tour.size(),16,true,MAP_EDGE)
	var gallery := stack(menu.column,14)
	gallery.name = "CoursePaperTrail"
	var selected_stop: Control = null
	for part in ceili(float(tour.size()) / 10.0):
		var chapter: Array = MAP_CHAPTERS[part % MAP_CHAPTERS.size()]
		var field := Color(chapter[1])
		var ink := Color(chapter[2])
		var panel := plate(gallery,field,ink,24,10,2)
		panel.name = "TrailChapter%d" % (part + 1)
		panel.get_theme_stylebox("panel").border_width_bottom = 4
		var chapter_body := stack(panel,4)
		var header := row(chapter_body,6)
		marker(header,icon("plunger"),27)
		stretch_text(menu,header,chapter[0],21,true)
		text(menu,header,"%02d–%02d" % [part * 10 + 1,mini(tour.size(),(part + 1) * 10)],15,true)
		var trail := PaperTrail.new()
		trail.mouse_filter = Control.MOUSE_FILTER_IGNORE
		trail.ink = ink
		trail.stops = mini(10,tour.size()-part*10)
		trail.custom_minimum_size.y = trail.stops * PaperTrail.GAP + 11.0
		chapter_body.add_child(trail)
		for j in trail.stops:
			var index := part*10+j
			var stop := course_stop(menu,trail,tour[index],index,index==selected,selected==0,ink)
			trail.place(stop,j)
			if index==selected: selected_stop = stop
	# The primary Play remains above the fold. Courses jumps to your actual
	# next stamp, with the previous stop still visible for context.
	if selected_stop != null:
		anchor.set_meta(&"focus_stop",selected_stop)
	menu.column.add_child(anchor)
	anchor.custom_minimum_size.y = 4

static func masthead(menu, layout: Control, skins: bool) -> void:
	var cover := plate(layout,Color("#58ded5") if menu.page == "Levels" else Color("#f4be73"),MAP_EDGE if menu.page == "Levels" else Color("#af7b4d"),17,4)
	var cover_style: StyleBoxFlat = cover.get_theme_stylebox("panel")
	cover_style.shadow_color = SHADOW
	cover_style.shadow_size = 2
	cover_style.shadow_offset = Vector2(0,2)
	var mast := row(cover,7)
	mast.name = "CampaignMasthead"
	var maker := plate(mast,CREAM,Color("#b98659"),12,5)
	var imprint := row(maker,5)
	var logomark := marker(imprint,icon("plunger"),24)
	logomark.modulate = Color("#b35346")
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
	for item in [["Levels","course",tab in ["Levels","About"]],["Skins","shirt",skins]]:
		var active: bool = item[2]
		var b: Button = menu.action(nav,item[0],menu.PINK if active else menu.TEAL,Callable(menu,"show_page").bind(item[0]))
		b.name = "LevelsNavButton" if item[0]=="Levels" else "SkinsNavButton"
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.custom_minimum_size.y = 57
		b.accessibility_name = item[0]+(", selected" if active else "")
		var idle := backed(Color("#216b5a") if active else Color("#fff1cc"),
			Kit.SELECTION_EDGE if active else Color("#b4aa81"),13,6,1)
		idle.border_width_bottom = 3 if active else 2
		b.add_theme_stylebox_override("normal",idle)
		b.add_theme_stylebox_override("hover",backed(Color("#2c7967") if active else Color("#fff5df"),
			idle.border_color,13,6,idle.border_width_left))
		b.add_theme_stylebox_override("pressed",backed(Color("#195649") if active else Color("#e7d6b9"),
			idle.border_color,13,6,idle.border_width_left))
		b.add_theme_stylebox_override("hover_pressed",b.get_theme_stylebox("pressed"))
		caption(menu,b,item[0],icon(item[1],active),20,Kit.WHITE if active else Kit.INK)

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

static func hero(menu, index: int, finished: bool) -> void:
	var game = menu.game
	var wave := Color("#3bcfd2")
	var course: Dictionary = Roster.campaign()[index]
	var info := details(index)
	var hero_shell := plate(menu.column,CREAM,Color("#9c987d"),23,0)
	var hero_style: StyleBoxFlat = hero_shell.get_theme_stylebox("panel")
	hero_style.border_width_bottom = 3
	hero_shell.name = "FeaturedCourse"
	hero_shell.set_meta("course_key",course.key)
	hero_shell.clip_contents = true
	var body := stack(hero_shell,0)
	var stage := Control.new()
	stage.name = "MascotStage"
	stage.custom_minimum_size.y = clampf(menu.get_viewport_rect().size.y * .191,151,199)
	stage.mouse_filter = Control.MOUSE_FILTER_IGNORE
	body.add_child(stage)
	var scene_art := SplashPoster.new()
	scene_art.tone = info.tone
	stage.add_child(scene_art)
	scene_art.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var art := Control.new()
	art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stage.add_child(art)
	art.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	art.anchor_left = .47
	art.offset_top = 0
	art.offset_right = 2
	art.offset_bottom = -5
	menu.cosmetic_preview(art,game.equipped,true,game.toilet_skin)
	# The preview is rendered with the actual equipped Shitter and toilet.
	var model: Control = art.get_child(0)
	model.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	model.custom_minimum_size = Vector2.ZERO

	var paper := MarginContainer.new()
	paper.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stage.add_child(paper)
	paper.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	paper.anchor_right = .52
	paper.offset_left = 21
	paper.offset_top = 15
	var stage_copy := stack(paper,2)
	stage_copy.alignment = BoxContainer.ALIGNMENT_CENTER
	var kicker := text(menu,stage_copy,"THE PAPER TRAIL",15,true,MAP_EDGE)
	kicker.name = "CampaignName"
	var cover := text(menu,stage_copy,"On a\nroll.",41,true)
	cover.add_theme_constant_override("line_spacing",-12)
	var note := text(menu,stage_copy,"50 stops. One roll.",15,false,Kit.MUTED)
	note.add_theme_constant_override("line_spacing",-2)
	var stage_end := ColorRect.new()
	stage_end.color = wave.darkened(.13)
	stage_end.custom_minimum_size.y = 2
	stage_end.mouse_filter = Control.MOUSE_FILTER_IGNORE
	body.add_child(stage_end)

	var pad := MarginContainer.new()
	pad.mouse_filter = Control.MOUSE_FILTER_IGNORE
	body.add_child(pad)
	for side in ["left","right","top","bottom"]: pad.add_theme_constant_override("margin_"+side,15)
	var desc := stack(pad,4)
	var stamp := row(desc)
	stretch_text(menu,stamp,"COURSE %02d  /  %02d" % [index+1,Roster.COURSES.size()],15,true,Color("#2d6c59"))
	var label := "Tour complete" if finished else "First swing" if index==0 else "Up next"
	var chip := plate(stamp,Color("#f7dc93"),Color("#c6a566"),8,3)
	text(menu,chip,label,14,true,Kit.MUTED)
	var name_line := stretch_text(menu,desc,String(course.title),32,true)
	name_line.name = "FeaturedCourseTitle"
	name_line.add_theme_constant_override("line_spacing",-5)
	stretch_text(menu,desc,info.summary,17,false,Kit.MUTED)
	var gap := Control.new()
	gap.custom_minimum_size.y = 6
	gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	desc.add_child(gap)
	var action_label := "Replay" if finished else "Play" if index==0 else "Continue"
	var button_copy := ("%s: %s" % [action_label,course.title]) if index!=0 else "Play level"
	var launch: Button = menu.action(desc,button_copy,menu.GREEN,Callable(game,"launch_course").bind(course.key))
	launch.name = "level1CourseButton" if index==0 else "ContinueCourseButton"
	launch.accessibility_name = "%s %s" % [action_label,course.title]
	launch.set_meta("course_key",course.key)
	launch.custom_minimum_size.y = 64
	raised_button(launch,CORAL,Color("#a56955"))
	caption(menu,launch,action_label,icon("replay" if finished else "play"),22,Kit.INK)

static func progress_panel(menu, selected: int, cleared_count: int, anchor: Control) -> void:
	var deck := plate(menu.column,Color("#fef3b6"),Color("#b68b31"),16,9)
	var border: StyleBoxFlat = deck.get_theme_stylebox("panel")
	border.border_width_bottom = 2
	deck.name = "CampaignProgress"
	var body := stack(deck,1)
	var top := row(body,7)
	var copy := stack(top,0)
	text(menu,copy,"Roll call",20,true)
	var total := Roster.COURSES.size()
	var stats := text(menu,copy,"%d / %d cleared" % [cleared_count,total],16,false,Kit.MUTED)
	stats.name = "CampaignProgressCount"
	var browse: Button = menu.action(top,"Browse courses",menu.TEAL,_browse.bind(menu,anchor))
	browse.name = "BrowseCoursesButton"
	browse.custom_minimum_size = Vector2(155,50)
	browse.accessibility_name = "Browse all %d courses" % total
	var quiet := backed(Color("#8ce9ef"),MAP_EDGE,9,3)
	browse.add_theme_stylebox_override("normal",quiet)
	caption(menu,browse,"See map",icon("down"),18,Kit.INK)
	var ribbon := CourseTape.new()
	ribbon.custom_minimum_size.y = 13
	ribbon.cursor = selected if cleared_count < total else -1
	for entry: Dictionary in Roster.campaign(): ribbon.clears.append(menu.game.cleared_courses.has(entry.key))
	ribbon.name = "CampaignProgressTape"
	ribbon.accessibility_name = stats.text
	body.add_child(ribbon)

static func _browse(menu, anchor: Control) -> void:
	if not is_instance_valid(anchor) or not anchor.is_inside_tree(): return
	var target: Control = anchor.get_meta(&"focus_stop", null) as Control
	if not is_instance_valid(target): return
	var lead: float = minf(145.0, menu.scroller.size.y * .30)
	menu.scroller.scroll_vertical += roundi(target.global_position.y-menu.scroller.global_position.y-lead)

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

static func course_stop(menu, trail: Control, c: Dictionary, index: int, featured: bool, first_is_hero: bool, ink: Color) -> Button:
	var game = menu.game
	var available: bool = game.course_is_unlocked(c.key)
	var cleared: bool = game.cleared_courses.has(c.key)
	var prev := String(Roster.campaign()[index-1].title) if index > 0 else ""
	var unlock_copy := "Clear " + prev
	var words_action := "Replay" if cleared else "Play" if available else "Locked"
	var b: Button = menu.action(trail,"%s %s" % [words_action,c.title],menu.TEAL,Callable(game,"launch_course").bind(c.key))
	b.name = "FirstCourseSticker" if index==0 and first_is_hero else String(c.key)+"CourseButton"
	b.disabled = not available
	if not available: b.focus_mode = Control.FOCUS_NONE
	b.set_meta(&"course_key",c.key)
	b.set_meta(&"course_index",index)
	b.accessibility_name = "Level %d. %s %s." % [index+1,words_action,c.title]
	if not available: b.accessibility_name += " " + unlock_copy + " to unlock."
	b.tooltip_text = b.accessibility_name
	var fill := Color("#ffb58b") if featured and not cleared else Color("#fffdf0")
	for state in ["normal","hover","pressed","hover_pressed","disabled"]:
		var tint := fill
		if state=="disabled": tint = Color("#e8f0ed")
		if state=="hover": tint = fill.lightened(.07)
		if state.begins_with("pressed") or state=="hover_pressed": tint = fill.darkened(.06)
		var face := backed(tint,ink,18,0,2)
		face.border_width_bottom = 4 if state=="normal" else 2
		b.add_theme_stylebox_override(state,face)
	for state in ["font_color","font_hover_color","font_pressed_color","font_hover_pressed_color","font_focus_color","font_disabled_color"]:
		b.add_theme_color_override(state,Color.TRANSPARENT)
	b.add_theme_font_size_override("font_size",1)
	var inset := MarginContainer.new()
	inset.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(inset)
	inset.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side in ["left","right"]: inset.add_theme_constant_override("margin_"+side,9)
	var face_row := row(inset,7)
	var medallion := plate(face_row,details(index).tone if available else Color("#c4d1cd"),ink,22,4)
	medallion.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	marker(medallion,Stamp.glyph(c.key),30)
	var copy := stack(face_row,0)
	copy.alignment = BoxContainer.ALIGNMENT_CENTER
	var small := "%02d  •  %s" % [index+1,"★ CLEARED" if cleared else "UP NEXT" if featured else "READY" if available else "LOCKED"]
	text(menu,copy,small,12,true,MAP_EDGE)
	var title := stretch_text(menu,copy,c.title,15,true)
	title.add_theme_constant_override("line_spacing",-3)
	if not available:
		marker(face_row,Kit.icon("lock"),15).size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return b

class PaperTrail extends Control:
	const GAP := 88.0
	const CURVE := [.27,.46,.72,.67,.43,.27,.35,.59,.73,.53]
	var ink := MAP_EDGE
	var stops := 10
	func _ready() -> void:
		resized.connect(queue_redraw)
	func place(b: Button, n: int) -> void:
		b.anchor_left = CURVE[n]
		b.anchor_right = CURVE[n]
		b.offset_left = -102.0
		b.offset_right = 102.0
		b.offset_top = GAP * n + 8.0
		b.offset_bottom = GAP * n + 79.0
	func _draw() -> void:
		if size.x <= 0: return
		var points := PackedVector2Array()
		for n in stops:
			var center := Vector2(CURVE[n]*size.x,n*GAP+43.5)
			if n == 0:
				points.append(Vector2(center.x,0))
			else:
				var p := Vector2(CURVE[n-1]*size.x,(n-1)*GAP+43.5)
				for step in range(1,17):
					var t := step/16.0
					points.append(Vector2(lerpf(p.x,center.x,smoothstep(0.0,1.0,t)),lerpf(p.y,center.y,t)))
			points.append(center)
		points.append(Vector2(points[-1].x,size.y))
		draw_polyline(points,Color(ink,.58),37,true)
		draw_polyline(points,Color("#fff5d9"),31,true)
		draw_dashed_line(Vector2(14,0),Vector2(14,size.y),Color(ink,.25),1.0,5.0)
		for y in range(32,int(size.y),60):
			var x := size.x-19 if y/GAP<3 or int(y/GAP)%2==0 else 19.0
			draw_circle(Vector2(x,y),6.0,Color(ink,.20),false,1.6,true)
			draw_circle(Vector2(x+5.0,y+13),2.5,Color(ink,.28),true,-1,true)
		# Short perforations between sheets, visible through the bends.
		for i in range(8,points.size()-1,16):
			var axis := points[i].direction_to(points[i+1]).orthogonal()
			draw_dashed_line(points[i]-axis*12.0,points[i]+axis*12.0,Color(ink,.58),1.7,4.0)

static func backdrop(menu) -> void:
	var album := AlbumLining.new()
	album.name = "AlbumPaper"
	album.map_page = menu.page == "Levels"
	menu.add_child(album)
	album.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

class AlbumLining extends Control:
	var map_page := false
	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		resized.connect(queue_redraw)
	func _draw() -> void:
		draw_rect(Rect2(Vector2.ZERO,size),Color("#b8f6f4") if map_page else PAPER)
		for y in range(17,int(size.y),31):
			var shift := 7 if (y/31)%2==0 else 0
			for x in range(9,int(size.x),31):
				draw_circle(Vector2(x+shift,y),.82,Color("#b79f7426"),true,-1,true)
		var crease := Color("#2e8f9b39") if map_page else Color("#b2996d38")
		draw_line(Vector2(7,0),Vector2(7,size.y),crease,1.6,true)
		draw_line(Vector2(size.x-7,0),Vector2(size.x-7,size.y),crease,1.6,true)

class CourseTape extends Control:
	var clears: Array[bool] = []
	var cursor := -1
	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		resized.connect(queue_redraw)
	func _draw() -> void:
		if clears.is_empty(): return
		var section := size.x/float(clears.size())
		for i in clears.size():
			var x := section*i
			var w := maxf(2,section-2.0)
			var tint := Color("#2b9677") if clears[i] else Color("#cbdace")
			if i==cursor: tint = Color("#cf7055")
			var h := 12.0 if i==cursor else 7.0
			draw_rect(Rect2(x,(size.y-h)*.5,w,h),tint)

class SplashPoster extends Control:
	const SUN := Color("#ffd177")
	const POOL := Color("#46e1df")
	var tone := Color("#b9dacd")
	const INNER := Color("#e1eee1")
	const SHORE := Color("#d1e5cf")
	const REEF := Color("#9fcaad")
	const ROUTE := Color("#6a9c8e")
	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		resized.connect(queue_redraw)
	func _shape(fractions: Array, tint: Color) -> void:
		var pts := PackedVector2Array()
		for p: Vector2 in fractions: pts.append(size*p)
		draw_colored_polygon(pts,tint)
	func _draw() -> void:
		draw_rect(Rect2(Vector2.ZERO,size),POOL.lerp(tone,.29))
		_shape([Vector2(0,0),Vector2(.44,0),Vector2(.42,.30),Vector2(.44,.60),
			Vector2(.36,.89),Vector2(.33,1),Vector2(0,1)],Color("#eeffd2"))
		_shape([Vector2(.38,0),Vector2(.45,0),Vector2(.40,.27),Vector2(.48,.49),
			Vector2(.43,.78),Vector2(.36,1),Vector2(.33,1),Vector2(.41,.63),
			Vector2(.39,.32)],Color("#fff2b9a0"))
		var anchor := size*Vector2(.75,.54)
		var d := size.y*.407
		draw_circle(anchor+Vector2(0,7),d+6,Color("#5c695242"),true,-1,true)
		draw_circle(anchor+Vector2(0,3.9),d+4.5,Color("#277259"),true,-1,true)
		draw_circle(anchor,d+4.5,Color("#325a47"),true,-1,true)
		draw_circle(anchor,d+1.7,Color("#fff5df"),true,-1,true)
		draw_circle(anchor,d-4,Color("#c7874f"),true,-1,true)
		draw_circle(anchor+Vector2(0,-2.5),d-5,SUN,true,-1,true)
		draw_arc(anchor+Vector2(0,-2.5),d-8,3.2,5.49,45,Color("#fff0bd"),2.0,true)
		var stage_shadow := Transform2D(0,Vector2(1,.28),0,anchor+Vector2(0,d*.60))
		draw_set_transform_matrix(stage_shadow)
		draw_circle(Vector2.ZERO,d*.61,Color("#9c6d4e3e"),true,-1,true)
		draw_set_transform(Vector2.ZERO,0,Vector2.ONE)
		var start := size*Vector2(.42,.79)
		var end := size*Vector2(.995,.30)
		var points := PackedVector2Array()
		for k in 19:
			var t := float(k)/18.0
			var s := start.lerp(end,t)+Vector2(8,-38)*sin(t*PI)
			points.append(s)
		for k in range(0,points.size()-1,2):
			draw_line(points[k],points[k+1],Color(ROUTE,.8),2,true)
		# Warm reflections and small sparkle strokes lifted from the pool tiles.
		for p: Vector2 in [Vector2(.46,.21),Vector2(.93,.37),Vector2(.54,.60),Vector2(.87,.80)]:
			var c := size*p
			draw_line(c-Vector2(4,0),c+Vector2(4,0),Color("#fff4c6"),1.5,true)
			draw_line(c-Vector2(0,5),c+Vector2(0,5),Color("#fff4c6"),1.5,true)
		for y in range(10,38,9):
			var q := size.y-float(y)
			draw_line(Vector2(0,q),Vector2(size.x*.45,q+4),Color(REEF,.30),1,true)
