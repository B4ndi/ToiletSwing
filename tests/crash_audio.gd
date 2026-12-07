extends SceneTree
## Touch build's real Wipeout, plus controlled impacts to distinguish
## stronger strikes, separate rebounds, and quiet sustained sliding.
const Sound := preload("res://CrashAudio.gd")
var failures := 0
var hits: Array[Vector2] = []
var sample_frame := 0

func _initialize() -> void: call_deferred("run")

func check(ok: bool, label: String) -> void:
	if not ok:
		failures += 1
		push_error(label)

func sample(kind: StringName, strength: float) -> void:
	if kind == &"body":
		hits.append(Vector2(sample_frame,strength))

func frames(count: int) -> void:
	for i in count:
		await physics_frame
		sample_frame += 1

func box_at(at: Vector3, phys_size: Vector3) -> StaticBody3D:
	var base := StaticBody3D.new()
	base.position = at
	var hitbox := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = phys_size
	hitbox.shape = shape
	base.add_child(hitbox)
	root.add_child(base)
	return base

func probe(at: Vector3, report: Callable, velocity: Vector3) -> RigidBody3D:
	var body := Sound.ImpactProbe.new()
	body.position = at
	body.max_contacts_reported = 8
	body.report = report
	body.continuous_cd = true
	body.can_sleep = false
	body.physics_material_override = PhysicsMaterial.new()
	body.physics_material_override.friction = 0
	var hitbox := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(0.25,0.25,0.25)
	hitbox.shape = shape
	body.add_child(hitbox)
	root.add_child(body)
	body.linear_velocity = velocity
	return body

func run() -> void:
	var floor := box_at(Vector3(0,-0.5,0),Vector3(100,1,100))
	var controlled := Sound.install(root)
	controlled.strike_played.connect(sample)
	var body := probe(Vector3(0,0.17,0),Callable(controlled,"report_contact"),Vector3(2,-0.6,0))
	await frames(75)
	check(hits.size() == 1, "A gentle landing produces one thump, and steady sliding stays silent: " + str(hits))
	var soft := hits[0].y if not hits.is_empty() else 0.0
	body.queue_free()
	await frames(3)
	body = probe(Vector3(0,1.0,0),Callable(controlled,"report_contact"),Vector3(0,-5.0,0))
	await frames(50)
	check(hits.size() == 2 and hits.back().y > soft + 2.0,
		"A hard landing produces a distinct stronger thump: " + str(hits))
	body.linear_velocity = Vector3.UP * 2.7
	await frames(70)
	check(hits.size() == 3 and hits.back().y >= 1.0, "The same body audibly lands again after separation: " + str(hits))
	print("Controlled contacts: ", hits)
	body.queue_free()
	floor.queue_free()
	controlled.queue_free()
	await frames(2)

	root.size = Vector2i(390,844)
	change_scene_to_file("res://GiantBathroom.tscn")
	await scene_changed
	var game := current_scene
	game.learned = 2
	game.restart()
	game.waiting_for_first_shot = false
	game.player.position = Vector3(0,-7,-215)
	game.player.velocity = Vector3(0,-22,-8)
	for i in 65:
		await frames(1)
		if game.mode == "crash": break
	var actual: Node = game.wreck.get_node_or_null("WipeoutAudio") if is_instance_valid(game.wreck) else null
	check(game.mode == "crash" and is_instance_valid(actual), "Real court impact starts Wipeout audio")
	if not is_instance_valid(actual):
		quit(1)
		return
	var break_voice := actual.get_child(0) as AudioStreamPlayer
	check(break_voice != null and break_voice.stream != null and break_voice.playing,
		"Toilet break plays immediately in the real Wipeout")
	hits.clear()
	actual.strike_played.connect(sample)
	await frames(160)
	check(hits.size() >= 2, "Real tumbling body plays multiple impacts: " + str(hits))
	var unique := {}
	for hit: Vector2 in hits: unique[hit.x] = true
	check(unique.size() > 1 and unique.size() < 60, "Thumps are spread across distinct impacts, not every frame")
	print("Live Wipeout [frame, intensity]: ", hits)
	await frames(30)
	check(game.mode == "end" and game.menu.page == "Wipeout", "Wipeout still reaches Retry")
	game.restart()
	await frames(2)
	check(not is_instance_valid(actual) and game.player.collision_layer == 1 and game.mode == "play",
		"Retry discards the audio and restores the same gameplay")
	quit(int(failures > 0))
