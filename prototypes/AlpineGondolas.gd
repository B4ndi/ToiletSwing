extends "res://prototypes/PrototypeCourse.gd"

# Three alpine beats, deliberately not an avenue: a rising east-side shelf,
# a long traverse west across the ice cut, then a summit turn into the bowl.
const CABINS := [
	["ValleyGrip",     Vector3(0, 18, -28),     Vector3(13, 1.6, 7)],
	["PineLift",       Vector3(5, 24, -58),     Vector3(13, 1.6, 8)],
	["SpruceCorner",   Vector3(19, 27, -82),    Vector3(12, 1.6, 8)],
	["EastShelf",      Vector3(39, 31, -104),   Vector3(12, 1.6, 10)],
	["LookoutLift",    Vector3(62, 37, -123),   Vector3(12, 1.6, 9)],
	["NeedleTurn",     Vector3(76, 41, -146),   Vector3(12, 1.6, 9)],
	["GlacierGate",    Vector3(75, 44, -174),   Vector3(12, 1.6, 10)],
	["IceNotch",       Vector3(59, 45, -199),   Vector3(12, 1.6, 10)],
	["WestTraverse",   Vector3(35, 43, -219),   Vector3(12, 1.6, 9)],
	["RavineLift",     Vector3(10, 42, -240),   Vector3(12, 1.6, 9)],
	["MoraineLift",    Vector3(-15, 44, -262),  Vector3(12, 1.6, 9)],
	["WestCornice",    Vector3(-34, 48, -285),  Vector3(12, 1.6, 10)],
	["PinnacleTurn",   Vector3(-39, 54, -310),  Vector3(12, 1.6, 9)],
	["HighRidgeLift",  Vector3(-32, 61, -336),  Vector3(12, 1.6, 9)],
	["CrownLift",      Vector3(-18, 66, -361),  Vector3(13, 1.6, 9)],
	["SaddleLift",     Vector3(0, 72, -389),    Vector3(13, 1.6, 9)],
	["RescueLift",     Vector3(19, 56, -427),   Vector3(10, 1.6, 8)],
]
const LODGE := Vector3(30, 47, -457)

func prototype_spec() -> Dictionary:
	var spine := PackedVector3Array([Vector3(0.0, 0.38, 0.0)])
	for station: Array in CABINS:
		if station[0] != "RescueLift":
			spine.append((station[1] as Vector3) - Vector3.UP * 11.0)
	spine.append(LODGE)
	return {
		"key": "gondola", "title": "Alpine Gondolas",
		"hint": "Round the east needle, cross the ice cut, then dive for the lodge.",
		"spawn": Vector3(0.0, 0.38, 0.0), "goal": LODGE,
		"floor_y": -42.0, "custom_ground": true,
		"route_points": spine, "route_camera": true, "route_intro": true,
		"floor_color": Color("#d9ebef"), "accent": Color("#de6847"),
		"gold": 27000, "silver": 33000, "reach_targets": CABINS,
	}

func crossed_free_swing_goal(from: Vector3, to: Vector3) -> bool:
	if roll_secured or to.y >= from.y:
		return false
	var nearest := Geometry3D.get_closest_point_to_segment(goal, from, to)
	return nearest.z <= goal.z + 6.5 and nearest.distance_squared_to(goal) <= 56.25
