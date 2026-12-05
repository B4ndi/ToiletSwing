extends "res://tests/expansion_pin_museum_driver.gd"
## Real portrait touch throughout, through the release scene. --normal,
## --painting, --both, --near, --decline, --late, --wipe test independent choices.
## For native frames, use --capture-dir=/path with a graphical display.
func course_key() -> String: return "museum"

func _bad(why: String):
	push_error(why)
	quit(1)

# Finish normally before shutting down the audio device; a fast native replay
# otherwise exits while the game's looping wind stream is still being mixed.
func _finish(g):
	g.wind.stop()
	g.queue_free()
	await process_frame
	await process_frame
	if DisplayServer.get_name()!="headless": OS.delay_msec(100)
	quit(0)

func _rung_is_solid(g) -> bool:
	var spot: Vector3 = g.STAFF_RUNG[1]
	var ray: Dictionary = g.surface_hit(spot+Vector3.UP*2.3,spot-Vector3.UP*2.3,1|g.PLUNGE_SURFACE_LAYER)
	return not ray.is_empty() and ray.collider==g.ladder_body

func _aperture_contract(g) -> bool:
	var c: Vector3=g.HALL_PASS
	var dz:=Vector3.BACK*48.
	if not g.crosses_hall_pass(c+dz,c-dz) or g.crosses_hall_pass(c-dz,c+dz): return false
	for offset: Vector2 in [Vector2(4.18,0),Vector2(-3.85,0),Vector2(3.9,2.9),Vector2(0,3.4)]:
		var p:=c+Vector3(offset.x,offset.y,0)
		if g.crosses_hall_pass(p+dz,p-dz): return false
	return not g.crosses_hall_pass(c+dz,c+dz) and not g.crosses_hall_pass(c+dz,c+dz*.1)

