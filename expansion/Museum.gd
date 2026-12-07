extends "res://prototypes/PrototypeCourse.gd"
## A fossil rotunda and a shuttered painting store. Cross the tall brass
## photocell on the inside line to actually move the painting out of the way.
const HallArt := preload("res://expansion/MuseumHallPassArt.gd")
const Ink := preload("res://expansion/PinMuseumScenery.gd")
const Cue := preload("res://prototypes/SignatureCue.gd")
const INK := Color("#342c3f")
const VELVET := Color("#843e53")
const STONE := Color("#b38d71")
const PALE := Color("#e9cda3")
const MARBLE := Color("#625564")
const GREEN := Color("#64a99b")
const PATINA := Color("#537d79")
const BONE := Color("#f4dab0")
const GILT := Color("#e7aa55")
const SAFFRON := Color("#ffda76")
const TARGETS := [
	["TicketCanopy",Vector3(0,19,-26),Vector3(11,1.6,7)],
	["EastLampBracket",Vector3(-9,20,-51),Vector3(11,1.6,7)],
	["SouthDomeSpring",Vector3(-28,21,-73),Vector3(12,1.6,8)],
	["FossilWest",Vector3(-50,22,-92),Vector3(12,1.6,8)],
	["WhaleboneBalcony",Vector3(-61,24,-118),Vector3(13,1.6,8)],
	["WhaleboneNorth",Vector3(-58,25,-145),Vector3(12,1.6,8)],
	["GalleryDoor",Vector3(-43,22,-169),Vector3(12,1.6,8)],
	["MapAlcove",Vector3(-20,22,-188),Vector3(12,1.6,8)],
	["VelvetHall",Vector3(4,21,-203),Vector3(8.8,1.6,8)],
	["VisitorBalcony",Vector3(29,23,-218),Vector3(13,1.6,8)],
	["PortraitWing",Vector3(49,24,-239),Vector3(13,1.6,8)],
	["PortraitApse",Vector3(53,25,-266),Vector3(13,1.6,8)],
	["UpperStacks",Vector3(43,23,-290),Vector3(13,1.6,8)],
	["ArchiveCrown",Vector3(25,23,-311),Vector3(13,1.6,8)],
	["SculptureHinge",Vector3(1,21,-330),Vector3(13,1.6,8)],
	["MoonWindow",Vector3(-45,23,-366),Vector3(13,1.6,8)],
	["LastExhibit",Vector3(-54,24,-393),Vector3(14,1.6,8)],
]
const BEHIND := [
	["ConservationLamp",Vector3(17,21,-229),Vector3(11,1.6,7)],
	["PictureRack",Vector3(14,22,-257),Vector3(11,1.6,8)],
	["MasterworksBeam",Vector3(16,23,-284),Vector3(12,1.6,8)],
]
const SENSOR := Vector3(18,3,-235)
const DOOR := Vector3(15,2,-264)
const DOOR_SIZE := Vector3(22,36,2)
const DAYLIGHT := 3.25
# A deliberately off-line ticket after both portrait routes meet. The public
# transfer stays open; its original grips and the timed painting are untouched.
const HALL_PASS := Vector3(18.0,13.2,-319.0)
var pass_polygon := PackedVector2Array([
	Vector2(-3.05,-3.15), Vector2(3.05,-3.15), Vector2(4.1,-2.1),
	Vector2(4.1,-0.72), Vector2(3.52,0.0), Vector2(4.1,0.72),
	Vector2(4.1,2.1), Vector2(3.05,3.15), Vector2(-3.05,3.15),
	Vector2(-4.1,2.1), Vector2(-4.1,0.72), Vector2(-3.52,0.0),
	Vector2(-4.1,-0.72), Vector2(-4.1,-2.1)])
