extends Node3D
## One Water Park-only contact route. Landing on the open chute automatically
## locks the rider into its path; ordinary swings never use this movement.
## While riding, the same player collider is swept through the original world.

const STRUCTURE_LAYER := 1 << 13 # rider geometry, never a new plunger target
const ENTRY_Z := -136.0
const CAPTURE_STEPS := 8
const EDGE_ALLOWANCE := 0.12
const EXIT_S := 104.0
const RIDE_CLEARANCE := 0.42
const KICKER_MIN_CARRY := 23.5
const HALF_WIDTH := 5.0
const SEGMENTS := 78

# x and y along s = ENTRY_Z - z. Every render and motion sample uses this one curve.
const PROFILE := [
	Vector3(0.0, -13.0, 11.4), Vector3(12.0, -18.0, 10.5),
	Vector3(35.0, -31.0, 4.4), Vector3(58.0, -30.0, 0.8),
	Vector3(78.0, -27.0, 0.5), Vector3(94.0, -23.5, 4.0),
	Vector3(104.0, -19.0, 8.8),
]
const BANK := [
	Vector2(-HALF_WIDTH, 2.32), Vector2(-4.25, 1.15), Vector2(-3.0, 0.30),
	Vector2(-1.5, 0.04), Vector2(0.0, 0.0),
	Vector2(1.5, 0.04), Vector2(3.0, 0.30), Vector2(4.25, 1.15),
	Vector2(HALF_WIDTH, 2.32),
]
const ENAMEL := Color("#568d88")
const SIDING := Color("#677f76")
const LINER := Color("#e2dab9")
const RUNOFF := Color("#72a99a")
const GRIP := Color("#537b70")
const SIGN_INK := Color("#2c5149")
const LANE_PAINT := Color("#79ac9c")
const STRIPE := Color("#bd705b")
const STRUCTURE := Color("#6d7d73")

var active := false
var launch_count := 0
var entry_count := 0
var travel := 0.0
var carry := 0.0
var bank_offset := 0.0
var entry_clearance := 0.0
var next_travel := 0.0
var next_offset := 0.0
var next_gap := 0.0

func reset() -> void:
	active = false
	launch_count = 0
	entry_count = 0
	travel = 0.0
	carry = 0.0
	bank_offset = 0.0
	entry_clearance = 0.0

func cancel() -> void:
	active = false

func course_point(s: float) -> Vector3:
	s = clampf(s, 0.0, EXIT_S)
	for i in range(PROFILE.size() - 1):
		var a: Vector3 = PROFILE[i]
		var b: Vector3 = PROFILE[i + 1]
		if s > b.x: continue
		var before: Vector3 = PROFILE[maxi(0, i - 1)]
		var after: Vector3 = PROFILE[mini(PROFILE.size() - 1, i + 2)]
		var d := b.x - a.x
		var t := (s - a.x) / d
		var u := t * t
		var v := u * t
		var left := Vector2(a.y, a.z)
		var right := Vector2(b.y, b.z)
		var slope_left := Vector2(b.y - before.y, b.z - before.z) / (b.x - before.x)
		var slope_right := Vector2(after.y - a.y, after.z - a.z) / (after.x - a.x)
		var point := left * (2.0 * v - 3.0 * u + 1.0) + slope_left * d * (v - 2.0 * u + t) \
			+ right * (-2.0 * v + 3.0 * u) + slope_right * d * (v - u)
		return Vector3(point.x, point.y, ENTRY_Z - s)
	return Vector3(PROFILE.back().y, PROFILE.back().z, ENTRY_Z - s)

func lane_width(s: float) -> float:
	# A slightly flared open lip is easier to choose than a narrow hole.
	return 1.0 + 0.25 * (1.0 - smoothstep(0.0, 14.0, s))

func bank_height(x: float, s: float) -> float:
	var relative := absf(x) / lane_width(s)
	for i in range(4, BANK.size() - 1):
		var a: Vector2 = BANK[i]
		var b: Vector2 = BANK[i + 1]
		if relative <= b.x:
			return lerpf(a.y, b.y, (relative - a.x) / (b.x - a.x))
	return BANK.back().y

func tangent(s: float) -> Vector3:
	return (course_point(s + 0.18) - course_point(s - 0.18)).normalized()

