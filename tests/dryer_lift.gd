extends SceneTree
## Local rescue regression. Start from a controlled missed swing, then use stock
## integration, camera, raycast, and pointer input for the actual recatch.
func _initialize(): call_deferred("run")

func run():
	root.size = Vector2i(390, 844)
	change_scene_to_file("res://GiantBathroom.tscn")
	await scene_changed
	await physics_frame
	var g = current_scene
	g.learned = 2
	g.ready_to_swing()
	g.begin()
	g.waiting_for_first_shot = false
	var lift = g.get_node_or_null("DryerLift")
	if not lift:
		push_error("Missing level-one dryer lift.")
		quit(1)
		return
	for child in lift.get_children():
		if child is CollisionObject3D:
			push_error("Airflow unexpectedly changes collision or aiming.")
			quit(1)
			return
	# A straight non-contact + attached check: preserve the exact input vector.
	g.player.position = Vector3(20.0, -4.0, -450.0)
	g.player.velocity = Vector3(0.0, -7.0, -10.0)
	var entry_velocity: Vector3 = g.player.velocity
	g.attached = true
	lift.before_move(g, 1.0/60.0)
	g.attached = false
	if g.player.velocity != entry_velocity:
		push_error("Dryer interfered with an attached swing.")
		quit(1)
		return
	g.player.position.x = 28.0
	lift.before_move(g, 1.0/60.0)
	if g.player.velocity != entry_velocity:
		push_error("Dryer leaked outside its visible footprint.")
		quit(1)
		return
	# The stronger volume is still low and changes only the vertical component.
	g.player.position = Vector3(20.0, 13.0, -450.0)
	g.player.velocity = Vector3(-1.0, -10.0, -31.0)
	var fast_entry: Vector3 = g.player.velocity
	lift.before_move(g, 1.0 / 60.0)
	if g.player.velocity != fast_entry:
		push_error("Dryer interfered with an ordinary high swing.")
		quit(1)
		return
	g.player.position.y = -5.0
	lift.before_move(g, 1.0 / 60.0)
	if g.player.velocity.x != fast_entry.x or g.player.velocity.z != fast_entry.z or g.player.velocity.y <= fast_entry.y:
		push_error("Dryer did not add strictly local vertical acceleration.")
		quit(1)
		return
	# A/B: same low trajectory and the actual stock camera/aim. With the lift,
	# take the real gold pipe after the fork; with it disabled, the same fall is lost.
	var entries := [
		["original", Vector3(20.0, -4.0, -441.5), Vector3(-2.0, -3.0, -18.0)],
		["quick descent", Vector3(20.0, -5.0, -441.5), Vector3(-1.0, -10.0, -29.0)],
		["outer fast fall", Vector3(23.1, -5.5, -441.5), Vector3(-1.8, -12.0, -33.0)],
		["inner fast fall", Vector3(17.3, -5.0, -441.5), Vector3(0.3, -9.0, -30.0)],
	]
	var failures := 0
	for entry: Array in entries:
		for assisted in [false, true]:
			var result: Dictionary = await replay(g, lift, entry[1], entry[2], assisted)
			print(entry[0], " assisted=", assisted, " ", result)
			if (result.caught != assisted or (not assisted and result.mode != "crash")
					or (assisted and (result.catch_y < 6.0 or result.catch_m > 40.0))):
				push_error("Unexpected rescue outcome for " + String(entry[0]))
				failures += 1
	quit(int(failures > 0))

func replay(g, lift, entry: Vector3, speed: Vector3, assisted: bool) -> Dictionary:
	lift.process_mode = Node.PROCESS_MODE_INHERIT if assisted else Node.PROCESS_MODE_DISABLED
	g.ready_to_swing()
	g.begin()
	g.waiting_for_first_shot = false
	g.player.position = entry
	g.player.velocity = speed
	var peak_y := -100.0
	var nearest := INF
	var caught := false
	var catch_y := -INF
	var catch_m := INF
	for i in 215:
		await physics_frame
		if g.mode != "play": break
		var p: Vector3 = g.player.position
		peak_y = maxf(peak_y, p.y)
		var target := Vector3(4.7, 19.5, -507.0)
		nearest = minf(nearest, p.distance_to(target))
		for offset: Vector2 in [Vector2(4.7, 19.5), Vector2(5.3, 19.5), Vector2(6.0, 20.0), Vector2(5.65, 21.0), Vector2(5.3, 22.0), Vector2(4.0, 20.0), Vector2(4.7, 18.9)]:
			var goal := Vector3(offset.x, offset.y, -507.0)
			if not g.camera.is_position_in_frustum(goal): continue
			var screen: Vector2 = g.camera.unproject_position(goal)
			var hit: Dictionary = g.aim_hit(screen)
			if not g.reachable_hit(hit) or not hit.collider.get_parent().is_in_group("course_anchors"): continue
			if hit.collider.get_parent().position.distance_to(Vector3(0, 20, -507)) > 0.1: continue
			var touch := InputEventScreenTouch.new()
			touch.position = screen
			touch.pressed = true
			root.push_input(touch, true)
			caught = g.attached
			touch.pressed = false
			root.push_input(touch, true)
			if caught:
				catch_y = p.y
				catch_m = p.distance_to(hit.position)
				break
		if caught: break
	return {"peak_y": snappedf(peak_y, 0.01), "min_target_m": snappedf(nearest, 0.01),
		"catch_y": snappedf(catch_y, 0.01) if caught else "-",
		"catch_m": snappedf(catch_m, 0.01) if caught else "-", "caught": caught, "mode": g.mode}