func play():
	var key:=course_key()
	if not preload("res://tests/course_prototype_fixture.gd").unlock_for_replay(self,key): quit(1); return
	root.size=Vector2i(390,844)
	var g=preload("res://expansion/Museum.tscn").instantiate()
	root.add_child(g); current_scene=g
	for i in 690:
		await physics_frame
		if g.mode=="ready": break
	if g.mode!="ready": _bad("No real course card"); return
	g.button.pressed.emit()
	for i in 8: await physics_frame
	var args:=OS.get_cmdline_user_args()
	var themed := not ("--normal" in args or "--painting" in args)
	var near := "--near" in args
	var both := "--both" in args
	var painting := "--painting" in args or both
	var want_pass := themed and not near
	var take_ladder := want_pass and not "--decline" in args
	var delayed := "--late" in args
	var wipe := "--wipe" in args
	var line: Array=g.TARGETS.duplicate()
	if painting: line=line.slice(0,9)+g.BEHIND+line.slice(13)
	if take_ladder: line[line.find(g.TARGETS[15])]=g.STAFF_RUNG
	if not _aperture_contract(g) or _rung_is_solid(g) or not g.ticket.visible or g.staff_ladder.visible:
		_bad("Ticket, rung or directional aperture incorrect before play"); return
	var previous: Vector3=g.player.position
	var previous_collect:=false; var first_cross:=Vector3.INF
	var catches:=0; var idle:=0; var took_rung:=false
	var pass_look:=0; var ladder_look:=0; var off_to_wipe:=false
	var rung_reach:=0.; var pass_count:=0; var distance:=0.
	var wallet_at_start: int=g.wallet
	for frame in 3500:
		await physics_frame
		var pos: Vector3=g.player.position
		if pos.z<-293 and pos.z>-319 and g.camera.is_position_in_frustum(g.HALL_PASS):
			pass_look+=1
			if pos.z<-301: snap("ticket_approach")
			if pos.z<-309: snap("ticket_near")
		if g.ladder_drop>=1.0 and not took_rung and g.camera.is_position_in_frustum(g.STAFF_RUNG[1]):
			ladder_look+=1
			if pos.z<-329: snap("ladder_choice")
		if took_rung and pos.z<-344: snap("staff_crossing")
		if took_rung and catches==line.size() and g.attached and pos.z<-375: snap("rejoined_last_exhibit")
		if previous.z>=g.HALL_PASS.z and pos.z<g.HALL_PASS.z:
			first_cross=previous.lerp(pos,inverse_lerp(previous.z,pos.z,g.HALL_PASS.z))
		distance+=flat(pos-previous).length()
		previous=pos
		if g.hall_pass and not previous_collect:
			pass_count+=1
			if g.wallet!=wallet_at_start or g.ticket.visible:
				_bad("Hall Pass changed coins or did not tear off");return
			if wipe:
				touch(Vector2.ZERO,false)
				off_to_wipe=true
		previous_collect=g.hall_pass
		if off_to_wipe:
			if g.mode=="end":
				if g.menu.page!="Wipeout" or not g.hall_pass:
					_bad("Expected a normal Wipeout after actually collecting"); return
				var retried:=false
				for b: Button in g.menu.find_children("*","Button",true,false):
					if b.visible and b.text=="Try again": b.pressed.emit(); retried=true; break
				for j in 3: await physics_frame
				if not retried or not g.waiting_for_first_shot or g.hall_pass or g.ladder_drop!=0.0 or _rung_is_solid(g) or not g.ticket.visible or g.staff_ladder.visible:
					_bad("Dirty pass/rung after Wipeout > Try again"); return
				print("MUSEUM pass collected by touch; Wipeout > Try again cleared ticket, target, and flag")
				await _finish(g); return
			continue
		if g.roll_secured:
			var ok: bool=g.hall_pass==want_pass and took_rung==take_ladder and pass_count==(1 if want_pass else 0)
			ok=ok and g.gallery_unsealed==painting and g.crossed_open_gallery==painting
			ok=ok and catches==line.size() and first_cross.is_finite() and pass_look>=5
			ok=ok and _rung_is_solid(g)==want_pass
			if take_ladder: ok=ok and ladder_look>=4 and rung_reach<=40.0001
			if near:
				var nearest:=INF; var sweep:=Vector2(first_cross.x-g.HALL_PASS.x,first_cross.y-g.HALL_PASS.y)
				for i in g.pass_polygon.size():
					var foot:=Geometry2D.get_closest_point_to_segment(sweep,g.pass_polygon[i],g.pass_polygon[(i+1)%g.pass_polygon.size()])
					nearest=minf(nearest,foot.distance_to(sweep))
				print("actual near-miss ",snappedf(nearest,.001),"m outside ticket ink")
				ok=ok and nearest<0.55
			var result="painting+ladder" if both else ("painting" if painting else ("public" if not themed else ("near" if near else ("ladder" if take_ladder else "decline"))))
			print("MUSEUM ",result," Victory ",snappedf(g.race_seconds,.01),"s; ",catches," grips; ",snappedf(distance,.1),"m; pass=",pass_count," rung=",took_rung," rungReach=",snappedf(rung_reach,.01)," visible ticket/ladder ticks=",pass_look,"/",ladder_look," crossing=",first_cross)
			for j in 155: await physics_frame
			ok=ok and g.menu.page=="Victory"
			g.restart()
			for j in 3: await physics_frame
			ok=ok and g.waiting_for_first_shot and not g.hall_pass and g.ladder_drop==0.0 and g.ticket.visible and not g.staff_ladder.visible and not _rung_is_solid(g)
			if not ok: _bad("Route, gate, sightline, or restart contract failed"); return
			await _finish(g); return
		if g.mode in ["end","crash"]: break
		if g.attached:
			var idx:=catches-1
			var target:=flat(line[idx][1])
			var incoming:=flat(line[idx-1][1] if idx else g.spawn_point).direction_to(target)
			var outgoing:=target.direction_to(flat(line[catches][1] if catches<line.size() else g.goal))
			var along: float=(flat(pos)-target).dot(incoming)
			var want:=flat(pos).direction_to(target+outgoing*maxf(4,along+15.))
			var vel:=flat(g.player.velocity)
			var steer:=clampf((want*maxf(12.,vel.length())-vel).dot(g.steering_right())*6.,-70,70)
			var reel:=75. if idx==0 else 62.
			var release_distance:=5.2
			if both:
				if line[idx][0] in ["MasterworksBeam","ArchiveCrown"]:
					reel=95.; release_distance+=2.0
				if line[idx][0]=="ArchiveCrown": steer=clampf(steer-35.,-70,70)
			elif themed:
				if line[idx][0] in ["UpperStacks","ArchiveCrown"]: reel=45.
				if line[idx][0]=="ArchiveCrown": steer=clampf(steer+(22. if near else 50.),-70,70)
			drag(Vector2(g.touch_start+steer,g.touch_height+reel))
			var release: bool=(flat(pos)-flat(g.anchor)).dot(incoming.lerp(outgoing,.5).normalized())>=release_distance
			if catches==line.size():
				release=release and ((pos.y>=g.goal.y+2.0 and g.player.velocity.y>=-1.0) or g.player.velocity.y>8.)
			if release or g.shot_time>3.8:
				touch(Vector2.ZERO,false); idle=0
		elif catches<line.size():
			idle+=1
			if delayed and line[catches][0]==g.STAFF_RUNG[0] and idle<=5: continue
			var tap:=pick(g,line[catches])
			if not tap.is_finite(): continue
			touch(tap,true)
			if not g.attached: touch(Vector2.ZERO,false); continue
			if line[catches][0]==g.STAFF_RUNG[0]:
				if not g.hall_pass or not _rung_is_solid(g):
					_bad("Attached to locked ladder"); return
				took_rung=true; rung_reach=g.length_now
			catches+=1
	_bad("Rider stopped at %s: %s / %s; pass=%s rung=%s" % [g.player.position,catches,line.size(),g.hall_pass,took_rung])
