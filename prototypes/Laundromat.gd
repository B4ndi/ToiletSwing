extends "res://prototypes/PrototypeCourse.gd"

## Wash floor → exhaust chase → linen dispatch. The player, not a spline,
## makes both changes of heading. XZ coordinates are metres in the room.
const ROUTE_POINTS := [
	Vector3(0,0,0), Vector3(0,0,-21), Vector3(5,0,-40),
	Vector3(19,0,-60), Vector3(37,0,-77), Vector3(54,0,-94),
	Vector3(65,0,-114), Vector3(67,0,-134), Vector3(61,0,-155),
	Vector3(48,0,-175), Vector3(32,0,-194), Vector3(15,0,-213),
	Vector3(1,0,-232), Vector3(-9,0,-251), Vector3(-12,0,-270),
	Vector3(-6,0,-289), Vector3(7,0,-307), Vector3(22,0,-324),
	Vector3(33,-5.0,-337)
]
const ROUTE_WIDTHS := [49, 50, 54, 57, 54, 50, 43, 37, 34, 34, 37, 42, 47, 53, 58, 62, 63, 61, 58]
const TARGETS := [
	["SockRail", Vector3(0,14,-21), Vector3(12,1.6,6)],
	["SoapTrayLip", Vector3(5,12.1,-40), Vector3(10,1.5,6)],
	["DrumBridgeLip", Vector3(19,12.2,-60), Vector3(10,1.5,6)],
	["WasherManifold", Vector3(37,12.5,-77), Vector3(10,1.5,6)],
	["PowderSpout", Vector3(54,12.0,-94), Vector3(10,1.5,6)],
	["SpinBankOutlet", Vector3(65,12.4,-114), Vector3(10,1.5,6)],
	["IntakeCrossbar", Vector3(67,11.8,-134), Vector3(10,1.5,6)],
	["DuctClamp", Vector3(61,11.8,-155), Vector3(10,1.5,6)],
	["FilterHatch", Vector3(48,11.8,-175), Vector3(10,1.5,6)],
	["ReturnFlange", Vector3(32,12.2,-194), Vector3(10,1.5,6)],
	["DryerRack", Vector3(15,12.4,-213), Vector3(10,1.5,6)],
	["SteamShutoff", Vector3(1,12.8,-232), Vector3(10,1.5,6)],
	["LinenTrolley", Vector3(-9,12.8,-251), Vector3(11,1.5,6)],
	["DispatchHoist", Vector3(-12,13.2,-270), Vector3(12,1.5,6)],
	["BagReturn", Vector3(-6,13.2,-289), Vector3(11,1.5,6)],
	["ParcelRail", Vector3(7,12.8,-307), Vector3(11,1.5,6)],
	["ShelfFrame", Vector3(22,12.4,-324), Vector3(11,1.5,6)],
]
const ROLL := Vector3(33, -5.0, -337)
# Spin Cycle is a separate physical route. Let go under the return flange to
# dive through a visible washer door. Ordinary grips never engage the ride.
const SPIN_MOUTH := Vector3(-5.0, -11.0, -223.0)
const SPIN_CONTROL_A := Vector3(-14.0, -10.0, -229.1)
const SPIN_CONTROL_B := Vector3(-26.0, -7.0, -239.0)
const SPIN_OUTLET := Vector3(-24.0, -6.0, -254.0)
const SPIN_RADIUS := 3.55
const SPIN_SECONDS := 1.64
var spin_active := false
var spin_phase := 0.0
var spin_entry_count := 0
var spin_exit_count := 0
var _spin_start_offset := Vector3.ZERO
var _spin_next_phase := 0.0
var _spin_just_entered := false
var _spin_sound: Node

const LAUNDRY_HARDWARE_LAYER := 1 << 8
const FLOOR_Y := -17.0
# Duct tops are hardware: real headroom, never a surprise plunger target.
const ROOF_PARTS := [
	[Vector3(0, 17.9, -32.5), Vector3(24, 2.2, 17)],
	[Vector3(67, 17.3, -130), Vector3(25, 2.2, 23)],
	[Vector3(58, 16.5, -159), Vector3(25, 2.2, 19)],
	[Vector3(36, 16.6, -189), Vector3(24, 2.2, 17)],
	[Vector3(10, 17.0, -218), Vector3(27, 2.2, 17)],
]

func prototype_spec() -> Dictionary:
	return {
		"key": "laundry", "title": "Laundromat",
		"hint": "Stay on the vents, or drop through the Spin Cycle washer door.",
		"goal": ROLL, "floor_y": FLOOR_Y, "open_void": true,
		"route_points": ROUTE_POINTS, "route_widths": ROUTE_WIDTHS, "route_camera": true,
		"reach_targets": TARGETS, "roof_parts": ROOF_PARTS, "accent": Color("#dfb068"),
		"sky": Color("#bac9b1"), "gold": 18000, "silver": 24000,
	}

