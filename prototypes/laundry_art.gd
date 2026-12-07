extends RefCounted
const ScenicBatch := preload("res://prototypes/CourseScenicBatch.gd")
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

# Animated vanes follow the same spin phase as the actual rider. The rotor
# pivots about its local forward axis and never contributes a collision shape.
class SpinVanes extends Node3D:
	var level: Node3D
	func _process(_delta: float) -> void:
		if is_instance_valid(level):
			rotation.z = -TAU * float(level.get("spin_phase"))

static func decorate(game: Node3D, spec: Dictionary) -> void:
	# Art follows the same curved spatial plan as the tested physical floor.
	# The rider shell follows the building and equipment, not the plunger ray.
	var stage := Node3D.new()
	stage.name = "Laundry Scenery"
	game.add_child(stage)
	var anchors: Array = spec.get("reach_targets", [])
	var path: Array = spec.get("route_points", [])
	var widths: Array = spec.get("route_widths", [])
	var goal: Vector3 = spec.get("goal", Vector3(33,-5,-337))
	var floor_y := float(spec.get("floor_y", -17.0))
	if path.size() >= 3 and widths.size() == path.size():
		_curved_building(game, stage, path, widths, floor_y)
		_curved_equipment(game, stage, path, widths, floor_y)
		_industrial_roof(game, stage, path, widths, floor_y)
		_tile_finish(stage, path, widths, floor_y)
		_dispatch_apron(game, stage, path, widths, floor_y)
	_duct_panels(game, stage, spec.get("roof_parts", []))
	for i: int in range(anchors.size()):
		_plumbing(game, stage, anchors[i][1], anchors[i][2], _roof_hinge(i+1)+2.7, i)
	_shelf(game, stage, goal, floor_y)
	_dispatch_cubbies(stage, goal, floor_y)
	if game.has_method("spin_axis_point"):
		_spin_cycle(game, stage)
	var rotor := stage.get_node_or_null("Spin Cycle animated outer vanes") as Node3D
	preload("res://prototypes/VenueShell.gd").install(game,[stage],[rotor])
	if rotor: preload("res://prototypes/VenueShell.gd").install(game,[rotor],[],rotor)

