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
		"hint": "Violet ring: wormhole shortcut. Or circle the drum to the solar wing.",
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
var used_wormhole := false
var portal_visuals: Node3D
var portal_cue: Node
var portal_armed := false

func orbital_portal_layout() -> Dictionary:
	return {
		"entry": MOUTH, "exit": EMERGENCE, "entry_dir": IN_DIR, "exit_dir": OUT_DIR,
		"radius": THROAT, "grip": RIFT_GRIP[1],
	}

func build_room():
	super.build_room()
	var lug := box(RIFT_GRIP[1], RIFT_GRIP[2], Color("#a57ae5"), "fixture")
	lug.name = RIFT_GRIP[0]
	portal_visuals = PortalArt.install(self, orbital_portal_layout())
	# The shared scenery scan makes even a decorative transparent quad targetable
	# unless flagged. Only the purple lug is a catch, not the portal graphics.
	for mesh in portal_visuals.find_children("*", "MeshInstance3D", true, false):
		mesh.set_meta("solid_fixture", true)
	portal_cue = PortalSound.install(self, &"wormhole")

func reset():
	used_wormhole = false
	portal_armed = false
	if is_instance_valid(portal_visuals): portal_visuals.reset_visuals()
	super.reset()

# Directional, swept plane test: no tunnelling at high speed, rim clipping,
# back-entry, or accidental teleport while merely throwing a plunger across.
func portal_intersection(a: Vector3, b: Vector3) -> Vector3:
	var da := (a - MOUTH).dot(IN_DIR)
	var db := (b - MOUTH).dot(IN_DIR)
	if da > 0.0 or db <= 0.0 or db - da < 0.0001:
		return Vector3.INF
	var cross_point := a.lerp(b, -da / (db - da))
	var radius := THROAT - 0.34
	return cross_point if cross_point.distance_squared_to(MOUTH) <= radius * radius else Vector3.INF

func _physics_process(dt: float):
	var tracking := mode == "play" and not used_wormhole and not waiting_for_first_shot and not roll_secured
	var previous := player.position
	super._physics_process(dt)
	if not tracking or mode != "play" or roll_secured: return
	var delta_grip := (anchor - Vector3(RIFT_GRIP[1])).abs()
	var half := Vector3(RIFT_GRIP[2]) * 0.5 + Vector3.ONE * 0.15
	var arm := attached and delta_grip.x <= half.x and delta_grip.y <= half.y and delta_grip.z <= half.z
	if arm != portal_armed:
		portal_armed = arm
		if is_instance_valid(portal_visuals): portal_visuals.set_armed(arm)
	var crossing := portal_intersection(previous, player.position)
	if not crossing.is_finite() or player.velocity.dot(IN_DIR) < 3.0: return
	var turn := IN_DIR.signed_angle_to(OUT_DIR, Vector3.UP)
	used_wormhole = true
	# Rotate the rider's *actual* momentum into the exit frame, including
	# release height and tilt; never award free speed or advance the timer.
	release()
	gesture_pointer = -2
	moving_anchor = null
	anchor_velocity = Vector3.ZERO
	tension = 0.0
	stall_time = 0.0
	player.position = EMERGENCE + (player.position - MOUTH).rotated(Vector3.UP, turn) + OUT_DIR * 0.45
	player.velocity = player.velocity.rotated(Vector3.UP, turn)
	player.reset_physics_interpolation()
	chase.reset()
	chase.yaw = atan2(-player.velocity.x, -player.velocity.z)
	chase.view_yaw = chase.yaw
	update_camera(1.0)
	camera.reset_physics_interpolation()
	portal_armed = false
	if is_instance_valid(portal_visuals):
		portal_visuals.set_armed(false)
		portal_visuals.play_transit()
	if is_instance_valid(portal_cue): portal_cue.fire()
