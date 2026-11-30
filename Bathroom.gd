extends Node3D

const IVORY := Color("#fff1d4")
const TILE := Color("#beded2")
const GROUT := Color("#8cb5aa")
const TEAL := Color("#247a75")
const DARK := Color("#214f50")
const METAL := Color("#a6bfbd")
const GOLD := Color("#ffac42")
var goal := Vector3(3.5, 2.25, -167.6)
var landing_mark := Vector3(3.5, 0, -160.5)
var landing_radius := 4.0
var spawn_point := Vector3(0.8,4.8,1)
var spawn_velocity := Vector3.ZERO
var sunlight_energy := 1.0
var reel_speed := 3.5
var course_label := "PUBLIC BATHS"
var next_course := "res://Waterpark.tscn"
var next_course_label := "Try the water park"
var opening_cutscene := true
var course_link := Button.new()
var player := CharacterBody3D.new()
var camera := Camera3D.new()
var roll := Node3D.new()
var rope := MeshInstance3D.new()
var hud := Label.new()
var panel := PanelContainer.new()
var title := Label.new()
var detail := Label.new()
var button := Button.new()
var mode := "intro"
var attached := false
var waiting_for_first_shot := true
var aim_message := ""
var aim_message_time := 0.0
var anchor := Vector3.ZERO
var length_now := 0.0
var pull_limit := 0.0
var held := -2
var steer := 0.0
var touch_start := 0.0
var stall_time := 0.0
var clock := 0.0
var grinding := false
var materials := {}
var camera_from := Vector3.ZERO
var touch_height := 0.0
var reel := 0.0
var rider: Node3D
var rail_x := 0.0
var rail_end := 0.0
var tension := 0.0

func material(color: Color) -> StandardMaterial3D:
	if not materials.has(color):
		var m := StandardMaterial3D.new()
		m.albedo_color = color
		m.roughness = 0.65
		materials[color] = m
	return materials[color]

func part(parent: Node3D, pos: Vector3, mesh: PrimitiveMesh, color: Color) -> MeshInstance3D:
	var n := MeshInstance3D.new()
	n.mesh = mesh
	n.material_override = material(color)
	parent.add_child(n)
	n.position = pos
	return n

func box(pos: Vector3, size: Vector3, color: Color, kind := "", parent: Node3D = null) -> Node3D:
	if parent == null: parent = self
	var mesh := BoxMesh.new()
	mesh.size = size
	var n := part(parent,pos,mesh,color)
	if kind != "":
		var body := StaticBody3D.new()
		body.add_to_group(kind)
		n.add_child(body)
		var shape := BoxShape3D.new()
		shape.size = size
		var collider := CollisionShape3D.new()
		collider.shape = shape
		body.add_child(collider)
	return n

func oval(parent: Node3D, pos: Vector3, size: Vector3, color: Color):
	var mesh := SphereMesh.new()
	mesh.radial_segments = 16
	mesh.rings = 8
	part(parent,pos,mesh,color).scale = size

# Radial profiles share their outline across adjacent faces. Flat normals give
# ceramic rims, column mouldings and lamp glass a readable cut-stone silhouette.
func turned(parent: Node3D, pos: Vector3, profile: Array, footprint: Vector2, color: Color, sides := 14) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)
	for j in range(profile.size()-1):
		for i in range(sides):
			for corner in [Vector2i(0,0),Vector2i(1,0),Vector2i(1,1),Vector2i(0,0),Vector2i(1,1),Vector2i(0,1)]:
				var ring: Array = profile[j+corner.y]
				var angle: float = TAU*(i+corner.x)/sides
				st.add_vertex(Vector3(cos(angle)*ring[0]*footprint.x,ring[1],sin(angle)*ring[0]*footprint.y))
	st.generate_normals()
	var model := MeshInstance3D.new()
	model.mesh = st.commit()
	model.material_override = material(color)
	parent.add_child(model)
	model.position = pos
	return model

func conduit(a: Vector3, b: Vector3, radius: float, color: Color, solid := false):
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = a.distance_to(b)
	mesh.radial_segments = 9
	var n := part(self,(a+b)*0.5,mesh,color)
	n.basis = Basis(Quaternion(Vector3.UP,(b-a).normalized()))
	if solid: n.create_trimesh_collision()

const VAULT_SEGMENTS := 24

func vault_point(step: int, z: float, shell: bool) -> Vector3:
	var angle := PI*step/VAULT_SEGMENTS
	var inset := 0.0 if shell else 0.38
	return Vector3((22.0-inset)*cos(angle),8.45+(17.55-inset)*sin(angle),z)

func barrel_vault():
	for i in range(VAULT_SEGMENTS):
		var a := vault_point(i,-80,true)
		var b := vault_point(i+1,-80,true)
		var axis := b-a
		var finish := Color("#b2ad93") if i%2==0 else Color("#aaa78f")
		if abs(i+0.5-VAULT_SEGMENTS*0.5)<1.1: finish = Color("#ccd6ba")
		var panel := box((a+b)*0.5,Vector3(axis.length()+0.04,0.22,184),finish,"wall")
		panel.rotation.z = atan2(axis.y,axis.x)
		# Trapezoidal infill closes the end of the vault at the same profile.
		var corners := PackedVector3Array([Vector3(a.x,0,-172),Vector3(b.x,0,-172),Vector3(b.x,b.y,-172),Vector3(a.x,a.y,-172)])
		var surface := SurfaceTool.new()
		surface.begin(Mesh.PRIMITIVE_TRIANGLES)
		for index in [0,1,2,0,2,3]:
			surface.add_vertex(corners[index])
		surface.generate_normals()
		var end_panel := MeshInstance3D.new()
		end_panel.mesh = surface.commit()
		end_panel.material_override = material(TILE)
		add_child(end_panel)
		end_panel.create_trimesh_collision()

