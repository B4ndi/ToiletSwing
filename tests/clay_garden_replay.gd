extends SceneTree
## Actual 390x844 taps, drags and releases. Predecessor clear only. No player
## position, camera, velocity, grapple, course-state or goal injection.
func _initialize():call_deferred("run")
func touch(p:Vector2,on:bool):
	var e:=InputEventScreenTouch.new();e.index=0;e.position=p;e.pressed=on;root.push_input(e,true)
func drag(p:Vector2):
	var e:=InputEventScreenDrag.new();e.index=0;e.position=p;root.push_input(e,true)
func flat(v:Vector3)->Vector3:return Vector3(v.x,0,v.z)
func shot(g,r:Array)->Vector2:
	var c:Vector3=r[1];var s:Vector3=r[2]
	for dx:float in [0.,-.23,.23,-.43,.43]:
		for dz:float in [0.,.24,-.24,.44,-.44]:
			var p:=c+Vector3(dx*s.x,-s.y*.485,dz*s.z)
			if not g.camera.is_position_in_frustum(p):continue
			var uv:Vector2=g.camera.unproject_position(p)
			var hit:Dictionary=g.aim_hit(uv)
			if g.reachable_hit(hit) and hit.collider.get_parent().name==r[0]:return uv
	return Vector2.INF
func leave_game(g):
	# Fast capture replays can finish many simulated frames between two wall-
	# clock audio callbacks. Let the mixer release the looping wind playback.
	g.wind.stop()
	g.wind.stream=null
	current_scene=null;g.queue_free()
	await process_frame
	if DisplayServer.get_name()!="headless":
		OS.delay_msec(90)
	await process_frame

func fail(why:String):
	push_error(why);quit(1)
