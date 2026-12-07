extends "res://prototypes/PrototypeCourse.gd"
## A two-lane pinball machine: outer orbits are ordinary swings, the inside
## skill shot is a physical spring rubber. It only fires on front-face impact.
const Ink := preload("res://expansion/PinMuseumScenery.gd")
const Cue := preload("res://prototypes/SignatureCue.gd")
const CYAN := Color("#64edda")
const AQUA := Color("#238d9b")
const BERRY := Color("#ca3674")
const PINK := Color("#fa749c")
const PLAYFIELD := Color("#29243d")
const WOOD := Color("#66435e")
const BRASS := Color("#ffc354")
const LIGHT := Color("#ffedb5")
const TARGETS := [
	["ShooterWire",Vector3(0,19,-26),Vector3(11,2,7)],
	["SpellOutBank",Vector3(4,20,-54),Vector3(11,2,8)],
	["LaneSelector",Vector3(18,21,-80),Vector3(13,2,8)],
	["OuterReturn",Vector3(39,21,-101),Vector3(12,2,8)],
	["OrbitLeftPost",Vector3(59,22,-122),Vector3(13,2,8)],
	["OrbitCrown",Vector3(68,23,-140),Vector3(13,2,8)],
	["OrbitExit",Vector3(65,22,-178),Vector3(12,2,8)],
	["CrossoverWire",Vector3(45,22,-195),Vector3(15,2,9)],
	["BonusBridge",Vector3(30,20,-205),Vector3(12,2,8)],
	["SpinnerWire",Vector3(-2,24,-238),Vector3(12,2,8)],
	["LeftOutlane",Vector3(-11,23,-261),Vector3(13,2,8)],
	["FlipperBackstop",Vector3(-8,23,-288),Vector3(13,2,8)],
	["LockRamp",Vector3(8,23,-313),Vector3(13,2,8)],
	["JackpotBank",Vector3(30,24,-336),Vector3(14,2,8)],
]
const INNER := [
	["SkillShotWire", Vector3(21,21,-105), Vector3(9,1.8,7)],
	["RubberFeed",Vector3(24,21,-131), Vector3(14,1.8,8)],
	["ReturnHorseshoe",Vector3(53,22,-176), Vector3(13,2,9)],
]
const ROLL := Vector3(46,5,-355)
const RUBBER := Vector3(24,6,-144)
const FACE := Vector3(0.914,0,0.406)
var kick_face: Node3D
var pulse_art: Node3D
var points_text: Label3D
var hit_cue: Node
var kick_count := 0
var rebound_in := Vector3.ZERO
var rebound_out := Vector3.ZERO
var kick_time := 0.0

func prototype_spec() -> Dictionary:
	var line: Array = [Vector3(0,0.38,0)]
	for row in TARGETS: line.append(row[1] - Vector3.UP*16.0)
	line.append(ROLL)
	return {"key":"pinball","title":"Neon Pinball","hint":"Turquoise is the outer lane. Take the gold wire and bank off the pink rubber for the inside shot.",
		"reach_targets":TARGETS,"goal":ROLL,"floor_y":-17.0,"custom_ground":true,
		"route_points":line,"route_camera":true,"route_intro":true,"sky":Color("#403457"),"accent":CYAN,"gold":17600,"silver":23300}

