extends RefCounted
## Static native portraits leave GPU headroom for the single live inspector.
## Generated atlas slots are keyed by permanent wardrobe ID, not UI order.
const ATLAS := preload("res://assets/menu/skin-stickers.png")
const INDEX := preload("res://SkinStickerIndex.gd")
const CELL := INDEX.CELL
const COLUMNS := INDEX.COLUMNS
const CELLS := INDEX.CELLS
const LOCKED_TINT := Color("#9ca69caf")

static func draw(canvas: Control, id: String, at: Vector2, diameter: float, owned: bool) -> bool:
	if not CELLS.has(id): return false
	var index: int = CELLS[id]
	var origin := Vector2(index % COLUMNS, floori(float(index)/COLUMNS))*CELL
	var extent := Vector2.ONE*diameter
	canvas.draw_texture_rect_region(ATLAS, Rect2(at-extent*.5,extent),
		Rect2(origin,Vector2.ONE*CELL), Color.WHITE if owned else LOCKED_TINT)
	return true
