extends Control
## A mechanical readout of a committed FULL skin. Never chooses, charges or saves.
## Wide enamel sectors are rarities; little notches around the rim are individual
## skins, in slices proportional to the very same odds shown in the drawer.
signal reveal_finished

const Kit := preload("res://SwingTheme.gd")
const TIERS := ["common","uncommon","rare","legendary","royal_flush"]
const COLORS := {
	"common":Color("#d9dbc2"),"uncommon":Color("#80c7ae"),"rare":Color("#81c9db"),
	"legendary":Color("#f1bb64"),"royal_flush":Color("#e394a9"),
}
const LINE := Color("#254d47")
const BONE := Color("#fff4db")
const DEEP := Color("#22665d")
const TOP := -PI * 0.5
const SECONDS := 1.35
var bands: Array[Dictionary] = []
var slots: Array[Dictionary] = []
var completed := false
var revealing := false
var rotation_at := 0.0
var goal_rotation := 0.0
var elapsed := 0.0
var target_id := ""
var readout := false

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	resized.connect(queue_redraw)
	set_process(false)
	accessibility_name = "Prize wheel. Each band is a rarity; the notches mark individual skins."

static func tier_color(tier: String) -> Color:
	return COLORS.get(tier,BONE)

func configure(odds: Dictionary, records: Array) -> void:
	bands.clear()
	slots.clear()
	rotation_at = 0.0
	readout = false
	var items: Dictionary = odds.get("per_item", {})
	var total := 0.0
	for entry: Dictionary in records:
		total += maxf(0.0,float(items.get(entry.id,0)))
	if total <= 0.0:
		queue_redraw()
		return
	# Offset the first edge so the idle pointer is on the face, not a boundary.
	var start := TOP - 0.37
	var edge := start
	for tier: String in TIERS:
		var lo := edge
		for entry: Dictionary in records:
			if entry.get("tier","") != tier: continue
			var chance := float(items.get(entry.id,0.0))
			if chance <= 0.0: continue
			var end := edge + TAU * chance / total
			slots.append({"id":String(entry.id),"tier":tier,"a":edge,"b":end})
			edge = end
		if edge>lo:
			bands.append({"tier":tier,"a":lo,"b":edge})
	queue_redraw()

func _offset_for(id: String) -> float:
	for slot in slots:
		if String(slot.id) == id: return fposmod(TOP - 0.5*(float(slot.a)+float(slot.b)),TAU)
	return -1.0

func _pointer_slot() -> Dictionary:
	for slot in slots:
		if fposmod(TOP - rotation_at - float(slot.a), TAU) < float(slot.b)-float(slot.a): return slot
	return {}

func item_at_pointer() -> String: return String(_pointer_slot().get("id",""))
func tier_at_pointer() -> String: return String(_pointer_slot().get("tier",""))

func start_reveal(id: String) -> bool:
	var offset := _offset_for(id)
	if offset < 0.0: return false
	target_id = id
	rotation_at = 0.0
	goal_rotation = TAU * 2.0 + offset
	elapsed = 0.0
	readout = false
	revealing = true
	set_process(true)
	return true

func _process(delta: float) -> void:
	elapsed += delta
	var t := clampf(elapsed / SECONDS,0.0,1.0)
	rotation_at = goal_rotation * (1.0 - pow(1.0-t,3.2))
	queue_redraw()
	if t >= 1.0:
		readout = true
		if elapsed >= SECONDS + 0.26: skip_reveal()

func skip_reveal() -> void:
	if not revealing: return
	rotation_at = _offset_for(target_id)
	revealing = false
	readout = true
	set_process(false)
	queue_redraw()
	reveal_finished.emit()

static func radial(a: float) -> Vector2:
	return Vector2(cos(a),sin(a))

func _sector(center: Vector2, inner: float, outer: float, a: float, b: float, tint: Color) -> void:
	if b-a>PI+0.00001:
		var middle := (a+b)*0.5
		_sector(center,inner,outer,a,middle,tint)
		_sector(center,inner,outer,middle,b,tint)
		return
	var pts := PackedVector2Array()
	var n := maxi(3,ceili((b-a)/0.045))
	for i in range(n+1): pts.append(center+radial(lerpf(a,b,float(i)/n))*outer)
	for i in range(n,-1,-1): pts.append(center+radial(lerpf(a,b,float(i)/n))*inner)
	draw_colored_polygon(pts,tint)

