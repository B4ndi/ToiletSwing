extends "res://tests/kite_beach_routes.gd"
## The isolated predecessor clear is the only simulated career state. Menu,
## handset selection, pendulum, missed call and Retry all use actual touch.
func key()->String:return "plumbing_dispatch_hq"
func photo(tag:String):
	if capture.is_empty() or DisplayServer.get_name()=="headless" or seen.has(tag):return
	seen[tag]=true;RenderingServer.force_draw(false)
	root.get_texture().get_image().save_png(capture.path_join("dispatch_"+tag+".png"))
func here(g,r:Array)->Vector2:
	if r[0]=="SwitchSocket":
		if g.switched==0:return Vector2.INF
		return pick(g,[r[0],g.socket_pos(),"socket"])
	return pick(g,r)
func on_screen(g,r:Array)->bool:
	for x:float in [0.,-3.4,3.4,-2.1,2.1]:
		for y:float in [0.,.8,-1.2,1.4]:
			var p:Vector3=r[1]+Vector3(x,y,0)
			if not g.camera.is_position_in_frustum(p) or not root.get_visible_rect().grow(-10.).has_point(g.camera.unproject_position(p)):continue
			var eye:Vector3=g.camera.global_position
			var h:Dictionary=g.surface_hit(eye,p+eye.direction_to(p)*3.,1|g.Art.L)
			if not h.is_empty() and h.collider.get_parent().name==r[0]:return true
	return false
func structure(g)->bool:
	var p:=Vector3(1,13,-112)
	for d:Vector3 in [Vector3.DOWN,Vector3.UP,Vector3.LEFT,Vector3.RIGHT,Vector3.FORWARD,Vector3.BACK,Vector3(-.8,.5,.4).normalized()]:
		if g.surface_hit(p,p+d*450.,g.Art.L).is_empty():return false
	var mounts:=0
	for row:Array in g.ENTRY+[g.SERVICE,g.EXPRESS,g.RECOVER,g.SPARE_END,g.OUTSIDE[0],g.INSIDE[1],g.INSIDE[2]]+g.OUTSIDE.slice(2)+g.EXIT:
		var frame:MeshInstance3D=g.get_node(row[0])
		var support:MeshInstance3D=g.get_node("Mount"+String(row[0]))
		if not frame.get_node("Contact").get_child(0).shape is ConcavePolygonShape3D or not support.get_node("Contact").get_child(0).shape is ConcavePolygonShape3D:return false
		var join:Vector3=row[1]+Vector3.UP*g.Art.tip_h(row[2])
		var a:Dictionary=g.surface_hit(join-Vector3.UP*.18,join+Vector3.UP*.28,g.Art.L)
		var b:Dictionary=g.surface_hit(join+Vector3.UP*.24,join-Vector3.UP*.21,1)
		if a.is_empty() or a.collider.get_parent()!=support or b.is_empty() or b.collider.get_parent()!=frame:return false
		mounts+=1
	var check:=PhysicsTestMotionParameters3D.new();check.from=Transform3D(Basis.IDENTITY,Vector3(-9.,g.FLOOR+4.,-109.));check.motion=Vector3(1.3,-9,.5);check.margin=.008
	var res:=PhysicsTestMotionResult3D.new()
	if not PhysicsServer3D.body_test_motion(g.player.get_rid(),check,res) or res.get_collider().get_parent().name!="LinoleumFloor":return false
	print("Dispatch mounts: ",mounts," exact crown/support joins; actual dry floor contact, seven shell rays")
	return true
func bank_seated(g)->bool:
	if not g.switched or not g.socket_body.collision_layer==1:return false
	var selected:float=g.TEAL_STOP if g.switched==1 else g.RED_STOP
	var d:=Vector3.RIGHT.rotated(Vector3.UP,selected)
	var seam:Vector3=g.PIVOT+d*(g.THROW+1.86)
	for piece:Array in [[-.74,"SwitchArm"],[.74,("InspectionMain" if g.switched==1 else "HotlineMain")]]:
		var sample:Vector3=seam+d*piece[0]
		var hit:Dictionary=g.surface_hit(sample+Vector3.UP*3.6,sample,g.Art.L)
		if hit.is_empty() or hit.collider.get_parent().name!=piece[1]:return false
		var params:=PhysicsTestMotionParameters3D.new()
		params.from=Transform3D(Basis.IDENTITY,sample+Vector3.UP*4.)
		params.motion=Vector3.DOWN*5.;params.margin=.01
		var res:=PhysicsTestMotionResult3D.new()
		if not PhysicsServer3D.body_test_motion(g.player.get_rid(),params,res) or res.get_collider().get_parent().name!=piece[1]:return false
	return true
