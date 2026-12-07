extends SceneTree
## Native menu portrait input and captures. Use a new XDG_DATA_HOME.
const SAVE := "user://career.cfg"
const ROSTER := preload("res://CourseProgression.gd")
var dims := Vector2i(375,667)
var pictures := ""
var assertions := 0
var failures := 0

func _initialize() -> void: call_deferred("run")

func verify(ok: bool, description: String) -> void:
	assertions += 1
	if ok: return
	failures += 1
	push_error(description)

func frames(count := 6) -> void:
	for n in count: await process_frame

func find(id: String) -> Node:
	return current_scene.menu.find_child(id,true,false)

func tap(id: String) -> void:
	var button := find(id) as Button
	if not is_instance_valid(button):
		verify(false,"Missing expected touch target: " + id)
		return
	var at := button.get_global_rect().get_center()
	if current_scene.menu.scroller.is_ancestor_of(button):
		verify(current_scene.menu.scroller.get_global_rect().has_point(at),"Expected above-fold touch target: " + id)
	for pressed in [true,false]:
		var touch := InputEventScreenTouch.new()
		touch.position = at
		touch.pressed = pressed
		root.push_input(touch,true)
	await frames()

func open_home() -> void:
	change_scene_to_file("res://GiantBathroom.tscn")
	await scene_changed
	await frames()

func capture(id: String) -> void:
	if pictures.is_empty() or DisplayServer.get_name()=="headless": return
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var frame := root.get_texture().get_image()
	verify(frame.get_size()==dims and frame.save_png(pictures.path_join(id+".png"))==OK, "Picture " + id)

