extends RefCounted
## Rider-only dress-up. Attachments live beneath the original bones, so the
## game can keep using its existing pose, crash copies and collision shapes.

const DETAIL := "RiderCosmeticDetails"
const SKINS := ["Road Cone", "Frostbite", "Afterburn", "Glitch"]
const BONES := ["body", "head", "arm-1", "hand-1", "thigh-1", "boot-1",
	"arm1", "hand1", "thigh1", "boot1"]
const ACCENT_SHADER := """
shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
uniform vec4 colour_a : source_color;
uniform vec4 colour_b : source_color;
uniform float frequency = 1.0;
uniform float phase = 0.0;
uniform float emission_strength = 0.21;
void fragment() {
	float pulse = 0.5 + 0.5 * sin(TIME * frequency + phase);
	vec3 ink = mix(colour_a.rgb, colour_b.rgb, smoothstep(0.12, 0.88, pulse));
	ALBEDO = ink;
	ROUGHNESS = 0.68;
	EMISSION = ink * emission_strength * mix(0.62, 1.0, pulse);
}
"""

static func apply(rig: Node3D, key: String, color: Color) -> void:
	# make_passenger generates no other direct children with collision_size.
	# The ordered fallback also supports the unmodified preview/game builders.
	var found: Array[Node3D] = []
	for child in rig.get_children():
		if child is Node3D and child.has_meta("collision_size"):
			found.append(child)
	if found.size() != BONES.size(): return
	var by_name := {}
	for i in range(found.size()):
		var bone: Node3D = found[i]
		by_name[BONES[i]] = bone
		var old := bone.get_node_or_null(DETAIL)
		if old:
			bone.remove_child(old)
			old.queue_free()
		var body_surface_count := 2 if BONES[i].begins_with("boot") else 1
		for j in range(mini(body_surface_count, bone.get_child_count())):
			var surface := bone.get_child(j) as MeshInstance3D
			if not surface: continue
			if not surface.has_meta("rider_cosmetic_base"):
				surface.set_meta("rider_cosmetic_base", surface.material_override)
			surface.material_override = surface.get_meta("rider_cosmetic_base") as Material
	if key not in SKINS: return

	# New materials per rig and per application. Never tint an inherited
	# material in place: shop rigs, gameplay rigs and existing skins keep theirs.
	var main: StandardMaterial3D
	var contrast: StandardMaterial3D
	var trim_a: Material
	var trim_b: Material
	match key:
		"Road Cone":
			main = matte(Color("#f37a24").lerp(color, 0.10), 0.67)
			contrast = matte(Color("#382f30"))
			trim_a = matte(Color("#ffedb6"), 0.51)
			trim_b = matte(Color("#d65424"))
		"Frostbite":
			main = matte(Color("#a5deea").lerp(color, 0.10), 0.61)
			contrast = matte(Color("#394c75"))
			trim_a = matte(Color("#e6f8f4"), 0.48)
			trim_b = matte(Color("#80bbd7"))
		"Afterburn":
			main = matte(Color("#342c33").lerp(color, 0.08))
			contrast = matte(Color("#614848"))
			trim_a = pulse(Color("#f86d36"), Color("#ffd183"), 1.15, 0.0)
			trim_b = matte(Color("#c66a50"))
		"Glitch":
			main = matte(Color("#463451").lerp(color, 0.08))
			contrast = matte(Color("#665675"))
			trim_a = pulse(Color("#45e4d7"), Color("#cf65d4"), 1.75, 0.0)
			trim_b = pulse(Color("#58b7da"), Color("#f08ac9"), 1.75, PI)

	for label: String in BONES:
		var bone: Node3D = by_name[label]
		var suit := main if label in ["body", "head", "arm-1", "arm1", "thigh-1", "thigh1"] else contrast
		paint_first(bone, suit, 2 if label.begins_with("boot") else 1)

	var chest := layer(by_name["body"])
	for facing in [-1.0, 1.0]:
		match key:
			"Road Cone":
				for height in [0.245, 0.300]:
					var stripe := plate(chest, Vector3(0, height, facing * 0.153), Vector3(0.27, 0.032, 0.036), trim_a)
					stripe.rotation.z = facing * 0.12
				plate(chest, Vector3(0, 0.178, facing * 0.126), Vector3(0.17, 0.038, 0.023), trim_b)
			"Frostbite":
				badge(chest, facing, Color("#4f678e"), trim_a)
			"Afterburn":
				plate(chest, Vector3(0, 0.247, facing * 0.155), Vector3(0.22, 0.150, 0.046), contrast)
				for x in [-0.063, 0.0, 0.063]:
					plate(chest, Vector3(x, 0.262, facing * 0.183), Vector3(0.026, 0.079, 0.015), trim_a)
				plate(chest, Vector3(0, 0.194, facing * 0.178), Vector3(0.14, 0.016, 0.014), trim_b)
			"Glitch":
				for i in 3:
					var x := -0.046 + float(i) * 0.049
					var width := 0.142 if i == 1 else 0.152
					# Thicker inset keeps the wider lit bars seated in the tapered shell.
					plate(chest, Vector3(x, 0.218 + float(i) * 0.039, facing * 0.159),
						Vector3(width, 0.026, 0.068), trim_a if i != 1 else trim_b)

	var skull := layer(by_name["head"])
	for side in [-1, 1]:
		var s := float(side)
		var arm := layer(by_name["arm" + str(side)])
		var boot := layer(by_name["boot" + str(side)])
		match key:
			"Road Cone":
				cuff(arm, 0.005, 0.106, 0.032, trim_a)
				cuff(arm, 0.066, 0.103, 0.024, contrast)
				cuff(boot, -0.082, 0.072, 0.039, trim_a)
				cuff(boot, 0.055, 0.09, 0.030, trim_b)
				# Crown band sits above and behind the whites, not across the eyes.
				plate(skull, Vector3(s * 0.105, 0.102, 0.02), Vector3(0.053, 0.052, 0.114), contrast)
			"Frostbite":
				cuff(arm, -0.025, 0.106, 0.044, trim_b)
				cuff(boot, -0.032, 0.083, 0.058, trim_a)
				plate(skull, Vector3(s * 0.100, 0.114, 0.065), Vector3(0.051, 0.051, 0.078), trim_a)
			"Afterburn":
				cuff(arm, -0.042, 0.105, 0.033, trim_b)
				cuff(boot, -0.068, 0.080, 0.035, trim_a)
				plate(skull, Vector3(s * 0.123, 0.090, 0.040), Vector3(0.049, 0.040, 0.082), trim_a)
			"Glitch":
				cuff(arm, 0.006, 0.109, 0.030, trim_a if side < 0 else trim_b)
				cuff(boot, -0.104, 0.071, 0.024, trim_b if side < 0 else trim_a)
				plate(skull, Vector3(s * 0.124, 0.098, 0.022), Vector3(0.042, 0.054, 0.102),
					trim_a if side < 0 else trim_b)

