extends SceneTree

# Run with an isolated, initially empty XDG_DATA_HOME. Exercises real local save,
# purchase/equip handlers, UI previews, aim and physics; no App Store purchases.
const CAREER := "user://career.cfg"
const LEGACY := {"Original": Color("#d91c1f"), "Ocean": Color("#277fc0"), "Pearl": Color("#f5e1ab")}
const RIDER_PRICES := {"Road Cone": 125, "Frostbite": 225, "Afterburn": 450, "Glitch": 550}
const SEAT_PRICES := {"Porcelain Pop": 100, "Marble Throne": 250, "UFO Loo": 450, "Disco Bowl": 550}
const IVORY := Color("#fff7e9")
var failures := 0

func _initialize(): call_deferred("run")

func check(condition: bool, label: String):
	if not condition:
		failures += 1
		push_error("Cosmetics: " + label)

func skin_mesh(game: Node) -> MeshInstance3D:
	return game.silhouette.body.get_child(0) as MeshInstance3D

func seat_mesh(game: Node, index: int) -> MeshInstance3D:
	return game.rider.get_child(index) as MeshInstance3D

func material_color(mesh: MeshInstance3D, expected: Color) -> bool:
	var paint := mesh.material_override as StandardMaterial3D
	return is_instance_valid(paint) and paint.albedo_color.is_equal_approx(expected)

func shader_signature(rider_root: Node) -> Array:
	var records: Array = []
	for candidate in rider_root.find_children("*", "MeshInstance3D", true, false):
		var paints: Array[Material] = [candidate.material_override]
		for i in candidate.get_surface_override_material_count():
			paints.append(candidate.get_surface_override_material(i))
		for raw in paints:
			var paint := raw as ShaderMaterial
			if paint == null or paint.shader == null: continue
			var values := {}
			for uniform in paint.shader.get_shader_uniform_list():
				values[uniform.name] = paint.get_shader_parameter(uniform.name)
			records.append([candidate.get_instance_id(), paint.get_instance_id(), paint.shader.code, values])
	return records

func shape_signature(game: Node) -> Array:
	var records: Array = []
	for collider in game.find_children("*", "CollisionObject3D", true, false):
		# Ignore isolated preview worlds; the source rider and level must not change.
		if collider.get_viewport() != game.get_viewport(): continue
		var shapes: Array = []
		for child in collider.get_children():
			if child is CollisionShape3D:
				# Resource IDs catch swaps/scale edits even when both objects are spheres.
				shapes.append([child.shape.get_instance_id(), child.transform, child.disabled])
		records.append([collider.get_instance_id(), collider.collision_layer, collider.collision_mask, shapes])
	return records

func check_same_route(reference: Dictionary, candidate: Dictionary, key: String):
	check(reference.ok and candidate.ok, key + " has a real aimed first catch")
	if not reference.ok or not candidate.ok: return
	check(reference.anchor.distance_to(candidate.anchor) < 0.02, key + " preserves the aimed anchor")
	check(absf(reference.first_length - candidate.first_length) < 0.02, key + " preserves first-catch reach")
	check(reference.state[0].distance_to(candidate.state[0]) < 0.07, key + " preserves the sampled path")
	check(reference.state[1].distance_to(candidate.state[1]) < 0.07, key + " preserves sampled velocity")
	check(reference.state[2].origin.distance_to(candidate.state[2].origin) < 0.07 and
		reference.state[2].basis.is_equal_approx(candidate.state[2].basis), key + " preserves the camera")

func trail_count(game: Node) -> int:
	if not is_instance_valid(game.cosmetic_trail): return 0
	var count := 0
	for child in game.cosmetic_trail.get_children():
		if child is MeshInstance3D and child.is_visible_in_tree(): count += 1
	return count

