extends Control
## One chapter of the Paper Trail; its top and bottom sockets match its
## neighbors. Layout, ribbon and node hit areas all use the same coordinates.
const Kit := preload("res://SwingTheme.gd")
const GAP := 105.0
const PUCK_SIZE := Vector2(88,82)
const CURVE := [.39,.63,.75,.61,.33,.24,.43,.69,.70,.46]
const PORCELAIN := Color("#fff5da")
const OUTLINE := Color("#315963")
var stops := 10
var part := 0
var chapter := ""
var pool := Color("#8df3e2")
var ink := Color("#147e92")
var nodes: Array[Button] = []
var ticket_slot := -1
var ticket: PanelContainer
var ticket_extra := 0.0
var focus_scroll: WeakRef
var focus_map_only := false

func schedule_focus(scroller: ScrollContainer, reading_map: bool) -> void:
	focus_scroll=weakref(scroller)
	focus_map_only=reading_map
	var tick := get_tree().process_frame
	if not tick.is_connected(align_current):
		tick.connect(align_current,CONNECT_ONE_SHOT|CONNECT_DEFERRED)

func align_current() -> void:
	if not is_inside_tree() or not focus_scroll: return
	var scroller:=focus_scroll.get_ref() as ScrollContainer
	if not is_instance_valid(scroller) or not scroller.is_ancestor_of(self): return
	var stop:=nodes[ticket_slot]
	var aim_y:=scroller.size.y*(.67 if focus_map_only else .43)
	scroller.scroll_vertical+=roundi(stop.get_global_rect().get_center().y-scroller.global_position.y-aim_y)


func configure(index: int, count: int, palette: Array) -> void:
	part=index
	stops=count
	chapter=palette[0]
	pool=Color(palette[1])
	ink=Color(palette[2])
	custom_minimum_size.y=GAP*stops
	mouse_filter=MOUSE_FILTER_IGNORE
	size_flags_horizontal=SIZE_EXPAND_FILL
	resized.connect(queue_redraw)

func place(b: Button, n: int) -> void:
	nodes.append(b)
	b.anchor_left=CURVE[n]
	b.anchor_right=CURVE[n]
	b.offset_left=-PUCK_SIZE.x*.5
	b.offset_right=PUCK_SIZE.x*.5
	b.custom_minimum_size=PUCK_SIZE
	set_node_height(b,n)

func y_for(n: int) -> float:
	return (stops - n - .5) * GAP + (ticket_extra if n<ticket_slot else 0.0)

func set_node_height(b: Button, n: int) -> void:
	var y := y_for(n)
	b.offset_top=y-PUCK_SIZE.y*.5
	b.offset_bottom=y+PUCK_SIZE.y*.5

func insert_ticket(card: PanelContainer, n: int) -> void:
	ticket=card
	ticket_slot=n
	ticket.anchor_left=.035
	ticket.anchor_right=.965
	ticket.offset_left=0
	ticket.offset_right=0
	ticket.minimum_size_changed.connect(layout_ticket,CONNECT_DEFERRED)
	layout_ticket()

func layout_ticket() -> void:
	if not is_instance_valid(ticket) or not ticket.visible: return
	var h := maxf(132.0,ceilf(ticket.get_combined_minimum_size().y))
	var top := y_for(ticket_slot)+PUCK_SIZE.y*.5+3.0
	ticket.offset_top=top
	ticket.offset_bottom=top+h
	if not is_equal_approx(ticket_extra,h+12):
		ticket_extra=h+12
		custom_minimum_size.y=stops*GAP+ticket_extra
		for n in nodes.size(): set_node_height(nodes[n],n)
		queue_redraw()

func tuck_ticket() -> void:
	if not is_instance_valid(ticket) or not ticket.visible: return
	ticket.hide()
	ticket_extra=0
	custom_minimum_size.y=stops*GAP
	for n in nodes.size(): set_node_height(nodes[n],n)
	queue_redraw()

