extends SceneTree
## The only seeded state is a disposable prior-course clear. These are real camera
## rays and single-finger screen events, not teleports or a movement spline.
var key := "radio_array"
var capture := ""
var traces := false
func _initialize():
	var a:=OS.get_cmdline_user_args()
	traces=("--trace" in a)
	capture=OS.get_environment("TS_RADIO_FRAMES")
	if not capture.is_empty() and DisplayServer.get_name()!="headless": RenderingServer.render_loop_enabled=false
	call_deferred("run")
func touch(at:Vector2,down:bool):
	var e:=InputEventScreenTouch.new();e.index=0;e.position=at;e.pressed=down;root.push_input(e,true)
func drag(at:Vector2):
	var e:=InputEventScreenDrag.new();e.index=0;e.position=at;root.push_input(e,true)
func click(at:Vector2):
	touch(at,true);touch(at,false)
func flat(v:Vector3)->Vector3: return v*Vector3(1,0,1)
func frame(tag:String):
	if not capture.is_empty() and DisplayServer.get_name()!="headless":
		RenderingServer.force_draw(false)
		root.get_texture().get_image().save_png(capture.path_join(key+"_"+tag+".png"))
func pick(g,t:Array)->Vector2:
	var center:Vector3=t[1]
	# Try the real contact face of the dipoles, insulators and turning receiver.
	for yy:float in [0.0,-.95,.95,-2.0,2.0]:
		for xx:float in [0.0,-2.2,2.2,-4.0,4.0,-5.1,5.1]:
			for zz:float in [0.0,.85,-.85]:
				var w:=center+Vector3(xx,yy,zz)
				if not g.camera.is_position_in_frustum(w):continue
				var p:Vector2=g.camera.unproject_position(w)
				if not root.get_visible_rect().grow(-5).has_point(p) or g.restart_button.get_global_rect().grow(3).has_point(p): continue
				var hit:Dictionary=g.aim_hit(p)
				if g.reachable_hit(hit) and hit.collider.get_parent().name==t[0] and g.player.position.distance_to(hit.position)<=38.8: return p
	return Vector2.INF
func visible_fixture(g, name_:String, center:Vector3)->bool:
	for dx in [0.,-2.5,2.5]:
		var w:=center+Vector3(dx,0,0)
		if not g.camera.is_position_in_frustum(w):continue
		var pp:Vector2=g.camera.unproject_position(w)
		if not root.get_visible_rect().grow(-9.).has_point(pp):continue
		var eye:Vector3=g.camera.global_position
		var ray:Dictionary=g.surface_hit(eye,w+eye.direction_to(w)*3.,1)
		if not ray.is_empty() and ray.collider.get_parent().name==name_:return true
	return false

func want_finish(g)->bool:
	var p:Vector3=g.player.position
	var v:Vector3=g.player.velocity
	if g.shot_time<g.flight or v.dot(p.direction_to(g.goal))<=0: return false
	if g.tension>0:
		var tangent:=v.slide(p.direction_to(g.anchor))
		v+=(tangent*.24*smoothstep(2,8,tangent.length())).limit_length(5)
	for j in 36:
		v.y-=14.5*.05;v=v.limit_length(31);p+=v*.05
		if p.y>g.goal.y-3.2 and p.distance_to(g.goal)<6.15: return true
	return false
func clean_quit(g):
	g.wind.stop()
	g.wind.stream=null
	g.queue_free()
	for i in 12:await process_frame
	quit(0)
func fail(note:String):
	push_error(key+" "+note);quit(1)
