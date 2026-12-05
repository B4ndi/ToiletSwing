extends SceneTree
## Two real portrait touch runs share the steering/visibility harness, never the
## level data or physics. Supply a fresh XDG_DATA_HOME to protect genuine saves.
func key() -> String: return ""

func _initialize():
	call_deferred("run")
func touch(point: Vector2, down: bool):
	var tap := InputEventScreenTouch.new()
	tap.index = 0
	tap.position = point
	tap.pressed = down
	root.push_input(tap,true)
func drag(point: Vector2):
	var stroke := InputEventScreenDrag.new()
	stroke.index = 0
	stroke.position = point
	root.push_input(stroke,true)
func click(point: Vector2):
	touch(point,true)
	touch(point,false)
func flat(v: Vector3) -> Vector3: return Vector3(v.x,0,v.z)
func find_tap(game, record: Array) -> Vector2:
	for dx in [0.0,-0.22,0.22,-0.4,0.4,-0.49,0.49]:
		for dz in [0.0,0.21,-0.2,0.44,-0.44]:
			var at: Vector3 = record[1]+Vector3(record[2].x*dx,-record[2].y*0.49,record[2].z*dz)
			if not game.camera.is_position_in_frustum(at): continue
			var point: Vector2 = game.camera.unproject_position(at)
			if not root.get_visible_rect().grow(-4.0).has_point(point): continue
			var hit: Dictionary = game.aim_hit(point)
			if game.reachable_hit(hit) and hit.collider.get_parent().name == record[0]: return point
	return Vector2.INF
func fail(reason: String):
	push_error(reason)
	quit(1)

