extends SceneTree
## Stock 390×844 Godot touch replays (no physical iPhone). Optional native captures:
## CRANE_LIFT_SHOTS=<existing directory> godot --fixed-fps 60 --script res://tests/crane_lift_ticket.gd
const COURSE := "res://CraneYard.tscn"
const NORMAL := [Vector2(80,3), Vector2(90,8), Vector2(60,6), Vector2(75,8), Vector2(75,3), Vector2(75,11)]
var errors: Array[String] = []
var shots := OS.get_environment("CRANE_LIFT_SHOTS")
var booms: Array[Node]

func _initialize() -> void:
	if not shots.is_empty() and DisplayServer.get_name() != "headless": RenderingServer.render_loop_enabled = false
	call_deferred("run")

func check(condition: bool, why: String) -> void:
	if not condition: errors.append(why)

func touch(at: Vector2, down: bool) -> void:
	var e := InputEventScreenTouch.new()
	e.index = 0; e.position = at; e.pressed = down
	root.push_input(e, true)

func drag(at: Vector2) -> void:
	var e := InputEventScreenDrag.new()
	e.index = 0; e.position = at
	root.push_input(e, true)

func capture(tag: String) -> void:
	if shots.is_empty() or DisplayServer.get_name() == "headless": return
	RenderingServer.force_draw(false, 0.0)
	root.get_texture().get_image().save_png(shots.path_join("CraneLift-" + tag + ".png"))

func shot(game: Node, face: Node3D, max_reach: float = INF) -> Vector2:
	for offset: Vector3 in [Vector3(0,-1.28,1.2), Vector3(0,-0.2,2.57), Vector3(4,-1.28,1.2), Vector3(-4,-1.28,1.2), Vector3.ZERO]:
		var w := face.to_global(offset)
		if not game.camera.is_position_in_frustum(w): continue
		var p: Vector2 = game.camera.unproject_position(w)
		var hit: Dictionary = game.aim_hit(p)
		if game.reachable_hit(hit) and hit.collider.get_parent() == face:
			# Hold the chosen paint mark until inside the comfortable radius; do
			# not silently substitute a different edge of the broad beam.
			return p if game.player.position.distance_to(hit.position) <= max_reach else Vector2.INF
	return Vector2.INF

func verify_reset(game: Node) -> void:
	var f = game.lift_ticket
	check(not f.ticket_taken and not f.dispatched and not f.spent and not is_instance_valid(f.target), "Stale pickup, spent state or grip after reset")
	check(is_equal_approx(f.cart.position.x, f.HOME_X) and game.waiting_for_first_shot, "Spreader or rider did not return to start")

