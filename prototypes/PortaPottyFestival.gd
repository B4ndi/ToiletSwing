extends "res://prototypes/PrototypeCourse.gd"
## A long stage-to-stage sweep. The rider goes *around* two headlands of
## backstage terrain, not through a center corridor between decorative props.
## The short inside coast at Sunset Bowl and the normal outside rig both rejoin.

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

func prototype_spec() -> Dictionary:
	var line: Array[Vector3] = [SHOW_START]
	for target in TARGETS:
		line.append(Vector3(target[1].x, 0, target[1].z))
	line.append(FINISH)
	return {
		"key": "festival", "title": "Porta-Potty Festival",
		"hint": "Sweep round Sunset Bowl, cut behind the sound tent, then release high onto Main Stage.",
		"spawn": SHOW_START, "goal": FINISH,
		"floor_y": -17.0, "custom_ground": true,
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
