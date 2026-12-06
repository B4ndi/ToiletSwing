extends RefCounted
## Visual-only park architecture. Batched scenery never registers collision
## or an aim target and does not intrude on the marked flight lanes.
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
const ISLAND_Y := -8.8
const PAVERS := Color("#bcab8a")
const PAVER_JOINT := Color("#a18f73")
const TERRACE := Color("#778b77")
const LIMESTONE := Color("#baaa8c")
const BRIDGE_INK := Color("#576968")
const BRIDGE_WOOD := Color("#ad8669")

var batches: Dictionary = {}
var solid_cells: Dictionary = {}
var bridge_solids_built_separately := false

const DressingCurve := preload("res://RoundedCourseMesh.gd")
var scenery_park: Node3D

static func build(park: Node3D) -> Node3D:
	var dresser := new()
	dresser.scenery_park = park
	dresser.compose()
	island_bands(park)
	return dresser.install(park)

func add_piece(shape: String, at: Vector3, size: Vector3, tint: Color, yaw := 0.0, pitch := 0.0, roll := 0.0):
	var key := "%s:%s" % [shape, tint.to_html()]
	if not batches.has(key):
		batches[key] = {"shape": shape, "color": tint, "pieces": []}
	var transform := Transform3D(Basis.from_euler(Vector3(pitch, yaw, roll)).scaled_local(size), at)
	batches[key].pieces.append(transform)
	if not bridge_solids_built_separately:
		# Furniture is not an aim hologram: combine exact transforms into
		# coarse spatial cells rather than hundreds of per-post physics bodies.
		var cell := Vector2i(floori(at.x/70.0),floori(at.z/70.0))
		if not solid_cells.has(cell): solid_cells[cell]=[]
		solid_cells[cell].append([shape,transform])

func block(at: Vector3, size: Vector3, tint: Color, yaw := 0.0, pitch := 0.0, roll := 0.0):
	add_piece("box", at, size, tint, yaw, pitch, roll)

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
	# Scalloped splash ponds, each with an ivory lip and two water colors.
	var outline := rounded_profile(PackedVector2Array([
		Vector2(0,-27), Vector2(12,-22), Vector2(16,-11), Vector2(12,2),
		Vector2(15,15), Vector2(9,25), Vector2(-4,25), Vector2(-15,15),
		Vector2(-12,4), Vector2(-15,-10), Vector2(-11,-22)]))
	# One water surface, not two almost coplanar opaque cyan plates.
	# Real coping below it catches a missed step at the outer edge.
	var lip := DressingCurve.place(scenery_park,Vector3(x,DECK_Y+0.18,z),
		DressingCurve.extrude(outline,0.08),scenery_park.park_matte(COPING),"Splash pond lip")
	scenery_park.landscape_body(lip,lip.mesh,"fixture")
	var inner:=PackedVector2Array()
	for point in outline: inner.append(point*0.90)
	var slab:=scenery_park.cap_mesh(inner,0.0) as ArrayMesh
	var bowl:=MeshInstance3D.new();bowl.name="Scalloped splash pond"
	bowl.mesh=slab;bowl.material_override=preload("res://WaterLook.gd").surface("level2")
	bowl.set_meta("solid_fixture",true);scenery_park.add_child(bowl,true)
	bowl.position=Vector3(x,DECK_Y+0.27,z)
	var water:StaticBody3D=scenery_park.landscape_body(bowl,slab,"water")
	var bounds:=bowl.global_transform*slab.get_aabb()
	bounds.position.y-=1.5;bounds.size.y=1.5
	water.set_meta("pool_bounds",bounds)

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
		block(Vector3(x - 4.59 + i * 1.83, DECK_Y + 5.04, z), Vector3(1.825, 0.32, 10.5), COPING if i % 2 else stripe)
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
		block(at + Vector3(-19.8 + i * 3.96, 11.75, 8.37), Vector3(3.955, 0.46, 3.8), CORAL if i % 2 else COPING, 0.0, -0.16)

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

static func rounded_profile(control: PackedVector2Array) -> PackedVector2Array:
	var outline := PackedVector2Array()
	for i in control.size():
		var a := control[i]
		var b := control[(i + 1) % control.size()]
		var back := control[(i - 1 + control.size()) % control.size()]
		var ahead := control[(i + 2) % control.size()]
		for sample in 4:
			outline.append(a.cubic_interpolate(b, back, ahead, float(sample) / 4.0))
	return outline