func chute_gap(pos: Vector3) -> float:
	var s := ENTRY_Z - pos.z
	var center := course_point(s)
	return pos.y - center.y - bank_height(pos.x - center.x, s) - RIDE_CLEARANCE

func over_chute(pos: Vector3) -> bool:
	var s := ENTRY_Z - pos.z
	if s < 0.0 or s > EXIT_S: return false
	return absf(pos.x - course_point(s).x) <= HALF_WIDTH * lane_width(s) - EDGE_ALLOWANCE

func try_enter(player: CharacterBody3D, dt: float) -> bool:
	var origin := player.position
	var motion := player.velocity * dt
	var end := origin + motion
	# Cheap broadphase before sampling the curve. A reverse approach cannot
	# trigger an involuntary U-turn into the ramp; nearly vertical landings can.
	if player.velocity.z > 1.0 or dt <= 0.0 or motion.length_squared() < 0.000001: return false
	if maxf(origin.z, end.z) < ENTRY_Z - EXIT_S or minf(origin.z, end.z) > ENTRY_Z: return false
	if maxf(origin.x, end.x) < -38.0 or minf(origin.x, end.x) > -6.0: return false
	if minf(origin.y, end.y) > 14.5 or maxf(origin.y, end.y) < 0.35: return false
	var previous := chute_gap(origin)
	for i in range(1, CAPTURE_STEPS + 1):
		var right := float(i) / CAPTURE_STEPS
		var gap := chute_gap(origin + motion * right)
		# Contact must cross the top relative to the real bank profile. Coming
		# up from below or clipping the outside wall is not a valid landing.
		if previous >= -0.001 and gap <= 0.0 and gap < previous - 0.00001:
			var left := float(i - 1) / CAPTURE_STEPS
			for step in 8:
				var mid := (left + right) * 0.5
				if chute_gap(origin + motion * mid) > 0.0:
					left = mid
				else:
					right = mid
			var approach := motion * right
			var contact := origin + approach
			if over_chute(contact) and not player.test_move(player.global_transform, approach):
				active = true
				entry_count += 1
				travel = clampf(ENTRY_Z - contact.z, 0.0, EXIT_S)
				next_travel = travel
				bank_offset = contact.x - course_point(travel).x
				next_offset = bank_offset
				entry_clearance = 0.0
				next_gap = 0.0
				carry = clampf(player.velocity.dot(tangent(travel)), 12.0, 28.0)
				# Stop this movement sweep at the measured contact, then use
				# the guided path next tick. No snap or unswept relocation.
				player.velocity = approach / dt
				return true
		previous = gap
	return false

## Writes velocity only for the optional slide. The base game still does the
## single player sweep and keeps sole responsibility for all impacts.
func prepare_move(game, dt: float) -> void:
	if game.mode != "play" or game.grinding:
		cancel()
		return
	var player := game.player as CharacterBody3D
	if not active:
		if try_enter(player, dt):
			# Tethered riders who physically hit the bed can land, but the
			# rope continues untouched when it passes anywhere else.
			game.release()
			game.gesture_pointer = -2
		return
	var flow := tangent(travel)
	carry = clampf(carry + (3.2 - flow.y * 13.0) * dt, 13.0, 30.0)
	next_travel = minf(EXIT_S, travel + carry * absf(flow.z) * dt)
	next_offset = move_toward(bank_offset, 0.0, 4.6 * dt)
	next_gap = move_toward(entry_clearance, 0.0, 9.0 * dt)
	var center := course_point(next_travel)
	var desired := center + Vector3(next_offset, RIDE_CLEARANCE + bank_height(next_offset, next_travel) + next_gap, 0.0)
	player.velocity = (desired - player.position).limit_length(33.0 * dt) / dt

func finish_move(game, impact: KinematicCollision3D) -> void:
	if not active: return
	if impact != null or game.mode != "play" or game.attached or game.grinding:
		cancel()
		return
	var player := game.player as CharacterBody3D
	travel = clampf(ENTRY_Z - player.position.z, travel, next_travel)
	bank_offset = next_offset
	entry_clearance = next_gap
	if travel >= EXIT_S - 0.025:
		# Late or near-vertical landings skipped most of the downhill run;
		# give them the same useful springboard exit rather than a limp drop.
		var launch := tangent(EXIT_S) * clampf(carry, KICKER_MIN_CARRY, 29.0)
		launch.y = maxf(7.0, launch.y + 1.8)
		player.velocity = launch.limit_length(31.0)
		active = false
		launch_count += 1

