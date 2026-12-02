extends "res://Bathroom.gd"

const STEEL := Color("#72858c")
const CERAMIC := Color("#e6e9de")
const BASALT := Color("#47585c")
const BRASS := Color("#d6b474")
const OXIDE := Color("#a4653a")
const LAGOON := Color("#79aeb2")
const SAGE := Color("#849989")
const PLUM := Color("#705a70")
const ALARM := Color("#a54e42")
const ARCHIVE := Vector3(22, 18, -20)
const STALL := Vector3(-32, 8.38, 18)
const TOWER := Vector3(0, 32, 0)
const CARGO_HOME := Vector3(15, 26, -5)
const PUMPS := [Vector3(-19, 1, 5), Vector3(21, 1, 10)]
const PIERS := [Vector3(-21, 1.36, 8), Vector3(24, 1.36, 10), Vector3(42, 16.36, 2)]
# The centre and span of each exposed pipe between roof hangers.
const HEADERS := [
	Vector4(-32, 16, 7, 10), Vector4(-30, 23, -7, 14), Vector4(-24, 24, -20, 16),
	Vector4(-9, 27, -25, 14), Vector4(5, 28, -18, 16), Vector4(10, 23, -15, 12), Vector4(25, 23, -5, 10), Vector4(24, 29, -29, 12),
	Vector4(35, 26, -16, 13), Vector4(34, 24, 1, 15), Vector4(28, 22, 18, 15),
	Vector4(15, 24, 26, 18), Vector4(-3, 21, 22, 16), Vector4(-19, 19, 20, 10),
	Vector4(-16, 14, 6, 12), Vector4(7, 17, 9, 12), Vector4(20, 25, -12, 14)
]

var cargo := Node3D.new()
var suite := Node3D.new()
var ceiling_leaf: Node3D
var pane: Node3D
var fan := Node3D.new()
var signal_lights: Array[MeshInstance3D] = []
var plumes: Array[Node3D] = []
var phase := 0.0
var collapse := -1.0
var burst := -1.0
var splinters := CPUParticles3D.new()
var eruption := CPUParticles3D.new()
var rail_open := false
var checkpoint := -1
var tile_finishes := {}
var shots := 0
var archive_light: OmniLight3D
var telemetry
var shell_only := "--bathhouse-greybox" in OS.get_cmdline_user_args()

func _ready():
	spawn_point = STALL
	goal = ARCHIVE + Vector3(0, 1.7, -1)
	landing_mark = ARCHIVE
	course_label = "FOLDED BATHHOUSE"
	next_course = "res://Waterpark.tscn"
	launch_tutorial = false
	free_swing = true
	sunlight_energy = 0.66
	reel_speed = 23
	chase.add_guide(AABB(Vector3(-47,3,-28),Vector3(10,19,27)), -0.65)
	chase.add_guide(AABB(Vector3(24,9,14),Vector3(17,17,16)), 0.55)
	super._ready()
	make_burst(splinters,34,Vector3.FORWARD,Color("#cbdfdf"),0.15)
	make_burst(eruption,48,Vector3.UP,Color("#b8e1dc"),0.16)
	if "--traversal-debug" in OS.get_cmdline_user_args():
		telemetry = preload("res://TraversalTelemetry.gd").new()
		add_child(telemetry)
		telemetry.setup(self)

func make_burst(effect: CPUParticles3D, count: int, direction: Vector3, tint: Color, size: float):
	effect.emitting = false
	effect.one_shot = true
	effect.amount = count
	effect.lifetime = 0.9
	effect.explosiveness = 0.93
	effect.direction = direction
	effect.spread = 48
	effect.initial_velocity_min = 3.2
	effect.initial_velocity_max = 11.0
	effect.gravity = Vector3.DOWN*14
	effect.angular_velocity_max = 200
	effect.scale_amount_min = 0.55
	effect.scale_amount_max = 1.5
	var shard := PrismMesh.new()
	shard.size = Vector3(size,size*1.5,size*0.4)
	shard.material = finishes.finish("wet_plastic",tint)
	effect.mesh = shard
	add_child(effect)

func configure_environment(env: Environment):
	env.background_color = Color("#aabdc1")
	env.ambient_light_color = Color("#dde8eb")
	env.ambient_light_energy = 0.38
	env.tonemap_exposure = 0.83
	env.ambient_light_sky_contribution = 0
	var daylight := ProceduralSkyMaterial.new()
	daylight.energy_multiplier = 0.65
	daylight.sky_top_color = Color("#6d8b9d")
	daylight.sky_horizon_color = Color("#d9dfd6")
	daylight.ground_horizon_color = Color("#b2bbba")
	daylight.ground_bottom_color = Color("#606e70")
	var sky := Sky.new()
	sky.sky_material = daylight
	env.sky = sky
	env.background_mode = Environment.BG_SKY
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY

