extends SceneTree
## No scripted motion. Boots the player's level menu and sends screen touches
## and drags to the same camera rays, rope and physical finish used in play.
var args:=OS.get_cmdline_user_args()
var folder:=OS.get_environment("TS_SALT_FRAMES")
var shots:={}
var trace:=false

func _initialize():
	trace="--trace" in args
	if not folder.is_empty() and DisplayServer.get_name()!="headless":RenderingServer.render_loop_enabled=false
	call_deferred("run")

func touch(at:Vector2,press:bool):
	var e:=InputEventScreenTouch.new();e.index=0;e.position=at;e.pressed=press;root.push_input(e,true)

func click(at:Vector2):
	touch(at,true);touch(at,false)

func drag(at:Vector2):
	var e:=InputEventScreenDrag.new();e.index=0;e.position=at;root.push_input(e,true)

func image_once(label:String):
	if folder.is_empty() or shots.has(label) or DisplayServer.get_name()=="headless":return
	RenderingServer.force_draw(false)
	root.get_texture().get_image().save_png(folder.path_join(label+".png"))
	shots[label]=true

func fail(msg:String):
	push_error("Salt Flats: "+msg);quit(1)

func flat(v:Vector3)->Vector3:return v*Vector3(1,0,1)

func aim(g,row:Array,reachable:=true)->Vector2:
	for yy:float in [0.,.82,-.80,1.62,-1.60,2.30,-7.2,-6.65]:
		for xx:float in [0.,-1.2,1.2,-2.5,2.5,-4.,4.]:
			for zz:float in [0.,.78,-.82]:
				var w:Vector3=row[1]+Vector3(xx,yy,zz)
				if not g.camera.is_position_in_frustum(w):continue
				var p:Vector2=g.camera.unproject_position(w)
				if not root.get_visible_rect().grow(-5.).has_point(p) or g.restart_button.get_global_rect().grow(3.).has_point(p):continue
				var ray:Dictionary=g.aim_hit(p) if reachable else g.surface_hit(g.camera.global_position,w+g.camera.global_position.direction_to(w)*2.,1)
				if not ray.is_empty() and ray.collider.get_parent().name==row[0]:
					if not reachable or (g.reachable_hit(ray) and g.player.position.distance_to(ray.position)<38.90):return p
	return Vector2.INF

func sky_miss(g)->bool:
	var before:int=g.missed_shots
	for y in [.21,.14,.31,.41]:
		for x in [.5,.25,.76,.12,.91]:
			var p:Vector2=root.get_visible_rect().size*Vector2(x,y)
			var blank:=true
			for a in 8:
				var s:=p+Vector2(.05*root.get_visible_rect().size.x,0).rotated(TAU*a/8)
				if g.reachable_hit(g.aim_hit(s)):blank=false;break
			if blank and not g.reachable_hit(g.aim_hit(p)):
				click(p);return not g.attached and g.missed_shots==before+1
	return false

func final_release(g)->bool:
	var p:Vector3=g.player.position;var v:Vector3=g.player.velocity
	if g.shot_time<g.flight or v.dot(p.direction_to(g.goal))<=0:return false
	if g.tension>0:
		var tan_:Vector3=v.slide(p.direction_to(g.anchor))
		v+=(tan_*.24*smoothstep(2,8,tan_.length())).limit_length(5)
	for j in 36:
		v.y-=14.5*.05;v=v.limit_length(31);p+=v*.05
		if p.y>g.goal.y-3.2 and p.distance_to(g.goal)<6.1:return true
	return false

func finish_ok(g):
	if is_instance_valid(g.wind):g.wind.stop();g.wind.stream=null
	g.queue_free()
	for t in 10:await process_frame
	quit(0)

