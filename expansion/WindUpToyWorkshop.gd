extends "res://prototypes/PrototypeCourse.gd"
## A fast straight along the toy railway opens into stepped catches around
## the carpenter's benches. Winding the fixed key indexes two real teeth
## into an optional diagonal; there is always a stationary return aisle.
const Art := preload("res://expansion/WindUpToyWorkshopArt.gd")
const S := Vector3(10,5,5)
const ENTRY := [
	["StarterCoupler",Vector3(0,17,-24),S,"coupler"],
	["EngineGrabRail",Vector3(3,25,-48),S,"rail"],
	["RedDriveWheel",Vector3(16,22,-74),S,"wheel"],
	["PaintMixerPaddle",Vector3(38,24,-89),S,"paddle"],
	["StaggeredAxle",Vector3(62,27,-101),S,"axle"],
	["LeverOnJig",Vector3(84,25,-86),S,"lever"],
	["CottonSpool",Vector3(102,28,-68),S,"spool"],
	["BenchJaw",Vector3(110,23,-44),S,"vise"],
	["SplitSpringRest",Vector3(103,21,-19),S,"spring"],
]
const OUTSIDE := [
	["MintHandwheel",Vector3(109,24,5),S,"wheel"],
	["AssemblyRack",Vector3(104,29,30),S,"rail"],
	["ScaleWeights",Vector3(85,25,48),S,"weights"],
	["ThreadGuide",Vector3(58,30,62),S,"spool"],
	["ClockworkFan",Vector3(32,30,50),S,"fan"],
]
const KEY := ["WindingKey",Vector3(90,24,2),S,"key"]
const BAILOUT := ["PaintHook",Vector3(86,24,22),S,"coupler"]
const ROTOR := Vector3(60,33,11)
const TOOTH_A := Vector3(0,-8,12.8)
const TOOTH_B := Vector3(7.4372,-8,10.4176)
const START_PHASE := -2.12
const SET_PHASE := .85
const REJOIN := ["PalletCatch",Vector3(43,22,26),S,"pallet"]
const RETURN := [
	["CabinetPull",Vector3(16,21,23),S,"coupler"],
	["MeasureHinge",Vector3(-9,26,12),S,"ruler"],
	["TeddyButton",Vector3(-31,28,-5),S,"button"],
	["PaintPotHoop",Vector3(-43,23,-30),S,"wheel"],
	["LatheChuck",Vector3(-45,27,-56),S,"axle"],
	["CabinetLatch",Vector3(-37,22,-79),S,"lever"],
]
const PAPER := Vector3(-30,6.25,-97.5)
const CABINET_DEPTH := 6.0
const FLOOR := -19.0
var escape_wheel: Node3D
var key_dial: Node3D
var key_grip: MeshInstance3D
var pawl_drum: Node3D
var tooth_a: MeshInstance3D
var tooth_b: MeshInstance3D
var winding := false
var sprung := false
var seated_time := 0.0
var time_indexing := 0.0
var index_count := 0
var tooth_catches := 0
var outside_catches := 0
var bailout_catches := 0
var key_catches := 0
var pallet_catches := 0
var used_cut := false
var has_bailed := false
var phase := START_PHASE
func prototype_spec() -> Dictionary:
	var line: Array = []
	for p: Array in ENTRY + OUTSIDE + RETURN: line.append(p[1] - Vector3.UP * 15.)
	return {"key":"wind_up_toy_workshop","title":"Wind-Up Toy Workshop",
		"hint":"Take the mint bench grips, or hold the brass winding key until it clicks and grab a passing tooth.",
		"goal":PAPER,"floor_y":FLOOR,"open_void":true,"route_points":line,"route_intro":true,
		"route_camera":true,"reach_targets":ENTRY+OUTSIDE+[KEY, BAILOUT, REJOIN]+RETURN,
		"accent":Color("#f1ad74"),"sky":Color("#efd5a8"),"gold":24000,"silver":34500}

func opening_floor():
	# The loading step is part of the physical wooden riser.
	pass

func build_room():
	var rows: Array = prototype.reach_targets
	prototype.reach_targets = []
	super.build_room()
	prototype.reach_targets = rows
	Art.room(self)
	Art.decorate(self)
	for row: Array in rows:
		var catch_mesh := Art.grip(self,row)
		Art.mount(self,row)
		if row[0] == "StarterCoupler": mark_first_beam(catch_mesh)
		if row[0] == "WindingKey":
			key_grip = catch_mesh
			catch_mesh.get_node("Grip").set_meta("pivot",catch_mesh)
	Art.escapement(self)
	set_index(0.)

func _ready():
	super._ready()
	player.collision_mask |= Art.L