const STAFF_RUNG := ["StaffLibraryLadder",Vector3(-24,18,-361),Vector3(12,1.35,5.5)]
const ROLL := Vector3(-54,7,-416)
var hall_pass := false
var ladder_drop := 0.0
var ticket: Node3D
var staff_ladder: Node3D
var hoist_wires: MeshInstance3D
var ladder_body: StaticBody3D
var ladder_cue: Node
var picture: Node3D
var status_light: MeshInstance3D
var shutter_cue: Node
var shutter_age := -1.0
var shutter_open := 0.0
var gallery_unsealed := false
var crossed_open_gallery := false

func prototype_spec() -> Dictionary:
	var points: Array = [Vector3(0,0.38,0)]
	for target in TARGETS: points.append(target[1]-Vector3.UP*15.0)
	points.append(ROLL)
	return {"key":"museum","title":"Night Museum","hint":"Gold scanner: open the painting. At Archive Crown, swing through the Hall Pass to lower a staff ladder.",
		"reach_targets":TARGETS,"goal":ROLL,"floor_y":-19.0,"custom_ground":true,
		"route_points":points,"route_camera":true,"route_intro":true,"sky":Color("#554e68"),"accent":GREEN,"gold":22000,"silver":29800}

# At the fork the public balcony and the gold conservation lamp are both
# legitimate choices. Frame their midpoint, then look along whichever wing
# the rider has actually entered rather than continuing to stare at the apse.
func camera_target() -> Vector3:
	var primary := super.camera_target()
	if not is_instance_valid(player) or mode != "play": return primary
	var p := player.position
	if p.z < -183.0 and p.z > -225.0:
		var weight := smoothstep(183.0,201.0,-p.z)*(1.0-smoothstep(218.0,225.0,-p.z))
		return primary.lerp(Vector3(20.0,p.y,-246.0),weight*0.78)
	if p.z <= -219.0 and p.z > -297.0:
		var branch := (1.0-smoothstep(24.0,37.0,p.x))*smoothstep(219.0,228.0,-p.z)*(1.0-smoothstep(284.0,297.0,-p.z))
		return primary.lerp(Vector3(16.0,p.y,p.z-28.0),branch)
	return primary

func build_room():
	super.build_room()
	# Bevel only the far, painting-side corner where the actual crown
	# grazed a square tip. Keep the target face that each route catches.
	var grip:=get_node("VelvetHall") as MeshInstance3D
	var footprint:=PackedVector2Array([Vector2(-4.4,-4),Vector2(1.5,-4),Vector2(4.4,-2),Vector2(4.4,4),Vector2(-4.4,4)])
	grip.mesh=preload("res://RoundedCourseMesh.gd").extrude(footprint,1.6)
	var body:=grip.get_child(0) as StaticBody3D
	var shape:=body.get_child(0) as CollisionShape3D
	# The underside at the rope socket remains a real flat box face;
	# only the portion aft of z=-2 needs the cut corner.
	var front:=shape.shape as BoxShape3D
	front.size=Vector3(8.8,1.6,6.0);shape.position.z=1.0
	var rear:=CollisionShape3D.new()
	var rim:=ConvexPolygonShape3D.new()
	var points:=PackedVector3Array()
	for v:Vector2 in [Vector2(-4.4,-4),Vector2(1.5,-4),Vector2(4.4,-2),Vector2(-4.4,-2)]:
		points.append(Vector3(v.x,-.8,v.y));points.append(Vector3(v.x,.8,v.y))
	rim.points=points;rear.shape=rim;body.add_child(rear)
	for row in BEHIND:
		var anchor_piece := box(row[1],row[2],GILT,"fixture")
		anchor_piece.name = row[0]
	picture = box(DOOR,DOOR_SIZE,INK,"fixture")
	picture.name = "TravelingPortraitWall"
	var pigment := Ink.new()
	_portrait(pigment,Vector3(0,0,1.06),10.9,15.2,true)
	pigment.flush(picture,"SlidingPaintedCanvas")
	shutter_cue = Cue.install(self,&"gallery")
	status_light = box(SENSOR+Vector3(0,17.5,0),Vector3(20,1.10,1.15),SAFFRON)
	status_light.name = "PhotocellIndicator"
	status_light.set_meta("solid_fixture",true)
	_museum()
	ticket = HallArt.ticket(self,HALL_PASS,pass_polygon)
	var rung: Node3D = box(STAFF_RUNG[1],STAFF_RUNG[2],PALE,"fixture")
	rung.name = STAFF_RUNG[0]
	ladder_body = rung.get_child(0)
	ladder_body.collision_mask = 0
	staff_ladder = rung
	hoist_wires = HallArt.staff_ladder(self,rung,STAFF_RUNG[1])
	ladder_cue = Cue.install(self,&"hall_pass")
	_place_ladder(0.0)

