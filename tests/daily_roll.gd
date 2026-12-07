extends SceneTree
## Pure state-machine, persistence-format and two portrait read-only card probes.
## Run: godot --headless --script res://tests/daily_roll.gd

const Daily := preload("res://DailyRoll.gd")
const Card := preload("res://DailyRollCard.gd")
const EPOCH := 20_000
var checks := 0
var failures := 0

class ViewGame:
	var reward: Dictionary
	var reads := 0

	func daily_reward_quote() -> Dictionary:
		reads += 1
		return reward

class ViewMenu:
	var game := ViewGame.new()

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	_test_utc_days()
	_test_claims()
	_test_malformed()
	await _test_cards(Vector2i(375, 667), 253.0)
	await _test_cards(Vector2i(390, 844), 300.0)
	print("Daily Roll: %d/%d checks" % [checks - failures, checks])
	quit(0 if failures == 0 else 1)

func check(condition: bool, label: String) -> void:
	checks += 1
	if not condition:
		failures += 1
		push_error(label)

func _test_utc_days() -> void:
	check(Daily.day_from_unix(0.0) == 0, "UTC epoch begins on day zero")
	check(Daily.day_from_unix(86_399.999) == 0, "last instant before midnight")
	check(Daily.day_from_unix(86_400.0) == 1, "new UTC day at midnight")
	check(Daily.day_from_unix(86_400.001) == 1, "first instant after midnight")
	# March timezone-offset changes have no impact on UTC flooring.
	check(Daily.day_from_unix(Time.get_unix_time_from_datetime_string("2026-03-29T00:00:00")) ==
		Daily.day_from_unix(Time.get_unix_time_from_datetime_string("2026-03-29T23:59:59")), "same UTC spring-DST day")
	check(Daily.day_from_unix(Time.get_unix_time_from_datetime_string("2026-10-25T00:00:00")) ==
		Daily.day_from_unix(Time.get_unix_time_from_datetime_string("2026-10-25T23:59:59")), "same UTC autumn-DST day")
	var end := float((Daily.MAX_DAY + 1) * Daily.SECONDS_PER_DAY)
	check(Daily.day_from_unix(end - 0.00003) == Daily.MAX_DAY and Daily.day_from_unix(end) == Daily.NEVER,
		"upper UTC date is inclusive but overflow is rejected")
	for invalid: float in [-0.001, NAN, INF, -INF, 1.0e30]:
		check(Daily.day_from_unix(invalid) == Daily.NEVER, "invalid time fails closed: %s" % invalid)

func _test_claims() -> void:
	var raw: Dictionary = {}
	var total := 0
	var last := Daily.NEVER
	for number in range(1, 15):
		# Gaps test progress toward the second bonus rather than consecutive days.
		var day := EPOCH + number * number
		var prior := raw.duplicate(true)
		var offer := Daily.quote(raw, day)
		var expected := 80 if number % 7 == 0 else 20
		check(offer.eligible and offer.status == &"ready" and offer.coins == expected,
			"claimed day %d offers %d" % [number, expected])
		check(offer.claims == number - 1 and offer.last_day == last, "quote exposes saved progress")
		check(offer.state == {"last_day": day, "claims": number}, "proposed ledger increments once")
		check(raw == prior and Daily.quote(raw, day) == offer, "quote neither saves nor changes the input")
		raw = offer.state
		last = day
		total += offer.coins
		var replay := Daily.quote(raw, day)
		check(not replay.eligible and replay.coins == 0 and replay.state == raw and replay.status == &"claimed",
			"same day is already banked")
		var backward := Daily.quote(raw, day - 1)
		check(not backward.eligible and backward.coins == 0 and backward.state == raw and backward.status == &"clock",
			"date rollback retains the original wallet gate")
	check(total == 400, "fourteen claimed days grant two bonuses")
	var first := Daily.quote({}, 0)
	check(first.eligible and first.state == {"last_day": 0, "claims": 1}, "UTC epoch zero is a valid first claim")
	var skip := Daily.quote({"last_day": EPOCH, "claims": 6}, EPOCH + 31)
	check(skip.eligible and skip.coins == 80 and skip.state.claims == 7, "long break does not reset bonus meter")

	var cfg := ConfigFile.new()
	cfg.set_value("daily_probe", "state", raw)
	var loaded := ConfigFile.new()
	check(loaded.parse(cfg.encode_to_text()) == OK, "native save format is parseable")
	var loaded_raw: Variant = loaded.get_value("daily_probe", "state")
	check(Daily.sanitize(loaded_raw) == raw, "native save format preserves integers")
	check(not Daily.quote(loaded_raw, last).eligible and Daily.quote(loaded_raw, last + 1).eligible,
		"relaunching retains the date gate and a later day reopens")

