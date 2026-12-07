extends RefCounted
## Single source of truth for the full-skin wheel, preview and odds sheet.
## All values are cosmetic; rolling has no access to a save or a wallet.

const Catalog := preload("res://SkinCatalog.gd")
const PRICE := 120
const WEIGHTS := {"common":45, "uncommon":28, "rare":16, "legendary":8, "royal_flush":3}
const LEGACY_THRESHOLDS := {"common":3, "uncommon":4, "rare":6, "legendary":9, "royal_flush":10}
const STARTERS := ["Original", "Ocean", "Classic"]
const ANIMATED_LEGACY := ["Afterburn", "Glitch", "UFO Loo", "Disco Bowl"]

# Existing save keys stay literal: e.g. owning "Duck Pond" before the update
# means owning the same Duck Pond after it. First two rider tints are starters.
const LEGACY := [
	["Original","rider","common","#d91c1f","#efbc73","Shitter's original red getup."],
	["Ocean","rider","common","#277fc0","#eff2d4","The other starting colour: pool blue."],
	["Mint","rider","common","#32bda2","#e9f5cd","Cool mint from head to toe."],
	["Plum","rider","common","#9851ae","#f1bca8","A deep plum paint job."],
	["Pearl","rider","rare","#f5e1ab","#d4b68d","A warm, pearly finish."],
	["Road Cone","rider","uncommon","#e87529","#f3dfbc","High-visibility orange. Hard to miss."],
	["Frostbite","rider","rare","#87c9ec","#edf1e9","Pale blue and frosted trim."],
	["Afterburn","rider","legendary","#6d2e25","#ef8755","Ember paint leaves sparks in its wake."],
	["Glitch","rider","legendary","#266268","#d487c1","Scan bands and a trail of glitch pixels."],
	["Classic","toilet","common","#e8dfc5","#57978f","The original porcelain ride."],
	["Golden Throne","toilet","uncommon","#e8b63e","#f3d888","A crowned cistern in solid gold colours."],
	["Duck Pond","toilet","uncommon","#8adbe5","#ffdd4e","Comes with one very small passenger."],
	["Portable Loo","toilet","common","#2873b6","#eadc9b","Blue site cabin with a tiny back door."],
	["Porcelain Pop","toilet","common","#edb9a9","#c45d58","Peach porcelain, a coral rim and a cream pedestal."],
	["Marble Throne","toilet","rare","#d6d1be","#c4a46e","Veined stone and a brass rim."],
	["UFO Loo","toilet","legendary","#829fa5","#91c3bb","Orbiting lights around a saucer rim."],
	["Disco Bowl","toilet","legendary","#454050","#c5b6ba","Coloured tiles chase around the bowl."]
]

static func _legacy_entry(row: Array) -> Dictionary:
	return {"id":row[0], "name":row[0], "kind":row[1], "tier":row[2], "base":Color(row[3]),
		"accent":Color(row[4]), "trim":Color("#f5edcf"), "blurb":row[5],
		"animated":row[0] in ANIMATED_LEGACY, "starter":row[0] in STARTERS}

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

static func _remaining(owned: Array) -> Dictionary:
	var buckets := {}
	for tier: String in Catalog.TIERS:
		buckets[tier] = []
	for row: Dictionary in entries():
		if not row.starter and not row.id in owned:
			buckets[row.tier].append(row.id)
	return buckets

static func _odds(buckets: Dictionary) -> Dictionary:
	var total := 0
	for tier: String in Catalog.TIERS:
		if not buckets[tier].is_empty():
			total += int(WEIGHTS[tier])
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
	var total := 0
	for tier: String in Catalog.TIERS:
		if not buckets[tier].is_empty():
			total += int(WEIGHTS[tier])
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
			var old_entry := Catalog.lookup(id)
			if old_entry.is_empty():
				continue
			var needed: int = LEGACY_THRESHOLDS[old_entry.tier]
			var count: int = cards[id]
			if count > 0 and count < needed:
				@warning_ignore("integer_division")
				thirds += count * (PRICE * 3 / needed)
	@warning_ignore("integer_division")
	return (thirds + 2) / 3
