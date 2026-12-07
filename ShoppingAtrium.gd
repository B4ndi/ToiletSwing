extends "res://GiantBathroom.gd"

const ATRIUM_CONTACT := 1 << 13
const Rounded := preload("res://RoundedCourseMesh.gd")

const SHOP_FLOOR := 29.825
const SHOP_CAPTURE_RADIUS := 6.0
const SHOP_Z := -178.0
const SHOP_FRONT := 14.7
const ATRIUM_LENGTH := 176.0
const WEST_ESCALATOR_TOP := Vector3(-17, 7.4, -104)
const EAST_ESCALATOR_TOP := Vector3(21.4, 7.4, -128)
const STONE := Color("#dbc9a8")
const RIM_STONE := Color("#b4a58b")
const CONCRETE := Color("#a2b0a5")
const BRASS := Color("#c89b46")
const JADE := Color("#3c7b74")
const DUSK := Color("#756b86")
const GLASS := Color("#254854")
const SUNLIGHT := Color("#fff0cc")
const ENAMEL_IVORY := Color("#e9d6ac")
const LOW_OCHRE := Color("#d0a057")
const LOW_INK := Color("#235251")
const HIGH_PLUM := Color("#5b4b6c")
const HIGH_LILAC := Color("#c3adce")

# The visible underfaces are true physical catches. The lower strip is the
# obvious line under the skybridge; the diagonal canopy is an optional detour.
const CATCHES := {
	"EntranceCanopy": Vector3(0, 19, -27),
	"EastArcade": Vector3(13, 20, -52),
	"SkybridgeLow": Vector3(-9, 19, -79),
	"SkybridgeHigh": Vector3(10, 25, -80),
	"WestArcade": Vector3(-9, 20, -105),
	"EastLoft": Vector3(12, 21, -111),
	"LoftExit": Vector3(4.5, 19, -144),
	"EastBalcony": Vector3(6, 20, -131),
	"FinishCanopy": Vector3(0, 24, -147),
	"ShopLift": Vector3(9, 33.0, -168),
	"PaperShopAwning": Vector3(19, 44.0, SHOP_Z + 4.5),
}

func level_key() -> String: return "level5"
func level_goal() -> Vector3: return Vector3(18.5, SHOP_FLOOR + 3.3, SHOP_Z)
func course_distance() -> float: return clampf(-player.position.z, 0.0, ATRIUM_LENGTH) * LENGTH / ATRIUM_LENGTH

func ready_to_swing():
	super.ready_to_swing()
	title.text = "Shopping Atrium"
	hud.text = course_label
	detail.text = "%d m   ·   ★★★ 11 s   ·   ★★ 15 s\nClimb to the paper shop on the east balcony.\nCoins  %d" % [int(ATRIUM_LENGTH), wallet]
	if best_ms > 0: detail.text += "   ·   Best  %.2f s" % (best_ms / 1000.0)

func stars_for_time(ms: int) -> int:
	if ms <= 11000: return 3
	if ms <= 15000: return 2
	return 1

func crossed_free_swing_goal(from: Vector3, to: Vector3) -> bool:
	if roll_secured or from.is_equal_approx(to):
		return false
	var nearest := Geometry3D.get_closest_point_to_segment(goal, from, to)
	return nearest.y >= SHOP_FLOOR + 0.33 and nearest.x >= SHOP_FRONT \
		and nearest.distance_squared_to(goal) <= SHOP_CAPTURE_RADIUS * SHOP_CAPTURE_RADIUS

func collect_roll():
	super.collect_roll()
	touchdown_at = Vector3(goal.x, SHOP_FLOOR + 0.37, goal.z)

func configure_environment(env: Environment):
	env.ambient_light_color = Color("#ede8df")
	env.ambient_light_energy = 0.51
	env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	var skylight := DirectionalLight3D.new()
	skylight.rotation_degrees = Vector3(-57, -22, 0)
	skylight.light_color = SUNLIGHT
	skylight.light_energy = 0.46
	add_child(skylight)

