extends "res://GiantBathroom.gd"

func level_key() -> String: return "level2"
func level_goal() -> Vector3: return Vector3(240, 6, 0)

func camera_target() -> Vector3:
	# Look into the bend before reaching the last outbound fixture. The target
	# moves smoothly across the turnaround and then toward the finish.
	var position := player.position
	var approach := smoothstep(195.0, 275.0, -position.z)
	var turn_target := Vector3(0, 10, -300).lerp(Vector3(150, 10, -300), approach)
	var return_weight := smoothstep(140.0, 220.0, position.x)
	return turn_target.lerp(goal, return_weight)

func course_distance() -> float:
	var course_pos := player.position / 2.0
	if course_pos.x < 55 and course_pos.z > -130:
		return clampf(-course_pos.z, 0, 150) * 600.0 / 420.0
	if course_pos.z < -110 and course_pos.x < 100:
		return (150 + clampf(course_pos.x, 0, 120)) * 600.0 / 420.0
	return (270 + clampf(course_pos.z + 150, 0, 150)) * 600.0 / 420.0

func build_room():
	spawn_point.y += 4.0
	pool_surface(Vector3(120, -15, -140), Vector2(380, 420), 2.0)
	box(Vector3(120, -16.5, -140), Vector3(380, 1, 420), Color("#389aab"), "break_floor")
	box(Vector3(0, -6, 4), Vector3(30, 20, 18), Color("#e2cfaa"), "break_floor")
	# The central mass separates the outbound and return legs of the horseshoe.
	box(Vector3(120, 7, -110), Vector3(56, 46, 260), Color("#8bacc1"), "fixture")
	# The turnaround splits around a simple obstacle, then the routes rejoin.
	box(Vector3(120, 7, -300), Vector3(48, 46, 24), Color("#7093aa"), "fixture")
	build_slide_tower()
	# Tall fixtures are spaced for larger swings along each leg and both forks.
	var fixtures := [
		[Vector3(0, 0, -25), "shower"],
		[Vector3(0, 0, -105), "bucket"],
		[Vector3(0, 0, -185), "lifeguard"],
		[Vector3(0, 0, -265), "shower"],
		[Vector3(20, 0, -315), "shower"],
		[Vector3(65, 0, -340), "bucket"],
		[Vector3(110, 0, -340), "shower"],
		[Vector3(155, 0, -340), "ring"],
		[Vector3(70, 0, -260), "ring"],
		[Vector3(110, 0, -255), "shower"],
		[Vector3(155, 0, -260), "bucket"],
		[Vector3(220, 0, -315), "shower"],
		[Vector3(240, 0, -265), "shower"],
		[Vector3(240, 0, -185), "bucket"],
		[Vector3(240, 0, -105), "ring"],
		[Vector3(240, 0, -25), "shower"]
	]
	for fixture in fixtures:
		build_park_fixture(fixture[0], fixture[1])

