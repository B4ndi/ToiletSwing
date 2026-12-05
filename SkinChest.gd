extends RefCounted
## Pure collection progression. No wallet, save, scene, purchase or gameplay access.
## The caller commits the returned state + ownership + earned-coin debit TOGETHER.
## Both random slots sample the full fixed pool, with replacement, even after an unlock.

const CHEST_PRICE := 120
const RANDOM_DRAWS := 2
const DUPLICATES_PER_CARD := 3
const ITEMS_PER_TIER := 4
const TIERS := ["common", "uncommon", "rare", "legendary", "royal_flush"]
const TIER_WEIGHTS := {"common": 45, "uncommon": 28, "rare": 16, "legendary": 8, "royal_flush": 3}
const THRESHOLDS := {"common": 3, "uncommon": 4, "rare": 6, "legendary": 9, "royal_flush": 10}
# A brand-new locker has only 128 card slots. Each chest advances the selected
# skin at least once, so a player can never have earned >256 duplicate tickets.
const MAX_SAVABLE_TICKETS := 256

static func odds(catalog: Array) -> Dictionary:
	var pool := _prepare(catalog)
	var result := {"ok": false, "error": "catalog_invalid", "per_tier": {}, "per_item": {},
		"focus_percent": 0.0, "draws": 0}
	if pool.is_empty():
		return result
	result.ok = true
	result.error = ""
	result.draws = RANDOM_DRAWS
	result.focus_percent = 100.0
	for tier in TIERS:
		result.per_tier[tier] = float(TIER_WEIGHTS[tier])
		for id in pool.buckets[tier]:
			# Percent per independent slot, NOT per chest / per two-slot group.
			result.per_item[id] = float(TIER_WEIGHTS[tier]) / pool.buckets[tier].size()
	return result

## Missing or malformed fields do not grant skins or tickets. Previously owned
## legacy looks can appear in owned; they are not part of the random pool.
static func normalize(raw: Variant, catalog: Array, owned: Array) -> Dictionary:
	return _normalize(raw, _prepare(catalog), _owned_set(owned))

## Pay once in the caller, only on success. All other inputs are unmodified,
## apart from advancing the supplied generator on a successful open.
static func open_chest(raw: Variant, focus_id: String, catalog: Array, owned: Array,
		rng: RandomNumberGenerator) -> Dictionary:
	var pool := _prepare(catalog)
	var owned_set := _owned_set(owned)
	var error := _focus_error(pool, owned_set, focus_id)
	if not error.is_empty():
		return _failure(raw, error)
	if rng == null:
		return _failure(raw, "no_rng")
	var result := _success(_normalize(raw, pool, owned_set), CHEST_PRICE)
	# The advertised guaranteed card is always granted BEFORE random cards.
	# A near-complete focus cannot be "stolen" by a random pull.
	_apply(result, owned_set, pool, focus_id, "focus")
	for draw in range(RANDOM_DRAWS):
		var tier := _tier_for_roll(rng.randi_range(0, 99))
		var candidates: Array = pool.buckets[tier]
		var card_id: String = candidates[rng.randi_range(0, candidates.size() - 1)]
		_apply(result, owned_set, pool, card_id, "random")
	return result

## No hidden conversion. A player can bank tickets and deliberately spend
## exactly three on one card of ANY still-locked skin, including Royal Flush.
static func redeem_wildcard(raw: Variant, focus_id: String, catalog: Array, owned: Array) -> Dictionary:
	var pool := _prepare(catalog)
	var owned_set := _owned_set(owned)
	var error := _focus_error(pool, owned_set, focus_id)
	if not error.is_empty():
		return _failure(raw, error)
	var state := _normalize(raw, pool, owned_set)
	if state.wildcards < DUPLICATES_PER_CARD:
		return _failure(raw, "not_enough_wildcards")
	state.wildcards -= DUPLICATES_PER_CARD
	var result := _success(state, 0)
	_apply(result, owned_set, pool, focus_id, "wildcard")
	return result

