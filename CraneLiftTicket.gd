extends Node3D
## Local call plate for the Crane Yard. Only the rider's forward crossing counts;
## collecting the ticket never takes the line, modifies velocity, or picks a grip.
const TICKET := Vector3(7.5, 3.9, -88.0)
const APERTURE := Vector2(3.45, 3.25)
const BERTH := Vector3(7.0, 36.0, -179.0)
const HOME_X := 24.0
const TRANSIT := 1.25
const BEAM_SIZE := Vector3(10.0, 2.6, 3.3)
const TRACK_HEIGHT := 50.0
const IRON := Color("#374952")
const ZINC := Color("#9aa9a4")
const GREEN := Color("#38e1bd")
const PAINT := Color("#218a7f")
const PAPER := Color("#fff1c6")
const AMBER := Color("#efb25e")

var ticket_taken := false
var dispatched := false
var spent := false
var transit_time := 0.0
var _game: Node
var cart := Node3D.new()
var grip: MeshInstance3D
var gate_light: MeshInstance3D
var grip_light: MeshInstance3D
var card: Label3D
var beacon: MeshInstance3D
var target: StaticBody3D
var bright: StandardMaterial3D
var quiet: StandardMaterial3D

func build(game: Node) -> void:
	_game = game
	name = "LiftTicketDispatch"
	game.add_child(self)
	bright = indicator_material(GREEN)
	quiet = indicator_material(PAINT.darkened(0.45))
	build_gate()
	build_dispatch()
	reset_attempt()

