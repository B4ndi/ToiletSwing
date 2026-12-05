extends SceneTree

## Actual 390×844 portrait tap/drag/release run; no synthetic pose or velocity
## is used. --early/--late probe the original solar jump. --wormhole is the
## optional branch; add --entry-early for another real arc or --pause=N to
## change the number of physics ticks before retapping after the warp.
## --rift-miss takes the original ring miss and catches the regular drum.
## --low-rift threads the amber key and separately enters its lower mouth;
## --late-catch waits 0.70s at that exit and adapts the next solar release.
## --key-locked crosses the lower aperture without the key and regrips.
## --key-retry uses the in-run Restart immediately after picking up the key.
## --captures=/absolute/path writes four actual gameplay frames.
const SCENE := "res://prototypes/OrbitalRestroom.tscn"
var gap_from := 6
var gap_to := 7

var issues: Array[String] = []
var captures_dir := ""

func _initialize():
	call_deferred("run")

func require(ok: bool, issue: String):
	if not ok: issues.append(issue)

func run():
	if not preload("res://tests/course_prototype_fixture.gd").unlock_for_replay(self, "orbit"):
		quit(1)
		return
	root.size = Vector2i(390, 844)
	remove_meta("launch_selected_level")
	if change_scene_to_file("res://GiantBathroom.tscn") != OK:
		push_error("Levels could not open")
		quit(1)
		return
	await scene_changed
	for frame in 4: await process_frame
	var menu = current_scene.menu
	var entry := menu.find_child("orbitCourseButton", true, false) as Button
	if entry == null or entry.disabled:
		push_error("Predecessor clear did not unlock Orbital")
		quit(1)
		return
	menu.scroller.ensure_control_visible(entry)
	for frame in 4: await process_frame
	var center := entry.get_global_rect().get_center()
	require(menu.scroller.get_global_rect().has_point(center), "Orbital menu button outside viewport")
	touch(center, true)
	touch(center, false)
	await scene_changed
	await physics_frame
	var game = current_scene
	require(game.scene_file_path == SCENE, "Orbital menu button launched wrong scene")
	var route: Array = game.TARGETS.duplicate()
	var args := OS.get_cmdline_user_args()
	var key_retry := "--key-retry" in args
	var low := "--low-rift" in args or key_retry
	var locked := "--key-locked" in args
	var miss := "--rift-miss" in args
	var rift := "--wormhole" in args or miss or low or locked
	if rift:
		route[3] = game.RIFT_GRIP
		route.remove_at(4) # use the rift rather than swinging around the outer drum
		gap_from -= 1
		gap_to -= 1
	# Down-drag to reel in while low; ease the drag while rising. Offsets below
	# are measured along each incoming segment, never along the old world-Z axis.
	var releases := [4.0, 4.0, 4.0, 5.0, 6.0, 6.0, 5.0, 5.0, 5.0, 6.0, 6.0, -8.0, 6.0, 6.0, -2.0]
	if rift: releases.remove_at(4)
	var variant := "low-rift" if low else ("wormhole" if rift else "normal")
	var reaction_ticks := 30
	if "--entry-early" in args: releases[2] = 3.5
	if miss: releases[2] = 3.0
	if low:
		releases[2] = 1.5
		if "--late-catch" in args:
			# A delayed recatch changes the incoming angle. Adapt at the solar
			# wing rather than reusing the later release from the nominal tape.
			reaction_ticks = 42
			releases[gap_to] = 0.0
	if locked: releases[2] = 0.0
	for flag in args:
		if flag.begins_with("--pause="): reaction_ticks = clampi(int(flag.get_slice("=", 1)), 1, 90)
		if flag.begins_with("--entry-release="): releases[2] = float(flag.get_slice("=", 1))
		if flag.begins_with("--captures="): captures_dir = flag.trim_prefix("--captures=")
	if "--early" in OS.get_cmdline_user_args():
		variant = "early"
		releases[gap_from] = 4.5
	elif "--late" in OS.get_cmdline_user_args():
		variant = "late"
		releases[gap_from] = 6.0
	require(game.mode == "pullback", "menu entry did not start the course intro")
	require(game.route_length >= 640 and game.route_length >= game.spawn_point.distance_to(game.goal) * 1.2,
		"station rim no longer winds around the station")
	for tick in 670:
		if game.mode == "ready": break
		await physics_frame
	require(game.mode == "ready" and game.title.text == "Orbital Restroom", "intro did not reach the right Start card")
	var start: Vector2 = game.button.get_global_rect().get_center()
	touch(start, true)
	await process_frame
	touch(start, false)
	await physics_frame
	require(game.mode == "play", "portrait touch on Start did not begin play")
	var middle: Vector3 = (Vector3(route[gap_from][1]) + Vector3(route[gap_to][1])) * 0.5
	var empty_bay: Dictionary = game.surface_hit(middle + Vector3.UP * 30, middle - Vector3.UP * 70, 1 | game.PLUNGE_SURFACE_LAYER)
	require(empty_bay.is_empty(), "open bay gained an imaginary grip or floor")
	verify_portal_bounds(game)
	verify_key_bounds(game)
	var initial: Vector3 = game.player.position
	await physics_frame
	require(game.player.position == initial and game.player.velocity.is_zero_approx(), "spawn moved before first tap")
	var gap_visible_frames := 0
	var gap_total_frames := 0
	var gap_tick := -1
	var gap_start := Vector3.INF
	var gap_verified := false
	var catches := 0
	var min_x := 0.0
	var max_x := 0.0
	var grace := 0
	var warps := 0
	var warp_tick := -200
	var last_pos := initial
	var closest_rift := INF
	var previous_velocity := Vector3.ZERO
	var previous_time := 0.0
	var reachable_exit_frames := 0
	var missed_ring := false
	var recovered_miss := false
	var trace := "--trace" in args
	var key_picks := 0
	var last_key_state: int = game.rift_key_state
	var key_visible_frames := 0
	var low_gate_visible_frames := 0
	var crossed_locked := false
	var captured_approach := false
	var capture_after := -1
	for tick in 2400:
		await physics_frame
		if game.roll_secured: break
		if game.mode != "play": break
		var pos: Vector3 = game.player.position
		min_x = minf(min_x,pos.x)
		max_x = maxf(max_x,pos.x)
		var velocity: Vector3 = game.player.velocity
		closest_rift = minf(closest_rift, pos.distance_to(game.MOUTH))
		if game.rift_key_state == game.KeyState.AVAILABLE and game.camera.is_position_in_frustum(game.RIFT_KEY):
			var view: Rect2 = game.get_viewport().get_visible_rect()
			var key_on_screen: Vector2 = game.camera.unproject_position(game.RIFT_KEY)
			if view.grow(-12.0).has_point(key_on_screen) and pos.distance_to(game.RIFT_KEY) < 35.0:
				key_visible_frames += 1
				if low and not captured_approach and pos.distance_to(game.RIFT_KEY) < 23.0:
					screenshot("01-key_approach")
					captured_approach = true
		if game.rift_key_state == game.KeyState.ARMED:
			if last_key_state != game.KeyState.ARMED:
				key_picks += 1
				if trace: print("KEY ", pos, " v=", velocity)
				require(game.portal_visuals.keyed_entry.visible and not game.portal_visuals.locked_entry.visible and not game.portal_visuals.key_mesh.visible, "pickup did not reveal only the primed rift")
				screenshot("02-key_armed")
				if key_retry:
					touch(Vector2.ZERO, false)
					var restart_at: Vector2 = game.restart_button.get_global_rect().get_center()
					touch(restart_at, true)
					touch(restart_at, false)
					await physics_frame
					verify_retry(game, initial)
					print("Orbital armed key reset via portrait Restart")
					finish_test()
					return
			if game.camera.is_position_in_frustum(game.LOW_MOUTH) and game.get_viewport().get_visible_rect().grow(-12.0).has_point(game.camera.unproject_position(game.LOW_MOUTH)):
				low_gate_visible_frames += 1
		last_key_state = game.rift_key_state
		if last_pos.distance_to(pos) > 8.0:
			warps += 1
			warp_tick = tick
			if trace: print("WARP ", last_pos, " -> ", pos, " v=", velocity)
			require(game.used_wormhole and not game.attached and not game.rope.visible and game.held == -2,
				"old rope or touch survived the wormhole")
			require(absf(velocity.length() - previous_velocity.length()) < 1.1 and absf(velocity.y - previous_velocity.y) < 0.80,
				"wormhole added/dropped momentum or inverted the rider")
			require(game.race_seconds > previous_time and game.race_seconds - previous_time < 0.05 and not game.roll_secured,
				"transfer skipped the clock or collected the finish")
			require(game.camera.position.distance_to(pos) < 13 and game.chase.arc[0].distance_to(pos) < 0.1,
				"camera or predicted arc got left at the entry")
			require(game.used_low_rift == low, "selected wrong aperture; violet cannot route to amber exit")
			if low:
				require(game.rift_key_state == game.KeyState.SPENT and game.portal_visuals.keyed_exit.visible, "key did not spend once at the selected mouth")
				require(pos.distance_to(game.LOW_EXIT) <= game.LOW_THROAT + 0.8 and pos.distance_to(game.EMERGENCE) > 15.0,
					"new rift used the stock exit or spawned too far outside its own exit")
				screenshot("03-underdrum_exit")
				capture_after = tick + 28
			touch(Vector2.ZERO, false) # release the actual old finger before tapping again
		elif locked and catches == 4 and not crossed_locked:
			if game.low_rift_intersection(last_pos, pos).is_finite():
				crossed_locked = true
				require(not game.used_wormhole and game.rift_key_state != game.KeyState.ARMED and game.attached,
					"the locked aperture warped, gave the key, or detached")
				touch(Vector2.ZERO, false)
				route[4] = game.TARGETS[3]
		elif miss and catches == 4 and not missed_ring:
			# Cross the ring's plane below its aperture, then choose the old drum.
			if (last_pos - game.MOUTH).dot(game.IN_DIR) <= 0 and (pos - game.MOUTH).dot(game.IN_DIR) > 0:
				missed_ring = true
				require(not game.used_wormhole and game.attached, "a low miss forced a transfer or a detach")
				touch(Vector2.ZERO, false)
				route[4] = game.TARGETS[3]
		if low and tick == capture_after: screenshot("04-visible_recatch")
		if rift and warps > 0 and catches == 4:
			var followup := find_tap(game, game.TARGETS[5], 38.0)
			var view: Rect2 = game.get_viewport().get_visible_rect()
			var inside := view.has_point(followup)
			if low:
				inside = view.grow(-10.0).has_point(followup) and followup.y > 81.0
			if followup.is_finite() and inside:
				reachable_exit_frames += 1
		last_pos = pos
		previous_velocity = velocity
		previous_time = game.race_seconds
		var target: Vector3 = route[catches][1] if catches < route.size() else game.goal
		if game.attached:
			var index := catches - 1
			if index < 0: continue
			var relative_steer: Vector3 = game.steering_right()
			var steer_to := Vector3(target.x - pos.x, 0, target.z - pos.z).normalized()
			var desired_velocity := steer_to * maxf(15.0, Vector2(velocity.x, velocity.z).length())
			var aim := clampf((desired_velocity - velocity).dot(relative_steer) * 5.8, -65.0, 65.0)
			var reel_amount := 63.0
			if index > 0:
				reel_amount = clampf(((game.anchor.y - 16.0) - pos.y) * 1.5 - velocity.y * 1.8 + 45.0, -35.0, 84.0)
			drag(Vector2(game.touch_start + aim, game.touch_height + reel_amount))
			var incoming := Vector3(route[index][1]) - (Vector3(route[index - 1][1]) if index > 0 else initial)
			incoming.y = 0.0
			var projected := (pos - Vector3(route[index][1])).dot(incoming.normalized())
			if index == gap_from:
				gap_total_frames += 1
				var visible: bool = game.camera.is_position_in_frustum(target)
				if visible:
					var view: Rect2 = game.get_viewport().get_visible_rect()
					var coord: Vector2 = game.camera.unproject_position(target) / view.size
					visible = coord.x > 0.04 and coord.x < 0.96 and coord.y > 0.10 and coord.y < 0.90
				var hit: Dictionary = game.surface_hit(game.camera.position, target, 1 | game.PLUNGE_SURFACE_LAYER)
				if visible and not hit.is_empty() and hit.collider.get_parent().name == route[gap_to][0]:
					gap_visible_frames += 1
				else:
					gap_visible_frames = 0
			var offset: float = releases[index]
			# If this swing bottoms out below the spar, carry into the upswing.
			if route[index][0] == "ReturnSpar" and pos.y < 6.0 and velocity.y < 9.35:
				offset = maxf(offset, -2.0)
			if projected > offset or game.shot_time > 3.7:
				if index == gap_from:
					gap_tick = tick
					gap_start = pos
					require(velocity.y > 2.0 and Vector2(velocity.x,velocity.z).length() > 16.0, "bay departure did not preserve rising forward momentum")
					print("Gap release projection=%.2f; clear preview %d frames from %d" % [projected,gap_visible_frames,gap_total_frames])
					require(gap_visible_frames >= 30, "solar landing was not visible before release")
				if trace: print("Release ", route[index][0], " p=", pos, " v=", velocity)
				touch(Vector2.ZERO, false)
		elif catches < route.size():
			if rift and tick - warp_tick < reaction_ticks: continue
			var limit := 38.0 if catches == gap_to else 40.0
			if rift and catches == gap_to and tick - gap_tick < 33: continue
			var tap := find_tap(game, route[catches], limit)
			if not tap.is_finite(): continue
			touch(tap, true)
			if not game.attached:
				grace += 1
				touch(Vector2.ZERO, false)
				continue
			var length: float = game.anchor.distance_to(pos)
			if trace: print("Catch ", route[catches][0], " p=", pos, " v=", velocity, " rope=", length)
			if catches == gap_to:
				var coast := float(tick - gap_tick) / 60
				var forward := Vector2(gap_start.x - pos.x, gap_start.z - pos.z).length()
				require(gap_tick >= 0 and coast >= 0.35 and forward >= 10.0, "exterior transfer lacks a proper detached coast")
				require(length < 38.1 and Vector2(velocity.x,velocity.z).length() > 12.0, "exterior recatch lacks reserve rope/forward speed")
				gap_verified = true
				print("Orbital coast %.2fs, %.2fm forward, %.2fm recatch" % [coast, forward, length])
			catches += 1
			if (miss and missed_ring or locked and crossed_locked) and catches == 5 and game.attached:
				recovered_miss = true
				break
	if locked:
		require(crossed_locked and recovered_miss and warps == 0 and key_picks == 0,
			"locked aperture was not deliberately crossed and recovered")
		print("Orbital locked low rift: no key or warp, standard regrab=", recovered_miss)
		finish_test()
		return
	if miss:
		require(missed_ring and recovered_miss and warps == 0 and key_picks == 0 and not game.used_wormhole,
			"did not miss the ring, then re-grab the normal drum from actual input")
		print("Orbital low miss: no warp; caught standard drum=", recovered_miss)
		finish_test()
		return
	if low:
		require(key_picks == 1 and key_visible_frames >= 30 and low_gate_visible_frames >= 20,
			"key or second mouth had unclear portrait approach (%d key, %d gate frames, %d pickups)" % [key_visible_frames, low_gate_visible_frames, key_picks])
		print("Rift Key: %d visible approach frames; lower gate visible %d frames" % [key_visible_frames, low_gate_visible_frames])
	else:
		require(key_picks == 0, "the stock route collected the key")
	if rift:
		require(reachable_exit_frames >= reaction_ticks, "next grip was not in sight and touch-reachable throughout the reaction window")
	else:
		require(closest_rift > game.THROAT + 1.5, "standard route brushes the wormhole")
	print("Wormhole count %d; next grip in view/reach %d frames; closest mouth %.2fm" % [warps, reachable_exit_frames, closest_rift])
	require(warps == (1 if rift else 0), "wrong wormhole count")
	require(game.roll_secured, "playtest failed after %d catches (rejected %d), %s at %s" % [catches, grace, game.mode, game.player.position])
	require(gap_verified, "did not verify the exterior transfer")
	require(min_x < -73 and max_x > 60, "tour did not play opposite faces of the station")
	require(catches == route.size(), "finished without playing the authored beats")
	if game.roll_secured:
		print("Orbital %s WIN %.2fs, %d catches" % [variant, game.race_seconds, catches])
		for tick in 160:
			await physics_frame
			if game.mode == "end": break
		require(game.mode == "end", "victory screen did not appear")
		require(game.race_seconds >= (22.0 if low else 24.0), "route duration collapsed back to short prototype")
		if low:
			var replay: Button
			for button: Button in game.menu.find_children("*", "Button", true, false):
				if button.is_visible_in_tree() and button.text == "Play again":
					replay = button
					break
			require(replay != null, "victory card lacks a real Retry button")
			if replay != null:
				game.menu.scroller.ensure_control_visible(replay)
				for frame in 4: await process_frame
				var at := replay.get_global_rect().get_center()
				touch(at, true)
				touch(at, false)
				await physics_frame
		else:
			game.restart()
		verify_retry(game, initial)
	finish_test()

