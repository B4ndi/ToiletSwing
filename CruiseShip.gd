extends "res://GiantBathroom.gd"

const HULL := Color("#284d6d")
const DEEP_BLUE := Color("#23364e")
const DECK := Color("#98724d")
const RED := Color("#b35645")
const BRASS := Color("#e9b554")
const LINE_IVORY := Color("#d1c4a6")
const GLASS := Color("#517d91")
const SHELTER_MINT := Color("#71b8aa")
const CANOPY_NAVY := Color("#345773")
const LIFEBOAT_ORANGE := Color("#d96b37")
# Catch centers are authored against the actual fore-aft arc. Body trim never
# gains pointer or player collision: only clean, visible gantries do.
const CATCHES := [
	Vector3(0, 26, -25), Vector3(-7, 26, -66),
	Vector3(-13, 25, -111), Vector3(6, 29, -165),
	Vector3(12, 28, -203), Vector3(0, 25, -237),
	# Sweep out beyond the port rail before banking back onto the bow.
	Vector3(-13, 23, -284), Vector3(-24, 26, -345), Vector3(-9, 27, -394),
]
const BOW_Z := -425.0
const RECOVERY_CATCH := Vector3(-8, 12.0, -63)
const PORT_RECOVERY := Vector3(-9, 11.0, -270)
const SHELTER_CATCHES := [PORT_RECOVERY, Vector3(6, 13, -305), Vector3(2, 15, -343)]

func level_key() -> String: return "level4"
func level_goal() -> Vector3: return Vector3(0, 5, BOW_Z)
func course_distance() -> float: return clampf(-player.position.z / -BOW_Z, 0, 1) * LENGTH

func stars_for_time(ms: int) -> int:
	if ms <= 26000: return 3
	if ms <= 36000: return 2
	return 1

func ready_to_swing():
	super.ready_to_swing()
	title.text = "Cruise Ship"
	detail.text = "425 m   ·   ★★★ 26 s   ·   ★★ 36 s\nCoins  %d" % wallet
	if best_ms > 0: detail.text += "   ·   Best  %.2f s" % (best_ms / 1000.0)

func configure_environment(environment: Environment):
	environment.background_color = Color("#a9d6e6")
	environment.ambient_light_energy = 0.36
	sunlight_energy = 0.78

func build_room():
	course_label = "CRUISE SHIP"
	spawn_point.y += 4
	pool_surface(Vector3(0, -17, -213), Vector2(630, 760), 4.0)
	# A broad ocean horizon underneath a narrow cantilevered swing route.
	make_hull()
	make_superstructure()
	recovery_deck(Vector3(-1, -0.4, 4), Vector3(23, 1, 23))
	recovery_deck(Vector3(-8, -4.0, -50), Vector3(29, 1, 30))
	recovery_deck(Vector3(4, -4.0, -178), Vector3(29, 1, 31))
	recovery_deck(Vector3(-5, -4.0, -257), Vector3(33, 1, 37))
	recovery_deck(Vector3(-4, -4.0, -383), Vector3(38, 1, 25))
	make_recovery_hoop(RECOVERY_CATCH)
	make_recovery_hoop(Vector3(9, 12.0, -192))
	for cover in SHELTER_CATCHES:
		make_recovery_hoop(cover, "SHELTER" if cover == PORT_RECOVERY else "PROMENADE")
	make_promenade_awning()
	build_shelter_curve()
	for i in range(CATCHES.size()):
		make_gantry(CATCHES[i], i in [2, 3, 6, 7, 8])
	paint_davit(CATCHES[6], "OPEN WATER")
	paint_davit(CATCHES[7], "KEEP HIGH")
	paint_davit(CATCHES[8], "BOW")
	make_foredeck()
	detail_hull()

const Rounded := preload("res://RoundedCourseMesh.gd")

