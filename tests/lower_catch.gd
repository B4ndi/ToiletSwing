extends SceneTree

func _initialize(): call_deferred("run")

func run():
	root.size = Vector2i(390, 844)
	change_scene_to_file(ProjectSettings.get_setting("application/run/main_scene"))
	await scene_changed
	await physics_frame
	var game = current_scene
	game.ready_to_swing()
	game.begin()
	game.learned = 2
	game.lesson = ""
	game.player.position = Vector3(26, game.FLOOR_HEIGHT + 15, -100)
	game.player.velocity = Vector3.FORWARD * 27
	game.camera.position = game.player.position + Vector3(0, 4, 6)
	var target := Vector3(26, game.FLOOR_HEIGHT, -142)
	game.camera.look_at(target)
	var tap: Vector2 = game.camera.unproject_position(target)
	var direct: Dictionary = game.aim_hit(tap)
	if direct.is_empty() or game.reachable_hit(direct):
		push_error("Expected an out-of-range floor tap")
		quit(1)
		return
	game.pointer_down(tap, 0)
	for i in 4: await physics_frame
	if not game.attached or game.anchor.y >= game.player.position.y or game.length_now > game.MAX_ROPE_REACH or -game.player.velocity.z < 26:
		push_error("Lower floor catch lost its grip, reach limit or incoming speed")
		quit(1)
		return
	print("Lower floor caught at ", game.length_now, " m, forward speed ", -game.player.velocity.z)
	# A held line must not protect the rider on impact with the room floor.
	game.player.position = Vector3(26, game.FLOOR_HEIGHT + 1, -142)
	game.player.velocity = Vector3.DOWN * 12
	for i in 10: await physics_frame
	if game.mode != "crash" or game.attached:
		push_error("Floor impact did not break the rider and rope")
		quit(1)
		return
	# Keep the normal ragdoll interval before using the real Wipeout action.
	for i in 210: await physics_frame
	if game.mode != "end" or game.menu.page != "Wipeout":
		push_error("Floor impact did not reach Wipeout")
		quit(1)
		return
	var retry: Button
	for candidate in game.menu.column.find_children("*", "Button", true, false):
		if candidate.text == "Try again":
			retry = candidate
			break
	if not retry:
		push_error("Wipeout did not offer Try again")
		quit(1)
		return
	retry.pressed.emit()
	await physics_frame
	if game.mode != "play" or not game.waiting_for_first_shot or not game.player.position.is_equal_approx(game.spawn_point) or not game.rider.visible or game.player.collision_layer != 1:
		push_error("Try again did not reset to a playable launch")
		quit(1)
		return
	quit()
