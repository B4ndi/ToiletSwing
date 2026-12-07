extends RefCounted
## Skins has two jobs: spin for a complete look, or wear one you own.
## Pages never mutate currency or ownership. Only an explicit press on the
## Spin button asks the game for a transaction; revealing its receipt is free.
const Kit := preload("res://SwingTheme.gd")
const Catalog := preload("res://SkinCatalog.gd")
const Wheel := preload("res://SkinRewardWheel.gd")
const COIN := preload("res://assets/menu/coin.png")
const INK := Kit.INK
const MUTE := Kit.MUTED
const JADE := Color("#266b5d")
const PAPER := Color("#fff6df")
const SOFT_EDGE := Color("#a4bcab")
const DEW := Color("#e3f0e3")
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
	var rail := panel(menu.column,Color("#aed0c0"),Color("#95b9a7"),18,3)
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
		var box := plate(Kit.IVORY if selected else Color.TRANSPARENT, SOFT_EDGE if selected else Color.TRANSPARENT,14,5,1 if selected else 0)
		for state in ["normal","pressed","hover_pressed"]: b.add_theme_stylebox_override(state,box)
		b.add_theme_stylebox_override("hover",plate(box.bg_color.lerp(Kit.IVORY,.20),box.border_color,14,5,1 if selected else 0))
		b.accessibility_name = d[0] + (", selected" if selected else "")