static func pool_outline() -> PackedVector2Array:
	# Broad bends remain outside both playing lines; the asymmetric shore
	# leaves room for a deck cove and the inviting south approach plaza.
	return rounded_profile(PackedVector2Array([
		Vector2(120,-380), Vector2(224,-369), Vector2(295,-326), Vector2(320,-240),
		Vector2(312,-159), Vector2(322,-78), Vector2(305,12), Vector2(251,66),
		Vector2(120,72), Vector2(27,62), Vector2(-51,32), Vector2(-74,-32),
		Vector2(-66,-122), Vector2(-84,-210), Vector2(-71,-287), Vector2(-21,-349),
		Vector2(46,-374),
	]))

static func island_outline() -> PackedVector2Array:
	# Shift the entire pedestrian terrace behind the old southern section,
	# then flare around the tower and taper for both sides of the race bend.
	return rounded_profile(PackedVector2Array([
		Vector2(120,-240), Vector2(145,-222), Vector2(162,-189), Vector2(172,-138),
		Vector2(171,-108), Vector2(164,-82), Vector2(146,-62), Vector2(120,-53),
		Vector2(95,-58), Vector2(77,-77), Vector2(70,-107), Vector2(74,-144),
		Vector2(79,-179), Vector2(92,-215), Vector2(105,-233),
	]))

static func lookout_outline() -> PackedVector2Array:
	return rounded_profile(PackedVector2Array([
		Vector2(120,-312), Vector2(138,-308), Vector2(144,-300), Vector2(137,-292),
		Vector2(120,-288), Vector2(104,-292), Vector2(97,-300), Vector2(103,-308),
	]))

static func loop_point(point: Vector2, center: Vector2, offset: float) -> Vector2:
	return point + (point - center).normalized() * offset

static func turf_mesh(outline: PackedVector2Array, y: float, center: Vector2, inside: float, outside: float) -> ArrayMesh:
	var outer := SurfaceTool.new()
	outer.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in outline.size():
		var a := loop_point(outline[i], center, inside)
		var b := loop_point(outline[(i + 1) % outline.size()], center, inside)
		var c := loop_point(outline[(i + 1) % outline.size()], center, outside)
		var d := loop_point(outline[i], center, outside)
		for p in [a,c,b,a,d,c]:
			outer.set_normal(Vector3.UP)
			outer.add_vertex(Vector3(p.x,y,p.y))
	return outer.commit()

static func ribbon(park: Node3D, outline: PackedVector2Array, y: float, center: Vector2, inside: float, outside: float, color: Color, label_text: String):
	var model := MeshInstance3D.new()
	model.name = label_text
	model.mesh = turf_mesh(outline, y, center, inside, outside)
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	model.material_override = material
	model.set_meta("solid_fixture", true)
	model.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	park.add_child(model)

static func island_bands(park: Node3D):
	var pool := pool_outline()
	var pool_center := Vector2(120,-145)
	ribbon(park, pool, -14.36, pool_center, 0.0, 72.0, Color("#8c9a76"), "Curved planted shore")
	ribbon(park, pool, -14.17, pool_center, 0.0, 28.0, Color("#beaa88"), "Curved bank promenade")
	ribbon(park, pool, -14.04, pool_center, -0.32, 2.2, Color("#dbccaa"), "Continuous pool coping")
	for spec in [[island_outline(),Vector2(120,-143)],[lookout_outline(),Vector2(120,-300)]]:
		var outline: PackedVector2Array = spec[0]
		var center: Vector2 = spec[1]
		ribbon(park, outline, -14.6, center, -0.65, 2.0, Color("#bcac89"), "Island seawall foot")
		ribbon(park, outline, -14.94, center, 2.0, 4.2, Color("#4e9596"), "Shallow water rim")
		ribbon(park, outline, ISLAND_Y + 0.07, center, -2.05, 0.05, Color("#d7c5a2"), "Terrace coping")