func _draw() -> void:
	if size.x<=0 or size.y<=0: return
	var field := pool.lerp(Color("#eafbec"),.42)
	draw_rect(Rect2(Vector2.ZERO,size),field)
	# Scalloped tile banks, soft foamy margins and plumbing landmarks occupy
	# the negative space; unlike status labels they never compete with numbers.
	for side in [false,true]:
		var bank := PackedVector2Array()
		for i in 65:
			var u := i/64.0
			var waves := sin(u*TAU*2.0) * .036 + sin(u*TAU*3.0) * .028
			var edge := (.107+waves*(1 if side else -1))*size.x
			bank.append(Vector2(size.x-edge if side else edge,size.y*u))
		var shape := bank.duplicate()
		shape.append(Vector2(size.x if side else 0.0,size.y))
		shape.append(Vector2(size.x if side else 0.0,0))
		draw_colored_polygon(shape,pool.lerp(Color("#ffefd2"),.77))
		draw_polyline(bank,Color(PORCELAIN,.92),4.5,true)
		draw_polyline(bank,Color(ink,.21),1.5,true)
	# A single winding sheet, not five disconnected cards. Each bend has
	# horizontal tangency so it meets the next turn without a hard elbow.
	var knots := PackedVector2Array([Vector2(size.x*.5,0.0)])
	for n in range(stops-1,-1,-1):
		knots.append(Vector2(size.x*float(CURVE[n]),y_for(n)))
	knots.append(Vector2(size.x*.5,size.y))
	var ribbon := PackedVector2Array([knots[0]])
	for k in range(1,knots.size()):
		for i in range(1,21):
			var t := i/20.0
			ribbon.append(Vector2(lerpf(knots[k-1].x,knots[k].x,smoothstep(0,1,t)),lerpf(knots[k-1].y,knots[k].y,t)))
	var shadow := PackedVector2Array()
	for p: Vector2 in ribbon: shadow.append(p+Vector2(1.5,3))
	draw_polyline(shadow,Color(ink,.18),31,true)
	draw_polyline(ribbon,Color(ink,.74),32,true)
	draw_polyline(ribbon,PORCELAIN,28,true)
	for i in range(10,ribbon.size()-1,20):
		var side := ribbon[i].direction_to(ribbon[i+1]).orthogonal()
		draw_dashed_line(ribbon[i]-side*11,ribbon[i]+side*11,Color(ink,.55),1.65,3.5)
	for n in stops:
		var x := size.x*(.78 if float(CURVE[n])<.5 else .20)
		var where := Vector2(x,y_for(n)-14)
		var kind := (part*3+n/2)%5
		if n in [1,4,7]:
			sticker(where,kind)
		else:
			var offset := -1.0 if x>size.x*.5 else 1.0
			for q: Vector2 in [Vector2(13*offset,4),Vector2(20*offset,-6)]:
				draw_circle(where+q,3.1,Color(ink,.25),false,1.3,true)
			draw_line(where-Vector2(4,0),where+Vector2(4,0),Color(Color.WHITE,.80),1.8,true)
			draw_line(where-Vector2(0,5),where+Vector2(0,5),Color(Color.WHITE,.80),1.8,true)
	# A chapter cue is scenery, not an extra read on every stop.
	var boundary_y := 20.0
	draw_string(Kit.display_font(),Vector2(16,boundary_y),chapter.to_upper(),HORIZONTAL_ALIGNMENT_LEFT,-1,13,ink.darkened(.19))

