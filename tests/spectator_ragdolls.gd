extends SceneTree
## Portrait, live first swing plus second-bucket recatch, plain swing bypass,
## physics A/B and real Wipeout → Try again. Capture real rendered frames with
## -- --pictures=/tmp/spectators on a native display. No trajectory teleport.
var faults := PackedStringArray()
var pictures := ""

func _initialize(): call_deferred("run")

func check(value: bool, label_text: String) -> void:
	if not value:
		faults.append(label_text)
		push_error(label_text)

func tap(pos: Vector2, down: bool):
	var ev := InputEventScreenTouch.new()
	ev.position = pos
	ev.pressed = down
	root.push_input(ev,true)

func drag(pos: Vector2):
	var ev := InputEventScreenDrag.new()
	ev.position = pos
	root.push_input(ev,true)

func aim(g, target: Vector3) -> Vector2:
	for dy in [0,-3,3,-5,5]:
		for dx in [0,-3,3,-6,6,-9,9]:
			var point := target + Vector3(dx,dy,0)
			if not g.camera.is_position_in_frustum(point): continue
			var pixel: Vector2 = g.camera.unproject_position(point)
			var hit: Dictionary = g.aim_hit(pixel)
			if g.reachable_hit(hit) and absf(hit.position.z-target.z) < 10.0 and absf(hit.position.x-target.x) < 17.0 and hit.position.y > 18.0: return pixel
	return Vector2.INF

func next_still(label_text: String) -> void:
	if pictures.is_empty() or DisplayServer.get_name() == "headless": return
	RenderingServer.force_draw(false)
	var im := root.get_texture().get_image()
	if not im.is_empty(): im.save_png(pictures.path_join(label_text+".png"))

func play_tape(g, system, lean: bool, shown: bool) -> Dictionary:
	g.learned = 2
	g.restart()
	await physics_frame
	var course_target := Vector3(0,27,-25)
	var reach := aim(g,course_target)
	var trace := PackedVector3Array()
	var hit_pos := Vector3.INF
	var initial_wallet: int = g.wallet
	check(reach.is_finite(),"opening fixture not tappable")
	if not reach.is_finite(): return {"trace":trace,"second":false}
	tap(reach,true)
	check(g.attached,"opening touch ignored")
	var frames_since_hit := 0
	var active_motion := false
	var first_rag_xform := Transform3D.IDENTITY
	if shown: next_still("01-approach")
	for tick in 145:
		await physics_frame
		trace.append(g.player.position)
		if g.player.position.z < -30 or g.mode != "play": break
		if shown and tick == 16: next_still("02-approach")
		if system.hit_count > 0:
			if not hit_pos.is_finite():
				hit_pos = g.player.position
				check(g.mode == "play" and g.attached,"NPC hit interfered with the rider")
				check(system.find_children("*","RigidBody3D",true,false).size()==6,"hit did not create six pieces")
				check(system.find_children("*","PinJoint3D",true,false).size()==5,"hit did not create five joints")
				for rb in system.find_children("*","RigidBody3D",true,false):
					check(rb.collision_layer == 0 and g.player in rb.get_collision_exceptions(),"ragdoll could push rider or catch aim")
				var torso: RigidBody3D = system.active[0].rag.get_node("Body0")
				first_rag_xform = torso.global_transform
				if shown: next_still("03-contact")
			frames_since_hit += 1
			if frames_since_hit == 12:
				var torso: RigidBody3D = system.active[0].rag.get_node("Body0")
				active_motion = torso.global_position.distance_to(first_rag_xform.origin)>0.25 and not torso.global_basis.is_equal_approx(first_rag_xform.basis)
				if shown: next_still("04-tumble")
			if shown and frames_since_hit in [18,24,30]:
				next_still("05-followthrough-%02d"%frames_since_hit)
		var p: Vector3 = g.player.position
		var side := 0.0
		if lean:
			if p.z > -3.3: side = -22.0
			elif p.z > -17.0: side = 18.0
			else: side=clampf(-p.x*4.5-g.player.velocity.x*4.0,-65.0,65.0)
		drag(reach + Vector2(side,65))
	tap(reach,false)
	var got_second := false
	for tick in 140:
		await physics_frame
		trace.append(g.player.position)
		if g.mode != "play": break
		var second := aim(g,Vector3(0,28,-105))
		if second.is_finite():
			tap(second,true)
			got_second = g.attached
			break
	check(g.wallet == initial_wallet,"NPC interaction paid out or cost currency")
	return {"trace":trace,"second":got_second,"pos":hit_pos,"count":system.hit_count,"motion":active_motion}