func box(pos: Vector3, size: Vector3, color: Color, kind := "", parent: Node3D = null) -> Node3D:
	var mesh := super.box(pos, size, Color("#989da0") if shell_only else color, kind, parent) as MeshInstance3D
	if not shell_only and color in [CERAMIC, SAGE, PLUM] and kind in ["floor","wall","start_stall"] and size.length() > 5:
		if color == CERAMIC and kind == "wall" and pos.z < -30: color = color.darkened(0.29)
		if not tile_finishes.has(color):
			var glaze := ShaderMaterial.new()
			glaze.shader = preload("res://EnamelTile.gdshader")
			glaze.set_shader_parameter("enamel", color)
			tile_finishes[color] = glaze
		mesh.material_override = tile_finishes[color]
	return mesh

func material(color: Color) -> StandardMaterial3D:
	if color in [BRASS, STEEL]: return finishes.finish("brushed_steel",color)
	if color == BASALT: return finishes.finish("wet_concrete",color)
	if color == OXIDE: return finishes.finish("rust",color)
	if color == CERAMIC: return finishes.finish("ceramic",color)
	return super.material(color)

func deck(x: float, top: float, z: float, width: float, depth: float, color: Color, thick := 0.7) -> Node3D:
	return box(Vector3(x, top - thick * 0.5, z), Vector3(width, thick, depth), color, "floor")

func pipe(a: Vector3, b: Vector3, radius: float, color: Color, parent: Node3D = null) -> MeshInstance3D:
	if parent == null: parent = self
	var tube := CylinderMesh.new()
	tube.radial_segments = 12
	tube.rings = 0
	tube.top_radius = radius
	tube.bottom_radius = radius
	tube.height = a.distance_to(b)
	var mesh := part(parent, (a + b) / 2, tube, Color("#a7acae") if shell_only else color)
	mesh.basis = Basis(Quaternion(Vector3.UP, a.direction_to(b)))
	var body := StaticBody3D.new()
	mesh.add_child(body)
	var collision := CollisionShape3D.new()
	var cylinder := CylinderShape3D.new()
	cylinder.radius = radius
	cylinder.height = tube.height
	collision.shape = cylinder
	body.add_child(collision)
	body.add_to_group("fixture")
	return mesh

func build_room():
	deck(0, -4, 0, 100, 76, BASALT)
	for x in [-50, 50]:
		box(Vector3(x, 15, 0), Vector3(1, 38, 77), BASALT, "wall")
	for z in [-38, 38]:
		box(Vector3(0, 14, z), Vector3(100, 36, 1), STEEL, "wall")
	# Roof monitors admit daylight between the trusses. Their bottom chords carry the risers.
	for x in [-43, -26, -9, 8, 25, 42]:
		box(Vector3(x, 38, 0), Vector3(0.65, 1.5, 76), STEEL, "fixture")
		box(Vector3(x - 2.1, 39.8, 0), Vector3(5, 0.45, 76), CERAMIC, "fixture").rotation.z = -0.24
	for z in [-29, -12, 6, 24]:
		box(Vector3(0, 36.8, z), Vector3(99, 1.1, 0.65), STEEL, "fixture")
	build_stalls()
	build_pumps()
	build_tower()
	build_service()
	build_vent()
	build_balcony()
	build_archive()
	var headers: Array[MeshInstance3D] = []
	for h in HEADERS:
		var center := Vector3(h.x, h.y, h.z)
		var half: Vector3 = Vector3.RIGHT * h.w * 0.5
		var header := pipe(center - half, center + half, 0.53, STEEL)
		header.get_child(0).add_to_group("supply_pipe")
		headers.append(header)
		for side in [-1, 1]:
			var end: Vector3 = center + half * side * 0.86
			pipe(end, Vector3(end.x, 36.6, end.z), 0.105, STEEL)
			var nearest_z := -29.0
			for chord in [-12, 6, 24]:
				if absf(end.z-chord) < absf(end.z-nearest_z): nearest_z = chord
			if absf(end.z - nearest_z) > 0.1:
				box(Vector3(end.x, 36.6, (nearest_z+end.z)*0.5), Vector3(0.48, 0.54, absf(nearest_z-end.z)), STEEL, "fixture")
	# Each guide centres its first view on the incoming pipe, then banks toward the
	# next opening. Biases place the catch on the outside of a bend for a wider arc.
	for pair in [[0,0],[1,0],[2,4],[3,5],[5,2],[6,2],[9,0],[10,0],[11,6],[15,5],[16,3]]:
		var index: int = pair[0]
		lanes.add(headers[index],Vector3.UP,HEADERS[index].w,pair[1])
	var lintel := box(Vector3(22,25.2,-16.6),Vector3(10.8,0.55,0.68),BRASS,"fixture")
	lanes.add(lintel,Vector3.RIGHT,10.8)
	lanes.add(headers[4],Vector3.UP,16,2,"advanced",4,5)
	if not shell_only: dress_bathhouse()