func motion_sample(game: Node) -> Dictionary:
	game.restart()
	for i in 3: await physics_frame
	check(trail_count(game) == 0, game.equipped + " produces no trail at stationary spawn")
	var target: Vector3 = game.spawn_point + Vector3(0, 19.12, -28)
	var tap: Vector2 = game.camera.unproject_position(target)
	var hit: Dictionary = game.aim_hit(tap)
	if not game.camera.is_position_in_frustum(target) or not game.reachable_hit(hit):
		return {"ok": false}
	game.pointer_down(tap, 0)
	if not game.attached: return {"ok": false}
	var anchor: Vector3 = game.anchor
	var first_length: float = game.length_now
	game.pointer_move(tap + Vector2(12, 75), 0)
	for i in 44: await physics_frame
	game.pointer_up(0, false)
	for i in 14: await physics_frame
	return {"ok": game.mode == "play" and not game.attached, "anchor": anchor,
		"first_length": first_length, "state": [game.player.position, game.player.velocity, game.camera.transform]}

func check_preview_isolation(game: Node):
	var before := skin_mesh(game).material_override
	var bowl := seat_mesh(game, 0).material_override
	var children: int = game.rider.get_child_count()
	var live_shaders := shader_signature(game.rider)
	var camera: Camera3D = game.camera
	for kind in ["rider", "toilet"]:
		game.menu.skin_collection_kind = kind
		game.menu.show_page("SkinCollection")
		await process_frame
		await physics_frame
		check(game.menu.find_child("SkinPreview", true, false) != null, kind + " uses a real collection preview")
		for entry in game.skin_reward_entries(kind):
			check(game.menu.find_child("SkinChoice_" + entry.id, true, false) != null,
				entry.id + " is represented in the collection")
	check(skin_mesh(game).material_override == before and seat_mesh(game, 0).material_override == bowl,
		"preview rendering does not replace live materials")
	check(shader_signature(game.rider) == live_shaders, "previews do not mutate live shader uniforms or ornaments")
	check(game.rider.get_child_count() == children, "preview adds no attachments to the live rider")
	check(game.get_viewport().get_camera_3d() == camera, "preview cannot take the game camera")
	game.open_levels()

func save_legacy(key: String):
	var data := ConfigFile.new()
	data.set_value("player", "coins", 124)
	data.set_value("player", "pearls", 2)
	data.set_value("player", "colours", ["Original", "Ocean", "Pearl"])
	data.set_value("player", "equipped", key)
	# Deliberately omit the new cosmetic and trail fields.
	data.set_value("player", "toilet_skin", "Classic")
	data.set_value("player", "toilet_skins", ["Classic"])
	check(data.save(CAREER) == OK, "seed isolated legacy save")

