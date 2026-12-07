extends "res://prototypes/PrototypeCourse.gd"
## A two-number exchange. Taking a receiver physically throws the overhead
## distribution elbow to that dry main. Nothing modifies the rider's velocity.
const Art:=preload("res://expansion/PlumbingDispatchHQArt.gd")
const ENTRY:=[
	["CallBell",Vector3(0,18,-23),"bell"],
	["HeadsetFork",Vector3(-6,21,-47),"fork"],
	["DeskDial",Vector3(-22,23,-67),"dial"],
	["ChromeJacks",Vector3(-45,24,-78),"jacks"],
	["CopperUnion",Vector3(-62,25,-95),"union"],
	["TransferSwitch",Vector3(-62,23,-119),"rocker"]]
const SERVICE:=["ServiceReceiver",Vector3(-68,24,-141),"receiver"]
const EXPRESS:=["HotlineReceiver",Vector3(-53,24.8,-141),"receiver"]
const PIVOT:=Vector3(-61,35,-172)
const THROW:=21.
const NEUTRAL:=-1.34
const TEAL_STOP:=2.92
const RED_STOP:=-.41
const OUTSIDE:=[
	["SubscriberMeter",Vector3(-88,26,-158),"dial"],
	["SwitchSocket",Vector3(-81.49,25,-176.62),"socket"],
	["InspectionSpindle",Vector3(-101,26,-194),"union"],
	["CivicBuzzer",Vector3(-107,24,-217),"bell"],
	["DistrictDial",Vector3(-90,25,-236),"dial"],
	["ValveKeyRack",Vector3(-65,26,-239),"jacks"],
	["NumberWheel",Vector3(-45,25,-226),"dial"]]
const INSIDE:=[
	["SwitchSocket",Vector3(-41.74,25,-163.63),"socket"],
	["BellmouthJack",Vector3(-39,26,-185),"bell"],
	["PriorityPunch",Vector3(-21,25,-201),"rocker"]]
const RECOVER:=["SparePatchPlug",Vector3(-29,22.5,-169),"jacks"]
const SPARE_END:=["RerouteSleeve",Vector3(-22,23,-185),"union"]
const EXIT:=[
	["ServiceTicket",Vector3(-29,25,-211),"rocker"],
	["PatchDeskHandle",Vector3(-4,26,-207),"fork"],
	["TwinLineKeys",Vector3(18,23,-192),"jacks"],
	["OverflowHorn",Vector3(42,24,-182),"bell"],
	["BronzeTap",Vector3(67,24,-184),"valve"],
	["NightShiftHook",Vector3(84,26,-201),"fork"]]
const PAPER:=Vector3(99,10,-220)
const FLOOR:=-18.
const TRAY_BACK:=Vector3(2.05,0,-4.25)
var selector:Node3D
var socket:MeshInstance3D
var socket_body:StaticBody3D
var dial:MeshInstance3D
var receiver:=0
var switched:=0
var socket_catches:=0
var spare_catches:=0
var lock_time:=0.
var shaft_angle:=NEUTRAL
func prototype_spec()->Dictionary:
	var line:Array[Vector3]=[]
	for r:Array in ENTRY+[SERVICE]+OUTSIDE+EXIT:line.append(r[1]-Vector3.UP*13.)
	return {"key":"plumbing_dispatch_hq","title":"Plumbing Dispatch HQ","hint":"Answer a receiver. Teal runs inspections; red patches the hotline straight through.","goal":PAPER,"floor_y":FLOOR,"open_void":true,"route_points":line,"route_camera":true,"route_intro":true,"reach_targets":ENTRY+[SERVICE]+OUTSIDE+EXIT,"gold":19700,"silver":26100,"accent":Color("#87cfbd"),"sky":Color("#f4d6a9")}
func _ready():
	super._ready()
	player.collision_mask|=Art.L
func configure_environment(e:Environment):
	e.background_mode=Environment.BG_COLOR;e.background_color=Color("#decbb1")
	e.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR;e.ambient_light_color=Color("#f7e8cf");e.ambient_light_energy=.78
	e.tonemap_mode=Environment.TONE_MAPPER_LINEAR;sunlight_energy=.50
	var fill:=DirectionalLight3D.new();fill.rotation_degrees=Vector3(-35,144,0);fill.light_color=Color("#d1eded");fill.light_energy=.31;add_child(fill)