func build_stalls():
	deck(-36, 8, 17, 24, 17, SAGE)
	box(Vector3(-46, 9, 18), Vector3(1, 17, 18), SAGE, "wall")
	for z in [12, 23]:
		box(Vector3(-40, 11, z), Vector3(10, 6, 0.4), SAGE, "start_stall")
	for x in [-40, -25]:
		box(Vector3(x, 13, 18), Vector3(5.8, 0.48, 15), CERAMIC, "start_stall")
	ceiling_leaf = box(Vector3(-32, 13, 18), Vector3(6, 0.28, 4.8), SAGE, "start_stall")
	pipe(Vector3(-46, 14.5, 8), Vector3(-32, 14.5, 8), 0.26, OXIDE)
	deck(-38, 8, -4, 7, 24, CERAMIC)

func build_pumps():
	pool_surface(Vector3(-7, -0.8, -14), Vector2(44, 17), 3.2)
	pool_surface(Vector3(5, -0.8, 19), Vector2(48, 13), 3.2)
	deck(0, 1, 7, 90, 7, SAGE)
	deck(-37, 1, 1, 6, 60, SAGE)
	deck(29, 1, 0, 7, 57, SAGE)
	deck(-6, 1, -26, 69, 5, SAGE)
	for pos in PIERS.slice(0, 2):
		deck(pos.x, 1, pos.z, 11, 9, SAGE)
	for p in PUMPS:
		var top := pipe(p - Vector3.UP * 0.38, p + Vector3.UP * 0.10, 1.65, STEEL)
		top.get_child(0).add_to_group("floor")
		var spray := CylinderMesh.new()
		spray.radial_segments = 9
		spray.top_radius = 0.91
		spray.bottom_radius = 0.39
		spray.height = 1.0
		var jet := part(self,p+Vector3.UP*0.18,spray,LAGOON)
		jet.material_override = finishes.finish("frosted_glass", Color("#b9dcda"))
		plumes.append(jet)
		var indicator := box(p+Vector3(1.9,0.26,0), Vector3(0.38,0.5,0.38), ALARM)
		signal_lights.append(indicator)
	for x in [-29, -11, 9, 30]:
		var z := 10.0 if x == 9 else -5.0
		var rescue := pipe(Vector3(x,9,z),Vector3(x,9,z+12),0.5,SAGE)
		lanes.add(rescue,Vector3.UP,12,0,"recovery",-1,1 if x < -15 else (9 if x < 17 else 6))
		pipe(Vector3(x,-4,z),Vector3(x,9,z),0.48,SAGE)

func build_tower():
	pipe(Vector3(0,-4,0), TOWER + Vector3.UP*8, 3.8, STEEL)
	for y in [5, 15, 25, 37]:
		pipe(Vector3(0,y,0), Vector3(0,y+0.65,0), 4.6, LAGOON)
	for i in range(8):
		var theta := TAU * i / 8
		var base := Vector3(cos(theta),0,sin(theta)) * 3.9
		var crest := base.rotated(Vector3.UP, 0.38) + Vector3.UP*39
		pipe(base, crest, 0.28, CERAMIC)
	pipe(Vector3(0,39,0),Vector3(0,40,0),5.2,STEEL)
	for side in [-1,1]:
		pipe(Vector3(0,21,0),Vector3(side*12,21,side*3),0.64,LAGOON)

func build_service():
	box(Vector3(-46,16,-18), Vector3(2,32,34), OXIDE, "wall")
	for i in range(4):
		var z := 1.0 - 8 * i
		var y := 10.0 + i * 4.3
		deck(-41, y-5, z, 8, 5, STEEL)
		pipe(Vector3(-46,y,z), Vector3(-34,y,z), 0.28, OXIDE)
		pipe(Vector3(-44,y,z), Vector3(-44,y+6,z), 0.65, OXIDE)
	deck(-16, 13, -34, 53, 6, CERAMIC)
	deck(20, 4, -33, 54, 6.5, SAGE)
	box(Vector3(-13,17,-37),Vector3(60,8,0.5), CERAMIC,"wall")

