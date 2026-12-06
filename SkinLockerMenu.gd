extends RefCounted
## The two optional card-locker pages, rendered inside the existing menu shell.
## Only one SubViewport exists at a time (the selected item's preview).

const Kit := preload("res://SwingTheme.gd")
const Catalog := preload("res://SkinCatalog.gd")
const Chest := preload("res://SkinChest.gd")
const Wallet := preload("res://ChestWallet.gd")
const Wheel := preload("res://SkinCardWheel.gd")
const INK := Kit.INK
const MUTED := Kit.MUTED
const PRIMARY := Color("#428442")
const QUIET := Color("#265665")
const TIERS := Chest.TIERS
static var selected_id := ""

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
	return Wheel.tier_color(tier)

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
	if not is_instance_valid(header) or not header.is_inside_tree() or menu.page != "Chest": return
	menu.scroller.scroll_vertical += roundi(header.global_position.y - menu.scroller.global_position.y)

static func selected_preview(menu, entry: Dictionary) -> void:
	if entry.is_empty():
		line(menu, menu.column, "Choose a skin to preview it and pin its cards.", 16)
		return
	var g = menu.game
	var card: VBoxContainer = menu.card(menu.column, tier_color(entry.tier), tier_color(entry.tier))
	line(menu, card, "PREVIEW", 13, true)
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
	else:
		var pin := button(menu, card, "Pin for wheel", Callable(g, "pin_skin_focus").bind(entry.id), true)
		pin.name = "PinFocusedSkinButton"

static func build(menu, page: String, animate := false) -> void:
	var g = menu.game
	var focus := focus_entry(g)
	if page == "SkinCollection":
		line(menu, menu.column, "CARD COLLECTION", 30, true)
		line(menu, menu.column, "Preview a skin and pin it. Each purchase gives that skin one guaranteed card.", 15)
		var inspected: Dictionary = Catalog.lookup(selected_id)
		if inspected.is_empty(): inspected = focus
		selected_preview(menu, inspected)
		button(menu, menu.column, "Go to card wheel", Callable(menu, "show_page").bind("Chest"), true).name = "GoToChestButton"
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
	if page == "Chest": build_wheel_page(menu, focus, animate)

static func small_button(menu, parent: Control, title: String, action: Callable, primary := false) -> Button:
	var out := button(menu,parent,title,action,primary)
	out.add_theme_font_size_override("font_size",16)
	return out

static func add_stage(menu, by_tier: Dictionary, compact: bool) -> Dictionary:
	var deck := PanelContainer.new()
	var frame := Kit.panel("ivory")
	frame.bg_color = Color("#f1ead0")
	frame.border_color = Color("#81a791")
	frame.content_margin_top = 8.0
	frame.content_margin_bottom = 8.0
	deck.add_theme_stylebox_override("panel",frame)
	deck.name = "WheelStage"
	menu.column.add_child(deck)
	var inset := VBoxContainer.new()
	inset.add_theme_constant_override("separation",2)
	deck.add_child(inset)
	var layout := HBoxContainer.new()
	layout.add_theme_constant_override("separation",10)
	inset.add_child(layout)
	var disc := Wheel.new()
	disc.name = "SkinCardWheel"
	disc.custom_minimum_size = Vector2(194,177 if compact else 207)
	layout.add_child(disc)
	disc.configure(by_tier)
	menu.skin_wheel = disc
	var odds := VBoxContainer.new()
	odds.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	odds.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	odds.add_theme_constant_override("separation",4)
	layout.add_child(odds)
	var heading := line(menu,odds,"ODDS PER BONUS DRAW",13,true)
	heading.add_theme_color_override("font_color",Kit.MUTED)
	for tier: String in TIERS:
		var chip := HBoxContainer.new()
		chip.add_theme_constant_override("separation",5)
		odds.add_child(chip)
		var mark := Wheel.TierGlyph.new()
		mark.tier = tier
		mark.custom_minimum_size = Vector2(16,20)
		chip.add_child(mark)
		var title := line(menu,chip,Catalog.tier_label(tier),15,true)
		title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		var amount: Label = menu.label_on(chip, _percent(float(by_tier.get(tier,0.0)))+"%",15,INK)
		amount.custom_minimum_size = Vector2(40,25)
		amount.add_theme_font_override("font",Kit.display_font())
		amount.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		amount.name = "WheelOdds_" + tier
	var bar := HBoxContainer.new()
	bar.add_theme_constant_override("separation",7)
	inset.add_child(bar)
	var status := line(menu,bar,"Two independent bonus draws",13,true)
	status.name = "SkinWheelStatus"
	status.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	var button_space := Control.new()
	button_space.custom_minimum_size = Vector2(146,52)
	bar.add_child(button_space)
	var exact := small_button(menu,button_space,"Item odds",show_odds.bind(menu))
	exact.accessibility_name = "View exact item odds"
	exact.name = "ViewSkinOddsButton"
	exact.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var skip := small_button(menu,button_space,"Skip animation",disc.skip_reveal)
	skip.name = "SkipSkinWheelButton"
	skip.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	skip.hide()
	return {"disc":disc,"status":status,"exact":exact,"skip":skip}

