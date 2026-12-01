extends "res://Bathroom.gd"

const FLUME := Color("#16b9b7")
const RETURN := Color("#ffcd62")
const FRAME := Color("#287f89")
const ROCK := Color("#d3ac83")
const ANCHOR := Color("#ffca62")
const SPEED_LINE := Color("#ff9260")
const RECOVERY := Color("#72d7cf")
const RETURN_ROUTE := Color("#8bdbea")
var view_yaw := 0.0
var manual_view_time := 0.0

# Center, height, depth, and width of each overhead target on the main route.
const MAIN_SPANS := [
	Vector4(-9, 16, -12, 17), Vector4(-17, 17, -26, 17),
	Vector4(-23, 19, -39, 16), Vector4(-27, 19, -52, 19),
	Vector4(-22, 21, -65, 18), Vector4(-12, 22, -78, 20),
	Vector4(1, 22, -91, 20), Vector4(15, 22, -105, 21),
	Vector4(24, 21, -119, 20), Vector4(25, 19, -132, 20),
	Vector4(18, 18, -145, 19), Vector4(7, 17, -158, 18),
	Vector4(-5, 16, -172, 19), Vector4(-17, 18, -186, 18),
	Vector4(-25, 21, -199, 19), Vector4(-28, 21, -213, 19),
	Vector4(-23, 19, -225, 18), Vector4(-15, 17, -237, 20),
	Vector4(-8, 16, -249, 20),
]
const SHORTCUT_SPANS := [
	Vector3(-18, 22, -57), Vector3(-13, 24, -79),
	Vector3(-7, 25, -104), Vector3(-1, 23, -130), Vector3(5, 19, -150),
]
const CHECKPOINTS := [Vector3(27, 0.40, -108), Vector3(-35, 0.40, -195)]
var checkpoint := -1
var goal_glow: OmniLight3D

func _ready():
	spawn_point = Vector3(-8,11.93,1)
	spawn_velocity = Vector3(0,-2,-11)
	landing_mark = Vector3(-4, 2, -260)
	landing_radius = 8.0
	goal = Vector3(-4, 3.15, -271)
	course_label = "WATER PARK"
	reel_speed = 24.0
	sunlight_energy = 0.85
	next_course = "res://Bathroom.tscn"
	next_course_label = "Back to the bathhouse"
	launch_tutorial = false
	free_swing = true
	super._ready()

func configure_environment(environment: Environment):
	var gradient := ProceduralSkyMaterial.new()
	gradient.sky_top_color = Color("#438fd0")
	gradient.sky_horizon_color = Color("#d1eff0")
	gradient.ground_horizon_color = Color("#d1eff0")
	gradient.ground_bottom_color = Color("#8cadad")
	var sky := Sky.new()
	sky.sky_material = gradient
	environment.sky = sky
	environment.background_mode = Environment.BG_SKY