# Cutaway front-loader and open-sided drum. The hoop is centered exactly on
# the swept entry plane, while the curved cradle follows the true seat path.
# Its vanes are purely decorative and are outside the ride's rotating radius.
static func _spin_cycle(game: Node3D, parent: Node3D) -> void:
	var front: Vector3 = game.spin_axis_point(0.0)
	var heading: Vector3 = game.spin_entry_direction()
	var outside := -heading
	var mouth := Node3D.new()
	mouth.name = "Spin Cycle washer mouth"
	mouth.position = front
	mouth.basis = Basis.looking_at(heading, Vector3.UP)
	parent.add_child(mouth)
	# An offset frame, not a solid face across the actual opening.
	for side: float in [-1.0,1.0]:
		_box(game,mouth,Vector3(side*4.85,0.2,0),Vector3(1.75,10.4,1.4),MILK)
		_box(game,mouth,Vector3(side*4.85,-3.6,-0.75),Vector3(1.1,1.2,1.6),INK)
	_box(game,mouth,Vector3(0,-5.0,0),Vector3(11.3,1.5,1.5),JADE)
	# Two side badges instead of a tall lintel: a near miss over the
	# rim still has real clearance to the emergency linen trolley.
	for side: float in [-1.0,1.0]:
		_box(game,mouth,Vector3(side*4.85,4.88,0),Vector3(2.48,1.00,1.5),SALMON)
		_box(game,mouth,Vector3(side*4.85,5.43,0),Vector3(2.50,0.18,1.49),OCHRE)
	_label(mouth,Vector3(-4.85,4.93,0.82),"SPIN",0.011,LIGHT)
	for i in 24:
		var a := TAU * float(i)/24.0
		var b := TAU * float(i+1)/24.0
		var p := Vector3(cos(a)*3.92,sin(a)*3.92,0.92)
		var q := Vector3(cos(b)*3.92,sin(b)*3.92,0.92)
		_tube(game,mouth,p,q,0.35,STEEL)
		_tube(game,mouth,p*1.055+Vector3.FORWARD*0.14,q*1.055+Vector3.FORWARD*0.14,0.14,LIGHT if i%3==0 else JADE)
	# Downward chevron guides a player without confusing it for a swing grip.
	_tube(game,mouth,Vector3(-1.1,4.15,1.05),Vector3(0,3.25,1.05),0.15,LIGHT)
	_tube(game,mouth,Vector3(1.1,4.15,1.05),Vector3(0,3.25,1.05),0.15,LIGHT)
	for side: float in [-1.0,1.0]:
		_lamp(game,mouth,Vector3(side*4.85,3.9,0.78),Vector3(0.46,0.46,0.12),LIGHT)

	# Distinct hoop ribs trace the real bent 31 m ride. The open upper sector
	# avoids occluding the camera; ribs intentionally never span the ride center.
	for i in range(1,9):
		var u := float(i)/9.0
		var c: Vector3 = game.spin_axis_point(u)
		var tangent: Vector3 = (game.spin_axis_point(minf(u+0.01,1.0))-game.spin_axis_point(maxf(u-0.01,0.0))).normalized()
		var right := Vector3(-tangent.z,0,tangent.x).normalized()
		for part in range(18):
			# Missing top quadrant lets players see Shitter tumble in the drum.
			if part in [3,4,5] or (i>=5 and part in [15,16,17,0,1,2]): continue
			var a := TAU*float(part)/18.0
			var b := TAU*float(part+1)/18.0
			var p: Vector3 = c + (right*cos(a)+Vector3.UP*sin(a))*4.35
			var q: Vector3 = c + (right*cos(b)+Vector3.UP*sin(b))*4.35
			_tube(game,parent,p,q,0.075,STEEL if i%2==0 else JADE)
		if i>1:
			var prev: Vector3 = game.spin_axis_point(float(i-1)/9.0)
			for side: float in [-1.0,1.0]:
				if i>=5 and side>0: continue # service hatch faces the trolley lane
				_tube(game,parent,prev+Vector3(side*3.6,-2.4,0),c+Vector3(side*3.6,-2.4,0),0.07,OCHRE)

	# Stainless quarter-panel cage with rows of tiny perforations. It leaves
	# the entire upper half open as a cutaway, so the rider stays in view.
	var steel_skin := SurfaceTool.new()
	steel_skin.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(12):
		var u0 := float(i)/12.0
		var u1 := float(i+1)/12.0
		var c0: Vector3 = game.spin_axis_point(u0)
		var c1: Vector3 = game.spin_axis_point(u1)
		var t0: Vector3 = (game.spin_axis_point(minf(1,u0+0.01))-game.spin_axis_point(maxf(0,u0-0.01))).normalized()
		var t1: Vector3 = (game.spin_axis_point(minf(1,u1+0.01))-game.spin_axis_point(maxf(0,u1-0.01))).normalized()
		var r0 := Vector3(-t0.z,0,t0.x).normalized()
		var r1 := Vector3(-t1.z,0,t1.x).normalized()
		for j in range(12,24):
			# Interrupted checker facets create visible ventilation/perforation.
			if (i+j)%4 == 0 or (i>=7 and j>=20): continue # open outboard discharge bay
			var a := TAU*float(j)/24.0
			var b := TAU*float(j+0.8)/24.0
			_quad(steel_skin,c0+(r0*cos(a)+Vector3.UP*sin(a))*4.45,
				c1+(r1*cos(a)+Vector3.UP*sin(a))*4.45,
				c1+(r1*cos(b)+Vector3.UP*sin(b))*4.45,
				c0+(r0*cos(b)+Vector3.UP*sin(b))*4.45,
				Color("#78968e") if i%2==0 else Color("#91a9a0"))
	_roof_mesh(parent,steel_skin,"Perforated cutaway drum shell")

	# Three rotating paddles at the middle: exterior geometry only.
	var mid: Vector3 = game.spin_axis_point(0.47)
	var axis: Vector3 = (game.spin_axis_point(0.49)-game.spin_axis_point(0.45)).normalized()
	var rotor := SpinVanes.new()
	rotor.name = "Spin Cycle animated outer vanes"
	rotor.level = game
	rotor.position = mid
	rotor.basis = Basis.looking_at(axis, Vector3.UP)
	parent.add_child(rotor)
	for i in 3:
		var angle := TAU * float(i)/3.0
		var a := Vector3(cos(angle),sin(angle),0.0)
		var panel := _box(game,rotor,a*4.55,Vector3(1.4,0.2,3.0),SALMON if i==0 else MINT)
		panel.rotation.z = angle + PI*0.5
		for n in range(3):
			_lamp(game,rotor,a*4.55+Vector3(0,0,(n-1)*0.75),Vector3(0.16,0.16,0.16),LIGHT)

	var tail: Vector3 = game.spin_axis_point(1.0)
	var exit: Vector3 = game.spin_exit_direction()
	var finish := Node3D.new()
	finish.name = "Spin Cycle outlet"
	finish.position = tail
	finish.basis = Basis.looking_at(exit,Vector3.UP)
	parent.add_child(finish)
	for side: float in [-1,1]:
		_box(game,finish,Vector3(side*4.0,-0.5,0),Vector3(0.65,7.6,0.75),JADE)
	_tube(game,finish,Vector3(-4,3.45,0),Vector3(4,3.45,0),0.30,OCHRE)
	_label(finish,Vector3(-3,4.0,0.6),"RINSE  →",0.016,LIGHT)
	# Steel feet hold the ring and discharge gate to the washroom floor.
	for side: float in [-1,1]:
		_tube(game,mouth,Vector3(side*4.85,-5.30,0),Vector3(side*4.85,-17.2-front.y,0),.29,STEEL)
		_tube(game,finish,Vector3(side*4.0,-4.25,0),Vector3(side*4.0,-17.2-tail.y,0),.37,STEEL)

