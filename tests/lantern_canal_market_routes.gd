extends SceneTree
## The only seeded state is a disposable prior-course clear. These are real camera
## rays and single-finger screen events, not teleports or a movement spline.
var key := "lantern_canal_market"
var capture := ""
var traces := false
func _initialize():
	var a:=OS.get_cmdline_user_args()
	traces=("--trace" in a)
	capture=OS.get_environment("TS_CANAL_FRAMES")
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
		if p.y>g.goal.y-3.55 and p.distance_to(g.goal)<6.75: return true
	return false
func clean_quit(g):
	if DisplayServer.get_name()!="headless": RenderingServer.render_loop_enabled=true
	for snd:AudioStreamPlayer in g.find_children("*","AudioStreamPlayer",true,false):
		snd.stop();snd.stream=null
	g.wind.stop();g.wind.stream=null
	g.queue_free()
	for i in 12:
		if DisplayServer.get_name()!="headless":OS.delay_msec(16)
		await process_frame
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
	for n:String in ["WindingStoneQuays","LanternCanalWater","AwningMarketAndLampDavits","SwingBridgeTurntable","DuskSkyAndOldTown","LastFerryLanding"]:
		if not g.has_node(NodePath(n)):fail("Missing physical setting: "+n);return
	for row:Array in g.ENTRY+g.DRAW+g.TOWPATH+[g.RECOVERY]+g.EXIT+[g.MOORING]:
		var n=g.find_child(row[0],true,false)
		if n==null or not n.get_node("Grip").get_child(0).shape is ConcavePolygonShape3D:fail("Nonphysical catch "+row[0]);return
	for zz:float in [-46.,-94.,-159.,-250.,-310.,-379.]:
		var edges:=Vector2(g.Art.shores(zz));var w0:=Vector3(lerpf(edges.x,edges.y,.58),g.WATER_Y,zz)
		var bottom:Dictionary=g.surface_hit(w0+Vector3(1.4,3.6,1.7),w0-Vector3(1.4,3.6,1.7),g.WATER_LAYER)
		if bottom.is_empty() or not bottom.collider.is_in_group("water") or absf(bottom.position.y-g.WATER_Y)>.14:fail("Liquid hole near "+str(w0));return
		for side:float in [-1.,1.]:
			var corner:=Vector3(edges.x if side<0 else edges.y,g.WATER_Y+2.2,zz)
			var bang:Dictionary=g.surface_hit(corner-Vector3.RIGHT*side*2.-Vector3.BACK*.9,corner+Vector3.RIGHT*side*2.+Vector3.BACK*.9,g.Art.L)
			if bang.is_empty() or bang.collider.get_parent().name!="WindingStoneQuays":fail("Diagonal leak in visible quay "+str(corner));return
	var branch:Array=g.DRAW if alt else g.TOWPATH
	if fallback:branch=[g.DRAW[0],g.RECOVERY]+g.TOWPATH.slice(2)
	var route:Array=g.ENTRY.duplicate()+branch+g.EXIT
	if fallback:route.append(g.MOORING)
	var initial:Vector3=g.bow_position()
	# Vertical rays find the actual physical deck, not an overlapping phantom
	# in the cut. A true liquid under the aligned deck must exist beforehand.
	var over:Vector3=g.PIER+Vector3(17,1.6,.26)
	var deck_cast:=func()->Dictionary:return g.surface_hit(over,over-Vector3.UP*11.,g.Art.L|g.WATER_LAYER)
	var first:Dictionary=deck_cast.call()
	if first.is_empty() or not first.collider.is_in_group("water") or absf(first.position.y-g.WATER_Y)>.14:fail("Open canal expected before bridge");return
	var grips:=0;var reach:=0.;var dist:=0.;var prev:Vector3=g.player.position;var eye_block:=0;var body_cross:=0;var pair:=0
	var prior_head:=Vector3.INF;var prior_torso:=Vector3.INF;var art_cross:=0
	var min_arm:=INF;var lost_player:=0;var first_lost:=-1.
	var maxx:=0.;var maxy:=0.;var rev_z:=0.;var open:=false;var genuine_miss:=false;var wait:=0;var shots:={};var retries:=0
	var miss_after:int=4 if not alt else g.ENTRY.size()+2
	for tick in 4200:
		await physics_frame
		var p:Vector3=g.player.position;var v:Vector3=g.player.velocity;var mask:int=(1|g.Art.L|g.WATER_LAYER)
		if g.mode=="play" and not g.roll_secured and prev.distance_to(p)>.01:
			var head:Vector3=g.silhouette.head.global_position;var mid:Vector3=g.silhouette.body.global_position
			for ray:Array in [[prior_head,head],[prior_torso,mid]]:
				if not (ray[0] as Vector3).is_finite() or (ray[0] as Vector3).distance_squared_to(ray[1])>10.:continue
				var contact:Dictionary=g.surface_hit(ray[0],ray[1],mask)
				if not contact.is_empty():
					art_cross+=1
					if traces:print("Shitter joint near ",contact.collider.get_parent().name," at ",contact.position," t=",g.race_seconds)
			prior_head=head;prior_torso=mid
			var hit:Dictionary=g.surface_hit(prev,p,mask)
			if not hit.is_empty() and hit.position.distance_to(p)>.12:body_cross+=1
			var torso:=p+Vector3.UP*.65
			if tick>24:
				var arm:float=g.camera.global_position.distance_to(torso)
				min_arm=minf(min_arm,arm)
				var eye_to_actor:bool=g.camera.is_position_in_frustum(torso) or g.camera.is_position_in_frustum(p+Vector3.UP*1.22)
				if not eye_to_actor and arm<2.1:
					lost_player+=1
					if first_lost<0:first_lost=g.race_seconds
					if traces and lost_player==1:print("lost actor ",g.race_seconds," arm ",arm," pos ",p)

			var h:Dictionary=g.surface_hit(g.camera.global_position,torso,mask)
			if not h.is_empty() and h.position.distance_to(torso)>1.08:
				eye_block+=1
				if traces and eye_block%7==1:print("eye ",h.collider.get_parent().name," at ",p)
		dist+=prev.distance_to(p);prev=p;maxx=maxf(maxx,p.x);maxy=maxf(maxy,p.y);rev_z=maxf(rev_z,v.z)
		if g.fraction>=.998 and not open:
			var probe:Dictionary=deck_cast.call()
			open=not probe.is_empty() and probe.collider.get_parent().name=="RivetedBridge"
		if grips in [g.ENTRY.size()-1,g.ENTRY.size()]:
			if visible_fixture(g,g.DRAW[0][0],g.DRAW[0][1]) and visible_fixture(g,g.TOWPATH[0][0],g.TOWPATH[0][1]):
				pair+=1
				if pair==9:frame("approach")
		if g.attached and g.shot_time>.35 and grips in [2,5,7,9,10,11,12,13,16,route.size()-4] and not shots.has(grips):
			shots[grips]=true;frame(("turn_" if alt else "towpath_")+str(grips))
		if g.roll_secured:
			for t in 190:
				await physics_frame
				if g.mode=="end":break
			var ok:bool=not miss and grips==route.size() and g.mode=="end" and g.menu.page=="Victory" and maxx>145 and maxy>13 and dist>490 and reach<=38.81 and eye_block==0 and body_cross==0 and art_cross==0 and lost_player==0 and pair>=4 and rev_z>8
			if fallback:ok=ok and open and g.crank_taps==1 and g.eye_grabs==0 and g.high_passes>=1 and genuine_miss
			elif alt:ok=ok and open and g.eye_grabs==1 and g.crank_taps==1 and g.high_passes==0 and g.bow_position().distance_to(initial)>34.
			else:ok=ok and not open and g.eye_grabs==0 and not g.unlocked and g.high_passes==1 and g.bow_position().distance_to(initial)<.01
			print("Lantern Canal ",args," Victory ",snapped(g.race_seconds,.01),"s/",grips," catches, ",snapped(dist,.1),"m actual, ",snapped(g.route_length,.1),"m designed; max reach ",snapped(reach,.01),"m, reverse Z ",snapped(rev_z,.01),", fork both visible ",snapped(pair/60.,.01),"s; winch/eye/towpath ",g.crank_taps,"/",g.eye_grabs,"/",g.high_passes,", bridge tip moved ",snapped(g.bow_position().distance_to(initial),.1),"; eye occlusions/body penetrations ",eye_block,"/",body_cross,", head/torso crossings ",art_cross,", min chase arm ",snapped(min_arm,.01),", player lost ",lost_player," frames (first=",snapped(first_lost,.01),"), pass=",ok)
			if not ok:fail("Live route integrity");return
			await clean_quit(g);return
		if g.mode!="play":
			if traces and g.mode=="crash":
				for delta:Vector3 in [v.normalized()*4.,Vector3.LEFT*3.,Vector3.RIGHT*3.,Vector3.UP*3.,Vector3.DOWN*3.,Vector3.FORWARD*3.,Vector3.BACK*3.]:
					var probe:Dictionary=g.surface_hit(p-delta*.5,p+delta,mask)
					if not probe.is_empty():print("impact near ",probe.collider.get_parent().name," location ",probe.position," normal ",probe.normal)

			if miss and g.mode=="crash":
				var wet:bool=g.wreck_water.has_volume()
				var had:=bool(g.unlocked)
				var impact_point:=p
				if wet:frame("wet_wipeout")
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
					var ok:bool=wet and g.mode=="play" and g.player.position.is_equal_approx(g.spawn_point) and g.waiting_for_first_shot and not g.unlocked and g.eye_grabs==0 and g.bow_position().distance_to(initial)<.01 and had==alt and open==alt
					print("Lantern Canal ",args," splash Wipeout → Retry; splash=",wet," at ",impact_point,", open before wipeout=",had,", closed after=",not g.unlocked,", pass=",ok)
					if not ok:fail("Water / Retry integrity");return
					await clean_quit(g);return
			fail("stopped in %s after %d at %s v%s"%([g.mode,grips,p,v]));return
		if alt:route[g.ENTRY.size()+1]=["BridgeEye",g.bow_position(),g.S,"eye"]
		if fallback and not g.attached and grips==g.ENTRY.size()+1 and not genuine_miss:
			# A real off-target tap then back to the high wharf, no script
			# calls disabling aiming or forcibly setting a failed result.
			var bad:=Vector2(root.get_visible_rect().size.x*.12,root.get_visible_rect().size.y*.20)
			if g.reachable_hit(g.aim_hit(bad)):bad=Vector2(root.get_visible_rect().size.x*.90,root.get_visible_rect().size.y*.13)
			if g.reachable_hit(g.aim_hit(bad)):fail("Could not tap open sky on failed approach");return
			touch(bad,true);genuine_miss=not g.attached;touch(bad,false)
			if not genuine_miss:fail("Off target unexpectedly attached");return
			continue
		if g.attached:
			var j:=grips-1
			var anchor:=flat(route[j][1]);var target:=flat(route[grips][1] if grips<route.size() else g.goal)
			var before:=flat(route[j-1][1] if j>0 else g.spawn_point)
			var inc:=before.direction_to(anchor);var out:=anchor.direction_to(target)
			var ahead:float=(flat(p)-anchor).dot(inc)
			var desired:=flat(p).direction_to(anchor+out*maxf(4.,ahead+15.))
			if grips==route.size():desired=flat(p).direction_to(flat(g.goal))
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
			if miss and grips>=miss_after:continue
			if "--late" in args and grips in [3,10,12,16] and wait<8:continue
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
