extends RefCounted
const ScenicBatch := preload("res://prototypes/CourseScenicBatch.gd")
## Visual-only kit: keep the middle of the ride cone completely clear.
## The route supplies every real anchor and this kit dresses their outer ends.

const HULL := Color("#3a4d63")
const PANEL := Color("#768c9d")
const IVORY := Color("#b8c9cb")
const RECESS := Color("#26384d")
const STEEL := Color("#5e7488")
const SOLAR := Color("#284d7b")
const SOLAR_HI := Color("#3c6592")
const SAFE := Color("#80f4e6")
const AMBER := Color("#ffba63")

const STAR_SKY := """
shader_type sky;
float hash(vec2 p) {
	return fract(sin(dot(p, vec2(79.1, 165.7))) * 43758.5453);
}
float noise2(vec2 p) {
	vec2 cell = floor(p);
	vec2 f = fract(p);
	vec2 s = f*f*(3.0-2.0*f);
	return mix(mix(hash(cell),hash(cell+vec2(1.0,0.0)),s.x),
		mix(hash(cell+vec2(0.0,1.0)),hash(cell+vec2(1.0,1.0)),s.x),s.y);
}
float terrain(vec2 p) {
	return 0.58*noise2(p) + 0.27*noise2(2.23*p+7.8) + 0.15*noise2(5.45*p-3.4);
}
void sky() {
	vec3 d = normalize(EYEDIR);
	vec2 q = SKY_COORDS * vec2(530.0, 275.0);
	vec2 cell = floor(q);
	float star_id = hash(cell);
	vec2 ctr = vec2(hash(cell + vec2(4.2, 0.0)), hash(cell + vec2(0.0, 7.9)));
	ctr = 0.18 + 0.64 * ctr;
	float star = (1.0 - smoothstep(0.018, mix(0.13, 0.36, pow(star_id, 14.0)), length(fract(q)-ctr))) * step(0.86, star_id);
	float milky = pow(max(0.0, 1.0 - abs(dot(d, normalize(vec3(0.22, 1.0, -0.36))))), 9.0);
	vec3 col = vec3(0.019, 0.031, 0.063) + milky * vec3(0.014, 0.010, 0.028);
	col += star * mix(vec3(0.68, 0.83, 1.0), vec3(1.0, 0.85, 0.66), ctr.x) * mix(0.22, 1.18, pow(star_id, 13.0));

	// A cold curved horizon behind the station, anchored to view direction.
	vec3 c = normalize(vec3(0.64, -0.32, -1.0));
	float dc = dot(d,c);
	float atmosphere = smoothstep(0.932, 0.968, dc) * (1.0 - smoothstep(0.964, 0.974, dc));
	col += atmosphere * vec3(0.08, 0.30, 0.58);
	if (dc > 0.961) {
		vec3 tangent = d - c * dc;
		vec2 uv = vec2(dot(tangent, normalize(cross(c, vec3(0.0,1.0,0.0)))), tangent.y) * 6.0;
		float continent = smoothstep(0.44, 0.61, terrain(uv*4.5 + 18.0));
		float clouds = smoothstep(0.36, 0.76, terrain(vec2(uv.x*3.0 + uv.y*1.8, uv.y*7.6) + 43.0));
		float curvature = sqrt(max(0.0, (dc - 0.961) / 0.039));
		vec3 surface = mix(vec3(0.05, 0.19, 0.32), vec3(0.23, 0.42, 0.43), continent);
		surface = mix(surface, vec3(0.60, 0.79, 0.87), clouds * 0.64);
		surface = surface * (0.28 + 0.72 * smoothstep(-0.8, 0.65, uv.x + uv.y)) * curvature
			+ pow(1.0-curvature, 2.7) * vec3(0.075, 0.23, 0.43);
		col = mix(col, surface, smoothstep(0.961, 0.9624, dc));
	}
	COLOR = col;
}
"""

