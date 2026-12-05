extends SceneTree
## Actual 390x844 screen presses, drags and releases. No pose/velocity or
## success injection. Disposable predecessor clear, never write over a save.
var failures := 0
var cap_pending := false
func course() -> PackedScene: return null
func key() -> String: return ""
func _initialize(): call_deferred("run")
func check(ok: bool,why: String):
	if not ok:
		failures+=1
		push_error(why)
func touch(p: Vector2,on: bool):
	var e := InputEventScreenTouch.new(); e.index=0; e.position=p; e.pressed=on; root.push_input(e,true)
func drag(p: Vector2):
	var e := InputEventScreenDrag.new(); e.index=0; e.position=p; root.push_input(e,true)
func flat(v: Vector3) -> Vector3: return Vector3(v.x,0,v.z)
func shot(game, rec: Array) -> Vector2:
	var mid: Vector3=rec[1]; var size: Vector3=rec[2]
	for dx: float in [0.0,-.22,.22,-.42,.42]:
		for dz: float in [0.0,.24,-.24,.45,-.45]:
			var spot := mid+Vector3(dx*size.x,-.48*size.y,dz*size.z)
			if not game.camera.is_position_in_frustum(spot): continue
			var tap: Vector2=game.camera.unproject_position(spot)
			var hit: Dictionary=game.aim_hit(tap)
			if game.reachable_hit(hit) and hit.collider.get_parent().name == rec[0]: return tap
	return Vector2.INF
func save_capture(label: String):
	if DisplayServer.get_name()=="headless" or not OS.has_environment("CANOPY_DESERT_SHOTS"): return
	RenderingServer.frame_post_draw.connect(func():
		var pic:=root.get_texture().get_image()
		if pic: pic.save_png(OS.get_environment("CANOPY_DESERT_SHOTS")+"/"+key()+"-"+label+".png")
	,CONNECT_ONE_SHOT)
	RenderingServer.force_draw(false,0)