func build_room():
	super.build_room()
	# The spelling target is almost level with the lens as Shitter crests
	# underneath it. A clear acrylic target, edge-lit like a rollover lane,
	# shows the rider through its centre without moving the aim/contact shape.
	var clear_bank := get_node("SpellOutBank") as MeshInstance3D
	# Leave a real hand-sized receiver under the center of a raised acrylic
	# bridge. The long front lip can still brush the toilet; the head clears
	# the inspection window under the glass instead of entering a solid slab.
	preload("res://prototypes/OpenGripHardware.gd").build(clear_bank,[
		[Vector3(-5.5,.13,-4),Vector3(5.5,1,4)],
		[Vector3(-5.5,-1,2.86),Vector3(5.5,.13,4)],
		[Vector3(-2.6,-1,1.30),Vector3(-1.08,.13,2.86)],
		[Vector3(-5.5,-1,-4),Vector3(-2.6,.13,2.86)],
		[Vector3(2.6,-1,-4),Vector3(5.5,.13,2.86)],
		[Vector3(-.025,-1,.025),Vector3(.90,.13,2.86)]])
	var acrylic := StandardMaterial3D.new()
	acrylic.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	acrylic.albedo_color = Color(0.24,0.74,0.72,0.16)
	acrylic.roughness = 0.27
	clear_bank.material_override = acrylic
	for row in INNER:
		var wire := box(row[1],row[2],BRASS,"fixture")
		wire.name = row[0]
	kick_face = box(RUBBER, Vector3(24,21,1.1), PINK, "fixture")
	kick_face.name = "SlingshotRubber"
	# This is a rider bumper, not an anchor or camera blocker. The camera
	# clears its near face locally below rather than collapsing to Shitter's head.
	var rubber_body := kick_face.get_child(0) as StaticBody3D
	rubber_body.collision_layer = 64
	player.collision_mask |= 64
	kick_face.rotation.y = atan2(FACE.x, FACE.z)
	var spring := Ink.new()
	for side: float in [-1,1]:
		spring.rod(Vector3(side*10.8,-10.5,-0.8),Vector3(side*10.8,10.5,-0.8),1.6,BRASS,12)
		spring.rod(Vector3(side*10.8,10.4,-0.8),Vector3(side*10.8,11.1,-0.8),2.1,LIGHT,12)
	for h: float in [-8.0,-6.1,6.1,8.0]:
		spring.block(Vector3(0,h,0.62),Vector3(20.0,0.65,0.23),LIGHT)
	for x: float in [-6,0,6]:
		spring.block(Vector3(x,0,0.66),Vector3(1.45,5.7,0.2),BERRY, Basis(Vector3.FORWARD,0.51))
	pulse_art = spring.flush(kick_face,"SpringFaceAndLamps")
	hit_cue = Cue.install(self,&"bank")
	_table()

func ride_contact(body: Node3D, normal: Vector3) -> bool:
	if body.get_parent() != kick_face: return super.ride_contact(body,normal)
	var incoming := Vector3(player.velocity.x,0,player.velocity.z)
	if kick_time > 0.1:
		player.velocity = player.velocity.slide(normal)
		return true
	# You must actually approach the bright face. Its back and tips behave
	# like ordinary fixtures, never an invisible attraction radius.
	if normal.dot(FACE) < 0.90 or incoming.dot(FACE) > -2.4: return super.ride_contact(body,normal)
	var drop_speed := absf(player.velocity.y)
	var rebound := incoming.bounce(FACE.normalized()).normalized()
	release()
	gesture_pointer = -2
	moving_anchor = null
	rebound_in = incoming
	player.velocity = rebound * clampf(incoming.length()+4.0,21.0,28.2)
	player.velocity.y = clampf(drop_speed*0.22 + 7.1,6.0,10.0)
	rebound_out = player.velocity
	kick_time = 0.48
	kick_count += 1
	hit_cue.fire()
	points_text.text = "BANK!   1 0 0 0"
	return true

func camera_target() -> Vector3:
	var primary := super.camera_target()
	if not is_instance_valid(player) or mode != "play": return primary
	var p := player.position
	if p.z < -66.0 and p.z > -99.0:
		var blend := smoothstep(66.0,82.0,-p.z)*(1.0-smoothstep(92.0,99.0,-p.z))
		return primary.lerp(Vector3(32.0,p.y,-123.0),blend*0.6)
	if p.z <= -95.0 and p.z > -164.0:
		var inner := (1.0-smoothstep(33.0,45.0,p.x))*smoothstep(95.0,103.0,-p.z)
		var rejoin := smoothstep(136.0,157.0,-p.z)
		return primary.lerp(Vector3(24+28*rejoin,p.y,p.z-29),inner*.92)
	return primary

func update_camera(weight: float):
	super.update_camera(weight)
	if not is_instance_valid(kick_face) or mode != "play": return
	var relative := player.position - RUBBER
	var side := Vector3(FACE.z,0,-FACE.x)
	var near := (1.0-smoothstep(8.0,18.0,absf(relative.dot(FACE))))*(1.0-smoothstep(12.0,23.0,absf(relative.dot(side))))
	if near <= 0.0 or absf(relative.y)>23.0: return
	var depth := (camera.position-RUBBER).dot(FACE)
	if depth < 2.8 and absf((camera.position-RUBBER).dot(side))<19.0:
		camera.position += FACE*(2.8-depth)*near
		if camera.position.distance_squared_to(chase.focus)>0.05: camera.look_at(chase.focus)

