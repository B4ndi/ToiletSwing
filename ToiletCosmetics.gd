extends RefCounted
## Decorative finishes for the player toilet and the shop's rendered copy.
## Never replaces meshes, moves the seat, or adds colliders.

const DETAILS := "PremiumToiletCosmetics"
const BOWL_RATIO := 1.25
const SECTORS := 14

const MARBLE_CODE := """
shader_type spatial;
render_mode cull_back;
varying vec3 local_pos;

void vertex() {
	local_pos = VERTEX;
}

void fragment() {
	vec3 p = local_pos;
	float fold = p.y * 22.0 + p.x * 32.0 - p.z * 19.0;
	fold += 1.10 * sin(p.z * 13.0 + p.y * 11.0);
	fold += 0.62 * sin(p.x * 21.0 + p.z * 9.0);
	float strata = abs(sin(fold * 0.37));
	float hairline = 1.0 - smoothstep(0.025, 0.15, strata);
	float shoulder = 1.0 - smoothstep(0.0, 0.43, strata);
	float mineral = sin(p.x * 13.0 - p.z * 11.0 + p.y * 9.0) * 0.5 + 0.5;
	ALBEDO = mix(vec3(0.041, 0.119, 0.105), vec3(0.094, 0.235, 0.197), mineral);
	ALBEDO = mix(ALBEDO, vec3(0.79, 0.72, 0.53), hairline * 0.69 + shoulder * 0.13);
	ROUGHNESS = 0.86;
	SPECULAR = 0.21;
}
"""

const UFO_CODE := """
shader_type spatial;
render_mode cull_disabled;
uniform vec4 tint : source_color = vec4(0.25, 0.91, 0.83, 1.0);
uniform float glow_strength = 0.08;
void vertex() {
	float angle = TIME * 0.62;
	float c = cos(angle);
	float s = sin(angle);
	// Rotate in circular bowl space, then restore the fixed oval outline.
	vec2 p = vec2(VERTEX.x, VERTEX.z / 1.25);
	VERTEX.x = c * p.x - s * p.y;
	VERTEX.z = (s * p.x + c * p.y) * 1.25;
	vec2 n = vec2(NORMAL.x, NORMAL.z * 1.25);
	NORMAL.x = c * n.x - s * n.y;
	NORMAL.z = (s * n.x + c * n.y) / 1.25;
	NORMAL = normalize(NORMAL);
}
void fragment() {
	ALBEDO = tint.rgb;
	EMISSION = tint.rgb * glow_strength;
	METALLIC = 0.10;
	ROUGHNESS = 0.79;
}
"""

const DISCO_CODE := """
shader_type spatial;
render_mode cull_disabled;
uniform vec4 lilac : source_color = vec4(0.81, 0.63, 0.96, 1.0);
uniform vec4 sage : source_color = vec4(0.43, 0.74, 0.66, 1.0);
uniform vec4 rose : source_color = vec4(0.86, 0.53, 0.67, 1.0);
uniform vec4 cream : source_color = vec4(0.95, 0.76, 0.50, 1.0);
varying vec2 ring_position;
varying float seat_height;
void vertex() {
	ring_position = vec2(VERTEX.x, VERTEX.z / 1.25);
	seat_height = VERTEX.y;
}
void fragment() {
	float angle = atan(ring_position.y, ring_position.x) + 3.141593;
	float panel = seat_height > 0.2 ? floor((ring_position.x + 0.30) / 0.12) : floor(angle / 6.283185 * 14.0);
	float drift = sin(TIME * 0.70 + panel * 0.62) * 0.50 + 0.50;
	vec3 shade = mix(lilac.rgb, sage.rgb, drift);
	shade = mix(shade, rose.rgb, sin(panel * 1.9) * 0.22 + 0.22);
	ALBEDO = mix(shade * 0.58, mix(shade, cream.rgb, 0.29), mod(panel, 2.0));
	ROUGHNESS = 0.83;
	EMISSION = ALBEDO * 0.055;
}
"""

static var materials: Dictionary = {}

static func ceramic(color: Color, roughness := 0.85) -> StandardMaterial3D:
	var id := "%s %.2f" % [color.to_html(), roughness]
	if not materials.has(id):
		var paint := StandardMaterial3D.new()
		paint.albedo_color = color
		paint.roughness = roughness
		paint.metallic_specular = 0.23
		paint.cull_mode = BaseMaterial3D.CULL_DISABLED
		materials[id] = paint
	return materials[id]

static func special(id: String, code: String) -> ShaderMaterial:
	if not materials.has(id):
		var shader := Shader.new()
		shader.code = code
		var paint := ShaderMaterial.new()
		paint.shader = shader
		materials[id] = paint
	return materials[id]

static func dress(parent: Node3D, id: String, geometry: Mesh, paint: Material) -> MeshInstance3D:
	var piece := MeshInstance3D.new()
	piece.name = id
	piece.mesh = geometry
	piece.material_override = paint
	piece.set_meta("solid_fixture", true)
	piece.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(piece)
	return piece

static func finish_body(seat: Node3D, bowl: Material, cistern: Material):
	# Bathroom.toilet() builds the bowl and cistern first. The flush handle and
	# passenger joints are untouched. Extra children are always appended.
	if seat.get_child_count() < 2: return
	var body := seat.get_child(0) as MeshInstance3D
	var tank := seat.get_child(1) as MeshInstance3D
	if body != null: body.material_override = bowl
	if tank != null: tank.material_override = cistern

static func quad(surface: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3):
	for v in [a, b, c, a, c, d]: surface.add_vertex(v)

