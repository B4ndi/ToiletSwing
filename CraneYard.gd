extends "res://GiantBathroom.gd"

# The first three catches teach the fixed gantry underpass. The last three form
# a short, steep staircase to a top-out well before the lower delivery yard.
const BOOMS := [
	Vector3(0, 18.0, -29), Vector3(9, 21.5, -74), Vector3(2, 18.5, -122),
	Vector3(-15.5, 29.5, -150), Vector3(0, 41.0, -190), Vector3(7, 49.0, -225)
]
const YARD_LENGTH := 317.0
const STEEL := Color("#394a57")
const GALVANIZED := Color("#9ca7a4")
const CEMENT := Color("#a8a49a")
const DUST := Color("#a49c8e")
const SIGNAL := Color("#e5823d")
const PALE_SIGN := Color("#f2cf8b")
const RAIL_START := Vector3(0.35, 11.10, -58.0)
const RAIL_END := Vector3(0.35, 14.45, -69.20)
const RAIL_WIDTH := 3.20
const GRIND_GOLD := Color("#f0ca64")
const SIGNAL_INK := Color("#29343b")
const DISPATCH_BLUE := Color("#375e69")

var rail_grind: Node


func _ready():
	super._ready()
	rail_grind = preload("res://RailGrind.gd").install(self)
	rail_grind.add_ledge(RAIL_START, RAIL_END, -16.0, RAIL_WIDTH)


func prepare_course_move(dt: float):
	super.prepare_course_move(dt)
	if is_instance_valid(rail_grind):
		rail_grind.before_move(dt)


func finish_course_move(impact: KinematicCollision3D):
	super.finish_course_move(impact)
	if is_instance_valid(rail_grind):
		rail_grind.finish_move(impact)

func pointer_down(point: Vector2, id: int):
	if is_instance_valid(rail_grind) and not rail_grind.active.is_empty():
		return # Free aim resumes at the mapped end, not before.
	super.pointer_down(point, id)

func restart():
	if is_instance_valid(rail_grind):
		rail_grind.clear()
	super.restart()

func crash(normal: Vector3, pool := AABB()):
	if is_instance_valid(rail_grind):
		rail_grind.clear()
	super.crash(normal, pool)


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
	build_cargo_channel()
	build_dispatch_yard()
	for i in BOOMS.size():
		build_boom(i, BOOMS[i])
	build_underpass()
	mark_grind_lane()

# Station (channel centre X, half-width, Z). The retaining banks pinch
# the rail approach, bend below the gantry, open in the west loading basin,
# then squeeze back toward the high crane and existing delivery approach.
const CHANNEL := [
	Vector3(1, 30, -7), Vector3(2, 28, -28), Vector3(4, 24, -47),
	Vector3(5, 22, -67), Vector3(2, 21, -86), Vector3(-4, 19, -101),
	Vector3(-10, 18, -117), Vector3(-15, 18, -134), Vector3(-17, 23, -151),
	Vector3(-14, 29, -169), Vector3(-9, 27, -187), Vector3(-4, 22, -205),
	Vector3(1, 20, -225), Vector3(4, 22, -247), Vector3(3, 25, -265),
	Vector3(0, 24, -288), Vector3(0, 23, -318), Vector3(0, 23, -337)
]

