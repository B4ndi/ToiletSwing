extends "res://GiantBathroom.gd"

const ATRIUM_LENGTH := 233.0
const STONE := Color("#dbc9a8")
const CONCRETE := Color("#a2b0a5")
const BRASS := Color("#c89b46")
const JADE := Color("#3c7b74")
const DUSK := Color("#756b86")
const GLASS := Color("#254854")
const SUNLIGHT := Color("#fff0cc")

# The visible underfaces are true physical catches. The lower strip is the
# obvious line under the skybridge; the diagonal canopy is an optional detour.
const CATCHES := {
	"EntranceCanopy": Vector3(0, 19, -27),
	"EastArcade": Vector3(9, 20, -60),
	"SkybridgeLow": Vector3(-6, 19, -94),
	"SkybridgeHigh": Vector3(10, 24, -96),
	"WestArcade": Vector3(-10, 21, -128),
	"EastBalcony": Vector3(10, 20, -159),
	"WestBalcony": Vector3(-8, 19, -189),
	"FinishCanopy": Vector3(0, 21, -211),
}

func level_key() -> String: return "level5"
func level_goal() -> Vector3: return Vector3(0, 6, -ATRIUM_LENGTH)
func course_distance() -> float: return clampf(-player.position.z, 0.0, ATRIUM_LENGTH) * LENGTH / ATRIUM_LENGTH

func ready_to_swing():
	super.ready_to_swing()
	title.text = "Shopping Atrium"
	hud.text = course_label
	detail.text = "%d m   ·   ★★★ 13 s   ·   ★★ 20 s\nCoins  %d" % [int(ATRIUM_LENGTH), wallet]
	if best_ms > 0: detail.text += "   ·   Best  %.2f s" % (best_ms / 1000.0)

func stars_for_time(ms: int) -> int:
	if ms <= 13000: return 3
	if ms <= 20000: return 2
	return 1

func configure_environment(env: Environment):
	env.ambient_light_color = Color("#ede8df")
	env.ambient_light_energy = 0.55
	env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	var skylight := DirectionalLight3D.new()
	skylight.rotation_degrees = Vector3(-57, -22, 0)
	skylight.light_color = SUNLIGHT
	skylight.light_energy = 0.72
	add_child(skylight)

func build_room():
	course_label = "SHOPPING ATRIUM"
	box(Vector3(0, -0.5, 3), Vector3(31, 1, 15), STONE.darkened(0.14), "break_floor")
	box(Vector3(0, -16.5, -111), Vector3(76, 1, 260), STONE.darkened(0.14), "break_floor")
	# Staggered balcony buildings, not midair blocks. The central void is 34 m wide.
	box(Vector3(-37, 20, -112), Vector3(2, 72, 265), JADE, "fixture")
	box(Vector3(37, 20, -112), Vector3(2, 72, 265), DUSK, "fixture")
	box(Vector3(0, 20, -246), Vector3(76, 72, 2), CONCRETE, "fixture")
	for side in [-1.0, 1.0]:
		arcades(side)
		var tint := JADE if side < 0 else DUSK
		for z in [-10.0, -50.0, -90.0, -130.0, -170.0, -210.0, -239.0]:
			box(Vector3(side * 33.5, 16, z), Vector3(2.2, 64, 2.6), STONE, "fixture")
			trim(Vector3(side * 32.29, 19, z), Vector3(0.14, 50, 0.7), tint)
	# Long warm luminous skylight with visible ribs and framed glass panels.
	trim(Vector3(0, 52, -112), Vector3(75, 0.55, 266), SUNLIGHT)
	for x in [-23.0, 0.0, 23.0]:
		trim(Vector3(x, 51.2, -112), Vector3(1.35, 1.25, 265), CONCRETE)
	for z in range(-236, 15, 16):
		trim(Vector3(0, 51.5, z), Vector3(75, 0.65, 0.85), STONE)
	for z in range(-235, 7, 12):
		trim(Vector3(0, -15.98, z), Vector3(72, 0.035, 0.18), Color("#9fa49d"))
		var shade := JADE if int(z / 12.0) % 2 == 0 else DUSK
		trim(Vector3(-12, -15.98, z + 2), Vector3(1.1, 0.035, 2.5), shade)
		trim(Vector3(12, -15.98, z + 2), Vector3(1.1, 0.035, 2.5), shade)
	# A narrow cream edge and brass rails make the bridge legible from below.
	box(Vector3(0, 29, -94), Vector3(43, 2.4, 7.6), STONE, "fixture")
	for dz in [-3.7, 3.7]:
		trim(Vector3(0, 30.9, -94 + dz), Vector3(43, 0.32, 0.3), BRASS)
		for x in range(-20, 21, 5):
			trim(Vector3(x, 30.4, -94 + dz), Vector3(0.28, 1.4, 0.28), BRASS)
	# Suspended bridge lighting/canopies have visibly connected brackets.
	for name: String in CATCHES:
		canopy(name, CATCHES[name])
	escalator(Vector3(-30, -15, -113), Vector3(-17, 7.4, -134), DUSK)
	escalator(Vector3(31, -15, -133), Vector3(17, 7.4, -154), JADE)

