extends "res://tests/expansion_forge_green_replay.gd"
## Real touch play through the sticker book. Only the preceding clear is seeded.
const KEY := "paper_city_blueprint"
var frame_dir := OS.get_environment("PAPER_FRAMES")
var failures := 0

func _initialize():
	if DisplayServer.get_name() != "headless": RenderingServer.render_loop_enabled = false
	call_deferred("run")

func expect(ok: bool,why: String):
	if not ok:
		failures += 1
		push_error(why)

func img(label: String):
	if frame_dir == "" or DisplayServer.get_name() == "headless": return
	RenderingServer.force_draw(false)
	root.get_texture().get_image().save_png(frame_dir.path_join(label+".png"))

func clean(g):
	if g != null:
		for snd: AudioStreamPlayer in g.find_children("*","AudioStreamPlayer",true,false):
			snd.stop()
			snd.stream = null
		g.queue_free()
	if DisplayServer.get_name() != "headless": RenderingServer.render_loop_enabled = true
	for ticks in 15: await process_frame
	quit(0 if failures == 0 else 1)

func aim(g,r: Array) -> Vector2:
	var c: Vector3 = r[1]
	if g.player.position.distance_to(c)>46.:return Vector2.INF
	for y: float in [0.,-1.,1.,-2.,2.,-2.8,2.8]:
		for x: float in [0.,-1.8,1.8,-3.6,3.6,-5.0,5.0]:
			for z: float in [0.,.82,-.82,1.55,-1.55]:
				var w := c+Vector3(x,y,z)
				if not g.camera.is_position_in_frustum(w):continue
				var pt: Vector2 = g.camera.unproject_position(w)
				if not root.get_visible_rect().grow(-6).has_point(pt) or g.restart_button.get_global_rect().grow(3).has_point(pt):continue
				var hit: Dictionary = g.aim_hit(pt)
				if g.reachable_hit(hit) and str(hit.collider.get_parent().name)==r[0] and g.player.position.distance_to(hit.position)<=39.3:return pt
	return Vector2.INF

func finish_line(g) -> bool:
	var p: Vector3 = g.player.position
	var v: Vector3 = g.player.velocity
	if g.shot_time<g.flight or v.dot(p.direction_to(g.goal))<=0:return false
	if g.tension>0:
		var tan := v.slide(p.direction_to(g.anchor))
		v += (tan*.24*smoothstep(2,8,tan.length())).limit_length(5)
	for i in 37:
		v.y -= 14.5*.05
		v = v.limit_length(31)
		p += v*.05
		if p.y>g.goal.y-2.9 and p.distance_to(g.goal)<5.9:return true
	return false

func shell_test(g):
	# Rays from inside must find board/laminate above, below and on all sides.
	var p := Vector3(55,15,-49)
	for d: Vector3 in [Vector3.LEFT,Vector3.RIGHT,Vector3.UP,Vector3.DOWN,Vector3.BACK,Vector3.FORWARD,Vector3(.6,.4,-.7).normalized()]:
		expect(not g.surface_hit(p,p+d*450.,1).is_empty(),"Escaped real board shell "+str(d))
	var from := Vector3(72,2,-15)
	var impact: Dictionary = g.surface_hit(from,from+Vector3(1.6,-19.,-2.5),1)
	expect(not impact.is_empty() and absf(impact.position.y-g.Art.FLOOR)<.075,"Rendered sheet and physical floor do not agree")

func shape_cast(g,from: Vector3,motion: Vector3) -> String:
	var q := PhysicsTestMotionParameters3D.new()
	q.from = Transform3D(Basis.IDENTITY,from)
	q.motion = motion
	q.margin = .01
	var result := PhysicsTestMotionResult3D.new()
	if not PhysicsServer3D.body_test_motion(g.player.get_rid(),q,result): return ""
	return str(result.get_collider().get_parent().name)

