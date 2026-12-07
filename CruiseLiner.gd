extends RefCounted
## Art shell for the Cruise Ship. The playable port route runs alongside the
## hull; its existing recovery decks and catches remain separately authored.
const SHIP_CONTACT_LAYER := 1 << 12
const Form := preload("res://RoundedCourseMesh.gd")
const WHITE := Color("#eee5cd")
const SHADE := Color("#b2c3c0")
const NAVY := Color("#1c405a")
const INK := Color("#183243")
const GLASS := Color("#325e72")
const TEAK := Color("#886c51")
const WEATHER_Y := -12.2
const TERRACOTTA := Color("#ad4d41")
const RESCUE := Color("#e38044")
const GOLD := Color("#d1ae67")
const WATER := Color("#2caaa8")
const POOL_LIP := Color("#b4d9b9")

var ship: Node3D
var hull := PackedVector3Array()
var panels := {}
var palette := {}

static func build(course: Node3D):
	var liner := new()
	liner.ship = Node3D.new()
	liner.ship.name = "SS Royal Flush"
	course.player.collision_mask |= SHIP_CONTACT_LAYER
	course.add_child(liner.ship)
	liner.make_hull()
	liner.make_cabins()
	liner.make_wheelhouse()
	liner.make_lifeboats()
	liner.make_sundeck()
	liner.make_foredeck()
	liner.flush_panels()

func paint(tint: Color) -> StandardMaterial3D:
	if not palette.has(tint):
		var mat := StandardMaterial3D.new()
		mat.albedo_color = tint
		mat.roughness = 0.83
		mat.metallic_specular = 0.21
		palette[tint] = mat
	return palette[tint]

func body(label: String, pos: Vector3, size: Vector3, radius: float, tint: Color) -> MeshInstance3D:
	return Form.place(ship, pos, Form.prism(size, radius), paint(tint), label)

func contact(model: MeshInstance3D, kind := "break_floor"):
	# Real contour contact for the rider, not a new plunger target.
	var solid := StaticBody3D.new()
	solid.collision_layer = SHIP_CONTACT_LAYER
	solid.collision_mask = 0
	solid.add_to_group(kind)
	model.add_child(solid)
	var collider := CollisionShape3D.new()
	var shape := model.mesh.create_trimesh_shape()
	shape.backface_collision = true
	collider.shape = shape
	solid.add_child(collider)

func panel(pos: Vector3, size: Vector3, tint: Color, rotation := Basis.IDENTITY):
	if not panels.has(tint): panels[tint] = []
	panels[tint].append(Transform3D(rotation.scaled_local(size), pos))

func flush_panels():
	for tint: Color in panels:
		var batch := MultiMesh.new()
		var unit := BoxMesh.new()
		unit.material = paint(tint)
		batch.mesh = unit
		batch.transform_format = MultiMesh.TRANSFORM_3D
		batch.instance_count = panels[tint].size()
		for i in batch.instance_count:
			batch.set_instance_transform(i,panels[tint][i])
		var dressing := MultiMeshInstance3D.new()
		dressing.multimesh = batch
		ship.add_child(dressing)

func tube(label: String, a: Vector3, b: Vector3, base: float, top: float, tint: Color):
	var cyl := CylinderMesh.new()
	cyl.top_radius = top
	cyl.bottom_radius = base
	cyl.height = a.distance_to(b)
	cyl.radial_segments = 20
	var model := Form.place(ship,(a+b)*0.5,cyl,paint(tint),label)
	model.basis = Basis(Quaternion(Vector3.UP,(b-a).normalized()))
	return model

func hull_point(at: Vector3, side: float, y: float, flare: float) -> Vector3:
	return Vector3(at.x + side*at.y*flare,y,at.z)