func _test_malformed() -> void:
	var blank := {"last_day": -1, "claims": 0}
	for value: Variant in [null, false, 392, "2026-12-07", [], {}, {"last_day": -88, "claims": 8},
			{"last_day": true, "claims": 4}, {"last_day": "20000", "claims": 4},
			{"last_day": 20000.0, "claims": 4}]:
		check(Daily.sanitize(value) == blank, "unknown formats cannot smuggle in claims: %s" % [value])
		check(not Daily.quote(value, Daily.NEVER).eligible, "malformed state cannot authorize a missing/invalid clock")
	var recorded := {"last_day": EPOCH, "claims": 3}
	for invalid: int in [-100, -1, Daily.MAX_DAY + 1, 9_223_372_036_854_775_807]:
		var offer := Daily.quote(recorded, invalid)
		check(not offer.eligible and offer.coins == 0 and offer.state == recorded, "impossible day cannot change saved state")
	for value: Variant in [-7, "9", true, 9.0, NAN]:
		var corrupt := {"last_day": EPOCH, "claims": value}
		var clean := Daily.sanitize(corrupt)
		check(clean == {"last_day": EPOCH, "claims": 0}, "bad count cannot clear a valid claimed-day stamp")
		check(not Daily.quote(corrupt, EPOCH).eligible, "bad count cannot reopen a claimed day")
	check(Daily.sanitize({"last_day": 3, "claims": 5_000_000_000}).claims == 4, "claim count cannot exceed elapsed dates")
	var oversized := {"last_day": 9_223_372_036_854_775_807, "claims": 9_223_372_036_854_775_807}
	check(Daily.sanitize(oversized) == {"last_day": Daily.MAX_DAY, "claims": Daily.MAX_DAY + 1},
		"oversized counters clamp without arithmetic overflow")
	check(not Daily.quote(oversized, EPOCH).eligible, "damaged future stamp cannot issue a duplicate reward")
	check(Card.win_line(0) == "" and Card.win_line(-20) == "" and Card.win_line(7) == "", "unearned outcomes get no Victory copy")
	check(Card.win_line(20).contains("+20") and Card.win_line(80).contains("+80") and Card.win_line(80).contains("bonus"),
		"Victory copy distinguishes a 7th-claim award")

func _test_cards(phone: Vector2i, width: float) -> void:
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	root.size = phone
	var column := VBoxContainer.new()
	column.position = Vector2(16, 30)
	column.size.x = width
	root.add_child(column)
	var menu := ViewMenu.new()
	var cases := [
		[{}, EPOCH, "Win for +20 coins", "0/7 bonus"],
		[{"last_day": EPOCH - 12, "claims": 6}, EPOCH, "Win for +80 coins", "6/7 bonus"],
		[{"last_day": EPOCH, "claims": 2}, EPOCH, "Banked today", "2/7 bonus"],
		[{"last_day": EPOCH, "claims": 7}, EPOCH, "Bonus banked today", "7/7 done"],
		[{"last_day": EPOCH, "claims": 7}, EPOCH + 1, "Win for +20 coins", "0/7 bonus"],
		[{"last_day": EPOCH, "claims": 4}, EPOCH - 1, "Check device date", "4/7 bonus"],
	]
	for entry: Array in cases:
		menu.game.reward = Daily.quote(entry[0], entry[1])
		var saved := menu.game.reward.duplicate(true)
		var read_count := menu.game.reads
		var panel := Card.build(menu, column)
		await process_frame
		await process_frame
		var heading := panel.find_child("Title", true, false) as Label
		var status := panel.find_child("Status", true, false) as Label
		var progress := panel.find_child("Progress", true, false) as Label
		var pips := panel.find_child("ClaimPips", true, false) as HBoxContainer
		var tag := "%dx%d %s" % [phone.x, phone.y, entry[2]]
		check(heading.text == "Daily Roll" and status.text == entry[2] and progress.text == entry[3], tag + " copy")
		check(panel.size.x <= width + 1.0 and panel.size.y >= 36.0 and panel.size.y <= 56.0,
			tag + " compact panel: %s" % panel.size)
		for label: Label in [heading, status, progress]:
			var line := label.get_theme_font("font").get_string_size(label.text,
				HORIZONTAL_ALIGNMENT_LEFT, -1, label.get_theme_font_size("font_size"))
			check(line.x <= label.size.x + 1.0 and panel.get_global_rect().encloses(label.get_global_rect()), tag + " legible " + str(label.name))
		check(pips.get_child_count() == 7, tag + " seven bonus markers")
		var all_pass := panel.mouse_filter == Control.MOUSE_FILTER_IGNORE and panel.focus_mode == Control.FOCUS_NONE
		for control: Control in panel.find_children("*", "Control", true, false):
			all_pass = all_pass and control.mouse_filter == Control.MOUSE_FILTER_IGNORE and control.focus_mode == Control.FOCUS_NONE
		check(all_pass and panel.find_children("*", "Button", true, false).is_empty(), tag + " no tap/claim intercept")
		check(panel.accessibility_name.contains(entry[2]), tag + " status provided to accessibility")
		check(menu.game.reward == saved and menu.game.reads == read_count + 1, tag + " preview only reads once")
		panel.free()
	column.free()