func face(surface: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3):
	for v in [a, b, c, a, c, d]: surface.add_vertex(v)

func chute_surface(s: float, fraction: float, lift := 0.0) -> Vector3:
	var center := course_point(s)
	var x := fraction * lane_width(s)
	return center + Vector3(x, bank_height(x, s) + lift, 0)

func art(mesh: Mesh, color: Color, label_text: String) -> MeshInstance3D:
	var model := MeshInstance3D.new()
	model.name = label_text
	model.mesh = mesh
	var paint := StandardMaterial3D.new()
	paint.albedo_color = color
	paint.roughness = 0.86
	paint.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	paint.cull_mode = BaseMaterial3D.CULL_DISABLED
	model.material_override = paint
	model.set_meta("solid_fixture", true)
	model.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(model)
	return model

func structural_contact(model: MeshInstance3D):
	var solid := StaticBody3D.new()
	solid.collision_layer = STRUCTURE_LAYER
	solid.collision_mask = 0
	solid.add_to_group("break_floor")
	model.add_child(solid)
	var slot := CollisionShape3D.new()
	if model.mesh is BoxMesh:
		var box := BoxShape3D.new()
		box.size = (model.mesh as BoxMesh).size
		slot.shape = box
	else:
		var hull := model.mesh.create_trimesh_shape()
		hull.backface_collision = true
		slot.shape = hull
	solid.add_child(slot)

func strip(first: float, last: float, start_x: float, end_x: float, color: Color, label_text: String, lift := 0.018):
	var stream := SurfaceTool.new()
	stream.begin(Mesh.PRIMITIVE_TRIANGLES)
	var sample_count := maxi(1, ceili(last - first))
	for i in sample_count:
		var s0 := lerpf(first, last, float(i) / sample_count)
		var s1 := lerpf(first, last, float(i + 1) / sample_count)
		face(stream, chute_surface(s0, start_x, lift), chute_surface(s0, end_x, lift),
			chute_surface(s1, end_x, lift), chute_surface(s1, start_x, lift))
	stream.generate_normals()
	art(stream.commit(), color, label_text)

func direction_mark(surface: SurfaceTool, tip: float, width: float, thickness: float):
	# Small segments conform to the curved floor. A thin depth offset avoids
	# coplanar flicker even under the steep lighting at the lip of the flume.
	for side in [-1.0, 1.0]:
		for part in 12:
			var t0 := float(part) / 12.0
			var t1 := float(part + 1) / 12.0
			var span0 := lerpf(side * width, 0.0, t0)
			var span1 := lerpf(side * width, 0.0, t1)
			var s0 := lerpf(tip - 1.3, tip, t0)
			var s1 := lerpf(tip - 1.3, tip, t1)
			face(surface, chute_surface(s0, span0, 0.087),
				chute_surface(s0 - thickness, span0, 0.087),
				chute_surface(s1 - thickness, span1, 0.087),
				chute_surface(s1, span1, 0.087))

func support(at: Vector3, size: Vector3, color: Color, label_text: String):
	var beam := BoxMesh.new()
	beam.size = size
	var model := art(beam, color, label_text)
	model.position = at
	structural_contact(model)

func brace(from: Vector3, to: Vector3, width: float, color: Color, label_text: String):
	var beam := BoxMesh.new()
	beam.size = Vector3(width, width, from.distance_to(to))
	var model := art(beam, color, label_text)
	model.position = (from + to) * 0.5
	model.look_at(to)
	structural_contact(model)

