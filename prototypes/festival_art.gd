extends RefCounted
const VENUE_LAYER := 1 << 13 # independent rider shell, not a new aim surface
const ScenicBatch := preload("res://prototypes/CourseScenicBatch.gd")
## Setting only. Gameplay rigs own their collision and aim targets.
const INK := Color("#33424c")
const TENT := Color("#ddd0b0")
const CREAM := Color("#fff0cc")
const CORAL := Color("#ef6d62")
const MINT := Color("#63c9b1")
const LIME := Color("#eac954")
const PATH := Color("#9e9674")
const STALLS := [MINT, Color("#dd73a1"), Color("#6e91ca"), Color("#e9ae60")]

const Curves := preload("res://RoundedCourseMesh.gd")
const TURF := Color("#99a572")
const LAWN := Color("#7f946a")
const HEDGE := Color("#536e5b")
const SUN := Color("#edbc56")
const WHEEL_RED := Color("#bb5754")

static func decorate(game: Node3D, spec: Dictionary) -> void:
	game.player.collision_mask |= VENUE_LAYER
	var world := Node3D.new()
	world.name = "Flush Fest river meadow"
	game.add_child(world)
	var g := float(spec.get("floor_y", -17.0))
	var goal: Vector3 = spec.goal
	var catches: Array = spec.reach_targets
	var spine := PackedVector3Array()
	for pt: Vector3 in spec.route_points: spine.append(Vector3(pt.x, g, pt.z))
	var path := Curves.sample_line(spine, 5)
	_valley(world, path)
	_festival_grounds(world, path)
	# Attractions stand inside the broad turns, so their silhouettes persist through
	# the approach and drift across the windshield as the rider goes around them.
	var midway := _loc(path, 0.31, 30.5)
	# The moving gameplay wheel is the attraction, not an overlay on a second
	# static wheel.  Decorative car geometry lives on its actual moving frames.
	if not _moving_wheel(game, world, spec, g):
		_wheel(game, world, midway)
	var sound := _loc(path, 0.66, -30.0)
	_sound_tent(game, world, sound)
	for i in range(5):
		var p := _loc(path, 0.03 + i*0.022, -21.0 - cos(i*0.7)*2.1)
		_portaloo(game, world, p, STALLS[i % STALLS.size()], 0.86)
	for i in range(5):
		var p := _loc(path, 0.45 + i*0.014, 23.5 + sin(i*0.61)*1.7)
		_portaloo(game, world, p, STALLS[(i+2) % STALLS.size()], -1.08)
	for group in [[0.14, 32.0], [0.47, -34.0], [0.85, -32.0]]:
		for j in 3:
			var p := _loc(path, float(group[0]) + j*0.023, float(group[1])+cos(j*2.2)*4.2)
			_pavilion(game, world, p, 4.5 + j*0.45, STALLS[(j+1) % STALLS.size()])
	# Pennants stay beside the real lane: an invitation around a bend, not
	# a ring to fly through or a decorative surface that resembles a catch.
	for span in [[0.04,0.12,18.0], [0.22,0.30,-18.5], [0.49,0.56,-19.0], [0.70,0.77,20.0], [0.87,0.94,18.0]]:
		var a := _loc(path, float(span[0]), float(span[2]))
		var b := _loc(path, float(span[1]), float(span[2]))
		_bunting(game, world, a, b)
	for i in catches.size():
		var rec: Array = catches[i]
		var stations := spine.size()-1
		var ahead: Vector3 = goal if i == catches.size()-1 else catches[i+1][1]
		# Alternate banks by venue, not randomly from post to post.
		var bank := -1.0 if i <= 2 or (i >= 8 and i <= 12) else 1.0
		var lateral := _side(path, float(i+1)/stations)
		_rig(game, world, rec[1], rec[2], g, ahead.x, i % 2, lateral*bank)
	var barriers: Array = spec.fixtures
	var openings: Array = spec.get("gate_openings", [])
	for i in barriers.size():
		_chicane_wall(game, world, barriers[i][0], barriers[i][1], i, float(openings[i]))
	_tree_groves(game, world, path)
	_show_stage(game, world, goal, g)
	_stage_shell(world, goal, g)
	for x: float in [-10.85,-5.15]:
		_box(game,world,Vector3(x,0.42,2.94),Vector3(0.32,0.96,0.38),INK)
	_box(game, world, Vector3(-8.0, 2.6, 3.0), Vector3(8.4, 3.7, 0.42), INK,true)
	_box(game, world, Vector3(-8.0, 4.5, 3.0), Vector3(8.4, 0.16, 0.58), CORAL)
	_label(world, Vector3(-8.0, 3.2, 3.24), "FLUSH FEST", 0.023, CREAM)
	_label(world, Vector3(-8.0, 2.13, 3.24), "RIVERSIDE  /  BOX OFFICE", 0.010, SUN)
	_batch_trim(world)

static func _point(path: PackedVector3Array, t: float) -> Vector3:
	var idx := clampf(t, 0, 1) * (path.size()-1)
	var i := mini(floori(idx), path.size()-2)
	return path[i].lerp(path[i+1], idx-i)

