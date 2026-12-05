extends SceneTree
const Chest := preload("res://SkinChest.gd")

var checks := 0
var failures := 0

func _initialize() -> void:
	var catalog := _fixture()
	_odds_and_pool(catalog)
	_normalization(catalog)
	_failure_paths(catalog)
	_duplicate_and_redeem(catalog)
	_guaranteed_progress(catalog)
	_sampling(catalog)
	_complete_collections(catalog)
	print("Skin chest: ", checks, " assertions, ", failures, " failure(s).")
	quit(0 if failures == 0 else 1)

func _check(condition: bool, description: String) -> void:
	checks += 1
	if not condition:
		failures += 1
		if failures <= 15:
			push_error(description)

func _fixture() -> Array:
	var catalog: Array = []
	for tier in ["common", "uncommon", "rare", "legendary", "royal_flush"]:
		for i in range(4):
			catalog.append({"id": "%s_%d" % [tier, i], "tier": tier, "kind": "rider" if i < 2 else "toilet"})
	return catalog

func _rng(seed_value: int) -> RandomNumberGenerator:
	var generator := RandomNumberGenerator.new()
	generator.seed = seed_value
	return generator

func _odds_and_pool(catalog: Array) -> void:
	var offer := Chest.odds(catalog)
	_check(offer.ok and offer.focus_percent == 100.0 and offer.draws == 2, "Two random slots, one guaranteed focus")
	var expected := {"common": 45.0, "uncommon": 28.0, "rare": 16.0, "legendary": 8.0, "royal_flush": 3.0}
	_check(offer.per_tier == expected, "Published tier chances")
	_check(offer.per_item.size() == 20, "Publish all 20 per-item chances")
	var total := 0.0
	for row in catalog:
		var pct: float = offer.per_item[row.id]
		total += pct
		_check(pct == expected[row.tier] / 4.0, "%s chance" % row.id)
	_check(total == 100.0, "Item probabilities sum to 100 per independent random slot")
	var buckets := {}
	for roll_value in range(100):
		var tier: String = Chest._tier_for_roll(roll_value)
		buckets[tier] = int(buckets.get(tier, 0)) + 1
	for tier in expected:
		_check(float(buckets.get(tier, 0)) == expected[tier], "Every integer in %s random bucket accounted for" % tier)
	var reversed := catalog.duplicate(true)
	reversed.reverse()
	_check(Chest.odds(reversed) == offer, "Catalog UI order cannot affect odds")
	var r1 := Chest.open_chest({}, "common_0", catalog, [], _rng(117))
	var r2 := Chest.open_chest({}, "common_0", reversed, [], _rng(117))
	_check(r1 == r2, "Identical seeded openings independent of catalog UI sort")
	_check(Chest.odds(catalog) == offer, "Odds not personalized for progress or ownership")

func _normalization(catalog: Array) -> void:
	var raw := {"cards": {"common_0": 2, "rare_1": 3, "royal_flush_3": 5000, "unknown": 2,
		"rare_2": -2, "common_2": true, "uncommon_2": 2.0, "common_3": "2", "rare_0": 0,
		"legacy_display_name": 1, 17: 22}, "wildcards": 4, "old_field": 42}
	var before := raw.duplicate(true)
	var cleaned := Chest.normalize(raw, catalog, ["rare_1", "legacy_display_name"])
	_check(cleaned == {"cards": {"common_0": 2, "royal_flush_3": 9}, "wildcards": 4}, "Preserve good progress; remove owned and invalid counts; no automatic grants")
	_check(Chest.normalize(cleaned, catalog, []) == cleaned, "Canonical state is idempotent")
	cleaned.cards["common_0"] = 1
	_check(raw == before, "Normalized result is detached from the source")
	var empty := {"cards": {}, "wildcards": 0}
	for damaged in [null, 41, "oops", {}, {"cards": []}, {"wildcards": true},
			{"wildcards": -8}, {"wildcards": 3.5}, {"wildcards": "3"}, {"wildcards": 9223372036854775807}]:
		_check(Chest.normalize(damaged, catalog, []) == empty, "Missing/damaged save recovery: " + str(damaged))
	_check(Chest.normalize({"cards": {"common_3": 2}, "wildcards": 2}, [], []) ==
		{"cards": {"common_3": 2}, "wildcards": 2}, "Unavailable pool must not erase save")
	var repaired := Chest.open_chest(null, "common_3", catalog, [], _rng(8))
	_check(repaired.ok and repaired.awards[0].cards == 1, "Missing first-run state is playable")

