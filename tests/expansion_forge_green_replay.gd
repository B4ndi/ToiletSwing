extends SceneTree
## Shared input recorder only for the two cast-house / fairway courses.
## Every position, transfer and miss is read from the live shipped scene.
func _initialize():
	if not OS.get_environment("TS_ROUTE_PREVIEW").is_empty() and DisplayServer.get_name()!="headless": RenderingServer.render_loop_enabled=false
	call_deferred("run")
func course_key() -> String: return ""
func scene_path() -> String: return ""

func touch(pos: Vector2, down: bool) -> void:
	var e := InputEventScreenTouch.new()
	e.index=0; e.position=pos; e.pressed=down
	root.push_input(e,true)
func drag(pos: Vector2) -> void:
	var e := InputEventScreenDrag.new()
	e.index=0; e.position=pos
	root.push_input(e,true)
func tap(target: Control) -> void:
	var pos := target.get_global_rect().get_center()
	touch(pos,true); touch(pos,false)

func aim_at(game, name_: String, mid: Vector3, size: Vector3) -> Vector2:
	for xx: float in [0.0,-.23,.23,-.43,.43]:
		for zz: float in [0.0,-.24,.24,.43,-.43]:
			var world := mid + Vector3(xx*size.x,-size.y*.49,zz*size.z)
			if not game.camera.is_position_in_frustum(world): continue
			var at: Vector2 = game.camera.unproject_position(world)
			var h: Dictionary = game.aim_hit(at)
			if game.reachable_hit(h) and h.collider.get_parent().name == name_: return at
	return Vector2.INF

func launch() -> Node:
	if not preload("res://tests/course_prototype_fixture.gd").unlock_for_replay(self,course_key()): return null
	root.size=Vector2i(390,844)
	var game = load(scene_path()).instantiate()
	root.add_child(game); current_scene=game
	for i in 620:
		await physics_frame
		if game.mode=="ready": break
	if game.mode!="ready" or not game.button.is_visible_in_tree(): return null
	tap(game.button)
	for i in 12: await physics_frame
	if game.mode!="play" or not game.waiting_for_first_shot or not game.player.position.is_equal_approx(game.spawn_point): return null
	return game

func hflat(v: Vector3) -> Vector3: return Vector3(v.x,0,v.z)

