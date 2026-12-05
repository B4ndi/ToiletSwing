extends RefCounted
## The two optional card-locker pages, rendered inside the existing menu shell.
## Only one SubViewport exists at a time (the selected item's preview).

const Kit := preload("res://SwingTheme.gd")
const Catalog := preload("res://SkinCatalog.gd")
const Chest := preload("res://SkinChest.gd")
const INK := Kit.INK
const MUTED := Kit.MUTED
const PRIMARY := Color("#428442")
const QUIET := Color("#265665")
const TIERS := ["common", "uncommon", "rare", "legendary", "royal_flush"]
static var selected_id := ""

const COLORS := {
	"common": Color("#b3c9bd"),
	"uncommon": Color("#a9dbb3"),
	"rare": Color("#9ccbdc"),
	"legendary": Color("#edc27c"),
	"royal_flush": Color("#e4acd2"),
}

static func line(menu, parent: Control, words: String, size := 15, strong := false) -> Label:
	var label: Label = menu.aligned_label(parent, words, size, INK if strong else MUTED, strong)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return label

static func button(menu, parent: Control, title: String, method: Callable, primary := false) -> Button:
	var result: Button = menu.action(parent, title, PRIMARY if primary else QUIET, method)
	result.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	result.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	result.custom_minimum_size.y = 48
	return result

static func focus_entry(game) -> Dictionary:
	var entry: Dictionary = Catalog.lookup(game.skin_focus)
	return entry

static func tier_color(tier: String) -> Color:
	return COLORS.get(tier, Kit.SKY)

static func progress(game, id: String, tier: String) -> String:
	if game.skin_owns(id): return "Unlocked"
	var cards: Dictionary = game.skin_state.get("cards", {})
	var current: int = clampi(int(cards.get(id,0)),0,int(Chest.THRESHOLDS.get(tier,0)))
	return "%d / %d cards" % [current, int(Chest.THRESHOLDS.get(tier,0))]

static func kind_label(kind: String) -> String:
	return "Shitter" if kind == "rider" else "Toilet"

static func inspect_skin(menu, id: String) -> void:
	selected_id = id
	menu.show_page("SkinCollection")
	# Selection is in a long list below the preview. Bring the chosen item
	# back into view rather than leaving the player stranded at the list row.
	menu.previous_scroll = 0
	menu.scroller.scroll_vertical = 0

static func show_odds(menu) -> void:
	# The per-item list lives below the result card; scroll on an existing
	# page rather than opening an external site or immediately buying.
	var header: Control = menu.find_child("SkinOddsHeader", true, false)
	if header == null: return
	await menu.get_tree().process_frame
	menu.scroller.scroll_vertical += roundi(header.global_position.y - menu.scroller.global_position.y)

static func selected_preview(menu, entry: Dictionary, is_chest: bool) -> void:
	if entry.is_empty():
		line(menu, menu.column, "Choose a skin to preview it and pin its cards.", 16)
		return
	var g = menu.game
	var card: VBoxContainer = menu.card(menu.column, tier_color(entry.tier), tier_color(entry.tier))
	line(menu, card, "PINNED SKIN" if is_chest else "PREVIEW", 13, true)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	card.add_child(row)
	# The helper builds exactly one preview viewport for the pinned selection.
	menu.cosmetic_preview(row, entry.id, entry.kind == "rider")
	var details := VBoxContainer.new()
	details.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	details.add_theme_constant_override("separation", 3)
	row.add_child(details)
	line(menu, details, entry.name, 19, true)
	line(menu, details, Catalog.tier_label(entry.tier) + " · " + kind_label(entry.kind), 13)
	line(menu, details, progress(g, entry.id, entry.tier), 14, true)
	line(menu, card, entry.blurb, 14)
	if g.skin_owns(entry.id):
		var equipped: bool = (g.equipped == entry.id) if entry.kind == "rider" else (g.toilet_skin == entry.id)
		var equip := button(menu, card, "Equipped" if equipped else "Equip " + String(entry.name),
			Callable(g, "choose_colour" if entry.kind == "rider" else "choose_toilet_skin").bind(entry.id))
		equip.name = "EquipFocusedSkinButton"
		equip.disabled = equipped
	elif not is_chest:
		var pin := button(menu, card, "Pin for chest", Callable(g, "pin_skin_focus").bind(entry.id), true)
		pin.name = "PinFocusedSkinButton"

static func latest_awards(menu) -> void:
	var last: Dictionary = menu.game.skin_last_open
	var awards: Array = last.get("awards", [])
	if awards.is_empty(): return
	var panel: VBoxContainer = menu.card(menu.column, Kit.GOLD, Kit.CORAL)
	line(menu, panel, "LAST CHEST", 15, true)
	for value in awards:
		if not value is Dictionary: continue
		var id := String(value.get("id",""))
		var entry := Catalog.lookup(id)
		if entry.is_empty(): continue
		var source: String = "Pinned" if value.get("source","") == "focus" else ("Ticket trade" if value.get("source","") == "wildcard" else "Random")
		var outcome := String(value.get("result",""))
		var what := "unlocked!" if outcome == "unlock" else ("duplicate · +1 ticket" if outcome == "duplicate" else "card")
		line(menu, panel, "%s: %s · %s" % [source, entry.name, what], 14)

