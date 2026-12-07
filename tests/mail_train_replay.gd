extends "res://tests/expansion_hotel_baggage_replay.gd"
## Actual release entry and frame-by-frame portrait touches; the test only
## writes a throwaway predecessor clear. The hero/camera/anchor are never set.
func key()->String: return "mail_train"
var preview:=OS.get_environment("TS_MAIL_PREVIEW")
var photographed:Dictionary={}
func pic(tag:String):
	if preview.is_empty() or DisplayServer.get_name()=="headless" or photographed.has(tag):return
	photographed[tag]=true
	RenderingServer.force_draw(false)
	var img:=root.get_texture().get_image()
	if img and img.get_size()==Vector2i(390,844): img.save_png(preview.path_join("mail-"+tag+".png"))

# A genuine air tap near the red target, outside the stock assist radius,
# followed by the ordinary line. Never call grip(), release(), or teleport.
func offset_miss(g,mid:Vector2)->Vector2:
	for spread:float in [26,40,57,78,105]:
		for spoke in 12:
			var at:=mid+Vector2.from_angle(TAU*spoke/12)*spread
			if not root.get_visible_rect().grow(-12.0).has_point(at):continue
			var hit:Dictionary=g.aim_hit(at)
			if g.reachable_hit(hit) or not g.lower_surface_catch(hit,at).is_empty():continue
			var blank:=true
			for ring in [1,2]:
				for sample in 8:
					var q:Vector2=Vector2.from_angle(TAU*sample/8)*root.get_visible_rect().size.x*.025*ring
					if g.reachable_hit(g.aim_hit(at+q)):blank=false;break
			if blank:return at
	return Vector2.INF

