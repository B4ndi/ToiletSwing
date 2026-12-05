extends RefCounted
## Card-collection cosmetics on the *existing* toilet and rider. Call the
## relevant apply_* after legacy paint, including when switching back to a
## legacy skin. A preview uses exactly the same entry points as a live seat.
## No self-registered aim targets, colliders, lights, timers, particles,
## Control nodes, global poses, input events, or gameplay state.
const Catalog := preload("res://SkinCatalog.gd")
const RIDER_SLOT := "LockerRiderFinish"
const TOILET_SLOT := "LockerToiletFinish"
const STAMP := &"locker_material_assignment"
const BONES := ["body","head","arm-1","hand-1","thigh-1","boot-1","arm1","hand1","thigh1","boot1"]
const FX_SLOTS := [&"rotation", &"position"]
const PI_2 := PI * 0.5

# A group of local shapes bakes to a single MeshInstance, one surface per
# material. Only an intentionally moving ornament gets its own group/process.
# Motion is limited to that ornament, never to the containing joint.
class Sculpt extends Node3D:
	var buckets := {}
	var axis := Vector3.ZERO
	var shift := Vector3.ZERO
	var rest := Transform3D.IDENTITY
	var rate := 0.0
	var extent := 0.0
	var phase := 0.0
	var t := 0.0

	func _ready() -> void:
		set_process(rate > 0.0)

	func motion(direction: Vector3, cycles: float, swing: float, enabled: bool, start := 0.0, slide := Vector3.ZERO) -> void:
		if not enabled: return
		rest = transform
		axis = direction
		shift = slide
		rate = cycles
		extent = swing
		phase = start
		set_meta(&"locker_animation", true)
		set_process(true)

	func _process(delta: float) -> void:
		if rate <= 0.0 or not is_visible_in_tree(): return
		t = fmod(t + minf(delta, 0.10), 3600.0)
		var wave := t * TAU * rate + phase
		var angle := wave if extent < 0.0 else extent * sin(wave)
		var rot := Basis.IDENTITY if axis.is_zero_approx() else Basis(axis, angle)
		transform = Transform3D(rest.basis * rot, rest.origin + rest.basis * shift * sin(wave))

	func add_shape(m: Mesh, at: Vector3, s: Vector3, rot: Vector3, ink: Material) -> void:
		if not buckets.has(ink):
			var tool := SurfaceTool.new()
			tool.begin(Mesh.PRIMITIVE_TRIANGLES)
			tool.set_material(ink)
			buckets[ink] = tool
		var tool: SurfaceTool = buckets[ink]
		tool.append_from(m, 0, Transform3D(Basis.from_euler(rot) * Basis.from_scale(s), at))

	func bake() -> void:
		for child in get_children():
			if child is Sculpt: child.bake()
		if buckets.is_empty(): return
		var batch := ArrayMesh.new()
		for ink: Material in buckets:
			var tool: SurfaceTool = buckets[ink]
			tool.commit(batch)
		buckets.clear()
		var ornament := MeshInstance3D.new()
		ornament.name = "Enamel"
		ornament.mesh = batch
		ornament.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		ornament.set_meta(&"solid_fixture", true)
		add_child(ornament)

static var _mat_cache: Dictionary = {}
static var _meshes: Dictionary = {}

static func _paint(colour: Color) -> StandardMaterial3D:
	var key := colour.to_html(false)
	if not _mat_cache.has(key):
		var mat := StandardMaterial3D.new()
		mat.albedo_color = colour
		mat.roughness = 0.80
		mat.metallic_specular = 0.23
		_mat_cache[key] = mat
	return _mat_cache[key]

static func _palette(entry: Dictionary) -> Array[Material]:
	var base: Color = entry.base
	var accent: Color = entry.accent
	var trim: Color = entry.trim
	return [_paint(base), _paint(accent), _paint(trim), _paint(base.darkened(0.51)), _paint(Color("#f7edd5"))]