func _draw() -> void:
	var r := minf((size.x-34.0)*0.5, (size.y-29.0)*0.5)
	if r < 16.0: return
	var c := Vector2(size.x*0.5, size.y*0.5+4.0)
	# Slightly proud of its painted backboard, like an old pool kiosk dial.
	draw_circle(c+Vector2(0,6),r+0.7,Color("#275e4938"),true,-1,true)
	draw_circle(c,r,LINE,true,-1,true)
	draw_circle(c,r-2,BONE,true,-1,true)
	draw_circle(c,r-5,DEEP,true,-1,true)
	draw_arc(c,r-7,PI*1.10,PI*1.86,40,Color("#71b8a2"),1.4,true)
	draw_circle(c,r-10,LINE,true,-1,true)
	var face := r-12.0
	var hub := face*0.255
	if bands.is_empty():
		draw_circle(c,face,Color("#afcfbf"),true,-1,true)
		draw_arc(c,face-5,0.0,TAU,100,BONE,1,true)
		if completed:
			# Without candidates the face becomes a collection medal, never
			# fictitious segments that suggest another purchase is possible.
			_stamp("royal_flush",c+Vector2.UP*face*.59,face*.23,0.0)
			for side in [-1.0,1.0]:
				var pts := PackedVector2Array()
				for i in 23:
					var t := float(i)/22.0
					var angle := lerpf(.2,1.38,t)
					pts.append(c+Vector2(side*cos(angle),sin(angle))*(face*.66))
				draw_polyline(pts,DEEP,2.0,true)
				for i in 5:
					var a := .25+.24*i
					var root := c+Vector2(side*cos(a),sin(a))*face*.66
					_poly(root,[Vector2(0,0),Vector2(side*.085,-.13),Vector2(side*.09,-.17),Vector2(side*.135,-.14),Vector2(side*.095,-.016)],DEEP,face)
	for band in bands:
		var a := float(band.a) + rotation_at
		var b := float(band.b) + rotation_at
		var mid := (a+b)*0.5
		var tone := tier_color(band.tier)
		_sector(c,hub,face,a,b,tone)
		_sector(c,face*0.90,face,a,b,tone.darkened(.08))
		draw_line(c+radial(a)*hub,c+radial(a)*face,LINE,1.4,true)
		# Distinct stamp silhouettes, not five lines of spinning microtype.
		var mark_size := minf(face*0.19, (b-a)*face*0.22)
		if mark_size>2.8:
			var p := c+radial(mid)*(face*0.65 if mark_size>=8.0 else face*0.77)
			_stamp(String(band.tier),p,mark_size,mid+PI*.5)
		if b-a>1.55:
			for spread in [-1,1]:
				var a2 := mid + float(spread)*minf(.58,(b-a)*.27)
				var mark := c+radial(a2)*face*.70
				draw_circle(mark,2.0,tone.darkened(.27),true,-1,true)
				draw_circle(mark-radial(a2)*7.0,1.1,tone.darkened(.22),true,-1,true)
	for slot in slots:
		var a := rotation_at+float(slot.a)
		draw_line(c+radial(a)*face*.91,c+radial(a)*face,LINE,1.0,true)
	for i in 12:
		var p := c+radial(TAU*i/12.0+rotation_at)*(r-7.0)
		draw_circle(p,1.35,BONE,true,-1,true)
	# Raised brass collar and the little ceramic toilet-roll medallion.
	draw_circle(c+Vector2(0,2.5),hub+3.2,Color("#17373170"),true,-1,true)
	draw_circle(c,hub+2.0,LINE,true,-1,true)
	draw_circle(c,hub,Color("#deac67"),true,-1,true)
	draw_circle(c,hub-3,BONE,true,-1,true)
	draw_circle(c,hub-5,DEEP,true,-1,true)
	_roll(c,hub*.66)
	# The pointer is fixed to the housing, not the rotating face.
	var tip := c+Vector2.UP*(r-15.0)
	_poly(tip,[Vector2(-11,-21),Vector2(11,-21),Vector2(10,-10),Vector2(0,2),Vector2(-10,-10)],LINE)
	_poly(tip,[Vector2(-8,-18),Vector2(8,-18),Vector2(7,-11),Vector2(0,-2),Vector2(-7,-11)], Color("#ed8c76") if not readout else Color("#ffd888"))
	draw_line(tip+Vector2(-5,-16),tip+Vector2(5,-16),BONE,1.5,true)