static func _side(path: PackedVector3Array, t: float) -> Vector3:
	var forward := _point(path, t + 0.008) - _point(path, t - 0.008)
	return forward.cross(Vector3.UP).normalized()

static func _loc(path: PackedVector3Array, t: float, offset: float) -> Vector3:
	return _point(path, t) + _side(path,t)*offset

static func _box(game: Node3D, parent: Node3D, at: Vector3, size: Vector3, colour: Color, structural := false) -> Node3D:
	var node: MeshInstance3D = game.box(at, size, colour, "", parent)
	node.set_meta("solid_fixture", true)
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if structural:
		# Keep grouped physics when _batch_trim replaces these static render boxes.
		var compound := parent.get_node_or_null("FestivalPhysicalProps") as StaticBody3D
		if not compound:
			compound = StaticBody3D.new()
			compound.name = "FestivalPhysicalProps"
			compound.collision_layer = VENUE_LAYER
			compound.collision_mask = 0
			compound.add_to_group("break_floor")
			parent.add_child(compound)
		var slot := CollisionShape3D.new()
		var shape := BoxShape3D.new()
		shape.size = size
		slot.shape = shape
		compound.add_child(slot)
		slot.position = at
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

static func _surface(parent: Node3D, surface: SurfaceTool, shade: Color, label: String, flat := false) -> void:
	surface.generate_normals()
	var instance := MeshInstance3D.new()
	var matte := StandardMaterial3D.new()
	matte.albedo_color = shade
	matte.metallic_specular = 0.0
	matte.roughness = 1.0
	matte.cull_mode = BaseMaterial3D.CULL_DISABLED
	if flat:
		matte.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	instance.mesh = surface.commit()
	instance.material_override = matte
	instance.name = label
	instance.set_meta("solid_fixture", true)
	instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(instance)
	if label in ["Striped concert shell","Concert shell folds","Concert back curtain","Coral tent canvas","Cream tent canvas","Festival stage sails"]:
		mesh_contact(instance)

static func mesh_contact(instance: MeshInstance3D):
	var solid := StaticBody3D.new()
	solid.collision_layer = VENUE_LAYER
	solid.collision_mask = 0
	solid.add_to_group("break_floor")
	instance.add_child(solid)
	var faces := instance.mesh.create_trimesh_shape()
	faces.backface_collision = true
	var slot := CollisionShape3D.new()
	slot.shape = faces
	solid.add_child(slot)

# Strips have authored varying width rather than an extruded rectangle. The two
# round, capped ends read as meadow clearings; the stream follows its west bank.
static func _strip(parent: Node3D, left: PackedVector3Array, right: PackedVector3Array, tint: Color, title: String) -> void:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in left.size()-1:
		for vertex: Vector3 in [left[i],left[i+1],right[i+1],left[i],right[i+1],right[i]]:
			surface.add_vertex(vertex)
	_surface(parent, surface, tint, title, true)

static func _festival_grounds(parent: Node3D, path: PackedVector3Array) -> void:
	var centre := PackedVector3Array()
	var first := path[0]
	var last := path[-1]
	for i in range(9,0,-1): centre.append(first + Vector3.BACK * (i * 5.0))
	centre.append_array(path)
	for i in range(1,10): centre.append(last + Vector3.FORWARD * (i * 5.0))
	var west := PackedVector3Array()
	var east := PackedVector3Array()
	var water_l := PackedVector3Array()
	var water_r := PackedVector3Array()
	var far_bank := PackedVector3Array()
	for i in centre.size():
		var u := float(i)/float(centre.size()-1)
		var p := centre[i]
		var cap := clampf(float(mini(i, centre.size()-1-i))/9.0,0,1)
		var round_end := maxf(0.04, sqrt(1.0 - (1.0-cap)*(1.0-cap)))
		var left_w := (59.0 + sin(u * TAU * 1.7)*11.0 + sin(u * TAU * 3.3)*5.0)*round_end
		var right_w := (59.0 + cos(u * TAU * 1.4)*8.0 + sin(u * TAU * 2.7)*7.0)*round_end
		var left := p - Vector3.RIGHT * left_w
		var right := p + Vector3.RIGHT * right_w
		west.append(left)
		east.append(right)
		water_r.append(left - Vector3(4.0, 1.4, 0))
		water_l.append(left - Vector3(19.0 + sin(u*TAU*1.4)*3.0, 1.4, 0))
		far_bank.append(left - Vector3(23.0 + sin(u*TAU*1.4)*3.0, 0.8, 0))
	_strip(parent, far_bank, water_l, HEDGE, "Rushes on the far bank")
	_strip(parent, water_l, water_r, Color("#75a6a1"), "Meandering festival creek")
	_strip(parent, water_r, west, Color("#9a9472"), "Worn river bank")
	_strip(parent, west, east, LAWN, "Festival meadow")
	var path_l := PackedVector3Array()
	var path_r := PackedVector3Array()
	var verge_l := PackedVector3Array()
	var verge_r := PackedVector3Array()
	for i in path.size():
		var t := float(i)/(path.size()-1)
		var side := _side(path, t)
		var w := 4.8 + 4.8*pow(sin(t*3.0*PI),4) + 1.6*sin(t * TAU * 2.3)
		var p := path[i] + Vector3.UP * 0.085
		path_l.append(p - side * w)
		path_r.append(p + side * w)
		verge_l.append(p - side * (w+3.0) - Vector3.UP*0.045)
		verge_r.append(p + side * (w+3.0) - Vector3.UP*0.045)
	_strip(parent, verge_l, verge_r, TURF, "Soft meadow verge")
	_strip(parent, path_l, path_r, Color("#c1aa82"), "Foot-worn midway")

