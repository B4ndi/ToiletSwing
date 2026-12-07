extends RefCounted
const ScenicBatch := preload("res://prototypes/CourseScenicBatch.gd")
## Clocktower setting. Catch motion and collision are owned by the course.
const BRICK := Color("#835f5a")
const BASE := Color("#4c4653")
const SHADOW := Color("#3b3745")
const STONE := Color("#bc8c71")
const EDGE := Color("#daae89")
const GOLD := Color("#c89252")
const LIT := Color("#ffcd8a")
const CLOCK := Color("#ffe1ac")
const TEAL := Color("#486c71")

static func decorate(game: Node3D, spec: Dictionary) -> void:
	var art := Node3D.new()
	art.name = "Clockworks and hillside town"
	game.add_child(art)
	var goal: Vector3 = spec.get("goal", Vector3(-16, 9, -210))
	var ground: float = spec.get("floor_y", -17.0)
	var drum: Vector3 = spec.get("clock_drum", Vector3(49, 1, -193))
	var radius: float = spec.get("clock_drum_radius", 29.0)
	var catches: Array = spec.get("reach_targets", [])
	_town_terrain(art, ground)
	_courtyard_walk(art, spec.get("route_points", []), ground)
	# Distinct approaches: smaller workshop gears, a monumental 3-sided dial,
	# then an open copper belfry, not rows of distant repeated towers.
	_workshop(game, art, ground)
	_drum_dressing(game, art, drum, radius, ground)
	for i in range(catches.size()):
		var rec: Array = catches[i]
		var p: Vector3 = rec[1]
		var size: Vector3 = rec[2]
		if i < 4:
			_workshop_grip(game, art, p, size, i)
		else:
			_drum_grip(game, art, p, size, drum, radius, i)
	_belfry_atop(game, art, drum, radius, ground)
	_end_clock(game, art, goal, ground, 40.0)
	_finish_side(game, art, goal, ground)
	_surrounding_town(game, art, drum, ground)
	_distant_rooftops(art, ground)
	preload("res://prototypes/VenueShell.gd").install(game,[art])
	_batched_stone(art)
	if spec.has("bell_pull") and spec.has("bell_hatch"):
		_interactive_bell(game, spec)

# Rolling terrain and paving are also the collision surface, not a hidden rectangular floor.
static func _town_terrain(parent: Node3D, ground: float) -> void:
	var terrain := SurfaceTool.new()
	terrain.begin(Mesh.PRIMITIVE_TRIANGLES)
	var c := Vector3(22, ground - 0.30, -125)
	var outline := PackedVector3Array([
		Vector3(-142,ground-4,55),Vector3(-167,ground-3,-8),Vector3(-153,ground-4,-74),
		Vector3(-170,ground-5,-151),Vector3(-125,ground-4,-231),Vector3(-64,ground-3,-278),
		Vector3(8,ground-4,-300),Vector3(105,ground-5,-304),Vector3(183,ground-4,-265),
		Vector3(221,ground-3,-190),Vector3(214,ground-3,-119),Vector3(171,ground-4,-54),
		Vector3(118,ground-4,16),Vector3(35,ground-5,48),Vector3(-50,ground-5,38)])
	for i in range(outline.size()):
		terrain.add_vertex(c)
		terrain.add_vertex(outline[i])
		terrain.add_vertex(outline[(i + 1) % outline.size()])
	terrain.generate_normals()
	var m := MeshInstance3D.new()
	m.name = "Low irregular town hillside"
	m.mesh = terrain.commit()
	var material := StandardMaterial3D.new()
	material.albedo_color = Color("#6d6664")
	material.roughness = 1.0
	m.material_override = material
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.set_meta("solid_fixture", true)
	parent.add_child(m)

static func _courtyard_walk(parent: Node3D, points: Array, ground: float) -> void:
	# The cobbled strip tracks the actual bent path and helps the
	# player see the curve around the clock without suggesting a grabbable rail.
	if points.size() < 2: return
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(points.size() - 1):
		var a: Vector3 = points[i]
		var b: Vector3 = points[i+1]
		a.y = ground - 0.05
		b.y = ground - 0.05
		var direction := Vector3(b.x-a.x,0,b.z-a.z).normalized()
		var side := Vector3(-direction.z,0,direction.x)
		var w0 := 7.0 + 1.4*sin(float(i)*1.3)
		var w1 := 7.0 + 1.4*sin(float(i+1)*1.3)
		var v := [a-side*w0,a+side*w0,b+side*w1,b-side*w1]
		for n: int in [0,1,2,0,2,3,0,2,1,0,3,2]:
			st.add_vertex(v[n])
	st.generate_normals()
	var mesh := MeshInstance3D.new()
	mesh.name = "Winding town square paving"
	mesh.mesh = st.commit()
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color("#87746e")
	mat.roughness = 1.0
	mesh.material_override = mat
	mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mesh.set_meta("solid_fixture", true)
	parent.add_child(mesh)