func run():
	var alt:=("--feature" in args or "--miss" in args)
	var miss:=("--miss" in args);var fallback:=("--fallback" in args)
	var early:=("--early" in args);var late:=("--late" in args)
	var compact:=("--compact" in args)
	var key:="salt_flats"
	if not preload("res://tests/course_prototype_fixture.gd").unlock_for_replay(self,key):quit(1);return
	remove_meta("launch_selected_level");root.size=Vector2i(375,667) if compact else Vector2i(390,844)
	change_scene_to_file("res://GiantBathroom.tscn");await scene_changed
	for t in 6:await process_frame
	var b:=current_scene.menu.find_child(key+"CourseButton",true,false) as Button
	if not b or b.disabled:fail("Menu did not unlock from the previous clear");return
	current_scene.menu.scroller.ensure_control_visible(b)
	for t in 4:await process_frame
	click(b.get_global_rect().get_center())
	for t in 60:
		await process_frame
		if current_scene and current_scene.level_key()==key:break
	if not current_scene or current_scene.level_key()!=key:fail("Menu launch");return
	var g=current_scene
	for t in 650:
		await physics_frame
		if g.mode=="ready":break
	if g.mode!="ready":fail("No ready screen");return
	click(g.button.get_global_rect().get_center())
	for t in 4:await physics_frame
	if g.mode!="play" or g.player.position.distance_to(g.spawn_point)>.05 or not g.waiting_for_first_shot:fail("No stationary start");return
	var tape:Array=g.ENTRY+(g.CUT if alt else g.RIM)+g.HOME
	var offscreen:=0;var min_arm:=99.
	var grips:=0;var maxrope:=0.;var distance:=0.;var last:Vector3=g.player.position;var lowest:=last.y
	var maxair:=0;var air:=0;var takeoff:=last;var glide:=0.;var swept:=0;var hidden:=0;var blocked:=0;var longest_block:=0;var paired:=0;var pair_max:=0;var seen:=false;var empty_attempt:=false;var late_ticks:=0
	for tick in 6500:
		await physics_frame
		var p:Vector3=g.player.position;var v:Vector3=g.player.velocity
		if g.mode=="play" and not last.is_equal_approx(p) and last.distance_to(p)>.008:
			var obstruction:Dictionary=g.surface_hit(last,p,1|g.WATER_LAYER)
			if not obstruction.is_empty():swept+=1;print("SWEEP ",obstruction.collider.get_parent().name," ",p)
		distance+=p.distance_to(last);last=p;lowest=minf(lowest,p.y)
		# Sight rays alone can say "clear" when an obstacle has pushed the
		# chase arm into Shitter. Test all three actual rendered rig points
		# in the live portrait projection throughout ordinary and shortcut runs.
		if g.mode=="play" and not g.waiting_for_first_shot and not g.roll_secured and not miss:
			min_arm=minf(min_arm,g.camera.global_position.distance_to(p))
			for point:Vector3 in [p+Vector3.UP*.62,g.silhouette.body.global_position,g.silhouette.head.global_position]:
				if g.camera.is_position_behind(point) or not root.get_visible_rect().has_point(g.camera.unproject_position(point)):
					offscreen+=1
		if g.mode=="play" and not g.waiting_for_first_shot and g.chase.sight_obstructed:
			hidden+=1;blocked+=1;longest_block=maxi(longest_block,blocked)
		else:blocked=0
		if not g.attached and grips>0 and not g.roll_secured:
			air+=1;maxair=maxi(maxair,air);glide=maxf(glide,takeoff.distance_to(p))
		if p.z < -405. and p.z> -458.:
			if aim(g,g.RIM[0],false).is_finite() and aim(g,g.CUT[0],false).is_finite():
				paired+=1;pair_max=maxi(pair_max,paired)
				if paired>=12:image_once("fork")
			else:paired=0
		if alt and g.moving_anchor==g.crust and not g.tipped and g.shot_time>.28:image_once("amber-seam")
		if g.attached and g.shot_time>.43:
			if grips==2:image_once("high-bank")
			if grips==6:image_once("long-brine")
			if alt and g.tipped and g.lean>.36:image_once("shelf")
			if grips==tape.size()-3:image_once("hook")
		if g.calved and g.drop_age>.32 and g.drop_age<1.4:image_once("broken")
		if trace and tick%34==0:print("path ",tick," #",grips," ",p.snapped(Vector3.ONE*.1)," v ",v.snapped(Vector3.ONE*.1))

		if g.roll_secured:
			for t in 180:
				await physics_frame
				if g.mode=="end":break
			var route_ok:bool=(g.calved and g.settled and g.tip_grabs==1 and g.low_grabs==1 and g.rim_grabs==0 and g.attached_travel>1.5) if alt else (not g.tipped and not g.calved and g.tip_grabs==0 and g.rim_grabs==1)
			var ok:bool=not miss and route_ok and g.mode=="end" and g.menu.page=="Victory" and grips==tape.size() and maxrope<38.91 and distance>900. and g.route_length<1150. and lowest<g.START.y-26. and (not fallback or empty_attempt) and (not late or late_ticks>=7) and pair_max>=7 and swept==0 and glide>37.0 and maxair>=80 and offscreen==0
			print("SALT ",args," ",root.size," ",g.menu.page," %.2fs / %d catches / %.1fm actual, %.1fm design, lowest %.1f, longest detached %.2fs/%.1fm, pair-visible %d frames, longest rope %.2f; rim %d, shelf %d, tip travel %.2f, low %d, settled %s; swept body crossings %d"%[g.race_seconds,grips,distance,g.route_length,lowest,maxair/60.,glide,pair_max,maxrope,g.rim_grabs,g.tip_grabs,g.attached_travel,g.low_grabs,g.settled,swept])
			print("SALT CAMERA: ",hidden," hidden frames, max sustained ",longest_block," ticks; actual shoulder/torso/head offscreen samples ",offscreen,", minimum camera distance %.2fm"%min_arm)
			if not ok or longest_block>5:fail("Route, feature, preview or camera invariant");return
			await finish_ok(g);return
		if g.mode!="play":
			if not miss:fail("Stopped at %s after %d/%d, pos %s v %s"%[g.mode,grips,tape.size(),p,v]);return
			if not g.calved:fail("Wipeout occurred before deliberate drop from salt lip");return
			var in_brine:bool=g.wreck_water.has_volume()
			if not in_brine:fail("Expected a real liquid wipeout from the salt lip");return
			for t in 220:
				await physics_frame
				if g.menu.page=="Wipeout":break
			var retry:Button
			for rb:Button in g.menu.find_children("*","Button",true,false):
				if rb.text=="Try again":retry=rb;break
			if not retry or g.menu.page!="Wipeout":fail("No retry");return
			g.menu.scroller.ensure_control_visible(retry)
			for t in 3:await process_frame
			click(retry.get_global_rect().get_center())
			for t in 4:await physics_frame
			if g.mode!="play" or not g.waiting_for_first_shot or g.tipped or g.calved or g.crack.visible or not g.crust.position.is_equal_approx(g.HINGE) or g.player.position.distance_to(g.START)>.05:fail("Dirty Retry");return
			print("SALT ",root.size," real calving → deliberate drop → Retry at original start with intact crust, water wipeout=",in_brine);await finish_ok(g);return
		if g.attached:
			var j:=grips-1;var here:=flat(tape[j][1]);var nxt:=flat(tape[grips][1] if grips<tape.size() else g.goal);var before:=flat(tape[j-1][1] if j else g.spawn_point)
			var inc:=before.direction_to(here);var out:=here.direction_to(nxt);var ahead:float=(flat(p)-here).dot(inc)
			var desired:=flat(p).direction_to(here+out*maxf(4.,ahead+15.5))
			var steer:=clampf((desired*maxf(12.,flat(v).length())-flat(v)).dot(g.steering_right())*6.,-82.,82.)
			drag(Vector2(g.touch_start+steer,g.touch_height+(58. if j==0 else 63.)))
			var cut:=8.2 if j in [1,2,4,6,11,15,20] else 5.7
			if early and j in [3,6,9,17]:cut-=2.0
			var release:bool=(flat(p)-flat(g.anchor)).dot(inc.lerp(out,.5).normalized())>=cut
			if grips==tape.size():release=final_release(g)
			if release or g.shot_time>4.2:touch(Vector2.ZERO,false);takeoff=p;air=0
		elif grips<tape.size():
			if miss and g.calved:continue
			if alt and grips==g.ENTRY.size():tape[grips]=["BreakawayLip",g.tip_position(),g.S]
			if fallback and grips==g.ENTRY.size() and not seen:
				empty_attempt=sky_miss(g);seen=true
				if not empty_attempt:fail("Fallback shot did not genuinely miss");return
				continue
			var at:=aim(g,tape[grips])
			if at.is_finite():
				if late and grips==g.ENTRY.size() and late_ticks<7:late_ticks+=1;continue
				touch(at,true)
				if g.attached:
					grips+=1;maxrope=maxf(maxrope,g.length_now)
					if trace:print("grab ",tape[grips-1][0]," p",p," anchor",g.anchor," length ",g.length_now)
				else:touch(Vector2.ZERO,false)
	fail("Timed out after %d of %d at %s"%[grips,tape.size(),last])
