extends "res://prototypes/PrototypeCourse.gd"

## The two station faces are separated by missing structure, not an invisible
## push. The cross-station diagonal and its launch both use normal gravity.
const TARGETS := [
	["DepartureLatch", Vector3(0, 24, -24), Vector3(15, 2, 8)],
	["DockElbow", Vector3(-11, 22, -62), Vector3(15, 2, 8)],
	["RadiatorOutrigger", Vector3(-38, 24, -98), Vector3(15, 2, 9)],
	["DrumHinge", Vector3(-71, 23, -124), Vector3(16, 2, 9)],
	["SurveyMast", Vector3(-91, 25, -161), Vector3(17, 2, 9)],
	["AirlockCrossbar", Vector3(-85, 24, -201), Vector3(16, 2, 9)],
	["LastHandhold", Vector3(-61, 23, -237), Vector3(16, 2, 9)],
	["SolarBelly", Vector3(-22, 25, -281), Vector3(18, 2, 10)],
	["ArrayKnuckle", Vector3(15, 25, -310), Vector3(17, 2, 9)],
	["ServiceArm", Vector3(53, 22, -341), Vector3(16, 2, 9)],
	["CommsCrown", Vector3(78, 26, -377), Vector3(17, 2, 9)],
	["ReturnSpar", Vector3(80, 25, -418), Vector3(16, 2, 9)],
	["PortHatch", Vector3(56, 24, -456), Vector3(16, 2, 9)],
	["TankSkirt", Vector3(22, 24, -486), Vector3(16, 2, 9)],
	["RestroomGrab", Vector3(-13, 27, -519), Vector3(18, 2, 9)],
]
const ROLL := Vector3(-30, 15, -544)

func prototype_spec() -> Dictionary:
	var points := PackedVector3Array([Vector3(0, 0.38, 0)])
	for fixture: Array in TARGETS:
		var point: Vector3 = fixture[1]
		points.append(point - Vector3.UP * 13.0)
	points.append(ROLL)
	return {
		"key": "orbit",
		"title": "Orbital Restroom",
		"hint": "Circle the drum, take violet, or fly through the amber key for the lower rift.",
		"goal": ROLL,
		"floor_y": -29.0,
		"open_void": true,
		"sky": Color("#111626"),
		"reach_targets": TARGETS,
		"route_points": points,
		"route_camera": true,
		"route_intro": true,
		"accent": Color("#79dedf"),
		"gold": 32000,
		"silver": 39000,
	}

# The violet fairlead is an optional, ordinary aim surface; simply flying
# through the aperture works too. Only the rider, not the rope, trips a rift.
const PortalArt := preload("res://prototypes/orbital_wormhole_art.gd")
const PortalSound := preload("res://prototypes/SignatureCue.gd")
const RIFT_GRIP := ["RiftFairlead", Vector3(-69, 23, -102), Vector3(9, 1.6, 7)]
const MOUTH := Vector3(-56, 24, -107)
const EMERGENCE := Vector3(-90.4, 13, -183)
const IN_DIR := Vector3(-0.6507914, 0, -0.7592566)
const OUT_DIR := Vector3(0.0995037, 0, -0.9950372)
const THROAT := 6.0
# A lower release from the radiator threads the key, then the separate
# amber mouth. A normal/high release never needs the key or the low route.
const RIFT_KEY := Vector3(-49.3, 8.0, -102.35)
const KEY_RADIUS := 2.62
const LOW_MOUTH := Vector3(-57.6, 14.5, -112.0)
const LOW_THROAT := 5.4
const LOW_EXIT := Vector3(-66.0, 6.3, -180.0)
const LOW_OUT_DIR := Vector3(-0.4472136, 0.0, -0.8944272)
const LEAVE_FORK := 16.0
enum KeyState { AVAILABLE, ARMED, SPENT, BYPASSED }
var rift_key_state := KeyState.AVAILABLE
var used_wormhole := false
var used_low_rift := false
var touched_surface := false
var portal_visuals: Node3D
var portal_cue: Node
var key_cue: Node
var portal_armed := false