static func _finish_side(game: Node3D, parent: Node3D, goal: Vector3, ground: float) -> void:
	# Seen from the rider's eastward approach: label the side of the clock
	# house, not just the front facing away from the final turn.
	var side_x := goal.x + 12.6
	var z := goal.z - 21.8
	_dial(game,parent,Vector3(side_x, goal.y+11.4, z),5.2,PI/2,true,0.3)
	for dz: float in [-5.0,5.0]:
		_box(game,parent,Vector3(side_x+0.15,goal.y+1.0,z+dz),Vector3(0.18,6.0,1.5),EDGE)
		_box(game,parent,Vector3(side_x+0.23,goal.y+1.0,z+dz),Vector3(0.20,2.0,0.8),LIT.darkened(0.15))

static func _workshop(game: Node3D, parent: Node3D, ground: float) -> void:
	# The open timber gantry tells players this is an outdoor clockworks,
	# while framing both the moving weight and its steady alternative.
	for x: float in [-22, 22]:
		_beam(game,parent,Vector3(x,ground,-76),Vector3(x,43,-76),1.7,BRICK)
		_beam(game,parent,Vector3(x,38,-76),Vector3(0,38,-76),1.0,BASE)
		_beam(game,parent,Vector3(x,36,-76),Vector3(x*0.66,42,-76),0.65,GOLD)
	# A shared axle and two stays fasten the gears to the open gantry.
	_beam(game,parent,Vector3(0,38,-76),Vector3(0,43,-81.4),0.95,BASE)
	_beam(game,parent,Vector3(-7.5,38,-76),Vector3(-7.5,41,-81.9),0.82,BASE)
	_gear(game,parent,Vector3(0,43,-81),5.0,0.0,0.05,GOLD)
	_gear(game,parent,Vector3(-7.5,41,-81.5),3.5,0.0,0.18,TEAL)
	_cylinder(game,parent,Vector3(0,40,-82),0.9,3.6,BASE,12)
	_label_3d(parent, Vector3(0,46,-81.5), "CLOCKWORKS", 0.035, CLOCK)

static func _workshop_grip(game: Node3D, parent: Node3D, p: Vector3, size: Vector3, i: int) -> void:
	# Brackets attach at the side/top, never across the swingable underside.
	var side := -1.0 if p.x < 0 else 1.0
	var wall_x := p.x + side*(size.x*0.5+4.0)
	var top := p.y + size.y*0.5
	_beam(game,parent,Vector3(wall_x,top+6,p.z),Vector3(p.x+side*size.x*0.48,top-0.08,p.z),0.6,GOLD)
	_beam(game,parent,Vector3(wall_x,top+6,p.z),Vector3(wall_x,-23.0,p.z),0.7,BRICK)

static func _drum_grip(game: Node3D, parent: Node3D, p: Vector3, size: Vector3, drum: Vector3, radius: float, i: int) -> void:
	var radial := Vector3(p.x-drum.x,0,p.z-drum.z).normalized()
	var wall := Vector3(drum.x, p.y + 3.6, drum.z) + radial*(radius-0.5)
	var edge := Vector3(p.x,p.y+size.y*0.5-0.06,p.z) - radial*(minf(size.x,size.z)*0.35)
	_beam(game,parent,wall,edge,0.55,BASE)
	_beam(game,parent,wall+Vector3.UP*3.6,edge,0.35,GOLD)

static func _drum_dressing(game: Node3D, parent: Node3D, c: Vector3, radius: float, ground: float) -> void:
	var top := 40.0
	# Layered vertical stone collars give a readable rounded tower silhouette.
	for y: float in [ground+2.0, -2.0, 14.0, 28.0, top-0.35]:
		_cylinder(game,parent,Vector3(c.x,y,c.z),radius+0.55,0.50,STONE,24,false)
	for i in range(12):
		var theta := TAU*float(i)/12.0
		var radial := Vector3(sin(theta),0,cos(theta))
		var column := _box(game,parent,Vector3(c.x,1,c.z)+radial*(radius+0.08),Vector3(1.5,76.0,0.75),BRICK.darkened(0.12))
		column.rotation.y = theta
	# Three faces catch the eye in sequence as the player rounds the drum.
	_dial(game,parent,Vector3(c.x,20,c.z+radius+0.68),10.2,0.0,true,-0.24)
	_dial(game,parent,Vector3(c.x+radius+0.68,20,c.z),10.2,PI*0.5,true,0.24)
	_dial(game,parent,Vector3(c.x,20,c.z-radius-0.68),10.2,PI,true,0.65)
	_cylinder(game,parent,Vector3(c.x,top+1.0,c.z),radius+1.2,1.8,EDGE,24,false)
	_cylinder(game,parent,Vector3(c.x,top+3.2,c.z),radius-1.0,3.1,TEAL,24,false,radius-6.0)

