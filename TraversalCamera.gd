extends RefCounted

const GRAVITY := 14.5
const RADIUS := 0.26
var state := "Release"
var yaw := 0.0
var focus := Vector3.ZERO
var predicted := Vector3.ZERO
var arc := PackedVector3Array()
var stall_clearance_height := 0.0
var blocked := false
var obstruction_events := 0
var sight_obstructed := false
var faded: MeshInstance3D
var original_finish: Material
var faint_finish: StandardMaterial3D
var sweep_start := Vector3.ZERO
var sweep_end := Vector3.ZERO
# Each box encloses a tight section or a major turn. The edge blends over 4 m.
# A positive offset opens up the bend. Negative values compress the camera in a shaft.
var guide_boxes: Array[AABB] = []
var guide_arm_offsets: Array[float] = []
var distance := 5.2
var ball := SphereShape3D.new()
var sweep := PhysicsShapeQueryParameters3D.new()

func _init():
	ball.radius = RADIUS
	sweep.shape = ball
	sweep.margin = 0.04

func restore_foreground():
	if is_instance_valid(faded): faded.material_override = original_finish
	faded = null
	original_finish = null
	faint_finish = null

func clear_foreground(game, dt: float):
	var hit: Dictionary = game.surface_hit(game.camera.position, sweep_start, game.PLUNGE_SURFACE_LAYER)
	var mesh: MeshInstance3D
	if not hit.is_empty():
		mesh = hit.collider.get_parent() as MeshInstance3D
		if mesh and (mesh.get_aabb().size * mesh.global_basis.get_scale()).length() > 4.5:
			mesh = null
	if mesh != faded:
		restore_foreground()
		if mesh and mesh.material_override is StandardMaterial3D:
			faded = mesh
			original_finish = mesh.material_override
			faint_finish = original_finish.duplicate()
			faint_finish.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			faded.material_override = faint_finish
	if faint_finish: faint_finish.albedo_color.a = move_toward(faint_finish.albedo_color.a,0.18,dt*9)

func add_guide(bounds: AABB, arm_offset: float):
	guide_boxes.append(bounds)
	guide_arm_offsets.append(arm_offset)

func guide_offset(pos: Vector3) -> float:
	var offset := 0.0
	for i in guide_boxes.size():
		var bounds := guide_boxes[i]
		var nearest := pos.clamp(bounds.position,bounds.end)
		var weight := 1.0 - smoothstep(0.0,4.0,pos.distance_to(nearest))
		offset += guide_arm_offsets[i]*weight
	return clampf(offset,-2.0,1.0)

func reset():
	restore_foreground()
	yaw = 0.0
	obstruction_events = 0
	blocked = false

func predict(game):
	var pos: Vector3 = game.player.position
	var velocity: Vector3 = game.player.velocity
	var speed := velocity.length()
	var step := lerpf(0.42, 0.85, clampf(speed / 24.0, 0, 1)) / 6.0
	var rope_length: float = game.length_now
	arc.resize(7)
	arc[0] = pos
	for i in range(1, 7):
		var acceleration: Vector3 = Vector3.DOWN * GRAVITY + game.bank_acceleration
		velocity += acceleration * step
		pos += velocity * step
		if game.attached:
			var target: Vector3 = game.anchor + game.anchor_velocity * step * i
			rope_length = move_toward(rope_length, maxf(1.4, game.pull_limit - game.reel * 3.8), game.reel_speed * step)
			var radial := pos - target
			if radial.length() > rope_length:
				radial = radial.normalized()
				pos = target + radial * rope_length
				velocity -= radial * maxf(0, (velocity - game.anchor_velocity).dot(radial))
		arc[i] = pos
	predicted = pos
	var threat = game.surface_hit(arc[0], pos, 1)
	if not threat.is_empty():
		predicted = threat.position

