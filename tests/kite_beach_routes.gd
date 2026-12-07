extends "res://tests/expansion_hotel_baggage_replay.gd"
## Start through the real campaign album with a disposable predecessor clear.
## All motion is stock one-finger input. No rider, camera, or physics overrides.
func key()->String:return "kite_beach"
var capture:=OS.get_environment("TS_KITE_FRAMES")
var seen:Dictionary={}
func frame(label:String):
	if capture.is_empty() or DisplayServer.get_name()=="headless" or seen.has(label):return
	seen[label]=true;RenderingServer.force_draw(false)
	var im:=root.get_texture().get_image()
	if im and im.get_size()==root.size:im.save_png(capture.path_join("kite_"+label+".png"))

func pick(g,record:Array)->Vector2:
	for h:float in [0.,-1.3,1.25,-2.25,2.45]:
		for x:float in [0.,-2.5,2.5,-4.25,4.25]:
			for z:float in [0.,.93,-1.1]:
				var w:Vector3=record[1]+Vector3(x,h,z)
				if not g.camera.is_position_in_frustum(w):continue
				var p:Vector2=g.camera.unproject_position(w)
				if not root.get_visible_rect().grow(-8.).has_point(p) or g.restart_button.get_global_rect().grow(2.).has_point(p):continue
				var hit:Dictionary=g.aim_hit(p)
				if g.reachable_hit(hit) and g.player.position.distance_to(hit.position)<39.0 and hit.collider.get_parent().name==record[0]:return p
	return Vector2.INF

func visible_contact(g,record:Array)->bool:
	for x:float in [0.,-3.1,3.1]:
		for y:float in [0.,1.2,-1.4]:
			var w:Vector3=record[1]+Vector3(x,y,0)
			if not g.camera.is_position_in_frustum(w) or not root.get_visible_rect().grow(-12.).has_point(g.camera.unproject_position(w)):continue
			var eye:Vector3=g.camera.global_position;var hit:Dictionary=g.surface_hit(eye,w+eye.direction_to(w)*3.,1|g.SHROUD_LAYER)
			if not hit.is_empty() and hit.collider.get_parent().name==record[0]:return true
	return false

func finish_arc(g)->bool:
	var p:Vector3=g.player.position;var v:Vector3=g.player.velocity
	if g.shot_time<g.flight or v.dot(p.direction_to(g.goal))<=0:return false
	if g.tension>0:
		var tang:=v.slide(p.direction_to(g.anchor));v+=(tang*.24*smoothstep(2,8,tang.length())).limit_length(5)
	for j in 36:
		v.y-=14.5*.05;v=v.limit_length(31);p+=v*.05
		if p.y>g.goal.y-3.2 and p.distance_to(g.goal)<6.15:return true
	return false

func near_miss(g,at:Vector2)->bool:
	for radius:float in [28,39,55,72,95,118]:
		for n in 12:
			var q:=at+Vector2.from_angle(TAU*n/12)*radius
			if not root.get_visible_rect().grow(-15.).has_point(q):continue
			var hit:Dictionary=g.aim_hit(q)
			if g.reachable_hit(hit) or not g.lower_surface_catch(hit,q).is_empty():continue
			var clear:=true
			for k in [1,2]:
				for j in 8:
					if g.reachable_hit(g.aim_hit(q+Vector2.from_angle(TAU*j/8)*root.get_visible_rect().size.x*.025*k)):clear=false
			if clear:
				var count:int=g.missed_shots
				touch(q,true)
				var missed:bool=not g.attached and g.missed_shots==count+1
				touch(q,false)
				return missed
	return false

func stop_game(g,ok:bool):
	if is_instance_valid(g.wind):g.wind.stop();g.wind.stream=null
	g.queue_free()
	for j in 8:await process_frame
	quit(0 if ok else 1)

