extends SceneTree
## Real portrait screen events all the way to Victory. No teleports or
## test-only scene paths. --feature selects the inside line; --miss proves
## an empty shot, impact, wipeout delay, then a clean retry before the clear.
var capture_dir := ""
var captured := {}
func snap(tag: String):
	if capture_dir.is_empty() or captured.has(tag): return
	captured[tag]=true
	RenderingServer.frame_post_draw.connect(func():
		root.get_texture().get_image().save_png(capture_dir.path_join(course_key()+"_"+tag+".png"))
	, CONNECT_ONE_SHOT)
	RenderingServer.force_draw(false,0.0)

func course_key() -> String: return ""
func _initialize():
	for val in OS.get_cmdline_user_args():
		if val.begins_with("--capture-dir=") and DisplayServer.get_name()!="headless":
			capture_dir=val.trim_prefix("--capture-dir=")
			RenderingServer.render_loop_enabled=false
	call_deferred("play")
func touch(p: Vector2, pressed: bool):
	var e := InputEventScreenTouch.new()
	e.index=0; e.position=p; e.pressed=pressed
	root.push_input(e,true)
func drag(p: Vector2):
	var e := InputEventScreenDrag.new()
	e.index=0; e.position=p
	root.push_input(e,true)
func pick(g,row: Array) -> Vector2:
	var mid: Vector3 = row[1]
	var size: Vector3 = row[2]
	for dx: float in [0.,-.2,.2,-.36,.36,-.47,.47]:
		for dz: float in [0.,.25,-.25,.46]:
			var world := mid+Vector3(dx*size.x,-.49*size.y,dz*size.z)
			if not g.camera.is_position_in_frustum(world): continue
			var tap: Vector2 = g.camera.unproject_position(world)
			if g.restart_button.get_global_rect().grow(4).has_point(tap) or g.home_button.get_global_rect().grow(4).has_point(tap): continue
			var hit: Dictionary = g.aim_hit(tap)
			if g.reachable_hit(hit) and hit.collider.get_parent().name == row[0]: return tap
	return Vector2.INF
func flat(v: Vector3) -> Vector3: return Vector3(v.x,0,v.z)

