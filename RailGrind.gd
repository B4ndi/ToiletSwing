extends Node
## Crane Yard top-contact rail. The standard player sweep still owns collisions.

const ABOVE := 0.36
const MIN_CARRY := 13.0
const BACKWARD_LIMIT := -5.0
const EXIT_LIFT := 4.0
const MAX_SPEED := 31.0
const MOUNT_SETTLE := 0.16
const MAX_ALIGN_SPEED := 10.0

var game: Node3D
var ledges: Array[Dictionary] = []
var active: Dictionary = {}
var speed := 0.0
var suspended_ledge: Dictionary = {}
var last_position := Vector3.INF

static func install(level: Node3D) -> Node:
	var existing := level.get_node_or_null("RailGrind")
	if existing != null:
		return existing
	var controller := new()
	controller.name = "RailGrind"
	controller.game = level
	level.add_child(controller)
	return controller

func add_ledge(from: Vector3, to: Vector3, support_base := INF, width := 2.80):
	# A shallow rising lip widens the usable descent window.
	var length := from.distance_to(to)
	if length < 4.0:
		return
	var forward := (to - from).normalized()
	var side := forward.cross(Vector3.UP).normalized()
	var up := side.cross(forward)
	ledges.append({"start": from, "direction": forward, "length": length, "half_width": width * 0.5, "normal": up, "side": side})
	var rig := Node3D.new()
	rig.name = "GrindLedge"
	game.add_child(rig)
	rig.global_transform = Transform3D(Basis(side, up, -forward), (from + to) * 0.5)
	_block(rig, Vector3(0, -0.55, 0), Vector3(width - 0.18, 1.06, length), Color("#4c514d"))
	_block(rig, Vector3(0, -0.1, 0), Vector3(width, 0.2, length), Color("#d6ad4e"))
	_block(rig, Vector3(0, -0.26, 0), Vector3(width - 0.12, 0.09, length), Color("#9b6c37"))
	for i in range(1, ceili(length / 2.75)):
		var stamp := Node3D.new()
		rig.add_child(stamp)
		stamp.position = Vector3(0, 0.01, length / 2.0 - i * 2.75)
		for side_sign in [-1, 1]:
			var part := _block(stamp, Vector3(side_sign * 0.17, 0, 0), Vector3(0.084, 0.024, 0.49), Color("#59472c"))
			part.rotation.y = side_sign * 0.8
	if is_finite(support_base) and support_base < from.y - 1:
		for i in range(1, ceili(length / 6.0)):
			var along := i * 6.0
			var foot_at := from + forward * along
			var height := foot_at.y - support_base
			_block(game, game.to_local(foot_at - Vector3.UP * height * 0.5),
				Vector3(0.53, height, 0.67), Color("#596562"))

func _block(parent: Node3D, center: Vector3, size: Vector3, tint: Color) -> MeshInstance3D:
	var model := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = size
	model.mesh = box
	var material := StandardMaterial3D.new()
	material.albedo_color = tint
	material.roughness = 1.0
	material.metallic_specular = 0.0
	model.material_override = material
	model.set_meta("solid_fixture", true)
	parent.add_child(model)
	model.position = center
	return model

func clear():
	active = {}
	suspended_ledge = {}
	last_position = Vector3.INF

func _eligible() -> bool:
	return game.mode == "play" and not game.grinding \
		and not game.waiting_for_first_shot and not game.dry_landing \
		and not game.player.is_on_floor() and game.get("lesson") in [null, ""] \
		and (not game.attached or (game.shot_time >= game.flight and game.tension <= 0.25))

