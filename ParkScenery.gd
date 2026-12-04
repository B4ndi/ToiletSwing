extends RefCounted
## Visual-only park perimeter. All dimensions stay outside the primary pool and
## away from the outbound, turn and return catch sightlines.
const SAND := Color("#b0916c")
const COPING := Color("#e8dfc4")
const GROUT := Color("#87785d")
const WATER_EDGE := Color("#4a9ca4")
const WATER_CORE := Color("#5aaeb2")
const SEAFOAM := Color("#82bbb3")
const CORAL := Color("#bf826e")
const TEAL := Color("#467a78")
const DARK_TEAL := Color("#456868")
const SUNBLEACH := Color("#d6cbaf")
const PLANTER := Color("#768f77")
const TRUNK := Color("#8f755d")
const LEAF := [Color("#537962"), Color("#63856a"), Color("#678d72")]
const DECK_Y := -14.0

var batches: Dictionary = {}

static func build(park: Node3D) -> Node3D:
	var dresser := new()
	dresser.compose()
	return dresser.install(park)

func add_piece(shape: String, at: Vector3, size: Vector3, tint: Color, yaw := 0.0, pitch := 0.0):
	var key := "%s:%s" % [shape, tint.to_html()]
	if not batches.has(key):
		batches[key] = {"shape": shape, "color": tint, "pieces": []}
	var transform := Transform3D(Basis.from_euler(Vector3(pitch, yaw, 0.0)).scaled_local(size), at)
	batches[key].pieces.append(transform)

func block(at: Vector3, size: Vector3, tint: Color, yaw := 0.0, pitch := 0.0):
	add_piece("box", at, size, tint, yaw, pitch)

func deck(x: float, z: float, width: float, length: float):
	block(Vector3(x, DECK_Y - 0.45, z), Vector3(width, 0.9, length), SAND)
	for side in [-1.0, 1.0]:
		block(Vector3(x + side * (width * 0.5 - 0.62), DECK_Y + 0.03, z), Vector3(1.24, 0.13, length), COPING)
	for i in range(1, ceili(length / 15.0)):
		var line_z := z - length * 0.5 + i * 15.0
		block(Vector3(x, DECK_Y + 0.016, line_z), Vector3(width - 2.48, 0.035, 0.1), GROUT)
	for side in [-1.0, 1.0]:
		block(Vector3(x + side * width * 0.18, DECK_Y + 0.016, z), Vector3(0.1, 0.035, length), GROUT)

func basin(x: float, z: float):
	# Shallow side splash pool, framed with coping rather than a foreground barrier.
	block(Vector3(x, DECK_Y + 0.025, z), Vector3(29, 0.08, 51), WATER_EDGE)
	block(Vector3(x, DECK_Y + 0.075, z), Vector3(24, 0.042, 46), WATER_CORE)
	for side in [-1.0, 1.0]:
		block(Vector3(x + side * 15.0, DECK_Y + 0.21, z), Vector3(1.5, 0.48, 52.5), COPING)
		block(Vector3(x, DECK_Y + 0.21, z + side * 26.0), Vector3(29, 0.48, 1.5), COPING)
	for i in range(4):
		block(Vector3(x - 9 + i * 6, DECK_Y + 0.117, z - 18 - i * 0.85), Vector3(4.3, 0.024, 0.39), SEAFOAM, 0.12)

func lounge(at: Vector3, yaw: float, cloth: Color):
	var b := Basis(Vector3.UP, yaw)
	block(at + Vector3.UP * 0.57, Vector3(2.12, 0.22, 5.2), DARK_TEAL, yaw)
	block(at + b * Vector3(0, 0.77, -0.78), Vector3(1.85, 0.26, 3.2), cloth, yaw)
	block(at + b * Vector3(0, 1.36, 1.36), Vector3(1.85, 0.23, 2), cloth, yaw, -0.55)
	for offset in [-1.48, 1.5]:
		block(at + b * Vector3(0, 0.24, offset), Vector3(1.7, 0.53, 0.3), DARK_TEAL, yaw)

func cabana(x: float, z: float, stripe: Color):
	for ox in [-4.1, 4.1]:
		for oz in [-4.7, 4.7]:
			block(Vector3(x + ox, DECK_Y + 2.5, z + oz), Vector3(0.3, 5.0, 0.3), DARK_TEAL)
	for i in range(6):
		block(Vector3(x - 4.59 + i * 1.83, DECK_Y + 5.04, z), Vector3(1.84, 0.32, 10.5), COPING if i % 2 else stripe)
	for side in [-1.0, 1.0]:
		lounge(Vector3(x + side * 2.1, DECK_Y, z), side * 0.09, stripe)