func build_room():
	course_label = "SHOPPING ATRIUM"
	player.collision_mask |= ATRIUM_CONTACT
	box(Vector3(0, -0.5, 3), Vector3(31, 1, 15), STONE.darkened(0.14), "break_floor")
	box(Vector3(0, -16.5, -85), Vector3(76, 1, 218), STONE.darkened(0.14), "break_floor")
	# The two solid balcony rims bow out around the atrium and pinch at the storefront exit.
	box(Vector3(0, 20, -189), Vector3(76, 72, 2), CONCRETE, "fixture")
	for side in [-1.0, 1.0]:
		arcade_shell(side)
		arcades(side)
	vaulted_skylight()
	for z in range(-183, 7, 12):
		trim(Vector3(0, -15.98, z), Vector3(72, 0.035, 0.18), Color("#9fa49d"))
		var shade := JADE if int(z / 12.0) % 2 == 0 else DUSK
		trim(Vector3(-12, -15.98, z + 2), Vector3(1.1, 0.035, 2.5), shade)
		trim(Vector3(12, -15.98, z + 2), Vector3(1.1, 0.035, 2.5), shade)
	# A narrow cream edge and brass rails make the bridge legible from below.
	box(Vector3(0, 29, -79), Vector3(58, 2.4, 7.6), STONE, "fixture")
	bridge_panel(Vector3(-4.9, 29, -75.15), 9.2, LOW_INK, LOW_OCHRE, -1.0)
	bridge_panel(Vector3(8.1, 29, -75.15), 7.4, HIGH_PLUM, HIGH_LILAC, 1.0)
	for dz in [-3.7, 3.7]:
		trim(Vector3(0, 30.9, -79 + dz), Vector3(58, 0.32, 0.3), BRASS)
		for x in range(-25, 26, 5):
			trim(Vector3(x, 30.4, -79 + dz), Vector3(0.28, 1.4, 0.28), BRASS)
	# Suspended bridge lighting/canopies have visibly connected brackets.
	for name: String in CATCHES:
		canopy(name, CATCHES[name])
	escalator(Vector3(-30, -15, -83), WEST_ESCALATOR_TOP, DUSK)
	escalator(Vector3(31, -15, -107), EAST_ESCALATOR_TOP, JADE)
	storefront_arch()

func storefront_arch():
	# A series of solid faceted voussoirs forms one architectural opening,
	# above the swing line. No decorative rail pretends to be a catch.
	var z := -149.5
	var transom := 24.4
	var radius := 13.0
	for i in range(9):
		var a := PI * i / 9.0
		var b := PI * (i + 1) / 9.0
		var x := Vector3(radius * cos(a), transom + radius * sin(a), z)
		var y := Vector3(radius * cos(b), transom + radius * sin(b), z)
		var piece := box((x + y)*0.5, Vector3(2.2,x.distance_to(y) + 0.24,2.20), STONE, "fixture")
		piece.basis = Basis(Quaternion(Vector3.UP, (y - x).normalized()))
		piece.hide()
	for side in [-1.0, 1.0]:
		box(Vector3(side * radius, (transom - 16.0) * 0.5, z), Vector3(2.2, transom + 16.0, 2.2), STONE, "fixture")
		trim(Vector3(side * radius, 14.0, z + 1.13), Vector3(0.85, 13.0, 0.08), LOW_INK if side < 0.0 else HIGH_PLUM)

	# A small sign before the spring of the arch lets the shop read
	# before the structural crossing masks part of its storefront.
	var sign_back := Vector3(12.0,36.8,-143.75)
	rider_surface(trim(sign_back,Vector3(15.0,3.05,0.40),HIGH_PLUM))
	for dx: float in [-5.1,5.1]:
		angled_trim(sign_back+Vector3(dx,1.42,0),roof_socket(sign_back.x+dx,sign_back.z),0.25,BRASS)
	shop_label(Vector3(12.0, 36.8, -143.5), "PAPER SHOP  > ", 0.027, 0.0)
	var crown := SurfaceTool.new()
	crown.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 44:
		var a := PI * i / 44.0
		var b := PI * (i+1) / 44.0
		var inner_a := Vector3(cos(a)*11.9, transom+sin(a)*11.9, z+1.1)
		var inner_b := Vector3(cos(b)*11.9, transom+sin(b)*11.9, z+1.1)
		var outer_a := Vector3(cos(a)*14.1, transom+sin(a)*14.1, z+1.1)
		var outer_b := Vector3(cos(b)*14.1, transom+sin(b)*14.1, z+1.1)
		var depth := Vector3.BACK * -2.2
		quad(crown, inner_a, outer_a, outer_b, inner_b, false)
		quad(crown, inner_b + depth, outer_b + depth, outer_a + depth, inner_a + depth, false)
		quad(crown, inner_b, inner_b + depth, inner_a + depth, inner_a, false)
		quad(crown, outer_a, outer_a + depth, outer_b + depth, outer_b, false)
	atrium_skin(crown, STONE.lerp(CONCRETE, 0.33), "Continuous storefront arch")