func arcade():
	for z in range(-158,10,20):
		for side in [-1,1]:
			var x: float = side*21.62
			var shaft := turned(self,Vector3(x,0,z),[[1.2,0],[1.2,0.32],[0.97,0.45],[0.93,0.7],[0.67,0.82],[0.55,7.7],[0.8,7.85],[0.83,8.16],[1.08,8.25],[1.08,8.62]],Vector2.ONE,Color("#bc9773"),10)
			shaft.create_trimesh_collision()
			var last := Vector3(x,8.45,z)
			for j in range(1,13):
				var next := vault_point(j if side==1 else VAULT_SEGMENTS-j,z,false)
				conduit(last,next,0.38,Color("#bc8862"),true)
				last = next
			var lantern := turned(self,Vector3(x-side*1.1,6.8,z),[[0.08,0],[0.42,0.1],[0.59,0.48],[0.46,0.92],[0.20,1.03],[0.10,1.26]],Vector2.ONE,Color("#ffdb93"),8)
			lantern.create_trimesh_collision()
			conduit(Vector3(x,8.12,z),Vector3(x-side*1.1,8.12,z),0.09,DARK)
	# Side gallery cables provide intermediate attachment heights.
	for x in [-11.5,11.5]:
		conduit(Vector3(x,8.8,9),Vector3(x,8.8,-169),0.13,GOLD,true)

# Swivel booms respond to the rider's pull. The local hit point travels with
# the arm and contributes to radial damping at the rope endpoint.
var swivels: Array[Node3D] = []
var moving_anchor: Node3D
var anchor_local := Vector3.ZERO
var anchor_velocity := Vector3.ZERO

func swivel(x: float,z: float):
	var pivot := Node3D.new()
	add_child(pivot)
	pivot.position = Vector3(x,8.4,z)
	pivot.set_meta("omega",0.0)
	swivels.append(pivot)
	var mount := turned(self,Vector3(x,0,z),[[1.1,0],[1.1,0.32],[0.7,0.54],[0.44,1],[0.34,7.95],[0.66,8.12],[0.62,8.6],[0.02,8.7]],Vector2.ONE,TEAL,12)
	mount.create_trimesh_collision()
	var arm := box(Vector3(-2.2,0,0),Vector3(4.4,0.22,0.23),GOLD,"fixture",pivot)
	arm.get_child(0).set_meta("pivot",pivot)
	var grip_end := turned(pivot,Vector3(-4.15,0,0),[[0.04,-0.6],[0.39,-0.5],[0.42,-0.22],[0.22,0],[0.05,0.22]],Vector2.ONE,Color("#ad6043"),10)
	grip_end.create_trimesh_collision()
	grip_end.get_child(0).set_meta("pivot",pivot)

func advance_swivels(dt: float):
	for pivot in swivels:
		var omega: float = pivot.get_meta("omega")
		if attached and moving_anchor==pivot:
			var tug := (player.position-anchor).normalized()*tension
			omega += (anchor-pivot.global_position).cross(tug).y*dt/68.0
		omega = clampf(omega*exp(-0.42*dt),-1.8,1.8)
		pivot.set_meta("omega",omega)
		pivot.rotate_y(omega*dt)
	if attached and is_instance_valid(moving_anchor):
		var next := moving_anchor.to_global(anchor_local)
		anchor_velocity = (next-anchor)/dt
		anchor = next

func dispatch():
	var brass := Color("#c18a55")
	var hatch := turned(self,Vector3(3.5,4.4,-168.1),[[2.9,-0.27],[3.1,-0.18],[3.14,0.14],[2.92,0.32],[2.65,0.32],[2.55,0.1],[2.56,-0.2]],Vector2.ONE,brass,24)
	hatch.rotation.x = PI/2
	hatch.create_trimesh_collision()
	var door := turned(self,Vector3(3.5,4.4,-168.46),[[0.01,0],[2.71,0],[2.71,0.15],[0.01,0.15]],Vector2.ONE,DARK,24)
	door.rotation.x = PI/2
	for i in range(9):
		var a := TAU*i/9
		conduit(Vector3(3.5+2.57*cos(a),4.4+2.57*sin(a),-168.15),Vector3(3.5+2.78*cos(a+0.08),4.4+2.78*sin(a+0.08),-167.78),0.11,METAL)
	sign_text("LINEN DISPATCH",Vector3(3.5,9.35,-167.8),0.008)
func toilet(parent: Node3D, pos: Vector3, rider: bool):
	var seat := Node3D.new()
	parent.add_child(seat)
	seat.position = pos
	turned(seat,Vector3.ZERO,[[0.02,-0.35],[0.29,-0.34],[0.30,-0.28],[0.18,-0.20],[0.19,-0.12],[0.31,-0.06],[0.38,0.09],[0.39,0.17],[0.32,0.19],[0.28,0.10],[0.10,-0.05],[0.01,-0.05]],Vector2(1,1.25),IVORY)
	turned(seat,Vector3(0,0.0,0.31),[[0.02,0],[0.29,0.02],[0.32,0.13],[0.34,0.48],[0.36,0.50],[0.35,0.54],[0.01,0.54]],Vector2(1,0.48),IVORY)
	box(Vector3(0.18,0.43,0.19),Vector3(0.13,0.045,0.055),METAL,"",seat)
	if rider:
		make_passenger(seat)

var silhouette := {}
var wreck: Node3D
var rag_center: RigidBody3D
var impact_view := Vector3.ZERO

@export var rider_finish: Material = preload("res://Vermilion.tres")
var sockets := {}

# Each mesh is built in joint-local space. Swapping its surface material
# changes the skin without changing joint positions or collision dimensions.
func sculpt(seat: Node3D, key: String, start: Vector3, end: Vector3, rings: Array, depth: float, width: float, sides: int) -> Node3D:
	var bone := Node3D.new()
	seat.add_child(bone)
	var axis := end-start
	bone.position = (start+end)*0.5
	bone.basis = Basis(Quaternion(Vector3.UP,axis.normalized()))
	var profile := [[0.0001,-axis.length()*0.5-float(rings[0][1])*0.75],[float(rings[0][1])*0.76,-axis.length()*0.5-float(rings[0][1])*0.48]]
	for ring in rings:
		profile.append([ring[1],(ring[0]-0.5)*axis.length()])
	var tip: float = rings.back()[1]
	profile.append([tip*0.78,axis.length()*0.5+tip*0.50])
	profile.append([0.0001,axis.length()*0.5+tip*0.77])
	var model := turned(bone,Vector3.ZERO,profile,Vector2(1,depth),IVORY,sides)
	model.material_override = rider_finish
	bone.set_meta("collision_size",Vector3(width,axis.length(),width*depth))
	silhouette[key] = bone
	sockets[key] = start
	return bone