func make_hull():
	# Stations are centre X, beam half-width, longitudinal Z.
	var stations := PackedVector3Array([
		Vector3(10,0.18,37),Vector3(10,22,34),Vector3(11,35,25),Vector3(12,42,8),
		Vector3(13,45,-22),Vector3(13,45,-80),Vector3(14,44,-145),Vector3(15,43,-213),
		Vector3(21,33,-279),Vector3(22,32,-339),Vector3(15,29,-381),
		Vector3(5,26,-411),Vector3(2,18,-432),Vector3(0,8,-449),Vector3(0,0.25,-461)])
	hull = Form.sample_line(stations,6)
	for band in [[-20.0,-16.7,0.68,0.89,TERRACOTTA],[-16.7,-13.25,0.89,0.97,NAVY],
			[-13.25,WEATHER_Y,0.97,1.0,WHITE]]:
		var strip := SurfaceTool.new()
		strip.begin(Mesh.PRIMITIVE_TRIANGLES)
		for side: float in [-1.0,1.0]:
			for i in range(hull.size()-1):
				var a := hull[i]
				var b := hull[i+1]
				var start := hull_point(a,side,band[0],band[2])
				var end := hull_point(b,side,band[0],band[2])
				var top_end := hull_point(b,side,band[1],band[3])
				var top_start := hull_point(a,side,band[1],band[3])
				quad(strip,start,end,top_end,top_start,side < 0)
		var mat := paint(band[4]).duplicate() as StandardMaterial3D
		mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		strip.index()
		strip.generate_normals()
		contact(Form.place(ship,Vector3.ZERO,strip.commit(),mat,"Continuous hull belt"))
	# A lower weather deck is continuous and solid. The elevated recovery
	# terraces stay distinct, and a real strip of sea remains beside the arm.
	var deck := SurfaceTool.new()
	deck.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(hull.size()-1):
		var a := hull[i]
		var b := hull[i+1]
		quad(deck,hull_point(a,-1,WEATHER_Y,1),hull_point(a,1,WEATHER_Y,1),
			hull_point(b,1,WEATHER_Y,1),hull_point(b,-1,WEATHER_Y,1),true)
	deck.generate_normals()
	contact(Form.place(ship,Vector3.ZERO,deck.commit(),paint(TEAK),"Continuous weather deck"))
	for side: float in [-1.0,1.0]:
		var balustrade := SurfaceTool.new()
		balustrade.begin(Mesh.PRIMITIVE_TRIANGLES)
		for i in range(0,hull.size()-1,2):
			var a := hull_point(hull[i],side,WEATHER_Y+1.65,0.985)
			var b := hull_point(hull[mini(i+2,hull.size()-1)],side,WEATHER_Y+1.65,0.985)
			quad(balustrade,a,b,b-Vector3.UP*0.18,a-Vector3.UP*0.18,side < 0)
			if i % 4 == 0: panel(a-Vector3.UP*0.88,Vector3(0.16,1.72,0.16),WHITE)
		var rail := paint(WHITE).duplicate() as StandardMaterial3D
		rail.cull_mode = BaseMaterial3D.CULL_DISABLED
		balustrade.generate_normals()
		Form.place(ship,Vector3.ZERO,balustrade.commit(),rail,"Weather deck railing")

func quad(st: SurfaceTool,a: Vector3,b: Vector3,c: Vector3,d: Vector3,reverse := false):
	for point: Vector3 in ([a,c,b,a,d,c] if reverse else [a,b,c,a,c,d]):
		st.add_vertex(point)

