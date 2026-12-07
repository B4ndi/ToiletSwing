extends RefCounted
## Skins has two jobs: spin for a complete look, or wear one you own.
## Pages never mutate currency or ownership. Only an explicit press on the
## Spin button asks the game for a transaction; revealing its receipt is free.
const Kit := preload("res://SwingTheme.gd")
const Catalog := preload("res://SkinCatalog.gd")
const Wheel := preload("res://SkinRewardWheel.gd")
const Reward := preload("res://SkinReward.gd")
const Album := preload("res://HomeMenu.gd")
const Sticker := preload("res://SkinStickerArt.gd")
const COIN := preload("res://assets/menu/coin.png")
const INK := Kit.INK
const MUTE := Kit.MUTED
const JADE := Color("#266b5d")
const PAPER := Album.CREAM
const SOFT_EDGE := Color("#b2a486")
const DEW := Color("#eae5d7")
const TIERS := Catalog.TIERS

static func words(menu, parent: Control, copy: String, pt: int, strong := false, tint := INK, centered := false) -> Label:
	var l: Label = menu.aligned_label(parent, copy, pt, tint, strong)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if centered: l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return l

static func stack(parent: Control, gap: int) -> VBoxContainer:
	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_theme_constant_override("separation",gap)
	parent.add_child(v)
	return v

static func plate(color: Color, edge: Color, radius: int, inset: int, stroke := 1) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = color
	s.border_color = edge
	s.set_corner_radius_all(radius)
	s.set_border_width_all(stroke)
	s.set_content_margin_all(float(inset))
	s.anti_aliasing = true
	return s

static func panel(parent: Control, color: Color, edge: Color, radius: int, inset: int) -> PanelContainer:
	var box := PanelContainer.new()
	box.add_theme_stylebox_override("panel",plate(color,edge,radius,inset))
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	parent.add_child(box)
	return box

static func act(menu, parent: Control, copy: String, id: String, cb: Callable, variant := "quiet") -> Button:
	var b: Button = menu.action(parent,copy,menu.TEAL,cb)
	b.name = id
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	Kit.button(b,variant)
	b.custom_minimum_size.y = 56.0
	b.add_theme_font_size_override("font_size",19)
	return b

static func link(menu, parent: Control, copy: String, id: String, cb: Callable) -> Button:
	var b := act(menu,parent,copy,id,cb)
	b.add_theme_font_size_override("font_size",17)
	var flat := plate(Color.TRANSPARENT,Color.TRANSPARENT,10,3,0)
	for state in ["normal","disabled"]: b.add_theme_stylebox_override(state,flat)
	var hot := plate(Color("#accfc042"),Color.TRANSPARENT,10,3,0)
	for state in ["hover","pressed","hover_pressed"]: b.add_theme_stylebox_override(state,hot)
	b.add_theme_color_override("font_color",JADE)
	return b

static func reset_scroll(menu) -> void:
	menu.previous_scroll = 0
	menu.scroller.scroll_vertical = 0

static func change_page(menu, page: String) -> void:
	menu.show_page(page)
	reset_scroll(menu)

static func tab_strip(menu, in_collection: bool) -> void:
	var rail := panel(menu.column,Color("#b8dfcd"),Color("#8caf9a"),17,3)
	rail.name = "SkinsTabs"
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation",2)
	rail.add_child(row)
	for d in [["Wheel","SpinTabButton","Skins",not in_collection],["Collection","CollectionTabButton","SkinCollection",in_collection]]:
		var selected := bool(d[3])
		var b := act(menu,row,d[0],d[1],change_page.bind(menu,d[2]))
		b.custom_minimum_size.y = 56
		b.add_theme_font_override("font",Kit.display_font())
		b.add_theme_font_size_override("font_size",17)
		var box := plate(Color("#ffe5ae") if selected else Color.TRANSPARENT, SOFT_EDGE if selected else Color.TRANSPARENT,14,5,1 if selected else 0)
		box.border_width_bottom = 3 if selected else 0
		for state in ["normal","pressed","hover_pressed"]: b.add_theme_stylebox_override(state,box)
		b.add_theme_stylebox_override("hover",plate(box.bg_color.lerp(Kit.IVORY,.20),box.border_color,14,5,1 if selected else 0))
		b.accessibility_name = d[0] + (", selected" if selected else "")

