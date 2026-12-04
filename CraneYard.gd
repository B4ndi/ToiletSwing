extends "res://GiantBathroom.gd"

# The six fixed catches lead from a low starting boom through a covered bay,
# climb to the final high boom, and leave the final concrete gap to free flight.
const BOOMS := [
	Vector3(0, 18.0, -29), Vector3(9, 21.5, -74), Vector3(2, 18.5, -122),
	Vector3(-8, 24.0, -170), Vector3(0, 27.0, -218), Vector3(7, 28.0, -266)
]
const YARD_LENGTH := 310.0
const STEEL := Color("#394a57")
const GALVANIZED := Color("#9ca7a4")
const CEMENT := Color("#a8a49a")
const DUST := Color("#a49c8e")
const SIGNAL := Color("#e5823d")
const PALE_SIGN := Color("#f2cf8b")

func level_key() -> String: return "level3"
func level_goal() -> Vector3: return Vector3(0, 6, -YARD_LENGTH)
func course_distance() -> float: return clampf(-player.position.z, 0.0, YARD_LENGTH) * LENGTH / YARD_LENGTH

func ready_to_swing():
	super.ready_to_swing()
	title.text = "Crane Yard"
	detail.text = "310 m   ·   ★★★ 24 s   ·   ★★ 34 s\nCoins  %d" % wallet
	if best_ms > 0: detail.text += "   ·   Best  %.2f s" % (best_ms / 1000.0)

func stars_for_time(ms: int) -> int:
	if ms <= 24000: return 3
	if ms <= 34000: return 2
	return 1

func first_shot_prompt() -> String: return "HOLD THE FIRST ORANGE CROSSBAR"

func configure_environment(env: Environment):
	var sky := Sky.new()
	var air := ProceduralSkyMaterial.new()
	air.sky_top_color = Color("#5f869b")
	air.sky_horizon_color = Color("#e0cfad")
	air.ground_horizon_color = Color("#d8c6a8")
	air.ground_bottom_color = Color("#9d9a8e")
	sky.sky_material = air
	env.sky = sky
	env.background_mode = Environment.BG_SKY
	env.ambient_light_color = Color("#e5edf3")
	env.ambient_light_energy = 0.65
	env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	sunlight_energy = 0.92

func yard_trim(at: Vector3, bounds: Vector3, tint: Color) -> MeshInstance3D:
	var panel := BoxMesh.new()
	panel.size = bounds
	var piece := part(self, at, panel, tint)
	piece.set_meta("solid_fixture", true)
	return piece

func yard_diagonal(a: Vector3, b: Vector3, width: float, tint: Color):
	var beam := yard_trim((a+b)*0.5, Vector3(width, width, a.distance_to(b)), tint)
	beam.look_at(b)

func build_room():
	course_label = "CRANE YARD"
	# Low launch deck and a stepped concrete cut, open sky above.
	box(Vector3(0, -0.55, 6), Vector3(30, 1.0, 24), CEMENT.darkened(0.13), "break_floor")
	box(Vector3(0, FLOOR_HEIGHT - 0.5, -155), Vector3(106, 1, 364), DUST, "break_floor")
	for i in range(5):
		var depth := -32.0 - i * 59.0
		var side := -1 if i % 2 == 0 else 1
		box(Vector3(45.0 * side, -11.0 + i % 2, depth), Vector3(21.0, 10.0, 39.0), CEMENT, "fixture")
		yard_trim(Vector3(39.0 * side, -5.95 + i % 2, depth), Vector3(1.6, 0.07, 32.0), PALE_SIGN)
	# Outer block stacks describe a narrowing delivery gap without walling it in.
	for i in range(5):
		var side := 1 if i % 2 == 0 else -1
		var depth := -31.0 - 59.0 * i
		build_container(Vector3(side * (31.0 + 2.0 * (i % 3)), -11, depth), i)
	build_container(Vector3(-27, -11, -283), 5)
	build_container(Vector3(31, -9, -299), 6)
	build_container(Vector3(-30, -1, -281), 7)
	for i in BOOMS.size():
		build_boom(i, BOOMS[i])
	build_underpass()