# Local forward and cross-section vectors, consistent with the actual route.
static func _tangent(path: Array, i: int) -> Vector3:
	var a: Vector3 = path[maxi(0,i-1)]
	var b: Vector3 = path[mini(path.size()-1,i+1)]
	var delta := b-a
	delta.y = 0.0
	return delta.normalized()

static func _right(path: Array, i: int) -> Vector3:
	var f := _tangent(path,i)
	return Vector3(-f.z,0.0,f.x)

static func _set_floor(p: Vector3, y: float) -> Vector3:
	return Vector3(p.x,y,p.z)

# A chain of angled facades follows the actual S turn. Two sides have different
# material identities, not a giant rectangular hall enclosing empty space.
static func _curved_building(game: Node3D, stage: Node3D, path: Array, widths: Array, y: float) -> void:
	for side in [-1.0,1.0]:
		for i in range(path.size()-1):
			var a: Vector3 = _set_floor(path[i],y) + _right(path,i)*side*(float(widths[i])*0.5+9.0)
			var b: Vector3 = _set_floor(path[i+1],y) + _right(path,i+1)*side*(float(widths[i+1])*0.5+9.0)
			var delta := b-a
			if delta.length_squared() < 0.1: continue
			var length := delta.length()
			var zone := 0 if i < 7 else (1 if i < 13 else 2)
			var height := [18.0,23.0,20.0][zone] as float
			var wall_tint: Color = [Color("#91b4a4"),Color("#819d92"),Color("#c6ad87")][zone]
			var segment := Node3D.new()
			segment.name = "Curved facade %d %d" % [int(side),i]
			stage.add_child(segment)
			segment.position = (a+b)*0.5
			segment.basis = Basis.looking_at(delta.normalized(), Vector3.UP)
			_box(game,segment,Vector3(0,height*0.5,0),Vector3(1.0,height,length+0.6),wall_tint)
			_box(game,segment,Vector3(-side*0.56,3,0),Vector3(0.18,5.8,length),JADE if zone<2 else INK)
			_box(game,segment,Vector3(-side*0.6,6.1,0),Vector3(0.18,0.38,length),SALMON if zone==0 else OCHRE)
			_box(game,segment,Vector3(-side*0.58,height-1.0,0),Vector3(0.24,1.1,length),MILK)
			# A curved, open central skylight leaves the swing targets and bends
			# visible while a deep eave reads as an actual industrial interior.
			var eave_width := 12.0 if zone != 1 else 8.0
			_box(game,segment,Vector3(-side*(eave_width*0.5),height+1.3,0),
				Vector3(eave_width,1.0,length+0.35),Color("#7d9990") if zone<2 else Color("#a6937b"))
			_box(game,segment,Vector3(-side*(eave_width-0.3),height+0.65,0),
				Vector3(0.65,1.1,length),INK)
			# Windows only behind the equipment, keeping the turn lanes open.
			if i % 2 == 0:
				_box(game,segment,Vector3(-side*0.65,height-4.0,0),Vector3(0.20,4.2,minf(length*0.62,11.0)),DENIM)
				_box(game,segment,Vector3(-side*0.80,height-4.0,0),Vector3(0.10,0.20,minf(length*0.62,11.0)),MILK)
			var foot: Vector3 = _set_floor(path[i],y)+_right(path,i)*side*(float(widths[i])*0.5+8.3)
			_box(game,stage,foot+Vector3.UP*8.0,Vector3(1.3,16,1.3),JADE if zone<2 else OCHRE)
			var lamp: Vector3 = _set_floor(path[i],y)+_right(path,i)*side*(float(widths[i])*0.5+3.0)
			_tube(game,stage,lamp+Vector3.UP*17.05,lamp+Vector3.UP*(height+1.09),0.12,STEEL)
			_lamp(game,stage,lamp+Vector3.UP*17.0,Vector3(1.0,0.25,2.7),LIGHT)

