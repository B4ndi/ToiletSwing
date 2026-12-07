extends "res://tests/bakery_routes.gd"
## A seed unlock through the real album; all choice, reel, release and retry
## actions are real screen touches. Neither pose nor velocity is injected.
const PARADE_KEY:="dragon_parade"

func _initialize():
	var a:=OS.get_cmdline_user_args()
	trace="--trace" in a;compact="--small" in a or "--compact" in a
	capture=OS.get_environment("TS_DRAGON_FRAMES")
	if not capture.is_empty() and DisplayServer.get_name()!="headless":RenderingServer.render_loop_enabled=false
	call_deferred("run")

func launch():
	root.size=Vector2i(375,667) if compact else Vector2i(390,844)
	if not Fixture.unlock_for_replay(self,PARADE_KEY,true):return null
	remove_meta("launch_selected_level")
	change_scene_to_file("res://GiantBathroom.tscn");await scene_changed
	for i in 6:await process_frame
	var b:=current_scene.menu.find_child("ContinueCourseButton",true,false) as Button
	if not b or b.disabled or not b.is_visible_in_tree():return null
	tap(b)
	for i in 80:
		await process_frame
		if current_scene and current_scene.level_key()==PARADE_KEY:break
	if not current_scene or current_scene.level_key()!=PARADE_KEY:return null
	var g=current_scene
	for i in 650:
		await physics_frame
		if g.mode=="ready":break
	if g.mode!="ready":return null
	tap(g.button)
	for n in 5:await physics_frame
	return g if g.mode=="play" and g.waiting_for_first_shot and g.player.position.is_equal_approx(g.spawn_point) else null

func fail_(msg:String):push_error("Night Dragon Parade: "+msg);quit(1)

func picture_(tag:String):
	if capture.is_empty() or DisplayServer.get_name()=="headless":return
	RenderingServer.force_draw(false)
	root.get_texture().get_image().save_png(capture.path_join("dragon_"+tag+".png"))

func sweep_stop(g,a:Vector3,b:Vector3,title_:String)->bool:
	var p:=PhysicsTestMotionParameters3D.new()
	p.from=g.player.global_transform;p.from.origin=a;p.margin=.001;p.motion=b-a
	var r:=PhysicsTestMotionResult3D.new()
	if not PhysicsServer3D.body_test_motion(g.player.get_rid(),p,r) or r.get_collision_count()<1:return false
	var obj:=r.get_collider() as Node3D
	var ok:=is_instance_valid(obj) and obj.get_parent().name==title_ and r.get_collision_safe_fraction()>0. and r.get_collision_safe_fraction()<1.
	if not ok:push_error("Oblique stop "+title_+" hit "+str(obj.get_parent().name if obj else "air"))
	return ok

func solid_checks(g)->bool:
	for dir:Vector3 in [Vector3.UP,Vector3.DOWN,Vector3.LEFT,Vector3.RIGHT,Vector3.FORWARD,Vector3.BACK]:
		var start:=Vector3(0,13,-200)
		if g.surface_hit(start,start+dir*640,1).is_empty():return false
	return sweep_stop(g,Vector3(4,8,-120),Vector3(6,-24,-130),"WindingNightStreet") and sweep_stop(g,Vector3(-68,14,-157),Vector3(-100,25,-161),"WindingNightStreet") and sweep_stop(g,Vector3(25,47,-228),Vector3(29,67,-224),"WindingNightStreet") and sweep_stop(g,Vector3(-20,10,-371),Vector3(-19,5,-407),"WindingNightStreet") and sweep_stop(g,g.goal+Vector3(15,-7,7),g.goal+Vector3(3,-8,-1),"FinalFloatDrum") and sweep_stop(g,Vector3(24,36,-112),Vector3(25.8,38.2,-134),"CrimsonPaperDragon")

