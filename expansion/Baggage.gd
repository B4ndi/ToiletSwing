extends "res://prototypes/PrototypeCourse.gd"
## Outer public baggage claim winds around three islands; the optional yellow
## transfer belt shortcuts the head of the second island along its inside edge.
const Art := preload("res://expansion/BaggageArt.gd")
const START := Vector3(0,0.38,0)
const FINISH := Vector3(-37,1,-410)
const TARGETS := [
	["DeparturesSign",Vector3(0,19,-26),Vector3(13,1.6,7)],
	["Scanner01",Vector3(10,20,-54),Vector3(13,1.6,7)],
	["ClaimOne",Vector3(26,20,-78),Vector3(12,1.6,7)],
	["Weighbridge",Vector3(46,21,-100),Vector3(13,1.6,7)],
	["TransferGantry",Vector3(66,21,-120),Vector3(13,1.6,7)],
	["CartReturn",Vector3(83,21,-141),Vector3(13,1.6,7)],
	["SortControl",Vector3(87,21,-165),Vector3(13,1.6,7)],
	["OuterRollers",Vector3(77,20,-183),Vector3(13,1.6,7)],
	["XRayBridge",Vector3(57,20,-203),Vector3(14,1.6,7)],
	["BeltMerge",Vector3(33,19,-222),Vector3(13,1.6,7)],
	["GateFive",Vector3(17,18,-235),Vector3(13,1.6,7)],
	["TiltTray",Vector3(-3,20,-266),Vector3(13,1.6,7)],
	["LostBags",Vector3(0,22,-285),Vector3(13,1.6,7)],
	["GlobeHanger",Vector3(16,23,-329),Vector3(13,1.6,7)],
	["CarouselThree",Vector3(17,20,-348),Vector3(13,1.6,7)],
	["CustomsArch",Vector3(1,19,-370),Vector3(13,1.6,7)],
	["OversizeDesk",Vector3(-19,20,-393),Vector3(13,1.6,7)],
]
# Roller nose and ramp follow a gently curving, rising express belt.
const BELT_START := Vector3(92,-4.0,-161)
const BELT_END := Vector3(55,2,-202)
const BELT_C1 := Vector3(96,-4.0,-183)
const BELT_C2 := Vector3(72,-2,-193)
const BELT_HALF := 7.3
const BELT_DURATION := 1.75
var belt_active := false
var belt_used := false
var belt_done := false
var belt_phase := 0.0
var belt_next := 0.0
var belt_u_start := 0.0
var belt_lateral := 0.0
var belt_first := false
var belt_cue: Node
var belt_tick := 0.0
var belt_markers: Array[Node3D] = []

func prototype_spec() -> Dictionary:
	var spine: Array[Vector3] = [START]
	for mark: Array in TARGETS:
		spine.append(Vector3(mark[1].x,0,mark[1].z))
	spine.append(FINISH)
	return {"key":"baggage","title":"Baggage After Dark","hint":"Follow arrivals around the carousels, or let go over the striped yellow express sorter.","spawn":START,"goal":FINISH,"custom_ground":true,"floor_y":-17.0,"accent":Color("#8bd4dd"),"sky":Color("#74939f"),"reach_targets":TARGETS,"route_camera":true,"route_intro":true,"route_points":spine,"gold":22000,"silver":28500}

func build_room():
	super.build_room()
	belt_cue = preload("res://prototypes/SignatureCue.gd").install(self,&"sorter")
	Art.decorate(self)

func belt_axis(u: float) -> Vector3:
	return BELT_START.bezier_interpolate(BELT_C1,BELT_C2,BELT_END,clampf(u,0,1))

func belt_direction(u: float) -> Vector3:
	return (belt_axis(u+0.002)-belt_axis(u-0.002)).normalized()

func belt_right(u: float) -> Vector3:
	return belt_direction(u).cross(Vector3.UP).normalized()

func belt_crossing(a: Vector3, b: Vector3) -> Dictionary:
	# Only a descending landing on the upstream transfer mat counts. The rider
	# can cross over, pass its front face, or miss either edge without snapping.
	for i in 7:
		var ua := i * 0.045
		var ub := ua + 0.045
		var p := belt_axis(ua)
		var q := belt_axis(ub)
		var axis := (q-p).normalized()
		var flat_axis := Vector3(axis.x,0,axis.z).normalized()
		var normal := belt_right((ua+ub)*0.5).cross(axis).normalized()
		var h0 := (a-p).dot(normal)
		var h1 := (b-p).dot(normal)
		if h0 < -0.02 or h1 > 0.0 or h0-h1 < 0.00001: continue
		var u := clampf(h0/(h0-h1),0,1)
		var point := a.lerp(b,u)
		var along := (point-p).dot(flat_axis)
		var span := (q-p).dot(flat_axis)
		if along < -0.03 or along > span+0.03: continue
		var phase := lerpf(ua,ub,clampf(along/span,0,1))
		var across := (point-belt_axis(phase)).dot(belt_right(phase))
		if absf(across) <= BELT_HALF-0.32:
			return {"time":u,"phase":phase,"side":across}
	return {}

func prepare_course_move(dt: float):
	super.prepare_course_move(dt)
	if dt <= 0.0 or mode != "play" or waiting_for_first_shot or roll_secured:
		belt_active = false
		return
	if not belt_active:
		if attached or grinding or belt_used or player.velocity.dot(belt_direction(0)) < 5.0: return
		var a := player.position
		var b := a + player.velocity*dt
		var hit := belt_crossing(a,b)
		if hit.is_empty(): return
		var approach := (b-a)*float(hit.time)
		if player.test_move(player.global_transform,approach): return
		belt_used = true
		belt_active = true
		belt_first = true
		belt_phase = hit.phase
		belt_u_start = belt_phase
		belt_lateral = hit.side
		player.velocity = approach/dt
		clear_trick()
		belt_cue.fire()
		return
	belt_next = minf(1.0,belt_phase+dt/BELT_DURATION)
	var across := belt_lateral*(1.0-smoothstep(belt_u_start,0.9,belt_next))
	var next := belt_axis(belt_next) + belt_right(belt_next)*across
	player.velocity = (next-player.position)/dt

func finish_course_move(impact: KinematicCollision3D):
	super.finish_course_move(impact)
	if not belt_active: return
	if impact != null or mode != "play":
		belt_active = false
		return
	if belt_first:
		belt_first = false
		return
	belt_phase = belt_next
	if belt_phase >= 1.0:
		belt_active = false
		belt_done = true
		player.velocity = belt_direction(1.0)*25+Vector3.UP*2.0
		chase.released()

func pointer_down(point: Vector2, id: int):
	if not belt_active: super.pointer_down(point,id)

func reset():
	super.reset()
	belt_active = false
	belt_done = false
	belt_used = false
	belt_first = false
	belt_phase = 0.0
	belt_tick = 0.0

func advance_swivels(dt: float):
	super.advance_swivels(dt)
	if mode == "play" and not waiting_for_first_shot:
		belt_tick = fmod(belt_tick+dt*0.18,1.0)
		for i in belt_markers.size():
			var u := fmod(float(i)/belt_markers.size()+belt_tick,1.0)
			var bar := belt_markers[i]
			bar.position = belt_axis(u)-Vector3.UP*0.32
			bar.basis = Basis.looking_at(belt_direction(u),Vector3.UP)

func _ready():
	super._ready()
	player.collision_mask |= 1<<8