static func build(menu, page: String, outcome: Dictionary = {}) -> void:
	menu.column.add_theme_constant_override("separation",14)
	# The shared menu uses a heavy bordered scrollbar. Here touch scrolling is
	# primary; leave only a quiet track marker at the edge of long shelves.
	var rail: VScrollBar = menu.scroller.get_v_scroll_bar()
	var track := plate(Color.TRANSPARENT,Color.TRANSPARENT,3,0,0)
	var thumb := plate(Color("#b7a68a"),Color.TRANSPARENT,3,0,0)
	for box in [track,thumb]:
		box.content_margin_left = 2.5
		box.content_margin_right = 2.5
		box.content_margin_top = 2.0
		box.content_margin_bottom = 2.0
	rail.add_theme_stylebox_override("scroll",track)
	for state in ["grabber","grabber_highlight","grabber_pressed"]: rail.add_theme_stylebox_override(state,thumb)
	tab_strip(menu,page == "SkinCollection")
	if page == "SkinCollection": _collection(menu)
	else: _spin_page(menu,outcome)

static func _spin_page(menu, outcome: Dictionary) -> void:
	var g = menu.game
	var current: Dictionary = g.skin_spin_odds()
	var entries: Array = g.skin_reward_entries()
	var outcome_id := String(outcome.get("id",""))
	var prize: Dictionary = g.skin_reward_lookup(outcome_id) if not outcome_id.is_empty() else {}
	var has_receipt: bool = not prize.is_empty() and g.skin_owns(outcome_id)
	var spin := stack(menu.column,13)
	spin.name = "SpinPage"
	var intro := stack(spin,0)
	var title := words(menu,intro,"The porcelain wheel",31,true)
	title.name = "SkinWheelTitle"
	var sub := words(menu,intro,"One spin unlocks a new Shitter or toilet skin.",18,false,MUTE)
	sub.name = "SkinWheelDescription"

	var reveal_box := stack(menu.column,12)
	reveal_box.name = "SkinPrizeReveal"
	reveal_box.hide()
	var optional := {}
	var board := panel(spin,Color("#b9e0cc"),Color("#7aab96"),20,0)
	var wheel_frame: StyleBoxFlat = board.get_theme_stylebox("panel")
	wheel_frame.border_width_bottom = 3
	board.clip_contents = true
	board.name = "WheelStage"
	var decor := StageDecor.new()
	decor.name = "CeramicBackboard"
	board.add_child(decor)
	var wheel := Wheel.new()
	wheel.name = "SkinRewardWheel"
	wheel.custom_minimum_size.y = clampf(menu.get_viewport_rect().size.y*.32,218.0,333.0)
	board.add_child(wheel)
	menu.skin_wheel = wheel
	wheel.configure(outcome.get("odds",current) if has_receipt else current,entries)

	var choices := stack(spin,0)
	var price := int(current.get("price",Reward.PRICE))
	var balance := int(g.chest_earned_balance())
	var eligible: Dictionary = current.get("per_item",{})
	var complete := eligible.is_empty() and _all_owned(g,entries)
	var enough := balance >= price
	var available := not eligible.is_empty()
	wheel.completed = complete
	var buy := act(menu,choices,"Spin  ·  %d coins" % price,"SpinSkinButton",Callable(g,"open_skin_spin"),"primary")
	buy.custom_minimum_size.y = 65
	Album.raised_button(buy,Album.CORAL,Color("#a86c55"))
	buy.add_theme_font_override("font",Kit.display_font())
	buy.add_theme_font_size_override("font_size",23)
	buy.disabled = not enough or not available
	var explanation: String
	if complete:
		title.text = "Collection complete"
		sub.text = "Every Shitter and toilet skin is yours."
		buy.text = "All skins unlocked"
		buy.hide()
		var see := act(menu,choices,"View collection","CompleteCollectionButton",change_page.bind(menu,"SkinCollection"),"primary")
		see.custom_minimum_size.y = 65
		Album.raised_button(see,Album.CORAL,Color("#a86c55"))
		see.add_theme_font_override("font",Kit.display_font())
		see.add_theme_font_size_override("font_size",23)
		explanation = "All looks unlocked. No more coins needed."
	elif not available:
		buy.text = "Wheel unavailable"
		explanation = "No coins will be spent."
	elif not enough:
		buy.text = "Spin  ·  %d coins" % price
		explanation = "Earn %d more from courses to spin." % (price-balance)
	else:
		explanation = "Earned coins only. No duplicates."
	var note := words(menu,choices,explanation,16,false,MUTE,true)
	note.name = "SkinSpinHint"

	var spinning := stack(spin,2)
	spinning.name = "SkinWheelTurning"
	words(menu,spinning,"Spinning…",21,true,INK,true)
	link(menu,spinning,"Skip animation","SkipSkinRevealButton",wheel.skip_reveal)
	spinning.hide()
	var details := HBoxContainer.new()
	details.add_theme_constant_override("separation",6)
	spin.add_child(details)
	var show_norm := func():
		if optional.has("odds"):
			var old: Control = optional.odds
			menu.column.remove_child(old)
			old.queue_free()
			optional.erase("odds")
		reveal_box.hide()
		for old in reveal_box.get_children(): reveal_box.remove_child(old); old.queue_free()
		spin.show()
		spinning.hide()
		choices.show()
		details.show()
		wheel.configure(current,entries)
		reset_scroll(menu)
	var last: Dictionary = g.skin_last_spin if g.skin_last_spin is Dictionary else {}
	var last_entry: Dictionary = g.skin_reward_lookup(String(last.get("id",""))) if not last.is_empty() else {}
	link(menu,details,"Wheel odds","ViewSkinOddsButton",func():
		if optional.has("odds"): return
		var odds_box := stack(menu.column,10)
		odds_box.name = "SkinOddsPanel"
		optional.odds = odds_box
		_fill_odds(menu,odds_box,current,entries,show_norm)
		spin.hide()
		reveal_box.hide()
		odds_box.show()
		reset_scroll(menu))
	if not last_entry.is_empty() and g.skin_owns(last_entry.id):
		link(menu,details,"Last skin","LastSkinButton",func():
			_show_prize(menu,reveal_box,spin,last_entry,false,show_norm))
	if not String(g.skin_notice).is_empty() and not has_receipt:
		var message := words(menu,spin,String(g.skin_notice),16,false,MUTE,true)
		message.name = "SkinTransactionNotice"
	if has_receipt:
		var finish := func(): _show_prize(menu,reveal_box,spin,prize,true,show_norm)
		if wheel.start_reveal(outcome_id):
			choices.hide()
			details.hide()
			spinning.show()
			wheel.reveal_finished.connect(finish,CONNECT_ONE_SHOT)
		else:
			# A valid inventory receipt cannot be lost just because its pre-spin
			# slice data was unavailable.
			finish.call()

