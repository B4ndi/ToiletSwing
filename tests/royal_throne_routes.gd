extends "res://tests/bakery_routes.gd"
## Full route, stage lamps, exact visible solids and earned save; only the
## previous clear is seeded. No teleport, forced velocity, or snapped finish.
const LEVEL:="royal_throne"

func _initialize():
	var a:=OS.get_cmdline_user_args()
	trace="--trace" in a;compact="--compact" in a
	capture=OS.get_environment("TS_THRONE_FRAMES")
	if not capture.is_empty() and DisplayServer.get_name()!="headless": RenderingServer.render_loop_enabled=false
	call_deferred("run")

func screenshot_(tag:String):
	if capture.is_empty() or DisplayServer.get_name()=="headless":return
	RenderingServer.force_draw(false)
	root.get_texture().get_image().save_png(capture.path_join("throne_"+tag+".png"))

func launch_throne():
	root.size=Vector2i(375,667) if compact else Vector2i(390,844)
	if not Fixture.unlock_for_replay(self,LEVEL):return null
	remove_meta("launch_selected_level")
	change_scene_to_file("res://GiantBathroom.tscn");await scene_changed
	for j in 6:await process_frame
	var b:=current_scene.menu.find_child(LEVEL+"CourseButton",true,false) as Button
	if not b or b.disabled:return null
	current_scene.menu.scroller.ensure_control_visible(b)
	for j in 6:await process_frame
	if not current_scene.menu.scroller.get_global_rect().has_point(b.get_global_rect().get_center()):return null
	tap(b)
	for j in 72:
		await process_frame
		if current_scene and current_scene.level_key()==LEVEL:break
	if not current_scene or current_scene.level_key()!=LEVEL:return null
	var g=current_scene
	for j in 680:
		await physics_frame
		if g.mode=="ready":break
	if g.mode!="ready":return null
	tap(g.button)
	for j in 5:await physics_frame
	return g if g.mode=="play" and g.waiting_for_first_shot and g.player.position.is_equal_approx(g.spawn_point) else null

func swept(g,a:Vector3,b:Vector3,expected:String)->bool:
	var q:=PhysicsTestMotionParameters3D.new();q.from=g.player.global_transform;q.from.origin=a;q.motion=b-a;q.margin=.001
	var t:=PhysicsTestMotionResult3D.new()
	if not PhysicsServer3D.body_test_motion(g.player.get_rid(),q,t):return false
	var obj:=t.get_collider() as Node3D
	if not obj:return false
	return obj.get_parent().name==expected and t.get_collision_safe_fraction()>0. and t.get_collision_safe_fraction()<1.

func geo(g)->bool:
	for row:Array in g.STALL+g.NAVE+g.INSIDE+g.GALLERY+g.HOME:
		var fixture:=g.get_node_or_null(NodePath(row[0])) as MeshInstance3D
		var mount:=g.get_node_or_null(NodePath(row[0]+"Mount")) as MeshInstance3D
		if not fixture or not mount:return false
		if not fixture.get_node("Solid").is_in_group("fixture") or not mount.get_node("Solid").get_child(0).shape is ConcavePolygonShape3D:return false
		var center:Vector3=row[1]
		var sample:=Vector3(center.x,47.,center.z)
		if row[2]=="rail":sample.z-=.91
		if not swept(g,sample+Vector3(0,.1,2.),sample+Vector3(.06,-.08,-2.),row[0]+"Mount"):return false
	for dir:Vector3 in [Vector3.UP,Vector3.DOWN,Vector3.LEFT,Vector3.RIGHT,Vector3.FORWARD,Vector3.BACK]:
		var c:=Vector3(39,17,-121)
		if g.surface_hit(c,c+dir*650,1).is_empty():return false
	for t:Array in [[Vector3(45,3,-122),Vector3(52,-24,-131),"RoyalVaultEnvelope"],[Vector3(150,40,-132),Vector3(150,72,-133),"RoyalVaultEnvelope"],[Vector3(-44,9,-150),Vector3(-88,13,-151),"RoyalVaultEnvelope"],[Vector3(72,34,-193),Vector3(73,22,-180),"CrownedCisternAndSeat"],[Vector3(79,10,-164),Vector3(84,-2,-165),"CrownedCisternAndSeat"]]:
		if not swept(g,t[0],t[1],t[2]):
			print("Missing oblique stop ",t);return false
	return true