func _failure_paths(catalog: Array) -> void:
	var raw := {"cards": {"common_1": 1}, "wildcards": 2}
	var backed := raw.duplicate(true)
	var generator := _rng(900)
	var initial_rng_state := generator.state
	var all_owned: Array = []
	for row in catalog:
		all_owned.append(row.id)
	var bad_duplicate := catalog.duplicate(true)
	bad_duplicate[1].id = bad_duplicate[0].id
	var truncated := catalog.duplicate(true)
	truncated.pop_back()
	var bad_row := catalog.duplicate(true)
	bad_row[1] = 42
	var blank := catalog.duplicate(true)
	blank[1].id = " "
	var unknown_tier := catalog.duplicate(true)
	unknown_tier[2].tier = "manufactured"
	for bad_pool in [[], truncated, bad_duplicate, bad_row, blank, unknown_tier]:
		_check(not Chest.odds(bad_pool).ok, "Never advertise malformed pool")
		var out := Chest.open_chest(raw, "common_0", bad_pool, [], generator)
		_assert_failure(out, "catalog_invalid", raw)
	_assert_failure(Chest.open_chest(raw, "gone", catalog, [], generator), "unknown_focus", raw)
	_assert_failure(Chest.open_chest(raw, "common_0", catalog, ["common_0"], generator), "already_owned", raw)
	_assert_failure(Chest.open_chest(raw, "common_0", catalog, all_owned, generator), "collection_complete", raw)
	_assert_failure(Chest.open_chest(raw, "", catalog, all_owned, generator), "collection_complete", raw)
	_assert_failure(Chest.open_chest(raw, "common_0", catalog, [], null), "no_rng", raw)
	_assert_failure(Chest.redeem_wildcard(raw, "common_0", catalog, []), "not_enough_wildcards", raw)
	_assert_failure(Chest.redeem_wildcard(raw, "common_0", catalog, all_owned), "collection_complete", raw)
	_check(initial_rng_state == generator.state and raw == backed, "Failed operations neither reroll nor change input")
	var failed := Chest.open_chest(raw, "unknown", catalog, [], generator)
	failed.state.cards.clear()
	_check(raw == backed, "Error results return a detached, unchanged snapshot")

func _assert_failure(out: Dictionary, expected: String, original: Dictionary) -> void:
	_check(not out.ok and out.error == expected and out.price == 0 and out.awards.is_empty()
		and out.unlocked.is_empty() and out.state == original, "Failed/no spend/no grants: " + expected)

func _duplicate_and_redeem(catalog: Array) -> void:
	# Find a deterministic seed that rolls the same common card twice, a valid
	# independent-with-replacement outcome. The assertions then use the real RNG.
	var repeat_seed := -1
	for n in range(2500):
		var probe := Chest.open_chest({}, "rare_3", catalog, [], _rng(n))
		if probe.awards[1].id == "common_0" and probe.awards[2].id == "common_0":
			repeat_seed = n
			break
	_check(repeat_seed >= 0, "Seeded repeated random item found")
	if repeat_seed < 0:
		return
	var raw := {"cards": {"common_0": 2}, "wildcards": 1}
	var backup := raw.duplicate(true)
	var known := ["legacy name"]
	var result := Chest.open_chest(raw, "common_0", catalog, known, _rng(repeat_seed))
	_check(result.ok and result.price == 120 and result.awards.size() == 3, "One chest quote and exactly three reveals")
	_check(result.unlocked == ["common_0"] and not result.state.cards.has("common_0"), "Same-chest threshold unlock only once")
	_check(result.awards[0].source == "focus" and result.awards[0].result == "unlock"
		and result.awards[0].cards == 3 and result.awards[0].needed == 3, "Exact target gets its guaranteed card first")
	for i in [1, 2]:
		var award: Dictionary = result.awards[i]
		_check(award.source == "random" and award.result == "duplicate" and award.id == "common_0"
			and award.wildcards == 1 + i and award.ticket_delta == 1, "Visible ticket per post-unlock duplicate, no reroll")
	_check(result.state.wildcards == 3 and raw == backup and known == ["legacy name"], "No implicit exchange or mutation")
	var redeemed := Chest.redeem_wildcard(result.state, "royal_flush_2", catalog, ["common_0"])
	_check(redeemed.ok and redeemed.price == 0 and redeemed.awards.size() == 1
		and redeemed.state.wildcards == 0 and redeemed.state.cards == {"royal_flush_2": 1}, "Exactly three tickets buy one exact top-tier card")
	_check(redeemed.awards[0].source == "wildcard" and redeemed.awards[0].ticket_delta == -3
		and result.state.wildcards == 3, "Visible exchange and no input mutation")
	_assert_failure(Chest.redeem_wildcard(redeemed.state, "rare_0", catalog, []), "not_enough_wildcards", redeemed.state)
	var redraw := Chest.open_chest(raw, "rare_0", catalog, [], _rng(repeat_seed))
	_check(redraw.unlocked == ["common_0"] and redraw.awards[1].result == "unlock"
		and redraw.awards[2].result == "duplicate", "Second random draw respects first random unlock")
	var three := Chest.open_chest({}, "common_0", catalog, [], _rng(repeat_seed))
	_check(three.unlocked == ["common_0"] and three.awards[0].cards == 1 and three.awards[1].cards == 2
		and three.awards[2].result == "unlock" and three.state.wildcards == 0, "Three copies of unowned skin are progress, not tickets")
	var wildcard_unlock := Chest.redeem_wildcard({"cards": {"royal_flush_0": 9}, "wildcards": 7},
		"royal_flush_0", catalog, [])
	_check(wildcard_unlock.unlocked == ["royal_flush_0"] and wildcard_unlock.state == {"cards": {}, "wildcards": 4}
		and wildcard_unlock.awards[0].result == "unlock", "Redeem can finish a target and preserve leftover tickets")
	_assert_failure(Chest.redeem_wildcard(wildcard_unlock.state, "royal_flush_0", catalog,
		wildcard_unlock.unlocked), "already_owned", wildcard_unlock.state)