static func _portaloo(game: Node3D, parent: Node3D, at: Vector3, tint: Color, direction: float) -> void:
	var unit := Node3D.new()
	unit.name = "Portable toilet"
	parent.add_child(unit)
	unit.position = at
	unit.rotation.y = direction * PI * 0.47
	unit.scale = Vector3.ONE * 1.35
	_box(game, unit, Vector3(0, 0.18, 0), Vector3(2.9, 0.34, 3.0), INK,true)
	_box(game, unit, Vector3(0, 1.83, 0), Vector3(2.68, 3.08, 2.64), tint,true)
	_box(game, unit, Vector3(0, 3.43, 0), Vector3(2.75, 0.34, 2.72), TENT,true)
	var cap := CylinderMesh.new()
	cap.radial_segments = 8
	cap.top_radius = 0.92
	cap.bottom_radius = 1.52
	cap.height = 0.48
	var crown: MeshInstance3D = game.part(unit, Vector3(0,3.76,0), cap, CREAM)
	crown.scale = Vector3(1.05, 1, 0.97)
	crown.set_meta("solid_fixture", true)
	var verts := cap.get_faces()
	for k in verts.size(): verts[k] *= crown.scale
	var sc := ConcavePolygonShape3D.new()
	sc.set_faces(verts)
	sc.backface_collision = true
	var contact := CollisionShape3D.new()
	contact.shape = sc
	unit.get_node("FestivalPhysicalProps").add_child(contact)
	contact.position = crown.position
	_box(game, unit, Vector3(0, 1.79, 1.345), Vector3(1.92, 2.85, 0.11), tint.darkened(0.17),true)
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
	mesh_contact(roof)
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

static func _rig(game: Node3D, parent: Node3D, at: Vector3, size: Vector3, ground: float, next_x: float, band: int, outward: Vector3) -> void:
	var tint := MINT if band == 0 else CORAL
	var top := at + Vector3.UP*(size.y*0.5)
	var signed_x := signf(outward.x)
	var edge := top + Vector3.RIGHT*signed_x*(size.x*0.5-0.2)
	var post := edge + outward*13.6
	# Bank-side mast and cantilever both follow the actual local course bearing.
	var across := Vector3(outward.z,0,-outward.x)*1.28
	for off: Vector3 in [-across, across]:
		var head := post + off + Vector3.UP*1.36
		var foot := Vector3(head.x,ground,head.z)
		_beam(game,parent,foot,head,0.38,INK)
		_beam(game,parent,head,edge+off+Vector3.UP*1.36,0.28,INK)
		_beam(game,parent,post+off,edge+off,0.22,INK)
		for j in 4:
			var low := edge.lerp(post,j/4.0) + off
			var high := edge.lerp(post,(j+1)/4.0) + off + Vector3.UP*1.36
			_beam(game,parent,low,high,0.18,INK)
	# Only the real contact face gets a bright band.
	var face := at + Vector3(0,0,size.z*0.5+0.018)
	_box(game,parent,face,Vector3(size.x*0.94,minf(0.44,size.y*0.74),0.04),tint)
	var dir := signf(next_x-at.x)
	if is_zero_approx(dir): return
	for j in 2:
		var mark := face + Vector3((j-0.5)*size.x*0.22,0,0.037)
		for v: float in [-1.0,1.0]:
			_beam(game,parent,mark+Vector3(-dir*0.19,0.13*v,0),mark+Vector3(dir*0.06,0,0),0.074,CREAM)

