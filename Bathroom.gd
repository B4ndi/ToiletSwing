extends Node3D

const IVORY := Color("#fff7e9")
const TILE := Color("#cce8db")
const GROUT := Color("#8cb5aa")
const TEAL := Color("#168c88")
const DARK := Color("#214f50")
const METAL := Color("#a6bfbd")
const GOLD := Color("#ffb83e")
const MAX_ROPE_REACH := 40.0
const TRICK_DURATION := 0.58
const FLICK_DISTANCE := 52.0
var goal := Vector3(3.5, 2.25, -167.6)
var landing_mark := Vector3(3.5, 0, -160.5)
var landing_radius := 4.0
var spawn_point := Vector3(0.8,0.38,1)
var spawn_velocity := Vector3.ZERO
var sunlight_energy := 1.0
var reel_speed := 3.5
var course_label := "PUBLIC BATHS"
var next_course := "res://FoldedBathhouse.tscn"
var launch_tutorial := true
var free_swing := false
var roll_secured := false
var dry_landing := false
var tutorial_step: int
var stall_backdrop: Node3D
var paper_spool: MeshInstance3D
var course_link := Button.new()
var courses := HBoxContainer.new()
var look_pad := Label.new()
var wind := AudioStreamPlayer.new()
var player := CharacterBody3D.new()
var rider_heading := Node3D.new()
var rider_pivot := Node3D.new()
var trick_window := 0.0
var trick_remaining := 0.0
var trick_axis := Vector3.UP
var trick_sign := 1.0
var trick_name := ""
var trick_feedback := 0.0
var gesture_pointer := -2
var gesture_origin := Vector2.ZERO
var gesture_last := Vector2.ZERO
var gesture_time := 0.0
var chase = preload("res://TraversalCamera.gd").new()
var view_pointer := -2
var view_last := Vector2.ZERO
var missed_shots := 0
var floor_contacts := 0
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
var clearance_clock := 0.0
var held := -2
var steer := 0.0
var touch_start := 0.0
var stall_time := 0.0
var clock := 0.0
var grinding := false
var materials := {}
var finishes = preload("res://BathSurfaces.gd").new()
var camera_from := Vector3.ZERO
var touch_height := 0.0
var reel := 0.0
var rider: Node3D
var rail_x := 0.0
var rail_end := 0.0
var tension := 0.0

func material(color: Color) -> StandardMaterial3D:
	if not materials.has(color):
		var kind := "painted_metal"
		if color in [IVORY, TILE]: kind = "ceramic"
		elif color == GROUT: kind = "grout"
		elif color in [METAL, GOLD]: kind = "brushed_steel"
		elif color == DARK: kind = "rubber"
		var m: StandardMaterial3D = finishes.finish(kind, color)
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
		if kind == "start_stall": body.collision_layer = START_STALL_LAYER
		if kind == "water": body.collision_layer = WATER_LAYER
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

func spill_bowl(speed: Vector3):
	var bowl := rider.to_global(Vector3(0, 0.22, -0.09))
	var splash := CPUParticles3D.new()
	splash.name = "WaterSpill"
	splash.emitting = false
	splash.one_shot = true
	splash.amount = 32
	splash.lifetime = 0.65
	splash.explosiveness = 1.0
	splash.direction = (speed * 0.22 + Vector3.UP).normalized()
	splash.spread = 65.0
	splash.gravity = Vector3.DOWN * 13.0
	splash.initial_velocity_min = 2.0
	splash.initial_velocity_max = 5.2
	splash.scale_amount_min = 0.5
	splash.scale_amount_max = 1.4
	var droplet := SphereMesh.new()
	droplet.radius = 0.038
	droplet.height = 0.11
	droplet.radial_segments = 6
	droplet.rings = 3
	droplet.material = material(Color("#70cddd"))
	splash.mesh = droplet
	wreck.add_child(splash)
	splash.global_position = bowl
	splash.emitting = true

	var piece := rigid_piece(Transform3D(Basis.IDENTITY, bowl), Vector3(0.20, 0.17, 0.19),
		speed * 0.42 + Vector3.UP * 1.2)
	piece.name = "BowlContents"
	piece.angular_velocity = Vector3(4.0, 2.0, -3.0)
	var brown := Color("#815033")
	oval(piece, Vector3(0, -0.045, 0), Vector3(0.20, 0.12, 0.18), brown)
	oval(piece, Vector3(0.012, 0.025, 0), Vector3(0.15, 0.105, 0.14), brown)
	oval(piece, Vector3(0.025, 0.077, 0), Vector3(0.085, 0.09, 0.083), brown)

func crash(normal: Vector3, pool := AABB()):
	release()
	mode = "crash"
	gesture_pointer = -2
	clock = 0
	wreck = Node3D.new()
	add_child(wreck)
	wreck_water = pool
	var speed := player.velocity.slide(normal)*0.62+normal*2.4+Vector3.UP*3.7
	if pool.has_volume():
		speed = player.velocity.slide(normal) * 0.42 + Vector3.DOWN * 1.5
	spill_bowl(speed)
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

