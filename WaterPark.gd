extends "res://GiantBathroom.gd"

func level_key() -> String: return "level2"
func level_goal() -> Vector3: return Vector3(120, 6, 0)

func camera_target() -> Vector3:
	if player.position.z > -130 and player.position.x < 55:
		return Vector3(0, 10, -150)
	if player.position.x < 100 and player.position.z < -110:
		return Vector3(120, 10, -150)
	return goal

func course_distance() -> float:
	if player.position.x < 55 and player.position.z > -130:
		return clampf(-player.position.z, 0, 150) * 600.0 / 420.0
	if player.position.z < -110 and player.position.x < 100:
		return (150 + clampf(player.position.x, 0, 120)) * 600.0 / 420.0
	return (270 + clampf(player.position.z + 150, 0, 150)) * 600.0 / 420.0

func build_room():
	# A plain pool floor makes the course boundary and impact surface visible.
	box(Vector3(60, -16.5, -70), Vector3(190, 1, 210), Color("#389aab"), "break_floor")
	box(Vector3(0, -0.5, 4), Vector3(30, 1, 18), Color("#e2cfaa"), "break_floor")
	# The central mass separates the outbound and return legs of the horseshoe.
	box(Vector3(60, 7, -55), Vector3(28, 46, 130), Color("#8bacc1"), "fixture")
	# The turnaround splits around a simple obstacle, then the routes rejoin.
	box(Vector3(60, 7, -150), Vector3(24, 46, 12), Color("#7093aa"), "fixture")
	var points := [Vector3(0,20,-25), Vector3(0,20,-62), Vector3(0,20,-99), Vector3(0,20,-137), Vector3(28,20,-165), Vector3(50,20,-176), Vector3(75,20,-176), Vector3(95,20,-165), Vector3(28,20,-130), Vector3(55,20,-125), Vector3(85,20,-130), Vector3(120,20,-137), Vector3(120,20,-99), Vector3(120,20,-62), Vector3(120,20,-25)]
	var colours := [Color("#f4b64c"), Color("#f17a76"), Color("#6ecac5")]
	for i in points.size():
		box(points[i], Vector3(9, 6, 9), colours[i % colours.size()], "fixture")

func build_finish():
	build_roll()
	roll.scale = Vector3.ONE * 3
	box(Vector3(goal.x, -0.1, goal.z), Vector3(29, 0.2, 21), Color("#d9d4b9"), "break_floor")