func run():
	var args:=OS.get_cmdline_user_args()
	var opt:bool="--optional" in args or "--feature" in args
	var bail:bool="--fallback" in args
	var miss:bool="--miss" in args
	var late:bool="--late" in args
	var early:bool="--early" in args
	var trace:bool="--trace" in args
	root.size=Vector2i(375,667) if "--compact" in args else Vector2i(390,844)
	if not capture.is_empty() and DisplayServer.get_name()!="headless":RenderingServer.render_loop_enabled=false
	if not preload("res://tests/course_prototype_fixture.gd").unlock_for_replay(self,key()):quit(1);return
	remove_meta("launch_selected_level")
	change_scene_to_file("res://GiantBathroom.tscn");await scene_changed
	for t in 5:await process_frame
	var b:=current_scene.menu.find_child("kite_beachCourseButton",true,false) as Button
	if not b or b.disabled:fail("Missing Kite Beach campaign button");return
	current_scene.menu.scroller.ensure_control_visible(b)
	for t in 5:await process_frame
	if not current_scene.menu.scroller.get_global_rect().has_point(b.get_global_rect().get_center()):fail("Button not visible");return
	click(b.get_global_rect().get_center())
	for t in 60:
		await process_frame
		if current_scene and current_scene.level_key()==key():break
	var g=current_scene
	if not g or g.level_key()!=key():fail("Campaign did not launch Kite Beach");return
	for t in 665:
		await physics_frame
		if g.mode=="ready":break
	if g.mode!="ready":fail("No Intro to Start");return
	click(g.button.get_global_rect().get_center())
	for t in 4:await physics_frame
	if not g.waiting_for_first_shot or g.mode!="play" or g.player.position!=g.spawn_point:fail("No stationary start");return
	for row:Array in g.ENTRY+g.DUNES+g.OFFSHORE+g.HOME:
		var m:=g.get_node_or_null(row[0]) as MeshInstance3D
		if not m or not m.get_node("PhysicalSurface").get_child(0).shape is ConcavePolygonShape3D:fail("Invisible or mismatch grip: "+str(row[0]));return
	if g.bridle_body.collision_layer==1 or g.get_node("SaltWater").get_child(0).get_meta("pool_bounds").size.y<=0.:fail("Closed knot or sea collision broken");return
	var list:Array=g.ENTRY.duplicate()
	if bail:list += [g.OFFSHORE[0],g.DUNES[1],g.DUNES[2],g.DUNES[3],g.DUNES[4]]
	elif opt or miss:list+=[g.OFFSHORE[0],g.OFFSHORE[1]]
	else:list+=g.DUNES
	list+=g.HOME
	var n:=0;var air:=0;var max_air:=0;var bay_air:=0;var bay_m:=0.;var reach:=0.;var traveled:=0.;var wing_ticks:=0;var waits:=0
	var release_at:Vector3=g.spawn_point;var prev:Vector3=release_at;var lo:=prev;var hi:=prev
	var fork_ticks:=0;var fork_best:=0;var missed:=false;var rolled_water:=false
	for t in 3200:
		await physics_frame
		var p:Vector3=g.player.position;var v:Vector3=g.player.velocity
		traveled+=p.distance_to(prev);prev=p;lo=lo.min(p);hi=hi.max(p)
		if trace and t%35==0:print("kite tick ",t," n",n," p",p.snapped(Vector3.ONE*.1)," v",v.snapped(Vector3.ONE*.1)," active ",g.deployed)
		if n in [g.ENTRY.size()-1,g.ENTRY.size()] and visible_contact(g,g.OFFSHORE[0]) and visible_contact(g,g.DUNES[0]):
			fork_ticks+=1;fork_best=maxi(fork_best,fork_ticks)
			if fork_ticks==12:frame("fork")
		else:fork_ticks=0
		if n==3 and g.shot_time>.32:frame("launch")
		if n==6 and g.pull_count>0 and g.deployed:
			wing_ticks+=1
			if wing_ticks==6:frame("kite_window")
		if n==6 and not opt and not bail and g.shot_time>.42:frame("dunes")
		if g.roll_secured:
			for j in 165:
				await physics_frame
				if g.mode=="end":break
			var clean:bool=g.menu.page=="Victory" and n==list.size() and not miss and reach<39.001 and hi.x-lo.x>189. and traveled>420.
			if opt:clean=clean and g.pull_count==1 and g.knot_count==1 and g.dune_count==0
			elif bail:clean=clean and g.pull_count==1 and g.knot_count==0 and g.window_lost and g.dune_count==1 and missed
			else:clean=clean and g.pull_count==0 and g.knot_count==0 and g.dune_count==1
			print("kite_beach ",root.size," ",args,": ",g.menu.page," %.2fs, %d catches, %.1fm swung / %.1fm course, %.1fm width, longest rope %.2fm, max air %.2fs; cut air %.2fs/%.1fm; both choices %d consecutive ticks; pulls %d knots %d sheltered %d; ok %s"%[g.race_seconds,n,traveled,g.route_length,hi.x-lo.x,reach,max_air/60.,bay_air/60.,bay_m,fork_best,g.pull_count,g.knot_count,g.dune_count,clean])
			g.restart();await physics_frame
			clean=clean and g.waiting_for_first_shot and not g.deployed and not g.knotted and g.pull_count==0 and g.bridle_body.collision_layer==g.SHROUD_LAYER and g.player.position==g.spawn_point
			if not clean:push_error("Kite Beach route/reset invariant not met")
			await stop_game(g,clean);return
		if g.mode=="crash":rolled_water=g.wreck_water.size.y>0.
		if g.mode!="play":
			if miss and g.mode=="crash":
				for j in 255:
					await physics_frame
					if g.menu.page=="Wipeout":break
				var retry:Button
				for item:Button in g.menu.find_children("*","Button",true,false):
					if item.text=="Try again":retry=item;break
				if not retry or g.pull_count!=1 or g.knot_count!=1 or g.menu.page!="Wipeout":fail("Definite wipeout from exposed bridle did not appear");return
				g.menu.scroller.ensure_control_visible(retry)
				for j in 5:await process_frame
				click(retry.get_global_rect().get_center())
				for j in 4:await physics_frame
				var clean:bool=g.mode=="play" and g.waiting_for_first_shot and g.player.position==g.spawn_point and g.bridle_body.collision_layer==g.SHROUD_LAYER and g.pull_count==0 and g.knot_count==0
				print("kite_beach ",root.size," release over bay → ",("water" if rolled_water else "shore")," wipeout → Try again → cleat and stripe reset ",clean)
				await stop_game(g,clean);return
			fail("Kite Beach stopped: "+g.mode+" after "+str(n)+" at "+str(p));return
		if g.attached:
			var j:=n-1
			var center:=flat(list[j][1]);var next:=flat(list[n][1] if n<list.size() else g.goal);var prior:=flat(list[j-1][1] if j else g.spawn_point)
			var into:=prior.direction_to(center);var away:=center.direction_to(next);var ahead:float=(flat(p)-center).dot(into)
			var dir:=flat(p).direction_to(center+away*maxf(4.,ahead+15.))
			var steer:=clampf((dir*maxf(12.,flat(v).length())-flat(v)).dot(g.steering_right())*6.,-77.,77.)
			drag(Vector2(g.touch_start+steer,g.touch_height+(55. if j==0 else 63.)))
			var threshold:=4.9
			if j==0:threshold=.6
			if early and j in [2,5,10]:threshold-=1.3
			if list[j][0]=="CrossBridle":threshold=8.
			var done:bool=(flat(p)-flat(g.anchor)).dot(into.lerp(away,.5).normalized())>=threshold
			if n==list.size():done=finish_arc(g)
			if done or g.shot_time>4.25:
				if trace:print("release ",list[j][0]," p",p," v",v)
				touch(Vector2.ZERO,false);release_at=p;air=0
		elif n<list.size():
			air+=int(n>0);max_air=maxi(max_air,air)
			if n>0 and list[n-1][0]=="CrossBridle":
				bay_air=air;bay_m=p.distance_to(release_at)
				if air==22:frame("headland_release")
				if miss:continue
			if bail and n==6 and not missed:
				var stripe:=pick(g,g.OFFSHORE[1])
				if stripe.is_finite():
					missed=near_miss(g,stripe)
					if not missed:fail("Miss auto-attached to kite");return
					continue
			var at:=pick(g,list[n])
			if not at.is_finite():continue
			if late and n==6 and waits<11:waits+=1;continue
			touch(at,true)
			if g.attached:
				n+=1;reach=maxf(reach,g.length_now)
				if trace:print("catch ",list[n-1][0]," p",p," rope",g.length_now)
			else:touch(Vector2.ZERO,false)
	fail("Kite Beach timed out after "+str(n))