func advance_swivels(dt: float):
	super.advance_swivels(dt)
	kick_time = maxf(0,kick_time-dt)
	if is_instance_valid(pulse_art):
		pulse_art.position.z = 0.43*sin(kick_time/0.48*PI)
		pulse_art.scale.y = 1.0+0.08*sin(kick_time/0.48*PI)

func reset():
	super.reset()
	kick_count = 0
	kick_time = 0.0
	rebound_in = Vector3.ZERO
	rebound_out = Vector3.ZERO
	if is_instance_valid(points_text): points_text.text = "J A C K P O T"

func _table() -> void:
	var s := Ink.new()
	_cabinet(s)
	var center: Array = [Vector3(0,0,18)]
	for row in TARGETS: center.append(row[1])
	center.append(ROLL+Vector3(10,0,-16))
	var inside: Array = [TARGETS[2][1],INNER[0][1],INNER[1][1],RUBBER,INNER[2][1],TARGETS[7][1]]
	s.path(center,49.0,-17.0,WOOD)
	s.path(center,47.2,-16.91,PLAYFIELD)
	for side: float in [-1,1]:
		s.path(center,1.05,-16.58,PINK,side*22.8)
		s.path(center,0.8,-16.65,AQUA,side*18.8)
	s.path(inside,22,-16.85,PLAYFIELD)
	for side: float in [-1,1]:
		s.path(inside,0.85,-16.50,BRASS,side*10.0)
	# Wide playfield around the 'pop' island. Its offset decorations actually
	# separate the two lanes rather than forming a square cabinet enclosure.
	s.disc(Vector3(44,-17.45,-139),42,52,4,WOOD,PLAYFIELD)
	s.disc(Vector3(47,-16.77,-145),10.7,15,1.1,AQUA,WOOD)
	s.ring(Vector3(47,-16.65,-145),9.1,13,1.0,CYAN)
	for p: Vector3 in [Vector3(47,-17,-120),Vector3(46,-17,-143),Vector3(44,-17,-158),Vector3(-37,-17,-267),Vector3(23,-17,-21)]:
		s.rod(p,p+Vector3.UP*4.0,3.6,PLAYFIELD,14)
		s.rod(p+Vector3.UP*4.0,p+Vector3.UP*5.1,5.2,PINK,14)
		s.rod(p+Vector3.UP*5.1,p+Vector3.UP*6.0,4.2,BRASS,14,3.0)
		s.disc(p+Vector3.UP*6.05,2.4,2.4,0.2,LIGHT,LIGHT,12)
	for i in TARGETS.size():
		var row: Array = TARGETS[i]
		var p: Vector3 = row[1]
		var flip := 1.0 if i < 7 else -1.0
		if i >= 11: flip = 1.0
		var clearance := 9.0 if row[0] in ["OrbitExit","LeftOutlane"] else 2.2
		var post := p+Vector3(flip*(row[2].x/2.0+clearance),2,0)
		s.rod(Vector3(post.x,-16.6,post.z),post,0.88,WOOD)
		s.rod(post,p+Vector3(0,1.35,0),0.75,AQUA)
		s.ring(Vector3(post.x,-16.50,post.z),2.9,2.9,0.75,CYAN,14)
		for dx: float in [-0.36,0.36]:
			s.block(p+Vector3(row[2].x*dx,1.12,0),Vector3(0.7,0.28,6.5),LIGHT)
		if row[0]=="SpellOutBank":
			for side: float in [-1.,1.]:
				var edge := p+Vector3(side*5.22,0,0)
				s.rod(edge+Vector3(0,0.4,-3.37),edge+Vector3(0,0.4,3.37),.18,CYAN,8)
				for end: float in [-1.,1.]:
					s.rod(edge+Vector3(0,-.2,3.13*end),edge+Vector3(0,1.02,3.13*end),.23,BRASS,8)
	for row in INNER:
		var p: Vector3 = row[1]
		s.rod(p+Vector3(-4,1,0),p+Vector3(-12,3,0),0.5,BRASS)
		s.rod(p+Vector3(-12,3,0),Vector3(p.x-12,-16.9,p.z),0.75,WOOD)
	# Giant flippers read from inside the table as well as the overview.
	for rec: Array in [[Vector3(-34,-12,-273),Vector3(-16,-12,-281)],[Vector3(20,-12,-252),Vector3(3,-12,-262)]]:
		s.rod(rec[0],rec[1],3.2,BERRY,8,1.35)
		s.rod(rec[0]-Vector3.UP*4.4,rec[0]+Vector3.UP*1.0,2.9,BRASS,12)
	# The backglass sits beyond the prize, framed in painted enamel.
	var sign := ROLL+Vector3(4,15,-15)
	for side: float in [-1.0,1.0]:
		# Legs carry the backglass down to the wooden playfield; the
		# bank's brass pillars have feet too, rather than ending in air.
		var leg := sign+Vector3(side*13.2,-8.36,-0.30)
		s.rod(Vector3(leg.x,-18,leg.z),leg,.93,WOOD,8)
		var bank_foot := RUBBER+kick_face.basis*Vector3(side*10.8,-10.42,-0.8)
		s.rod(Vector3(bank_foot.x,-18,bank_foot.z),bank_foot,1.50,BRASS,10)
	s.block(sign,Vector3(35,17,2.4),WOOD)
	s.block(sign+Vector3(0,0,1.35),Vector3(32,14,0.65),PLAYFIELD)
	for idx in 13:
		s.block(sign+Vector3((idx-6)*2.4,6.0,1.75),Vector3(1.4,0.68,0.15),[BRASS,PINK,CYAN][idx%3])
	var table := s.flush(self,"EnamelTableAndWireforms")
	preload("res://prototypes/VenueShell.gd").install(self,[table])
	points_text = Ink.label(self,sign+Vector3(0,0,1.82),"J A C K P O T",0.052,LIGHT)
	points_text.set_meta(&"gameplay_sign", true)
	Ink.label(kick_face,Vector3(0,8.8,.72),"BANK",0.030,BRASS)

