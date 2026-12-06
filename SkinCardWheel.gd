extends Control
## Render-only receipt for two already-committed random cards. No RNG, charging,
## inventory or save access: the pointer lands at the center of each saved tier.
signal draw_revealed(index: int, award: Dictionary)
signal reveal_finished

const Kit := preload("res://SwingTheme.gd")
const Catalog := preload("res://SkinCatalog.gd")
const Chest := preload("res://SkinChest.gd")
const TOP := -PI * 0.5
const SPIN_SECONDS := 0.83
const BREATH_SECONDS := 0.16
const VEHICLE := Color("#276b63")
const GOLD_RIM := Color("#c79158")
const CENTER := Color("#1e5650")
const COLORS := {
	"common": Color("#c3cfbc"),
	"uncommon": Color("#87c4a6"),
	"rare": Color("#8fcfdf"),
	"legendary": Color("#f6cb82"),
	"royal_flush": Color("#e8a6bc"),
}

var bands: Array[Dictionary] = []
var result_draws: Array[Dictionary] = []
var revealing := false
var shown := 0
var at := 0.0
var from := 0.0
var target := 0.0
var time_left := 0.0
var holding := false

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_process(false)
	resized.connect(queue_redraw)
	accessibility_name = "Weighted rarity wheel. Exact odds are in the adjacent list."

static func tier_color(tier: String) -> Color:
	return COLORS.get(tier, Kit.TILE)

func configure(per_tier: Dictionary) -> void:
	bands.clear()
	var whole := 0.0
	for tier in Chest.TIERS:
		whole += maxf(0.0, float(per_tier.get(tier, 0)))
	if not is_equal_approx(whole, 100.0):
		queue_redraw()
		return
	# The idle pointer rests at the center of the broad common segment.
	var edge := TOP - TAU * float(per_tier.get("common", 0.0)) / 200.0
	for tier: String in Chest.TIERS:
		var sweep := TAU * float(per_tier.get(tier, 0.0)) / 100.0
		if sweep <= 0.0: continue
		bands.append({"tier":tier, "start":edge, "end":edge+sweep})
		edge += sweep
	queue_redraw()

static func random_cards(awards: Array) -> Array[Dictionary]:
	var cards: Array[Dictionary] = []
	for value in awards:
		if not value is Dictionary or value.get("source","") != "random": continue
		if not value.get("id") is String: continue
		var item := Catalog.lookup(value.id)
		if item.is_empty(): continue
		cards.append(value)
		if cards.size() == Chest.RANDOM_DRAWS: break
	return cards

func stage(awards: Array, animate: bool) -> bool:
	result_draws = random_cards(awards)
	revealing = animate and not bands.is_empty() and result_draws.size() == Chest.RANDOM_DRAWS
	shown = 0
	holding = false
	if revealing:
		start_draw()
		set_process(true)
	elif not result_draws.is_empty():
		# Reopening a saved result is a still wheel. It does not perform a draw.
		at = final_offset(_tier(result_draws.back()))
		shown = result_draws.size()
		queue_redraw()
	return revealing

func _tier(award: Dictionary) -> String:
	return String(Catalog.lookup(String(award.get("id",""))).get("tier",""))

func final_offset(tier: String) -> float:
	for band in bands:
		if band.tier == tier:
			return fposmod(TOP - 0.5 * (band.start + band.end), TAU)
	return 0.0

func tier_at_pointer() -> String:
	for band in bands:
		var local := fposmod(TOP - at - float(band.start), TAU)
		if local < float(band.end) - float(band.start): return String(band.tier)
	return ""

func start_draw() -> void:
	from = fposmod(at, TAU)
	at = from
	target = from + 2.0 * TAU + fposmod(final_offset(_tier(result_draws[shown]))-from, TAU)
	time_left = SPIN_SECONDS
	holding = false

func _process(delta: float) -> void:
	time_left -= delta
	if holding:
		if time_left <= 0.0: start_draw()
		return
	var t := 1.0 - clampf(time_left/SPIN_SECONDS,0.0,1.0)
	at = lerpf(from,target,1.0-pow(1.0-t,3.0))
	queue_redraw()
	if time_left <= 0.0:
		reveal_one()
		if shown == result_draws.size():
			finish_reveal()
		else:
			holding = true
			time_left = BREATH_SECONDS

func reveal_one() -> void:
	var index := shown
	var award: Dictionary = result_draws[index]
	at = final_offset(_tier(award))
	shown += 1
	queue_redraw()
	draw_revealed.emit(index, award)

func finish_reveal() -> void:
	revealing = false
	holding = false
	set_process(false)
	reveal_finished.emit()

func skip_reveal() -> void:
	if not revealing: return
	while shown < result_draws.size(): reveal_one()
	finish_reveal()