func ship_shell(center: Vector3, size: Vector3, radius: float, color: Color, label: String):
	return Rounded.place(self, center, Rounded.prism(size, radius), material(color), label)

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
	# Depth stations with a full, bulbous stern and a narrower round-tip bow.
	var stations := Rounded.sample_line(PackedVector3Array([
		Vector3(0.1,0,22), Vector3(15,0,21), Vector3(25,0,15), Vector3(32,0,5),
		Vector3(35,0,-17), Vector3(37,0,-56), Vector3(37,0,-121), Vector3(35.5,0,-192),
		Vector3(32,0,-249), Vector3(30,0,-297), Vector3(30,0,-344), Vector3(28.5,0,-377),
		Vector3(24,0,-403), Vector3(18,0,-423), Vector3(9,0,-439), Vector3(0.1,0,-447)]), 6)
	for stripe in [[-15.0,-12.0,0.75,0.91,RED],[-12.0,-5.0,0.91,1.0,HULL],[-5.0,-3.4,1.0,0.985,LINE_IVORY]]:
		var skin := SurfaceTool.new()
		skin.begin(Mesh.PRIMITIVE_TRIANGLES)
		skin.set_smooth_group(0)
		for side in [-1.0,1.0]:
			for i in range(stations.size() - 1):
				var a := stations[i]
				var b := stations[i+1]
				var points := [
					Vector3(18+side*a.x*stripe[2],stripe[0],a.z),Vector3(18+side*b.x*stripe[2],stripe[0],b.z),
					Vector3(18+side*b.x*stripe[3],stripe[1],b.z),Vector3(18+side*a.x*stripe[3],stripe[1],a.z)]
				for k in ([0,1,2,0,2,3] if side > 0 else [0,2,1,0,3,2]):
					skin.add_vertex(points[k])
		skin.index()
		skin.generate_normals()
		var finish := StandardMaterial3D.new()
		finish.albedo_color = stripe[4]
		finish.roughness = 0.71
		finish.cull_mode = BaseMaterial3D.CULL_DISABLED
		Rounded.place(self, Vector3.ZERO, skin.commit(), finish, "Swept hull band")
	# Keep open port water around the isolated recovery decks and sheltered ribbon.
	ship_shell(Vector3(30, -3.5, -103), Vector3(38, 0.9, 230), 14, DECK, "Main deck")
	ship_shell(Vector3(30, -3.6, -294), Vector3(38, 0.8, 152), 14, DECK, "Promenade deck")
	ship_shell(Vector3(18, -3.6, -397), Vector3(40, 0.8, 59), 15, DECK, "Bow deck")
	ship_shell(Vector3(15, -4.0, -427), Vector3(24, 0.7, 19), 8.5, DECK, "Bow tip deck")


func deck_ribbon(stations: Array[Vector2], half_width: float, height: float, tint: Color, solid := false):
	# One watertight-width ribbon, not a row of square floating platforms.
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for index in range(stations.size() - 1):
		var near := stations[index]
		var far := stations[index + 1]
		var corners := [
			Vector3(near.x - half_width, height, near.y), Vector3(near.x + half_width, height, near.y),
			Vector3(far.x - half_width, height, far.y), Vector3(far.x + half_width, height, far.y),
		]
		for i in [0, 2, 1, 1, 2, 3]:
			surface.add_vertex(corners[i])
	surface.generate_normals()
	var panel := MeshInstance3D.new()
	panel.mesh = surface.commit()
	panel.material_override = material(tint)
	add_child(panel)
	panel.set_meta("solid_fixture", true)
	if solid:
		var body := StaticBody3D.new()
		body.add_to_group("floor")
		panel.add_child(body)
		var pad_shape := CollisionShape3D.new()
		var surface_shape := panel.mesh.create_trimesh_shape()
		surface_shape.backface_collision = true
		pad_shape.shape = surface_shape
		body.add_child(pad_shape)

func build_shelter_curve():
	var course: Array[Vector2] = [
		Vector2(1, -272), Vector2(2, -282), Vector2(4.6, -294), Vector2(7.4, -306),
		Vector2(8.2, -317), Vector2(7.4, -328), Vector2(5.8, -339), Vector2(4, -352),
		Vector2(2.5, -366), Vector2(2.2, -375)]
	deck_ribbon(course, 6.5, -3.48, DECK, true)
	deck_ribbon(course, 0.30, -3.463, SHELTER_MINT)
	for side in [-1.0, 1.0]:
		var edge: Array[Vector2] = []
		for marker in course:
			edge.append(marker + Vector2(side * 6.24, 0))
		deck_ribbon(edge, 0.18, -3.455, LINE_IVORY)
		for i in range(edge.size() - 1):
			var a := Vector3(edge[i].x, -2.26, edge[i].y)
			var b := Vector3(edge[i+1].x, -2.26, edge[i+1].y)
			visual_pipe(a, b, 0.12, LINE_IVORY)
			visual_pipe(a-Vector3.UP*1.15, a, 0.17, CANOPY_NAVY)

