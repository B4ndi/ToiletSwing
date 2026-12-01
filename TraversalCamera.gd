extends RefCounted

const GRAVITY := 14.5
const RADIUS := 0.26
var state := "Grounded"
var yaw := 0.0
var pitch := 0.0
var manual_time := 0.0
var dive_time := 0.0
var focus := Vector3.ZERO
var predicted := Vector3.ZERO
var arc := PackedVector3Array()
var blocked := false
var obstruction_events := 0
var sight_obstructed := false
var faded: MeshInstance3D
var original_finish: Material
var faint_finish: StandardMaterial3D
var sweep_start := Vector3.ZERO
var sweep_end := Vector3.ZERO
var distance := 5.2
var release_time := 0.0
var release_heading := 0.0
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

func reset():
	restore_foreground()
	yaw = 0.0
	pitch = 0.0
	manual_time = 0.0
	dive_time = 0.0
	release_time = 0.0
	obstruction_events = 0
	blocked = false

func tilt(motion: float):
	pitch = clampf(pitch + motion*0.008, -0.48, 0.95)
	manual_time = 1.4

func turn(motion: float):
	yaw = wrapf(yaw - motion * 0.010, -PI, PI)
	manual_time = 1.4

func released():
	release_time = 0.42
	release_heading = yaw

func predict(game, dt: float):
	var pos: Vector3 = game.player.position
	var velocity: Vector3 = game.player.velocity
	var speed := velocity.length()
	var step := lerpf(0.42, 0.85, clampf(speed / 24.0, 0, 1)) / 6.0
	var rope_length: float = game.length_now
	arc.resize(7)
	arc[0] = pos
	for i in range(1, 7):
		var acceleration: Vector3 = Vector3.DOWN * GRAVITY + Vector3.RIGHT.rotated(Vector3.UP, yaw) * game.steer * 13.0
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
	dive_time = dive_time + dt if game.player.velocity.y < -5 else 0.0

func follow(game, weight: float):
	var cam: Camera3D = game.camera
	var origin: Vector3 = game.player.position
	var pace: Vector3 = game.player.velocity
	var dt: float = game.get_physics_process_delta_time()
	var snap := weight >= 0.999
	var active: bool = game.mode == "play" and not game.waiting_for_first_shot
	manual_time = maxf(0.0, manual_time - dt)
	release_time = maxf(0.0, release_time - dt)
	predict(game, dt)
	var flat := Vector2(pace.x, pace.z)
	var speed := pace.length() if active else 0.0
	var heading := yaw
	if active and manual_time == 0 and flat.length() > 3.0:
		heading = atan2(-pace.x, -pace.z) - game.steer * 0.17
		if release_time > 0:
			heading = lerp_angle(heading, release_heading, release_time / 0.42)
	var corner := angle_difference(yaw, heading)
	var target: Vector3 = game.spectacle_target()
	state = "Grounded"
	if active:
		if game.in_tight_space(): state = "Interior"
		elif release_time > 0.0: state = "Release"
		elif dive_time > 0.18: state = "Dive"
		elif absf(corner) > 0.48 and speed > 6: state = "Cornering"
		elif target.is_finite() and game.trick_window <= 0 and (not game.attached or game.shot_time < 0.24): state = "Spectacle"
		elif game.attached or speed > 4: state = "Swing"
	yaw += clampf(corner, -dt * 2.6, dt * 2.6)
	var forward := Vector3.FORWARD.rotated(Vector3.UP, yaw)
	game.rider_heading.rotation.y = yaw
	var ratio := smoothstep(2.0, 24.0, speed)
	var arm := lerpf(5.2, 9.4, ratio)
	var fov := lerpf(70, 92, ratio)
	if state == "Spectacle": arm += 0.8
	if state == "Interior":
		arm = lerpf(3.8, 5.3, ratio)
		fov = lerpf(70, 80, ratio)
	var eye_height := lerpf(1.5, 2.6, ratio) + (0.85 if state == "Dive" else 0.0)
	sweep_start = origin + Vector3.UP * 0.72
	var offset := -forward * arm + Vector3.UP * (eye_height - 0.72)
	sweep_end = sweep_start + offset
	sweep.transform = Transform3D(Basis.IDENTITY, sweep_start)
	sweep.motion = offset
	sweep.exclude = [game.player.get_rid()]
	sweep.collision_mask = 1 | game.WATER_LAYER
	if origin.distance_to(game.spawn_point) > 4: sweep.collision_mask |= game.START_STALL_LAYER
	var travel := game.get_world_3d().direct_space_state.cast_motion(sweep) as PackedFloat32Array
	var safe := maxf(0.05, offset.length() * travel[0] - 0.08)
	var obstructed := travel[0] < 0.99
	if obstructed and not blocked: obstruction_events += 1
	blocked = obstructed
	distance = safe if snap or safe < distance else lerpf(distance, safe, 1.0 - exp(-4.0 * dt))
	cam.position = sweep_start + offset.normalized() * distance
	sight_obstructed = not game.surface_hit(cam.position, sweep_start, 1).is_empty()
	clear_foreground(game, dt)
	var look := origin + Vector3.UP * 2.6 + forward * 4.8
	if active:
		look += (predicted - origin).limit_length(12) * 0.34 + pace * 0.065
		if game.attached: look += (game.anchor - origin).limit_length(12) * 0.12
		if state == "Spectacle": look += (target - origin).limit_length(16) * 0.16
		if state == "Dive": look.y -= 1.5
	if manual_time == 0: pitch = move_toward(pitch, 0, dt*0.75)
	look.y += tan(pitch)*8.0
	focus = look if snap else focus.lerp(look, 1 - exp(-13 * dt))
	if cam.position.distance_squared_to(focus) > 0.01: cam.look_at(focus)
	if state == "Cornering": cam.rotate_object_local(Vector3.BACK, clampf(-corner * 0.045, -0.07, 0.07))
	cam.fov = fov if snap else lerpf(cam.fov, fov, 1 - exp(-3.8 * dt))
