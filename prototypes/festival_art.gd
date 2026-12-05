extends RefCounted
## Setting only. Gameplay rigs own their collision and aim targets.
const INK := Color("#33424c")
const TENT := Color("#ddd0b0")
const CREAM := Color("#fff0cc")
const CORAL := Color("#ef6d62")
const MINT := Color("#63c9b1")
const LIME := Color("#eac954")
const PATH := Color("#9e9674")
const STALLS := [MINT, Color("#dd73a1"), Color("#6e91ca"), Color("#e9ae60")]

static func decorate(game: Node3D, spec: Dictionary) -> void:
	var display_root := Node3D.new()
	display_root.name = "Porta-Potty Festival scenery"
	game.add_child(display_root)
	var ground: float = spec.get("floor_y", -17.0)
	var goal: Vector3 = spec.get("goal", Vector3(8, 4, -180))
	var catches: Array = spec.get("reach_targets", [])
	var depth := absf(goal.z)
	# Hard-worn paths curve away from the ride, no straight ground-level lane markers.
	var path_points := PackedVector3Array()
	for i in range(10):
		var q := i / 9.0
		path_points.append(Vector3(sin(q * TAU * 1.2) * 5 + 2, ground + 0.028, lerpf(8.0, goal.z - 18, q)))
	_ground_ribbon(display_root, path_points)
	for row in range(2):
		for side: float in [-1.0, 1.0]:
			var flank := side * (31.5 + row * 8.0)
			for i in range(4):
				var z := lerpf(-13, goal.z + 24, i / 3.0) - row * 7.8 + side * 4.0
				_portaloo(game, display_root, Vector3(flank, ground, z), STALLS[(i + row + (1 if side > 0 else 0)) % STALLS.size()], -side)
	for side: float in [-1.0, 1.0]:
		for i in range(3):
			var z := -32.0 - float(i) * depth * 0.27 + side * 7.0
			_pavilion(game, display_root, Vector3(side * (35.0 + i * 1.6), ground, z), 5.2 + float(i) * 0.65, STALLS[(i + (2 if side > 0 else 0)) % STALLS.size()])
		for i in range(3):
			var z := -10.0 - float(i) * depth * 0.41 + side * 5.0
			_bunting(game, display_root, Vector3(side * 29.5, ground, z), Vector3(side * 29.5, ground, z - 19.0))
	for i in range(catches.size()):
		var record: Array = catches[i]
		var at: Vector3 = record[1]
		var size: Vector3 = record[2]
		var next_x: float = goal.x if i == catches.size() - 1 else catches[i+1][1].x
		_rig(game, display_root, at, size, ground, next_x, i % 2)
	var barriers: Array = spec.get("fixtures", [])
	for i in range(barriers.size()):
		_chicane_wall(game, display_root, barriers[i][0], barriers[i][1], i)
	_field_edge(game, display_root, goal.z, ground)
	_show_stage(game, display_root, goal, ground)
	# A small welcome sign lives outside the real launch stall and its line of sight.
	_box(game, display_root, Vector3(-8.0, 2.6, 3.0), Vector3(8.4, 3.7, 0.42), INK)
	_box(game, display_root, Vector3(-8.0, 4.5, 3.0), Vector3(8.4, 0.16, 0.58), CORAL)
	_label(display_root, Vector3(-8.0, 3.2, 3.24), "FLUSH FEST", 0.023, CREAM)
	_label(display_root, Vector3(-8.0, 2.13, 3.24), "MAIN STAGE  /  PORTALOOS", 0.010, LIME)
	_batch_trim(display_root)

static func _box(game: Node3D, parent: Node3D, at: Vector3, size: Vector3, colour: Color) -> Node3D:
	var node: MeshInstance3D = game.box(at, size, colour, "", parent)
	node.set_meta("solid_fixture", true)
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return node