func check_folds(g,label: String,trace: bool) -> bool:
	for i in g.leaves.size():
		var n: MeshInstance3D = g.leaves[i]
		var expected := n.to_global(Vector3.FORWARD*g.LEAF_LENGTH)
		var other: Vector3 = g.leaves[i+1].global_position if i+1 < g.leaves.size() else g.fold_tip()
		if expected.distance_to(other)>.01: return false
		var normal := n.global_basis.y.normalized()
		var along := -n.global_basis.z.normalized()
		for l: float in [.25,.50,.73]:
			var at := n.to_global(Vector3(1.4,0.,-g.LEAF_LENGTH*l))
			for side: float in [-1.,1.]:
				var p := at+normal*side*.39
				var ray: Dictionary = g.surface_hit(p,at-normal*side*.25,1)
				if ray.is_empty() or ray.collider.get_parent()!=n:
					if trace: print("missed ",label," ",n.name," at ",l,side," hit=", "" if ray.is_empty() else ray.collider.get_parent().name)
					return false
				if l==.50:
					var hit_name := shape_cast(g,at+normal*side*1.02-along*.44,-normal*side*2.35+along*.97)
					if hit_name != str(n.name):
						# In the folded stack both exposed sides still stop the
						# real rider. A neighboring panel may shield this one.
						var folded_neighbor: bool = g.fold_fraction<.01 and hit_name.begins_with("ScoredStreetLeaf")
						if not folded_neighbor:
							if trace: print("rider cast missed ",label," ",n.name," side ",side," hit=",hit_name)
							return false
	return true

func splice_overlap(g,probe: PhysicsShapeQueryParameters3D) -> String:
	# The middle of each moving leaf is away from its own barrel. Adjacent
	# leaves are excluded here; check_folds separately covers their joints.
	for n: MeshInstance3D in g.leaves:
		for along: float in [.21,.43,.63,.82,.95]:
			for lateral: float in [-2.70,-1.2,.0,1.2,2.70]:
				probe.transform = Transform3D(Basis.IDENTITY,n.to_global(Vector3(lateral,0,-g.LEAF_LENGTH*along)))
				var hit: Array = g.get_world_3d().direct_space_state.intersect_shape(probe,1)
				if not hit.is_empty(): return str(hit[0].collider.get_parent().name)
	return ""

func visible_leaf_count(g) -> int:
	var in_view := 0
	for n: MeshInstance3D in g.leaves:
		for local: Vector3 in [Vector3(-2.65,0.,-2.2),Vector3(0.,0.,-5.6),Vector3(2.55,0.,-8.1)]:
			var p := n.to_global(local)
			if g.camera.is_position_behind(p) or not root.get_visible_rect().grow(-8.).has_point(g.camera.unproject_position(p)): continue
			var hit: Dictionary = g.surface_hit(g.camera.global_position,p,1)
			if not hit.is_empty() and hit.collider.get_parent()==n:
				in_view += 1
				break
	return in_view