# One deliberately asymmetrical wooden cabinet surrounds both lanes. Its
# printed playfield and rails carry through the distance: there is no floating
# strip, and the ride's outline remains a playing hand, not a boxed-in arena.
func _cabinet(s):
	var stations: Array = [
		Vector3(-27,25,25),Vector3(-38,44,0),Vector3(-48,61,-39),
		Vector3(-48,80,-77),Vector3(-39,105,-116),Vector3(-31,120,-146),
		Vector3(-42,118,-178),Vector3(-64,100,-208),Vector3(-80,78,-237),
		Vector3(-87,64,-262),Vector3(-87,64,-287),Vector3(-76,80,-319),
		Vector3(-52,97,-346),Vector3(-19,103,-375),Vector3(13,84,-391)]
	var previous: Array[Vector3] = []
	for j in range(stations.size()):
		var v: Vector3=stations[j]
		var a := Vector3(v.x,-17.58,v.z)
		var b := Vector3(v.y,-17.58,v.z)
		if j:
			s.quad(previous[0],a,b,previous[1],Color("#3e3955"),Vector3.UP)
			for side in [0,1]:
				var end: Vector3 = a if side==0 else b
				var start := previous[side]
				var offset := Vector3.RIGHT*(-1.0 if side==0 else 1.0)
				s.quad(start,end,end-Vector3.UP*11+offset*1.5,start-Vector3.UP*11+offset*1.5,WOOD,offset)
				s.rod(start,end,1.65,WOOD,8)
				s.rod(start+Vector3.UP*1.36,end+Vector3.UP*1.36,.46,Color("#b9a7c8"),8)
				s.rod(start-Vector3.UP*8+offset*1.6,end-Vector3.UP*8+offset*1.6,.78,BERRY,8)
		previous=[a,b]
		if j%3==1:
			for xx: float in [v.x+4,v.y-4]:
				s.block(Vector3(xx,-47,v.z),Vector3(6,55,8),PLAYFIELD)
	_rubber_return(s,stations)
	# Broad, legible inlays: stars, return arrows and bank targets printed
	# in the table itself, never a fake hover target at swinging height.
	for stamp: Array in [[Vector3(-17,-17.39,-53),11.],[Vector3(86,-17.39,-144),14.],[Vector3(-40,-17.39,-222),16.],[Vector3(45,-17.39,-278),13.],[Vector3(-20,-17.39,-339),11.]]:
		var p: Vector3=stamp[0]; var r: float=stamp[1]
		s.ring(p,r+4,r+4,.9,AQUA,32)
		for j in 10:
			var ang := TAU*j/10.
			var next := TAU*(j+1)/10.
			var ra := r if j%2==0 else r*.44
			var rb := r if (j+1)%2==0 else r*.44
			s.tri(p,p+Vector3(cos(ang)*ra,0,sin(ang)*ra),p+Vector3(cos(next)*rb,0,sin(next)*rb),BRASS if j%2==0 else BERRY,Vector3.UP)
	for p: Vector3 in [Vector3(88,-17,-116),Vector3(74,-17,-191),Vector3(-54,-17,-251),Vector3(61,-17,-301),Vector3(-16,-17,-112)]:
		s.rod(p,p+Vector3.UP*8.0,5,WOOD,12)
		s.rod(p+Vector3.UP*7.8,p+Vector3.UP*9.8,7.6,BERRY,14,6.8)
		s.rod(p+Vector3.UP*9.8,p+Vector3.UP*11.25,6.2,BRASS,14,4.2)
		s.ring(p+Vector3.UP*11.26,3.9,3.9,1.05,LIGHT,20)
	# The surrounding games are scaled to the rider: screen glass, control
	# deck, marquee, joysticks and multiple cabinets make the arcade read at
	# eye height, without placing any collision in the playing space.
	for row: Array in [[-119.,-37.,1.,0.96],[150.,-72.,-1.,1.12],[-114.,-146.,1.,1.15],[157.,-189.,-1.,1.22],[-133.,-263.,1.,1.10],[137.,-310.,-1.,1.04],[-95.,-365.,1.,.95]]:
		_neighbor(s,Vector3(row[0],-66,row[1]),row[2],row[3])
	var rear := Vector3(48,-2,-392)
	s.block(rear+Vector3.UP*17,Vector3(87,80,6.5),WOOD)
	s.block(rear+Vector3(0,17,3.4),Vector3(80,72,1.5),PLAYFIELD)
	for j in 20:
		s.block(rear+Vector3((j-9.5)*3.82,49.6,4.35),Vector3(2.9,1.4,.58),[BRASS,PINK,CYAN][j%3])
	# A recognizable backglass motif: painted starburst and twin columns of lights.
	for side: float in [-1,1]:
		for j in 6:
			var lamp := rear+Vector3(side*33,4+j*6.7,4.7)
			s.rod(lamp,lamp+Vector3.BACK*.55,1.65,BRASS if j%2==0 else CYAN,10)
	Ink.label(self,rear+Vector3(0,36,4.94),"S T A R   B A N K",.065,LIGHT)
	Ink.label(self,rear+Vector3(0,21,4.95),"1  9  8  7",.18,PINK)