func orbital_portal_layout() -> Dictionary:
	return {
		"entry": MOUTH, "exit": EMERGENCE, "entry_dir": IN_DIR, "exit_dir": OUT_DIR,
		"radius": THROAT, "grip": RIFT_GRIP[1],
		"key": RIFT_KEY, "key_radius": KEY_RADIUS, "low_entry": LOW_MOUTH,
		"low_exit": LOW_EXIT, "low_exit_dir": LOW_OUT_DIR, "low_radius": LOW_THROAT,
		"airlock": TARGETS[5][1],
	}

func build_room():
	super.build_room()
	var hardware:=preload("res://prototypes/OpenGripHardware.gd")
	# The hinge is a channel, with lips on its open approach edge. Solid
	# stock here used to swallow the tilted head as the seat rode the rim.
	hardware.build(get_node("DrumHinge"),[
		[Vector3(-8,-1,-4.5),Vector3(5.7,1,4.5)],
		[Vector3(5.7,-1,-4.5),Vector3(8,0.04,4.5)],
		[Vector3(5.7,0.96,-4.5),Vector3(8,1,4.5)]])
	# A folded mounting flange replaces the fake filled tank cross-section.
	# Its original receiver and forward retaining lip stay at their datums.
	hardware.build(get_node("TankSkirt"),[
		[Vector3(-8,-1,-4.5),Vector3(8,1,2.6)],
		[Vector3(-8,0.62,2.6),Vector3(8,1,4.5)],
		[Vector3(-8,-1,2.6),Vector3(-5,0.62,4.5)],
		[Vector3(6.3,-1,2.6),Vector3(8,0.62,4.5)],
		[Vector3(-5,-1,4.425),Vector3(3.70,0.62,4.5)],
		[Vector3(3.70,0.36,4.425),Vector3(6.3,0.62,4.5)]])
	var lug := box(RIFT_GRIP[1], RIFT_GRIP[2], Color("#a57ae5"), "fixture")
	lug.name = RIFT_GRIP[0]
	portal_visuals = PortalArt.install(self, orbital_portal_layout())
	# The shared scenery scan makes even a decorative transparent quad targetable
	# unless flagged. Only the purple lug is a catch, not the portal graphics.
	for mesh in portal_visuals.find_children("*", "MeshInstance3D", true, false):
		mesh.set_meta("solid_fixture", true)
	portal_cue = PortalSound.install(self, &"wormhole")
	key_cue = PortalSound.install(self, &"rift_key")

func reset():
	used_wormhole = false
	used_low_rift = false
	touched_surface = false
	portal_armed = false
	rift_key_state = KeyState.AVAILABLE
	if is_instance_valid(portal_visuals):
		portal_visuals.reset_visuals()
	if is_instance_valid(key_cue): key_cue.stop()
	if is_instance_valid(portal_cue): portal_cue.stop()
	super.reset()

func _set_key_state(state: KeyState):
	if rift_key_state == state: return
	rift_key_state = state
	if is_instance_valid(portal_visuals):
		portal_visuals.set_key_route(
			state == KeyState.AVAILABLE, state == KeyState.ARMED, state == KeyState.SPENT)

# Directional, swept body plane test. Touching the rim, aiming across it,
# going backwards, or starting in front of the aperture cannot trigger it.
func _aperture_crossing(a: Vector3, b: Vector3, center: Vector3, radius: float) -> Vector3:
	var da := (a - center).dot(IN_DIR)
	var db := (b - center).dot(IN_DIR)
	if da > 0.0 or db <= 0.0 or db - da < 0.0001: return Vector3.INF
	var crossing := a.lerp(b, -da / (db - da))
	var clear_radius := radius - 0.34
	return crossing if crossing.distance_squared_to(center) <= clear_radius * clear_radius else Vector3.INF

func portal_intersection(a: Vector3, b: Vector3) -> Vector3:
	return _aperture_crossing(a, b, MOUTH, THROAT)

func rift_key_intersection(a: Vector3, b: Vector3) -> Vector3:
	return _aperture_crossing(a, b, RIFT_KEY, KEY_RADIUS)

func low_rift_intersection(a: Vector3, b: Vector3) -> Vector3:
	return _aperture_crossing(a, b, LOW_MOUTH, LOW_THROAT)