func run():
	var opts := OS.get_cmdline_user_args()
	var alt := "--feature" in opts or "--miss" in opts
	var early := "--early" in opts
	var late := "--late" in opts
	var miss := "--miss" in opts
	var decline := "--decline" in opts
	var debug := "--trace" in opts
	var key := KEY
	root.size = Vector2i(375,667) if "--compact" in opts else Vector2i(390,844)
	if not preload("res://tests/course_prototype_fixture.gd").unlock_for_replay(self,KEY):quit(1);return
	remove_meta("launch_selected_level")
	change_scene_to_file("res://GiantBathroom.tscn")
	await scene_changed
	for t in 6: await process_frame
	var menu = current_scene.menu
	var b := menu.find_child(KEY+"CourseButton",true,false) as Button
	if b==null or b.disabled:expect(false,"Missing real Levels entry");await clean(current_scene);return
	menu.scroller.ensure_control_visible(b)
	for t in 5: await process_frame
	tap(b)
	for t in 120:
		await process_frame
		if current_scene and current_scene.level_key()==KEY:break
	if current_scene==null or current_scene.level_key()!=KEY:expect(false,"Didn't launch Paper City from menu");await clean(current_scene);return
	var g = current_scene
	for t in 665:
		await physics_frame
		if g.mode=="ready":break
	if g.mode!="ready":expect(false,"Missing intro/start");await clean(g);return
	tap(g.button)
	for t in 5: await physics_frame
	expect(g.mode=="play" and g.waiting_for_first_shot and g.player.position.distance_to(g.spawn_point)<.05,"No stationary start")
	shell_test(g)
	var closed_pos: Vector3 = g.fold_tip()
	expect(check_folds(g,"closed",debug),"Intact solid leaves from both directions")
	var list: Array = g.ENTRY+( [g.TAB,g.TIP] if alt else g.BYPASS )+g.EXIT
	if decline:list = g.ENTRY+[g.TAB]+g.BYPASS+g.EXIT
	var catches := 0
	var air := 0
	var dist := 0.
	var max_reach := 0.
	var p_old: Vector3 = g.player.position
	var joint_old: Array[Vector3] = []
	var body_crossings := 0
	var joint_crossings := 0
	var eye_blocks := 0
	var joint_off := 0
	var arm := INF
	var show_fork := 0
	var motion_seen := 0
	var checked_folds := 0
	var disputed := ""
	var fold_probe := PhysicsShapeQueryParameters3D.new()
	var shape := SphereShape3D.new()
	shape.radius = .24
	fold_probe.shape = shape
	fold_probe.collision_mask = 1
	var excluded: Array[RID] = [g.player.get_rid(),g.tip_mesh.get_node("MovingRim").get_rid()]
	for leaf: MeshInstance3D in g.leaves: excluded.append(leaf.get_node("MovingContact").get_rid())
	fold_probe.exclude = excluded
	var longest := 0.
	var shortest := INF
	var at_catch := 0
	var got_mid := false
	var got_open := false
	var moving_shift := 0.
	var x_out := 0.
	var x_back := 0.
	var z_back := 0.
	var missed_tip := false
	var images := {}
	for tick in 3400:
		await physics_frame
		var p: Vector3 = g.player.position
		var v: Vector3 = g.player.velocity
		dist += p.distance_to(p_old)
		x_out = maxf(x_out,v.x)
		x_back = minf(x_back,v.x)
		z_back = maxf(z_back,v.z)
		if g.mode=="play" and not g.roll_secured:
			var pieces: Array[Vector3] = [g.silhouette.body.global_position,g.silhouette.head.global_position]
			var center := p+Vector3.UP*.62
			var eye: Vector3 = g.camera.global_position
			arm = minf(arm,eye.distance_to(center))
			for i in pieces.size():
				var pos := pieces[i]
				if g.camera.is_position_behind(pos) or not root.get_visible_rect().has_point(g.camera.unproject_position(pos)):
					joint_off+=1
					if debug: print("joint offscreen ",tick," ",i," p=",p)
				if joint_old.size()==2 and pos.distance_to(joint_old[i])>.10:
					var crossed: Dictionary = g.surface_hit(joint_old[i],pos,1)
					if not crossed.is_empty():
						joint_crossings+=1
						if debug: print("joint crossing ",tick," ",i," ",crossed.collider.get_parent().name," p=",crossed.position)
			joint_old=pieces
			var view: Dictionary = g.surface_hit(eye,center,1)
			if not view.is_empty() and view.position.distance_to(center)>1.05:
				eye_blocks+=1
				if debug: print("eye blocked ",tick," ",view.collider.get_parent().name," p=",view.position)
			if p.distance_to(p_old)>.14:
				var hit: Dictionary = g.surface_hit(p_old,p,1)
				if not hit.is_empty() and hit.position.distance_to(p)>.08: body_crossings+=1
			if catches in [g.ENTRY.size()-1,g.ENTRY.size()] and aim(g,g.TAB).is_finite() and aim(g,g.BYPASS[0]).is_finite():
				show_fork+=1
				if show_fork==6:img("02_fork")
			if g.fold_fraction>.02 and g.fold_fraction<.999:
				checked_folds += 1
				if disputed.is_empty(): disputed = splice_overlap(g,fold_probe)
				if visible_leaf_count(g)>0: motion_seen += 1
			if g.fold_fraction>=.43 and g.fold_fraction<.65 and not got_mid:
				got_mid = check_folds(g,"mid-fold",debug)
				if got_mid:img("03_unfolding")
			if g.fold_fraction>.999 and not got_open:
				got_open = check_folds(g,"open",debug)
				if got_open:img("04_raised_street")
			moving_shift = maxf(moving_shift,closed_pos.distance_to(g.fold_tip()))
			var shot := ""
			if catches==2 and g.attached and g.shot_time>.28:shot = "01_drafting_board"
			if catches==7 and g.attached and g.shot_time>.28:shot = "05_crossing" if alt else "05_avenue"
			if catches==list.size()-3 and g.attached and g.shot_time>.26:shot = "06_hard_turn"
			if catches==list.size() and g.attached and g.shot_time>.29:shot = "07_seal"
			if shot!="" and not images.has(shot):images[shot] = true;img(shot)
		p_old = p
		if g.roll_secured:
			for i in 185:
				await physics_frame
				if g.mode=="end":break
			expect(not miss and g.mode=="end" and g.menu.page=="Victory" and catches==list.size(),"Finish/real catches")
			expect(g.course_is_unlocked("wind_up_toy_workshop"),"Victory didn't unlock the following course")
			expect(max_reach<=39.31 and x_out>16 and x_back< -12. and z_back>14. and dist>260.,"Missing three-beat route / varied pace")
			expect(show_fork>=5,"Both paths not simultaneously visible and in range")
			expect(arm>=2.4 and eye_blocks==0 and joint_off==0 and joint_crossings==0 and body_crossings==0,"View/Head+Torso/Body reports: %d/%d/%d/%d; shortest camera arm %.2fm"%[eye_blocks,joint_off,joint_crossings,body_crossings,arm])
			expect(g.unfolded==alt and g.tip_catches==(1 if alt else 0),"Wrong path or counted a fake fold")
			expect(not alt or (got_mid and got_open and moving_shift>16. and motion_seen>=8),"Fold is not a visible physical alternate crossing")
			expect(not alt or (disputed.is_empty() and checked_folds>24),"Moving street panel clips "+disputed)
			expect(not decline or missed_tip,"Failed pull did not reach fixed avenue")
			print("Paper City ",opts," ",root.size," Victory ",snapped(g.race_seconds,.01),"s / ",catches," catches / ",snapped(dist,.1),"m ridden / ",snapped(g.route_length,.1),"m designed; ",snapped(max_reach,.01),"m max rope; min/max catch interval ",snapped(shortest,.01),"/",snapped(longest,.01),"s; fork shown ",snapped(show_fork/60.,.01),"s; tip moved ",snapped(moving_shift,.1),"m, catches ",g.tip_catches,", substates ",got_mid,"/",got_open,", fold visible ",snapped(motion_seen/60.,.01),"s, poses tested ",checked_folds,"; camera arm ",snapped(arm,.01),"m, eye/body/joint/offscreen ",eye_blocks,"/",body_crossings,"/",joint_crossings,"/",joint_off,"; checks ",failures==0)
			await clean(g);return
		if g.mode!="play":
			if debug:
				print("halted ",g.mode," ",p," ",v, " unfolded ",g.unfolded)
				for d: Vector3 in [v.normalized(),Vector3.LEFT,Vector3.RIGHT,Vector3.UP,Vector3.DOWN,Vector3.FORWARD,Vector3.BACK]:
					var contact: Dictionary = g.surface_hit(p-d*.38,p+d*2.3,1)
					if not contact.is_empty():print("nearby solid ",contact.collider.get_parent().name," at ",contact.position)
			if miss and g.mode=="crash":
				expect(g.unfolded and got_open and not g.waiting_for_first_shot,"No real miss on opened crossing")
				img("08_impact")
				for i in 225:
					await physics_frame
					if g.mode=="end":break
				var retry: Button
				for btn: Button in g.menu.find_children("*","Button",true,false):
					if btn.text=="Try again":retry=btn
				expect(g.menu.page=="Wipeout" and retry!=null,"Missing Wipeout Retry")
				if retry:
					g.menu.scroller.ensure_control_visible(retry)
					for t in 4:await process_frame
					tap(retry)
					for t in 5:await physics_frame
				expect(g.mode=="play" and g.waiting_for_first_shot and not g.unfolded and not g.toggle_held and not g.attached and g.fold_fraction==0. and g.tip_catches==0 and g.fold_tip().distance_to(closed_pos)<.015 and check_folds(g,"reset",debug),"Retry didn't reset solid folding mechanism")
				print("Paper City ",opts," ",root.size," real Wipeout → Retry; genuinely folded out then closed ",failures==0)
				await clean(g);return
			break
		if g.attached:
			var j := catches-1
			var a0 := hflat(list[j][1])
			var before := hflat(list[j-1][1] if j else g.spawn_point)
			var next := hflat(list[catches][1] if catches<list.size() else g.goal)
			var inc := before.direction_to(a0)
			var out := a0.direction_to(next)
			var ahead := (hflat(p)-a0).dot(inc)
			var target := hflat(p).direction_to(a0+out*maxf(4.,ahead+14.))
			var steering := clampf((target*maxf(12.,hflat(v).length())-hflat(v)).dot(g.steering_right())*6.,-75,75)
			drag(Vector2(g.touch_start+steering,g.touch_height+(58. if j==0 else 65.)))
			# One earlier real release across the first long outside gap; on
			# the alternate line stress entry and the bank after the rejoin.
			var earlier: bool = early and (j in [2,10] if alt else list[j][0]==g.BYPASS[0][0])
			var offset := 5.0-((1.55 if alt else 1.30) if earlier else 0.)
			var rel := (hflat(p)-hflat(g.anchor)).dot(inc.lerp(out,.5).normalized())>=offset
			if list[j][0]==g.TAB[0]:
				if decline: rel = g.shot_time>.03 # brief tap; never reaches the pull threshold
				else: rel = rel and g.unfolded
			if catches==list.size():rel=finish_line(g)
			if rel or g.shot_time>4.15:
				if debug: print(tick," release ",list[j][0]," p=",p," v=",v," dt=",g.shot_time)
				touch(Vector2.ZERO,false)
				air=0
		elif catches<list.size():
			air+=1
			if miss and catches==g.ENTRY.size()+1:continue
			if decline and catches==g.ENTRY.size()+1 and not missed_tip:
				# Real out-of-range/off-target draw before returning to the avenue.
				var pt := Vector2(root.get_visible_rect().size.x*.22,root.get_visible_rect().size.y*.16)
				touch(pt,true)
				missed_tip = not g.attached
				touch(Vector2.ZERO,false)
				continue
			if late and catches in [3,6,9] and air<8:continue
			var row: Array = list[catches]
			if row[0]==g.TIP[0]:
				if g.fold_fraction<.88:continue
				row=[row[0],g.fold_tip(),row[2]]
			var point := aim(g,row)
			if not point.is_finite():
				if debug and air%21==0:print(tick," seeking ",row[0]," ",p," v=",v)
				continue
			touch(point,true)
			if g.attached:
				if debug:print(tick," catch ",row[0]," p=",p," anchor=",g.anchor," r=",g.length_now)
				if catches>0:
					shortest=minf(shortest,float(tick-at_catch)/60.)
					longest=maxf(longest,float(tick-at_catch)/60.)
				at_catch=tick
				catches+=1
				max_reach=maxf(max_reach,g.length_now)
			else:touch(Vector2.ZERO,false)
	expect(false,"Paper City stopped after %d/%d catches in %s"%[catches,list.size(),g.mode])
	await clean(g)
