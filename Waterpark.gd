extends "res://Bathroom.gd"

const FLUME := Color("#39a4ac")
const RETURN := Color("#f3b969")
const FRAME := Color("#416a78")
const ROCK := Color("#bc967e")
const ANCHOR := Color("#ffca62")
const SPEED_LINE := Color("#ff9260")
const RECOVERY := Color("#72d7cf")

# Center, height, depth, and width of each overhead target on the main route.
const MAIN_SPANS := [
	Vector4(-6, 16, -13, 18), Vector4(-4, 18, -29, 22),
	Vector4(1, 19, -45, 22), Vector4(5, 19, -61, 22),
	Vector4(3, 20, -78, 22), Vector4(-2, 20, -95, 24),
	Vector4(-6, 22, -112, 23), Vector4(-4, 23, -130, 23),
	Vector4(2, 21, -147, 24), Vector4(0, 20, -164, 32),
	Vector4(4, 19, -181, 24), Vector4(0, 18, -198, 24),
	Vector4(0, 16, -215, 22), Vector4(0, 15, -231, 18),
]

func _ready():
	spawn_point = Vector3(-8,11.93,1)
	spawn_velocity = Vector3(0,-2,-11)
	landing_mark = Vector3(0,0,-249)
	landing_radius = 12.0
	goal = Vector3(0,1.1,-264)
	course_label = "WATER PARK"
	reel_speed = 24.0
	sunlight_energy = 0.55
	next_course = "res://Bathroom.tscn"
	next_course_label = "Back to the bathhouse"
	launch_tutorial = false
	super._ready()

func build_room():
	var paving := Color("#cfb28c")
	for side in [-1, 1]:
		box(Vector3(side * 40.75, -0.35, -128), Vector3(18.5, 0.7, 280), paving, "floor")
	for apron in [Vector2(2.75, 18.5), Vector2(-85, 3), Vector2(-165, 3), Vector2(-255.75, 24.5)]:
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
			var height := 3.0 + 1.6 * (i % 3)
			var bluff := turned(self, Vector3(x, 0, -11 - 19 * i),
				[[4.8, 0], [4.6, 1], [3.4, height - 0.5], [2.4, height], [0.01, height]],
				Vector2(1.35, 1.85), ROCK, 7)
			bluff.create_trimesh_collision()

	box(Vector3(-8, 5.77, 3), Vector3(4.0, 11.54, 5.3), FRAME, "start_stall")
	sign_text("PLUNGE PARK", Vector3(-8, 14, 3), 0.008)
	flume(Vector3(-22, 11.5, -7), Vector3(-22, 4.6, -52), 7.0, FLUME)
	flume(Vector3(-29, 6.3, -99), Vector3(-29, 3.3, -137), 8.0, FLUME)
	flume(Vector3(-29, 5.2, -169), Vector3(-29, 2.1, -210), 8.0, FLUME)
	flume(Vector3(24, 9.0, -129), Vector3(24, 3.9, -168), 7.0, RETURN)

	for i in range(MAIN_SPANS.size()):
		var span: Vector4 = MAIN_SPANS[i]
		var height: float = span.y
		var depth: float = span.z
		gantry(height, depth)
		anchor_span(Vector3(span.x, height, depth), span.w, 4.5, ANCHOR)
		if i >= 2 and i <= 11:
			anchor_span(Vector3(-17, height - 3, depth - 3), 10.0, 7.5, RECOVERY)
		if i >= 3 and i <= 10:
			anchor_span(Vector3(19, height + 2, depth + 3), 9.0, 2.5, SPEED_LINE)

	sign_text("WAVE POOLS", Vector3(-12, 20.7, -29), 0.016)
	sign_text("SLIDE TOWERS", Vector3(-13, 24.7, -112), 0.016)
	sign_text("SPLASHDOWN", Vector3(-12, 21.7, -181), 0.016)
	box(Vector3(0, 0.46, -264), Vector3(3.2, 0.92, 1.5), IVORY, "fixture")
	sign_text("LINEN KIOSK", Vector3(0, 3.5, -264), 0.013)

func gantry(height: float, depth: float):
	for side in [-1, 1]:
		var x: float = side * 32.0
		box(Vector3(x, height * 0.5, depth), Vector3(0.8, height, 0.8), FRAME, "fixture")
	box(Vector3(0, height + 4.5, depth), Vector3(65, 0.5, 7.0), FRAME)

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
	var back := player.position + Vector3(1.35, 1.45, 6.0)
	camera.position = camera.position.lerp(back, weight)
	camera.look_at(player.position + Vector3(0, 4.2, -6.0) + swing_camera_lead())

func ready_to_swing():
	super.ready_to_swing()
	detail.text = "Hold gold beams to swing. Release just after passing underneath. Teal runs low and orange runs high."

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
