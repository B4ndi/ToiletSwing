extends RefCounted
## Stable collection IDs. Display names, swatches and effects may change freely;
## owned cards must be saved by id, not by name or array position.
## This catalog intentionally contains no drop rates, prices or gameplay stats.

const TIERS := ["common", "uncommon", "rare", "legendary", "royal_flush"]
const LABELS := {
	"common": "Common", "uncommon": "Uncommon", "rare": "Rare",
	"legendary": "Legendary", "royal_flush": "Royal Flush"
}

# id suffix, display name, kind, tier, body colour, accent, trim, short feature.
const SHEET := [
	["pool_shift", "Pool Shift", "rider", "common", "#277985", "#ffbd54", "#f7edcf", "A sun visor and the whistle nobody listens to."],
	["night_janitor", "Night Janitor", "rider", "common", "#433f62", "#8cc6ab", "#e5bc72", "Cuffed beanie, canvas overalls and the master keys."],
	["number_two", "Number Two", "toilet", "common", "#eee3c4", "#d65d49", "#325665", "Racing stripes and a very official number plate."],
	["terrazzo", "Speckled Throne", "toilet", "common", "#a5c5a5", "#cf7559", "#365d59", "Hand-set terrazzo chips in pistachio enamel."],
	["slip_marshal", "Slip Marshal", "rider", "uncommon", "#e5a93b", "#315b54", "#ffedbd", "An oversized rain hat, slicker and striped waders."],
	["bellhop", "Grand Bellhop", "rider", "uncommon", "#a2494d", "#e8b359", "#3c394b", "A pillbox cap and the brassiest jacket in the lobby."],
	["taxi", "Cab Fare", "toilet", "uncommon", "#e8ad43", "#3f4546", "#f5e6b8", "Checked enamel and a rooftop cab lamp. Seats one."],
	["diner", "Cherry Diner", "toilet", "uncommon", "#b74648", "#efe2bf", "#80b7ae", "Pleated vinyl, a chrome skirt and a diner fin."],
	["deep_diver", "Deep Diver", "rider", "rare", "#276673", "#d39d55", "#d6e8cb", "Brass helmet with a slowly ticking depth gauge."],
	["tape_deck", "Tape Deck", "rider", "rare", "#b18fbe", "#493e66", "#9adacc", "A pocket mixtape with two turning cassette reels."],
	["spin_cycle", "Spin Cycle", "toilet", "rare", "#c4d5cc", "#527780", "#f2b775", "A twin-sided laundry drum tumbles in the cistern."],
	["koi_basin", "Koi Basin", "toilet", "rare", "#76b4a8", "#d9754b", "#eee0b5", "Two little koi circle an enamel garden basin."],
	["arcade_champ", "Arcade Champ", "rider", "legendary", "#613d72", "#ed9255", "#82d5bb", "A working pocket arcade with a bobbing pixel invader."],
	["storm_chaser", "Storm Chaser", "rider", "legendary", "#4c587e", "#f0be5a", "#c3e2d6", "A spinning wind meter and a pair of signal streamers."],
	["boiler_room", "Boiler Room", "toilet", "legendary", "#a5664c", "#364e55", "#edc07b", "A rocking pressure needle and two little pump pistons."],
	["moon_hopper", "Moon Hopper", "toilet", "legendary", "#63798e", "#d89d67", "#a1dbca", "Lander feet, a scanning dish and an orbiting beacon."],
	["two_ply", "Two-Ply Pharaoh", "rider", "royal_flush", "#f0dcaa", "#408984", "#c58a43", "A paper-roll crown and striped tissue tails that sway."],
	["plunger_paladin", "Plunger Paladin", "rider", "royal_flush", "#774e60", "#cd6652", "#e7c780", "Plunger pauldrons, a royal crest and a fluttering banner."],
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

static func entries(kind := "", tier := "") -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for row: Array in SHEET:
		if (kind.is_empty() or kind == row[2]) and (tier.is_empty() or tier == row[3]):
			out.append(_record(row))
	return out

static func lookup(id: String) -> Dictionary:
	var prefix := "locker_r_" if id.begins_with("locker_r_") else "locker_t_"
	if not id.begins_with(prefix): return {}
	var suffix := id.trim_prefix(prefix)
	var kind := "rider" if prefix == "locker_r_" else "toilet"
	for row: Array in SHEET:
		if row[0] == suffix and row[2] == kind: return _record(row)
	return {}
