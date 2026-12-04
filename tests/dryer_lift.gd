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
	# A/B: same low trajectory and the actual stock camera/aim. With the lift,
	# take the real gold pipe after the fork; with it disabled, the same fall is lost.
	for assisted in [false, true]:
		lift.process_mode = Node.PROCESS_MODE_INHERIT if assisted else Node.PROCESS_MODE_DISABLED
		g.ready_to_swing()
		g.begin()
		g.waiting_for_first_shot = false
		g.player.position = Vector3(20.0, -4.0, -441.5)
		g.player.velocity = Vector3(-2.0, -3.0, -18.0)
		var peak_y := -100.0
		var caught := false
		for i in 215:
			await physics_frame
			if g.mode != "play":
				break
			var p: Vector3 = g.player.position
			peak_y = maxf(peak_y, p.y)
			var target := Vector3(4.7, 19.5, -507.0)
			var hit: Dictionary = g.aim_hit(g.camera.unproject_position(target))
			if i % 12 == 0 and OS.get_cmdline_user_args().has("--trace"):
				print(assisted, " ", i, " pos=", p, " v=",g.player.velocity," vis=",g.camera.is_position_in_frustum(target), " hit=", hit.get("position"))
			if not g.camera.is_position_in_frustum(target) or not g.reachable_hit(hit):
				continue
			if not hit.collider.get_parent().is_in_group("course_anchors"):
				continue
			if hit.collider.get_parent().position.distance_to(Vector3(0, 20, -507)) > 0.1:
				continue
			g.pointer_down(g.camera.unproject_position(target), 0)
			if g.attached:
				caught = true
				break
		print("Dryer rescue ", assisted, " best Y=", peak_y, " caught=", caught, " mode=", g.mode, " pos=", g.player.position)
		if caught != assisted or (not assisted and g.mode != "crash"):
			quit(1)
			return
	quit(0)
