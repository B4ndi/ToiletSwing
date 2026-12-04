extends "res://GiantBathroom.gd"

# The first three catches teach the fixed gantry underpass. The last three form
# a short, steep staircase to a top-out well before the lower delivery yard.
const BOOMS := [
	Vector3(0, 18.0, -29), Vector3(9, 21.5, -74), Vector3(2, 18.5, -122),
	Vector3(-8, 30.0, -155), Vector3(0, 41.0, -190), Vector3(7, 49.0, -225)
]
const YARD_LENGTH := 317.0
const STEEL := Color("#394a57")
const GALVANIZED := Color("#9ca7a4")
const CEMENT := Color("#a8a49a")
const DUST := Color("#a49c8e")
const SIGNAL := Color("#e5823d")
const PALE_SIGN := Color("#f2cf8b")
const GRIND_GOLD := Color("#f0ca64")
const SIGNAL_INK := Color("#29343b")
const DISPATCH_BLUE := Color("#375e69")

var rail_grind: Node


func _ready():
	super._ready()
	rail_grind = preload("res://RailGrind.gd").install(self)
	rail_grind.add_ledge(Vector3(1.75, 12.55, -54), Vector3(1.75, 12.55, -67), -16.0)


func prepare_course_move(dt: float):
	super.prepare_course_move(dt)
	if is_instance_valid(rail_grind):
		rail_grind.before_move(dt)


func level_key() -> String: return "level3"
func level_goal() -> Vector3: return Vector3(0, 6, -YARD_LENGTH)
func course_distance() -> float: return clampf(-player.position.z, 0.0, YARD_LENGTH) * LENGTH / YARD_LENGTH

func ready_to_swing():
	super.ready_to_swing()
	title.text = "Crane Yard"
	detail.text = "317 m   ·   ★★★ 24 s   ·   ★★ 34 s\nCoins  %d" % wallet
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
	build_dispatch_yard()
	for i in BOOMS.size():
		build_boom(i, BOOMS[i])
	build_underpass()
	mark_grind_lane()

func build_boom(index: int, at: Vector3):
	# Crossbar is real graspable geometry; the higher truss is an understandable load path.
	var shade := SIGNAL
	if index in [1, 2]: shade = Color("#ae6236")
	elif index in [3, 4]: shade = Color("#db9957")
	var catch_bar := box(at, Vector3(23.0, 2.6, 5.2), shade, "floor")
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
	# The final boom reads as a distinct high crane, not a sixth identical hoop.
	if index == BOOMS.size() - 1:
		var tip := truss_end + 0.4 * side
		for face in [-1.0, 1.0]:
			yard_diagonal(Vector3(mast, truss_y + 15.8, at.z + 2.15 * face),
				Vector3(tip, truss_y + 3.55, at.z + 2.15 * face), 0.5, STEEL)
		yard_trim(Vector3(mast, truss_y + 9.6, at.z), Vector3(3.4, 14.6, 3.9), STEEL)
		yard_trim(Vector3(mast, truss_y + 16.9, at.z), Vector3(4.6, 0.92, 4.4), PALE_SIGN)
		# Painted narrow markers hug the approach face; the actual ray target stays the crossbar.
		for x in [-7.5, 7.5]:
			yard_trim(at + Vector3(x, -0.4, 2.605), Vector3(0.9, 1.05, 0.03), PALE_SIGN)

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

func build_dispatch_yard():
	# Crossing the ribbed stack at height makes the free-flight exit read as an
	# overtake followed by descent. The yard channel beyond is wider than its pad.
	build_container(Vector3(0, -11.5, -268), 5)
	build_container(Vector3(0, -2.5, -268), 6)
	build_container(Vector3(0, 6.5, -268), 7)
	build_container(Vector3(-12.0, -11.5, -271), 6)
	build_container(Vector3(-12.0, -2.5, -271), 5)
	build_container(Vector3(12.0, -11.5, -265), 7)
	build_container(Vector3(12.0, -2.5, -265), 6)
	for side in [-1, 1]:
		build_container(Vector3(side * 23.0, -11.5, -292), 6 if side == 1 else 5)
		build_container(Vector3(side * 23.0, -2.5, -292), 7)
		var wall := box(Vector3(side * 22.0, -5.8, -318), Vector3(3.2, 20.0, 31.0), CEMENT, "fixture")
		wall.set_meta("delivery_wall", true)
		yard_trim(Vector3(side * 22.0, 4.28, -318), Vector3(3.28, 0.14, 31.1), PALE_SIGN)
		yard_trim(Vector3(side * 20.36, -0.18, -311), Vector3(0.1, 0.37, 18.0), GALVANIZED)