func _ready():
	super._ready()
	player.collision_mask |= LAUNDRY_HARDWARE_LAYER
	_spin_sound = preload("res://prototypes/SignatureCue.gd").install(self, &"washer")

func spin_axis_point(u: float) -> Vector3:
	return SPIN_MOUTH.bezier_interpolate(SPIN_CONTROL_A, SPIN_CONTROL_B, SPIN_OUTLET, clampf(u, 0, 1))

func spin_entry_direction() -> Vector3:
	return ((SPIN_CONTROL_A - SPIN_MOUTH) * Vector3(1,0,1)).normalized()

func spin_exit_direction() -> Vector3:
	return ((SPIN_OUTLET - SPIN_CONTROL_B) * Vector3(1,0,1)).normalized()

# Return the first crossing of the *open face*, not of the surrounding volume.
# Reversed travel, grazes along the rim, and a rope still in use do not enter.
func spin_crossing(a: Vector3, b: Vector3) -> float:
	var axis := spin_entry_direction()
	var d0 := (a - SPIN_MOUTH).dot(axis)
	var d1 := (b - SPIN_MOUTH).dot(axis)
	if d0 > 0.0 or d1 <= 0.0 or d1 - d0 < 0.00001: return -1.0
	var t := clampf(-d0 / (d1-d0),0.0,1.0)
	if a.lerp(b,t).distance_squared_to(SPIN_MOUTH) > SPIN_RADIUS * SPIN_RADIUS: return -1.0
	return t

func spin_seat_point(u: float) -> Vector3:
	var axis := spin_axis_point(minf(1.0,u+0.002))-spin_axis_point(maxf(0.0,u-0.002))
	var across := Vector3(-axis.z,0,axis.x).normalized()
	var angle := u * TAU
	var radius := 2.55 * smoothstep(0.0,0.24,u) * (1.0-smoothstep(0.76,1.0,u))
	return spin_axis_point(u) + radius*(across*cos(angle)+Vector3.UP*sin(angle)) + _spin_start_offset*(1.0-smoothstep(0.0,0.30,u))

func prepare_course_move(dt: float) -> void:
	super.prepare_course_move(dt)
	if roll_secured or mode != "play" or waiting_for_first_shot or dt <= 0.0:
		spin_active = false
		return
	if not spin_active:
		if attached or grinding or spin_entry_count > 0: return
		var a := player.position
		var b := a + player.velocity * dt
		if player.velocity.dot(spin_entry_direction()) < 5.5: return
		var t := spin_crossing(a,b)
		if t < 0.0: return
		var approach := (b-a)*t
		if player.test_move(player.global_transform,approach): return
		_spin_start_offset = (a+approach) - SPIN_MOUTH
		player.velocity = approach/dt
		spin_entry_count += 1
		spin_active = true
		_spin_just_entered = true
		spin_phase = 0.0
		_spin_next_phase = 0.0
		clear_trick()
		_spin_sound.fire()
		return
	_spin_next_phase = minf(1.0,spin_phase + dt / SPIN_SECONDS)
	player.velocity = (spin_seat_point(_spin_next_phase) - player.position)/dt
	# The seat tumbles with the drum. Keep the horizon stable for a portrait phone.
	rider_pivot.rotation.z = -TAU * smoothstep(0.0,1.0,_spin_next_phase)

func finish_course_move(impact: KinematicCollision3D) -> void:
	super.finish_course_move(impact)
	if not spin_active: return
	if impact != null or mode != "play":
		spin_active = false
		rider_pivot.basis = Basis.IDENTITY
		return
	if _spin_just_entered:
		_spin_just_entered = false
		return
	spin_phase = _spin_next_phase
	if spin_phase < 1.0: return
	spin_active = false
	spin_exit_count += 1
	rider_pivot.basis = Basis.IDENTITY
	player.velocity = Vector3(10.5,8.0,-24.0)
	chase.released()

func pointer_down(point: Vector2, pointer: int) -> void:
	if spin_active: return
	super.pointer_down(point,pointer)

func reset() -> void:
	super.reset()
	spin_active = false
	spin_phase = 0.0
	spin_entry_count = 0
	spin_exit_count = 0
	_spin_just_entered = false
	_spin_next_phase = 0.0
	_spin_start_offset = Vector3.ZERO

