extends RefCounted
## Positive, persisted best times represent clears in both old and new saves.
## A legacy best keeps that course replayable without waiving earlier gates.
const ORIGINAL_COURSE_COUNT := 5
const NEXT_TEN_START := 10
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
	{"key": "pinball", "title": "Neon Pinball", "scene": "res://expansion/Pinball.tscn", "hook": "Bank off the slingshot", "accent": Color("#f2b8e3")},
	{"key": "minigolf", "title": "Mini-Golf After Hours", "scene": "res://expansion/MiniGolf.tscn", "hook": "Time the windmill", "accent": Color("#cbe9a2")},
	{"key": "aquarium", "title": "Midnight Aquarium", "scene": "res://expansion/Aquarium.tscn", "hook": "Rise through the bubble curtain", "accent": Color("#addfe6")},
	{"key": "canopy", "title": "Canopy Observatory", "scene": "res://expansion/Canopy.tscn", "hook": "Ride the breakaway branch", "accent": Color("#c0d6a2")},
	{"key": "baggage", "title": "Baggage After Dark", "scene": "res://expansion/Baggage.tscn", "hook": "Take the sorting belt", "accent": Color("#f1d09b")},
	{"key": "hotel", "title": "Haunted Hotel", "scene": "res://expansion/Hotel.tscn", "hook": "Catch the ghost lift", "accent": Color("#d5c0e2")},
	{"key": "museum", "title": "Night Museum", "scene": "res://expansion/Museum.tscn", "hook": "Open the conservation shortcut", "accent": Color("#e6d6ad")},
	{"key": "desert", "title": "Desert Rest Stop", "scene": "res://expansion/Desert.tscn", "hook": "Cross the wash on a gust", "accent": Color("#ecc29a")},
	{"key": "sewer", "title": "Stormwater Works", "scene": "res://expansion/Sewer.tscn", "hook": "Catch the overflow surge", "accent": Color("#afd8c6")},
	{"key": "foundry", "title": "Foundry Run", "scene": "res://expansion/Foundry.tscn", "hook": "Cross the molten river", "accent": Color("#f0c09d")},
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