func finish_course_move(impact: KinematicCollision3D):
	super.finish_course_move(impact)
	touched_surface = impact != null

func crash(normal: Vector3, pool := AABB()):
	_set_key_state(KeyState.BYPASSED)
	super.crash(normal, pool)

func end_run(won: bool, reason: String):
	if not won: _set_key_state(KeyState.BYPASSED)
	super.end_run(won, reason)

func _physics_process(dt: float):
	var tracking := mode == "play" and not used_wormhole and not waiting_for_first_shot and not roll_secured
	var previous := player.position
	touched_surface = false
	super._physics_process(dt)
	if not tracking or mode != "play" or roll_secured: return
	var delta_grip := (anchor - Vector3(RIFT_GRIP[1])).abs()
	var half := Vector3(RIFT_GRIP[2]) * 0.5 + Vector3.ONE * 0.15
	var arm := attached and delta_grip.x <= half.x and delta_grip.y <= half.y and delta_grip.z <= half.z
	if arm != portal_armed:
		portal_armed = arm
		if is_instance_valid(portal_visuals): portal_visuals.set_armed(arm)
	var current := player.position
	var approaching := player.velocity.dot(IN_DIR) >= 3.0
	# The original violet aperture always wins, with or without the key.
	if approaching and portal_intersection(previous, current).is_finite():
		_set_key_state(KeyState.BYPASSED)
		_transit(MOUTH, EMERGENCE, OUT_DIR, false)
		return
	if approaching and not touched_surface:
		if rift_key_state == KeyState.AVAILABLE and rift_key_intersection(previous, current).is_finite():
			_set_key_state(KeyState.ARMED)
			if is_instance_valid(key_cue): key_cue.fire()
		if rift_key_state == KeyState.ARMED and low_rift_intersection(previous, current).is_finite():
			_set_key_state(KeyState.SPENT)
			_transit(LOW_MOUTH, LOW_EXIT, LOW_OUT_DIR, true)
			return
	# No short hidden timer, but no carrying a spent/missed route around the station.
	if rift_key_state in [KeyState.AVAILABLE, KeyState.ARMED] and (current - LOW_MOUTH).dot(IN_DIR) > LEAVE_FORK:
		_set_key_state(KeyState.BYPASSED)

func camera_target() -> Vector3:
	var ordinary := super.camera_target()
	if not used_low_rift or mode != "play": return ordinary
	# View-only: frame the actual airlock bar for the inside approach, then
	# blend back to the standard route. Swing steering still follows velocity.
	var since_entry := (player.position - LOW_EXIT).dot(LOW_OUT_DIR)
	var toward_bar := 1.0 - smoothstep(13.0, 32.0, since_entry)
	return ordinary.lerp(Vector3(TARGETS[5][1]), toward_bar)

func _transit(entry: Vector3, exit: Vector3, direction: Vector3, low: bool):
	var turn := IN_DIR.signed_angle_to(direction, Vector3.UP)
	used_wormhole = true
	used_low_rift = low
	# Rotate the rider's *actual* momentum into the exit frame, including
	# release height and tilt; never award free speed or advance the timer.
	release()
	gesture_pointer = -2
	moving_anchor = null
	anchor_velocity = Vector3.ZERO
	tension = 0.0
	stall_time = 0.0
	player.position = exit + (player.position - entry).rotated(Vector3.UP, turn) + direction * 0.45
	player.velocity = player.velocity.rotated(Vector3.UP, turn)
	player.reset_physics_interpolation()
	chase.reset()
	chase.yaw = atan2(-player.velocity.x, -player.velocity.z)
	chase.view_yaw = chase.yaw
	if low:
		var toward_bar := Vector3(TARGETS[5][1]) - player.position
		chase.view_yaw = atan2(-toward_bar.x, -toward_bar.z)
	update_camera(1.0)
	camera.reset_physics_interpolation()
	portal_armed = false
	if is_instance_valid(portal_visuals):
		portal_visuals.set_armed(false)
		portal_visuals.play_transit(low)
	if is_instance_valid(portal_cue): portal_cue.fire()