func build_boom(index: int, at: Vector3):
	# Crossbar is real graspable geometry; the higher truss is an understandable load path.
	var catch_bar := box(at, Vector3(23.0, 2.6, 5.2), SIGNAL, "floor")
	catch_bar.add_to_group("course_anchors")
	catch_bar.set_meta("yard_index", index)
	for side in [-1, 1]:
		yard_trim(at + Vector3(10.2 * side, 0, 0), Vector3(0.55, 2.66, 5.25), PALE_SIGN)
	var side := -1 if index % 2 == 0 else 1
	var mast := at.x + side * 35.0
	var truss_y := at.y + 11.0
	box(Vector3(mast, (truss_y + FLOOR_HEIGHT) * 0.5, at.z), Vector3(3.9, truss_y - FLOOR_HEIGHT, 4.4), STEEL, "fixture")
	yard_trim(Vector3(mast, FLOOR_HEIGHT + 0.75, at.z), Vector3(11, 1.5, 11), CEMENT)
	for tier in range(5):
		var low := FOOT_ELEVATION + float(tier) * (truss_y - FOOT_ELEVATION) / 5.0
		var high := FOOT_ELEVATION + float(tier + 1) * (truss_y - FOOT_ELEVATION) / 5.0
		for face in [-1, 1]:
			yard_diagonal(Vector3(mast + 2.5, low, at.z + face * 2.4), Vector3(mast - 2.5, high, at.z + face * 2.4), 0.46, GALVANIZED)
	var truss_end := at.x - 14.0 * side
	var reach := absf(truss_end - mast)
	box(Vector3((truss_end + mast) * 0.5, truss_y, at.z), Vector3(reach, 1.4, 4.0), STEEL, "fixture")
	for x in [at.x - 9.0, at.x + 9.0]:
		box(Vector3(x, at.y + 6.0, at.z), Vector3(0.56, 10.0, 0.56), GALVANIZED, "fixture")
	for i in 7:
		var x0 := lerpf(mast, truss_end, i / 7.0)
		var x1 := lerpf(mast, truss_end, (i + 1) / 7.0)
		yard_diagonal(Vector3(x0, truss_y + 0.55, at.z + 2.15), Vector3(x1, truss_y + 3.3, at.z + 2.15), 0.40, GALVANIZED)
		yard_diagonal(Vector3(x0, truss_y + 3.3, at.z - 2.15), Vector3(x1, truss_y + 0.55, at.z - 2.15), 0.40, GALVANIZED)
	yard_trim(Vector3((truss_end + mast) * 0.5, truss_y + 3.3, at.z), Vector3(reach, 0.48, 4.45), GALVANIZED)
	var cabin := yard_trim(Vector3(mast - side * 3.2, truss_y - 4.2, at.z), Vector3(5.4, 4.5, 5.3), STEEL)
	cabin.rotation.y = side * 0.08
	yard_trim(Vector3(mast - side * 3.2, truss_y - 3.85, at.z + 2.67), Vector3(3.65, 2.10, 0.09), Color("#688795"))
	if index == 0: mark_first_beam(catch_bar)

const FOOT_ELEVATION := -15.0

func build_container(at: Vector3, index: int):
	var colors := [Color("#a87d65"), Color("#718389"), Color("#bac0ad")]
	var tint: Color = colors[index % colors.size()]
	box(at, Vector3(10, 9, 22), tint, "fixture")
	for edge in [-1.0, 1.0]:
		yard_trim(at + Vector3(edge * 4.98, 4.45, 0), Vector3(0.24, 0.24, 22.2), STEEL)
		for rib in range(-9, 10, 3):
			yard_trim(at + Vector3(edge * 5.01, 0, rib), Vector3(0.13, 8.2, 0.29), tint.darkened(0.16))
	for x in [-3.2, 3.2]:
		yard_trim(at + Vector3(x, 0, 11.03), Vector3(0.25, 7.3, 0.13), STEEL)

func build_underpass():
	# Steer under the dim crosshead in the open central bay; no new system or moving hazard.
	var z := -98.0
	var y := 28.0
	box(Vector3(0, y, z), Vector3(63, 2.7, 7.5), STEEL, "fixture")
	for side in [-1, 1]:
		box(Vector3(side * 29.0, (y + FLOOR_HEIGHT) * 0.5, z), Vector3(5, y - FLOOR_HEIGHT, 6), STEEL, "fixture")
		yard_diagonal(Vector3(side * 29.0, 19, z + 3.7), Vector3(side * 20.0, y, z + 3.7), 0.72, GALVANIZED)
	for i in range(-10, 11):
		var stripe := yard_trim(Vector3(i * 2.85, y - 0.76, z + 3.772), Vector3(0.46, 0.80, 0.044), PALE_SIGN)
		stripe.rotation.z = -0.35

func build_finish():
	build_roll()
	roll.scale = Vector3.ONE * 3
	box(Vector3(goal.x, -0.1, goal.z), Vector3(29, 0.2, 21), CEMENT, "finish_pad")
	for side in [-1, 1]:
		yard_trim(goal + Vector3(side * 12.0, -5.98, 0), Vector3(0.66, 0.04, 18), SIGNAL)
		box(goal + Vector3(side * 16.6, -6, -7), Vector3(1.7, 11, 2), STEEL, "fixture")
		yard_trim(goal + Vector3(side * 16.6, -1.12, -7), Vector3(2.4, 2.0, 2.3), PALE_SIGN)