func run() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg=="--tall": dims=Vector2i(390,844)
		if arg.begins_with("--pictures="): pictures=arg.trim_prefix("--pictures=")
	if FileAccess.file_exists(SAVE):
		push_error("Use empty XDG_DATA_HOME")
		quit(2)
		return
	root.size=dims
	await open_home()
	var game = current_scene
	verify(game.menu.page=="Levels" and find("FeaturedCourse").get_meta("course_key","")=="level1",
		"Fresh album features the Giant Public Bathroom")
	verify((find("CampaignProgressCount") as Label).text==("0 / %d cleared" % ROSTER.COURSES.size()),"Fresh clear count")
	var gallery := find("CoursePaperTrail") as VBoxContainer
	verify(is_instance_valid(gallery) and gallery.get_child_count()==5,"Five themed chapters contain the paper trail")
	# Measure the rendered coordinates in play order, not scene-tree order.
	# Five groups of ten must still read as *one* upwards journey.
	var keys: Dictionary={}
	var layout_ok:=true
	var faces_ok:=true
	var names_ok:=true
	var last:=Rect2()
	var joins_ok:=true
	var last_chapter: Control
	for i in ROSTER.PATH.size():
		var key: String=ROSTER.PATH[i]
		var b:=gallery.find_child("FirstCourseSticker" if i==0 else key+"CourseButton",true,false) as Button
		if not b: layout_ok=false;continue
		var canvas: Control=b.get_parent()
		var puck=b.get_node("Puck")
		var bounds:=b.get_global_rect()
		if i>0:
			layout_ok=layout_ok and bounds.end.y<last.position.y
			if i%10==0:
				joins_ok=joins_ok and absf(canvas.get_global_rect().end.y-last_chapter.get_global_rect().position.y)<1.0
		layout_ok=layout_ok and canvas.get_global_rect().grow(1).encloses(bounds) and bounds.size.x >= 64 and bounds.size.y >= 64
		faces_ok=faces_ok and puck.number==i+1 and puck.earned==0 and puck.star_positions().is_empty() and puck.current==(i==0)
		names_ok=names_ok and b.get_meta("course_index")==i and b.get_meta("course_key")==key
		names_ok=names_ok and String(ROSTER.campaign()[i].title) in b.accessibility_name and b.find_children("*","Label",true,false).is_empty()
		names_ok=names_ok and b.get_theme_color("font_color").a==0.0 and b.disabled==(i!=0)
		keys[key]=true
		last=bounds
		last_chapter=canvas
	verify(keys.size()==ROSTER.COURSES.size() and layout_ok,"All 50 hit areas fit; their numbers strictly climb upwards, including across chapters")
	verify(joins_ok,"The five chapter ribbons meet without gaps")
	verify(faces_ok and names_ok,"Fresh map: only numbers on the faces; complete accessible names; no unearned stars")
	var view: Rect2=game.menu.scroller.get_global_rect()
	var first:=find("FirstCourseSticker") as Button
	var second:=find("giant_dog_groomerCourseButton") as Button
	var finale:=find("royal_throneCourseButton") as Button
	verify(view.has_point(first.get_global_rect().get_center()) and view.has_point(second.get_global_rect().get_center()) and not view.has_point(finale.get_global_rect().get_center()),
		"Fresh home opens on levels 1 and 2, not the finale")
	verify(view.encloses((find("FeaturedCourse") as Control).get_global_rect()) and first.get_global_rect().end.y<=(find("FeaturedCourse") as Control).global_position.y,
		"The fresh Play panel fits alongside the start node without covering it")
	verify(find("ContinueCourseButton")==null,"Fresh album does not show another primary Play")
	await capture("01-fresh")
	await tap("BrowseCoursesButton")
	verify(game.menu.scroller.scroll_vertical > 50 and not find("FeaturedCourse").visible and view.has_point(first.get_global_rect().get_center()),
		"See map tucks away the ticket and frames the full upward path")
	await capture("02-browse")
	await tap("giant_dog_groomerCourseButton")
	verify(current_scene==game and game.mode=="home","Disabled Groomer stop doesn't start a level")
	await tap("SkinsNavButton")
	verify(game.menu.page=="Skins","Skins opens from the main dock")
	await capture("03-wheel")
	await tap("CollectionTabButton")
	verify(game.menu.page=="SkinCollection" and find("OwnedSkinGrid")!=null, "Sticker album opens from Skins")
	await capture("04-skin-album")
	await tap("AboutButton")
	verify(game.menu.page=="About","About and privacy are available away from Levels")
	await tap("LevelsNavButton")
	await tap("level1CourseButton")
	verify(current_scene==game and game.mode=="pullback","Fresh main Play begins the correct course")
	var career := ConfigFile.new()
	career.set_value("level1","best_ms",24000)
	career.set_value("player","colours",["Original","Ocean","Frostbite"])
	career.set_value("player","toilet_skins",["Classic","Duck Pond"])
	career.set_value("player","equipped","Frostbite")
	career.set_value("player","toilet_skin","Duck Pond")
	career.set_value("player","coins",360)
	career.set_value("player","earned_coins",360)
	verify(career.save(SAVE)==OK,"Returning-career fixture")
	var bytes := FileAccess.get_file_as_bytes(SAVE)
	await open_home()
	game = current_scene
	var launch := find("ContinueCourseButton") as Button
	verify(is_instance_valid(launch) and launch.get_meta("course_key","")=="giant_dog_groomer" and launch.text=="Continue: Giant Dog Groomer","One clear spotlights Groomer and names it in the Continue button")
	verify((find("CampaignProgressCount") as Label).text==("1 / %d cleared" % ROSTER.COURSES.size()),"One actual clear on progress")
	verify(FileAccess.get_file_as_bytes(SAVE)==bytes,"Drawing the album did not rewrite career")
	var old_puck=find("level1CourseButton").get_node("Puck")
	verify(old_puck.earned==3 and old_puck.star_positions().size()==3 and "3 of 3 stars" in find("level1CourseButton").accessibility_name,
		"A legacy 24-second Bathroom record paints three stars and reads three aloud")
	await capture("05-continue")
	await tap("BrowseCoursesButton")
	verify(not (find("level1CourseButton") as Button).disabled and (find("level1CourseButton") as Button).text.begins_with("Replay"),
		"Cleared Bathroom can be replayed from its sticker")
	await capture("06-sticker-status")
	await tap("level1CourseButton")
	verify(current_scene==game and game.mode=="pullback","Cleared card actually opens replay")
	await open_home()
	await tap("ContinueCourseButton")
	for frame in 15:
		if current_scene != null and current_scene.scene_file_path==ROSTER.campaign()[1].scene: break
		await process_frame
	verify(current_scene!=null and current_scene.scene_file_path==ROSTER.campaign()[1].scene and current_scene.mode=="pullback",
		"Prominent Continue opens the unlocked course by touch")
	for i in 43:
		career.set_value(ROSTER.PATH[i],"best_ms",23000)
		career.set_value(ROSTER.PATH[i],"best_stars",1+i%3)
	verify(career.save(SAVE)==OK,"Late campaign fixture")
	await open_home()
	var late := find("ContinueCourseButton") as Button
	verify(is_instance_valid(late) and late.get_meta("course_key","")=="level2","Late campaign opens to the actual next stop")
	var stop := find("level2CourseButton") as Button
	var view_late: Rect2=current_scene.menu.scroller.get_global_rect()
	verify(view_late.has_point(stop.get_global_rect().get_center()) and view_late.encloses(find("FeaturedCourse").get_global_rect()),
		"Opening a late career frames the current stop and its Play panel without tapping See map")
	var rating_ok:=true
	for i in 43:
		var done_node:=find(String(ROSTER.PATH[i])+"CourseButton") as Button
		var face=done_node.get_node("Puck")
		var earned:=1+i%3
		rating_ok=rating_ok and face.earned==earned and face.star_positions().size()==earned and ("%d of 3 stars" % earned) in done_node.accessibility_name
	verify(rating_ok and stop.get_node("Puck").earned==0,"Map paints, and exposes, exactly the saved one, two or three stars; uncleared stops remain blank")
	await tap("BrowseCoursesButton")
	verify(is_instance_valid(stop) and current_scene.menu.scroller.get_global_rect().has_point(stop.get_global_rect().get_center()),
		"See map jumps straight to the late-course stop")
	await capture("07-late-chapter")
	var before_drag: int = current_scene.menu.scroller.scroll_vertical
	var finger := InputEventScreenTouch.new()
	finger.pressed=true
	finger.position=stop.get_global_rect().get_center()
	root.push_input(finger,true)
	var swipe := InputEventScreenDrag.new()
	swipe.index=0
	swipe.relative=Vector2(0,66)
	swipe.position=finger.position+swipe.relative
	root.push_input(swipe,true)
	var lift := InputEventScreenTouch.new()
	lift.pressed=false
	lift.position=swipe.position
	root.push_input(lift,true)
	await frames()
	verify(current_scene.mode=="home" and current_scene.menu.scroller.scroll_vertical<before_drag,
		"Dragging from a live stop scrolls, without launching it")
	print("Paper trail / portrait ",dims,": ",assertions," checks / ",failures," failures")
	quit(0 if failures==0 else 1)
