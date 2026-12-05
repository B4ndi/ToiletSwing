extends SceneTree
## Cross-course landing probes: local physics from just above each authored surface.
## Separately from full runtime route replays, stress-test plausible touchdown angles.
func _initialize(): call_deferred("run")
var failed := 0
func expect(ok: bool, message: String):
	if not ok:
		failed += 1
		print("MISMATCH ", message)

func scene(path: String):
	change_scene_to_file(path)
	await scene_changed
	await physics_frame
	return current_scene

func prepare(g, at: Vector3, motion: Vector3):
	g.learned = 2
	g.restart()
	g.waiting_for_first_shot = false
	g.player.position = at
	g.player.velocity = motion

func park(g, label: String, s: float, x: float, motion: Vector3, should_catch: bool):
	var slide = g.slide_shortcut
	var at: Vector3 = slide.course_point(s)
	at += Vector3(x, slide.bank_height(x,s) + 1.08, 0)
	prepare(g, at, motion)
	var riding := false
	for i in 40:
		await physics_frame
		riding = riding or slide.active
		if riding or g.mode != "play": break
	print("Park ", label, " captured=", riding, " tick end=", g.player.position)
	expect(riding == should_catch, "Park " + label)
	if not riding: return
	for i in 340:
		await physics_frame
		if slide.launch_count > 0 or g.mode != "play": break
	expect(g.mode == "play" and slide.launch_count == 1 and g.player.velocity.y > 0.0, "Park " + label + " positive exit")
	g.restart()
	expect(not slide.active and slide.launch_count == 0, "Park restart")

func crane(g, label: String, s: float, x: float, motion: Vector3, should_catch: bool):
	var guide = g.rail_grind
	var rail: Dictionary = guide.ledges[0]
	var at: Vector3 = rail.start + rail.direction * s + Vector3(x, 1.08, 0)
	prepare(g, at, motion)
	var riding := false
	for i in 40:
		await physics_frame
		riding = riding or not guide.active.is_empty()
		if riding or g.mode != "play": break
	print("Crane ", label, " captured=", riding, " tick end=", g.player.position)
	expect(riding == should_catch, "Crane " + label)
	if not riding: return
	for i in 160:
		await physics_frame
		if guide.active.is_empty() or g.mode != "play": break
	expect(g.mode == "play" and guide.active.is_empty() and g.player.velocity.y > 0.0, "Crane " + label + " positive exit")
	g.restart()
	expect(guide.active.is_empty(), "Crane restart")

func run():
	root.size = Vector2i(390,844)
	var p = await scene("res://WaterPark.tscn")
	await park(p,"lip conventional control",6.0,0.0,Vector3(0,-8,-23),true)
	await park(p,"middle straight descent",48.0,0.0,Vector3(0,-13,0),true)
	await park(p,"off-center diagonal approach",58.0,2.55,Vector3(-4,-14,-17),true)
	await park(p,"fast near exit",97.0,0.75,Vector3(1,-26,-11),true)
	await park(p,"outside bank",48.0,8.0,Vector3(0,-12,0),false)
	var c = await scene("res://CraneYard.tscn")
	await crane(c,"aligned approach at middle",5.0,0.0,Vector3(0,-5,-19),true)
	await crane(c,"side approach with shallow drift",6.0,0.35,Vector3(-2,-10,-14),true)
	await crane(c,"fast landing, no Grind prompt pressed",8.0,0.0,Vector3(0,-23,-15),true)
	await crane(c,"steep vertical center",4.0,0.0,Vector3(0,-26,0),true)
	await crane(c,"backward top drop",6.0,0.0,Vector3(0,-15,14),false)
	await crane(c,"at the painted container edge",4.0,0.55,Vector3(0,-11,-19),true)
	await crane(c,"beyond the painted container edge",4.0,1.1,Vector3(0,-11,-19),false)
	await crane(c,"unpainted container roof",4.0,-2.4,Vector3(0,-14,-6),false)
	await crane(c,"outside metal bounds",6.0,2.3,Vector3(0,-17,-9),false)
	print("Ride contact audit mismatches=",failed)
	quit(0 if failed == 0 else 1)
