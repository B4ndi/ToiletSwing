extends "res://prototypes/PrototypeCourse.gd"
## Dry visitor tunnel -> open ray exhibit -> high jelly gallery. Everything
## still uses the stock plunger. Only free flight through the brass aerator
## receives lift; an attached rider taking the ordinary gallery bypasses it.
const TARGETS := [
	["LobbyRib", Vector3(0,18,-26), Vector3(12,1.8,7)],
	["CoralPipe", Vector3(-7,21,-54), Vector3(12,1.8,8)],
	["ReefArch", Vector3(-23,23,-79), Vector3(12,1.8,8)],
	["MantaGantry", Vector3(-47,24,-98), Vector3(13,1.8,8)],
	["RayCradle", Vector3(-71,25,-118), Vector3(13,1.8,8)],
	["RayBeacon", Vector3(-88,25,-144), Vector3(13,1.8,8)],
	["PelagicBeam", Vector3(-88,23,-173), Vector3(13,1.8,8)],
	["FeedingBridge", Vector3(-80,27,-200), Vector3(14,1.8,9)],
	["MedusaRig", Vector3(-60,31,-224), Vector3(13,1.8,8)],
	["LanternRig", Vector3(-35,34,-244), Vector3(13,1.8,8)],
	# Open moon-jelly tank: no middle ceiling grip; carry the visible coast.
	["NurseryTurn", Vector3(4,31,-283), Vector3(13,1.8,8)],
	["KeeperBridge", Vector3(8,28,-319), Vector3(12,1.8,8)],
	["TidepoolRig", Vector3(-4,24,-348), Vector3(12,1.8,8)],
	["DeliveryArm", Vector3(-24,21,-373), Vector3(13,1.8,9)],
]
const GOAL_AT := Vector3(-38,0.5,-391)
const HIGH_FEEDER := ["UpperFeeder", Vector3(-105,33,-181), Vector3(12,1.6,7)]
const BUBBLE_AT := Vector3(-91,0,-155)
const BUBBLE_RADIUS := 12.5
const LIFT_HEIGHT := 24.0
var bubbles_used := false
var bubbles_touched := 0
var lift_time := 0.0
var bubble_peak_gain := 0.0
var first_lift_y := 0.0
var free_over_plume := 0.0
var emitter_time := 0.0
var bubble_visuals: MultiMeshInstance3D

func prototype_spec() -> Dictionary:
	var route: Array[Vector3] = []
	for target in TARGETS: route.append(target[1] - Vector3.UP * 11.0)
	return {"key":"aquarium","title":"Midnight Aquarium","hint":"Release into the bubbles in Ray Bay to reach the gold feeding gantry. The blue gallery stays open below.",
		"reach_targets":TARGETS + [HIGH_FEEDER],"spawn":Vector3(0,0.38,0),"goal":GOAL_AT,
		"floor_y":-25.0,"custom_ground":true,"route_camera":true,"route_intro":true,"route_points":route,
		"sky":Color("#569baf"),"accent":Color("#7cddd3"),"floor_color":Color("#2c6773"),"gold":23500,"silver":32000}

func reset():
	bubbles_used = false
	bubbles_touched = 0
	free_over_plume = 0.0
	lift_time = 0.0
	bubble_peak_gain = 0.0
	first_lift_y = 0.0
	super.reset()

func above_diffuser(p: Vector3) -> bool:
	return p.y >= -15.0 and p.y < LIFT_HEIGHT and Vector2(p.x-BUBBLE_AT.x, p.z-BUBBLE_AT.z).length_squared() < BUBBLE_RADIUS * BUBBLE_RADIUS

func prepare_course_velocity(dt: float):
	super.prepare_course_velocity(dt)
	if mode != "play" or waiting_for_first_shot or attached or roll_secured or grinding:
		free_over_plume = 0.0
		return
	# Only the water in the visible plume acts on a rider. No hidden aiming
	# assist, forced reattachment or path lock. Leave horizontally at will.
	if not above_diffuser(player.position) or player.velocity.z >= -2.0:
		free_over_plume = 0.0
		return
	free_over_plume += dt
	if free_over_plume < 0.10: return
	if not bubbles_used:
		bubbles_used = true
		bubbles_touched += 1
		first_lift_y = player.position.y
		aim_message = "BUBBLE LIFT  •  CATCH THE GOLD FEEDER"
		aim_message_time = 1.25
	lift_time += dt
	player.velocity.y = move_toward(player.velocity.y, 19.5, 54.0 * dt)
	bubble_peak_gain = maxf(bubble_peak_gain,player.position.y-first_lift_y)

func advance_swivels(dt: float):
	super.advance_swivels(dt)
	if not is_instance_valid(bubble_visuals) or mode not in ["play","ready","pullback"]: return
	emitter_time = fmod(emitter_time + dt, 96.0)
	var multi := bubble_visuals.multimesh
	for i in multi.instance_count:
		var phase := fposmod(float(i)*0.618034 + emitter_time*0.17, 1.0)
		var angle := i * 2.39996 + sin(phase*PI*1.6 + i)*0.23
		var radius := BUBBLE_RADIUS * (0.42 + 0.55 * fposmod(i*0.41421, 1.0))
		var point := BUBBLE_AT + Vector3(cos(angle)*radius, lerpf(-16.0,LIFT_HEIGHT,phase),sin(angle)*radius)
		var size := (0.28 + 0.38 * fposmod(i*0.302,1.0))*smoothstep(0.0,0.08,phase)*(1.0-smoothstep(0.91,1.0,phase))+0.015
		multi.set_instance_transform(i,Transform3D(Basis.IDENTITY.scaled(Vector3.ONE*size),point))

func crossed_free_swing_goal(a: Vector3,b: Vector3) -> bool:
	if roll_secured or a.is_equal_approx(b): return false
	var near := Geometry3D.get_closest_point_to_segment(goal,a,b)
	return near.y >= goal.y - 3.87 and near.distance_squared_to(goal) <= 7.25*7.25