func build_room():
	super.build_room()
	for i in ROOF_PARTS.size():
		var section: Array = ROOF_PARTS[i]
		var duct := box(section[0], section[1], Color("#667b73"), "fixture")
		duct.name = "LowDuct%d" % i
		_hardware(duct)
	_build_curved_floor()

func _hardware(mesh: Node3D):
	mesh.set_meta("solid_fixture", true)
	var body := mesh.get_child(0) as StaticBody3D
	body.collision_layer = LAUNDRY_HARDWARE_LAYER
	body.collision_mask = 0

# One swept strip, not a large underlying rectangular block. Registered on
# the player's layer but not the plunger ray, like the old low exhaust ducts.
func _build_curved_floor():
	var guide: Array = ROUTE_POINTS.duplicate()
	var widths: Array = ROUTE_WIDTHS.duplicate()
	guide.push_front(Vector3(0,0,17))
	widths.push_front(ROUTE_WIDTHS[0])
	var outward: Vector3 = (guide[-1] - guide[-2]).normalized()
	guide.append(guide[-1] + outward * 17.0)
	widths.append(ROUTE_WIDTHS[-1])
	var strip := SurfaceTool.new()
	strip.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rim: Array[Vector3] = []
	for i in guide.size():
		var previous: Vector3 = guide[maxi(i-1,0)]
		var later: Vector3 = guide[mini(i+1,guide.size()-1)]
		var along := previous.direction_to(later)
		var right := Vector3(-along.z,0,along.x).normalized()
		var middle: Vector3 = Vector3(guide[i].x, FLOOR_Y, guide[i].z)
		rim.append(middle-right*float(widths[i])*0.5)
		rim.append(middle+right*float(widths[i])*0.5)
	for i in guide.size()-1:
		var p := i*2
		for corner in [p,p+2,p+1,p+1,p+2,p+3]:
			strip.set_normal(Vector3.UP)
			strip.add_vertex(rim[corner])
	var deck := MeshInstance3D.new()
	deck.name = "LaundryWashFloor"
	deck.mesh = strip.commit()
	deck.material_override = material(Color("#a9b29d"))
	add_child(deck)
	deck.create_trimesh_collision()
	var body := deck.get_child(0) as StaticBody3D
	body.add_to_group("break_floor")
	_hardware(deck)
	# A player cannot cut through the inside of the two switchbacks. These
	# knee walls back the washer island and the dispatch towel racks. The
	# opposite side stays open: this is not a wrapped rectangular corridor.
	for side_and_range in [[0,3,8], [1,12,16]]:
		var side: int = side_and_range[0]
		for i in range(side_and_range[1],side_and_range[2]):
			var a := rim[i*2+side]
			var b := rim[(i+1)*2+side]
			var h := 23.0 if side == 0 else 20.0
			var wall := box((a+b)*0.5+Vector3.UP*h*0.5,Vector3(1.5,h,a.distance_to(b)+0.5),Color("#638b84") if side == 0 else Color("#997f65"),"fixture")
			wall.name = "WashIslandBack%d" % i if side == 0 else "LinenRackBack%d" % i
			wall.basis = Basis.looking_at((b-a).normalized(),Vector3.UP)
			_hardware(wall)

func build_finish():
	build_roll()
	roll.scale = Vector3.ONE * 3.0
	var shelf := box(goal + Vector3(4.0,-5.9,-4.5), Vector3(12, 1.2, 6.0), Color("#dfb068"), "finish_pad")
	shelf.name = "LostRollShelf"
	shelf.set_meta("solid_fixture", true)

# Preview the first bend at aisle height. Do not sprint backwards through
# the whole building or look through the walls towards the stall.
func intro_camera(t: float):
	var d := lerpf(78.0, 1.83, smoothstep(0.0, 1.0, t))
	var camera_at := _intro_aisle_point(d)
	var focus := _intro_aisle_point(maxf(0.0,d-15.0))
	var settle := smoothstep(0.78,1.0,t)
	camera.position = Vector3(camera_at.x-0.12,lerpf(6.9,spawn_point.y+1.0,settle),camera_at.z)
	camera.look_at(Vector3(focus.x-0.16,lerpf(4.8,spawn_point.y+0.68,settle),focus.z))

func _intro_aisle_point(distance: float) -> Vector3:
	var bevel := minf(distance,3.0)
	return (route_point_at(distance-bevel)+route_point_at(distance+bevel))*0.5

func crossed_free_swing_goal(from: Vector3, to: Vector3) -> bool:
	if roll_secured or from.is_equal_approx(to): return false
	var nearest := Geometry3D.get_closest_point_to_segment(goal, from, to)
	return nearest.z < goal.z + 5.4 and nearest.distance_squared_to(goal) <= 6.0 * 6.0