func run():
	var game = await launch()
	if game==null: push_error("Cannot launch "+course_key()); quit(1); return
	var args:=OS.get_cmdline_user_args()
	var forge:=course_key()=="foundry"
	var feature:bool=("--feature" in args or "--miss" in args or "--strike" in args)
	var early:bool="--early" in args
	var delayed:bool="--delayed" in args
	var miss:bool="--miss" in args
	var strike:bool="--strike" in args
	if strike:
		for i in 57: await physics_frame
	var trace:bool="--trace" in args
	var route:Array=game.ENTRY.duplicate()
	if forge:
		if feature: route += [["LadleBail",game.LADLE_MID,game.LUG_SIZE],game.CATWALK[2]]
		else: route += game.CATWALK
		route += game.TOWERS
	else:
		route += game.MILL if feature else game.PATIO
		route += game.HOME
	var grips:=0
	var time_detached:=0
	var max_rope:=0.0
	var grip_moving_pos:=Vector3.INF
	var moved:=0.0
	var actual_length:=0.0
	var low:=Vector3(0,0,0)
	var high:=Vector3(0,0,0)
	var prev:Vector3=game.player.position
	var crossing:=Vector3.INF
	var direction_changes:=0
	var last_dir:=0
	var force_miss_after:=7 if forge else 5
	var captures:=0
	for tick in 3000:
		await physics_frame
		var p:Vector3=game.player.position
		var v:Vector3=game.player.velocity
		actual_length+=p.distance_to(prev)
		if not forge and prev.z>game.AXLE.z and p.z<=game.AXLE.z:
			crossing=prev.lerp(p,inverse_lerp(prev.z,p.z,game.AXLE.z))
			if trace: print("Mill plane crossing ",crossing, " phase ",game.sails.rotation.z)
		prev=p; low=low.min(p); high=high.max(p)
		if absf(v.x)>8:
			var s:=signi(roundi(v.x))
			if last_dir!=0 and last_dir!=s: direction_changes+=1
			last_dir=s
		if forge and feature:
			route[game.ENTRY.size()][1]=game.ladle_carrier.position
			if game.attached and game.moving_anchor==game.ladle_carrier:
				if not grip_moving_pos.is_finite(): grip_moving_pos=game.anchor
				moved=maxf(moved,game.anchor.distance_to(grip_moving_pos))
		if not OS.get_environment("TS_ROUTE_PREVIEW").is_empty() and DisplayServer.get_name()!="headless":
			var steps:Array=[2,5,6,7,8,11]
			if captures<steps.size() and grips>=steps[captures] and game.attached and game.shot_time>.35:
				RenderingServer.force_draw(false)
				root.get_texture().get_image().save_png(OS.get_environment("TS_ROUTE_PREVIEW") + "/" +course_key()+"_"+str(captures)+".png")
				captures+=1
		if game.roll_secured:
			print("%s %s: %d catches, %.2fs; %.1fm traveled, width %.1f, crest %.1f, %d direction reversals, max rope %.2f, moving travel %.2f" % [
				course_key(),"feature" if feature else "ordinary",grips,game.race_seconds,actual_length,high.x-low.x,high.y,direction_changes,max_rope,moved])
			if not forge: print("Windmill crossing ",crossing,": clean / terrace / blade ",game.mill_passes,"/",game.patio_passes,"/",game.mill_strikes)
			var ok:bool=not miss and grips==route.size() and actual_length>(475 if forge else 310) and high.x-low.x>62 and direction_changes>=2 and max_rope<=40.01
			if forge: ok=ok and high.y>36.0 and game.ladle_grabs==int(feature) and (not feature or moved>3.5)
			else: ok=ok and game.mill_passes==int(feature) and game.patio_passes==int(not feature) and game.mill_strikes==0
			for i in 175:
				await physics_frame
				if game.mode=="end": break
			ok=ok and game.mode=="end" and game.menu.page=="Victory"
			if not ok: push_error("Route integrity: "+course_key())
			quit(0 if ok else 1); return
		if game.mode in ["crash","end"]:
			if miss or strike:
				var struck:bool = not strike or game.mill_strikes==1
				var real_wipe:bool=game.mode=="crash"
				for i in 215:
					await physics_frame
					if game.mode=="end": break
				real_wipe = real_wipe and game.mode=="end" and game.menu.page=="Wipeout"
				var retry: Button
				for b in game.menu.find_children("*","Button",true,false):
					if b.text=="Try again": retry=b
				if retry:
					game.menu.scroller.ensure_control_visible(retry)
					for i in 3: await process_frame
					tap(retry)
					for i in 3: await physics_frame
				var ok:bool=struck and real_wipe and game.mode=="play" and game.waiting_for_first_shot and game.player.position.is_equal_approx(game.spawn_point) and not game.attached and game.moving_anchor==null
				if forge: ok=ok and is_zero_approx(game.crane_time) and game.ladle_grabs==0
				else: ok=ok and game.mill_time <= .1 and not game.split_resolved
				if not ok: push_error("Wipeout retry didn't restore start.")
				print(course_key(),(" sail strike" if strike else " feature miss")," → Wipeout → Retry: ",ok)
				quit(0 if ok else 1); return
			break
		if game.attached:
			var j:=grips-1
			var at:=hflat(route[j][1])
			var target:=hflat(route[grips][1] if grips<route.size() else game.goal)
			var last:=hflat(route[j-1][1] if j else game.spawn_point)
			var incoming:=last.direction_to(at)
			var out:=at.direction_to(target)
			var along:float=(hflat(p)-at).dot(incoming)
			var aim:=at+out*maxf(4.0,along+15.0)
			var want:=hflat(p).direction_to(aim)
			var steer:=clampf((want*maxf(12.0,hflat(v).length())-hflat(v)).dot(game.steering_right())*6.0,-70,70)
			var reel:=75.0 if j==0 else (78.0 if forge else 62.0)
			if not forge and j==0: reel = 20.0
			if not forge and j==1: reel = 38.0
			drag(Vector2(game.touch_start+steer,game.touch_height+reel))
			var offset:=5.2-(1.35 if early and j in [3,9,12] else 0.0)
			var passed:bool=(hflat(p)-hflat(game.anchor)).dot(incoming.lerp(out,.5).normalized())>=offset
			if grips==route.size(): passed=passed and ((p.y>=game.goal.y+2.0 and v.y>=-1.0) or v.y>8.0)
			if passed or game.shot_time>3.8:
				if trace: print(tick," release ",route[j][0]," p=",p," v=",v)
				touch(Vector2.ZERO,false); time_detached=0
		elif grips<route.size():
			time_detached+=1
			if miss and grips>=force_miss_after: continue
			if delayed and grips in [4,8,12] and time_detached<8: continue
			var t:Array=route[grips]
			var at:=aim_at(game,t[0],t[1],t[2])
			if not at.is_finite():
				if trace and time_detached%20==0: print(tick, " seeking ", t[0], " p=",p," d=",p.distance_to(t[1])," v=",v)
				continue
			if feature and grips==game.ENTRY.size() and not OS.get_environment("TS_ROUTE_PREVIEW").is_empty() and DisplayServer.get_name()!="headless":
				RenderingServer.force_draw(false)
				root.get_texture().get_image().save_png(OS.get_environment("TS_ROUTE_PREVIEW") + "/" +course_key()+"_decision.png")
			touch(at,true)
			if game.attached:
				grips+=1; max_rope=maxf(max_rope,game.length_now)
				if trace: print(tick," catch ",t[0]," p=",p," rope=",game.length_now)
			else: touch(Vector2.ZERO,false)
	push_error("%s %s stopped %s with %d catches at %s, v %s; crossing %s" % [course_key(),str(args),game.mode,grips,game.player.position,game.player.velocity,crossing]); quit(1)
