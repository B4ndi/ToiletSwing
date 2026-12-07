extends SceneTree
## The only seeded state is a disposable prior-course clear. These are real camera
## rays and single-finger screen events, not teleports or a movement spline.
var key := "sushi_bar"
var capture := ""
var traces := false
func _initialize():
	var a:=OS.get_cmdline_user_args()
	key="sushi_bar"
	traces=("--trace" in a)
	capture=OS.get_environment("TS_SUSHI_FRAMES")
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
	# Look for an actual material face. Spools, C-hooks and wrenches are
	# deliberately hollow so aiming at their bounding-box center can miss.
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
	await preload("res://tests/tour25_30_replay_cleanup.gd").done(self,g)
func fail(note:String):
	push_error(key+" "+note);quit(1)
func run():
	var args:=OS.get_cmdline_user_args()
	var strike:bool="--strike" in args
	var bailout:bool="--bailout" in args
	var alt:bool="--feature" in args or strike
	var early:bool="--early" in args
	var miss:bool="--miss" in args
	if not preload("res://tests/course_prototype_fixture.gd").unlock_for_replay(self,key):quit(1);return
	remove_meta("launch_selected_level")
	root.size=Vector2i(375,667) if "--small" in args else Vector2i(390,844)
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
	if not g.has_node("CurvedOmakaseCounter") or not g.has_node("ChefsWorkingChopsticks"):fail("No counter or moving kitchen");return
	if strike or bailout:
		for t in 116:await physics_frame
	var list:Array=g.ENTRY+(g.CUT if alt else g.OUTSIDE)+g.HOME
	if bailout:list=g.ENTRY+[g.CUT[0],g.OUTSIDE[1],g.OUTSIDE[2]]+g.HOME
	var saucer:Node3D=g.get_node("CobaltSaucer")
	var require_graze_probe:bool=early and not alt and not bailout and not miss
	var checks:=0
	var last_joints:Array[Vector3]=[g.silhouette.head.global_position,g.silhouette.body.global_position]
	if require_graze_probe:
		var at:Vector3=saucer.global_position
		var control:Dictionary=g.surface_hit(at+Vector3.UP*4.,at-Vector3.UP*4.,1)
		if control.is_empty() or control.collider.get_parent()!=saucer:fail("Blue saucer lost its solid physical face");return
	var grips:=0;var max_reach:=0.0;var max_air:=0;var air:=0;var distance:=0.0
	var prev:Vector3=g.player.position
	var lo:=prev;var hi:=prev;var takeoff:=prev;var longest:=0.0;var max_rev:=.0
	var frames:={}
	var visible_wait:=0
	for tick in 4800:
		await physics_frame
		var p:Vector3=g.player.position;var v:Vector3=g.player.velocity
		distance+=prev.distance_to(p);prev=p;lo=lo.min(p);hi=hi.max(p)
		# A broad saucer replacement rerouted this real bailout and pulled the
		# camera into the next whisk for 15 frames. Protect both flight lines.
		if bailout and g.mode=="play" and not g.waiting_for_first_shot and not g.roll_secured:
			for joint:Node3D in [g.silhouette.head,g.silhouette.body]:
				if g.camera.is_position_behind(joint.global_position) or not root.get_visible_rect().has_point(g.camera.unproject_position(joint.global_position)):
					fail("Bailout cropped Shitter at %.3fs"%g.race_seconds);return
		if require_graze_probe:
			var joints:Array[Vector3]=[g.silhouette.head.global_position,g.silhouette.body.global_position]
			for n in joints.size():
				if saucer.global_position.distance_squared_to(joints[n])<81 and last_joints[n].distance_squared_to(joints[n])>.000001:
					checks+=1
					var hit:Dictionary=g.surface_hit(last_joints[n],joints[n],1)
					if not hit.is_empty() and hit.collider.get_parent()==saucer:
						fail("Early blue-saucer rejoin cut through Shitter's %s at %.3fs"%["head" if n==0 else "torso",g.race_seconds]);return
			last_joints=joints
		max_rev=maxf(max_rev,v.z)
		if traces and tick%15==0 and grips>=g.ENTRY.size()-1: print("path ",tick," #",grips," at ",p.snapped(Vector3.ONE*.1)," v=",v.snapped(Vector3.ONE*.1))
		if not capture.is_empty() and not frames.has(grips) and grips in [1,3,g.ENTRY.size(),g.ENTRY.size()+1,list.size()-3] and (g.attached and g.shot_time>.45 or not g.attached and air>12):
			frame(("cut_" if alt else "main_")+str(grips));frames[grips]=true
		if not capture.is_empty() and g.chef_grips>0 and p.x>113 and p.z > -179.0 and not frames.has("choice"):
			frame("chefs_choice");frames["choice"]=true
		if not capture.is_empty() and g.chef_grips>0 and p.x>129 and p.z > -180.0 and not frames.has("underside"):
			frame("maki_underside");frames["underside"]=true
		if g.roll_secured:
			for n in 165:
				await physics_frame
				if g.mode=="end":break
			var ok:bool=not miss and g.mode=="end" and g.menu.page=="Victory" and grips==list.size() and max_reach<38.81 and distance>300 and (hi.x-lo.x)>100
			print("%s %s%s: %d catches, %.2fs, %.1fm actual (%.1fm designed), width %.1f, altitude %.1f..%.1f, max return z %.1f, max rope %.1f, longest detached transfer %.2fs / %.1fm."%[key,"feature" if alt else "ordinary"," early" if early else "",grips,g.race_seconds,distance,g.route_length,hi.x-lo.x,lo.y,hi.y,max_rev,max_reach,max_air/60.0,longest])
			print("Chef cut/return/strikes/catches: ",g.hand_clearances," / ",g.outer_clearances," / ",g.kitchen_strikes," / ",g.chef_grips,":",g.safe_grips)
			ok=ok and g.tool_seen and g.hand_clearances==int(alt) and g.outer_clearances==int(not alt) and g.kitchen_strikes==0 and g.chef_grips==(2 if alt else 1 if bailout else 0) and g.safe_grips==(0 if alt else 2 if bailout else 3)
			if alt:ok=ok and g.crossing_lift>.1 and g.crossing_height<g.STATION.y+22.0*g.crossing_lift
			if bailout:ok=ok and g.crossing_lift<.1
			print("Lift fraction at crossing: %.2f (rider y %.1fm)"%[g.crossing_lift,g.crossing_height])
			if require_graze_probe and checks<2:fail("Early rejoin missed the blue-saucer sweep");return
			if not ok:fail("Integrity or Victory failed")
			else:await clean_quit(g)
			return
		if g.mode!="play":
			if (miss or strike) and g.mode=="crash":
				if strike and g.kitchen_strikes!=1:fail("Expected collision with the closed serving maki");return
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
				if g.mode=="play" and g.waiting_for_first_shot and not g.attached and p!=g.spawn_point and g.player.position==g.spawn_point and g.kitchen_strikes==0 and not g.tool_seen:print(key," real Wipeout -> retry at original stall");await clean_quit(g);return
			fail("stopped in %s after %s at %s v %s"%[g.mode,grips,p,v]);return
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
			# A deep final dip asks for more reel, not a longer rope or a changed catch volume.
			if j>=list.size()-2 and p.y<2.0:reel=89.0
			drag(Vector2(g.touch_start+steer,g.touch_height+reel))
			var offset:=4.9


			if early and j in [2,5,10]:offset-=1.5
			var released:bool=(flat(p)-flat(g.anchor)).dot(inc.lerp(out,.5).normalized())>=offset
			if grips==list.size():released=want_finish(g)
			if released or g.shot_time>4.2:
				if traces:print("release ",list[j][0]," at ",p," v ",v)
				touch(Vector2.ZERO,false);air=0;takeoff=p
		elif grips<list.size():
			air+=int(grips>0);max_air=maxi(air,max_air)
			if grips>0:longest=maxf(longest,p.distance_to(takeoff))
			if miss and grips>=g.ENTRY.size():continue

			var at:=pick(g,list[grips])
			if at.is_finite():
				if "--late" in args and (grips==g.ENTRY.size() or grips==g.ENTRY.size()+1):
					visible_wait+=1
					if visible_wait<7:continue
				visible_wait=0
				touch(at,true)
				if g.attached:
					max_reach=maxf(max_reach,g.length_now);grips+=1
					if traces:print("grab ",list[grips-1][0]," ",p, " rope ",g.length_now)
				else:touch(at,false)
	fail("timed out at "+str(prev)+ " after "+str(grips))