static func _chicane_wall(game: Node3D, parent: Node3D, at: Vector3, size: Vector3, i: int, opening: float) -> void:
	# Graphics stay on the solid wall. The arrow points through its open edge.
	var shade: Color = [CORAL, MINT, Color("#ae8abe")][i % 3]
	var z := at.z + size.z * 0.5 + 0.023
	var top := at.y + size.y * 0.5
	var high := top - 6.4
	_box(game,parent,Vector3(at.x,at.y,z),Vector3(size.x-0.18,size.y-0.14,0.055),INK)
	_box(game,parent,Vector3(at.x,top-0.44,z+0.04),Vector3(size.x-0.25,0.56,0.09),shade)
	_box(game,parent,Vector3(at.x,high-0.57,z+0.04),Vector3(size.x-0.4,0.16,0.10),shade)
	for j in range(5):
		var post := at.x + (j - 2.0) * (size.x - 2.0) / 4.0
		_box(game,parent,Vector3(post,at.y,z+0.045),Vector3(0.17,size.y-1.5,0.12),INK.lightened(0.17))
	var edge := at.x + opening*(size.x * 0.5 - 0.38)
	_box(game,parent,Vector3(edge,at.y,z+0.12),Vector3(0.56,size.y-0.38,0.16),LIME)

	# Two fabric peaks and a flown array turn the gate into a venue rather than a slab.
	var sail := SurfaceTool.new()
	sail.begin(Mesh.PRIMITIVE_TRIANGLES)
	var left := at.x - size.x*0.495
	var right := at.x + size.x*0.495
	var peak_a := Vector3(lerpf(left,right,0.27),top+7.4,z-6.8)
	var peak_b := Vector3(lerpf(left,right,0.67),top+5.0,z-7.4)
	var wing_a := Vector3(left,top-2.0,z+0.0)
	var wing_b := Vector3(right,top-1.9,z+0.0)
	var sag := Vector3(lerpf(left,right,0.47),top+0.64,z-0.2)
	for v: Vector3 in [wing_a,peak_a,sag,sag,peak_a,peak_b,sag,peak_b,wing_b]:
		sail.add_vertex(v)
	_surface(parent,sail,shade,"Festival stage sails")
	for p: Vector3 in [peak_a, peak_b]:
		_beam(game,parent,Vector3(p.x,at.y-size.y*0.5,p.z),p+Vector3.UP*0.5,0.38,INK)
	var tower_x := edge - opening*4.8
	for j in 4:
		var sy := top - 2.4 - j*2.35
		_box(game,parent,Vector3(tower_x,sy,z+0.76),Vector3(3.7,2.22,1.38),INK.darkened(0.48),true)
		_box(game,parent,Vector3(tower_x,sy,z+1.49),Vector3(2.9,1.34,0.08),shade.darkened(0.49))
	_stage_front(game,parent,at,size,z,shade,i,opening)
	var banner: String = ["SUNSET BOWL", "SOUND TENT", "MAIN STAGE"][i % 3]
	var fascia := Vector3(at.x-opening*size.x*0.045,at.y+size.y*0.405+0.35,z+5.10)
	_box(game,parent,fascia,Vector3(21.0,2.7,0.26),INK.darkened(0.30))
	_label(parent,fascia+Vector3.BACK*0.15,banner,0.040,CREAM)
	for j in range(3):
		var head := Vector3(edge - opening*(1.3 + j*1.05),high-2.4,z+0.16)
		for sign: float in [-1.0,1.0]:
			_beam(game,parent,head-Vector3(opening*0.7,sign*0.58,0),head,0.20,LIME)