func indicator_material(tint: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = tint
	return m

func plate(parent: Node3D, at: Vector3, size: Vector3, tint: Color) -> MeshInstance3D:
	return _game.cargo_trim(parent, at, size, tint)

func strut(parent: Node3D, a: Vector3, b: Vector3, width: float, color: Color) -> void:
	var bar := plate(parent, (a + b) * 0.5, Vector3(width, width, a.distance_to(b)), color)
	var axis := a.direction_to(b)
	bar.basis = Basis.looking_at(axis, Vector3.FORWARD if absf(axis.dot(Vector3.UP)) > 0.98 else Vector3.UP)

func text_plate(parent: Node3D, at: Vector3, title: String, size: float, color: Color) -> Label3D:
	var label := Label3D.new()
	label.set_meta(&"gameplay_sign", true)
	label.text = title
	label.font_size = 64
	label.pixel_size = size
	label.modulate = color
	label.shaded = false
	label.outline_size = 0
	parent.add_child(label)
	label.position = at
	return label

# Faceted steel loop and its narrow inset stripe each use one mesh. A logo
# that fills the centre would cover the real sight line to the next crossbar.
func loop_mesh(parent: Node3D, inner: Vector2, outer: Vector2, depth: float, z: float,
	paint: Material) -> MeshInstance3D:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	surface.set_smooth_group(-1)
	var count := 16
	for i in count:
		var a := Vector2.from_angle(TAU * (i + 0.5) / count)
		var b := Vector2.from_angle(TAU * (i + 1.5) / count)
		var v: Array[Vector3] = []
		for d in [depth * 0.5, -depth * 0.5]:
			for p: Vector2 in [inner * a, outer * a, outer * b, inner * b]: v.append(Vector3(p.x, p.y, d))
		for n in [0,2,1,0,3,2, 6,4,5,7,4,6, 1,6,5,1,2,6, 4,3,0,4,7,3]: surface.add_vertex(v[n])
	surface.generate_normals()
	var model := MeshInstance3D.new()
	model.mesh = surface.commit()
	model.material_override = paint
	model.set_meta("solid_fixture", true)
	model.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(model)
	model.position.z = z
	return model

func build_gate() -> void:
	var gate := Node3D.new()
	gate.name = "DispatchHoop"
	add_child(gate)
	gate.position = TICKET
	# The outer gate is permanently fixed to the underside of the existing
	# underpass. Its trim can change state but is neither an obstacle nor a grip.
	for sign_x in [-1.0, 1.0]:
		var eye := Vector3(sign_x * 2.38, 3.06, 0)
		var bracket := Vector3(sign_x * 2.38, 22.7, -7.0)
		strut(gate, eye, bracket, 0.115, IRON)
		plate(gate, bracket, Vector3(0.82, 0.36, 1.12), ZINC)
	var edge := APERTURE / cos(PI / 16.0)
	loop_mesh(gate, edge - Vector2.ONE * 0.08, edge + Vector2.ONE * 0.5, 0.34, 0, _game.material(IRON))
	gate_light = loop_mesh(gate, edge + Vector2.ONE * 0.02, edge + Vector2.ONE * 0.37, 0.09, 0.184, bright)
	plate(gate, Vector3(2.05, 3.87, 0.02), Vector3(5.35, 1.35, 0.29), IRON)
	plate(gate, Vector3(2.05, 4.45, 0.20), Vector3(5.05, 0.12, 0.04), GREEN)
	card = text_plate(gate, Vector3(2.05,3.85,0.195), "LIFT TICKET", 0.0145, PAPER)
	# Two punched chevrons reinforce 'through here' with shape, not colour alone.
	for side in [-1.0, 1.0]:
		for arm in [-1.0, 1.0]:
			var flash := plate(gate, Vector3(side * 3.61, arm * 0.24, 0.26), Vector3(0.17, 0.62, 0.13), PAPER)
			flash.rotation.z = -side * arm * 0.52

func build_dispatch() -> void:
	# A short jib stands on the east quay. The empty spreader travels along
	# real overhead rails; only its broad painted approach beam takes a shot.
	var track := Vector3(0, TRACK_HEIGHT, BERTH.z)
	var mast_x := HOME_X + 4.0
	var foot_y := -6.28
	var mast_mid := (foot_y + TRACK_HEIGHT) * 0.5
	plate(self, Vector3(mast_x, foot_y, BERTH.z), Vector3(5.7, 0.57, 5.2), ZINC)
	plate(self, Vector3(mast_x, mast_mid, BERTH.z), Vector3(1.46, TRACK_HEIGHT-foot_y, 1.78), IRON)
	for side in [-1.0, 1.0]:
		var a := track + Vector3(BERTH.x - 3.1, 0, side * 0.86)
		var b := track + Vector3(mast_x + 0.9, 0, side * 0.86)
		plate(self, (a + b) * 0.5, Vector3(a.distance_to(b), 0.66, 0.59), IRON)
		strut(self, Vector3(mast_x, TRACK_HEIGHT - 12.3, BERTH.z + side * 0.6), a + Vector3(8.7,0,0), 0.49, ZINC)
	for x in [BERTH.x - 3.1, 10.3, 16.2, 22.0, mast_x]:
		plate(self, track + Vector3(x, 0.17, 0), Vector3(0.43, 0.32, 1.95), ZINC)
	add_child(cart)
	cart.name = "SpareSpreader"
	var head_y := TRACK_HEIGHT - BERTH.y - 0.8
	plate(cart, Vector3(0, head_y, 0), Vector3(3.45, 0.95, 2.75), IRON)
	beacon = plate(cart, Vector3(0, head_y - 0.12, 1.43), Vector3(2.35, 0.51, 0.16), AMBER)
	for side in [-1.0,1.0]:
		strut(cart, Vector3(side * 1.0, head_y-0.3, 0), Vector3(side * 3.45, 1.4, -0.45), 0.18, ZINC)
		# Open lower jaws frame negative space. They do not add aim shapes.
		plate(cart, Vector3(side * 4.64, -1.43, -0.11), Vector3(0.68, 0.96, 2.42), IRON)
		plate(cart, Vector3(side * 4.42, -1.87, -0.11), Vector3(0.94, 0.24, 2.50), ZINC)
	grip = plate(cart, Vector3.ZERO, BEAM_SIZE, IRON)
	grip.name = "Empty cargo spreader"
	grip_light = plate(cart, Vector3(0, -0.85, BEAM_SIZE.z * 0.5 + 0.03), Vector3(9.86,0.70,0.08), GREEN)
	plate(cart, Vector3(0, 0.92, BEAM_SIZE.z * 0.5 + 0.025), Vector3(9.80,0.17,0.07), ZINC)
	for side in [-1.0,1.0]:
		for i in 2:
			var dash := plate(cart, Vector3(side * (4.35 - i * 0.58), 0.06,1.69), Vector3(0.24,1.04,0.07), PAPER)
			dash.rotation.z = -side * 0.32
	text_plate(cart, Vector3(0,0.05,1.71), "HIGH LIFT", 0.0165, PAPER)

func reset_attempt() -> void:
	ticket_taken = false
	dispatched = false
	spent = false
	transit_time = 0
	if is_instance_valid(target): target.free()
	target = null
	cart.position = Vector3(HOME_X, BERTH.y, BERTH.z)
	card.text = "LIFT TICKET"
	gate_light.material_override = bright
	grip.material_override = _game.material(IRON)
	grip_light.material_override = quiet
	beacon.material_override = _game.material(AMBER)

func crosses(from: Vector3, to: Vector3) -> bool:
	if from.z < TICKET.z or to.z >= TICKET.z: return false
	var crossing := from.lerp(to, (from.z - TICKET.z) / (from.z - to.z))
	var offset := Vector2(crossing.x - TICKET.x, crossing.y - TICKET.y) / APERTURE
	return offset.length_squared() <= 1.0

func observe_step(from: Vector3, to: Vector3) -> void:
	if ticket_taken or not crosses(from, to): return
	ticket_taken = true
	gate_light.material_override = quiet
	card.text = "CALLED"
	beacon.material_override = bright

func advance(dt: float) -> void:
	if not ticket_taken or dispatched: return
	transit_time = minf(TRANSIT, transit_time + dt)
	cart.position.x = lerpf(HOME_X, BERTH.x, smoothstep(0.0, TRANSIT, transit_time))
	if transit_time < TRANSIT: return
	# No invisible, moving or premature catch. Register just the actual beam
	# after the trolley has parked. Standard routes never gain any collision.
	dispatched = true
	grip.material_override = _game.material(Color("#387f78"))
	grip_light.material_override = bright
	target = StaticBody3D.new()
	target.collision_layer = _game.PLUNGE_SURFACE_LAYER
	target.collision_mask = 0
	target.set_meta("pivot", cart)
	var shape := BoxShape3D.new()
	shape.size = BEAM_SIZE
	var collider := CollisionShape3D.new()
	collider.shape = shape
	target.add_child(collider)
	grip.add_child(target)

func confirm_grip() -> void:
	if spent or not dispatched or not _game.attached or _game.moving_anchor != cart: return
	spent = true
	# The held shot retains its stationary pivot. New shots can no longer
	# attach here, and nothing in player physics, ratings or saves is touched.
	target.collision_layer = 0
	beacon.material_override = quiet
	grip_light.material_override = quiet
