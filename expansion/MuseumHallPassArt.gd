extends RefCounted
## Art for one physical ticket and its matching staff ladder. All dressing is
## batched/render-only; Museum owns the rung's one stationary physical target.
const Ink := preload("res://expansion/PinMuseumScenery.gd")
const DARK := Color("#483644")
const BRASS := Color("#edb15e")
const FOIL := Color("#ffdda1")
const PAPER := Color("#ffefce")

static func ticket(host: Node3D, at: Vector3, aperture: PackedVector2Array) -> Node3D:
	var node := Node3D.new()
	node.name = "BrassHallPassPunch"
	node.position = at
	host.add_child(node)
	var ink := Ink.new()
	# A hollow, clipped admission ticket with two inward punch-notches.
	# Its bright inside contour is the actual crossing boundary.
	for i in aperture.size():
		var a := aperture[i]
		var b := aperture[(i+1)%aperture.size()]
		var aa:=Vector3(a.x,a.y,0.); var bb:=Vector3(b.x,b.y,0.)
		var ao:=Vector3(a.x*1.23,a.y*1.23,0.); var bo:=Vector3(b.x*1.23,b.y*1.23,0.)
		ink.quad(aa,bb,bo,ao,BRASS,Vector3.BACK)
		ink.quad(aa-Vector3.BACK*.30,bb-Vector3.BACK*.30,bb,aa,DARK,(aa+bb)*-.5)
		ink.rod(aa+Vector3.BACK*.04,bb+Vector3.BACK*.04,.084,FOIL,5)
	# With an empty centre this is not mistaken for a wall or solid grip.
	ink.block(Vector3(0,4.12,.02),Vector3(8.0,1.66,.38),DARK)
	ink.block(Vector3(0,4.87,.02),Vector3(7.78,.13,.47),BRASS)
	ink.flush(node,"PerforatedTicket")
	Ink.label(node,Vector3(0,4.18,.26),"HALL PASS",.0205,PAPER)
	return node

static func staff_ladder(host: Node3D, rung: Node3D, at: Vector3) -> MeshInstance3D:
	# Bound ledgers and a rolling picture-store ladder read differently from
	# the adjacent public moon-window bracket. Keep their sides open to swing.
	var lift := Ink.new()
	lift.block(Vector3(0,-.17,2.81),Vector3(11.65,.70,.18),BRASS)
	for side: float in [-1.,1.]:
		lift.rod(Vector3(side*4.65,.65,-1.75),Vector3(side*4.65,6.12,-2.95),.29,BRASS,8)
		lift.rod(Vector3(side*4.65,6.12,-2.95),Vector3(side*4.65,6.92,-3.0),.31,DARK,8)
	for j in 4:
		var h:=1.42+j*1.16
		lift.rod(Vector3(-4.64,h,-1.75-h*.2),Vector3(4.64,h,-1.75-h*.2),.21,PAPER,6)
	lift.flush(rung,"StaffLadderRungs")
	var housing := Ink.new()
	var hood:=at+Vector3(0,18.2,-2.25)
	housing.block(hood,Vector3(15.8,2.18,7.8),DARK)
	housing.block(hood-Vector3.UP*1.07,Vector3(15.25,.25,7.6),BRASS)
	for side: float in [-1.,1.]:
		var pole:=hood+Vector3(7.75*side,-.68,-3.55)
		housing.rod(pole,pole+Vector3.UP*5.7,.32,BRASS,7)
		housing.rod(pole+Vector3.UP*4.9,pole+Vector3.UP*5.8,.6,DARK,7)
	housing.flush(host,"ArchiveLadderCarriage")
	Ink.label(host,hood+Vector3.BACK*4.15,"STAFF LADDER",.032,PAPER)
	# The stationary trolley pays out two slim cables. Without these the
	# moving ladder looked like another disconnected floating platform.
	var wires:=Ink.new()
	for side: float in [-1.,1.]:
		wires.rod(Vector3(side*4.65,0.,-3.),Vector3(side*4.65,-1.,-3.),.13,BRASS,7)
	var winch:=wires.flush(host,"StaffLadderHoist")
	winch.position=at+Vector3.UP*17.15
	return winch