func float_wreck():
	if not wreck_water.has_volume():
		return
	var surface := wreck_water.end.y
	for child in wreck.get_children():
		var body := child as RigidBody3D
		if body == null:
			continue
		var position := body.global_position
		if position.x < wreck_water.position.x or position.x > wreck_water.end.x:
			continue
		if position.z < wreck_water.position.z or position.z > wreck_water.end.z:
			continue
		var submerged := clampf((surface + 0.08 - position.y) / 0.22, 0.0, 1.0)
		if submerged > 0.0:
			var lift := Vector3.UP * 20.0
			body.apply_central_force((lift - body.linear_velocity * 6.5) * body.mass * submerged)
			body.apply_torque(-body.angular_velocity * body.mass * submerged * 0.16)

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
		box(Vector3(x + side * 1.25, 1.15, at), Vector3(2.5, 2.10, 0.14), TEAL, "stall")
		if i==3: continue
		var door := box(Vector3(x, 1.14, at - 1.55), Vector3(0.14, 2.04, 2.15), TEAL, "stall")
		box(Vector3(-side * 0.09, 0.03, -0.82), Vector3(0.07, 0.13, 0.13), GOLD, "", door)
		for h in [0.35, 1.1, 1.85]:
			box(Vector3(x, h, at - 0.08), Vector3(0.24, 0.14, 0.22), METAL)
		toilet(self, Vector3(x + side * 1.63, 0.38, at - 2), false)

const START_STALL_LAYER := 8
const WATER_LAYER := 16
const PLUNGE_SURFACE_LAYER := 32
const RACK_OFFSET := Vector3(0.76, 0.21, -0.12)
const PLUNGER_GRIP := 0.44
const PLUNGER_KNOT := -0.61
var plunger := Node3D.new()
var coil := Node3D.new()
var shot_time := 0.0
var flight := 0.16
var contact_normal := Vector3.DOWN
var arm_rest := Transform3D.IDENTITY
var rest_pose := {}
var wreck_water := AABB()

func make_tool():
	add_child(plunger)
	# Local +Y follows the cup lip; the tether ties to the handle's base.
	turned(plunger, Vector3.ZERO, [[0.004,-0.65],[0.028,-0.64],[0.031,-0.62],[0.031,-0.56],[0.022,-0.50],[0.022,-0.19],[0.028,-0.15]], Vector2.ONE, Color("#cd965b"), 14)
	var rubber := Color("#77352d")
	turned(plunger, Vector3.ZERO, [[0.026,-0.19],[0.044,-0.18],[0.049,-0.137],[0.081,-0.12],[0.109,-0.083],[0.132,-0.041],[0.147,-0.018],[0.15,0.0],[0.135,0.004],[0.12,-0.027],[0.096,-0.06],[0.048,-0.102],[0.004,-0.104]], Vector2.ONE, rubber, 20)
	for i in range(3):
		turned(plunger, Vector3(0, PLUNGER_KNOT + i * 0.012, 0),
			[[0.029,-0.006],[0.037,-0.003],[0.037,0.003],[0.029,0.006]], Vector2.ONE, Color("#bba175"), 12)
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
	plunger.position = palm() + plunger.basis.y * PLUNGER_GRIP
	coil.position = rider.to_global(Vector3(0.31,0.26,0.24))
	plunger.visible = rider.visible
	coil.visible = rider.visible

func shot_pose(t: float):
	var start := palm()
	var direction := start.direction_to(anchor)
	var normal := direction.slerp(-contact_normal, smoothstep(0.65,1,t))
	plunger.basis = Basis(Quaternion(Vector3.UP,normal.normalized()))
	plunger.position = (start + direction * PLUNGER_GRIP).lerp(anchor,t)
	var knot := plunger.to_global(Vector3(0, PLUNGER_KNOT, 0))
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