func build_cargo_channel():
	for side in [-1.0, 1.0]:
		var wall := SurfaceTool.new()
		var cap := SurfaceTool.new()
		wall.begin(Mesh.PRIMITIVE_TRIANGLES)
		cap.begin(Mesh.PRIMITIVE_TRIANGLES)
		for i in range(CHANNEL.size() - 1):
			var a: Vector3 = CHANNEL[i]
			var b: Vector3 = CHANNEL[i + 1]
			var inner_a := Vector3(a.x + side * a.y, channel_bank_top(i), a.z)
			var inner_b := Vector3(b.x + side * b.y, channel_bank_top(i + 1), b.z)
			var toe_a := Vector3(inner_a.x - side * 2.4, FLOOR_HEIGHT - 0.03, inner_a.z)
			var toe_b := Vector3(inner_b.x - side * 2.4, FLOOR_HEIGHT - 0.03, inner_b.z)
			var far_a := Vector3(side * 53.0, inner_a.y, inner_a.z)
			var far_b := Vector3(side * 53.0, inner_b.y, inner_b.z)
			channel_quad(wall, toe_a, toe_b, inner_b, inner_a, side)
			channel_quad(cap, inner_a, inner_b, far_b, far_a, side)
			# A segmented bevel follows the same envelope as the retaining wall.
			var lip := inner_b - inner_a
			var trim := yard_trim((inner_a + inner_b) * 0.5 + Vector3(side * 0.35, 0.04, 0),
				Vector3(0.68, 0.14, lip.length() + 0.16), Color("#c7ad79"))
			trim.look_at(trim.position + lip)
		var shaped := MeshInstance3D.new()
		shaped.name = "West retaining bank" if side < 0 else "East retaining bank"
		shaped.mesh = channel_mesh(wall, Color("#596765"))
		shaped.set_meta("solid_fixture", true)
		add_child(shaped)
		add_channel_collision(shaped)
		var apron := MeshInstance3D.new()
		apron.name = "Cargo quay apron"
		apron.mesh = channel_mesh(cap, Color("#78817a"))
		apron.set_meta("solid_fixture", true)
		add_child(apron)
		add_channel_collision(apron)
	# Loading piles belong to actual widenings, rather than repeating down both
	# edges. Along the outer quay they frame, not obstruct, a real swing line.
	build_container(Vector3(39, -3.4, -36), 1)
	build_container(Vector3(47, -3.4, -68), 0)
	build_container(Vector3(-42, -2.4, -113), 2)
	build_container(Vector3(-48, -2.4, -159), 0)
	build_container(Vector3(-50, 6.3, -161), 1)
	build_container(Vector3(31, -2.3, -179), 2)
	build_container(Vector3(43, -3.8, -222), 0)

func channel_bank_top(index: int) -> float:
	if index in [5, 6, 7]: return -8.2 # lower lip through the underpass
	if index in [8, 9, 10]: return -6.4 # raised loading surface
	return -7.4

func channel_quad(surface: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, side: float):
	var corners := [a, b, c, a, c, d] if side < 0 else [a, c, b, a, d, c]
	for point in corners:
		surface.add_vertex(point)

func channel_mesh(surface: SurfaceTool, tint: Color) -> ArrayMesh:
	surface.generate_normals()
	var paint := StandardMaterial3D.new()
	paint.albedo_color = tint
	paint.roughness = 1.0
	paint.cull_mode = BaseMaterial3D.CULL_DISABLED
	surface.set_material(paint)
	return surface.commit()

func add_channel_collision(model: MeshInstance3D):
	var body := StaticBody3D.new()
	body.add_to_group("fixture")
	model.add_child(body)
	var shape := CollisionShape3D.new()
	var bank := model.mesh.create_trimesh_shape()
	bank.backface_collision = true
	shape.shape = bank
	body.add_child(shape)

func build_boom(index: int, at: Vector3):
	# Crossbar is real graspable geometry; the higher truss is an understandable load path.
	var shade := SIGNAL
	if index in [1, 2]: shade = Color("#ae6236")
	elif index in [3, 4]: shade = Color("#db9957")
	var width := 16.0 if index == 3 else 23.0
	var catch_bar := box(at, Vector3(width, 2.6, 5.2), shade, "floor")
	catch_bar.add_to_group("course_anchors")
	catch_bar.set_meta("yard_index", index)
	for side in [-1, 1]:
		yard_trim(at + Vector3((width * 0.5 - 1.3) * side, 0, 0), Vector3(0.55, 2.66, 5.25), PALE_SIGN)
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
	for x in [at.x - width * 0.5 + 2.5, at.x + width * 0.5 - 2.5]:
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
	if index == 3:
		# The shorter berth target is a cargo spreader rather than another
		# full crossbar. Keep the underside and the approach face unobscured.
		var frame_y := at.y + 4.6
		for edge in [-1.0, 1.0]:
			yard_diagonal(Vector3(at.x + edge * 6.3, at.y + 1.3, at.z + 2.28),
				Vector3(at.x + edge * 1.2, frame_y, at.z + 2.28), 0.43, STEEL)
			yard_trim(Vector3(at.x + edge * 6.9, at.y + 0.64, at.z + 2.62),
				Vector3(1.2, 0.78, 0.042), PALE_SIGN)
		yard_trim(Vector3(at.x, frame_y + 0.15, at.z), Vector3(3.1, 0.7, 4.4), STEEL)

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

	if index == 1:
		build_hanging_load(Vector3(-4.55, truss_y, at.z), -4.5, Vector3(5.6, 4.7, 5.1),
			Color("#7e5957"), -0.18, true)
	elif index == 3:
		build_hanging_load(Vector3(15.0, truss_y, at.z), 18.0, Vector3(7.0, 4.8, 5.8),
			Color("#52787c"), 0.20, false)