func run():
	var args:=OS.get_cmdline_user_args()
	var alt:bool="--feature" in args
	var fallback:bool="--fallback" in args
	var early:bool="--early" in args
	var miss:bool="--miss" in args
	if not preload("res://tests/course_prototype_fixture.gd").unlock_for_replay(self,key):quit(1);return
	remove_meta("launch_selected_level")
	root.size=Vector2i(390,844)
	change_scene_to_file("res://GiantBathroom.tscn");await scene_changed
	for t in 6:await process_frame
	var b:=current_scene.menu.find_child(key+"CourseButton",true,false) as Button
	if b==null or b.disabled:fail("Missing real course entry");return
	current_scene.menu.scroller.ensure_control_visible(b)
	for t in 4:await process_frame
	click(b.get_global_rect().get_center())
	for t in 40:
		await process_frame
		if current_scene and current_scene.level_key()==key:break
	if not current_scene or current_scene.level_key()!=key:fail("Menu launch failed");return
	var g=current_scene
	for t in 650:
		await physics_frame
		if g.mode=="ready":break
	if g.mode!="ready":fail("No Ready state");return
	click(g.button.get_global_rect().get_center())
	for t in 4:await physics_frame
	if g.mode!="play" or not g.waiting_for_first_shot or g.player.position.distance_to(g.spawn_point)>.05:fail("No stationary start");return
	if not g.has_node("SaddleRadioObservatory"):fail("No physical observatory art");return
	var list:Array=g.ENTRY.duplicate()+(g.HIGH if alt else g.LOW)+g.HOME
	var grips:=0;var max_reach:=0.0;var max_air:=0;var air:=0;var distance:=0.0
	var prev:Vector3=g.player.position
	var lo:=prev;var hi:=prev;var takeoff:=prev;var longest:=0.0;var max_rev:=.0
	var frames:={}
	var both_frames:=0;var both_streak:=0;var max_both:=0;var missed_fork:=false;var delayed:=0
	print("Collider profile: ",g.find_children("*","CollisionShape3D",true,false).size()," course; ",g.mount.find_children("*","CollisionShape3D",true,false).size()," on the rotating observatory.")
	var visible_wait:=0
	for tick in 4800:
		await physics_frame
		var p:Vector3=g.player.position;var v:Vector3=g.player.velocity
		distance+=prev.distance_to(p);prev=p;lo=lo.min(p);hi=hi.max(p)
		max_rev=maxf(max_rev,v.z)
		if grips>=g.ENTRY.size()-1 and grips<=g.ENTRY.size() and p.z < -150.0:
			var both:bool=visible_fixture(g,g.LOW[0][0],g.LOW[0][1]) and visible_fixture(g,"TrackingFeed",g.feed_position())
			if both:
				both_frames+=1;both_streak+=1;max_both=maxi(max_both,both_streak)
				if not frames.has("pair") and both_streak>=10:frame("fork_preview");frames["pair"]=true
			else:both_streak=0
		if traces and tick%18==0: print("path ",tick," #",grips," at ",p.snapped(Vector3.ONE*.1)," v=",v.snapped(Vector3.ONE*.1))
		if not capture.is_empty() and not frames.has(grips) and grips in [1,3,g.ENTRY.size()-1,g.ENTRY.size(),g.ENTRY.size()+1,g.ENTRY.size()+2,list.size()-3] and (g.attached and g.shot_time>.45 or not g.attached and air>12):
			frame(("cut_" if alt else "main_")+str(grips));frames[grips]=true
		if g.roll_secured:
			for n in 165:
				await physics_frame
				if g.mode=="end":break
			var ok:bool=not miss and g.mode=="end" and g.menu.page=="Victory" and grips==list.size() and max_reach<38.81 and distance>600 and hi.x-lo.x>290 and max_rev>15 and g.sector_started
			ok=ok and ((g.focus_grabs==1 and g.swept_distance>4 and g.summit_grabs==1 and g.low_grabs==0) if alt else (g.focus_grabs==0 and g.low_grabs==1 and g.summit_grabs==0))
			print("radio_array %s%s: %d catches %.2fs %.1fm actual (%.1fm designed), lateral %.1fm, altitude %.1f..%.1f, return z %.1fm/s, max rope %.2fm, longest detached %.2fs/%.1fm. Telescope catches %d travel %.2fm, high %d, low %d"%["high" if alt else "low"," early" if early else "",grips,g.race_seconds,distance,g.route_length,hi.x-lo.x,lo.y,hi.y,max_rev,max_reach,max_air/60.0,longest,g.focus_grabs,g.swept_distance,g.summit_grabs,g.low_grabs])
			print("Fork: both actual faces visible before commitment ",both_frames," ticks total; ",max_both," consecutive. Failed shot/recovered=",missed_fork,"; delayed visible-grab ticks=",delayed)
			ok=ok and (not fallback or missed_fork) and (not "--late" in args or delayed>=12)
			if not ok:fail("Integrity or Victory failed")
			else:await clean_quit(g)
			return
		if g.mode!="play":
			if miss and g.mode=="crash":
				for t in 215:
					await physics_frame
					if g.mode=="end":break
				var retry:Button=null
				for rb:Button in g.menu.find_children("*","Button",true,false):
					if rb.text=="Try again":retry=rb
				if g.mode!="end" or g.menu.page!="Wipeout" or not retry:fail("Wipeout card missing");return
				g.menu.scroller.ensure_control_visible(retry)
				for t in 3:await process_frame
				click(retry.get_global_rect().get_center())
				for t in 4:await physics_frame
				if g.mode=="play" and g.waiting_for_first_shot and not g.attached and p!=g.spawn_point and g.player.position==g.spawn_point and g.sweep_clock==0 and not g.sector_started and g.swept_distance==0:print(key," real Wipeout -> retry at original stall");await clean_quit(g);return
			fail("stopped in %s after %s at %s v %s"%[g.mode,grips,p,v]);return
		if alt:
			list[g.ENTRY.size()]=["TrackingFeed",g.feed_position(),g.S]
		if g.attached:
			var j:=grips-1
			var anchor:=flat(list[j][1]);var next:=flat(list[grips][1] if grips<list.size() else g.goal)
			var before:=flat(list[j-1][1] if j>0 else g.spawn_point)
			var inc:=before.direction_to(anchor);var out:=anchor.direction_to(next)
			var ahead:float=(flat(p)-anchor).dot(inc)
			var desired:=flat(p).direction_to(anchor+out*maxf(4.0,ahead+15.5))
			var steer:=clampf((desired*maxf(12.0,flat(v).length())-flat(v)).dot(g.steering_right())*6.0,-82,82)
			var reel:=63.0
			if j==0:reel=60.0
			if alt and j in [7,8]:reel=76.
			drag(Vector2(g.touch_start+steer,g.touch_height+reel))
			var offset:=4.9
			if alt and j==g.ENTRY.size():offset=8.

			if early and j in [2,5,13]:offset-=1.5
			var released:bool=(flat(p)-flat(g.anchor)).dot(inc.lerp(out,.5).normalized())>=offset
			if grips==list.size():released=want_finish(g)
			if released or g.shot_time>4.2:
				if traces:print("release ",list[j][0]," at ",p," v ",v)
				touch(Vector2.ZERO,false);air=0;takeoff=p
		elif grips<list.size():
			air+=int(grips>0);max_air=maxi(air,max_air)
			if grips>0:longest=maxf(longest,p.distance_to(takeoff))
			if miss and grips>=g.ENTRY.size():continue
			if fallback and grips==g.ENTRY.size() and not missed_fork:
				var sky:=Vector2(root.size.x*.5,root.size.y*.2)
				if g.reachable_hit(g.aim_hit(sky)):sky=Vector2(root.size.x*.30,root.size.y*.18)
				if g.reachable_hit(g.aim_hit(sky)):fail("Fallback needs a true empty tap");return
				touch(sky,true);touch(sky,false)
				if g.attached:fail("Sky miss must not attach");return
				missed_fork=true;continue

			var at:=pick(g,list[grips])
			if at.is_finite():
				if "--late" in args and (grips==g.ENTRY.size() or grips==g.ENTRY.size()+1):
					visible_wait+=1
					if visible_wait<7:delayed+=1;continue
				visible_wait=0
				touch(at,true)
				if g.attached:
					max_reach=maxf(max_reach,g.length_now);grips+=1
					if traces:print("grab ",list[grips-1][0]," ",p, " rope ",g.length_now)
				else:touch(at,false)
	fail("timed out at "+str(prev)+ " after "+str(grips))