static func pinned_summary(menu, focus: Dictionary, revealing: bool) -> void:
	var game = menu.game
	var tone := Kit.TILE if focus.is_empty() else tier_color(focus.tier)
	var details_card: VBoxContainer = menu.card(menu.column,tone,tone)
	details_card.get_parent().name = "PinnedSkinPreview"
	var summary := HBoxContainer.new()
	summary.add_theme_constant_override("separation",10)
	details_card.add_child(summary)
	var details := VBoxContainer.new()
	details.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	details.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	details.add_theme_constant_override("separation",1)
	if not focus.is_empty():
		menu.cosmetic_preview(summary, focus.id, focus.kind == "rider")
		var preview: Control = summary.get_child(0)
		preview.custom_minimum_size = Vector2(71,64)
	summary.add_child(details)
	line(menu,details,"GUARANTEED PIN",12,true)
	if focus.is_empty():
		line(menu,details,"No skin pinned",17,true)
	else:
		line(menu,details,focus.name,17,true)
		line(menu,details,"%s · %s" % [Catalog.tier_label(focus.tier),progress(game,focus.id,focus.tier)],13)
	var change := small_button(menu,summary,"Pin skin" if focus.is_empty() else "Change",
		Callable(menu,"show_page").bind("SkinCollection"))
	change.size_flags_horizontal = Control.SIZE_SHRINK_END
	change.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	change.custom_minimum_size.x = 107.0
	change.accessibility_name = "Choose pinned skin"
	change.name = "ChooseFocusButton"
	if not focus.is_empty() and game.skin_owns(focus.id):
		var equipped: bool = (game.equipped == focus.id) if focus.kind == "rider" else (game.toilet_skin == focus.id)
		var equip := small_button(menu,details_card,"Equipped" if equipped else "Equip "+String(focus.name),
			Callable(game,"choose_colour" if focus.kind == "rider" else "choose_toilet_skin").bind(focus.id))
		equip.name = "EquipFocusedSkinButton"
		equip.disabled = equipped or revealing
		if revealing and not equipped:
			menu.skin_wheel.reveal_finished.connect(func(): equip.disabled = false)

