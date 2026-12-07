extends RefCounted
## Positive, persisted best times represent clears in both old and new saves.
## A legacy best keeps that course replayable without waiving earlier gates.
const ORIGINAL_COURSE_COUNT := 5
const NEXT_TEN_START := 10
const NEXT_FIVE_START := 20
const NEW_COURSES_START := 25
const BATCH_35_START := 30
const BATCH_40_START := 35
const BATCH_45_START := 40
const BATCH_50_START := 45
## Historical registry order is retained for release fixtures and keyed saves.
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
	{"key": "roadworks", "title": "Cliffside Roadworks", "scene": "res://expansion/Roadworks.tscn", "hook": "Coast across the broken switchback", "accent": Color("#e8c389")},
	{"key": "hardware", "title": "Giant Hardware Store", "scene": "res://expansion/Hardware.tscn", "hook": "Thread the pegboard window", "accent": Color("#f3b298")},
	{"key": "pottery", "title": "Pottery Studio", "scene": "res://expansion/Pottery.tscn", "hook": "Thread the glaze bowl", "accent": Color("#efc8aa")},
	{"key": "garden", "title": "Garden Centre", "scene": "res://expansion/Garden.tscn", "hook": "Drop through the skylight", "accent": Color("#bfe2b1")},
	{"key": "record_shop", "title": "Giant Record Shop", "scene": "res://expansion/RecordShop.tscn", "hook": "Hold the arc across the vinyl aisle", "accent": Color("#d9b4d5")},
	{"key": "mail_train", "title": "Mountain Mail Train", "scene": "res://expansion/MailTrain.tscn", "hook": "Catch the mail train at the viaduct", "accent": Color("#e6b08a")},
	{"key": "backstage", "title": "Backstage Theatre", "scene": "res://expansion/Backstage.tscn", "hook": "Slip through the scenery change", "accent": Color("#e5a4b1")},
	{"key": "rainy_rooftops", "title": "Rainy Rooftops", "scene": "res://expansion/RainyRooftops.tscn", "hook": "Bounce off the striped awning", "accent": Color("#a9c8ea")},
	{"key": "sushi_bar", "title": "Giant Sushi Bar", "scene": "res://expansion/SushiBar.tscn", "hook": "Time the chopsticks over the counter", "accent": Color("#f3b79f")},
	{"key": "radio_array", "title": "Mountain Radio Array", "scene": "res://expansion/RadioArray.tscn", "hook": "Swing across the turning dish", "accent": Color("#bbd3b1")},
	{"key": "bakery", "title": "Giant Bakery", "scene": "res://expansion/Bakery.tscn", "hook": "Cut inside on the dough hook", "accent": Color("#efb077")},
	{"key": "fossil_dig", "title": "Fossil Dig", "scene": "res://expansion/FossilDig.tscn", "hook": "Thread the dinosaur ribs", "accent": Color("#d2b986")},
	{"key": "movie_backlot", "title": "Movie Backlot", "scene": "res://expansion/MovieBacklot.tscn", "hook": "Crash through the stunt door", "accent": Color("#c6a9ea")},
	{"key": "kite_beach", "title": "Kite Beach", "scene": "res://expansion/KiteBeach.tscn", "hook": "Cut the headland when the kites part", "accent": Color("#8dd9d7")},
	{"key": "after_hours_library", "title": "After-Hours Library", "scene": "res://expansion/AfterHoursLibrary.tscn", "hook": "Open the hidden book return", "accent": Color("#e7abbd")},
	{"key": "sewing_studio", "title": "Giant Sewing Studio", "scene": "res://expansion/SewingStudio.tscn", "hook": "Pull the treadle to part the fabric", "accent": Color("#ecadc1")},
	{"key": "salt_flats", "title": "Salt Flats Mirage", "scene": "res://expansion/SaltFlats.tscn", "hook": "Glide across the salt pans", "accent": Color("#b6dad7")},
	{"key": "skate_bowl", "title": "Indoor Skate Bowl", "scene": "res://expansion/SkateBowl.tscn", "hook": "Bank off the painted bowl lip", "accent": Color("#efb982")},
	{"key": "phone_repair", "title": "Giant Phone Repair", "scene": "res://expansion/PhoneRepair.tscn", "hook": "Flip open the screen", "accent": Color("#beb9ea")},
	{"key": "lantern_canal_market", "title": "Lantern Canal Market", "scene": "res://expansion/LanternCanalMarket.tscn", "hook": "Turn the bridge to cut the canal", "accent": Color("#e4bc78")},
	{"key": "dragon_parade", "title": "Night Dragon Parade", "scene": "res://expansion/DragonParade.tscn", "hook": "Pull the wish lantern and catch the moon", "accent": Color("#ef8d99")},
	{"key": "ice_sculpture_trail", "title": "Ice Sculpture Trail", "scene": "res://expansion/IceSculptureTrail.tscn", "hook": "Line up the ice knot", "accent": Color("#a7dce7")},
	{"key": "paper_city_blueprint", "title": "Paper City Blueprint", "scene": "res://expansion/PaperCityBlueprint.tscn", "hook": "Fold out the paper crossing", "accent": Color("#c0c4f2")},
	{"key": "wind_up_toy_workshop", "title": "Wind-Up Toy Workshop", "scene": "res://expansion/WindUpToyWorkshop.tscn", "hook": "Wind the hoop and catch the next tooth", "accent": Color("#f6c27c")},
	{"key": "lake_buoy_regatta", "title": "Lake Buoy Regatta", "scene": "res://expansion/LakeBuoyRegatta.tscn", "hook": "Cross the start line for an inside tack", "accent": Color("#8cdbbc")},
	{"key": "giant_dog_groomer", "title": "Giant Dog Groomer", "scene": "res://expansion/GiantDogGroomer.tscn", "hook": "Catch the sweeping dryer", "accent": Color("#edbb9e")},
	{"key": "echo_cavern", "title": "Echo Cavern", "scene": "res://expansion/EchoCavern.tscn", "hook": "Answer the echo to lower the survey rung", "accent": Color("#a1dccb")},
	{"key": "plumbing_dispatch_hq", "title": "Plumbing Dispatch HQ", "scene": "res://expansion/PlumbingDispatchHQ.tscn", "hook": "Pick up a handset to route your swing", "accent": Color("#f4bb8e")},
	{"key": "last_roll_warehouse", "title": "The Last Roll Warehouse", "scene": "res://expansion/LastRollWarehouse.tscn", "hook": "Swing from loading bay to top shelf", "accent": Color("#f0d0a3")},
	{"key": "royal_throne", "title": "The Royal Throne", "scene": "res://expansion/RoyalThrone.tscn", "hook": "Make the last swing count", "accent": Color("#fbdda0")},
]