# Only a downward sweep through the visible gold top can mount. Testing the
# actual frame segment catches high-speed crossings, but never air below it.
func _candidate(dt: float) -> Dictionary:
	if not _eligible() or game.player.velocity.y >= 0.0:
		return {}
	var p: Vector3 = game.player.global_position
	var velocity: Vector3 = game.player.velocity
	var best_time := INF
	var best: Dictionary = {}
	for ledge in ledges:
		if ledge == suspended_ledge:
			continue
		var start: Vector3 = ledge.start + Vector3.UP * ABOVE
		var tangent: Vector3 = ledge.direction
		# A rider who already caught a boom past the exit is choosing the
		# ordinary swing-through. A slack tether behind us may drop onto the rail.
		if game.attached and (game.anchor - start).dot(tangent) >= ledge.length:
			continue
		var incoming := velocity.dot(tangent)
		var horizontal_forward := Vector3(tangent.x, 0.0, tangent.z).normalized()
		if velocity.dot(horizontal_forward) < BACKWARD_LIMIT:
			continue
		var normal: Vector3 = ledge.normal
		var approach := velocity.dot(normal)
		if approach >= -0.01:
			continue
		var t := (start - p).dot(normal) / approach
		if t < -0.00001 or t > dt or t >= best_time:
			continue
		var contact := p + velocity * maxf(0.0, t)
		var along := (contact - start).dot(tangent)
		var lateral := (contact - start).dot(ledge.side)
		if along < 0.0 or along > ledge.length or absf(lateral) > ledge.half_width:
			continue
		var settle := start + tangent * minf(ledge.length, along + maxf(incoming, MIN_CARRY) * MOUNT_SETTLE)
		if game.player.test_move(game.player.global_transform, contact - p) \
			or game.player.test_move(Transform3D(game.player.global_basis, contact), settle - contact):
			continue
		best = {"ledge": ledge, "contact": contact, "time": maxf(0.0, t)}
		best_time = t
	return best

## Called before the normal move_and_collide.
func before_move(dt: float):
	if not _eligible():
		clear()
		return
	var p: Vector3 = game.player.global_position
	if last_position.is_finite() and p.distance_to(last_position) > 3.0:
		clear()
	last_position = p
	if active.is_empty():
		var mount := _candidate(dt)
		if mount.is_empty():
			return
		if game.attached:
			game.release() # A slack plunger cannot pull the rider off a contacted rail.
		game.gesture_pointer = -2
		active = mount.ledge
		speed = maxf(game.player.velocity.dot(active.direction), MIN_CARRY)
		var contact: Vector3 = mount.contact
		var time_left := dt - float(mount.time)
		if mount.time > 0.00001:
			# This tiny, already sweep-tested move preserves time of contact.
			game.player.move_and_collide(contact - p)
			p = game.player.global_position
		_ride_step(p, time_left, dt)
		return
	_ride_step(p, dt, dt)

func _ride_step(p: Vector3, travel_time: float, step_dt: float):
	var start: Vector3 = active.start + Vector3.UP * ABOVE
	var tangent: Vector3 = active.direction
	var along := (p - start).dot(tangent)
	var offset := start + tangent * along - p
	var correction := offset.limit_length(MAX_ALIGN_SPEED * travel_time) / step_dt
	var available_speed := sqrt(maxf(0.0, MAX_SPEED * MAX_SPEED - correction.length_squared()))
	var next_along := minf(active.length, along + minf(speed, available_speed) * travel_time)
	# Move exactly to the end before giving the upward kick in finish_move.
	game.player.velocity = tangent * ((next_along - along) / step_dt) + correction

func finish_move(impact: KinematicCollision3D):
	if active.is_empty():
		return
	if impact != null:
		suspended_ledge = active
		active = {}
		return
	var start: Vector3 = active.start + Vector3.UP * ABOVE
	var tangent: Vector3 = active.direction
	if (game.player.global_position - start).dot(tangent) < active.length - 0.001:
		return
	var forward := Vector3(tangent.x, 0.0, tangent.z).normalized()
	game.player.velocity = forward * minf(speed, sqrt(MAX_SPEED * MAX_SPEED - EXIT_LIFT * EXIT_LIFT)) + Vector3.UP * EXIT_LIFT
	suspended_ledge = active
	active = {}