static func _belfry_atop(game: Node3D, parent: Node3D, c: Vector3, radius: float, ground: float) -> void:
	var center := Vector3(c.x,44.5,c.z)
	for i in range(8):
		var theta := float(i)*TAU/8.0
		var radial := Vector3(sin(theta),0,cos(theta))
		var foot := center+radial*10.0
		_box(game,parent,foot+Vector3.UP*8.0,Vector3(1.8,16,1.8),STONE)
		_beam(game,parent,foot+Vector3.UP*15.2,center+Vector3.UP*15.2,0.8,BASE)
	_cylinder(game,parent,center+Vector3.UP*21.0,14.5,10.5,TEAL,8,false,0.4)
	_beam(game,parent,center+Vector3.UP*15.2,center+Vector3.UP*11.5,0.78,BASE)
	_cylinder(game,parent,center+Vector3.UP*8.4,3.5,6.5,GOLD,16,false,1.5)
	_cylinder(game,parent,center+Vector3.UP*5.2,3.9,0.65,LIT,16,false,3.5)
	_beam(game,parent,center+Vector3.UP*24.0,center+Vector3.UP*30.0,0.32,GOLD)

static func _label_3d(parent: Node3D, pos: Vector3, words: String, pixel: float, colour: Color) -> void:
	var title := Label3D.new()
	title.text = words
	title.font_size = 60
	title.pixel_size = pixel
	title.modulate = colour
	title.outline_size = 6
	title.outline_modulate = SHADOW
	title.position = pos
	parent.add_child(title)

static func _surrounding_town(game: Node3D, parent: Node3D, drum: Vector3, ground: float) -> void:
	# Silhouette clusters follow the edges of the meandering hillside, staggered
	# by height and depth. Kept far from the real catches and their sightlines.
	var houses := [
		Vector3(-82,0,2),Vector3(-110,0,-28),Vector3(-96,0,-65),Vector3(-119,0,-110),
		Vector3(-94,0,-150),Vector3(-109,0,-202),Vector3(-85,0,-251),
		Vector3(-49,0,-272),Vector3(-7,0,-278),Vector3(32,0,-290),
		Vector3(90,0,-284),Vector3(135,0,-277),Vector3(167,0,-244),
		Vector3(180,0,-202),Vector3(178,0,-150),Vector3(154,0,-96),
		Vector3(125,0,-45),Vector3(88,0,-10),Vector3(49,0,6)]
	for i in range(houses.size()):
		var h: Vector3 = houses[i]
		var rise := 8.0 + float((i*7)%11)*0.92
		var width := 9.5 + float(i%3)*1.2
		var depth := 9.5 + float((i+1)%3)
		var x := h.x
		var z := h.z
		_box(game,parent,Vector3(x,ground+rise*0.5,z),Vector3(width,rise,depth),
			BRICK.darkened(0.04*float(i%4)))
		var roof := _cylinder(game,parent,Vector3(x,ground+rise+2,z),width*0.72,4.2,
			[TEAL,GROUND_TRIM,BASE][i%3],4,false,0.4)
		roof.rotation.y = PI/4
		for dx: float in [-2.5,2.5]:
			_box(game,parent,Vector3(x+dx,ground+rise*0.65,z+depth*0.5+0.06),
				Vector3(1.6,2.2,0.12),LIT.darkened(0.23))

static func _box(game: Node3D, parent: Node3D, at: Vector3, size: Vector3, shade: Color) -> Node3D:
	var piece: MeshInstance3D = game.box(at, size, shade, "", parent)
	piece.set_meta("solid_fixture", true)
	piece.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return piece

static func _beam(game: Node3D, parent: Node3D, a: Vector3, b: Vector3, width: float, shade: Color) -> void:
	var length := a.distance_to(b)
	if length < 0.001: return
	var beam := _box(game, parent, (a + b) * 0.5, Vector3(width, length, width), shade)
	beam.quaternion = Quaternion(Vector3.UP, (b - a).normalized())

static func _pivot(parent: Node3D, at: Vector3, yaw: float, label: String) -> Node3D:
	var group := Node3D.new()
	group.name = label
	parent.add_child(group)
	group.position = at
	group.rotation.y = yaw
	return group