func build_room():
	var paving := Color("#cfb28c")
	for side in [-1, 1]:
		box(Vector3(side * 40.75, -0.35, -132), Vector3(18.5, 0.7, 288), paving, "floor")
	for apron in [Vector2(2.75, 18.5), Vector2(-85, 3), Vector2(-165, 3), Vector2(-260, 33.0)]:
		box(Vector3(0, -0.35, apron.x), Vector3(63, 0.7, apron.y), paving, "floor")
	# A single lower slab closes the deep pools and catches off-course releases.
	box(Vector3(0, -4.95, -144), Vector3(190, 0.7, 330), ROCK, "floor")
	for depth in [-45, -125, -205]:
		pool_surface(Vector3(0, -0.52, depth), Vector2(63, 77), 4.08)
		for side in [-1, 1]:
			box(Vector3(side * 31.75, -2.3, depth), Vector3(0.5, 4.6, 77), FRAME, "fixture")
			box(Vector3(0, -2.3, depth + side * 38.75), Vector3(63, 4.6, 0.5), FRAME, "fixture")
	for side in [-1, 1]:
		for i in range(13):
			var x: float = side * (39.0 + 2.4 * cos(i * 1.3))
			var depth := -11 - 19 * i
			if i in [4, 8, 10, 11]:
				continue
			var height := 3.0 + 1.6 * (i % 3)
			var bluff := turned(self, Vector3(x, 0, depth),
				[[4.8, 0], [4.6, 1], [3.4, height - 0.5], [2.4, height], [0.01, height]],
				Vector2(1.35, 1.85), ROCK, 7)
			bluff.create_trimesh_collision()

	box(Vector3(-8, 5.77, 3), Vector3(4.0, 11.54, 5.3), FRAME, "start_stall")
	sign_text("PLUNGE PARK", Vector3(-8, 14, 3), 0.008)
	flume(Vector3(-42, 10.5, -10), Vector3(-42, 3.1, -53), 5.0, FLUME)
	flume(Vector3(-43, 7.3, -99), Vector3(-43, 3.3, -137), 5.0, FLUME)
	flume(Vector3(-45, 8.2, -161), Vector3(-45, 2.1, -191), 5.0, FLUME)
	flume(Vector3(45, 12.0, -107), Vector3(45, 3.9, -151), 5.0, RETURN)

	for i in range(MAIN_SPANS.size()):
		var span: Vector4 = MAIN_SPANS[i]
		anchor_span(Vector3(span.x, span.y, span.z), span.w, 2.6, ANCHOR)
		if i > 1 and i < 17:
			var bank := -1.0 if span.x < 0.0 else 1.0
			box(Vector3(bank * 38.5, span.y - 5.0, span.z - 2.5),
				Vector3(8, 0.65, 3.2), RECOVERY, "park_anchor")
	for target in SHORTCUT_SPANS:
		box(target, Vector3(5.0, 0.7, 2.25), SPEED_LINE, "park_anchor")

	# Side loops put long faces over open deck so a return swing is as easy to
	# read as a forward shot. The crossovers point back toward the centre.
	for side in [-1, 1]:
		for depth in [-44, -62, -80, -98, -116, -134, -152, -170, -188, -206]:
			return_gantry(side, depth)
		for depth in [-82, -162, -222]:
			box(Vector3(side * 41.0, 0.025, depth), Vector3(14.0, 0.05, 12.0),
				Color("#7fa7a0"), "floor")
		for depth in [-84, -164]:
			box(Vector3(side * 30.0, 11.0, depth), Vector3(12.0, 0.65, 3.2),
				RETURN_ROUTE, "park_anchor")
	build_turning_court()

	build_park_landmarks()
	build_park_decor()

func build_park_landmarks():
	sign_text("WAVE POOLS", Vector3(-25, 21, -48), 0.017)
	sign_text("SLIDE TOWER", Vector3(39, 20.6, -105), 0.019)
	sign_text("SPLASHDOWN SERVICE", Vector3(-29, 15, -197), 0.016)
	for i in range(6):
		var trim := SPEED_LINE if i % 2 == 0 else IVORY
		box(Vector3(42, 1.7 + 3.4 * i, -110), Vector3(3.6, 3.4, 3.8), trim, "fixture")
	box(Vector3(42, 20.6, -110), Vector3(7.3, 0.75, 7.3), FRAME, "fixture")
	# The high service catwalk connects the tower and the middle shortcut.
	box(Vector3(22, 29, -107), Vector3(40, 0.65, 2.7), SPEED_LINE, "park_anchor")
	box(Vector3(3, -0.22, -108), Vector3(61, 0.44, 10), FRAME, "floor")
	box(Vector3(-35, -0.12, -195), Vector3(12, 0.24, 11), FRAME, "floor")
	for index in range(CHECKPOINTS.size()):
		var point: Vector3 = CHECKPOINTS[index]
		var pad := box(point - Vector3.UP * 0.375, Vector3(6, 0.05, 6), RECOVERY, "floor")
		pad.get_child(0).set_meta("park_checkpoint", index)
		box(point + Vector3(0, 7.8, -8), Vector3(9, 0.55, 3), RECOVERY, "park_anchor")
	sign_text("EMERGENCY PAPER: EMPTY", Vector3(21, 2.7, -112), 0.011)
	sign_text("NO DIVING. SWINGING FINE.", Vector3(-40, 3.2, -42), 0.009)
	box(Vector3(-4, 0.85, -264), Vector3(20, 2.3, 24), IVORY, "floor")
	box(Vector3(12, 2.5, -272), Vector3(11, 5.0, 3), FRAME, "fixture")
	box(Vector3(-4, 2.48, -273), Vector3(3.2, 0.95, 1.3), FRAME)
	sign_text("LINEN KIOSK", Vector3(-4, 5.3, -274), 0.015)
	goal_glow = OmniLight3D.new()
	goal_glow.position = goal + Vector3.UP * 1.1
	goal_glow.light_color = ANCHOR
	goal_glow.light_energy = 2.3
	goal_glow.omni_range = 7.5
	add_child(goal_glow)