func run():
	root.size = Vector2i(390,844)
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--pictures="): pictures=arg.trim_prefix("--pictures=")
	if not pictures.is_empty(): DirAccess.make_dir_recursive_absolute(pictures)
	change_scene_to_file("res://WaterPark.tscn")
	await scene_changed
	await physics_frame
	var g = current_scene
	var system = g.get_node_or_null("SpectatorRagdolls")
	check(system!=null,"Water Park has no spectator system")
	if system==null: quit(1); return
	if "--capture-only" in OS.get_cmdline_user_args():
		var captured: Dictionary = await play_tape(g,system,true,true)
		check(captured.second and captured.count==1 and captured.motion,"native capture replay did not complete")
		print("Native pickup replay: ",captured.count," hit; second bucket=",captured.second)
		g.wind.stop()
		g.open_levels()
		unload_current_scene()
		# The dummy audio server still drains real-time mix buffers under --fixed-fps.
		OS.delay_msec(140)
		await process_frame
		quit(0 if faults.is_empty() else 1)
		return
	check(system.people.size()==2 and system.find_children("*","CollisionObject3D",true,false).is_empty(),"standing guards added solids")
	for person in system.people:
		var at: Vector3 = person.root.position
		var floor_hit: Dictionary = g.surface_hit(at+Vector3.UP*.2,at-Vector3.UP*.5,1|64)
		check(not floor_hit.is_empty(),"standing lifeguard has no supporting terrace")
	for v in system.find_children("*","MeshInstance3D",true,false):
		check(v.get_meta("solid_fixture",false),"spectator art is aim-registerable")
	# Go through the same gate as the in-game Water Park button on an unlocked save.
	g.cleared_courses["level1"] = true
	check(g.launch_course("level2"),"could not select already unlocked Water Park")
	for tick in 700:
		await physics_frame
		if g.mode=="ready": break
	check(g.mode=="ready","Water Park intro did not end")
	await process_frame
	var start: Vector2 = g.button.get_global_rect().get_center()
	tap(start,true)
	tap(start,false)
	await physics_frame
	check(g.mode=="play","mobile Start button did not launch Water Park")
	var control: Dictionary = await play_tape(g,system,false,false)
	check(control.second and control.count==0,"ordinary first two catches hit a guard or lost the second bucket")
	system.set_physics_process(false)
	var before: Dictionary = await play_tape(g,system,true,false)
	system.set_physics_process(true)
	var after: Dictionary = await play_tape(g,system,true,true)
	check(before.second and after.second,"intentional left swipe did not reconnect to the bucket")
	check(after.count==1 and after.motion,"deliberate graze did not tumble one articulated guard")
	var max_gap := 0.0
	check(before.trace.size()==after.trace.size(),"NPC changed the arrival tick")
	for i in mini(before.trace.size(),after.trace.size()):
		max_gap=maxf(max_gap,before.trace[i].distance_to(after.trace[i]))
	check(max_gap<0.0001,"NPC altered the actual rider trajectory")
	print("Water Park: neutral 2 catches/0 guards; left graze ",after.pos,", 6-body tumble=",after.motion,", second bucket=",after.second,", replay ",after.trace.size()," frames, max rider delta ",max_gap)
	# Let the rider miss. The existing ragdoll camera and Wipeout page still own the crash.
	tap(Vector2.ZERO,false)
	for tick in 950:
		await physics_frame
		if g.mode=="end": break
	check(g.mode=="end" and g.menu.page=="Wipeout","failed swing did not reach normal Wipeout menu")
	var retry: Button
	for b in g.menu.find_children("*","Button",true,false):
		if b.text=="Try again" and b.is_visible_in_tree(): retry=b; break
	if retry!=null:
		await process_frame
		var at := retry.get_global_rect().get_center()
		tap(at,true);tap(at,false)
	await physics_frame
	check(retry!=null and g.mode=="play" and system.hit_count==0 and system.active.is_empty(),"Try again left NPC state")
	check(system.find_children("*","RigidBody3D",true,false).is_empty() and system.find_children("*","PinJoint3D",true,false).is_empty(),"Retry left physical limbs")
	for p in system.people: check(not p.spent,"guard did not reset")
	g.open_levels()
	check(g.mode=="home" and system.active.is_empty(),"home menu kept active NPCs")
	change_scene_to_file("res://ShoppingAtrium.tscn")
	await scene_changed
	await physics_frame
	g=current_scene
	system=g.get_node_or_null("SpectatorRagdolls")
	check(system!=null and system.people.size()==2,"missing paper shop customer or clerk")
	if system!=null:
		for person in system.people:
			var at: Vector3=person.root.position
			var floor_hit: Dictionary=g.surface_hit(at+Vector3.UP*.25,at-Vector3.UP*.55,1)
			check(not floor_hit.is_empty(),"shop spectator lacks a physical balcony floor")
	change_scene_to_file("res://GiantBathroom.tscn")
	await scene_changed
	check(not current_scene.has_node("SpectatorRagdolls"),"spectators leaked into level-one tutorial")
	print("Spectator rig/restart/menu/support checks: ",faults.is_empty())
	quit(0 if faults.is_empty() else 1)