func make_passenger(seat: Node3D):
	var hip := Vector3(0,0.23,-0.01)
	var neck := Vector3(0,1.12,-0.075)
	sculpt(seat,"body",hip,neck,[[0,0.13],[0.07,0.205],[0.22,0.181],[0.4,0.151],[0.59,0.177],[0.82,0.235],[0.9,0.246],[0.98,0.099],[1,0.078]],0.71,0.35,9)
	var skull := sculpt(seat,"head",neck,neck+Vector3(0.034,0.415,0.005),[[0,0.076],[0.19,0.076],[0.34,0.101],[0.68,0.148],[0.83,0.14],[0.96,0.095],[1,0.052]],0.91,0.225,8)
	skull.rotation.y += 0.15
	for eye_side in [-1,1]:
		var eye := Vector3(eye_side*0.063,0.054+eye_side*0.009,-0.098)
		oval(skull,eye,Vector3(0.086,0.096,0.072),IVORY)
		oval(skull,eye+Vector3(0.01,0.007,-0.033),Vector3(0.038,0.045,0.023),DARK)
	for side in [-1,1]:
		var id := str(side)
		var shoulder := Vector3(side*0.218,0.986,-0.06)
		var elbow := Vector3(side*0.33,0.664,0.025)
		var palm := Vector3(side*0.28,0.53,-0.39)
		var thigh := Vector3(side*0.12,0.297,0)
		var knee := Vector3(side*0.233,0.225,-0.493)
		var ankle := Vector3(side*0.24,-0.30,-0.48)
		sculpt(seat,"arm"+id,shoulder,elbow,[[0,0.103],[0.2,0.107],[0.64,0.086],[1,0.061]],0.92,0.16,7)
		sculpt(seat,"hand"+id,elbow,palm,[[0,0.062],[0.22,0.077],[0.65,0.055],[0.77,0.046],[0.85,0.063],[0.96,0.058],[1,0.029]],0.86,0.12,7)
		sculpt(seat,"thigh"+id,thigh,knee,[[0,0.108],[0.23,0.124],[0.6,0.106],[1,0.077]],0.94,0.19,8)
		var shin := sculpt(seat,"boot"+id,knee,ankle,[[0,0.078],[0.25,0.087],[0.48,0.075],[0.87,0.052],[1,0.053]],0.91,0.13,7)
		var foot := turned(shin,shin.to_local(seat.to_global(ankle+Vector3(0,-0.006,-0.052))),[[0.035,-0.036],[0.062,-0.022],[0.067,0.004],[0.055,0.049],[0.02,0.056]],Vector2(1,1.85),IVORY,8)
		foot.global_basis = seat.global_basis
		foot.material_override = rider_finish

func rigid_piece(pose: Transform3D, size: Vector3, speed: Vector3) -> RigidBody3D:
	var body := RigidBody3D.new()
	body.collision_layer = 4
	body.collision_mask = 1
	body.mass = maxf(0.18,size.length()*0.8)
	body.continuous_cd = true
	var collider := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	collider.shape = shape
	body.add_child(collider)
	wreck.add_child(body)
	body.global_transform = pose.orthonormalized()
	body.linear_velocity = speed
	return body

func joint(a: RigidBody3D, b: RigidBody3D, at: Vector3):
	var pin := PinJoint3D.new()
	wreck.add_child(pin)
	pin.global_position = at
	pin.node_a = pin.get_path_to(a)
	pin.node_b = pin.get_path_to(b)

func crash(normal: Vector3):
	release()
	mode = "crash"
	clock = 0
	wreck = Node3D.new()
	add_child(wreck)
	var speed := player.velocity.slide(normal)*0.62+normal*2.4+Vector3.UP*3.7
	var bodies := {}
	for key: String in silhouette:
		var source: Node3D = silhouette[key]
		var size: Vector3 = source.get_meta("collision_size")
		var body := rigid_piece(source.global_transform,size*0.78,speed)
		for child in source.get_children():
			body.add_child(child.duplicate())
		body.angular_velocity = Vector3(2.8,0.4,1.5)
		bodies[key] = body
	rag_center = bodies.body
	joint(bodies.body,bodies.head,rider.to_global(sockets.head))
	for side in [-1,1]:
		var id := str(side)
		for link in [["body","arm"+id],["arm"+id,"hand"+id],["body","thigh"+id],["thigh"+id,"boot"+id]]:
			joint(bodies[link[0]],bodies[link[1]],rider.to_global(sockets[link[1]]))
	for i in range(10):
		var angle := TAU*i/10.0
		var dir := Vector3(cos(angle),0,sin(angle))
		var pose := rider.global_transform
		pose.origin += dir*0.29+Vector3.UP*0.02
		var shard := rigid_piece(pose,Vector3(0.16,0.16,0.24),speed*0.34+dir*(2.0+0.24*(i%4))+Vector3.UP*(1+i%3))
		var mesh := PrismMesh.new()
		mesh.size = Vector3(0.44,0.18,0.28)
		part(shard,Vector3.ZERO,mesh,IVORY).rotation.y = -angle
		shard.angular_velocity = Vector3(i%4+2,2-i%5,4)
	for pair in [[Vector3(0,0.48,0.32),Vector3(0.7,0.07,0.25)],[Vector3(0,0.25,0.32),Vector3(0.46,0.36,0.21)]]:
		var pose := rider.global_transform
		pose.origin = rider.to_global(pair[0])
		var piece := rigid_piece(pose,pair[1],speed*0.4+Vector3(1.4,2.4,0))
		box(Vector3.ZERO,pair[1],IVORY,"",piece)
		piece.angular_velocity = Vector3(3,2,1)
	rider.hide()
	player.collision_layer = 0
	impact_view = Vector3(-2.4,1.4,-3.4)
	hud.text = "WIPEOUT"

