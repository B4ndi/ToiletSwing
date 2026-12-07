extends "res://prototypes/PrototypeCourse.gd"
## The line bends around a gorge, through a daylight tunnel and back to the
## postal depot. Catching the cherry-red mail crane dispatches its railcar
## through a shorter track. The rope and the player are never driven by this level.
const Art := preload("res://expansion/MailTrainArt.gd")
const ROWS := [
	["PlatformPunch",Vector3(0,18,-24),Vector3(12,1.8,6)],
	["StationClock",Vector3(-6,19,-47),Vector3(12,1.8,6)],
	["TimetableDrum",Vector3(-20,20,-70),Vector3(12,1.8,7)],
	["HomeSemaphore",Vector3(-41,21,-89),Vector3(13,1.8,7)],
	["WestSignal",Vector3(-63,21,-109),Vector3(13,1.8,7)],
	["ViaductToken",Vector3(-75,22,-133),Vector3(13,1.8,7)],
	["TelegraphComb",Vector3(-72,23,-158),Vector3(13,1.8,7)],
	["JunctionBell",Vector3(-55,23.5,-176.6),Vector3(13,1.8,7)],
	["TunnelLamp",Vector3(-33,24,-200),Vector3(12,1.8,7)],
	["VentDrum",Vector3(-8,25,-218),Vector3(12,1.8,7)],
	["MasonsClock",Vector3(16,26,-236),Vector3(12,1.8,7)],
	["EastSemaphore",Vector3(34,27,-262),Vector3(13,1.8,7)],
	["CrossingBell",Vector3(39,27,-290),Vector3(12,1.8,7)],
	["SortingDrum",Vector3(28,24,-315),Vector3(12,1.8,7)],
	["PlatformLantern",Vector3(5,23,-331),Vector3(12,1.8,7)],
	["PostmarkPress",Vector3(-19,22,-346),Vector3(13,1.8,7)]
]
const PAPER := Vector3(-36,8,-361)
const BOARD := Vector3(-53,20,-119)
const EXCHANGE := Vector3(-57,20,-160)
const ROOF_SIZE := Vector3(10,1.8,6.8)
const RUN_TIME := 1.85
const POST_AT := .60
var van: Node3D
var catcher: Node3D
var letter: Node3D
var dispatch_flag: Node3D
var arrived: Node3D
var cue: Node
var elapsed := 0.0
var departed := false
var postmarked := false
var exchange_count := 0

func prototype_spec() -> Dictionary:
	var spine: Array[Vector3] = []
	for row: Array in ROWS: spine.append(row[1]-Vector3.UP*17.0)
	return {"key":"mail_train","title":"Mountain Mail Train","hint":"Follow the gold station fittings. Catch the red postal jib to exchange the mail across the viaduct.","spawn":Vector3(0,.38,0),"goal":PAPER,"floor_y":-35.0,"custom_ground":true,"reach_targets":ROWS,"route_points":spine,"route_camera":true,"route_intro":true,"accent":Color("#dab978"),"sky":Color("#c1d4cf"),"gold":20800,"silver":26500}

func configure_environment(env: Environment):
	env.background_mode=Environment.BG_COLOR
	env.background_color=prototype.sky
	env.ambient_light_color=Color("#d7e5e4")
	env.ambient_light_energy=.69
	env.tonemap_mode=Environment.TONE_MAPPER_LINEAR
	var daylight:=DirectionalLight3D.new()
	daylight.rotation_degrees=Vector3(-51,34,0)
	daylight.light_color=Color("#ffe6c0")
	daylight.light_energy=.50
	add_child(daylight)

func build_room():
	var targets: Array = prototype.reach_targets
	prototype.reach_targets=[]
	super.build_room()
	prototype.reach_targets=targets
	for i in ROWS.size():
		var part_: MeshInstance3D=Art.fixture(self,ROWS[i],i)
		if i==0: mark_first_beam(part_)
	van=Node3D.new()
	van.name="TravellingPostOffice"
	add_child(van)
	van.position=BOARD
	Art.build_van(self)
	Art.build_valley(self)
	cue=preload("res://prototypes/SignatureCue.gd").install(self,&"bell")

func _ready():
	super._ready()
	player.collision_mask|=1<<8

func grip(point: Vector2,id: int):
	var was:=attached
	super.grip(point,id)
	if not was and attached and moving_anchor==van and not departed:
		departed=true
		aim_message="MAIL CAR DISPATCHED"
		aim_message_time=.66

func advance_swivels(dt: float):
	if departed and mode=="play" and not waiting_for_first_shot:
		elapsed=minf(RUN_TIME,elapsed+dt)
		var x:=smoothstep(0.0,1.0,elapsed/RUN_TIME)
		van.position=BOARD.lerp(EXCHANGE,x)
		if x>=POST_AT and not postmarked:
			# The catcher passes the fixed exchange post. The canvas sack on
			# the jib disappears into the real receiving bin at that location.
			postmarked=true
			exchange_count+=1
			letter.hide();letter.get_node("RealSurface").collision_layer=0
			arrived.show();arrived.get_node("RealSurface").collision_layer=1<<8
			dispatch_flag.rotation.z=-.81
			cue.fire()
			aim_message="MAIL DELIVERED!"
			aim_message_time=.66
	super.advance_swivels(dt)

func reset():
	super.reset()
	elapsed=0.0
	departed=false
	postmarked=false
	exchange_count=0
	if is_instance_valid(van):van.position=BOARD
	if is_instance_valid(letter):
		letter.show();letter.get_node("RealSurface").collision_layer=1<<8
	if is_instance_valid(arrived):
		arrived.hide();arrived.get_node("RealSurface").collision_layer=0
	if is_instance_valid(dispatch_flag):dispatch_flag.rotation.z=0
	if is_instance_valid(cue):cue.stop()

func crossed_free_swing_goal(from: Vector3,to: Vector3) -> bool:
	return not roll_secured and not from.is_equal_approx(to) and Geometry3D.get_closest_point_to_segment(goal,from,to).distance_to(goal)<=7.5