func _guaranteed_progress(catalog: Array) -> void:
	var need := [3, 4, 6, 9, 10]
	for idx in range(Chest.TIERS.size()):
		var focus: String = Chest.TIERS[idx] + "_3"
		var seed_without_focus := -1
		for n in range(30):
			var trial := Chest.open_chest({}, focus, catalog, [], _rng(n))
			if trial.awards[1].id != focus and trial.awards[2].id != focus:
				seed_without_focus = n
				break
		_check(seed_without_focus >= 0, "Worst-case seed for " + focus)
		var state := {}
		var owned: Array = []
		for n in range(need[idx]):
			var result := Chest.open_chest(state, focus, catalog, owned, _rng(seed_without_focus))
			_check(result.ok and result.awards[0].id == focus and result.awards[0].cards == n + 1,
				"No bad-luck reset, focused card " + str(n + 1))
			state = result.state
			owned.append_array(result.unlocked)
			_check(owned.has(focus) == (n == need[idx] - 1), "Guaranteed threshold " + focus)
	var a := Chest.open_chest({}, "common_0", catalog, [], _rng(911))
	var b := Chest.open_chest(a.state, "royal_flush_3", catalog, a.unlocked, _rng(419))
	_check(b.ok and (b.state.cards.get("common_0", 0) >= a.state.cards.get("common_0", 0)
		or b.unlocked.has("common_0")), "Changing focus never abandons earned progress")

func _sampling(catalog: Array) -> void:
	var generator := _rng(3213491)
	var offer := Chest.odds(catalog)
	var seen := {}
	const CHESTS := 4000
	for n in range(CHESTS):
		var pull := Chest.open_chest({}, "common_0", catalog, [], generator)
		for i in [1, 2]:
			var id: String = pull.awards[i].id
			seen[id] = int(seen.get(id, 0)) + 1
	for id in offer.per_item:
		var observed := float(seen.get(id, 0)) * 100.0 / (CHESTS * 2)
		_check(absf(observed - float(offer.per_item[id])) < 1.5, "Seeded sample vs published odds: " + id)
	print("Odds: exhaustive 100 bucket edges; ", CHESTS * 2, " seeded random slots across 20 items.")

func _complete_collections(catalog: Array) -> void:
	var minimum := 999
	var maximum := 0
	for n in range(24):
		var generator := _rng(15571 + n)
		var state := {}
		var owned: Array = []
		var chests := 0
		var trades := 0
		var use_tickets := n % 2 == 0
		while owned.size() < catalog.size() and chests < 129:
			var focus: String = _next_focus(catalog, owned, n % 3)
			var result := Chest.open_chest(state, focus, catalog, owned, generator)
			if not result.ok:
				_check(false, "Unexpected purchase error: " + str(result.error))
				break
			state = result.state
			owned.append_array(result.unlocked)
			chests += 1
			while use_tickets and state.wildcards >= 3 and owned.size() < catalog.size():
				var wild := Chest.redeem_wildcard(state, _next_focus(catalog, owned, n % 3), catalog, owned)
				if not wild.ok:
					_check(false, "Unexpected redemption error: " + str(wild.error))
					break
				state = wild.state
				owned.append_array(wild.unlocked)
				trades += 1
			var awarded: int = state.wildcards + 2 * trades
			for row in catalog:
				if owned.has(row.id):
					awarded += int(Chest.THRESHOLDS[row.tier])
				else:
					awarded += int(state.cards.get(row.id, 0))
			_check(awarded == 3 * chests, "Every card and ticket accounted for across every purchase")
			_check(state == Chest.normalize(state.duplicate(true), catalog, owned), "Reloaded state exact each time")
		_check(owned.size() == 20 and state.cards.is_empty(), "Full progression; no duplicate ownership")
		_check(chests <= (77 if use_tickets else 128), "Worst-case completion bound")
		_assert_failure(Chest.open_chest(state, "", catalog, owned, generator), "collection_complete", state)
		minimum = mini(minimum, chests)
		maximum = maxi(maximum, chests)
	print("Progression: 24 complete seeded lockers, with and without ticket redemption (", minimum, "–", maximum, " chests).")

func _next_focus(catalog: Array, owned: Array, mode: int) -> String:
	for n in range(catalog.size()):
		var idx := n
		if mode == 1:
			idx = catalog.size() - n - 1
		elif mode == 2:
			idx = (n * 7) % catalog.size()
		var id: String = catalog[idx].id
		if not owned.has(id):
			return id
	return ""
