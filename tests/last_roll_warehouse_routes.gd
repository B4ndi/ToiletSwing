extends SceneTree
## Native portrait replay: only the previous clear is seeded in a disposable
## career. Both route choices, including bailout and Retry, use screen touches.
const KEY := "last_roll_warehouse"
var traces := false
var capture := ""
var viewport_size := Vector2(390,844)
func _initialize():
	traces = "--trace" in OS.get_cmdline_user_args()
	capture = OS.get_environment("TS_WAREHOUSE_FRAMES")
	if not capture.is_empty() and DisplayServer.get_name() != "headless": RenderingServer.render_loop_enabled = false
	call_deferred("run")
func touch(p: Vector2,down: bool):
	var e := InputEventScreenTouch.new(); e.index=0; e.position=p; e.pressed=down
	root.push_input(e,true)
func drag(p: Vector2):
	var e := InputEventScreenDrag.new(); e.index=0; e.position=p
	root.push_input(e,true)
func click(p: Vector2):
	touch(p,true);touch(p,false)
func flat(v: Vector3) -> Vector3: return v * Vector3(1,0,1)
func frame(tag: String):
	if not capture.is_empty() and DisplayServer.get_name() != "headless":
		RenderingServer.force_draw(false)
		root.get_texture().get_image().save_png(capture.path_join(KEY+"_"+tag+".png"))
func visible_fixture(g,n: String,p: Vector3) -> bool:
	for d:Vector3 in [Vector3.ZERO,Vector3.RIGHT*2.3,Vector3.LEFT*2.3,Vector3.UP*.9,Vector3.DOWN*.9,Vector3(1.8,-.75,.35),Vector3(-1.8,.75,-.35)]:
		var w := p + d
		if not g.camera.is_position_in_frustum(w): continue
		if not root.get_visible_rect().grow(-9.).has_point(g.camera.unproject_position(w)): continue
		var eye: Vector3 = g.camera.position
		var h: Dictionary = g.surface_hit(eye,w+eye.direction_to(w)*3,1 | g.Art.L | g.START_STALL_LAYER)
		if not h.is_empty() and h.collider.get_parent().name == n:return true
	return false
func pick(g,name_: String,center: Vector3) -> Vector2:
	if g.player.position.distance_to(center) > 45.: return Vector2.INF
	for yy: float in [0.,-.85,.85,-1.85,1.85,2.65]:
		for xx: float in [0.,-2.4,2.4,-3.7,3.7,-5.,5.]:
			for zz: float in [0.,.85,-.85,1.55,-1.55]:
				var w := center + Vector3(xx,yy,zz)
				if not g.camera.is_position_in_frustum(w): continue
				var p: Vector2 = g.camera.unproject_position(w)
				if not root.get_visible_rect().grow(-6.).has_point(p) or g.restart_button.get_global_rect().grow(4.).has_point(p): continue
				var h: Dictionary = g.aim_hit(p)
				if g.reachable_hit(h) and h.collider.get_parent().name == name_ and g.player.position.distance_to(h.position) < 38.8:
					# Route offers must actually be visible, including geometry only
					# queried by bodies or camera protection, not just aim objects.
					var eye: Vector3 = g.camera.position
					var covered: Dictionary = g.surface_hit(eye,h.position-eye.direction_to(h.position)*.16,g.Art.L)
					if covered.is_empty():return p
	return Vector2.INF
func want_finish(g) -> bool:
	var p: Vector3 = g.player.position
	var v: Vector3 = g.player.velocity
	if g.shot_time < g.flight or v.dot(p.direction_to(g.goal)) <= 0.: return false
	if g.tension > 0.:
		var tangent := v.slide(p.direction_to(g.anchor))
		v += (tangent * .24 * smoothstep(2,8,tangent.length())).limit_length(5)
	for j in 36:
		v.y -= 14.5*.05;v=v.limit_length(31);p+=v*.05
		if p.y>g.goal.y-3.55 and p.distance_to(g.goal)<6.75:return true
	return false
func find_missed_tap(g) -> bool:
	for y: float in [.79,.31,.21,.67,.90]:
		for x: float in [.10,.86,.13,.91]:
			var at:=viewport_size * Vector2(x,y)
			if g.reachable_hit(g.aim_hit(at)): continue
			var near := false
			for ring in [1,2]:
				for spoke in 8:
					var p: Vector2 = at + Vector2.RIGHT.rotated(TAU*spoke/8.) * viewport_size.x * .025 * ring
					if root.get_visible_rect().has_point(p) and g.reachable_hit(g.aim_hit(p)):
						near = true
			if near:continue
			touch(at,true)
			var missed: bool = not g.attached
			touch(at,false)
			if missed:return true
			return false
	return false