func configure_environment(e: Environment):
	e.background_color = Color("#eccaa3")
	e.ambient_light_color = Color("#fff0d6")
	e.ambient_light_energy = .76
	e.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	sunlight_energy = .52
	var reflected := DirectionalLight3D.new()
	reflected.rotation_degrees = Vector3(-36,121,0)
	reflected.light_color = Color("#c6e9dd")
	reflected.light_energy = .22
	add_child(reflected)

func build_finish():
	build_roll()
	roll.scale = Vector3.ONE * 3.0
	Art.finish(self)

func collect_roll():
	super.collect_roll()
	# Cross the paper first, then drift onto the wooden dispatch tray. The
	# tray cannot catch the rider from underneath on the uphill exit arc.
	touchdown_at = goal - Vector3.UP * 3.83 + Vector3.FORWARD * CABINET_DEPTH

func tooth_position(second := false) -> Vector3:
	var t := tooth_b if second else tooth_a
	return t.global_position if is_instance_valid(t) else ROTOR + (TOOTH_B if second else TOOTH_A).rotated(Vector3.UP,START_PHASE)

func set_index(f: float):
	var clamped := clampf(f,0.,1.)
	# Three physical tooth-pitch strokes separated by a brief pallet dwell,
	# rather than a continuous swing bridge. They settle at a catchable stop.
	var s := (smoothstep(.03,.22,clamped) + smoothstep(.32,.52,clamped) + smoothstep(.66,.90,clamped)) / 3.
	index_count = int(clamped >= .22) + int(clamped >= .52) + int(clamped >= .90)
	phase = lerpf(START_PHASE,SET_PHASE,s)
	if is_instance_valid(escape_wheel): escape_wheel.rotation.y = phase
	if is_instance_valid(key_dial): key_dial.rotation.x = s * TAU
	if is_instance_valid(pawl_drum):
		pawl_drum.rotation.y = .34 * (sin(clamped * TAU * 3.) if clamped < 1. else 0.)

func grip(point: Vector2,id: int):
	var was := attached
	super.grip(point,id)
	if was or not attached: return
	if moving_anchor == escape_wheel:
		if sprung and index_count >= 2:
			tooth_catches += 1
			used_cut = true
			aim_message = "CATCH!  NOW THE PAWL"
			aim_message_time = .58
	elif moving_anchor == key_grip:
		key_catches += 1
		winding = not sprung
		seated_time = 0.0
		if not sprung:
			aim_message = "HOLD TO WIND"
			aim_message_time = .62
	elif anchor.distance_to(BAILOUT[1]) < 6.1:
		bailout_catches += 1
		if key_catches > 0 and not used_cut: has_bailed = true
	elif anchor.distance_to(OUTSIDE[2][1]) < 6.1:
		outside_catches += 1
	elif anchor.distance_to(REJOIN[1]) < 6.1:
		pallet_catches += 1

func advance_swivels(dt: float):
	if mode == "play":
		if winding:
			if not attached or moving_anchor != key_grip:
				winding = false
				seated_time = 0.0
			elif shot_time >= flight:
				seated_time += dt
				if seated_time >= .24:
					sprung = true
					winding = false
					aim_message = "TEETH INDEXING"
					aim_message_time = .72
		if sprung and time_indexing < 1.0:
			time_indexing = minf(1.,time_indexing + dt * 1.67)
			set_index(time_indexing)
	super.advance_swivels(dt)

func reset():
	super.reset()
	winding = false; sprung = false; seated_time = 0.; time_indexing = 0.
	key_catches = 0; tooth_catches = 0; outside_catches = 0; bailout_catches = 0
	pallet_catches = 0; used_cut = false; has_bailed = false
	set_index(0.)

func camera_target() -> Vector3:
	var natural := super.camera_target()
	if not is_instance_valid(player) or mode != "play" or has_bailed: return natural
	var p := player.position
	if p.y < -5 or p.x < 22 or p.x > 118 or p.z < -45 or p.z > 37: return natural
	var lead := smoothstep(-45.,-24.,p.z)
	var blend: float = lead * smoothstep(22.,42.,p.x) * (1.-smoothstep(27.,37.,p.z))
	if key_catches == 0:
		return natural.lerp(Vector3(94.5,p.y,5.),blend*.94*(1.-smoothstep(0.,21.,p.z)))
	if not used_cut:
		var destination := tooth_position() if index_count >= 2 else ROTOR + TOOTH_A.rotated(Vector3.UP,SET_PHASE)
		return natural.lerp(destination-Vector3.UP*12.,blend*.91)
	return natural.lerp(Vector3(p.x-25,p.y,REJOIN[1].z),blend*.92)

func crossed_free_swing_goal(a: Vector3,b: Vector3) -> bool:
	return not roll_secured and not a.is_equal_approx(b) and Geometry3D.get_closest_point_to_segment(goal,a,b).distance_to(goal) < 7.4
