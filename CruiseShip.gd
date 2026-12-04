extends "res://GiantBathroom.gd"

const HULL := Color("#284d6d")
const DEEP_BLUE := Color("#23364e")
const DECK := Color("#98724d")
const RED := Color("#b35645")
const BRASS := Color("#e9b554")
const LINE_IVORY := Color("#d1c4a6")
const GLASS := Color("#517d91")
# Catch centers are authored against the actual fore-aft arc. Body trim never
# gains pointer or player collision: only clean, visible gantries do.
const CATCHES := [
	Vector3(0, 26, -25), Vector3(-7, 26, -66),
	Vector3(-13, 25, -111), Vector3(6, 29, -165),
	Vector3(12, 28, -203), Vector3(0, 25, -237),
]
const BOW_Z := -263.0
const RECOVERY_CATCH := Vector3(-8, 12.0, -63)

func level_key() -> String: return "level4"
func level_goal() -> Vector3: return Vector3(0, 6, BOW_Z)
func course_distance() -> float: return clampf(-player.position.z / -BOW_Z, 0, 1) * LENGTH

func stars_for_time(ms: int) -> int:
	if ms <= 18000: return 3
	if ms <= 26000: return 2
	return 1

func ready_to_swing():
	super.ready_to_swing()
	title.text = "Cruise Ship"
	detail.text = "263 m   ·   ★★★ 18 s   ·   ★★ 26 s\nCoins  %d" % wallet
	if best_ms > 0: detail.text += "   ·   Best  %.2f s" % (best_ms / 1000.0)

func configure_environment(environment: Environment):
	environment.background_color = Color("#a9d6e6")
	environment.ambient_light_energy = 0.36
	sunlight_energy = 0.78

func build_room():
	course_label = "CRUISE SHIP"
	spawn_point.y += 4
	pool_surface(Vector3(0, -17, -123), Vector2(630, 650), 4.0)
	# A broad ocean horizon underneath a narrow cantilevered swing route.
	make_hull()
	make_superstructure()
	recovery_deck(Vector3(-1, -0.4, 4), Vector3(23, 1, 23))
	recovery_deck(Vector3(-8, -4.0, -50), Vector3(29, 1, 30))
	recovery_deck(Vector3(4, -4.0, -178), Vector3(29, 1, 31))
	make_recovery_hoop(RECOVERY_CATCH)
	make_recovery_hoop(Vector3(9, 12.0, -192))
	for i in range(CATCHES.size()):
		make_gantry(CATCHES[i], i in [2, 3])
	detail_hull()

func visual_box(center: Vector3, size: Vector3, colour: Color) -> MeshInstance3D:
	var panel := box(center, size, colour) as MeshInstance3D
	panel.set_meta("solid_fixture", true)
	return panel

func visual_pipe(a: Vector3, b: Vector3, radius: float, colour: Color):
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = a.distance_to(b)
	mesh.radial_segments = 10
	var pipe := part(self, (a+b)*0.5, mesh, colour)
	pipe.basis = Basis(Quaternion(Vector3.UP, (b-a).normalized()))
	pipe.set_meta("solid_fixture", true)

func make_hull():
	# One ship silhouette, with a tapered bow and a blush bootstripe.
	var stations := [
		Vector2(20, 19), Vector2(5, 34), Vector2(-210, 34),
		Vector2(-248, 24), Vector2(-279, 2),
	]
	for j in range(stations.size()-1):
		for stripe in [[-15.0, -12.0, RED], [-12.0, -5.0, HULL], [-5.0, -3.4, LINE_IVORY]]:
			var a: Vector2 = stations[j]
			var b: Vector2 = stations[j+1]
			var st := SurfaceTool.new()
			st.begin(Mesh.PRIMITIVE_TRIANGLES)
			for side in [-1.0, 1.0]:
				var points := [
					Vector3(18+side*a.y, stripe[0], a.x), Vector3(18+side*b.y, stripe[0], b.x),
					Vector3(18+side*b.y, stripe[1], b.x), Vector3(18+side*a.y, stripe[1], a.x),
				]
				for k in ([0,1,2,0,2,3] if side > 0 else [0,2,1,0,3,2]):
					st.add_vertex(points[k])
			st.generate_normals()
			var side_panel := MeshInstance3D.new()
			side_panel.mesh = st.commit()
			var finish := StandardMaterial3D.new()
			finish.albedo_color = stripe[2]
			finish.cull_mode = BaseMaterial3D.CULL_DISABLED
			side_panel.material_override = finish
			side_panel.set_meta("solid_fixture", true)
			add_child(side_panel)
	# Leave the port-side approach visually open; the solid recovery decks
	# are distinct boards rather than a collision blanket over the ocean.
	visual_box(Vector3(30, -3.5, -103), Vector3(38, 0.9, 230), DECK)
	visual_box(Vector3(18, -3.6, -236), Vector3(42, 0.8, 31), DECK)
	visual_box(Vector3(15, -4.0, -258), Vector3(24, 0.7, 19), DECK)