func _neighbor(s,c: Vector3, side: float, scale_factor: float):
	var facing := Vector3(side,0,0)
	var across := Vector3(0,0,-side)
	var up := Vector3.UP
	var frame := Basis(across,up,facing)
	var q := scale_factor
	s.block(c+up*33*q, Vector3(58,66,27)*q,Color("#333550"),frame)
	s.block(c+up*40*q+facing*19*q,Vector3(58,10,21)*q,WOOD,frame)
	s.block(c+up*85*q,Vector3(58,41,21)*q,Color("#4b4964"),frame)
	s.block(c+up*85*q+facing*11.0*q,Vector3(48,33,1.6)*q,Color("#183e51"),frame)
	for j in 7:
		var at := c+up*(74.+j*3.25)*q+across*(12*sin(j*0.75))*q+facing*12.2*q
		s.block(at,Vector3(3.2,1.6,.5)*q,AQUA if j%2 else PINK,frame)
	s.block(c+up*111*q+facing*1.5*q, Vector3(62,13,33)*q,BERRY if side>0 else AQUA,frame)
	s.block(c+up*111*q+facing*18.5*q,Vector3(53,8,.6)*q,PLAYFIELD,frame)
	for j in 7:
		s.block(c+up*111*q+facing*19.1*q+across*((j-3)*6)*q,Vector3(3.3,3.2+.7*(j%3),.6)*q,LIGHT,frame)
	var joy := c+up*45*q+facing*18*q-across*13*q
	s.rod(joy,joy+up*5.8*q,1.1*q,Color("#aca7b0"))
	s.rod(joy+up*5.7*q,joy+up*8.5*q,2.75*q,PINK,9)
	for i in 3:
		var at:=c+up*45*q+facing*19*q+across*(5+i*5)*q
		s.rod(at,at+up*1.2*q,1.6*q,BRASS,10)

