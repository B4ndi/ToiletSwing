extends "res://prototypes/PrototypeCourse.gd"
## A brisk curling run around a dog wash. The inner diagonal cuts the outside
## paw-print lane by catching a continuously sweeping dryer, with no switch.
const Art := preload("res://expansion/GiantDogGroomerArt.gd")
const S := Vector3(10,5,5)
const ENTRY := [
	["ShowerBar",Vector3(-2,18,-23),S,"shower"],
	["LeashClip",Vector3(-11,23,-45),S,"snap"],
	["SlickerBrush",Vector3(-32,24,-58),S,"brush"],
	["SalonComb",Vector3(-55,23,-58),S,"comb"]]
const OUTSIDE := [
	["ApronClip",Vector3(-72,26,-74),S,"snap"],
	["PowderBrush",Vector3(-94,27,-81),S,"brush"],
	["KennelLatch",Vector3(-118,24,-80),S,"latch"],
	["TowelClamp",Vector3(-133,25,-65),S,"clamp"],
	["LintRoller",Vector3(-138,23,-43),S,"roller"]]
const PIVOT := Vector3(-83,37,-34)
const TIP := Vector3(0,-17,-18)
const NOZZLE := ["SweepingDryer",PIVOT+TIP,S,"dryer"]
const INSIDE := ["GroomingBow",Vector3(-103,21,-47),S,"bow"]
const RECOVERY := ["SafetyLanyard",Vector3(-94,22,-61),S,"snap"]
const RETURN := [
	["BathHandle",Vector3(-124,23,-26),S,"shower"],
	["DryingArm",Vector3(-118,24,-3),S,"latch"],
	["CollarBuckle",Vector3(-98,22,13),S,"clamp"]]
const PAPER := Vector3(-76,6,20)
const FLOOR := -18.
const STAND_OFFSET:=Vector3(7.7,0,2.6)
var dryer_arm: Node3D
var dryer: MeshInstance3D
var timer := 0.
var dryer_catches := 0
var line_catches := 0

func prototype_spec() -> Dictionary:
	var spine: Array = []
	for row: Array in ENTRY+OUTSIDE+RETURN:spine.append(row[1]-Vector3.UP*14.)
	return {"key":"giant_dog_groomer","title":"Giant Dog Groomer","hint":"Follow the coral salon tools or catch the yellow dryer as it sweeps across the wash bay.",
		"goal":PAPER,"floor_y":FLOOR,"open_void":true,"route_points":spine,"route_camera":true,"route_intro":true,"reach_targets":ENTRY+OUTSIDE+RETURN,
		"accent":Color("#edbb9e"),"sky":Art.CREAM,"gold":14200,"silver":18500}

func opening_floor(): pass

func build_room():
	var registered: Array = prototype.reach_targets
	prototype.reach_targets=[]
	super.build_room()
	prototype.reach_targets=registered
	Art.salon(self)
	for row:Array in ENTRY+OUTSIDE+[INSIDE,RECOVERY]+RETURN:
		var m:MeshInstance3D=Art.hook(self,row)
		Art.mount(self,row)
		if row==ENTRY[0]:mark_first_beam(m)
	Art.arm(self)
	set_dryer(0.)

func _ready():
	super._ready()
	player.collision_mask |= Art.L

func configure_environment(e: Environment):
	e.background_color=Art.CREAM
	e.ambient_light_color=Color("#fff0e4")
	e.ambient_light_energy=.72
	e.tonemap_mode=Environment.TONE_MAPPER_LINEAR
	sunlight_energy=.54
	var fill:=DirectionalLight3D.new()
	fill.rotation_degrees=Vector3(-35,130,0)
	fill.light_color=Color("#bdeddf")
	fill.light_energy=.27
	add_child(fill)

func build_finish():
	build_roll()
	roll.scale=Vector3.ONE*2.8
	Art.trolley(self)

func collect_roll():
	super.collect_roll()
	touchdown_at=goal+STAND_OFFSET-Vector3.UP*3.83

func dryer_position() -> Vector3:
	return dryer.global_position if is_instance_valid(dryer) else PIVOT+TIP

func set_dryer(seconds:float):
	if is_instance_valid(dryer_arm):
		dryer_arm.rotation.y=sin(seconds*1.29+.75)*.64

func advance_swivels(dt:float):
	if mode=="play" and not waiting_for_first_shot:
		timer+=dt
		set_dryer(timer)
	super.advance_swivels(dt)

func grip(point:Vector2,id:int):
	var was:=attached
	super.grip(point,id)
	if was or not attached:return
	if moving_anchor==dryer_arm:
		dryer_catches+=1
		aim_message="NOZZLE SWEEP  /  AIM FOR THE BOW"
		aim_message_time=.7
	elif anchor.distance_to(OUTSIDE[1][1])<6.:line_catches+=1

func reset():
	super.reset()
	timer=0.;dryer_catches=0;line_catches=0
	set_dryer(0.)

func crossed_free_swing_goal(a:Vector3,b:Vector3)->bool:
	return not roll_secured and not a.is_equal_approx(b) and Geometry3D.get_closest_point_to_segment(goal,a,b).distance_to(goal)<6.5
