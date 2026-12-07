extends SceneTree

const Reward := preload("res://SkinReward.gd")
const VisualWheel := preload("res://SkinRewardWheel.gd")
var failed := 0
var checks := 0

func check(pass_check: bool, text: String) -> void:
	checks += 1
	if not pass_check:
		failed += 1
		push_error(text)

func _initialize() -> void:
	var ids: Array = []
	for item in Reward.entries():
		check(not item.id in ids and item.kind in ["rider", "toilet"], "valid, unique cosmetic id")
		ids.append(item.id)
	check(ids.size() == 37 and Reward.entries("rider").size() == 19 and Reward.entries("toilet").size() == 18, "all original and locker cosmetics present")
	var starter: Array = ["Original", "Ocean", "Classic"]
	var original := Reward.odds(starter)
	check(original.price == 120 and original.per_item.size() == 34, "34 earned-only prizes")
	for pair in [["common",45],["uncommon",28],["rare",16],["legendary",8],["royal_flush",3]]:
		check(is_equal_approx(original.per_tier[pair[0]], float(pair[1])), "initial odds for "+pair[0])
	check(Reward.legacy_credit({"cards":{"locker_r_pool_shift":2,"locker_t_last_roll":4},"wildcards":3}, starter)==168,
		"legacy card conversion credits saved fractions and one banked wildcard")
	check(Reward.legacy_credit({"cards":{"locker_r_pool_shift":-100,"unknown":100},"wildcards":10000},starter)==0,
		"no credit from invalid or unknown data")
	var rng := RandomNumberGenerator.new()
	rng.seed = 841
	var frequencies := {}
	for n in 12000:
		var draw := Reward.draw(starter, rng)
		var tier := String(draw.get("tier", ""))
		frequencies[tier] = int(frequencies.get(tier, 0)) + 1
	for tier in original.per_tier:
		var observed := float(frequencies.get(tier, 0)) / 120.0
		check(absf(observed - original.per_tier[tier]) < 1.5, "draw distribution matches published " + tier)
	for seed_value in 20:
		rng.seed = seed_value
		var owned := starter.duplicate()
		for remaining in range(34,0,-1):
			var odds := Reward.odds(owned)
			var sum := 0.0
			for value in odds.per_item.values(): sum += value
			check(is_equal_approx(sum,100.0) and odds.per_item.size() == remaining, "published item odds normalized among locked skins")
			var award := Reward.draw(owned, rng)
			check(odds.per_item.has(award.get("id","")) and not award.get("id","") in owned and award.get("odds") == odds,
				"draw is unique and uses the same odds shown to the player")
			owned.append(award.get("id",""))
		check(Reward.draw(owned,rng).is_empty() and Reward.odds(owned).per_item.is_empty(), "complete locker isn't charged")
	var wheel := VisualWheel.new()
	wheel.configure(original, Reward.entries())
	for slot in wheel.slots:
		var id: String = slot.id
		check(is_equal_approx((slot.b - slot.a) * 100.0 / TAU, original.per_item[id]), "notch arc matches odds")
		check(wheel.start_reveal(id), "known prize can be animated")
		wheel.skip_reveal()
		check(wheel.item_at_pointer() == id, "wheel actually stops on the saved prize notch")
	for id in original.per_item:
		var lone := ids.duplicate()
		lone.erase(id)
		wheel.configure(Reward.odds(lone), Reward.entries())
		check(wheel.slots.size() == 1 and wheel.start_reveal(id), "last skin still rotates correctly")
		wheel.skip_reveal()
		check(wheel.item_at_pointer() == id, "last remaining skin occupies the whole dial")
	wheel.free()
	print("Full skin wheel: ", checks, " checks, ", failed, " failures")
	quit(0 if failed == 0 else 1)
