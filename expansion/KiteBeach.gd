extends "res://prototypes/PrototypeCourse.gd"
## A hand-operated pair of stunt kites, not a wind/velocity modifier. Pulling
## the cleat spreads the wings and pays out their striped bridle. Its knot sits
## completely still during its catch window and stays belayed until released.
const Art := preload("res://expansion/KiteBeachArt.gd")
const S := Vector3(11.5, 3.7, 5.0)
const ENTRY := [
	["LaunchSpool", Vector3(0,19,-26), S],
	["RescueRing", Vector3(-7,20,-53), S],
	["PennantShackle", Vector3(-23,22,-77), S],
	["BoardRack", Vector3(-45,24,-97), S],
	["ForkHalyard", Vector3(-65,24,-110), S],
]
const DUNES := [
	["DuneBell", Vector3(-74,21,-134), S],
	["StationSpool", Vector3(-92,19,-155), S],
	["ShelterLifeRing", Vector3(-98,21,-178), S],
	["RampCleat", Vector3(-122,22,-189), S],
	["WalkwayFloat", Vector3(-147,23,-187), S],
]
const OFFSHORE := [
	["TugCleat", Vector3(-90,25,-122), S],
	["CrossBridle", Vector3(-117,25,-141), S],
	["OuterMarker", Vector3(-142,28,-160), S],
]
const HOME := [
	["HarbourEye", Vector3(-182,24,-172), S],
	["FoilBoard", Vector3(-209,25,-178), S],
	["HeadlandPennant", Vector3(-235,26,-164), S],
	["DavitRing", Vector3(-248,27,-139), S],
	["CoastSpool", Vector3(-251,25,-107), S],
	["WindsockMouth", Vector3(-240,24,-78), S],
	["ReturnRack", Vector3(-218,22,-58), S],
]
const PAPER := Vector3(-199,8.6,-47)
const DEPLOY := .50
const HOLD := 2.75
const REWIND := .54
const SHROUD_LAYER := 1 << 8
var bridle: MeshInstance3D
var bridle_body: StaticBody3D
var wings: Array[Node3D] = []
var bridles: Array[MeshInstance3D] = []
var bulbs: Array[MeshInstance3D] = []
var cue: Node
var pull_clock := -1.0
var pull_count := 0
var knot_count := 0
var dune_count := 0
var deployed := false
var knotted := false
var window_lost := false
var lift_fraction := 0.0

func prototype_spec() -> Dictionary:
	var spine: Array[Vector3] = []
	# Camera and course-distance metadata, not a track. Split down the middle
	# of the bay so both loops can be seen from the stock chase camera.
	for r: Array in ENTRY: spine.append(r[1]-Vector3.UP*15.0)
	for p: Vector3 in [Vector3(-82,8,-127),Vector3(-98,8,-149),Vector3(-120,8,-168),Vector3(-145,8,-175)]: spine.append(p)
	for r: Array in HOME: spine.append(r[1]-Vector3.UP*16.0)
	return {"key":"kite_beach", "title":"Kite Beach", "hint":"Follow the lifeguard gear around the dunes, or pull the red cleat and catch the striped bridle before it reels in.", "spawn":Vector3(0,.38,0), "goal":PAPER, "custom_ground":true, "floor_y":-34., "route_points":spine, "route_camera":true, "route_intro":true, "reach_targets":ENTRY+DUNES+OFFSHORE+HOME,"accent":Color("#f1c671"),"sky":Color("#addce5"),"gold":23000,"silver":30000}

func configure_environment(env: Environment):
	env.background_mode=Environment.BG_COLOR
	env.background_color=Color("#b8e1e6")
	env.ambient_light_color=Color("#fff6df")
	env.ambient_light_energy=.76
	env.tonemap_mode=Environment.TONE_MAPPER_LINEAR
	sunlight_energy=.43
	var sun:=DirectionalLight3D.new()
	sun.rotation_degrees=Vector3(-37,108,0)
	sun.light_color=Color("#ffebc8");sun.light_energy=.21
	add_child(sun)

func build_room():
	var targets: Array=prototype.reach_targets
	prototype.reach_targets=[]
	super.build_room()
	prototype.reach_targets=targets
	Art.build(self)
	cue=preload("res://prototypes/SignatureCue.gd").install(self,&"bell")
	_pose(0.,false)

func _ready():
	super._ready()
	player.collision_mask |= SHROUD_LAYER

func build_finish():
	build_roll()
	roll.scale=Vector3.ONE*3.
	Art.finish(self)

func crossed_free_swing_goal(a:Vector3,b:Vector3)->bool:
	return not roll_secured and not a.is_equal_approx(b) and Geometry3D.get_closest_point_to_segment(goal,a,b).distance_to(goal)<=7.45

func grip(point: Vector2,id: int):
	var was:=attached
	super.grip(point,id)
	if was or not attached:return
	if anchor.distance_to(OFFSHORE[0][1])<8.2 and pull_count==0:
		pull_count+=1
		pull_clock=0.
		aim_message="KITES OUT • CATCH THE STRIPES!"
		aim_message_time=.86
	elif deployed and anchor.distance_to(OFFSHORE[1][1])<8.2:
		knotted=true
		knot_count+=1
		cue.fire()
		aim_message="CROSSING CAUGHT!"
		aim_message_time=.80
	elif anchor.distance_to(DUNES[2][1])<8.2:
		dune_count+=1

func advance_swivels(dt:float):
	if mode=="play" and pull_clock>=0:
		# Once tied, leave the relative contact point fixed for this attempt.
		# Nothing in this level reads/writes the player's velocity or position.
		pull_clock+=dt
		var f:=smoothstep(0., DEPLOY,pull_clock)
		var now:=pull_clock>=DEPLOY and (knotted or pull_clock<=DEPLOY+HOLD)
		if not knotted and pull_clock>DEPLOY+HOLD:
			f=1.-smoothstep(DEPLOY+HOLD,DEPLOY+HOLD+REWIND,pull_clock)
			window_lost=true
		if now!=deployed or not is_equal_approx(f,lift_fraction):
			_pose(f,now)
		if f<=0 and window_lost and not knotted:pull_clock=-1.
	super.advance_swivels(dt)

func _pose(f:float,can_catch:bool):
	if not is_instance_valid(bridle):return
	deployed=can_catch
	lift_fraction=f
	bridle.position=OFFSHORE[1][1]+Vector3.UP*(1.-f)*20.
	bridle_body.collision_layer=1 if can_catch else SHROUD_LAYER
	# The two wings open around a common fixed bridle; actual lines shorten,
	# they don't sweep through Shitter's flight path.
	for i in wings.size():
		var side:float=-1. if i==0 else 1.
		var spread:=lerpf(7.,22.,f)
		var base:Vector3=OFFSHORE[1][1]
		wings[i].position=base+Vector3(side*spread,lerpf(31.,20.,f)+(2 if i else 0),side*4.-6.)
		wings[i].rotation.z=side*lerpf(.32,-.38,f)
		for j in 2:
			var tip:Vector3=wings[i].to_global(Vector3(-3 if j==0 else 3,0,0))
			Art.stretch(bridles[i*2+j],tip,bridle.position+Vector3(side*3,.7,0))
	for i in bulbs.size():bulbs[i].visible=can_catch

func reset():
	super.reset()
	pull_clock=-1.
	pull_count=0;knot_count=0;dune_count=0;knotted=false;window_lost=false
	_pose(0.,false)
	if is_instance_valid(cue):cue.stop()