func arcades(side: float):
	var lane_tint := JADE if side < 0 else DUSK
	for z in [-25.0, -85.0, -145.0, -205.0]:
		var ledge := 18.0 if is_equal_approx(fposmod(-z - 25, 120), 0.0) == (side < 0) else 22.0
		var deck_center := side * (36.0 + ledge) * 0.5
		var span := 36.0 - ledge
		for y in [7.0, 29.0]:
			box(Vector3(deck_center, y, z), Vector3(span, 1.65, 60), STONE, "fixture")
			trim(Vector3(side * (ledge - 0.08), y + 0.35, z), Vector3(0.21, 0.72, 59.7), lane_tint)
			trim(Vector3(side * ledge, y + 2.5, z), Vector3(0.26, 0.25, 59.7), BRASS)
			for k in range(-27, 28, 9):
				trim(Vector3(side * ledge, y + 1.7, z + k), Vector3(0.24, 1.8, 0.24), BRASS)
		for y in [-8.0, 14.6, 36.4]:
			for k in [-18.0, 0.0, 18.0]:
				storefront(Vector3(side * 35.65, y, z + k), side, lane_tint)

func storefront(center: Vector3, side: float, tint: Color):
	trim(center, Vector3(0.46, 11.5, 15.5), tint)
	trim(center - Vector3(side * 0.3, 0.40, 0), Vector3(0.15, 7.6, 13.8), GLASS)
	trim(center - Vector3(side * 0.43, -4.85, 0), Vector3(0.19, 1.35, 13.8), STONE)
	for dz in [-6.9, 0.0, 6.9]:
		trim(center - Vector3(side * 0.43, 0.4, -dz), Vector3(0.21, 8.8, 0.23), BRASS)
	for dz in [-4.1, 4.1]:
		trim(center - Vector3(side * 0.48, 2.7, -dz), Vector3(0.19, 1.2, 4.4), tint.lightened(0.32))

func escalator(low: Vector3, high: Vector3, tint: Color):
	# Stair tread ribbons and coupled brass balustrades; outside the main swing airspace.
	var side := Vector3.UP.cross(high - low).normalized()
	for i in range(12):
		var p := low.lerp(high, float(i) / 11)
		var tread := trim(p, Vector3(5.6, 0.55, 2.8), CONCRETE if i % 2 == 0 else STONE)
		tread.rotation.y = atan2(side.z, -side.x)
	for s in [-1.0, 1.0]:
		var edge: Vector3 = side * (2.8 * s)
		var bottom := low + edge
		var top := high + edge
		angled_trim(bottom, top, 0.9, tint)
		angled_trim(bottom + Vector3.UP * 1.3, top + Vector3.UP * 1.3, 0.2, BRASS)

func canopy(catch_name: String, p: Vector3):
	var high := catch_name == "SkybridgeHigh"
	var low := catch_name == "SkybridgeLow"
	var facade_side := -1.0 if p.x < 0.0 else 1.0
	var gold_colour := Color("#a89db5") if high else (BRASS.lightened(0.16) if low else BRASS)
	var width := 12.0 if low else (6.0 if high else 11.0)
	var depth := 9.0 if low else 7.0
	var hood := box(p, Vector3(width, 1.5, depth), gold_colour, "fixture")
	hood.name = catch_name
	hood.add_to_group("atrium_catches")
	trim(p + Vector3(0, 0.76, 0), Vector3(width, 0.20, depth), STONE)
	for dz in [-depth * 0.45, depth * 0.45]:
		trim(p + Vector3(0, -0.45, dz), Vector3(width, 0.24, 0.31), DUSK if high else (SUNLIGHT if low else STONE))
	if low or high:
		for dz in [-2.45, 2.45]:
			angled_trim(p + Vector3(0, 0.7, dz), Vector3(p.x, 27.9, p.z + dz), 0.32, JADE)
	elif p.x == 0.0:
		for dx in [-4.8, 4.8]:
			angled_trim(p + Vector3(dx, 0.72, 0), Vector3(dx, 51.0, p.z), 0.34, CONCRETE)
		trim(Vector3(0, 51.03, p.z), Vector3(13, 0.45, 1.6), CONCRETE)
	else:
		var foot := Vector3(facade_side * 24, 28.2, p.z)
		for dz in [-2.5, 2.5]:
			angled_trim(p + Vector3(facade_side * width * 0.32, 0.55, dz), foot + Vector3(0, 0, dz), 0.55, CONCRETE)
	if catch_name == "EntranceCanopy": mark_first_beam(hood)

func trim(pos: Vector3, dimensions: Vector3, tint: Color) -> MeshInstance3D:
	var art := box(pos, dimensions, tint) as MeshInstance3D
	art.set_meta("solid_fixture", true)
	art.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return art

func angled_trim(a: Vector3, b: Vector3, width: float, tint: Color):
	var art := trim((a+b)*0.5, Vector3(width, a.distance_to(b), width), tint)
	art.basis = Basis(Quaternion(Vector3.UP, (b-a).normalized()))

func build_finish():
	build_roll()
	roll.scale = Vector3.ONE * 3
	box(Vector3(0, -0.09, goal.z), Vector3(24, 0.2, 16), JADE, "finish_pad")
	trim(Vector3(0, -6.0, goal.z - 5), Vector3(6, 17, 3.0), CONCRETE)
	for angle in [-0.55, 0.55]:
		var leaf := trim(Vector3(signf(angle)*4.6, 4.6, goal.z - 4.6), Vector3(1.2, 10.0, 2.3), BRASS)
		leaf.rotation.z = angle
	var backdrop := trim(Vector3(0, 7.6, -244.93), Vector3(25, 23.0, 0.07), GLASS)
	backdrop.name = "SculptureBackdrop"
	for x in [-11.0, 11.0]:
		trim(Vector3(x, 7.6, -244.85), Vector3(0.8, 22.8, 0.08), BRASS)