func build_vent():
	# A clear fan mouth surrounds an open route. The rotor sits inside the exhaust, above it.
	for x in [-2, 46]:
		box(Vector3(x,15,32),Vector3(1.2,30,8),LAGOON,"fixture")
	box(Vector3(24,30,32),Vector3(49,1.6,8),LAGOON,"fixture")
	deck(24, 6, 33, 27, 7, STEEL)
	add_child(fan)
	fan.position = Vector3(24,19,36.3)
	for i in range(6):
		var blade := Node3D.new()
		fan.add_child(blade)
		blade.rotation.z = TAU*i/6
		var vane := box(Vector3(0,4.5,0),Vector3(2.6,8.5,0.42),STEEL,"fixture",blade)
		vane.get_child(0).set_meta("pivot", fan)

func build_balcony():
	# The last bay steps back to open the sightline into the fan turn.
	deck(45, 16, -6, 10, 28, PLUM)
	deck(46, 16, 14, 8, 12, PLUM)
	box(Vector3(48,21,0),Vector3(1,10,39),PLUM,"wall")
	add_child(suite)
	suite.position = Vector3(45.5, 22, 5)
	var slab := box(Vector3(-3,0,0), Vector3(10,0.8,7), PLUM,"floor",suite)
	slab.get_child(0).set_meta("pivot",suite)
	for z in [2, 8]:
		pipe(Vector3(48,22,z),Vector3(48,37,z),0.17,BRASS)

func build_archive():
	# Dispatch updraft carries the low crossover into the archive sill. Its two jaws
	# sit below the arc so the rope can pass freely through the updraft.
	for x in [14,25]:
		var housing := pipe(Vector3(x,-4,-5),Vector3(x,-1.6,-5),1.4,LAGOON)
		housing.get_child(0).add_to_group("supply_pipe")
		pipe(Vector3(x,-1.6,-5),Vector3(x,-1.2,-5),1.65,STEEL)
	deck(22, 16.3, -23, 14, 12, CERAMIC)
	deck(24, 9, -19, 13, 6, SAGE)
	for x in [15,29]:
		box(Vector3(x,21,-23),Vector3(0.6,9.4,12),CERAMIC,"wall")
	box(Vector3(22,21,-29),Vector3(14,9.4,0.65),CERAMIC,"wall")
	box(Vector3(22,25.7,-23),Vector3(14.5,0.6,13),CERAMIC,"fixture")
	for x in [15.75,28.25]:
		box(Vector3(x,21,-17),Vector3(1.5,9.4,0.5),STEEL,"wall")
	pane = box(Vector3(22,21,-17),Vector3(11,9.4,0.24),Color("#a2c9cb"),"archive_glass")
	pipe(Vector3(15,28,-17),Vector3(15,28,9),0.54,BRASS)
	add_child(cargo)
	cargo.position = CARGO_HOME
	var carrier := box(Vector3.ZERO, Vector3(5.4,0.95,2.2),BRASS,"fixture",cargo)
	carrier.get_child(0).set_meta("pivot",cargo)
	lanes.add(carrier,Vector3.RIGHT,5.4,0,"advanced",10,11)
	var shoe := box(Vector3(0,1.3,0),Vector3(0.55,2.6,0.6),STEEL,"fixture",cargo)
	shoe.get_child(0).set_meta("pivot",cargo)
	archive_light = OmniLight3D.new()
	archive_light.position = goal+Vector3(0,1.7,-1)
	archive_light.light_color = Color("#fff1c9")
	archive_light.light_energy = 3.4
	archive_light.omni_range = 11
	add_child(archive_light)

func build_finish():
	build_roll()
	roll.scale = Vector3.ONE * 1.65

func uses_landing_goal() -> bool:
	return false

func in_tight_space() -> bool:
	var p := player.position
	return p.x < -35 and p.z < 2 or p.y < 6

func ready_to_swing():
	super.ready_to_swing()
	title.text = "Folded Bathhouse"
	detail.text = "Swing through the guest galleries and break the archive glass. Hold to swing. Lift to fly."

func attach_to_region(hit: Dictionary):
	super.attach_to_region(hit)
	shots += 1
	if burst < 0 and player.position.distance_to(STALL) < 2:
		burst = 0
		eruption.position = STALL + Vector3.DOWN*0.1
		eruption.restart()
		player.velocity += Vector3(0,17,-7)