static func build(menu, page: String) -> void:
	var g = menu.game
	var focus := focus_entry(g)
	if page == "SkinCollection":
		line(menu, menu.column, "CARD COLLECTION", 30, true)
		line(menu, menu.column, "Pick a skin to preview and pin it. Every chest gives that skin one card.", 15)
		var inspected: Dictionary = Catalog.lookup(selected_id)
		if inspected.is_empty(): inspected = focus
		selected_preview(menu, inspected, false)
		button(menu, menu.column, "Open chest", Callable(menu, "show_page").bind("Chest"), true).name = "GoToChestButton"
		button(menu, menu.column, "Back to locker", Callable(menu, "show_page").bind("Skins")).name = "BackToLegacySkinsButton"
		for tier: String in TIERS:
			line(menu, menu.column, Catalog.tier_label(tier).to_upper(), 17, true)
			for entry: Dictionary in Catalog.entries("", tier):
				var selected: bool = entry.id == inspected.get("id","")
				var pinned: bool = entry.id == g.skin_focus
				var label: String = "%s · %s\n%s%s" % [
					entry.name, kind_label(entry.kind), progress(g, entry.id, tier),
					"  ·  PINNED" if pinned else ""]
				var choice := button(menu, menu.column, label, inspect_skin.bind(menu, entry.id))
				choice.name = "FocusSkin_" + String(entry.id)
		return
	if page != "Chest": return
	line(menu, menu.column, "SKIN CHEST", 30, true)
	line(menu, menu.column, "3 cards per chest: one for your pinned skin and two random cards.", 16)
	selected_preview(menu, focus, true)
	button(menu, menu.column, "Choose pinned skin", Callable(menu, "show_page").bind("SkinCollection")).name = "ChooseFocusButton"
	var odds: Dictionary = g.skin_odds()
	var by_tier: Dictionary = odds.get("per_tier",{})
	var by_item: Dictionary = odds.get("per_item",{})
	line(menu, menu.column, "Per random card: Common %s%% · Uncommon %s%% · Rare %s%% · Legendary %s%% · Royal Flush %s%%" % [
		_percent(float(by_tier.get("common",0))), _percent(float(by_tier.get("uncommon",0))),
		_percent(float(by_tier.get("rare",0))), _percent(float(by_tier.get("legendary",0))),
		_percent(float(by_tier.get("royal_flush",0)))], 14)
	button(menu, menu.column, "View exact item odds", show_odds.bind(menu)).name = "ViewSkinOddsButton"
	var ready: bool = not focus.is_empty() and not g.skin_owns(String(focus.get("id","")))
	var buy := button(menu, menu.column, "Open chest · %d earned coins" % Chest.CHEST_PRICE,
		Callable(g,"open_skin_chest"), true)
	buy.name = "OpenSkinChestButton"
	buy.disabled = not ready or int(g.skin_earned_coins) < Chest.CHEST_PRICE
	line(menu, menu.column, "Earned coins available: %d. Coins bought in the shop cannot open random chests." % int(g.skin_earned_coins), 14)
	if not ready:
		line(menu, menu.column, "Pin an unowned skin to open a chest.", 14, true)
	var tickets: int = maxi(0, int(g.skin_state.get("wildcards",0)))
	line(menu, menu.column, "Duplicate tickets: %d · trade %d for one pinned card." % [tickets, Chest.DUPLICATES_PER_CARD], 14)
	var redeem := button(menu, menu.column, "Trade %d tickets for pinned card" % Chest.DUPLICATES_PER_CARD,
		Callable(g,"redeem_skin_wildcard"))
	redeem.name = "RedeemSkinTicketsButton"
	redeem.disabled = not ready or tickets < Chest.DUPLICATES_PER_CARD
	if not String(g.skin_notice).is_empty(): line(menu, menu.column, String(g.skin_notice), 15, true)
	latest_awards(menu)
	var odds_header := line(menu, menu.column, "RANDOM CARD ODDS", 17, true)
	odds_header.name = "SkinOddsHeader"
	line(menu, menu.column, "Each random card is rolled independently. The pool includes owned skins; duplicates give a ticket.", 14)
	for tier: String in TIERS:
		var group := Catalog.entries("", tier)
		line(menu, menu.column, "%s · %s%% per random card" % [Catalog.tier_label(tier), _percent(float(by_tier.get(tier,0)))], 15, true)
		for item: Dictionary in group:
			line(menu, menu.column, "%s (%s): %s%%" % [item.name, kind_label(item.kind), _percent(float(by_item.get(item.id,0)))], 13)
	line(menu, menu.column, "Your pinned card is guaranteed (100%). Tickets can be saved; there is no expiry.", 14)
	button(menu, menu.column, "Back to locker", Callable(menu, "show_page").bind("Skins")).name = "ChestBackButton"

static func _percent(value: float) -> String:
	var whole := roundi(value)
	if absf(value - float(whole)) < 0.00001: return str(whole)
	var hundredths := roundi(value * 100.0)
	if hundredths % 10 == 0: return "%.1f" % value
	return "%.2f" % value