func build_start_stall():
	# Place fixtures relative to Shitter so every course shares the same scale.
	var stall := Node3D.new()
	stall.name = "StartStall"
	add_child(stall)
	stall.position = spawn_point
	stall_backdrop = Node3D.new()
	stall.add_child(stall_backdrop)
	box(Vector3(0, 0.75, 1.23), Vector3(2.4, 2.22, 0.12), Color("#617d72"), "", stall_backdrop)
	for row in range(7):
		for col in range(8):
			var tile := Color("#d5d4ba") if (col + row) % 3 > 0 else Color("#c5c9ae")
			if row < 2: tile = TEAL
			box(Vector3(-1.05 + col * 0.30, -0.18 + row * 0.31, 1.155),
				Vector3(0.289, 0.30, 0.045), tile, "", stall_backdrop)
	box(Vector3(0, -0.395, 0.34), Vector3(2.4, 0.13, 2.80), GROUT, "start_stall", stall)
	box(Vector3(0, 0.75, 1.23), Vector3(2.4, 2.22, 0.12), TEAL, "start_stall", stall).hide()
	for side in [-1, 1]:
		box(Vector3(side * 1.19, 0.80, 0.59), Vector3(0.12, 2.05, 1.32), TEAL, "start_stall", stall)
		box(Vector3(side * 1.19, 0.80, -0.07), Vector3(0.13, 2.07, 0.08), METAL, "", stall)
	box(RACK_OFFSET - Vector3(0, 0.06, 0), Vector3(0.52, 0.10, 0.37), Color("#b78356"), "start_stall", stall)
	box(Vector3(-0.92, 0.52, -0.13), Vector3(0.23, 0.12, 0.28), METAL, "start_stall", stall)
	var core := CylinderMesh.new()
	core.top_radius = 0.065
	core.bottom_radius = 0.065
	core.height = 0.20
	paper_spool = part(stall, Vector3(-0.79, 0.52, -0.13), core, Color("#ae885e"))
	paper_spool.rotation.z = PI / 2.0
	box(Vector3(0, 1.46, 1.13), Vector3(0.64, 0.24, 0.04), DARK, "", stall_backdrop)
	var plaque := Label3D.new()
	stall_backdrop.add_child(plaque)
	plaque.text = course_label
	plaque.font_size = 40
	plaque.pixel_size = 0.0014
	plaque.outline_size = 0
	plaque.position = Vector3(0, 1.46, 1.102)
	plaque.rotation.y = PI

func pool_surface(center: Vector3, size: Vector2, depth: float):
	var water := box(center - Vector3.UP * 0.04, Vector3(size.x, 0.08, size.y), TEAL, "water")
	var shader := ShaderMaterial.new()
	shader.shader = preload("res://BathWater.gdshader")
	water.material_override = shader
	var bounds := AABB(center - Vector3(size.x / 2.0, depth, size.y / 2.0),
		Vector3(size.x, depth, size.y))
	water.get_child(0).set_meta("pool_bounds", bounds)

func register_plunge_surfaces():
	for node in find_children("*", "MeshInstance3D", true, false):
		var model := node as MeshInstance3D
		if model.mesh == null or not model.visible or stall_backdrop.is_ancestor_of(model):
			continue
		# Solid geometry already has a collider. Decorative meshes get aim-only shapes.
		if model.find_children("*", "StaticBody3D", false, false).size() > 0:
			continue
		var shape: Shape3D
		if model.mesh is BoxMesh:
			var bounds := BoxShape3D.new()
			bounds.size = model.mesh.size
			shape = bounds
		else:
			shape = model.mesh.create_trimesh_shape()
		if shape == null:
			continue
		var target := StaticBody3D.new()
		target.collision_layer = PLUNGE_SURFACE_LAYER
		target.collision_mask = 0
		var collider := CollisionShape3D.new()
		collider.shape = shape
		target.add_child(collider)
		model.add_child(target)

func bathing_hall():
	# Raised coping, water and access steps make the cut-outs read as plunge baths.
	for edges in [[-41,-121]]:
		var mid: float = (edges[0]+edges[1])*0.5
		var span: float = edges[0]-edges[1]
		pool_surface(Vector3(0, -1.275, mid), Vector2(32, span - 0.5), 3.5)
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
	var launch_beam := box(Vector3(0.8, 5.6, -5), Vector3(5.6, 0.38, 2.6), GOLD, "fixture")
	for side in [-1, 1]:
		box(Vector3(side * 2.35, -0.20, 0), Vector3(0.20, 0.05, 2.3), IVORY, "", launch_beam)
		conduit(Vector3(0.8 + side * 2.45, 5.6, -5), Vector3(0.8 + side * 2.45, 13.5, -5), 0.08, METAL)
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

func build_roll():
	add_child(roll)
	roll.position = goal
	var paper := CylinderMesh.new()
	paper.top_radius = 0.33
	paper.bottom_radius = 0.33
	paper.height = 0.55
	var sheet := part(roll,Vector3.ZERO,paper,IVORY)
	sheet.rotation.z = PI/2
	sheet.material_override = finishes.finish("paper", IVORY)
	var core := CylinderMesh.new()
	core.top_radius = 0.12
	core.bottom_radius = 0.12
	core.height = 0.56
	part(roll,Vector3.ZERO,core,DARK).rotation.z = PI/2
	box(Vector3(0,-0.24,0.27),Vector3(0.54,0.44,0.04),IVORY,"",roll)