# Group baked, decorative boxes by material and local stretch of the course,
# so ornament does not add hundreds of mobile draw calls.
static func _batch_trim(parent: Node3D) -> void:
	var groups := {}
	var basis_to_root := parent.global_transform.affine_inverse()
	for node in parent.find_children("*", "MeshInstance3D", true, false):
		var art := node as MeshInstance3D
		if not art.mesh is BoxMesh: continue
		var cube := art.mesh as BoxMesh
		var relative := basis_to_root * art.global_transform
		relative.basis = relative.basis * Basis.from_scale(cube.size)
		var bucket := "%d/%d" % [art.material_override.get_instance_id(), floori(relative.origin.z / 70.0)]
		if not groups.has(bucket):
			groups[bucket] = {"material": art.material_override, "transforms": []}
		groups[bucket]["transforms"].append(relative)
		art.get_parent().remove_child(art)
		art.queue_free()
	var unit := BoxMesh.new()
	unit.size = Vector3.ONE
	for entry: Dictionary in groups.values():
		var pile := MultiMesh.new()
		pile.transform_format = MultiMesh.TRANSFORM_3D
		pile.mesh = unit
		var transforms: Array = entry["transforms"]
		pile.instance_count = transforms.size()
		for i in range(transforms.size()):
			pile.set_instance_transform(i, transforms[i])
		var trims := MultiMeshInstance3D.new()
		trims.multimesh = pile
		trims.material_override = entry["material"]
		trims.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		parent.add_child(trims)

static func _beam(game: Node3D, parent: Node3D, a: Vector3, b: Vector3, width: float, colour: Color) -> void:
	if a.distance_squared_to(b) < 0.002: return
	var rail := _box(game, parent, (a+b)*0.5, Vector3(width, a.distance_to(b), width), colour)
	rail.basis = Basis(Quaternion(Vector3.UP, (b-a).normalized()))

static func _label(parent: Node3D, at: Vector3, words: String, pixels: float, tint: Color) -> void:
	var sign := Label3D.new()
	sign.position = at
	sign.text = words
	sign.font_size = 72
	sign.pixel_size = pixels
	sign.modulate = tint
	sign.outline_size = 7
	sign.outline_modulate = INK
	parent.add_child(sign)

static func _surface(parent: Node3D, surface: SurfaceTool, shade: Color, label: String) -> void:
	surface.generate_normals()
	var instance := MeshInstance3D.new()
	var matte := StandardMaterial3D.new()
	matte.albedo_color = shade
	matte.roughness = 1.0
	matte.cull_mode = BaseMaterial3D.CULL_DISABLED
	instance.mesh = surface.commit()
	instance.material_override = matte
	instance.name = label
	instance.set_meta("solid_fixture", true)
	instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(instance)

static func _ground_ribbon(parent: Node3D, points: PackedVector3Array) -> void:
	var path := SurfaceTool.new()
	path.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(points.size() - 1):
		var a := points[i]
		var b := points[i+1]
		var l := Vector3.RIGHT * (3.3 + sin(i * 0.9) * 0.6)
		var r := Vector3.RIGHT * (3.3 + sin((i+1) * 0.9) * 0.6)
		for vertex in [a-l, b-r, b+r, a-l, b+r, a+l]: path.add_vertex(vertex)
	_surface(parent, path, PATH, "Curving footpath")