static func decorate(game: Node3D, spec: Dictionary) -> void:
	var stage := Node3D.new()
	stage.name = "Curved Orbital Station"
	game.add_child(stage)
	_install_sky(game)
	var hits: Array = spec.get("reach_targets", [])
	if hits.size() < 15: return
	var goal: Vector3 = spec.get("goal", Vector3(-32, 12, -548))

	# The playable orbit hugs the OUTSIDE of two round station modules. Their
	# mass hangs above the rider, leaving all lower sightlines and grips clear.
	_drum(game, stage, Vector3(-29, 55, -164), 34, 31, false)
	_drum(game, stage, Vector3(23, 56, -387), 35, 32, true)

	# Every spar branches from an overhead service spine: it supports the
	# existing collision targets visually but introduces no new hitboxes.
	for i: int in range(hits.size()):
		var anchor: Vector3 = hits[i][1]
		var size: Vector3 = hits[i][2]
		var inside := Vector3(-29, 58, -164) if i < 7 else Vector3(23, 60, -387)
		if i >= 13: inside = Vector3(-4, 50, -516)
		_anchor_bracket(game, stage, anchor, size, inside, i)

	# Twin spines run high above the grips and stop at the exposed crossing.
	# There is intentionally no structure spanning the missing 59 m bay.
	for i: int in range(hits.size() - 1):
		if i == 6: continue
		var pa: Vector3 = hits[i][1] + Vector3(0, 11.5, 0)
		var pb: Vector3 = hits[i + 1][1] + Vector3(0, 11.5, 0)
		_beam(game, stage, pa, pb, 1.3, STEEL)
		_beam(game, stage, pa + Vector3(0, 1.1, 0), pb + Vector3(0, 1.1, 0), 0.20, SAFE, true)

	# Broken truss ends and the next illuminated solar wing identify the long
	# release without an arrow covering the real grab surface.
	var last: Vector3 = hits[6][1]
	var solar: Vector3 = hits[7][1]
	_target_sign(game, stage, last, hits[6][2], "OPEN BAY", AMBER)
	_solar_wing(game, stage, solar, hits[7][2])
	_target_sign(game, stage, solar, hits[7][2], "SOLAR ARRAY", SAFE)
	_broken_end(game, stage, last + Vector3(0, 11.5, 0), solar.direction_to(last))
	_broken_end(game, stage, solar + Vector3(0, 11.5, 0), last.direction_to(solar))

	# A warm, ringed destination is visible over the final approach.
	_airlock(game, stage, goal + Vector3(0, 5.4, -10.0), 12.4, true)
	_crew_quarters(stage,goal)
	_beam(game, stage, hits[14][1] + Vector3(0,11.5,0), goal + Vector3(0,21,-10), 1.4, STEEL)

	preload("res://prototypes/VenueShell.gd").install(game,[stage])

static func _drum(game: Node3D, stage: Node3D, center: Vector3, radius: float, height: float, comms: bool) -> void:
	var hull := CylinderMesh.new()
	hull.top_radius = radius * 0.93
	hull.bottom_radius = radius
	hull.height = height
	hull.radial_segments = 24
	var shape: MeshInstance3D = game.call("part", stage, center, hull, HULL)
	shape.name = "Communications Crown" if comms else "Survey Drum"
	# Broad separated layers make the module read as a station, not a block.
	for offset: float in [-height*0.48, height*0.48]:
		var band := CylinderMesh.new()
		band.top_radius = radius * 1.018
		band.bottom_radius = radius * 1.018
		band.height = 2.0
		band.radial_segments = 24
		game.call("part", stage, center + Vector3.UP * offset, band, PANEL)
	for i: int in range(24):
		var angle := TAU * i / 24.0
		var radial := Vector3(cos(angle), 0, sin(angle))
		var column := center + radial * (radius + 0.5)
		_beam(game, stage, column + Vector3.UP * (-height*0.38), column + Vector3.UP * (height*0.38), 0.9, STEEL)
		if i % 2 == 0:
			var strip := column + Vector3.UP * 1.0
			_beam(game, stage, strip + Vector3.DOWN * 3.5, strip + Vector3.UP * 3.5, 0.65, AMBER if comms else SAFE, true)
	if comms:
		# Three antenna prongs make the second turn unmistakable at a glance.
		for i: int in range(3):
			var angle := TAU*i/3.0
			var foot := center + Vector3(cos(angle)*radius*0.62, height*0.5, sin(angle)*radius*0.62)
			_beam(game, stage, foot, foot + Vector3.UP*20, 1.2, IVORY)
			_beam(game, stage, foot + Vector3.UP*18, foot + Vector3.UP*20.0, 2.0, AMBER, true)

static func _anchor_bracket(game: Node3D, stage: Node3D, anchor: Vector3, size: Vector3, hub: Vector3, index: int) -> void:
	var above := anchor + Vector3.UP * 11.5
	var support := anchor + Vector3.UP * (size.y * 0.5 - 0.05)
	_beam(game, stage, support, above, 1.3, PANEL)
	var toward := (hub - above).normalized()
	_beam(game, stage, above, above + toward * maxf(8.0, above.distance_to(hub) - (32.0 if index < 13 else 15.0)), 1.0, STEEL)
	# Small uplights above the grip distinguish route from station cladding.
	_panel(game, stage, anchor + Vector3(0, size.y*0.5 + 0.065, 0), Vector3(size.x*0.65, 0.16, 0.20), SAFE, true)