static func _all_owned(g, entries: Array) -> bool:
	if entries.is_empty(): return false
	for record: Dictionary in entries:
		if not bool(record.get("starter",false)) and not g.skin_owns(record.id): return false
	return true

static func _show_prize(menu, box: VBoxContainer, spin: VBoxContainer, item: Dictionary, newly: bool, done: Callable) -> void:
	spin.hide()
	box.show()
	for old in box.get_children(): box.remove_child(old); old.queue_free()
	box.set_meta("skin_id",item.id)
	reset_scroll(menu)
	var head := words(menu,box,"New skin!" if newly else "Last spin",32,true)
	head.name = "SkinPrizeTitle"
	var board := panel(box,Kit.PANEL.lerp(Wheel.tier_color(item.tier),.32),SOFT_EDGE,20,8)
	board.clip_contents = true
	var back := StageDecor.new()
	back.prize = true
	back.ink = Wheel.tier_color(item.tier).darkened(.18)
	board.add_child(back)
	var center := CenterContainer.new()
	center.custom_minimum_size.y = clampf(menu.get_viewport_rect().size.y*.29,190.0,290.0)
	board.add_child(center)
	menu.cosmetic_preview(center,item.id,item.kind=="rider")
	var art: SubViewportContainer = center.get_child(0)
	art.custom_minimum_size = Vector2(center.custom_minimum_size.y*.98,center.custom_minimum_size.y*.90)
	art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var info := stack(box,1)
	words(menu,info,String(item.name),30,true,INK,true).name = "SkinPrizeName"
	words(menu,info,"%s  ·  %s" % [tier_name(item),kind_name(item.kind)],17,false,MUTE,true)
	var awarded: bool = menu.game.equipped==item.id if item.kind=="rider" else menu.game.toilet_skin==item.id
	var wear := act(menu,box,"Wearing" if awarded else "Equip skin","EquipPrizeButton",_equip.bind(menu,item),"primary")
	wear.disabled = awarded
	wear.custom_minimum_size.y = 61
	Album.raised_button(wear,Album.CORAL,Color("#a86c55"))
	wear.add_theme_font_override("font",Kit.display_font())
	link(menu,box,"Back to wheel","PrizeDoneButton",done)

