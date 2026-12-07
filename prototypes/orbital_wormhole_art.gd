extends Node3D
## Optional wormhole visuals. No collision, aim surfaces or movement logic.
## Gameplay owns entry/exit; this controller only mirrors its current state.

const OUTER := Color("#354566")
const RIM := Color("#b18eff")
const ENTRY := Color("#a475ed")
const EXIT := Color("#70e1d1")
const WARM := Color("#ffca86")
const KEY_GOLD := Color("#ffd488")
const KEY_LIGHT := Color("#fff3bb")
const KEY_INK := Color("#503d47")
const KEY_IDLE := Color("#947966")
const VEIL := """
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled;
uniform vec4 tint : source_color = vec4(0.55, 0.28, 0.85, 1.0);
void fragment() {
	vec2 p = (UV - vec2(0.5)) * 2.0;
	float r = length(p);
	float theta = atan(p.y, p.x);
	float swirl = pow(0.5 + 0.5 * cos(theta * 3.0 - r * 10.5 + TIME * 0.42), 3.0);
	float fleck = pow(max(0.0, sin(theta * 11.0 + r * 34.0 + TIME * 0.22)), 18.0);
	float edge = 1.0 - smoothstep(0.80, 0.97, r);
	float center = 1.0 - smoothstep(0.0, 0.85, r);
	ALBEDO = mix(tint.rgb * 0.55, tint.rgb + vec3(0.09, 0.07, 0.14), swirl * 0.6 + center * 0.16);
	ALPHA = edge * (0.065 + swirl * 0.19 + fleck * 0.035 + center * 0.08);
}
"""
var rings: Array[Node3D] = []
var inner_rings: Array[Node3D] = []
var transit_pulse := 0.0
var armed := false
var elapsed := 0.0
var exit_caption: Label3D
var key_mesh: Node3D
var key_badge: Node3D
var locked_entry: Node3D
var keyed_entry: Node3D
var keyed_exit: Node3D
var keyed_iris: Node3D
var keyed_exit_iris: Node3D
var keyed_exit_caption: Label3D
var rejoin_marker: Node3D
var keyed_pulse := 0.0
var material_cache := {}
var beam_batches := {}

static func install(game: Node3D, layout: Dictionary) -> Node3D:
	var controller = load("res://prototypes/orbital_wormhole_art.gd").new()
	controller.name = "WormholeVisuals"
	game.add_child(controller)
	controller._create_gate(layout.entry, layout.entry_dir, float(layout.radius), true)
	controller._create_gate(layout.exit, layout.exit_dir, float(layout.radius), false)
	controller._grip_cue(layout.grip)
	controller._create_key(layout.key, layout.entry_dir, float(layout.key_radius))
	controller.locked_entry = controller._create_key_gate(layout.low_entry, layout.entry_dir, float(layout.low_radius), true, true)
	controller.keyed_entry = controller._create_key_gate(layout.low_entry, layout.entry_dir, float(layout.low_radius), true, false)
	controller.keyed_exit = controller._create_key_gate(layout.low_exit, layout.low_exit_dir, float(layout.low_radius), false, false)
	controller._create_rejoin_marker(layout.airlock)
	controller._flush_batches()
	controller.set_key_route(true, false, false)
	return controller

func set_armed(active: bool) -> void:
	armed = active

func reset_visuals() -> void:
	armed = false
	transit_pulse = 0.0
	for ring in inner_rings:
		ring.scale = Vector3.ONE
	keyed_pulse = 0.0
	if is_instance_valid(keyed_iris): keyed_iris.scale = Vector3.ONE
	if is_instance_valid(keyed_exit_iris): keyed_exit_iris.scale = Vector3.ONE
	set_key_route(true, false, false)

func set_key_route(key_available: bool, keyed: bool, arrived: bool) -> void:
	key_mesh.visible = key_available
	locked_entry.visible = key_available
	keyed_entry.visible = keyed
	keyed_exit.visible = keyed or arrived
	rejoin_marker.visible = arrived

func play_transit(low := false) -> void:
	# Local sparks at the chosen gates avoid a full-screen flash on the phone.
	if low:
		keyed_pulse = 1.0
	else:
		transit_pulse = 1.0