func reset():
	if telemetry:
		telemetry.begin_attempt()
		if has_meta("telemetry_recovered"): remove_meta("telemetry_recovered")
	super.reset()
	burst = -1
	collapse = -1
	shots = 0
	checkpoint = -1
	phase = 0
	rail_open = false
	ceiling_leaf.position.x = -32
	suite.rotation = Vector3.ZERO
	suite.position.y = 22
	pane.show()
	pane.get_child(0).collision_layer = 1
	cargo.position = CARGO_HOME

func on_dry_contact(_surface: Node3D):
	for i in range(PIERS.size()):
		if player.position.distance_to(PIERS[i]) < 7.5:
			checkpoint = i
			break

func begin():
	if mode == "end" and roll_secured:
		super.begin()
		player.position = Vector3(22,16.66,-21)
		player.velocity = Vector3.ZERO
		waiting_for_first_shot = true
		lanes.restart_near(player.position + Vector3.BACK*16)
		chase.yaw = PI
		update_camera(1)
		return
	if mode == "end" and not roll_secured and checkpoint >= 0:
		var saved := checkpoint
		reset()
		checkpoint = saved
		player.position = PIERS[saved]
		lanes.restart_near(player.position)
		ready_to_swing()
		super.begin()
		return
	super.begin()

func end_run(won: bool, reason: String):
	super.end_run(won,reason)
	if telemetry: telemetry.ended(won)
	if not won and checkpoint >= 0: button.text = "Retry from the gallery"

func zone_at(p: Vector3) -> String:
	if p.y < 6: return "Pump undercroft"
	if p.x < -35 and p.z < 2: return "Service shaft"
	if p.x < -23 and p.z > 9: return "Stall breach"
	if p.x > 10 and p.z > 15: return "Vent chamber"
	if p.x > 13 and p.z < -14: return "Paper archive"
	if p.x > 26: return "Luxury balcony"
	return "Central atrium"

func ride_contact(body: Node3D, normal: Vector3) -> bool:
	if not body.is_in_group("archive_glass"):
		if body.is_in_group("start_stall") or (normal.y > 0.65 and not body.is_in_group("supply_pipe")): return false
		var impact := -player.velocity.dot(normal)
		var resilient := body.is_in_group("floor") or body.is_in_group("supply_pipe")
		if impact >= 12.0 and not resilient: return false
		player.velocity = player.velocity.slide(normal) + normal * 0.25
		return true
	if player.velocity.z < -3 and player.velocity.length() >= 7:
		pane.hide()
		body.collision_layer = 0
		rail_open = true
		splinters.position = player.position + Vector3.FORWARD*0.5
		splinters.restart()
		player.velocity *= 0.90
	else:
		player.velocity = player.velocity.slide(Vector3.BACK) * 0.65 + Vector3.BACK*2
		show_aim_message("SWING THROUGH THE GLASS AT SPEED")
	return true

func _physics_process(dt: float):
	phase += dt
	cargo.position.z = CARGO_HOME.z + 9 * sin(phase*0.46)
	fan.rotate_z(dt*0.48)
	if mode == "play" and not waiting_for_first_shot:
		var p := player.position
		if attached and reel > 0.25 and shot_time >= flight:
			# Pull hand over hand for a sustained climb during a sustained low swing.
			pull_limit = maxf(4.2, pull_limit - 5.0 * reel * dt)
		if burst >= 0:
			burst += dt
			ceiling_leaf.position.x = -32.0 - 7.0*smoothstep(0,0.27,burst)
		if collapse < 0 and p.distance_to(Vector3(34,17,0)) < 16 and player.velocity.length() > 9:
			collapse = 0
		if collapse >= 0:
			collapse += dt
			var fall := smoothstep(0.16,1.55,collapse)
			suite.position.y = 22 - 6*fall
			suite.rotation.z = 0.62*fall
		if p.x > 9 and p.x < 26 and p.z < 0 and p.z > -13 and p.y > 2 and p.y < 17 and player.velocity.z < -5:
			var time_to_sill := clampf((p.z + 17.0) / -player.velocity.z, 0.26, 1.1)
			var lift := clampf((19.8 - p.y) / time_to_sill + 7.25*time_to_sill, 8, 22)
			player.velocity.y = move_toward(player.velocity.y,lift,dt*78.0)
		if p.x > 11 and p.x < 37 and p.z > 20 and p.y > 6 and p.y < 26:
			player.velocity += Vector3(-3.2,2.5,-0.8)*dt
	for i in range(PUMPS.size()):
		var pressure := fposmod(phase + i * 2.7, 5.4)
		var jet := sin(PI * clampf((pressure-3.8)/1.1,0,1))
		plumes[i].scale.y = 0.16 + jet*7
		plumes[i].position.y = 1.1 + plumes[i].scale.y/2
		signal_lights[i].material_override = material(ALARM if pressure > 2.9 else BASALT)
		if jet > 0.2 and mode == "play" and not waiting_for_first_shot:
			var offset: Vector3 = player.position - PUMPS[i]
			if Vector2(offset.x,offset.z).length() < 2.5 and offset.y >= 0 and offset.y < 8:
				player.velocity.y = maxf(player.velocity.y,13.5*jet)
	super._physics_process(dt)
	if not roll_secured:
		roll.position = goal + Vector3(1.5*sin(phase*0.62),0.24*sin(phase*1.5),0)
		if mode == "play" and rail_open and player.position.distance_to(roll.position) < 2.8:
			roll_secured = true
			roll.hide()
			end_run(true,"Special delivery. The archive is open. The bathhouse is yours.")
	if telemetry and mode == "play": telemetry.record(dt)