static func _fill_odds(menu, box: VBoxContainer, odds: Dictionary, entries: Array, back: Callable) -> void:
	var head := HBoxContainer.new()
	box.add_child(head)
	words(menu,head,"Wheel odds",29,true)
	var close := link(menu,head,"Back","CloseSkinOddsButton",back)
	close.custom_minimum_size.x = 74
	close.size_flags_horizontal = Control.SIZE_SHRINK_END
	words(menu,box,"Only skins you don’t own can drop. These are the odds for your next spin.",17,false,MUTE)
	var tiers: Dictionary = odds.get("per_tier",{})
	var items: Dictionary = odds.get("per_item",{})
	for tier: String in TIERS:
		if float(tiers.get(tier,0)) <= 0.0: continue
		var group := panel(box,Kit.IVORY,SOFT_EDGE,14,12)
		var v := stack(group,5)
		var row := HBoxContainer.new()
		v.add_child(row)
		words(menu,row,Catalog.tier_label(tier),19,true)
		var overall: Label = menu.label_on(row,_percent(float(tiers[tier]))+"%",18,JADE)
		overall.name = "TierOdds_"+tier
		overall.add_theme_font_override("font",Kit.display_font())
		for item: Dictionary in entries:
			if item.tier != tier or not items.has(item.id): continue
			var pair := HBoxContainer.new()
			v.add_child(pair)
			words(menu,pair,String(item.name),16,false,MUTE)
			var amount: Label = menu.label_on(pair,_percent(float(items[item.id]))+"%",16,INK)
			amount.name = "ItemOdds_"+String(item.id)
	if items.is_empty(): words(menu,box,"No eligible skins remain.",18,true)

static func _percent(value: float) -> String:
	if is_equal_approx(value,roundf(value)): return str(roundi(value))
	var rounded := "%.2f" % value
	if rounded.ends_with("0"): return rounded.left(-1)
	return rounded

static func kind_name(kind: String) -> String:
	return "Shitter" if kind=="rider" else "Toilet"

static func tier_name(entry: Dictionary) -> String:
	return "Starter" if entry.get("starter",false) else Catalog.tier_label(String(entry.get("tier","")))