static func ring_point(radius: float, height: float, angle: float) -> Vector3:
	return Vector3(radius * cos(angle), height, radius * sin(angle) * BOWL_RATIO)

# Each profile entry is radius and local height. Wraps to the start of the
# profile, and can leave gaps between panels without remeshing the original bowl.
static func band(profile: Array[Vector2], gap := 0.0, sides := SECTORS, rear_tiles := false) -> ArrayMesh:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	surface.set_smooth_group(-1)
	for i in range(sides):
		var a := TAU * (i + gap * 0.5) / sides
		var b := TAU * (i + 1.0 - gap * 0.5) / sides
		for j in range(profile.size()):
			var lower := profile[j]
			var upper := profile[(j + 1) % profile.size()]
			quad(surface, ring_point(lower.x, lower.y, a), ring_point(upper.x, upper.y, a),
				ring_point(upper.x, upper.y, b), ring_point(lower.x, lower.y, b))
		if gap > 0.0 and profile.size() == 4:
			quad(surface, ring_point(profile[0].x, profile[0].y, a), ring_point(profile[1].x, profile[1].y, a),
				ring_point(profile[2].x, profile[2].y, a), ring_point(profile[3].x, profile[3].y, a))
			quad(surface, ring_point(profile[3].x, profile[3].y, b), ring_point(profile[2].x, profile[2].y, b),
				ring_point(profile[1].x, profile[1].y, b), ring_point(profile[0].x, profile[0].y, b))
	if rear_tiles:
		# Cistern rear is what the chase camera sees; keep these inlaid just
		# above its curved face, sharing the same bounded color cycle.
		for i in range(5):
			var left := -0.293 + i * 0.12
			var right := left + 0.106
			var left_z := 0.322 + sqrt(0.337 * 0.337 - left * left) * 0.48
			var right_z := 0.322 + sqrt(0.337 * 0.337 - right * right) * 0.48
			quad(surface, Vector3(left, 0.261, left_z), Vector3(right, 0.261, right_z),
				Vector3(right, 0.322, right_z), Vector3(left, 0.322, left_z))
	surface.generate_normals()
	return surface.commit()

static func badges() -> ArrayMesh:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	surface.set_smooth_group(-1)
	for i in range(8):
		var theta := TAU * i / 8.0
		var collar := 0.034
		var center := ring_point(0.389, -0.080, theta)
		var a := ring_point(0.414, -0.093, theta - collar)
		var b := ring_point(0.414, -0.093, theta + collar)
		var c := ring_point(0.415, -0.058, theta + collar)
		var d := ring_point(0.415, -0.058, theta - collar)
		quad(surface, a, b, c, d)
		for v in [a, center, b, b, center, c, c, center, d, d, center, a]:
			surface.add_vertex(v)
	surface.generate_normals()
	return surface.commit()

static func apply(seat: Node3D, key: String) -> void:
	var previous := seat.get_node_or_null(DETAILS)
	if previous != null:
		seat.remove_child(previous)
		previous.queue_free()
	if key not in ["Porcelain Pop", "Marble Throne", "UFO Loo", "Disco Bowl"]: return

	var details := Node3D.new()
	details.name = DETAILS
	seat.add_child(details)
	match key:
		"Porcelain Pop":
			var glaze := ceramic(Color("#edb9a9"))
			var lid := ceramic(Color("#f4dab9"))
			finish_body(seat, glaze, lid)
			dress(details, "CoralRim", band([Vector2(0.374, 0.106), Vector2(0.397, 0.107),
				Vector2(0.396, 0.145), Vector2(0.376, 0.146)]), ceramic(Color("#c45d58")))
			dress(details, "CreamPedestal", band([Vector2(0.282, -0.332), Vector2(0.300, -0.331),
				Vector2(0.308, -0.278), Vector2(0.294, -0.278)]), lid)
		"Marble Throne":
			var stone := special("marble", MARBLE_CODE)
			finish_body(seat, stone, stone)
			var champagne := ceramic(Color("#c4a46e"))
			dress(details, "BrassRim", band([Vector2(0.381, 0.126), Vector2(0.395, 0.126),
				Vector2(0.396, 0.144), Vector2(0.382, 0.145)]), champagne)
			dress(details, "BrassBase", band([Vector2(0.285, -0.331), Vector2(0.299, -0.331),
				Vector2(0.303, -0.311), Vector2(0.294, -0.311)]), champagne)
		"UFO Loo":
			finish_body(seat, ceramic(Color("#829fa5")), ceramic(Color("#afc7c5")))
			dress(details, "SaucerHousing", band([Vector2(0.267, -0.12), Vector2(0.408, -0.088),
				Vector2(0.414, -0.062), Vector2(0.327, -0.018)]), ceramic(Color("#425965")))
			dress(details, "OrbitLights", badges(), special("ufo", UFO_CODE))
			dress(details, "OrbitalCopperRim", band([Vector2(0.376, 0.086), Vector2(0.387, 0.088),
				Vector2(0.391, 0.112), Vector2(0.380, 0.113)]), ceramic(Color("#91c3bb")))
		"Disco Bowl":
			finish_body(seat, ceramic(Color("#454050")), ceramic(Color("#695a70")))
			dress(details, "FacetBand", band([Vector2(0.346, 0.036), Vector2(0.365, 0.033),
				Vector2(0.399, 0.123), Vector2(0.382, 0.124)], 0.055, SECTORS, true), special("disco", DISCO_CODE))
			dress(details, "MatteNickelRim", band([Vector2(0.384, 0.136), Vector2(0.395, 0.136),
				Vector2(0.397, 0.153), Vector2(0.384, 0.152)]), ceramic(Color("#c5b6ba")))