func make_cabins():
	# The profile steps as a ship does: broad low promenade, narrow cabins,
	# then a short upper observation deck leaving a genuine foredeck.
	var terraces := [
		[35.0,-156.0,43.0,339.0,WEATHER_Y,2.0],
		[34.0,-154.0,37.0,313.0,2.0,9.0],
		[33.8,-156.0,35.0,289.0,9.0,16.0],
		[36.0,-160.0,29.4,259.0,16.0,23.0],
		[37.0,-167.0,23.2,222.0,23.0,29.4]]
	for t in terraces:
		var x: float = t[0]
		var z: float = t[1]
		var width: float = t[2]
		var length: float = t[3]
		var low: float = t[4]
		var high: float = t[5]
		var radius := width*0.47
		contact(body("Passenger deck",Vector3(x,(low+high)*0.5,z),Vector3(width,high-low,length),radius,WHITE), "fixture")
		contact(body("Wraparound promenade lip",Vector3(x,high-0.24,z),Vector3(width+2.1,0.55,length+2.1),radius+1.0,WHITE))
		for side: float in [-1.0,1.0]:
			var mid := (low+high)*0.5
			var from := z-length*0.5+radius+1.2
			var to := z+length*0.5-radius-1.2
			var glass_x := x+side*(width*0.5+0.045)
			panel(Vector3(glass_x,mid,(from+to)*0.5),Vector3(0.22,(high-low)*0.54,to-from),GLASS)
			for slot in range(ceili(from+2.0),floori(to-1.0),7):
				panel(Vector3(glass_x+side*0.10,mid,slot),Vector3(0.10,(high-low)*0.54,0.32),SHADE)
			if low > 1 and high < 29:
				var rail_x := x+side*(width*0.5+0.72)
				panel(Vector3(rail_x,high+0.68,(from+to)*0.5),Vector3(0.18,0.16,to-from),GOLD)
				# Batched rail uprights actually sit on the overhanging deck lip.
				var intervals := ceili((to-from)/5.6)
				for k in intervals+1:
					panel(Vector3(rail_x,high+0.34,lerpf(from,to,float(k)/intervals)),Vector3(0.14,0.67,0.14),WHITE)

func make_wheelhouse():
	contact(body("Forward bridge",Vector3(32.2,32.8,-286),Vector3(36,7.0,26),11.8,WHITE))
	body("Panoramic bridge windows",Vector3(32.2,34.2,-286.5),Vector3(36.4,2.15,25.9),11.8,INK)
	contact(body("Bridge brow",Vector3(32.2,36.65,-286.5),Vector3(38.7,0.65,27.7),12.3,WHITE))
	for x in [27.3,30.6,33.9,37.2]:
		panel(Vector3(x,34.2,-299.48),Vector3(0.23,2.17,0.12),WHITE)
	for side: float in [-1.0,1.0]:
		contact(body("Bridge wing",Vector3(32.2+side*19.35,31.1,-285.2),Vector3(6.7,1.3,8.0),2.9,WHITE))
	tube("Radar mast",Vector3(33,36.6,-281),Vector3(33,48,-281),0.53,0.33,NAVY)
	tube("Radar yard",Vector3(29.3,44.2,-281),Vector3(36.7,44.2,-281),0.22,0.22,WHITE)
	body("Radar bar",Vector3(33,47.95,-281),Vector3(8.2,0.45,1.27),0.4,WHITE)
	for x in [25.7,40.2]:
		var orb := SphereMesh.new()
		orb.radial_segments = 16
		orb.rings = 8
		Form.place(ship,Vector3(x,37.2,-286),orb,paint(WHITE),"Satellite dome").scale = Vector3.ONE*4.2

