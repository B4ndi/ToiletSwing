extends Control
## Small illustrated campaign stamps. These are intentionally bespoke course
## silhouettes rather than screenshots loaded by each list card.
const INK := Color("#233d35")
const PAPER := Color("#fff7e8")
const ART := {
	"level1":"M6 5h9a3 3 0 0 1 0 6H6zM7 11h12v6H7a3 3 0 0 1 0-6zM13 17v3H5v-5m3-7h.01",
	"level2":"M3 18h5m4 0h9M3 15c4 3 5 3 9 0s6-1 9 0M6 4h7c7 0 7 6 0 6H8c-1 0-2 1-2 2m0-8v6m-2-3h2",
	"level3":"M6 18h14v3H6zM9 18v3m5-3v3m3-3v3M2 15V4h18M3 4l9 5h8m-3-4v7a3 3 0 0 1-5 2",
	"level4":"M2 14h20l-4 6H7zm4 0v-4h12v4m-9-4V6h7l2 4M3 23c3-2 5 2 8 0s5 2 10 0M12 7V3h5",
	"level5":"M3 21V9l9-5 9 5v12M2 21h20M4 15h16M7 11h3m4 0h3m-4 4-5 6m-3-6v6m13-6v6",
	"festival":"M12 3a8 8 0 1 1 0 16 8 8 0 1 1 0-16Zm0 3v10m-5-5h10m-8 4-3 7m9-7 3 7M4 22h16",
	"laundry":"M5 3h14v19H5zM5 7h14m-5-2h2m-9 0h.01m5 5a4 4 0 1 1 0 8 4 4 0 1 1 0-8Zm-3 4c2-2 5 2 7 0",
	"clock":"M6 22V9L12 2l6 7v13M4 22h16M12 9a3.5 3.5 0 1 1 0 7 3.5 3.5 0 1 1 0-7Zm0 1.4v2.3h1.6M9 22v-3h6v3",
	"gondola":"M2 13 9 4l6 6m0-4 7-3M16 6l.5 4m-4 0h8l1 6-2 2h-6l-2-2zm0 3h8",
	"orbit":"M12 5a7 7 0 1 1 0 14 7 7 0 1 1 0-14Zm-7 6c-4 2-4 4-2 5 4 2 14-2 18-6 1-2 0-3-3-2m2-4v3m-2-2h4",
	"pinball":"M5 4h14l1 9-3 8H7l-3-8zM12 8a2 2 0 1 1 0 4 2 2 0 1 1 0-4ZM7 16l4 3m6-3-4 3M8 6h.01M17 7h.01",
	"minigolf":"M4 19c7-5 10-5 17-2M11 18V4l7 2-7 4m3 10h4m-11-3h.01",
	"aquarium":"M3 12c6-7 12-7 16 0-4 7-10 7-16 0l-2 5v-10zm11-2h.01m-7 2c2 0 3 3 3 5m8-13h.01m3 3h.01",
	"canopy":"M4 13C0 9 5 4 8 6c1-7 10-7 11 0 6 0 5 7 0 8l-3-1-4 2-4-2zm7 1v8m4-9v9M8 22h10",
	"baggage":"M4 8h16v12H4zM8 8V5h8v3M8 8v12m8-12v12m-6-6h4m-8 8h.01m12 0h.01",
	"hotel":"M9 7a4 4 0 1 1 8 0 4 4 0 1 1-8 0Zm2 3-8 9 2 2 2-2 2 1 2-2-1-2 3-3m1-6h.01",
	"museum":"M3 4h18v16H3zM6 7h12v10H6zm2 7 2-3 3 1 3-3m0 1v3",
	"desert":"M3 19c6-2 11-2 18 0M11 17V5a2 2 0 0 1 4 0v12m-4-5H7V8m8 2h4V6M4 6h.01M5 3h.01",
	"sewer":"M3 15V9l4-5h10l4 5v6M7 14v-4l3-2h4l3 2v4M2 18c3 2 5 2 8 0s5 2 8 0l4-1",
	"foundry":"M5 8h14l-3 11H8zm0 0L3 4m16 4 2-4M9 7c-2-2 2-2 0-4m5 4c-2-2 2-2 0-4M11 13l1 2 2-2",
	"roadworks":"M2 20h20M8 20V7h8v13M3 12h18v4H3zm2 4 3-4m4 4 3-4m4 4 2-3",
	"hardware":"M5 16 15 5l4 4L8 20zM13 5l3-3 6 6-3 3M5 16l3 4m-5-1 2 2",
	"pottery":"M9 3h6l-1 4c3 3 5 5 5 8s-3 6-7 6-7-3-7-6 2-5 5-8zm-3 8c3 3 9 3 12 0m-9 7h6",
	"garden":"M8 14h8l-1 7H9zm4 0v-4m0 2C5 12 4 7 4 5c5-1 8 1 8 5 1-4 5-6 8-6 0 6-4 8-8 8",
	"record_shop":"M12 3a9 9 0 1 1 0 18 9 9 0 1 1 0-18Zm0 6a3 3 0 1 1 0 6 3 3 0 1 1 0-6ZM5 12c0-4 3-7 7-7m6 7c0 3-2 6-6 6",
	"mail_train":"M4 17v-6h8V6h5l3 3v8zm0-5V8h4v3m6-1h4M2 20h20m-15-3v3m10-3v3",
	"backstage":"M4 3h16v19H4zM4 3c7 2 7 10 2 15m14-15c-7 2-7 10-2 15m-8 2h4",
	"rainy_rooftops":"m2 12 10-7 10 7m-17-2v10h14V10M10 20v-5h4v5M4 2l-2 3m7-4L7 4m14-2-2 3",
	"sushi_bar":"M4 13c0-4 16-4 16 0v4c0 3-16 3-16 0zm0 0c0 3 16 3 16 0M9 13h6m4-10-7 5m10-3-7 4",
	"radio_array":"M2 18c8 0 14-4 18-13l-1 9-4 5-7 2zm9-4 2-8m3-1h.01m1 14-3 3m-4-1 1 1",
	"bakery":"M4 13a8 7 0 0 1 16 0v6H4zm0 4h16M8 10l2 4m2-5 2 5m2-4 2 4",
	"fossil_dig":"M2 10c4-5 11-6 16-3l3 3-3 2-2-1-2 3-3-1-2 2H6L2 12zm5 4-2 5m6-5-1 6m4-7 2 4m2-8h.01",
	"movie_backlot":"M3 10h18v11H3zm0 0L2 6l18-4 1 4zm3-5 3 3m3-4 3 2m3-3 2 2M9 13l6 3-6 3z",
	"kite_beach":"M12 2l8 8-8 7-8-7zm0 0v15m-8-7h16m-8 7c0 2-4 1-4 3s5 0 5 2M6 19l2 1-2 2",
	"after_hours_library":"M3 5c4-1 7 0 9 2 2-2 5-3 9-2v13c-4-1-7 0-9 2-2-2-5-3-9-2zm9 2v13M6 9l3 1m-3 3 3 1m6-4 3-1m-3 5 3-1",
	"sewing_studio":"M5 5h13l-2 3v10H7V8zm1 3h11M7 16h9m1-10 4 2-3 8m1 3-3 2H5",
	"salt_flats":"m2 18 5-11 4 5 3-3 4 6 4 3m-20 3h20M7 7l1 6 3 2m4-8 2-3 3 1",
	"skate_bowl":"M2 8c4 0 5 2 7 6 2 3 4 3 6 0 2-4 3-6 7-6M2 9v11h20V9M8 11h7m-7 1h.01m6 0h.01",
	"phone_repair":"M6 3h12a2 2 0 0 1 2 2v14a2 2 0 0 1-2 2H6a2 2 0 0 1-2-2V5a2 2 0 0 1 2-2zm2 5 2 3 2-1-1 5 4-4m-5 7h4",
	"lantern_canal_market":"M9 3h6l3 5v6l-3 4H9l-3-4V8zm-3 5h12M6 14h12m-6-6v6M2 21c3-2 4 2 8 0s5 2 8 0 3 0 4 0",
	"dragon_parade":"M3 14c4-7 9 2 13-4l3-3-2-4 4 2v6l-3 4c-5 6-9-2-14 2m13-8h.01m-8-6 1 3M4 21h16",
	"ice_sculpture_trail":"m12 2 4 7 6 3-6 3-4 7-4-7-6-3 6-3zm0 0v20M2 12h20m-14-7 8 14m0-14-8 14",
	"paper_city_blueprint":"M3 20V8l6-3 6 2 6-4v14l-6 4-6-2zm6-15v14m6-12v14m-12-7 6-3 6 2 6-4",
	"wind_up_toy_workshop":"M6 10h12l2 3v7H4v-7zm2 0V7h8v3m-6 5h.01m4 0h.01m-5 3h6m-3-11V4h4m-4 0H8",
	"lake_buoy_regatta":"M3 16h18l-4 4H7zM12 16V3l7 10h-7m-2-8-6 8h6M2 23c3-2 5 1 8 0s6-1 8 0l4-1",
	"giant_dog_groomer":"M8 8c-2 5 2 8 4 7 2 1 6-2 4-7M5 9l-2 4 3 4m13-8 2 4-3 4M7 21h10M10 10h.01m4 0h.01",
	"echo_cavern":"M2 20 5 6l4 7 3-9 4 10 3-6 3 12H2zm6-2 4-4 4 4",
	"plumbing_dispatch_hq":"M3 4h5v8h8V7h5v10H3zm5 8v5m8-5v5M6 22h12M12 17v5",
	"last_roll_warehouse":"M3 20V9l9-6 9 6v11H3zm4 0v-8h10v8m-10-4h10m-5-4v8",
	"royal_throne":"m3 7 5 4 4-7 4 7 5-4-2 10H5L3 7zm3 13h12M12 13l2 1-2 2-2-2z",
}
static var _cache := {}
var key := "level1"
var tone := Color("#9dd5c2")
var open := false
var cleared := false
var enrolled := false
var index := 0

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	resized.connect(queue_redraw)