func _process(dt: float) -> void:
	elapsed += dt
	transit_pulse = move_toward(transit_pulse, 0.0, dt * 1.65)
	for i in rings.size():
		rings[i].rotation.z += dt * (0.19 if i == 0 else -0.15)
		inner_rings[i].rotation.z -= dt * (0.31 if i == 0 else -0.26)
		var pulse := transit_pulse * 0.09 + (0.025 * (0.5 + 0.5 * sin(elapsed * 2.5)) if armed else 0.0)
		inner_rings[i].scale = Vector3.ONE * (1.0 + pulse)

	keyed_pulse = move_toward(keyed_pulse, 0.0, dt * 1.65)
	if key_mesh.visible: key_badge.rotation.y = sin(elapsed * 1.35) * 0.32
	if keyed_entry.visible or keyed_exit.visible:
		keyed_iris.rotation.z += dt * 0.24
		keyed_exit_iris.rotation.z -= dt * 0.24
		var pulse := 1.0 + keyed_pulse * 0.08
		keyed_exit_iris.scale = Vector3.ONE * pulse
	var camera := get_viewport().get_camera_3d()
	if is_instance_valid(camera):
		_fade_exit_caption(exit_caption, camera)
		_fade_exit_caption(keyed_exit_caption, camera)
		var distance_to_rejoin := rejoin_marker.global_position.distance_to(camera.global_position)
		if rejoin_marker.visible and distance_to_rejoin > 52.0:
			rejoin_marker.hide()

func _fade_exit_caption(caption: Label3D, camera: Camera3D) -> void:
	if not is_instance_valid(caption): return
	var gap := camera.global_position.distance_to(caption.global_position)
	# Close to a gate, let the physical handhold be the only message.
	var fade := smoothstep(14.0, 23.0, gap)
	caption.modulate.a = fade
	caption.outline_modulate.a = fade

func _material(color: Color, glow := 0.0) -> StandardMaterial3D:
	var key := color.to_html() + ":" + str(glow)
	if material_cache.has(key): return material_cache[key]
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.85
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	if glow > 0:
		material.emission_enabled = true
		material.emission = color
		material.emission_energy_multiplier = glow
	material_cache[key] = material
	return material

func _beam(parent: Node3D, a: Vector3, b: Vector3, thickness: float, tint: Color, glow := 0.0) -> void:
	var key := str(parent.get_instance_id()) + ":" + tint.to_html() + ":" + str(glow)
	if not beam_batches.has(key):
		beam_batches[key] = {"parent": parent, "tint": tint, "glow": glow, "transforms": []}
	var basis := Basis(Quaternion(Vector3.UP, (b-a).normalized())).scaled_local(
		Vector3(thickness, a.distance_to(b), thickness))
	beam_batches[key].transforms.append(Transform3D(basis, (a+b)*0.5))

func _flush_batches() -> void:
	for batch: Dictionary in beam_batches.values():
		var box := BoxMesh.new()
		box.size = Vector3.ONE
		box.material = _material(batch.tint, batch.glow)
		var multi := MultiMesh.new()
		multi.transform_format = MultiMesh.TRANSFORM_3D
		multi.mesh = box
		multi.instance_count = batch.transforms.size()
		for i in multi.instance_count:
			multi.set_instance_transform(i, batch.transforms[i])
		var node := MultiMeshInstance3D.new()
		node.multimesh = multi
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		batch.parent.add_child(node)
	beam_batches.clear()

func _label(parent: Node3D, at: Vector3, words: String, tint: Color) -> Label3D:
	var label := Label3D.new()
	label.set_meta(&"gameplay_sign", true)
	label.text = words
	label.font_size = 42
	label.pixel_size = 0.019
	label.modulate = tint
	label.outline_size = 8
	label.outline_modulate = Color("#172033")
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.position = at
	label.no_depth_test = false
	parent.add_child(label)
	return label

