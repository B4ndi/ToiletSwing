extends SceneTree

# --fixed-fps 60 --script tests/bathhouse_flow.gd -- --baths|--park [--right-thumb]
# The pilot reads the same release cue that drives the rope and wind. All presses
# land at one fixed thumb position. Drags and another finger must have no effect.
var thumb := Vector2.ZERO
var sections: Array[Dictionary] = []

func _initialize(): call_deferred("run")

func touch(down: bool, index := 0):
	var event := InputEventScreenTouch.new()
	event.index = index
	event.pressed = down
	event.position = thumb if index==0 else Vector2(132,167)
	root.push_input(event,true)

func drag():
	var event := InputEventScreenDrag.new()
	event.index = 0
	event.position = thumb+Vector2(80,-60)
	event.relative = Vector2(80,-60)
	root.push_input(event,true)

func on_screen(course, region) -> bool:
	var aims: Array[Vector3] = []
	if region:
		for fraction in [0.0,-0.65,0.65]: aims.append(region.point(region.half_span*fraction))
	else: aims.append(course.lanes.guide(course))
	for point in aims:
		if not course.camera.is_position_in_frustum(point): continue
		# At least one visible part must clear a thumb-sized disc.
		var projected: Vector2 = course.camera.unproject_position(point)
		if projected.distance_to(thumb) < root.get_visible_rect().size.x*0.075: continue
		var hit: Dictionary = course.surface_hit(course.camera.position,point,1)
		if hit.is_empty() or (region and hit.collider.get_parent()==region.mesh): return true
		if not region and hit.collider.is_in_group("archive_glass"): return true
	return false

func fail(message: String):
	push_error(message)
	quit(1)

func resume_free_play(course) -> bool:
	for tick in 180:
		if course.mode == "end": break
		await physics_frame
	if course.mode != "end": return false
	await process_frame
	thumb = course.button.get_global_rect().get_center()
	touch(true)
	touch(false)
	thumb = root.get_visible_rect().size*Vector2(0.20,0.84)
	touch(true)
	for tick in 15:
		await physics_frame
		if course.attached:
			touch(false)
			return course.mode == "play"
	return false

func run():
	var args := OS.get_cmdline_user_args()
	var size := Vector2i(390,844)
	if "--393" in args: size = Vector2i(393,852)
	if "--412" in args: size = Vector2i(412,915)
	root.size = size
	var scene := "FoldedBathhouse"
	if "--baths" in args: scene = "Bathroom"
	if "--park" in args: scene = "Waterpark"
	if "--lido" in args: scene = "Lido"
	change_scene_to_file("res://"+scene+".tscn")
	await scene_changed
	await physics_frame
	var course = current_scene
	thumb = Vector2(18,30)
	touch(true)
	touch(false)
	await process_frame
	thumb = course.button.get_global_rect().get_center()
	touch(true)
	touch(false)
	if course.mode != "play":
		fail("Start did not respond to a thumb tap.")
		return
	thumb = root.get_visible_rect().size * Vector2(0.78 if "--right-thumb" in args else 0.20,0.84)
	var release_at := 0.88 if scene == "Lido" else 0.72
	var down := false
	var delay := 0
	var expected
	var last_region
	var first_seen := -1
	var last_seen := -100
	var unexpected := 0
	var explicit_catches := 0
	var safety_transfers := 0
	var pending_press := false
	var releases := 0
	var visible_exits := 0
	var exact_visible := 0
	var advanced := 0
	var recovery := 0
	for tick in range(2400):
		await physics_frame
		if course.roll_secured:
			print(scene," ",size," grips=",sections.size()," release_visibility=",visible_exits,"/",releases,
				" explicit_catches=",explicit_catches," safety_transfers=",safety_transfers," visible_at_release=",exact_visible," unexpected=",unexpected," missed_presses=",course.missed_shots," advanced=",advanced," recovery=",recovery)
			print(JSON.stringify(sections))
			for section in sections:
				if section.release_frame >= 0 and (section.first_exit_visible_s < 0 or section.first_exit_visible_s > 0.5):
					fail("Late first view of exit on lane "+str(section.lane))
					return
			if sections.size()<mini(6,course.lanes.main.size()) or unexpected>explicit_catches*0.10 or releases==0:
				fail("Unreliable selection on the timed route.")
				return
			if "--branch" in args and advanced==0:
				fail("Late release did not take the optional line.")
				return
			if not "--branch" in args and not "--recovery" in args and (course.missed_shots>0 or exact_visible!=releases):
				fail("A standard release lost its next target or input.")
				return
			if "--recovery" in args and recovery==0:
				fail("Missed timing did not reconnect through the recovery network.")
				return
			if course.free_swing and not await resume_free_play(course):
				fail("The first catch after Keep swinging did not attach.")
				return
			quit()
			return
		if course.mode!="play":
			fail("Run ended in "+course.mode+" at "+str(course.player.position))
			return
		if course.attached:
			if course.lanes.current != last_region:
				last_region = course.lanes.current
				if last_region.role=="advanced": advanced+=1
				if last_region.role=="recovery": recovery+=1
				var chosen_as_expected: bool = pending_press and last_region==expected
				if pending_press:
					explicit_catches += 1
					if last_region != expected: unexpected+=1
				else: safety_transfers += 1
				pending_press = false
				sections.append({"lane":course.lanes.main.find(last_region),"role":last_region.role,
					"intended_catch":chosen_as_expected,"catch_frame":tick,"release_frame":-1,"first_exit_visible_s":-1.0})
				first_seen = -1
				last_seen = -100
			if on_screen(course,course.lanes.preview):
				last_seen = tick
				if first_seen<0:
					first_seen = tick
					sections.back().first_exit_visible_s = (tick-int(sections.back().catch_frame))/60.0
			var threshold := release_at
			if "--branch" in args and course.lanes.next_index==4: threshold = 0.91
			if course.lanes.window(course)>threshold and down:
				releases += 1
				if tick-last_seen<=12: visible_exits+=1
				if tick==last_seen: exact_visible+=1
				sections.back().release_frame = tick
				sections.back().exit_visible = tick==last_seen
				touch(false)
				down = false
				delay = 3
				if "--recovery" in args and course.lanes.next_index==8 and recovery==0:
					delay = 72
			elif "--right-thumb" in args and tick%10==0:
				drag()
				touch(true,1)
				touch(false,1)
			continue
		last_region = null
		if down and course.press_time<=0:
			touch(false)
			down = false
			delay = 2
		elif not down and delay<=0 and not course.lanes.final_pass:
			expected = course.lanes.main[course.lanes.next_index]
			if ("--recovery" in args or "--branch" in args) and course.lanes.preview:
				expected = course.lanes.preview
			pending_press = true
			touch(true)
			down = true
		else: delay-=1
	fail("Run timed out at "+str(course.player.position))
