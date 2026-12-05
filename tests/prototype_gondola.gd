extends SceneTree
const COURSE_PATH := "res://prototypes/AlpineGondolas.tscn"
func _initialize(): call_deferred("run")

func tap(at: Vector2, down: bool) -> void:
	var e := InputEventScreenTouch.new()
	e.position = at
	e.index = 0
	e.pressed = down
	root.push_input(e, true)

func drag(at: Vector2) -> void:
	var e := InputEventScreenDrag.new()
	e.position = at; e.index = 0
	root.push_input(e, true)

func aim(game: Node, target: Array) -> Vector2:
	var c: Vector3 = target[1]
	var size: Vector3 = target[2]
	for dx: float in [0.0, -0.28, 0.28, -0.45, 0.45]:
		for dz: float in [0.0, 0.3, -0.3, 0.45]:
			var w := c + Vector3(dx * size.x, -size.y * .5, dz * size.z)
			if not game.camera.is_position_in_frustum(w): continue
			var pt: Vector2 = game.camera.unproject_position(w)
			var h: Dictionary = game.aim_hit(pt)
			if game.reachable_hit(h) and h.collider.get_parent().name == target[0]:
				return pt
	return Vector2.INF

## Open the actual portrait Levels screen and visible Start button. The save
## fixture contains only a previous Clocktower clear; game gates stay intact.
func launch_from_menu() -> Node:
	change_scene_to_file("res://GiantBathroom.tscn")
	await scene_changed
	for n in 5: await process_frame
	var home = current_scene
	var card: Button = home.menu.find_child("gondolaCourseButton", true, false)
	if card == null or card.disabled: return null
	home.menu.scroller.ensure_control_visible(card)
	for n in 4: await process_frame
	var center := card.get_global_rect().get_center()
	if not home.menu.scroller.get_global_rect().has_point(center): return null
	tap(center,true); tap(center,false)
	for n in range(25):
		await process_frame
		if current_scene != null and current_scene.scene_file_path == COURSE_PATH: break
	var game = current_scene
	if game == null or game.scene_file_path != COURSE_PATH or game.mode != "pullback": return null
	for n in 20: await physics_frame
	tap(Vector2(195, 440),true); tap(Vector2(195,440),false)
	for n in 3: await process_frame
	if game.mode != "ready" or not game.button.is_visible_in_tree(): return null
	center = game.button.get_global_rect().get_center()
	tap(center,true); tap(center,false)
	for n in 12: await physics_frame
	if game.mode != "play" or not game.waiting_for_first_shot or not game.player.position.is_equal_approx(game.spawn_point): return null
	return game