# Trigger is an actual doorway sweep, never camera proximity, a plunger ray,
# a backwards pass, or an unrelated swing into the other wing.
func _plane_cross(a: Vector3,b: Vector3,z: float) -> Vector3:
	if a.z < z or b.z >= z or b.z >= a.z: return Vector3.INF
	return a.lerp(b,inverse_lerp(a.z,b.z,z))

func crosses_hall_pass(a: Vector3, b: Vector3) -> bool:
	var hit := _plane_cross(a,b,HALL_PASS.z)
	if not hit.is_finite(): return false
	return Geometry2D.is_point_in_polygon(Vector2(hit.x - HALL_PASS.x,hit.y - HALL_PASS.y),pass_polygon)

func _place_ladder(deployed: float):
	if not is_instance_valid(staff_ladder): return
	staff_ladder.visible = deployed > 0.0
	staff_ladder.position = Vector3(STAFF_RUNG[1]) + Vector3.UP * (1.0 - smoothstep(0.,1.,deployed)) * 18.2
	var line_length:=hoist_wires.position.y - (staff_ladder.position.y+6.9)
	hoist_wires.visible = deployed > 0.0 and line_length > 0.0
	hoist_wires.scale.y = maxf(.001,line_length)
	# Tucked into its case, the rung cannot answer a plunger shot. Enable
	# the physical target only once stationary, never on top of a rider.
	if deployed < 1.0:
		ladder_body.collision_layer = 0
	elif not AABB(staff_ladder.position-Vector3(7.1,1.9,3.85),Vector3(14.2,3.8,7.7)).has_point(player.position):
		ladder_body.collision_layer = 1

func _physics_process(dt: float):
	var track := mode == "play" and not waiting_for_first_shot and not roll_secured
	var before := player.position
	super._physics_process(dt)
	if not track or mode != "play" or roll_secured: return
	if not hall_pass and crosses_hall_pass(before,player.position):
		hall_pass = true
		ticket.hide()
		ladder_cue.fire()
	var p := _plane_cross(before,player.position,SENSOR.z)
	if p.is_finite() and absf(p.x-SENSOR.x)<=10.25 and p.y> -16.9 and p.y<20.8:
		shutter_age = 0
		gallery_unsealed = true
		shutter_cue.fire()
	var passage := _plane_cross(before,player.position,DOOR.z)
	if passage.is_finite() and absf(passage.x-DOOR.x)<10.75 and shutter_open>0.91:
		crossed_open_gallery = true

func advance_swivels(dt: float):
	super.advance_swivels(dt)
	if hall_pass and is_instance_valid(ladder_body) and ladder_body.collision_layer == 0 and mode == "play":
		ladder_drop = minf(1.0,ladder_drop + dt * 1.75)
		_place_ladder(ladder_drop)
	if mode != "play" or shutter_age < 0 or not is_instance_valid(picture): return
	shutter_age += dt
	# Never close a solid on top of a slow rider.
	var rider_clear := absf(player.position.z-DOOR.z)>3.0 or absf(player.position.x-DOOR.x)>13.0
	var open := shutter_age < DAYLIGHT or not rider_clear
	shutter_open = move_toward(shutter_open,1.0 if open else 0.0,dt*(1.95 if open else 1.15))
	var eased := smoothstep(0.0,1.0,shutter_open)
	picture.position = DOOR + Vector3.LEFT * 24.0 * eased
	status_light.material_override = material(SAFFRON if not open else Color("#a7e8b6"))
	if not open and shutter_open <= 0.0: shutter_age = -1.0