func make_lifeboats():
	# Raised orange tenders are prominent from the ride's port camera.
	for side: float in [-1.0,1.0]:
		var row := 35.3 + side*20.7
		for z in [-58.0,-83.0,-108.0,-133.0,-158.0,-183.0,-208.0,-233.0]:
			# Recess the last port tender in its own berth. The existing
			# sheltered glide physically crossed its former outboard belly.
			var x := row + (4.4 if side < 0.0 and z < -230.0 else 0.0)
			var oval := SphereMesh.new()
			oval.radial_segments = 18
			oval.rings = 9
			var raft := Form.place(ship,Vector3(x,6.6,z),oval,paint(RESCUE),"Enclosed lifeboat")
			raft.scale = Vector3(7.5,4.8,17.2)
			# The real tender shell is a rider contact, not a plunger target.
			# Bake the oval scale into the hull vertices so the static body's
			# transform is not nonuniform and follows the sculpted face.
			var shell := StaticBody3D.new()
			shell.name = "SolidTenderHull"
			ship.add_child(shell,true)
			shell.position = raft.position
			shell.collision_layer = SHIP_CONTACT_LAYER
			shell.collision_mask = 0
			shell.add_to_group("break_floor")
			var hull_shape := ConcavePolygonShape3D.new()
			var triangles := raft.mesh.get_faces()
			for t in triangles.size(): triangles[t] *= raft.scale
			hull_shape.set_faces(triangles)
			hull_shape.backface_collision = true
			var sculpted := CollisionShape3D.new()
			sculpted.shape = hull_shape
			shell.add_child(sculpted)
			var cabin := body("Lifeboat cabin",Vector3(x,8.43,z),Vector3(5.0,1.35,10.7),2.18,RESCUE.lightened(0.22))
			contact(cabin)
			for dz in [-3.0,0.0,3.0]:
				panel(Vector3(x+side*2.54,8.44,z+dz),Vector3(0.21,0.59,1.45),INK)
			for dz in [-5.8,5.8]:
				var hook := Vector3(x,9.0,z+dz)
				var shoulder := hook + Vector3(0,2.5,0)
				tube("Davit suspension",hook,shoulder,0.13,0.13,INK)
				tube("Davit arm",shoulder,shoulder+Vector3(-side*4.3,-1.55,0),0.25,0.29,WHITE)

func make_sundeck():
	contact(body("Sundeck",Vector3(37,29.55,-140),Vector3(24,0.75,163),11.6,TEAK))
	contact(body("Sundeck splash pool coping",Vector3(37,29.99,-100),Vector3(15.8,0.48,26),7,POOL_LIP))
	contact(body("Sundeck splash pool",Vector3(37,30.24,-100),Vector3(13.1,0.18,23),6.2,WATER))
	for x in [29.6,44.4]:
		for z in [-116.0,-109.0,-94.0,-87.0]:
			panel(Vector3(x,30.09,z),Vector3(1.32,0.30,3.8),WHITE,Basis(Vector3.UP,PI*0.17))
	for z in [-174.0,-203.0]:
		var root := Vector3(37,29.52,z)
		var chimney := root + Vector3(0,13.7,3.4)
		tube("Raked funnel",root,chimney,5.7,4.65,TERRACOTTA)
		tube("Black funnel top",chimney-Vector3(0,0.3,0.08),chimney+Vector3(0,2.6,0.65),4.76,4.58,NAVY)
		tube("Funnel collar",chimney-Vector3(0,3.5,0.87),chimney-Vector3(0,2.3,0.59),4.96,4.89,WHITE)

func make_foredeck():
	# The finish remains at the bow and now lands on a visible raised deck
	# connected to the hull. Set back its inboard end: the low port route
	# rises from below weather-deck height immediately before the bow.
	contact(body("Raised foredeck",Vector3(2,(WEATHER_Y-0.08)*0.5,-424.8),Vector3(28,-WEATHER_Y-0.08,28.4),12.4,WHITE))
	contact(body("Foredeck teak margin",Vector3(2,-0.08,-424.8),Vector3(28.35,0.12,28.7),12.6,TEAK))
	tube("Bow jackstaff",Vector3(0,WEATHER_Y,-451),Vector3(0,4.2,-451),0.15,0.10,WHITE)
	panel(Vector3(1.3,3.25,-451),Vector3(2.5,1.1,0.09),TERRACOTTA)
	for side: float in [-1.0,1.0]:
		tube("Foredeck capstan",Vector3(side*9,0,-418),Vector3(side*9,1.2,-418),0.95,1.11,NAVY)
	for side: float in [-1.0,1.0]:
		var nameplate := Label3D.new()
		nameplate.text = "ROYAL FLUSH"
		nameplate.font_size = 143
		nameplate.pixel_size = 0.016
		nameplate.modulate = Color("#f4e6c3")
		nameplate.outline_size = 0
		nameplate.position = Vector3(6+side*27.74,-13.43,-405)
		nameplate.rotation.y = side*PI*0.43
		ship.add_child(nameplate)