func run():
	var a:=OS.get_cmdline_user_args();var feature:bool="--feature" in a or "--bail" in a or "--miss" in a;var early:bool="--early" in a;var delayed:bool="--late" in a;var missed:bool="--miss" in a;var bail:bool="--bail" in a
	var g=await launch_throne()
	if not g:push_error("Cannot enter finale from actual courses menu");quit(1);return
	if not geo(g):push_error("Royal solid and mount tests failed");quit(1);return
	var rows:Array=g.STALL+g.NAVE+([g.INSIDE[0],g.INSIDE[2]] if feature and not bail else (g.INSIDE if feature else g.GALLERY))+g.HOME
	var i:=0;var air:=0;var max_air:=0;var max_rope:=0.;var travel:=0.;var prev:Vector3=g.player.position;var prev_j:={};var hit:={};var obstruct:=0;var frame_out:=0;var chapter:=0;var genuine:=false
	var stamps:Array[float]=[];var before:float=g.pearls;var snapshots:={};var fork_frames:=0
	var turn_min:=0.;var turn_max:=0.;var crest:=0.;var release_start:=Vector3.INF;var release_frame:=0
	for step in 4200:
		await physics_frame
		var p:Vector3=g.player.position;var v:Vector3=g.player.velocity
		travel+=prev.distance_to(p);crest=maxf(crest,p.y)
		if g.mode=="play" and not g.roll_secured:
			var eye:Dictionary=g.surface_hit(g.camera.global_position,p+Vector3.UP*.60,1)
			if not eye.is_empty() and eye.position.distance_to(p+Vector3.UP*.6)>.85:obstruct+=1
			var joints:Dictionary={"rider":p,"head":g.silhouette.head.global_position,"torso":g.silhouette.body.global_position}
			for joint:String in joints:
				var here:Vector3=joints[joint]
				if prev_j.has(joint) and here.distance_squared_to(prev_j[joint])>.000001:
					var cross_:Dictionary=g.surface_hit(prev_j[joint],here,1)
					if not cross_.is_empty():hit[joint+"/"+str(cross_.collider.get_parent().name)]=true
				if joint!="rider" and (g.camera.is_position_behind(here) or not root.get_visible_rect().has_point(g.camera.unproject_position(here))):
					frame_out+=1
					if trace:print("FRAME ",step," idx ",i," joint ",joint," px ",g.camera.unproject_position(here)," rider ",p)
			prev_j=joints
			turn_min=minf(turn_min,v.z);turn_max=maxf(turn_max,v.z)
			if i in [g.STALL.size()+g.NAVE.size()-1,g.STALL.size()+g.NAVE.size()] and visible_target(g,g.INSIDE[0]) and visible_target(g,g.GALLERY[0]):fork_frames+=1
			if g.attached and g.shot_time>.27 and i in [2,7,10,13,rows.size()-2,rows.size()-1,rows.size()] and not snapshots.has(i):
				snapshots[i]=true;screenshot_("%02d"%i)
			chapter|=1<<g.lit
		prev=p
		if g.roll_secured:
			var final_glide:float=release_start.distance_to(p) if release_start.is_finite() else 0.
			var final_dt:float=(step-release_frame)/60.
			screenshot_("coronation")
			for t in 220:
				await physics_frame
				if g.mode=="end":break
			if g.menu.page=="Victory":screenshot_("victory")
			var next_button:=false
			for b:Button in g.menu.find_children("*","Button",true,false):
				if b.text.begins_with("Next:"):next_button=true
			var save:=ConfigFile.new()
			var persist:bool=save.load("user://career.cfg")==OK and save.get_value(LEVEL,"best_ms",0)==g.best_ms and save.get_value("player","pearls",0)==int(before)+1
			var win:bool=g.mode=="end" and g.menu.page=="Victory" and g.first_bonus and g.reward_saved and g.crowned and g.lit==3 and chapter==7 and i==rows.size() and not missed and not next_button and persist and g.pearls==int(before)+1 and g.bell_rung==feature and (not bail or genuine) and (not feature or bail or max_air>=21) and final_glide>9.0 and fork_frames>=12 and max_rope<=39.51 and turn_max>14 and turn_min< -19 and hit.is_empty() and obstruct==0 and frame_out==0
			print("Royal Throne ",a," ",root.size," Victory ",snapped(g.race_seconds,.01),"s ",i," grips; ridden/design ",snapped(travel,.1),"/",snapped(g.route_length,.1),"m; longest midcourse flight ",snapped(max_air/60.,.01),"s; final glide ",snapped(final_glide,.1),"m / ",snapped(final_dt,.01),"s; crest ",snapped(crest,.1),"; signed z range ",snapped(turn_min,.1),"/",snapped(turn_max,.1),"; grip times ",stamps,"; both choice silhouettes ",fork_frames," frames; chapter mask ",chapter," lit ",g.lit," bell ",g.bell_rung,"; first-clear Pearl ",before,"→",g.pearls," persisted ",persist," false next ",next_button,"; max rope ",snapped(max_rope,.01)," rider/skull/torso crossings ",hit," eye blocked/offscreen ",obstruct,"/",frame_out," checks ",win)
			if not win:push_error("Finale assertions failed")
			await close(g,win);return
		if g.mode!="play":
			if missed and g.mode=="crash":
				var lit_before:bool=g.lit>=1 and g.bell_rung and not g.crowned
				for j in 260:
					await physics_frame
					if g.mode=="end":break
				var retry:Button
				for b:Button in g.menu.find_children("*","Button",true,false):
					if b.text=="Try again":retry=b
				var ok:bool=retry!=null and g.menu.page=="Wipeout"
				if ok:
					g.menu.scroller.ensure_control_visible(retry)
					for j in 4:await process_frame
					tap(retry)
					for j in 5:await physics_frame
					ok=g.mode=="play" and g.waiting_for_first_shot and g.player.position.is_equal_approx(g.spawn_point) and not g.attached and not g.crowned and g.lit==0 and not g.bell_rung and g.pearls==int(before) and lit_before
				print("Royal Throne ",a," ",root.size," genuine missed flight → Wipeout → Retry, no Pearl, reset cues ",ok)
				await close(g,ok);return
			break
		if g.attached:
			var j:=i-1;var here:=flat(rows[j][1]);var older:=flat(rows[j-1][1] if j else g.spawn_point);var next:=flat(rows[i][1] if i<rows.size() else g.goal);var inc:=older.direction_to(here);var out:=here.direction_to(next)
			var front:float=(flat(p)-here).dot(inc);var desire:=flat(p).direction_to(here+out*maxf(4.,front+14.))
			var steer:=clampf((desire*maxf(12.,flat(v).length())-flat(v)).dot(g.steering_right())*6.,-78.,78.)
			drag(Vector2(g.touch_start+steer,g.touch_height+(57. if j==0 else 64.)))
			var threshold:=5.2-(1.3 if early and j in [2,9,13] else 0.)
			var release_:bool=(flat(p)-flat(g.anchor)).dot(inc.lerp(out,.5).normalized())>=threshold
			if i==rows.size():release_=good_drop(g)
			if release_ or g.shot_time>4.05:
				if trace:print(step," release ",rows[j][0]," ",p," velocity ",v)
				if i==rows.size():release_start=p;release_frame=step
				touch(Vector2.ZERO,false);air=0
		elif i<rows.size():
			air+=1
			if missed and i==g.STALL.size()+g.NAVE.size()+1:continue
			if delayed and i in [2,8,12] and air<9:continue
			if bail and i==g.STALL.size()+g.NAVE.size()+1 and not genuine:
				var corner:=Vector2(9,18)
				if g.reachable_hit(g.aim_hit(corner)):corner=Vector2(root.size.x-10,16)
				if not g.reachable_hit(g.aim_hit(corner)):
					touch(corner,true);genuine=not g.attached;touch(corner,false);continue
			var at:=pick(g,rows[i])
			if not at.is_finite():
				if trace and air%20==0:print(step," seeking ",rows[i][0]," ",p," ",v," distance ",p.distance_to(rows[i][1]))
				continue
			touch(at,true)
			if g.attached:
				if trace:print(step," catch ",rows[i][0]," ",p," anchor ",g.anchor)
				if i>0:max_air=maxi(max_air,air)
				stamps.append(snapped(g.race_seconds,.01));max_rope=maxf(max_rope,g.length_now);i+=1
			else:touch(Vector2.ZERO,false)
	push_error("Finale stopped at "+str(i)+"/"+str(rows.size())+" "+str(g.mode)+" at "+str(g.player.position)+" v "+str(g.player.velocity)+" crossings "+str(hit));await close(g,false)