static func build(menu, page: String, outcome: Dictionary = {}) -> void:
	menu.column.add_theme_constant_override("separation",14)
	# The shared menu uses a heavy bordered scrollbar. Here touch scrolling is
	# primary; leave only a quiet track marker at the edge of long shelves.
	var rail: VScrollBar = menu.scroller.get_v_scroll_bar()
	var track := plate(Color.TRANSPARENT,Color.TRANSPARENT,3,0,0)
	var thumb := plate(Color("#83ae9b"),Color.TRANSPARENT,3,0,0)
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
	var board := panel(spin,Color("#f6edcf"),Color("#9aaf98"),20,0)
	board.clip_contents = true
	board.name = "WheelStage"
	var decor := StageDecor.new()
	decor.name = "CeramicBackboard"
	board.add_child(decor)
	var wheel := Wheel.new()
	wheel.name = "SkinRewardWheel"
	wheel.custom_minimum_size.y = clampf(menu.get_viewport_rect().size.y*.36,230.0,384.0)
	board.add_child(wheel)
	menu.skin_wheel = wheel
	wheel.configure(outcome.get("odds",current) if has_receipt else current,entries)

	var choices := stack(spin,0)
	var price := int(current.get("price",120))
	var balance := int(g.chest_earned_balance())
	var eligible: Dictionary = current.get("per_item",{})
	var complete := eligible.is_empty() and _all_owned(g,entries)
	var enough := balance >= price
	var available := not eligible.is_empty()
	wheel.completed = complete
	var buy := act(menu,choices,"Spin  ·  %d coins" % price,"SpinSkinButton",Callable(g,"open_skin_spin"),"primary")
	buy.custom_minimum_size.y = 65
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
	words(menu,header,"Your collection",30,true)
	var count: Label = menu.label_on(header,"%d / %d" % [owned.size(),pool.size()],18,JADE)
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
	var hero := panel(menu.column,Kit.PANEL.lerp(tone,.10),SOFT_EDGE,18,14)
	hero.name = "SkinPreview"
	hero.set_meta("skin_id",item.id)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation",12)
	hero.add_child(row)
	var sample := PanelContainer.new()
	sample.add_theme_stylebox_override("panel",plate(Kit.IVORY.lerp(tone,.20),Color.TRANSPARENT,12,0,0))
	sample.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(sample)
	menu.cosmetic_preview(sample,item.id,item.kind=="rider")
	var art: SubViewportContainer = sample.get_child(0)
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
		equip.disabled = equipped
	else:
		var hint := words(menu,copy,"Unlock on the wheel",15,true,JADE)
		hint.name = "SkinLockedHint"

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
	grid.add_theme_constant_override("h_separation",7)
	grid.add_theme_constant_override("v_separation",7)
	shelf.add_child(grid)
	for item in items:
		var b := act(menu,grid,item.name,"SkinChoice_"+String(item.id),_inspect.bind(menu,item))
		var active: bool = selected.get("id","")==item.id
		var equipped := worn==String(item.id)
		var owned: bool = menu.game.skin_owns(item.id)
		var face := plate(Kit.IVORY if owned else DEW, JADE if active else SOFT_EDGE,12,6,2 if active else 1)
		b.add_theme_stylebox_override("normal",face)
		b.add_theme_stylebox_override("hover",plate(PAPER,JADE,12,6))
		b.custom_minimum_size.y = 75.0
		b.add_theme_font_size_override("font_size",1)
		for state in ["font_color","font_pressed_color","font_hover_color","font_hover_pressed_color","font_focus_color"]:
			b.add_theme_color_override(state,Color.TRANSPARENT)
		b.accessibility_name = "%s, %s, %s" % [item.name,tier_name(item),"wearing" if equipped else ("owned" if owned else "locked")]
		var inset := MarginContainer.new()
		inset.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(inset)
		inset.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		for side in ["left","right"]: inset.add_theme_constant_override("margin_"+side,9)
		for side in ["top","bottom"]: inset.add_theme_constant_override("margin_"+side,3)
		var row := HBoxContainer.new()
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_theme_constant_override("separation",6)
		inset.add_child(row)
		var badge := LookBadge.new()
		badge.item = item
		badge.custom_minimum_size.x = 36
		row.add_child(badge)
		var desc := stack(row,0)
		desc.mouse_filter = Control.MOUSE_FILTER_IGNORE
		desc.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		words(menu,desc,String(item.name),16,true)
		words(menu,desc,tier_name(item),13,false,MUTE)
		if equipped or not owned:
			var mark := TextureRect.new()
			mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
			mark.texture = Kit.icon("check" if equipped else "lock")
			mark.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			mark.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			mark.custom_minimum_size.x = 16.0
			row.add_child(mark)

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
	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
	func _draw() -> void:
		if item.is_empty(): return
		var c := size*.5
		var base: Color = item.get("base",Kit.TILE)
		var accent: Color = item.get("accent",Kit.CORAL)
		var trim: Color = item.get("trim",Kit.IVORY)
		draw_circle(c,16.4,Kit.IVORY.lerp(base,.25),true,-1,true)
		draw_arc(c,16.4,0,TAU,40,Color(Kit.GROUT,.70),1,true)
		if String(item.kind)=="rider":
			_shape(c,[Vector2(-10,9),Vector2(-8,2),Vector2(-4,0),Vector2(4,0),Vector2(8,2),Vector2(10,9)],Kit.INK)
			_shape(c,[Vector2(-8.5,8),Vector2(-7,3),Vector2(-3.5,1),Vector2(3,1),Vector2(7,3),Vector2(8.5,8)],base)
			draw_line(c+Vector2(-3,2),c+Vector2(-5,8),accent,2.0,true)
			draw_rect(Rect2(c+Vector2(-5,-9),Vector2(10,9)),Kit.INK)
			draw_rect(Rect2(c+Vector2(-3.7,-8),Vector2(7.4,7)),trim)
			_shape(c,[Vector2(-6.2,-6.8),Vector2(-5,-10),Vector2(4.2,-10),Vector2(6,-6.8)],accent)
		else:
			_shape(c,[Vector2(-9,-9),Vector2(-2,-9),Vector2(-1,-2),Vector2(10,-2),Vector2(10,1),Vector2(5,5),Vector2(4,9),Vector2(-3,9),Vector2(-4,4),Vector2(-9,1)],Kit.INK)
			_shape(c,[Vector2(-7.8,-7.8),Vector2(-3,-7.8),Vector2(-2,0),Vector2(8.5,0),Vector2(7,2),Vector2(3.7,4),Vector2(3,7.8),Vector2(-2,7.8),Vector2(-3,3),Vector2(-7.8,.5)],base)
			draw_line(c+Vector2(-2,0),c+Vector2(8,0),accent,1.7,true)
			draw_rect(Rect2(c+Vector2(-6.7,-6.5),Vector2(3.0,1.5)),trim)
	func _shape(c: Vector2, xy: Array, color: Color) -> void:
		var pts := PackedVector2Array()
		for p: Vector2 in xy: pts.append(c+p)
		draw_colored_polygon(pts,color)