func support_checks(g)->bool:
	for item:Array in [[g.wish_arm,g.wish,g.WISH_ARM,"ScarletWishSuspension",g.wish_line],[g.moon_arm,g.moon,g.MOON_ARM,"GoldMoonSuspension",g.moon_line]]:
		var root_:Vector3=item[0].global_position
		var tip:Vector3=item[1].global_position
		if absf(root_.distance_to(tip)-item[2])>.002:return false
		# In hinge-local coordinates both cylinders are coaxial. Their shared
		# y interval is the physical neck joint, not just a matching transform.
		var lamp:MeshInstance3D=item[1];var line:MeshInstance3D=item[4]
		var overlap:float=lamp.position.y+lamp.mesh.get_aabb().end.y-line.mesh.get_aabb().position.y
		if overlap<.09 or overlap>.48:return false
		var rod_top:Vector3=root_.lerp(tip,.07);var rod_bottom:Vector3=root_.lerp(tip,.57)
		for sample:Vector3 in [rod_top,rod_bottom]:
			var a:Vector3=sample+Vector3.BACK*1.3;var b:Vector3=sample+Vector3.FORWARD*1.3
			var h:Dictionary=g.surface_hit(a,b,1)
			if h.is_empty() or h.collider.get_parent().name!=item[3]:return false
	return true

func visible_fabric(g,row:Array)->bool:
	# Observe the actual stitches of an open ring, not hypothetical fabric
	# inside it. The solid lantern gets the normal silhouette test.
	if row[2]!="banner":return visible_target(g,row)
	var c:Vector3=row[1]
	for offset:Vector3 in [Vector3(0,1.35,0),Vector3(2.6,1.35,0),Vector3(-2.6,1.35,0),Vector3(-3.2,-.6,0),Vector3(3.2,-.6,0),Vector3(0,-2.6,0)]:
		var point:=c+offset
		if not g.camera.is_position_in_frustum(point):continue
		var pt:Vector2=g.camera.unproject_position(point)
		if not root.get_visible_rect().grow(-7).has_point(pt) or g.restart_button.get_global_rect().grow(3).has_point(pt):continue
		var eye:Vector3=g.camera.global_position
		var h:Dictionary=g.surface_hit(eye,point+eye.direction_to(point)*.9,1)
		if not h.is_empty() and h.collider.get_parent().name==row[0]:return true
	return false

