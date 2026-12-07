extends RefCounted
## Native in-engine preview sprites, one sheet, no additional live viewports.
## Explicit save IDs keep the artwork stable when the collection is reordered.
const ATLAS := preload("res://assets/menu/skin-stickers.png")
const CELL := 120
const COLUMNS := 7
const CELLS := {
	"Original":0,
	"Ocean":1,
	"Mint":2,
	"Plum":3,
	"Pearl":4,
	"Road Cone":5,
	"Frostbite":6,
	"Afterburn":7,
	"Glitch":8,
	"Classic":9,
	"Golden Throne":10,
	"Duck Pond":11,
	"Portable Loo":12,
	"Porcelain Pop":13,
	"Marble Throne":14,
	"UFO Loo":15,
	"Disco Bowl":16,
	"locker_r_pool_shift":17,
	"locker_r_night_janitor":18,
	"locker_t_number_two":19,
	"locker_t_terrazzo":20,
	"locker_r_slip_marshal":21,
	"locker_r_bellhop":22,
	"locker_t_taxi":23,
	"locker_t_diner":24,
	"locker_r_deep_diver":25,
	"locker_r_tape_deck":26,
	"locker_t_spin_cycle":27,
	"locker_t_koi_basin":28,
	"locker_r_arcade_champ":29,
	"locker_r_storm_chaser":30,
	"locker_t_boiler_room":31,
	"locker_t_moon_hopper":32,
	"locker_r_two_ply":33,
	"locker_r_plunger_paladin":34,
	"locker_t_crown_jewel":35,
	"locker_t_last_roll":36,
}

static func draw(canvas: Control, id: String, at: Vector2, diameter: float, owned: bool) -> bool:
	if not CELLS.has(id): return false
	var index: int = CELLS[id]
	var origin := Vector2(index % COLUMNS, floori(float(index)/COLUMNS))*CELL
	var extent := Vector2.ONE*diameter
	canvas.draw_texture_rect_region(ATLAS, Rect2(at-extent*.5,extent),
		Rect2(origin,Vector2.ONE*CELL), Color.WHITE if owned else Color("#6872678c"))
	return true
