extends "res://GiantBathroom.gd"

const HULL := Color("#284d6d")
const DEEP_BLUE := Color("#23364e")
const DECK := Color("#98724d")
const RED := Color("#b35645")
const BRASS := Color("#e9b554")
const LINE_IVORY := Color("#d1c4a6")
const GLASS := Color("#517d91")
const SHELTER_MINT := Color("#71b8aa")
const NAVY_FITTING := Color("#284c64")
const CANOPY_NAVY := Color("#345773")
const Liner := preload("res://CruiseLiner.gd")
# Catch centers are authored against the actual fore-aft arc. Structural steel blocks the rider;
# the grab mask still contains only the intended, visible gantries.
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
const PORTHOLE_DAVIT := Vector3(-6.0, 10.0, -326.0)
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
	Liner.build(self)
	recovery_deck(Vector3(-1, -0.4, 4), Vector3(23, 1, 23))
	recovery_deck(Vector3(-8, -4.0, -50), Vector3(29, 1, 30))
	recovery_deck(Vector3(4, -4.0, -178), Vector3(29, 1, 31))
	recovery_deck(Vector3(-5, -4.0, -257), Vector3(33, 1, 37))
	recovery_deck(Vector3(-4, -4.0, -383), Vector3(38, 1, 25))
	make_recovery_hoop(RECOVERY_CATCH)
	make_recovery_hoop(Vector3(9, 12.0, -192))
	for cover in SHELTER_CATCHES:
		make_recovery_hoop(cover, "SHELTER" if cover == PORT_RECOVERY else ("PROMENADE" if cover.z > -320.0 else ""))
	make_porthole_davit()
	make_promenade_awning()
	build_shelter_curve()
	for i in range(CATCHES.size()):
		make_gantry(CATCHES[i], i in [2, 3, 6, 7, 8])
	paint_davit(CATCHES[6], "OPEN WATER")
	paint_davit(CATCHES[7], "KEEP HIGH")
	paint_davit(CATCHES[8], "BOW")

func visual_box(center: Vector3, size: Vector3, colour: Color, structural := false) -> MeshInstance3D:
	var panel := box(center, size, colour) as MeshInstance3D
	panel.set_meta("solid_fixture", true)
	if structural:
		var shape := BoxShape3D.new()
		shape.size = size
		rider_structure(panel,shape)
	return panel

func rider_structure(model: MeshInstance3D, shape: Shape3D):
	var solid := StaticBody3D.new()
	solid.collision_layer = Liner.SHIP_CONTACT_LAYER
	solid.collision_mask = 0
	solid.add_to_group("break_floor")
	model.add_child(solid)
	var slot := CollisionShape3D.new()
	slot.shape = shape
	solid.add_child(slot)

func visual_pipe(a: Vector3, b: Vector3, radius: float, colour: Color):
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = a.distance_to(b)
	mesh.radial_segments = 10
	var pipe := part(self, (a+b)*0.5, mesh, colour)
	pipe.basis = Basis(Quaternion(Vector3.UP, (b-a).normalized()))
	pipe.set_meta("solid_fixture", true)
	if radius >= 0.30:
		var steel := CylinderShape3D.new()
		steel.radius = radius
		steel.height = mesh.height
		rider_structure(pipe,steel)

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

func recovery_deck(center: Vector3, size: Vector3):
	box(center, size, DECK, "floor")
	# A short framed edge connects the old safe-pad height to the weather deck.
	var hull_top: float = Liner.WEATHER_Y
	var lip_bottom := center.y-size.y*0.5
	if lip_bottom > hull_top:
		visual_box(Vector3(center.x,(lip_bottom+hull_top)*0.5,center.z),
			Vector3(size.x-0.28,lip_bottom-hull_top,size.z-0.28),LINE_IVORY,true)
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
	preload("res://GripSilhouettes.gd").apply(beam, Vector3(9, 1.65, 3), "canopy")
	beam.add_to_group("cruise_gantry")
	beam.set_meta("catch_center", center)
	for side in [-1.0, 1.0]:
		var brace := center + Vector3(side * 5.2, 0, 0)
		var foot := Vector3(brace.x,Liner.WEATHER_Y,brace.z)
		if center == PORT_RECOVERY:
			foot = Vector3(brace.x+side*5.0,-3.5,brace.z)
		elif center == SHELTER_CATCHES[2]:
			foot.x += side*4.0
		visual_pipe(foot,brace,0.44,LINE_IVORY)
		var wing := center + Vector3(side * 5.15, 0.89, 0)
		visual_box(wing, Vector3(1.45, 0.28, 3.0), CANOPY_NAVY,true)
		visual_box(wing + Vector3(0, -0.07, 1.54), Vector3(1.5, 0.38, 0.1), SHELTER_MINT)
	if not caption.is_empty(): mark_panel(center + Vector3(0, 0.11, 1.52), caption, 142, 0.009, DEEP_BLUE)