static func _roof_hinge(i: int) -> float:
	# Absolute elevations: even the narrow chase is above its physical
	# collision duct tops (18.5 m), while dispatch opens into a taller gable.
	return 24.0 if i < 6 else (21.8 if i < 13 else 25.5)

static func _quad(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, tint: Color) -> void:
	for vert: Vector3 in [a,b,c,a,c,d]:
		st.set_color(tint)
		st.add_vertex(vert)

static func _edges(path: Array, widths: Array, i: int, height: float) -> Array[Vector3]:
	var p := _set_floor(path[i],height)
	var across := _right(path,i)*(float(widths[i])*0.5+9.0)
	return [p-across,p+across]

static func _industrial_roof(game: Node3D, stage: Node3D, path: Array, widths: Array, y: float) -> void:
	var shell := SurfaceTool.new()
	shell.begin(Mesh.PRIMITIVE_TRIANGLES)
	var clerestory := SurfaceTool.new()
	clerestory.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(path.size()-1):
		var h_a := _roof_hinge(i)
		var h_b := _roof_hinge(i+1)
		var a := _edges(path,widths,i,h_a)
		var b := _edges(path,widths,i+1,h_b)
		var crown_a := _set_floor(path[i],h_a+3.0)
		var crown_b := _set_floor(path[i+1],h_b+3.0)
		var zone := 0 if i < 6 else (1 if i < 13 else 2)
		var soffit: Color = [Color("#627d73"),Color("#395552"),Color("#776959")][zone]
		var fascia: Color = [Color("#536d65"),Color("#416360"),Color("#796c59")][zone]
		_quad(shell,a[0],b[0],crown_b,crown_a,soffit)
		_quad(shell,crown_a,crown_b,b[1],a[1],soffit.lightened(0.065))
		for side in range(2):
			var wall_top: float = y+[18.0,23.0,20.0][zone]
			var af := _set_floor(a[side],wall_top-0.2)
			var bf := _set_floor(b[side],wall_top-0.2)
			_quad(shell,af,bf,b[side],a[side],fascia)
			if i%2 == 0 or zone == 2:
				# Long high windows sit in the fascia, not across swing lanes.
				var inward := _right(path,i) * (0.11 if side==0 else -0.11)
				var wa := af.lerp(bf,0.18)+Vector3.UP*5.6+inward
				var wb := af.lerp(bf,0.82)+Vector3.UP*5.6+inward
				_quad(clerestory,wa,wb,wb+Vector3.UP*3.3,wa+Vector3.UP*3.3,Color("#91ad9b") if zone<2 else Color("#cdbb90"))
		var mid := _set_floor(path[i],h_a-0.64)
		var rib := _box(game,stage,mid,Vector3(a[0].distance_to(a[1]),1.2,0.71),DEEP)
		rib.basis = Basis.looking_at(_tangent(path,i),Vector3.UP)
		for shoulder: float in [-1.0,1.0]:
			var right := _right(path,i)*shoulder
			var led := _box(game,stage,mid+right*(float(widths[i])*0.22)-Vector3.UP*0.68,Vector3(6.0,0.22,0.53),LIGHT) as MeshInstance3D
			led.basis = rib.basis
			led.material_override = _unlit(Color("#ddcda1") if zone < 2 else Color("#ebc28c"))
			led.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			# Longer dark pipe lines give the exhaust bay physical continuity.
			if zone == 1:
				var pa := _set_floor(path[i],h_a-0.85)+right*(float(widths[i])*0.34)
				var pb := _set_floor(path[i+1],h_b-0.85)+_right(path,i+1)*shoulder*(float(widths[i+1])*0.34)
				_tube(game,stage,pa,pb,0.64,JADE if shoulder<0 else OCHRE)
	var tail_i := path.size()-1
	var b := _edges(path,widths,tail_i,_roof_hinge(tail_i))
	var roof_end := _tangent(path,tail_i)*16.45
	var ridge := _set_floor(path[tail_i],_roof_hinge(tail_i)+3.0)
	_quad(shell,b[0],b[0]+roof_end,ridge+roof_end,ridge,Color("#776959"))
	_quad(shell,ridge,ridge+roof_end,b[1]+roof_end,b[1],Color("#807263"))
	for side in range(2):
		var base := _set_floor(b[side],y)
		_quad(shell,base,base+roof_end,b[side]+roof_end,b[side],Color("#86785f"))
	_roof_mesh(stage,shell,"Curved laundry roofs")
	_roof_mesh(stage,clerestory,"Clerestory strip windows")
	_ceiling_sign(game,stage,path,6,"02  •  EXHAUST SERVICE",Color("#3d6560"))
	_ceiling_sign(game,stage,path,14,"03  •  LINEN LOADING",Color("#885e48"))