func run():
	var hotel := key() == "hotel"
	var opts := OS.get_cmdline_user_args()
	var miss_case := "--miss" in opts
	var optional := "--optional" in opts or miss_case
	var early := "--early" in opts
	var trace := "--trace" in opts
	root.size = Vector2i(390,844)
	if not preload("res://tests/course_prototype_fixture.gd").unlock_for_replay(self,key()): quit(1); return
	remove_meta("launch_selected_level")
	change_scene_to_file("res://GiantBathroom.tscn")
	await scene_changed
	for i in 5: await process_frame
	var launch := current_scene.menu.find_child(key()+"CourseButton",true,false) as Button
	if not launch or launch.disabled: fail("Selected course unavailable in real campaign menu"); return
	current_scene.menu.scroller.ensure_control_visible(launch)
	for i in 4: await process_frame
	var center := launch.get_global_rect().get_center()
	if not current_scene.menu.scroller.get_global_rect().has_point(center): fail("Campaign entry outside scroll viewport"); return
	click(center)
	for i in 25:
		await process_frame
		if current_scene and current_scene.level_key()==key(): break
	var g = current_scene
	if not g or g.level_key()!=key(): fail("Portrait tap did not launch "+key()); return
	for i in 650:
		await physics_frame
		if g.mode=="ready": break
	if g.mode!="ready": fail("Intro did not reach Ready"); return
	click(g.button.get_global_rect().get_center())
	for i in 3: await physics_frame
	if g.mode!="play" or not g.waiting_for_first_shot: fail("Real Start tap did not wait at the stall"); return
	# Do not quietly pass when a parse failure leaves blocks without their art.
	var world:=g.get_node_or_null("MaisonMinuit" if hotel else "ArrivalsAndSortHall") as Node3D
	if not world or world.find_children("*","MultiMeshInstance3D",true,false).size()<12:fail("Course dressing missing");return
	if not hotel:
		var u:=0.12
		var v:Vector3=g.belt_axis(u)
		var side:Vector3=g.belt_right(u)
		if g.belt_crossing(v+Vector3.UP,v-Vector3.UP).is_empty() or not g.belt_crossing(v-Vector3.UP,v+Vector3.UP).is_empty() or not g.belt_crossing(v+side*(g.BELT_HALF+1)+Vector3.UP,v+side*(g.BELT_HALF+1)-Vector3.UP).is_empty():
			fail("A valid landing was rejected or outside/below was accepted");return
	var route: Array = g.prototype.reach_targets.duplicate()
	var feature_i := 4 if hotel else 6
	var missed_signature := false
	var signature_used := false
	var roof_dist := 0.0
	var entry_tick := -1
	var exit_tick := -1
	var ordinary_skips: Array[String] = []
	if optional and hotel:
		ordinary_skips = ["VerandaA","VerandaB","VerandaC"]
		for n in 3: route.remove_at(feature_i)
		route.insert(feature_i,["GhostLiftRoof",g.LIFT_BOARD,g.LIFT_SIZE])
	elif optional:
		ordinary_skips = ["SortControl","OuterRollers","XRayBridge"]
		for n in 3: route.remove_at(feature_i)
	var grips := 0
	var missed := 0
	var traveled := 0.0
	var last: Vector3 = g.player.position
	var min_x := 0.0
	var max_x := 0.0
	var max_reach := 0.0
	for tick in 2800:
		await physics_frame
		var p: Vector3 = g.player.position
		traveled += flat(p-last).length()
		min_x = minf(min_x,p.x)
		max_x = maxf(max_x,p.x)
		last = p
		if hotel and optional and g.lift_called:
			route[feature_i][1] = g.lift.position
			if g.attached and g.moving_anchor == g.lift:
				roof_dist = maxf(roof_dist,g.lift.position.distance_to(g.LIFT_BOARD))
				signature_used = true
				if entry_tick<0: entry_tick=tick
				exit_tick=tick
		if not hotel and g.belt_used:
			signature_used = true
			if entry_tick<0: entry_tick=tick
			if g.belt_done and exit_tick<0: exit_tick=tick
		if g.roll_secured:
			for i in 160: await physics_frame
			var real_alt: bool = (g.lift_called and roof_dist>14.0) if hotel else (g.belt_done and exit_tick>entry_tick)
			var ok: bool = g.menu.page=="Victory" and grips==route.size() and (real_alt if optional else not signature_used and (not g.lift_called if hotel else not g.belt_used)) and g.route_length>365.0 and max_x-min_x>77.0 and max_reach<=g.MAX_ROPE_REACH
			print("%s %s %s: %s, %.2fs, %d catches, %.1fm route/%.1fm travelled, lateral range %.1f, longest grip %.1f, skipped %s, signature %s..%s / %.1fm lift carried, ok %s" % [key(),"optional" if optional else "normal","early" if early else "nominal",g.menu.page,g.race_seconds,grips,g.route_length,traveled,max_x-min_x,max_reach,ordinary_skips,entry_tick,exit_tick,roof_dist,ok])
			g.restart()
			await physics_frame
			ok = ok and g.waiting_for_first_shot and g.player.position.is_equal_approx(g.spawn_point) and find_tap(g,route[0]).is_finite() and (not g.lift_called and g.lift.position==g.LIFT_BOARD if hotel else not g.belt_active and not g.belt_used)
			if not ok: fail("Route or clean restart invariant broken")
			else: quit(0)
			return
		if g.mode in ["crash","end"]:
			if miss_case:
				for i in 270:
					await physics_frame
					if g.mode=="end" and g.menu.page=="Wipeout": break
				var clean: bool = g.menu.page=="Wipeout" and not signature_used and (missed_signature if hotel else not g.belt_used and grips==feature_i)
				var retry:Button
				for child in g.menu.column.find_children("*","Button",true,false):
					if child.text=="Try again": retry=child;break
				if not retry: fail("No Try again after legitimate miss");return
				g.menu.scroller.ensure_control_visible(retry)
				for i in 4: await process_frame
				click(retry.get_global_rect().get_center())
				await physics_frame
				clean = clean and g.mode=="play" and g.waiting_for_first_shot and g.player.position.is_equal_approx(g.spawn_point) and find_tap(g,route[0]).is_finite() and (not g.lift_called and g.lift.position==g.LIFT_BOARD if hotel else not g.belt_used)
				print("%s - missed optional feature > real Wipeout > portrait Try again > untouched stall and reachable opener: %s"%[key(),clean])
				if clean:quit(0)
				else:fail("Failed miss/retry invariant")
				return
			break
		if g.attached:
			var idx := grips-1
			var here := flat(route[idx][1])
			var dest := flat(route[grips][1] if grips<route.size() else g.goal)
			if optional and not hotel and grips==feature_i and not g.belt_used: dest=flat(g.BELT_START)
			var prior := flat(route[idx-1][1] if idx else g.spawn_point)
			var incoming := prior.direction_to(here)
			var outgoing := here.direction_to(dest)
			var proj := (flat(p)-here).dot(incoming)
			var direction := flat(p).direction_to(here+outgoing*maxf(4.0,proj+15.0))
			var right: Vector3 = g.steering_right()
			var steer := clampf((direction*maxf(12.0,flat(g.player.velocity).length())-flat(g.player.velocity)).dot(right)*6.0,-70.0,70.0)
			if miss_case and not hotel and grips==feature_i: steer=-70.0
			drag(Vector2(g.touch_start+steer,g.touch_height+(75.0 if idx==0 else 62.0)))
			var over := 5.2-(1.2 if early and (idx in [2,8] if hotel else idx in [2,8,11]) else 0.0)
			var passed := (flat(p)-flat(g.anchor)).dot(incoming.lerp(outgoing,0.5).normalized())>=over
			if grips==route.size():
				passed = passed and ((p.y>=g.goal.y+2 and g.player.velocity.y>=-1) or g.player.velocity.y>8.0)
			if hotel and grips==route.size() and p.y < g.goal.y-5.0: passed = false
			if optional and hotel and idx==feature_i: passed = roof_dist>24.0
			if miss_case and not hotel and grips==feature_i: passed = proj >= -8.0
			if passed or g.shot_time>4.1:
				if trace: print("release ",grips," p=",p," v=",g.player.velocity)
				touch(Vector2.ZERO,false)
				missed = 0
		elif grips<route.size():
			if optional and not hotel and grips==feature_i and not g.belt_done:
				if trace and tick%12==0: print("belt approach=",p," vel=",g.player.velocity," active=",g.belt_active)
				continue
			if hotel and miss_case and grips==feature_i and missed_signature: continue
			var point := find_tap(g,route[grips])
			if not point.is_finite():
				missed+=1
				if trace and missed%22==0: print("seek ",grips+1," ",p," v=",g.player.velocity)
				continue
			if hotel and miss_case and grips==feature_i:
				# A miss beside the real roof must not call or magnetically attach
				# the lift. Exercise the stock aim-assist radius, not private grip().
				var viewport:=root.get_visible_rect()
				var blank:=Vector2.INF
				for spread in [36.0,52.0,72.0,94.0,126.0]:
					for spoke in 12:
						var at:Vector2=point+Vector2.from_angle(spoke*TAU/12.0)*spread
						if not viewport.grow(-24.0).has_point(at):continue
						var hit:Dictionary=g.aim_hit(at)
						if g.reachable_hit(hit) or not g.lower_surface_catch(hit,at).is_empty():continue
						var empty:=true
						for ring in [1,2]:
							for sample in 8:
								var offset: Vector2=Vector2.from_angle(TAU*sample/8.0)*viewport.size.x*0.025*ring
								if g.reachable_hit(g.aim_hit(at+offset)):empty=false
						if empty:blank=at;break
					if blank.is_finite():break
				if blank.is_finite():
					var count:int=g.missed_shots
					click(blank)
					missed_signature=not g.attached and g.missed_shots==count+1 and not g.lift_called
				if not missed_signature: fail("No truthful near miss beside brass roof");return
				continue
			touch(point,true)
			if g.attached:
				if trace: print("catch ",grips+1," ",route[grips][0]," p=",p)
				grips+=1
				max_reach = maxf(max_reach,g.length_now)
			else: touch(Vector2.ZERO,false)
	fail("%s ended %s p=%s vel=%s grips=%d / %d signature=%s" % [key(),g.mode,g.player.position,g.player.velocity,grips,route.size(),signature_used])
