extends Node
## Optional authored ledges. Does not change colliders, the swing, or aim input.

const ABOVE := 0.36
const MIN_SPEED := 10.0
const ENTRY_RADIUS := 1.15
const ALIGNMENT := 0.9
const MAX_CORRECTION := 4.0
const EXIT_LIFT := 2.0
const ACTION_MARGIN := 20.0
const PREVIEW_TIME := 0.42
const PREVIEW_STEPS := 7
const GRAVITY := 14.5

var game: Node3D
var button: Button
var ledges: Array[Dictionary] = []
var active: Dictionary = {}
var speed := 0.0
var queued := false
var buffered: Dictionary = {}
var buffer_left := 0.0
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

func _ready():
	var canvas := CanvasLayer.new()
	canvas.layer = 9
	add_child(canvas)
	button = Button.new()
	button.name = "GrindAction"
	button.focus_mode = Control.FOCUS_NONE
	button.mouse_filter = Control.MOUSE_FILTER_STOP
	button.custom_minimum_size = Vector2(130, 58)
	button.add_theme_font_size_override("font_size", 22)
	for state in ["normal", "hover", "pressed"]:
		var panel := StyleBoxFlat.new()
		panel.bg_color = Color("#e6bd54") if state != "pressed" else Color("#b4893c")
		panel.border_color = Color("#332920")
		panel.set_border_width_all(3)
		panel.set_corner_radius_all(8)
		button.add_theme_stylebox_override(state, panel)
	for state in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		button.add_theme_color_override(state, Color("#241b14"))
	canvas.add_child(button)
	button.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	button.offset_left = -130.0 - ACTION_MARGIN
	button.offset_right = -ACTION_MARGIN
	button.offset_top = -108.0
	button.offset_bottom = -50.0
	button.hide()
	button.pressed.connect(_queue_action)
	button.gui_input.connect(_button_input)

func add_ledge(from: Vector3, to: Vector3, support_base := INF):
	# Straight horizontal lips only. A positive tangent is the authored direction.
	var length := from.distance_to(to)
	if length < 4.0 or not is_equal_approx(from.y, to.y):
		return
	var forward := (to - from).normalized()
	var side := forward.cross(Vector3.UP)
	ledges.append({"start": from, "direction": forward, "length": length})
	var rig := Node3D.new()
	rig.name = "GrindLedge"
	game.add_child(rig)
	rig.global_transform = Transform3D(Basis(side, Vector3.UP, -forward), (from + to) * 0.5)
	_block(rig, Vector3(0, -0.55, 0), Vector3(0.78, 1.06, length), Color("#4c514d"))
	_block(rig, Vector3(0, -0.1, 0), Vector3(0.96, 0.2, length + 0.15), Color("#d6ad4e"))
	_block(rig, Vector3(0, -0.26, 0), Vector3(0.84, 0.09, length + 0.05), Color("#9b6c37"))
	for i in range(1, ceili(length / 2.75)):
		var stamp := Node3D.new()
		rig.add_child(stamp)
		stamp.position = Vector3(0, 0.01, length / 2.0 - i * 2.75)
		for side_sign in [-1, 1]:
			var part := _block(stamp, Vector3(side_sign * 0.17, 0, 0), Vector3(0.084, 0.024, 0.49), Color("#59472c"))
			part.rotation.y = side_sign * 0.8
	if is_finite(support_base) and support_base < from.y - 1:
		var height := from.y - support_base
		for i in range(1, ceili(length / 6.0)):
			var along := i * 6.0
			_block(rig, Vector3(0, -height * 0.5, length * 0.5 - along), Vector3(0.53, height, 0.67), Color("#596562"))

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

func _button_input(event: InputEvent):
	if event is InputEventScreenTouch:
		button.accept_event()
		if event.pressed and not event.canceled:
			_queue_action()
	elif event is InputEventScreenDrag:
		button.accept_event()

func _queue_action():
	if button.visible and buffered.is_empty():
		queued = true

func _eligible(entry := false) -> bool:
	return game.mode == "play" and not game.attached and not game.grinding \
		and not game.waiting_for_first_shot and not game.dry_landing \
		and (not entry or (game.held == -2 and game.gesture_pointer == -2)) \
		and not game.player.is_on_floor() and game.get("lesson") in [null, ""]