func umbrella(x: float, z: float, accent: Color, canopy_span := 13.5, seam_height := 4.18, rise := 2.15):
	var center := Vector3(x, DECK_Y, z)
	var pole_height := seam_height + rise * 0.55
	var pole_width := 0.31 * sqrt(canopy_span / 13.5)
	add_piece("trunk", center + Vector3.UP * (pole_height * 0.5), Vector3(pole_width, pole_height, pole_width), DARK_TEAL)
	var top := center + Vector3.UP * seam_height
	add_piece("canopy_even", top, Vector3(canopy_span, rise, canopy_span), COPING)
	add_piece("canopy_odd", top, Vector3(canopy_span, rise, canopy_span), accent)
	for side in [-1.0, 1.0]:
		lounge(center + Vector3(side * 2.5, 0, 0.1), side * 0.14, accent)

func kiosk(x: float, z: float, awning: Color, facing: float):
	var center := Vector3(x, DECK_Y, z)
	block(center + Vector3(0, 2.06, 0), Vector3(9.5, 4.12, 6.2), SUNBLEACH)
	block(center + Vector3(0, 4.26, 0), Vector3(10.6, 0.38, 6.9), DARK_TEAL)
	block(center + Vector3(facing * 4.78, 2.61, 0), Vector3(0.18, 1.6, 5.1), TEAL)
	block(center + Vector3(facing * 5.16, 1.84, 0), Vector3(1.4, 0.28, 5.4), COPING)
	for i in range(5):
		block(center + Vector3(facing * 5.34, 3.69, -2.56 + i * 1.27), Vector3(2.4, 0.28, 1.28), awning if i % 2 == 0 else COPING)

func bathhouse(x: float, z: float):
	# One recognisable arrival landmark, behind the pool deck and the entire turn.
	var at := Vector3(x, DECK_Y, z)
	block(at + Vector3(0, 8.8, 0), Vector3(43, 17.6, 13.5), SUNBLEACH)
	block(at + Vector3(0, 17.6, 0), Vector3(44, 2.1, 14.7), TEAL)
	block(at + Vector3(0, 15.15, 6.82), Vector3(43, 2.9, 0.22), TEAL)
	block(at + Vector3(0, 13.61, 6.97), Vector3(38, 0.38, 0.28), SEAFOAM)
	for bay in [-12.5, 0, 12.5]:
		block(at + Vector3(bay, 5.1, 6.9), Vector3(8.2, 10.3, 0.3), DARK_TEAL)
		block(at + Vector3(bay, 8.4, 7.08), Vector3(6.75, 2.7, 0.18), SEAFOAM)
	for i in range(11):
		block(at + Vector3(-19.8 + i * 3.96, 11.75, 8.37), Vector3(3.98, 0.46, 3.8), CORAL if i % 2 else COPING, 0.0, -0.16)

func rail(at: Vector3, extent: float, yaw: float):
	var basis := Basis(Vector3.UP, yaw)
	for height in [1.7, 3.1]:
		block(at + Vector3.UP * height, Vector3(0.24, 0.2, extent), DARK_TEAL, yaw)
	for i in range(ceili(extent / 15.0) + 1):
		var offset := -extent * 0.5 + minf(i * 15, extent)
		block(at + basis * Vector3(0, 1.63, offset), Vector3(0.46, 3.35, 0.46), DARK_TEAL, yaw)

func tree(x: float, z: float, index: int, scale: float):
	var foot := Vector3(x, DECK_Y, z)
	add_piece("trunk", foot + Vector3.UP * (4.05 * scale), Vector3(1.05, 8.1, 1.05) * scale, TRUNK, index * 0.7)
	add_piece("leaf", foot + Vector3.UP * (9.6 * scale), Vector3(7.7, 8.4, 7.1) * scale, LEAF[index % LEAF.size()], index * 0.43)
	add_piece("leaf", foot + Vector3(2.25, 8.35, 1.55) * scale, Vector3(4.8, 4.5, 4.3) * scale, LEAF[(index + 1) % LEAF.size()], index * 0.31)