func reset():
	super.reset()
	hall_pass = false
	ladder_drop = 0.0
	_place_ladder(0.0)
	if is_instance_valid(ticket): ticket.show()
	shutter_age = -1.0
	shutter_open = 0.0
	gallery_unsealed = false
	crossed_open_gallery = false
	if is_instance_valid(picture): picture.position = DOOR
	if is_instance_valid(status_light): status_light.material_override = material(SAFFRON)

func _portrait(s, c: Vector3, w: float, h: float, royal: bool) -> void:
	# Built-up gilt frame, painted moon, shoulders and profile; not a generic slab.
	s.block(c,Vector3(2*w,2*h,0.28),GILT)
	s.block(c+Vector3(0,0,0.2),Vector3(2*w-1.4,2*h-1.4,0.20),PALE)
	s.block(c+Vector3(0,0,0.34),Vector3(2*w-2.1,2*h-2.1,0.14),VELVET if royal else PATINA)
	for pair: Array in [[Vector2(-0.64,-0.55),Vector2(.55,-.9)],[Vector2(-.58,-.79),Vector2(.52,-.51)]]:
		var a: Vector2=pair[0]; var b: Vector2=pair[1]
		s.tri(c+Vector3(a.x*w,a.y*h,0.48),c+Vector3(b.x*w,b.y*h,0.48),c+Vector3(.0,.01*h,.48),STONE,Vector3.BACK)
	var face := c+Vector3(.03*w,.20*h,.50)
	s.rod(face,face+Vector3.BACK*.08,w*.32,BONE,11)
	s.rod(face+Vector3(-.15*w,.13*h,.10),face+Vector3(-.15*w,.13*h,.19),w*.23,INK,9)
	s.rod(c+Vector3(w*.45,h*.55,.50),c+Vector3(w*.45,h*.55,.59),w*.13,SAFFRON,14)

