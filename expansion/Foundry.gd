extends "res://prototypes/PrototypeCourse.gd"
## A climbing cast-house approach, two crossings of the pour hall, and an
## S-turn through the high cooling works. The moving ladle uses stock pivots.
const ENTRY := [
	["ShiftBell", Vector3(0,19,-26), Vector3(12,1.6,8)],
	["PumpFrame", Vector3(6,23,-54), Vector3(12,1.5,8)],
	["ChargeHopper", Vector3(21,28,-78), Vector3(13,1.6,8)],
	["HoistBay", Vector3(42,33,-99), Vector3(13,1.6,8)],
	["FurnaceDoor", Vector3(62,37,-120), Vector3(13,1.6,9)],
	["PourBell", Vector3(72,40,-147), Vector3(13,1.6,8)]
]
const CATWALK := [
	["UpperGantry", Vector3(75,44,-175), Vector3(13,1.6,8)],
	["TransferMezzanine", Vector3(61,45,-199), Vector3(13,1.6,9)],
	["WestSpillway", Vector3(37,42,-217), Vector3(13,1.6,8)]
]
const TOWERS := [
	["QuenchHeader", Vector3(12,41,-237), Vector3(14,1.6,9)],
	["WashDrum", Vector3(-9,42,-261), Vector3(13,1.6,9)],
	["NorthFlue", Vector3(-22,46,-287), Vector3(12,1.6,8)],
	["SteamTower", Vector3(-23,50,-317), Vector3(13,1.6,9)],
	["ReturnValve", Vector3(-11,54,-343), Vector3(13,1.6,8)],
	["IngotLift", Vector3(10,54,-366), Vector3(13,1.6,9)],
	["DieShop", Vector3(34,51,-384), Vector3(13,1.6,8)],
	["StampPress", Vector3(55,46,-406), Vector3(14,1.6,9)]
]
const CASTING := Vector3(70,28,-432)
const LADLE_MID := Vector3(54,40,-184)
const LADLE_AXIS := Vector3(-.52,0,-.854)
const LADLE_TRAVEL := 16.5
const LADLE_RATE := .72
const START_PHASE := 2.30
const LUG_SIZE := Vector3(10.0,1.6,7.5)
var crane_time := 0.0
var ladle_carrier: Node3D
var tipped_bowl: Node3D
var ladle_grabs := 0
var course_cue: Node

func prototype_spec() -> Dictionary:
	var spine: Array[Vector3] = []
	for s: Array in ENTRY+CATWALK+TOWERS: spine.append(s[1] - Vector3.UP*10.5)
	spine.append(CASTING)
	return {"key":"foundry","title":"Foundry Run","hint":"Climb to the pour hall. Take the outside catwalks or catch the brass ladle as it crosses the molten channel.",
		"spawn":Vector3(0,.38,0),"goal":CASTING,"floor_y":-19.0,"custom_ground":true,
		"route_points":spine,"route_camera":true,"route_intro":true,
		"reach_targets":ENTRY+CATWALK+TOWERS,"floor_color":Color("#584b50"),"accent":Color("#71b8b1"),
		"sky":Color("#b59d93"),"gold":24500,"silver":32500}

func configure_environment(env: Environment):
	# Outdoor stage lighting: one low sun + soft warm fill, not the full
	# indoor lighting rig that clips the lawn/iron to solid white on GLES.
	env.background_mode=Environment.BG_COLOR
	env.background_color=prototype.sky
	env.ambient_light_color=Color("#c8b8c0")
	env.ambient_light_energy=.48
	env.tonemap_mode=Environment.TONE_MAPPER_LINEAR
	sunlight_energy=.48
	var fill:=DirectionalLight3D.new()
	fill.rotation_degrees=Vector3(-35,-38,0)
	fill.light_color=Color("#ffe2c3")
	fill.light_energy=.22
	add_child(fill)

func build_room():
	super.build_room()
	course_cue = preload("res://prototypes/SignatureCue.gd").install(self,&"bell")
	ladle_carrier = Node3D.new()
	ladle_carrier.name = "CastingCraneCarriage"
	add_child(ladle_carrier)
	var lug := box(Vector3.ZERO,LUG_SIZE,Color("#f1bb52"),"fixture",ladle_carrier)
	lug.name="LadleBail"; lug.set_meta("solid_fixture",true)
	# The footprint belongs to the lower bail and bowl, not a flat catwalk.
	lug.mesh = null
	var body := lug.get_child(0) as StaticBody3D
	body.collision_layer=PLUNGE_SURFACE_LAYER
	body.collision_mask=0
	body.set_meta("pivot",ladle_carrier)
	tipped_bowl = Node3D.new()
	tipped_bowl.name = "TippingCrucible"
	ladle_carrier.add_child(tipped_bowl)
	tipped_bowl.position = Vector3(0,1.35,0)
	preload("res://expansion/FoundryGreenScenery.gd").foundry(self)
	move_ladle()

func move_ladle() -> void:
	if not is_instance_valid(ladle_carrier): return
	var phase := START_PHASE+crane_time*LADLE_RATE
	var slide := sin(phase)
	ladle_carrier.position=LADLE_MID + LADLE_AXIS*LADLE_TRAVEL*slide
	# A slow visible tip at the far mould, separate from the stable grapple.
	tipped_bowl.rotation.z = -.52*smoothstep(.72,.99,slide)

func advance_swivels(dt: float):
	if mode=="play" and not waiting_for_first_shot:
		crane_time=fmod(crane_time+dt,TAU/LADLE_RATE)
		move_ladle()
	super.advance_swivels(dt)

func grip(point: Vector2,id: int):
	var before := attached
	super.grip(point,id)
	if not before and attached and is_instance_valid(ladle_carrier) and moving_anchor==ladle_carrier:
		ladle_grabs += 1
		aim_message="LADLE CROSSING"
		aim_message_time=.72
		course_cue.fire()

func reset():
	super.reset()
	crane_time=0.0; ladle_grabs=0
	move_ladle()

func crossed_free_swing_goal(from: Vector3, to: Vector3) -> bool:
	return not roll_secured and not from.is_equal_approx(to) and Geometry3D.get_closest_point_to_segment(goal,from,to).distance_to(goal)<=7.65
