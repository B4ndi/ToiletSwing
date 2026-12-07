extends "res://prototypes/PrototypeCourse.gd"

# Three alpine beats, deliberately not an avenue: a rising east-side shelf,
# a long traverse west across the ice cut, then a summit turn into the bowl.
const CABINS := [
	["ValleyGrip",     Vector3(0, 18, -28),     Vector3(13, 1.6, 7)],
	["PineLift",       Vector3(5, 24, -58),     Vector3(13, 1.6, 8)],
	["SpruceCorner",   Vector3(19, 27, -82),    Vector3(12, 1.6, 8)],
	["EastShelf",      Vector3(39, 31, -104),   Vector3(12, 1.6, 10)],
	["LookoutLift",    Vector3(62, 37, -123),   Vector3(12, 1.6, 9)],
	["NeedleTurn",     Vector3(76, 41, -146),   Vector3(12, 1.6, 9)],
	["GlacierGate",    Vector3(75, 44, -174),   Vector3(12, 1.6, 10)],
	["IceNotch",       Vector3(59, 45, -199),   Vector3(12, 1.6, 10)],
	["WestTraverse",   Vector3(35, 43, -219),   Vector3(12, 1.6, 9)],
	["RavineLift",     Vector3(10, 42, -240),   Vector3(12, 1.6, 9)],
	["MoraineLift",    Vector3(-15, 44, -262),  Vector3(12, 1.6, 9)],
	["WestCornice",    Vector3(-34, 48, -285),  Vector3(12, 1.6, 10)],
	["PinnacleTurn",   Vector3(-39, 54, -310),  Vector3(12, 1.6, 9)],
	["HighRidgeLift",  Vector3(-32, 61, -336),  Vector3(12, 1.6, 9)],
	["CrownLift",      Vector3(-18, 66, -361),  Vector3(13, 1.6, 9)],
	["SaddleLift",     Vector3(0, 72, -389),    Vector3(13, 1.6, 9)],
	["RescueLift",     Vector3(19, 56, -427),   Vector3(10, 1.6, 8)],
]
const LODGE := Vector3(30, 47, -457)

# A one-way ski piste below the Needle Turn release. S is forward Z travel;
# the renderer and this swept top contact sample the same banked surface.
const POWDER_START_Z := -166.0
const POWDER_LENGTH := 64.0
const POWDER_ENTRY_LENGTH := 24.0
const POWDER_JUMP_FLAGS := 52.0
const POWDER_CLEARANCE := 0.39
const POWDER_PROFILE := [
	Vector3(82.0,24.0,-166), Vector3(80.5,21.4,-177),
	Vector3(81.0,16.6,-190), Vector3(77.5,13.4,-201),
	Vector3(69.5,12.6,-212), Vector3(58.2,16.6,-222),
	Vector3(47.0,22.8,-230),
]
var powder_active := false
var powder_used := false
var powder_entries := 0
var powder_auto_jumps := 0
var powder_flag_jumps := 0
var powder_s := 0.0
var powder_lateral := 0.0
var powder_carry := 0.0
var powder_launch_position := Vector3.INF
var powder_cue: Node
var powder_camera_blend := 0.0
var powder_camera_override := false
var powder_stock_camera := Transform3D.IDENTITY
var powder_camera_sweep := PhysicsShapeQueryParameters3D.new()

func build_room():
	super.build_room()
	# This is the open corner under a gondola step, not a solid cube.
	# Keep the metal nose that supports the real front-facing rope catch.
	preload("res://prototypes/OpenGripHardware.gd").build(get_node("RavineLift"),[
		[Vector3(-6,-.8,-4.5),Vector3(4.55,.8,4.5)],
		[Vector3(4.55,-.8,-4.5),Vector3(6,.8,2.38)],
		[Vector3(4.55,.12,2.38),Vector3(6,.8,4.5)]])