# Recessed strips cover the bottom of the walls outside the physical route.
# They deliberately read as maintenance aprons, not another playable lane.
static func _dispatch_apron(game: Node3D, stage: Node3D, path: Array, widths: Array, y: float) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(path.size()-1):
		var a := _edges(path,widths,i,y-0.35)
		var b := _edges(path,widths,i+1,y-0.35)
		var inner_a := _right(path,i)*9.4
		var inner_b := _right(path,i+1)*9.4
		var shade := Color("#60796f") if i<7 else (Color("#526b65") if i<13 else Color("#817260"))
		_quad(st,a[0],b[0],b[0]+inner_b,a[0]+inner_a,shade)
		_quad(st,a[1]-inner_a,b[1]-inner_b,b[1],a[1],shade)
	_roof_mesh(stage,st,"Recessed maintenance aprons")
	var last: Vector3 = path[-1]
	var heading := _tangent(path,path.size()-1)
	var dock := Node3D.new()
	dock.name = "Loading bay end wall"
	stage.add_child(dock)
	dock.position = Vector3(last.x,y,last.z) + heading*16.5
	dock.basis = Basis.looking_at(heading,Vector3.UP)
	var w := float(widths[-1])+18.0
	_box(game,dock,Vector3(0,20.1,0),Vector3(w,40.2,1.3),Color("#92836f"))
	_box(game,dock,Vector3(0,5.4,0.83),Vector3(w,10.8,0.50),Color("#596660"))
	_box(game,dock,Vector3(0,11.0,0.81),Vector3(w,0.62,0.43),OCHRE)
	# Warm shutter and pipe caps at the end of the final bend.
	for x: float in [-22.0,0.0,22.0]:
		_box(game,dock,Vector3(x,11.5,0.95),Vector3(13.0,20.0,1.1),DEEP)
		_box(game,dock,Vector3(x,10.3,1.62),Vector3(10.9,16.5,0.17),Color("#698177"))
		for row in range(9):
			_box(game,dock,Vector3(x,3.1+row*1.8,1.76),Vector3(10.7,0.22,0.17),JADE)
		_lamp(game,dock,Vector3(x,20.9,1.31),Vector3(5.5,0.27,0.42),Color("#d9b57f"))
	for x: float in [-15.0,15.0]:
		_box(game,dock,Vector3(x,1.1,3.1),Vector3(5.7,1.3,4.3),INK)
		for row in range(3):
			var color := SALMON if row%2==0 else MILK
			_box(game,dock,Vector3(x,2.4+row*0.87,3.1),Vector3(4.6,0.87,3.9),color)

