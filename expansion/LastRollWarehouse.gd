extends "res://prototypes/PrototypeCourse.gd"
## The loading lane has room to coast; the reserve aisle doubles back at height.
## The express stock trolley moves its own grapple, never the rider.
const Art := preload("res://expansion/LastRollWarehouseArt.gd")
const S := Vector3(9.,5.,3.)
const ENTRY := [
	["DockScaleSpindle",Vector3(0,18,-24),S,"axle"],
	["ManifestClip",Vector3(-7,19,-54),S,"clip"],
	["WebFedRoller",Vector3(-23,20,-87),S,"roll"],
	["LoadingHook",Vector3(-44,21,-119),S,"hook"],
	["LabelPress",Vector3(-56,22,-155),S,"dispense"],
	["WrappedReel",Vector3(-52,23,-190),S,"roll"],
	["DispatchSling",Vector3(-33,23,-218),S,"sling"],
	["FreightWeighbar",Vector3(-8,24,-237),S,"axle"]]
const OUTSIDE := [
	["BlueShelfPick",Vector3(7,25,-267),S,"pick"],
	["BulkBandingJaw",Vector3(32,26,-284),S,"clip"],
	["NorthDockHoist",Vector3(55,27,-283),S,"hook"],
	["BayTurnSpindle",Vector3(74,26,-268),S,"roll"]]
const CART := ["ExpressStockTrolley", Vector3(16,24,-243),S,"trolley"]
const CART_RUN := Vector3(26,0,1)
const RECOVERY := ["ReturnsHook",Vector3(43,25,-257),S,"hook"]
const EXIT := [
	["ReserveScale",Vector3(83,26,-245),S,"sling"],
	["UpperShelfDog",Vector3(98,28,-219),S,"pick"],
	["CarbonCopyClip",Vector3(106,30,-194),S,"clip"],
	["PickingFork",Vector3(104,32,-172),S,"pick"],
	["Perforator",Vector3(94,34,-157),S,"dispense"],
	["OblongCore",Vector3(76,35,-148),S,"roll"],
	["UpperOrderTag",Vector3(53,37,-147),S,"clip"],
	["ReserveReturn",Vector3(30,38,-150),S,"sling"],
	["PaperJaw",Vector3(13,39,-143),S,"pick"],
	["LastCoreKeeper",Vector3(0,40,-129),S,"roll"],
	["WindingChuck",Vector3(-3,41,-111),S,"axle"],
	["SealPress",Vector3(8,43,-94),S,"dispense"]]
const FINISH := Vector3(33,28,-77)
const FLOOR := -24.
const CANOPY := 69.
var trolley: MeshInstance3D
var trolley_distance := 0.
var trolley_catches := 0
var travel_on_rope := 0.
var cue: Node
var express_started := false
func prototype_spec() -> Dictionary:
	var guide: Array[Vector3] = []
	for row:Array in ENTRY+OUTSIDE+EXIT:guide.append(row[1]-Vector3.UP*14.)
	return {"key":"last_roll_warehouse","title":"The Last Roll Warehouse","hint":"Coast through bulk dispatch. Ride the yellow stock trolley or circle Bay 09; the last roll waits on the high reserve shelf.","spawn":Vector3(0,.38,0),"goal":FINISH,"floor_y":FLOOR,"open_void":true,"route_camera":true,"route_intro":true,"route_points":guide,"reach_targets":ENTRY+OUTSIDE+[CART,RECOVERY]+EXIT,"gold":26750,"silver":34000,"accent":Color("#fad6a2"),"sky":Color("#ece2c5")}
func build_room():
	var targets:Array=prototype.reach_targets
	prototype.reach_targets=[]
	super.build_room()
	prototype.reach_targets=targets
	for row:Array in ENTRY+OUTSIDE+[RECOVERY]+EXIT:
		var node=Art.grip(self,row)
		if row==ENTRY[0]:mark_first_beam(node)
	trolley=Art.grip(self,CART)
	trolley.get_node("Grip").set_meta("pivot",trolley)
	Art.build(self)
	cue=preload("res://prototypes/SignatureCue.gd").install(self,&"bell")
func configure_environment(env:Environment):
	env.background_mode=Environment.BG_COLOR;env.background_color=Color("#f7dfbe")
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color=Color("#e6eef3");env.ambient_light_energy=.76
	env.tonemap_mode=Environment.TONE_MAPPER_LINEAR;sunlight_energy=.52
func build_finish():
	build_roll();roll.scale=Vector3.ONE*2.85
	Art.finish(self)
func first_shot_prompt()->String:return "HOLD THE DOCK SPINDLE"
func grip(point:Vector2,id:int):
	var was:=attached
	super.grip(point,id)
	if not was and attached and is_instance_valid(trolley) and moving_anchor==trolley:
		trolley_catches+=1;express_started=true
		aim_message="EXPRESS PICK  /  HOLD TO CROSS BAY 09";aim_message_time=1.25;cue.fire()
func advance_swivels(dt:float):
	if is_instance_valid(trolley) and mode=="play" and not waiting_for_first_shot and express_started:
		var old:=trolley_distance
		trolley_distance=minf(1.,trolley_distance+dt/1.55)
		var step:=CART_RUN*(smoothstep(0.,1.,trolley_distance)-smoothstep(0.,1.,old))
		trolley.position=CART[1]+CART_RUN*smoothstep(0.,1.,trolley_distance)
		if attached and moving_anchor==trolley:travel_on_rope+=step.length()
	super.advance_swivels(dt)
func reset():
	super.reset()
	trolley_distance=0.;trolley_catches=0;travel_on_rope=0.;express_started=false
	if is_instance_valid(trolley):trolley.position=CART[1]
	if is_instance_valid(cue):cue.stop()
func crossed_free_swing_goal(a:Vector3,b:Vector3)->bool:
	return not roll_secured and not a.is_equal_approx(b) and Geometry3D.get_closest_point_to_segment(goal,a,b).distance_to(goal)<=6.7