func verify_retry(game, initial: Vector3):
	var visuals: Node3D = game.portal_visuals
	require(not game.used_low_rift and game.rift_key_state == game.KeyState.AVAILABLE
		and visuals.key_mesh.visible and visuals.locked_entry.visible and not visuals.keyed_entry.visible
		and not visuals.keyed_exit.visible and is_zero_approx(visuals.keyed_pulse),
		"retry left key, a cue, or spent route state active")
	require(not game.used_wormhole and not game.portal_armed and not visuals.armed and is_zero_approx(visuals.transit_pulse),
		"retry did not reset the wormhole")
	require(game.mode == "play" and game.player.position.is_equal_approx(initial) and not game.attached and not game.roll_secured,
		"retry did not restore initial state")

func finish_test():
	for issue in issues: push_error(issue)
	quit(0 if issues.is_empty() else 1)

func verify_portal_bounds(game):
	var p: Vector3 = game.MOUTH
	var dir: Vector3 = game.IN_DIR
	var side: Vector3 = dir.cross(Vector3.UP)
	var margin: Vector3 = side * (game.THROAT + 0.25)
	require(game.portal_intersection(p - dir * 50.0, p + dir * 50.0).is_equal_approx(p), "fast body tunneled through the middle")
	require(not game.portal_intersection(p + dir, p - dir).is_finite(), "back entry teleported")
	require(not game.portal_intersection(p - dir * 2, p - dir).is_finite(), "near approach teleported before crossing")
	require(not game.portal_intersection(p + margin - dir * 50, p + margin + dir * 50).is_finite(), "wide pass teleported")
	require(not game.portal_intersection(p + Vector3.UP * game.THROAT - dir, p + Vector3.UP * game.THROAT + dir).is_finite(), "rim graze teleported")
	require(not game.portal_intersection(game.EMERGENCE - game.OUT_DIR, game.EMERGENCE + game.OUT_DIR).is_finite(), "exit could cause a teleport loop")
	require(game.portal_visuals.find_children("*", "CollisionObject3D", true, false).is_empty(), "visual-only portal acquired a collision/aim surface")
	game.portal_visuals.play_transit()
	game.portal_visuals.reset_visuals()
	require(is_zero_approx(game.portal_visuals.transit_pulse) and not game.portal_visuals.armed, "old VFX burst survived reset")

