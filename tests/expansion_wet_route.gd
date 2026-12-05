extends SceneTree
## Live portrait touch replay for the two waterworks. Only the unlock fixture
## is synthetic; we use the stock camera ray/plunger/gesture/retry pipeline.
var trace := false
var captures := false
var capture_dir := ""
func stage() -> String: return ""
func _initialize(): call_deferred("run")

func tap(p: Vector2, down: bool):
	var e := InputEventScreenTouch.new()
	e.index=0; e.position=p; e.pressed=down; root.push_input(e,true)

func drag(p: Vector2):
	var e := InputEventScreenDrag.new()
	e.index=0; e.position=p; root.push_input(e,true)

func screenshot(tag: String):
	if not captures: return
	RenderingServer.force_draw(false)
	var img := root.get_texture().get_image()
	if img != null and not img.is_empty():
		img.save_png(capture_dir.path_join(stage()+"_"+tag+".png"))

func find_grip(g, target: Array) -> Vector2:
	for x: float in [0.0,-0.26,0.26,-0.46,0.46]:
		for z: float in [0.0,0.36,-0.36,0.46]:
			var pos: Vector3 = target[1]+Vector3(target[2].x*x,-target[2].y*.49,target[2].z*z)
			if not g.camera.is_position_in_frustum(pos): continue
			var at: Vector2=g.camera.unproject_position(pos)
			if not root.get_visible_rect().grow(-7).has_point(at) or g.restart_button.get_global_rect().grow(3).has_point(at): continue
			var h: Dictionary=g.aim_hit(at)
			if g.reachable_hit(h) and h.collider.get_parent().name == target[0] and g.player.position.distance_to(h.position)<37.6: return at
	return Vector2.INF

func launch(gscene: String, key: String) -> Node:
	set_meta("launch_selected_level",key)
	change_scene_to_file(gscene)
	await scene_changed
	var g=current_scene
	for i in 10: await physics_frame
	tap(Vector2(200,440),true); tap(Vector2(200,440),false)
	for i in 4: await process_frame
	if g.mode!="ready" or not g.button.is_visible_in_tree(): return null
	var at: Vector2=g.button.get_global_rect().get_center()
	tap(at,true); tap(at,false)
	for i in 6: await physics_frame
	if g.mode!="play" or not g.waiting_for_first_shot or g.player.position!=g.spawn_point: return null
	return g

func retry(g) -> bool:
	for i in 210:
		await physics_frame
		if g.mode=="end": break
	if g.mode!="end" or g.menu.page!="Wipeout": return false
	for retry_button: Button in g.menu.find_children("*","Button",true,false):
		if retry_button.text!="Try again": continue
		g.menu.scroller.ensure_control_visible(retry_button)
		for i in 5: await process_frame
		var at := retry_button.get_global_rect().get_center()
		tap(at,true); tap(at,false)
		for i in 5: await physics_frame
		var reset_ok: bool = (not g.bubbles_used and g.bubbles_touched==0) if stage()=="aquarium" else (not g.surge_used and not g.riding_surge and g.surge_entries==0)
		return reset_ok and g.waiting_for_first_shot and not g.attached and g.player.position==g.spawn_point and g.mode=="play" and find_grip(g,g.TARGETS[0]).is_finite()
	return false

# Only chooses *when* this tester releases, never how the rider moves.
# Estimate the short coast from live flight and take a believable bead on
# the visible roll. An early swing and a high feeder must not be forced to
# repeat the downstroke that happened to work from a different approach.
func roll_line(g) -> bool:
	var pos:Vector3=g.player.position
	var vel:Vector3=g.player.velocity
	if g.shot_time<g.flight or vel.dot((g.goal-pos).normalized())<0: return false
	if g.tension>0.0:
		var radial:Vector3=pos.direction_to(g.anchor)
		var tangent:=vel.slide(radial)
		vel+=(tangent*0.24*smoothstep(2,8,tangent.length())).limit_length(5.0)
	for k in 32:
		vel.y-=14.5*0.05;vel=vel.limit_length(31)
		pos+=vel*.05
		if pos.y>g.goal.y-3.3 and pos.distance_to(g.goal)<6.1: return true
	return false

