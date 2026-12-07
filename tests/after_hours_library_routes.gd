extends SceneTree
## The only seeded state is a disposable prior-course clear. These are real camera
## rays and single-finger screen events, not teleports or a movement spline.
var key := "after_hours_library"
var capture := ""
var traces := false
func _initialize():
	var a:=OS.get_cmdline_user_args()
	traces=("--trace" in a)
	capture=OS.get_environment("TS_LIBRARY_FRAMES")
	if DisplayServer.get_name()!="headless": RenderingServer.render_loop_enabled=false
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
	# Project actual fixture faces; aim rays must touch the visible physical mesh.
	if g.player.position.distance_to(center)>47.:return Vector2.INF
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
	if DisplayServer.get_name()!="headless": RenderingServer.render_loop_enabled=true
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
	root.size=Vector2i(375,667) if "--compact" in args else Vector2i(390,844)
	change_scene_to_file("res://GiantBathroom.tscn");await scene_changed
	for t in 6:await process_frame
	var b:=current_scene.menu.find_child(key+"CourseButton",true,false) as Button
	if b==null or b.disabled:fail("Missing real course entry");return
	current_scene.menu.scroller.ensure_control_visible(b)
	for t in 4:await process_frame
	click(b.get_global_rect().get_center())
	for t in 120:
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
	for n:String in ["ThreeReadingGalleries","BookReturnCasing","SortJawL","SortJawR","RoofReturnDesk"]:
		if not g.has_node(NodePath(n)):fail("Missing physical setting "+n);return
	for row:Array in g.ENTRY+g.OUTER+g.SORTER+[g.BYPASS]+g.ARCHIVE:
		var node=g.get_node(NodePath(String(row[0])))
		if not node.get_node("GripSurface").get_child(0).shape is ConcavePolygonShape3D:fail("Catch not physical: "+String(row[0]));return
	for d:Vector3 in [Vector3.UP,Vector3.DOWN,Vector3.LEFT,Vector3.RIGHT,Vector3.BACK,Vector3.FORWARD]:
		var at:=Vector3(15,5,-46)
		if g.surface_hit(at,at+d*450,1).is_empty():fail("Open world shell "+str(d));return
	var slit:=func()->Dictionary:return g.surface_hit(g.SLOT+Vector3.RIGHT*3.+Vector3.BACK*1.6,g.SLOT+Vector3.LEFT*3.+Vector3.BACK*1.6,1)
	if slit.call().is_empty() or not (slit.call().collider.get_parent() in g.jaws):fail("Shut sorter not solid");return
	var branch:Array=g.SORTER if alt else g.OUTER
	if fallback:branch=[g.SORTER[0],g.BYPASS,g.OUTER[1],g.OUTER[2],g.OUTER[3]]
	var route:Array=g.ENTRY.duplicate()+branch+g.ARCHIVE
	var grips:=0;var reach:=0.;var max_p:=0.;var min_p:=Vector3.ZERO;var max_vec:=Vector3.ZERO
	var dist:=0.;var return_v:=0.;var visible_pair:=0;var prev:Vector3=g.player.position
	var shots:={};var open:=false;var blocked:=0;var retries:=0;var wait:=0;var witness:=Vector3.INF
	for tick in 4400:
		await physics_frame
		var p:Vector3=g.player.position;var v:Vector3=g.player.velocity
		dist+=p.distance_to(prev);max_p=maxf(max_p,p.y);min_p=min_p.min(p);max_vec=max_vec.max(p);return_v=maxf(return_v,v.z)
		if prev.x>g.SLOT.x and p.x<=g.SLOT.x and p.y>25.:witness=prev.lerp(p,inverse_lerp(prev.x,p.x,g.SLOT.x))
		prev=p
		if g.slot_fraction>.96 and not open:open=slit.call().is_empty()
		if not g.roll_secured and g.mode=="play" and g.player.position.y>2.:
			var eye:Vector3=g.camera.global_position;var body:Vector3=p+Vector3.UP*.62
			var wall:Dictionary=g.surface_hit(eye,body,1)
			if not wall.is_empty() and wall.position.distance_to(body)>1.0:
				blocked+=1
				if traces and blocked%15==1:print("occluded by ",wall.collider.get_parent().name," at ",p)
		if grips>=g.ENTRY.size()-1 and grips<=g.ENTRY.size():
			if visible_fixture(g,g.OUTER[0][0],g.OUTER[0][1]) and visible_fixture(g,g.SORTER[0][0],g.SORTER[0][1]):
				visible_pair+=1
				if visible_pair==8:frame("choice")
		if g.attached and g.shot_time>.40 and grips in [2,4,8,10,11,12,13,14,route.size()-3] and not shots.has(grips):
			frame(("cut_" if alt else "rim_")+str(grips));shots[grips]=true
		if g.roll_secured:
			for t in 180:
				await physics_frame
				if g.mode=="end":break
			var ok:bool=g.mode=="end" and g.menu.page=="Victory" and not miss and grips==route.size() and reach<=38.81 and max_p>55 and return_v>10. and dist>470 and max_vec.x-min_p.x>135 and visible_pair>=4 and blocked==0
			if fallback:ok=ok and g.indexed and not g.stamped and open
			elif alt:ok=ok and g.indexed and g.stamped and open and g.gallery_visits==0
			else:ok=ok and not g.indexed and not g.stamped and g.gallery_visits==1 and not open
			print("After-Hours Library ",args,": Victory ",snapped(g.race_seconds,.01),"s ",grips," grips, traveled ",snapped(dist,.1),"m/",snapped(g.route_length,.1),"m route, crest ",snapped(max_p,.1),"m, width ",snapped(max_vec.x-min_p.x,.1),"m, max reach ",snapped(reach,.01),"m; open/stamped/gallery ",g.indexed,"/",g.stamped,"/",g.gallery_visits,"; gate crossing ",witness,"; fork both visible ",snapped(visible_pair/60.,.01),"s; eye blockers ",blocked,". Pass ",ok)
			if not ok:fail("Route, actual objective, or physical slot integrity");return
			await clean_quit(g);return
		if g.mode!="play":
			if miss and g.mode=="crash":
				var had:bool=g.indexed
				for t in 230:
					await physics_frame
					if g.mode=="end":break
				var retry:Button
				for b2:Button in g.menu.find_children("*","Button",true,false):
					if b2.text=="Try again":retry=b2
				if retry and g.mode=="end" and g.menu.page=="Wipeout":
					g.menu.scroller.ensure_control_visible(retry)
					for t in 4:await process_frame
					click(retry.get_global_rect().get_center())
					for t in 6:await physics_frame
					if g.mode=="play" and g.player.position.is_equal_approx(g.spawn_point) and g.waiting_for_first_shot and not g.indexed and not g.stamped and is_zero_approx(g.slot_fraction) and not slit.call().is_empty() and had==(alt or fallback):
						print("After-Hours Library ",args,": actual Wipeout → Retry, jaws reclosed, prior indexed ",had);await clean_quit(g);return
			fail("stopped in %s after %d catches at %s v%s"%( [g.mode,grips,p,v] ));return
		if g.attached:
			var j:=grips-1
			var anchor:=flat(route[j][1]);var target:=flat(route[grips][1] if grips<route.size() else g.goal)
			var before:=flat(route[j-1][1] if j>0 else g.spawn_point)
			var inc:=before.direction_to(anchor);var out:=anchor.direction_to(target)
			var ahead:float=(flat(p)-anchor).dot(inc)
			var desired:=flat(p).direction_to(anchor+out*maxf(4.,ahead+15.))
			var steer:=clampf((desired*maxf(12.,flat(v).length())-flat(v)).dot(g.steering_right())*6.,-80,80)
			drag(Vector2(g.touch_start+steer,g.touch_height+(66 if j>0 else 60)))
			var offset:=5.0-(1.4 if early and j in [2,7,14] else 0.)
			var release_:bool=(flat(p)-flat(g.anchor)).dot(inc.lerp(out,.5).normalized())>=offset
			if grips==route.size():release_=want_finish(g)
			if release_ or g.shot_time>4.2:
				if traces:print("release ",route[j][0]," ",p," v",v)
				touch(Vector2.ZERO,false);wait=0
		elif grips<route.size():
			wait+=1
			if miss and grips>=g.ENTRY.size()+2:continue
			if "--late" in args and grips in [4,11,15] and wait<8:continue
			var at:=pick(g,route[grips])
			if not at.is_finite():
				if traces and wait%20==0:print("looking ",route[grips][0]," ",p," d ",p.distance_to(route[grips][1])," camera ",g.camera.is_position_in_frustum(route[grips][1]))
				continue
			touch(at,true)
			if g.attached:
				if traces:print("catch ",route[grips][0]," ",p," → ",g.anchor)
				reach=maxf(reach,g.length_now);grips+=1
			else:touch(at,false);retries+=1
	fail("timed out after "+str(grips))
