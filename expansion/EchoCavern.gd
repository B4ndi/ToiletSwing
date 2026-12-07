extends "res://prototypes/PrototypeCourse.gd"
## A long, quiet crescent around the resonant organ gallery. Visually ring a
## pair of tuned pieces; the responding pitch lowers a real survey ladder.
const Art := preload("res://expansion/EchoCavernArt.gd")
const L := 1 << 8
const S := Vector3(9.9,5.5,4.4)
const START := Vector3(0,7.38,0)
const PAPER := Vector3(213,28,-67)
const ENTRY := [
	["CaveMouthPiton",Vector3(0,25,-24),S,"piton"],
	["SurveyLampYoke",Vector3(-7,25,-53),S,"yoke"],
	["CalciteStar",Vector3(-22,24,-81),S,"node"],
	["CavePearlClevis",Vector3(-38,22,-111),S,"ring"],
	["FlowstonePick",Vector3(-47,20,-142),S,"pick"],
	["GlacierPiton",Vector3(-28,20,-200),S,"piton"],
	["ListeningLedge",Vector3(-2,22,-216),S,"rail"],
]
const RIM := [
	["WesternPiton",Vector3(18,20,-232),S,"piton"],
	["FlowstoneWheel",Vector3(48,21,-251),S,"ring"],
	["DeepPassClevis",Vector3(79,22,-247),S,"yoke"],
	["CurtainPiton",Vector3(103,23,-229),S,"piton"],
	["PorcelainStar",Vector3(118,24,-202),S,"node"],
	["RidgePick",Vector3(120,26,-173),S,"pick"],
]
const SIGNAL := [
	["CallFork",Vector3(17.5,22.0,-218),S,"call"],
	["AnswerBell",Vector3(45,25.5,-209),S,"answer"],
	["SurveyLadder",Vector3(75,29,-190),S,"ladder"],
	["ChoirBridge",Vector3(97,28,-172),S,"rail"],
]
const BACKUP := ["GrottoRescueRing",Vector3(79,23,-199),S,"ring"]
const HOME := [
	["HighGalleryPiton",Vector3(111,29,-146),S,"piton"],
	["ClerestoryPick",Vector3(105,27.2,-119),S,"pick"],
	["VeilClevis",Vector3(97,33,-88),S,"yoke"],
	["PaleSurveyYoke",Vector3(102,34,-59),S,"ring"],
	["ChimneyChock",Vector3(119,36,-36),S,"node"],
	["MicaRail",Vector3(146,37,-26),S,"rail"],
	["ExitPitRing",Vector3(174,37,-30),S,"ring"],
	["DaylightCarabiner",Vector3(198,38,-48),S,"piton"],
]
const RETURN_BEAT := .73
const LOWER_TIME := .43
const RUNG_TRAVEL := 13.5
var echo_elapsed := -1.
var answered := false
var drop_age := 0.
var call_count := 0
var answer_count := 0
var rung_count := 0
var rescue_count := 0
var pulse: Array[MeshInstance3D] = []
var ladder: MeshInstance3D
var ladder_body: StaticBody3D
var tapes:Array[MeshInstance3D]=[]
var call_face:MeshInstance3D
var answer_face:MeshInstance3D
var cue:Node
func prototype_spec()->Dictionary:
	var route:Array[Vector3]=[]
	for r:Array in ENTRY+RIM+HOME:route.append(r[1]-Vector3.UP*16.)
	return {"key":"echo_cavern","title":"Echo Cavern","hint":"Trace the jade survey rings. Or ring the twin forks, watch the echo come back, and catch the gold bell to lower a survey ladder.","spawn":START,"goal":PAPER,"floor_y":-46.,"custom_ground":true,"reach_targets":ENTRY+RIM+SIGNAL+[BACKUP]+HOME,"route_points":route,"route_camera":true,"route_intro":true,"accent":Color("#a1dccb"),"sky":Color("#bfd6cf"),"gold":28000,"silver":35300}
func configure_environment(e:Environment):
	e.background_mode=Environment.BG_COLOR;e.background_color=Color("#91aba9")
	e.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR;e.ambient_light_color=Color("#d7e9e3");e.ambient_light_energy=.66
	e.tonemap_mode=Environment.TONE_MAPPER_LINEAR;sunlight_energy=.44
	var bounce:=DirectionalLight3D.new();bounce.rotation_degrees=Vector3(-33,121,0);bounce.light_color=Color("#a8dce0");bounce.light_energy=.26;add_child(bounce)
func opening_floor():Art.shelf(self,START-Vector3.UP*.38,true)
func build_room():
	var fixtures:Array=prototype.reach_targets
	prototype.reach_targets=[]
	super.build_room()
	prototype.reach_targets=fixtures
	Art.build(self)
	cue=preload("res://prototypes/SignatureCue.gd").install(self,&"bell")
	set_echo()
func build_finish():
	build_roll();roll.scale=Vector3.ONE*3.
	Art.shelf(self,PAPER-Vector3.UP*4.2,false)