func make_superstructure():
	ship_shell(Vector3(30, 4.8, -92), Vector3(25, 16, 140), 9, LINE_IVORY, "Rounded passenger block")
	ship_shell(Vector3(31, 14, -116), Vector3(23, 3.1, 103), 8.2, LINE_IVORY, "Rounded upper promenade")
	ship_shell(Vector3(28, 19, -149), Vector3(26, 7, 27), 8, LINE_IVORY, "Wheelhouse")
	ship_shell(Vector3(28, 22.8, -150), Vector3(29, 1.25, 29), 9.2, HULL, "Wheelhouse visor")
	# Windows sit on the flat bridge front and turn around its curved corners.
	for x in [24.7, 28.0, 31.3]:
		visual_box(Vector3(x, 19.6, -162.56), Vector3(2.72, 2.8, 0.14), GLASS)
	for side in [-1.0,1.0]:
		var normal := Vector3(side*0.62,0,-0.785)
		var corner := Vector3(28+side*5,19.6,-154.5) + normal * 8.09
		var pane := visual_box(corner,Vector3(2.7,2.8,0.18),GLASS)
		pane.look_at(corner + normal)
	for z in range(-147, -31, 8):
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

func make_recovery_hoop(center: Vector3, caption := "SAFE DECK"):
	# A lower canopy beam on the deck gets a dropped rider back into motion.
	var beam := box(center, Vector3(9, 1.65, 3), SHELTER_MINT, "cruise_catch")
	beam.add_to_group("cruise_gantry")
	beam.set_meta("catch_center", center)
	for side in [-1.0, 1.0]:
		var brace := center + Vector3(side * 5.2, 0, 0)
		visual_pipe(brace-Vector3.UP*16, brace, 0.44, LINE_IVORY)
		var wing := center + Vector3(side * 5.15, 0.89, 0)
		visual_box(wing, Vector3(1.45, 0.28, 3.0), CANOPY_NAVY)
		visual_box(wing + Vector3(0, -0.07, 1.54), Vector3(1.5, 0.38, 0.1), SHELTER_MINT)
	mark_panel(center + Vector3(0, -0.04, 1.52), caption, 142, 0.009, DEEP_BLUE)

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
		var exposed := center.z == CATCHES[7].z
		var leg_tint := HULL if exposed else LINE_IVORY
		visual_pipe(Vector3(leg_x, -4, center.z), Vector3(leg_x, center.y+3, center.z), 0.68, leg_tint)
		visual_pipe(Vector3(leg_x, center.y-5, center.z), center + Vector3(side*width*0.34, 2, 0), 0.56, HULL)
		visual_box(center + Vector3(side * (width * 0.5 + 0.25), 0, 0), Vector3(0.42, 3.6, depth), HULL)
		for dz in [-0.3, 0.0, 0.3]:
			visual_box(center + Vector3(side * (width * 0.5 + 0.48), -0.1, depth*dz),
				Vector3(0.05, 1.34, 0.54), LINE_IVORY)
	# Cream underside edges stop well short of the main brass aim face; this
	# preserves a consistent silhouette for the physical catch.
	for side in [-1.0, 1.0]:
		visual_box(center + Vector3(0, -0.25, side * (depth * 0.5 + 0.04)), Vector3(width-1.0, 0.23, 0.09), LINE_IVORY)

func mark_panel(at: Vector3, caption: String, font_size: int, pixel_size: float, ink := LINE_IVORY):
	var label := Label3D.new()
	label.text = caption
	label.font_size = font_size
	label.pixel_size = pixel_size
	label.outline_size = 0
	label.modulate = ink
	label.position = at
	add_child(label)

func paint_davit(center: Vector3, caption: String):
	var front := center + Vector3(0, 0.73, 4.15)
	visual_box(front, Vector3(12.0, 1.45, 0.12), DEEP_BLUE)
	mark_panel(front + Vector3(0, 0.0, 0.075), caption, 128, 0.01)
	# Broad painted chevrons, visible even before the lettering resolves.
	for side in [-1.0, 1.0]:
		for index in 2:
			for bend in [-1.0, 1.0]:
				var stripe := visual_box(front + Vector3(side*(7.2 + index*0.90), bend*0.29, 0.09),
					Vector3(0.25, 0.84, 0.06), LINE_IVORY)
				stripe.rotation.z = side*bend*0.53