# A projecting, curved shell occupies the *approach* face; rear-only detailing
# made the building look like a shipping container until the rider passed it.
static func _stage_front(game: Node3D, parent: Node3D, at: Vector3, size: Vector3, z: float, tint: Color, venue: int, opening: float) -> void:
	var cx := at.x - opening*size.x*0.045
	var deck_y := at.y - size.y*0.27
	var eave := at.y + 1.4
	var half := size.x*0.373
	var span := size.y * 0.37
	var canvas := [SurfaceTool.new(),SurfaceTool.new()]
	for skin: SurfaceTool in canvas: skin.begin(Mesh.PRIMITIVE_TRIANGLES)
	var apron := Color("#7e4a50") if venue == 0 else (Color("#305d59") if venue == 1 else Color("#5e466a"))
	_box(game,parent,Vector3(cx,deck_y-0.5,z+1.4),Vector3(half*2+1.8,0.97,6.0),INK.darkened(0.3),true)
	_box(game,parent,Vector3(cx,deck_y-0.3,z+4.43),Vector3(half*2+1.8,0.43,0.14),tint)
	# A real lit stage, with back curtain, speaker stacks, drum kit and arch. All
	# faces stop at least four metres short of the open edge of the actual gate.
	for j in 12:
		var a := PI*j/12.0
		var b := PI*(j+1)/12.0
		var outer_a := Vector3(cx+cos(a)*half,eave+sin(a)*span,z+0.36)
		var outer_b := Vector3(cx+cos(b)*half,eave+sin(b)*span,z+0.36)
		var lip_a := Vector3(cx+cos(a)*(half*0.96),eave+sin(a)*(span*0.94)-0.48,z+4.85)
		var lip_b := Vector3(cx+cos(b)*(half*0.96),eave+sin(b)*(span*0.94)-0.48,z+4.85)
		for pt: Vector3 in [outer_a,outer_b,lip_b,outer_a,lip_b,lip_a]:
			canvas[j%2].add_vertex(pt)
		_beam(game,parent,lip_a,lip_b,0.52,CREAM)
		if j%3 == 1: _box(game,parent,(lip_a+lip_b)*0.5 - Vector3.UP*0.7,Vector3(0.72,0.65,0.55),SUN)
	_surface(parent,canvas[0],tint,"Striped concert shell",true)
	_surface(parent,canvas[1],tint.darkened(0.26),"Concert shell folds",true)
	# Semicircular backing seems like an open, furnished stage rather than an
	# empty passage. The only way through is still past the yellow edge.
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for j in 12:
		var a := PI*j/12.0
		var b := PI*(j+1)/12.0
		var xa := cx+cos(a)*half
		var xb := cx+cos(b)*half
		var foot_a := Vector3(xa,deck_y,z+0.31)
		var foot_b := Vector3(xb,deck_y,z+0.31)
		var head_a := Vector3(xa,eave+sin(a)*span,z+0.31)
		var head_b := Vector3(xb,eave+sin(b)*span,z+0.31)
		for pt: Vector3 in [foot_a,foot_b,head_b,foot_a,head_b,head_a]: st.add_vertex(pt)
	_surface(parent,st,apron,"Concert back curtain",true)
	# Each stage now has one bold set motif, designed to read from two swings out.
	if venue == 0:
		_disk(parent,Vector3(cx,eave+1.2,z+0.37),5.6,Color("#f2b865"))
		for j in 3:
			_box(game,parent,Vector3(cx,eave+0.5-j*1.55,z+0.43),Vector3(11.5,0.46+j*0.17,0.08),apron)
	elif venue == 1:
		for j in 15:
			var amp := 1.25 + absf(sin(j*0.78))*6.8
			_box(game,parent,Vector3(cx+(j-7)*1.26,eave+0.3,z+0.41),Vector3(0.68,amp,0.1),tint)
	else:
		for j in 3:
			var star := Vector3(cx+(j-1)*6.6,eave+1.5-float(absi(j-1))*1.5,z+0.41)
			var rays := SurfaceTool.new()
			rays.begin(Mesh.PRIMITIVE_TRIANGLES)
			var scale_star := 4.6 if j == 1 else 2.65
			for n in 10:
				var r1 := scale_star if n%2==0 else scale_star*0.43
				var r2 := scale_star if n%2!=0 else scale_star*0.43
				var a := n*TAU/10.0+PI*0.5
				var b := (n+1)*TAU/10.0+PI*0.5
				for pt: Vector3 in [star,star+Vector3(cos(a),sin(a),0)*r1,star+Vector3(cos(b),sin(b),0)*r2]:
					rays.add_vertex(pt)
			_surface(parent,rays,SUN,"Star on headline curtain",true)
	for side: float in [-1.0,1.0]:
		var px := cx+side*half
		_beam(game,parent,Vector3(px,deck_y,z+4.65),Vector3(px,eave,z+4.65),0.48,CREAM)
		for j in 2:
			_box(game,parent,Vector3(px-side*4.0,deck_y+1.25+j*2.3,z+2.0),Vector3(3.9,2.22,2.4),INK.darkened(0.36),true)
			_disk(parent,Vector3(px-side*4.0,deck_y+1.25+j*2.3,z+3.23),0.78,Color("#70817e"))
	# Three toy-sized musicians add scale without competing with the catch band.
	for j in 3:
		var px := cx + (j-1)*5.9
		var body_tint: Color = [CORAL, MINT, SUN][(j+venue)%3]
		_box(game,parent,Vector3(px,deck_y+0.60,z+2.9),Vector3(0.90,1.3,0.65),INK)
		_box(game,parent,Vector3(px,deck_y+1.45,z+2.9),Vector3(1.22,0.93,0.64),body_tint)
		_box(game,parent,Vector3(px,deck_y+2.33,z+2.9),Vector3(0.77,0.78,0.70),TENT)

static func _disk(parent: Node3D, center: Vector3, radius: float, color: Color) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 18:
		var a := i*TAU/18.0
		var b := (i+1)*TAU/18.0
		for pt: Vector3 in [center,center+Vector3(cos(a),sin(a),0)*radius,center+Vector3(cos(b),sin(b),0)*radius]:
			st.add_vertex(pt)
	_surface(parent,st,color,"Printed stage motif",true)

# A continuous, low-contrast landscape beyond the field. The visible horizon
# is made by ridge tops, not by the edge of the playable ground mesh.
static func _valley(parent: Node3D, path: PackedVector3Array) -> void:
	var ground := path[0].y
	var middle := (path[0]+path[-1])*0.5
	var near_z := path[0].z
	var far_z := path[-1].z
	var rows := []
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var step := 48.0
	for iz in 34:
		var row := PackedVector3Array()
		for ix in 35:
			var x := middle.x+(ix-17)*step + sin(ix*41.7+iz*6.5)*9.0
			var z := middle.z+(iz-17)*step + cos(ix*26.6+iz*12.3)*9.0
			var t := clampf(inverse_lerp(near_z,far_z,z),0,1)
			var center := _point(path,t)
			var shoulder := smoothstep(168.0,290.0,absf(x-center.x))
			var ends := smoothstep(91.0,232.0,maxf(z-near_z,far_z-z))
			var relief := maxf(shoulder, ends)
			var ripple := 14.0 + 9.0*sin(x*0.016+z*0.009) + 7.0*cos(x*0.023-z*0.019) + 3.6*sin(z*0.047)
			var y := ground - 3.0 + relief * ripple + relief*relief*(6.0+7.0*cos(z*0.009))
			row.append(Vector3(x,y,z))
		rows.append(row)
	for iz in rows.size()-1:
		for ix in 34:
			var a: Vector3 = rows[iz][ix]
			var b: Vector3 = rows[iz+1][ix]
			var c: Vector3 = rows[iz+1][ix+1]
			var d: Vector3 = rows[iz][ix+1]
			for tri: Array in [[a,b,c],[a,c,d]]:
				var normal: Vector3 = (tri[1]-tri[0]).cross(tri[2]-tri[0]).normalized()
				var base := Color("#78916d").lerp(Color("#9caf94"),clampf((absf(a.x-middle.x)+absf(a.z-middle.z)*0.22-160.0)/500.0,0,1))
				var shade := base.darkened(clampf(0.055-normal.x*0.10+normal.z*0.08,0,0.15))
				for pt: Vector3 in tri:
					st.set_color(shade)
					st.add_vertex(pt)
	var terrain := MeshInstance3D.new()
	terrain.name = "Low rolling river valley"
	terrain.set_meta("solid_fixture",true)
	terrain.mesh = st.commit()
	var land := StandardMaterial3D.new()
	land.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	land.vertex_color_use_as_albedo = true
	land.cull_mode = BaseMaterial3D.CULL_DISABLED
	terrain.material_override = land
	terrain.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(terrain)