static func _portaloo(game: Node3D, parent: Node3D, at: Vector3, tint: Color, direction: float) -> void:
	var unit := Node3D.new()
	unit.name = "Portable toilet"
	parent.add_child(unit)
	unit.position = at
	unit.rotation.y = direction * PI * 0.47
	unit.scale = Vector3.ONE * 1.35
	_box(game, unit, Vector3(0, 0.18, 0), Vector3(2.9, 0.34, 3.0), INK)
	_box(game, unit, Vector3(0, 1.83, 0), Vector3(2.68, 3.08, 2.64), tint)
	_box(game, unit, Vector3(0, 3.43, 0), Vector3(2.75, 0.34, 2.72), TENT)
	var cap := CylinderMesh.new()
	cap.radial_segments = 8
	cap.top_radius = 0.92
	cap.bottom_radius = 1.52
	cap.height = 0.48
	var crown: MeshInstance3D = game.part(unit, Vector3(0,3.76,0), cap, CREAM)
	crown.scale = Vector3(1.05, 1, 0.97)
	crown.set_meta("solid_fixture", true)
	_box(game, unit, Vector3(0, 1.79, 1.345), Vector3(1.92, 2.85, 0.11), tint.darkened(0.17))
	_box(game, unit, Vector3(0, 2.83, 1.414), Vector3(1.38, 0.36, 0.04), CREAM)
	_box(game, unit, Vector3(-0.69, 1.6, 1.417), Vector3(0.17, 0.24, 0.12), INK)
	_box(game, unit, Vector3(0.62, 1.95, 1.415), Vector3(0.21, 0.13, 0.05), LIME)
	for sign: float in [-1.0, 1.0]:
		_box(game, unit, Vector3(sign * 1.345, 2.63, 0.08), Vector3(0.038, 0.22, 1.92), tint.darkened(0.33))
		_box(game, unit, Vector3(sign * 1.345, 0.9, 0.08), Vector3(0.038, 0.105, 1.82), tint.lightened(0.18))

static func _pavilion(game: Node3D, parent: Node3D, at: Vector3, r: float, shade: Color) -> void:
	var tent_roof := CylinderMesh.new()
	tent_roof.radial_segments = 6
	tent_roof.rings = 0
	tent_roof.top_radius = r * 0.11
	tent_roof.bottom_radius = r
	tent_roof.height = r * 0.49
	var roof: MeshInstance3D = game.part(parent, at + Vector3.UP*(3.6 + r*0.27), tent_roof, shade)
	roof.set_meta("solid_fixture", true)
	for i in range(6):
		var angle := TAU * i / 6.0
		var foot := at + Vector3(cos(angle)*r*0.88,0,sin(angle)*r*0.88)
		_beam(game, parent, foot, foot + Vector3.UP * 3.8, 0.19, INK)
	var top := at + Vector3.UP * (3.6 + r*0.55)
	_beam(game, parent, top, top + Vector3.UP * 2.2, 0.14, INK)
	_box(game, parent, top + Vector3(0.6, 1.7, 0), Vector3(1.18, 0.62, 0.12), CREAM)

static func _bunting(game: Node3D, parent: Node3D, a: Vector3, b: Vector3) -> void:
	var height := 7.0
	for at: Vector3 in [a,b]: _beam(game, parent, at, at + Vector3.UP * height, 0.15, INK)
	var shells := []
	for shade in [LIME, CORAL, TENT]:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		shells.append(st)
	var last := a + Vector3.UP * height
	for i in range(1, 9):
		var ratio := i / 8.0
		var next := a.lerp(b, ratio) + Vector3.UP*(height - sin(ratio * PI)*1.4)
		_beam(game, parent, last, next, 0.04, TENT)
		var center := last.lerp(next, 0.46)
		var left := center - (next-last)*0.32
		var right := center + (next-last)*0.32
		var cloth: SurfaceTool = shells[i % 3]
		for corner in [left, right, center + Vector3(0.22,-0.9,0.12)]: cloth.add_vertex(corner)
		last = next
	for i in range(3): _surface(parent, shells[i], [LIME,CORAL,TENT][i], "Festival pennants")