func build_park_fixture(origin: Vector3, kind: String):
	var teal := Color("#53938d")
	var yellow := Color("#e6ad50")
	var coral := Color("#dc856f")
	var ivory := Color("#e8dfbd")
	if kind == "lifeguard":
		for x in [-12.0, 12.0]:
			for z in [-6.0, 6.0]:
				box(origin + Vector3(x, 7, z), Vector3(3, 46, 3), ivory, "fixture")
		for side in [-1, 1]:
			conduit(origin + Vector3(side*12,4,-6),origin + Vector3(side*12,23,6),0.8,coral,true)
			box(origin + Vector3(side*12,27,0),Vector3(1,1,15),ivory)
		box(origin + Vector3(0, 29, 0), Vector3(30, 4, 18), coral, "fixture")
		box(origin + Vector3(0, 25, 0), Vector3(22, 2, 14), yellow, "fixture")
		return
	if kind == "shower":
		var column := origin + Vector3(-18, 0, 0)
		box(column + Vector3(0, 8, 0), Vector3(4, 48, 4), teal, "fixture")
		box(origin + Vector3(-9, 31, 0), Vector3(22, 4, 4), teal, "fixture")
		var head := CylinderMesh.new()
		head.top_radius = 7
		head.bottom_radius = 8
		head.height = 3
		head.radial_segments = 12
		part(self, origin + Vector3(0, 28, 0), head, ivory)
		turned(self, origin + Vector3.UP * 28, [[6.2,1.4],[7.1,1.4],[8.2,-1.3],[7.8,-1.7]], Vector2.ONE, yellow, 12)
		for i in 8:
			var angle := TAU * i / 8.0
			var nozzle := origin + Vector3(4.8*cos(angle),26.45,4.8*sin(angle))
			turned(self,nozzle,[[0.45,0],[0.38,-0.22],[0.12,-0.22]],Vector2.ONE,teal,6).set_meta("solid_fixture",true)
		return
	# Supports stand outside the swing lane; the broad overhead frame is a target.
	for side in [-1, 1]:
		box(origin + Vector3(side * 16, 9, 0), Vector3(3, 50, 3), teal, "fixture")
	box(origin + Vector3(0, 32, 0), Vector3(35, 4, 4), yellow, "fixture")
	if kind == "bucket":
		var bucket := CylinderMesh.new()
		bucket.top_radius = 6
		bucket.bottom_radius = 4
		bucket.height = 8
		bucket.radial_segments = 12
		part(self, origin + Vector3(0, 24, 0), bucket, yellow)
		turned(self, origin + Vector3.UP * 28, [[5.8,-0.6],[6.4,-0.6],[6.4,0.6],[5.8,0.6]], Vector2.ONE, coral, 12)
		for side in [-1, 1]:
			box(origin + Vector3(side * 6, 29, 0), Vector3(1.5, 5, 1.5), coral, "fixture")
	else:
		var ring := TorusMesh.new()
		ring.inner_radius = 4
		ring.outer_radius = 8
		ring.rings = 16
		ring.ring_segments = 8
		part(self, origin + Vector3(0, 24, 0), ring, ivory)
		for i in 4:
			var angle := i * PI / 2
			var strap := origin + Vector3(6*cos(angle),24,6*sin(angle))
			var band := box(strap,Vector3(4.1,3.6,1.4),coral)
			band.rotation.y = -angle
			band.set_meta("solid_fixture",true)
		for side in [-1, 1]:
			conduit(origin + Vector3(side * 5, 25, 0), origin + Vector3(0, 32, 0), 0.8, coral, true)

func build_slide_tower():
	var center := Vector3(120, 0, -110)
	var support := Color("#aeb6b5")
	for x in [-19.0, 19.0]:
		for z in [-19.0, 19.0]:
			box(center + Vector3(x, 30, z), Vector3(4, 92, 4), support, "fixture")
	for height in [35.0, 52.0, 69.0]:
		box(center + Vector3(0, height, 0), Vector3(44, 2, 44), Color("#e8dfbd"), "fixture")
	build_slide(center + Vector3(-22, 70, -10), Vector3(-18, 29, -200), Color("#cf668a"))
	build_slide(center + Vector3(-22, 66, 10), Vector3(-22, 29, -55), Color("#e6ad50"))
	build_slide(center + Vector3(22, 70, -10), Vector3(260, 29, -200), Color("#53938d"))
	build_slide(center + Vector3(22, 66, 10), Vector3(262, 29, -55), Color("#dc856f"))

func build_slide(start: Vector3, end: Vector3, colour: Color):
	var previous := start
	for i in range(1, 17):
		var t := float(i) / 16.0
		var point := start.lerp(end, t)
		point.z += sin(t * TAU * 1.5) * 18 * sin(PI * t)
		conduit(previous, point, 4.4, colour, true)
		if i % 4 == 0:
			var height := point.y + 16.0
			box(Vector3(point.x, (point.y - 16) / 2, point.z), Vector3(2.5, height, 2.5), Color("#aeb6b5"), "fixture")
		previous = point

func stars_for_time(ms: int) -> int:
	if ms <= 50000: return 3
	if ms <= 70000: return 2
	return 1

func build_finish():
	build_roll()
	roll.scale = Vector3.ONE * 3
	box(Vector3(goal.x, -0.1, goal.z), Vector3(29, 0.2, 21), Color("#d9d4b9"), "break_floor")