func build_park_decor():
	# Scenery stays on the outer banks, clear of the tested swing arcs.
	for side in [-1, 1]:
		for depth in [-26, -70, -139, -220]:
			var trunk := Vector3(side * 47.0, 0, depth)
			conduit(trunk, trunk + Vector3.UP * 4.2, 0.22, Color("#ac7042"))
			for leaf in range(6):
				var angle := TAU * leaf / 6.0
				var tip := trunk + Vector3(cos(angle) * 2.4, 3.9, sin(angle) * 2.4)
				conduit(trunk + Vector3.UP * 4.1, tip, 0.22, Color("#61ab4a"))
			oval(self, trunk + Vector3.UP * 4.15, Vector3(1.5, 0.65, 1.5), Color("#77bd4e"))
	for depth in [-85, -165]:
		for side in [-1, 1]:
			box(Vector3(side * 46.0, 0.42, depth), Vector3(2.3, 0.26, 0.7), IVORY)
			box(Vector3(side * 46.0, 0.62, depth + 0.31), Vector3(2.3, 0.18, 0.12), Color("#f08261"))
	# The tower canopy is visible from both banks.
	var canopy := PrismMesh.new()
	canopy.size = Vector3(8.5, 2.6, 8.5)
	part(self, Vector3(42, 22.2, -110), canopy, Color("#f47d67"))

func return_gantry(side: int, depth: float):
	var center := Vector3(side * 39.0, 12.8, depth)
	box(center, Vector3(11.0, 0.7, 3.8), RETURN_ROUTE, "park_anchor")
	box(Vector3(side * 44.7, 6.2, depth), Vector3(0.75, 12.4, 0.75), FRAME, "fixture")
	box(Vector3(side * 43.8, 12.7, depth), Vector3(2.0, 1.05, 1.15), FRAME)

func build_turning_court():
	# A dry swing yard branches out beyond the pool banks and joins the east
	# return line at both ends. Its two cross-aisles support lateral launches.
	box(Vector3(64, -0.35, -124), Vector3(32, 0.7, 74), Color("#b8a28a"), "floor")
	for depth in [-94.0, -151.0]:
		for x in [51.0, 67.0]:
			box(Vector3(x, 12.0, depth), Vector3(3.4, 0.65, 15), RETURN_ROUTE, "park_anchor")
		box(Vector3(76, 0.055, depth), Vector3(4.8, 0.11, 7.0), FLUME, "floor")
	for depth in [-108.0, -124.0, -140.0]:
		box(Vector3(71, 14.6, depth), Vector3(12.0, 0.75, 3.7), ANCHOR, "park_anchor")
		box(Vector3(78, 7.2, depth), Vector3(0.8, 14.4, 0.8), FRAME, "fixture")
		box(Vector3(74.4, 14.6, depth), Vector3(7.4, 0.43, 1), FRAME)
	for depth in [-104.0, -124.0, -144.0]:
		box(Vector3(64, 0.014, depth), Vector3(15.0, 0.026, 0.22), IVORY)
	sign_text("TURNING COURT", Vector3(66, 5.5, -154.0), 0.013)