func _ready():
	super._ready()
	# Decorative passenger cars are solid to Shitter, never extra rope targets.
	player.collision_mask |= 1<<8
	var lens := SphereShape3D.new()
	lens.radius = 0.26
	powder_camera_sweep.shape = lens
	powder_camera_sweep.margin = 0.04
	powder_cue = preload("res://prototypes/SignatureCue.gd").install(self, &"ski")

func reset():
	powder_camera_blend = 0.0
	powder_camera_override = false
	powder_active = false
	powder_used = false
	powder_entries = 0
	powder_auto_jumps = 0
	powder_flag_jumps = 0
	powder_s = 0.0
	powder_lateral = 0.0
	powder_carry = 0.0
	powder_launch_position = Vector3.INF
	super.reset()

func powder_width(s: float) -> float:
	# Broad head apron for a descending skier. Narrower edge later.
	return lerpf(8.0, 5.0, smoothstep(8.0, 26.0, s))

func powder_surface(s: float, lateral: float) -> Vector3:
	s = clampf(s, 0.0, POWDER_LENGTH)
	var z := POWDER_START_Z - s
	var center: Vector3 = POWDER_PROFILE[-1]
	for i in range(POWDER_PROFILE.size()-1):
		var a: Vector3 = POWDER_PROFILE[i]
		var b: Vector3 = POWDER_PROFILE[i+1]
		if z < b.z: continue
		var left: Vector3 = POWDER_PROFILE[maxi(0,i-1)]
		var right: Vector3 = POWDER_PROFILE[mini(i+2, POWDER_PROFILE.size()-1)]
		var dz := b.z-a.z
		var t := (z-a.z)/dz
		var u := t*t
		var v := u*t
		center = (a*(2*v-3*u+1) + (b-left)*(dz/(b.z-left.z))*(v-2*u+t)
			+ b*(-2*v+3*u) + (right-a)*(dz/(right.z-a.z))*(v-u))
		break
	var frac := lateral / powder_width(s)
	# Weight the outside of the banking turn without pulling riders sideways.
	var bank := frac*frac*(1.1+1.8*smoothstep(10.0,37.0,s)*(1.0-smoothstep(42.0,60.0,s)))
	return center + Vector3(lateral,bank*(1.0 if lateral >= 0.0 else 0.55),0.0)

func powder_tangent(s: float) -> Vector3:
	return (powder_surface(s+0.18,0.0)-powder_surface(s-0.18,0.0)).normalized()

func _powder_gap(p: Vector3) -> float:
	var s := clampf(POWDER_START_Z-p.z,0.0,POWDER_LENGTH)
	var c := powder_surface(s,0.0)
	return p.y - powder_surface(s,p.x-c.x).y - POWDER_CLEARANCE

func powder_contact(origin: Vector3, motion: Vector3) -> Vector3:
	# Only the wide head apron is an entry: flying over/along the lip never
	# drags the player onto the run a second time. Descend and travel forward.
	var end := origin + motion
	if motion.y >= 0.0 or motion.z >= -0.001: return Vector3.INF
	if (maxf(origin.z,end.z) < POWDER_START_Z-POWDER_ENTRY_LENGTH
			or minf(origin.z,end.z) > POWDER_START_Z
			or minf(origin.y,end.y) > 29.0 or maxf(origin.y,end.y) < 15.0
			or maxf(origin.x,end.x) < 71.0 or minf(origin.x,end.x) > 92.0):
		return Vector3.INF
	var start_gap := _powder_gap(origin)
	var end_gap := _powder_gap(origin+motion)
	if start_gap < -0.001 or end_gap > 0.0 or end_gap >= start_gap: return Vector3.INF
	var lo := 0.0
	var hi := 1.0
	for step in 9:
		var u := (lo+hi)*0.5
		if _powder_gap(origin+motion*u)>0.0: lo=u
		else: hi=u
	var contact := origin+motion*hi
	var s := POWDER_START_Z-contact.z
	var offset := contact.x-powder_surface(s,0).x
	if s<0.0 or s>POWDER_ENTRY_LENGTH or absf(offset)>powder_width(s)-0.12: return Vector3.INF
	return contact

