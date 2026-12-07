extends RefCounted
## A read-only status ticket. Winning claims the reward; nothing here is a button.

const Daily := preload("res://DailyRoll.gd")
const Kit := preload("res://SwingTheme.gd")
const SEA_INK := Color("#1b5261")
const SEA_GLASS := Color("#dcf4e9")
const SUN := Color("#ffc86f")
const GOLD_EDGE := Color("#956722")
static var _roll_mark: ImageTexture

static func win_line(coins: int) -> String:
	match coins:
		Daily.COINS_PER_DAY: return "Daily Roll  +%d coins" % coins
		Daily.COINS_PER_DAY + Daily.BONUS_COINS:
			return "Daily Roll  +%d coins · bonus" % coins
	return ""

static func build(menu, parent: Control) -> PanelContainer:
	var reward: Dictionary = menu.game.daily_reward_quote()
	var claims: int = reward.claims
	var amount: int = reward.coins
	var status: StringName = reward.status
	var progress := posmod(claims, Daily.DAYS_PER_BONUS)
	var bonus_banked := status == &"claimed" and claims > 0 and progress == 0
	if bonus_banked:
		progress = Daily.DAYS_PER_BONUS
	var gold := bonus_banked or amount > Daily.COINS_PER_DAY
	var copy: String
	match status:
		&"claimed":
			copy = "Bonus banked today" if bonus_banked else "Banked today"
		&"clock":
			copy = "Check device date"
		_:
			copy = "Win for +%d coins" % amount

	var card := PanelContainer.new()
	card.name = "DailyRollCard"
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.accessibility_name = "Daily Roll. %s. %d of %d claimed days toward the next bonus. Missing a day does not reset progress." % [
		copy, progress, Daily.DAYS_PER_BONUS,
	]
	if bonus_banked:
		card.accessibility_name = "Daily Roll. Bonus banked today. Start the next seven claimed days tomorrow."
	card.add_theme_stylebox_override("panel", _plate(SEA_GLASS, SEA_INK, 12, 7, 4))
	parent.add_child(card)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 7)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(row)

	var badge := PanelContainer.new()
	badge.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	badge.add_theme_stylebox_override("panel", _plate(SUN if gold else Color("#a5e6d4"), GOLD_EDGE if gold else SEA_INK, 9, 4, 4))
	badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(badge)
	var mark := TextureRect.new()
	mark.texture = _mark()
	mark.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	mark.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	mark.custom_minimum_size = Vector2(22, 22)
	mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	badge.add_child(mark)

	var words := VBoxContainer.new()
	words.alignment = BoxContainer.ALIGNMENT_CENTER
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.add_theme_constant_override("separation", 0)
	words.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(words)
	_caption(words, "Daily Roll", 17, Kit.INK, true).name = "Title"
	_caption(words, copy, 13, Kit.MUTED).name = "Status"

	var meter := VBoxContainer.new()
	meter.alignment = BoxContainer.ALIGNMENT_CENTER
	meter.add_theme_constant_override("separation", 1)
	meter.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(meter)
	var count_copy := "%d/%d" % [progress, Daily.DAYS_PER_BONUS]
	var count := _caption(meter, count_copy + (" done" if bonus_banked else " bonus"), 11, SEA_INK, true)
	count.name = "Progress"
	count.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var pips := HBoxContainer.new()
	pips.name = "ClaimPips"
	pips.alignment = BoxContainer.ALIGNMENT_CENTER
	pips.add_theme_constant_override("separation", 2)
	pips.mouse_filter = Control.MOUSE_FILTER_IGNORE
	meter.add_child(pips)
	for index in Daily.DAYS_PER_BONUS:
		var pip := Panel.new()
		pip.custom_minimum_size = Vector2(6, 6)
		var fill := Color("#176a59") if index < progress else Color("#f8fffc")
		if index == Daily.DAYS_PER_BONUS - 1:
			fill = SUN if gold else Color("#ffe8c2")
		pip.add_theme_stylebox_override("panel", _plate(fill, GOLD_EDGE if index == Daily.DAYS_PER_BONUS - 1 else Kit.GROUT, 3, 0, 0))
		pip.mouse_filter = Control.MOUSE_FILTER_IGNORE
		pips.add_child(pip)
	return card

static func _caption(parent: Control, copy: String, size: int, tint: Color, strong := false) -> Label:
	var label := Label.new()
	label.text = copy
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", tint)
	if strong:
		label.add_theme_font_override("font", Kit.display_font())
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(label)
	return label

static func _plate(fill: Color, edge: Color, radius: int, x: int, y: int) -> StyleBoxFlat:
	var plate := StyleBoxFlat.new()
	plate.bg_color = fill
	plate.border_color = edge
	plate.set_border_width_all(1)
	plate.set_corner_radius_all(radius)
	plate.content_margin_left = x
	plate.content_margin_right = x
	plate.content_margin_top = y
	plate.content_margin_bottom = y
	return plate

static func _mark() -> ImageTexture:
	if _roll_mark == null:
		var art := Image.new()
		art.load_svg_from_string("""<svg xmlns="http://www.w3.org/2000/svg" width="48" height="48" viewBox="0 0 24 24">
		<g fill="none" stroke="#1b5261" stroke-width="1.55" stroke-linecap="round" stroke-linejoin="round">
		<ellipse cx="16.5" cy="9" rx="4.5" ry="5"/>
		<ellipse cx="16.5" cy="9" rx="1.4" ry="1.7"/>
		<path d="M16.5 4H8a5 5 0 0 0 0 10h8.5 M8 14v6l2.5-1.5 2.5 1.5v-6 M5.5 9H9"/>
		</g></svg>""")
		_roll_mark = ImageTexture.create_from_image(art)
	return _roll_mark