static func paint_first(bone: Node3D, finish: Material, count: int) -> void:
	for i in range(mini(count, bone.get_child_count())):
		var surface := bone.get_child(i) as MeshInstance3D
		if surface: surface.material_override = finish

static func layer(bone: Node3D) -> Node3D:
	var ornament := Node3D.new()
	ornament.name = DETAIL
	bone.add_child(ornament)
	return ornament

static func matte(colour: Color, roughness := 0.79) -> StandardMaterial3D:
	var finish := StandardMaterial3D.new()
	finish.albedo_color = colour
	finish.roughness = roughness
	return finish

static func pulse(a: Color, b: Color, frequency: float, phase: float) -> ShaderMaterial:
	var glow := Shader.new()
	glow.code = ACCENT_SHADER
	var finish := ShaderMaterial.new()
	finish.shader = glow
	finish.set_shader_parameter("colour_a", a)
	finish.set_shader_parameter("colour_b", b)
	finish.set_shader_parameter("frequency", frequency)
	finish.set_shader_parameter("phase", phase)
	return finish

static func badge(node: Node3D, facing: float, ink: Color, bright: Material) -> void:
	var center := Vector3(0, 0.258, facing * 0.160)
	plate(node, center, Vector3(0.18, 0.155, 0.040), matte(ink))
	for angle in [0.0, PI / 3.0, -PI / 3.0]:
		var branch := plate(node, center + Vector3(0, 0, facing * 0.025),
			Vector3(0.018, 0.124, 0.012), bright)
		branch.rotation.z = angle

static func plate(node: Node3D, at: Vector3, dimensions: Vector3, finish: Material) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = dimensions
	return piece(node, at, mesh, finish)

static func cuff(node: Node3D, height: float, radius: float, width: float, finish: Material) -> void:
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = width
	mesh.radial_segments = 9
	mesh.rings = 1
	var sleeve := piece(node, Vector3(0, height, 0), mesh, finish)
	sleeve.scale.z = 0.92

static func piece(node: Node3D, at: Vector3, geometry: PrimitiveMesh, finish: Material) -> MeshInstance3D:
	var art := MeshInstance3D.new()
	art.mesh = geometry
	art.material_override = finish
	art.position = at
	# The course auto-registers plain meshes as aim surfaces; never these.
	art.set_meta("solid_fixture", true)
	art.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.add_child(art)
	return art