# Estimate difficulty using ordinary routes: catch reach/recovery, forced
# transfers, then the amount of swing chaining. Optional shortcuts don't gate.
const PATH := [
	"level1","giant_dog_groomer","rainy_rooftops","level5","minigolf","canopy","hotel","hardware","movie_backlot","mail_train",
	"bakery","backstage","sewing_studio","dragon_parade","pinball","clock","record_shop","paper_city_blueprint","phone_repair","aquarium",
	"plumbing_dispatch_hq","kite_beach","skate_bowl","sewer","festival","laundry","pottery","desert","foundry","level4",
	"sushi_bar","garden","baggage","roadworks","after_hours_library","wind_up_toy_workshop","museum","level3","lake_buoy_regatta","lantern_canal_market",
	"fossil_dig","ice_sculpture_trail","radio_array","level2","echo_cavern","gondola","last_roll_warehouse","orbit","salt_flats","royal_throne",
]
static var _campaign: Array[Dictionary] = []

static func campaign() -> Array[Dictionary]:
	if _campaign.is_empty():
		for key: String in PATH:
			_campaign.append(COURSES[index_of(key)])
	return _campaign

static func previous_on_path(key: String) -> String:
	var index := PATH.find(key)
	return PATH[index-1] if index > 0 else ""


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
	var index := PATH.find(key)
	if index < 0 or index + 1 >= PATH.size(): return {}
	return campaign()[index + 1]

static func recovered_pearls(data: ConfigFile, recorded_clears: int) -> int:
	# Legacy builds sometimes loaded multiple past clears as only one pearl.
	# Never remove previously stored credit, and don't count finishes twice.
	var saved: Variant = data.get_value("player", "pearls", 0)
	return maxi(recorded_clears, saved if saved is int else 0)
