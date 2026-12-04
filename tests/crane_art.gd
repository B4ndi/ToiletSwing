extends SceneTree
## Course-art contract: non-aimable, visually distinct route cues may not
## change any player/aim shapes, authored rail geometry, or physical finish.
const COURSE := "res://CraneYard.tscn"
const BASELINE_FINGERPRINT := "73/6ac1a1dad8a0bffa652fd543924ed7a292550f0670cb0af402778ddc4f4ec8d2"

func _initialize(): call_deferred("run")

func collision_fingerprint(game: Node) -> String:
	var entries: Array[String] = []
	for node in game.find_children("*", "StaticBody3D", true, false):
		var solid := node as StaticBody3D
		for item in solid.get_children():
			if item is not CollisionShape3D: continue
			var collider := item as CollisionShape3D
			var shape := collider.shape
			var dimensions := str(shape.get_debug_mesh().get_aabb()) if shape else "-"
			if shape is ConcavePolygonShape3D:
				dimensions += "/%s" % hash(shape.get_faces())
			entries.append("%d|%d|%s|%s|%s" % [solid.collision_layer, solid.collision_mask,
				str(collider.global_transform), shape.get_class() if shape else "-", dimensions])
	entries.sort()
	return "%d/%s" % [entries.size(), "\n".join(entries).sha256_text()]

func run():
	root.size = Vector2i(390, 844)
	change_scene_to_file(COURSE)
	await scene_changed
	var game := current_scene
	await physics_frame
	var digest := collision_fingerprint(game)
	print("Crane physical and aim fingerprint ", digest)
	if "--fingerprint-only" in OS.get_cmdline_user_args():
		quit()
		return
	var failures: Array[String] = []
	if digest != BASELINE_FINGERPRINT:
		failures.append("Course-art pass changed one or more physical/aim colliders")
	var guide = game.rail_grind
	if guide.ledges.size() != 1 or not guide.ledges[0].start.is_equal_approx(Vector3(0.35, 11.10, -58.0)):
		failures.append("The single authored rail entry moved")
	elif not (guide.ledges[0].start + guide.ledges[0].direction * guide.ledges[0].length).is_equal_approx(Vector3(0.35, 14.45, -69.20)):
		failures.append("The ledge length or tangent changed")
	if game.MAX_ROPE_REACH != 40.0 or game.level_goal() != Vector3(0, 6, -317):
		failures.append("The stock 40m reach or existing finish moved")
	var cues := get_nodes_in_group("yard_grind_cues")
	if cues.size() != 2:
		failures.append("Expected a separate sign plate and optional-route label")
	for node in cues + get_nodes_in_group("yard_delivery_cues"):
		if not node.find_children("*", "CollisionObject3D", true, false).is_empty():
			failures.append("Decorative course cue has an aim or contact collider")
	if get_nodes_in_group("yard_delivery_cues").size() != 2:
		failures.append("Expected two signposts, not a collision arch across the finish")
	for message in failures: push_error(message)
	quit(0 if failures.is_empty() else 1)