func build_finish():
	build_roll()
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
	configure_environment(env)
	var world := WorldEnvironment.new()
	world.environment = env
	add_child(world)
	var light := DirectionalLight3D.new()
	add_child(light)
	light.rotation_degrees = Vector3(-62,-34,0)
	light.light_energy = sunlight_energy
	light.shadow_enabled = true
	build_room()
	build_start_stall()
	build_finish()
	register_plunge_surfaces()
	add_child(player)
	player.collision_mask |= START_STALL_LAYER | WATER_LAYER
	var cs := CollisionShape3D.new()
	var ball := SphereShape3D.new()
	ball.radius = 0.34
	cs.shape = ball
	player.add_child(cs)
	player.add_child(rider_heading)
	rider_heading.add_child(rider_pivot)
	toilet(rider_pivot, Vector3.ZERO, true)
	rider = rider_pivot.get_child(0)
	add_child(camera)
	camera.fov = 79
	camera.current = true
	add_child(wind)
	wind.stream = preload("res://assets/swing-wind.ogg")
	wind.volume_db = -80
	if DisplayServer.get_name() != "headless": wind.play()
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
	mode = "search"
	panel.hide()
	stall_backdrop.show()
	plunger.position = spawn_point + RACK_OFFSET
	plunger.rotation = Vector3(PI, 0, 0)
	coil.position = plunger.position + Vector3(0.25, 0, 0)

func configure_environment(_environment: Environment):
	pass

func build_ui():
	var layer := CanvasLayer.new()
	add_child(layer)
	layer.add_child(hud)
	hud.position = Vector2(26, 28)
	hud.add_theme_font_size_override("font_size", 15)
	hud.add_theme_constant_override("outline_size", 5)
	hud.text = course_label
	layer.add_child(panel)
	panel.anchor_left = 0.055
	panel.anchor_right = 0.945
	panel.anchor_top = 0.57
	panel.anchor_bottom = 0.57
	var style := menu_surface(Color("#14282cf5"), 22)
	style.border_color = Color("#91b5ae42")
	style.set_border_width_all(1)
	style.shadow_color = Color("#0a171b66")
	style.shadow_size = 10
	style.shadow_offset = Vector2(0, 5)
	for side in [SIDE_LEFT,SIDE_RIGHT,SIDE_TOP,SIDE_BOTTOM]:
		style.set_content_margin(side, 22)
	panel.add_theme_stylebox_override("panel",style)
	var stack := VBoxContainer.new()
	panel.add_child(stack)
	stack.add_theme_constant_override("separation", 10)
	stack.add_child(title)
	title.add_theme_font_size_override("font_size", 36)
	title.add_theme_color_override("font_color", IVORY)
	title.add_theme_constant_override("outline_size", 1)
	title.add_theme_color_override("font_outline_color", Color("#b77635"))
	stack.add_child(detail)
	detail.add_theme_font_size_override("font_size", 17)
	detail.add_theme_color_override("font_color", Color("#c9dfda"))
	detail.add_theme_constant_override("line_spacing", 4)
	detail.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	stack.add_spacer(false).custom_minimum_size.y = 2
	stack.add_child(button)
	button.pressed.connect(begin)
	stack.add_child(courses)
	courses.add_child(course_link)
	course_link.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	course_link.text = course_name(next_course)
	course_link.pressed.connect(func(): get_tree().change_scene_to_file(next_course))
	style_menu_button(button, Color("#ffbf4a"), Color("#ffda82"), Color("#eb9a31"), Color("#243b3a"))
	style_menu_button(course_link, Color("#254047"), Color("#30535a"), Color("#21383e"), Color("#e7f4ef"))
	var alternate := Button.new()
	courses.add_child(alternate)
	alternate.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for path in ["res://Bathroom.tscn", "res://FoldedBathhouse.tscn", "res://Waterpark.tscn"]:
		if path != scene_file_path and path != next_course:
			alternate.text = course_name(path)
			alternate.pressed.connect(func(): get_tree().change_scene_to_file(path))
			break
	style_menu_button(alternate, Color("#254047"), Color("#30535a"), Color("#21383e"), Color("#e7f4ef"))
	for link in [course_link,alternate]: link.add_theme_font_size_override("font_size",15)
	layer.add_child(look_pad)
	look_pad.text = "Look"
	look_pad.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	look_pad.offset_left = -83
	look_pad.offset_top = 12
	look_pad.offset_right = -12
	look_pad.offset_bottom = 60
	look_pad.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	look_pad.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	look_pad.add_theme_stylebox_override("normal",menu_surface(Color("#162a30aa"),18))
	look_pad.mouse_filter = Control.MOUSE_FILTER_STOP
	look_pad.gui_input.connect(look_input)
	look_pad.hide()
	for control in [button, course_link, alternate]:
		control.gui_input.connect(handle_menu_touch.bind(control))

func course_name(path: String) -> String:
	match path:
		"res://FoldedBathhouse.tscn": return "Folded Bathhouse"
		"res://Waterpark.tscn": return "Plunge Park"
	return "Public Baths"

func look_input(event: InputEvent):
	if mode != "play": return
	var motion := Vector2.ZERO
	if event is InputEventScreenDrag: motion = event.relative
	if event is InputEventMouseMotion and event.button_mask & MOUSE_BUTTON_MASK_LEFT: motion = event.relative
	if motion != Vector2.ZERO:
		chase.tilt(motion.y)
		turn_view(motion.x)
	look_pad.accept_event()