func outer_at(side: float, z: float) -> float:
	# Walls flare around the open atrium, then pinch around its entry and exit.
	return side * (29.8 + 6.3 * pow(maxf(0.0, sin(PI*clampf((18.0-z)/209.0,0,1))),1.8)) + 0.09 * rim_at(side, z)

func atrium_skin(st: SurfaceTool, tint: Color, label: String) -> MeshInstance3D:
	st.index()
	st.generate_normals()
	var finish := StandardMaterial3D.new()
	finish.albedo_color = tint
	finish.roughness = 0.82
	finish.cull_mode = BaseMaterial3D.CULL_DISABLED
	return Rounded.place(self, Vector3.ZERO, st.commit(), finish, label)

func rider_surface(model: MeshInstance3D):
	var solid := StaticBody3D.new()
	solid.collision_layer = ATRIUM_CONTACT
	solid.collision_mask = 0
	solid.add_to_group("break_floor")
	model.add_child(solid)
	var slot := CollisionShape3D.new()
	if model.mesh is BoxMesh:
		var prism := BoxShape3D.new()
		prism.size = (model.mesh as BoxMesh).size
		slot.shape = prism
	else:
		var shape := model.mesh.create_trimesh_shape()
		shape.backface_collision = true
		slot.shape = shape
	solid.add_child(slot)

func roof_socket(x: float, z: float) -> Vector3:
	var span := clampf(inverse_lerp(outer_at(-1,z), outer_at(1,z), x)*2.0-1.0,-1,1)
	return canopy_at(z, acos(span))

func arcade_shell(side: float):
	var skin := SurfaceTool.new()
	skin.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 100:
		var z := lerpf(18,-191,float(i)/100.0)
		var end := lerpf(18,-191,float(i+1)/100.0)
		var a := Vector3(outer_at(side,z),-16,z)
		var b := Vector3(outer_at(side,end),-16,end)
		quad(skin,a,b,b+Vector3.UP*64,a+Vector3.UP*64,side > 0)
	var wall := atrium_skin(skin, JADE if side < 0 else DUSK, "Bowed arcade exterior")
	var collider := StaticBody3D.new()
	collider.add_to_group("fixture")
	wall.add_child(collider)
	var surface := CollisionShape3D.new()
	var shape := wall.mesh.create_trimesh_shape()
	shape.backface_collision = true
	surface.shape = shape
	collider.add_child(surface)

func canopy_at(z: float, angle: float) -> Vector3:
	var left := outer_at(-1.0,z)
	var right := outer_at(1.0,z)
	return Vector3(lerpf(left,right,(1+cos(angle))*0.5), 47.95 + 10.8*sin(angle), z)

func vaulted_skylight():
	# One low, shallow barrel vault with curved brass ribs.
	for row in 2:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for i in range(row, 24, 2):
			var angle_a := float(i)*PI/24.0
			var angle_b := float(i+1)*PI/24.0
			for j in 60:
				var z := lerpf(18,-191,float(j)/60.0)
				var end := lerpf(18,-191,float(j+1)/60.0)
				quad(st,canopy_at(z,angle_a),canopy_at(end,angle_a),canopy_at(end,angle_b),canopy_at(z,angle_b),false)
		rider_surface(atrium_skin(st, SUNLIGHT if row == 0 else Color("#d4e4cf"), "Arched skylight glazing"))
	var ribs := SurfaceTool.new()
	ribs.begin(Mesh.PRIMITIVE_TRIANGLES)
	for z in range(-187,21,15):
		for i in 36:
			var a := float(i)*PI/36.0
			var b := float(i+1)*PI/36.0
			var drop := Vector3.DOWN*0.26
			quad(ribs, canopy_at(z-0.34,a)+drop,canopy_at(z-0.34,b)+drop,
				canopy_at(z+0.34,b)+drop,canopy_at(z+0.34,a)+drop,false)
	atrium_skin(ribs, BRASS, "Continuous curved roof ribs")

