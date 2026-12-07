extends RefCounted
## Only for backfilling records written before stars were saved. Live wins
## still use each course's authoritative stars_for_time() as before. This
## frozen snapshot matches 78.1; never award later ranks for old timings.
const LIMITS := {
	"level1": [25000, 35000, false],
	"level2": [50000, 70000, false],
	"level3": [24000, 34000, false],
	"level4": [26000, 36000, false],
	"level5": [11000, 15000, false],
	"festival": [20800, 26500, true],
	"laundry": [18000, 24000, true],
	"clock": [16200, 22500, true],
	"gondola": [27000, 33000, true],
	"orbit": [32000, 39000, true],
	"pinball": [17600, 23300, true],
	"minigolf": [16000, 21500, true],
	"aquarium": [23500, 32000, true],
	"canopy": [16500, 21500, true],
	"baggage": [22000, 28500, true],
	"hotel": [17500, 23000, true],
	"museum": [22000, 29800, true],
	"desert": [20000, 26700, true],
	"sewer": [15700, 22200, true],
	"foundry": [24500, 32500, true],
	"roadworks": [24200, 30500, true],
	"hardware": [18200, 24500, true],
	"pottery": [32000, 42900, true],
	"garden": [26000, 34800, true],
	"record_shop": [21200, 28500, true],
	"mail_train": [20800, 26500, true],
	"backstage": [19400, 26200, true],
	"rainy_rooftops": [14500, 19000, true],
	"sushi_bar": [23500, 32000, true],
	"radio_array": [36500, 47000, true],
	"bakery": [17600, 22400, true],
	"fossil_dig": [27500, 36000, true],
	"movie_backlot": [18200, 23600, true],
	"kite_beach": [23000, 30000, true],
	"after_hours_library": [31500, 40000, true],
	"sewing_studio": [12600, 16400, true],
	"salt_flats": [44500, 57000, true],
	"skate_bowl": [22500, 28500, true],
	"phone_repair": [19700, 24800, true],
	"lantern_canal_market": [31000, 42000, true],
	"dragon_parade": [18550, 23200, true],
	"ice_sculpture_trail": [28500, 36000, true],
	"paper_city_blueprint": [15500, 21800, true],
	"wind_up_toy_workshop": [24000, 34500, true],
	"lake_buoy_regatta": [22800, 29800, true],
	"giant_dog_groomer": [14200, 18500, true],
	"echo_cavern": [28000, 35300, true],
	"plumbing_dispatch_hq": [19700, 26100, true],
	"last_roll_warehouse": [26750, 34000, true],
	"royal_throne": [22300, 31500, true],
}

static func read_star_count(data: ConfigFile, key: String) -> int:
	var limits: Array = LIMITS.get(key, [])
	if limits.is_empty(): return 0
	var clear: Variant = data.get_value(key, "best_ms", 0)
	if not (clear is int or clear is float) or clear <= 0: return 0
	var saved: Variant = data.get_value(key, "best_stars", 0)
	if saved is int and saved >= 1 and saved <= 3: return saved
	var record: Variant = data.get_value(key, "expanded_v1_best_ms", 0) if limits[2] else clear
	# A genuine pre-layout clear keeps replay access and a completion star,
	# but its old short time is not comparable to the rewritten course.
	if not (record is int or record is float) or record <= 0: return 1
	return 3 if record <= limits[0] else 2 if record <= limits[1] else 1

static func read_all(data: ConfigFile, cleared: Dictionary) -> Dictionary:
	var stars := {}
	for key: String in cleared:
		var count := read_star_count(data, key)
		if count > 0: stars[key] = count
	return stars