func curved_rail(outline: PackedVector2Array, center: Vector2, omit_front := false):
	for i in outline.size():
		var a := loop_point(outline[i],center,-1.14)
		var b := loop_point(outline[(i + 1) % outline.size()],center,-1.14)
		var mid := (a+b)*0.5
		if omit_front and mid.y > -57.0 and absf(mid.x - 120.0) < 8.5: continue
		var along := b-a
		var yaw := atan2(along.x, along.y)
		for height in [0.58,1.42]:
			block(Vector3(mid.x,ISLAND_Y+height,mid.y),Vector3(0.18,0.14,along.length()+0.09),BRIDGE_INK,yaw)
		if i % 2 == 0:
			block(Vector3(a.x,ISLAND_Y+0.7,a.y),Vector3(0.24,1.47,0.24),BRIDGE_INK)

func shade_pocket(x: float, z: float, shade: Color):
	# The pavilion sits between the central walk and the planted perimeter.
	for ox in [-3.45, 3.45]:
		for oz in [-4.4, 4.4]:
			block(Vector3(x + ox, ISLAND_Y + 2.2, z + oz), Vector3(0.30, 4.4, 0.30), BRIDGE_INK)
	for piece in 6:
		block(Vector3(x - 3.63 + piece * 1.45, ISLAND_Y + 4.39, z),
			Vector3(1.445, 0.34, 9.8), COPING if piece % 2 == 0 else shade)
	for side in [-1.0, 1.0]:
		block(Vector3(x + side * 2.24, ISLAND_Y + 0.64, z), Vector3(1.25, 0.21, 4.15), BRIDGE_WOOD)
		for oz in [-1.3, 1.3]:
			block(Vector3(x + side * 2.24, ISLAND_Y + 0.28, z + oz), Vector3(0.93, 0.62, 0.36), BRIDGE_INK)

func path_band(knots:PackedVector3Array, width:float, color:Color, title:String):
	var points:=DressingCurve.sample_line(knots,8)
	var left:=PackedVector3Array(); var right:=PackedVector3Array()
	for i in points.size():
		var d := points[mini(i+1,points.size()-1)] - points[maxi(i-1,0)]
		var axis := Vector3(d.z,0,-d.x).normalized()
		left.append(points[i]+axis*width*0.5)
		right.append(points[i]-axis*width*0.5)
	var st:=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(points.size()-1):
		for v in [left[i],left[i+1],right[i+1],left[i],right[i+1],right[i]]:
			st.set_normal(Vector3.UP);st.add_vertex(v)
	var mesh:=MeshInstance3D.new()
	mesh.name=title;mesh.mesh=st.commit()
	var paint:=StandardMaterial3D.new();paint.albedo_color=color
	paint.cull_mode=BaseMaterial3D.CULL_DISABLED;paint.roughness=0.88
	mesh.material_override=paint;mesh.set_meta("solid_fixture",true)
	scenery_park.add_child(mesh,true)

func walking_island():
	curved_rail(island_outline(), Vector2(120,-143), true)
	curved_rail(lookout_outline(), Vector2(120,-300))
	# The real walking route sweeps *around* tower feet, rather than
	# an apron spanning through the lift shaft, flowerbeds and shade roofs.
	var y:=ISLAND_Y+0.035
	path_band(PackedVector3Array([Vector3(120,y,-54),Vector3(125,y,-74),
		Vector3(145,y,-88),Vector3(152,y,-110),Vector3(149,y,-141),
		Vector3(136,y,-165),Vector3(121,y,-180),Vector3(115,y,-203),Vector3(120,y,-228)]),
		7.0,Color("#c99d7f"),"Curving promenade")
	for spec in [[92,-165],[110,-187],[129,-201],[154,-133],[123,-74]]:
		var x:=float(spec[0]);var z:=float(spec[1])
		add_piece("planter",Vector3(x,ISLAND_Y+0.37,z),Vector3(6.8,0.74,5.7),LIMESTONE)
		for j in 3:
			var a:=TAU*j/3
			add_piece("leaf",Vector3(x+1.4*cos(a),ISLAND_Y+1.03,z+1.1*sin(a)),Vector3(2.8,1.5,2.75),LEAF[j])
	# Independent pockets off the path; the former pair sat on tower columns.
	for spec in [[91,-152,CORAL],[135,-179,SEAFOAM]]:
		var x:=float(spec[0]);var z:=float(spec[1])
		add_piece("trunk",Vector3(x,ISLAND_Y+2.4,z),Vector3(0.54,4.8,0.54),DARK_TEAL)
		add_piece("canopy_even",Vector3(x,ISLAND_Y+4.35,z),Vector3(12.2,2.15,12.2),COPING)
		add_piece("canopy_odd",Vector3(x,ISLAND_Y+4.35,z),Vector3(12.2,2.15,12.2),spec[2])
		for side in [-1.0,1.0]: lounge(Vector3(x+side*2.45,ISLAND_Y,z),side*0.27,spec[2])
	for j in 3:
		var x:=113.0+6.9*j
		add_piece("planter",Vector3(x,ISLAND_Y+0.34,-300),Vector3(6.1,0.72,6.1),LIMESTONE)
		add_piece("leaf",Vector3(x,ISLAND_Y+1.25,-300),Vector3(4.5,2.1,4.9),LEAF[j])