static func award_tile(menu, row: HBoxContainer, source: String, index: int, compact: bool) -> Dictionary:
	var tile := PanelContainer.new()
	tile.name = "WheelAward%d" % index
	tile.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(tile)
	var look := Kit.panel("ivory")
	look.content_margin_left = 6.0
	look.content_margin_right = 6.0
	look.content_margin_top = 5.0
	look.content_margin_bottom = 6.0
	look.border_color = Color("#a5b6a0")
	tile.add_theme_stylebox_override("panel",look)
	var stack := VBoxContainer.new()
	stack.add_theme_constant_override("separation",2 if compact else 3)
	tile.add_child(stack)
	var top: Label = menu.label_on(stack,source,11,INK)
	top.add_theme_font_override("font",Kit.display_font())
	var art := Wheel.CardArt.new()
	art.waiting = true
	art.custom_minimum_size.y = 32.0 if compact else 36.0
	stack.add_child(art)
	var label := line(menu, stack, "…",14,true)
	label.name = "CardSkinName"
	label.custom_minimum_size.y = 37
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	var detail := line(menu,stack,"Saved",12)
	detail.name = "CardOutcome"
	detail.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	detail.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	detail.custom_minimum_size.y = 18
	return {"panel":tile,"frame":look,"title":label,"detail":detail,"art":art}

static func fill_award(tile: Dictionary, award: Dictionary) -> void:
	var entry := Catalog.lookup(String(award.get("id","")))
	if entry.is_empty(): return
	tile.frame.bg_color = Kit.IVORY.lerp(tier_color(entry.tier),.53)
	tile.frame.border_color = tier_color(entry.tier).darkened(.34)
	tile.art.waiting = false
	tile.art.entry = entry
	tile.art.queue_redraw()
	tile.title.text = entry.name
	var progress_text := "%d / %d cards" % [int(award.get("cards",0)),int(award.get("needed",0))]
	match award.get("result",""):
		"unlock": progress_text = "Unlocked"
		"duplicate": progress_text = "+1 ticket"
	tile.detail.text = progress_text
	tile.panel.accessibility_name = "%s, %s: %s" % [entry.name, Catalog.tier_label(entry.tier),progress_text]
	tile.panel.set_meta("saved_card_id",entry.id)

static func build_receipt(menu, awards: Array, revealing: bool, compact: bool) -> Dictionary:
	var drawn: Array[Dictionary] = []
	if awards.is_empty(): return {"drawn":drawn}
	var group := VBoxContainer.new()
	group.name = "SkinWheelReceipt"
	group.add_theme_constant_override("separation",4)
	menu.column.add_child(group)
	var heading := line(menu,group,"THIS SPIN" if revealing else "LAST CARDS",14,true)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation",6)
	group.add_child(row)
	var idx := 0
	for award in awards:
		if not award is Dictionary or (not award.get("id") is String or Catalog.lookup(award.id).is_empty()): continue
		if idx >= 3: break
		var source := str(award.get("source",""))
		var caption := "PINNED" if source == "focus" else ("TICKET TRADE" if source == "wildcard" else "DRAW %d" % (drawn.size()+1))
		var tile := award_tile(menu,row,caption,idx,compact)
		idx += 1
		if source=="random": drawn.append(tile)
		if source!="random" or not revealing: fill_award(tile,award)
	if idx<3:
		var remainder := Control.new()
		remainder.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		remainder.size_flags_stretch_ratio = 3.0-float(idx)
		row.add_child(remainder)
	return {"drawn":drawn,"heading":heading}

