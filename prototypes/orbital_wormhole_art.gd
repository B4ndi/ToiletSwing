extends Node3D
## Optional wormhole visuals. No collision, aim surfaces or movement logic.
## Gameplay owns entry/exit; this controller only mirrors its current state.

const OUTER := Color("#354566")
const RIM := Color("#b18eff")
const ENTRY := Color("#a475ed")
const EXIT := Color("#70e1d1")
const WARM := Color("#ffca86")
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
var material_cache := {}
var beam_batches := {}

static func install(game: Node3D, layout: Dictionary) -> Node3D:
	var controller = load("res://prototypes/orbital_wormhole_art.gd").new()
	controller.name = "WormholeVisuals"
	game.add_child(controller)
	controller._create_gate(layout.entry, layout.entry_dir, float(layout.radius), true)
	controller._create_gate(layout.exit, layout.exit_dir, float(layout.radius), false)
	controller._grip_cue(layout.grip)
	controller._flush_batches()
	return controller

func set_armed(active: bool) -> void:
	armed = active

func reset_visuals() -> void:
	armed = false
	transit_pulse = 0.0
	for ring in inner_rings:
		ring.scale = Vector3.ONE

func play_transit() -> void:
	# Local sparks at both gates avoid a full-screen flash on the phone.
	transit_pulse = 1.0

func _process(dt: float) -> void:
	elapsed += dt
	transit_pulse = move_toward(transit_pulse, 0.0, dt * 1.65)
	for i in rings.size():
		rings[i].rotation.z += dt * (0.19 if i == 0 else -0.15)
		inner_rings[i].rotation.z -= dt * (0.31 if i == 0 else -0.26)
		var pulse := transit_pulse * 0.09 + (0.025 * (0.5 + 0.5 * sin(elapsed * 2.5)) if armed else 0.0)
		inner_rings[i].scale = Vector3.ONE * (1.0 + pulse)

	if is_instance_valid(exit_caption):
		var camera := get_viewport().get_camera_3d()
		if is_instance_valid(camera):
			var gap := camera.global_position.distance_to(exit_caption.global_position)
			# When the chase rig is on top of an exit, let the next cyan
			# handhold be the only message. A distant marker remains visible.
			var fade := smoothstep(14.0, 23.0, gap)
			exit_caption.modulate.a = fade
			exit_caption.outline_modulate.a = fade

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
	var veil := MeshInstance3D.new()
	var plane := QuadMesh.new()
	plane.size = Vector2.ONE * radius * 1.92
	veil.mesh = plane
	veil.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var shader := Shader.new()
	shader.code = VEIL
	var fog := ShaderMaterial.new()
	fog.shader = shader
	fog.set_shader_parameter("tint", ENTRY if is_entry else EXIT)
	veil.material_override = fog
	veil.position.z = 0.30
	gate.add_child(veil)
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