func bridge_panel(p: Vector3, width: float, plate: Color, inlay: Color, rise: float):
	# Paired enamel route plaques: one descends to the broad underpass,
	# the other rises to the compact loft. They're paint, not targets.
	trim(p, Vector3(width, 1.95, 0.08), plate)
	for edge in [-1.0, 1.0]:
		trim(p + Vector3(0, edge * 0.86, 0.055), Vector3(width - 0.3, 0.14, 0.05), inlay)
	for offset in [-1.12, 1.12]:
		for side in [-1.0, 1.0]:
			var stroke := trim(p + Vector3(offset + side * 0.34, 0.14 * rise, 0.08),
				Vector3(0.79, 0.2, 0.05), ENAMEL_IVORY)
			stroke.rotation.z = -side * rise * 0.60

# Half widths and center shifts, sampled from a smoothstep section profile.
# Canopy bodies remain separate solid targets; the ledge mesh and its own
# collider share triangles so apparent empty bends are genuinely empty.
const RIM_DEPTHS := [16.0, -31.0, -62.0, -105.0, -136.0, -154.0, -178.0, -191.0]
const RIM_WIDTHS := [16.0, 19.0, 28.5, 26.0, 18.0, 12.0, 14.0, 15.0]
const RIM_CENTERS := [2.0, 4.5, 1.0, -5.0, -2.5, 2.0, 0.0, 0.0]

func rim_at(side: float, z: float) -> float:
	for i in range(RIM_DEPTHS.size() - 1):
		if z >= RIM_DEPTHS[i + 1] or i == RIM_DEPTHS.size() - 2:
			var t := smoothstep(0.0, 1.0, clampf(inverse_lerp(RIM_DEPTHS[i], RIM_DEPTHS[i + 1], z), 0, 1))
			return lerpf(RIM_CENTERS[i], RIM_CENTERS[i+1], t) + side * lerpf(RIM_WIDTHS[i], RIM_WIDTHS[i+1], t)
	return side * 17.0

func quad(surface: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, reverse: bool):
	var vertices := [a,d,c,a,c,b] if reverse else [a,b,c,a,c,d]
	for vertex: Vector3 in vertices: surface.add_vertex(vertex)

func escalator_guard_gap(side: float, z: float) -> bool:
	var landing := WEST_ESCALATOR_TOP if side < 0.0 else EAST_ESCALATOR_TOP
	return absf(z - landing.z) < 4.4

func ribbon(side: float, y: float, half_height: float, offset: float, width: float, tint: Color,
		physical: bool, shop_opening := false, stair_opening := false):
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(72):
		var z1 := lerpf(16.0, -191.0, float(i) / 72.0)
		var z2 := lerpf(16.0, -191.0, float(i + 1) / 72.0)
		if shop_opening and absf((z1+z2)*0.5 - SHOP_Z) < 7.8: continue
		if stair_opening and escalator_guard_gap(side, (z1+z2)*0.5): continue
		var x1 := rim_at(side, z1) + offset * side
		var x2 := rim_at(side, z2) + offset * side
		var out1 := outer_at(side,z1) if physical else x1 + width * side
		var out2 := outer_at(side,z2) if physical else x2 + width * side
		var a := Vector3(x1, y + half_height, z1)
		var b := Vector3(out1, y + half_height, z1)
		var c := Vector3(out2, y + half_height, z2)
		var d := Vector3(x2, y + half_height, z2)
		var h := Vector3.DOWN * half_height * 2
		var reverse := side > 0.0
		quad(surface, a,b,c,d,reverse)
		quad(surface, d+h,c+h,b+h,a+h,reverse)
		quad(surface, a,d,d+h,a+h,reverse)
		quad(surface, b+h,c+h,c,b,reverse)
		if i == 0: quad(surface, b,a,a+h,b+h,reverse)
		if i == 71: quad(surface, d,c,c+h,d+h,reverse)
	surface.generate_normals()
	var mesh := MeshInstance3D.new()
	mesh.mesh = surface.commit()
	var matte := StandardMaterial3D.new()
	matte.albedo_color = tint
	matte.roughness = 0.88
	matte.cull_mode = BaseMaterial3D.CULL_DISABLED
	mesh.material_override = matte
	mesh.set_meta("solid_fixture", true)
	add_child(mesh)
	if physical:
		mesh.name = "Continuous Atrium Balcony"
		mesh.create_trimesh_collision()
		mesh.get_child(0).add_to_group("fixture")