static func _primitive(kind: String) -> PrimitiveMesh:
	if _meshes.has(kind): return _meshes[kind]
	var geom: PrimitiveMesh
	match kind:
		"cube": geom = BoxMesh.new()
		"wedge":
			var prism := PrismMesh.new()
			prism.size = Vector3.ONE
			geom = prism
		"ball":
			var ball := SphereMesh.new()
			ball.radius = 0.5; ball.height = 1.0
			ball.radial_segments = 10; ball.rings = 4
			geom = ball
		"hoop", "thick_hoop":
			var hoop := TorusMesh.new()
			hoop.outer_radius = 0.5
			hoop.inner_radius = 0.39 if kind == "hoop" else 0.31
			hoop.rings = 16; hoop.ring_segments = 6
			geom = hoop
		_:
			var cyl := CylinderMesh.new()
			cyl.radial_segments = 10; cyl.rings = 0
			cyl.height = 1.0
			cyl.top_radius = 0.31 if kind == "taper" else (0.04 if kind == "cone" else 0.5)
			cyl.bottom_radius = 0.5
			geom = cyl
	_meshes[kind] = geom
	return geom

static func _b(g: Sculpt, at: Vector3, size: Vector3, mat: Material, rot := Vector3.ZERO) -> void:
	g.add_shape(_primitive("cube"), at, size, rot, mat)

static func _o(g: Sculpt, at: Vector3, size: Vector3, mat: Material, rot := Vector3.ZERO) -> void:
	g.add_shape(_primitive("ball"), at, size, rot, mat)

static func _c(g: Sculpt, at: Vector3, size: Vector3, mat: Material, rot := Vector3.ZERO, shape := "cylinder") -> void:
	g.add_shape(_primitive(shape), at, size, rot, mat)

static func _hoop(g: Sculpt, at: Vector3, size: Vector3, mat: Material, rot := Vector3.ZERO, thick := false) -> void:
	g.add_shape(_primitive("thick_hoop" if thick else "hoop"), at, size, rot, mat)

static func _prism(g: Sculpt, at: Vector3, size: Vector3, mat: Material, rot := Vector3.ZERO) -> void:
	g.add_shape(_primitive("wedge"), at, size, rot, mat)

static func _group(parent: Node3D, label: String, at := Vector3.ZERO) -> Sculpt:
	var group := Sculpt.new()
	group.name = label
	parent.add_child(group)
	group.position = at
	return group

static func _forget(surface: MeshInstance3D) -> void:
	if not surface or not surface.has_meta(STAMP): return
	var assigned: Dictionary = surface.get_meta(STAMP)
	# A calling legacy dresser may already have replaced our material; its
	# newer decision wins. This makes both the standalone and chained API safe.
	if surface.material_override == assigned["new"]: surface.material_override = assigned["old"]
	surface.remove_meta(STAMP)

static func _assign(surface: MeshInstance3D, mat: Material) -> void:
	if not surface: return
	_forget(surface)
	surface.set_meta(STAMP, {"old": surface.material_override, "new": mat})
	surface.material_override = mat

static func _remove(parent: Node3D, label: String) -> void:
	var old := parent.get_node_or_null(NodePath(label))
	if old:
		parent.remove_child(old)
		old.queue_free()

static func _bones(seat: Node3D) -> Dictionary:
	var out := {}
	var i := 0
	for child in seat.get_children():
		if child is Node3D and child.has_meta(&"collision_size"):
			if i >= BONES.size(): return {}
			out[BONES[i]] = child
			i += 1
	return out if i == BONES.size() else {}

static func _face_ring(g: Sculpt, at: Vector3, diameter: float, ink: Material) -> void:
	_hoop(g, at, Vector3(diameter, diameter * 0.72, diameter), ink, Vector3(PI_2,0,0))

static func _cap(g: Sculpt, dome: Material, bill: Material, broad := false) -> void:
	_c(g, Vector3(0,0.177,0.005), Vector3(0.315,0.103,0.295), dome, Vector3.ZERO, "taper")
	if broad:
		_c(g, Vector3(0,0.129,0.004), Vector3(0.448,0.037,0.425), bill)
	else:
		_o(g, Vector3(0,0.136,-0.091), Vector3(0.285,0.037,0.235), bill)