func make_superstructure():
	visual_box(Vector3(30, 4.8, -92), Vector3(25, 16, 140), LINE_IVORY)
	visual_box(Vector3(31, 14, -116), Vector3(23, 3.1, 103), LINE_IVORY)
	visual_box(Vector3(28, 19, -149), Vector3(26, 7, 27), LINE_IVORY)
	visual_box(Vector3(28, 22.8, -150), Vector3(29, 1.25, 29), HULL)
	for i in range(7):
		visual_box(Vector3(16.7+3.7*i, 19.6, -162.56), Vector3(3.05, 2.8, 0.14), GLASS)
	for z in range(-156, -24, 8):
		visual_box(Vector3(17.45, 8, z), Vector3(0.14, 4.1, 5.0), GLASS)
		visual_box(Vector3(19.42, 14.3, z), Vector3(0.14, 1.35, 3.2), GLASS)
	visual_box(Vector3(17.27, 3.9, -93), Vector3(0.2, 0.45, 137), HULL)
	for z in [-72.0, -111.0]:
		var boat := SphereMesh.new()
		boat.radial_segments = 10
		boat.rings = 5
		var shell := part(self, Vector3(16.0, 7.3, z), boat, Color("#db855d"))
		shell.scale = Vector3(4.2, 2.5, 13.2)
		shell.set_meta("solid_fixture", true)
		visual_box(Vector3(16, 8.05, z), Vector3(3.6, 0.28, 10.2), LINE_IVORY)
		for side in [-1.0, 1.0]:
			visual_pipe(Vector3(18, 8.5, z+side*4.5), Vector3(17.3, 12, z+side*4.5), 0.12, HULL)
	for z in [-86.0, -116.0]:
		var stack := CylinderMesh.new()
		stack.top_radius = 5
		stack.bottom_radius = 5.7
		stack.height = 15
		stack.radial_segments = 12
		var body := part(self, Vector3(34, 22, z), stack, RED)
		body.rotation.x = 0.20
		body.set_meta("solid_fixture", true)
		var cap := CylinderMesh.new()
		cap.top_radius = 5.35
		cap.bottom_radius = 5.1
		cap.height = 2.25
		cap.radial_segments = 12
		var mouth := part(self, Vector3(34, 28.2, z+1.2), cap, DEEP_BLUE)
		mouth.rotation.x = 0.20
		mouth.set_meta("solid_fixture", true)
		visual_box(Vector3(29, 22.6, z), Vector3(0.28, 1.28, 7.0), LINE_IVORY)

func recovery_deck(center: Vector3, size: Vector3):
	box(center, size, DECK, "floor")
	for side in [-1.0, 1.0]:
		visual_box(center + Vector3(size.x * 0.5 * side, 0.10, 0),
			Vector3(0.33, 0.55, size.z), LINE_IVORY)
	for i in range(1, 8):
		var x := -size.x * 0.5 + size.x * i / 8.0
		visual_box(center + Vector3(x, size.y * 0.5 + 0.014, 0),
			Vector3(0.05, 0.02, size.z - 0.9), Color("#785b47"))

func make_recovery_hoop(center: Vector3):
	# A lower canopy beam on the deck gets a dropped rider back into motion.
	var beam := box(center, Vector3(9, 1.65, 3), Color("#91c4ba"), "cruise_catch")
	beam.add_to_group("cruise_gantry")
	beam.set_meta("catch_center", center)
	for side in [-1.0, 1.0]:
		var brace := center + Vector3(side * 5.2, 0, 0)
		visual_pipe(brace-Vector3.UP*16, brace, 0.44, LINE_IVORY)