func hard_box(at:Vector3,size:Vector3,title:String):
	var body:=StaticBody3D.new()
	body.name=title; body.add_to_group("fixture");scenery_park.add_child(body,true)
	body.position=at
	var shape:=BoxShape3D.new();shape.size=size
	var col:=CollisionShape3D.new();col.shape=shape;body.add_child(col)

func pedestrian_bridge():
	# A low, slightly arched timber crossing. One true solid deck and one
	# true solid parapet per span; their top follows the same rendering curve.
	# The shore side meets a wide, gently graded landing, not a stair stack.
	var z0:=-55.0;var z1:=88.0
	var y0:=ISLAND_Y+0.05;var y1:=DECK_Y+0.05
	var n:=18
	for i in n:
		var a:=float(i)/n;var b:=float(i+1)/n
		var za:=lerpf(z0,z1,a);var zb:=lerpf(z0,z1,b)
		var ya:=lerpf(y0,y1,a)+2.5*sin(PI*a)
		var yb:=lerpf(y0,y1,b)+2.5*sin(PI*b)
		var dy:=yb-ya;var dz:=zb-za
		var pitch:=-atan2(dy,dz)
		var top:=Vector3(120,(ya+yb)/2,(za+zb)/2)
		var normal:=Vector3(0,cos(pitch),sin(pitch))
		var center:=top-normal*0.36
		var extent:=sqrt(dy*dy+dz*dz)
		var solid:=StaticBody3D.new();solid.name="Timber bridge span";solid.add_to_group("fixture");scenery_park.add_child(solid,true)
		solid.position=center;solid.rotation.x=pitch
		var shape:=BoxShape3D.new();shape.size=Vector3(10.6,0.72,extent+0.006)
		var col:=CollisionShape3D.new();col.shape=shape;solid.add_child(col)
		block(center,shape.size,BRIDGE_WOOD if i%2==0 else Color("#b99572"),0,pitch)
		for side in [-1.0,1.0]:
			var x:float=side*5.05
			var railtop:=top+Vector3(x,1.5,0)
			block(railtop,Vector3(0.26,0.24,extent+0.02),BRIDGE_INK,0,pitch)
			# An open railing, not a solid rectangular invisible wall.
			var railshape:=BoxShape3D.new();railshape.size=Vector3(0.26,0.24,extent)
			var railcol:=CollisionShape3D.new();railcol.shape=railshape;solid.add_child(railcol)
			railcol.global_position=railtop
			if i%2==0:
				block(Vector3(120+x,ya+0.72,za),Vector3(0.43,1.48,0.43),LIMESTONE)
		if i in [2,8,14]:
			for x in [116.5,123.5]:
				var h := maxf(0.0,ya+15.2-0.7)
				if h<=0.1: continue
				var pos:=Vector3(x,-15.2+h/2,za)
				var dims:=Vector3(1.8,h,2.2)
				block(pos,dims,LIMESTONE);hard_box(pos,dims,"Bridge pier")