func arcades(side: float):
	var lane_tint := JADE if side < 0 else DUSK
	for y in [7.0, 29.0]:
		ribbon(side, y, 0.825, 0.0, 0.0, RIM_STONE, true)
		ribbon(side, y + 0.24, 0.34, -0.12, 0.23, lane_tint, false)
		# Decorative guardrail stops at the two real stair landings.
		# Leave the balcony, treads and their physical contacts untouched.
		var lower := is_equal_approx(y,7.0)
		ribbon(side, y + 2.48, 0.15, 0.04, 0.25, BRASS, false, side > 0.0 and y > 20.0, lower)
		for z in range(-185, 15, 7):
			if lower and escalator_guard_gap(side,float(z)): continue
			if side > 0.0 and y > 20.0 and absf(float(z) - SHOP_Z) < 8.0: continue
			trim(Vector3(rim_at(side, z) + side * 0.14, y + 1.7, z), Vector3(0.26, 1.8, 0.26), BRASS)
	for y in [-8.0, 14.6, 36.4]:
		for z in range(-181, 18, 19):
			var window_z := float(z)
			if side > 0.0 and y > 20.0:
				if absf(window_z - SHOP_Z) < 9.5: continue
				if absf(window_z - SHOP_Z) < 19.0: window_z = SHOP_Z + 18.6
			storefront(Vector3(outer_at(side,window_z) - side*0.9, y, window_z), side, lane_tint)

func storefront(center: Vector3, side: float, tint: Color):
	rider_surface(trim(center, Vector3(0.46, 11.5, 15.5), tint))
	trim(center - Vector3(side * 0.3, 0.40, 0), Vector3(0.15, 7.6, 13.8), GLASS)
	trim(center - Vector3(side * 0.43, -4.85, 0), Vector3(0.19, 1.35, 13.8), STONE)
	for dz in [-6.9, 0.0, 6.9]:
		trim(center - Vector3(side * 0.43, 0.4, -dz), Vector3(0.21, 8.8, 0.23), BRASS)
	for dz in [-4.1, 4.1]:
		trim(center - Vector3(side * 0.48, 2.7, -dz), Vector3(0.19, 1.2, 4.4), tint.lightened(0.32))

func escalator(low: Vector3, high: Vector3, tint: Color):
	# Stair tread ribbons and coupled brass balustrades; outside the main swing airspace.
	var side := Vector3.UP.cross(high - low).normalized()
	var rail_finish := LOW_OCHRE if low.x < 0.0 else BRASS
	# Join the stairs to the actual ground and balcony, with continuous closed risers.
	low.y = -15.96
	high.y = 7.86
	var steps := 28
	var stride := Vector2(high.x-low.x, high.z-low.z).length()/float(steps)
	var rise := (high.y-low.y)/float(steps)
	for end in [low, high]:
		var landing := trim(end-Vector3.UP*0.34,Vector3(6.8,0.68,3.3),tint.darkened(0.18))
		landing.rotation.y = atan2(side.z,-side.x)
		rider_surface(landing)
	for i in range(1,steps+1):
		var p := low.lerp(high,(float(i)-0.5)/steps)
		p.y = low.y+rise*i-(rise+0.38)*0.5
		var tread := trim(p,Vector3(5.6,rise+0.38,stride+0.015),CONCRETE if i%2 == 0 else STONE)
		tread.rotation.y = atan2(side.z,-side.x)
		rider_surface(tread)
	for s in [-1.0, 1.0]:
		var edge: Vector3 = side * (2.8 * s)
		var bottom := low + edge
		var top := high + edge
		angled_trim(bottom - Vector3.UP * 0.34, top - Vector3.UP * 0.34, 1.35, tint.darkened(0.20))
		angled_trim(bottom, top, 0.86, tint)
		angled_trim(bottom + Vector3.UP * 1.3, top + Vector3.UP * 1.3, 0.31, rail_finish)