static func _tree_groves(game: Node3D, parent: Node3D, path: PackedVector3Array) -> void:
	var canopy := SphereMesh.new()
	canopy.radial_segments = 6
	canopy.rings = 3
	canopy.radius = 1.0
	canopy.height = 2.0
	var hues := [Color("#48684f"),Color("#506f54"),Color("#5c7858")]
	var leaves: Array[StandardMaterial3D] = []
	for hue: Color in hues:
		var leaf := StandardMaterial3D.new()
		leaf.albedo_color = hue.srgb_to_linear()
		leaf.roughness = 1.0
		leaf.metallic_specular = 0.0
		leaves.append(leaf)
	for group in [[0.05,-1],[0.20,1],[0.41,-1],[0.57,-1],[0.76,1],[0.93,-1]]:
		var t := float(group[0])
		var bank := int(group[1])
		var center := _loc(path,t, float(bank)*54.0)
		for j in 5:
			var at := center + Vector3(sin(t*15.8+j*2.14)*7.0,0,cos(t*9.8+j*1.71)*9.0)
			var height := 5.0+fposmod(j*1.83+t*3.5,3.0)
			_box(game,parent,at+Vector3.UP*height*0.34,Vector3(0.64,height*0.68,0.62),Color("#675742"))
			var tree := MeshInstance3D.new()
			tree.mesh = canopy
			tree.material_override = leaves[j%leaves.size()]
			tree.position = at+Vector3.UP*(height*0.83)
			tree.rotation.y = t*18.0+j*1.12
			tree.scale = Vector3(height*0.43,height*0.49,height*0.39)
			tree.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			tree.set_meta("solid_fixture",true)
			parent.add_child(tree)

# Frame / spokes are children of the real rotating node. Cars are attached
# separately to the real world-upright carrier frames; do not bake them into
# the static meadow MultiMesh, or their positions would freeze at load.
static func _moving_wheel(game: Node3D, world: Node3D, spec: Dictionary, ground: float) -> bool:
	var machine := game.find_child("SunwheelMechanism", true, false) as Node3D
	if machine == null: return false
	var rotor := machine.get_node_or_null("Rotor") as Node3D
	if rotor == null: return false
	var hub: Vector3 = spec.get("sunwheel_hub", machine.position)
	var rad := float(spec.get("sunwheel_radius", 18.0))
	var cars := int(spec.get("sunwheel_cars", 6))
	var frame := Node3D.new()
	frame.name = "Sunwheel stationary support"
	world.add_child(frame)
	frame.position = hub
	frame.rotation.y = machine.rotation.y
	var foot_y := ground - hub.y
	# Tall paired A-frames and a broad loading platform give the giant rotating
	# structure credible scale. These are visual only, away from the swing line.
	for z: float in [-3.4, 3.4]:
		for sign_x: float in [-1.0, 1.0]:
			_beam(game, frame, Vector3(sign_x * 8.8, foot_y + 0.5, z * 1.7),
				Vector3(0, 0, z), 0.38, WHEEL_RED)
	_beam(game, frame, Vector3(0, 0, -5.2), Vector3(0, 0, 5.2), 0.56, INK)
	_box(game, frame, Vector3(0, foot_y + 1.1, 0), Vector3(21, 2.2, 15), INK,true)
	_box(game, frame, Vector3(0, foot_y + 2.28, 0), Vector3(19, 0.22, 12.8), TENT)
	_box(game, frame, Vector3(-8.0, foot_y + 4.5, -6.45), Vector3(8.4, 3.3, 0.55), WHEEL_RED)
	_label(frame, Vector3(-8.0, foot_y + 4.6, -6.1), "SUNWHEEL", 0.019, CREAM)
	# Light ribbed ring: the real catches remain gold rectangles, everything
	# else is thinner than a rope and cannot be mistaken for a grabbable slab.
	for z: float in [-2.8, 2.8]:
		for j in 24:
			var a := Vector3(cos(j * TAU / 24.0) * rad, sin(j * TAU / 24.0) * rad, z)
			var b := Vector3(cos((j + 1) * TAU / 24.0) * rad, sin((j + 1) * TAU / 24.0) * rad, z)
			_beam(game, rotor, a, b, 0.27, WHEEL_RED)
			if j % 4 == 0:
				_beam(game, rotor, Vector3(0, 0, z), a, 0.12, CREAM)
				_beam(game, rotor, a, a + Vector3(0, 0, -2.0 * z), 0.15, SUN)
	_box(game, rotor, Vector3.ZERO, Vector3(2.6, 2.6, 7.2), SUN)
	_batch_trim(rotor)
	for i in cars:
		var carrier := game.find_child("SunwheelCarrier%d" % i, true, false) as Node3D
		if carrier == null: continue
		_carriage(game, carrier, i)
	return true