static func _broken_end(game: Node3D, stage: Node3D, at: Vector3, direction: Vector3) -> void:
	var horizontal := Vector3(direction.x, 0, direction.z).normalized()
	var right := Vector3(-horizontal.z, 0, horizontal.x)
	_beam(game,stage,at-right*2.1,at+right*2.1,0.85,STEEL)
	for side in [-1.0, 1.0]:
		var start: Vector3 = at + right * side * 2.0
		_beam(game, stage, start, start + horizontal * (7.0 if side < 0 else 4.5) + Vector3.UP * side, 0.8, AMBER, true)

static func _install_sky(game: Node3D) -> void:
	for node in game.get_children():
		if node is WorldEnvironment:
			var env: Environment = node.environment
			var material := ShaderMaterial.new()
			var shader := Shader.new()
			shader.code = STAR_SKY
			material.shader = shader
			var dome := Sky.new()
			dome.sky_material = material
			env.sky = dome
			env.background_mode = Environment.BG_SKY
			env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
			env.ambient_light_color = Color("#bfcfee")
			env.ambient_light_energy = 0.52
			return

static func _panel(game: Node3D, stage: Node3D, p: Vector3, s: Vector3, color: Color, light := false) -> Node3D:
	var n: MeshInstance3D = game.call("box", p, s, color, "", stage)
	if light:
		var lamp := StandardMaterial3D.new()
		lamp.albedo_color = color
		lamp.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		n.material_override = lamp
		n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return n

static func _beam(game: Node3D, stage: Node3D, a: Vector3, b: Vector3, width: float, color: Color, light := false) -> void:
	var leading := _panel(game, stage, (a + b) * 0.5, Vector3(width, width, a.distance_to(b)), color, light)
	leading.look_at(stage.to_global(b), Vector3.FORWARD if absf((b-a).normalized().y) > 0.95 else Vector3.UP)

static func _sign(stage: Node3D, p: Vector3, words: String, size: float, color: Color) -> void:
	var label := Label3D.new()
	label.text = words
	label.font_size = 64
	label.pixel_size = size
	label.modulate = color
	label.outline_modulate = RECESS
	label.outline_size = 6
	label.no_depth_test = false
	stage.add_child(label)
	label.position = p

static func _habitat(game: Node3D, stage: Node3D, z_a: float, z_b: float, terminal: bool) -> void:
	var depth := z_a-z_b
	var z := (z_a+z_b)*0.5
	for side in [-1.0, 1.0]:
		var x: float = 30.0 * side
		_panel(game, stage, Vector3(x, 6, z), Vector3(9, 39, depth), HULL)
		_panel(game, stage, Vector3(x, -14, z), Vector3(8, 2.3, depth + 1.0), STEEL)
		_panel(game, stage, Vector3(x, 26.6, z), Vector3(8, 2.3, depth + 1.0), PANEL)
		for rib: int in range(int(depth / 13.0)):
			var rz: float = z_a - (float(rib)+0.5)*13.0
			_panel(game, stage, Vector3(x - side*4.63, 5, rz), Vector3(0.22, 28, 11.9), RECESS)
			_panel(game, stage, Vector3(x - side*4.80, 12, rz), Vector3(0.28, 7.9, 10.6), SOLAR if rib % 2 == 0 else STEEL)
			_panel(game, stage, Vector3(x - side*4.97, 15.4, rz), Vector3(0.14, 0.19, 8.5), SAFE, true)
			_panel(game, stage, Vector3(x - side*4.97, 9, rz), Vector3(0.16, 0.16, 8.5), PANEL)
			for mullion in [-3.5,0,3.5]:
				_panel(game, stage, Vector3(x - side*4.96, 12, rz + mullion), Vector3(0.18, 6.1, 0.16), HULL)
		var spine_start := Vector3(side*24.8, 23, z_a)
		var spine_end := Vector3(side*24.8, 23, z_b)
		_beam(game, stage, spine_start, spine_end, 0.26, AMBER if terminal else SAFE, true)