func _museum():
	var s := Ink.new()
	_building(s)
	var walk: Array = [Vector3(0,0,20)]
	for row in TARGETS: walk.append(row[1])
	walk.append(ROLL+Vector3(0,0,-16))
	s.path(walk,43.0,-19.0,MARBLE)
	for side: float in [-1,1]:
		s.path(walk,.65,-18.82,STONE,side*18.2)
		s.path(walk,.38,-18.78,PALE,side*17.2)
	var service: Array = [TARGETS[8][1],BEHIND[0][1],BEHIND[1][1],BEHIND[2][1],TARGETS[13][1]]
	s.path(service,28.5,-18.93,MARBLE)
	s.path(service,12,-18.85,VELVET)
	# Three differently sized, linked oval halls, with a deep rotunda where
	# the rider can see the ivory prehistoric whale through gaps in the colonnade.
	var whale := Vector3(-25,-19.17,-117)
	s.disc(whale,55,53,3.8,STONE,INK)
	s.ring(whale+Vector3.UP*.15,51,49,1.0,PALE)
	s.ring(whale+Vector3.UP*.32,29,35,1.45,MARBLE)
	s.disc(whale+Vector3.UP*.55,17,29,1.4,MARBLE,STONE)
	for j in 22:
		var theta := TAU*j/22.0
		if j in [1,2,8,9,10,11,15,18,19]: continue
		var p := whale+Vector3(54*cos(theta),0,51*sin(theta))
		# The visible head passes underneath these two raised entrance
		# bays; carry their columns all the way to the raised stones.
		_column(s,p,39.15 if j in [5,6] else 34.15,1.45)
	# Skylight arc over the whale: open centre and ends for portraits/sightlines.
	for j in 22:
		var t := TAU*j/22.; var u := TAU*(j+1)/22.
		var a := whale+Vector3(54*cos(t),35,51*sin(t))
		var b := whale+Vector3(54*cos(u),35,51*sin(u))
		# The return from Whalebone North crosses this oval exactly at bay 15.
		# Span between its neighboring columns with a raised arch, rather
		# than drawing stone and gilt through the rider on the normal swing.
		if j==15: a.y+=12.0
		if j+1==15: b.y+=12.0
		# The crown clips the entrance (not the rear) arch with the lower
		# ribs left at one height all the way round the rotunda.
		if j in [5,6]: a.y+=5.0
		if j+1 in [5,6]: b.y+=5.0
		s.rod(a,b,1.0,STONE)
		s.rod(a+Vector3.UP*2,b+Vector3.UP*2,0.48,PALE)
		if j%3 == 0:
			s.rod(a,whale+Vector3(17*cos(t),49,16*sin(t)),.72,PATINA)
	var fossils := Ink.new()
	_whale(fossils,Vector3.ZERO)
	var skeleton := fossils.flush(self,"BlueWhaleSuspendedFromGlassDrum")
	skeleton.position = whale+Vector3(-11,31,0)
	skeleton.rotation.y = -0.40
	# The three fossil suspension wires used to stop in the roof void.
	# Connect their tops to opposite points on the actual oval skylight.
	for index: int in [1,6,10]:
		var u:=float(index)/12.0
		var tip:=skeleton.transform*Vector3(3.3*sin(PI*u),29.0,-22.0+u*42.0)
		var rim_y:=whale.y+35.0
		var dx:=54.0*sqrt(maxf(0.0,1.0-pow((tip.z-whale.z)/51.0,2.0)))
		s.rod(Vector3(whale.x-dx,rim_y,tip.z),tip,.24,INK)
		s.rod(tip,Vector3(whale.x+dx,rim_y,tip.z),.24,INK)
	# The portrait wing apse and its archived hidden room read as two
	# parallel traversable spaces, with gilt floor inlays marking their fork.
	var apse := Vector3(27,-19.2,-252)
	s.disc(apse,51,67,3.8,MARBLE,STONE)
	s.ring(apse+Vector3.UP*.15,48,63,0.9,PALE)
	for j in 7:
		var zz := -200-j*16
		var x := 70 - absf(3.0-j)*3.4
		var p := Vector3(x,-18.9,zz)
		_column(s,p,33.0,1.3)
	for j in 3:
		var p := Vector3(63,0,-222-j*24)
		# Twin-faced upright canvases, angled into the forward view.
		_portrait(s,p,6.6,8.5,j%2==0)
	for row in TARGETS + BEHIND:
		var p: Vector3 = row[1]
		var side := -1.0 if p.x<0.0 else 1.0
		var high := p+Vector3(side*(row[2].x*.5+4),3.3,0)
		s.rod(high,p+Vector3(side*(row[2].x*.5-1),1.05,0),.60,PATINA)
		s.rod(high,Vector3(high.x,-18.7,high.z),.82,MARBLE)
		s.rod(high,high+Vector3.UP*1.48,.31,PATINA)
		s.rod(high+Vector3.UP*1.45,high+Vector3.UP*2.6,1.35,GILT,8,0.15)
	# The scanner's lit tall posts stand at the EXACT scored boundaries.
	for side: float in [-1,1]:
		var foot := SENSOR + Vector3(10.65*side,-21.0,0)
		s.rod(foot,SENSOR+Vector3(10.65*side,17.55,0),0.80,GILT)
		for y: float in [-7,0,7,14]:
			s.block(SENSOR+Vector3(10.62*side,y,0.76),Vector3(.68,1.9,.28),SAFFRON)
		_column(s,DOOR+Vector3(side*12.8,-20.6,0),41.0,1.35)
	s.block(DOOR+Vector3(0,20.8,0),Vector3(30.4,2.0,3.1),STONE)
	s.block(DOOR+Vector3(-12.0,18.85,0),Vector3(48.5,.55,1.1),GILT)
	# Curator's eccentric prize: a gilt toilet-roll exhibit, not a shop sign.
	# The marble stem supports the actual 12 m finish pad. A broad lip at
	# rider height would slice through a low incoming swing before it scores;
	# keep the footprint of the wide steps down on the exhibition floor.
	s.disc(ROLL-Vector3.UP*23.2,10.0,11.0,3.2,STONE,MARBLE)
	s.disc(ROLL-Vector3.UP*21.9,8.2,9.0,1.3,PALE,STONE)
	s.rod(ROLL-Vector3.UP*21.9,ROLL-Vector3.UP*5.38,4.3,MARBLE,14,4.8)
	for side: float in [-1,1]:
		_column(s,ROLL+Vector3(17.2*side,-23.3,-8.5),32.6,1.42)
	s.block(ROLL+Vector3(0,10.8,-7.65),Vector3(36.8,4.0,4.2),MARBLE)
	var contact=preload("res://expansion/GalleryContact.gd")
	player.collision_mask |= contact.LAYER
	contact.mesh(s.flush(self,"RotundaGalleryAndSuspendedWhale"), "RotundaExhibitContact")
	contact.mesh(skeleton,"FossilContact")
	contact.mesh(status_light,"ScannerBarContact")
	Ink.label(self,SENSOR+Vector3(0,20.2,0),"COLLECTIONS",.028,PALE)
	Ink.label(self,ROLL+Vector3(0,11,-5.39),"THE LAST ROLL",.045,PALE)

