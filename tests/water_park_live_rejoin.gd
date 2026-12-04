extends "res://tests/water_park_slide_shortcut.gd"
## Extend the two-catch shortcut pilot all the way through a real shower rejoin.

func natural_approach(game):
	await super.natural_approach(game)
	if game.slide_shortcut.launch_count != 1:
		return # The inherited check has already reported the failed natural launch.
	var rejoined := false
	for tick in 32:
		await physics_frame
		var tap := tap_target(game, Vector3(0, 27, -265), -265.0)
		if not tap.is_finite(): continue
		game.pointer_down(tap, 0)
		if game.attached:
			rejoined = true
			print("Natural rejoin shower at ", game.anchor, ", reach ", game.length_now)
			break
		game.pointer_up(0, true)
	check(rejoined and game.slide_shortcut.launch_count == 1 and not game.slide_shortcut.active,
		"Natural touch-to-slide route did not reconnect to the next shower")
