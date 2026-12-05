extends RefCounted
## Separates coins earned in play from coins credited through App Store packs.
## Old packs never expire or disappear, but cannot pay for random rewards.

static func from_career(data: ConfigFile, wallet: int, old_receipts: Array) -> int:
	# Old saves did not track the source of each coin. A persisted purchase
	# means the remaining balance could include paid coins; don't relabel it.
	var old_eligible := wallet if old_receipts.is_empty() else 0
	var candidate: Variant = data.get_value("player", "earned_coins", old_eligible)
	if not candidate is int or candidate < 0:
		return 0
	return clampi(candidate, 0, maxi(0, wallet))

static func after_standard_spend(earned: int, remainder: int) -> int:
	# Deterministic purchases spend coin-pack credits before earned coins.
	return clampi(earned, 0, maxi(0, remainder))

static func can_open(earned: int, wallet: int, price: int) -> bool:
	return price > 0 and earned >= price and wallet >= price and earned <= wallet