func verify_key_bounds(game):
	var direction: Vector3 = game.IN_DIR
	for name in [&"rift_key_intersection", &"low_rift_intersection"]:
		var pickup: bool = name == &"rift_key_intersection"
		var center: Vector3 = game.RIFT_KEY if pickup else game.LOW_MOUTH
		var radius: float = game.KEY_RADIUS if pickup else game.LOW_THROAT
		var a := center - direction * 50.0
		var b := center + direction * 50.0
		var head: Vector3 = game.call(name, a, b)
		var tail: Vector3 = game.call(name, b, a)
		var outside: Vector3 = game.call(name, a + Vector3.UP * radius, b + Vector3.UP * radius)
		require(head.is_equal_approx(center), "%s fast sweep tunneled" % name)
		require(not tail.is_finite(), "%s crossed backwards" % name)
		require(not outside.is_finite(), "%s rim graze activated" % name)
	require(game.portal_visuals.find_children("*", "CollisionObject3D", true, false).is_empty(), "key or low rift registered as an aim target")
	require(game.rift_key_state == game.KeyState.AVAILABLE and not game.portal_visuals.keyed_entry.visible, "appearing near the key or sweeping an aim ray activated it")

func screenshot(tag: String):
	if captures_dir.is_empty() or DisplayServer.get_name() == "headless": return
	RenderingServer.force_draw(false)
	var image := root.get_texture().get_image()
	if image != null and not image.is_empty():
		image.save_png(captures_dir.path_join(tag + ".png"))

func touch(position: Vector2, pressed: bool):
	var event := InputEventScreenTouch.new()
	event.position = position
	event.pressed = pressed
	root.push_input(event, true)

func drag(position: Vector2):
	var event := InputEventScreenDrag.new()
	event.position = position
	root.push_input(event, true)

func find_tap(game, datum: Array, limit: float) -> Vector2:
	var center: Vector3 = datum[1]
	var scale: Vector3 = datum[2]
	for tx in [0.0, -0.27, 0.27, -0.44, 0.44]:
		for tz in [0.0, 0.30, -0.30, 0.44]:
			for ty in [-0.49, 0.0]:
				var marker := center + scale * Vector3(tx, ty, tz)
				if not game.camera.is_position_in_frustum(marker): continue
				var tap: Vector2 = game.camera.unproject_position(marker)
				var hit: Dictionary = game.aim_hit(tap)
				if not game.reachable_hit(hit) or game.player.position.distance_to(hit.position) > limit: continue
				if hit.collider.get_parent().name == datum[0]: return tap
	return Vector2.INF