func replay(g: Node, which: String, steer_to: float, earlier := false) -> void:
	g.restart()
	verify_reset(g)
	var wants_lift := which in ["lift", "early"]
	var wants_ticket := wants_lift or which in ["unused", "retry"]
	var f = g.lift_ticket
	var points := booms.duplicate()
	var tape := NORMAL.duplicate()
	if wants_lift:
		points[3] = f.grip
		points.remove_at(4) # The spare spreader bypasses TWO ordinary catches.
		tape = [Vector2(80,3),Vector2(90,8),Vector2(60,9),Vector2(75,6),Vector2(75,8)]
		if earlier: tape[3].y -= 3.0
	var prev: Vector3 = g.player.position
	var crossing := Vector3.INF
	var count := 0
	var crossed_at := -1
	var used_at := -1
	var settled_at := -1
	var ticket_px := 0.0
	var ticket_preview_time := 0.0
	var grip_px := 0.0
	var grip_preview_time := 0.0
	var caught_at := 0.0
	var maximum_speed := 0.0
	var gate_pic := false
	var grip_pic := false
	var purse: int = g.wallet
	var best: int = g.best_ms
	for tick in 1600:
		await physics_frame
		var now: Vector3 = g.player.position
		if not crossing.is_finite() and prev.z >= f.TICKET.z and now.z < f.TICKET.z:
			crossing = prev.lerp(now, (prev.z - f.TICKET.z)/(prev.z - now.z))
		prev = now
		if f.ticket_taken and crossed_at == -1:
			crossed_at = tick
			check(g.wallet == purse and g.best_ms == best, "Pickup altered currency or PB")
		if f.dispatched and settled_at == -1:
			settled_at = tick
			check(f.cart.position.is_equal_approx(f.BERTH) and f.target.collision_layer == g.PLUNGE_SURFACE_LAYER and f.target.collision_mask == 0, "Early, invisible or solid grip")
		if g.roll_secured:
			if which == "retry": check(false, "Missed flight should have ended in Wipeout"); return
			check(count == points.size(), which + ": incorrect catch count")
			check(f.ticket_taken == wants_ticket and f.spent == wants_lift, which + ": unintended ticket/catch")
			if wants_lift:
				check(caught_at > 20 and caught_at <= 36.0, which + ": high spreader not reached with conservative margin")
				check(used_at - settled_at >= 18 and ticket_preview_time >= 0.5 and grip_preview_time >= 0.3, which + ": decision not visible in time")
				check(ticket_px >= 24 and grip_px >= 30, which + ": tiny screen target")
			check(maximum_speed <= 31.01 and crossing.is_finite(), which + ": speed cap or crossing inconsistent")
			for n in 148: await physics_frame
			check(g.menu.page == "Victory", which + ": no Victory screen")
			var scaled: Vector2 = Vector2(crossing.x-f.TICKET.x, crossing.y-f.TICKET.y) / f.APERTURE
			if which == "near miss": check(scaled.length() > 1.0 and scaled.length() < 1.65, "Near miss was not near the visible edge")
			print("LiftTicket %s: %.2fs; %d grabs; crossing %s (%.2f radii); used reach %.2fm; station %.1fpx for %.2fs; spreader %.1fpx for %.2fs; settled lead %.2fs" % [which,g.race_seconds,count,crossing,scaled.length(),caught_at,ticket_px,ticket_preview_time,grip_px,grip_preview_time,(used_at-settled_at)/60.0 if wants_lift else 0.0])
			return
		if g.mode == "crash" or g.mode == "end":
			if which != "retry": break
			for n in 190: await physics_frame
			check(g.menu.page == "Wipeout" and f.ticket_taken and not f.spent, "A genuine wipeout after collecting was expected")
			var retry_ok := false
			for b in g.menu.find_children("*", "Button", true, false):
				if b.text == "Try again" and b.is_visible_in_tree():
					var center: Vector2 = b.get_global_rect().get_center()
					touch(center, true); touch(center, false)
					retry_ok = true; break
			for n in 3: await physics_frame
			check(retry_ok and g.mode == "play", "Real Try again button did not restart")
			verify_reset(g)
			print("LiftTicket real Wipeout -> Try again restored call plate + empty berth")
			return
		maximum_speed = maxf(maximum_speed, g.player.velocity.length())
		# Only actual unobstructed perspectives from the ordinary chase camera count.
		if now.z < -43 and now.z > -72 and g.camera.is_position_in_frustum(f.TICKET) and g.surface_hit(g.camera.position, f.TICKET, 1).is_empty():
			var a: Vector2 = g.camera.unproject_position(f.TICKET - Vector3.RIGHT * f.APERTURE.x)
			var b: Vector2 = g.camera.unproject_position(f.TICKET + Vector3.RIGHT * f.APERTURE.x)
			if root.get_visible_rect().has_point(a) and root.get_visible_rect().has_point(b):
				ticket_px = maxf(ticket_px, a.distance_to(b)); ticket_preview_time += 1.0 / 60
				if which == "lift" and now.z < -67.5 and not gate_pic:
					capture("1-ticket"); gate_pic = true
		if f.dispatched and not f.spent and now.z > -146 and now.z < -105 and g.camera.is_position_in_frustum(f.BERTH) and g.surface_hit(g.camera.position, f.BERTH, 1).is_empty():
			var a: Vector2 = g.camera.unproject_position(f.BERTH - Vector3.RIGHT * f.BEAM_SIZE.x * 0.5)
			var b: Vector2 = g.camera.unproject_position(f.BERTH + Vector3.RIGHT * f.BEAM_SIZE.x * 0.5)
			if root.get_visible_rect().has_point(a) and root.get_visible_rect().has_point(b):
				grip_px = maxf(grip_px, a.distance_to(b)); grip_preview_time += 1.0/60
				if which == "lift" and now.z < -143 and not grip_pic:
					capture("2-spreader"); grip_pic = true
		if which == "retry" and f.ticket_taken:
			if g.attached: touch(Vector2.ZERO,false)
			continue
		var aim: Vector3 = points[count].global_position if count < points.size() else g.goal - Vector3.RIGHT * 8.0
		# Lead the ring on the second swing. The next drag lines up the visible
		# overhead rail; neither script nor camera teleports or nudges the rider.
		if count == 2 and steer_to < 50 and now.z >= f.TICKET.z: aim.x = steer_to
		if count == 3 and wants_lift: aim = f.BERTH
		if g.attached:
			var sw: Vector2 = tape[count-1]
			var steering := clampf((aim.x-now.x)*2.5-g.player.velocity.x*6,-65,65)
			drag(Vector2(g.touch_start+steering,g.touch_height+sw.x))
			if now.z < g.anchor.z - sw.y or g.shot_time > 3.9: touch(Vector2.ZERO,false)
		elif count < points.size():
			var p := shot(g, points[count], 36.0 if wants_lift and count == 3 else INF)
			if not p.is_finite(): continue
			touch(p, true)
			if not g.attached: touch(p,false); continue
			if count == 3 and wants_lift:
				used_at = tick; caught_at = g.length_now
				check(g.moving_anchor == f.cart and f.spent and f.target.collision_layer == 0, "Expected one real, single-use plunger catch")
			count += 1
	push_error("%s missed at %s (%s), count %d, crossing %s, taken %s, settled %s, spent %s" % [which,g.player.position,g.mode,count,crossing,f.ticket_taken,f.dispatched,f.spent])
	errors.append(which + ": run did not finish")

