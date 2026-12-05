extends RefCounted
## Positive, persisted best times represent clears in both old and new saves.
## A legacy best keeps that course replayable without waiving earlier gates.
const ORIGINAL_COURSE_COUNT := 5
const COURSES := [
	{"key": "level1", "title": "Giant Public Bathroom", "scene": "res://GiantBathroom.tscn"},
	{"key": "level2", "title": "Water Park", "scene": "res://WaterPark.tscn"},
	{"key": "level3", "title": "Crane Yard", "scene": "res://CraneYard.tscn"},
	{"key": "level4", "title": "Cruise Ship", "scene": "res://CruiseShip.tscn"},
	{"key": "level5", "title": "Shopping Atrium", "scene": "res://ShoppingAtrium.tscn"},
	{"key": "festival", "title": "Porta-Potty Festival", "scene": "res://prototypes/PortaPottyFestival.tscn"},
	{"key": "laundry", "title": "Laundromat", "scene": "res://prototypes/Laundromat.tscn"},
	{"key": "clock", "title": "Clocktower", "scene": "res://prototypes/Clocktower.tscn"},
	{"key": "gondola", "title": "Alpine Gondolas", "scene": "res://prototypes/AlpineGondolas.tscn"},
	{"key": "orbit", "title": "Orbital Restroom", "scene": "res://prototypes/OrbitalRestroom.tscn"},
]


static func index_of(key: String) -> int:
	for index in COURSES.size():
		if COURSES[index].key == key: return index
	return -1


static func cleared_courses(data: ConfigFile) -> Dictionary:
	var result := {}
	for course: Dictionary in COURSES:
		var time = data.get_value(course.key, "best_ms", 0)
		if (time is int or time is float) and time > 0:
			result[course.key] = true
	return result


static func next_after(key: String) -> Dictionary:
	var index := index_of(key)
	if index < 0 or index + 1 >= COURSES.size(): return {}
	return COURSES[index + 1]
