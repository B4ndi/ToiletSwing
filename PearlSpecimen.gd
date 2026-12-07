extends Control
## Small, local illustrations of the effects, not equippable skinned models.
## All four are readable as stills; motion is confined to the featured sample.
const INK := Color("#25505a")
const CREAM := Color("#fff9e9")
const MINT := Color("#a7e5d8")
const BLUSH := Color("#e4bfd7")
const SEA := Color("#397f8c")
const SUN := Color("#ffda88")
var sample := ""
var featured := false
var phase := 0.0
var debt := 0.0

func prepare(id: String, detailed: bool) -> void:
	sample = id
	featured = detailed
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	focus_mode = Control.FOCUS_NONE
	set_process(featured and sample in ["pearl_bubbles", "royal_pearl"])
	queue_redraw()

func _process(delta: float) -> void:
	if not is_visible_in_tree(): return
	debt += delta
	if debt < 1.0/12.0: return
	phase = fmod(phase + debt, TAU*2.0)
	debt = 0.0
	queue_redraw()

func _draw() -> void:
	var factor := minf(size.x/112.0, size.y/78.0)
	if factor <= 0: return
	draw_set_transform((size-Vector2(112,78)*factor)*.5,0.0,Vector2.ONE*factor)
	match sample:
		"enamel_nameplate":
			# Bevel, two chrome screws, charcoal lettering, enamel plunger.
			_poly([Vector2(4,24),Vector2(9,17),Vector2(100,17),Vector2(108,24),Vector2(108,51),Vector2(101,59),Vector2(10,59),Vector2(4,52)],INK)
			_poly([Vector2(7,25),Vector2(12,20),Vector2(98,20),Vector2(105,25),Vector2(105,49),Vector2(99,55),Vector2(12,55),Vector2(7,49)],SEA)
			_poly([Vector2(10,26),Vector2(14,22),Vector2(96,22),Vector2(102,26),Vector2(102,47),Vector2(97,51),Vector2(14,51),Vector2(10,47)],Color("#effcf2"))
			for x in [15,98]:
				draw_circle(Vector2(x,36),2.5,INK,true,-1,true)
				draw_line(Vector2(x-1.1,36.7),Vector2(x+1.1,35.3),CREAM,.8,true)
			draw_line(Vector2(24,39),Vector2(34,28),SEA,3.0,true)
			_poly([Vector2(21,35),Vector2(29,42),Vector2(26,46),Vector2(16,39)],SEA)
			draw_string(ThemeDB.fallback_font,Vector2(31,40),"TOILET SWING",HORIZONTAL_ALIGNMENT_CENTER,61,8,INK)
		"pearl_bubbles":
			var points := [Vector2(15,51),Vector2(27,52),Vector2(40,44),Vector2(54,42),Vector2(68,32),Vector2(88,25)]
			var radii := [2.0,3.1,4.6,6.3,9.0,12.0]
			for i in points.size():
				var p: Vector2 = points[i]
				if featured: p.y += sin(phase*1.8 + i*.75) * (1.5+i*.2)
				_pearl(p, radii[i])
			_star(Vector2(83,48),4,CREAM)
		"pearl_cover":
			# An actual closed sticker album: page block, hard spine, ribbon.
			_poly([Vector2(23,14),Vector2(77,6),Vector2(91,57),Vector2(36,70)],INK)
			_poly([Vector2(32,19),Vector2(76,10),Vector2(87,55),Vector2(37,65)],CREAM)
			_poly([Vector2(20,11),Vector2(74,3),Vector2(87,53),Vector2(32,65)],INK)
			_poly([Vector2(23,13),Vector2(72,6),Vector2(83,51),Vector2(34,61)],BLUSH)
			_poly([Vector2(23,13),Vector2(72,6),Vector2(76,21),Vector2(28,37)],MINT)
			_poly([Vector2(28,37),Vector2(76,21),Vector2(78,29),Vector2(29,44)],Color("#d3ede3"))
			draw_line(Vector2(30,13),Vector2(42,58),Color("#5f8190"),2.0,true)
			_pearl(Vector2(55,32),9)
			_star(Vector2(69,18),4,CREAM)
			_poly([Vector2(70,58),Vector2(77,56),Vector2(80,67),Vector2(75,65),Vector2(72,69)],Color("#db817a"))
		"royal_pearl":
			# Two stamp tails, a scalloped seal, and the finish sparkle.
			_poly([Vector2(37,40),Vector2(56,49),Vector2(40,73),Vector2(37,65),Vector2(28,65)],SEA)
			_poly([Vector2(59,48),Vector2(73,39),Vector2(86,65),Vector2(77,63),Vector2(74,71)],INK)
			for i in 12:
				draw_circle(Vector2(56,34)+Vector2.RIGHT.rotated(TAU*i/12.0)*18.5,8.0,INK,true,-1,true)
			for i in 12:
				draw_circle(Vector2(56,34)+Vector2.RIGHT.rotated(TAU*i/12.0)*17.3,7.2,SUN,true,-1,true)
			draw_circle(Vector2(56,34),19.5,Color("#e7aa5b"),true,-1,true)
			draw_circle(Vector2(56,34),17.5,Color("#fff2c5"),true,-1,true)
			_pearl(Vector2(56,37),10)
			_poly([Vector2(44,25),Vector2(49,27),Vector2(55,18),Vector2(61,26),Vector2(68,21),Vector2(64,31),Vector2(48,32)],INK)
			_star(Vector2(88,18), 4.3+(sin(phase*2)*1.6 if featured else 0.0), CREAM)
			_star(Vector2(25,31), 2.8, CREAM)

func _poly(points: PackedVector2Array, fill: Color) -> void:
	draw_colored_polygon(points,fill)

func _pearl(p: Vector2, radius: float) -> void:
	draw_circle(p,radius,SEA,true,-1,true)
	draw_circle(p,radius*.82,MINT,true,-1,true)
	draw_circle(p+Vector2(radius*.1,radius*.23),radius*.63,BLUSH,true,-1,true)
	draw_circle(p-Vector2(radius*.23,radius*.25),radius*.54,CREAM,true,-1,true)

func _star(p: Vector2, radius: float, fill: Color) -> void:
	var pts := PackedVector2Array()
	for i in 8:
		pts.append(p+Vector2.UP.rotated(TAU*i/8.0)*radius*(1.0 if i%2==0 else .30))
	_poly(pts,fill)