func menu_surface(color: Color, radius: int) -> StyleBoxFlat:
	var surface := StyleBoxFlat.new()
	surface.bg_color = color
	surface.set_corner_radius_all(radius)
	return surface

func style_menu_button(control: Button, background: Color, hover: Color, pressed: Color, foreground: Color):
	control.custom_minimum_size.y = 48
	control.add_theme_font_size_override("font_size", 18)
	control.add_theme_stylebox_override("normal", menu_surface(background, 12))
	control.add_theme_stylebox_override("hover", menu_surface(hover, 12))
	control.add_theme_stylebox_override("pressed", menu_surface(pressed, 12))
	var focus := menu_surface(Color.TRANSPARENT, 12)
	focus.border_color = IVORY
	focus.set_border_width_all(2)
	control.add_theme_stylebox_override("focus", focus)
	for state in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		control.add_theme_color_override(state, foreground)

func handle_menu_touch(event: InputEvent, control: Button):
	if event is InputEventScreenTouch and not event.pressed and not event.canceled:
		if Rect2(Vector2.ZERO, control.size).has_point(event.position):
			control.accept_event()
			control.pressed.emit()

func show_card(head: String, body: String, action: String):
	title.text = head
	detail.text = body
	button.text = action
	courses.visible = mode == "ready" or head == "ROLL SECURED!"
	panel.show()

func reset():
	chase.reset()
	view_pointer = -2
	missed_shots = 0
	floor_contacts = 0
	camera.fov = 79
	moving_anchor = null
	for pivot in swivels:
		pivot.rotation.y = 0
		pivot.set_meta("omega",0.0)
	if is_instance_valid(wreck): wreck.queue_free()
	wreck_water = AABB()
	rider.show()
	player.collision_layer = 1
	roll.show()
	roll.position = goal
	roll_secured = false
	dry_landing = false
	clear_trick()
	rider.rotation = Vector3.ZERO
	rider.scale = Vector3.ONE
	player.position = spawn_point
	player.velocity = spawn_velocity
	attached = false
	waiting_for_first_shot = true
	tutorial_step = 0
	aim_message_time = 0.0
	held = -2
	grinding = false
	stall_time = 0
	steer = 0
	clock = 0
	rope.hide()
	update_camera(1)

func begin():
	if free_swing and mode == "end" and roll_secured:
		panel.hide()
		mode = "play"
		dry_landing = true
		roll.hide()
		rider.rotation = Vector3.ZERO
		update_camera(1.0)
		return
	if mode == "ready":
		panel.hide()
		mode = "play"
		player.velocity = Vector3.ZERO
		clearance_clock = 2.0/60.0
		hud.text = first_shot_prompt()
		clock = 0
	else:
		reset()
		ready_to_swing()

func ready_to_swing():
	for key in rest_pose: silhouette[key].transform = rest_pose[key]
	stall_backdrop.hide()
	carry_tool()
	mode = "ready"
	update_camera(1)
	hud.text = course_label
	var instruction := "Hold a surface to swing. Drag sideways to steer or down to reel in. Release to fly."
	if launch_tutorial:
		instruction = "Help Shitter find the last roll. Start by holding the gold beam ahead."
	show_card("Toilet Swing", instruction, "Start")

func first_shot_prompt() -> String:
	return "HOLD THE GOLD BEAM AHEAD" if launch_tutorial else "HOLD A SURFACE TO SHOOT"

func update_camera(weight: float):
	chase.follow(self, weight)

func in_tight_space() -> bool:
	return false

func spectacle_target() -> Vector3:
	return Vector3.INF

func surface_hit(start: Vector3, finish: Vector3, mask: int) -> Dictionary:
	if start.distance_squared_to(finish) < 0.0001: return {}
	var ray := PhysicsRayQueryParameters3D.create(start, finish, mask, [player.get_rid()])
	return get_world_3d().direct_space_state.intersect_ray(ray)

func clear_line(point: Vector3) -> bool:
	var start := player.position + Vector3.UP * 0.35
	var ray := point - start
	if ray.length() < 0.7: return true
	return surface_hit(start, point - ray.normalized() * 0.16, 1 | START_STALL_LAYER).is_empty()

