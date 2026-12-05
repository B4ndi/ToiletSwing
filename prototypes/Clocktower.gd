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
# The playable line wraps almost three sides of this drum. The brass face
# isn't painted on a rectangular room: the masonry physically fills the chord.
const DRUM := Vector3(49.0, 1.0, -193.0)
const DRUM_RADIUS := 29.0
const DRUM_HEIGHT := 78.0
const ROLL := Vector3(-16.0, 9.0, -210.0)
const CLOCK_ROUTE := [
	Vector3(0, 0.38, 0), Vector3(1, 4, -26), Vector3(5, 7, -52),
	Vector3(0, 8, -81), Vector3(4, 9, -107), Vector3(20, 11, -130),
	Vector3(43, 13, -145), Vector3(67, 15, -154), Vector3(88, 17, -168),
	Vector3(97, 18, -190), Vector3(90, 18, -214), Vector3(71, 17, -230),
	Vector3(46, 16, -236), Vector3(21, 15, -232), Vector3(2, 14, -221), ROLL,
]

# Optional north-face belfry. You must deliberately hit the clapper and
# load the line to release the shutter. Passing underneath cannot unlock it.
signal bell_struck
const BELL_PULL := Vector3(74.0, 23.0, -221.0)
const BELL_PULL_SIZE := Vector3(7.4, 2.3, 6.0)
const BELL_HATCH := Vector3(42.0, 29.0, -225.0)
const BELL_HATCH_SIZE := Vector3(10.0, 2.1, 6.5)
const SHUTTER_LIFT := 11.0
const TARGETS := [
	["ClockEntryTruss", Vector3(0, 19, -27), Vector3(10, 1.5, 7)],
	["ClockGallery", Vector3(13, 20, -52), Vector3(9, 1.5, 8)],
	["ClockBailout", Vector3(-11, 18, -79), Vector3(11, 1.5, 9)],
	["BellExit", Vector3(4, 22, -107), Vector3(12, 1.5, 8)],
	["MinuteRail", Vector3(20, 24, -130), Vector3(11, 1.8, 8)],
	["ClockBalcony", Vector3(43, 26, -145), Vector3(10, 1.6, 9)],
	["DialRim", Vector3(67, 28, -154), Vector3(10, 1.7, 9)],
	["EastBellLip", Vector3(88, 26, -168), Vector3(13, 2.2, 11)],
	["MeridianHook", Vector3(97, 27, -190), Vector3(12, 2.0, 11)],
	["HourGallery", Vector3(90, 32, -214), Vector3(10, 1.8, 9)],
	["NorthRafter", Vector3(71, 31, -230), Vector3(10, 1.6, 9)],
	["BellYoke", Vector3(46, 30, -236), Vector3(9, 1.7, 10)],
	["LastChime", Vector3(21, 28, -232), Vector3(9, 1.7, 10)],
	["BelfryBalcony", Vector3(2, 26, -221), Vector3(9, 1.7, 10)],
]

var clock_pivot: Node3D
var bob: MeshInstance3D
var pendulum_elapsed := 0.0
var bell_struck_this_run := false
var bell_open := 0.0
var bell_load := 0.0
var bell_cue: Node
var bell_pivot: Node3D
var bell_pull: MeshInstance3D
var bell_hatch: MeshInstance3D
var bell_hatch_body: StaticBody3D
var bell_shutter: Node3D
var bell_shutter_rest := Vector3.ZERO

func prototype_spec() -> Dictionary:
	return {
		"key": "clock",
		"title": "Clocktower",
		"hint": "Ride the pendulum. Tug the red bell pull for the belfry cut.",
		"spawn": Vector3(0, 0.38, 0),
		"goal": ROLL,
		"route_points": CLOCK_ROUTE,
		"route_camera": true,
		"route_intro": true,
		"open_void": true,
		"bell_pull": BELL_PULL, "bell_pull_size": BELL_PULL_SIZE,
		"bell_hatch": BELL_HATCH, "bell_hatch_size": BELL_HATCH_SIZE,
		"clock_drum": DRUM,
		"clock_drum_radius": DRUM_RADIUS,
		"clock_drum_height": DRUM_HEIGHT,
		"floor_y": -17.0,
		"floor_color": Color("#64515b"),
		"sky": Color("#bf8e88"),
		"accent": Color("#e7a75b"),
		"gold": 16200,
		"silver": 22500,
		"pendulum_pivot": BEARING,
		"reach_targets": TARGETS,
	}

func build_room():
	# Build fixed geometry before the mass, keeping its draw and aim identity
	# distinct from the stationary clock-gallery catches.
	super.build_room()
	var fixed_ledge := get_node("ClockBailout") as MeshInstance3D
	fixed_ledge.material_override = material(Color("#63948e"))
	var masonry := CylinderMesh.new()
	masonry.radial_segments = 24
	masonry.rings = 1
	masonry.top_radius = DRUM_RADIUS
	masonry.bottom_radius = DRUM_RADIUS
	masonry.height = DRUM_HEIGHT
	var shell := part(self, DRUM, masonry, Color("#885f55"))
	shell.name = "SolidClockDrum"
	shell.set_meta("solid_fixture", true)
	shell.create_trimesh_collision()
	shell.get_child(0).add_to_group("fixture")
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

	_build_chime_cut()

