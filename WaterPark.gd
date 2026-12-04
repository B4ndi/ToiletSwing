extends "res://GiantBathroom.gd"

func level_key() -> String: return "level2"
func level_goal() -> Vector3: return Vector3(240, 6, 0)

func camera_target() -> Vector3:
	if player.position.z > -260 and player.position.x < 110:
		return Vector3(0, 10, -300)
	if player.position.x < 200 and player.position.z < -220:
		return Vector3(240, 10, -300)
	return goal

func course_distance() -> float:
	var course_pos := player.position / 2.0
	if course_pos.x < 55 and course_pos.z > -130:
		return clampf(-course_pos.z, 0, 150) * 600.0 / 420.0
	if course_pos.z < -110 and course_pos.x < 100:
		return (150 + clampf(course_pos.x, 0, 120)) * 600.0 / 420.0
	return (270 + clampf(course_pos.z + 150, 0, 150)) * 600.0 / 420.0

func build_room():
	# A plain pool floor makes the course boundary and impact surface visible.
	box(Vector3(120, -16.5, -140), Vector3(380, 1, 420), Color("#389aab"), "break_floor")
	box(Vector3(0, -0.5, 4), Vector3(30, 1, 18), Color("#e2cfaa"), "break_floor")
	# The central mass separates the outbound and return legs of the horseshoe.
	box(Vector3(120, 7, -110), Vector3(56, 46, 260), Color("#8bacc1"), "fixture")
	# The turnaround splits around a simple obstacle, then the routes rejoin.
	box(Vector3(120, 7, -300), Vector3(48, 46, 24), Color("#7093aa"), "fixture")
	# Two routes around the turnaround share the outbound and return legs.
	var paths := [
		[Vector3(0,20,-25), Vector3(0,20,-100), Vector3(0,20,-198), Vector3(0,20,-274)],
		[Vector3(0,20,-274), Vector3(56,20,-330), Vector3(100,20,-352), Vector3(150,20,-352), Vector3(190,20,-330), Vector3(240,20,-274)],
		[Vector3(0,20,-274), Vector3(56,20,-260), Vector3(110,20,-250), Vector3(170,20,-260), Vector3(240,20,-274)],
		[Vector3(240,20,-274), Vector3(240,20,-198), Vector3(240,20,-100), Vector3(240,20,-25)]
	]
	var colours := [Color("#f4b64c"), Color("#f17a76"), Color("#6ecac5")]
	var count := 0
	var placed := {}
	for path in paths:
		for segment in range(path.size() - 1):
			var a: Vector3 = path[segment]
			var b: Vector3 = path[segment + 1]
			var steps := ceili(a.distance_to(b) / 50.0)
			for step in range(steps):
				if segment == 0 and step == 0 and count > 0: continue
				var point := a.lerp(b, float(step) / steps)
				if placed.has(point): continue
				placed[point] = true
				box(point, Vector3(12, 8, 12), colours[count % colours.size()], "fixture")
				count += 1
		var endpoint: Vector3 = path.back()
		if not placed.has(endpoint):
			placed[endpoint] = true
			box(endpoint, Vector3(12, 8, 12), colours[count % colours.size()], "fixture")
			count += 1

func stars_for_time(ms: int) -> int:
	if ms <= 50000: return 3
	if ms <= 70000: return 2
	return 1

func build_finish():
	build_roll()
	roll.scale = Vector3.ONE * 3
	box(Vector3(goal.x, -0.1, goal.z), Vector3(29, 0.2, 21), Color("#d9d4b9"), "break_floor")