static func _cylinder(game: Node3D, parent: Node3D, at: Vector3, radius: float, depth: float, shade: Color, teeth := 32, for_face := true, upper := -1.0) -> MeshInstance3D:
	var disc := CylinderMesh.new()
	disc.radial_segments = teeth
	disc.top_radius = radius if upper < 0.0 else upper
	disc.bottom_radius = radius
	disc.height = depth
	var piece: MeshInstance3D = game.part(parent, at, disc, shade)
	if not for_face and shade == TEAL:
		var copper := StandardMaterial3D.new()
		copper.albedo_color = TEAL
		copper.roughness = 0.89
		copper.metallic_specular = 0.18
		piece.material_override = copper
	if for_face: piece.rotation.x = PI * 0.5
	piece.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	piece.set_meta("solid_fixture", true)
	return piece

static func _dial(game: Node3D, parent: Node3D, at: Vector3, radius: float, yaw := 0.0, bright := true, time := 0.5) -> void:
	var dial := _pivot(parent, at, yaw, "Gilded clock dial" if bright else "Iron clockwork wheel")
	_cylinder(game, dial, Vector3.ZERO, radius * 1.12, 1.0, SHADOW, 36)
	_cylinder(game, dial, Vector3(0,0,0.42), radius * 1.027, 0.28, GOLD if bright else BASE, 36)
	_cylinder(game, dial, Vector3(0,0,0.58), radius * 0.94, 0.12, CLOCK if bright else TEAL, 36)
	for i in range(12):
		var theta := float(i) * TAU / 12
		var cardinal := i % 3 == 0
		var notch := Vector3(sin(theta),cos(theta),0) * radius * (0.775 if cardinal else 0.825)
		var mark := _box(game,dial,notch + Vector3(0,0,0.672),Vector3(radius*0.043,radius*(0.23 if cardinal else 0.11),0.09),SHADOW)
		mark.rotation.z = -theta
	for length: float in [0.50,0.73]:
		var theta := (-1.09 if length < 0.6 else 0.78) + time
		var direction := Vector3(sin(theta),cos(theta),0)
		var head := direction * radius*length
		_beam(game,dial,Vector3(0,0,0.789),head+Vector3(0,0,0.789),radius*(0.055 if length<0.6 else 0.037),SHADOW)
		var tip := _box(game,dial,head+Vector3(0,0,0.79),Vector3(radius*0.118,radius*0.118,0.09),SHADOW)
		tip.rotation.z = -theta + PI*0.25
	_cylinder(game,dial,Vector3(0,0,0.835),radius*0.081,0.10,GOLD,14)

static func _gear(game: Node3D, parent: Node3D, at: Vector3, rad: float, yaw: float, spin: float, colour: Color) -> void:
	var loom := _pivot(parent,at,yaw,"Gears in belfry")
	for i in range(20):
		var angle := float(i)*TAU/20.0 + spin
		var tangent := angle+TAU/20.0
		var a := Vector3(cos(angle),sin(angle),0)*rad*0.92
		var b := Vector3(cos(tangent),sin(tangent),0)*rad*0.92
		_beam(game,loom,a,b,rad*0.15,colour)
		var cog := _box(game,loom,Vector3(cos(angle),sin(angle),0)*rad,Vector3(rad*0.23,rad*0.15,rad*0.13),colour.lightened(0.16))
		cog.rotation.z = angle
		if i % 5 == 0: _beam(game,loom,a*0.96,Vector3.ZERO,rad*0.084,colour)
	_cylinder(game,loom,Vector3(0,0,0.04),rad*0.22,rad*0.22,colour,16)

static func _arch(game: Node3D, parent: Node3D, center: Vector3, span: float, height: float, yaw: float, bottom: float) -> void:
	var form := _pivot(parent,center,yaw,"Pointed belfry arch")
	var wall_y := bottom-center.y
	var half := span / 2.0
	for side: float in [-1.0,1.0]:
		var edge := side*half
		_box(game,form,Vector3(edge,wall_y*0.5,0),Vector3(0.80,-wall_y,1.04),EDGE)
		for i in range(6):
			var a: float = i/6.0
			var b: float = (i+1)/6.0
			var v1 := Vector3(edge*(1.0-pow(a,1.63)),a*height,0)
			var v2 := Vector3(edge*(1.0-pow(b,1.63)),b*height,0)
			_beam(game,form,v1,v2,0.81,EDGE if i%2==0 else STONE)
		_box(game,form,Vector3(edge,wall_y+0.55,0),Vector3(1.35,0.35,1.4),STONE)

