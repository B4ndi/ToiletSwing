extends RefCounted

# Park the collectible system for 1.0 without discarding legacy saves.
const CABINET_ENABLED := false

## Cabinet keepsakes are earned, never bought. Unlock state is derived from
## the lifetime save; equipped effects are a separate, opt-in preference.
const IDS: Array[String] = ["enamel_nameplate", "pearl_bubbles", "pearl_cover", "royal_pearl"]
const ITEMS := {
	"enamel_nameplate": {"name":"Enamel nameplate", "short":"Nameplate", "type":"MAP BADGE", "goal":5,
		"copy":"A turquoise enamel rim for the Toilet Swing nameplate.", "wash":Color("#bceadd")},
	"pearl_bubbles": {"name":"Pearl bubble trail", "short":"Bubble trail", "type":"SWING TRAIL", "goal":15,
		"copy":"Little pearl bubbles follow your swing.", "wash":Color("#b4e5ef")},
	"pearl_cover": {"name":"Iridescent album cover", "short":"Album cover", "type":"ALBUM COVER", "goal":30,
		"copy":"Wrap your sticker album in a mint-to-lilac pearl cover.", "wash":Color("#e5d4ef")},
	"royal_pearl": {"name":"Royal Pearl", "short":"Royal Pearl", "type":"FINISH + STAMP", "goal":50,
		"copy":"Stamp your completed tour and finish with a pearl flourish.", "wash":Color("#ffe0a4")},
}
# Immutable release cohort, NOT a reference to the current campaign. Adding,
# renaming the display title of, or reordering future courses cannot move the goal.
const LAUNCH_KEYS: Array[String] = [
	"level1","level2","level3","level4","level5","festival","laundry","clock","gondola","orbit",
	"pinball","minigolf","aquarium","canopy","baggage","hotel","museum","desert","sewer","foundry",
	"roadworks","hardware","pottery","garden","record_shop","mail_train","backstage","rainy_rooftops","sushi_bar","radio_array",
	"bakery","fossil_dig","movie_backlot","kite_beach","after_hours_library","sewing_studio","salt_flats","skate_bowl","phone_repair","lantern_canal_market",
	"dragon_parade","ice_sculpture_trail","paper_city_blueprint","wind_up_toy_workshop","lake_buoy_regatta","giant_dog_groomer","echo_cavern","plumbing_dispatch_hq","last_roll_warehouse","royal_throne",
]

static func launch_clear_count(clears: Dictionary) -> int:
	var count := 0
	for key in LAUNCH_KEYS:
		var value: Variant = clears.get(key, false)
		if value is bool and value:
			count += 1
	return count

static func unlocked(id: String, pearls: int, clears: Dictionary) -> bool:
	if id == "royal_pearl":
		return launch_clear_count(clears) == LAUNCH_KEYS.size()
	return ITEMS.has(id) and pearls >= int(ITEMS[id].goal)

static func next_locked(pearls: int, clears: Dictionary) -> String:
	for id in IDS:
		if not unlocked(id, pearls, clears):
			return id
	return ""

static func sanitize_enabled(raw: Variant) -> Array[String]:
	# Canonical order, no unknown IDs or duplicates. Eligibility is checked
	# separately before showing or applying any effect.
	var result: Array[String] = []
	if raw is Array or raw is PackedStringArray:
		for id in IDS:
			if raw.has(id):
				result.append(id)
	return result