func grip(point: Vector2, id: int):
	if mode != "play" or held != -2: return
	var origin := camera.project_ray_origin(point)
	var query := PhysicsRayQueryParameters3D.create(origin,origin+camera.project_ray_normal(point)*65)
	query.exclude = [player.get_rid()]
	query.collision_mask = 1 | START_STALL_LAYER | WATER_LAYER | PLUNGE_SURFACE_LAYER
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	if hit.is_empty():
		show_aim_message("AIM AT A NEARBY SURFACE")
		return
	var distance := player.position.distance_to(hit.position)
	if distance > MAX_ROPE_REACH:
		show_aim_message("OUT OF REACH · AIM WITHIN %d M" % int(MAX_ROPE_REACH))
		return
	if distance < 0.6:
		show_aim_message("POINT THE PLUNGER A LITTLE FARTHER AWAY")
		return
	if not clear_line(hit.position):
		show_aim_message("AIM AROUND THE OBSTRUCTION")
		return
	contact_normal = hit.normal
	anchor = hit.position
	length_now = distance
	dry_landing = false
	trick_window = 0.0
	if trick_remaining > 0.0:
		trick_remaining = 0.0
		rider_pivot.basis = Basis.IDENTITY
	elif trick_feedback > 0.0 and not trick_name.ends_with(" · CLEAN CATCH"):
		trick_name += " · CLEAN CATCH"
		trick_feedback = 1.5
	pull_limit = maxf(1.4,length_now*0.72)
	moving_anchor = hit.collider.get_meta("pivot") if hit.collider.has_meta("pivot") else null
	if moving_anchor: anchor_local = moving_anchor.to_local(anchor)
	anchor_velocity = Vector3.ZERO
	tension = 0
	attached = true
	waiting_for_first_shot = false
	if tutorial_step == 0: tutorial_step = 1
	elif tutorial_step == 2: tutorial_step = 3
	aim_message_time = 0.0
	held = id
	touch_start = point.x
	touch_height = point.y
	reel = 0
	if grinding: player.velocity.y = 3
	grinding = false
	shot_time = 0
	flight = clampf(length_now / 105.0, 0.09, 0.21)
	rope.show()
	shot_pose(0)

func show_aim_message(message: String):
	missed_shots += 1
	aim_message = message
	aim_message_time = 1.5
	hud.text = message

func release():
	attached = false
	held = -2
	steer = 0
	rope.hide()

func let_go():
	chase.released()
	if tutorial_step == 1: tutorial_step = 2
	if shot_time >= flight and tension > 0.0 and player.velocity.y > 0.0:
		var carry := smoothstep(1.0, 6.0, player.velocity.y)
		player.velocity += player.velocity.normalized() * carry * 2.5
		if carry > 0.36 and player.velocity.length() > 8.0:
			trick_window = 0.85
	release()

func _unhandled_input(e: InputEvent):
	if e is InputEventKey and e.pressed and e.keycode == KEY_R and mode != "intro":
		reset()
		ready_to_swing()
	if mode in ["search", "pickup", "reveal"]:
		if (e is InputEventScreenTouch and e.pressed) or (e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT):
			ready_to_swing()
		return
	if e is InputEventKey and e.pressed and not e.echo and e.keycode == KEY_SPACE:
		start_trick(Vector2.RIGHT)
	elif e is InputEventScreenTouch:
		if e.pressed: pointer_down(e.position, e.index)
		else: pointer_up(e.index, e.canceled)
	elif e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
		if e.pressed: pointer_down(e.position, -1)
		else: pointer_up(-1, false)
	elif e is InputEventScreenDrag:
		pointer_move(e.position, e.index)
	elif e is InputEventMouseMotion:
		pointer_move(e.position, -1)

func pointer_down(point: Vector2, pointer: int):
	if mode == "play" and pointer >= 0 and held != -2 and pointer != held and view_pointer == -2:
		view_pointer = pointer
		view_last = point
		return
	if mode != "play" or held != -2 or gesture_pointer != -2:
		return
	grip(point, pointer)
	if not attached:
		gesture_pointer = pointer
		gesture_origin = point
		gesture_last = point
		gesture_time = 0.0

func pointer_up(pointer: int, canceled: bool):
	if pointer == view_pointer: view_pointer = -2
	if gesture_pointer == pointer: gesture_pointer = -2
	if held == pointer:
		if canceled: release()
		else: let_go()

func pointer_move(point: Vector2, pointer: int):
	if pointer == view_pointer and view_pointer != -2:
		chase.tilt(point.y - view_last.y)
		turn_view(point.x - view_last.x)
		view_last = point
		return
	if held == pointer:
		reel = clampf((point.y - touch_height) / 100.0, -1.0, 1.0)
		steer = clampf((point.x - touch_start) / 70.0, -1.0, 1.0)
	elif gesture_pointer == pointer:
		var flick := point - gesture_origin
		if gesture_time <= 0.28 and flick.length() >= FLICK_DISTANCE and start_trick(flick):
			gesture_pointer = -2
		elif trick_window <= 0.0 or gesture_time > 0.28:
			chase.tilt(point.y - gesture_last.y)
			turn_view(point.x - gesture_last.x)
		gesture_last = point

func on_dry_contact(_surface: Node3D):
	pass

func turn_view(motion: float):
	chase.turn(motion)
	if waiting_for_first_shot: update_camera(1.0)

func steering_right() -> Vector3:
	return Vector3.RIGHT.rotated(Vector3.UP, chase.yaw)