static func _belfry(game: Node3D, parent: Node3D, at: Vector3, top: float, inside: float) -> void:
	var front := at.x + inside * 3.65
	var rise := top - at.y
	_box(game,parent,Vector3(at.x,at.y+rise*0.5,at.z),Vector3(7.3,rise,18),BRICK)
	for y: float in [at.y+2, at.y+rise*0.38,top-12,top-1]:
		_box(game,parent,Vector3(at.x,y,at.z),Vector3(7.8,0.40,18.65),STONE)
	for z: float in [-8.2,8.2]:
		_box(game,parent,Vector3(front,at.y+rise*0.5,at.z+z),Vector3(1.4,rise,1.5),STONE)
	var yaw := inside * PI * 0.5
	var bell := Vector3(front+inside*0.36,top-6.0,at.z)
	var alcove := _pivot(parent,bell,yaw,"Bell chamber")
	_box(game,alcove,Vector3(0,-0.5,-0.15),Vector3(6.8,9.7,0.34),SHADOW)
	_arch(game,alcove,Vector3(0,2.4,0.28),6.8,3.5,0.0,-5.1)
	_cylinder(game,alcove,Vector3(0,0.20,0.38),1.52,2.52,GOLD,12,false,0.60)
	_cylinder(game,alcove,Vector3(0,-1.06,0.38),1.67,0.27,LIT,12,false,1.48)
	_beam(game,alcove,Vector3(0,1.46,0.38),Vector3(0,2.8,0.38),0.26,GOLD)
	_dial(game,parent,Vector3(front+inside*0.18,top-19,at.z),4.3,yaw,false,inside)
	for z: float in [-6.3,6.3]:
		var cap := _cylinder(game,parent,Vector3(at.x,top+3.8,at.z+z),3.45,7.6,TEAL,4,false,0.0)
		cap.rotation.y = PI/4
		_beam(game,parent,Vector3(at.x,top+6.9,at.z+z),Vector3(at.x,top+10,at.z+z),0.16,GOLD)

static func _catch_support(game: Node3D, parent: Node3D, at: Vector3, size: Vector3, ground: float, rim: float, i: int) -> void:
	var side := -1.0 if at.x < 0.0 or (absf(at.x) < 0.1 and i % 2 == 0) else 1.0
	var far_x := side*rim
	var edge := at.x + side*(size.x * 0.5 - 0.12)
	var top := at.y + size.y * 0.5
	var z := at.z
	for dz: float in [-1.53,1.53]:
		var foot := Vector3(far_x,ground,z+dz)
		var spandrel := Vector3(far_x,top+3.4,z+dz)
		_beam(game,parent,foot,spandrel,0.59,BRICK)
		_beam(game,parent,spandrel,Vector3(edge,top+0.68,z+dz),0.40,BASE)
		_beam(game,parent,Vector3(edge,top+0.05,z+dz),Vector3(edge,top+0.83,z+dz),0.48,GOLD)
		_beam(game,parent,Vector3(lerpf(edge,far_x,0.32),top+1.7,z+dz),Vector3(far_x,top+0.3,z+dz),0.28,GOLD)
	_box(game,parent,Vector3(far_x,ground+0.56,z),Vector3(2.8,1.12,5.5),STONE)
	_box(game,parent,Vector3(at.x,at.y+0.08,z+size.z*0.5+0.025),Vector3(size.x*0.9,minf(size.y*0.6,0.36),0.08),LIT)
	for i2 in range(3):
		var x := at.x + (i2-1)*size.x*0.26
		_box(game,parent,Vector3(x,at.y+0.08,z+size.z*0.5+0.071),Vector3(0.19,0.21,0.06),BASE)

static func _pendulum(game: Node3D, parent: Node3D, bearing: Vector3, ground: float, rim: float) -> void:
	# The real, moving arm is owned by the route. Static bearings are kept
	# upstream of the pivot and clear of the pendulum's traveled volume.
	var gear_z := bearing.z - 5.55
	var cross_y := bearing.y + 3.0
	for side: float in [-1.0,1.0]:
		var end := Vector3(side*rim,cross_y,gear_z)
		_beam(game,parent,Vector3(side*rim,ground,gear_z),end+Vector3.UP*3.3,1.20,BRICK)
		_beam(game,parent,end,Vector3(bearing.x,cross_y,gear_z),0.72,BASE)
		_beam(game,parent,end+Vector3.UP*1.7,Vector3(lerpf(end.x,bearing.x,0.47),cross_y,gear_z),0.46,GOLD)
	_gear(game,parent,Vector3(bearing.x,cross_y,gear_z-0.14),4.25,0.0,0.1,GOLD)
	_gear(game,parent,Vector3(bearing.x-5.82,cross_y-2.72,gear_z-0.29),2.9,0.0,0.17,TEAL)
	_cylinder(game,parent,Vector3(bearing.x,bearing.y,bearing.z-2.75),0.84,5.3,BASE,12)
	_cylinder(game,parent,Vector3(bearing.x,bearing.y,bearing.z-0.25),1.18,0.48,GOLD,16)

