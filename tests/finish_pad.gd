extends SceneTree
## Use an isolated user profile: this exercises and saves normal victories.

const LEVELS := ["res://GiantBathroom.tscn", "res://WaterPark.tscn"]
const WINS := [["airborne pass", Vector3(0, 0, 12), Vector3(0, 0, -30), 20],
	["capture and pad contact on the same tick", Vector3(9.6, -5.45, 0), Vector3(-20, -20, 0), 2]]
const PAD_MISS := ["pad contact outside capture radius", Vector3(13.1, -5.45, 0), Vector3(0, -20, 0), 2]
const NORMAL_FLOOR_MISSES := [Vector3(0, 0, -40), Vector3(60, 0, -40)]

func _initialize():
	call_deferred("run")

func try_approach(game: Node, start: Vector3, velocity: Vector3, ticks: int):
	game.restart()
	game.waiting_for_first_shot = false
	game.player.position = start
	game.player.velocity = velocity
	for i in ticks: await physics_frame

func run():
	# Keep the tutorial progression orthogonal to the capture/collision regression.
	var isolated := ConfigFile.new()
	if FileAccess.file_exists("user://career.cfg") or FileAccess.file_exists("user://level1_controls.cfg"):
		push_error("Run finish_pad.gd with an isolated Godot user profile")
		quit(1)
		return
	isolated.set_value("controls", "completed", 2)
	if isolated.save("user://level1_controls.cfg") != OK:
		push_error("Could not initialize isolated Godot user profile")
		quit(1)
		return

	var failures := 0
	for index in LEVELS.size():
		var path: String = LEVELS[index]
		change_scene_to_file(path)
		await scene_changed
		for i in 3: await physics_frame
		var game := current_scene
		for test in WINS:
			await try_approach(game, game.goal + test[1], test[2], test[3])
			if game.mode != "landing" or not game.roll_secured:
				failures += 1
				push_error("%s %s: expected capture, got %s" % [path, test[0], game.mode])
			else:
				for i in 140: await physics_frame
				if game.mode != "end" or game.menu.page != "Victory":
					failures += 1
					push_error("%s %s: victory screen did not open" % [path, test[0]])
				else:
					print("PASS ", path, ": ", test[0], " → Victory")
		await try_approach(game, game.goal + PAD_MISS[1], PAD_MISS[2], PAD_MISS[3])
		if game.mode != "crash" or game.roll_secured:
			failures += 1
			push_error("%s: expected ordinary crash outside finish sphere, got %s" % [path, game.mode])
		else:
			for i in 190: await physics_frame
			if game.mode != "end" or game.menu.page != "Wipeout":
				failures += 1
				push_error("%s: Wipeout screen did not open" % path)
			game.restart()
			await physics_frame
			if game.mode != "play" or not game.player.position.is_equal_approx(game.spawn_point) or not game.rider.visible or game.player.collision_layer != 1:
				failures += 1
				push_error("%s: Retry did not return to a playable fresh run" % path)
			else:
				print("PASS ", path, ": pad miss → Wipeout → Retry")
		# Drop onto the ordinary floor/water, far from the marked finish pad.
		await try_approach(game, NORMAL_FLOOR_MISSES[index], Vector3(0, -20, 0), 55)
		if game.mode != "crash" or game.roll_secured:
			failures += 1
			push_error("%s: expected ordinary floor/water crash, got %s" % [path, game.mode])
		else:
			print("PASS ", path, ": ordinary floor/water still crashes")
	print("finish_pad failures=", failures)
	quit(0 if failures == 0 else 1)
