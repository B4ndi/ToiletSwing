extends "res://prototypes/PrototypeCourse.gd"
## Three banks of an old wash. The gap's sideways dust jet adds force
## only across a marked, one-way mouth, and only to a released rider.
const STOP := Vector3(38,3,-400)
const TARGETS := [
	["MotelSign",Vector3(1,19,-26),Vector3(12,2.1,6)],
	["TelegraphCrossbar",Vector3(12,23.5,-54),Vector3(12,1.9,7)],
	["RedButteLip",Vector3(31,22,-75),Vector3(10,2.3,9)],
	["CattleArch",Vector3(55,25,-91),Vector3(11.5,2,8)],
	["EastTrestle",Vector3(72,24,-112),Vector3(10,2.3,8)],
	["BridgeKeeper",Vector3(75,21,-142),Vector3(10,2,8)],
	["RimBolt",Vector3(63,18,-170),Vector3(11,2,7.5)],
	["WellDerrick",Vector3(41,20,-189),Vector3(10,2.1,8)],
	["WindbreakMast",Vector3(16,23,-205),Vector3(11,2.2,7)],
	["OldFlume",Vector3(-7,21,-222),Vector3(10,2.2,6)],
	["WestAbutment",Vector3(-25,19,-244),Vector3(12,2.5,8.5)],
	["SiltTerrace",Vector3(-42,17,-271),Vector3(11.5,2.1,8)],
	["WaterTankEave",Vector3(-45,24,-301),Vector3(11,2.0,8)],
	["PumpJack",Vector3(-36,27,-327),Vector3(11,2.2,8)],
	["BrokenAqueduct",Vector3(-17,24,-350),Vector3(10,2.2,7)],
	["FuelCanopy",Vector3(5,19,-369),Vector3(11,2.4,8)],
	["LastChanceSign",Vector3(25,18,-386),Vector3(12,2.1,8)]
]
const WIND_MOUTH := Vector3(10,7,-208)
const WIND_HEADING := Vector3(-0.84,0,-0.54259)
const WIND_SPAN := 12.8
const WIND_DEPTH := 49.0
const WIND_HEIGHT := 28.0
var wind_entered := false
var wind_active := false
var wind_seconds := 0.0
var gust_force_integral := Vector3.ZERO
var wind_entry := Vector3.ZERO
var dust_cue: Node

func prototype_spec() -> Dictionary:
	var spine := PackedVector3Array()
	for rec: Array in TARGETS:
		spine.append((rec[1] as Vector3) - Vector3.UP*14.0)
	return {"key":"desert","title":"Desert Rest Stop","hint":"Follow the wash. Let go between the windsocks to surf the dust jet.",
		"spawn":Vector3(0,0.38,0),"goal":STOP,"route_points":spine,"route_intro":true,"route_camera":true,
		"custom_ground":true,"floor_y":-33.0,"sky":Color("#e1cab1"),"accent":Color("#b57852"),
		"gold":20000,"silver":26700,"reach_targets":TARGETS}

func configure_environment(env: Environment):
	sunlight_energy = 0.62
	super.configure_environment(env)
	env.ambient_light_color = Color("#d3c7b6")
	env.ambient_light_energy = 0.43

func build_room():
	super.build_room()
	dust_cue = preload("res://prototypes/SignatureCue.gd").install(self,&"ski")

func crosses_wind(a: Vector3,b: Vector3) -> bool:
	var before := (a-WIND_MOUTH).dot(WIND_HEADING)
	var after := (b-WIND_MOUTH).dot(WIND_HEADING)
	if before >= 0.0 or after < 0.0 or after-before < 0.0001: return false
	var off := a.lerp(b, -before/(after-before))-WIND_MOUTH
	return absf(off.dot(Vector3.UP.cross(WIND_HEADING))) < WIND_SPAN*0.5 and absf(off.y) < WIND_HEIGHT*0.5

func prepare_course_velocity(dt: float):
	super.prepare_course_velocity(dt)
	if not is_instance_valid(player) or mode != "play" or roll_secured or attached or grinding or dry_landing or waiting_for_first_shot or dt<=0.0:
		wind_active=false
		return
	var p := player.position
	if not wind_entered:
		if not crosses_wind(p,p+player.velocity*dt) or player.velocity.dot(WIND_HEADING) < 7.0: return
		wind_entry = p
		wind_entered = true
		wind_active = true
		aim_message = "TAILWIND!  ·  GRAB THE FAR RIM"
		aim_message_time = 1.2
		dust_cue.fire()
	if not wind_active: return
	var offset := p-WIND_MOUTH
	var distance_along := offset.dot(WIND_HEADING)
	if distance_along > WIND_DEPTH or absf(offset.y) > WIND_HEIGHT*0.65 or absf(offset.dot(Vector3.UP.cross(WIND_HEADING))) > 10.5 or wind_seconds >= 1.8:
		wind_active=false
		return
	# A horizontal river of air: it turns momentum into the lee wall. Lift
	# only partly offsets gravity; no teleport, socket, or forced attachment.
	var across := Vector3.UP.cross(WIND_HEADING)
	var acceleration := WIND_HEADING*17.0 - across*clampf(player.velocity.dot(across)*1.5,-11.0,11.0) + Vector3.UP*11.8
	player.velocity += acceleration*dt
	gust_force_integral += acceleration*dt
	wind_seconds += dt

func reset():
	super.reset()
	wind_entered=false; wind_active=false; wind_seconds=0.0; gust_force_integral=Vector3.ZERO; wind_entry=Vector3.ZERO

func crossed_free_swing_goal(a: Vector3,b: Vector3) -> bool:
	if roll_secured or a.is_equal_approx(b): return false
	var c := Geometry3D.get_closest_point_to_segment(STOP,a,b)
	return c.y >= STOP.y-3.8 and c.distance_squared_to(STOP) <= 53.0