static func _wheel(g: Sculpt, at: Vector3, diameter: float, p: Array[Material], moving: bool, name_: String, hz := 0.19, side := 1.0) -> void:
	_c(g, at, Vector3(diameter,0.025,diameter), p[3], Vector3(PI_2,0,0))
	var pivot := _group(g,name_,at + Vector3(0,0,side*0.015))
	for i in 3:
		_b(pivot, Vector3.ZERO, Vector3(diameter*0.68,diameter*0.13,0.012), p[2], Vector3(0,0,i*PI/3))
	_o(pivot, Vector3(0,0,side*0.009), Vector3.ONE * (diameter * 0.20), p[1])
	pivot.motion(Vector3.BACK,hz,-1.0,moving)

static func _gauge(g: Sculpt, at: Vector3, diameter: float, p: Array[Material], moving: bool, side := 1.0) -> void:
	_c(g, at, Vector3(diameter,0.028,diameter),p[1],Vector3(PI_2,0,0))
	_c(g, at + Vector3(0,0,side*0.014),Vector3(diameter*0.78,0.014,diameter*0.78),p[4],Vector3(PI_2,0,0))
	var needle := _group(g, "DialPointer", at + Vector3(0,-diameter*0.10,side*0.024))
	_b(needle,Vector3(0,diameter*0.13,0),Vector3(diameter*0.105,diameter*0.38,0.012),p[3])
	needle.rotation.z = -0.22
	needle.motion(Vector3.BACK,0.20,0.60,moving)

static func _cloth(g: Sculpt, at: Vector3, width: float, length: float, p: Array[Material], moving: bool, side: float, phase: float, label: String) -> void:
	var ribbon := _group(g,label,at)
	_b(ribbon,Vector3(0,-length*0.47,0),Vector3(width,length,0.022),p[2])
	_b(ribbon,Vector3(0,-length*0.76,0.004*side),Vector3(width*1.015,0.024,0.027),p[1])
	ribbon.rotation.x = side * -0.23
	ribbon.motion(Vector3.RIGHT,0.36,0.16,moving,phase)