static func _airlock(game: Node3D, stage: Node3D, p: Vector3, radius: float, terminal: bool) -> void:
	const SIDES := 12
	var rim_color := SAFE if terminal else AMBER
	for i in range(SIDES):
		var aa := float(i) * TAU / SIDES
		var bb := float(i+1) * TAU / SIDES
		var a := p + Vector3(cos(aa)*radius, sin(aa)*radius, 0)
		var b := p + Vector3(cos(bb)*radius, sin(bb)*radius, 0)
		_beam(game, stage, a, b, 3.4 if terminal else 3.1, IVORY)
		_beam(game, stage, a.lerp(b,0.12)+Vector3(0,0,1.8), a.lerp(b,0.88)+Vector3(0,0,1.8), 0.33, rim_color, true)
	if terminal:
		for side in [-1.0, 1.0]:
			var bulkhead_x: float = side * 27.0
			var stem := p + Vector3(side*radius*0.8, -2.1, -1.8)
			_beam(game, stage, stem, Vector3(bulkhead_x, p.y - 5, p.z - 4.0), 3.2, STEEL)
			_beam(game, stage, p + Vector3(side*radius*0.72, 4.0, -1.8), Vector3(bulkhead_x, p.y+9.0, p.z - 4.0), 2.0, PANEL)
		_panel(game, stage, p + Vector3(0,-1,-2.8), Vector3(radius*1.55, radius*1.4, 1.5), RECESS)
		_panel(game, stage, p + Vector3(0,-radius*0.72,-2.0), Vector3(radius*1.28, 0.68, 0.2), SAFE, true)
		_sign(stage, p + Vector3(0,5.9,-1.9), "ORBITAL RESTROOM", 0.022, IVORY)
		_sign(stage, p + Vector3(0,3.4,-1.9), "PRESSURE LOCK  /  06", 0.013, SAFE)
	else:
		_sign(stage, p + Vector3(0,radius+1.5,1.8), "EXTERNAL WALKWAY  //  END OF PRESSURE ZONE", 0.026, AMBER)

static func _target_sign(game: Node3D, stage: Node3D, p: Vector3, size: Vector3, copy: String, lamp: Color) -> void:
	var face := p + Vector3(0, 0.06, size.z*0.5+0.05)
	_panel(game, stage, face, Vector3(size.x*0.83, 1.2, 0.07), RECESS)
	_sign(stage, face + Vector3(0,0,0.04), copy, 0.017, lamp)
	_panel(game, stage, p - Vector3(0,size.y*0.5+0.055,0), Vector3(size.x*0.74,0.07,0.22), lamp, true)

static func _lattice(game: Node3D, stage: Node3D, anchor: Vector3, size: Vector3) -> void:
	for side in [-1.0, 1.0]:
		var a := anchor + Vector3(side*(size.x*0.5-0.8), size.y*0.6, 0)
		var b := Vector3(side*26.5, 29, anchor.z + 0.5)
		var c := b + Vector3(0, 6.8, -4.8)
		_beam(game, stage, a, b, 1.05, STEEL)
		_beam(game, stage, a + Vector3(0,0,-2.9), c, 0.72, HULL)
		_beam(game, stage, b, c, 0.62, PANEL)

static func _solar_wing(game: Node3D, stage: Node3D, anchor: Vector3, size: Vector3) -> void:
	var backbone := anchor + Vector3(0, 10.0, 0)
	_panel(game, stage, backbone, Vector3(83, 1.2, 3.5), STEEL)
	_panel(game, stage, anchor + Vector3(0,4.8,0), Vector3(3.4, 8.0, 5.0), PANEL)
	for side in [-1.0, 1.0]:
		var base_x: float = anchor.x + side*28
		_panel(game, stage, Vector3(base_x, backbone.y, backbone.z), Vector3(24, 1.35, 12.8), IVORY)
		for col: int in range(5):
			for row: int in range(3):
				var p := Vector3(base_x + (col-2)*4.55, backbone.y - 0.75, backbone.z + (row-1)*3.87)
				_panel(game, stage, p, Vector3(4.39, 0.22, 3.68), SOLAR_HI if (col + row) % 2 == 0 else SOLAR)
				for seam in [-1.1, 1.1]:
					_panel(game, stage, p + Vector3(seam,-0.13,0), Vector3(0.055, 0.06, 3.6), HULL)
		_panel(game, stage, Vector3(base_x, backbone.y-0.75, backbone.z+6.31), Vector3(22.5, 0.12, 0.22), SAFE, true)
		_beam(game, stage, anchor + Vector3(side*(size.x*0.5-1), 1.4, 0), Vector3(base_x, backbone.y-1.0, backbone.z+0.8), 0.74, STEEL)