func prepare_course_move(dt: float):
	super.prepare_course_move(dt)
	if mode!="play" or roll_secured or waiting_for_first_shot or grinding or dt<=0.0:
		powder_active=false; return
	if not powder_active:
		# Swing straight over on a rope by default. Only a released rider who
		# actually touches the top is opting into this line, never a rider below.
		if powder_used or attached: return
		var start := player.position
		var hit := powder_contact(start,player.velocity*dt)
		if not hit.is_finite() or player.test_move(player.global_transform,hit-start): return
		powder_s = POWDER_START_Z-hit.z
		powder_lateral = hit.x-powder_surface(powder_s,0.0).x
		powder_carry = clampf(player.velocity.dot(powder_tangent(powder_s)),18.0,30.0)
		powder_active=true; powder_used=true; powder_entries+=1
		player.velocity=(hit-start)/dt
		gesture_pointer=-2
		clear_trick()
		aim_message = "POWDER RUN  •  TAP AT THE FLAGS TO JUMP"
		aim_message_time = 1.3
		return
	var tangent := powder_tangent(powder_s)
	powder_carry=clampf(powder_carry+(3.2-12.0*tangent.y)*dt,18.0,31.0)
	var next_s := minf(POWDER_LENGTH,powder_s - tangent.z*powder_carry*dt)
	var side := move_toward(powder_lateral,0.0,3.6*dt)
	var dest := powder_surface(next_s,side)+Vector3.UP*POWDER_CLEARANCE
	player.velocity=(dest-player.position).limit_length(31.0*dt)/dt

func finish_course_move(impact: KinematicCollision3D):
	super.finish_course_move(impact)
	if not powder_active: return
	if impact != null or mode!="play" or attached:
		powder_active=false; return
	powder_s=clampf(POWDER_START_Z-player.position.z,0.0,POWDER_LENGTH)
	powder_lateral = player.position.x - powder_surface(powder_s,0.0).x
	if powder_s >= POWDER_LENGTH - 0.02: powder_launch(false)

func pointer_down(point: Vector2, pointer: int):
	if mode == "play" and powder_active:
		if powder_s >= POWDER_JUMP_FLAGS: powder_launch(true)
		return
	super.pointer_down(point,pointer)

func powder_launch(at_flags: bool) -> void:
	if not powder_active: return
	var slope := powder_tangent(powder_s)
	var forward := Vector3(slope.x,0.0,slope.z).normalized()
	player.velocity = forward * (24.0 if at_flags else 26.0) + Vector3.UP * (18.0 if at_flags else 14.0)
	powder_launch_position = player.position
	powder_active=false
	if at_flags: powder_flag_jumps+=1
	else: powder_auto_jumps+=1
	aim_message = "FLAG JUMP!" if at_flags else "SKI JUMP!"
	aim_message_time = 0.75
	if is_instance_valid(powder_cue): powder_cue.fire()