func _candidate(anticipate := false) -> Dictionary:
	if not _eligible(true):
		return {}
	var p: Vector3 = game.player.global_position
	var velocity: Vector3 = game.player.velocity
	var nearest := ENTRY_RADIUS
	var best: Dictionary = {}
	var prediction_checks := PREVIEW_STEPS if anticipate else 0
	for ledge in ledges:
		if ledge == suspended_ledge:
			continue
		var start: Vector3 = ledge.start + Vector3.UP * ABOVE
		var tangent: Vector3 = ledge.direction
		var along := (p - start).dot(tangent)
		var incoming := velocity.dot(tangent)
		if along < -4.0 - 31.0 * PREVIEW_TIME or along >= ledge.length - 1.0 or incoming < MIN_SPEED:
			continue
		for step in range(prediction_checks + 1):
			var time := step * PREVIEW_TIME / PREVIEW_STEPS
			var approach := velocity + Vector3.DOWN * GRAVITY * time
			var predicted := p + velocity * time + Vector3.DOWN * (0.5 * GRAVITY * time * time)
			var projected := (predicted - start).dot(tangent)
			if projected < 0.0 or projected >= ledge.length - 1.0 or incoming < approach.length() * ALIGNMENT:
				continue
			var offset := start + tangent * projected - predicted
			var separation := offset.length()
			if separation > nearest or offset.y > 0.12:
				continue
			# Forecast only shows the prompt. The live sweep below, not the
			# forecast, is authoritative before changing any movement.
			if step == 0 and game.player.test_move(game.player.global_transform, offset):
				continue
			if anticipate:
				return ledge
			nearest = separation
			best = ledge
	return best

func _process(_dt: float):
	if ledges.is_empty():
		return
	if not _eligible():
		_clear()
	var available := not active.is_empty() or not buffered.is_empty() or not _candidate(true).is_empty()
	button.visible = available
	if available:
		if not active.is_empty():
			button.text = "Dismount"
		elif not buffered.is_empty():
			button.text = "Grind queued"
		else:
			button.text = "Grind"

func _clear():
	active = {}
	queued = false
	buffered = {}
	buffer_left = 0.0
	suspended_ledge = {}
	last_position = Vector3.INF
	if button != null:
		button.hide()

func _dismount(tangent: Vector3):
	game.player.velocity = tangent * minf(speed, sqrt(31.0 * 31.0 - EXIT_LIFT * EXIT_LIFT)) + Vector3.UP * EXIT_LIFT
	suspended_ledge = active
	active = {}
	button.hide()

## Called before normal move_and_collide; existing collision handling stays authoritative.
func before_move(dt: float):
	if ledges.is_empty():
		return
	if not _eligible():
		_clear()
		return
	var p: Vector3 = game.player.global_position
	if last_position.is_finite() and p.distance_to(last_position) > 3.0:
		_clear()
		return
	last_position = p
	if not suspended_ledge.is_empty():
		var old_start: Vector3 = suspended_ledge.start + Vector3.UP * ABOVE
		var old_dir: Vector3 = suspended_ledge.direction
		var old_along := clampf((p - old_start).dot(old_dir), 0.0, suspended_ledge.length)
		if p.distance_to(old_start + old_dir * old_along) > 2.0:
			suspended_ledge = {}
	var use := queued
	queued = false
	if active.is_empty():
		if use:
			buffered = _candidate(true)
			buffer_left = PREVIEW_TIME + 0.06
		if not _eligible(true):
			buffered = {}
		if buffered.is_empty():
			return
		buffer_left -= dt
		if buffer_left < 0.0:
			buffered = {}
			return
		var available := _candidate()
		if available.is_empty() or available != buffered:
			return
		active = available
		buffered = {}
		speed = game.player.velocity.dot(active.direction)
		use = false
	var start: Vector3 = active.start + Vector3.UP * ABOVE
	var tangent: Vector3 = active.direction
	var along := (p - start).dot(tangent)
	var offset := start + tangent * along - p
	if use or along + speed * dt >= active.length or along < -0.15 or offset.length() > 1.8:
		_dismount(tangent)
		return
	var correction := (offset * 9.0).limit_length(MAX_CORRECTION)
	# Keep the existing 31 m/s total speed limit even with correction.
	correction = correction.limit_length(sqrt(maxf(0.0, 31.0 * 31.0 - speed * speed)))
	game.player.velocity = tangent * speed + correction
