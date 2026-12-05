extends RefCounted
## Low, pastel industrial laundry. All washers, pipes and signs here are scenery;
## the route's pipes are the only swing surfaces dressed by this kit.

const MILK := Color("#e5d8b0")
const OCHRE := Color("#d19b55")
const SALMON := Color("#db8f78")
const MINT := Color("#7eb3a4")
const JADE := Color("#4b7c74")
const INK := Color("#2f5757")
const DENIM := Color("#38646f")
const DEEP := Color("#203b43")
const STEEL := Color("#8ca4a6")
const LIGHT := Color("#ffecaf")
const RED := Color("#c45f4f")

static func decorate(game: Node3D, spec: Dictionary) -> void:
	var stage := Node3D.new()
	stage.name = "Laundry Scenery"
	game.add_child(stage)
	var anchors: Array = spec.get("reach_targets", [])
	var start: Vector3 = spec.get("spawn", Vector3(0, 0.38, 0))
	var goal: Vector3 = spec.get("goal", Vector3(0,6,-115))
	var floor_y := float(spec.get("floor_y", -12.0))
	var ceil_y := maxf(19.0, start.y + 10.0)
	for target: Array in anchors:
		var p: Vector3 = target[1]
		var size: Vector3 = target[2]
		ceil_y = maxf(ceil_y, p.y+size.y*0.5+5.85)
	_space_shell(game, stage, start.z + 16.0, goal.z - 14.0, floor_y, ceil_y)
	_washer_banks(game, stage, start.z, goal.z, floor_y)
	_duct_panels(game, stage, spec.get("roof_parts", []))
	for i: int in range(anchors.size()):
		_plumbing(game, stage, anchors[i][1], anchors[i][2], ceil_y, i)
	_shelf(game, stage, goal, floor_y)

static func _box(game: Node3D, stage: Node3D, p: Vector3, s: Vector3, tint: Color) -> Node3D:
	return game.call("box", p, s, tint, "", stage) as Node3D

static func _lamp(game: Node3D, stage: Node3D, p: Vector3, s: Vector3, tint: Color) -> void:
	var mesh := _box(game, stage, p, s, tint) as MeshInstance3D
	var mat := StandardMaterial3D.new()
	mat.albedo_color = tint
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mesh.material_override = mat
	mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

static func _tube(game: Node3D, stage: Node3D, a: Vector3, b: Vector3, radius: float, tint: Color) -> void:
	if a.distance_squared_to(b) < 0.001: return
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = a.distance_to(b)
	mesh.radial_segments = 9
	var pipe := game.call("part", stage, (a+b)*0.5, mesh, tint) as MeshInstance3D
	pipe.basis = Basis(Quaternion(Vector3.UP,(b-a).normalized()))

static func _label(stage: Node3D, at: Vector3, words: String, size: float, tint: Color) -> void:
	var n := Label3D.new()
	n.text = words
	n.font_size = 64
	n.outline_size = 0
	n.pixel_size = size
	n.modulate = tint
	n.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR
	stage.add_child(n)
	n.position = at

static func _space_shell(game: Node3D, stage: Node3D, front: float, back: float, floor_y: float, ceil_y: float) -> void:
	var center := (front+back)*0.5
	var depth := front-back
	var height := ceil_y-floor_y
	_box(game,stage,Vector3(0,ceil_y+0.67,center),Vector3(60,1.2,depth),MILK)
	_box(game,stage,Vector3(0,(ceil_y+floor_y)*0.5,back),Vector3(60,height,0.8),JADE)
	for side in [-1.0,1.0]:
		var wall_x: float = side*29.9
		_box(game,stage,Vector3(wall_x, floor_y+height*0.5,center),Vector3(0.75,height,depth),MILK)
		_box(game,stage,Vector3(wall_x-side*0.44, floor_y+3,center),Vector3(0.21,6,depth),JADE)
		_box(game,stage,Vector3(wall_x-side*0.61, floor_y+6.35,center),Vector3(0.29,0.65,depth),SALMON)
		for local: int in range(int(depth/17.0)):
			var z := front-(local+0.5)*17.0
			_box(game,stage,Vector3(side*29.15,ceil_y-4.0,z),Vector3(0.34,4.4,13.6),DENIM)
			for cross in [-4.1,0.0,4.1]:
				_box(game,stage,Vector3(side*28.92,ceil_y-4.0,z+cross),Vector3(0.27,4.5,0.19),MILK)
			_lamp(game,stage,Vector3(side*19,ceil_y-0.24,z),Vector3(1.85,0.25,9.6),LIGHT)
			_box(game,stage,Vector3(side*19,ceil_y-0.03,z),Vector3(2.2,0.28,10.3),STEEL)
	# Narrow floor runners leave the main swing aisle free of fake collision.
	for side in [-1.0,1.0]:
		_box(game,stage,Vector3(22*side,floor_y+0.018,center),Vector3(14,0.036,depth),INK)
		_box(game,stage,Vector3(15*side,floor_y+0.022,center),Vector3(0.25,0.041,depth),OCHRE)
		for i: int in range(int(depth/4.0)):
			_box(game,stage,Vector3(17.5*side,floor_y+0.025,front-2.0-float(i)*4.0),Vector3(1.94,0.043,0.10),DENIM)
	for i: int in range(int(depth/10.0)):
		_box(game,stage,Vector3(0,floor_y+0.022,front-5.0-float(i)*10.0),Vector3(29.8,0.040,0.085),Color("#9faaa0"))
	for at in [-9.0,-3.0,3.0,9.0]:
		_box(game,stage,Vector3(at,floor_y+0.022,center),Vector3(0.07,0.041,depth),Color("#9faaa0"))