static func _equip(menu, item: Dictionary) -> void:
	var g = menu.game
	if not g.skin_owns(item.id): return
	menu.skin_collection_kind = item.kind
	menu.set_meta("preview_"+String(item.kind),String(item.id))
	if item.kind=="rider": g.choose_colour(item.id)
	else: g.choose_toilet_skin(item.id)

static func _switch_kind(menu, kind: String) -> void:
	menu.skin_collection_kind = kind
	change_page(menu,"SkinCollection")

static func _inspect(menu, item: Dictionary) -> void:
	menu.set_meta("preview_"+String(item.kind),String(item.id))
	change_page(menu,"SkinCollection")

static func _collection(menu) -> void:
	var g = menu.game
	var kind: String = "toilet" if menu.skin_collection_kind=="toilet" else "rider"
	var pool: Array = g.skin_reward_entries(kind)
	var owned: Array[Dictionary] = []
	var locked: Array[Dictionary] = []
	for entry: Dictionary in pool:
		if g.skin_owns(entry.id): owned.append(entry)
		else: locked.append(entry)
	var header := HBoxContainer.new()
	header.alignment = BoxContainer.ALIGNMENT_CENTER
	menu.column.add_child(header)
	words(menu,header,"Skin album",32,true)
	var sewn := panel(header,Color("#f9d58e"),Color("#b79758"),10,6)
	sewn.size_flags_horizontal = Control.SIZE_SHRINK_END
	var count: Label = menu.label_on(sewn,"%d / %d" % [owned.size(),pool.size()],18,JADE)
	count.name = "SkinCollectionCount"
	count.accessibility_name = "%d of %d %s skins owned" % [owned.size(),pool.size(),kind_name(kind)]
	count.add_theme_font_override("font",Kit.display_font())
	var selectors := HBoxContainer.new()
	selectors.add_theme_constant_override("separation",6)
	menu.column.add_child(selectors)
	for k: String in ["rider","toilet"]:
		var selector := act(menu,selectors,kind_name(k),"RiderCategoryButton" if k=="rider" else "ToiletCategoryButton",
			_switch_kind.bind(menu,k),"selected" if kind==k else "quiet")
		selector.custom_minimum_size.y = 56
		Album.raised_button(selector,(Color("#216b5a") if k=="rider" else Color("#53547d")) if kind==k else (Color("#bde4d2") if k=="rider" else Color("#d9c9ed")),
			Kit.SELECTION_EDGE if kind==k else Color("#a2a990"),kind!=k)
		selector.accessibility_name = kind_name(k)+(", selected" if kind==k else "")
	var worn := String(g.equipped if kind=="rider" else g.toilet_skin)
	var chosen_id := String(menu.get_meta("preview_"+kind,worn))
	var chosen: Dictionary = g.skin_reward_lookup(chosen_id)
	if chosen.is_empty() or chosen.kind!=kind: chosen = g.skin_reward_lookup(worn)
	if not chosen.is_empty(): _preview(menu,chosen,worn)
	_shelf(menu,"Owned",owned,chosen,worn)
	_shelf(menu,"On the wheel",locked,chosen,worn)

static func _preview(menu, item: Dictionary, worn: String) -> void:
	var g = menu.game
	var tone: Color = item.get("base",Kit.TILE)
	var hero := panel(menu.column,PAPER.lerp(tone,.14),SOFT_EDGE,18,12)
	var hero_skin: StyleBoxFlat = hero.get_theme_stylebox("panel")
	hero_skin.border_width_bottom = 3
	hero.name = "SkinPreview"
	hero.set_meta("skin_id",item.id)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation",12)
	hero.add_child(row)
	var sample := PanelContainer.new()
	sample.add_theme_stylebox_override("panel",plate(PAPER.lerp(tone,.42),Color("#a29c84"),14,0))
	sample.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	sample.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(sample)
	var behind := StageDecor.new()
	behind.prize = true
	behind.ink = tone.darkened(.12)
	sample.add_child(behind)
	menu.cosmetic_preview(sample,item.id,item.kind=="rider")
	var art: SubViewportContainer = sample.get_child(1)
	art.custom_minimum_size = Vector2(132,138)
	art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var copy := stack(row,3)
	copy.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	words(menu,copy,tier_name(item).to_upper(),14,true,JADE)
	words(menu,copy,String(item.name),23,true).name = "SelectedSkinName"
	if not String(item.get("blurb","")).is_empty():
		words(menu,copy,String(item.blurb),16,false,MUTE)
	var owned: bool = g.skin_owns(item.id)
	var equipped := worn==String(item.id)
	if owned:
		var equip := act(menu,copy,"Wearing" if equipped else "Equip skin","EquipSelectedSkinButton",_equip.bind(menu,item),"primary" if not equipped else "quiet")
		equip.custom_minimum_size.y = 54.0
		Album.raised_button(equip,Album.CORAL,Color("#a86c55"))
		equip.disabled = equipped
	else:
		var hint := words(menu,copy,"Unlock on the wheel",15,true,JADE)
		hint.name = "SkinLockedHint"

