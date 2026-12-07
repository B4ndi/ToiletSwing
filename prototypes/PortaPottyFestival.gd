extends "res://prototypes/PrototypeCourse.gd"
## A long stage-to-stage sweep. The rider goes *around* two headlands of
## backstage terrain, not through a center corridor between decorative props.
## The midway has three rhythms: the teal trusses, an inside coast, or a
## real gold gondola swinging out and back to Scaffold Fly.

const TARGETS := [
	["EntryTruss", Vector3(0, 19, -26), Vector3(10, 1.5, 7)],
	["BoxOfficeBoom", Vector3(10, 20, -54), Vector3(10, 1.5, 8)],
	["BeerGardenSigns", Vector3(26, 20, -78), Vector3(12, 1.5, 8)],
	["EastSpeakerRig", Vector3(46, 21, -100), Vector3(12, 1.5, 8)],
	["SunsetTruss", Vector3(63, 22, -122), Vector3(11, 1.5, 8)],
	["CrowdBowlRig", Vector3(66, 23, -148), Vector3(12, 1.5, 8)],
	["ScaffoldFly", Vector3(55, 23, -171), Vector3(11, 1.5, 8)],
	["MainMixBridge", Vector3(34, 21, -190), Vector3(11, 1.5, 8)],
	["WestBannerTruss", Vector3(10, 20, -204), Vector3(12, 1.5, 8)],
	["SoundCheckRig", Vector3(-16, 20, -218), Vector3(12, 1.5, 8)],
	["BackstageWing", Vector3(-37, 21, -239), Vector3(12, 1.5, 8)],
	["WestStageRig", Vector3(-47, 22, -264), Vector3(12, 1.5, 8)],
	["WarmUpBridge", Vector3(-45, 23, -291), Vector3(12, 1.5, 8)],
	["ArtistEntry", Vector3(-29, 22, -315), Vector3(11, 1.5, 8)],
	["ParadeFly", Vector3(-8, 22, -333), Vector3(12, 1.5, 8)],
	["EastGeneratorRig", Vector3(17, 22, -347), Vector3(12, 1.5, 8)],
	["FinalStageTruss", Vector3(38, 23, -368), Vector3(12, 1.5, 8)],
]
const FINISH := Vector3(51, 3.7, -391)
const SHOW_START := Vector3(0, 0.38, 0)
const GATES := [
	[Vector3(17, 1.5, -110), Vector3(60, 37, 2.4)],
	[Vector3(-8, 1.5, -250), Vector3(58, 37, 2.4)],
	[Vector3(-19, 1.5, -350), Vector3(54, 37, 2.4)],
]

# Only the real gold roofs take the plunger; spokes, signs and the ride body
# remain decorative. The optional line uses identical moving-attachment
# physics to the game's stock swivels, with upright gondolas on the rim.
const WHEEL_HUB := Vector3(77.0, 12.5, -137.0)
const WHEEL_RADIUS := 18.0
const WHEEL_RATE := 0.66
const WHEEL_PHASE := 0.25
const WHEEL_CARS := 6
const CAR_SIZE := Vector3(7.6, 1.35, 5.0)
const WHEEL_AXIS := Vector3(0.0, 0.0, -1.0)
var wheel_cue: Node
var wheel_rotor: Node3D
var wheel_carriers: Array[Node3D] = []
var wheel_time := 0.0

func build_room():
	wheel_cue = preload("res://prototypes/SignatureCue.gd").install(self, &"wheel")
	var base := Node3D.new()
	base.name = "SunwheelMechanism"
	add_child(base)
	base.position = WHEEL_HUB
	# The art's XY plane is the rim; local positive X is down the midway.
	base.rotation.y = PI / 2.0
	wheel_rotor = Node3D.new()
	wheel_rotor.name = "Rotor"
	base.add_child(wheel_rotor)
	for i in WHEEL_CARS:
		var mount := Node3D.new()
		mount.name = "SunwheelCarrier%d" % i
		add_child(mount)
		wheel_carriers.append(mount)
		var deck := box(Vector3.ZERO, CAR_SIZE, Color("#e9a44c"), "fixture", mount)
		deck.name = "SunwheelRoof%d" % i
		deck.set_meta("solid_fixture", true)
		var body := deck.get_child(0) as StaticBody3D
		body.collision_layer = PLUNGE_SURFACE_LAYER | preload("res://prototypes/festival_art.gd").VENUE_LAYER
		body.collision_mask = 0
		body.set_meta("pivot", mount)
	update_sunwheel()
	super.build_room()

func update_sunwheel() -> void:
	if not is_instance_valid(wheel_rotor): return
	var phase := wheel_time * WHEEL_RATE + WHEEL_PHASE
	wheel_rotor.rotation.z = -phase
	for i in wheel_carriers.size():
		var theta := phase + TAU * i / WHEEL_CARS
		wheel_carriers[i].position = WHEEL_HUB + WHEEL_RADIUS * (WHEEL_AXIS * sin(theta) + Vector3.UP * cos(theta))

func advance_swivels(dt: float):
	if mode == "play" and not waiting_for_first_shot:
		wheel_time = fmod(wheel_time + dt, TAU / WHEEL_RATE)
		update_sunwheel()
	super.advance_swivels(dt)

func grip(point: Vector2, id: int):
	var was_attached := attached
	super.grip(point, id)
	if not was_attached and attached and moving_anchor and wheel_carriers.has(moving_anchor):
		wheel_cue.fire()

func reset():
	super.reset()
	wheel_time = 0.0
	update_sunwheel()

func prototype_spec() -> Dictionary:
	var line: Array[Vector3] = [SHOW_START]
	for target in TARGETS:
		line.append(Vector3(target[1].x, 0, target[1].z))
	line.append(FINISH)
	return {
		"key": "festival", "title": "Porta-Potty Festival",
		"hint": "Follow the teal trusses or catch a gold Ferris gondola. Ride the rim, then release toward the next teal rig.",
		"spawn": SHOW_START, "goal": FINISH,
		"floor_y": -17.0, "custom_ground": true,
		"sunwheel_hub": WHEEL_HUB, "sunwheel_radius": WHEEL_RADIUS, "sunwheel_cars": WHEEL_CARS,
		"reach_targets": TARGETS, "fixtures": GATES,
		"gate_openings": [1.0, -1.0, 1.0],
		"route_points": line, "route_camera": true, "route_intro": true,
		"accent": Color("#64c9b1"), "floor_color": Color("#647956"), "sky": Color("#a9cccf"),
		"gold": 20800, "silver": 26500,
	}

# Put capture at the stage rather than allowing a fly-under to grab the roll.
func crossed_free_swing_goal(from: Vector3, to: Vector3) -> bool:
	if roll_secured or from.is_equal_approx(to): return false
	var closest := Geometry3D.get_closest_point_to_segment(goal, from, to)
	return closest.y >= goal.y - 3.87 and closest.distance_squared_to(goal) <= 7.25 * 7.25