static func _prepare(catalog: Array) -> Dictionary:
	# Refuse to sell a partial/malformed pool instead of silently changing odds.
	var by_id := {}
	var buckets := {}
	for tier in TIERS:
		buckets[tier] = []
	for row in catalog:
		if not row is Dictionary or not row.get("id") is String or not row.get("tier") is String:
			return {}
		var id: String = row.id
		var tier: String = row.tier
		if id.is_empty() or id != id.strip_edges() or by_id.has(id) or not buckets.has(tier):
			return {}
		by_id[id] = tier
		buckets[tier].append(id)
	for tier in TIERS:
		if buckets[tier].size() != ITEMS_PER_TIER:
			return {}
		# Stable seed behavior even if a menu reorders its collection view.
		buckets[tier].sort()
	return {"by_id": by_id, "buckets": buckets}

static func _owned_set(owned: Array) -> Dictionary:
	var result := {}
	for item in owned:
		if item is String or item is StringName:
			result[String(item)] = true
	return result

static func _focus_error(pool: Dictionary, owned_set: Dictionary, focus_id: String) -> String:
	if pool.is_empty():
		return "catalog_invalid"
	if not pool.by_id.has(focus_id) or owned_set.has(focus_id):
		for id in pool.by_id:
			if not owned_set.has(id):
				return "already_owned" if owned_set.has(focus_id) and pool.by_id.has(focus_id) else "unknown_focus"
		return "collection_complete"
	return ""

static func _normalize(raw: Variant, pool: Dictionary, owned_set: Dictionary) -> Dictionary:
	var state := {"cards": {}, "wildcards": 0}
	if not raw is Dictionary:
		return state
	var tickets: Variant = raw.get("wildcards", 0)
	if tickets is int and tickets >= 0 and tickets <= MAX_SAVABLE_TICKETS:
		state.wildcards = tickets
	var cards: Variant = raw.get("cards")
	if not cards is Dictionary:
		return state
	for key in cards:
		if not (key is String or key is StringName) or not cards[key] is int or cards[key] <= 0:
			continue
		var id := String(key)
		if owned_set.has(id):
			continue
		if pool.is_empty():
			# A missing content pool must not wipe otherwise valid saved progress.
			state.cards[id] = cards[key]
		elif pool.by_id.has(id):
			var needed: int = THRESHOLDS[pool.by_id[id]]
			# Ownership is authoritative; never grant an unlock from corrupt data.
			state.cards[id] = mini(cards[key], needed - 1)
	return state

static func _tier_for_roll(roll: int) -> String:
	var upper := 0
	for tier in TIERS:
		upper += int(TIER_WEIGHTS[tier])
		if roll < upper:
			return tier
	return TIERS.back() # rng.randi_range(0, 99) never reaches this guard.

static func _apply(result: Dictionary, owned_set: Dictionary, pool: Dictionary,
		id: String, source: String) -> void:
	var state: Dictionary = result.state
	var tier: String = pool.by_id[id]
	var needed: int = THRESHOLDS[tier]
	var count := needed
	var outcome := "duplicate"
	var delta := 1
	if owned_set.has(id):
		state.wildcards += 1
	else:
		count = int(state.cards.get(id, 0)) + 1
		delta = -DUPLICATES_PER_CARD if source == "wildcard" else 0
		if count == needed:
			owned_set[id] = true
			result.unlocked.append(id)
			state.cards.erase(id)
			outcome = "unlock"
		else:
			state.cards[id] = count
			outcome = "card"
	result.awards.append({"id": id, "tier": tier, "source": source, "result": outcome,
		"cards": count, "needed": needed, "ticket_delta": delta, "wildcards": state.wildcards})

static func _success(state: Dictionary, price: int) -> Dictionary:
	return {"ok": true, "error": "", "state": state, "awards": [], "unlocked": [], "price": price}

static func _failure(raw: Variant, error: String) -> Dictionary:
	# Errors have no charge or awards. A caller that inspects state on failure
	# sees a detached snapshot, not its live save or a silently reset collection.
	var unchanged: Dictionary = raw.duplicate(true) if raw is Dictionary else {"cards": {}, "wildcards": 0}
	return {"ok": false, "error": error, "state": unchanged, "awards": [], "unlocked": [], "price": 0}