func run() -> void:
	root.size = Vector2i(390,844)
	if FileAccess.file_exists("user://career.cfg"):
		push_error("Use an isolated XDG_DATA_HOME for real Victory tests"); quit(1); return
	change_scene_to_file(COURSE)
	await scene_changed
	for n in 3: await physics_frame
	var g := current_scene
	g.learned = 2
	var f = g.lift_ticket
	booms = get_nodes_in_group("course_anchors")
	booms.sort_custom(func(a,b): return int(a.get_meta("yard_index")) < int(b.get_meta("yard_index")))
	check(booms.size() == 6 and g.MAX_ROPE_REACH == 40.0, "The original six anchors or rope range changed")
	var c: Vector3 = f.TICKET
	check(f.crosses(c + Vector3.BACK * 16, c + Vector3.FORWARD * 16), "Fast sweep missed ticket centre")
	check(not f.crosses(c + Vector3.FORWARD * 16, c + Vector3.BACK * 16), "Backward sweep accepted")
	check(not f.crosses(c + Vector3.RIGHT * (f.APERTURE.x+0.01) + Vector3.BACK, c + Vector3.RIGHT * (f.APERTURE.x+0.01) + Vector3.FORWARD), "Outside aperture accepted")
	await replay(g, "ordinary", 99)
	await replay(g, "near miss", 9)
	await replay(g, "lift", 16)
	await replay(g, "early", 16, true)
	await replay(g, "unused", 12)
	await replay(g, "retry", 16)
	for msg in errors: push_error(msg)
	quit(0 if errors.is_empty() else 1)