func run():
	if not preview.is_empty() and DisplayServer.get_name()!="headless":RenderingServer.render_loop_enabled=false
	root.size=Vector2i(390,844)
	if not preload("res://tests/course_prototype_fixture.gd").unlock_for_replay(self,key()):quit(1);return
	remove_meta("launch_selected_level")
	change_scene_to_file("res://GiantBathroom.tscn")
	await scene_changed
	for i in 5:await process_frame
	var game=current_scene
	var course:=game.menu.find_child("mail_trainCourseButton",true,false) as Button
	if not course or course.disabled:fail("Train campaign entry missing or incorrectly locked");return
	game.menu.scroller.ensure_control_visible(course)
	for i in 5:await process_frame
	if not game.menu.scroller.get_global_rect().has_point(course.get_global_rect().get_center()):fail("Train entry is off-screen");return
	click(course.get_global_rect().get_center())
	for i in 50:
		await process_frame
		if current_scene and current_scene.level_key()==key():break
	var g=current_scene
	if not g or g.level_key()!=key():fail("Train campaign launch failed");return
	for i in 700:
		await physics_frame
		if g.mode=="ready":break
	if g.mode!="ready":fail("No Intro→Start");return
	click(g.button.get_global_rect().get_center())
	for i in 3:await physics_frame
	if g.mode!="play" or not g.waiting_for_first_shot:fail("Invalid start");return
	for row:Array in g.ROWS:
		var fixture:=g.get_node_or_null(String(row[0])) as MeshInstance3D
		if not fixture or not fixture.get_node("RealSurface").get_child(0).shape is ConcavePolygonShape3D:fail("Missing real fixture: "+str(row[0]));return
	var opts:=OS.get_cmdline_user_args()
	var optional:bool="--optional" in opts
	var early:bool="--early" in opts
	var miss:bool="--miss" in opts
	var trace:bool="--trace" in opts
	var skip:bool="--skip" in opts
	var delayed:bool="--delayed" in opts
	var missed_roof:=false
	var late_rejoin:bool="--late-rejoin" in opts
	var after_visible:=0
	var tape:Array=g.ROWS.duplicate(true)
	if optional:
		for i in 3:tape.remove_at(4)
		tape.insert(4,["PostalRoofJib",g.BOARD,g.ROOF_SIZE])
	var n:=0
	var maxrope:=0.0
	var distance:=0.0
	var carry:=0.0
	var on_car:=false
	var previous:Vector3=g.spawn_point
	var width:=Vector2(0,0)
	var detached:=0
	for tick in 2600:
		await physics_frame
		var p:Vector3=g.player.position
		var v:Vector3=g.player.velocity
		distance+=p.distance_to(previous); previous=p
		width=Vector2(minf(width.x,p.x),maxf(width.y,p.x))
		if optional and g.departed:
			tape[4][1]=g.van.position
			if g.attached and g.moving_anchor==g.van:
				carry=maxf(carry,g.van.position.distance_to(g.BOARD))
				on_car=true
		if g.roll_secured:
			for i in 170:
				await physics_frame
				if g.mode=="end":break
			var feature_ok:bool=g.postmarked and g.exchange_count==1 and on_car and carry>22 and not g.letter.visible and g.arrived.visible if optional else not g.departed and not g.postmarked and not on_car
			var ok:bool=g.menu.page=="Victory" and n==tape.size() and maxrope<40.001 and distance>400 and width.y-width.x>87 and feature_ok and (not skip or missed_roof) and (not late_rejoin or after_visible>=17)
			print("mail_train ",opts," ",g.menu.page," %.2fs; %d catches, %.1fm path / %.1fm laid out, %.1fm lateral, longest rope %.2fm; roof carried %.1fm and exchanged %d bags; checks "%[g.race_seconds,n,distance,g.route_length,width.y-width.x,maxrope,carry,g.exchange_count],ok)
			g.restart()
			await physics_frame
			ok=ok and g.mode=="play" and g.waiting_for_first_shot and not g.departed and not g.postmarked and g.exchange_count==0 and g.letter.visible and not g.arrived.visible and g.van.position==g.BOARD
			if not ok:fail("Train route or replay reset invariant")
			else:await preload("res://tests/tour25_30_replay_cleanup.gd").done(self,g)
			return
		if g.mode in ["end","crash"]:
			if not miss:break
			for i in 260:
				await physics_frame
				if g.menu.page=="Wipeout":break
			var retry:Button
			for child in g.menu.find_children("*","Button",true,false):
				if child.text=="Try again":retry=child;break
			if not retry or not g.postmarked or not on_car:fail("No wipeout/retry after deliberate post-exchange drop");return
			g.menu.scroller.ensure_control_visible(retry)
			for i in 4:await process_frame
			click(retry.get_global_rect().get_center())
			for i in 3:await physics_frame
			var ok:bool=g.mode=="play" and g.waiting_for_first_shot and g.van.position==g.BOARD and g.letter.visible and not g.arrived.visible and not g.departed and g.exchange_count==0
			print("mail_train exchanged bag → deliberate drop → Wipeout → Try again with car and bag back at siding: ",ok)
			if ok:await preload("res://tests/tour25_30_replay_cleanup.gd").done(self,g)
			else:fail("Bad train retry state")
			return
		if g.attached:
			var i:=n-1
			var here:=flat(tape[i][1]);var dest:=flat(tape[n][1] if n<tape.size() else g.goal)
			var prev:=flat(tape[i-1][1] if i else g.spawn_point)
			var ini:=prev.direction_to(here);var out:=here.direction_to(dest)
			var proj:float=(flat(p)-here).dot(ini)
			var want:=flat(p).direction_to(here+out*maxf(4.0,proj+15.0))
			var steer:=clampf((want*maxf(12.0,flat(v).length())-flat(v)).dot(g.steering_right())*6.0,-70.0,70.0)
			drag(Vector2(g.touch_start+steer,g.touch_height+(43 if i==0 else 62)))
			var passed:bool=(flat(p)-flat(g.anchor)).dot(ini.lerp(out,.5).normalized())>=(4.0 if early and i in [2,8,11] else 5.2)
			if i==0: passed=(flat(p)-flat(g.anchor)).dot(ini)>0.2
			if n==tape.size():passed=passed and ((p.y>=g.goal.y+2 and v.y>=-1) or v.y>8)
			if optional and i==4:passed=carry>25.6
			if n==2 and g.shot_time>.3:pic("station")
			if n==4 and g.shot_time>.36:pic("diverging-line")
			if optional and i==4 and carry>3:pic("roof-transfer")
			if optional and i==4 and g.postmarked:pic("exchange")
			if tape[i][0]=="JunctionBell" and g.shot_time>.38:pic("tunnel-mouth")
			if tape[i][0]=="VentDrum" and g.shot_time>.35:pic("tunnel-interior")
			if tape[i][0]=="PlatformLantern" and g.shot_time>.30:pic("depot")
			if passed or g.shot_time>4.0:
				if trace:print("release ",n," p",p," v",v," actual ",g.anchor)
				touch(Vector2.ZERO,false);detached=0
		elif n<tape.size():
			detached+=1
			if optional and miss and n==5:continue
			if delayed and n in [2,4,9,11] and detached<8:continue
			if skip and not missed_roof and n==4:
				var roof:=find_tap(g,["PostalRoofJib",g.BOARD,g.ROOF_SIZE])
				if roof.is_finite():
					var blank:=offset_miss(g,roof)
					if blank.is_finite():
						var shots:int=g.missed_shots
						click(blank)
						missed_roof=not g.attached and not g.departed and g.missed_shots==shots+1
						if not missed_roof:fail("A miss beside the jib dispatched the train");return
						continue
			var aim:=find_tap(g,tape[n])
			if late_rejoin and optional and n==5 and (aim.is_finite() or after_visible>0) and after_visible<17:
				after_visible+=1
				continue
			if not aim.is_finite():
				if trace and detached%22==0:print("seek ",n+1," ",tape[n][0]," p",p," v",v," distance ",p.distance_to(tape[n][1]))
				continue
			touch(aim,true)
			if g.attached:
				n+=1;maxrope=maxf(maxrope,g.length_now)
				if trace:print("catch ",n," ",tape[n-1][0]," p",p," rope ",g.length_now)
			else:touch(Vector2.ZERO,false)
	fail("Train stopped mode %s after %d/%d at %s velocity %s, dispatch %s and exchange %s" %[g.mode,n,tape.size(),g.player.position,g.player.velocity,g.departed,g.postmarked])