func sign_text(words: String, pos: Vector3, scale_px: float):
	var sign_label := Label3D.new()
	sign_label.text = words
	sign_label.modulate = DARK
	sign_label.outline_size = 0
	sign_label.font_size = 64
	sign_label.pixel_size = scale_px
	add_child(sign_label)
	sign_label.position = pos

func lamp(pos: Vector3, tint: Color):
	var light := OmniLight3D.new()
	light.position = pos
	light.light_color = tint
	light.light_energy = 1.5
	light.omni_range = 19
	add_child(light)

func stall_bank(x: float, z: float, side: int):
	var rail := box(Vector3(x,3.66,z-6),Vector3(0.40,0.19,12.4),GOLD,"rail")
	rail.get_child(0).set_meta("end",z-12.2)
	for i in range(4):
		var at := z-4*i
		box(Vector3(x+side*2.1,1.85,at),Vector3(4.2,3.45,0.18),TEAL,"stall")
		if i==3: continue
		var door := box(Vector3(x,1.84,at-1.55),Vector3(0.16,3.36,2.8),TEAL,"stall")
		box(Vector3(-side*0.11,0.1,-1.10),Vector3(0.1,0.24,0.24),GOLD,"",door)
		for h in [0.35,1.35,2.35]:
			box(Vector3(x,0.10+h,at-0.08),Vector3(0.44,0.21,0.34),METAL)
		toilet(self,Vector3(x+side*2.6,0.38,at-2),false)

const INTRO_RECORD := "user://paper_intro.cfg"
const RACK := Vector3(1.47,5.035,0.84)
var plunger := Node3D.new()
var coil := Node3D.new()
var shot_time := 0.0
var flight := 0.16
var contact_normal := Vector3.DOWN
var arm_rest := Transform3D.IDENTITY
var rest_pose := {}

func make_tool():
	add_child(plunger)
	# Local +Y follows the cup lip; the tether ties to the handle's base.
	turned(plunger,Vector3.ZERO,[[0.028,-0.74],[0.057,-0.72],[0.059,-0.68],[0.047,-0.62],[0.034,-0.41],[0.039,-0.23],[0.048,-0.20]],Vector2.ONE,Color("#cd965b"),14)
	var rubber := Color("#77352d")
	turned(plunger,Vector3.ZERO,[[0.042,-0.25],[0.065,-0.24],[0.069,-0.19],[0.107,-0.174],[0.15,-0.14],[0.18,-0.09],[0.197,-0.047],[0.223,-0.027],[0.237,-0.018],[0.237,0.0],[0.212,0.009],[0.189,-0.025],[0.158,-0.08],[0.117,-0.118],[0.055,-0.142],[0.005,-0.142]],Vector2.ONE,rubber,24)
	for i in range(4):
		turned(plunger,Vector3(0,-0.682+i*0.016,0),[[0.051,-0.008],[0.063,-0.005],[0.065,0.002],[0.055,0.009]],Vector2.ONE,Color("#bba175"),14)
	turned(plunger,Vector3.ZERO,[[0.042,-0.266],[0.046,-0.264],[0.046,-0.25],[0.042,-0.248]],Vector2.ONE,METAL)
	add_child(coil)
	for i in range(4):
		var loop := TorusMesh.new()
		loop.inner_radius = 0.148
		loop.outer_radius = 0.178
		loop.rings = 14
		loop.ring_segments = 5
		part(coil,Vector3(0,0.029*i,0),loop,Color("#916743"))
	for key in silhouette: rest_pose[key] = silhouette[key].transform
	arm_rest = silhouette["hand1"].transform

func palm() -> Vector3:
	return silhouette["hand1"].to_global(Vector3(0,0.17,0))

func carry_tool():
	plunger.basis = Basis(Vector3.FORWARD,1.92)
	plunger.position = palm()+plunger.basis.y*0.50
	coil.position = rider.to_global(Vector3(0.31,0.26,0.24))
	plunger.visible = rider.visible
	coil.visible = rider.visible

func shot_pose(t: float):
	var start := palm()
	var direction := start.direction_to(anchor)
	var normal := direction.slerp(-contact_normal, smoothstep(0.65,1,t))
	plunger.basis = Basis(Quaternion(Vector3.UP,normal.normalized()))
	plunger.position = (start+direction*0.52).lerp(anchor,t)
	var knot := plunger.to_global(Vector3(0,-0.66,0))
	var line := knot-start
	rope.position = (start+knot)*0.5
	rope.basis = Basis(Quaternion(Vector3.UP,line.normalized())).scaled_local(Vector3(1,maxf(0.01,line.length()),1))
	coil.position = rider.to_global(Vector3(0.31,0.26,0.24))

func reach(side: int, point: Vector3):
	var id := str(side)
	var shoulder: Vector3 = sockets["arm"+id]
	var ray := rider.to_local(point)-shoulder
	var length_a := 0.354
	var length_b := 0.44
	var d := clampf(ray.length(),0.15,length_a+length_b-0.001)
	var direction := ray.normalized()
	var bend := Vector3(side*0.6,-1,0.35).slide(direction).normalized()
	var along := (length_a*length_a-length_b*length_b+d*d)/(2*d)
	var elbow := shoulder+direction*along+bend*sqrt(maxf(0,length_a*length_a-along*along))
	var hand := shoulder+direction*d
	for link in [["arm"+id,shoulder,elbow],["hand"+id,elbow,hand]]:
		var axis: Vector3 = link[2]-link[1]
		var limb: Node3D = silhouette[link[0]]
		limb.position = (link[1]+link[2])*0.5
		limb.basis = Basis(Quaternion(Vector3.UP,axis.normalized()))