func _poly(origin: Vector2, pts: Array, tint: Color, factor := 1.0) -> void:
	var shape := PackedVector2Array()
	for p: Vector2 in pts: shape.append(origin+p*factor)
	draw_colored_polygon(shape,tint)

func _roll(p: Vector2, unit: float) -> void:
	var s := unit/16.0
	var shape := [Vector2(-11,-7),Vector2(3,-12),Vector2(10,-9),Vector2(12,-5),Vector2(12,3),Vector2(8,7),Vector2(12,11),Vector2(5,13),Vector2(1,10),Vector2(-8,12),Vector2(-14,8),Vector2(-15,0)]
	_poly(p,shape,LINE,s)
	_poly(p,[Vector2(-10,-6),Vector2(3,-10),Vector2(9,-7),Vector2(10,-3),Vector2(10,2),Vector2(8,5),Vector2(-4,9),Vector2(-9,1)],Color("#f2d49b"),s)
	_poly(p,[Vector2(-7,-6),Vector2(3,-9),Vector2(8,-6),Vector2(-2,-2)],BONE,s)
	_poly(p,[Vector2(0,4),Vector2(9,1),Vector2(8,6),Vector2(10,9),Vector2(6,11),Vector2(2,8)],Kit.IVORY,s)
	draw_circle(p+Vector2(-7,1)*s,8*s,LINE,true,-1,true)
	draw_circle(p+Vector2(-7,1)*s,6.5*s,BONE,true,-1,true)
	draw_circle(p+Vector2(-7,1)*s,2.5*s,DEEP,true,-1,true)
	draw_line(p+Vector2(3,6)*s,p+Vector2(7,5)*s,Color("#9a947b"),1.0,true)

func _stamp(tier: String, p: Vector2, radius: float, angle: float) -> void:
	draw_set_transform(p,angle,Vector2.ONE*radius)
	var w := maxf(.105,1.05/radius)
	match tier:
		"common":
			# Roll of paper: the wide oval is the end; the folded tail
			# distinguishes it from an abstract rarity circle.
			draw_polyline(PackedVector2Array([Vector2(-.34,-.42),Vector2(.36,-.62),Vector2(.65,-.49),Vector2(.66,.03),Vector2(.30,.30),Vector2(.51,.55),Vector2(.16,.64),Vector2(-.08,.38),Vector2(-.39,.42)]),LINE,w,true)
			draw_arc(Vector2(-.36,0),.40,0,TAU,28,LINE,w,true)
			draw_arc(Vector2(-.36,0),.14,0,TAU,18,LINE,w*.62,true)
		"uncommon":
			# Handle, cup, and rubber rim of a plunger stamp.
			draw_polyline(PackedVector2Array([Vector2(.35,-.67),Vector2(.48,-.59),Vector2(.10,-.07),Vector2(-.05,-.13),Vector2(.35,-.67)]),LINE,w,true)
			draw_polyline(PackedVector2Array([Vector2(-.18,-.19),Vector2(.17,-.02),Vector2(.29,.42),Vector2(-.50,.04),Vector2(-.18,-.19)]),LINE,w,true)
			draw_line(Vector2(-.61,.11),Vector2(.29,.54),LINE,w*1.15,true)
		"rare":
			draw_polyline(PackedVector2Array([Vector2(-.78,-.20),Vector2(-.45,-.54),Vector2(.44,-.54),Vector2(.78,-.20),Vector2(0,.69),Vector2(-.78,-.20),Vector2(.78,-.20)]),LINE,w,true)
			draw_line(Vector2(-.25,-.14),Vector2(0,.55),LINE,w*.65,true)
		"legendary":
			var star := PackedVector2Array()
			for i in 11: star.append(radial(TOP+TAU*i/10.0)*(.74 if i%2==0 else .33))
			draw_polyline(star,LINE,w,true)
		"royal_flush":
			draw_polyline(PackedVector2Array([Vector2(-.8,-.4),Vector2(-.35,-.07),Vector2(0,-.7),Vector2(.35,-.07),Vector2(.8,-.4),Vector2(.61,.43),Vector2(-.61,.43),Vector2(-.8,-.4)]),LINE,w,true)
			draw_line(Vector2(-.48,.66),Vector2(.48,.66),LINE,w,true)
	draw_set_transform(Vector2.ZERO,0.0,Vector2.ONE)