static func _rig(game: Node3D, parent: Node3D, at: Vector3, size: Vector3, ground: float, next_x: float, band: int) -> void:
	var tint := MINT if band == 0 else CORAL
	var side := -1.0 if at.x < 0.0 else 1.0
	var top := at.y + size.y * 0.5
	var edge := at.x + side * (size.x * 0.5 - 0.15)
	var pole := side * 26.0
	var z := at.z
	# Bracing stays on and above the real catch, and outside the flight lane.
	for dz: float in [-1.65,1.65]:
		var foot := Vector3(pole,ground,z+dz)
		var head := Vector3(pole,top+1.28,z+dz)
		_beam(game, parent, foot, head, 0.28, INK)
		_beam(game, parent, head, Vector3(edge,top+1.28,z+dz), 0.26, INK)
	for n in range(4):
		var lo := lerpf(edge,pole,n/4.0)
		var hi := lerpf(edge,pole,(n+1)/4.0)
		_beam(game, parent, Vector3(lo,top+0.1,z-1.65), Vector3(hi,top+1.28,z-1.65), 0.16, INK)
		_beam(game, parent, Vector3(lo,top+0.1,z+1.65), Vector3(hi,top+1.28,z+1.65), 0.16, INK)
	# Banded face hugs the aimable part; nothing false underneath.
	var face := at + Vector3(0,0,size.z*0.5+0.015)
	_box(game,parent,face,Vector3(size.x*0.94,minf(0.44,size.y*0.74),0.04),tint)
	var turn := signf(next_x-at.x)
	if not is_zero_approx(turn):
		for i in range(3):
			var mark := face + Vector3((i-1)*size.x*0.17,0,0.036)
			for v: float in [-1.0,1.0]:
				_beam(game,parent,mark+Vector3(-turn*0.19,0.13*v,0),mark+Vector3(turn*0.06,0,0),0.074,CREAM)

static func _chicane_wall(game: Node3D, parent: Node3D, at: Vector3, size: Vector3, i: int) -> void:
	# Graphics stay on the solid wall. The arrow points through its open edge.
	var shade: Color = [CORAL, MINT, Color("#ae8abe")][i % 3]
	var opening := -signf(at.x)
	var z := at.z + size.z * 0.5 + 0.023
	var top := at.y + size.y * 0.5
	var high := top - 6.4
	var x := at.x + opening * 3.8
	_box(game,parent,Vector3(at.x,at.y,z),Vector3(size.x-0.18,size.y-0.14,0.055),INK)
	_box(game,parent,Vector3(at.x,top-0.44,z+0.04),Vector3(size.x-0.25,0.56,0.09),shade)
	_box(game,parent,Vector3(at.x,high-0.57,z+0.04),Vector3(size.x-0.4,0.16,0.10),shade)
	for j in range(5):
		var post := at.x + (j - 2.0) * (size.x - 2.0) / 4.0
		_box(game,parent,Vector3(post,at.y,z+0.045),Vector3(0.17,size.y-1.5,0.12),INK.lightened(0.17))
	var edge := at.x + opening*(size.x * 0.5 - 0.38)
	_box(game,parent,Vector3(edge,at.y,z+0.12),Vector3(0.56,size.y-0.38,0.16),LIME)
	_box(game,parent,Vector3(x,high+1.8,z+0.10),Vector3(19.6,3.5,0.10),INK.darkened(0.30))
	var banner: String = ["LOUD STAGE", "PUMP ROOM", "MAIN STAGE"][i % 3]
	_label(parent,Vector3(x,high+1.85,z+0.165),banner,0.035,CREAM)
	for j in range(3):
		var head := Vector3(edge - opening*(1.3 + j*1.05),high-2.4,z+0.16)
		for sign: float in [-1.0,1.0]:
			_beam(game,parent,head-Vector3(opening*0.7,sign*0.58,0),head,0.20,LIME)
	# Big printed waveform reads as a stage scrim even at the far end of the route.
	for j in range(13):
		var h := 0.55 + absf(sin(j * 1.27 + i))*3.9
		var px := at.x + (j-6) * 1.52 - opening*1.3
		_box(game,parent,Vector3(px,high-6.3,z+0.065),Vector3(0.44,h,0.09),shade.darkened(0.06))

