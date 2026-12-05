extends "res://prototypes/PrototypeCourse.gd"
## The safe terrace goes around the *outside* of the mill. The short line
## crosses its working sails. There is no auto-lock, speed bonus or scripted ride.
const ENTRY := [
	["TeeAwning", Vector3(0,18,-25), Vector3(12,1.25,7)],
	["Scoreboard", Vector3(-8,23,-51), Vector3(12,1.4,7)],
	["PondPergola", Vector3(-25,17.5,-75), Vector3(12,1.2,8)],
	["CloverPavilion", Vector3(-38,18,-100), Vector3(12,1.25,8)],
	["YardageClock", Vector3(-36,19,-126), Vector3(12,1.4,8)],
	["ForkPennant", Vector3(-22,18.5,-151), Vector3(13,1.3,8)]
]
const PATIO := [
	["LemonadeParasol", Vector3(-27,19,-177), Vector3(12,1,8)],
	["TerraceLantern", Vector3(-16,20,-201), Vector3(13,1.2,8)],
	["VerandaAwning", Vector3(9,20,-216), Vector3(13,1.2,8)]
]
const MILL := [
	["MillLintel", Vector3(-1,17.0,-174), Vector3(12,1.2,6)],
	["BellBridge", Vector3(18,18.5,-199), Vector3(13,1.2,7)]
]
const HOME := [
	["KoiBridge", Vector3(32,18.5,-231), Vector3(14,1.2,8)],
	["CroquetArch", Vector3(44,19,-257), Vector3(13,1.4,8)],
	["WillowLamp", Vector3(39,18,-282), Vector3(13,1.4,8)],
]
const CUP := Vector3(30,3.2,-301)
const AXLE := Vector3(10,7,-184)
const SAIL_LENGTH := 13.0
const BLADE_RATE := 0.68
const PHASE := 0.25
const BLADE_LAYER := 64
var sails: Node3D
var green_lamp: MeshInstance3D
var mill_time := 0.0
var mill_passes := 0
var patio_passes := 0
var mill_strikes := 0
var split_resolved := false
var course_cue: Node

func prototype_spec() -> Dictionary:
	var spine: Array[Vector3] = []
	for s: Array in ENTRY: spine.append(s[1] - Vector3.UP*12.0)
	spine.append(Vector3(-11,5,-177))
	spine.append(Vector3(5,6,-202))
	for s: Array in HOME: spine.append(s[1] - Vector3.UP*12.0)
	spine.append(CUP)
	return {"key":"minigolf","title":"Mini-Golf After Hours","hint":"Cut through the turning windmill or swing past the lemonade terrace. Both lead to the ninth cup.",
		"spawn":Vector3(0,.38,0),"goal":CUP,"floor_y":-15.0,"custom_ground":true,
		"route_points":spine,"route_camera":true,"route_intro":true,
		"reach_targets":ENTRY+PATIO+MILL+HOME,"floor_color":Color("#63864f"),"accent":Color("#67cbb0"),
		"sky":Color("#e3b9ad"),"gold":16000,"silver":21500}

func configure_environment(env: Environment):
	# Outdoor stage lighting: one low sun + soft warm fill, not the full
	# indoor lighting rig that clips the lawn/iron to solid white on GLES.
	env.background_mode=Environment.BG_COLOR
	env.background_color=prototype.sky
	env.ambient_light_color=Color("#d8c9d7")
	env.ambient_light_energy=.52
	env.tonemap_mode=Environment.TONE_MAPPER_LINEAR
	sunlight_energy=.42
	var fill:=DirectionalLight3D.new()
	fill.rotation_degrees=Vector3(-35,-38,0)
	fill.light_color=Color("#ffdfbb")
	fill.light_energy=.21
	add_child(fill)

func build_room():
	super.build_room()
	player.collision_mask |= BLADE_LAYER
	course_cue = preload("res://prototypes/SignatureCue.gd").install(self,&"bell")
	sails = Node3D.new()
	sails.name = "WorkingWindmill"
	add_child(sails)
	sails.position = AXLE
	for i in 3:
		var arm := Node3D.new()
		sails.add_child(arm)
		arm.rotation.z = i*TAU/3.0
		# Broad paddle is the actual collider. The little fabric battens are art.
		var blade := box(Vector3(0,SAIL_LENGTH*.5,0),Vector3(1.85,SAIL_LENGTH,.64),Color("#fff0be"),"break_floor",arm)
		blade.name = "StripedSail%d" % i
		var body := blade.get_child(0) as StaticBody3D
		body.collision_layer = BLADE_LAYER
		body.collision_mask = 0
		body.add_to_group("mill_sail")
		for j in 5:
			var band := box(Vector3(0,3.0+j*2.0,.34),Vector3(1.86,.65,.06),Color("#d66457"),"",arm)
			band.set_meta("solid_fixture",true)
	sails.rotation.z = PHASE
	preload("res://expansion/FoundryGreenScenery.gd").golf(self)

func advance_swivels(dt: float):
	if mode == "play" and is_instance_valid(sails):
		mill_time = fmod(mill_time+dt,TAU/BLADE_RATE)
		sails.rotation.z = PHASE+mill_time*BLADE_RATE
	super.advance_swivels(dt)

func finish_course_move(impact: KinematicCollision3D):
	super.finish_course_move(impact)
	if mode!="play" or split_resolved: return
	if impact and impact.get_collider().is_in_group("mill_sail"):
		mill_strikes += 1
		return
	# Count only an actually crossed plane, not just a shot on the mill.
	if player.position.z > AXLE.z-.8: return
	split_resolved = true
	if Vector2(player.position.x-AXLE.x,player.position.y-AXLE.y).length() <= SAIL_LENGTH+.4:
		mill_passes += 1
		aim_message = "THROUGH THE SAILS!"
		aim_message_time = .8
		course_cue.fire()
	else:
		patio_passes += 1

func reset():
	super.reset()
	mill_time=0.0; mill_passes=0; patio_passes=0; mill_strikes=0; split_resolved=false
	if is_instance_valid(sails): sails.rotation.z=PHASE

func crossed_free_swing_goal(from: Vector3, to: Vector3) -> bool:
	return not roll_secured and not from.is_equal_approx(to) and Geometry3D.get_closest_point_to_segment(goal,from,to).distance_to(goal)<=7.6