func run():
	if FileAccess.file_exists(CAREER):
		push_error("Use an empty XDG_DATA_HOME for the cosmetics test")
		quit(1)
		return
	root.size = Vector2i(390, 844)
	for key in LEGACY:
		save_legacy(key)
		change_scene_to_file(ProjectSettings.get_setting("application/run/main_scene"))
		await scene_changed
		await physics_frame
		var legacy := current_scene
		check(legacy.equipped == key and legacy.wallet == 124 and legacy.pearls == 2,
			key + " loads unchanged with the legacy wallet and pearl balance")
		if key == "Pearl":
			check(not shader_signature(legacy.silhouette.body).is_empty(), "legacy Pearl now loads its pearlescent finish")
		else:
			check(material_color(skin_mesh(legacy), LEGACY[key]), key + " keeps its exact starter tint")
		check(legacy.toilet_skin == "Classic" and material_color(seat_mesh(legacy, 0), IVORY)
			and material_color(seat_mesh(legacy, 1), IVORY), "Classic keeps both original porcelain surfaces")
		check(not is_instance_valid(legacy.rider.get_node_or_null("ToiletEdition")), "Classic has no premium ornaments")

	var game := current_scene
	game.learned = 2
	game.choose_colour("Original")
	var reference: Dictionary = await motion_sample(game)
	check(reference.ok, "baseline trajectory complete")
	game.open_levels()
	var physics_before := shape_signature(game)
	for key in RIDER_PRICES:
		game.wallet = int(RIDER_PRICES[key]) - 1
		var before: String = game.equipped
		game.choose_colour(key)
		check(game.wallet == RIDER_PRICES[key] - 1 and game.equipped == before and not key in game.owned_colours,
			key + " rejects insufficient coins without changing equip or ownership")
	for key in SEAT_PRICES:
		game.wallet = int(SEAT_PRICES[key]) - 1
		var before: String = game.toilet_skin
		game.choose_toilet_skin(key)
		check(game.wallet == SEAT_PRICES[key] - 1 and game.toilet_skin == before and not key in game.owned_toilet_skins,
			key + " rejects insufficient coins without changing equip or ownership")

	game.wallet = 4000
	for key in RIDER_PRICES:
		var before: int = game.wallet
		game.choose_colour(key)
		check(game.wallet == before and not key in game.owned_colours,
			key + " cannot be bought even with sufficient coins")
		game.owned_colours.append(key) # fixture for the model/render-only tests below
		game.choose_colour(key)
		check(game.wallet == before and game.equipped == key and game.pearls == 2,
			key + " equips an owned skin without spending")
		if key in ["Afterburn", "Glitch"]:
			check(not shader_signature(game.silhouette.body).is_empty(), key + " installs animated body details")
		game.choose_colour("Original")
		game.choose_colour(key)
		check(game.wallet == before and game.owned_colours.count(key) == 1,
			key + " re-equips without charging twice")
	for key in SEAT_PRICES:
		var before: int = game.wallet
		game.choose_toilet_skin(key)
		check(game.wallet == before and not key in game.owned_toilet_skins,
			key + " cannot be bought even with sufficient coins")
		game.owned_toilet_skins.append(key) # fixture for model checks
		game.choose_toilet_skin(key)
		check(game.wallet == before and game.toilet_skin == key, key + " equips without spending")
		var details: Node = game.rider.get_node_or_null("ToiletEdition")
		check(is_instance_valid(details) and details.get_child_count() > 0, key + " equipped render-only ornaments")
		if is_instance_valid(details):
			check(details.find_children("*", "CollisionObject3D", true, false).is_empty(), key + " ornaments add no colliders")
			if key in ["UFO Loo", "Disco Bowl"]:
				check(not shader_signature(details).is_empty(), key + " installs the animated seat details")
		game.choose_toilet_skin("Classic")
		game.choose_toilet_skin(key)
		check(game.wallet == before and game.owned_toilet_skins.count(key) == 1,
			key + " re-equips without charging twice")
	check(shape_signature(game) == physics_before, "cosmetics do not add or alter live collision/aim shapes")
	await check_preview_isolation(game)
	var saved_wallet: int = game.wallet
	reload_current_scene()
	await scene_changed
	await physics_frame
	game = current_scene
	game.learned = 2
	check(game.wallet == saved_wallet and game.equipped == "Glitch" and game.toilet_skin == "Disco Bowl",
		"reload preserves exact wallet and active skin pair")
	for key in RIDER_PRICES: check(game.owned_colours.count(key) == 1, key + " ownership persists once")
	for key in SEAT_PRICES: check(game.owned_toilet_skins.count(key) == 1, key + " ownership persists once")

	for key in ["Road Cone", "Frostbite", "Afterburn", "Glitch"]:
		game.choose_colour(key)
		var candidate: Dictionary = await motion_sample(game)
		check_same_route(reference, candidate, key)
		var tail := trail_count(game)
		if key in ["Afterburn", "Glitch"]:
			check(tail > 0 and tail <= 10, key + " emits a bounded visible trail while swinging")
			game.crash(Vector3.UP)
			for i in 3: await physics_frame
			check(game.rag_head.find_child("RiderEditionHat", true, false) != null,
				key + " single hat follows the original head in ragdoll")
			check(trail_count(game) == 0, key + " trail clears on crash")
			game.restart()
			for i in 3: await physics_frame
			check(trail_count(game) == 0, key + " trail stays clear after restart")
		else:
			check(tail == 0, key + " has no trail while swinging")
		game.open_levels()

	game.choose_colour("Afterburn")
	check(game.trails_enabled, "legacy saves enable optional cosmetic trails unless changed")
	game.toggle_cosmetic_trails()
	check(not game.trails_enabled, "trail preference can disable effects")
	var disabled: Dictionary = await motion_sample(game)
	check_same_route(reference, disabled, "Afterburn with trails disabled")
	check(trail_count(game) == 0, "disabled preset does not draw active trails")
	reload_current_scene()
	await scene_changed
	await physics_frame
	game = current_scene
	check(not game.trails_enabled, "trail preference persists across reload")

	print("Cosmetics: legacy save, equip-only, preview isolation, collision/aim and portrait route; failures=", failures)
	quit(0 if failures == 0 else 1)
