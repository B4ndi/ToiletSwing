extends "res://prototypes/PrototypeCourse.gd"
## Authored grips and route cues. No practice rails, stronger rope or forced motion.
const START := Vector3(0,0.38,0)
const FINISH := Vector3(16,7,-3)
const ENTRY := [
	["DoorChime", Vector3(0,18,-23), Vector3(12.5,1.4,8)],
	["StockNumber", Vector3(-4,22,-45), Vector3(12.5,1.4,8)],
	["SpoolBay", Vector3(-18,23,-65), Vector3(12.5,1.4,8)],
	["TapeMeasure", Vector3(-40,24,-78), Vector3(12.5,1.4,8)],
]
const OUTSIDE := [
	["BroomRacks", Vector3(-63,25,-78), Vector3(12.5,1.4,8)],
	["PaintAisle", Vector3(-78,26,-61), Vector3(12.5,1.4,8)],
	["BoxFans", Vector3(-76,27,-38), Vector3(12.5,1.4,8)],
]
const CUT := [
	["SamplePeg", Vector3(-64,31,-68), Vector3(12.5,1.4,8)],
	["ToolHook", Vector3(-72,29,-45), Vector3(12.5,1.4,8)],
]
const HOME := [
	["CableReturn", Vector3(-57,29,-24), Vector3(12.5,1.4,8)],
	["HardwareHeader", Vector3(-35,31,-24), Vector3(12.5,1.4,8)],
	["BoltCounter", Vector3(-13,34,-38), Vector3(12.5,1.4,8)],
	["CrossAisle", Vector3(7,36,-55), Vector3(12.5,1.4,8)],
	["FastenerBay", Vector3(30,34,-64), Vector3(12.5,1.4,8)],
	["PaintMixer", Vector3(53,32,-61), Vector3(12.5,1.4,8)],
	["ReturnsDesk", Vector3(68,30,-45), Vector3(12.5,1.4,8)],
	["ShadeSamples", Vector3(70,28,-23), Vector3(12.5,1.4,8)],
	["PackingTape", Vector3(55,26,-8), Vector3(12.5,1.4,8)],
	["TillRoll", Vector3(32,23,-8), Vector3(12.5,1.4,8)],
]

func prototype_spec() -> Dictionary:
	var spine: Array[Vector3] = []
	for station: Array in ENTRY+OUTSIDE+HOME:
		spine.append(station[1]-Vector3.UP*12.5)
	spine.append(FINISH)
	return {"key":"hardware","title":"Giant Hardware Store","hint":"Stay low in the showroom loop or reel up through the giant pegboard. The second aisle passes above the first.",
		"spawn":START,"goal":FINISH,"floor_y":-16.0,"custom_ground":true,
		"route_points":spine,"route_camera":true,"route_intro":true,
		"reach_targets":ENTRY+OUTSIDE+CUT+HOME,"accent":Color("#58a59e"),
		"floor_color":Color("#b4a891"),"sky":Color("#b0c7c8"),"gold":18200,"silver":24500}

func crossed_free_swing_goal(from: Vector3, to: Vector3) -> bool:
	return not roll_secured and not from.is_equal_approx(to) and Geometry3D.get_closest_point_to_segment(goal,from,to).distance_to(goal)<=7.45

func build_room():
	var stations: Array = prototype.reach_targets
	prototype.reach_targets = []
	super.build_room()
	prototype.reach_targets = stations
	var grips := preload("res://expansion/WorkshopGrips.gd").new(self)
	for i in stations.size(): grips.hardware(stations[i],i)
	grips.seal()
	preload("res://expansion/FastenerAisle.gd").decorate(self)
	player.collision_mask |= 1<<8

# Physical cutout, not a teleport. Crossing it changes only its sign/cue.
const WINDOW:=Vector3(-69.4,13,-74.0)
const PEG_DIR:=Vector3(-.9396926,0,.3420201)
var peek_from:=Vector3.INF
var window_decided:=false
var threaded_window:=false

func prepare_course_move(dt:float):
	super.prepare_course_move(dt)
	peek_from=player.position

func finish_course_move(impact:KinematicCollision3D):
	super.finish_course_move(impact)
	if window_decided or not peek_from.is_finite() or impact: return
	var prev:float=(peek_from-WINDOW).dot(PEG_DIR)
	var now:float=(player.position-WINDOW).dot(PEG_DIR)
	if prev>0 or now<0 or now-prev<.00001:return
	var at:=peek_from.lerp(player.position,clampf(-prev/(now-prev),0,1))-WINDOW
	if absf(at.dot(PEG_DIR.cross(Vector3.UP)))>19.0 or absf(at.y)>14.0:return
	window_decided=true
	threaded_window=absf(at.dot(PEG_DIR.cross(Vector3.UP)))<3.98 and at.y>-3.0 and at.y<3.25
	if threaded_window:
		aim_message="THROUGH THE PEGBOARD!"
		aim_message_time=.85

func reset():
	super.reset();peek_from=Vector3.INF;window_decided=false;threaded_window=false

func configure_environment(env:Environment):
	env.background_mode=Environment.BG_COLOR;env.background_color=Color("#abbeb6")
	env.ambient_light_color=Color("#ccc8b8");env.ambient_light_energy=.58
	env.tonemap_mode=Environment.TONE_MAPPER_LINEAR
	sunlight_energy=.33
	var fill:=DirectionalLight3D.new()
	fill.rotation_degrees=Vector3(-32,145,0);fill.light_color=Color("#dbe8df");fill.light_energy=.19;add_child(fill)