static func apply_rider(seat: Node3D, id: String, effects_enabled := true) -> void:
	if not is_instance_valid(seat): return
	var bones := _bones(seat)
	if bones.is_empty(): return
	for key: String in BONES:
		var bone: Node3D = bones[key]
		_remove(bone,RIDER_SLOT)
		for i in (2 if key.begins_with("boot") else 1):
			if i < bone.get_child_count(): _forget(bone.get_child(i) as MeshInstance3D)
	var data := Catalog.lookup(id)
	if data.is_empty() or data.kind != "rider": return
	var p := _palette(data)
	var skin := id.trim_prefix("locker_r_")
	for key: String in BONES:
		var ink := p[0]
		if key == "head": ink = _paint(Color("#cd4c41"))
		if key.begins_with("thigh") or key.begins_with("boot"): ink = p[3]
		if key.begins_with("hand"): ink = p[2] if skin in ["deep_diver","storm_chaser","plunger_paladin"] else p[0]
		var bone: Node3D = bones[key]
		for i in (2 if key.begins_with("boot") else 1): _assign(bone.get_child(i) as MeshInstance3D, ink)
	var body := _group(bones["body"],RIDER_SLOT)
	var head := _group(bones["head"],RIDER_SLOT)
	var move := effects_enabled and bool(data.animated)
	match skin:
		"pool_shift":
			_cap(head,p[0],p[1])
			for s: float in [-1.0,1.0]:
				for j in 2:
					_b(body,Vector3(0,0.238+j*0.052,s*0.149),Vector3(0.275,0.029,0.054),p[2],Vector3(0,0,-0.16))
			_b(body,Vector3(0.078,0.191,-0.150),Vector3(0.061,0.050,0.047),p[1],Vector3(0,0,0.22))
		"night_janitor":
			_o(head,Vector3(0,0.169,0.010),Vector3(0.296,0.180,0.277),p[0])
			_c(head,Vector3(0,0.133,0.010),Vector3(0.30,0.047,0.28),p[1])
			for s: float in [-1.0,1.0]:
				_b(body,Vector3(0,0.145,s*0.129),Vector3(0.233,0.190,0.042),p[3])
				for x: float in [-0.092,0.092]:
					_b(body,Vector3(x,0.257,s*0.134),Vector3(0.040,0.148,0.047),p[1])
			_hoop(body,Vector3(0.144,0.109,0.099),Vector3.ONE*0.078,p[2],Vector3(PI_2,0,0))
			for k in 2: _b(body,Vector3(0.136+k*0.026,0.063,0.107),Vector3(0.014,0.069,0.016),p[2])
		"slip_marshal":
			_cap(head,p[0],p[0],true)
			_c(head,Vector3(0,0.164,0.005),Vector3(0.314,0.028,0.299),p[1])
			_c(body,Vector3(0,-0.067,0),Vector3(0.398,0.185,0.290),p[0],Vector3.ZERO,"taper")
			for s: float in [-1.0,1.0]:
				for x: float in [-0.089,0.089]: _b(body,Vector3(x,0.240,0.150*s),Vector3(0.04,0.165,0.038),p[2],Vector3(0,0,-signf(x)*0.22))
				_b(body,Vector3(0,0.150,0.126*s),Vector3(0.25,0.027,0.033),p[1])
		"bellhop":
			_c(head,Vector3(0,0.184,0.009),Vector3(0.268,0.119,0.251),p[0])
			_c(head,Vector3(0,0.141,0.009),Vector3(0.272,0.026,0.253),p[1])
			_b(head,Vector3(0,0.178,-0.117),Vector3(0.051,0.040,0.024),p[1],Vector3(0,0,0.78))
			for s: float in [-1.0,1.0]:
				_b(body,Vector3(0,0.221,s*0.148),Vector3(0.024,0.18,0.046),p[2])
				for x: float in [-0.075,0.075]:
					for k in 3: _o(body,Vector3(x,0.177+k*0.043,s*0.162),Vector3.ONE*0.029,p[1])
		"deep_diver":
			_o(head,Vector3(0,0.114,0.041),Vector3(0.339,0.318,0.266),p[1])
			_face_ring(head,Vector3(0,0.057,-0.118),0.252,p[2])
			for s: float in [-1.0,1.0]:
				_c(head,Vector3(s*0.151,0.095,0.031),Vector3(0.11,0.047,0.11),p[0],Vector3(0,0,PI_2))
			_b(body,Vector3(0,0.205,0.17),Vector3(0.245,0.238,0.091),p[3])
			_gauge(body,Vector3(0,0.235,0.222),0.162,p,move)
			_gauge(body,Vector3(0,0.248,-0.157),0.111,p,false,-1.0)
		"tape_deck":
			_hoop(head,Vector3(0,0.116,0.016),Vector3(0.324,0.268,0.318),p[1],Vector3(PI_2,0,0))
			for s: float in [-1.0,1.0]: _o(head,Vector3(s*0.137,0.068,0.025),Vector3(0.070,0.121,0.111),p[2])
			_b(body,Vector3(0,0.162,0.151),Vector3(0.355,0.222,0.104),p[1])
			_b(body,Vector3(0,0.195,0.209),Vector3(0.302,0.124,0.020),p[0])
			for x: float in [-0.082,0.082]: _wheel(body,Vector3(x,0.199,0.222),0.091,p,move,"TapeReel",0.22)
			_b(body,Vector3(0,0.113,0.212),Vector3(0.189,0.031,0.020),p[2])
			for x: float in [-0.116,0.116]: _b(body,Vector3(x,0.244,-0.134),Vector3(0.037,0.191,0.047),p[2],Vector3(0,0,signf(x)*0.18))
		"arcade_champ":
			_cap(head,p[1],p[2])
			_b(body,Vector3(0,0.212,0.164),Vector3(0.309,0.264,0.116),p[1])
			_b(body,Vector3(0,0.218,0.228),Vector3(0.255,0.178,0.021),p[3])
			var alien := _group(body,"PocketInvader",Vector3(0,0.219,0.246))
			_b(alien,Vector3.ZERO,Vector3(0.107,0.041,0.015),p[2])
			for s: float in [-1.0,1.0]:
				_b(alien,Vector3(s*0.042,-0.025,0),Vector3(0.022,0.029,0.015),p[2])
				_b(alien,Vector3(s*0.031,0.023,0),Vector3(0.017,0.028,0.015),p[2])
				_b(body,Vector3(s*0.081,0.234,-0.152),Vector3(0.113,0.028,0.035),p[2],Vector3(0,0,s*0.63))
			alien.motion(Vector3.ZERO,0.43,0.0,move,0,Vector3(0.032,0.007,0))
			var stick := _group(body,"Joystick",Vector3(0.088,0.097,0.238))
			_b(stick,Vector3(0,0.024,0),Vector3(0.018,0.055,0.019),p[3])
			_o(stick,Vector3(0,0.054,0),Vector3.ONE*0.042,p[1])
			stick.motion(Vector3.FORWARD,0.35,0.30,move)
		"storm_chaser":
			_cap(head,p[0],p[1])
			_b(body,Vector3(0,0.195,0.166),Vector3(0.260,0.199,0.090),p[3])
			_b(body,Vector3(0,0.330,0.174),Vector3(0.023,0.128,0.026),p[1])
			var cups := _group(body,"WindCups",Vector3(0,0.387,0.170))
			for i in 3:
				var a := i*TAU/3.0
				_b(cups,Vector3(sin(a),0,cos(a))*0.053,Vector3(0.013,0.014,0.107),p[2],Vector3(0,a,0))
				_o(cups,Vector3(sin(a),0,cos(a))*0.100,Vector3(0.053,0.036,0.047),p[1])
			cups.motion(Vector3.UP,0.39,-1.0,move)
			for s: float in [-1.0,1.0]:
				_cloth(body,Vector3(s*0.092,0.174,0.23),0.049,0.126,p,move,1,s*0.9,"WindStrip")
				_b(body,Vector3(s*0.086,0.222,-0.144),Vector3(0.112,0.037,0.045),p[1],Vector3(0,0,s*0.57))
		"two_ply":
			_c(head,Vector3(0,0.163,0.015),Vector3(0.294,0.091,0.287),p[1])
			# The exposed roll end faces the camera; the eyes below stay visible.
			_c(head,Vector3(0,0.245,0.002),Vector3(0.192,0.271,0.192),p[4],Vector3(PI_2,0,0))
			for s: float in [-1.0,1.0]:
				_c(head,Vector3(0,0.245,s*0.139),Vector3(0.076,0.012,0.076),p[3],Vector3(PI_2,0,0))
				_cloth(head,Vector3(s*0.129,0.155,0.064),0.084,0.205,p,move,1,s*0.9,"PaperNemes")
				_b(body,Vector3(s*0.074,0.234,s*0.144),Vector3(0.168,0.078,0.050),p[1],Vector3(0,0,s*0.43))
			var tassel := _group(body,"RoyalTassel",Vector3(0,0.21,0.171))
			_prism(tassel,Vector3(0,-0.068,0),Vector3(0.095,0.127,0.035),p[2],Vector3(0,0,PI))
			tassel.motion(Vector3.BACK,0.31,0.15,move)
		"plunger_paladin":
			_c(head,Vector3(0,0.173,0.008),Vector3(0.291,0.104,0.271),p[0],Vector3.ZERO,"taper")
			_prism(head,Vector3(0,0.229,0.012),Vector3(0.056,0.088,0.158),p[1])
			for s: float in [-1.0,1.0]:
				_c(body,Vector3(s*0.195,0.288,0.004),Vector3(0.192,0.088,0.181),p[1],Vector3(0,0,-s*0.24),"taper")
				_c(body,Vector3(s*0.212,0.348,0.004),Vector3(0.031,0.079,0.031),p[2],Vector3(0,0,-s*0.24))
				_b(body,Vector3(0,0.227,s*0.154),Vector3(0.134,0.15,0.040),p[2],Vector3(0,0,0.785))
			var crest := _group(body,"PlungerStandard",Vector3(-0.110,0.205,0.195))
			_b(crest,Vector3(0,0.012,0),Vector3(0.024,0.288,0.023),p[2],Vector3(0,0,0.16))
			_c(crest,Vector3(-0.022,0.160,0),Vector3(0.115,0.059,0.113),p[1],Vector3(0,0,PI+0.16),"taper")
			crest.motion(Vector3.BACK,0.27,0.08,move)
			_cloth(body,Vector3(0.087,0.317,0.189),0.097,0.227,p,move,1,0.5,"Pennon")
	for g: Sculpt in [body,head]: g.bake()