static func _field_edge(game: Node3D, parent: Node3D, goal_z: float, ground: float) -> void:
	for side: float in [-1.0,1.0]:
		for i in range(9):
			var z := lerpf(6.0, goal_z - 26.0, i/8.0)
			var base := Vector3(side * (58.0 + 7.0 * sin(i*1.9)), ground - 0.2, z)
			var hill := SphereMesh.new()
			hill.radial_segments = 10
			hill.rings = 5
			hill.radius = 1.0
			hill.height = 2.0
			var shade: Color = [Color("#586e58"),Color("#596d56"),Color("#687c62")][i%3]
			var mound: MeshInstance3D = game.part(parent,base,hill,shade)
			var matte := StandardMaterial3D.new()
			matte.albedo_color = shade
			matte.roughness = 1.0
			matte.metallic_specular = 0.0
			mound.material_override = matte
			mound.scale = Vector3(11.0 + float(i%3)*3, 4.0+float(i%4)*1.3,17.3)
			mound.set_meta("solid_fixture",true)
			mound.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

static func _show_stage(game: Node3D, parent: Node3D, goal: Vector3, ground: float) -> void:
	# The actual collectible stays in front of the marquee, never inside props.
	var z := goal.z - 9.3
	var y := goal.y + 6.2
	var x := goal.x
	_box(game,parent,Vector3(x,ground+0.6,z+1.0),Vector3(30,1.2,19),INK)
	_box(game,parent,Vector3(x,y,z-0.6),Vector3(25,5.7,0.56),INK)
	_box(game,parent,Vector3(x,y+2.83,z-0.6),Vector3(25,0.24,0.72),CORAL)
	_box(game,parent,Vector3(x,y-2.83,z-0.6),Vector3(25,0.22,0.72),MINT)
	_label(parent,Vector3(x,y+0.57,z-0.28),"THE FINAL FLUSH",0.046,CREAM)
	_label(parent,Vector3(x,y-1.22,z-0.28),"FLUSH FEST  /  MAIN STAGE",0.017,LIME)
	for side: float in [-1.0,1.0]:
		var flank := x + side*12.1
		var reach_up := y+3.65
		_beam(game,parent,Vector3(flank,ground,z),Vector3(flank,reach_up,z),0.40,INK)
		_beam(game,parent,Vector3(flank+side*1.57,ground,z),Vector3(flank+side*1.57,reach_up,z),0.40,INK)
		for i in range(4):
			var low := lerpf(ground, reach_up, i / 4.0)
			var high := lerpf(ground, reach_up, (i+1) / 4.0)
			_beam(game,parent,Vector3(flank,low,z),Vector3(flank+side*1.57,high,z),0.17,INK)
		_box(game,parent,Vector3(flank,y-4.9,z),Vector3(2.4,3.2,0.8),INK)
		for i in range(2):
			var speaker := CylinderMesh.new()
			speaker.radial_segments = 8
			speaker.top_radius = 0.57 if i == 0 else 0.31
			speaker.bottom_radius = speaker.top_radius
			speaker.height = 0.20
			var driver: MeshInstance3D = game.part(parent,Vector3(flank,y-5.3+float(i),z+0.44),speaker,INK.lightened(0.34))
			driver.rotation.x = PI*0.5
			driver.set_meta("solid_fixture",true)
	# Skirting sits below the true pad, grounded by a stage riser.
	var platform_y := goal.y - 4.8
	_box(game,parent,Vector3(x,platform_y-0.86,goal.z),Vector3(11.9,1.3,11.9),INK)
	_box(game,parent,Vector3(x,platform_y-0.7,goal.z+5.96),Vector3(11.8,0.15,0.08),CORAL)
	for side: float in [-1.0,1.0]:
		_beam(game,parent,Vector3(x+side*5.2,ground,goal.z+4.9),Vector3(x+side*5.2,platform_y-0.45,goal.z+4.9),0.46,INK)
		_beam(game,parent,Vector3(x+side*5.2,ground,goal.z-5),Vector3(x+side*5.2,platform_y-0.45,goal.z-5),0.46,INK)
		_beam(game,parent,Vector3(x+side*5.2,ground+0.5,goal.z-4.8),Vector3(x+side*5.2,platform_y-1.0,goal.z+4.8),0.21,INK)
	for i in range(13):
		var tint := MINT if i % 2 == 0 else LIME
		_box(game,parent,Vector3(x+(i-6)*1.75,y+3.05,z-0.42),Vector3(0.26,0.24,0.29),tint)
