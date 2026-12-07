extends RefCounted
## Stable collection IDs. Display names, swatches and effects may change freely;
## owned looks are saved by id, not by name or array position.
## This catalog intentionally contains no drop rates, prices or gameplay stats.

# Content providers never preload this catalog. They own their art data;
# the catalog owns ordering and a detached, stable-ID view of that data.
const RiderEdition := preload("res://RiderEdition.gd")
const ToiletEdition := preload("res://ToiletEdition.gd")

const TIERS := ["common", "uncommon", "rare", "legendary", "royal_flush"]
const LABELS := {
	"common": "Common", "uncommon": "Uncommon", "rare": "Rare",
	"legendary": "Legendary", "royal_flush": "Royal Flush"
}

# id suffix, display name, kind, tier, body colour, accent, trim, short feature.
const SHEET := [
	["pool_shift", "Pool Shift", "rider", "common", "#277985", "#ffbd54", "#f7edcf", "Poolside visor and a lifeguard stripe."],
	["night_janitor", "Night Janitor", "rider", "common", "#433f62", "#8cc6ab", "#e5bc72", "A cuffed beanie and canvas overalls with one utility pocket."],
	["number_two", "Number Two", "toilet", "common", "#eee3c4", "#d65d49", "#325665", "Racing stripes and a very official number plate."],
	["terrazzo", "Speckled Throne", "toilet", "common", "#a5c5a5", "#cf7559", "#365d59", "Hand-set terrazzo chips in pistachio enamel."],
	["slip_marshal", "Slip Marshal", "rider", "uncommon", "#e5a93b", "#315b54", "#ffedbd", "A wide rain brim and high-vis chevrons."],
	["bellhop", "Grand Bellhop", "rider", "uncommon", "#a2494d", "#e8b359", "#3c394b", "A brass-button pillbox and a double-breasted uniform."],
	["taxi", "Cab Fare", "toilet", "uncommon", "#e8ad43", "#3f4546", "#f5e6b8", "Checked enamel and a rooftop cab lamp. Seats one."],
	["diner", "Cherry Diner", "toilet", "uncommon", "#b74648", "#efe2bf", "#80b7ae", "Pleated vinyl, a chrome skirt and a diner fin."],
	["deep_diver", "Deep Diver", "rider", "rare", "#276673", "#d39d55", "#d6e8cb", "A brass dive cap and moving tide lines on the suit."],
	["tape_deck", "Tape Deck", "rider", "rare", "#b18fbe", "#493e66", "#9adacc", "A cassette cap and tape that spools across the jacket."],
	["spin_cycle", "Spin Cycle", "toilet", "rare", "#c4d5cc", "#527780", "#f2b775", "A twin-sided laundry drum tumbles in the cistern."],
	["koi_basin", "Koi Basin", "toilet", "rare", "#76b4a8", "#d9754b", "#eee0b5", "Two little koi circle an enamel garden basin."],
	["arcade_champ", "Arcade Champ", "rider", "legendary", "#613d72", "#ed9255", "#82d5bb", "A joystick cap and a jacket full of scrolling pixels."],
	["storm_chaser", "Storm Chaser", "rider", "legendary", "#4c587e", "#f0be5a", "#c3e2d6", "A weather-vane hat above a rolling storm front."],
	["boiler_room", "Boiler Room", "toilet", "legendary", "#a5664c", "#364e55", "#edc07b", "A rocking pressure needle and two little pump pistons."],
	["moon_hopper", "Moon Hopper", "toilet", "legendary", "#63798e", "#d89d67", "#a1dbca", "Lander feet, a scanning dish and an orbiting beacon."],
	["two_ply", "Two-Ply Pharaoh", "rider", "royal_flush", "#f0dcaa", "#408984", "#c58a43", "A striped pharaoh headdress with an unspooling paper sash."],
	["plunger_paladin", "Plunger Paladin", "rider", "royal_flush", "#774e60", "#cd6652", "#e7c780", "A plunger helm. The shield rises, charges up, then stamps the crest."],
	["crown_jewel", "Crown Crapper", "toilet", "royal_flush", "#794969", "#e0ad54", "#96c6b6", "Gold crown points, a turning jewel and waving pennants."],
	["last_roll", "Last Roll Express", "toilet", "royal_flush", "#55998f", "#f2ddbb", "#ce644a", "Two rolling spools feed the world's smallest paper parade."]
]

static func tier_label(tier: String) -> String:
	return String(LABELS.get(tier, ""))

static func _record(row: Array) -> Dictionary:
	var kind := String(row[2])
	var tier := String(row[3])
	return {
		"id": ("locker_r_" if kind == "rider" else "locker_t_") + String(row[0]),
		"name": row[1], "kind": kind, "tier": tier,
		"base": Color(row[4]), "accent": Color(row[5]), "trim": Color(row[6]),
		"blurb": row[7], "animated": tier in ["rare", "legendary", "royal_flush"]
	}

static var _rows: Array[Dictionary] = []
static var _by_id := {}

## Merge only art fields. Old wheel rarity and saved names/IDs still come
## from the published catalog even when the artist replaces a finish.
static func with_previous_toilet_finish(entry: Dictionary) -> Dictionary:
	if entry.kind == "toilet":
		var finish := ToiletEdition.previous_look(entry.id)
		for field: String in ["base","accent","trim","blurb","animated"]:
			if finish.has(field):
				entry[field] = finish[field]
	return entry

static func _index() -> void:
	if not _rows.is_empty():
		return
	for row: Array in SHEET:
		_rows.append(with_previous_toilet_finish(_record(row)))
	_rows.append_array(RiderEdition.entries())
	_rows.append_array(ToiletEdition.entries())
	for row: Dictionary in _rows:
		_by_id[row.id] = row

static func entries(kind := "", tier := "") -> Array[Dictionary]:
	_index()
	var out: Array[Dictionary] = []
	for row: Dictionary in _rows:
		if (kind.is_empty() or kind == row.kind) and (tier.is_empty() or tier == row.tier):
			out.append(row.duplicate())
	return out

static func lookup(id: String) -> Dictionary:
	_index()
	var row: Dictionary = _by_id.get(id, {})
	return row.duplicate()
