extends "res://prototypes/PrototypeCourse.gd"
## The bob is an ordinary swing surface on a moving pivot. Shared grip,
## rope forces, steering, and release all remain the regular Bathroom rules.

const BEARING := Vector3(0, 40, -80)
const ARM := 18.0
const SWING_ANGLE := 0.39
const PERIOD := 3.4
const BOB_NAME := "ClockPendulum"
const BOB_SIZE := Vector3(8.0, 2.4, 8.0)
const GOLD_FACE := Color("#e6b46d")
const BRONZE := Color("#77513c")

const TARGETS := [
	["ClockEntryTruss", Vector3(0, 19, -27), Vector3(10, 1.5, 7)],
	["ClockGallery", Vector3(13, 20, -52), Vector3(9, 1.5, 8)],
	["ClockBailout", Vector3(-11, 18, -79), Vector3(11, 1.5, 9)],
	["BellExit", Vector3(3, 22, -108), Vector3(12, 1.5, 8)],
]

var clock_pivot: Node3D
var bob: MeshInstance3D
var pendulum_elapsed := 0.0

func prototype_spec() -> Dictionary:
	return {
		"key": "clock",
		"title": "Clocktower",
		"hint": "Time the moving brass weight, or take the fixed ledge on the left.",
		"spawn": Vector3(0, 0.38, 0),
		"goal": Vector3(7, 6.0, -139),
		"floor_y": -17.0,
		"floor_color": Color("#64515b"),
		"sky": Color("#bf8e88"),
		"accent": Color("#e7a75b"),
		"gold": 6800,
		"silver": 10000,
		"pendulum_pivot": BEARING,
		"reach_targets": TARGETS,
	}

func build_room():
	# Build fixed geometry before the mass, keeping its draw and aim identity
	# distinct from the stationary clock-gallery catches.
	super.build_room()
	clock_pivot = Node3D.new()
	clock_pivot.name = "ClockBearingPivot"
	add_child(clock_pivot)
	clock_pivot.position = BEARING
	bob = box(Vector3(0, -ARM, 0), BOB_SIZE, GOLD_FACE, "fixture", clock_pivot) as MeshInstance3D
	bob.name = BOB_NAME
	bob.get_child(0).set_meta("pivot", clock_pivot)
	for x: float in [-1.25, 1.25]:
		box(Vector3(x, -(ARM / 2.0), 0), Vector3(0.38, ARM, 0.52), BRONZE, "", clock_pivot).set_meta("solid_fixture", true)
	for z: float in [-3.9, 3.9]:
		box(Vector3(0, -ARM-1.0, z), Vector3(7.8, 0.22, 0.18), Color("#ffdf91"), "", clock_pivot).set_meta("solid_fixture", true)

func advance_swivels(dt: float):
	if is_instance_valid(clock_pivot) and mode == "play" and not waiting_for_first_shot:
		pendulum_elapsed += dt
		clock_pivot.rotation.z = sin(pendulum_elapsed * TAU / PERIOD) * SWING_ANGLE
	super.advance_swivels(dt)

func reset():
	super.reset()
	pendulum_elapsed = 0.0
	if is_instance_valid(clock_pivot): clock_pivot.rotation.z = 0.0

func crossed_free_swing_goal(from: Vector3, to: Vector3) -> bool:
	if roll_secured or from.is_equal_approx(to): return false
	var closest := Geometry3D.get_closest_point_to_segment(goal, from, to)
	return closest.y >= goal.y - 3.87 and closest.distance_squared_to(goal) <= 7.5 * 7.5
