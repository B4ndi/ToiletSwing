extends SceneTree
## Real in-game screen rays, button launches and pressure/release cadence.
## Only the prior clear is seeded by the shared fixture, not movement.
var args:=OS.get_cmdline_user_args()
var folder:=OS.get_environment("TS_ICE_FRAMES")
var saved:={}
var compact:=false
var feature:=false
var fallback:=false
var miss:=false
var early:=false
var late:=false
var trace:=false

func _initialize():
	compact="--compact" in args;feature="--feature" in args or "--miss" in args
	fallback="--fallback" in args;miss="--miss" in args
	early="--early" in args;late="--late" in args;trace="--trace" in args
	if not folder.is_empty() and DisplayServer.get_name()!="headless":RenderingServer.render_loop_enabled=false
	call_deferred("run")

func touch(at:Vector2,press:bool):
	var e:=InputEventScreenTouch.new();e.index=0;e.position=at;e.pressed=press;root.push_input(e,true)
func click(at:Vector2):
	touch(at,true);touch(at,false)
func drag(at:Vector2):
	var e:=InputEventScreenDrag.new();e.index=0;e.position=at;root.push_input(e,true)
func shoot_frame(frame:String):
	if folder.is_empty() or saved.has(frame) or DisplayServer.get_name()=="headless":return
	RenderingServer.force_draw(false)
	var im:=root.get_texture().get_image();im.save_png(folder.path_join(frame+".png"))
	saved[frame]=true
func flat(p:Vector3)->Vector3:return p*Vector3(1,0,1)
func fail(what:String):
	push_error("ICE SCULPTURE TRAIL: "+what);quit(1)
func finish_test(g):
	if is_instance_valid(g.wind):g.wind.stop();g.wind.stream=null
	g.queue_free()
	for t in 10:await process_frame
	quit(0)

func find_aim(g,row:Array,need_reach:=true)->Vector2:
	var click_w:Vector3=row[1]
	for yy:float in [0.,-.45,.82,1.61,-.89,2.13,-1.37,.36]:
		for xx:float in [0.,-1.35,1.35,-2.66,2.66,-3.87,3.87,4.4,-4.4]:
			for zz:float in [.9,0.,1.50,-.50]:
				var loc:=click_w+Vector3(xx,yy,zz)
				if not g.camera.is_position_in_frustum(loc):continue
				var at:Vector2=g.camera.unproject_position(loc)
				if not root.get_visible_rect().grow(-5.).has_point(at) or g.restart_button.get_global_rect().grow(5.).has_point(at):continue
				var shot:Dictionary=g.aim_hit(at) if need_reach else g.surface_hit(g.camera.global_position,loc+g.camera.global_position.direction_to(loc)*2.5,1)
				if shot.is_empty() or shot.collider.get_parent().name!=row[0]:continue
				if not need_reach or (g.reachable_hit(shot) and g.player.position.distance_to(shot.position)<38.94):return at
	return Vector2.INF

func try_miss(g)->bool:
	var before:int=g.missed_shots
	var vv:=root.get_visible_rect().size
	for y:float in [.20,.27,.33]:
		for x:float in [.5,.16,.83,.26,.75]:
			var p:=vv*Vector2(x,y);var blank:=true
			for i in 12:
				if g.reachable_hit(g.aim_hit(p+Vector2.RIGHT.rotated(TAU*i/12)*vv.x*.062)):blank=false;break
			if blank and not g.reachable_hit(g.aim_hit(p)):
				click(p);return not g.attached and g.missed_shots==before+1
	return false

func final_release(g)->bool:
	var p:Vector3=g.player.position;var v:Vector3=g.player.velocity
	if g.shot_time<g.flight or v.dot(p.direction_to(g.goal))<=0:return false
	if g.tension>0.:
		var projected:=v.slide(p.direction_to(g.anchor))
		v+=(projected*.24*smoothstep(2,8,projected.length())).limit_length(5)
	for j in 32:
		v.y-=14.5*.05;v=v.limit_length(31.0);p+=v*.05
		if p.y>g.goal.y-3. and p.distance_to(g.goal)<5.8:return true
	return false

