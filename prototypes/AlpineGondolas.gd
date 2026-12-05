extends "res://prototypes/PrototypeCourse.gd"

# The lower tow creates speed for three increasingly high cabin catches.
# The saddle opens onto a diagonal descent, with a lower rescue cabin.
func prototype_spec() -> Dictionary:
	return {
		"key": "gondola",
		"title": "Alpine Gondolas",
		"hint": "Climb the tow line, then dive into the lodge.",
		"spawn": Vector3(0.0, 0.38, 0.0),
		"goal": Vector3(22.0, 31.0, -215.0),
		"floor_y": -42.0,
		"floor_color": Color("#d9ebef"),
		"accent": Color("#de6847"),
		"gold": 12000,
		"silver": 15000,
		"reach_targets": [
			["ValleyGrip", Vector3(0.0, 18, -28), Vector3(13, 1.6, 7)],
			["PineLift", Vector3(4.0, 24, -61), Vector3(13, 1.6, 7)],
			["SwitchbackLift", Vector3(-5.0, 39, -86), Vector3(13, 1.6, 8)],
			["HighRidgeLift", Vector3(-7.0, 50, -114), Vector3(11, 1.6, 8)],
			["SaddleLift", Vector3(5.0, 56, -144), Vector3(13, 1.6, 8)],
			["RescueLift", Vector3(4.0, 43, -185), Vector3(10, 1.6, 8)],
		],
	}

func crossed_free_swing_goal(from: Vector3, to: Vector3) -> bool:
	if roll_secured or to.y >= from.y:
		return false
	var nearest := Geometry3D.get_closest_point_to_segment(goal, from, to)
	return nearest.z <= goal.z + 6.5 and nearest.distance_squared_to(goal) <= 56.25