func replay(g, variant: String) -> bool:
	var aq := stage()=="aquarium"
	var special := variant in ["signature","miss"]
	var list: Array=g.TARGETS.duplicate()
	if special:
		if aq: list[6]=g.HIGH_FEEDER
		else:
			list.remove_at(4); list.remove_at(4); list.remove_at(4)
	var catches:=0
	var coast_ticks:=0;var longest_coast:=0
	var distance:=0.0
	var last:Vector3=g.spawn_point
	var max_reach:=0.0
	var lo:=0.0; var hi:=0.0
	var peak:=-99.0
	var closest:=INF
	var used_capture:=false
	var entry_visible:=false
	var high_caught:=false
	for i in 4000:
		await physics_frame
		var p:Vector3=g.player.position
		var v:Vector3=g.player.velocity
		distance+=p.slide(Vector3.UP).distance_to(last.slide(Vector3.UP)); last=p
		lo=minf(lo,p.x);hi=maxf(hi,p.x);peak=maxf(peak,p.y)
		if catches==(6 if aq else 4):
			var entry:Vector3 = (g.BUBBLE_AT+Vector3.UP*4.0) if aq else g.INLET
			entry_visible = entry_visible or g.camera.is_position_in_frustum(entry)
		closest=minf(closest,p.distance_to(g.goal))
		if g.roll_secured:
			for j in 160:
				await physics_frame
				if g.mode=="end": break
			print("%s %s: %.2fs, %d real grips, %.1fm flown horizontally, lateral %.0f..%.0fm, peak %.1fm, widest grip %.2fm, entry visible %s." %[stage(),variant,g.race_seconds,catches,distance,lo,hi,peak,max_reach,entry_visible])
			if aq: print("Aquarium lift %.2fs / %.1fm gained; upper feeder %s" %[g.lift_time,g.bubble_peak_gain,high_caught])
			else: print("Sewer surge: %d/%d enter/exit, %.2fs" %[g.surge_entries,g.surge_exits,g.ride_seconds])
			var signature_ok: bool = (g.bubbles_used and high_caught and g.lift_time>0.35 and g.bubble_peak_gain>2.5) if aq else (g.surge_entries==1 and g.surge_exits==1 and g.ride_seconds>1)
			var bypass_ok: bool = not g.bubbles_used if aq else not g.surge_used
			print("longest mid-course coast %.2fs" %(longest_coast/60.0))
			return variant!="miss" and (variant!="red" or g.dry_passes==1) and (signature_ok if special else bypass_ok) and entry_visible and catches==list.size() and max_reach<37.601 and distance>(425.0 if aq else 290.0) and (hi-lo)>(90.0 if aq else 66.0) and g.mode=="end" and g.menu.page=="Victory"
		if g.mode!="play": break
		if not g.attached and catches>0 and catches<list.size():
			coast_ticks+=1;longest_coast=maxi(longest_coast,coast_ticks)
		else: coast_ticks=0
		if trace and i%24==0 and (catches>=(5 if aq else 3) and catches<=(8 if aq else 6) or p.distance_to(g.goal)<47):
			print("track ",i," #",catches," ",p.snapped(Vector3.ONE*.1)," v=",v.snapped(Vector3.ONE*.1)," at=",g.attached," phase=",("air" if aq else str(snappedf(g.surge_clock,0.01))))
		if captures and i==140: screenshot(variant+"_opening")
		if special and not used_capture and ((aq and g.lift_time>.28) or (not aq and g.ride_seconds>.5)):
			screenshot(variant+"_signature");used_capture=true
		if g.attached:
			var j:=catches-1
			var a:Vector3=list[j][1]
			var b:Vector3=list[catches][1] if catches<list.size() else g.goal
			if not aq and special and j==3: b=g.TARGETS[4][1]
			var c:Vector3=list[j-1][1] if j>0 else g.spawn_point
			var incoming:Vector3=(a-c).slide(Vector3.UP).normalized()
			var outgoing:Vector3=(b-a).slide(Vector3.UP).normalized()
			var along:float=(p-a).dot(incoming)
			var aim:Vector3=a+outgoing*maxf(4.0,along+15.0)
			var direction:Vector3=(aim-p).slide(Vector3.UP).normalized()
			var right:Vector3=g.steering_right()
			var flat_v:=v.slide(Vector3.UP)
			var steer:=clampf((direction*maxf(12.0,flat_v.length())-flat_v).dot(right)*6.0,-70,70)
			var reel:=75.0 if j==0 else 65.0
			drag(Vector2(g.touch_start+steer,g.touch_height+reel))
			var offset:=4.2 if not aq else 5.4
			if variant=="early" and j in [2,8]: offset-=1.6
			if not aq and (special or variant=="red") and j==3: offset=0.5
			if variant=="red" and j==0: offset+=4.5
			var let_go:bool=(p-g.anchor).dot(incoming.lerp(outgoing,0.5).normalized())>=offset
			if catches==list.size(): let_go = roll_line(g)
			if let_go or g.shot_time>3.9:
				if trace: print("release ",list[j][0]," ",p.snapped(Vector3.ONE*.1)," v ",v.snapped(Vector3.ONE*.1)," t=",snappedf(g.race_seconds,.01))
				tap(Vector2.ZERO,false)
		elif catches<list.size():
			if variant=="red" and catches==4 and g.dry_passes==0: continue
			if special and catches==(6 if aq else 4):
				if aq and (g.lift_time<0.48 or variant=="miss"): continue
				if not aq and (g.surge_exits==0 or variant=="miss"): continue
			var at:=find_grip(g,list[catches])
			if not at.is_finite(): continue
			tap(at,true)
			if not g.attached:
				tap(Vector2.ZERO,false)
				continue
			if trace: print("grab ",list[catches][0]," ",p.snapped(Vector3.ONE*.1)," at ",snappedf(g.race_seconds,.01))
			max_reach = maxf(max_reach,g.length_now)
			if aq and list[catches][0]=="UpperFeeder": high_caught=true
			catches+=1
	if variant=="miss" and g.mode=="crash" and (g.bubbles_used if aq else g.surge_exits==1):
		var ok:=await retry(g)
		print(stage()," missed the rejoin → Wipeout → Retry ",ok)
		return ok
	push_error("%s %s stalled after %d grips at %s / %s, nearest roll %.2fm." %[stage(),variant,catches,last,g.mode,closest])
	return false