func make_porthole_davit():
	# A compact underside off the sheltered port rail splits the promenade
	# swing. Its outboard position leaves the long center and high lines open.
	var center := PORTHOLE_DAVIT
	var beam := box(center, Vector3(7.5, 1.6, 3.1), SHELTER_MINT, "cruise_catch")
	preload("res://GripSilhouettes.gd").apply(beam, Vector3(7.5, 1.6, 3.1), "bracket")
	beam.name = "PortholeDavit"
	beam.add_to_group("cruise_gantry")
	beam.set_meta("catch_center", center)
	var mount := Vector3(-9.55, 12.75, center.z)
	visual_pipe(Vector3(mount.x, Liner.WEATHER_Y, mount.z), mount + Vector3.UP * 3.1, 0.44, NAVY_FITTING)
	for dz in [-1.15, 1.15]:
		var offset := Vector3(0, 0, dz)
		visual_pipe(mount + offset, center + offset + Vector3.UP, 0.31, LINE_IVORY)
		visual_pipe(mount + offset + Vector3.UP * 2.4, center + Vector3(2.8, 0.95, dz), 0.20, HULL)
	for side in [-1.0, 1.0]:
		visual_box(center + Vector3(side * 3.56, -0.48, 0), Vector3(0.21, 0.42, 3.16), BRASS)
	mark_panel(center + Vector3(-1.05, 0.04, 1.57), "PORT CUT", 130, 0.009, DEEP_BLUE)

func make_gantry(center: Vector3, long_commit: bool):
	var width := 22.0 if long_commit else 23.0
	var depth := 8.2 if long_commit else 9.5
	# Named physical surfaces let the portrait pilot distinguish the painted
	# underside from background furniture and from an overlapping ray.
	var catch_surface := box(center, Vector3(width, 3.4, depth), BRASS, "cruise_catch")
	preload("res://GripSilhouettes.gd").apply(catch_surface, Vector3(width, 3.4, depth), "duct" if long_commit else "canopy")
	catch_surface.add_to_group("cruise_gantry")
	catch_surface.set_meta("catch_center", center)
	# Suspend the tested catch from equipment anchored on the ship's deck.
	# At the open-water bend the articulated arm reaches past the port rail.
	# Put the boom above the over-the-top swing, not directly across the crest.
	var outboard := center + Vector3(-width * 0.46, 11.3, 0)
	var mounting_x := 25.0 if center.z > -320.0 else (15.0 if center.z > -370.0 else 13.0)
	var base := Vector3(mounting_x, center.y + 12.4, center.z)
	var heel := Vector3(mounting_x, center.y + 5.7, center.z)
	visual_pipe(Vector3(mounting_x,Liner.WEATHER_Y,center.z), base + Vector3.UP*4.6, 0.83, NAVY_FITTING)
	visual_pipe(base, outboard, 0.62, NAVY_FITTING)
	visual_pipe(heel, outboard.lerp(base,0.38), 0.39, HULL)
	for side in [-1.0, 1.0]:
		var head := center + Vector3(side * width*0.44, 1.62, 0)
		var overhead := outboard.lerp(base,inverse_lerp(outboard.x,base.x,head.x))
		visual_pipe(head, overhead, 0.32, LINE_IVORY)
		visual_box(center + Vector3(side * (width * 0.5 + 0.25), 0, 0), Vector3(0.42, 3.6, depth), HULL)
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
	visual_box(Vector3(0.95, 5.65, -266.0), Vector3(5.2, 0.38, 14.0), CANOPY_NAVY,true)
	visual_box(Vector3(-1.66, 5.48, -266.0), Vector3(0.15, 0.56, 14.0), SHELTER_MINT)
	visual_box(Vector3(0.95, 5.49, -258.98), Vector3(5.3, 0.53, 0.16), SHELTER_MINT)
	for z in [-260.0, -271.8]:
		visual_pipe(Vector3(-1.55, -3.36, z), Vector3(-1.55, 5.48, z), 0.18, LINE_IVORY)
		visual_pipe(Vector3(3.40, -3.36, z), Vector3(3.40, 5.48, z), 0.18, LINE_IVORY)
	# Shelter the outer edge of the recovery deck rather than the fast line.
	# The mint edge is decorative, not a grind or a new collision surface.
	visual_box(Vector3(10.5, 3.4, -253), Vector3(5.2, 0.32, 28), Color("#37607b"),true)
	for z: float in [-264.5,-243.5]:
		visual_pipe(Vector3(12.75,-3.5,z),Vector3(12.75,3.26,z),0.32,LINE_IVORY)
	visual_box(Vector3(7.86, 3.26, -253), Vector3(0.14, 0.33, 28), LINE_IVORY)
	visual_box(Vector3(10.7, -2.15, -256), Vector3(0.23, 0.18, 21), Color("#91c4ba"))
	for offset in [-8.0, -3.0, 3.0, 8.0]:
		visual_box(Vector3(10.7, -2.83, -256+offset), Vector3(0.22, 1.14, 0.26), HULL)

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
