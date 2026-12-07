extends "res://tests/crash_camera.gd"
## Release regression for the first six courses. Sweep the real rider body at a
## chosen off-line solid, not merely a ray against the aim masks. Normal runs,
## mounts and free aim are covered by their separate touch replays.
var failures := PackedStringArray()
var checks := 0

func _initialize(): call_deferred("run")

func ck(ok: bool, what: String):
	checks += 1
	if not ok:
		failures.append(what)
		push_error(what)

func load_course(path: String) -> Node3D:
	change_scene_to_file("res://"+path+".tscn")
	await scene_changed
	await physics_frame
	await physics_frame
	return current_scene

func sweep(game, a: Vector3, b: Vector3, label: String, ancestor_name := ""):
	var hit := KinematicCollision3D.new()
	var blocked: bool = game.player.test_move(Transform3D(Basis.IDENTITY,a), b-a, hit, 0.001)
	var found := ""
	if blocked and hit.get_collider() is Node: found = str(hit.get_collider().get_path())
	ck(blocked and (ancestor_name.is_empty() or found.contains(ancestor_name)), "%s: %s" % [label, found])

func check_mesh_contact(game, model: MeshInstance3D, label: String):
	if not is_instance_valid(model):
		ck(false,label+": missing mesh")
		return
	var shell := model.find_children("*","StaticBody3D",false,false)
	ck(shell.size() == 1 and (shell[0].collision_layer & game.player.collision_mask) != 0,label+": not rider solid")
	if shell.size() == 1:
		var faces = shell[0].get_child(0).shape
		ck(faces is ConcavePolygonShape3D and faces.backface_collision and faces.get_faces()==model.mesh.get_faces(),label+": physics must use both sides of the visible contour")

func crash_and_retry(game, label: String, start: Vector3, speed: Vector3):
	# Deliberately miss the course and approach the surface at speed with the
	# normal input/physics/collision loop live, not a simulated intersection.
	game.learned = 2
	game.restart()
	game.player.position = start
	game.player.velocity = speed
	game.waiting_for_first_shot = false
	var ticks := 0
	for i in 50:
		await physics_frame
		ticks += 1
		if game.mode == "crash": break
	ck(game.mode == "crash" and ticks < 20,label+": high-speed contact missed")
	if game.mode != "crash": return
	for i in 300:
		await physics_frame
		if game.mode == "end": break
	ck(game.mode == "end" and game.menu.page == "Wipeout",label+": missing Wipeout")
	var retry := find_button(game.menu,"Try again")
	if retry:
		for i in 3: await process_frame
		game.menu.scroller.ensure_control_visible(retry)
		for i in 3: await process_frame
		tap(retry)
		await physics_frame
	ck(game.mode=="play" and game.waiting_for_first_shot and game.rider.visible
		and not is_instance_valid(game.rag_center),label+": restart stuck")

func run():
	root.size=Vector2i(390,844)
	var g = await load_course("GiantBathroom")
	sweep(g,Vector3(10,-12,-390),Vector3(10,-20,-390),"Bathroom floor (8 m step)")
	sweep(g,Vector3(g.ROOM_WIDTH/2-3,43,-355),Vector3(g.ROOM_WIDTH/2+3,43,-355),"Bathroom wall (6 m step)")
	sweep(g,Vector3(0,58,-140),Vector3(0,67,-140),"Bathroom roof")
	await crash_and_retry(g,"Bathroom floor",Vector3(10,-11,-390),Vector3(0,-50,0))
	g = await load_course("WaterPark")
	var n := 0
	for at in g.get_children():
		if at is MeshInstance3D and at.has_meta("attraction"):
			n += 1
			ck(absf(at.global_position.y+at.mesh.get_aabb().position.y+16.05)<0.04,"Park footing stops short of or penetrates bottom: "+str(at.name))
	ck(n==17,"All park fixtures inspected")
	var chute = g.slide_shortcut
	var middle: Vector3 = chute.course_point(48)
	sweep(g,middle-Vector3.UP*2.5,middle+Vector3.UP*0.1,"Water slide upward underside hit","Rolled sidewalls")
	sweep(g,Vector3(224,-6,-7.4),Vector3(232,-6,-7.4),"Water Park pier piling","Finish pier pile")
	check_mesh_contact(g,chute.get_node("Rolled sidewalls"),"Water chute backing")
	await crash_and_retry(g,"Slide underside",middle-Vector3.UP*3, Vector3(0,40,0))
	g = await load_course("CraneYard")
	sweep(g,Vector3(8.4,-8,-324.2),Vector3(16,-8,-324.2),"Dispatch pile","Dispatch quay pile")
	sweep(g,Vector3(3.3,10,-55),Vector3(3.3,10,-59),"Crane grind leading sign")
	await crash_and_retry(g,"Grind sign",Vector3(3.3,10,-55),Vector3(0,0,-52))
	g = await load_course("CruiseShip")
	var fore := g.find_child("Raised foredeck",true,false) as MeshInstance3D
	check_mesh_contact(g,fore,"Cruise foredeck")
	sweep(g,Vector3(13.4,2.8,-424),Vector3(13.4,-4.4,-424),"Cruise foredeck side of thinner finish pad","Foredeck teak margin")
	sweep(g,Vector3(6.1,3.41,-253),Vector3(12,3.41,-253),"Cruise port canopy")
	await crash_and_retry(g,"Bow foredeck",Vector3(13.4,3.3,-424),Vector3(0,-50,0))
	g = await load_course("ShoppingAtrium")
	sweep(g,Vector3(0,54,-115),Vector3(0,65,-115),"Mall curved skylight")
	sweep(g,Vector3(23.5,36.8,-178),Vector3(30.5,36.8,-178),"Shop inner wall")
	var support_count := 0
	for art in g.get_children():
		if art is MeshInstance3D and art.mesh is BoxMesh and art.mesh.size.y>5:
			var tip: Vector3=art.to_global(Vector3.UP*art.mesh.size.y*0.5)
			if tip.y>49 and absf(tip.y-g.roof_socket(tip.x,tip.z).y)<0.09:
				support_count+=1
	ck(support_count>=10,"Canopies/sign hangers must physically terminate on the arched skylight; found %d" % support_count)
	await crash_and_retry(g,"Mall roof",Vector3(0,55,-115),Vector3(0,50,0))
	g = await load_course("prototypes/PortaPottyFestival")
	for name in ["Concert shell folds","Cream tent canvas","Striped concert shell","Coral tent canvas"]:
		check_mesh_contact(g,g.find_child(name,true,false),name)
	var car = g.wheel_carriers[0]
	var at: Vector3 = car.global_position
	sweep(g,at+Vector3.UP*3,at-Vector3.UP*2,"Moving wheel roof","SunwheelRoof")
	await crash_and_retry(g,"Wheel roof",at+Vector3.UP*3,Vector3(0,-50,0))
	print("Early venue release gate: %d direct rider/contact/geometry checks; %d issues"%[checks,failures.size()])
	quit(int(not failures.is_empty()))