func _create_gate(at: Vector3, direction: Vector3, radius: float, is_entry: bool) -> void:
	var gate := Node3D.new()
	gate.name = "Violet Entry" if is_entry else "Mint Exit"
	add_child(gate)
	gate.position = at
	var travel := Vector3(direction.x, 0, direction.z).normalized()
	if travel.length_squared() < 0.01: travel = Vector3.FORWARD
	gate.basis = Basis.looking_at(travel, Vector3.UP)
	var rim := Node3D.new()
	gate.add_child(rim)
	rings.append(rim)
	var iris := Node3D.new()
	gate.add_child(iris)
	_gate_veil(gate, radius, ENTRY if is_entry else EXIT)
	inner_rings.append(iris)
	var accent := ENTRY if is_entry else EXIT

	# A gapped, faceted rim frames the hole without becoming a pretend solid.
	# The opening is deliberately empty, so the player and target remain visible.
	for i in range(24):
		var a := TAU * i / 24.0
		var b := TAU * (i+1) / 24.0
		var p := Vector3(cos(a), sin(a), 0) * (radius + 0.8)
		var q := Vector3(cos(b), sin(b), 0) * (radius + 0.8)
		_beam(rim, p, q, 0.72, OUTER)
		_beam(rim, p + Vector3.BACK * 0.38, q + Vector3.BACK * 0.38, 0.18, accent, 0.2)
		if i % 3 == 0:
			var tile_a := Vector3(cos(a), sin(a), 0) * (radius + 0.45)
			var tile_b := Vector3(cos(a), sin(a), 0) * (radius + 1.38)
			_beam(rim, tile_a + Vector3.BACK * 0.5, tile_b + Vector3.BACK * 0.5, 0.46, WARM if is_entry else EXIT, 0.15)

	# Partial broken inner arcs look like energy, but are not an opaque disc.
	for i in range(18):
		if i % 3 == 2: continue
		var a := TAU * i / 18.0 + 0.09
		var b := TAU * (i+0.69) / 18.0
		_beam(iris, Vector3(cos(a), sin(a), 0.15) * (radius - 0.65), Vector3(cos(b), sin(b), 0.15) * (radius - 0.65), 0.10, accent, 0.25)

	# Three sparse spiral arms sell depth while leaving most of the opening
	# transparent. Unlike a filled portal disc, these cannot hide the next grip.
	for arm in range(3):
		for segment in range(5):
			var inner: float = radius * (0.25 + float(segment) * 0.10)
			var outer: float = inner + radius * 0.075
			var angle: float = arm * TAU / 3.0 + float(segment) * 0.32
			var start := Vector3(cos(angle) * inner, sin(angle) * inner, -0.30)
			var end := Vector3(cos(angle + 0.23) * outer, sin(angle + 0.23) * outer, -0.30)
			_beam(iris, start, end, 0.075, accent.darkened(0.16), 0.1)

	# Floating panels flank rather than cross the center; the two portal colors
	# establish direction without requiring a tiny text label to be read.
	if is_entry:
		_label(gate, Vector3(0, radius + 3.0, 0), "WORMHOLE  •  IN", accent)
	else:
		exit_caption = _label(gate, Vector3(0, radius + 2.4, 0), "EXIT", accent)
		exit_caption.pixel_size = 0.014
	for side in [-1.0,1.0]:
		var x: float = side * (radius + 2.7)
		_beam(gate, Vector3(x,-2.6,0), Vector3(x,2.6,0), 0.42, accent, 0.16)
		_beam(gate, Vector3(x,-2.6,0), Vector3(x-side*0.8,-1.4,0), 0.18, accent, 0.12)
		_beam(gate, Vector3(x,2.6,0), Vector3(x-side*0.8,1.4,0), 0.18, accent, 0.12)

func _grip_cue(at: Vector3) -> void:
	# Brackets sit above the real grip, never at its tappable underside.
	var holder := Node3D.new()
	holder.name = "Wormhole Grip Marker"
	add_child(holder)
	holder.position = at + Vector3.UP * 3.2
	_beam(holder, Vector3(-5.2,0,0), Vector3(5.2,0,0), 0.26, ENTRY, 0.15)
	for side in [-1.0, 1.0]:
		_beam(holder, Vector3(side*5.2,0,0), Vector3(side*5.2,-1.0,0), 0.26, ENTRY, 0.15)
	_label(holder, Vector3(0,2.0,0), "RIFT GRIP", RIM)


func _gate_veil(gate: Node3D, radius: float, tint: Color) -> void:
	var veil := MeshInstance3D.new()
	var plane := QuadMesh.new()
	plane.size = Vector2.ONE * radius * 1.92
	veil.mesh = plane
	veil.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var shader := Shader.new()
	shader.code = VEIL
	var fog := ShaderMaterial.new()
	fog.shader = shader
	fog.set_shader_parameter("tint", tint)
	veil.material_override = fog
	veil.set_meta("solid_fixture", true)
	veil.position.z = 0.30
	gate.add_child(veil)

func _facing_marker(at: Vector3, direction: Vector3, label: String) -> Node3D:
	var mark := Node3D.new()
	mark.name = label
	add_child(mark)
	mark.position = at
	mark.basis = Basis.looking_at(direction, Vector3.UP)
	return mark