static func _roof_mesh(stage: Node3D, st: SurfaceTool, title: String) -> void:
	st.generate_normals()
	var mesh := MeshInstance3D.new()
	mesh.name = title
	mesh.mesh = st.commit()
	var mat := _unlit(Color.WHITE)
	mat.vertex_color_use_as_albedo = true
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mesh.material_override = mat
	stage.add_child(mesh)

static func _unlit(tint: Color) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = tint
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	return mat

static func _ceiling_sign(game: Node3D, stage: Node3D, path: Array, i: int, words: String, shade: Color) -> void:
	var sign := Node3D.new()
	stage.add_child(sign)
	sign.position = _set_floor(path[i],_roof_hinge(i)-2.9)
	sign.basis = Basis.looking_at(_tangent(path,i),Vector3.UP)
	_box(game,sign,Vector3.ZERO,Vector3(19.0,2.1,0.55),shade)
	_label(sign,Vector3(0,0.04,0.31),words,0.023,LIGHT)

# Separate visual skin exactly follows the real shaped floor. No colliders or
# fake floor returns, and tile seam antialiasing limits shimmer on mobile.
static func _tile_finish(stage: Node3D, path: Array, widths: Array, y: float) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var guide := path.duplicate()
	var spans := widths.duplicate()
	guide.push_front(Vector3(0,0,17))
	spans.push_front(widths[0])
	var tail: Vector3 = guide[-1]
	var prior: Vector3 = guide[-2]
	guide.append(tail+prior.direction_to(tail)*17.0)
	spans.append(widths[-1])
	for i: int in range(1,guide.size()):
		var pa := _set_floor(guide[i-1],y+0.042)
		var pb := _set_floor(guide[i],y+0.042)
		var ra := _right(guide,i-1)*float(spans[i-1])*0.497
		var rb := _right(guide,i)*float(spans[i])*0.497
		var chosen := Color("#718e80") if i < 8 else (Color("#57706b") if i < 15 else Color("#99836b"))
		_quad(st,pa-ra,pb-rb,pb+rb,pa+ra,chosen)
	st.generate_normals()
	var finish := MeshInstance3D.new()
	finish.name = "Curving inset tile floor"
	finish.mesh = st.commit()
	finish.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var shader := Shader.new()
	shader.code = """
shader_type spatial;
render_mode cull_disabled, diffuse_lambert, specular_disabled;
varying vec2 world_xz;
varying vec3 tint;
void vertex() {
	world_xz = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
	tint = COLOR.rgb;
}
void fragment() {
	vec2 p = world_xz / 3.8;
	vec2 seam = abs(fract(p + 0.5) - 0.5);
	vec2 edge = smoothstep(vec2(0.013), vec2(0.013)+2.0*fwidth(p), seam);
	float grout = 1.0 - min(edge.x, edge.y);
	vec2 cell = floor(p + 0.5);
	float mottled = fract(sin(dot(cell,vec2(17.25,83.5)))*4371.2);
	ALBEDO = tint * (0.77 + mottled*0.11 - grout*0.15);
	ROUGHNESS = 1.0;
}
"""
	var mat := ShaderMaterial.new()
	mat.shader = shader
	finish.material_override = mat
	stage.add_child(finish)