func _rubber_return(s, stations: Array) -> void:
	# The hidden trough would be invisible at chase height. A raised return on
	# the far edge, with twin wire rails and three captive chrome balls, gives
	# the back half a continuous silhouette that reads as part of the machine.
	var purple := Color("#563c62")
	var shade := Color("#3d304e")
	var steel := Color("#a9afbb")
	var deeps := Color("#485672")
	var left: Array[Vector3] = []
	var right: Array[Vector3] = []
	for i in range(1,stations.size()-1):
		var q: Vector3=stations[i]
		left.append(Vector3(q.x+1.9,-6.5+sin(i*.52)*1.35,q.z))
		right.append(Vector3(q.y-1.4,-3.6+sin(i*.61)*1.85,q.z))
	for side in [-1,1]:
		var line: Array[Vector3] = left if side==-1 else right
		var previous: Vector3=line[0]
		for i in range(1,line.size()):
			var current:=line[i]
			var a:=Vector3(previous.x,-17.45,previous.z)
			var b:=Vector3(current.x,-17.45,current.z)
			var facing:=Vector3.RIGHT*float(-side)
			s.quad(a,b,current,previous,purple if i%3 else shade,facing)
			s.rod(previous,current,.93,shade,8)
			if side==-1:
				s.rod(previous+facing*.86,current+facing*.86,.31,PINK,8)
				# A changing row of recessed rollover inserts, not a target halo.
				if i%2==0:
					for f in [.22,.47,.72]:
						var midpoint: Vector3=previous.lerp(current,f)+facing*.88-Vector3.UP*2.0
						s.rod(midpoint,midpoint+facing*.46,.64,BRASS if i%4 else AQUA,8)
			else:
				s.rod(previous+Vector3.UP*.85+facing*1.25,current+Vector3.UP*.85+facing*1.25,.28,steel,8)
				s.rod(previous+Vector3.UP*.85+facing*4.0,current+Vector3.UP*.85+facing*4.0,.28,steel,8)
				for f in [.18,.73]:
					var p:=previous.lerp(current,f)+Vector3.UP*.50
					s.rod(p,p+facing*4.35,.27,deeps,6)
			previous=current
	# The balls have a painted two-tone reflection. They read at phone scale
	# without screen-space reflections or another translucent material.
	for index in [2,5,9]:
		var p:=right[index]+Vector3(-2.6,2.63,0)
		var rad:=2.35
		var north:=Vector3(-.53,.85,.28).normalized()
		for lat in 6:
			var y0:=PI*lat/6.0; var y1:=PI*(lat+1)/6.0
			for az in 12:
				var lo:=TAU*az/12.0; var hi:=TAU*(az+1)/12.0
				var a:=Vector3(sin(y0)*cos(lo),cos(y0),sin(y0)*sin(lo))
				var b:=Vector3(sin(y0)*cos(hi),cos(y0),sin(y0)*sin(hi))
				var c:=Vector3(sin(y1)*cos(hi),cos(y1),sin(y1)*sin(hi))
				var d:=Vector3(sin(y1)*cos(lo),cos(y1),sin(y1)*sin(lo))
				var n:=(a+b+c+d).normalized()
				var color:=steel if n.y>-.02 else deeps
				if n.dot(north)>.76: color=Color("#fff2d7")
				s.quad(p+a*rad,p+b*rad,p+c*rad,p+d*rad,color,n)