func _draw() -> void:
	var c := size * Vector2(0.5, 0.52)
	var r := minf(size.x-10.0, size.y-24.0) * 0.5
	if r < 18.0: return
	for iy in 7:
		for ix in 7:
			var p := c + Vector2(ix-3, iy-3) * r * 0.319
			if p.distance_to(c)>r*.91:
				draw_rect(Rect2(p-Vector2.ONE, Vector2.ONE*2.5), Color("#d0dbc2"))
	draw_circle(c+Vector2(0,5),r+1,Color("#275e4f52"),true,-1,true)
	draw_circle(c,r+1.0,Kit.INK,true,-1,true)
	draw_circle(c,r-1.1,Kit.PANEL,true,-1,true)
	draw_circle(c,r-5.2,VEHICLE,true,-1,true)
	draw_circle(c,r-9.2,Kit.INK,true,-1,true)
	var face := r-10.7
	var hub := r*.25
	for band in bands:
		var a := float(band.start)+at
		var b := float(band.end)+at
		var tint := tier_color(band.tier)
		fill_arc(c,hub,face,a,b,tint)
		fill_arc(c,face*.80,face,a,b,tint.darkened(.115))
		fill_arc(c,face*.965,face,a,b,tint.lightened(.25))
		draw_line(c+radial(a)*hub,c+radial(a)*(face+0.5),Kit.INK,1.55,true)
		var mid := 0.5*(a+b)
		var glyph_radius := minf(10.8, (b-a)*face*.36)
		TierGlyph.etch(self, String(band.tier), c+radial(mid)*(face*.65 if glyph_radius>7 else face*.86), glyph_radius, Kit.INK)
	for j in 20:
		var p := c+radial(TAU*j/20.0+at)*(r-3.3)
		draw_circle(p,1.02,Kit.INK,true,-1,true)
	draw_circle(c,hub+2.1,Kit.INK,true,-1,true)
	draw_circle(c,hub,GOLD_RIM,true,-1,true)
	draw_circle(c,hub-2.1,Kit.PANEL,true,-1,true)
	draw_circle(c,hub-4.6,CENTER,true,-1,true)
	paint_plunger(c,hub*.64)
	var tip := c - Vector2(0,r-5.0)
	draw_colored_polygon(PackedVector2Array([tip+Vector2(-12,-18),tip+Vector2(12,-18),tip+Vector2(9,-10),tip+Vector2(0,2),tip+Vector2(-9,-10)]),Kit.INK)
	draw_colored_polygon(PackedVector2Array([tip+Vector2(-9.0,-16.0),tip+Vector2(9.0,-16.0),tip+Vector2(7.0,-10.6),tip+Vector2(0,-1.3),tip+Vector2(-7.0,-10.6)]),Kit.CORAL)
	draw_line(tip+Vector2(-5,-14.1),tip+Vector2(5,-14.1),Kit.PANEL,1.4,true)

static func radial(angle: float) -> Vector2:
	return Vector2(cos(angle),sin(angle))

func fill_arc(c: Vector2, inner: float, outer: float, a: float, b: float, tint: Color) -> void:
	var points := PackedVector2Array()
	var n := maxi(3,ceili((b-a)/.057))
	for i in range(n+1):
		points.append(c+radial(lerpf(a,b,float(i)/float(n)))*outer)
	for i in range(n,-1,-1):
		points.append(c+radial(lerpf(a,b,float(i)/float(n)))*inner)
	draw_colored_polygon(points,tint)

func paint_plunger(c: Vector2, r: float) -> void:
	var a := c + Vector2(r*.42,-r*.70)
	var b := c - Vector2(r*.25,-r*.10)
	draw_line(a,b,Kit.INK,r*.38,true)
	draw_line(a+Vector2(-.6,-.8),b,Kit.GOLD,r*.25,true)
	draw_circle(a,r*.17,Kit.IVORY,true,-1,true)
	var cup := PackedVector2Array([
		c+Vector2(-r*.44,-r*.11),c+Vector2(r*.02,r*.09),c+Vector2(r*.21,r*.55),
		c+Vector2(-r*.02,r*.70),c+Vector2(-r*.29,r*.66),c+Vector2(-r*.84,r*.20),
		c+Vector2(-r*.77,r*.03)])
	draw_colored_polygon(cup,Kit.CORAL)
	draw_line(c+Vector2(-r*.78,r*.18),c+Vector2(-r*.22,r*.66),Kit.IVORY,r*.105,true)