static func apply_toilet(seat: Node3D, id: String, effects_enabled := true) -> void:
	if not is_instance_valid(seat) or seat.get_child_count() < 2: return
	var bowl := seat.get_child(0) as MeshInstance3D
	var cistern := seat.get_child(1) as MeshInstance3D
	if not bowl or not cistern: return
	_remove(seat,TOILET_SLOT)
	_forget(bowl); _forget(cistern)
	var data := Catalog.lookup(id)
	if data.is_empty() or data.kind != "toilet": return
	var p := _palette(data)
	_assign(bowl,p[0]); _assign(cistern,p[0])
	var g := _group(seat,TOILET_SLOT)
	var skin := id.trim_prefix("locker_t_")
	_hoop(g,Vector3(0,0.133,0),Vector3(0.803,0.245,1.002),p[2])
	_seat_art(g,skin,p,effects_enabled and bool(data.animated))
	g.bake()

static func _seat_art(g: Sculpt, skin: String, p: Array[Material], move: bool) -> void:
	match skin:
		"number_two":
			for side: float in [-1.0,1.0]:
				var z := 0.312+side*0.171
				_b(g,Vector3(0,0.320,z),Vector3(0.268,0.210,0.022),p[2])
				for y: float in [0.255,0.319,0.382]:
					_b(g,Vector3(0,y,z+side*0.014),Vector3(0.103,0.018,0.016),p[4])
				for j in 2:
					_b(g,Vector3((-0.046 if j == 0 else 0.046)*side,0.289+j*0.062,z+side*0.014),Vector3(0.018,0.052,0.016),p[4])
			for x: float in [-0.085,0.085]:
				_b(g,Vector3(x,0.546,0.316),Vector3(0.055,0.016,0.259),p[1])
		"terrazzo":
			var tile_inks: Array[Material] = [p[1],p[2],p[4]]
			for side: float in [-1.0,1.0]:
				for i in 9:
					var x := -0.22+0.214*(i%3)
					var y := 0.168+0.114*floori(i/3.0)+0.019*sin(i*2.1)
					var z := 0.31+side*(0.165*sqrt(maxf(0,1.0-x*x/(0.34*0.34)))+0.006)
					_prism(g,Vector3(x,y,z),Vector3(0.068+0.012*(i%2),0.042,0.020),tile_inks[(i*2+i/3)%3],Vector3(0,0,i*0.71))
			_hoop(g,Vector3(0,-0.299,0),Vector3(0.619,0.223,0.765),p[2])
		"taxi":
			for side: float in [-1.0,1.0]:
				for i in 7:
					var x := (i-3)*0.081
					var z := 0.311+side*(0.167*sqrt(maxf(0,1.0-x*x/(0.34*0.34)))+0.006)
					for j in 2:
						_b(g,Vector3(x,0.340+j*0.071,z),Vector3(0.081,0.070,0.028),p[1] if (i+j)%2==0 else p[2])
			_b(g,Vector3(0,0.562,0.314),Vector3(0.273,0.042,0.114),p[1])
			_c(g,Vector3(0,0.601,0.314),Vector3(0.213,0.074,0.104),p[2],Vector3.ZERO,"taper")
		"diner":
			for side: float in [-1.0,1.0]:
				for i in 5:
					var x := (i-2)*0.096
					var z := 0.311+side*0.154*sqrt(maxf(0,1.0-x*x/(0.34*0.34)))
					_o(g,Vector3(x,0.320,z),Vector3(0.115,0.331,0.081),p[1])
			for x: float in [-0.251,0.251]:
				_prism(g,Vector3(x,0.465,0.329),Vector3(0.087,0.256,0.219),p[2])
			_hoop(g,Vector3(0,-0.270,0),Vector3(0.61,0.208,0.759),p[1])
		"spin_cycle":
			for side: float in [-1.0,1.0]:
				var z := 0.311 + side*0.161
				_b(g,Vector3(0,0.311,z),Vector3(0.384,0.353,0.05),p[1])
				_c(g,Vector3(0,0.310,z+side*0.028),Vector3(0.240,0.034,0.240),p[4],Vector3(PI_2,0,0))
				_wheel(g,Vector3(0,0.310,z+side*0.048),0.192,p,move,"Tumbler",0.31,side)
				_b(g,Vector3(-0.071,0.450,z+side*0.029),Vector3(0.111,0.023,0.017),p[2])
				for i in 2:
					_c(g,Vector3(0.063+i*0.045,0.450,z+side*0.029),Vector3(0.028,0.021,0.028),p[4],Vector3(PI_2,0,0))
		"koi_basin":
			_c(g,Vector3(0,0.155,-0.003),Vector3(0.666,0.018,0.797),p[0])
			_hoop(g,Vector3(0,0.165,-0.003),Vector3(0.546,0.048,0.675),p[2])
			var orbit := _group(g,"GardenCircuit",Vector3(0,0.183,0))
			for i in 2:
				var a := i*PI+0.38
				var koi := _group(orbit,"Koi",Vector3(cos(a)*0.267,0,sin(a)*0.267))
				koi.rotation.y = -a
				_o(koi,Vector3(0,0,0.006),Vector3(0.055,0.035,0.138),p[1] if i==0 else p[4])
				_prism(koi,Vector3(0,0,-0.075),Vector3(0.073,0.016,0.06),p[4] if i==0 else p[1])
				_o(koi,Vector3(0,0.015,0.012),Vector3(0.049,0.015,0.039),p[4] if i==0 else p[1])
			orbit.motion(Vector3.UP,0.12,-1.0,move)
			# The wave motif on either face is readable even when occupied.
			for side: float in [-1.0,1.0]:
				for i in 3:
					var x := (i-1)*0.123
					var z := 0.31+side*(0.166*sqrt(1.0-x*x/(0.34*0.34))+0.009)
					_b(g,Vector3(x,0.307+0.019*cos(i*PI),z),Vector3(0.155,0.031,0.021),p[2],Vector3(0,0,-0.29 if i%2==0 else 0.29))
		"boiler_room":
			_hoop(g,Vector3(0,-0.066,0),Vector3(0.690,0.336,0.857),p[1])
			for side: float in [-1.0,1.0]:
				_gauge(g,Vector3(0,0.319,0.311+0.173*side),0.212,p,move if side>0 else false,side)
				for x: float in [-0.155,0.155]: _o(g,Vector3(x,0.436,0.311+0.155*side),Vector3.ONE*0.040,p[2])
			for side: float in [-1.0,1.0]:
				var x := 0.287*side
				_c(g,Vector3(x,0.380,0.328),Vector3(0.115,0.227,0.114),p[1])
				_c(g,Vector3(x,0.489,0.328),Vector3(0.131,0.038,0.133),p[2])
				var pump := _group(g,"PumpRod",Vector3(x,0.523,0.328))
				_c(pump,Vector3(0,0.021,0),Vector3(0.052,0.101,0.052),p[2])
				_c(pump,Vector3(0,0.075,0),Vector3(0.105,0.033,0.104),p[1])
				pump.motion(Vector3.ZERO,0.49,0.0,move,0.0 if side < 0 else PI,Vector3(0,0.034,0))
		"moon_hopper":
			for i in 4:
				var a := (i+0.5)*TAU/4.0
				var radial := Vector3(sin(a),0,cos(a))
				_b(g,radial*0.28+Vector3(0,-0.203,0),Vector3(0.053,0.217,0.055),p[1],Vector3(sin(a+PI_2)*-0.47,0,sin(a)*0.47))
				_c(g,radial*0.333+Vector3(0,-0.314,0),Vector3(0.138,0.050,0.143),p[2],Vector3.ZERO,"taper")
			for side: float in [-1.0,1.0]:
				_b(g,Vector3(0,0.323,0.311+0.169*side),Vector3(0.289,0.134,0.023),p[3])
				for i in 3: _o(g,Vector3((i-1)*0.077,0.323,0.311+0.186*side),Vector3(0.046,0.043,0.021),p[2] if i!=1 else p[1])
			_c(g,Vector3(0,0.573,0.317),Vector3(0.065,0.105,0.065),p[1])
			var dish := _group(g,"TrackingDish",Vector3(0,0.633,0.317))
			_c(dish,Vector3(0,0.008,-0.008),Vector3(0.285,0.061,0.205),p[2],Vector3(0.92,0,0),"taper")
			_b(dish,Vector3(0,0.034,-0.043),Vector3(0.020,0.10,0.022),p[3],Vector3(-0.58,0,0))
			dish.motion(Vector3.UP,0.19,0.89,move)
			var beacon := _group(g,"NavBeacon",Vector3(0.215,0.553,0.314))
			_b(beacon,Vector3(0,0.028,0),Vector3(0.016,0.066,0.020),p[1])
			_o(beacon,Vector3(0.027,0.062,0),Vector3(0.072,0.041,0.045),p[2])
			beacon.motion(Vector3.UP,0.32,-1.0,move)
		"crown_jewel":
			_c(g,Vector3(0,0.546,0.316),Vector3(0.589,0.080,0.296),p[1])
			for i in 8:
				var a := i*TAU/8.0
				var h := 0.15 if i%2==0 else 0.109
				_prism(g,Vector3(0.245*cos(a),0.571+h*0.40,0.316+0.130*sin(a)),Vector3(0.115,h,0.065),p[1],Vector3(0,-a,0))
				_o(g,Vector3(0.245*cos(a),0.571+h*0.90,0.316+0.130*sin(a)),Vector3.ONE*0.037,p[2])
			for side: float in [-1.0,1.0]:
				var z := 0.315+0.177*side
				_b(g,Vector3(0,0.334,z),Vector3(0.150,0.150,0.032),p[1],Vector3(0,0,PI/4))
				var gem := _group(g,"TurningEmerald",Vector3(0,0.334,z+side*0.022))
				_b(gem,Vector3.ZERO,Vector3(0.088,0.092,0.079),p[2],Vector3(0.3,0.1,0.76))
				gem.motion(Vector3.UP,0.17,-1.0,move if side>0 else false)
			for side: float in [-1.0,1.0]:
				var ribbon := _group(g,"CrownSash",Vector3(0.236*side,0.48,0.431))
				ribbon.rotation.z = 0.21*side
				_cloth(ribbon,Vector3.ZERO,0.082,0.218,p,move,1,0 if side<0 else PI,"Brocade")
		"last_roll":
			# Feed rollers read side-on; inked perforations travel WITH the
			# paper, instead of flashing a material on and off.
			for x: float in [-0.235,0.235]:
				_b(g,Vector3(x,0.531,0.322),Vector3(0.052,0.182,0.333),p[3])
			for i in 2:
				var z := 0.221+i*0.201
				var roller := _group(g,"PaperSpool",Vector3(0,0.608,z))
				_c(roller,Vector3.ZERO,Vector3(0.185,0.421,0.185),p[1],Vector3(0,0,PI_2))
				for side: float in [-1.0,1.0]:
					_c(roller,Vector3(side*0.216,0,0),Vector3(0.075,0.013,0.075),p[3],Vector3(0,0,PI_2))
				for j in 3:
					var a := j*TAU/3.0
					for k in 4:
						_b(roller,Vector3(-0.153+k*0.099,0.091*cos(a),0.091*sin(a)),Vector3(0.046,0.009,0.01),p[3],Vector3(a,0,0))
				roller.motion(Vector3.RIGHT,0.22+i*0.05,-1.0,move,i*0.8)
			for side: float in [-1.0,1.0]:
				var receipt := _group(g,"RunningReceipt",Vector3(0,0.613,0.322+side*0.178))
				_b(receipt,Vector3(0,-0.110,0),Vector3(0.280,0.230,0.022),p[1])
				for i in 3:
					_b(receipt,Vector3(0,-0.065-i*0.051,side*0.012),Vector3(0.154 if i!=2 else 0.085,0.012,0.007),p[0])
				receipt.rotation.x = side*-0.13
				receipt.motion(Vector3.RIGHT,0.32,0.13,move,0.2 if side<0 else PI)
