extends "res://prototypes/PrototypeCourse.gd"

## An escape path through a station with missing truss bays. Gravity is stock;
## the exposure comes from removing the ceilings between the working lugs.
const TARGETS := [
	["DepartureLatch", Vector3(0, 24, -24), Vector3(15, 2, 8)],
	["AirlockCrossbar", Vector3(-4, 22, -63), Vector3(15, 2, 8)],
	["LastHandhold", Vector3(-7, 21, -101), Vector3(14, 2, 8)],
	["SolarBelly", Vector3(6, 25, -160), Vector3(17, 2, 9)],
	["ReturnSpar", Vector3(8, 24, -210), Vector3(15, 2, 9)],
	["RestroomGrab", Vector3(-2, 27, -257), Vector3(18, 2, 9)],
]
const ROLL := Vector3(-8, 12, -288)

func prototype_spec() -> Dictionary:
	return {
		"key": "orbit",
		"title": "Orbital Restroom",
		"hint": "Release on the rise across the open bay. Recatch under the solar array.",
		"goal": ROLL,
		"floor_y": -29.0,
		"open_void": true,
		"sky": Color("#111626"),
		"reach_targets": TARGETS,
		"accent": Color("#79dedf"),
		"gold": 15000,
		"silver": 22000,
	}
