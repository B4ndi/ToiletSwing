extends SceneTree
## Crane geometry contract: the two quarried banks shape the cargo channel;
## rail endpoints stay fixed and its marked course has a real cargo roof.
const COURSE := "res://CraneYard.tscn"
const CHANNEL_FINGERPRINT := "78/d28a5f885bdb67257b3bc59b60ae28f43dd8ce8a00bc6c85b58005ee59ce1069"

func _initialize(): call_deferred("run")

func collision_fingerprint(game: Node) -> String:
	var entries: Array[String] = []
	for node in game.find_children("*", "StaticBody3D", true, false):
		var solid := node as StaticBody3D
		# The cargo roof and new off-route shore supports use their own
		# contracts. Other authored course surfaces must be identical.
		if solid.collision_layer in [game.GRIND_CONTAINER_LAYER, game.YARD_SCENERY_LAYER] or solid.is_in_group("yard_crate_shortcut"): continue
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
	if digest != CHANNEL_FINGERPRINT:
		failures.append("Authored channel or course collision fingerprint changed")
	var stations: Array = game.CHANNEL
	if stations[4].x - stations[9].x < 20 or stations[10].y - stations[7].y < 10:
		failures.append("Channel no longer bends through a narrow cut into a wide berth")
	for label in ["West retaining bank", "East retaining bank"]:
		var bank := game.get_node_or_null(label)
		if bank == null or bank.find_children("*", "CollisionShape3D", true, false).is_empty():
			failures.append("Missing physical shaped bank " + label)
	var anchors := get_nodes_in_group("course_anchors")
	anchors.sort_custom(func(a,b): return int(a.get_meta("yard_index")) < int(b.get_meta("yard_index")))
	if anchors.size() != 6 or not anchors[3].position.is_equal_approx(Vector3(-15.5, 29.5, -150)):
		failures.append("Expected the West spreader after the underpass")
	elif not is_equal_approx(anchors[3].mesh.get_aabb().size.x, 16.0):
		failures.append("The West spreader must not read as another 23m gantry")
	var guide = game.rail_grind
	if guide.ledges.size() != 1 or not guide.ledges[0].start.is_equal_approx(Vector3(0.35, 11.10, -58.0)):
		failures.append("The single authored rail entry moved")
	elif not (guide.ledges[0].start + guide.ledges[0].direction * guide.ledges[0].length).is_equal_approx(Vector3(0.35, 14.45, -69.20)):
		failures.append("The ledge length or tangent changed")
	if game.MAX_ROPE_REACH != 40.0 or game.level_goal() != Vector3(0, 6, -317):
		failures.append("The stock 40m reach or existing finish moved")
	var cargo := game.get_node_or_null("GrindCargo/Rideable corrugated freight container")
	if cargo == null or cargo.find_children("*", "StaticBody3D", true, false).size() != 1:
		failures.append("Rail is not built into a physical shipping container")
	else:
		var solid := cargo.find_children("*", "StaticBody3D", true, false)[0] as StaticBody3D
		var hulls := game.find_children("*", "StaticBody3D", true, false).filter(
			func(body): return body.collision_layer == game.GRIND_CONTAINER_LAYER)
		if hulls.size() != 1 or solid.collision_layer != game.GRIND_CONTAINER_LAYER \
			or not game.player.collision_mask & game.GRIND_CONTAINER_LAYER:
			failures.append("The cargo roof must have its own player-only collision layer")
		for portion in [0.08, 0.50, 0.92]:
			var point: Vector3 = game.RAIL_START.lerp(game.RAIL_END, portion)
			var query := PhysicsRayQueryParameters3D.create(point + Vector3.UP, point - Vector3.UP,
				game.GRIND_CONTAINER_LAYER)
			var hit: Dictionary = game.get_world_3d().direct_space_state.intersect_ray(query)
			if hit.is_empty() or hit.collider != solid or absf(hit.position.y - point.y) > 0.09:
				failures.append("Grind line is not flush with the real cargo roof at %s" % portion)
	var hanging := get_nodes_in_group("yard_hanging_loads")
	var shortcuts := get_nodes_in_group("yard_crate_shortcut")
	if hanging.size() != 2 or shortcuts.size() != 1:
		failures.append("One of the two suspended loads must be an optional grip")
	else:
		var grip := shortcuts[0] as StaticBody3D
		var model := grip.get_parent() as MeshInstance3D
		if model not in hanging or model.position.x < 10 or model.position.y < 10 \
			or grip.collision_layer != game.PLUNGE_SURFACE_LAYER or grip.collision_mask != 0 \
			or (game.player.collision_mask & grip.collision_layer) != 0:
			failures.append("Only the visible east load should add an aim target; the rider and rail stay unchanged")
	var generic_strip := game.get_node_or_null("GrindLedge") as Node3D
	if generic_strip != null and generic_strip.visible:
		failures.append("Generic separate beam remained visible")
	var cues := get_nodes_in_group("yard_grind_cues")
	if cues.size() != 2:
		failures.append("Expected a separate sign plate and optional-route label")
	var signed_boards := 0
	for node in cues + get_nodes_in_group("yard_delivery_cues"):
		for collider: CollisionObject3D in node.find_children("*", "CollisionObject3D", true, false):
			if node in cues and node is MeshInstance3D and collider.collision_layer == game.YARD_SCENERY_LAYER \
				and collider.collision_mask == 0 and (game.player.collision_mask & collider.collision_layer) != 0:
				signed_boards += 1
			else:
				failures.append("A printed cue or badge became an aim surface or collision arch")
	if signed_boards != 1:
		failures.append("The solid grind sign must stop Shitter without becoming a grip")
	if get_nodes_in_group("yard_delivery_cues").size() != 2:
		failures.append("Expected two signposts, not a collision arch across the finish")
	for message in failures: push_error(message)
	quit(0 if failures.is_empty() else 1)