class TierGlyph extends Control:
	var tier := "common"

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var mid := size*0.5
		draw_circle(mid,7.5,COLORS.get(tier,Kit.TILE),true,-1,true)
		etch(self,tier,mid,4.55,Kit.INK)

	static func etch(canvas: Control, label: String, mid: Vector2, radius: float, tint: Color) -> void:
		var r := radius
		var w := maxf(1.08,r*.153)
		match label:
			"common":
				canvas.draw_arc(mid,r*.69,0,TAU,16,tint,w,true)
			"uncommon":
				for offset in [-.26,.26]:
					var x := float(offset)
					canvas.draw_line(mid+Vector2(x-.24,.55)*r,mid+Vector2(x+.24,-.55)*r,tint,w,true)
			"rare":
				canvas.draw_polyline(PackedVector2Array([mid+Vector2.UP*r*.87,mid+Vector2.RIGHT*r*.72,mid+Vector2.DOWN*r*.87,mid+Vector2.LEFT*r*.72,mid+Vector2.UP*r*.87]),tint,w,true)
			"legendary":
				var star := PackedVector2Array()
				for j in 11:
					var theta := -PI*.5+TAU*j/10.0
					star.append(mid+Vector2(cos(theta),sin(theta))*r*(.92 if j%2==0 else .40))
				canvas.draw_polyline(star,tint,w,true)
			"royal_flush":
				var crown := [Vector2(-.93,-.46),Vector2(-.47,-.13),Vector2(0,-.78),Vector2(.47,-.13),
					Vector2(.93,-.46),Vector2(.73,.59),Vector2(-.73,.59),Vector2(-.93,-.46)]
				var path := PackedVector2Array()
				for corner: Vector2 in crown: path.append(mid+corner*r)
				canvas.draw_polyline(path,tint,w,true)

class CardArt extends Control:
	var entry: Dictionary = {}
	var waiting := false

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var mid := size*0.5
		if waiting or entry.is_empty():
			var ghost := Color("#839b88")
			draw_arc(mid,13.4,0,TAU,20,ghost,1.15,true)
			for j in 3: draw_circle(mid+Vector2((j-1)*5.0,0),1.38,ghost,true,-1,true)
			return
		var base: Color = entry.base
		var accent: Color = entry.accent
		var trim: Color = entry.trim
		draw_circle(mid,15.2,COLORS[entry.tier],true,-1,true)
		draw_arc(mid,15.15,0,TAU,24,Kit.INK,1.0,true)
		if entry.kind == "rider":
			# Little low-poly bust with each costume's actual in-game swatches.
			gem(mid,[Vector2(-8.5,9),Vector2(-7.4,1.3),Vector2(-3.9,-1.5),Vector2(4.2,-1.5),Vector2(8.8,1.7),Vector2(9.6,9)],Kit.INK)
			gem(mid,[Vector2(-6.9,8),Vector2(-5.7,2.1),Vector2(-3.5,-.2),Vector2(3.5,-.2),Vector2(7.1,2.8),Vector2(8.0,8)],base)
			gem(mid,[Vector2(1.8,-.2),Vector2(4.4,1.1),Vector2(2.9,8.1),Vector2(.2,8.1)],accent)
			draw_rect(Rect2(mid+Vector2(-5,-9),Vector2(10,8)),Kit.INK)
			draw_rect(Rect2(mid+Vector2(-3.75,-8.0),Vector2(7.5,5.7)),trim)
			gem(mid,[Vector2(-5.4,-7.23),Vector2(-4.8,-10.25),Vector2(3.4,-10.25),Vector2(5.7,-7.23)],accent)
		else:
			gem(mid,[Vector2(-8.5,-8.8),Vector2(-.9,-8.8),Vector2(0,-1.8),Vector2(8.8,-1.9),Vector2(9.5,1.0),Vector2(5.0,5.3),Vector2(4.1,9.2),Vector2(-2.8,9.2),Vector2(-3.9,4.5),Vector2(-8.6,1.5)],Kit.INK)
			gem(mid,[Vector2(-7.45,-7.68),Vector2(-2,-7.68),Vector2(-1,-.55),Vector2(8.05,-.58),Vector2(8.0,1.2),Vector2(4.1,4.4),Vector2(3.1,8),Vector2(-1.69,8),Vector2(-2.88,3.9),Vector2(-7.45,.8)],base)
			draw_line(mid+Vector2(-2.4,.5),mid+Vector2(7.8,.5),accent,1.8,true)
			draw_rect(Rect2(mid+Vector2(-6.54,-6.54),Vector2(2.8,1.47)),trim)
		TierGlyph.etch(self,String(entry.tier),mid+Vector2(13,10),3.4,Kit.INK)

	func gem(mid: Vector2, xy: Array, tint: Color) -> void:
		var p := PackedVector2Array()
		for v: Vector2 in xy: p.append(mid+v)
		draw_colored_polygon(p,tint)