func make_promenade_awning():
	# Put a deep fabric wing beside the actual mint hoop. The open center
	# remains visible from the deck and the main flight line stays clear.
	visual_box(Vector3(0.95, 5.65, -266.0), Vector3(5.2, 0.38, 14.0), CANOPY_NAVY)
	visual_box(Vector3(-1.66, 5.48, -266.0), Vector3(0.15, 0.56, 14.0), SHELTER_MINT)
	visual_box(Vector3(0.95, 5.49, -258.98), Vector3(5.3, 0.53, 0.16), SHELTER_MINT)
	for z in [-260.0, -271.8]:
		visual_pipe(Vector3(-1.55, -3.36, z), Vector3(-1.55, 5.48, z), 0.18, LINE_IVORY)
		visual_pipe(Vector3(3.40, -3.36, z), Vector3(3.40, 5.48, z), 0.18, LINE_IVORY)
	# Shelter the outer edge of the recovery deck rather than the fast line.
	# The mint edge is decorative, not a grind or a new collision surface.
	visual_box(Vector3(10.5, 3.4, -253), Vector3(5.2, 0.32, 28), Color("#37607b"))
	visual_box(Vector3(7.86, 3.26, -253), Vector3(0.14, 0.33, 28), LINE_IVORY)
	visual_box(Vector3(10.7, -2.15, -256), Vector3(0.23, 0.18, 21), Color("#91c4ba"))
	for offset in [-8.0, -3.0, 3.0, 8.0]:
		visual_box(Vector3(10.7, -2.83, -256+offset), Vector3(0.22, 1.14, 0.26), HULL)

func make_foredeck():
	# The steel-blue promenade gives way to the lifeboat gap and open ocean.
	# All details here are silhouette only; only the named gantries and decks
	# above participate in player or plunger collision.
	ship_shell(Vector3(27, 3.5, -246), Vector3(22, 14, 49), 9, LINE_IVORY, "Foredeck lounge")
	ship_shell(Vector3(26, 10.65, -246), Vector3(25, 0.9, 51), 10, HULL, "Foredeck lounge visor")
	for z in [-234.0, -242.0, -250.0, -258.0]:
		visual_box(Vector3(15.92, 5.3, z), Vector3(0.15, 3.0, 7.0), GLASS)
	for z in [-289.0, -310.0, -332.0]:
		visual_box(Vector3(19, -1.5, z), Vector3(7.0, 1.7, 14.0), HULL)
		visual_box(Vector3(17.6, -0.57, z), Vector3(6.6, 0.22, 12.2), Color("#ca7657"))
		visual_pipe(Vector3(22, 0.5, z-5), Vector3(25, 4.7, z-5), 0.20, LINE_IVORY)
		visual_pipe(Vector3(22, 0.5, z+5), Vector3(25, 4.7, z+5), 0.20, LINE_IVORY)
	# The last real davit overhangs two broad orange lifeboats. Their cradles
	# stay to starboard while the actual gold underside remains the swing cue.
	for station in [Vector2(6.6, -387.8), Vector2(6.6, -398.7), Vector2(13.4, -429.2)]:
		var x: float = station.x
		var z: float = station.y
		var rescue_boat := SphereMesh.new()
		rescue_boat.radial_segments = 12
		rescue_boat.rings = 6
		var launch := part(self, Vector3(x, 0.84 if z < -420.0 else -1.38, z), rescue_boat, LIFEBOAT_ORANGE)
		launch.scale = Vector3(5.8, 3.1, 10.2)
		launch.set_meta("solid_fixture", true)
		var rise := 2.22 if z < -420.0 else 0.0
		visual_box(Vector3(x, rise - 0.24, z), Vector3(3.6, 0.23, 7.4), LINE_IVORY)
		for window in [-2.35, 0.0, 2.35]:
			visual_box(Vector3(x - 2.31, rise - 0.96, z+window), Vector3(0.22, 0.42, 1.20), DEEP_BLUE)
		for side in [-1.0, 1.0]:
			if rise > 0.0:
				# The bow tender sits in an actual deck cradle, not on flying davit wires.
				var crib := Vector3(x + 0.3, -2.0, z + side * 2.4)
				visual_box(crib, Vector3(3.9, 0.34, 0.66), HULL)
				for end in [-1.0, 1.0]:
					visual_pipe(crib + Vector3(end * 1.6, -1.5, 0),
						crib + Vector3(end * 0.8, 2.23, 0), 0.14, LINE_IVORY)
			else:
				visual_pipe(Vector3(x + 0.9, -1.0, z + side * 3.7),
					Vector3(x + 3.4, 6.0, z + side * 3.7), 0.15, HULL)
	# Center the mast behind the bow reading, away from the actual flight arc.
	visual_pipe(Vector3(15, -3.8, -414), Vector3(15, 25.0, -414), 0.36, LINE_IVORY)
	visual_pipe(Vector3(9, 18.0, -414), Vector3(21, 18.0, -414), 0.24, HULL)
	visual_box(Vector3(17.8, 22.2, -414), Vector3(5.2, 1.95, 0.18), RED)
	visual_box(Vector3(17.8, 22.2, -413.9), Vector3(5.2, 0.44, 0.08), LINE_IVORY)

