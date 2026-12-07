extends RefCounted
## Single source of truth for the full-skin wheel, preview and odds sheet.
## All values are cosmetic; rolling has no access to a save or a wallet.

const Catalog := preload("res://SkinCatalog.gd")
const PRICE := 500
const WEIGHTS := {"common":45, "uncommon":28, "rare":16, "legendary":8, "royal_flush":3}
const STARTERS := ["Original", "Ocean", "Classic"]
const ANIMATED_LEGACY := ["Pearl", "Frostbite", "Afterburn", "Glitch", "UFO Loo", "Disco Bowl"]
# Frozen to the only 20 IDs that ever had cards. A new skin, a renamed
# display label, or a changed tier must not create or change old credit.
const LEGACY_CARD_VALUE := 120 # Historical conversion, not the current spin price.
const LEGACY_CARD_THRESHOLDS := {
	"locker_r_pool_shift":3, "locker_r_night_janitor":3, "locker_t_number_two":3, "locker_t_terrazzo":3,
	"locker_r_slip_marshal":4, "locker_r_bellhop":4, "locker_t_taxi":4, "locker_t_diner":4,
	"locker_r_deep_diver":6, "locker_r_tape_deck":6, "locker_t_spin_cycle":6, "locker_t_koi_basin":6,
	"locker_r_arcade_champ":9, "locker_r_storm_chaser":9, "locker_t_boiler_room":9, "locker_t_moon_hopper":9,
	"locker_r_two_ply":10, "locker_r_plunger_paladin":10, "locker_t_crown_jewel":10, "locker_t_last_roll":10
}

# Existing save keys stay literal: e.g. owning "Duck Pond" before the update
# means owning the same Duck Pond after it. First two rider tints are starters.
const LEGACY := [
	["Original","rider","common","#d91c1f","#efbc73","Shitter's original red getup."],
	["Ocean","rider","common","#277fc0","#eff2d4","The other starting colour: pool blue."],
	["Mint","rider","common","#32bda2","#e9f5cd","A sprig of mint grows out of a candy-striped cap."],
	["Plum","rider","common","#9851ae","#f1bca8","A stemmed plum bowler with a little leaf and a spotted suit."],
	["Pearl","rider","rare","#f5e1ab","#d4b68d","A scallop-shell fascinator and a shifting pearly tide."],
	["Road Cone","rider","uncommon","#e87529","#f3dfbc","A real road cone and a high-vis hazard stripe."],
	["Frostbite","rider","rare","#87c9ec","#edf1e9","A fluffy trapper hat. Frost grows across the knit."],
	["Afterburn","rider","legendary","#6d2e25","#ef8755","A flame-crested pit helmet with rising ember bands."],
	["Glitch","rider","legendary","#266268","#d487c1","A rabbit-ear TV cap and crawling scanline checks."],
	["Classic","toilet","common","#e8dfc5","#57978f","The original porcelain ride."],
	["Golden Throne","toilet","uncommon","#e8b63e","#f3d888","A crowned cistern in solid gold colours."],
	["Duck Pond","toilet","uncommon","#8adbe5","#ffdd4e","Comes with one very small passenger."],
	["Portable Loo","toilet","common","#2873b6","#eadc9b","Blue site cabin with a tiny back door."],
	["Porcelain Pop","toilet","common","#edb9a9","#c45d58","Peach porcelain, a coral rim and a cream pedestal."],
	["Marble Throne","toilet","rare","#d6d1be","#c4a46e","Veined stone and a brass rim."],
	["UFO Loo","toilet","legendary","#829fa5","#91c3bb","Orbiting lights around a saucer rim."],
	["Disco Bowl","toilet","legendary","#454050","#c5b6ba","Coloured tiles chase around the bowl."]
]

static var _stock_buckets: Dictionary = {}

static func _legacy_entry(row: Array) -> Dictionary:
	return Catalog.with_previous_toilet_finish({"id":row[0], "name":row[0], "kind":row[1],
		"tier":row[2], "base":Color(row[3]), "accent":Color(row[4]), "trim":Color("#f5edcf"),
		"blurb":row[5], "animated":row[0] in ANIMATED_LEGACY, "starter":row[0] in STARTERS})