func run():
	var key:=stage()
	var args:=OS.get_cmdline_user_args()
	trace="trace" in args
	capture_dir=OS.get_environment("TOILETSWING_CAPTURE")
	captures=not capture_dir.is_empty()
	var variants:=PackedStringArray(["ordinary","early","signature","miss"])
	if key=="sewer": variants.append("red")
	if not args.is_empty() and args[0] in variants: variants=PackedStringArray([args[0]])
	if not preload("res://tests/course_prototype_fixture.gd").unlock_for_replay(self,key):
		quit(1); return
	root.size=Vector2i(390,844)
	var path: String=preload("res://CourseProgression.gd").COURSES[preload("res://CourseProgression.gd").index_of(key)].scene
	for variant in variants:
		var g=await launch(path,key)
		if g==null:
			push_error("Cannot launch "+key);quit(1);return
		if g.get_node_or_null("Midnight Exhibits" if key=="aquarium" else "Stormwater Infrastructure")==null:
			push_error("Missing authored course art: "+key);quit(1);return
		if key=="sewer" and (g.open_at(0.3)==g.open_at(2.9) or g.inlet_crossing(g.INLET+g.ENTRY_DIR,g.INLET-g.ENTRY_DIR).is_finite() or g.inlet_crossing(g.INLET+Vector3.UP*15-g.ENTRY_DIR,g.INLET+Vector3.UP*15+g.ENTRY_DIR).is_finite()):
			push_error("Sewer timing/aperture is not selective");quit(1);return
		if not await replay(g,variant):
			push_error(key+" failed "+variant);quit(1);return
	quit(0)
