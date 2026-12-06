extends "res://prototypes/PrototypeCourse.gd"
## Authored grips and route cues. No practice rails, stronger rope or forced motion.
const START := Vector3(0,52.38,0)
const FINISH := Vector3(31,-3.5,-68)
const ENTRY := [
	["WorkZone", Vector3(0,70,-27), Vector3(12.5,1.4,8)],
	["LaneClosures", Vector3(5,71,-55), Vector3(12.5,1.4,8)],
	["CutBank", Vector3(15,68,-82), Vector3(12.5,1.4,8)],
	["DrillMast", Vector3(30,64,-107), Vector3(12.5,1.4,8)],
	["RockfallSign", Vector3(43,60,-132), Vector3(12.5,1.4,8)],
	["BridgeAbutment", Vector3(48,54,-161), Vector3(12.5,1.4,8)],
]
const OUTSIDE := [
	["SurveyStation", Vector3(43,51,-187), Vector3(12.5,1.4,8)],
	["WestDerrick", Vector3(46,49,-212), Vector3(12.5,1.4,8)],
]
const CUT := [
	["BreakwaterSign", Vector3(55,28,-225), Vector3(12.5,1.4,8)],
]
const HOME := [
	["QuarryLookout", Vector3(76,44,-238), Vector3(12.5,1.4,8)],
	["SwitchbackEntry", Vector3(101,42,-250), Vector3(12.5,1.4,8)],
	["RockNeedle", Vector3(128,39,-251), Vector3(12.5,1.4,8)],
	["HairpinApex", Vector3(153,37,-238), Vector3(12.5,1.4,8)],
	["LowerReturn", Vector3(170,34,-214), Vector3(12.5,1.4,8)],
	["BlastingFlag", Vector3(171,31,-187), Vector3(12.5,1.4,8)],
	["ScreeShelf", Vector3(157,28,-163), Vector3(12.5,1.4,8)],
	["LowerGantry", Vector3(133,25,-146), Vector3(12.5,1.4,8)],
	["DrumRoller", Vector3(107,23,-133), Vector3(12.5,1.4,8)],
	["Turnout", Vector3(86,21,-114), Vector3(12.5,1.4,8)],
	["LowerCut", Vector3(65,17,-92), Vector3(12.5,1.4,8)],
	["DepotSign", Vector3(46,14,-76), Vector3(12.5,1.4,8)],
]

func prototype_spec() -> Dictionary:
	var spine: Array[Vector3] = []
	for station: Array in ENTRY+OUTSIDE+HOME:
		spine.append(station[1]-Vector3.UP*12.5)
	spine.append(FINISH)
	return {"key":"roadworks","title":"Cliffside Roadworks","hint":"The road folds back around the quarry. Follow the outside scaffolds, or coast across the torn bridge.",
		"spawn":START,"goal":FINISH,"floor_y":-65.0,"custom_ground":true,
		"route_points":spine,"route_camera":true,"route_intro":true,
		"reach_targets":ENTRY+OUTSIDE+CUT+HOME,"accent":Color("#e3923f"),
		"floor_color":Color("#695f56"),"sky":Color("#c6d5c2"),"gold":24200,"silver":30500}

func crossed_free_swing_goal(from: Vector3, to: Vector3) -> bool:
	return not roll_secured and not from.is_equal_approx(to) and Geometry3D.get_closest_point_to_segment(goal,from,to).distance_to(goal)<=7.45

func build_room():
	var stations: Array = prototype.reach_targets
	prototype.reach_targets = []
	super.build_room()
	prototype.reach_targets = stations
	var grips := preload("res://expansion/WorkshopGrips.gd").new(self)
	for i in stations.size(): grips.road(stations[i],i)
	grips.seal()
	preload("res://expansion/SwitchbackDressing.gd").decorate(self)
	player.collision_mask |= 1<<8
	guard_rail=preload("res://RailGrind.gd").install(self)
	guard_rail.add_ledge(GUARD_START,GUARD_END,INF,4.8)

const GUARD_START:=Vector3(50.0,19.7,-179.0)
const GUARD_END:=Vector3(54.1,14.0,-210.0)
var guard_rail:Node
var guard_entries:=0
var guard_exits:=0

func prepare_course_move(dt:float):
	super.prepare_course_move(dt)
	if not is_instance_valid(guard_rail):return
	var active:bool=not guard_rail.active.is_empty()
	guard_rail.before_move(dt)
	if not active and not guard_rail.active.is_empty():
		guard_entries+=1;aim_message="GUARDRAIL!";aim_message_time=.65

func finish_course_move(impact:KinematicCollision3D):
	super.finish_course_move(impact)
	if not is_instance_valid(guard_rail):return
	var active:bool=not guard_rail.active.is_empty()
	guard_rail.finish_move(impact)
	if active and guard_rail.active.is_empty() and not impact:guard_exits+=1

func pointer_down(point:Vector2,id:int):
	if is_instance_valid(guard_rail) and not guard_rail.active.is_empty():return
	super.pointer_down(point,id)

func reset():
	super.reset()
	guard_entries=0;guard_exits=0
	if is_instance_valid(guard_rail):guard_rail.clear()

func configure_environment(env:Environment):
	env.background_mode=Environment.BG_COLOR;env.background_color=Color("#b8cfc4")
	env.ambient_light_color=Color("#d3c7b9");env.ambient_light_energy=.63
	env.tonemap_mode=Environment.TONE_MAPPER_LINEAR
	sunlight_energy=.52
	var fill:=DirectionalLight3D.new()
	fill.rotation_degrees=Vector3(-26,120,0);fill.light_color=Color("#ecc6a8");fill.light_energy=.19;add_child(fill)