func build_room():
	var book:Array=prototype.reach_targets
	prototype.reach_targets=[]
	super.build_room()
	prototype.reach_targets=book
	Art.hall(self)
	for r:Array in ENTRY+[SERVICE,EXPRESS,RECOVER,SPARE_END,OUTSIDE[0],INSIDE[1],INSIDE[2]]+OUTSIDE.slice(2)+EXIT:
		var m:=Art.fixture(self,r)
		if r==ENTRY[0]:mark_first_beam(m)
	Art.switchworks(self)
	set_selector(NEUTRAL)
func build_finish():
	build_roll();roll.scale=Vector3.ONE*2.85;Art.inbox(self)
func collect_roll():
	super.collect_roll()
	touchdown_at=goal+TRAY_BACK-Vector3.UP*3.83
func socket_pos()->Vector3:
	return socket.global_position if is_instance_valid(socket) else PIVOT+Vector3(THROW,-10,0).rotated(Vector3.UP,NEUTRAL)
func set_selector(angle:float):
	shaft_angle=angle
	if is_instance_valid(selector):selector.rotation.y=angle
	if is_instance_valid(dial):dial.rotation.z=angle*.46
func grip(pt:Vector2,id:int):
	var prior:=attached
	super.grip(pt,id)
	if prior or not attached:return
	if moving_anchor==socket:
		socket_catches+=1;return
	if anchor.distance_to(RECOVER[1])<6.2:spare_catches+=1
	if receiver!=0:return
	if anchor.distance_to(SERVICE[1])<6.0:receiver=1
	elif anchor.distance_to(EXPRESS[1])<6.0:receiver=2
	if receiver!=0:
		aim_message="SERVICE 01  /  TEAL MAIN" if receiver==1 else "HOTLINE 02  /  RED MAIN"
		aim_message_time=1.18
func advance_swivels(dt:float):
	if receiver!=0 and switched==0 and mode=="play":
		lock_time=minf(.90,lock_time+dt)
		var desired:=TEAL_STOP if receiver==1 else RED_STOP
		set_selector(lerp_angle(NEUTRAL,desired,smoothstep(0.,.90,lock_time)))
		if lock_time>=.90:
			switched=receiver
			socket_body.collision_layer=1
	super.advance_swivels(dt)
func express_look()->Vector3:
	# Use the very same look-ahead policy as the regular route but along the
	# line just chosen. No pose, lens, player or control state is modified.
	var line:Array=ENTRY+[EXPRESS]+([RECOVER,SPARE_END,INSIDE[2]] if spare_catches>0 else INSIDE)+EXIT.slice(1)
	var pts:Array[Vector3]=[spawn_point]
	for r:Array in line:pts.append(r[1]-Vector3.UP*13.)
	pts.append(goal)
	var best:=INF;var at:=0;var remainder:=0.;var w:=Vector3(1,.4,1)
	for i in range(1,pts.size()):
		var d:Vector3=(pts[i]-pts[i-1])*w
		var delta:Vector3=(player.position-pts[i-1])*w
		var t:=clampf(delta.dot(d)/maxf(d.length_squared(),.01),0.,1.)
		var err:float=(delta-d*t).length_squared()
		if err<best:
			best=err;at=i;remainder=(1.-t)*pts[i].distance_to(pts[i-1])
	var look:=clampf(player.velocity.length()*1.15,20.,42.)
	if look<remainder:return pts[at]-(pts[at]-pts[at-1]).normalized()*(remainder-look)
	look-=remainder
	for i in range(at+1,pts.size()):
		var d:=pts[i].distance_to(pts[i-1])
		if look<d:return pts[i-1].lerp(pts[i],look/d)
		look-=d
	return goal
func camera_target()->Vector3:
	var regular:=super.camera_target()
	if mode!="play" or not is_instance_valid(player):return regular
	if receiver==2:return express_look()
	if receiver==1:return regular
	# Centre the two handsets during the incoming call rather than panning
	# toward the regular aisle before the player can read the second number.
	var z:float=-player.position.z
	var wt:=smoothstep(77.,98.,z)*(1.-smoothstep(134.,153.,z))
	return regular.lerp(SERVICE[1].lerp(EXPRESS[1],.86)+Vector3.RIGHT*4.-Vector3.UP*12.,wt*.96)
func crossed_free_swing_goal(a:Vector3,b:Vector3)->bool:
	return not roll_secured and not a.is_equal_approx(b) and Geometry3D.get_closest_point_to_segment(goal,a,b).distance_to(goal)<=7.
func reset():
	super.reset()
	receiver=0;switched=0;socket_catches=0;spare_catches=0;lock_time=0.;set_selector(NEUTRAL)
	if is_instance_valid(socket_body):socket_body.collision_layer=Art.L