func lettering(words: String, pos: Vector3, height: float, tint: Color, yaw := 0.0):
	var label := Label3D.new()
	add_child(label)
	label.text = words
	label.font_size = 80
	label.pixel_size = height / 80
	label.modulate = tint
	label.outline_size = 0
	label.position = pos
	label.rotation.y = yaw

func strip(pos: Vector3, size: Vector3, tint: Color):
	var fixture := box(pos,size,tint) as MeshInstance3D
	var light_material := material(tint).duplicate() as StandardMaterial3D
	light_material.emission_enabled = true
	light_material.emission = tint
	light_material.emission_energy_multiplier = 0.72
	fixture.material_override = light_material

func collar(pos: Vector3, radius: float, tint: Color, parent: Node3D, upright := true) -> MeshInstance3D:
	var torus := TorusMesh.new()
	torus.inner_radius = radius * 0.84
	torus.outer_radius = radius
	torus.rings = 24
	torus.ring_segments = 6
	var band := part(parent,pos,torus,tint)
	if not upright: band.rotation.x = PI/2
	return band

func bottle(pos: Vector3):
	var jar := turned(self,pos,[[0.13,0],[0.15,0.03],[0.15,0.33],[0.07,0.39],[0.065,0.46]],Vector2.ONE,LAGOON,10)
	jar.material_override = finishes.finish("wet_plastic",Color("#a3c5b1"))
	box(pos+Vector3(0.055,0.47,0),Vector3(0.21,0.045,0.07),STEEL)

func gallery_arch(origin: Vector3, across: Vector3, radius: float):
	# Extrados and soffit share vertices. One solid vaulted bay replaces a row of blocks.
	var outer := radius + 0.72
	var depth := across.cross(Vector3.UP) * 0.64
	var mesh := SurfaceTool.new()
	mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(14):
		var a := PI * i/14
		var b := PI * (i+1)/14
		var u := across*cos(a) + Vector3.UP*sin(a)
		var v := across*cos(b) + Vector3.UP*sin(b)
		var corners := [u*outer+depth,v*outer+depth,v*radius+depth,u*radius+depth,
			u*outer-depth,v*outer-depth,v*radius-depth,u*radius-depth]
		for face in [[3,2,1,0],[4,5,6,7],[0,1,5,4],[7,6,2,3]]:
			for j in [0,1,2,0,2,3]:
				mesh.add_vertex(corners[face[j]])
	mesh.generate_normals()
	var arch := MeshInstance3D.new()
	arch.mesh = mesh.commit()
	arch.material_override = finishes.finish("grout",Color("#abb7ad"))
	arch.position = origin
	add_child(arch)
	arch.create_trimesh_collision()
	for side in [-1,1]:
		var base: Vector3 = origin + across * side * (radius + 0.36)
		var height := origin.y + 4
		box(base - Vector3.UP*height/2,Vector3(1.2,height,1.3),STEEL,"wall")