static func build_wheel_page(menu, focus: Dictionary, animate: bool) -> void:
	var g = menu.game
	var compact: bool = menu.get_viewport_rect().size.y < 940.0
	menu.column.add_theme_constant_override("separation",8 if compact else 10)
	line(menu,menu.column,"SKIN CARD WHEEL",32,true)
	line(menu,menu.column,"1 guaranteed pinned card + 2 random bonus cards.",15)
	var odds: Dictionary = g.skin_odds()
	var by_tier: Dictionary = odds.get("per_tier",{})
	var by_item: Dictionary = odds.get("per_item",{})
	var stage := add_stage(menu,by_tier,compact)
	var disc: Control = stage.disc
	var awards: Array = g.skin_last_open.get("awards",[])
	var revealing: bool = disc.stage(awards,animate)
	var ready: bool = bool(odds.get("ok",false)) and not focus.is_empty() and not g.skin_owns(String(focus.get("id","")))
	var enough: bool = Wallet.can_open(g.skin_earned_coins,g.wallet,Chest.CHEST_PRICE)
	pinned_summary(menu,focus,revealing)
	var shop := VBoxContainer.new()
	shop.add_theme_constant_override("separation",4)
	menu.column.add_child(shop)
	var buy := button(menu,shop,"Spin for %d earned coins" % Chest.CHEST_PRICE, Callable(g,"open_skin_chest"),true)
	buy.name = "OpenSkinChestButton"
	buy.custom_minimum_size.y = 56
	buy.disabled = revealing or not ready or not enough
	if not ready: buy.tooltip_text = "Choose an unowned skin to pin first."
	var disclosure := line(menu,shop,"%d earned coins available. Paid coins can’t be used." % int(g.skin_earned_coins),14)
	disclosure.name = "WheelPurchaseDisclosure"
	if not ready:
		buy.text = "Pin an unowned skin to spin"
	elif not enough:
		buy.text = "Need %d earned coins to spin" % Chest.CHEST_PRICE
		buy.tooltip_text = "Finish courses to earn more coins."
	var cards := build_receipt(menu,awards,revealing,compact)
	var tickets: int = maxi(0,int(g.skin_state.get("wildcards",0)))
	var counter := line(menu,menu.column,"Duplicate tickets: %d" % tickets,14,true)
	counter.name = "DuplicateTicketCount"
	var trade := small_button(menu,menu.column,"Trade %d tickets for a pinned card" % Chest.DUPLICATES_PER_CARD, Callable(g,"redeem_skin_wildcard"))
	trade.name = "RedeemSkinTicketsButton"
	trade.disabled = revealing or not ready or tickets<Chest.DUPLICATES_PER_CARD
	var hint: Label
	if not String(g.skin_notice).is_empty():
		hint = line(menu,menu.column,String(g.skin_notice),15,true)
		hint.name = "SkinTransactionNotice"
		hint.visible = not revealing
	if revealing:
		stage.exact.hide()
		stage.skip.show()
		stage.status.text = "Revealing draw 1 of 2"
		disc.draw_revealed.connect(func(index: int, award: Dictionary):
			if index < cards.drawn.size(): fill_award(cards.drawn[index],award)
			if index == 0: stage.status.text = "Revealing draw 2 of 2"
		)
		disc.reveal_finished.connect(func():
			stage.skip.hide()
			stage.exact.show()
			stage.status.text = "Cards saved"
			cards.heading.text = "LAST CARDS"
			if hint != null: hint.show()
			buy.disabled = not ready or not enough
			trade.disabled = not ready or tickets<Chest.DUPLICATES_PER_CARD
		)
	var odds_header := line(menu,menu.column,"EXACT ITEM ODDS",17,true)
	odds_header.name = "SkinOddsHeader"
	line(menu,menu.column,"Each random card is drawn independently from all 20 skins. Owned skins give one duplicate ticket.",14)
	for tier: String in TIERS:
		var group := Catalog.entries("",tier)
		line(menu,menu.column,"%s · %s%% per draw" % [Catalog.tier_label(tier),_percent(float(by_tier.get(tier,0)))],15,true)
		for item: Dictionary in group:
			line(menu,menu.column,"%s (%s): %s%%" % [item.name,kind_label(item.kind),_percent(float(by_item.get(item.id,0)))],13)
	line(menu,menu.column,"The pinned card is guaranteed. Duplicate tickets don’t expire.",14)
	button(menu,menu.column,"Back to locker",Callable(menu,"show_page").bind("Skins")).name = "ChestBackButton"

static func _percent(value: float) -> String:
	var whole := roundi(value)
	if absf(value - float(whole)) < 0.00001: return str(whole)
	var hundredths := roundi(value * 100.0)
	if hundredths % 10 == 0: return "%.1f" % value
	return "%.2f" % value