static func _washer_banks(game: Node3D, stage: Node3D, start: float, finish: float, floor_y: float) -> void:
	for side in [-1.0,1.0]:
		var row_start: float = start-12.0-(7.0 if side < 0 else 0.0)
		var amount := clampi(int((row_start-finish-5.0) / 11.0), 1, 10)
		for i: int in range(amount):
			var z := row_start-i*11.0
			var body := Node3D.new()
			stage.add_child(body)
			body.position = Vector3(side * (21.9+fmod(float(i)*1.1,1.9)),floor_y,z)
			body.rotation.y = -side * (PI/2.0 - 0.22)
			var tint := SALMON if (i/2) % 2 == 1 else MINT
			_washer(game,body,tint,i)
		# Lit wash house marquee readable down the aisle.
		var badge := Node3D.new()
		stage.add_child(badge)
		badge.position = Vector3(side*22.0,floor_y+15.0,row_start+1.0)
		badge.rotation.y = side * -0.53
		_box(game,badge,Vector3.ZERO,Vector3(16,3.3,0.49),SALMON)
		_box(game,badge,Vector3(0,1.45,0.31),Vector3(15.6,0.17,0.29),OCHRE)
		_label(badge,Vector3(0,0.13,0.27),"SPIN CYCLE" if side < 0 else "WASH & DRY",0.022,DEEP)

static func _washer(game: Node3D, body: Node3D, tint: Color, index: int) -> void:
	_box(game,body,Vector3(0,5.18,0),Vector3(9.0,10.15,6.2),tint)
	_box(game,body,Vector3(0,6.5,3.10),Vector3(8.55,8.5,0.25),MILK)
	_box(game,body,Vector3(0,0.8,3.07),Vector3(8.65,1.2,0.30),DEEP)
	_box(game,body,Vector3(0,9.45,3.28),Vector3(8.34,1.3,0.40),tint.darkened(0.14))
	_box(game,body,Vector3(-1.1,9.47,3.52),Vector3(3.57,0.58,0.14),INK)
	_lamp(game,body,Vector3(-1.1,9.48,3.6),Vector3(2.6,0.13,0.033),LIGHT)
	_disk(game,body,Vector3(2.65,9.53,3.55),0.52,0.15,MILK)
	_disk(game,body,Vector3(0,5.45,3.34),3.18,0.28,STEEL)
	_disk(game,body,Vector3(0,5.45,3.55),2.78,0.27,DEEP)
	_disk(game,body,Vector3(0,5.45,3.71),2.33,0.08,DENIM)
	_box(game,body,Vector3(2.4,5.12,3.77),Vector3(0.41,1.41,0.22),MILK)
	var highlight := _box(game,body,Vector3(-0.38,6.03,3.77),Vector3(2.95,0.24,0.056),STEEL)
	highlight.rotation.z = 0.29
	var laundry := _box(game,body,Vector3(0.4,4.62,3.78),Vector3(2.61,0.80,0.054),SALMON if index % 2 == 0 else MINT)
	laundry.rotation.z = -0.22

static func _disk(game: Node3D, stage: Node3D, p: Vector3, radius: float, depth: float, tint: Color) -> void:
	var surface := CylinderMesh.new()
	surface.top_radius = radius
	surface.bottom_radius = radius
	surface.height = depth
	surface.radial_segments = 18
	var disk := game.call("part",stage,p,surface,tint) as Node3D
	disk.rotation.x = PI / 2.0