# Keep the normal chase's steering, yaw and previous eye independent of this
# presentation-only adjustment. Its output is restored before each update.
func update_camera(weight: float):
	if powder_camera_override:
		camera.transform = powder_stock_camera
		powder_camera_override = false
	super.update_camera(weight)
	if mode != "play" or waiting_for_first_shot:
		powder_camera_blend = 0.0
		return
	var pos := player.position
	var s := POWDER_START_Z - pos.z
	var want := 1.0 if powder_active else 0.0
	if not powder_used and not attached and s >= 0.0 and s < POWDER_ENTRY_LENGTH and player.velocity.y < -4.0:
		# Begin rising just before touchdown, only over the real entry apron.
		var lateral := pos.x - powder_surface(s,0.0).x
		var gap := _powder_gap(pos)
		if gap >= 0.0 and absf(lateral) < powder_width(s):
			want = 0.85 * (1.0-smoothstep(0.5,5.0,gap)) * smoothstep(0.0,1.5,s)
	var rate := 18.0 if want > powder_camera_blend else 10.0
	powder_camera_blend = lerpf(powder_camera_blend,want,1.0-exp(-rate*get_physics_process_delta_time()))
	if powder_camera_blend < 0.006:
		powder_camera_blend = 0.0
		return
	var rider_s := clampf(s,0.0,POWDER_LENGTH)
	var tangent := powder_tangent(maxf(0.0,rider_s-3.0)).slide(Vector3.UP).normalized()
	var sight := pos + Vector3.UP*0.72
	var ahead := powder_surface(rider_s+11.0,0.0) - powder_surface(rider_s,0.0)
	var chase_eye := sight - tangent*7.2 + Vector3.UP*4.2
	var lift_eye := camera.position.lerp(chase_eye,powder_camera_blend)
	# The piste doesn't have physics collision (nor should the camera make it
	# a fake plunger target). Check the lens-to-rider sight line analytically.
	lift_eye.y += _powder_camera_clearance(lift_eye,sight)
	powder_camera_sweep.transform = Transform3D(Basis.IDENTITY,sight)
	powder_camera_sweep.motion = lift_eye-sight
	powder_camera_sweep.collision_mask = 1 | WATER_LAYER | START_STALL_LAYER
	powder_camera_sweep.exclude = [player.get_rid()]
	var fractions := get_world_3d().direct_space_state.cast_motion(powder_camera_sweep)
	if fractions[0] < 1.0:
		lift_eye = sight.lerp(lift_eye,maxf(0.0,fractions[0]-0.02))
	var look := (chase.focus as Vector3).lerp(sight+Vector3.UP*0.55+ahead*0.55,powder_camera_blend)
	powder_stock_camera = camera.transform
	powder_camera_override = true
	camera.position = lift_eye
	if camera.position.distance_squared_to(look) > 0.01: camera.look_at(look)

func _powder_camera_clearance(eye: Vector3, sight: Vector3) -> float:
	var lift := 0.0
	for i in 8:
		var u := float(i)/8.0
		var sample := eye.lerp(sight,u)
		var s := POWDER_START_Z-sample.z
		if s < 0.0 or s > POWDER_LENGTH: continue
		var lateral := sample.x-powder_surface(s,0.0).x
		if absf(lateral) > powder_width(s)+0.2: continue
		var surface_y := powder_surface(s,lateral).y
		lift = maxf(lift,(surface_y+0.38-sample.y)/(1.0-u))
	return lift

func prototype_spec() -> Dictionary:
	var spine := PackedVector3Array([Vector3(0.0, 0.38, 0.0)])
	for station: Array in CABINS:
		if station[0] != "RescueLift":
			spine.append((station[1] as Vector3) - Vector3.UP * 11.0)
	spine.append(LODGE)
	return {
		"key": "gondola", "title": "Alpine Gondolas",
		"hint": "Swing the ridge, or drop from Needle Turn onto the flagged ski jump.",
		"spawn": Vector3(0.0, 0.38, 0.0), "goal": LODGE,
		"floor_y": -42.0, "custom_ground": true,
		"route_points": spine, "route_camera": true, "route_intro": true,
		"floor_color": Color("#d9ebef"), "accent": Color("#de6847"),
		"gold": 27000, "silver": 33000, "reach_targets": CABINS,
	}

func crossed_free_swing_goal(from: Vector3, to: Vector3) -> bool:
	if roll_secured or to.y >= from.y:
		return false
	var nearest := Geometry3D.get_closest_point_to_segment(goal, from, to)
	return nearest.z <= goal.z + 6.5 and nearest.distance_squared_to(goal) <= 56.25