func run():
	var key:="ice_sculpture_trail"
	if not preload("res://tests/course_prototype_fixture.gd").unlock_for_replay(self,key):quit(1);return
	remove_meta("launch_selected_level")
	root.size=Vector2i(375,667) if compact else Vector2i(390,844)
	change_scene_to_file("res://GiantBathroom.tscn");await scene_changed
	for t in 7:await process_frame
	var link:=current_scene.menu.find_child(key+"CourseButton",true,false) as Button
	if not link or link.disabled:fail("Menu progression didn’t recognize the latest clear.");return
	current_scene.menu.scroller.ensure_control_visible(link)
	for t in 5:await process_frame
	click(link.get_global_rect().get_center())
	for t in 64:
		await process_frame
		if is_instance_valid(current_scene) and current_scene.level_key()==key:break
	if not is_instance_valid(current_scene) or current_scene.level_key()!=key:fail("Wrong scene in menu launch");return
	var g=current_scene
	for t in 680:
		await physics_frame
		if g.mode=="ready":break
	if g.mode!="ready":fail("Intro exit");return
	click(g.button.get_global_rect().get_center())
	for t in 4:await physics_frame
	if g.mode!="play" or not g.waiting_for_first_shot or g.player.position.distance_to(g.START)>.05:fail("Start is not stationary");return
	shoot_frame("00-lookout")
	var tape:Array=g.ENTRY+(g.CUT if feature else g.RIM)+g.HOME
	var grips:=0;var ropes:=0.;var distance:=0.;var old:Vector3=g.player.position;var low:=old.y
	var occluded:=0;var hidden_streak:=0;var hidden_max:=0;var offscreen:=0;var min_chase:=99.
	var body_hits:=0;var heads:=Vector3.INF;var torso:=Vector3.INF;var fallback_done:=false;var late_ticks:=0;var fork:=0
	var fork_max:=0;var recent_catch:=0.
	for tick in 5500:
		await physics_frame
		var p:Vector3=g.player.position;var v:Vector3=g.player.velocity
		distance+=p.distance_to(old);low=minf(low,p.y)
		if g.mode=="play" and not g.waiting_for_first_shot and not g.roll_secured:
			min_chase=minf(min_chase,g.camera.global_position.distance_to(p))
			for r:Vector3 in [p+Vector3.UP*.62,g.silhouette.body.global_position,g.silhouette.head.global_position]:
				if g.camera.is_position_behind(r) or not root.get_visible_rect().has_point(g.camera.unproject_position(r)):offscreen+=1
			for joint:Array in [[old,p],[heads,g.silhouette.head.global_position],[torso,g.silhouette.body.global_position]]:
				if joint[0]==Vector3.INF or joint[0].distance_to(joint[1])<.009 or joint[0].distance_to(joint[1])>5.:continue
				var hit:Dictionary=g.surface_hit(joint[0],joint[1],1)
				if not hit.is_empty():
					body_hits+=1
					if trace:print("CLIP ",g.race_seconds," ",hit.collider.get_parent().name," ",joint)
		old=p;heads=g.silhouette.head.global_position;torso=g.silhouette.body.global_position
		if g.mode=="play" and not g.waiting_for_first_shot and g.chase.sight_obstructed:
			occluded+=1;hidden_streak+=1;hidden_max=maxi(hidden_max,hidden_streak)
		else:hidden_streak=0
		if grips in [g.ENTRY.size()-1,g.ENTRY.size()] and g.race_seconds>3.0:
			if find_aim(g,g.CUT[0],false).is_finite() and find_aim(g,g.RIM[0],false).is_finite():
				fork+=1;fork_max=maxi(fork_max,fork)
				if fork>=10:shoot_frame("03-choice")
			else:fork=0
		if g.attached and g.shot_time>.43:
			if grips==1:shoot_frame("01-orca")
			if grips==4:shoot_frame("02-crane")
			if grips==tape.size()-4:shoot_frame("06-return")
			if grips==tape.size():shoot_frame("06b-finish-lane")
		if feature and g.locked and g.sights==0 and g.race_seconds>recent_catch+.5:shoot_frame("04-aligned")
		if g.sights==1:shoot_frame("05a-through-first")
		if g.sights==2:shoot_frame("05b-through-second")
		if trace and tick%28==0:print("PATH %.2fs"%g.race_seconds," #",grips," ",p.snapped(Vector3.ONE*.01)," v",v.snapped(Vector3.ONE*.01)," ",g.sights)
		if g.roll_secured:
			for t in 180:
				await physics_frame
				if g.mode=="end":break
			var route_ok:bool=(g.brake_hits==1 and g.locked and g.sights==2 and g.rim_hits==0 and g.cut_hits>=3) if feature else (not g.locked and g.sights==0 and g.rim_hits>=5 and g.cut_hits==0)
			print("ICE RESULT ",args," ",root.size," ",g.menu.page," %.2fs %d catches %.1fm travelled %.1fm design min y %.1f max rope %.2f; brake %d, cut %d, rim %d, windows %d, simultaneous pre-fork %d ticks"%[g.race_seconds,grips,distance,g.route_length,low,ropes,g.brake_hits,g.cut_hits,g.rim_hits,g.sights,fork_max])
			print("ICE PROBE rig/solid crossings ",body_hits," projected failures ",offscreen," sight-obstruction ",occluded," streak ",hidden_max," min camera arm %.2fm"%min_chase," windows ",g.through)
			if miss or not route_ok or grips!=tape.size() or g.menu.page!="Victory" or ropes>=38.95 or distance<460. or low>g.START.y-19. or body_hits!=0 or offscreen!=0 or hidden_max>6 or fork_max<7 or (fallback and not fallback_done) or (late and late_ticks<7):
				fail("Touch route, finish, choice or physical camera diagnostics");return
			shoot_frame("07-victory")
			await finish_test(g);return
		if g.mode!="play":
			if not miss:fail("Stopped in %s after %d/%d at %s v %s windows %d brake %d"%[g.mode,grips,tape.size(),p,v,g.sights,g.brake_hits]);return
			if not g.brake_pressed or not g.locked or g.latest_impact.is_empty():fail("Miss before plinth aligned or not a real solid impact");return
			var impact_name:String=g.latest_impact
			shoot_frame("08-miss")
			for t in 235:
				await physics_frame
				if g.menu.page=="Wipeout":break
			var retry:Button
			for pick:Button in g.menu.find_children("*","Button",true,false):
				if pick.text=="Try again":retry=pick;break
			if not retry or g.menu.page!="Wipeout":fail("Missing Wipeout → Retry");return
			g.menu.scroller.ensure_control_visible(retry)
			for t in 4:await process_frame
			click(retry.get_global_rect().get_center())
			for t in 5:await physics_frame
			if g.mode!="play" or not g.waiting_for_first_shot or g.brake_pressed or g.locked or g.sights!=0 or absf(g.rotors[0].rotation.y-g.LOOP_TURN[0])>.005 or g.player.position.distance_to(g.START)>.05:
				fail("Retry left the sculpture, progress or character out of state");return
			shoot_frame("09-retry");print("ICE RESULT ",root.size," intentional missed transfer → Wipeout → retry at fresh plinth state after solid hit ",impact_name)
			await finish_test(g);return
		if g.attached:
			var index:=grips-1;var here:=flat(tape[index][1]);var last:=flat(tape[index-1][1] if index>0 else g.START)
			var next:=flat(tape[grips][1] if grips<tape.size() else g.goal)
			var inc:=last.direction_to(here);var out:=here.direction_to(next)
			var ahead:=((flat(p)-here).dot(inc))
			var want:=flat(p).direction_to(here+out*maxf(7.,ahead+14.7))
			var steer:=clampf((want*maxf(9.,flat(v).length())-flat(v)).dot(g.steering_right())*6.9,-86.,86.)
			var reel_down:=30.0 if index==0 else 38.0
			drag(Vector2(g.touch_start+steer,g.touch_height+reel_down))
			var cut:=6.0
			if early and tape[index][0] in ["BlueChisel","IceDancerFork","GrooveCaliper"]:cut-=1.2
			var release:bool=(flat(p)-flat(g.anchor)).dot(inc.lerp(out,.54).normalized())>=cut
			# The shortcut comes into the final reversal lower. Ride the
			# warm chisel's full arc to leave with upward momentum.
			if feature and tape[index][0]=="WarmChisel":
				release=release and g.shot_time>=1.80
			if grips==tape.size():release=final_release(g)
			if release or g.shot_time>4.25:
				if trace:print("RELEASE ",tape[index][0]," ",p," v",v," ",g.shot_time)
				touch(Vector2.ZERO,false)
		elif grips<tape.size():
			if miss and g.brake_pressed:continue
			if fallback and grips==g.ENTRY.size() and not fallback_done:
				fallback_done=try_miss(g)
				if not fallback_done:fail("The dismissed shortcut shot did not genuinely miss.");return
				continue
			var at:=find_aim(g,tape[grips])
			if at.is_finite():
				if late and grips==g.ENTRY.size() and late_ticks<7:late_ticks+=1;continue
				touch(at,true)
				if g.attached:
					if trace:print("GRAB ",tape[grips][0]," ",p," anchor ",g.anchor," reach ",g.length_now)
					grips+=1;ropes=maxf(ropes,g.length_now)
					recent_catch=g.race_seconds
				else:touch(Vector2.ZERO,false)
	fail("Replay timed out after %d/%d at %s"%[grips,tape.size(),old])