func stall_finish():
	# The glazed rear wall is cut away by the chase camera on launch.
	var backing := Node3D.new()
	add_child(backing)
	backing.add_to_group("opening_backdrop")
	box(Vector3(0.81,5.42,2.54),Vector3(2.7,2.75,0.12),Color("#617d72"),"",backing)
	for row in range(8):
		for col in range(8):
			var glaze := [Color("#ccceaf"),Color("#d5d4ba"),Color("#c5c9ae")]
			var tile: Color = glaze[(col*7+row*5)%3] if row>2 else TEAL
			box(Vector3(-0.36+col*0.335,4.26+row*0.335,2.466),Vector3(0.327,0.327,0.045),tile,"",backing)
	box(Vector3(0.81,5.1,2.425),Vector3(2.68,0.047,0.045),GOLD,"",backing)
	box(Vector3(0.81,6.05,2.415),Vector3(0.58,0.30,0.055),DARK,"",backing)
	var plaque := Label3D.new()
	backing.add_child(plaque)
	plaque.text = "BATHS   /   01"
	plaque.font_size = 40
	plaque.pixel_size = 0.0016
	plaque.outline_size = 0
	plaque.position = Vector3(0.81,6.05,2.37)
	plaque.rotation.y = PI
	for z in [0.80,1.18]:
		box(Vector3(1.69,4.81,z),Vector3(0.1,0.25,0.08),DARK)
	for z in [0.75,2.4]:
		box(Vector3(-0.49,5.35,z),Vector3(0.17,2.59,0.06),METAL)
	conduit(Vector3(-0.42,5.42,0.92),Vector3(-0.15,5.42,0.92),0.031,METAL)
	conduit(Vector3(-0.15,5.22,0.92),Vector3(-0.15,5.42,0.92),0.031,METAL)
	conduit(Vector3(-0.38,5.22,0.92),Vector3(-0.12,5.22,0.92),0.053,Color("#ac8559"))

func bathing_hall():
	# Raised coping, water and access steps make the cut-outs read as plunge baths.
	for edges in [[-41,-121]]:
		var mid: float = (edges[0]+edges[1])*0.5
		var span: float = edges[0]-edges[1]
		var water := box(Vector3(0,-1.35,mid),Vector3(32,0.15,span-0.5),Color("#368d95"),"floor")
		var water_material := ShaderMaterial.new()
		water_material.shader = preload("res://BathWater.gdshader")
		water.material_override = water_material
		for side in [-1,1]:
			box(Vector3(side*19,0,mid),Vector3(6,0.42,span),IVORY,"fixture")
			box(Vector3(side*16,0.18,mid),Vector3(0.3,0.32,span),TEAL,"fixture")
		for i in range(4):
			box(Vector3(13,0.01-i*0.34,edges[0]-0.55-i*0.65),Vector3(4,0.3,0.7),IVORY,"fixture")
	for z in [-14,-20,-26]:
		for i in range(5):
			var x: float = 12.0+i*0.72
			box(Vector3(x,1.11,z),Vector3(0.7,2.2,0.64),TEAL,"fixture")
			box(Vector3(x+0.20,1.05,z+0.34),Vector3(0.06,0.19,0.05),GOLD)
		box(Vector3(13.4,0.52,z+1.75),Vector3(3.9,0.18,0.6),Color("#b78356"),"fixture")
		for x in [12,15]:
			box(Vector3(x,0.24,z+1.75),Vector3(0.2,0.5,0.45),DARK)
	# Opening cubicle: privacy screen, paper bracket and opposite equipment shelf.
	box(Vector3(-0.49,5.35,1.6),Vector3(0.13,2.55,2.0),TEAL,"stall")
	box(Vector3(1.72,4.94,1),Vector3(0.84,0.10,0.50),Color("#b78356"),"fixture")

func build_room():
	# Two service trenches break up the tiled concourse.
	for ends in [[12,-41],[-121,-172]]:
		var mid: float = (ends[0]+ends[1])*0.5
		var pavement := box(Vector3(0,-0.15,mid),Vector3(44,0.30,ends[0]-ends[1]),TILE,"floor")
		var glaze := ShaderMaterial.new()
		glaze.shader = preload("res://Mosaic.gdshader")
		pavement.material_override = glaze
	for edges in [[-41,-121]]:
		var mid: float = (edges[0]+edges[1])*0.5
		box(Vector3(0,-5,mid),Vector3(44,0.5,edges[0]-edges[1]),DARK,"floor")
		for edge in edges:
			box(Vector3(0,-2.46,edge),Vector3(22,4.9,0.28),TEAL,"wall")
			box(Vector3(0,0.04,edge),Vector3(44,0.08,0.55),GOLD,"fixture")
		for x in [-6,-2,2,6]:
			box(Vector3(x,-3.8,mid),Vector3(0.65,0.65,edges[0]-edges[1]),METAL,"fixture")
	box(Vector3(0.8,2.03,2.5),Vector3(4.8,4.06,4.8),TEAL,"fixture")
	stall_finish()
	box(Vector3(3.5,1.85,-168.1),Vector3(2.65,0.18,0.95),Color("#c18a55"))
	for side in [-1,1]:
		var x: float = side*22.0
		box(Vector3(x,4.225,-80),Vector3(0.23,8.45,184),Color("#e3d7b9"),"wall")
		box(Vector3(x-side*0.14,1.65,-80),Vector3(0.1,3.3,184),TEAL)
		box(Vector3(x-side*0.21,3.25,-80),Vector3(0.1,0.13,184),GOLD)
		for z in range(-168,9,4):
			box(Vector3(x-side*0.23,1.6,z),Vector3(0.04,3.16,0.036),DARK)
		for h in [0.8,1.6,2.4]:
			box(Vector3(x-side*0.23,h,-80),Vector3(0.04,0.035,184),DARK)
	barrel_vault()
	bathing_hall()
	arcade()
	swivel(12,-31)
	swivel(-18,-76)
	swivel(18,-120)
	dispatch()
	# Give the first launch a forgiving low target. Beyond it the nave is
	# uninterrupted; intermediate anchors sit off-axis in the galleries.
	box(Vector3(0,11,-2),Vector3(9,0.25,20),Color("#716756"),"wall")
	for side in [-1,1]:
		var x: float = side*12.5
		for z in range(-160,9,16):
			conduit(Vector3(side*20.9,13.6,z),Vector3(x,13.6,z),0.24,DARK,true)
			conduit(Vector3(x,13.6,z),Vector3(x,12.1,z),0.12,GOLD,true)
			var shade := turned(self,Vector3(x,11.4,z),[[0.16,0],[0.64,0.13],[0.82,0.46],[0.45,0.69],[0.16,0.78]],Vector2.ONE,Color("#efbe75"),10)
			shade.create_trimesh_collision()
		for z in range(-160,10,20):
			box(Vector3(side*21.80,6.1,z),Vector3(0.2,3.6,8),DARK)
			for dz in [-2.7,0,2.7]:
				box(Vector3(side*21.64,6.1,z+dz),Vector3(0.12,3.25,2.42),Color("#a9d6ce"))
	for z in range(-164,9,16):
		lamp(Vector3(-4,7.8,z),Color("#ffe5ae"))
		lamp(Vector3(6,7.0,z-7),Color("#bce7ff"))
	for x in [-8.5,-8.0]:
		box(Vector3(x,8.7,-80),Vector3(0.19,0.19,182),Color("#ad6746"),"fixture")
	stall_bank(-1.8,-9,-1)
	stall_bank(-9,-9,-1)
	stall_bank(-9,-24,-1)
	# Linen sorting and washing share a service wall at the far end.
	box(Vector3(21.6,2.05,-159),Vector3(0.5,4.1,22),TEAL,"fixture")
	for z in [-152,-157,-162,-167]:
		box(Vector3(19.1,1.5,z),Vector3(5.6,0.40,2.4),IVORY,"fixture")
		oval(self,Vector3(18.2,1.7,z),Vector3(2.5,0.18,1.55),GROUT)
		box(Vector3(19.3,2.05,z),Vector3(0.18,0.68,0.18),METAL)
		box(Vector3(19.0,2.35,z),Vector3(0.7,0.13,0.15),METAL)
		box(Vector3(21.32,3.8,z),Vector3(0.12,3.4,3.6),GOLD)
		box(Vector3(21.22,3.8,z),Vector3(0.09,3.18,3.38),Color("#95becb"))
	sign_text("B A T H S    •    1 9 3 2",Vector3(1.4,6.3,-171.8),0.005)