static func _plumbing(game: Node3D, stage: Node3D, p: Vector3, size: Vector3, ceiling: float, index: int) -> void:
	var paint := RED if index % 2 else JADE
	var front_z := p.z+size.z*0.5
	var cap_y := p.y+size.y*0.5
	# The painted angle marks the solid fixture beneath it; the risers stay overhead.
	for sign in [-1.0,1.0]:
		var end_x: float = p.x+sign*(size.x*0.5-0.32)
		var lug := Vector3(end_x,cap_y-0.18,p.z)
		_tube(game,stage,lug,Vector3(end_x,ceiling-1.9,p.z),0.4,paint)
		_tube(game,stage,Vector3(end_x,ceiling-1.9,p.z),Vector3(end_x,ceiling-1.9,p.z-2.2),0.42,paint)
		_tube(game,stage,Vector3(end_x,ceiling-1.9,p.z-2.2),Vector3(end_x,ceiling-0.12,p.z-2.2),0.38,paint)
		_box(game,stage,lug+Vector3(0,0,0.01),Vector3(0.95,0.52,0.87),STEEL)
	var face := Vector3(p.x, p.y+0.04, front_z+0.024)
	_box(game,stage,face,Vector3(size.x*0.87,minf(size.y*0.82,0.88),0.094),paint)
	for i in [-1.0,0.0,1.0]:
		var lane := Vector3(p.x+i*minf(size.x*0.21,2.55), p.y-size.y*0.5-0.06,front_z-0.39)
		_lamp(game,stage,lane,Vector3(minf(0.95,size.x*0.13),0.07,0.39),LIGHT)

static func _duct_panels(game: Node3D, stage: Node3D, ducts: Array) -> void:
	for duct: Array in ducts:
		var p: Vector3 = duct[0]
		var s: Vector3 = duct[1]
		var front := p + Vector3(0, 0.15, s.z*0.5+0.035)
		for i: int in range(13):
			var x := -s.x*0.44 + i*s.x*0.88/12.0
			_box(game,stage,front+Vector3(x,0,0),Vector3(0.52,1.21,0.071),DEEP)
		for side in [-1.0,1.0]:
			var rim := Vector3(p.x+side*(s.x*0.5+0.04),p.y,p.z)
			_box(game,stage,rim,Vector3(0.13,0.41,s.z*0.97),STEEL)
			_box(game,stage,rim+Vector3(0,-s.y*0.34,0),Vector3(0.16,0.13,s.z*0.97),OCHRE)

static func _shelf(game: Node3D, stage: Node3D, goal: Vector3, floor_y: float) -> void:
	var x := goal.x
	var z := goal.z-4.9
	var y := goal.y+0.4
	# Behind the prize; no invisible sign extends into the intended finish line.
	_box(game,stage,Vector3(x,y,z),Vector3(21,12.0,0.70),JADE)
	var lower_center := (y-5.9+floor_y)*0.5
	var lower_height := maxf(1.1, y-5.9-floor_y)
	_box(game,stage,Vector3(x,lower_center,z+0.25),Vector3(21,lower_height,1.1),INK)
	for side in [-1.0,1.0]:
		_box(game,stage,Vector3(x+side*10.0,(y+6.0+floor_y)*0.5,z+0.25),Vector3(0.92,y+6.0-floor_y,1.4),MINT)
		_box(game,stage,Vector3(x+side*5.5,lower_center,z+0.85),Vector3(7.4,maxf(0.88,lower_height-1.05),0.17),JADE)
		_box(game,stage,Vector3(x+side*3.7,lower_center+0.7,z+1.03),Vector3(1.0,0.23,0.18),OCHRE)
	_box(game,stage,Vector3(x,y+4.25,z+0.48),Vector3(18.6,2.78,0.64),SALMON)
	_label(stage,Vector3(x,y+4.28,z+0.81),"LOST & FLUSHED",0.034,DEEP)
	_label(stage,Vector3(x,y+2.12,z+0.39),"UNCLAIMED ROLLS",0.015,LIGHT)
	for side in [-1.0,1.0]:
		_box(game,stage,Vector3(x+side*5.85,y-2.16,z+0.70),Vector3(6.1,0.34,1.0),OCHRE)
		for n in [-1.0,1.0]:
			var dye := MILK if side < 0 else MINT
			_box(game,stage,Vector3(x+side*5.85+n*1.24,y-1.45,z+0.72),Vector3(1.50,1.10,1.09),dye)
			_box(game,stage,Vector3(x+side*5.85+n*1.24,y-1.49,z+1.28),Vector3(1.19,0.28,0.04),OCHRE)