func sticker(p: Vector2, shape: int) -> void:
	var stroke:=OUTLINE
	var bright:=pool.lerp(Color.WHITE,.63)
	var shade:=Color("#f5b66e")
	draw_set_transform(p, -.12 if shape%2==0 else .12,Vector2.ONE)
	draw_set_transform(Vector2(p.x,p.y+4), -.12 if shape%2==0 else .12,Vector2(1,.4))
	draw_circle(Vector2(2,28),21,Color(ink,.13),true,-1,true)
	draw_set_transform(p, -.12 if shape%2==0 else .12,Vector2.ONE)
	match shape:
		0: # A partially unspooled bathroom roll with its cardboard core.
			var tail:=PackedVector2Array([Vector2(-10,-5),Vector2(10,-10),Vector2(11,13),Vector2(2,18),Vector2(-13,13)])
			draw_colored_polygon(tail,PORCELAIN)
			draw_polyline(PackedVector2Array([tail[0],tail[1],tail[2],tail[3],tail[4],tail[0]]),stroke,2,true)
			draw_line(Vector2(-10,7),Vector2(8,9),Color(ink,.58),1.5,true)
			draw_circle(Vector2(0,-9),13,stroke,true,-1,true)
			draw_circle(Vector2(0,-9),11,PORCELAIN,true,-1,true)
			draw_circle(Vector2(0,-9),4.2,Color("#b88d68"),true,-1,true)
		1: # Plunger leaned against the bank.
			draw_line(Vector2(-3,5),Vector2(8,-23),stroke,7,true)
			draw_line(Vector2(-3,5),Vector2(8,-23),shade,4,true)
			draw_circle(Vector2(8,-22),3,shade,true,-1,true)
			var lip:=PackedVector2Array([Vector2(-19,14),Vector2(-12,3),Vector2(-3,-1),Vector2(3,3),Vector2(10,17),Vector2(10,21),Vector2(-19,18)])
			draw_colored_polygon(lip,Color("#ed927a"))
			draw_polyline(PackedVector2Array([lip[0],lip[1],lip[2],lip[3],lip[4],lip[5],lip[6],lip[0]]),stroke,2.4,true)
			draw_line(Vector2(-18,14),Vector2(9,17),stroke,2,true)
		2: # Rubber duck next to the ribbon.
			draw_circle(Vector2(-3,4),13,stroke,true,-1,true)
			draw_circle(Vector2(-3,4),11.2,Color("#ffd465"),true,-1,true)
			draw_circle(Vector2(5,-8),9.2,stroke,true,-1,true)
			draw_circle(Vector2(5,-8),7.7,Color("#ffda69"),true,-1,true)
			draw_circle(Vector2(7,-10),1.6,stroke,true,-1,true)
			draw_colored_polygon(PackedVector2Array([Vector2(13,-8),Vector2(21,-6),Vector2(13,-3)]),Color("#d8755c"))
			draw_arc(Vector2(-3,3),6,0.35,2.8,12,Color("#ba864d"),1.8,true)
		3: # Elbow pipe and hand wheel.
			var line:=PackedVector2Array([Vector2(-15,17),Vector2(-15,-2),Vector2(-10,-9),Vector2(13,-9)])
			draw_polyline(line,stroke,12,true)
			draw_polyline(line,bright,8,true)
			draw_line(Vector2(-22,16),Vector2(-8,16),stroke,4,true)
			draw_circle(Vector2(12,-9),9,stroke,true,-1,true)
			draw_circle(Vector2(12,-9),6.8,Color("#f38c79"),true,-1,true)
			draw_line(Vector2(12,-16),Vector2(12,-2),stroke,1.5,true)
			draw_line(Vector2(5,-9),Vector2(19,-9),stroke,1.5,true)
		_: # Small porcelain WC.
			draw_rect(Rect2(3,-18,14,19),PORCELAIN)
			draw_rect(Rect2(3,-18,14,19),stroke,false,2,true)
			draw_line(Vector2(7,-13),Vector2(12,-13),Color("#d79059"),2,true)
			var wc:=PackedVector2Array([Vector2(-18,-1),Vector2(12,-1),Vector2(9,6),Vector2(4,10),Vector2(7,19),Vector2(-6,19),Vector2(-6,11),Vector2(-14,6)])
			draw_colored_polygon(wc,PORCELAIN)
			draw_polyline(PackedVector2Array([wc[0],wc[1],wc[2],wc[3],wc[4],wc[5],wc[6],wc[7],wc[0]]),stroke,2,true)
			draw_line(Vector2(-18,-2),Vector2(11,-2),stroke,3,true)
	draw_set_transform(Vector2.ZERO,0,Vector2.ONE)

