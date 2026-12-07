extends "res://prototypes/PrototypeCourse.gd"
## A figure of three linked concrete pockets. The orange hip is a local,
## physical bank: only the impact component along its normal changes.
## No path lock, forced steering, target magnetism or extra speed.
const Art:=preload("res://expansion/SkateBowlArt.gd")
const S:=Vector3(10.8,3.9,5.)
const ENTRY:=[
	["GateDeck",Vector3(0,18,-24),S],
	["CheckerTruck",Vector3(9,18,-49),S],
	["DeepEndWheel",Vector3(32,20,-64),S],
	["PoolBushing",Vector3(59,19,-61),S],
	["SpineCradle",Vector3(79,20,-45),S],
]
const HIGH:=[
	["JudgeClock",Vector3(91,22,-22),S],
	["HelmetCage",Vector3(115,22,-11),S],
	["WarmUpTruck",Vector3(141,21,-16),S],
	["BannerHoop",Vector3(159,22,-34),S],
]
const LOW:=[
	["DropTruck",Vector3(104,17,-40),S],
	["HipReceiver",Vector3(132,16,-31),S],
	["CutbackTruck",Vector3(150,19,-41),S],
]
const HOME:=[
	["PoolLadder",Vector3(168,21,-58),S],
	["CopingElbow",Vector3(163,21,-84),S],
	["VertWheel",Vector3(144,22,-102),S],
	["GripTapeRoll",Vector3(118,22,-111),S],
	["VertDeck",Vector3(94,21,-119),S],
	["RafterTruck",Vector3(77,23,-139),S],
	["ScoreClock",Vector3(80,22,-164),S],
	["HalfpipeBushing",Vector3(99,21,-181),S],
	["PodiumDeck",Vector3(124,20,-182),S],
]
const PAPER:=Vector3(143,7.5,-174)
const BANK:=Vector3(118,1.25,-22)
const BANK_X:=Vector3(1,0,0)
const BANK_Z:=Vector3(0,.649968,.759962)
const BANK_NORMAL:=Vector3(0,.759962,-.649968)
const RIDER_LAYER:=1<<8
var transfers:=0
var bank_before:=Vector3.ZERO
var bank_after:=Vector3.ZERO
var bank_point:=Vector3.ZERO
var bank_normal:=Vector3.UP
var last_bank_tick:=-100
var cue:Node
var vane:Node3D
var high_catches:=0
var low_catches:=0

func prototype_spec()->Dictionary:
	var spine:Array[Vector3]=[]
	for row:Array in ENTRY:spine.append(row[1]-Vector3.UP*15.)
	for p:Vector3 in [Vector3(96,6,-34),Vector3(121,6,-26),Vector3(148,6,-33)]:spine.append(p)
	for row:Array in HOME:spine.append(row[1]-Vector3.UP*15.)
	return {"key":"skate_bowl","title":"Indoor Skate Bowl","hint":"Follow the pool gear up the grandstand, or release low onto the checker-painted hip. Skim across it to cut into the next bowl.","spawn":Vector3(0,.38,0),"goal":PAPER,"floor_y":-31.,"custom_ground":true,"route_points":spine,"route_camera":true,"route_intro":true,"reach_targets":ENTRY+HIGH+LOW+HOME,"accent":Color("#f3a474"),"sky":Color("#b9d3cc"),"gold":22500,"silver":28500}

func _ready():
	super._ready()
	player.collision_mask|=RIDER_LAYER

func build_room():
	var rows:Array=prototype.reach_targets
	prototype.reach_targets=[]
	super.build_room()
	prototype.reach_targets=rows
	Art.build(self)
	cue=preload("res://prototypes/SignatureCue.gd").install(self,&"bell")

func build_finish():
	build_roll();roll.scale=Vector3.ONE*3.
	Art.podium(self)

func configure_environment(env:Environment):
	env.background_mode=Environment.BG_COLOR;env.background_color=Color("#c7d6c9")
	env.ambient_light_color=Color("#fff6df");env.ambient_light_energy=.74
	env.tonemap_mode=Environment.TONE_MAPPER_LINEAR
	sunlight_energy=.39
	var fill:=DirectionalLight3D.new();fill.rotation_degrees=Vector3(-39,122,0)
	fill.light_color=Color("#ffe5b8");fill.light_energy=.29;add_child(fill)

func crossed_free_swing_goal(a:Vector3,b:Vector3)->bool:
	return not roll_secured and not a.is_equal_approx(b) and Geometry3D.get_closest_point_to_segment(goal,a,b).distance_to(goal)<=7.25

func ride_contact(body:Node3D,normal:Vector3)->bool:
	if not body.is_in_group("skate_hip"):return super.ride_contact(body,normal)
	if mode!="play" or attached or normal.y<.43 or normal.dot(BANK_NORMAL)<.62:return false
	var v:=player.velocity
	if Engine.get_physics_frames()-last_bank_tick<4 and v.dot(normal)>-.6:
		return true
	var into:=v.dot(normal)
	if into>=-1.3 or v.dot(BANK_X)<7. or transfers!=0:return false
	# A low, angled skid: the slab redirects the incoming fall sideways.
	# Its outgoing kinetic energy is lower, never higher, than the contact.
	bank_before=v;bank_point=player.global_position;bank_normal=normal
	player.velocity=v.slide(normal)-normal*(into*.42)
	bank_after=player.velocity;transfers+=1;last_bank_tick=Engine.get_physics_frames()
	if is_instance_valid(vane):vane.rotation.z=-.69
	cue.fire();aim_message="HIP TRANSFER!";aim_message_time=.87
	return true

func grip(point:Vector2,id:int):
	var was:=attached
	super.grip(point,id)
	if not was and attached:
		if anchor.distance_to(HIGH[1][1])<8.:high_catches+=1
		elif anchor.distance_to(LOW[1][1])<8.:low_catches+=1

func reset():
	super.reset();transfers=0;high_catches=0;low_catches=0;last_bank_tick=-100
	bank_before=Vector3.ZERO;bank_after=Vector3.ZERO;bank_point=Vector3.ZERO
	if is_instance_valid(vane):vane.rotation.z=0.
	if is_instance_valid(cue):cue.stop()