func run():
	capture=OS.get_environment("TS_DISPATCH_FRAMES")
	var args:=OS.get_cmdline_user_args()
	var fallback:= "--fallback" in args or "--bail" in args
	var miss:= "--miss" in args
	var feat:= "--feature" in args or "--optional" in args or miss or fallback
	var late:= "--late" in args
	var early:= "--early" in args
	var trace:= "--trace" in args
	root.size=Vector2i(375,667) if "--compact" in args else Vector2i(390,844)
	if not capture.is_empty() and DisplayServer.get_name()!="headless":RenderingServer.render_loop_enabled=false
	if not preload("res://tests/course_prototype_fixture.gd").unlock_for_replay(self,key()):quit(1);return
	remove_meta("launch_selected_level");change_scene_to_file("res://GiantBathroom.tscn");await scene_changed
	for i in 6:await process_frame
	var launch:=current_scene.menu.find_child(key()+"CourseButton",true,false) as Button
	if not launch or launch.disabled:fail("Dispatch album entry unavailable");return
	current_scene.menu.scroller.ensure_control_visible(launch)
	for i in 6:await process_frame
	click(launch.get_global_rect().get_center())
	for i in 80:
		await process_frame
		if current_scene and current_scene.level_key()==key():break
	var g=current_scene
	if not g or g.level_key()!=key():fail("Actual course button failed");return
	for i in 700:
		await physics_frame
		if g.mode=="ready":break
	if g.mode!="ready":fail("No launch card");return
	click(g.button.get_global_rect().get_center())
	for i in 5:await physics_frame
	if g.mode!="play" or not g.waiting_for_first_shot or not g.player.position.is_equal_approx(g.spawn_point) or not structure(g):fail("Stationary launch/physical surface audit");return
	var route:Array=g.ENTRY.duplicate()
	if fallback:route += [g.EXPRESS,g.RECOVER,g.SPARE_END,g.INSIDE[2]]
	elif feat:route += [g.EXPRESS]+g.INSIDE
	else:route += [g.SERVICE]+g.OUTSIDE
	route+=(g.EXIT.slice(1) if feat else g.EXIT)
	var start_socket:Vector3=g.socket_pos()
	var n:=0;var reach:=0.;var air:=0;var span:=0.;var turn_left:=0.;var turn_right:=0.;var glimpsed:=0;var bad_input:=false
	var prev:Vector3=g.player.position;var skull:Vector3=g.silhouette.head.global_position;var torso:Vector3=g.silhouette.body.global_position
	var crosses:=0;var clips:=0;var off:=0
	for t in 3600:
		await physics_frame
		var p:Vector3=g.player.position;var v:Vector3=g.player.velocity
		span+=p.distance_to(prev);turn_left=minf(turn_left,v.x);turn_right=maxf(turn_right,v.x)
		if g.mode=="play" and not g.roll_secured and n>0:
			for seg:Array in [[prev,p],[skull,g.silhouette.head.global_position],[torso,g.silhouette.body.global_position]]:
				if seg[0].distance_to(seg[1])>.012 and seg[0].distance_to(seg[1])<3.6:
					var a:Dictionary=g.surface_hit(seg[0],seg[1],1|g.Art.L|g.START_STALL_LAYER)
					if not a.is_empty():
						crosses+=1
						if trace:print("CROSS t",t," ",a.collider.get_parent().name)
			var look:Vector3=g.silhouette.body.global_position
			var e:Dictionary=g.surface_hit(g.camera.global_position,look,1|g.Art.L|g.START_STALL_LAYER)
			if not e.is_empty() and e.collider.get_parent().is_visible_in_tree() and e.position.distance_to(look)>.8:
				clips+=1
				if trace:print("CAM t",t," ",e.collider.get_parent().name)
			if g.camera.is_position_behind(look) or not root.get_visible_rect().has_point(g.camera.unproject_position(look)):
				off+=1
				if trace:print("OFF t",t," n",n)
		prev=p;skull=g.silhouette.head.global_position;torso=g.silhouette.body.global_position
		if n in [g.ENTRY.size()-1,g.ENTRY.size()] and on_screen(g,g.SERVICE) and on_screen(g,g.EXPRESS):
			glimpsed+=1
			if glimpsed==12:photo("incoming_calls")
		if g.lock_time>.2 and g.lock_time<.7:photo("selector_thrown")
		if n in [2,4,6,8,10,12] and g.attached and g.shot_time>.3:photo("leg_%02d"%n)
		if g.roll_secured:
			for j in 180:
				await physics_frame
				if g.menu.page=="Victory":break
			var end:Vector3=g.socket_pos();var desired:Vector3=g.INSIDE[0][1] if feat else g.OUTSIDE[1][1]
			var correct:bool=not miss and g.menu.page=="Victory" and n==route.size() and reach<=39.1 and span>330. and turn_left < -12. and turn_right>16. and glimpsed>=14 and crosses==0 and clips==0 and off==0 and g.receiver==(2 if feat else 1) and g.switched==g.receiver and g.socket_catches==(0 if fallback else 1) and end.distance_to(desired)<.25 and start_socket.distance_to(end)>12.
			correct=correct and bank_seated(g)
			if fallback:correct=correct and g.spare_catches==1 and bad_input
			photo("victory");print("Dispatch ",args," ",root.size," Victory %.2fs, %d catches, %.1fm swung / %.1fm designed; %.1f..%.1f lateral speed; %.2fm longest rope; both receivers %.2fs; reroute %.2fm, socket %d spare %d; body/head/torso crossings %d, camera blocks %d offscreen %d, passed %s"%[g.race_seconds,n,span,g.route_length,turn_left,turn_right,reach,glimpsed/60.,start_socket.distance_to(end),g.socket_catches,g.spare_catches,crosses,clips,off,correct])
			await stop_game(g,correct);return
		if g.mode!="play":
			if miss and g.mode=="crash" and g.switched==2 and g.socket_catches==1:
				for j in 230:
					await physics_frame
					if g.menu.page=="Wipeout":break
				var retry:Button
				for b:Button in g.menu.find_children("*","Button",true,false):
					if b.text=="Try again":retry=b;break
				if not retry or g.menu.page!="Wipeout" or g.wreck_water.has_volume():fail("Expected dry Wipeout");return
				g.menu.scroller.ensure_control_visible(retry)
				for j in 5:await process_frame
				click(retry.get_global_rect().get_center())
				for j in 4:await physics_frame
				var ok:bool=g.mode=="play" and g.waiting_for_first_shot and g.receiver==0 and g.socket_body.collision_layer==g.Art.L and start_socket.distance_to(g.socket_pos())<.02
				print("Dispatch ",root.size," genuine missed exit → dry Wipeout → neutral switch Retry ",ok)
				await stop_game(g,ok);return
			fail("Dispatch "+g.mode+" at "+str(p)+" after "+str(n));return
		if g.attached:
			var j:=n-1;var a:=flat(route[j][1]);var b:=flat(route[n][1] if n<route.size() else g.goal);var old:=flat(route[j-1][1] if j else g.spawn_point)
			var inc:=old.direction_to(a);var out:=a.direction_to(b)
			var along:float=(flat(p)-a).dot(inc);var look:=flat(p).direction_to(a+out*maxf(4.,along+14.))
			drag(Vector2(g.touch_start+clampf((look*maxf(12.,flat(v).length())-flat(v)).dot(g.steering_right())*6.,-80.,80.),g.touch_height+(55. if j==0 else 65.)))
			var offset:=.65 if j==0 else 4.9
			if early and j in [2,5,10]:offset-=1.2
			var go:bool=(flat(p)-flat(g.anchor)).dot(inc.lerp(out,.52).normalized())>=offset
			if n==route.size():go=finish_arc(g)
			if go or g.shot_time>4.30:
				if trace:print(t," release ",route[j][0]," ",p," ",v)
				touch(Vector2.ZERO,false);air=0
		elif n<route.size():
			air+=1
			if miss and n==g.ENTRY.size()+2:continue
			if fallback and n==g.ENTRY.size()+1 and not bad_input and g.switched:
				var wanted:=here(g,g.INSIDE[0])
				if wanted.is_finite():
					bad_input=near_miss(g,wanted)
					if not bad_input:fail("Patch miss unexpectedly attached");return
					continue
			if fallback and n==g.ENTRY.size()+1 and not bad_input and air<30:continue
			if late and n in [3,7,11] and air<7:continue
			var at:=here(g,route[n])
			if not at.is_finite():
				if trace and air%20==0:print(t," seek ",route[n][0]," ",p," ",v," switch ",g.switched)
				continue
			touch(at,true)
			if g.attached:
				reach=maxf(reach,g.length_now);n+=1
				if trace:print(t," catch ",route[n-1][0]," ",p," ",v)
			else:touch(Vector2.ZERO,false)
	fail("Dispatch timed out after "+str(n))