static func _service_pod(game: Node3D, stage: Node3D, anchor: Vector3, size: Vector3) -> void:
	# The return hold is a short refuelling lug on the outboard service module.
	# Its supports hang upwards to leave a clean silhouette against space.
	var core := Vector3(30.5, anchor.y + 11.0, anchor.z)
	_panel(game, stage, core, Vector3(11,10,23), HULL)
	_panel(game, stage, core + Vector3(-0.8,0,10.3), Vector3(9.8,8.9,2.1), STEEL)
	_panel(game, stage, core + Vector3(-0.4,0,11.45), Vector3(7.1,6.1,0.3), RECESS)
	for y in [-3.5,3.5]:
		_panel(game, stage, core + Vector3(-0.4,y,11.58), Vector3(7.2,0.24,0.24), AMBER, true)
	var latch := anchor + Vector3(size.x*0.38, 1.15, 0)
	_beam(game, stage, latch, core + Vector3(-4.0,-3.3,0), 1.55, STEEL)
	_beam(game, stage, latch + Vector3(0,0,-2.8), core + Vector3(-5.0,2.0,-4.6), 0.95, PANEL)
	_sign(stage, core + Vector3(0,0,11.69), "SERVICE POD", 0.010, IVORY)

static func _crew_quarters(stage: Node3D, goal: Vector3) -> void:
	# A pressure lock belongs to a pressurized vessel. Keep the sky visible
	# beyond it and the playable solar gap entirely open. Everything here
	# lives BEHIND the existing airlock bulkhead, never within the aperture.
	var b := ScenicBatch.new()
	var p := goal+Vector3(0,5.4,-16.2)
	var hull := Color("#384a60")
	var trim := Color("#657684")
	var glass := Color("#24394c")
	var lamp := Color("#bfc6a4")
	b.hull(p,Vector2(21,14.0),19.0,5.7,hull)
	b.hull(p+Vector3(0,0,-16.4),Vector2(24,15.9),4.2,6.2,trim)
	for side: float in [-1,1]:
		var q := p+Vector3(side*26.2,2.2,-7)
		b.hull(q,Vector2(7.8,7.4),16,3.5,Color("#82939c"))
		b.hull(q+Vector3(0,0,-13.1),Vector2(8.5,8.0),2.5,3.55,hull)
		for k in 3:
			var port := q+Vector3((k-1)*3.36,.85,.075)
			b.box(port,Vector3(2.85,2.6,.2),glass)
			b.box(port+Vector3(-.18,.13,.16),Vector3(1.55,1.63,.12),lamp if (k+int(side))%2==0 else trim)
		b.box(q+Vector3(0,-3.0,.1),Vector3(10.7,.40,.19),Color("#ba8d68"))
		var tail := q+Vector3(side*11.1,-2.4,-7.8)
		b.box(tail,Vector3(10.4,1.2,1.0),trim)
		for k in 3:
			b.box(tail+Vector3(side*float(k-1)*2.3,0,-1.7),Vector3(1.45,8.2,2.2),Color("#53657b"))
	# The sweep approaches from starboard. A lower asymmetric port ward and
	# a visible docking neck give the ring something to lead into even when
	# the high starboard module leaves the narrow phone field of view.
	var port := p+Vector3(-34,-7,4.0)
	b.hull(p+Vector3(-22,-5,1.0),Vector2(10.5,3.4),5.0,1.4,trim)
	b.hull(port,Vector2(13.4,7.8),14.0,4.0,Color("#83919e"))
	b.hull(port+Vector3(0,0,-12.2),Vector2(14.25,8.45),3.6,4.7,hull)
	b.hull(port+Vector3(0,1.3,.17),Vector2(10.9,2.75),.42,1.45,Color("#26384c"))
	for k in 5:
		var pane := port+Vector3((k-2)*3.65,1.3,.34)
		b.box(pane,Vector3(2.6,2.4,.30),[Color("#bdba99"),Color("#628d9b"),Color("#a5b8b5")][k%3])
	b.box(port+Vector3(0,-3.15,.30),Vector3(18.6,.65,.40),Color("#b98366"))
	b.box(port+Vector3(-15,-1,-6),Vector3(7.3,1.4,1.2),trim)
	for k in 4:
		b.box(port+Vector3(-18-k*2.6,0,-6.1),Vector3(2.3,9.2-.75*k,1.45),Color("#536986"))
	b.finish(stage,"Pressurised berth and crew observation ports")
