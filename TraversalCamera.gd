extends RefCounted

const GRAVITY := 14.5
const RADIUS := 0.26
var state := "Grounded"
var yaw := 0.0
var view_yaw := 0.0
var camera_velocity := Vector2.ZERO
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
	view_yaw = 0.0
	camera_velocity = Vector2.ZERO
	dive_time = 0.0
	release_time = 0.0
	obstruction_events = 0
	blocked = false

func released():
	release_time = 0.42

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
			rope_length = game.reeled_length(rope_length, step)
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
	release_time = maxf(0.0, release_time - dt)
	predict(game, dt)
	var flat := Vector2(pace.x, pace.z)
	var speed := pace.length() if active else 0.0
	var heading := yaw
	if active and flat.length() > 3.0:
		heading = atan2(-pace.x, -pace.z)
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
	yaw += clampf(corner * (1.0 - exp(-7.0 * dt)), -dt * 2.6, dt * 2.6)
	# Keep steering in the travel frame. Only the view favors the roll.
	camera_velocity = flat if snap else camera_velocity.lerp(flat, 1.0 - exp(-4.5 * dt))
	if active:
		var view_direction := camera_velocity.limit_length(6.0) / 6.0
		var course_target: Vector3 = game.camera_target() if game.has_method("camera_target") else game.goal
		var to_goal := Vector2(course_target.x - origin.x, course_target.z - origin.z)
		if not game.roll_secured:
			view_direction += to_goal.limit_length(1.0) * 1.5
		var view_turn := angle_difference(view_yaw, atan2(-view_direction.x, -view_direction.y))
		view_yaw += clampf(view_turn * (1.0 - exp(-7.0 * dt)), -dt * 2.6, dt * 2.6)
	var forward := Vector3.FORWARD.rotated(Vector3.UP, view_yaw)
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
	var desired_eye := sweep_start - forward * arm + Vector3.UP * (eye_height - 0.72)
	var filtered_eye := desired_eye if snap else cam.position.lerp(desired_eye, 1.0 - exp(-12.0 * dt))
	var offset := filtered_eye - sweep_start
	sweep_end = sweep_start + offset
	sweep.transform = Transform3D(Basis.IDENTITY, sweep_start)
	sweep.motion = offset
	sweep.exclude = [game.player.get_rid()]
	var solid_camera: bool = game.has_method("level_key") and game.level_key() in ["level1","aquarium","hotel","sewer"]
	sweep.collision_mask = (game.player.collision_mask & ~game.START_STALL_LAYER) if solid_camera else (1 | game.WATER_LAYER)
	if origin.distance_to(game.spawn_point) > 4: sweep.collision_mask |= game.START_STALL_LAYER
	var travel := game.get_world_3d().direct_space_state.cast_motion(sweep) as PackedFloat32Array
	var safe := maxf(0.05, offset.length() * travel[0] - 0.08)
	var obstructed := travel[0] < 0.99
	# If there is no room behind the rider, try a lower shoulder before
	# collapsing the lens into the toilet. Never change the travel frame.
	if solid_camera and active and obstructed and safe < 2.45:
		var right := forward.cross(Vector3.UP)
		var minimum := safe + 1.15
		for lateral: float in [-1.2, 1.2]:
			var alternate := offset + right * lateral - Vector3.UP * 1.25
			sweep.motion = alternate
			var alternative := game.get_world_3d().direct_space_state.cast_motion(sweep) as PackedFloat32Array
			var clearance := alternate.length() * alternative[0] - 0.08
			if clearance > minimum:
				minimum = clearance
				offset = alternate
				safe = clearance
		sweep_end = sweep_start + offset
	if obstructed and not blocked: obstruction_events += 1
	blocked = obstructed
	distance = safe if snap or safe < distance else lerpf(distance, safe, 1.0 - exp(-4.0 * dt))
	cam.position = sweep_start + offset.normalized() * distance
	# A sphere cast ignores shapes it starts inside (a frequent corner case
	# when the shoulder sweeps up from a rope alongside a partition). Check
	# the resulting sightline too and pull onto the rider side of that wall.
	var obstruction: Dictionary = game.surface_hit(sweep_start, cam.position, sweep.collision_mask) if solid_camera else {}
	if not obstruction.is_empty():
		var wall_distance := sweep_start.distance_to(obstruction.position)
		var stop := maxf(0.025, wall_distance - RADIUS - 0.06)
		if stop < distance:
			distance = stop
			cam.position = sweep_start + offset.normalized() * distance
	# A broad receiver can hide the passenger even when the shoulder point
	# itself is not occluded. Dip the camera, not the player, on these routes.
	var torso := origin + Vector3.UP * 0.16
	if solid_camera and active and distance > 3.0 and not game.surface_hit(cam.position, torso, sweep.collision_mask).is_empty():
		var side := forward.cross(Vector3.UP)
		for tweak: Vector3 in [Vector3.DOWN * 1.1, Vector3.DOWN * 2.0 + side*0.45, Vector3.DOWN * 2.0 - side*0.45]:
			var eye := cam.position + tweak
			if not game.surface_hit(eye, torso, sweep.collision_mask).is_empty(): continue
			sweep.motion = eye - sweep_start
			var route := game.get_world_3d().direct_space_state.cast_motion(sweep) as PackedFloat32Array
			if route[0] < 0.96: continue
			cam.position = eye
			break
	sight_obstructed = not game.surface_hit(cam.position, sweep_start, sweep.collision_mask if solid_camera else 1).is_empty()
	clear_foreground(game, dt)
	var look := origin + Vector3.UP * 2.6 + forward * 4.8
	if active:
		look += (predicted - origin).limit_length(12) * 0.16 + pace.limit_length(28) * 0.12
		if game.attached: look += (game.anchor - origin).limit_length(12) * 0.06
		if state == "Spectacle": look += (target - origin).limit_length(16) * 0.16
	focus = look if snap else focus.lerp(look, 1 - exp(-9 * dt))
	if cam.position.distance_squared_to(focus) > 0.01: cam.look_at(focus)
	if state == "Cornering": cam.rotate_object_local(Vector3.BACK, clampf(-corner * 0.018, -0.035, 0.035))
	cam.fov = fov if snap else lerpf(cam.fov, fov, 1 - exp(-3.8 * dt))