class Puck extends Control:
	const DEEP := Color("#254d57")
	const COIN := Color("#ffd65b")
	var number := 0
	var earned := 0
	var available := false
	var current := false

	func _ready() -> void:
		mouse_filter=MOUSE_FILTER_IGNORE
		var b: Button=get_parent()
		b.focus_entered.connect(queue_redraw)
		b.focus_exited.connect(queue_redraw)
		b.button_down.connect(queue_redraw)
		b.button_up.connect(queue_redraw)
		resized.connect(queue_redraw)

	func star_positions() -> PackedVector2Array:
		var pts:=PackedVector2Array()
		for i in clampi(earned,0,3):
			var offset:=float(i)-(earned-1)*.5
			pts.append(Vector2(size.x*.5+offset*16.0,size.y*.5+24.0-absf(offset)*3.5))
		return pts

	func _draw() -> void:
		var b: Button=get_parent()
		var c:=size*.5-Vector2(0,3)
		var awarded:=earned>0
		var face:=Color("#3ed6b9") if awarded else (Color("#ff997c") if available else Color("#d6e2dd"))
		var edge:=Color("#14786e") if awarded else (Color("#a65243") if available else Color("#718d8d"))
		if b.get_draw_mode()==BaseButton.DRAW_PRESSED:
			c.y+=1.8
			face=face.darkened(.05)
		# The rim, glint and lower lip read as glazed porcelain at phone scale.
		draw_set_transform(c,0,Vector2(1,.78))
		draw_circle(Vector2(1,8.6),36,Color("#30464843"),true,-1,true)
		if current or b.has_focus():
			draw_circle(Vector2(0,1.5),42,DEEP,true,-1,true)
			draw_circle(Vector2(0,1.5),39.2,Color("#fff9de"),true,-1,true)
		draw_circle(Vector2(0,4),35.6,DEEP if available else edge,true,-1,true)
		draw_circle(Vector2(0,3.8),33.6,edge,true,-1,true)
		draw_circle(Vector2.ZERO,34,DEEP if available else edge,true,-1,true)
		draw_circle(Vector2.ZERO,32.2,face,true,-1,true)
		draw_arc(Vector2.ZERO,28.5,3.50,4.95,24,Color("#fffdf6ca"),3.0,true)
		draw_arc(Vector2.ZERO,28.5,5.10,5.34,8,Color("#fffdf6a5"),2.2,true)
		draw_set_transform(Vector2.ZERO,0,Vector2.ONE)
		var font:=Kit.display_font()
		var font_size:=30 if available else 26
		var baseline:=c+Vector2(-41,(font.get_ascent(font_size)-font.get_descent(font_size))*.47)
		draw_string(font,baseline,str(number),HORIZONTAL_ALIGNMENT_CENTER,82,font_size,DEEP if available else Color("#496567"))
		for p: Vector2 in star_positions():
			var star:=PackedVector2Array()
			for i in 10:
				var r:=8.5 if i%2==0 else 4.05
				var a:=i*PI/5.0-PI*.5
				star.append(p+Vector2(cos(a),sin(a))*r)
			draw_colored_polygon(star,COIN)
			star.append(star[0])
			draw_polyline(star,Color("#7e5b26"),1.6,true)
		if not available:
			# Quiet lock tab; number alone still has sufficient contrast.
			var p:=c+Vector2(22,17)
			draw_circle(p,8.1,edge,true,-1,true)
			draw_circle(p,6.7,Color("#eaf1e9"),true,-1,true)
			draw_arc(p+Vector2(0,-1),2.4,PI,TAU,12,DEEP,1.5,true)
			draw_rect(Rect2(p-Vector2(3.0,.6),Vector2(6,4.5)),DEEP)