func _create_key(at: Vector3, direction: Vector3, radius: float) -> void:
	key_mesh = _facing_marker(at, direction, "Rift Key")
	# A bright bracketed aperture, not a floating object that could be tapped
	# as an anchor. The empty center is wide enough to see through and aim past.
	for side: float in [-1.0, 1.0]:
		var a := Vector3(side * radius * 0.67, radius * 0.80, 0.26)
		var b := Vector3(side * radius * 1.02, 0.0, 0.26)
		var c := Vector3(a.x, -a.y, a.z)
		for link in [[a, b], [b, c]]:
			_beam(key_mesh, link[0], link[1], 0.49, KEY_INK)
			_beam(key_mesh, link[0] + Vector3.BACK * 0.27, link[1] + Vector3.BACK * 0.27, 0.19, KEY_GOLD, 0.24)
	key_badge = Node3D.new()
	key_badge.position = Vector3(0, radius + 0.33, 0.28)
	key_mesh.add_child(key_badge)
	# The little key has a diamond bow and two unequal teeth. Shape, not
	# amber alone, distinguishes the low route from the violet circle.
	_diamond(key_badge, Vector3(-0.75, 0.24, 0), 0.72, KEY_LIGHT, 0.22)
	_beam(key_badge, Vector3(-0.07, 0.24, 0), Vector3(1.44, 0.24, 0), 0.23, KEY_LIGHT, 0.22)
	_beam(key_badge, Vector3(1.28, 0.24, 0), Vector3(1.28, -0.40, 0), 0.23, KEY_LIGHT, 0.22)
	_beam(key_badge, Vector3(0.64, 0.24, 0), Vector3(0.64, -0.19, 0), 0.20, KEY_LIGHT, 0.22)
	var caption := _label(key_mesh, Vector3(0, radius + 2.0, 0), "RIFT KEY", KEY_LIGHT)
	caption.pixel_size = 0.020

func _diamond(on: Node3D, center: Vector3, size: float, tint: Color, width: float) -> void:
	var spikes := [Vector3.UP, Vector3.RIGHT, Vector3.DOWN, Vector3.LEFT]
	for i in spikes.size():
		_beam(on, center + spikes[i] * size, center + spikes[(i + 1) % spikes.size()] * size, width, tint, 0.18)

func _create_key_gate(at: Vector3, direction: Vector3, radius: float, entry: bool, locked: bool) -> Node3D:
	var gate := _facing_marker(at, direction, "Locked Low Rift" if locked else ("Amber Entry" if entry else "Amber Exit"))
	var accent := KEY_IDLE if locked else KEY_GOLD
	# Leave almost all of the locked frame empty: the dull asymmetric brackets
	# read as inactive hardware, not another portal the player can accidentally use.
	for side: float in [-1.0, 1.0]:
		var x := side * (radius + 1.55)
		var p := Vector3(x - side * 1.12, 2.1, 0.35)
		var q := Vector3(x, 0, 0.35)
		var r := Vector3(p.x, -p.y, p.z)
		_beam(gate, p, q, 0.32, accent)
		_beam(gate, q, r, 0.32, accent)
		_diamond(gate, q + Vector3.RIGHT * side * 0.72, 0.51, accent, 0.13)
	if locked:
		var locked_caption := _label(gate, Vector3(radius * 0.95, -radius * 0.81, 0), "LOW RIFT · LOCKED", accent)
		locked_caption.pixel_size = 0.014
		return gate
	_gate_veil(gate, radius, KEY_GOLD if entry else Color("#ffe1b1"))
	var iris := Node3D.new()
	gate.add_child(iris)
	if entry:
		keyed_iris = iris
	else:
		keyed_exit_iris = iris
	for i in 16:
		var a := TAU * float(i) / 16.0
		var b := TAU * (float(i) + 0.82) / 16.0
		var p := Vector3(cos(a), sin(a), 0) * (radius + 0.32)
		var q := Vector3(cos(b), sin(b), 0) * (radius + 0.32)
		_beam(gate, p, q, 0.54, KEY_INK)
		_beam(gate, p + Vector3.BACK * 0.29, q + Vector3.BACK * 0.29, 0.17, accent, 0.27)
		if i % 4 == 0:
			_diamond(gate, p * 1.13 + Vector3.BACK * 0.42, 0.48, KEY_LIGHT, 0.14)
		var inner := radius * 0.85
		_beam(iris, Vector3(cos(a), sin(a), 0.10) * inner, Vector3(cos(b), sin(b), 0.10) * inner, 0.085, accent, 0.13)
	var caption := _label(gate, Vector3(radius * 0.57, -radius - 1.58, 0), "LOW RIFT · IN" if entry else "LOW RIFT · OUT", KEY_LIGHT)
	caption.pixel_size = 0.016
	if not entry: keyed_exit_caption = caption
	return gate

func _create_rejoin_marker(at: Vector3) -> void:
	rejoin_marker = Node3D.new()
	rejoin_marker.name = "Low Rift Rejoin"
	add_child(rejoin_marker)
	rejoin_marker.position = at + Vector3.UP * 2.8
	# A narrow beacon over the existing airlock catch. Its underside is
	# untouched: the same oval plunger target is used on both approaches.
	_beam(rejoin_marker, Vector3(-5, 0, 2), Vector3(5, 0, 2), 0.17, KEY_GOLD, 0.20)
	_diamond(rejoin_marker, Vector3(0, 0.92, 2), 0.60, KEY_LIGHT, 0.16)