func stop(g,success: bool):
	if DisplayServer.get_name()!="headless": RenderingServer.render_loop_enabled=true
	for snd: AudioStreamPlayer in g.find_children("*","AudioStreamPlayer",true,false):
		snd.stop();snd.stream=null
	g.wind.stop();g.wind.stream=null
	g.queue_free()
	for i in 12:
		if DisplayServer.get_name()!="headless":OS.delay_msec(16)
		await process_frame
	quit(0 if success else 1)
func fail(note: String):
	push_error(KEY+" "+note)
	quit(1)
func surface_at(g,a:Vector3,b:Vector3,mask:int,name_:String) -> bool:
	var h:Dictionary=g.surface_hit(a,b,mask)
	return not h.is_empty() and h.collider.get_parent().name==name_
func shape_hits(g,a:Vector3,motion:Vector3,name_:String) -> bool:
	var q:=PhysicsTestMotionParameters3D.new()
	q.from=Transform3D(Basis.IDENTITY,a);q.motion=motion;q.margin=.01
	var r:=PhysicsTestMotionResult3D.new()
	return PhysicsServer3D.body_test_motion(g.player.get_rid(),q,r) and r.get_collider().get_parent().name==name_
func rail_contacts(g) -> bool:
	var p:Vector3=g.trolley.position
	for x:float in [-2.48,2.48]:
		for z:float in [-1.58,1.58]:
			var rim:=p+Vector3(x,10.53,z)
			var hit:Dictionary=g.surface_hit(rim+Vector3.UP*.14,rim-Vector3.UP*.33,g.Art.L)
			if hit.is_empty() or hit.collider.get_parent().name!="ExpressCarrierRails" or absf(hit.position.y-rim.y)>.16:return false
	return true
func geometry(g) -> bool:
	# Sample through the exposed sides: closed coordinates are apart from the swing route.
	var points:Array[Vector3]=[Vector3(114,g.FLOOR,-43.),Vector3(101,g.Art.roof_at(101.),-109.),Vector3(g.Art.XMIN,28.,-165.),Vector3(g.Art.XMAX,31.,-239.),Vector3(85,39,g.Art.ZMAX),Vector3(-51,25,g.Art.ZMIN)]
	var inside:Array[Vector3]=[Vector3.UP,Vector3.DOWN,Vector3.RIGHT,Vector3.LEFT,Vector3.FORWARD,Vector3.BACK]
	for i in points.size():
		var n:=inside[i];var point:=points[i]
		var along:=n.cross(Vector3.BACK if absf(n.z)<.8 else Vector3.UP)*.13
		if not shape_hits(g,point+n*1.8-along,-n*4.3+along*2,"FreightHallShell"):
			print("Unsealed warehouse plane ",i," at ",point);return false
	for row:Array in g.ENTRY+g.OUTSIDE+[g.RECOVERY]+g.EXIT:
		var mesh:MeshInstance3D=g.find_child(row[0],true,false)
		if not mesh or not mesh.get_node("Grip").get_child(0).shape is ConcavePolygonShape3D:return false
		var p:Vector3=row[1];var eye:=p+Vector3.UP*3.5
		if not surface_at(g,eye-Vector3.RIGHT*1.62,eye+Vector3.RIGHT*1.62,g.Art.L,row[0]+"Pendant"):return false
		var ceiling:=Vector3(p.x,g.Art.roof_at(p.x)-.16,p.z)+Vector3.RIGHT*.83
		if not surface_at(g,ceiling-Vector3.UP*1.1,ceiling+Vector3.UP*.93,1,"FreightHallShell"):return false
	var at:=Vector3(136.,g.FLOOR+.85,4.)
	var shelf:Dictionary=g.surface_hit(at+Vector3.UP*.30,at-Vector3.UP*.30,g.Art.L)
	if shelf.is_empty() or shelf.collider.get_parent().name!="ReserveStorage0":return false
	var foot:Vector3=g.goal+Vector3(4.75,0,4.25);foot.y=g.FLOOR+1.45
	if not surface_at(g,foot-Vector3.RIGHT*1.2,foot+Vector3.RIGHT*1.2,g.Art.L,"ReserveShelfUprights"):return false
	return rail_contacts(g)