func run():
	var a:=OS.get_cmdline_user_args()
	var alt:bool="--feature" in a or "--late" in a or "--miss" in a
	var miss:bool="--miss" in a;var early:bool="--early" in a;var late:bool="--late" in a;var fallback:bool="--fallback" in a
	var g=await launch()
	if not g:fail_("Could not launch from album");return
	if not solid_checks(g) or not support_checks(g):fail_("Envelope, finish drum or hanging line failed");return
	var rows:Array=(g.ENTRY+(g.FORK if alt else g.BANNERS)+g.FINISH).duplicate(true)
	var idx:=0;var air:=0;var rejected:=false;var phase_50:=false;var phase_100:=false
	var previous:Vector3=g.player.position;var hang_original:Vector3=g.moon.global_position
	var segments:Array[float]=[];var head_pose:={};var blocks:={};var frame_out:=Vector2i.ZERO;var hit:={};var shown:={}
	var both:=0;var max_both:=0;var reach:=0.;var traveled:=0.;var before:=0.;var chin_delta:=0.
	for f in 3900:
		await physics_frame
		var p:Vector3=g.player.position;var v:Vector3=g.player.velocity
		traveled+=previous.distance_to(p)
		var wish:Array=g.FORK[0].duplicate();wish[1]=g.wish.global_position
		var moon:Array=g.FORK[1].duplicate();moon[1]=g.moon.global_position
		if alt:rows[g.ENTRY.size()]=wish;rows[g.ENTRY.size()+1]=moon
		if g.mode=="play" and not g.roll_secured:
			var focus:=p+Vector3.UP*.60;var h:Dictionary=g.surface_hit(g.camera.global_position,focus,1)
			if not h.is_empty() and h.position.distance_to(focus)>.90:
				var title_:String=h.collider.get_parent().name;blocks[title_]=1+blocks.get(title_,0)
			if previous.distance_squared_to(p)>.000001:
				var ground:Dictionary=g.surface_hit(previous,p,1)
				if not ground.is_empty() and ground.position.distance_to(p)>.24:hit["rider/"+String(ground.collider.get_parent().name)]=true
			for key:String in ["head","body"]:
				var node:Node3D=g.silhouette.get(key)
				if not is_instance_valid(node):continue
				var c:Vector3=node.global_position
				if not root.get_visible_rect().has_point(g.camera.unproject_position(c)) or g.camera.is_position_behind(c):
					if key=="head":frame_out.x+=1
					else:frame_out.y+=1
				if head_pose.has(key) and c.distance_squared_to(head_pose[key])>.000001 and c.distance_squared_to(head_pose[key])<10.:
					var met:Dictionary=g.surface_hit(head_pose[key],c,1)
					if not met.is_empty():
						var method:=key+"/"+String(met.collider.get_parent().name)
						if trace and not hit.has(method):print(f," CROSS ",method," t ",g.race_seconds," p ",p," contact ",met.position)
						hit[method]=true
				head_pose[key]=c
			if idx in [g.ENTRY.size()-1,g.ENTRY.size()] and visible_fabric(g,wish) and visible_fabric(g,g.BANNERS[0]):
				both+=1;max_both=maxi(max_both,both)
				if both>=12 and not shown.has("fork"):shown.fork=true;picture_("fork")
			else:both=0
			var stage:=""
			if idx==2 and g.attached and g.shot_time>.36:stage="street"
			if idx==4 and g.attached and g.shot_time>.41:stage="approach"
			if idx==g.ENTRY.size()+1 and g.attached and g.shot_time>.32:stage="wish" if alt else "banner"
			if idx==g.ENTRY.size()+3 and g.attached and g.shot_time>.30:stage="jaw" if alt else "turn"
			if idx==rows.size()-3 and g.attached and g.shot_time>.36:stage="return"
			if idx==rows.size()-1 and g.attached and g.shot_time>.40:stage="last"
			if stage!="" and not shown.has(stage):shown[stage]=true;picture_(stage)
			if g.phase>.46 and not phase_50:
				phase_50=support_checks(g);picture_("mid")
				if not phase_50:fail_("Suspended lamps detached in motion");return
			if g.phase>.99 and not phase_100:
				phase_100=support_checks(g);chin_delta=hang_original.distance_to(g.moon.global_position);picture_("bow")
				if not phase_100 or chin_delta<13.:fail_("Misaligned lantern hinge");return
		previous=p
		if g.roll_secured:
			for n in 240:
				await physics_frame
				if g.mode=="end":break
			var ok:bool=not miss and g.mode=="end" and g.menu.page=="Victory" and idx==rows.size() and reach<=39.51 and g.latch_count==int(alt) and g.wish_grips==int(alt) and g.moon_grips==int(alt) and g.banner_grips==int(not alt) and (not alt or (g.opened_catch and phase_50 and phase_100)) and (not fallback or rejected) and blocks.is_empty() and hit.is_empty() and frame_out==Vector2i.ZERO and max_both>=18
			print("Parade ",a," ",snapped(g.race_seconds,.001),"s ",idx," grips ",snapped(traveled,.1),"m flown / ",snapped(g.route_length,.1),"m plan; max ",snapped(reach,.02),"m; timing ",segments,"; choice ",max_both,"f, physically displaced ",snapped(chin_delta,.1),"m; camera body loss ",frame_out," solid rays ",blocks," rider/joint crossings ",hit,"; checks ",ok)
			if not ok:push_error("Parade route/physical assertions")
			picture_("victory");await close(g,ok);return
		if g.mode in ["crash","end"]:
			if miss and g.mode=="crash":
				var passed:bool=g.opened and g.wish_grips==1 and g.moon_grips==0
				for j in 280:
					await physics_frame
					if g.mode=="end":break
				var b:Button
				for button:Button in g.menu.find_children("*","Button",true,false):
					if button.text=="Try again":b=button
				passed=passed and b!=null and g.menu.page=="Wipeout"
				if passed:
					picture_("wipeout");g.menu.scroller.ensure_control_visible(b)
					for j in 4:await process_frame
					tap(b)
					for j in 5:await physics_frame
					passed=g.mode=="play" and g.waiting_for_first_shot and not g.attached and not g.opened and g.wish_grips==0 and g.player.position.is_equal_approx(g.spawn_point) and hang_original.distance_to(g.moon.global_position)<.003 and support_checks(g)
					picture_("retry")
				print("Parade ",a," lantern moved → Wipeout → Retry reset: ",passed)
				await close(g,passed);return
			break
		if g.attached:
			var i:=idx-1
			var here:=flat(rows[i][1]);var dest:=flat(rows[idx][1] if idx<rows.size() else g.goal);var older:=flat(rows[i-1][1] if i else g.spawn_point)
			var inc:=older.direction_to(here);var out:=here.direction_to(dest)
			var front:float=(flat(p)-here).dot(inc)
			var want:=flat(p).direction_to(here+out*maxf(5.,front+15.))
			var steer:=clampf((want*maxf(13.,flat(v).length())-flat(v)).dot(g.steering_right())*6.2,-79.,79.)
			# The wider banner route leaves a shallower final approach. Keep
			# rope on the ordinary finish rather than hauling into the hook.
			var reel_amount:=57. if i==0 else (15. if not alt and idx==rows.size() else 62.)
			drag(Vector2(g.touch_start+steer,g.touch_height+reel_amount))
			var offset:=4.8 if i<8 else 5.3
			if early and i in [2,6,10]:offset-=1.5
			var let:=((flat(p)-flat(g.anchor)).dot(inc.lerp(out,.5).normalized())>=offset)
			if alt and i==g.ENTRY.size():let=let and g.phase>.65
			if idx==rows.size():let=good_drop(g)
			if let or g.shot_time>4.0:
				if trace:print(f," release ",rows[i][0]," at ",p," v ",v," phase ",g.phase)
				touch(Vector2.ZERO,false);air=0
		elif idx<rows.size():
			air+=1
			if miss and idx==g.ENTRY.size()+1:continue
			if late and idx in [2,g.ENTRY.size(),g.ENTRY.size()+1,rows.size()-4] and air<8:continue
			if fallback and not rejected and idx==g.ENTRY.size():
				var check:=Vector2(root.get_visible_rect().get_center().x,10.)
				if g.reachable_hit(g.aim_hit(check)):check=Vector2(8.,16.)
				if not g.reachable_hit(g.aim_hit(check)):
					touch(check,true);rejected=not g.attached;touch(check,false)
				else:fail_("Fallback tap must actually miss");return
			var at:=pick(g,rows[idx])
			if not at.is_finite():
				if trace and air%16==0:print(f," seek ",rows[idx][0]," at ",p," v ",v," dist ",p.distance_to(rows[idx][1])," in frame ",g.camera.is_position_in_frustum(rows[idx][1]))
				continue
			touch(at,true)
			if g.attached:
				if trace:print(f," catch ",rows[idx][0]," at ",p," grab ",g.anchor," phase ",g.phase)
				if idx:segments.append(snapped(g.race_seconds-before,.01))
				before=g.race_seconds;idx+=1;reach=maxf(reach,g.length_now)
			else:touch(Vector2.ZERO,false)
	fail_("Stopped "+g.mode+" at "+str(g.player.position)+" with "+str(idx)+" grips, next "+str(rows[idx][0] if idx<rows.size() else "goal")+", ray/pose "+str(blocks)+"/"+str(hit)+", args "+str(a))