func _build_chime_cut() -> void:
	bell_pivot = Node3D.new()
	bell_pivot.name = "ChimePullMount"
	add_child(bell_pivot)
	bell_pivot.position = BELL_PULL
	bell_pull = box(Vector3.ZERO, BELL_PULL_SIZE, Color("#c8643e"), "fixture", bell_pivot)
	bell_pull.name = "BellPullGrip"
	var pull_body := bell_pull.get_child(0) as StaticBody3D
	pull_body.set_meta("pivot", bell_pivot)
	bell_hatch = box(BELL_HATCH, BELL_HATCH_SIZE, Color("#73d8c3"), "fixture")
	bell_hatch.name = "ChimeHatchGrip"
	bell_hatch_body = bell_hatch.get_child(0) as StaticBody3D
	bell_hatch_body.collision_layer = 0
	bell_hatch.hide()
	# Shutters travel out of the opening, never across the outside/safe line.
	bell_shutter_rest = BELL_HATCH + Vector3(3.3, 0.0, -0.2)
	bell_shutter = box(bell_shutter_rest, Vector3(1.5, 7.2, 9.4), Color("#497579"))
	bell_shutter.name = "ChimeShutter"
	bell_shutter.set_meta("solid_fixture", true)
	for y: float in [-2.4, -0.8, 0.8, 2.4]:
		box(Vector3(0.79, y, 0), Vector3(0.10, 0.22, 9.35), Color("#9a8b63"), "", bell_shutter).set_meta("solid_fixture", true)
	bell_cue = preload("res://prototypes/SignatureCue.gd").install(self, &"bell")

func _advance_chime(dt: float) -> void:
	if mode != "play" or roll_secured: return
	if not bell_struck_this_run:
		# A deliberate reel also works on a slack approach; momentum determines
		# line tension, not whether the player actually pulled the clapper.
		var loaded := attached and moving_anchor == bell_pivot and shot_time >= flight and (tension > 2.0 or reel > 0.30)
		if loaded:
			bell_load = minf(1.0, bell_load + dt * 7.0)
		elif not attached or moving_anchor != bell_pivot:
			bell_load = 0.0
		if bell_load >= 1.0:
			bell_struck_this_run = true
			bell_cue.fire()
			bell_struck.emit()
	else:
		bell_open = move_toward(bell_open, 1.0, dt * 1.1)
		bell_shutter.position = bell_shutter_rest + Vector3.UP * SHUTTER_LIFT * smoothstep(0.0, 1.0, bell_open)
		if bell_open >= 0.62 and not bell_hatch.visible:
			bell_hatch.show()
			bell_hatch_body.collision_layer = 1

func build_finish():
	build_roll()
	roll.scale = Vector3.ONE * 3.0
	# Approach runs back toward town. Set the masonry balcony just beyond
	# the mouth instead of placing a 12m square lip in the flight path.
	var entry := Vector3(ROLL.x - 2.0, 0.0, ROLL.z + 221.0).normalized()
	var ledge := box(ROLL + entry * 2.8 - Vector3.UP * 4.8, Vector3(12.0, 1.2, 7.4), GOLD_FACE, "finish_pad")
	ledge.name = "LastChimeBalcony"
	ledge.rotation.y = atan2(-entry.x, -entry.z)

func dial_reveal_weight() -> float:
	if mode != "play" or waiting_for_first_shot: return 0.0
	var p := player.position
	return smoothstep(85.0, 96.0, p.x) * smoothstep(155.0, 173.0, -p.z) * (1.0 - smoothstep(182.0, 197.0, -p.z))

func camera_target() -> Vector3:
	# Lead gently into the blind side of the drum before momentum itself
	# rotates the chase view. Steering still uses stock chase.yaw.
	var target := super.camera_target()
	return target.lerp(player.position + Vector3(-22.0, 22.0, -31.0), dial_reveal_weight())

func update_camera(weight: float):
	super.update_camera(weight)
	var lift := 1.8 * dial_reveal_weight()
	var focus_depth := camera.position.distance_to(chase.focus)
	if lift > 0.001 and focus_depth > 0.1:
		camera.rotate_object_local(Vector3.RIGHT, atan2(lift, focus_depth))

func advance_swivels(dt: float):
	_advance_chime(dt)
	if is_instance_valid(clock_pivot) and mode == "play" and not waiting_for_first_shot:
		pendulum_elapsed += dt
		clock_pivot.rotation.z = sin(pendulum_elapsed * TAU / PERIOD) * SWING_ANGLE
	super.advance_swivels(dt)

func reset():
	super.reset()
	pendulum_elapsed = 0.0
	bell_struck_this_run = false
	bell_open = 0.0
	bell_load = 0.0
	if is_instance_valid(bell_hatch):
		bell_hatch.hide()
		bell_hatch_body.collision_layer = 0
		bell_shutter.position = bell_shutter_rest
	if is_instance_valid(clock_pivot): clock_pivot.rotation.z = 0.0

func crossed_free_swing_goal(from: Vector3, to: Vector3) -> bool:
	if roll_secured or from.is_equal_approx(to): return false
	var closest := Geometry3D.get_closest_point_to_segment(goal, from, to)
	return closest.y >= goal.y - 3.87 and closest.distance_squared_to(goal) <= 7.5 * 7.5