func follow(game, weight: float):
	var cam: Camera3D = game.camera
	var origin: Vector3 = game.player.position
	var pace: Vector3 = game.player.velocity
	var dt: float = game.get_physics_process_delta_time()
	var snap := weight >= 0.999
	var active: bool = game.mode == "play" and not game.waiting_for_first_shot
	predict(game)
	var target: Vector3 = game.lanes.guide(game)
	var direction := target - origin
	var speed := pace.length() if active else 0.0
	state = "Recovery" if game.lanes.recovering else ("Swing" if game.attached else "Release")
	var forward_hint := Vector2(direction.x,direction.z).normalized()
	var motion := Vector2(pace.x,pace.z).normalized()
	var cue: float = game.lanes.window(game)
	# At entry show the underside of the current beam. As the rope tightens,
	# progressively open the view into the following guide volume.
	if game.attached:
		var incoming: Vector3 = game.lanes.entry
		forward_hint = Vector2(incoming.x,incoming.z).slerp(forward_hint,0.45+0.55*cue)
	elif speed>4 and state != "Recovery":
		forward_hint = motion.slerp(forward_hint,0.84)
	var heading := atan2(-forward_hint.x,-forward_hint.y)
	var corner := angle_difference(yaw,heading)
	yaw = heading if snap else yaw + clampf(corner,-dt*3.6,dt*3.6)
	var forward := Vector3.FORWARD.rotated(Vector3.UP, yaw)
	game.rider_heading.rotation.y = yaw
	var ratio := smoothstep(2.0, 24.0, speed)
	var arm := lerpf(5.2, 9.4, ratio)
	var fov := lerpf(70, 92, ratio)

	if game.in_tight_space():
		arm = lerpf(3.8, 5.3, ratio)
		fov = lerpf(70, 80, ratio)
	var framing := guide_offset(origin)
	arm += framing
	fov += framing*1.5
	var eye_height := lerpf(1.5, 2.6, ratio) + (0.65 if state == "Recovery" else 0.0)
	var spawn_blend := 1.0-smoothstep(0.0,7.0,origin.distance_to(game.spawn_point))
	var clearance := stall_clearance_height*spawn_blend
	eye_height += clearance
	arm += clearance*0.85
	fov += clearance
	var pivot_height := 0.72+clearance*0.12
	sweep_start = origin + Vector3.UP*pivot_height
	var offset := -forward * arm + Vector3.UP*(eye_height-pivot_height)
	sweep_end = sweep_start + offset
	sweep.transform = Transform3D(Basis.IDENTITY, sweep_start)
	sweep.motion = offset
	sweep.exclude = [game.player.get_rid()]
	sweep.collision_mask = 1 | game.WATER_LAYER
	if stall_clearance_height > 0 or origin.distance_to(game.spawn_point) > 4:
		sweep.collision_mask |= game.START_STALL_LAYER
	var travel := game.get_world_3d().direct_space_state.cast_motion(sweep) as PackedFloat32Array
	var safe := maxf(0.05, offset.length() * travel[0] - 0.08)
	var obstructed := travel[0] < 0.99
	if obstructed and not blocked: obstruction_events += 1
	blocked = obstructed
	distance = safe if snap or safe < distance else lerpf(distance, safe, 1.0 - exp(-4.0 * dt))
	cam.position = sweep_start + offset.normalized() * distance
	sight_obstructed = not game.surface_hit(cam.position, sweep_start, 1).is_empty()
	clear_foreground(game, dt)
	var look := origin + forward*5.0 + Vector3.UP*2.3
	var near_target := direction.limit_length(15)
	look += near_target*0.33 + (predicted-origin).limit_length(8)*0.12
	if game.attached: look += (game.anchor-origin).limit_length(10)*0.10
	if state == "Recovery": look.y -= 0.8
	if stall_clearance_height > 0:
		look = look.lerp(origin+forward*1.4+Vector3.UP,0.28*spawn_blend)
	focus = look if snap else focus.lerp(look, 1 - exp(-13 * dt))
	if cam.position.distance_squared_to(focus) > 0.01: cam.look_at(focus)
	cam.fov = fov if snap else lerpf(cam.fov, fov, 1 - exp(-3.8 * dt))