static func _end_clock(game: Node3D, parent: Node3D, goal: Vector3, ground: float, peak: float) -> void:
	var top := maxf(goal.y+18,peak+5.0)
	var back := goal.z - 15.0
	var x := goal.x
	var center := Vector3(x,top-9.7,back+0.72)
	_box(game,parent,Vector3(x,(ground+top)*0.5,back-6.8),Vector3(24,top-ground,14.9),BRICK)
	for y: float in [ground+2.0,goal.y-3.0,top-0.7]:
		_box(game,parent,Vector3(x,y,back-6.7),Vector3(24.7,0.42,15.3),STONE)
	var roof := _cylinder(game,parent,Vector3(x,top+5.7,back-6.8),17.25,11.9,TEAL,4,false,2.0)
	roof.scale.z = 0.63
	roof.rotation.y = PI/4
	_dial(game,parent,center,8.0,0.0,true,-0.28)
	for side: float in [-1.0,1.0]:
		_box(game,parent,Vector3(x+side*11.5,(ground+top)*0.5,back+0.38),Vector3(1.35,top-ground,1.66),STONE)
		_box(game,parent,Vector3(x+side*11.5,top+0.12,back+0.37),Vector3(2.54,0.40,2.81),EDGE)
		var cap := _cylinder(game,parent,Vector3(x+side*11.5,top+1.8,back+0.36),1.45,3.18,TEAL,4,false,0.1)
		cap.rotation.y = PI/4
	var arch_y := goal.y + 1.5
	_box(game,parent,Vector3(x,arch_y-2.1,back+0.69),Vector3(6.16,5.78,0.16),SHADOW)
	_arch(game,parent,Vector3(x,arch_y,back+0.62),6.2,3.2,0.0,goal.y-6.4)
	# The actual finish balcony turns to face the return approach. Use its
	# footprint, with piers on the far half and knees holding up the nose.
	var entry := Vector3(goal.x - 2.0, 0.0, goal.z + 221.0).normalized()
	var deck := goal + entry*2.8 - Vector3.UP*4.8
	var span := Basis(Vector3.UP,atan2(-entry.x,-entry.z))
	for side: float in [-1.0,1.0]:
		var bearing := deck + span * Vector3(side*4.45,-0.55,-2.55)
		var toe := Vector3(bearing.x,ground-6.0,bearing.z)
		_beam(game,parent,toe,bearing,1.1,BASE)
		_beam(game,parent,bearing-Vector3.UP*4.0,deck+span*Vector3(side*4.45,-0.55,2.5),0.56,GROUND_TRIM)
	var fascia := _box(game,parent,deck+span*Vector3(0,-0.25,-3.68),Vector3(11.65,0.55,0.15),GOLD)
	fascia.basis=span
	var label := Label3D.new()
	label.text = "LAST CHIME"
	label.font_size = 64
	label.pixel_size = 0.035
	label.modulate = CLOCK
	label.outline_modulate = SHADOW
	label.outline_size = 8
	label.position = Vector3(x,goal.y + 2.8,back + 1.16)
	parent.add_child(label)

const GROUND_TRIM := Color("#674f50")

static func _roofs(game: Node3D, parent: Node3D, ground: float, rim: float, goal_z: float) -> void:
	for side: float in [-1.0,1.0]:
		for i in range(9):
			var z := lerpf(9.0,goal_z-25.0,i/8.0)
			var x: float = side*(rim + 18.0 + 4.8*sin(i*2.2))
			var rise := 6.0 + float((i*3)%7) * 1.44
			var base := Vector3(x,ground+rise*0.5,z)
			_box(game,parent,base,Vector3(12.2,rise,9.5),BRICK.darkened(0.08*float(i%4)))
			var roof := _cylinder(game,parent,Vector3(x,ground+rise+2.1,z),7.25,4.26,[BASE,TEAL,GROUND_TRIM][i%3],4,false,0.6)
			roof.rotation.y = PI/4
			for dx: float in [-2.9,2.9]:
				_box(game,parent,Vector3(x+dx,ground+rise*0.65,z+4.78),Vector3(1.9,2.8,0.11),LIT.darkened(0.25))