static func _carriage(game: Node3D, carrier: Node3D, i: int) -> void:
	var trim: Color = [CORAL, MINT, SUN, TENT, Color("#d77b9e"), Color("#80a7cc")][i % 6]
	var deco := Node3D.new()
	deco.name = "Sunwheel gondola trim"
	carrier.add_child(deco)
	# The grabbable roof is x ±3.8 / z ±2.5.  Leave its entire underside
	# unobstructed, and build the little passenger basket only at the sides.
	# It reads as a gondola while the player can still aim at the gold face.
	for side: float in [-1.0, 1.0]:
		_box(game, deco, Vector3(side * 4.05, -1.26, 0), Vector3(0.38, 1.18, 5.55), trim)
		_beam(game, deco, Vector3(side * 4.05, -1.72, -2.66),
			Vector3(side * 4.05, -1.72, 2.66), 0.18, CREAM)
		for z: float in [-2.66, 2.66]:
			_beam(game, deco, Vector3(side * 4.05, -1.72, z),
				Vector3(side * 4.05, 1.03, z), 0.19, INK)
	for z: float in [-2.83, 2.83]:
		_box(game, deco, Vector3(0, -1.63, z), Vector3(7.75, 0.33, 0.35), trim)
		_beam(game, deco, Vector3(-3.9, 0.91, z), Vector3(3.9, 0.91, z), 0.14, CREAM)
	_box(game, deco, Vector3(0, 0.82, 0), Vector3(8.0, 0.22, 5.25), trim)
	_batch_trim(deco)

static func _wheel(game: Node3D, parent: Node3D, at: Vector3) -> void:
	var fair := Node3D.new()
	parent.add_child(fair)
	fair.name = "Sunwheel at Sunset Bowl"
	fair.position = at
	fair.rotation.y = -0.67
	var rad := 16.2
	var axle := Vector3(0, rad+3.2, 0)
	# Open spokes instead of a filled disc: the attraction reads at a distance
	# without taking away the sky contrast behind the genuine teal grips.
	for z: float in [-1.7,1.7]:
		for side: float in [-1.0,1.0]:
			_beam(game,fair,Vector3(side*6.8,0,z+signf(z)*2.5),axle+Vector3.BACK*z,0.79,WHEEL_RED)
		for j in 16:
			var a := axle + Vector3(sin(j*TAU/16.0)*rad,cos(j*TAU/16.0)*rad,z)
			var b := axle + Vector3(sin((j+1)*TAU/16.0)*rad,cos((j+1)*TAU/16.0)*rad,z)
			_beam(game,fair,a,b,0.63,WHEEL_RED)
			if j%2 == 0:
				_beam(game,fair,axle+Vector3.BACK*z,a,0.26,CREAM)
			if z<0 and j%2 == 0:
				_beam(game,fair,a,a+Vector3.BACK*3.4,0.31,SUN)
				var car := a + Vector3(0,-1.75,1.7)
				var color: Color = [SUN, MINT, CORAL, TENT][(j/2)%4]
				_box(game,fair,car,Vector3(2.5,1.09,2.8),color)
				_box(game,fair,car+Vector3.UP*1.57,Vector3(2.8,0.24,3.1),CREAM)
				for side: float in [-1.0,1.0]:
					_beam(game,fair,car+Vector3(side*0.94,0.5,-0.78),car+Vector3(side*0.94,1.56,-0.78),0.12,INK)
	_box(game,fair,axle,Vector3(2.1,2.1,4.1),SUN)
	_box(game,fair,Vector3(0,1.1,4.2),Vector3(15,2.2,5.4),TENT)

