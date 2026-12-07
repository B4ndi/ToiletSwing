extends "res://prototypes/PrototypeCourse.gd"
## Club regatta: red/teal course marks draw a broad, asymmetrical S around
## open water. Crossing the optional starting line on a free release signals
## the committee to open its yellow sail ring. The ring stays stationary.
const Art := preload("res://expansion/LakeBuoyRegattaArt.gd")
const S := Vector3(10.8,5.6,5.4)
const RIDER_LAYER := 1 << 8
const WATER_Y := -17.80
const ENTRY := [
	["PierCraneHook",Vector3(1,17,-24),S,"hook"],
	["LaunchSpreader",Vector3(14,19,-51),S,"spreader"],
	["BellBuoy",Vector3(40,21,-70),S,"bell"],
	["ClubRescueRing",Vector3(67,21,-77),S,"ring"],
]
const OUTSIDE := [
	["RedPortCrown",Vector3(94,20,-86),S,"crown"],
	["FarTurnYoke",Vector3(113,20,-112),S,"yoke"],
	["SignalBell",Vector3(109,22,-141),S,"bell"],
	["WindwardShackle",Vector3(90,23,-163),S,"shackle"],
]
const INSIDE := [
	["StartPennantSpreader",Vector3(80,21,-95),S,"start"],
	["CommitteeSailRing",Vector3(86,30.5,-145),S,"triangle"],
]
const RECOVERY := [
	["SafetyPontoonWinch",Vector3(74,21,-158),S,"winch"],
]
const HOME := [
	["CoxwainOarlock",Vector3(64,22,-176),S,"oar"],
	["GreenRoundingBuoy",Vector3(34,21,-177),S,"crown"],
	["SafetyBoatShackle",Vector3(11,21,-187),S,"shackle"],
	["WillowMooringHook",Vector3(-8,22,-205),S,"hook"],
	["NorthGeneralAlarm",Vector3(-6.3,25.4,-231.4),S,"bell"],
	["FarReedSpreader",Vector3(9,22,-254),S,"spreader"],
	["JuniorsRiggingYoke",Vector3(38,23,-267),S,"yoke"],
	["CoralFinial",Vector3(63,21,-271),S,"crown"],
	["CanoeCoxwainRing",Vector3(84,21,-286),S,"ring"],
	["FinishBeamTraveler",Vector3(113,19,-308),S,"oar"],
]
const PAPER := Vector3(128,7.7,-328)
const GATE_Z := -114.0
const GATE_LEFT := 72.0
const GATE_RIGHT := 111.0
const GATE_BOTTOM := -3.0
const GATE_TOP := 28.6
var receiver: MeshInstance3D
var receiver_body: StaticBody3D
var signal_lenses: MeshInstance3D
var signal_material: StandardMaterial3D
var cue: Node
var before_gate := Vector3.ZERO
var start_signaled := false
var start_crossings := 0
var sail_catches := 0
var pontoon_catches := 0

func prototype_spec() -> Dictionary:
	var guide: Array[Vector3] = []
	for row: Array in ENTRY+OUTSIDE+HOME: guide.append(row[1]-Vector3.UP*16.)
	return {"key":"lake_buoy_regatta","title":"Lake Buoy Regatta",
		"hint":"Swing around the red and teal marks. Or release between the striped start posts to open the committee boat’s yellow sail ring.",
		"spawn":Vector3(0,.38,0),"goal":PAPER,"floor_y":-39.,"custom_ground":true,
		"route_points":guide,"route_camera":true,"route_intro":true,
		"reach_targets":ENTRY+OUTSIDE+INSIDE+RECOVERY+HOME,"accent":Color("#efd587"),
		"sky":Color("#add9db"),"gold":22800,"silver":29800}

func _ready():
	super._ready()
	player.collision_mask |= RIDER_LAYER

func configure_environment(env: Environment):
	env.background_mode=Environment.BG_COLOR
	env.background_color=Color("#c1dfe1")
	env.ambient_light_color=Color("#ffefd4")
	env.ambient_light_energy=.69
	env.tonemap_mode=Environment.TONE_MAPPER_LINEAR
	sunlight_energy=.32
	var fill:=DirectionalLight3D.new()
	fill.rotation_degrees=Vector3(-43,118.,0)
	fill.light_color=Color("#e7f5e8")
	fill.light_energy=.22
	add_child(fill)

func build_room():
	var targets: Array = prototype.reach_targets
	prototype.reach_targets=[]
	super.build_room()
	prototype.reach_targets=targets
	Art.build(self)
	cue=preload("res://prototypes/SignatureCue.gd").install(self,&"bell")
	set_start_signal(false)

func build_finish():
	build_roll()
	roll.scale=Vector3.ONE*3.
	Art.finish(self)

func first_shot_prompt() -> String:
	return "HOLD THE STRIPED PIER HOOK"

func set_start_signal(open: bool):
	start_signaled=open
	if is_instance_valid(receiver_body):
		receiver_body.collision_layer=1 if open else RIDER_LAYER
	if is_instance_valid(receiver):
		var enamel:=receiver.material_override as StandardMaterial3D
		enamel.albedo_color=Color.WHITE if open else Color("#888c81")
		enamel.emission_enabled=open
		enamel.emission=Color("#d89c43")
		enamel.emission_energy_multiplier=.12
	if is_instance_valid(signal_material):
		signal_material.albedo_color=Color("#ffe5a1") if open else Color("#be705d")
		signal_material.emission_enabled=open
		signal_material.emission_energy_multiplier=.24

func prepare_course_move(_dt: float):
	before_gate=player.position

func crossed_start(a: Vector3,b: Vector3) -> bool:
	# Only the moving player may cross the forward line, inside both posts
	# and above the spray. It is a score gate: there is no invisible bar.
	if a.z <= GATE_Z or b.z > GATE_Z: return false
	var p:=a.lerp(b,inverse_lerp(a.z,b.z,GATE_Z))
	return p.x>GATE_LEFT+1.15 and p.x<GATE_RIGHT-1.15 and p.y>GATE_BOTTOM and p.y<GATE_TOP

func finish_course_move(impact: KinematicCollision3D):
	if start_signaled or attached or impact or player.velocity.z> -7. or not crossed_start(before_gate,player.position): return
	set_start_signal(true)
	start_crossings+=1
	cue.fire()
	aim_message="START SIGNAL! CATCH THE YELLOW SAIL RING"
	aim_message_time=1.05

func grip(point: Vector2,id: int):
	var was:=attached
	super.grip(point,id)
	if was or not attached: return
	if start_signaled and anchor.distance_to(INSIDE[1][1]) < 7.:
		sail_catches+=1
		aim_message="INSIDE LINE!"
		aim_message_time=.75
	elif anchor.distance_to(RECOVERY[0][1]) < 7.: pontoon_catches+=1

func crossed_free_swing_goal(a: Vector3,b: Vector3) -> bool:
	return not roll_secured and not a.is_equal_approx(b) and Geometry3D.get_closest_point_to_segment(goal,a,b).distance_to(goal)<=7.35

func reset():
	super.reset()
	start_crossings=0
	sail_catches=0
	pontoon_catches=0
	set_start_signal(false)
	if is_instance_valid(cue): cue.stop()
