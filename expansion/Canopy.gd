extends "res://prototypes/PrototypeCourse.gd"
## Study the tree from below, climb above its crown, and return to the
## observatory. This level's one brittle limb is not a new kind of rope.
const KNOT := Vector3(-60,26,-120)
const KNOT_SIZE := Vector3(8.8,2.5,5.6)
const PULL_TIME := 1.20
const LODGE := Vector3(-24,17,-316)
const TARGETS := [
	["FernGate",Vector3(-1,18,-25),Vector3(11,1.9,6)],
	["RopewayEave",Vector3(-12,26.5,-53),Vector3(11,2.0,6.5)],
	["RootBridge",Vector3(-30,18,-75),Vector3(9,2.2,7)],
	["EpiphytePerch",Vector3(-48,22,-94),Vector3(9,2.0,8)],
	["RingDeck",Vector3(-51,21,-121),Vector3(11,2.1,8)],
	["LowerBough",Vector3(-48,19,-150),Vector3(12,2.2,8.5)],
	["WaxPalm",Vector3(-35,27,-172),Vector3(9,2.1,7)],
	["SurveyNest",Vector3(-10,29,-188),Vector3(10,2.4,8)],
	["CrownGantry",Vector3(13,32,-205),Vector3(8.5,2.0,8)],
	["MossSaddle",Vector3(32,35,-226),Vector3(11,2.2,6.5)],
	["SundialFork",Vector3(39,32,-251),Vector3(10.5,2.1,7.8)],
	["GapLanding",Vector3(30,31,-275),Vector3(9,2.2,8)],
	["DomeWalk",Vector3(10,34,-296),Vector3(9,2.0,8)],
	["ScopeEave",Vector3(-9,32,-309),Vector3(10,2.1,8)]
]
var branch_pivot: Node3D
var branch_body: StaticBody3D
var branch_grip: Node3D
var branch_art: Node3D
var peel := 0.0
var snapped := false
var snap_count := 0
var fall_clock := 0.0
var knot_cue: Node
var strain_announced := false

func prototype_spec() -> Dictionary:
	var spine := PackedVector3Array()
	for rec: Array in TARGETS:
		spine.append((rec[1] as Vector3) - Vector3.UP*14.0)
	return {"key":"canopy","title":"Canopy Observatory","hint":"Climb to the dome. The orange-bound dead limb won't hold for long.",
		"spawn":Vector3(0,0.38,0),"goal":LODGE,"route_points":spine,"route_intro":true,"route_camera":true,
		"custom_ground":true,"floor_y":-28.0,"sky":Color("#bbdccc"),"accent":Color("#b49b64"),
		"gold":16500,"silver":21500,"reach_targets":TARGETS}

func configure_environment(env: Environment):
	sunlight_energy = 0.67
	super.configure_environment(env)
	env.ambient_light_color = Color("#d4e2d4")
	env.ambient_light_energy = 0.48

func build_room():
	super.build_room()
	branch_pivot = Node3D.new()
	branch_pivot.name = "BrittleWoodSocket"
	add_child(branch_pivot)
	branch_pivot.position = KNOT + Vector3(-5.4,0,0)
	branch_grip = box(Vector3(5.4,0,0),KNOT_SIZE,Color("#b36739"),"fixture",branch_pivot)
	branch_grip.name = "OrangeBoundLimb"
	preload("res://expansion/CanopyDesertScenery.gd").carve_wood(branch_grip,KNOT_SIZE,0)
	branch_body = branch_grip.get_child(0)
	branch_body.set_meta("pivot",branch_pivot)
	branch_art = Node3D.new()
	branch_art.name = "StrainedBark"
	branch_grip.add_child(branch_art)
	var bark:=preload("res://expansion/CanopyDesertScenery.gd").new()
	for x: float in [-1.65,-0.90,2.25]:
		bark.lashing(bark,Vector3(x,0,0),1.40,2.64,.21,Color("#f4a73d"))
	bark.lashing(bark,Vector3(-3.35,0,0),1.29,2.03,.11,Color("#513d32"))
	bark.finish(branch_art,"OrangeDeadwoodBindings")
	knot_cue = preload("res://prototypes/SignatureCue.gd").install(self,&"branch")

func advance_swivels(dt: float):
	if is_instance_valid(branch_pivot) and mode == "play" and not waiting_for_first_shot and not roll_secured:
		if snapped:
			fall_clock = minf(2.0,fall_clock+dt)
			# Visual debris; never a new moving collider after it parts.
			branch_pivot.position = KNOT + Vector3(-5.4+fall_clock*1.3,-4.4*fall_clock-12.0*fall_clock*fall_clock,fall_clock*1.9)
			branch_pivot.rotation.z = -0.28-1.8*fall_clock
			branch_pivot.rotation.x = fall_clock*1.10
			if fall_clock >= 1.72: branch_pivot.hide()
		else:
			var loaded := attached and moving_anchor == branch_pivot and shot_time >= flight
			peel = clampf(peel + (dt/PULL_TIME if loaded else -dt*1.6),0.0,1.0)
			if loaded and peel >= 0.20 and not strain_announced:
				strain_announced = true
				aim_message = "WOOD CREAKING  ·  LOWER BOUGH AHEAD"
				aim_message_time = 0.8
			if not loaded and peel <= 0.01: strain_announced = false
			branch_pivot.rotation.z = -0.27*smoothstep(0.02,1.0,peel)
			if loaded and peel >= 0.999:
				release()
				gesture_pointer = -2
				moving_anchor = null
				branch_body.collision_layer = 0
				snapped = true
				snap_count += 1
				aim_message = "SNAP!  ·  CATCH THE LOWER BOUGH"
				aim_message_time = 1.0
				knot_cue.fire()
	super.advance_swivels(dt)

func reset():
	super.reset()
	peel=0.0; snapped=false; snap_count=0; fall_clock=0.0; strain_announced=false
	if is_instance_valid(branch_pivot):
		branch_pivot.position = KNOT + Vector3(-5.4,0,0)
		branch_pivot.rotation = Vector3.ZERO
		branch_pivot.show()
		branch_body.collision_layer = 1

func crossed_free_swing_goal(a: Vector3,b: Vector3) -> bool:
	if roll_secured or a.is_equal_approx(b): return false
	var c := Geometry3D.get_closest_point_to_segment(LODGE,a,b)
	return c.y >= LODGE.y-3.8 and c.distance_squared_to(LODGE) <= 53.0