func start_trick(flick: Vector2) -> bool:
	if mode != "play" or attached or trick_window <= 0.0:
		return false
	trick_window = 0.0
	trick_remaining = TRICK_DURATION
	trick_feedback = 0.0
	aim_message_time = 0.0
	if absf(flick.x) >= absf(flick.y):
		trick_axis = Vector3.UP
		trick_sign = signf(flick.x)
		trick_name = "360 SPIN"
	else:
		trick_axis = Vector3.RIGHT
		trick_sign = signf(flick.y)
		trick_name = "PORCELAIN FLIP"
	return true

func advance_trick(dt: float):
	trick_window = maxf(0.0, trick_window - dt)
	if gesture_pointer != -2:
		gesture_time += dt
	if trick_remaining > 0.0:
		trick_remaining = maxf(0.0, trick_remaining - dt)
		var progress := 1.0 - trick_remaining / TRICK_DURATION
		rider_pivot.basis = Basis(trick_axis, TAU * smoothstep(0.0, 1.0, progress) * trick_sign)
		if trick_remaining == 0.0:
			rider_pivot.basis = Basis.IDENTITY
			trick_feedback = 1.4
	else:
		trick_feedback = maxf(0.0, trick_feedback - dt)
		if trick_feedback == 0.0: trick_name = ""

func clear_trick():
	trick_window = 0.0
	trick_remaining = 0.0
	trick_feedback = 0.0
	trick_name = ""
	gesture_pointer = -2
	rider_pivot.basis = Basis.IDENTITY

func ride_contact(_surface: Node3D, _normal: Vector3) -> bool:
	return false

func uses_landing_goal() -> bool:
	return true

func end_run(won: bool, reason: String):
	mode = "end"
	gesture_pointer = -2
	release()
	show_card("ROLL SECURED!" if won else "WIPEOUT", reason, "Keep swinging" if won and free_swing else "Run it again")