func make_gantry(center: Vector3, long_commit: bool):
	var width := 22.0 if long_commit else 23.0
	var depth := 8.2 if long_commit else 9.5
	# Named physical surfaces let the portrait pilot distinguish the painted
	# underside from background furniture and from an overlapping ray.
	var catch_surface := box(center, Vector3(width, 3.4, depth), BRASS, "cruise_catch")
	catch_surface.add_to_group("cruise_gantry")
	catch_surface.set_meta("catch_center", center)
	for side in [-1.0, 1.0]:
		var leg_x: float = center.x + side * (width * 0.5 + 4.2)
		visual_pipe(Vector3(leg_x, -4, center.z), Vector3(leg_x, center.y+3, center.z), 0.68, LINE_IVORY)
		visual_pipe(Vector3(leg_x, center.y-5, center.z), center + Vector3(side*width*0.34, 2, 0), 0.56, HULL)
		visual_box(center + Vector3(side * (width * 0.5 + 0.25), 0, 0), Vector3(0.42, 3.6, depth), HULL)
		for dz in [-0.3, 0.0, 0.3]:
			visual_box(center + Vector3(side * (width * 0.5 + 0.48), -0.1, depth*dz),
				Vector3(0.05, 1.34, 0.54), LINE_IVORY)
	# Cream underside edges stop well short of the main brass aim face; this
	# preserves a consistent silhouette for the physical catch.
	for side in [-1.0, 1.0]:
		visual_box(center + Vector3(0, -0.25, side * (depth * 0.5 + 0.04)), Vector3(width-1.0, 0.23, 0.09), LINE_IVORY)

func detail_hull():
	# Portholes and railing on the starboard perimeter, outside the flight arc.
	for z in range(-220, 11, 10):
		var lamp := CylinderMesh.new()
		lamp.top_radius = 0.66
		lamp.bottom_radius = 0.66
		lamp.height = 0.12
		lamp.radial_segments = 12
		var item := part(self, Vector3(52.07, -7.2, z), lamp, LINE_IVORY)
		item.rotation.z = PI * 0.5
		item.set_meta("solid_fixture", true)
		visual_box(Vector3(49, -2.35, z), Vector3(0.15, 2.0, 0.15), LINE_IVORY)
	for y in [-1.35, -1.95]:
		visual_pipe(Vector3(49, y, -225), Vector3(49, y, 12), 0.10, LINE_IVORY)

func build_finish():
	build_roll()
	roll.scale = Vector3.ONE * 3
	box(Vector3(goal.x, -0.10, goal.z), Vector3(24, 0.2, 17), HULL, "finish_pad")
	for side in [-1.0, 1.0]:
		var outboard := Vector3(side * 11.7, 1.9, goal.z + 4.5)
		var bow := Vector3(side * 3.4, 1.9, goal.z - 11.0)
		visual_pipe(outboard, bow, 0.12, LINE_IVORY)
		visual_pipe(outboard-Vector3.UP*1.75, outboard, 0.12, LINE_IVORY)
		visual_pipe(bow-Vector3.UP*1.75, bow, 0.12, LINE_IVORY)
		visual_box(Vector3(side * 11.7, 0.06, goal.z), Vector3(0.28, 0.13, 16.0), BRASS)
		visual_pipe(Vector3(side * 11.5, 0.1, goal.z-7.2), Vector3(side * 11.5, 4.8, goal.z-7.2), 0.27, LINE_IVORY)
	visual_pipe(Vector3(-11.5, 4.8, goal.z-7.2), Vector3(11.5, 4.8, goal.z-7.2), 0.28, LINE_IVORY)

	var aura_mesh := QuadMesh.new()
	aura_mesh.size = Vector2(13, 17)
	var marker := part(self, goal + Vector3.DOWN * 5.91, aura_mesh, BRASS)
	marker.rotation.x = -PI * 0.5
	marker.set_meta("solid_fixture", true)
	marker.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var glow := ShaderMaterial.new()
	glow.shader = preload("res://RollAura.gdshader")
	glow.set_shader_parameter("pool", true)
	marker.material_override = glow
