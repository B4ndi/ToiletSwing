extends RefCounted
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
	art.name = "Clocktower scenery"
	game.add_child(art)
	var goal: Vector3 = spec.get("goal", Vector3(0, 10, -170))
	var ground: float = spec.get("floor_y", -18)
	var catches: Array = spec.get("reach_targets", [])
	var start: Vector3 = spec.get("spawn", Vector3.ZERO)
	# A longitudinal belfry only beyond the route edges, so it cannot imply
	# that a real swing can hit an unphysical wall or a ghost rail.
	var rim := 25.0
	var peak := 25.0
	for item: Array in catches:
		var p: Vector3 = item[1]
		var bounds: Vector3 = item[2]
		rim = maxf(rim, absf(p.x) + bounds.x * 0.5 + 12.0)
		peak = maxf(peak, p.y)
	for i in range(catches.size()):
		var record: Array = catches[i]
		var name := String(record[0]).to_lower()
		var at: Vector3 = record[1]
		var size: Vector3 = record[2]
		if not ("pendulum" in name or "moving" in name):
			_catch_support(game, art, at, size, ground, rim, i)
	if spec.has("pendulum_pivot"):
		var bearing: Vector3 = spec["pendulum_pivot"]
		_pendulum(game, art, bearing, ground, rim)
	_belfry(game, art, Vector3(-rim, ground, lerpf(start.z, goal.z, 0.45)), peak + 6.0, 1.0)
	_belfry(game, art, Vector3(rim, ground, lerpf(start.z, goal.z, 0.72)), peak + 3.5, -1.0)
	_end_clock(game, art, goal, ground, peak)
	_roofs(game, art, ground, rim, goal.z)
	_batched_stone(art)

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
	var pad_y := goal.y - 4.8
	for side: float in [-1.0,1.0]:
		_beam(game,parent,Vector3(x+side*5,ground,goal.z-5),Vector3(x+side*5,pad_y-0.58,goal.z-5),1.1,BASE)
		_beam(game,parent,Vector3(x+side*5,ground,goal.z+5),Vector3(x+side*5,pad_y-0.58,goal.z+5),1.1,BASE)
		_beam(game,parent,Vector3(x+side*5,ground+1.0,goal.z-3.8),Vector3(x+side*5,pad_y-0.62,goal.z+5),0.56,GROUND_TRIM)
	_box(game,parent,Vector3(x,pad_y-0.93,goal.z+5.86),Vector3(11.5,0.75,0.28),GOLD)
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