func canopy(catch_name: String, p: Vector3):
	var loft := catch_name == "EastLoft" or catch_name == "LoftExit"
	var high := catch_name == "SkybridgeHigh" or loft
	var low := catch_name == "SkybridgeLow"
	var facade_side := -1.0 if p.x < 0.0 else 1.0
	var shop := catch_name in ["ShopLift", "PaperShopAwning"]
	var gold_colour := HIGH_PLUM if high or shop else (LOW_INK if low else BRASS)
	var width := 12.0 if low else (7.5 if loft else (6.0 if high else 11.0))
	var depth := 9.0 if low else 7.0
	var hood := box(p, Vector3(width, 1.5, depth), gold_colour, "fixture")
	hood.name = catch_name
	preload("res://GripSilhouettes.gd").apply(hood, Vector3(width, 1.5, depth), "canopy" if shop or loft else ("rib" if high or low else "dish"))
	hood.add_to_group("atrium_catches")
	trim(p + Vector3(0, 0.76, 0), Vector3(width, 0.20, depth), STONE)
	for dz in [-depth * 0.45, depth * 0.45]:
		trim(p + Vector3(0, -0.45, dz), Vector3(width, 0.24, 0.31), DUSK if high else (SUNLIGHT if low else STONE))
	if low or high:
		var lane_colour := HIGH_LILAC if high else LOW_OCHRE
		# Face and underside remain solid; inlay gives the aimable shape a
		# clean edge from the downward and upward approach angles.
		if low:
			# Run the stair-rail enamel through the visible inner edge so
			# the path reads when the stock chase crops the outer wall.
			trim(p + Vector3(width * 0.40, -0.61, depth * 0.46),
				Vector3(1.15, 0.29, 0.65), ENAMEL_IVORY)
		trim(p + Vector3(0, 0.05, depth * 0.5 + 0.012), Vector3(width * 0.93, 0.48, 0.05), lane_colour)
		for side in [-1.0, 1.0]:
			trim(p + Vector3(side * (width * 0.5 - 0.22), -0.79, 0),
				Vector3(0.32, 0.08, depth * 0.94), lane_colour)
		for dz in [-2.45, 2.45]:
			angled_trim(p + Vector3(0, 0.7, dz), Vector3(rim_at(1.0, p.z) + 2.5, 28.2, p.z + dz) if loft else Vector3(p.x, 27.9, p.z + dz), 0.32, JADE)
	elif shop:
		if catch_name == "ShopLift":
			trim(p + Vector3(0, -0.61, 3.523), Vector3(10.7, 0.21, 0.08), BRASS)
			shop_label(p + Vector3(0, 0.07, 3.57), "UP  /  EAST  >", 0.017)
			for x in [-4.65, 4.65]:
				angled_trim(p + Vector3(x, 0.63, 1.7), roof_socket(p.x+x+1.8,p.z-1.7), 0.37, BRASS)
		else:
			shop_label(p + Vector3(-width * 0.5 - 0.045, 0.03, 0), "PAPER SHOP", 0.014, -PI/2)
			for x in [-4.65, 4.65]:
				angled_trim(p + Vector3(x, 0.49, 0.25), roof_socket(p.x+x+5.0,p.z+0.25), 0.43, BRASS)
	elif p.x == 0.0:
		for dx in [-4.8, 4.8]:
			angled_trim(p + Vector3(dx, 0.72, 0), Vector3(dx, 51.0, p.z), 0.34, CONCRETE)
		trim(Vector3(0, 51.03, p.z), Vector3(13, 0.45, 1.6), CONCRETE)
		for dx: float in [-5.7,5.7]:
			angled_trim(Vector3(dx,51.1,p.z),roof_socket(dx,p.z),0.38,BRASS)
	else:
		var foot := Vector3(rim_at(facade_side, p.z) + facade_side * 2.0, 28.2, p.z)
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