func run():
	var args:=OS.get_cmdline_user_args()
	var recovery:bool="--recovery" in args
	var feature:bool="--feature" in args or recovery or "--miss" in args
	var miss:bool="--miss" in args
	var early:bool="--early" in args;var late:bool="--late" in args
	root.size=Vector2i(375,667) if "--compact" in args else Vector2i(390,844);viewport_size=root.size
	if not preload("res://tests/course_prototype_fixture.gd").unlock_for_replay(self,KEY):quit(1);return
	remove_meta("launch_selected_level");change_scene_to_file("res://GiantBathroom.tscn");await scene_changed
	for n in 6:await process_frame
	var picker:=current_scene.menu.find_child(KEY+"CourseButton",true,false) as Button
	if not picker or picker.disabled:fail("No actual Levels entry");return
	current_scene.menu.scroller.ensure_control_visible(picker)
	for n in 5:await process_frame
	click(picker.get_global_rect().get_center())
	for n in 120:
		await process_frame
		if current_scene and current_scene.has_method("level_key") and current_scene.level_key()==KEY:break
	if not current_scene or not current_scene.has_method("level_key") or current_scene.level_key()!=KEY:fail("No course after real tap");return
	var g=current_scene
	for n in 900:
		await physics_frame
		if g.mode=="ready":break
	if g.mode!="ready":fail("No Play card");return
	click(g.button.get_global_rect().get_center())
	for n in 4:await physics_frame
	if g.mode!="play" or not g.waiting_for_first_shot or g.player.position.distance_to(g.spawn_point)>.03:fail("No stationary start");return
	if not geometry(g):fail("Unseated support, stock trolley, shelf or hall shell");return
	var branch:Array=g.OUTSIDE
	if feature:branch=[g.CART]
	if recovery:branch=[g.CART,g.RECOVERY,g.OUTSIDE[-1]]
	var route:Array=g.ENTRY+branch+g.EXIT
	var grips:=0;var air:=0;var max_gap:=0;var dist:=0.;var max_reach:=0.
	var loading_times:Array[float]=[];var picking_times:Array[float]=[]
	var min_y:=INF;var max_y:=-INF;var max_z_speed:=0.;var seam_pass:=0;var eye_blocks:=0;var lost:=0;var arm:=INF
	var last_time:=0.;var p0:Vector3=g.player.position;var h0:=Vector3.INF;var t0:=Vector3.INF
	var genuine_miss:=false;var seen:={}
	var both:=0;var rail_checked:=0
	for tick in 5200:
		await physics_frame
		var p:Vector3=g.player.position;var v:Vector3=g.player.velocity
		var torso:Vector3=g.silhouette.body.global_position;var head:Vector3=g.silhouette.head.global_position
		var moving:bool=g.mode=="play" and not g.roll_secured and p0.distance_to(p)>.009
		if moving:
			min_y=minf(p.y,min_y);max_y=maxf(p.y,max_y);max_z_speed=maxf(max_z_speed,v.z)
			for pair:Array in [[p0,p],[h0,head],[t0,torso]]:
				if not (pair[0] as Vector3).is_finite() or pair[0].distance_squared_to(pair[1])>9.:continue
				var hit:Dictionary=g.surface_hit(pair[0],pair[1],1|g.Art.L|g.START_STALL_LAYER)
				if not hit.is_empty():
					seam_pass+=1
					if traces:print("cross ",hit.collider.get_parent().name," t=",g.race_seconds)
			var eye:Vector3=g.camera.global_position;arm=minf(arm,eye.distance_to(torso))
			var obj:Dictionary=g.surface_hit(eye,torso,1|g.Art.L|g.START_STALL_LAYER)
			if not obj.is_empty() and obj.position.distance_to(torso)>.76 and obj.collider.get_parent().is_visible_in_tree():
				eye_blocks+=1
				if traces and eye_blocks<8:print("eye ",obj.collider.get_parent().name," t=",g.race_seconds)
			if tick>24 and not g.camera.is_position_in_frustum(head) and not g.camera.is_position_in_frustum(torso):lost+=1
			dist+=p.distance_to(p0)
		p0=p;h0=head;t0=torso
		if grips==g.ENTRY.size() and g.trolley_catches==0 and visible_fixture(g,g.OUTSIDE[0][0],g.OUTSIDE[0][1]) and visible_fixture(g,g.CART[0],g.trolley.position):
			both+=1
			if both==10:frame("express_or_outer")
		if feature and g.trolley_distance>.03 and g.trolley_distance<.98 and tick%10==0:
			if not rail_contacts(g):fail("Moving stock trolley lost rail contact");return
			rail_checked+=1
		if g.attached and g.shot_time>.32 and not seen.has(grips):
			seen[grips]=true
			if grips in [2,5,8,9,10,13,16,20,23]:frame("leg_%02d"%grips)
		if g.roll_secured:
			for n in 190:
				await physics_frame
				if g.mode=="end":break
			var pass_:bool=not miss and g.mode=="end" and g.menu.page=="Victory" and grips==route.size() and max_reach<39.01
			pass_=pass_ and seam_pass==0 and eye_blocks==0 and lost==0 and g.trolley_catches==int(feature) and (genuine_miss or not recovery)
			pass_=pass_ and both>=22 and max_y-min_y>29. and max_z_speed>16. and dist>675. and arm>=3.2
			if feature:
				pass_=pass_ and rail_checked>=6 and g.travel_on_rope>=(1.4 if recovery else 23.) and (not recovery or g.travel_on_rope<7.)
			else:pass_=pass_ and not g.express_started and is_zero_approx(g.trolley_distance)
			print("WAREHOUSE ",args," ",root.size," Victory ",snapped(g.race_seconds,.01),"s ",grips," catches ",snapped(dist,.1),"m / ",snapped(g.route_length,.1),"m. Loading/shelf intervals ",loading_times," / ",picking_times,". Alt ",snapped(min_y,.1),"..",snapped(max_y,.1)," reverse z ",snapped(max_z_speed,.1)," rope ",snapped(max_reach,.01),"m; both choices ",both," ticks; trolley ride ",snapped(g.travel_on_rope,.1),"m; contacts/eye/lost ",seam_pass,"/",eye_blocks,"/",lost," camera min ",snapped(arm,.01)," ok ",pass_)
			frame("victory");await stop(g,pass_);return
		if g.mode!="play":
			if traces:print("halt ",g.mode," after ",grips," ",p," ",v)
			if miss and g.mode=="crash" and g.trolley_catches==1:
				for n in 240:
					await physics_frame
					if g.mode=="end":break
				var retry:Button
				for b:Button in g.menu.find_children("*","Button",true,false):
					if b.text=="Try again":retry=b
				if not retry or g.menu.page!="Wipeout":fail("No real Wipeout");return
				g.menu.scroller.ensure_control_visible(retry)
				for n in 5:await process_frame
				click(retry.get_global_rect().get_center())
				for n in 5:await physics_frame
				var ok:bool=g.mode=="play" and g.waiting_for_first_shot and not g.attached and g.trolley_catches==0 and not g.express_started and g.trolley.position.distance_to(g.CART[1])<.01
				print("WAREHOUSE ",args," missed trolley discharge → Wipeout → Retry ",ok)
				await stop(g,ok);return
			fail("Stopped after %d catches at %s, %s"%[grips,p,g.mode]);return
		if g.attached:
			var j:=grips-1
			var a:=flat(g.trolley.position if g.moving_anchor==g.trolley else route[j][1]);var n:=flat(route[grips][1] if grips<route.size() else g.goal)
			var b:=flat(route[j-1][1] if j else g.spawn_point)
			var inc:=b.direction_to(a);var out:=a.direction_to(n)
			var along:float=(flat(p)-a).dot(inc)
			var want:=flat(p).direction_to(a+out*maxf(4.,along+14.))
			if grips==route.size():want=flat(p).direction_to(n)
			var steering:=clampf((want*maxf(12.,flat(v).length())-flat(v)).dot(g.steering_right())*6.,-80.,80.)
			drag(Vector2(g.touch_start+steering,g.touch_height+(62. if j==0 else 66.)))
			var lead:=4.3 if j<g.ENTRY.size() else 3.6
			if early and j in [3,8,16]:lead-=1.15
			var release_:bool=(flat(p)-flat(g.anchor)).dot(inc.lerp(out,.5).normalized())>=lead
			if g.moving_anchor==g.trolley:
				if recovery:release_=g.shot_time>.30
				else:release_=release_ and g.trolley_distance>.80
			if grips==route.size():release_=want_finish(g)
			if release_ or g.shot_time>4.1:
				if traces:print("rel ",route[j][0]," ",p," v ",v," t ",g.race_seconds)
				touch(Vector2.ZERO,false);air=0
		elif grips<route.size():
			air+=1;max_gap=maxi(air,max_gap)
			if miss and grips>=g.ENTRY.size()+1:continue
			if recovery and grips==g.ENTRY.size()+1 and not genuine_miss:
				genuine_miss=find_missed_tap(g)
				if not genuine_miss:fail("Missing genuine off-target press");return
				continue
			if late and grips in [3,8,13] and air<8:continue
			var row:Array=route[grips]
			var mid:Vector3=g.trolley.position if row[0]==g.CART[0] else row[1]
			var pt:=pick(g,row[0],mid)
			if not pt.is_finite():
				if traces and air%25==0:print("seek ",row[0]," ",p," ",mid," d ",p.distance_to(mid))
				continue
			touch(pt,true)
			if g.attached:
				var at:float=g.race_seconds
				if grips>0 and grips<g.ENTRY.size():loading_times.append(snapped(at-last_time,.01))
				if grips>g.ENTRY.size()+branch.size():picking_times.append(snapped(at-last_time,.01))
				last_time=at;grips+=1;max_reach=maxf(max_reach,g.length_now)
				if traces:print("grab ",row[0]," ",p," → ",g.anchor," t ",at)
			else:touch(pt,false)
	fail("Exceeded gameplay time")