func run():
	var args:=OS.get_cmdline_user_args()
	var clay:bool="--garden" not in args
	var key:="pottery" if clay else "garden"
	var special:bool="--signature" in args
	var early:bool="--early" in args
	var late:bool="--late" in args
	var trace:bool="--trace" in args
	var wipe:bool="--wipe" in args
	var air:bool="--free-bowl" in args
	if air and (not clay or not special):fail("free-bowl requires the inside pottery route");return
	if not preload("res://tests/course_prototype_fixture.gd").unlock_for_replay(self,key):
		quit(1); return
	root.size=Vector2i(390,844)
	var g=load("res://expansion/"+("Pottery" if clay else "Garden")+".tscn").instantiate()
	root.add_child(g);current_scene=g
	var snaps:=OS.get_environment("TS_CLAY_SHOTS")
	if DisplayServer.get_name()=="headless":snaps=""
	if not snaps.is_empty():RenderingServer.render_loop_enabled=false
	for i in 800:
		await physics_frame
		if g.mode=="ready":break
	if g.mode!="ready" or not g.button.is_visible_in_tree():fail("start card missing");return
	var button:Vector2=g.button.get_global_rect().get_center()
	touch(button,true);await process_frame;touch(button,false)
	for j in 4:await physics_frame
	if g.mode!="play" or not g.waiting_for_first_shot:fail("did not launch");return
	var fork:Array=(g.THROUGH if special else g.OUTSIDE) if clay else (g.VENT if special else g.RIM)
	var route:Array=g.ENTRY+fork+g.HOME
	var grabs:=0;var detached:=0;var maxrope:=0.;var traveled:=0.;var maxheight:float=-INF
	var prev:Vector3=g.player.position;var lo:=prev;var hi:=prev
	var cap:Dictionary={};var mid:=Vector3.INF;var miss_forced:=false;var free_gate:=false
	if clay:
		if g.crosses_bowl(g.BOWL+Vector3.FORWARD*4.,g.BOWL+Vector3.BACK*4.) or g.crosses_bowl(g.BOWL+Vector3(14,0,4),g.BOWL+Vector3(14,0,-4)):
			fail("bowl scored a reverse/near crossing");return
	else:
		if g.crosses_skylight(g.VENT_CENTER-Vector3.UP*3.,g.VENT_CENTER+Vector3.UP*3.) or g.crosses_skylight(g.VENT_CENTER+Vector3(14,3,0),g.VENT_CENTER+Vector3(14,-3,0)):
			fail("roof scored the wrong side");return
	for tick in 4200:
		await physics_frame
		var p:Vector3=g.player.position;var v:Vector3=g.player.velocity
		var gate:Vector3=g.BOWL if clay else g.VENT_CENTER
		if not clay and trace and g.upper_walk and g.crosses_skylight(prev,p):print("roof trigger actual at ",p)
		if not clay and trace and p.z< -219 and p.z> -236 and tick%4==0:print("final approach ",p)
		if grabs>=g.ENTRY.size() and prev.z>=gate.z and p.z<gate.z:
			mid=prev.lerp(p,inverse_lerp(prev.z,p.z,gate.z));free_gate=not g.attached
			if trace:print("gate at ",mid)
		if not clay and special and trace and grabs>=g.ENTRY.size() and p.z < -100 and p.z> -164 and tick%8==0:print("descent: ",p)
		traveled+=p.distance_to(prev);prev=p;hi=hi.max(p);lo=lo.min(p);maxheight=maxf(maxheight,p.y)
		if grabs in [2,5,8,g.ENTRY.size()-1,g.ENTRY.size()+1,g.ENTRY.size()+2,route.size()-1] and not cap.has(grabs) and not snaps.is_empty() and g.attached and g.shot_time>.4:
			cap[grabs]=1;RenderingServer.force_draw(false)
			root.get_texture().get_image().save_png(snaps+"/"+key+("_in" if special else "_out")+"_%02d.png"%grabs)
		if g.roll_secured:
			var did:bool=g.threaded if clay else g.through_vent
			var ok:=not wipe and (not air or free_gate) and did==special and grabs==route.size() and maxrope<=40.002 and (hi.x-lo.x)>88. and maxheight>(41. if clay else 25.)
			print("%s %s %s %s: %.2fs; %d catches, %.1fm traveled, %.1fm width, top %.1f, rope %.2f, gate %s, signature %s"%[key, "inside" if special else "rim", "early" if early else "normal","late" if late else "",g.race_seconds,grabs,traveled,hi.x-lo.x,maxheight,maxrope,mid,did])
			for j in 175:
				await physics_frame
				if g.mode=="end":break
			ok=ok and g.mode=="end" and g.menu.page=="Victory"
			if air:print("A clear detached pass through bowl before recatching: ",free_gate)
			if not ok:fail("route integrity");return
			await leave_game(g)
			quit(0);return
		if g.mode in ["end","crash"]:
			if not wipe:break
			for j in 230:
				await physics_frame
				if g.mode=="end":break
			var retry:Button
			for b in g.menu.find_children("*","Button",true,false):
				if b.text=="Try again":retry=b
			if not miss_forced or g.menu.page!="Wipeout" or not retry:fail("missing Wipeout");return
			g.menu.scroller.ensure_control_visible(retry)
			for j in 3:await process_frame
			touch(retry.get_global_rect().get_center(),true);touch(retry.get_global_rect().get_center(),false)
			for j in 4:await physics_frame
			if g.mode!="play" or not g.waiting_for_first_shot or g.player.position!=g.spawn_point or (g.threaded if clay else (g.through_vent or g.upper_walk)):fail("retry failed");return
			print(key," deliberately missed catch → Wipeout → Retry; route flags reset")
			await leave_game(g)
			quit(0);return
		if g.attached:
			var j:=grabs-1
			var at:=flat(route[j][1]);var last:=flat(route[j-1][1] if j else g.spawn_point)
			var to:=flat(route[grabs][1] if grabs<route.size() else g.goal)
			var incoming:=last.direction_to(at);var out:=at.direction_to(to)
			var along:=(flat(p)-at).dot(incoming)
			var look:=at+out*maxf(4.,along+15.)
			var steer:=clampf((flat(p).direction_to(look)*maxf(12.,flat(v).length())-flat(v)).dot(g.steering_right())*6.,-70.,70.)
			var reel:=76. if clay else 65.
			drag(Vector2(g.touch_start+steer,g.touch_height+reel))
			var offset:=5.1 - (1.4 if early and j in [4,10,g.ENTRY.size()-1] else 0.)
			var passed:bool=(flat(p)-flat(g.anchor)).dot(incoming.lerp(out,.5).normalized())>=offset
			if grabs==route.size():passed=passed and ((p.y>=g.goal.y+2 and v.y>=-1.) or v.y>8.)
			if passed or g.shot_time>3.75:
				if trace:print(tick," let ",route[j][0]," ",p," ",v)
				touch(Vector2.ZERO,false);detached=0
		elif grabs<route.size():
			detached+=1
			if wipe and grabs>=g.ENTRY.size()+2:miss_forced=true;continue
			if air and grabs==g.ENTRY.size()+1 and p.z>=g.BOWL.z-.5:continue
			if late and grabs in [3,9,g.ENTRY.size()+1] and detached<8:continue
			var uv:=shot(g,route[grabs])
			if not uv.is_finite():
				if trace and detached%20==0:print(tick," seek ",route[grabs][0]," ",p," ",v," d ",p.distance_to(route[grabs][1]))
				continue
			touch(uv,true)
			if g.attached:
				grabs+=1;maxrope=maxf(maxrope,g.length_now)
				if trace:print(tick," got ",route[grabs-1][0]," ",p)
			else:touch(Vector2.ZERO,false)
	fail("%s %s stopped %s at %s with %d catches, gate %s"%[key,str(args),g.mode,g.player.position,grabs,mid])