func _physics_process(dt: float):
	look_pad.visible = mode == "play"
	var wind_speed := smoothstep(4,24,player.velocity.length()) if mode == "play" else 0.0
	wind.volume_db = lerpf(wind.volume_db, linear_to_db(maxf(0.0001, wind_speed*0.26)), 1-exp(-5*dt))
	wind.pitch_scale = 0.85+wind_speed*0.24
	advance_swivels(dt)
	roll.rotation.y += dt*1.4
	float_wreck()
	if mode == "crash":
		plunger.hide()
		coil.hide()
		clock += dt
		var target := rag_center.global_position
		var eye := target+impact_view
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
		var hand := player.position + Vector3(-0.28,0.53,-0.39).lerp(Vector3(-0.78,0.52,-0.13),look)
		reach(-1,hand)
		camera.position = player.position+Vector3(-0.12,1.00,-1.83).lerp(Vector3(0.02,0.77,-1.57),look)
		camera.look_at(player.position+Vector3(-0.16-0.20*look,0.68,0))
		if clock > 1.9:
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
		var rack := spawn_point + RACK_OFFSET
		var grip_pos := (rack + Vector3.UP * PLUNGER_GRIP).lerp(player.position + Vector3(0.38, 0.74, -0.22), lift)
		reach(1,(player.position+Vector3(0.28,0.53,-0.39)).lerp(grip_pos,extend))
		plunger.position = rack.lerp(palm() + plunger.basis.y * PLUNGER_GRIP, smoothstep(1.04,1.19,clock))
		var lag := smoothstep(1.28,2.1,clock)
		coil.position = (rack+Vector3(0.25,0,0)).lerp(rider.to_global(Vector3(0.31,0.26,0.24)),lag)+Vector3.UP*sin(PI*lag)*0.10
		camera.position = player.position+Vector3(0.34+0.46*anticipate,0.94+0.10*lift,-1.84+0.15*extend)
		camera.look_at(player.position+Vector3(0.30+0.15*extend,0.69,0))
		hud.text = "THE PLUNGER" if clock > 1.1 else ""
		if clock > 2.12:
			clock = 0
			mode = "reveal"
			stall_backdrop.hide()
			camera.position = player.position + Vector3(0.5, 2.4, 2.7)
			camera.look_at(player.position + Vector3(0, 2.2, -4.0))
		return
	if mode == "reveal":
		clock += dt
		hud.text = "FIND THE LAST ROLL"
		update_camera(1.0 - exp(-4.0 * dt))
		if clock > 1.0: ready_to_swing()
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
	advance_trick(dt)
	aim_message_time = maxf(0.0, aim_message_time-dt)
	if waiting_for_first_shot:
		if aim_message_time == 0.0: hud.text = first_shot_prompt()
		return
	var axis := clampf(Input.get_axis("ui_left","ui_right")+steer,-1,1)
	var steering := steering_right()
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
	clearance_clock += dt
	if clearance_clock >= 1.0/15.0:
		clearance_clock = fmod(clearance_clock,1.0/15.0)
		if attached and not clear_line(anchor):
			release()
			carry_tool()
	if attached: shot_time += dt
	if attached and shot_time >= flight:
		# A slack line applies no force. A taut line pulls only along its axis,
		# leaving tangential velocity intact through the bottom of the arc.
		length_now = move_toward(length_now,clampf(pull_limit-reel*3.8,1.4,MAX_ROPE_REACH), (reel_speed+absf(reel)*3.0)*dt)
		var line := anchor-player.position
		var radial := line.normalized()
		var stretch := line.length()-length_now
		tension = clampf(95*stretch-12*(player.velocity-anchor_velocity).dot(radial),0,90) if stretch>0 else 0.0
		player.velocity += radial*tension*dt
	player.velocity = player.velocity.limit_length(26 if not attached else 24)
	var rope_lean := clampf((anchor.x - player.position.x) * 0.012, -0.16, 0.16) if attached else 0.0
	rider.rotation.z = lerp_angle(rider.rotation.z, -player.velocity.x * 0.045 + rope_lean, dt * 6.0)
	rider.rotation.x = lerp_angle(rider.rotation.x, -player.velocity.y * 0.038, dt * 6.0)
	var impact := player.move_and_collide(player.velocity*dt)
	if impact:
		var body := impact.get_collider() as Node3D
		if body.is_in_group("water"):
			crash(impact.get_normal(), body.get_meta("pool_bounds"))
			return
		var floor_distance := Vector2(player.position.x-landing_mark.x,player.position.z-landing_mark.z).length()
		var at_goal_height := absf(player.position.y - landing_mark.y - 0.34) < 0.45
		if uses_landing_goal() and body.is_in_group("floor") and impact.get_normal().y>0.65 and floor_distance <= landing_radius and at_goal_height and not roll_secured:
			release()
			player.velocity = Vector3.ZERO
			camera_from = camera.position
			clock = 0
			clear_trick()
			roll_secured = true
			mode = "landing"
			hud.text = "PAPER SECURED"
			return
		if ride_contact(body, impact.get_normal()):
			pass
		elif body.is_in_group("start_stall"):
			var normal := impact.get_normal()
			player.velocity = player.velocity.slide(normal)
			player.move_and_collide(impact.get_remainder().slide(normal))
		elif free_swing and body.is_in_group("floor") and impact.get_normal().y > 0.65:
			on_dry_contact(body)
			var normal := impact.get_normal()
			player.velocity = player.velocity.slide(normal).move_toward(Vector3.ZERO, dt * 9.0)
			player.move_and_collide(impact.get_remainder().slide(normal))
			if not dry_landing:
				floor_contacts += 1
				clear_trick()
			dry_landing = true
		elif body.is_in_group("slide") and impact.get_normal().y>0.65:
			var normal := impact.get_normal()
			player.velocity = player.velocity.slide(normal)
			var flow: Vector3 = body.get_meta("flow")
			player.velocity += flow * maxf(0,22-player.velocity.dot(flow))*dt*4.0
			var followup := player.move_and_collide(impact.get_remainder().slide(normal))
			if followup:
				var surface := followup.get_collider() as Node3D
				if surface.is_in_group("water"):
					crash(followup.get_normal(), surface.get_meta("pool_bounds"))
					return
				if surface.is_in_group("start_stall"):
					player.velocity = player.velocity.slide(followup.get_normal())
				elif followup.get_normal().y < 0.65:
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
	if not free_swing and stall_time > 1.6 and player.position.distance_to(spawn_point) < 3.0:
		reset()
		ready_to_swing()
		return
	if (not free_swing and (stall_time > 1.6 or player.position.z > 5.0)) or player.position.y < -12.0:
		end_run(false,"Out of momentum. Try a fresh anchor just before the top of your arc.")
		return
	if attached:
		shot_pose(minf(1,shot_time/flight))
	else:
		carry_tool()
	if trick_remaining > 0.0 or trick_feedback > 0.0:
		hud.text = trick_name
	elif trick_window > 0.0:
		hud.text = "FLICK THROUGH OPEN AIR TO TRICK"
	elif aim_message_time > 0:
		hud.text = aim_message
	elif launch_tutorial and tutorial_step == 1:
		hud.text = "DRAG SIDEWAYS TO STEER · DOWN TO REEL IN" if shot_time < 0.65 else "RELEASE ON THE UPSWING"
	elif launch_tutorial and tutorial_step == 2 and player.position.z > -18.0:
		hud.text = "HOLD A NEW SURFACE TO SWING AGAIN"
	elif free_swing and dry_landing and not attached:
		hud.text = "HOLD A BEAM TO LAUNCH AGAIN"
	else:
		hud.text = "DIVIDER GRIND" if grinding else course_label
		if not free_swing:
			hud.text += "    /    %d m" % ceili(player.position.distance_to(landing_mark))
	update_camera(1-exp(-12*dt))