static func _curved_equipment(game: Node3D, stage: Node3D, path: Array, widths: Array, y: float) -> void:
	# Washer fronts face the route, beyond its physical edge.
	for i in [1,2,3,4,5,6,7,10,12]:
		var side := -1.0 if i < 7 else 1.0
		var right := _right(path,i)
		var inward := -right*side
		var body := Node3D.new()
		body.name = "Washer station %d" % i
		stage.add_child(body)
		body.position = _set_floor(path[i],y) + right*side*(float(widths[i])*0.5+5.7)
		body.basis = Basis.looking_at(-inward,Vector3.UP)
		_washer(game,body,SALMON if i%2 else MINT,i)
	# Beyond the dispatch turn, racks of folded towels replace washer faces.
	for i in [14,15,16,17]:
		var right := _right(path,i)
		var rack := Node3D.new()
		rack.name = "Linen dispatch rack %d" % i
		stage.add_child(rack)
		rack.position = _set_floor(path[i],y) + right*(float(widths[i])*0.5+5.0)
		rack.basis = Basis.looking_at(right,Vector3.UP)
		_box(game,rack,Vector3(0,7.0,0),Vector3(9.5,14.0,3.5),JADE)
		for row in [2.3,5.5,8.7,11.9]:
			_box(game,rack,Vector3(0,row,2.0),Vector3(8.4,0.35,1.3),OCHRE)
			for col in [-2.6,0.0,2.6]:
				_box(game,rack,Vector3(col,row+0.7,2.1),Vector3(2.1,1.05,1.35),MILK if int(row+col+i)%2==0 else SALMON)
	# High banners face the incoming player before each major transition.
	_zone_sign(game,stage,path,widths,2,-1.0,y,"WASH & SPIN",SALMON)
	_zone_sign(game,stage,path,widths,8,1.0,y,"AIR & DRY",JADE)
	_zone_sign(game,stage,path,widths,15,1.0,y,"LINEN DISPATCH",SALMON)

static func _zone_sign(game: Node3D, stage: Node3D, path: Array, widths: Array, i: int, side: float, y: float, words: String, tint: Color) -> void:
	var right := _right(path,i)
	var sign := Node3D.new()
	sign.name = words
	stage.add_child(sign)
	sign.position = _set_floor(path[i],y+18.0)+right*side*(float(widths[i])*0.5+8.2)
	# Its positive face points toward the previous section.
	sign.basis = Basis.looking_at(_tangent(path,i), Vector3.UP)
	_box(game,sign,Vector3.ZERO,Vector3(17,3.5,0.65),tint)
	_box(game,sign,Vector3(0,-1.55,0.4),Vector3(16.4,0.18,0.19),OCHRE)
	_label(sign,Vector3(0,0,0.37),words,0.022,LIGHT)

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

static func _dispatch_cubbies(stage: Node3D, goal: Vector3, floor_y: float) -> void:
	# The front counter has a home: a deep central alcove with linen in
	# sorting compartments on its wings. Never in front of the existing counter.
	var b := ScenicBatch.new()
	var z := goal.z-8.5
	var top := goal.y+11.8
	var gap := 11.3
	var taupe := Color("#aa9a7f")
	var enamel := Color("#77978c")
	var cream := Color("#e8d6b0")
	b.box(Vector3(goal.x,(top+floor_y)*.5,z-1.6),Vector3(44,top-floor_y,1.2),Color("#5b6962"))
	b.box(Vector3(goal.x,top-.6,z+1.2),Vector3(44,1.1,5.1),enamel)
	b.box(Vector3(goal.x,top-.66,z+3.78),Vector3(44,.25,.12),cream)
	for side: float in [-1,1]:
		var w := 10.1
		var x := goal.x+side*(gap+w*.5)
		b.box(Vector3(x,(top+floor_y)*.5,z),Vector3(w,top-floor_y-.5,1.1),Color("#455953"))
		for edge: float in [-1,1]:
			b.box(Vector3(x+edge*w*.5,(top+floor_y)*.5,z+1.0),Vector3(.38,top-floor_y,2.55),enamel)
		for row in 4:
			var y := lerpf(floor_y+1.9,top-3.1,float(row)/3)
			b.box(Vector3(x,y,z+1.0),Vector3(w,.42,2.5),taupe)
			for stack in (1 if row==3 else 2):
				var dx := -2.0+stack*4.25 if row!=3 else 0.1
				var layers := 2+(row+stack)%2
				var shade: Color = [cream,Color("#cc987f"),Color("#acc9b6")][(row+stack+int(side+1))%3]
				for layer in layers:
					var offset := .2*sin(float(layer+row+stack)*2.3)
					var bundle := Vector3(x+dx+offset,y+.48+layer*.51,z+1.27)
					b.box(bundle,Vector3(3.1+.3*float(layer%2),.54,1.75),shade.darkened(.05*float(layer%2)))
					b.box(bundle+Vector3(0,-.07,.882),Vector3(2.38,.09,.025),shade.darkened(.18))
	b.finish(stage,"Folded-linen dispatch wall")