func build_hanging_load(hoist: Vector3, height: float, size: Vector3, paint: Color, yaw: float, crossed: bool):
	# Cargo has no body/aim surface. Dark corner frame and steel line read
	# differently from the orange swing bars and the gold driveable rails.
	var center := Vector3(hoist.x, height, hoist.z)
	var rotate := Basis(Vector3.UP, yaw)
	var frame := Color("#333b41")
	var straps := Color("#727778")
	var trolley := yard_trim(hoist + Vector3.DOWN * 0.84, Vector3(1.90, 1.25, 4.65), frame)
	trolley.name = "Cargo Hoist"
	var body := yard_trim(center, size, paint)
	body.rotation.y = yaw
	body.name = "Suspended Cargo"
	body.add_to_group("yard_hanging_loads")
	var top := height + size.y * 0.5
	var hook := Vector3(center.x, top + 3.2, center.z)
	# A straight cable drops from the trolley into a block with four slings.
	var cable_top := hoist.y - 1.45
	yard_trim(Vector3(hoist.x, (cable_top + hook.y) * 0.5, hoist.z),
		Vector3(0.21, cable_top - hook.y, 0.21), frame)
	yard_trim(hook, Vector3(0.86, 0.74, 0.75), straps)
	for side in [-1.0, 1.0]:
		for end in [-1.0, 1.0]:
			var corner := center + rotate * Vector3(side * (size.x * 0.5 - 0.22), 0, end * (size.z * 0.5 - 0.22))
			var post := yard_trim(corner, Vector3(0.37, size.y + 0.16, 0.37), frame)
			post.rotation.y = yaw
			yard_diagonal(hook - Vector3.UP * 0.21, corner + Vector3.UP * (size.y * 0.5 + 0.10), 0.15, straps)
		for edge in [-1.0, 1.0]:
			var rail := yard_trim(center + rotate * Vector3(0, side * size.y * 0.46, edge * size.z * 0.5),
				Vector3(size.x, 0.30, 0.28), frame)
			rail.rotation.y = yaw
	for n in [-1.0, 0.0, 1.0]:
		if crossed and is_zero_approx(n): continue
		var brace := yard_trim(center + rotate * Vector3(0 if crossed else n * size.x * 0.23, 0, size.z * 0.5 + 0.045),
			Vector3(0.32, size.y * (1.30 if crossed else 0.83), 0.19), paint.darkened(0.23))
		brace.basis = rotate * Basis(Vector3.BACK, 0.74 * n if crossed else 0.0)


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
	# No floating action button: the cantilevered sign teaches the gold landing.
	var front_z := RAIL_START.z + 0.15
	var sign_x := RAIL_START.x + 2.95
	var sign_y := RAIL_START.y - 1.1
	var board := yard_trim(Vector3(sign_x, sign_y, front_z), Vector3(3.35, 1.55, 0.13), SIGNAL_INK)
	board.add_to_group("yard_grind_cues")
	yard_trim(Vector3(sign_x, sign_y + 0.63, front_z + 0.071), Vector3(3.17, 0.13, 0.016), GRIND_GOLD)
	yard_trim(Vector3(sign_x, sign_y - 0.63, front_z + 0.071), Vector3(3.17, 0.10, 0.016), GRIND_GOLD)
	var label := yard_sign_text(Vector3(sign_x, sign_y + 0.16, front_z + 0.081), "LAND HERE", 0.0095, GRIND_GOLD)
	label.add_to_group("yard_grind_cues")
	yard_sign_text(Vector3(sign_x, sign_y - 0.39, front_z + 0.081), "AUTO GRIND", 0.0085, Color("#ebdfba"))
	yard_trim(Vector3(RAIL_START.x + 1.5, sign_y - 0.2, front_z - 0.4), Vector3(3.4, 0.24, 0.22), STEEL)
	for i in range(1, 5):
		for side in [-1.0, 1.0]:
			var edge := RAIL_START.lerp(RAIL_END, i * 0.2)
			yard_trim(edge + Vector3(side * RAIL_WIDTH * 0.5, -0.28, 0),
				Vector3(0.05, 0.2, 0.7), GRIND_GOLD)
	yard_trim(RAIL_END + Vector3(0, -0.17, 0.30), Vector3(RAIL_WIDTH, 0.38, 0.5), PALE_SIGN)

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
