extends "res://prototypes/PrototypeCourse.gd"

## The roof presses the path down, not the shared swing physics. Wide first
## stocking rail; tight, alternating warm guides down the service chase.
const TARGETS := [
	["SockRail", Vector3(0, 14, -21), Vector3(12, 1.6, 6)],
	["SoapTrayLip", Vector3(-3.5, 11.6, -42), Vector3(9, 1.5, 6)],
	["DrumBridgeLip", Vector3(4.5, 12.4, -63), Vector3(9, 1.5, 6)],
	["DuctClamp", Vector3(-3.2, 11.8, -84), Vector3(10, 1.5, 6)],
	["DryerRack", Vector3(0, 12.5, -100), Vector3(11, 1.5, 5)],
]
const ROLL := Vector3(0, 1.6, -114)
# This dedicated layer is only on the player sweep, not plunger targeting.
const LAUNDRY_HARDWARE_LAYER := 1 << 8
const ROOF_PARTS := [
	[Vector3(0, 17.9, -32.5), Vector3(24, 2.2, 17)],
	[Vector3(0, 17.1, -59), Vector3(24, 2.2, 24)],
	[Vector3(0, 16.5, -88), Vector3(24, 2.2, 25)],
]

func prototype_spec() -> Dictionary:
	return {
		"key": "laundry",
		"title": "Laundromat",
		"hint": "Quick catches under the dryer ducts. Stay low; aim for the gold lips.",
		"goal": ROLL,
		"floor_y": -12.0,
		"floor_color": Color("#a9b29d"),
		"reach_targets": TARGETS,
		"roof_parts": ROOF_PARTS,
		"accent": Color("#dfb068"),
		"sky": Color("#bac9b1"),
		"gold": 6500,
		"silver": 9800,
	}

func _ready():
	super._ready()
	player.collision_mask |= LAUNDRY_HARDWARE_LAYER

func build_room():
	super.build_room()
	for section in range(ROOF_PARTS.size()):
		var datum: Array = ROOF_PARTS[section]
		var duct := box(datum[0], datum[1], Color("#667b73"), "fixture") as MeshInstance3D
		duct.name = "LowDuct%d" % section
		duct.set_meta("solid_fixture", true)
		var body := duct.get_child(0) as StaticBody3D
		body.collision_layer = LAUNDRY_HARDWARE_LAYER
		body.collision_mask = 0

func build_finish():
	build_roll()
	roll.scale = Vector3.ONE * 3.0
	# The shelf sits behind its opening. A floor reaching into the aisle
	# would catch a slightly low run from underneath before it could rise in.
	var shelf := box(goal - Vector3(0, 4.8, 3.0), Vector3(12, 1.2, 7.4), Color("#dfb068"), "finish_pad")
	shelf.name = "LostRollShelf"
	shelf.set_meta("solid_fixture", true)

# Stay in the service aisle during the inherited backwards intro timing;
# the standard outdoor lift would travel through this course's duct roofs.
func intro_camera(t: float):
	var start := goal + Vector3(-4.2, 5.9, 12.5)
	var end := spawn_point + Vector3(-0.12, 1.0, -1.83)
	var eased := smoothstep(0.0, 1.0, t)
	camera.position = start.lerp(end, eased)
	camera.look_at(spawn_point + Vector3(-0.16, 0.68, 0.0))

func crossed_free_swing_goal(from: Vector3, to: Vector3) -> bool:
	if roll_secured or from.is_equal_approx(to): return false
	var nearest := Geometry3D.get_closest_point_to_segment(goal, from, to)
	return nearest.z < goal.z + 5.4 and nearest.distance_squared_to(goal) <= 6.0 * 6.0
