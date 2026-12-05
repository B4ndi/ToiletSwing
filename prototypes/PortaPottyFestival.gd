extends "res://prototypes/PrototypeCourse.gd"
## Festival slalom. The sound trusses stagger left/right and have uneven
## spacing; route validation lives in tests/prototype_festival.gd.

const TARGETS := [
	["EntryTruss", Vector3(0, 19, -27), Vector3(10, 1.5, 7)],
	["EastSpeakerRig", Vector3(13, 20, -52), Vector3(9, 1.5, 8)],
	["WestBannerTruss", Vector3(-9, 19, -79), Vector3(12, 1.5, 9)],
	["WestStageRig", Vector3(-9, 20, -105), Vector3(9, 1.5, 8)],
	["EastGeneratorRig", Vector3(6, 20, -131), Vector3(10, 1.5, 7)],
	["FinalStageTruss", Vector3(7, 24, -151), Vector3(11, 1.5, 7)],
]

func prototype_spec() -> Dictionary:
	return {
		"key": "festival",
		"title": "Porta-Potty Festival",
		"hint": "Cut between the stages. Follow the lit trusses.",
		"spawn": Vector3(0, 0.38, 0),
		"goal": Vector3(8, 5.7, -176),
		"floor_y": -17.0,
		"reach_targets": TARGETS,
		"fixtures": [
			[Vector3(-14.75, 1.5, -44), Vector3(30.5, 37, 2.4)],
			[Vector3(13, -4.5, -124), Vector3(34, 25, 2.4)],
			[Vector3(-15, -4.5, -166), Vector3(33, 25, 2.4)],
		],
		"accent": Color("#64c9b1"),
		"floor_color": Color("#647956"),
		"sky": Color("#a9cccf"),
		"gold": 8500,
		"silver": 12500,
	}

# Put capture at the stage rather than allowing a fly-under to grab the roll.
func crossed_free_swing_goal(from: Vector3, to: Vector3) -> bool:
	if roll_secured or from.is_equal_approx(to): return false
	var closest := Geometry3D.get_closest_point_to_segment(goal, from, to)
	return closest.y >= goal.y - 3.87 and closest.distance_squared_to(goal) <= 7.25 * 7.25