# Order album stickers only; the wheel must keep its existing draw pool.
static func _rarity_order(items: Array[Dictionary]) -> Array[Dictionary]:
	var ordered: Array[Dictionary] = []
	for tier: String in TIERS:
		for item: Dictionary in items:
			if item.get("tier", "") == tier:
				ordered.append(item)
	for item: Dictionary in items:
		if item.get("tier", "") not in TIERS:
			ordered.append(item)
	return ordered

static func _shelf(menu, title: String, items: Array[Dictionary], selected: Dictionary, worn: String) -> void:
	if items.is_empty(): return
	var shelf := stack(menu.column,6)
	var header := HBoxContainer.new()
	shelf.add_child(header)
	words(menu,header,title,19,true)
	if title=="Owned":
		var g = menu.game
		var trails := link(menu,header,"Trails: "+("On" if g.trails_enabled else "Off"),"TrailsButton",Callable(g,"toggle_cosmetic_trails"))
		trails.size_flags_horizontal = Control.SIZE_SHRINK_END
		trails.custom_minimum_size.x = 93
		trails.accessibility_name = "Toggle cosmetic trails. Currently "+("on" if g.trails_enabled else "off")
	var grid := GridContainer.new()
	grid.name = "OwnedSkinGrid" if title=="Owned" else "LockedSkinGrid"
	grid.columns = 3 if menu.get_viewport_rect().size.x>=680.0 else 2
	grid.add_theme_constant_override("h_separation",13)
	grid.add_theme_constant_override("v_separation",12)
	grid.mouse_filter = Control.MOUSE_FILTER_IGNORE
	shelf.add_child(grid)
	for item in _rarity_order(items):
		var b := act(menu,grid,item.name,"SkinChoice_"+String(item.id),_inspect.bind(menu,item))
		var active: bool = selected.get("id","")==item.id
		var equipped := worn==String(item.id)
		var owned: bool = menu.game.skin_owns(item.id)
		var face := plate(Color.TRANSPARENT,Color.TRANSPARENT,13,0,0)
		b.add_theme_stylebox_override("normal",face)
		b.add_theme_stylebox_override("hover",plate(Color("#fff6df90"),SOFT_EDGE,13,0))
		b.add_theme_stylebox_override("pressed",plate(Color("#e2d3b376"),SOFT_EDGE,13,0))
		b.add_theme_stylebox_override("hover_pressed",b.get_theme_stylebox("pressed"))
		b.custom_minimum_size.y = 155.0
		b.add_theme_font_size_override("font_size",1)
		for state in ["font_color","font_pressed_color","font_hover_color","font_hover_pressed_color","font_focus_color"]:
			b.add_theme_color_override(state,Color.TRANSPARENT)
		b.accessibility_name = "%s, %s, %s" % [item.name,tier_name(item),"wearing" if equipped else ("owned" if owned else "locked")]
		var inset := MarginContainer.new()
		inset.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(inset)
		inset.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		for side in ["left","right"]: inset.add_theme_constant_override("margin_"+side,3)
		var content := Album.stack(inset,0)
		var badge := LookBadge.new()
		badge.item = item
		badge.active = active
		badge.equipped = equipped
		badge.owned = owned
		badge.custom_minimum_size.y = 97
		content.add_child(badge)
		var chip_color: Color = Wheel.tier_color(String(item.get("tier",""))).lerp(item.base,.18)
		var ribbon := panel(content,PAPER.lerp(chip_color,.42 if owned else .30),JADE if active else Color("#9f9f87"),11,4)
		ribbon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var ribbon_style: StyleBoxFlat = ribbon.get_theme_stylebox("panel")
		ribbon_style.border_width_bottom = 3
		ribbon_style.shadow_size = 2
		ribbon_style.shadow_offset = Vector2(0,2)
		ribbon_style.shadow_color = Color("#61584237")
		var desc := Album.stack(ribbon,0)
		desc.alignment = BoxContainer.ALIGNMENT_CENTER
		words(menu,desc,String(item.name),16,true,INK,true)
		words(menu,desc,"Wearing" if equipped else tier_name(item),14,false,MUTE,true)

