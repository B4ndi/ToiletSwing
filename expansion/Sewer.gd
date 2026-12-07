extends "res://prototypes/PrototypeCourse.gd"
## A low chicane around two settling vats. On a clear opening, a horizontal
## flush shoots the rider across the branch. It never changes a loaded rope.
const TARGETS := [
	["IntakeHanger",Vector3(0,18,-25),Vector3(12,1.7,7)],
	["GatehousePipe",Vector3(6,17,-50),Vector3(11,1.7,7)],
	["EastElbow",Vector3(23,17,-69),Vector3(12,1.7,8)],
	["ValveGallery",Vector3(44,16,-83),Vector3(12,1.7,8)],
	["CisternRim",Vector3(60,17,-103),Vector3(12,1.7,7)],
	["RakeTooth",Vector3(65,14,-115),Vector3(9,1.5,5)],
	["WeirBridge",Vector3(61,18,-128),Vector3(12,1.7,7)],
	["ReturnBaffle",Vector3(46,18,-148),Vector3(11,1.7,8)],
	# No overhead grate over the open settling vat: coast this gap.
	["WestValve",Vector3(7,15,-173),Vector3(13,1.7,8)],
	["OutfallGrate",Vector3(-17,19,-195),Vector3(12,1.7,8)],
	["PumpRoomHoist",Vector3(-17,21,-220),Vector3(12,1.7,8)],
	["DaylightRim",Vector3(-4,19,-242),Vector3(12,1.7,8)],
]
const GOAL_AT := Vector3(12,-1,-258)
const INLET := Vector3(46,0,-89)
const ENTRY_DIR := Vector3(0.70,0,-0.71414)
const ENTRY_RADIUS := 8.0
# Meandering bypass under the tank quay. The final direction points
# directly back towards Return Baffle; this is horizontal transport, not a jump.
const SURGE := [Vector3(46,0,-89),Vector3(50,-1,-100),Vector3(50,-2,-114),Vector3(48,-1,-126),Vector3(43,2,-137)]
const PERIOD := 5.4
const OPEN_WINDOW := 2.65
const PHASE_OFFSET := 2.6
var surge_clock := 0.0
var riding_surge := false
var surge_used := false
var dry_passes := 0
var surge_entries := 0
var surge_exits := 0
var ride_seconds := 0.0
var surge_t := 0.0
var surge_offset := Vector3.ZERO
var indicator_green := false
var signal_lit: Node3D
var signal_red: Node3D
var signal_clock: Node3D
var surge_gate: Node3D

func prototype_spec() -> Dictionary:
	var route: Array[Vector3] = []
	for target in TARGETS: route.append(target[1] - Vector3.UP * 10.0)
	return {"key":"sewer","title":"Stormwater Works","hint":"Swing the outer tank rim, or release through the striped overflow arch when its green arrows light.",
		"reach_targets":TARGETS,"spawn":Vector3(0,0.38,0),"goal":GOAL_AT,
		"floor_y":-18.0,"custom_ground":true,"route_camera":true,"route_intro":true,"route_points":route,
		"sky":Color("#b0b4a2"),"accent":Color("#f2b459"),"floor_color":Color("#536b61"),"gold":15700,"silver":22200}

func _ready():
	super._ready()
	player.collision_mask |= 1 << 9


func build_finish():
	# The works delivers to a round inspection cover, not a square pallet
	# whose front corners could wipe the rider out before the paper.
	build_roll()
	roll.scale = Vector3.ONE*3.0
	var cap:=CylinderMesh.new()
	cap.height=1.20;cap.top_radius=4.5;cap.bottom_radius=4.5;cap.radial_segments=24
	var cover:=part(self,goal-Vector3.UP*4.8,cap,Color("#9aa993"))
	var body:=StaticBody3D.new()
	body.add_to_group("finish_pad");body.add_to_group("break_floor")
	cover.add_child(body)
	var shape:=CylinderShape3D.new();shape.radius=4.5;shape.height=1.20
	var collision:=CollisionShape3D.new();collision.shape=shape;body.add_child(collision)

func reset():
	surge_clock = 0.0
	riding_surge = false
	surge_used = false
	surge_entries = 0
	dry_passes = 0
	surge_exits = 0
	ride_seconds = 0.0
	surge_t = 0.0
	surge_offset = Vector3.ZERO
	super.reset()
	update_lamps()

func open_at(t: float) -> bool:
	return fposmod(t + PHASE_OFFSET, PERIOD) < OPEN_WINDOW

func update_lamps() -> void:
	indicator_green = open_at(surge_clock)
	if is_instance_valid(signal_lit): signal_lit.visible = indicator_green
	if is_instance_valid(signal_red): signal_red.visible = not indicator_green
	if is_instance_valid(surge_gate):
		surge_gate.position.y = 13.0 if indicator_green else 0.0
	if is_instance_valid(signal_clock):
		signal_clock.rotation.z = -TAU*fposmod(surge_clock+PHASE_OFFSET,PERIOD)/PERIOD

