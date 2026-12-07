extends VBoxContainer
## A four-piece display case. A shelf tap ONLY inspects a sample; a separate
## explicit action equips an already unlocked cosmetic. No store or wallet.
const Rewards := preload("res://PearlRewards.gd")
const Specimen := preload("res://PearlSpecimen.gd")
const UI := preload("res://HomeMenu.gd")
const Kit := preload("res://SwingTheme.gd")
const TEAL := Color("#255b60")
const DARK := Color("#18484a")
const PAPER := Color("#fff9e8")
var menu
var exam: VBoxContainer
var picks: Dictionary = {}
var report: Label

static func build(club) -> void:
	var cabinet := new()
	cabinet.name = "PearlCabinet"
	club.column.add_child(cabinet)
	cabinet.setup(club)

func setup(club) -> void:
	menu = club
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	add_theme_constant_override("separation",8)
	UI.tidy_scroll(menu.scroller)
	var pearls: int = maxi(0,menu.game.pearls)
	var cleared: Dictionary = menu.game.cleared_courses
	var next := Rewards.next_locked(pearls,cleared)
	var title_row := UI.row(self,6)
	var title := UI.stretch_text(menu,title_row,"Pearl Cabinet",29,true,DARK)
	title.name = "CabinetTitle"
	var purse := UI.plate(title_row,Color("#d9efe2"),Color("#76a89c"),13,6)
	purse.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var balance := UI.text(menu,purse,"%s %s" % [str(pearls) if pearls < 1000 else "999+","Pearl" if pearls==1 else "Pearls"],16,true,DARK)
	balance.name = "CabinetLifetimePearls"
	balance.accessibility_name = "%d lifetime Pearls" % pearls
	var note := UI.stretch_text(menu,self,"First clears earn Pearls. You never spend them.",16,false,Kit.MUTED)
	note.name = "PearlsExplained"
	var next_line := "All four keepsakes unlocked!"
	if not next.is_empty():
		next_line = "Next: %s · %s" % [Rewards.ITEMS[next].name,_remaining(next)]
	var hint := UI.stretch_text(menu,self,next_line,17,true,DARK)
	hint.name = "PearlNextMilestone"
	exam = UI.stack(self,0)
	exam.name = "PearlFeaturedPreview"
	UI.text(menu,self,"THE FOUR KEEPSAKES",13,true,TEAL)
	var grid := GridContainer.new()
	grid.name = "CabinetShelf"
	grid.columns=2
	grid.add_theme_constant_override("h_separation",6)
	grid.add_theme_constant_override("v_separation",6)
	add_child(grid)
	for id in Rewards.IDS:
		var item: Dictionary=Rewards.ITEMS[id]
		var b := Button.new()
		b.name = "PearlPreview_"+id
		b.text = "Preview "+String(item.name)
		b.custom_minimum_size.y = 60
		b.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		b.focus_mode=Control.FOCUS_ALL
		b.add_theme_font_size_override("font_size",1)
		b.pressed.connect(_inspect.bind(id))
		grid.add_child(b)
		var body := HBoxContainer.new()
		body.mouse_filter=Control.MOUSE_FILTER_IGNORE
		body.add_theme_constant_override("separation",4)
		b.add_child(body)
		body.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		body.offset_left=7
		body.offset_right=-5
		var stamp=Specimen.new()
		stamp.name = "Miniature"
		stamp.prepare(id,false)
		stamp.custom_minimum_size=Vector2(42,35)
		body.add_child(stamp)
		var words:=UI.stack(body,0)
		words.alignment=BoxContainer.ALIGNMENT_CENTER
		var short_name:=UI.stretch_text(menu,words,item.short,16,true,DARK)
		short_name.add_theme_constant_override("line_spacing",-3)
		var state:=UI.text(menu,words,"",13,false,Kit.MUTED)
		picks[id] = [b,state]
	report = UI.stretch_text(menu,self,"",16,true,Color("#8d3428"))
	report.name = "PearlSaveNotice"
	var chosen: String=menu.pearl_preview_id
	if not Rewards.ITEMS.has(chosen):
		chosen=next if not next.is_empty() else "royal_pearl"
	_render(chosen)

func _remaining(id: String) -> String:
	var goal: int=Rewards.ITEMS[id].goal
	var left: int
	if id=="royal_pearl":
		left=maxi(0,goal-Rewards.launch_clear_count(menu.game.cleared_courses))
		return "%d %s left" % [left,"course" if left==1 else "courses"]
	left=maxi(0,goal-maxi(0,menu.game.pearls))
	return "%d more %s" % [left,"Pearl" if left==1 else "Pearls"]

func _inspect(id: String) -> void:
	_render(id)
	# On a compact phone the shelf can scroll under the preview. Bring the
	# picture back, without treating a preview tap as an equip or game input.
	var scroll: ScrollContainer=menu.scroller
	scroll.call_deferred("ensure_control_visible",exam)