func build() -> void:
	get_parent().player.collision_mask |= STRUCTURE_LAYER
	var interior := SurfaceTool.new()
	var runoff := SurfaceTool.new()
	var edges := SurfaceTool.new()
	runoff.begin(Mesh.PRIMITIVE_TRIANGLES)
	interior.begin(Mesh.PRIMITIVE_TRIANGLES)
	edges.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in SEGMENTS:
		var s0 := EXIT_S * i / SEGMENTS
		var s1 := EXIT_S * (i + 1) / SEGMENTS
		for j in range(BANK.size() - 1):
			var l: Vector2 = BANK[j]
			var r: Vector2 = BANK[j + 1]
			var a := chute_surface(s0, l.x)
			var b := chute_surface(s0, r.x)
			var c := chute_surface(s1, r.x)
			var d := chute_surface(s1, l.x)
			var shell := Vector3.UP * 0.46
			face(runoff if j in [3, 4] else interior, a, b, c, d)
			face(edges, d - shell, c - shell, b - shell, a - shell)
			if i == 0: face(edges, b, a, a - shell, b - shell)
			if i == SEGMENTS - 1: face(edges, d, c, c - shell, d - shell)
		for side in [-1.0, 1.0]:
			var from := chute_surface(s0, side * HALF_WIDTH)
			var to := chute_surface(s1, side * HALF_WIDTH)
			face(edges, from, to, to - Vector3.UP * 0.46, from - Vector3.UP * 0.46)
	runoff.generate_normals()
	interior.generate_normals()
	edges.generate_normals()
	art(interior.commit(), ENAMEL, "Open chute")
	structural_contact(art(edges.commit(), SIDING, "Rolled sidewalls"))
	# Quiet runoff tint through the whole chute makes the downhill line legible
	# without adding any water, collision, or reflections.
	art(runoff.commit(), RUNOFF, "Runoff liner")
	for side in [-1.0, 1.0]:
		strip(0.0, EXIT_S, 4.60 * side, 4.99 * side, LINER, "Enamel edge")
		strip(0.0, 5.0, 3.90 * side, 4.47 * side, STRIPE, "Entry marker")
		strip(EXIT_S - 5.5, EXIT_S, 3.90 * side, 4.47 * side, STRIPE, "Kicker marker")
	var marks := SurfaceTool.new()
	marks.begin(Mesh.PRIMITIVE_TRIANGLES)
	for s in [2.8, 6.8, 10.8, 90.0, 95.0, 100.0]:
		direction_mark(marks, s, 2.28, 0.53)
	marks.generate_normals()
	var chevrons := art(marks.commit(), LANE_PAINT, "Entry and exit chevrons")
	(chevrons.material_override as StandardMaterial3D).shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	strip(0.12, 0.52, -3.4, 3.4, LINER, "Molded entry sill", 0.10)
	strip(EXIT_S - 0.55, EXIT_S - 0.13, -3.4, 3.4, GRIP, "Kicker sill", 0.10)
	for s in [6.0, 33.0, 63.0, 94.0, 101.0]:
		var deck := course_point(s)
		var footing := -16.05
		var cap := deck.y - 0.5
		var height := cap - footing
		for side in [-1.0, 1.0]:
			var x: float = deck.x + side * 3.26
			support(Vector3(x, footing + height * 0.5, deck.z),
				Vector3(0.84, height, 0.86), STRUCTURE, "Chute leg")
			support(Vector3(x, footing + 0.24, deck.z),
				Vector3(2.1, 0.64, 2.02), SIDING, "Concrete footing")
			brace(Vector3(x, maxf(footing + 0.55, cap - 4.0), deck.z),
				Vector3(deck.x + side * 0.8, cap - 0.41, deck.z), 0.38, STRUCTURE, "Braced cradle")
		support(Vector3(deck.x, cap - 0.22, deck.z), Vector3(7.4, 0.58, 1.32), SIDING, "Deck bearer")
	var lip := course_point(1.1)
	var sign_at := lip + Vector3(-5.1, 3.12, 1.65)
	support(sign_at - Vector3.UP * 1.33, Vector3(0.24, 2.67, 0.3), STRUCTURE, "Slide sign post")
	support(sign_at, Vector3(5.42, 2.12, 0.23), SIGN_INK, "Slide sign face")
	var plaque := Label3D.new()
	plaque.name = "Rideable slide plaque"
	plaque.set_meta(&"gameplay_sign", true)
	plaque.text = "LAND HERE\nDROP SLIDE"
	plaque.font_size = 60
	plaque.pixel_size = 0.014
	plaque.line_spacing = -11.0
	plaque.outline_size = 2
	plaque.modulate = LINER
	plaque.outline_modulate = SIGN_INK
	plaque.no_depth_test = false
	add_child(plaque)
	plaque.position = sign_at + Vector3(0, 0, 0.136)
