extends SceneTree

const Reward := preload("res://SkinReward.gd")
const Catalog := preload("res://SkinCatalog.gd")
const VisualWheel := preload("res://SkinRewardWheel.gd")
const STARTERS := ["Original", "Ocean", "Classic"]
const OLD_DIRECT := ["Mint", "Plum", "Pearl", "Road Cone", "Frostbite", "Afterburn", "Glitch",
	"Golden Throne", "Duck Pond", "Portable Loo", "Porcelain Pop", "Marble Throne", "UFO Loo", "Disco Bowl"]
const CARD_BADGES := {3:"common", 4:"uncommon", 6:"rare", 9:"legendary", 10:"royal_flush"}
const ORIGINAL_BADGES := {"common":45, "uncommon":28, "rare":16, "legendary":8, "royal_flush":3}
const POOL_SIZES := {"common":14, "uncommon":13, "rare":13, "legendary":14, "royal_flush":10}
const PRIZES := 64
var failed := 0
var checks := 0

func check(pass_check: bool, text: String) -> void:
	checks += 1
	if not pass_check:
		failed += 1
		push_error(text)

func _initialize() -> void:
	var ids: Array = []
	var entries := Reward.entries()
	for item in entries:
		check(not item.id in ids and item.kind in ["rider", "toilet"] and Catalog.TIERS.has(item.tier),
			"valid, unique cosmetic ID, category and tier: " + item.id)
		check(item.base is Color and item.accent is Color and item.trim is Color and item.animated is bool
			and not String(item.name).is_empty() and not String(item.blurb).is_empty(), "display metadata is usable: " + item.id)
		var moves: bool = item.tier != "common" if item.kind == "toilet" else item.tier in ["rare","legendary","royal_flush"]
		check(item.animated == moves, "preview requests frames for moving finishes only: " + item.id)
		check(Reward.lookup(item.id) == item and item.starter == (item.id in STARTERS), "lookup/starter parity: " + item.id)
		ids.append(item.id)
	check(ids.size() == 67 and Reward.entries("rider").size() == 34 and Reward.entries("toilet").size() == 33,
		"67 looks split 34 Shitter / 33 toilet")
	var veteran: Array = STARTERS + OLD_DIRECT + Reward.LEGACY_CARD_THRESHOLDS.keys()
	check(Reward.LEGACY_CARD_THRESHOLDS.size() == 20 and veteran.size() == 37, "the original 20 card IDs and 17 earlier IDs are frozen")
	for id in veteran:
		check(ids.has(id), "older ownership is still resolvable: " + id)
	for id in Reward.LEGACY_CARD_THRESHOLDS:
		var historical_tier := String(CARD_BADGES[Reward.LEGACY_CARD_THRESHOLDS[id]])
		check(Catalog.lookup(id).get("tier") == historical_tier, "old published rarity kept: " + id)
	for tier in Catalog.TIERS:
		for kind in ["rider","toilet"]:
			var matching := Catalog.entries(kind, tier)
			check(matching.size() == 5 and matching.filter(func(item): return not item.id in veteran).size() == 3,
				"two original + three new in " + tier + " " + kind)
			var prefix := "locker_r_" if kind == "rider" else "locker_t_"
			for item in matching:
				check(String(item.id).begins_with(prefix), "new/old crafted look keeps its slot namespace: " + item.id)
	var edited := Catalog.lookup("locker_r_pool_shift")
	edited["tier"] = "royal_flush"
	var edited_list := Catalog.entries("rider", "common")
	edited_list[0]["base"] = Color.PINK
	check(Catalog.lookup("locker_r_pool_shift").tier == "common" and Catalog.lookup("locker_r_pool_shift").base != Color.PINK,
		"catalog lookups cannot mutate another consumer's shared metadata")

	var original := Reward.odds(STARTERS)
	var returning := Reward.odds(veteran)
	check(original.price == 500 and original.per_item.size() == PRIZES and original == Reward.odds([]),
		"500 coins for one of 64 earned-only prizes; the three starters never enter the pool")
	check(returning.per_item.size() == 30 and returning.per_tier == original.per_tier, "a completed old collection can roll all 30 new looks at unchanged tier odds")
	var tier_counts := {}
	for id in original.per_item:
		var key := String(Reward.lookup(id).tier)
		tier_counts[key] = int(tier_counts.get(key,0)) + 1
		check(is_equal_approx(original.per_item[id],float(ORIGINAL_BADGES[key]) / POOL_SIZES[key]), "exact item odds for " + id)
	check(tier_counts == POOL_SIZES, "base buckets span 14 common, 13 uncommon, 13 rare, 14 legendary, 10 Royal Flush")
	for tier in Catalog.TIERS:
		check(is_equal_approx(original.per_tier[tier], float(ORIGINAL_BADGES[tier])), "initial odds for " + tier)
	var only_non_common := Reward.odds(STARTERS + entries.filter(func(item): return item.tier == "common").map(func(item): return item.id))
	check(only_non_common.per_tier.common == 0.0 and is_equal_approx(only_non_common.per_tier.uncommon, 2800.0 / 55.0),
		"rarity weights renormalize immediately when a tier is complete")

	check(Reward.legacy_credit({"cards":{"locker_r_pool_shift":2,"locker_t_last_roll":4},"wildcards":3}, STARTERS)==168,
		"legacy card conversion credits saved fractions and one banked wildcard")
	check(Reward.legacy_credit({"cards":{"locker_r_pool_shift":-100,"unknown":100},"wildcards":10000}, STARTERS)==0,
		"no credit from invalid or unknown data")
	for id in ids:
		var expected := ceili(120.0 / int(Reward.LEGACY_CARD_THRESHOLDS[id])) if Reward.LEGACY_CARD_THRESHOLDS.has(id) else 0
		check(Reward.legacy_credit({"cards": {id:1}}, STARTERS) == expected, "legacy credit is strictly limited to card-era IDs: " + id)
		check(Reward.legacy_credit({"cards": {id:1}}, STARTERS+[id]) == 0, "previously owned skin cannot receive legacy credit: " + id)

	var rng := RandomNumberGenerator.new()
	rng.seed = 841
	var frequencies := {}
	for n in 12000:
		var draw := Reward.draw(STARTERS, rng)
		var tier := String(draw.get("tier", ""))
		frequencies[tier] = int(frequencies.get(tier, 0)) + 1
	for tier in original.per_tier:
		var observed := float(frequencies.get(tier, 0)) / 120.0
		check(absf(observed - original.per_tier[tier]) < 1.5, "draw distribution matches published " + tier)
	for seed_value in 20:
		rng.seed = seed_value
		var owned := STARTERS.duplicate()
		for remaining in range(PRIZES,0,-1):
			var odds := Reward.odds(owned)
			var sum := 0.0
			for value in odds.per_item.values(): sum += value
			check(is_equal_approx(sum,100.0) and odds.per_item.size() == remaining, "published item odds normalized among locked skins")
			var award := Reward.draw(owned, rng)
			check(odds.per_item.has(award.get("id","")) and not award.get("id","") in owned and award.get("odds") == odds,
				"draw is unique and uses the same odds shown to the player")
			owned.append(award.get("id",""))
		check(Reward.draw(owned,rng).is_empty() and Reward.odds(owned).per_item.is_empty(), "complete locker isn't charged")
	var returning_owned := veteran.duplicate()
	rng.seed = 1703
	for i in 30:
		var award := Reward.draw(returning_owned, rng)
		check(not award.is_empty() and not award.get("id") in returning_owned, "old collection draws a new look #" + str(i+1))
		returning_owned.append(award.get("id"))
	check(Reward.odds(returning_owned).per_item.is_empty(), "old collector exhausts this wave after exactly 30 spins")
	var wheel := VisualWheel.new()
	wheel.configure(original, entries)
	check(wheel.slots.size() == PRIZES, "the fresh visual wheel can land on every eligible look")
	for slot in wheel.slots:
		var id: String = slot.id
		check(is_equal_approx((slot.b - slot.a) * 100.0 / TAU, original.per_item[id]), "notch arc matches odds")
		check(wheel.start_reveal(id), "known prize can be animated")
		wheel.skip_reveal()
		check(wheel.item_at_pointer() == id, "wheel actually stops on the saved prize notch")
	for id in original.per_item:
		var lone := ids.duplicate()
		lone.erase(id)
		wheel.configure(Reward.odds(lone), entries)
		check(wheel.slots.size() == 1 and wheel.start_reveal(id), "last skin still rotates correctly")
		wheel.skip_reveal()
		check(wheel.item_at_pointer() == id, "last remaining skin occupies the whole dial")
	wheel.free()
	print("Full skin wheel: ", checks, " checks, ", failed, " failures")
	quit(0 if failed == 0 else 1)