func dress_bathhouse():
	# Recessed arched galleries carry the guest deck and make the pump floor feel built under it.
	for x in [-34,-23,-12,-1,10]:
		gallery_arch(Vector3(x,7.15,-33),Vector3.RIGHT,5.1)
	for z in [-12,0,12]:
		gallery_arch(Vector3(42,9.6,z),Vector3.BACK,5.5)
	for z in [11,22]:
		gallery_arch(Vector3(-37,2.25,z),Vector3.RIGHT,5.0)
	# A roof canopy frames the central skylight above the ventilation crown.
	for side in [-1,1]:
		box(Vector3(side*41.5,38,0),Vector3(16.9,1.1,76),BASALT,"fixture")
		box(Vector3(0,38,side*34),Vector3(67,1.1,8),STEEL,"fixture")
		for x in [-24,-8,8,24]:
			strip(Vector3(x,37.4,side*32),Vector3(8.6,0.1,0.38),Color("#dce5d7"))
	# A pressure vessel feeds the pump bridge and turns a corner at the guest gallery.
	var vessel := turned(self,Vector3(-21,-3.95,-1),[[1.5,0],[2.9,0.8],[3.3,1.6],[3.3,7],[2.9,8],[0.8,8.9],[0.15,9]],Vector2.ONE,SAGE,24)
	vessel.create_trimesh_collision()
	for y in [-1,1.5,3]:
		collar(Vector3(-21,y,-1),3.42,STEEL,self)
	pipe(Vector3(-21,4.9,-1),Vector3(-21,8.6,-1),0.65,OXIDE)
	pipe(Vector3(-21,8.6,-1),Vector3(-29,8.6,-1),0.65,OXIDE)
	for x in [-30,-16,0,14,30]:
		for z in [-25.2,8.8]:
			box(Vector3(x,-1.6,z),Vector3(1.3,4.8,2),BASALT,"fixture")
	for z in [-21,-10,4,16]:
		box(Vector3(48.4,7,z),Vector3(1.4,2.8,7),OXIDE,"wall")
	lettering("AIR DISPATCH",Vector3(19,-0.5,-5.2),0.55,CERAMIC)
	lettering("B A T H S",Vector3(0,25,4.3),0.78,IVORY)

	for y in [8, 18, 28, 37]:
		for i in range(14):
			var angle := TAU * i / 14
			var fin := box(Vector3(sin(angle)*4.03,y,cos(angle)*4.03),Vector3(1.5,2.6,0.2),BASALT)
			fin.rotation.y = angle
		collar(Vector3(0,y-1.4,0),4.38,LAGOON,self)
	for i in range(10):
		var angle := TAU*i/10
		var fin := box(Vector3(sin(angle)*4.8,41,cos(angle)*4.8),Vector3(1,3.7,0.45),CERAMIC)
		fin.rotation.y = angle
	strip(Vector3(0,39.55,4.02),Vector3(4,0.18,0.2),LAGOON)
	# Clerestory banks and masonry pilasters give the interior a human circulation scale.
	for z in [-28, -10, 9, 27]:
		for side in [-1,1]:
			var x: float = side*49
			box(Vector3(x,14,z),Vector3(1.8,36,1.4),CERAMIC,"fixture")
			for tier in [22,28]:
				var glass := box(Vector3(x-side*0.12,tier,z+5.8),Vector3(0.24,3.8,8.0),LAGOON)
				glass.material_override = finishes.finish("frosted_glass", Color("#bed2cd"))
			box(Vector3(x-side*0.35,25,z+5.8),Vector3(0.62,0.42,8.5),STEEL)
	for x in [-39,-20,0,19,38]:
		box(Vector3(x,28,-37.2),Vector3(13,8,0.5),CERAMIC,"wall")
		box(Vector3(x,31,-36.88),Vector3(11,0.18,0.15),STEEL)
	# Guest entrance. A missing cubicle door lines up with the broken ceiling.
	for z in [12.8,16.0,21.5]:
		box(Vector3(-43.0,9.3,z),Vector3(5.3,2.6,0.22),SAGE,"start_stall")
	for x in [-40,-24.7]:
		strip(Vector3(x,12.7,18),Vector3(0.26,0.12,5),Color("#e3f3d7"))
	box(Vector3(-39,14.8,7.1),Vector3(7.2,1.0,0.18),BASALT,"fixture")
	lettering("MUNICIPAL BATHS",Vector3(-39,14.8,7.22),0.52,CERAMIC)
	# Staff opened the sink wall to bypass the burst main. Pipe offcuts stay by the workbench.
	for i in range(3):
		var z := -8 - i*9
		var top := 11 + 3*i
		var basin := turned(self,Vector3(-44,top,z),[[0.4,-1.7],[2.5,-1.1],[3.2,-0.3],[3.25,0],[2.9,0.10],[1.9,-0.70],[0.2,-0.91]],Vector2(1,0.7),CERAMIC,20)
		basin.create_trimesh_collision()
		pipe(Vector3(-45,top+0.25,z-1.1),Vector3(-45,top+1.6,z-1.1),0.15,STEEL)
		pipe(Vector3(-45,top+1.6,z-1.1),Vector3(-43.9,top+1.6,z-1.1),0.15,STEEL)
		bottle(Vector3(-42.1,top+0.12,z+1.4))
		var valve := collar(Vector3(-42,top-1.4,z+2.0),0.74,OXIDE,self,false)
		box(valve.position,Vector3(1.21,0.14,0.10),OXIDE)
	strip(Vector3(-44,20,-12),Vector3(0.3,0.16,6.8),Color("#ffe0b1"))
	lettering("RISER ACCESS",Vector3(-44.7,16,-17),0.48,CERAMIC,PI/2)
	# Low pressure plant. Mineral streaks are confined to leaking pump flanges.
	for p in PUMPS:
		pipe(p+Vector3(-2,-3,2),p+Vector3(-2,2,2),0.92,SAGE)
		collar(p+Vector3(-2,1.8,2),1.04,STEEL,self)
		var deposit := box(p+Vector3(-1.75,0.03,1.3),Vector3(0.82,0.04,2.3),Color("#acb5a0"))
		deposit.material_override = finishes.finish("scale",Color("#b5baab"))
		var foam := collar(p+Vector3.UP*0.17,1.32,IVORY,self)
		foam.material_override = finishes.finish("foam",Color("#d4e5df"))
		var placard := box(p+Vector3(2.8,0.52,2.5),Vector3(0.65,1.02,0.09),OXIDE)
		placard.rotation.x = -0.18
	lettering("BACKWASH",Vector3(-14,3.0,9.8),0.66,CERAMIC)
	# Blue fan mouth, safety grille and the high balcony suspended in the same airspace.
	collar(fan.position+Vector3.BACK*0.65,10.0,LAGOON,self,false)
	for i in [-6,-3,0,3,6]:
		var wide := sqrt(96.0 - i*i)
		pipe(Vector3(24-wide,19+i,35.6),Vector3(24+wide,19+i,35.6),0.09,STEEL)
	strip(Vector3(24,29,27.8),Vector3(16,0.20,0.24),LAGOON)
	var tub := turned(suite, Vector3(-3,0.5,0),[[1,-0.1],[2.2,0.1],[2.9,1.2],[3.1,1.7],[2.75,1.76],[2.4,0.65],[0.1,0.34]], Vector2(1.4,0.83),BRASS,24)
	tub.create_trimesh_collision()
	tub.get_child(0).set_meta("pivot",suite)
	for z in [-11,1,13]:
		var mirror := box(Vector3(47.3,21.2,z),Vector3(0.2,6.0,8),STEEL)
		mirror.material_override = finishes.finish("brushed_steel",Color("#b8b6b6"))
		strip(Vector3(47.1,24.3,z),Vector3(0.19,0.22,8.0),Color("#ffebcc"))
	var folded := box(Vector3(42.5,16.3,7),Vector3(1.4,0.54,0.82),IVORY)
	folded.material_override = finishes.finish("linen",Color("#d3cbd0"))
	# Bay numbers and stock spindles frame the lone roll inside the glazed archive.
	for x in [-1.55,0,1.55]:
		var stock := pipe(Vector3(x-0.58,0.87,0),Vector3(x+0.58,0.87,0),0.58,IVORY,cargo)
		stock.material_override = finishes.finish("paper", Color("#ded9c8"))
		stock.get_child(0).set_meta("pivot",cargo)
		for side in [-1,1]:
			var core_x: float = x+side*0.58
			var core := pipe(Vector3(core_x-0.04,0.87,0),Vector3(core_x+0.04,0.87,0),0.19,BASALT,cargo)
			core.get_child(0).set_meta("pivot",cargo)
	for x in [16.6,27.4]:
		for y in [18,20.5,23]:
			box(Vector3(x,y,-25.8),Vector3(2.3,0.13,4.8),STEEL)
			pipe(Vector3(x-0.8,y+0.72,-24),Vector3(x+0.8,y+0.72,-24),0.10,BASALT)
	for x in [16.4,27.6]:
		strip(Vector3(x,21,-16.7),Vector3(0.16,8.9,0.18),Color("#fff4cd"))
	var glass_surface := ShaderMaterial.new()
	glass_surface.shader = preload("res://ArchiveGlass.gdshader")
	pane.material_override = glass_surface
	lettering("PAPER ARCHIVE",Vector3(22,25.05,-16.59),0.68,IVORY)
	lettering("RESERVE STOCK   /   01",Vector3(22,20.6,-28.55),0.38,BASALT)
	for pos in [Vector3(-34,14,11),Vector3(-41,18,-18),Vector3(40,22,2)]:
		var light := OmniLight3D.new()
		light.position = pos
		light.light_color = Color("#d8e8d2") if pos.z > 5 else Color("#ffd6ac")
		light.light_energy = 1.1
		light.omni_range = 12
		add_child(light)