class StageDecor extends Control:
	var prize := false
	var ink := Color("#93afa0")
	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		resized.connect(queue_redraw)
	func _draw() -> void:
		# Low-contrast stamped corners leave the prize, not the wallpaper, dominant.
		for x in [17.0,size.x-17.0]:
			for y in [17.0,size.y-17.0]:
				draw_circle(Vector2(x,y),2.0,Color(ink,.66),true,-1,true)
				draw_circle(Vector2(x-.3,y-.6),.8,Kit.IVORY,true,-1,true)
		var c := size*.5
		if prize:
			var rad := minf(size.y*.42,size.x*.29)
			draw_circle(c,rad,Color(Kit.IVORY,.7),true,-1,true)
			draw_arc(c,rad+4,-.5,PI*1.25,70,Color(ink,.38),1.25,true)
			for theta in [-2.76,-.52,.49,2.63]:
				var n := Vector2(cos(theta),sin(theta))
				draw_line(c+n*(rad+12.0),c+n*(rad+22.0),Color(ink,.74),2,true)
		else:
			for j in 3:
				var y := c.y-8.0+j*7
				var len_line := 22.0-j*5.0
				draw_line(Vector2(11,y),Vector2(11+len_line,y),Color(ink,.38),1.5,true)
				draw_line(Vector2(size.x-11,y),Vector2(size.x-11-len_line,y),Color(ink,.38),1.5,true)