func anchor_span(center: Vector3, width: float, support_height: float, color: Color):
	var target := box(center, Vector3(width, 0.7, 3.4), color, "park_anchor")
	var surface := material(color).duplicate() as StandardMaterial3D
	surface.emission_enabled = true
	surface.emission = color
	surface.emission_energy_multiplier = 0.32
	target.material_override = surface
	for side in [-1, 1]:
		var x: float = center.x + side * (width * 0.5 - 0.55)
		box(Vector3(x, center.y + support_height * 0.5, center.z),
			Vector3(0.24, support_height, 0.24), FRAME)
		box(Vector3(x, center.y - 0.36, center.z), Vector3(0.45, 0.03, 3.1), IVORY)

func update_camera(weight: float):
	var pace := player.velocity
	if mode == "play" and not waiting_for_first_shot and manual_view_time <= 0.0:
		var direction := Vector2(pace.x, pace.z)
		if direction.length() > 6.0:
			var reverse_or_lateral := pace.z > 1.0 or absf(pace.x) > absf(pace.z) * 1.5
			var heading := atan2(-pace.x, -pace.z) if reverse_or_lateral else 0.0
			view_yaw = lerp_angle(view_yaw, heading, weight * 0.48)
	var back := player.position + Vector3(0, 1.45, 6.0).rotated(Vector3.UP, view_yaw)
	camera.position = Vector3(back.x, lerpf(camera.position.y, back.y, weight), back.z)
	rider_heading.rotation.y = view_yaw
	camera.look_at(player.position + (Vector3(0, 4.2, -6.0) + swing_camera_lead()).rotated(Vector3.UP, view_yaw))

func _physics_process(dt: float):
	manual_view_time = maxf(0.0, manual_view_time - dt)
	super._physics_process(dt)
	if not roll_secured:
		roll.visible = player.position.z < -221.0
	goal_glow.visible = roll.visible

func turn_view(motion: float):
	view_yaw = wrapf(view_yaw - motion * 0.010, -PI, PI)
	manual_view_time = 1.6

func steering_right() -> Vector3:
	return Vector3.RIGHT.rotated(Vector3.UP, view_yaw)

func reset():
	checkpoint = -1
	view_yaw = 0.0
	manual_view_time = 0.0
	super.reset()

func ready_to_swing():
	super.ready_to_swing()
	detail.text = "Bank around the wave pools on the gold beams. Teal decks let you launch again, and the blue beams lead back around the park."

func on_dry_contact(surface: Node3D):
	if surface.has_meta("park_checkpoint"):
		checkpoint = surface.get_meta("park_checkpoint")

func end_run(won: bool, reason: String):
	super.end_run(won, reason)
	if not won and checkpoint >= 0:
		button.text = "Retry from checkpoint"

func begin():
	if mode == "end" and not roll_secured and checkpoint >= 0:
		var saved := checkpoint
		reset()
		checkpoint = saved
		player.position = CHECKPOINTS[saved]
		player.velocity = Vector3.ZERO
		ready_to_swing()
		super.begin()
		return
	super.begin()

func flume(a: Vector3, b: Vector3, width: float, color: Color):
	var direction := a.direction_to(b)
	var basis := Basis.looking_at(direction)
	var channel := box((a+b)*0.5-basis.y*0.24,Vector3(width,0.48,a.distance_to(b)),color,"slide")
	channel.basis = basis
	channel.get_child(0).set_meta("flow",direction)
	for side in [-1,1]:
		var lip: Vector3 = basis.x*side*(width*0.5-0.13)+basis.y*0.18
		conduit(a+lip,b+lip,0.16,IVORY,true)
	for point in [a.lerp(b,0.28),a.lerp(b,0.73)]:
		for side in [-1,1]:
			var post: Vector3 = point+basis.x*side*(width*0.38)
			conduit(Vector3(post.x,0,post.z),post-basis.y*0.28,0.17,FRAME,true)