func play():
	var key := course_key()
	var pin := key=="pinball"
	if not preload("res://tests/course_prototype_fixture.gd").unlock_for_replay(self,key): quit(1); return
	root.size = Vector2i(390,844)
	var g = load("res://expansion/Pinball.tscn" if pin else "res://expansion/Museum.tscn").instantiate()
	root.add_child(g); current_scene = g
	for i in 690:
		await physics_frame
		if g.get("mode") == "ready": break
	if g.get("mode") != "ready": push_error("No real start card"); quit(1); return
	g.button.pressed.emit()
	for i in 8: await physics_frame
	var args := OS.get_cmdline_user_args()
	var feature := "--feature" in args
	var trace := "--trace" in args
	var early := "--early" in args
	var outside: Array = g.prototype.reach_targets
	var line: Array = outside.duplicate()
	if feature:
		if pin: line = outside.slice(0,3)+g.INNER+outside.slice(7)
		else: line = outside.slice(0,9)+g.BEHIND+outside.slice(13)
	if "--miss" in args:
		var miss := Vector2.INF
		for ry: float in [.12,.2,.3,.5]:
			for rx: float in [.06,.25,.72,.93]:
				var on_screen := root.get_visible_rect().size*Vector2(rx,ry)
				if not g.reachable_hit(g.aim_hit(on_screen)): miss = on_screen; break
			if miss.is_finite(): break
		if not miss.is_finite(): push_error("No miss sample"); quit(1); return
		var attempts: int = g.missed_shots
		touch(miss,true); touch(miss,false)
		if g.attached or g.missed_shots != attempts+1: push_error("Open screen tap did not miss"); quit(1); return
		var t := pick(g,line[0])
		if not t.is_finite(): push_error("Opening grip absent"); quit(1);return
		touch(t,true)
		for i in 79: await physics_frame
		touch(t,false)
		for i in 750:
			await physics_frame
			if g.mode=="end": break
		if g.menu.page != "Wipeout": push_error("Deliberate drop did not crash"); quit(1); return
		var retry: Button
		for child in g.menu.find_children("*","Button",true,false):
			if child.visible and child.text=="Try again": retry=child; break
		if retry==null: push_error("Retry control missing"); quit(1); return
		retry.pressed.emit()
		for j in 8: await physics_frame
		if not g.waiting_for_first_shot or not g.player.position.is_equal_approx(g.spawn_point): push_error("Dirty retry");quit(1);return
		print(key," MISS > WIPEOUT > RETRY ok")
	var grabs := 0; var shots := 0
	var idle_ticks := 0
	var seen_bank := 0
	var traveled := 0.0
	var longest_air := 0; var air := 0
	var previous: Vector3 = g.player.position
	var left := INF; var right := -INF; var max_reach := 0.
	var tested_open_door := false
	var tested_closed_door := false
	if not pin:
		var before: Dictionary = g.surface_hit(g.DOOR+Vector3.BACK*3.0,g.DOOR+Vector3.FORWARD*3.0,1)
		if before.is_empty() or before.collider.get_parent()!=g.picture: push_error("Closed museum portrait is not solid"); quit(1); return
	for tick in 4200:
		await physics_frame
		var p: Vector3 = g.player.position
		if pin:
			if p.z< -114.0 and p.z> -126.0: snap("inside_approach" if feature else "outer_approach")
			if g.kick_count>0 and p.z < -150.0: snap("bank_exit")
		else:
			if p.z< -79 and p.z> -82: snap("rotunda")
			if p.z< -219 and p.z> -223 and feature: snap("collection_scanner")
			if g.shutter_open>.85 and p.z< -246: snap("open_portrait")
		traveled += flat(p-previous).length()
		previous = p
		left=minf(left,p.x); right=maxf(right,p.x)
		if not g.attached: air+=1; longest_air=maxi(air,longest_air)
		else: air=0
		if pin and seen_bank!=g.kick_count:
			seen_bank=g.kick_count; print("BANK at ",p," ",g.rebound_in," -> ",g.rebound_out)
			# Real bumper releases the held wire.
			touch(Vector2.ZERO,false)
		if not pin and feature:
			if g.shutter_open>0.998:
				tested_open_door = g.surface_hit(g.DOOR+Vector3.BACK*3.,g.DOOR+Vector3.FORWARD*3.,1).is_empty()
			elif tested_open_door and g.shutter_open<0.001:
				var hit: Dictionary=g.surface_hit(g.DOOR+Vector3.BACK*3.,g.DOOR+Vector3.FORWARD*3.,1)
				tested_closed_door = not hit.is_empty() and hit.collider.get_parent()==g.picture
		if g.roll_secured:
			var ok: bool=grabs==line.size() and max_reach <= 40.01 and absf(right-left)>65.0 and traveled>355.0
			ok = ok and ((g.kick_count==1 if feature else g.kick_count==0) if pin else ((g.gallery_unsealed and g.crossed_open_gallery and tested_open_door and tested_closed_door) if feature else not g.gallery_unsealed))
			print(key," ", "FEATURE" if feature else "OUTER"," Victory ",snappedf(g.race_seconds,.01),"s; grips=",grabs," travel=",snappedf(traveled,.1),"m maxReach=",snappedf(max_reach,.01)," maxAir=",longest_air," frames; signature=",g.kick_count if pin else [g.gallery_unsealed,g.crossed_open_gallery])
			for j in 155: await physics_frame
			if g.menu.page != "Victory": ok=false
			g.restart()
			for j in 2: await physics_frame
			ok = ok and g.mode=="play" and g.waiting_for_first_shot and g.player.position.is_equal_approx(g.spawn_point) and not g.attached
			ok = ok and (g.kick_count==0 if pin else (not g.gallery_unsealed and g.picture.position.is_equal_approx(g.DOOR)))
			if not ok: push_error("Clear, feature, or restart invariant failed")
			quit(0 if ok else 1); return
		if g.mode in ["end","crash"]: break
		if trace and tick%40==0: print("tick ",tick," grip ",grabs," p ",p," v ",g.player.velocity, " ",("bank="+str(g.kick_count)) if pin else ("door="+str(g.shutter_open)))
		if g.attached:
			var idx:=grabs-1
			var alvo:= flat(line[idx][1])
			var nxt:= flat(line[grabs][1] if grabs<line.size() else g.goal)
			var prev:=flat(line[idx-1][1] if idx else g.spawn_point)
			var inc:=prev.direction_to(alvo)
			var out:=alvo.direction_to(nxt)
			var along: float=(flat(p)-alvo).dot(inc)
			var aim:=alvo+out*maxf(4,along+15.)
			var want:=flat(p).direction_to(aim)
			var vel:=flat(g.player.velocity)
			var steering:=clampf((want*maxf(12,vel.length())-vel).dot(g.steering_right())*6.,-70,70)
			var reel:=75. if idx==0 else 62.
			var pass_distance:=5.2-(1.25 if early and idx in [2,6,9,13] else 0.0)
			if pin and feature and line[idx][0]=="RubberFeed":
				# Line up with the face instead of steering through the spring.
				aim=flat(g.RUBBER)-Vector3.FORWARD*0.8
				want=flat(p).direction_to(aim)
				steering=clampf((want*maxf(12,vel.length())-vel).dot(g.steering_right())*6.,-70,70)
			drag(Vector2(g.touch_start+steering,g.touch_height+reel))
			var passed: bool=(flat(p)-flat(g.anchor)).dot(inc.lerp(out,.5).normalized())>=pass_distance
			if grabs==line.size():
				passed=passed and ((p.y>=g.goal.y+2.0 and g.player.velocity.y>=-1.0) or g.player.velocity.y>8.)
			if passed or g.shot_time>3.8:
				touch(Vector2.ZERO,false)
				idle_ticks=0
		elif grabs<line.size():
			idle_ticks+=1
			if "--delayed" in args and grabs in [2,6,9,12] and idle_ticks<=9: continue
			if pin and feature and line[grabs][0]=="ReturnHorseshoe" and g.kick_count==0: continue
			var tap:=pick(g,line[grabs])
			if not tap.is_finite(): continue
			touch(tap,true); shots+=1
			if g.attached:
				grabs+=1
				max_reach=maxf(max_reach,g.length_now)
				if trace: print("catch ",line[grabs-1][0]," ",p," hold ",g.anchor)
			else: touch(Vector2.ZERO,false)
	push_error("%s %s stopped: %d/%d grips %s pos=%s velocity=%s signature=%s" % [key,feature,grabs,line.size(),g.mode,g.player.position,g.player.velocity,g.kick_count if pin else [g.gallery_unsealed,g.crossed_open_gallery]])
	quit(1)
