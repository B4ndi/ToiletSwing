extends RefCounted
## Offline, claimed-day rewards. A quote never writes; the course-win transaction
## commits its proposed ledger together with the earned-coin wallet or neither.

const COINS_PER_DAY := 20
const BONUS_COINS := 60
const DAYS_PER_BONUS := 7
const SECONDS_PER_DAY := 86_400
# Keep damaged stamps/counters within integral Gregorian UTC dates (year 9999).
const MAX_DAY := 2_932_896
const NEVER := -1

static func sanitize(raw: Variant) -> Dictionary:
	var stamp := NEVER
	var claims := 0
	if raw is Dictionary:
		var stored_day: Variant = raw.get("last_day", NEVER)
		if stored_day is int and stored_day >= 0:
			stamp = mini(stored_day, MAX_DAY)
		var stored_claims: Variant = raw.get("claims", 0)
		if stamp != NEVER and stored_claims is int:
			# A broken count must not erase a valid anti-repeat stamp. The number
			# of distinct claims cannot exceed the elapsed days since the epoch.
			claims = clampi(stored_claims, 0, stamp + 1)
	return {"last_day": stamp, "claims": claims}

static func day_from_unix(unix_seconds: float) -> int:
	if not is_finite(unix_seconds) or unix_seconds < 0.0 \
			or unix_seconds >= float((MAX_DAY + 1) * SECONDS_PER_DAY):
		return NEVER
	# Discard fractions before dividing, so floating-point rounding close
	# to midnight cannot advance the calendar day.
	@warning_ignore("integer_division")
	return floori(unix_seconds) / SECONDS_PER_DAY

static func today() -> int:
	# Unix time is already UTC. Local timezone, DST and travel are irrelevant.
	return day_from_unix(Time.get_unix_time_from_system())

static func quote(raw: Variant, day: int) -> Dictionary:
	var ledger := sanitize(raw)
	var stamp: int = ledger.last_day
	var claims: int = ledger.claims
	var status: StringName = &"ready"
	var coins := 0
	if day < 0 or day > MAX_DAY or day < stamp:
		status = &"clock"
	elif day == stamp:
		status = &"claimed"
	else:
		var next_claim := claims + 1
		coins = COINS_PER_DAY + (BONUS_COINS if next_claim % DAYS_PER_BONUS == 0 else 0)
		ledger = {"last_day": day, "claims": next_claim}
	return {
		"eligible": status == &"ready",
		"coins": coins,
		"claims": claims,
		"last_day": stamp,
		"state": ledger,
		"status": status,
	}