func _column(s,p: Vector3,h: float,r: float):
	s.rod(p,p+Vector3.UP*1.3,r*1.5,STONE,10)
	s.rod(p+Vector3.UP*1.3,p+Vector3.UP*(h-1.2),r,PALE,10,r*.8)
	s.rod(p+Vector3.UP*(h-1.2),p+Vector3.UP*h,r*1.4,STONE,10)

func _whale(s,p: Vector3):
	var bone: Array = []
	for j in 13:
		var u := j/12.0
		bone.append(p+Vector3(3.3*sin(u*PI),1.5*sin(u*PI),-22+u*42))
	for j in 12:
		s.rod(bone[j],bone[j+1],.76,BONE,8, .60)
		var fat := sin(PI*(j+1)/15.)
		if j < 9:
			for side: float in [-1,1]:
				var a: Vector3=bone[j]
				var b := a+Vector3(side*(4.5+3.0*fat),-1.0,0.8)
				var c := b+Vector3(side*-.5,-3.1,0.6)
				var d := a+Vector3(side*1.25,-5.6*fat,1.3)
				s.rod(a,b,.32,BONE); s.rod(b,c,.31,BONE); s.rod(c,d,.30,BONE)
	for side: float in [-1,1]:
		var head: Vector3=bone[0]
		s.rod(head+Vector3(side*2.8,0,0),head+Vector3(side*.6,0.8,-8.7),1.32,BONE,7,.4)
		s.rod(head+Vector3(side*3.6,-2.35,.2),head+Vector3(side*1.1,-1.,-9),.52,BONE)
		s.rod(bone[3],bone[3]+Vector3(side*13,-3,3),.62,BONE,7,.29)
		s.rod(bone[12],bone[12]+Vector3(side*6,1,5),.7,BONE,7,.25)
	for j: int in [1,6,10]:
		s.rod(bone[j],Vector3(bone[j].x,29,bone[j].z),.13,INK,5)