func build_finish():
	add_child(roll)
	roll.position = goal
	var paper := CylinderMesh.new()
	paper.top_radius = 0.33
	paper.bottom_radius = 0.33
	paper.height = 0.55
	part(roll,Vector3.ZERO,paper,IVORY).rotation.z = PI/2
	var core := CylinderMesh.new()
	core.top_radius = 0.12
	core.bottom_radius = 0.12
	core.height = 0.56
	part(roll,Vector3.ZERO,core,DARK).rotation.z = PI/2
	box(Vector3(0,-0.24,0.27),Vector3(0.54,0.44,0.04),IVORY,"",roll)
	var ring := TorusMesh.new()
	ring.inner_radius = landing_radius-0.20
	ring.outer_radius = landing_radius
	ring.rings = 64
	ring.ring_segments = 6
	var paint := Color("#ecc879")
	var boundary := part(self,landing_mark+Vector3.UP*0.019,ring,paint)
	boundary.scale.y = 0.09
	for side in [-1,1]:
		for offset in [0.0,1.1]:
			var stripe := box(landing_mark+Vector3(side*0.52,0.018,0.6+offset),Vector3(1.40,0.023,0.20),paint)
			stripe.rotation.y = side*0.68
	var marker_label := Label3D.new()
	add_child(marker_label)
	marker_label.text = "LAND HERE"
	marker_label.modulate = paint
	marker_label.outline_size = 0
	marker_label.font_size = 92
	marker_label.pixel_size = 0.011
	marker_label.position = landing_mark+Vector3(0,0.035,-1.1)
	marker_label.rotation.x = -PI*0.5

func _ready():
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = TILE
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color.WHITE
	env.ambient_light_energy = 0.48
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	var world := WorldEnvironment.new()
	world.environment = env
	add_child(world)
	var light := DirectionalLight3D.new()
	add_child(light)
	light.rotation_degrees = Vector3(-62,-34,0)
	light.light_energy = sunlight_energy
	light.shadow_enabled = true
	build_room()
	build_finish()
	add_child(player)
	var cs := CollisionShape3D.new()
	var ball := SphereShape3D.new()
	ball.radius = 0.34
	cs.shape = ball
	player.add_child(cs)
	toilet(player,Vector3.ZERO,true)
	rider = player.get_child(-1)
	add_child(camera)
	camera.fov = 79
	camera.current = true
	var cable := CylinderMesh.new()
	cable.top_radius = 0.044
	cable.bottom_radius = 0.044
	cable.height = 1
	rope.mesh = cable
	rope.material_override = material(Color("#a5784b"))
	add_child(rope)
	rope.hide()
	make_tool()
	build_ui()
	reset()
	if not opening_cutscene or FileAccess.file_exists(INTRO_RECORD):
		ready_to_swing()
	else:
		mode = "search"
		panel.hide()
		plunger.position = RACK
		plunger.rotation = Vector3(PI,0,0)
		coil.position = RACK+Vector3(0.25,0.0,0)

func build_ui():
	var layer := CanvasLayer.new()
	add_child(layer)
	layer.add_child(hud)
	hud.position = Vector2(18,20)
	hud.add_theme_constant_override("outline_size",5)
	hud.text = course_label
	layer.add_child(panel)
	panel.anchor_left = 0.06
	panel.anchor_right = 0.94
	panel.anchor_top = 0.55
	panel.anchor_bottom = 0.55
	var style := StyleBoxFlat.new()
	style.bg_color = DARK
	style.set_corner_radius_all(14)
	for side in [SIDE_LEFT,SIDE_RIGHT,SIDE_TOP,SIDE_BOTTOM]:
		style.set_content_margin(side,18)
	panel.add_theme_stylebox_override("panel",style)
	var stack := VBoxContainer.new()
	panel.add_child(stack)
	stack.add_theme_constant_override("separation",10)
	stack.add_child(title)
	title.add_theme_font_size_override("font_size",30)
	title.modulate = GOLD
	stack.add_child(detail)
	detail.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	stack.add_child(button)
	button.pressed.connect(begin)
	stack.add_child(course_link)
	course_link.text = next_course_label
	course_link.pressed.connect(func(): get_tree().change_scene_to_file(next_course))
	for control in [button, course_link]:
		control.gui_input.connect(handle_menu_touch.bind(control))

