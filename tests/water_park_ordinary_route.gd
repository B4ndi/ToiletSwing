extends SceneTree
## Complete outer Water Park lap with real portrait input. No shortcut, warp, or camera override.

const ROUTE := [
	Vector3(0,27,-25), Vector3(0,28,-105), Vector3(0,27,-185), Vector3(0,27,-265),
	Vector3(20,27,-315), Vector3(65,28,-340), Vector3(110,27,-340), Vector3(155,28,-340),
	Vector3(214,27,-310), Vector3(240,27,-265), Vector3(247,32,-188), Vector3(231,25,-111), Vector3(230,21,-76), Vector3(240,27,-25),
]
const DRAG := [
	Vector3(140,65,0), Vector3(120,100,0), Vector3(104,100,0), Vector3(110,100,30), Vector3(85,80,0),
	Vector3(114,100,-25), Vector3(94,80,-24), Vector3(82,100,70), Vector3(111,90,50), Vector3(90,80,0),
	Vector3(85,80,50), Vector3(100,90,0), Vector3(85,85,-25), Vector3(90,80,0)
]

func _initialize(): call_deferred("run")

func shot(g, target: Vector3) -> Vector2:
	for dy in [0,-3,3,-5,5,-8,8]:
		for dx in [0,-3,3,-6,6,-9,9,13,-13]:
			var probe := target + Vector3(dx, dy, 0)
			if not g.camera.is_position_in_frustum(probe): continue
			var p: Vector2 = g.camera.unproject_position(probe)
			var hit: Dictionary = g.aim_hit(p)
			if g.reachable_hit(hit) and absf(hit.position.z - target.z) < 10 and absf(hit.position.x - target.x) < 17 and hit.position.y > 18.0:
				return p
	return Vector2.INF

var shotdir := OS.get_environment("PARK_VIEWS")
func save_picture(title: String):
	if shotdir.is_empty() or DisplayServer.get_name()=="headless": return
	RenderingServer.force_draw(false, 0.0)
	root.get_texture().get_image().save_png(shotdir.path_join(title+".png"))

func touch(p: Vector2, down: bool):
	var e := InputEventScreenTouch.new()
	e.pressed = down
	e.position = p
	root.push_input(e,true)

func drag(p: Vector2):
	var e := InputEventScreenDrag.new()
	e.position = p
	root.push_input(e,true)

func run():
	root.size = Vector2i(390,844)
	change_scene_to_file("res://WaterPark.tscn")
	await scene_changed
	await physics_frame
	var g = current_scene
	g.learned = 2
	g.restart()
	await physics_frame
	for i in ROUTE.size():
		var target: Vector3 = ROUTE[i]
		var reach_point := Vector2.INF
		var min_range: float = INF
		var tick := 0
		for ticks in 160:
			tick = ticks
			min_range = minf(min_range, g.player.position.distance_to(target))
			if (i != 7 or g.player.position.x >= 118.0) and (i != 8 or g.player.position.x >= 174.0):
				reach_point = shot(g, target)
			if reach_point.is_finite() or g.mode != "play": break
			await physics_frame
		if not reach_point.is_finite():
			print("FAIL ", i+1, " target=", target, " rider=", g.player.position, " velocity=", g.player.velocity, " min range=", min_range, " mode=", g.mode, " slide=", g.get("slide_shortcut"))
			quit(1)
			return
		touch(reach_point,true)
		if not g.attached:
			print("FAIL input ignored at ", reach_point)
			quit(1)
			return
		print("CATCH ", i+1, " wait ", tick, " pos=",g.player.position," vel=",g.player.velocity," anchor=",g.anchor)
		var cfg: Vector3 = DRAG[i]
		if i == 10 and "--early-return" in OS.get_cmdline_user_args(): cfg.x -= 1.0
		# Coming in low from inside the lane line, let the final shower go
		# on approach rather than firing high past the finish dock.
		if i == ROUTE.size()-1 and g.player.position.x < 225.0: cfg.x -= 18.0
		var end_point := reach_point + Vector2(cfg.z,cfg.y)
		for hold in int(cfg.x):
			if hold == 0: save_picture("%02d_grip"%i)
			if hold == 30: save_picture("%02d_fly"%i)
			await physics_frame
			drag(end_point)
			if g.mode != "play" or (i == 0 and g.player.position.z < -30.0): break
		touch(end_point,false)
		print("LETGO ", i+1, " pos=",g.player.position," vel=",g.player.velocity)
		if g.mode != "play":
			push_error("Park run ended before completing the outer lap")
			quit(1)
			return
	for j in 200:
		await physics_frame
		if g.roll_secured or g.mode != "play": break
	var captured: bool = g.roll_secured
	var shortcut = g.get("slide_shortcut")
	var no_shortcut: bool = not is_instance_valid(shortcut) or (shortcut.entry_count == 0 and shortcut.launch_count == 0)
	for j in 200:
		await physics_frame
		if g.mode == "end": break
	var finished: bool = captured and g.mode == "end" and g.menu.page == "Victory"
	print("Ordinary Park completed %d catches" % ROUTE.size()+"; Victory=", finished, " no shortcut=", no_shortcut, " time=", g.race_seconds)
	quit(0 if finished and no_shortcut else 1)