# Joined rooms have different floor plans and heights. Window walls and
# skylights put the exhibition inside a real building at chase-camera height.
# Keep the routes and entrances free. The painting and staff ladder have
# their own physical surfaces; none of this backdrop creates another.
func _building(s):
	var back := Color("#536773")
	var marble := Color("#cabad0")
	var halls := [
		[Vector3(-7,-19.15,-26),43.,53.,48.,Color("#788d94"),Color("#6a5665")],
		[Vector3(-26,-19.19,-116),68.,73.,60.,Color("#92a4a2"),Color("#5c525d")],
		[Vector3(-19,-19.22,-188),52.,42.,45.,Color("#93a49c"),Color("#645361")],
		[Vector3(25,-19.24,-257),57.,82.,50.,Color("#8496a2"),Color("#5c4757")],
		[Vector3(-9,-19.20,-340),64.,61.,52.,Color("#9da9a0"),Color("#555664")],
		[Vector3(-44,-19.23,-401),44.,44.,46.,Color("#88979b"),Color("#594f63")],
	]
	for h in halls:
		var base: Vector3=h[0]
		var rx: float=h[1]; var rz: float=h[2]; var high: float=h[3]
		var glass: Color=h[4]; var wall: Color=h[5]
		s.disc(base-Vector3.UP*.32,rx+1.3,rz+1.3,4.7,MARBLE,STONE)
		var laps:=24
		for j in laps:
			var t:=TAU*j/laps; var u:=TAU*(j+1)/laps
			var a:=base+Vector3(cos(t)*rx,0,sin(t)*rz)
			var b:=base+Vector3(cos(u)*rx,0,sin(u)*rz)
			var mid: Vector3=(a+b)*.5
			var out: Vector3=(mid-base).normalized()
			var edge:=a.distance_to(b)
			var right:=a.direction_to(b)
			var frame:=Basis(right,Vector3.UP,right.cross(Vector3.UP))
			# Cut joined rooms away at the crossings, never fill the route
			# with decorative walls that the rider could pass through.
			var shared := false
			for other in halls:
				if other==h: continue
				var off: Vector3 = mid-other[0]
				if Vector2(off.x/float(other[1]),off.z/float(other[2])).length()<1.03:
					shared=true; break
			if not shared:
				s.block(mid+Vector3.UP*(high*.46),Vector3(edge+.28,high*.92,1.25),wall,frame)
				s.block(mid+Vector3.UP*(high*.18)-out*.78,Vector3(edge+.12,high*.29,.38),Color("#776571"),frame)
				s.block(mid+Vector3.UP*(high*.31)-out*1.0,Vector3(edge+.4,.53,.72),STONE,frame)
				s.block(mid+Vector3.UP*(high*.60)-out*.87,Vector3(edge*.73,high*.40,.6),PALE,frame)
				s.block(mid+Vector3.UP*(high*.60)-out*1.24,Vector3(edge*.59,high*.35,.29),back,frame)
				s.block(mid+Vector3.UP*(high*.60)-out*1.5,Vector3(.43,high*.36,.18),STONE,frame)
				s.block(mid+Vector3.UP*(high*.63)-out*1.52,Vector3(edge*.63,.44,.16),STONE,frame)
				s.rod(a+Vector3.UP*.2,a+Vector3.UP*(high*.90),.86,STONE,8)
				s.rod(a+Vector3.UP*(high*.87),b+Vector3.UP*(high*.87),1.24,marble,8)
			# A faceted glass dome with an open central oculus, rather than
			# an infinite flat ceiling or a second guessed swing surface.
			var outera:=a+Vector3.UP*(high*.90)
			var outerb:=b+Vector3.UP*(high*.90)
			var ia:=base+Vector3(cos(t)*rx*.55,high*1.17,sin(t)*rz*.55)
			var ib:=base+Vector3(cos(u)*rx*.55,high*1.17,sin(u)*rz*.55)
			var ca:=base+Vector3(cos(t)*rx*.17,high*1.27,sin(t)*rz*.17)
			var cb:=base+Vector3(cos(u)*rx*.17,high*1.27,sin(u)*rz*.17)
			if not shared:
				var hue:=glass.darkened(.10*(j%2))
				s.quad(outera,outerb,ib,ia,hue,-Vector3.UP)
				s.rod(outera,ia,.43,PATINA,6)
			s.quad(ia,ib,cb,ca,glass.lightened(.08*(j%2)),-Vector3.UP)
			s.rod(ia,ca,.28,PATINA,6)
			s.rod(ia,ib,.42,STONE,6)
			s.rod(ca,cb,.50,GILT,6)
	# The first view: front-desk mural and large skeleton silhouette on
	# plum plaster. The central fresco is above the approach, not in its path.
	var sign:=Vector3(-13,23,-51)
	s.block(sign,Vector3(29,5.2,.75),VELVET)
	for side: float in [-1,1]:
		s.rod(sign+Vector3(side*13.4,2.6,0),sign+Vector3(side*13.4,12,0),.16,STONE,6)
	Ink.label(self,sign+Vector3.BACK*.46,"HALL OF WHALES",.037,BONE)