func yard_sign_text(at: Vector3, words: String, size: float, tint: Color) -> Label3D:
	var label := Label3D.new()
	label.text = words
	label.font_size = 60
	label.pixel_size = size
	label.modulate = tint
	label.outline_size = 0
	label.shaded = false
	add_child(label)
	label.position = at
	return label

func mark_grind_lane():
	# The narrow gold strip is a real ledge. Its bracket-mounted sign sits
	# below the entry height, so it cannot read as a wider surface to land on.
	var front_z := -53.83
	# Real portrait captures showed a centered sign get hidden by Shitter
	# as the prompt arrives. Cantilever the plate away from the ride line.
	var sign_x := 4.45
	var board := yard_trim(Vector3(sign_x, 11.4, front_z), Vector3(3.5, 1.53, 0.13), SIGNAL_INK)
	board.add_to_group("yard_grind_cues")
	yard_trim(Vector3(sign_x, 12.03, front_z + 0.071), Vector3(3.33, 0.13, 0.016), GRIND_GOLD)
	yard_trim(Vector3(sign_x, 10.68, front_z + 0.071), Vector3(3.33, 0.10, 0.016), GRIND_GOLD)
	var label := yard_sign_text(Vector3(sign_x, 11.56, front_z + 0.081), "GRIND", 0.013, GRIND_GOLD)
	label.add_to_group("yard_grind_cues")
	yard_sign_text(Vector3(sign_x, 10.98, front_z + 0.081), "OPTIONAL", 0.0085, Color("#ebdfba"))
	yard_trim(Vector3(1.75, 11.8, -54.56), Vector3(0.32, 0.22, 1.47), STEEL)
	yard_trim(Vector3(3.10, 11.8, -53.98), Vector3(2.94, 0.21, 0.18), STEEL)
	yard_diagonal(Vector3(1.75, 10.6, -54.14), Vector3(3.70, 11.65, -54.14), 0.16, STEEL)
	for z in [-56.0, -58.6, -61.2, -63.8, -66.1]:
		for side in [-1.0, 1.0]:
			# Thin reflectors follow the real ledge edge but leave the top
			# surface and its precise alignment stencil untouched.
			yard_trim(Vector3(1.75 + side * 0.49, 12.25, z), Vector3(0.05, 0.20, 0.67), GRIND_GOLD)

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
	box(Vector3(goal.x, -0.1, goal.z), Vector3(29, 0.2, 21), DISPATCH_BLUE, "finish_pad")
	# Read a single contrasting bay and two tall painted badges after the
	# top-out, without putting any new collision in the descent.
	for z in [-6.5, 7.2]:
		yard_trim(Vector3(goal.x, 0.022, goal.z + z), Vector3(22.2, 0.045, 0.36), PALE_SIGN)
	for side in [-1.0, 1.0]:
		var stripe := yard_trim(Vector3(goal.x + side * 3.5, 0.027, goal.z + 4.2),
			Vector3(5.95, 0.043, 0.50), PALE_SIGN)
		stripe.rotation.y = side * -0.43
		var badge := yard_trim(Vector3(goal.x + side * 16.6, -1.0, goal.z - 5.76),
			Vector3(1.82, 2.27, 0.09), DISPATCH_BLUE)
		badge.add_to_group("yard_delivery_cues")
		yard_trim(Vector3(goal.x + side * 16.6, 0.13, goal.z - 5.69), Vector3(1.64, 0.19, 0.04), PALE_SIGN)
	for side in [-1, 1]:
		yard_trim(goal + Vector3(side * 12.0, -5.98, 0), Vector3(0.66, 0.04, 18), SIGNAL)
		box(goal + Vector3(side * 16.6, -6, -7), Vector3(1.7, 11, 2), STEEL, "fixture")
		yard_trim(goal + Vector3(side * 16.6, -1.12, -7), Vector3(2.4, 2.0, 2.3), PALE_SIGN)