func compose():
	walking_island()
	bridge_solids_built_separately = true
	pedestrian_bridge()
	bridge_solids_built_separately = false
	# Furniture follows the banks, never an art-only rectangle on the water.
	for side in [-1.0, 1.0]:
		for i in 10:
			var depth := -327.0 + i * 37.0 + sin(i * 2.3) * 5.5
			var x: float = -116.0 if side < 0.0 else 356.0
			tree(x + side * (5.0 + 3.9 * (i % 3)), depth, i + int(side > 0), 1.06 + 0.10 * (i % 4))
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

	for i in range(11):
		tree(-55 + i * 34.5, -406.0 - (i % 3) * 4.1, i + 2, 1.01 + 0.16 * (i % 4))
	bathhouse(-30, -383)
	umbrella(18, -379, SEAFOAM)
	cabana(188, -382, CORAL)
	kiosk(100, -384, CORAL, 1.0)
	# A small end plaza, clear of the start and finish pads (both are near z=0).

	for i in range(8):
		tree(-10 + i * 37.0, 103, i, 0.85 + 0.15 * (i % 4))
	kiosk(144, 89, SEAFOAM, -1.0)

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
	if kind == "planter":
		var planter:=CylinderMesh.new()
		planter.radial_segments=12;planter.rings=0
		planter.bottom_radius=0.46;planter.top_radius=0.50;planter.height=1.0
		return planter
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
	var shape_faces:Dictionary={}
	for cell in solid_cells:
		var faces:=PackedVector3Array()
		for pair in solid_cells[cell]:
			var kind:String=pair[0];var xform:Transform3D=pair[1]
			if not shape_faces.has(kind): shape_faces[kind]=shape_mesh(kind).get_faces()
			var local:PackedVector3Array=shape_faces[kind]
			for v in local: faces.append(xform*v)
		if faces.is_empty():continue
		var shell:=ConcavePolygonShape3D.new();shell.backface_collision=true;shell.set_faces(faces)
		var hard:=StaticBody3D.new();hard.name="DeckFurniture_%d_%d"%[cell.x,cell.y]
		hard.add_to_group("fixture");layer.add_child(hard)
		var hit:=CollisionShape3D.new();hit.shape=shell;hard.add_child(hit)
	return layer

## Three nested bands of coastal headland surround the attraction. Render and
## collision share every triangle. They hide the rectangular end of the world
## without a roof or an invisible fence across the usable pool.
static func build_headland(park, outline:PackedVector2Array) -> void:
	var center := Vector2(120,-145)
	var ring:Array[PackedVector3Array]=[]
	var colours:=[Color("#89a58a"),Color("#739586"),Color("#718c7e"),Color("#749688"),Color("#709287")]
	for tier in range(6):
		var line:=PackedVector3Array()
		for i in outline.size():
			var t:=TAU*i/float(outline.size())
			var ridge:=0.50+0.29*sin(t*5.0+0.65)+0.14*cos(t*8.0-0.8)+0.065*sin(t*13.0)
			var spread:=sin(3*t+0.3)*11.0+cos(6*t+1.2)*4.7
			var reach:float=[71.8,104.0+spread,142.0+spread,191.0+spread,265.0,1340.0][tier]
			var elevation:float=[-14.36,-3.2+ridge*11.0,17.0+ridge*25.0,
				31.0+ridge*50.0,19.0+ridge*25.0,18.0+ridge*10.0][tier]
			var p:=loop_point(outline[i],center,reach)
			line.append(Vector3(p.x,elevation,p.y))
		ring.append(line)
	var st:=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for j in range(ring.size()-1):
		for i in outline.size():
			var k:=(i+1)%outline.size()
			var verts:=[ring[j][i],ring[j+1][i],ring[j+1][k],ring[j][i],ring[j+1][k],ring[j][k]]
			for h in [0,3]:
				var n:Vector3=-(verts[h+1]-verts[h]).cross(verts[h+2]-verts[h]).normalized()
				if n.y<0: n=-n
				var col:Color=colours[j].lightened(0.025*sin(float(i*7+j*4))+0.03)
				for idx in [h,h+1,h+2]:
					st.set_normal(n);st.set_color(col);st.add_vertex(verts[idx])
	var mesh:=st.commit()
	var model:=MeshInstance3D.new();model.mesh=mesh;model.name="Coastal park headland"
	var mat:=StandardMaterial3D.new();mat.vertex_color_use_as_albedo=true;mat.vertex_color_is_srgb=true
	mat.roughness=0.96;mat.cull_mode=BaseMaterial3D.CULL_DISABLED;mat.specular_mode=BaseMaterial3D.SPECULAR_DISABLED
	model.material_override=mat;model.set_meta("solid_fixture",true)
	park.add_child(model)
	park.landscape_body(model,mesh,"break_floor")