static func entries(kind: String = "") -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for row: Array in LEGACY:
		if kind.is_empty() or row[1] == kind:
			result.append(_legacy_entry(row))
	for row: Dictionary in Catalog.entries(kind):
		row["starter"] = false
		result.append(row)
	return result

static func lookup(id: String) -> Dictionary:
	for row: Array in LEGACY:
		if id == row[0]:
			return _legacy_entry(row)
	var entry := Catalog.lookup(id)
	if not entry.is_empty():
		entry["starter"] = false
	return entry

static func _stock() -> Dictionary:
	if _stock_buckets.is_empty():
		for tier: String in Catalog.TIERS:
			_stock_buckets[tier] = []
		for row: Dictionary in entries():
			if not row.starter:
				_stock_buckets[row.tier].append(row.id)
	return _stock_buckets

static func _remaining(owned: Array) -> Dictionary:
	var stock := _stock()
	# By ID, not a repeated scan of every owned skin for each candidate.
	var excluded := {}
	for id in owned:
		if id is String or id is StringName:
			excluded[String(id)] = true
	var buckets := {}
	for tier: String in Catalog.TIERS:
		var locked: Array[String] = []
		for id: String in stock[tier]:
			if not excluded.has(id):
				locked.append(id)
		buckets[tier] = locked
	return buckets

static func _total_weight(buckets: Dictionary) -> int:
	var total := 0
	for tier: String in Catalog.TIERS:
		if not buckets[tier].is_empty():
			total += int(WEIGHTS[tier])
	return total

static func _odds(buckets: Dictionary) -> Dictionary:
	var total := _total_weight(buckets)
	var by_tier := {}
	var by_item := {}
	for tier: String in Catalog.TIERS:
		var candidates: Array = buckets[tier]
		var pct := 0.0 if candidates.is_empty() else 100.0 * int(WEIGHTS[tier]) / total
		by_tier[tier] = pct
		for id: String in candidates:
			by_item[id] = pct / candidates.size()
	return {"price":PRICE, "per_tier":by_tier, "per_item":by_item}

static func odds(owned: Array) -> Dictionary:
	return _odds(_remaining(owned))

static func draw(owned: Array, rng: RandomNumberGenerator) -> Dictionary:
	if rng == null:
		return {}
	var buckets := _remaining(owned)
	var total := _total_weight(buckets)
	if total == 0:
		return {}
	var wedge := rng.randi_range(0, total - 1)
	for tier: String in Catalog.TIERS:
		var candidates: Array = buckets[tier]
		if candidates.is_empty():
			continue
		wedge -= int(WEIGHTS[tier])
		if wedge < 0:
			return {"id":candidates[rng.randi_range(0, candidates.size()-1)], "tier":tier,
				"odds":_odds(buckets)}
	return {}

## One old card = 120 / that skin's former card requirement. Three tickets
## formerly bought a card of ANY rarity; pay the highest such value (40).
## Thirds of a coin represent every possible fraction EXACTLY, including the
## 9-card Legendary and single tickets. Round the final sum up in the player's
## favour. Invalid counts are ignored, never clamped into a large refund.
static func legacy_credit(raw: Variant, owned: Array) -> int:
	if not raw is Dictionary:
		return 0
	var thirds := 0
	var tickets: Variant = raw.get("wildcards", 0)
	if tickets is int and tickets >= 0 and tickets <= 256:
		thirds = tickets * 40
	var cards: Variant = raw.get("cards")
	if cards is Dictionary:
		for id in cards:
			if not id is String or id in owned or not cards[id] is int:
				continue
			var needed := int(LEGACY_CARD_THRESHOLDS.get(id, 0))
			if needed == 0:
				continue
			var count: int = cards[id]
			if count > 0 and count < needed:
				@warning_ignore("integer_division")
				thirds += count * (LEGACY_CARD_VALUE * 3 / needed)
	@warning_ignore("integer_division")
	return (thirds + 2) / 3