static func _batched_stone(parent: Node3D) -> void:
	var groups := {}
	var rel := parent.global_transform.affine_inverse()
	for node in parent.find_children("*", "MeshInstance3D", true, false):
		var art := node as MeshInstance3D
		if not art.mesh is BoxMesh: continue
		var block := art.mesh as BoxMesh
		var transform := rel*art.global_transform
		transform.basis *= Basis.from_scale(block.size)
		var key := "%d/%d" % [art.material_override.get_instance_id(),floori(transform.origin.z/80.0)]
		if not groups.has(key):
			groups[key] = {"material":art.material_override, "xforms":[]}
		groups[key]["xforms"].append(transform)
		art.get_parent().remove_child(art)
		art.queue_free()
	var cube := BoxMesh.new()
	cube.size = Vector3.ONE
	for group: Dictionary in groups.values():
		var batch := MultiMesh.new()
		batch.mesh = cube
		batch.transform_format = MultiMesh.TRANSFORM_3D
		var instances: Array = group["xforms"]
		batch.instance_count = instances.size()
		for i in range(instances.size()):
			batch.set_instance_transform(i,instances[i])
		var bundle := MultiMeshInstance3D.new()
		bundle.multimesh = batch
		bundle.material_override = group["material"]
		bundle.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		parent.add_child(bundle)


# Dynamic bell is deliberately outside _batched_stone: the bowl swings on its
# own pivot and the hatch lights follow the actual mechanical state.
class BellVisual extends Node3D:
	var game: Node3D
	var bowl: Node3D
	var light_material: StandardMaterial3D
	var elapsed := 0.0
	var ring_time := 0.0

	func _process(dt: float) -> void:
		if not is_instance_valid(game): return
		elapsed += dt
		ring_time = maxf(0.0, ring_time - dt)
		if game.get("waiting_for_first_shot"):
			ring_time = 0.0
		var load_value: float = game.get("bell_load")
		var openness: float = game.get("bell_open")
		# A brief damped bell swing after the actual latch, otherwise the pull
		# visibly strains very slightly as it loads.
		var swing := -load_value * 0.10
		if ring_time > 0.0:
			swing += sin((1.2-ring_time)*16.0) * ring_time * 0.23
		bowl.rotation.z = swing
		var glow := smoothstep(0.2, 0.75, openness)
		light_material.albedo_color = Color("#705854").lerp(Color("#ffd687"), glow)
		light_material.emission_energy_multiplier = glow * 0.6

	func struck() -> void:
		ring_time = 1.2