func detail_hull():
	# Portholes and railing on the starboard perimeter, outside the flight arc.
	for z in range(-350, 11, 10):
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
		visual_pipe(Vector3(49, y, -355), Vector3(49, y, 12), 0.10, LINE_IVORY)

func build_finish():
	build_roll()
	roll.scale = Vector3.ONE * 3
	box(Vector3(goal.x, -0.10, goal.z), Vector3(24, 0.2, 17), HULL, "finish_pad")
	# Deck paint curves in from port to the center of the capture; it is
	# aligned with the actual swing and does not extend the finish collider.
	for lane in [-1.0, 1.0]:
		var guide: Array[Vector2] = [
			Vector2(-6.8 + lane * 3.6, BOW_Z + 7.3),
			Vector2(-4.8 + lane * 2.9, BOW_Z + 5.2),
			Vector2(-2.85 + lane * 2.4, BOW_Z + 3.2),
			Vector2(-1.3 + lane * 2.0, BOW_Z + 1.3),
			Vector2(0.0 + lane * 1.75, BOW_Z - 0.7)]
		deck_ribbon(guide, 0.17, 0.13, LINE_IVORY)
	for end in [-7.2, 7.2]:
		visual_box(Vector3(goal.x, 0.04, goal.z + end), Vector3(20.5, 0.08, 0.32), LINE_IVORY)
	for side in [-1.0, 1.0]:
		var outboard := Vector3(side * 11.7, 1.9, goal.z + 4.5)
		var bow := Vector3(side * 3.4, 1.9, goal.z - 11.0)
		visual_pipe(outboard, bow, 0.12, LINE_IVORY)
		visual_pipe(outboard-Vector3.UP*1.75, outboard, 0.12, LINE_IVORY)
		visual_pipe(bow-Vector3.UP*1.75, bow, 0.12, LINE_IVORY)
		visual_box(Vector3(side * 11.7, 0.06, goal.z), Vector3(0.28, 0.13, 16.0), BRASS)
		visual_pipe(Vector3(side * 11.5, 0.1, goal.z-7.2), Vector3(side * 11.5, 4.8, goal.z-7.2), 0.27, LINE_IVORY)
	visual_pipe(Vector3(-11.5, 4.8, goal.z-7.2), Vector3(11.5, 4.8, goal.z-7.2), 0.28, LINE_IVORY)

	# Ship-style race pennants make the goal read above the deck edge.
	for side in [-1.0, 1.0]:
		var stanchion := Vector3(side * 9.8, 0.05, goal.z - 6.85)
		visual_pipe(stanchion, stanchion + Vector3.UP * 5.45, 0.16, HULL)
		visual_box(stanchion + Vector3(side * 0.7, 5.05, 0), Vector3(1.42, 0.93, 0.09), RED)
		visual_box(stanchion + Vector3(side * 0.7, 5.05, 0.061), Vector3(1.42, 0.25, 0.04), LINE_IVORY)
	var aura_mesh := QuadMesh.new()
	aura_mesh.size = Vector2(13, 17)
	var marker := part(self, Vector3(goal.x, 0.09, goal.z), aura_mesh, BRASS)
	marker.rotation.x = -PI * 0.5
	marker.set_meta("solid_fixture", true)
	marker.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var glow := ShaderMaterial.new()
	glow.shader = preload("res://RollAura.gdshader")
	glow.set_shader_parameter("pool", true)
	marker.material_override = glow