func advance_swivels(dt: float):
	super.advance_swivels(dt)
	if mode == "play" and not waiting_for_first_shot: surge_clock = fmod(surge_clock+dt, PERIOD)
	update_lamps()

func inlet_crossing(a: Vector3,b: Vector3) -> Vector3:
	var wa := (a-INLET).dot(ENTRY_DIR)
	var wb := (b-INLET).dot(ENTRY_DIR)
	if wa > 0.0001 or wb <= 0.0 or wb-wa < 0.0001: return Vector3.INF
	var hit := a.lerp(b,clampf(-wa/(wb-wa),0,1))
	var offset := hit-INLET
	var side := Vector3(-ENTRY_DIR.z,0,ENTRY_DIR.x)
	if absf(offset.dot(side)) > ENTRY_RADIUS or offset.y < -7.0 or offset.y > 10.0: return Vector3.INF
	return hit

func surge_point(t: float) -> Vector3:
	var scaled := clampf(t,0,1)*(SURGE.size()-1)
	var i := mini(floori(scaled),SURGE.size()-2)
	var f := scaled-i
	return (SURGE[i] as Vector3).cubic_interpolate(SURGE[i+1],SURGE[maxi(0,i-1)],SURGE[mini(SURGE.size()-1,i+2)],f)

func fluid_point(t: float) -> Vector3:
	return surge_point(t)+surge_offset*(1.0-smoothstep(0.0,0.57,t))

func surge_tangent(t: float) -> Vector3:
	return (surge_point(minf(1.0,t+0.003))-surge_point(maxf(0.0,t-0.003))).normalized()

func prepare_course_move(dt: float):
	super.prepare_course_move(dt)
	if mode != "play" or roll_secured or waiting_for_first_shot or dt <= 0.0:
		riding_surge = false
		return
	if riding_surge and attached:
		riding_surge = false # A deliberate new grip always takes priority.
		return
	if not riding_surge:
		if surge_used or attached: return
		var entry := inlet_crossing(player.position,player.position+player.velocity*dt)
		if not entry.is_finite() or player.test_move(player.global_transform,entry-player.position): return
		if not indicator_green:
			dry_passes += 1
			aim_message = "PUMP CHARGING  •  USE THE OUTER BRACKETS"
			aim_message_time = 1.0
			return
		surge_t = 0.0
		surge_offset = entry-INLET
		riding_surge = true; surge_used = true; surge_entries += 1
		aim_message = "FLUSH!  •  LOOK FOR THE OUTLET GRATE"
		aim_message_time = 1.25
		ride_seconds = 0.0
		player.velocity = (entry-player.position)/dt
		return
	# Advance by distance, easing just the offset the rider entered with.
	# No jumps/teleports: normal move_and_collide still resolves every tick.
	var tangent := surge_tangent(surge_t)
	var low := maxf(0.0,surge_t-0.003)
	var high := minf(1.0,surge_t+0.003)
	var derivative := fluid_point(high).distance_to(fluid_point(low))/maxf(0.001,high-low)
	var next := minf(1.0,surge_t+27.0*dt/maxf(derivative,1.0))
	# An off-centre entry makes a slightly longer arc; move smoothly down
	# that arc rather than alternating a fast frame with a nearly idle one.
	var dest := fluid_point(next)
	player.velocity = (dest-player.position).limit_length(31.0*dt)/dt
	surge_t = next
	ride_seconds += dt
	if surge_t >= 1.0 and player.position.distance_to(surge_point(1.0)) < 0.32:
		player.velocity = tangent*26.0
		riding_surge = false
		surge_exits += 1
		aim_message = "OUTFALL  •  CATCH THE AMBER BRACKET"
		aim_message_time = 0.9

func finish_course_move(impact: KinematicCollision3D):
	super.finish_course_move(impact)
	if impact != null:
		riding_surge = false
		var body:=impact.get_collider() as Node3D
		if body!=null and body.has_meta("sloped_flow_surface"):
			# The spillway falls then rises. Spawn the splash at the real
			# triangle hit, not at the high end of an encompassing AABB.
			var pool:AABB=body.get_meta("pool_bounds")
			pool.position.y=impact.get_position().y-pool.size.y
			body.set_meta("pool_bounds",pool)

func crossed_free_swing_goal(a: Vector3,b: Vector3) -> bool:
	if roll_secured or a.is_equal_approx(b): return false
	var near := Geometry3D.get_closest_point_to_segment(goal,a,b)
	return near.y >= goal.y - 3.87 and near.distance_squared_to(goal) <= 7.25*7.25