func compose():
	# A low perimeter apron connects the existing pool-deck sections and seats
	# the tree line. Y stays under the original coping; nothing enters the pool.
	for x in [-109.5, 349.5]:
		block(Vector3(x, DECK_Y - 0.69, -151), Vector3(77, 0.70, 452), PLANTER)
	for z in [-385.5, 91.0]:
		block(Vector3(120, DECK_Y - 0.69, z), Vector3(537, 0.70, 51), PLANTER)
	# Crisp, continuous coping surrounds the original turquoise basin.
	for x in [-71.25, 311.25]:
		block(Vector3(x, -14.78, -140), Vector3(2.5, 0.42, 425), COPING)
	for z in [-351.25, 71.25]:
		block(Vector3(120, -14.78, z), Vector3(380, 0.42, 2.5), COPING)
	for x in [-94.0, 334.0]:
		deck(x, -140, 44, 430)
		var outward := -1.0 if x < 0.0 else 1.0
		rail(Vector3(x + 21.0 * outward, DECK_Y, -140), 420, 0.0)
		for i in range(10):
			var depth := -335.0 + i * 42.0 + sin(i * 2.3) * 5.5
			tree(x + outward * (28.8 + 3.7 * (i % 3)), depth, i + int(x > 0), 1.06 + 0.15 * (i % 4))
	basin(-94, -89)
	basin(334, -187)
	umbrella(-91, -51, CORAL)
	cabana(-97, -132, CORAL)
	cabana(-91, -248, SEAFOAM)
	umbrella(332, -226, CORAL)
	# A large shelter is visible past the turn from both lanes, far behind all catches.
	umbrella(332, -304, CORAL, 30.0, 11.0, 4.6)
	cabana(331, -142, CORAL)
	cabana(336, 1, SEAFOAM)
	kiosk(-96, 1, CORAL, 1.0)
	kiosk(335, -92, SEAFOAM, -1.0)
	# The deck outside the turnaround makes the bend look out onto a wider park.
	deck(120, -381, 350, 37)
	rail(Vector3(120, DECK_Y, -396), 344, PI / 2.0)
	for i in range(11):
		tree(-55 + i * 34.5, -406.0 - (i % 3) * 4.1, i + 2, 1.01 + 0.16 * (i % 4))
	bathhouse(-30, -383)
	umbrella(18, -379, SEAFOAM)
	cabana(188, -382, CORAL)
	kiosk(100, -384, CORAL, 1.0)
	# A small end plaza, clear of the start and finish pads (both are near z=0).
	deck(120, 83, 260, 21)
	rail(Vector3(120, DECK_Y, 92), 250, PI / 2.0)
	for i in range(8):
		tree(-10 + i * 37.0, 103, i, 0.85 + 0.15 * (i % 4))
	kiosk(114, 83, SEAFOAM, 1.0)

func canopy_mesh(odd: bool) -> ArrayMesh:
	var triangles := SurfaceTool.new()
	triangles.begin(Mesh.PRIMITIVE_TRIANGLES)
	var apex := Vector3(0, 1, 0)
	for i in range(10):
		if (i % 2 == 1) != odd: continue
		var a := TAU * float(i) / 10.0
		var b := TAU * float(i + 1) / 10.0
		var left := Vector3(sin(a), 0, cos(a)) * 0.5
		var right := Vector3(sin(b), 0, cos(b)) * 0.5
		triangles.add_vertex(left)
		triangles.add_vertex(apex)
		triangles.add_vertex(right)
	triangles.generate_normals()
	return triangles.commit()

func shape_mesh(kind: String) -> Mesh:
	if kind.begins_with("canopy_"): return canopy_mesh(kind == "canopy_odd")
	if kind == "trunk":
		var trunk := CylinderMesh.new()
		trunk.radial_segments = 5
		trunk.rings = 0
		trunk.top_radius = 0.38
		trunk.bottom_radius = 0.55
		trunk.height = 1.0
		return trunk
	if kind == "leaf":
		var leaf := SphereMesh.new()
		leaf.radial_segments = 6
		leaf.rings = 3
		leaf.radius = 0.5
		leaf.height = 1.0
		return leaf
	return BoxMesh.new()

func install(park: Node3D) -> Node3D:
	var layer := Node3D.new()
	layer.name = "ParkScenery"
	park.add_child(layer)
	for key in batches:
		var batch: Dictionary = batches[key]
		var mesh := shape_mesh(batch.shape)
		var paint := StandardMaterial3D.new()
		paint.albedo_color = batch.color
		paint.roughness = 0.9
		paint.metallic_specular = 0.08
		if batch.color in [SAND, GROUT]: paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		if mesh is PrimitiveMesh:
			mesh.material = paint
		else:
			paint.cull_mode = BaseMaterial3D.CULL_DISABLED
			mesh.surface_set_material(0, paint)
		var meshes := MultiMesh.new()
		meshes.transform_format = MultiMesh.TRANSFORM_3D
		meshes.mesh = mesh
		meshes.instance_count = batch.pieces.size()
		for i in range(meshes.instance_count):
			meshes.set_instance_transform(i, batch.pieces[i])
		var dressing := MultiMeshInstance3D.new()
		dressing.set_meta("solid_fixture", true) # Art is neither physical nor eligible to catch.
		dressing.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		dressing.multimesh = meshes
		layer.add_child(dressing)
	return layer