class LookBadge extends Control:
	var item: Dictionary
	var active := false
	var equipped := false
	var owned := false
	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		resized.connect(queue_redraw)
	func _draw() -> void:
		if item.is_empty(): return
		var c := size*.5 + Vector2(0,1)
		var r := minf(size.y*.41,size.x*.41)
		if r<6: return
		var base: Color = item.get("base",Kit.TILE)
		var accent: Color = item.get("accent",Kit.CORAL)
		var trim: Color = item.get("trim",Kit.IVORY)
		var edge := Color("#266254") if active else (Color("#3c5340") if owned else Color("#929488"))
		var band: Color = Wheel.tier_color(String(item.get("tier","")))
		var tinted := band.lerp(base,.36)
		var face := Color.from_hsv(tinted.h,minf(tinted.s*1.24+.095,.65),minf(tinted.v*1.08,1.0))
		if not owned:
			face = face.lerp(Color("#e0e0d4"),.42)
			base = base.lerp(Color("#a9b4a2"),.65)
			accent = accent.lerp(Color("#b6baaa"),.65)
		draw_circle(c+Vector2(0,4),r+4.95,Color("#61584237"),true,-1,true)
		draw_circle(c,r+5,edge,true,-1,true)
		draw_circle(c-Vector2(0,.8),r+3.2,PAPER,true,-1,true)
		draw_circle(c,r,face.darkened(.2),true,-1,true)
		draw_circle(c-Vector2(0,2.0),r-1.0,face,true,-1,true)
		draw_arc(c-Vector2(0,2),r-3.2,3.15,5.46,26,face.lightened(.36),1.6,true)
		if not Sticker.draw(self,String(item.id),c-Vector2(0,1),r*2.04,owned):
			# Large ink outline, two swatch facets and highlights. The selected
			# sticker above shows the actual Godot model and animations.
			draw_set_transform(c,0,Vector2.ONE*(r*.062))
			if String(item.kind)=="rider":
				_shape(Vector2.ZERO,[Vector2(-10,9),Vector2(-8,2),Vector2(-4,0),Vector2(4,0),Vector2(8,2),Vector2(10,9)],Kit.INK)
				_shape(Vector2.ZERO,[Vector2(-8.5,8),Vector2(-7,3),Vector2(-3.5,1),Vector2(3,1),Vector2(7,3),Vector2(8.5,8)],base)
				_shape(Vector2.ZERO,[Vector2(0,1),Vector2(3,1),Vector2(7,3),Vector2(8.5,8),Vector2(2,8)],base.darkened(.21))
				draw_line(Vector2(-2,2),Vector2(-4.5,8),accent,1.8,true)
				draw_rect(Rect2(Vector2(-5,-9),Vector2(10,9)),Kit.INK)
				draw_rect(Rect2(Vector2(-3.7,-8),Vector2(7.4,7)),trim)
				draw_circle(Vector2(1.1,-4.9),.48,Kit.INK,true,-1,true)
				draw_circle(Vector2(2.7,-4.9),.48,Kit.INK,true,-1,true)
				_shape(Vector2.ZERO,[Vector2(-6.2,-6.8),Vector2(-5,-10),Vector2(4.2,-10),Vector2(6,-6.8)],accent)
			else:
				_shape(Vector2.ZERO,[Vector2(-9,-9),Vector2(-2,-9),Vector2(-1,-2),Vector2(10,-2),Vector2(10,1),Vector2(5,5),Vector2(4,9),Vector2(-3,9),Vector2(-4,4),Vector2(-9,1)],Kit.INK)
				_shape(Vector2.ZERO,[Vector2(-7.8,-7.8),Vector2(-3,-7.8),Vector2(-2,0),Vector2(8.5,0),Vector2(7,2),Vector2(3.7,4),Vector2(3,7.8),Vector2(-2,7.8),Vector2(-3,3),Vector2(-7.8,.5)],base)
				_shape(Vector2.ZERO,[Vector2(6,1.5),Vector2(3.5,4),Vector2(3,7.5),Vector2(-.5,7.5),Vector2(-.6,5),Vector2(3,2)],base.darkened(.18))
				draw_line(Vector2(-2,0),Vector2(8,0),accent,1.4,true)
				draw_rect(Rect2(Vector2(-6.7,-6.5),Vector2(3.0,1.5)),trim)
			draw_set_transform(Vector2.ZERO,0.0,Vector2.ONE)
		if equipped or not owned:
			var pin := c + Vector2(r*.78,r*.62)
			draw_circle(pin+Vector2(0,1),12,edge,true,-1,true)
			draw_circle(pin,10,Color("#def1ca") if equipped else PAPER,true,-1,true)
			if equipped:
				draw_polyline(PackedVector2Array([pin+Vector2(-4,0),pin+Vector2(-.5,3.2),pin+Vector2(4,-3.5)]),INK,1.85,true)
			else:
				draw_arc(pin+Vector2(0,-.6),3.3,PI,TAU,15,INK,1.5,true)
				draw_rect(Rect2(pin-Vector2(4.5,.75),Vector2(9,6)),INK,false,1.5,true)
	func _shape(c: Vector2, xy: Array, color: Color) -> void:
		var pts := PackedVector2Array()
		for p: Vector2 in xy: pts.append(c+p)
		draw_colored_polygon(pts,color)