func handle_menu_touch(event: InputEvent, control: Button):
	if event is InputEventScreenTouch and not event.pressed and not event.canceled:
		if Rect2(Vector2.ZERO, control.size).has_point(event.position):
			control.accept_event()
			control.pressed.emit()

func show_card(head: String, body: String, action: String):
	title.text = head
	detail.text = body
	button.text = action
	course_link.visible = mode == "ready" or head == "ROLL SECURED!"
	panel.show()

func reset():
	camera.fov = 79
	moving_anchor = null
	for pivot in swivels:
		pivot.rotation.y = 0
		pivot.set_meta("omega",0.0)
	if is_instance_valid(wreck): wreck.queue_free()
	rider.show()
	player.collision_layer = 1
	roll.position = goal
	rider.rotation = Vector3.ZERO
	rider.scale = Vector3.ONE
	player.position = spawn_point
	player.velocity = spawn_velocity
	attached = false
	waiting_for_first_shot = true
	aim_message_time = 0.0
	held = -2
	grinding = false
	stall_time = 0
	steer = 0
	clock = 0
	rope.hide()
	update_camera(1)

func begin():
	if mode == "ready":
		panel.hide()
		mode = "play"
		player.velocity = Vector3.ZERO
		hud.text = "HOLD A SURFACE TO SHOOT"
		clock = 0
	else:
		reset()
		ready_to_swing()

func ready_to_swing():
	for key in rest_pose: silhouette[key].transform = rest_pose[key]
	get_tree().call_group("opening_backdrop","hide")
	carry_tool()
	mode = "ready"
	update_camera(1)
	hud.text = course_label
	show_card("THE LAST ROLL","Tap and hold a wall, arch, or fixture to shoot the plunger. Drag to steer and shorten the rope. Release to fly.","Start")

func update_camera(weight: float):
	var back := player.position+Vector3(1.55,1.1,5.3)
	back.x = clampf(back.x,-21.6,21.6)
	back.y = minf(back.y,25.3)
	camera.position = camera.position.lerp(back,weight)
	camera.look_at(player.position+Vector3(0,2.65,-4.1))

func grip(point: Vector2, id: int):
	if mode != "play" or held != -2: return
	var origin := camera.project_ray_origin(point)
	var query := PhysicsRayQueryParameters3D.create(origin,origin+camera.project_ray_normal(point)*65)
	query.exclude = [player.get_rid()]
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	if hit.is_empty() or hit.collider.is_in_group("floor"):
		show_aim_message("AIM AT A WALL, ARCH, OR FIXTURE")
		return
	contact_normal = hit.normal
	anchor = hit.position
	length_now = player.position.distance_to(anchor)
	if length_now > 32 or length_now < 0.6:
		show_aim_message("AIM AT A SURFACE WITHIN 32 M")
		return
	pull_limit = maxf(1.4,length_now*0.72)
	moving_anchor = hit.collider.get_meta("pivot") if hit.collider.has_meta("pivot") else null
	if moving_anchor: anchor_local = moving_anchor.to_local(anchor)
	anchor_velocity = Vector3.ZERO
	tension = 0
	attached = true
	waiting_for_first_shot = false
	aim_message_time = 0.0
	held = id
	touch_start = point.x
	touch_height = point.y
	reel = 0
	if grinding: player.velocity.y = 3
	grinding = false
	shot_time = 0
	flight = clampf(length_now/105.0,0.09,0.21)
	rope.show()
	shot_pose(0)

func show_aim_message(message: String):
	aim_message = message
	aim_message_time = 1.5
	hud.text = message

func release():
	attached = false
	held = -2
	steer = 0
	rope.hide()

func _unhandled_input(e: InputEvent):
	if e is InputEventKey and e.pressed and e.keycode == KEY_R and mode != "intro":
		reset()
		ready_to_swing()
	if e is InputEventScreenTouch:
		if e.pressed: grip(e.position,e.index)
		elif held == e.index: release()
	elif e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
		if e.pressed: grip(e.position,-1)
		elif held == -1: release()
	elif (e is InputEventScreenDrag and e.index == held) or (e is InputEventMouseMotion and held == -1):
		reel = clampf((e.position.y-touch_height)/100,-1,1)
		steer = clampf((e.position.x-touch_start)/70,-1,1)

func end_run(won: bool, reason: String):
	mode = "end"
	release()
	show_card("ROLL SECURED!" if won else "WIPEOUT",reason,"Run it again")