func _ready():
	super._ready()
	player.collision_mask |= L
	# The common dark lettering disappears against the basalt lighting band.
	# Keep this cue local, high-contrast, and visible without sound or color.
	hud.add_theme_color_override("font_color",Color("#fff7de"))
	hud.add_theme_color_override("font_outline_color",Color("#193332"))
	hud.add_theme_constant_override("outline_size",4)
func first_shot_prompt()->String:return "HOLD THE JADE CAVE PITON"
func rung_position()->Vector3:
	return (SIGNAL[2][1] as Vector3)+Vector3.UP*RUNG_TRAVEL*(1.-smoothstep(0.,LOWER_TIME,drop_age))
func set_echo():
	if is_instance_valid(ladder):
		ladder.position=rung_position()
		ladder_body.collision_layer=1 if drop_age>=LOWER_TIME else L
		for i in tapes.size():Art.update_tape(self,i)
	if is_instance_valid(call_face):Art.light_state(call_face,1. if echo_elapsed>=0. else .06)
	if is_instance_valid(answer_face):Art.light_state(answer_face,1. if echo_elapsed>=RETURN_BEAT else .06)
	for i in pulse.size():
		var t:=float(i)/maxi(1,pulse.size()-1)
		var n:=0.
		if echo_elapsed>=0.:
			n=maxf(maxf(0.,1.-absf(echo_elapsed/RETURN_BEAT-t)*4.1),.26 if echo_elapsed>=RETURN_BEAT else 0.)
		Art.light_state(pulse[i],n)
func advance_swivels(dt:float):
	if mode=="play" and not waiting_for_first_shot and echo_elapsed>=0.:
		var old:=echo_elapsed;var prior_drop:=drop_age
		echo_elapsed=minf(RETURN_BEAT+1.,echo_elapsed+dt)
		if old<RETURN_BEAT and echo_elapsed>=RETURN_BEAT:
			aim_message="ECHO RETURNED  ·  CATCH THE GOLD BELL";aim_message_time=1.05
		if answered:drop_age=minf(LOWER_TIME,drop_age+dt)
		if old!=echo_elapsed or prior_drop!=drop_age:set_echo()
	super.advance_swivels(dt)
func grip(at:Vector2,id:int):
	var was:=attached
	super.grip(at,id)
	if was or not attached:return
	var hit:=surface_hit(anchor+contact_normal*.34,anchor-contact_normal*.26,1)
	if hit.is_empty():return
	var n:String=hit.collider.get_parent().name
	if n=="CallFork" and echo_elapsed<0.:
		echo_elapsed=0.;call_count+=1;set_echo()
		if is_instance_valid(cue):cue.fire()
		aim_message="CALL SENT  ·  WATCH THE WALL";aim_message_time=.77
	elif n=="AnswerBell" and echo_elapsed>=RETURN_BEAT and not answered:
		answered=true;answer_count+=1
		aim_message="ANSWER!  ·  LADDER DESCENDING";aim_message_time=1.1
		if is_instance_valid(cue):cue.fire()
	elif n=="SurveyLadder" and drop_age>=LOWER_TIME:rung_count+=1
	elif n=="GrottoRescueRing":rescue_count+=1
func camera_target()->Vector3:
	# Only supply a different route waypoint after the rider physically calls.
	# The standard chase camera still owns damping, orbit, lens and look.
	if echo_elapsed<0. or not is_instance_valid(player):return super.camera_target()
	var p:Vector3=player.position
	if p.z> -145. or p.z< -236.:return super.camera_target()
	var pts:Array[Vector3]=[]
	for r:Array in [ENTRY[-1]]+SIGNAL+[HOME[0],HOME[1]]:pts.append(r[1]-Vector3.UP*16.)
	var best:=INF;var leg:=0;var here:=Vector3.ZERO
	for i in pts.size()-1:
		var mid:=Geometry3D.get_closest_point_to_segment(p*Vector3(1,.32,1),pts[i]*Vector3(1,.32,1),pts[i+1]*Vector3(1,.32,1))
		var d:float=mid.distance_squared_to(p*Vector3(1,.32,1))
		if d<best:best=d;leg=i;here=mid*Vector3(1,3.125,1)
	var remaining:=clampf(player.velocity.length()*1.15,20.,42.)
	for i in range(leg,pts.size()-1):
		var dist:=here.distance_to(pts[i+1])
		if dist>=remaining:return here.move_toward(pts[i+1],remaining)
		remaining-=dist;here=pts[i+1]
	return pts[-1]
func reset():
	super.reset()
	echo_elapsed=-1.;answered=false;drop_age=0.;call_count=0;answer_count=0;rung_count=0;rescue_count=0
	if is_instance_valid(cue):cue.stop()
	set_echo()
func crossed_free_swing_goal(a:Vector3,b:Vector3)->bool:
	return not roll_secured and not a.is_equal_approx(b) and Geometry3D.get_closest_point_to_segment(goal,a,b).distance_to(goal)<7.15