static func glyph(key: String) -> Texture2D:
	if _cache.has(key): return _cache[key]
	var path := String(ART.get(key,ART.level1))
	var svg := '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" width="96" height="96"><path d="%s" fill="none" stroke="#%s" stroke-width="1.65" stroke-linejoin="round" stroke-linecap="round"/></svg>' % [path,INK.to_html(false)]
	var bitmap := Image.new()
	bitmap.load_svg_from_string(svg)
	var texture := ImageTexture.create_from_image(bitmap)
	_cache[key] = texture
	return texture

func _draw() -> void:
	var center := Vector2(size.x*.5,size.y*.5-1.0)
	var r := minf(size.x*0.31,size.y*.42)
	if r <= 5.0: return
	var edge := INK if open else Color("#728a7d")
	var face := tone if open else tone.lerp(Color("#e5e2d4"),.37)
	draw_circle(center+Vector2(0,6.8),r+5.8,Color("#907d5a48"),true,-1,true)
	draw_circle(center+Vector2(0,3.6),r+5.0,edge.darkened(.07),true,-1,true)
	draw_circle(center,r+5.0,edge,true,-1,true)
	draw_circle(center-Vector2(0,.7),r+3.4,PAPER,true,-1,true)
	draw_circle(center,r+.3,face.darkened(.29),true,-1,true)
	draw_circle(center+Vector2(.2,-2.1),r-1.25,face,true,-1,true)
	draw_arc(center+Vector2(0,-2),r-4.0,3.29,5.34,26,face.lightened(.44),2.3,true)
	draw_arc(center+Vector2(0,-2),r-4.0,0.32,2.37,26,face.darkened(.13),1.35,true)
	var dim := Vector2.ONE*r*1.14
	draw_texture_rect(glyph(key),Rect2(center-dim*.5-Vector2(0,1),dim),false,Color.WHITE if open else Color("#43695abb"))
	# Small attached achievement pin says whether a playable sticker is cleared,
	# while the separate card labels communicate the same state in text.
	var pin := center+Vector2(r*.78,r*.64)
	if cleared:
		draw_circle(pin+Vector2(0,1),13.5,edge,true,-1,true)
		draw_circle(pin,11.3,Color("#dcf0cc"),true,-1,true)
		draw_polyline(PackedVector2Array([pin+Vector2(-4,0), pin+Vector2(-.6,3),pin+Vector2(4,-3.5)]),INK,2.1,true)
	elif not open:
		draw_circle(pin+Vector2(0,1),13.0,edge,true,-1,true)
		draw_circle(pin,11.2,PAPER,true,-1,true)
		draw_arc(pin+Vector2(0,-1),3.45,PI,TAU,13,INK,1.6,true)
		draw_rect(Rect2(pin-Vector2(4.95,.8),Vector2(9.9,6.3)),INK,false,1.6,true)
	if enrolled:
		draw_circle(center+Vector2(-r*.80,-r*.61),8.3,INK,true,-1,true)
		draw_circle(center+Vector2(-r*.80,-r*.61),6.2,Color("#f5ad8a"),true,-1,true)