# Storefront local +Z faces into the atrium (world -X).
func shop_point(x: float, y: float, depth: float) -> Vector3:
	return Vector3(29.0 - depth, y, SHOP_Z + x)

func shop_trim(x: float, y: float, depth: float, size: Vector3, colour: Color):
	return trim(shop_point(x, y, depth), Vector3(size.z, size.y, size.x), colour)

func build_finish():
	build_roll()
	roll.scale = Vector3.ONE * 4.3
	# The shop occupies the actual east arcade, with an open entry above the hall.
	shop_trim(0, SHOP_FLOOR + 0.021, 7.4, Vector3(16, 0.04, 13), JADE)
	shop_trim(0, SHOP_FLOOR + 0.065, 13.65, Vector3(16, 0.13, 0.26), BRASS)
	rider_surface(shop_trim(0, 36.8, 0, Vector3(19, 14, 0.55), HIGH_PLUM))
	shop_trim(0, 35.4, 0.32, Vector3(17.4, 10.3, 0.1), GLASS)
	shop_trim(0, 41.7, 0.40, Vector3(19, 3.5, 0.32), HIGH_PLUM)
	shop_trim(0, 39.9, 0.62, Vector3(19, 0.19, 0.28), BRASS)
	for side in [-1.0, 1.0]:
		shop_trim(side * 8.9, 36.0, 0.53, Vector3(0.44, 12, 0.26), BRASS)
		shop_trim(side * 5.8, SHOP_FLOOR + 0.053, 10, Vector3(0.25, 0.04, 6.6), ENAMEL_IVORY)
		for shelf in range(2):
			shop_trim(side * 5.8, 33.0 + shelf * 3.15, 0.9, Vector3(5.4, 0.25, 1.8), BRASS)
			for column in [-1.0, 0.0, 1.0]:
				paper_display(shop_point(side * 5.8 + column * 1.5, 33.7 + shelf * 3.15, 1.1), 0.70, -PI/2)
	shop_label(shop_point(0, 41.7, 0.64), "TOILET PAPER", 0.034, -PI/2)
	shop_label(shop_point(0, 38.9, 0.73), "TOP FLOOR  /  PAPER GOODS", 0.014, -PI/2)
	shop_trim(-6.2, 44.75, 0.07, Vector3(0.65,2.10,0.34),BRASS)
	shop_trim(-6.2, 45.3, 0.60, Vector3(0.58,0.58,1.15),BRASS)
	paper_display(shop_point(-6.2, 45.3, 0.95), 1.1, -PI/2)

func shop_label(at: Vector3, words: String, pixel_size: float, yaw := 0.0):
	var sign := Label3D.new()
	if words in ["TOILET PAPER", "PAPER SHOP  > "]: sign.set_meta(&"gameplay_sign", true)
	sign.text = words
	sign.pixel_size = pixel_size
	sign.font_size = 78
	sign.modulate = SUNLIGHT
	sign.outline_modulate = HIGH_PLUM.darkened(0.4)
	sign.outline_size = 12
	sign.position = at
	sign.rotation.y = yaw
	add_child(sign)

func paper_display(at: Vector3, radius: float, yaw := 0.0):
	var stock := CylinderMesh.new()
	stock.top_radius = radius
	stock.bottom_radius = radius
	stock.height = radius * 1.58
	var sheet := part(self, at, stock, ENAMEL_IVORY)
	sheet.rotation = Vector3(PI / 2.0, yaw, 0)
	sheet.set_meta("solid_fixture", true)
	var core := CylinderMesh.new()
	core.top_radius = radius * 0.31
	core.bottom_radius = radius * 0.31
	core.height = radius * 1.59
	var tube := part(self, at, core, HIGH_PLUM)
	tube.rotation = Vector3(PI / 2.0, yaw, 0)
	tube.set_meta("solid_fixture", true)