func _physics_process(dt: float):
	advance_swivels(dt)
	roll.rotation.y += dt*1.4
	if mode == "crash":
		plunger.hide()
		coil.hide()
		clock += dt
		var target := rag_center.global_position
		var eye := target+impact_view
		eye.x = clampf(eye.x,-21.5,21.5)
		eye.y = maxf(eye.y,0.65)
		camera.position = camera.position.lerp(eye,1-exp(-5*dt))
		camera.look_at(target)
		if clock>2.5: end_run(false,"The porcelain took the hit.")
		return
	if mode == "search":
		clock += dt
		hud.text = "PAPER…?" if clock<0.95 else "OH NO. EMPTY."
		var look := smoothstep(0.15,0.78,clock)*(1-smoothstep(1.6,2.1,clock))
		silhouette.head.rotation.y = 0.15+look*0.88
		silhouette.head.rotation.x = -look*0.31
		var hand := Vector3(0.53,5.34,0.64).lerp(Vector3(-0.12,5.23,0.92),look)
		reach(-1,hand)
		camera.position = player.position+Vector3(-0.12,1.00,-1.83).lerp(Vector3(0.02,0.77,-1.57),look)
		camera.look_at(player.position+Vector3(-0.16-0.20*look,0.68,0))
		if clock>2.1:
			mode = "pickup"
			clock = 0
		return
	if mode == "pickup":
		clock += dt
		var anticipate := smoothstep(0.02,0.36,clock)
		var extend := smoothstep(0.35,1.04,clock)
		var lift := smoothstep(1.08,2.02,clock)
		silhouette.head.rotation.y = 0.15-0.85*anticipate+0.34*lift
		silhouette.head.rotation.x = -0.28+0.40*lift
		rider.rotation.z = -0.12*extend*(1-lift)
		var side_pose := Quaternion(Vector3.FORWARD,1.92)
		plunger.quaternion = Quaternion(Vector3.RIGHT,PI).slerp(side_pose,lift)
		var grip_pos := (RACK+Vector3.UP*0.5).lerp(player.position+Vector3(0.38,0.74,-0.22),lift)
		reach(1,(player.position+Vector3(0.28,0.53,-0.39)).lerp(grip_pos,extend))
		plunger.position = RACK.lerp(palm()+plunger.basis.y*0.5,smoothstep(1.04,1.19,clock))
		var lag := smoothstep(1.28,2.1,clock)
		coil.position = (RACK+Vector3(0.25,0,0)).lerp(rider.to_global(Vector3(0.31,0.26,0.24)),lag)+Vector3.UP*sin(PI*lag)*0.10
		camera.position = player.position+Vector3(0.34+0.46*anticipate,0.94+0.10*lift,-1.84+0.15*extend)
		camera.look_at(player.position+Vector3(0.30+0.15*extend,0.69,0))
		hud.text = ""
		if clock>2.35:
			clock = 0
			mode = "reveal"
		return
	if mode == "reveal":
		clock += dt
		hud.text = "THERE IT IS."
		var t := smoothstep(0,2.2,clock)
		camera.position = (player.position+Vector3(0,3,-3)).lerp(landing_mark+Vector3(-3,5,8),t)
		camera.look_at(goal.lerp(landing_mark,smoothstep(2.05,2.95,clock)*0.7))
		if clock>3.2:
			var record := ConfigFile.new()
			record.set_value("intro","seen",true)
			record.save(INTRO_RECORD)
			ready_to_swing()
		return
	if mode == "landing":
		carry_tool()
		clock += dt
		var bounce := sin(PI*clampf(clock/0.38,0,1))
		rider.scale = Vector3(1+bounce*0.14,1-bounce*0.25,1+bounce*0.14)
		rider.rotation = rider.rotation.lerp(Vector3(0,0.6,0),dt*6)
		roll.position = goal.lerp(player.position+Vector3(-0.38,0.65,-0.25),smoothstep(0,0.48,clock))
		camera.position = camera_from.lerp(player.position+Vector3(-2.35,2.1,-3.4),smoothstep(0,1.2,clock))
		camera.look_at(player.position+Vector3.UP*0.55)
		if clock>1.65: end_run(true,"Special delivery. Paper at last.")
		return
	if mode != "play": return
	aim_message_time = maxf(0.0, aim_message_time-dt)
	if waiting_for_first_shot:
		if aim_message_time == 0.0: hud.text = "HOLD A SURFACE TO SHOOT"
		return
	var axis := clampf(Input.get_axis("ui_left","ui_right")+steer,-1,1)
	var steering := Vector3.RIGHT
	if attached:
		var normal := (anchor-player.position).normalized()
		steering = steering.slide(normal)
	player.velocity += steering*axis*13*dt
	if grinding:
		player.velocity = Vector3(axis*3,0,-maxf(8,-player.velocity.z))
		if player.position.z < rail_end or absf(player.position.x-rail_x)>0.35:
			grinding = false
			player.velocity.y = 2.0
	else:
		player.velocity.y -= 14.5*dt
	if attached: shot_time += dt
	if attached and shot_time >= flight:
		# A slack line applies no force. A taut line pulls only along its axis,
		# leaving tangential velocity intact through the bottom of the arc.
		length_now = move_toward(length_now,clampf(pull_limit-reel*3.8,1.4,32), (reel_speed+absf(reel)*3.0)*dt)
		var line := anchor-player.position
		var radial := line.normalized()
		var stretch := line.length()-length_now
		tension = clampf(95*stretch-12*(player.velocity-anchor_velocity).dot(radial),0,90) if stretch>0 else 0.0
		player.velocity += radial*tension*dt
	player.velocity = player.velocity.limit_length(24)
	rider.rotation.z = lerp_angle(rider.rotation.z,-player.velocity.x*0.045,dt*5)
	rider.rotation.x = lerp_angle(rider.rotation.x,-player.velocity.y*0.038,dt*5)
	camera.fov = lerpf(camera.fov,70+player.velocity.length()*0.7,dt*2)
	var impact := player.move_and_collide(player.velocity*dt)
	if impact:
		var body := impact.get_collider() as Node3D
		var floor_distance := Vector2(player.position.x-landing_mark.x,player.position.z-landing_mark.z).length()
		if body.is_in_group("floor") and impact.get_normal().y>0.65 and floor_distance<=landing_radius:
			release()
			player.velocity = Vector3.ZERO
			camera_from = camera.position
			clock = 0
			mode = "landing"
			hud.text = "PAPER SECURED"
			return
		if body.is_in_group("slide") and impact.get_normal().y>0.65:
			var normal := impact.get_normal()
			player.velocity = player.velocity.slide(normal)
			var flow: Vector3 = body.get_meta("flow")
			player.velocity += flow * maxf(0,22-player.velocity.dot(flow))*dt*4.0
			var followup := player.move_and_collide(impact.get_remainder().slide(normal))
			if followup and followup.get_normal().y<0.65:
				crash(followup.get_normal())
				return
		elif body.is_in_group("rail") and impact.get_normal().y>0.65:
			release()
			grinding = true
			rail_x = body.global_position.x
			rail_end = body.get_meta("end")
			player.position.y = body.global_position.y+0.46
			player.velocity.y = 0
		else:
			crash(impact.get_normal())
			return
	stall_time = stall_time+dt if player.velocity.length()<1.2 else 0.0
	if stall_time>1.6 or player.position.z>5:
		end_run(false,"Out of momentum. Try a fresh anchor just before the top of your arc.")
		return
	if attached:
		shot_pose(minf(1,shot_time/flight))
	else:
		carry_tool()
	hud.text = aim_message if aim_message_time>0 else ("DIVIDER GRIND" if grinding else course_label) + "    /    %d m" % ceili(player.position.distance_to(landing_mark))
	update_camera(1-exp(-12*dt))