static func _sound_tent(game: Node3D, parent: Node3D, at: Vector3) -> void:
	var tent := Node3D.new()
	parent.add_child(tent)
	tent.name = "The striped Sound Tent"
	tent.position = at
	tent.rotation.y = 0.33
	# Alternating stretched canvas gores make one pitched silhouette.
	var tip := Vector3(0,21.5,0)
	var shells: Array[SurfaceTool] = []
	for j in 2:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		shells.append(st)
	for i in 12:
		var a := i*TAU/12.0
		var b := (i+1)*TAU/12.0
		var mid := (a+b)*0.5
		var a1 := Vector3(17.0*cos(a),7.2,13.0*sin(a))
		var b1 := Vector3(17.0*cos(b),7.2,13.0*sin(b))
		var lip := Vector3(16.6*cos(mid),6.0,12.7*sin(mid))
		var c := Vector3(8.0*cos(a),10.5,6.0*sin(a))
		var d := Vector3(8.0*cos(b),10.5,6.0*sin(b))
		for point: Vector3 in [a1,b1,d,a1,d,c,c,d,tip,a1,lip,b1]:
			shells[i%2].add_vertex(point)
		_beam(game,tent,Vector3(a1.x,0,a1.z),a1,0.28,INK)
	_surface(tent,shells[0],CORAL,"Coral tent canvas")
	_surface(tent,shells[1],CREAM,"Cream tent canvas")
	_beam(game,tent,tip,tip+Vector3.UP*3.6,0.22,INK)
	_box(game,tent,tip+Vector3(1.15,2.9,0),Vector3(2.25,0.88,0.12),SUN)
	_box(game,tent,Vector3(0,2,-4),Vector3(17,4,5.5),INK,true)
	for side: float in [-1.0,1.0]:
		for row in 3:
			_box(game,tent,Vector3(side*8.4,3.2+row*1.9,0),Vector3(2.25,1.8,1.5),INK,true)

static func _show_stage(game: Node3D, parent: Node3D, goal: Vector3, ground: float) -> void:
	# The actual collectible stays in front of the marquee, never inside props.
	var z := goal.z - 9.3
	var y := goal.y + 6.2
	var x := goal.x
	_box(game,parent,Vector3(x,ground+0.6,z+1.0),Vector3(30,1.2,19),INK,true)
	_box(game,parent,Vector3(x,y,z-0.6),Vector3(25,5.7,0.56),INK,true)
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
	_box(game,parent,Vector3(x,platform_y-0.86,goal.z),Vector3(11.9,1.3,11.9),INK,true)
	_box(game,parent,Vector3(x,platform_y-0.7,goal.z+5.96),Vector3(11.8,0.15,0.08),CORAL)
	for side: float in [-1.0,1.0]:
		_beam(game,parent,Vector3(x+side*5.2,ground,goal.z+4.9),Vector3(x+side*5.2,platform_y-0.45,goal.z+4.9),0.46,INK)
		_beam(game,parent,Vector3(x+side*5.2,ground,goal.z-5),Vector3(x+side*5.2,platform_y-0.45,goal.z-5),0.46,INK)
		_beam(game,parent,Vector3(x+side*5.2,ground+0.5,goal.z-4.8),Vector3(x+side*5.2,platform_y-1.0,goal.z+4.8),0.21,INK)
	for i in range(13):
		var tint := MINT if i % 2 == 0 else LIME
		_box(game,parent,Vector3(x+(i-6)*1.75,y+3.05,z-0.42),Vector3(0.26,0.24,0.29),tint)

static func _stage_shell(world: Node3D, goal: Vector3, ground: float) -> void:
	# Concert tent and folded drapes are BEHIND the prize and its playable
	# pad. The existing marquee is still the most legible shape in front.
	var b := ScenicBatch.new()
	var z := goal.z-17.3
	var x := goal.x
	var base := ground+0.4
	var eave := goal.y+8.2
	var peak := goal.y+16.2
	var plum := Color("#534453")
	var oxblood := Color("#a64f58")
	var roof := Color("#d87960")
	var back := Vector3(x,peak,z-13.0)
	var tip := Vector3(x,peak+0.65,z+5.0)
	for side: float in [-1,1]:
		var rear := Vector3(x+side*18,eave-0.5,z-13.0)
		var wing := Vector3(x+side*18,eave,z+5.0)
		b.quad(tip,back,rear,wing,roof if side<0 else roof.darkened(.15))
		b.quad(tip-Vector3.UP*.52,tip,wing,wing-Vector3.UP*.52,CREAM)
		# Tapering flutes read as cloth; no collision-like pillar crosses the rider.
		for i in 5:
			var x0 := (11.0+float(i)*1.23)*side+x
			var x1 := x0+side*1.23
			var high := eave+.5+maxf(0.0,15.0-absf(x0-x))*.13
			var fold_z := z+3.0+float(i%2)*.52
			b.quad(Vector3(x0,base+.3,z),Vector3(x0,high,fold_z),
				Vector3(x1,high,fold_z+side*.22),Vector3(x1,base+.3,z+.25),
				oxblood.darkened(.11*float(i%2)))
		b.box(Vector3(x+side*17.2,(base+eave)*.5,z-6.0),Vector3(1.15,eave-base,12.3),plum)
	b.quad(Vector3(x-17,base,z-12),Vector3(x-17,eave,z-12),
		Vector3(x+17,eave,z-12),Vector3(x+17,base,z-12),plum)
	b.tri(Vector3(x-18,eave,z-12),back,Vector3(x+18,eave,z-12),plum.lightened(.07))
	b.box(Vector3(x,base+.5,z-6.1),Vector3(36,1.0,13),INK)
	b.finish(world,"Backstage drapes and pitched concert canopy")