static func _interactive_bell(game: Node3D, spec: Dictionary) -> void:
	var pull: Vector3 = spec.bell_pull
	var hatch: Vector3 = spec.bell_hatch
	var rig := BellVisual.new()
	rig.name = "Interactive bell and belfry signals"
	rig.game = game
	game.add_child(rig)
	# The body is clear of the red grip's entire underside. Geometry has no
	# collision and is not a fake anchor; the real red pull remains tappable.
	var bell_y := pull.y + 8.8
	var crown := Vector3(pull.x, bell_y + 2.8, pull.z)
	for side in [-1.0, 1.0]:
		var x: float = pull.x + side * 5.0
		_beam(game,rig,Vector3(x,pull.y+3,pull.z+3.8),Vector3(x,bell_y+3.4,pull.z+3.8),0.46,BASE)
		_beam(game,rig,Vector3(x,bell_y+3.4,pull.z+3.8),crown+Vector3(0,0,3.8),0.43,EDGE)
	_beam(game,rig,crown+Vector3(-5.4,0,0),crown+Vector3(5.4,0,0),0.65,BASE)
	var bowl := Node3D.new()
	bowl.name = "Swinging bronze bell"
	bowl.position = crown
	rig.add_child(bowl)
	rig.bowl = bowl
	_cylinder(game,bowl,Vector3(0,-2.3,0),3.05,4.2,GOLD,18,false,1.65)
	_cylinder(game,bowl,Vector3(0,-4.45,0),3.33,0.32,LIT,18,false,3.1)
	_cylinder(game,bowl,Vector3(0,-4.8,0),2.5,0.10,SHADOW,18,false,2.5)
	_beam(game,bowl,Vector3(0,-4.6,0),Vector3(0,-5.1,0),0.35,BASE)
	_cylinder(game,bowl,Vector3(0,-5.12,0),0.48,0.65,LIT,12,false,0.48)
	# A small lit crown/rope above the red pull advertises its purpose without
	# making the decoration appear catchable.
	_beam(game,rig,Vector3(pull.x,pull.y+1.3,pull.z),Vector3(pull.x,bell_y-3.15,pull.z),0.26,LIT)
	var sign := Label3D.new()
	sign.text = "RING THE BELL"
	sign.font_size = 46
	sign.pixel_size = 0.028
	sign.modulate = Color("#ffe5b4")
	sign.outline_size = 7
	sign.outline_modulate = SHADOW
	sign.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	sign.position = crown + Vector3(0,3.5,0)
	rig.add_child(sign)

	# Two piers and an arched lintel mark the side opening, set well behind its
	# target's usable face. They do not form a second collision or aim surface.
	var face_x := hatch.x + 4.8
	for side in [-1.0, 1.0]:
		var z: float = hatch.z + side * 5.9
		_beam(game,rig,Vector3(face_x,hatch.y-7.5,z),Vector3(face_x,hatch.y+5.3,z),0.75,STONE)
		_beam(game,rig,Vector3(face_x,hatch.y+5.3,z),Vector3(face_x,hatch.y+8.1,hatch.z),0.75,EDGE)
		_box(game,rig,Vector3(face_x,hatch.y-7.1,z),Vector3(1.4,0.8,1.4),BASE)
	# Warm status lamps switch on as the *real* shutter rises.
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color("#705854")
	mat.emission_enabled = true
	mat.emission = Color("#ffc778")
	mat.emission_energy_multiplier = 0.0
	mat.roughness = 0.8
	rig.light_material = mat
	for side in [-1.0,1.0]:
		var lamp := _box(game,rig,Vector3(face_x+0.15,hatch.y+3.7,hatch.z+side*5.6),Vector3(0.42,1.0,1.0),GOLD) as MeshInstance3D
		lamp.material_override = mat
	var hatch_sign := Label3D.new()
	hatch_sign.text = "BELFRY CUT"
	hatch_sign.font_size = 42
	hatch_sign.pixel_size = 0.025
	hatch_sign.modulate = Color("#f4c98b")
	hatch_sign.outline_size = 6
	hatch_sign.outline_modulate = SHADOW
	hatch_sign.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	hatch_sign.position = Vector3(face_x,hatch.y+9.7,hatch.z)
	rig.add_child(hatch_sign)
	if game.has_signal("bell_struck"):
		game.connect("bell_struck", Callable(rig, "struck"))

static func _distant_rooftops(art: Node3D, ground: float) -> void:
	# A distant arc closes the cut edge of town terrain. Its staggered roof
	# ridges are one draw and much lower contrast than the playable belfry.
	var b := ScenicBatch.new()
	var c := Vector3(23,ground,-134)
	var n := 68
	var bank := Color("#867575")
	for i in n:
		var angle := TAU*float(i)/n
		var next := TAU*float(i+1)/n
		var theta := (angle+next)*.5
		var a := c+Vector3(cos(angle)*195,0,sin(angle)*200)
		var d := c+Vector3(cos(next)*195,0,sin(next)*200)
		var outward := Vector3(cos(theta),0,sin(theta))
		var dr := outward*12.0
		var rise := 14.0+.9*float((i*7)%13)+3.0*sin(theta*4.0)
		var y := Vector3.UP*rise
		var tint: Color = [Color("#ad8b7f"),Color("#a0827d"),Color("#a98b86"),Color("#b09687")][i%4]
		var gutter := (a+d)*.5+y
		var ridge := gutter+Vector3.UP*(3.8+float(i%4)*1.6)
		var roof: Color = [Color("#7e727c"),Color("#8e777b"),Color("#988082")][i%3]
		b.quad(a-Vector3.UP*19,d-Vector3.UP*19,d+Vector3.UP*.7,a+Vector3.UP*.7,bank)
		b.quad(a,d,d+y,a+y,tint)
		b.tri(a+y,ridge,d+y,tint.darkened(.04))
		b.quad(a+y,a+y+dr,ridge+dr,ridge,roof.darkened(.08))
		b.quad(ridge,ridge+dr,d+y+dr,d+y,roof)
		if i%3==0:
			var chimney := d.lerp(a,.73)+y+dr*.6+Vector3.UP*3.5
			b.box(chimney,Vector3(1.65,6.4,1.8),roof.darkened(.12))
		for slit: float in [.26,.64]:
			var center := a.lerp(d,slit)+Vector3.UP*(rise*.57)-outward*.08
			var half := (d-a).normalized()*.69
			b.quad(center-half-Vector3.UP*1.42,center+half-Vector3.UP*1.42,
				center+half+Vector3.UP*1.42,center-half+Vector3.UP*1.42,tint.darkened(.21))
	b.finish(art,"Distant occupied roofline and retaining bank")