func _render(id: String) -> void:
	menu.pearl_preview_id=id
	for old in exam.get_children():
		exam.remove_child(old)
		old.queue_free()
	var item: Dictionary=Rewards.ITEMS[id]
	var earned:=Rewards.unlocked(id,menu.game.pearls,menu.game.cleared_courses)
	var active: bool=earned and menu.game.pearl_reward_enabled(id)
	var sheet:=UI.plate(exam,PAPER,TEAL,17,10,2)
	var glaze:=sheet.get_theme_stylebox("panel") as StyleBoxFlat
	glaze.border_width_bottom=4
	var inside:=UI.stack(sheet,5)
	var head:=UI.row(inside,9)
	var stage:=UI.plate(head,item.wash,TEAL,13,2)
	stage.size_flags_vertical=Control.SIZE_SHRINK_CENTER
	var sample=Specimen.new()
	sample.name="LargePearlSample"
	sample.prepare(id,true)
	sample.custom_minimum_size=Vector2(86,68)
	stage.add_child(sample)
	var text_stack:=UI.stack(head,0)
	text_stack.alignment=BoxContainer.ALIGNMENT_CENTER
	UI.text(menu,text_stack,item.type,13,true,TEAL)
	var name_label:=UI.stretch_text(menu,text_stack,item.name,22,true,DARK)
	name_label.name="PearlPreviewTitle"
	name_label.add_theme_constant_override("line_spacing",-4)
	var info:=UI.stretch_text(menu,inside,item.copy,16,false,Kit.MUTED)
	info.name="PearlPreviewDescription"
	if earned:
		var toggle: Button=menu.action(inside,"Turn off" if active else "Turn on",menu.TEAL,_toggle.bind(id))
		toggle.name="PearlToggle"
		toggle.accessibility_name = "%s is %s. %s." % [item.name,"on" if active else "off",toggle.text]
		toggle.custom_minimum_size.y=60
		UI.raised_button(toggle,Color("#c3e8d9") if active else Color("#ffce8a"),TEAL)
	else:
		var progress: int=Rewards.launch_clear_count(menu.game.cleared_courses) if id=="royal_pearl" else maxi(0,menu.game.pearls)
		var need:=UI.stretch_text(menu,inside,"Locked · %d / %d %s" % [progress,int(item.goal),"launch courses cleared" if id=="royal_pearl" else "Pearls"],16,true,DARK)
		need.name="PearlPreviewLock"
		var bar:=ProgressBar.new()
		bar.name="PearlGoalProgress"
		bar.show_percentage=false
		bar.custom_minimum_size.y=8
		bar.max_value=item.goal
		bar.value=progress
		bar.mouse_filter=Control.MOUSE_FILTER_IGNORE
		bar.accessibility_name=need.text
		bar.add_theme_stylebox_override("background",UI.backed(Color("#d8ddcf"),Color.TRANSPARENT,4,0,0))
		bar.add_theme_stylebox_override("fill",UI.backed(Color("#398b82"),Color.TRANSPARENT,4,0,0))
		inside.add_child(bar)
	for key: String in picks:
		var b: Button=picks[key][0]
		var state: Label=picks[key][1]
		var own:=Rewards.unlocked(key,menu.game.pearls,menu.game.cleared_courses)
		var on: bool=own and menu.game.pearl_reward_enabled(key)
		var chosen:=key==id
		var def: Dictionary=Rewards.ITEMS[key]
		state.text = ("On" if on else "Unlocked") if own else ("50 clears" if key=="royal_pearl" else "%d Pearls"%int(def.goal))
		b.accessibility_name="%s. %s. %s." % [b.text,("On" if on else "Unlocked, off") if own else "Locked: "+state.text,"Selected" if chosen else "View sample"]
		b.set_meta("preview_selected",chosen)
		for control_state in ["normal","hover","pressed","hover_pressed"]:
			var bg: Color=def.wash if chosen else PAPER
			var border:=TEAL if chosen else UI.EDGE
			if control_state=="hover": bg=bg.lightened(.035)
			if control_state in ["pressed","hover_pressed"]: bg=bg.darkened(.05)
			var frame:=UI.backed(bg,border,13,4,3 if chosen else 1)
			frame.border_width_bottom=4 if chosen else 2
			b.add_theme_stylebox_override(control_state,frame)
		for color_name in ["font_color","font_hover_color","font_pressed_color","font_hover_pressed_color","font_focus_color"]:
			b.add_theme_color_override(color_name,Color.TRANSPARENT)
	report.text=String(menu.game.pearl_notice)
	report.visible=not report.text.is_empty()
	if report.visible:
		report.accessibility_name=report.text
		# Present the failure beside the equip action, not below the shelf.
		move_child(report,exam.get_index()+1)

func _toggle(id: String) -> void:
	if not Rewards.unlocked(id,menu.game.pearls,menu.game.cleared_courses): return
	var previous_focus:=get_viewport().gui_get_focus_owner()
	var restore_focus:=is_instance_valid(previous_focus) and previous_focus.name=="PearlToggle"
	menu.game.toggle_pearl_reward(id)
	if is_inside_tree():
		_render(id)
	if restore_focus and is_instance_valid(menu):
		var b:=menu.find_child("PearlToggle",true,false) as Button
		if is_instance_valid(b): b.call_deferred("grab_focus")