func replay(game: Node, variant: String) -> bool:
	var route: Array = game.prototype_spec().reach_targets.duplicate()
	if variant != "rescue": route.pop_back()
	if variant == "gap": route.remove_at(8) # Pass WestTraverse during the optional icefield coast.
	var catches := 0
	var prior := Vector3.ZERO
	var current := Vector3.ZERO
	var p: Vector3 = game.player.position
	var last_p := p
	var peak := p.y
	var low_x := p.x
	var high_x := p.x
	var length_2d := 0.0
	var launch_point := Vector3.INF
	var descent_speed := 0.0
	var max_reach := 0.0
	var air_ticks := 0
	var optional_gap_ticks := 0
	for tick in 2500:
		await physics_frame
		p = game.player.position
		peak = maxf(peak, p.y)
		low_x = minf(low_x, p.x); high_x = maxf(high_x, p.x)
		length_2d += (p - last_p).slide(Vector3.UP).length()
		last_p = p
		if game.roll_secured:
			var detached := launch_point.distance_to(p)
			print("Alpine ",variant,": ",snappedf(game.race_seconds,.01)," s; ",catches,
				" catches; x ",snappedf(low_x,.1)," to ",snappedf(high_x,.1),
				" m; rider path ",snappedf(length_2d, .1)," m (horizontal); apex ",snappedf(peak,.1),
				" m; last coast ",snappedf(detached,.1)," m; max reach ",snappedf(max_reach,.1),
				" m; ravine air ticks ",optional_gap_ticks)
			if catches != route.size() or not launch_point.is_finite() or descent_speed >= -4.0 or max_reach > 40.01: return false
			if game.route_length < 480.0 or low_x > -25.0 or high_x < 65.0 or length_2d < 490.0: return false
			if detached < (15.0 if variant == "rescue" else 50.0): return false
			if variant == "gap" and optional_gap_ticks < 18: return false
			for n in 150:
				await physics_frame
				if game.mode == "end": break
			return game.mode == "end" and game.menu.page == "Victory" and game.player.position.distance_to(game.touchdown_at) < 1.0
		if game.mode != "play": break
		var v: Vector3 = game.player.velocity
		descent_speed = v.y
		if game.attached:
			var next: Vector3 = route[catches][1] if catches < route.size() else game.goal
			var heading := (next-current).slide(Vector3.UP).normalized()
			var average := (current-prior).slide(Vector3.UP).normalized().lerp(heading,.5).normalized()
			var right := Vector3(-heading.z, 0.0, heading.x)
			var steering := clampf((next-p).dot(right)*4.5 - v.dot(right)*4.5,-70.0,70.0)
			var reel := 78.0
			var offset := 6.0
			var target_name: String = route[catches-1][0]
			if target_name == "WestTraverse":
				reel = 60.0; offset = 1.0
			if variant == "early":
				if target_name == "NeedleTurn": offset = 4.0
				if target_name == "SaddleLift": offset = 5.0
			elif variant == "rescue" and target_name == "RescueLift":
				offset = 2.0
			elif variant == "gap":
				if target_name == "CrownLift":
					reel = 74.0; offset = -4.0
				if target_name == "SaddleLift":
					offset = 8.0; steering -= 44.0
			drag(Vector2(game.touch_start + steering, game.touch_height + reel))
			if (p - current).dot(average) > offset or game.shot_time > 4.0:
				if catches == route.size(): launch_point = p
				tap(Vector2.ZERO, false)
				air_ticks = 0
		elif catches < route.size():
			air_ticks += 1
			if variant == "late" and route[catches][0] == "SaddleLift" and air_ticks < 5: continue
			var point := aim(game,route[catches])
			if not point.is_finite(): continue
			tap(point,true)
			if not game.attached:
				tap(Vector2.ZERO,false)
				continue
			if route[catches][0] == "RavineLift": optional_gap_ticks = air_ticks
			catches += 1; prior = current; current = game.anchor
			max_reach = maxf(max_reach, game.length_now)
	push_error("Alpine %s: lost after %d catches at %s (%s)" % [variant,catches,p,game.mode])
	return false

func run():
	if not preload("res://tests/course_prototype_fixture.gd").unlock_for_replay(self,"gondola"):
		quit(1); return
	# Select Alpine using its real course button, not a pending direct launch.
	remove_meta("launch_selected_level")
	root.size = Vector2i(390,844)
	var variants := PackedStringArray(["nominal","early","late","gap","rescue"])
	if not OS.get_cmdline_user_args().is_empty(): variants = OS.get_cmdline_user_args()
	for variant: String in variants:
		var game := await launch_from_menu()
		if game == null:
			push_error("Could not launch Alpine using the portrait menu and Start.")
			quit(1); return
		var gate: Vector3 = game.goal
		if game.MAX_ROPE_REACH != 40.0 or not game.crossed_free_swing_goal(gate + Vector3(0, 3, 6), gate - Vector3.UP * 0.5) \
				or game.crossed_free_swing_goal(gate - Vector3.UP, gate + Vector3.UP) \
				or game.crossed_free_swing_goal(gate + Vector3(10, 3, 3), gate + Vector3(10, -3, 0)):
			push_error("Lodge must accept a descent inside the gate, not an ascent or side flyby.")
			quit(1); return
		if not await replay(game,variant):
			push_error("Alpine route checks failed: " + variant)
			quit(1); return
	quit(0)
