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
		"hint": "Round the drum. Release into open space, then catch the lit solar wing.",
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