func run():
	if not preload("res://tests/course_prototype_fixture.gd").unlock_for_replay(self,key()):
		quit(1); return
	root.size=Vector2i(390,844)
	var game=course().instantiate(); root.add_child(game); current_scene=game
	if OS.has_environment("CANOPY_DESERT_SHOTS"): RenderingServer.render_loop_enabled = false
	for i in 700:
		await physics_frame
		if game.mode=="ready": break
	check(game.mode=="ready" and game.title.text==game.prototype.title,"intro must reveal correct start")
	var button: Vector2=game.button.get_global_rect().get_center()
	touch(button,true); await process_frame; touch(button,false); await physics_frame
	check(game.mode=="play" and game.waiting_for_first_shot and game.player.position==game.spawn_point,"touch Start should leave rider stationary")
	var canopy := key()=="canopy"
	var args := OS.get_cmdline_user_args()
	var trace := "--trace" in args
	var special := "--signature" in args
	var early := "--early" in args
	var wipe := "--wipeout" in args
	var miss := "--miss" in args
	var route: Array=game.TARGETS.duplicate(true)
	if canopy and special: route[4] = ["OrangeBoundLimb",game.KNOT,game.KNOT_SIZE]
	if not canopy and special: route.remove_at(9)  # omit Old Flume, fly the wash instead
	if not canopy:
		var mouth: Vector3=game.WIND_MOUTH; var n: Vector3=game.WIND_HEADING; var side:=Vector3.UP.cross(n)
		check(game.crosses_wind(mouth-n*45,mouth+n*42),"fast forward swept crossing")
		check(not game.crosses_wind(mouth+n*2,mouth-n*3),"wrong-way jet capture")
		check(not game.crosses_wind(mouth-n+side*7.0,mouth+n+side*7.0),"near miss pulled across rim")
	var catches := 0; var traveled:=0.0; var peak:=-INF; var v_low:=INF
	var prev: Vector3=game.spawn_point; var xmin:=0.0; var xmax:=0.0; var max_rope:=0.0
	var intentional_miss:=false; var snap_back:=false; var saw_warning:=false
	var delay := 0; var linger_wind:=0; var recovery_seen:=false
	var marks := {}; var open_gap:=0.0; var coast_start:=Vector3.ZERO; var branch_start:=Vector3.ZERO; var droop:=0.0
	var branch_held:=false
	for tick in 2400:
		await physics_frame
		var p: Vector3=game.player.position; var v: Vector3=game.player.velocity
		traveled+=flat(prev).distance_to(flat(p)); prev=p
		peak=maxf(peak,p.y); v_low=minf(v_low,p.y); xmin=minf(xmin,p.x);xmax=maxf(xmax,p.x)
		if "--lens" in args and catches in [2,3,7,8] and game.chase.blocked:
			var obstruction:Dictionary=game.surface_hit(game.chase.sweep_start,game.chase.sweep_end,1)
			print("obstruction ",catches," p ",p," eye ",game.camera.position," dist ",game.chase.distance," ", obstruction.collider.get_parent().name if not obstruction.is_empty() else "edge")
		if game.roll_secured or game.mode in ["crash","end"]: break
		if canopy and special:
			if game.attached and game.moving_anchor==game.branch_pivot:
				saw_warning = saw_warning or game.strain_announced
				droop=maxf(droop,game.anchor.distance_to(branch_start))
			if game.snapped and not snap_back:
				snap_back=true;touch(Vector2.ZERO,false)
				if trace:print("SNAP ",p," v=",v)
			if game.snapped and catches >= 6: recovery_seen=true
		if not canopy and game.wind_active:
			linger_wind+=1
		if catches in [1,3,5,8,11,13] and not marks.has(catches) and game.attached and game.shot_time > 0.30:
			marks[catches]=true; save_capture("catch%02d"%catches)
			if canopy and catches in [3,8]:
				check(game.chase.distance>6.0,"ridge of the previous grip compressed the live chase lens")
			if trace:
				var sight: Dictionary=game.surface_hit(game.chase.sweep_start,game.chase.sweep_end,1)
				print("lens ",catches," p ",p," eye ",game.camera.position," distance ",game.chase.distance," blocked ",game.chase.blocked," hit ",sight.collider.get_parent().name if not sight.is_empty() else "clear")
		if game.attached:
			var i:=catches-1; var at:=flat(route[i][1])
			var next:=flat(route[catches][1] if catches<route.size() else game.goal)
			var last:=flat(route[i-1][1] if i>0 else game.spawn_point)
			var incoming:=last.direction_to(at);var outgoing:=at.direction_to(next)
			var along:=(flat(p)-at).dot(incoming)
			var aim:=at+outgoing*maxf(4.0,along+15.0)
			var speed:=maxf(12.0,flat(v).length())
			var d:=flat(p).direction_to(aim)
			var steer:=clampf((d*speed-flat(v)).dot(game.steering_right())*6.0,-70.0,70.0)
			drag(Vector2(game.touch_start+steer,game.touch_height+(75.0 if i==0 else 62.0)))
			var threshold:=5.2-(1.2 if early and i in [2,7,11] else 0.0)
			var passed:=(flat(p)-flat(game.anchor)).dot(incoming.lerp(outgoing,0.5).normalized())>=threshold
			if catches==route.size(): passed=passed and ((p.y>=game.goal.y+2.0 and v.y>=-1) or v.y>8.0)
			if canopy and special and i==4:
				if not early: continue  # let the loaded branch actually part on its own
				passed = game.peel > 0.58
			if not canopy and special and i==8: passed = along >= -1.0
			if wipe and i==1: passed=passed or game.shot_time>0.4
			if passed or game.shot_time>3.8:
				if trace:print("release ",catches," p=",p," v=",v)
				touch(Vector2.ZERO,false)
				if early and i in [2,7]:delay=4
				if not canopy and special and i==8:coast_start=p
		elif catches<route.size():
			if wipe and catches>=2: continue
			if delay>0:delay-=1;continue
			if not canopy and special and catches==9:
				open_gap=maxf(open_gap, p.distance_to(coast_start))
				if game.wind_seconds < (0.86 if early else 1.04):continue
			if canopy and special and catches==4:
				var branch_node: Node3D=game.branch_grip
				route[catches][1]=branch_node.global_position
			var tap:=shot(game,route[catches])
			if not tap.is_finite():
				if trace and tick%20==0:print("seek ",catches+1," p=",p," v=",v," dist=", p.distance_to(route[catches][1]))
				continue
			if miss and not intentional_miss and catches==(4 if canopy else 7):
				# A real, clear-sky miss must never turn into an attachment.
				for candidate: Vector2 in [Vector2(90,160),Vector2(300,160),Vector2(90,235),Vector2(300,245),Vector2(150,135),Vector2(240,132),Vector2(200,170)]:
					if game.reachable_hit(game.aim_hit(candidate)): continue
					var m: int=game.missed_shots
					touch(candidate,true);touch(Vector2.ZERO,false)
					if not game.attached and game.missed_shots>m:intentional_miss=true;break
				check(intentional_miss,"expected a real, visible miss")
				continue
			touch(tap,true)
			if game.attached:
				catches+=1;max_rope=maxf(max_rope,game.length_now)
				if canopy and special and catches==5:
					branch_held=game.moving_anchor==game.branch_pivot;branch_start=game.anchor
				if trace:print("catch ",catches," ",route[catches-1][0]," p=",p," r=",game.length_now)
			else:touch(Vector2.ZERO,false)
	if wipe:
		for t in 280:
			await physics_frame
			if game.menu.page=="Wipeout":break
		check(not game.roll_secured and game.menu.page=="Wipeout","missed route did not end in Wipeout")
	else:
		check(game.roll_secured and catches==route.size(),"failed to complete via required catches after %d at %s (%s)"%[catches,str(game.player.position),game.mode])
		check(max_rope<=40.0 and (traveled>354.0 if canopy else traveled>451.0),"went around the route or exceeded stock rope")
		check(xmin<(-40 if canopy else -32) and xmax>(30 if canopy else 60),"missed opposing bends")
		check(not miss or intentional_miss,"miss variant not exercised")
		if canopy:
			check(game.snap_count == (1 if special and not early else 0),"unexpected branch result")
			check(not special or (branch_held and saw_warning and droop>=0.15 and (early or recovery_seen)),"branch did not sag and lead to lower recatch")
		else:
			check(game.wind_entered==special,"jet caught the ordinary route or missed the deliberate opening")
			check(not special or (linger_wind>=44 and open_gap>23.0 and flat(game.gust_force_integral).length()>12.0),"jet did not carry the rider over open air")
		for t in 165:await physics_frame
		check(game.menu.page=="Victory","real Victory card missing")
	print("%s %s: %d grips / %.2fs / %.1fm flight / %.1fm reach; x=[%.1f,%.1f], y=[%.1f,%.1f], route %.1fm"%[key(),str(args),catches,game.race_seconds,traveled,max_rope,xmin,xmax,v_low,peak,game.route_length])
	if canopy:print("branch: breaks=%d sag=%.2fm recovered=%s"%[game.snap_count,droop,str(recovery_seen)])
	else:print("jet: active=%.2fs coast=%.2fm entry=%s"%[game.wind_seconds,open_gap,game.wind_entry])
	game.restart();await physics_frame
	check(game.mode=="play" and game.waiting_for_first_shot and not game.attached and game.player.position==game.spawn_point and shot(game,game.TARGETS[0]).is_finite(),"restart leaves stale input")
	if canopy:check(not game.snapped and is_zero_approx(game.peel) and game.branch_body.collision_layer==1,"breakaway did not reset")
	else:check(not game.wind_active and not game.wind_entered,"gust did not rearm")
	game.queue_free();await process_frame;quit(1 if failures else 0)
