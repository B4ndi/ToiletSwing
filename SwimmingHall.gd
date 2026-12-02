extends "res://Bathroom.gd"

const CONCRETE := Color("#a4a7a6")
const STEEL := Color("#646d70")
const DECK := Color("#b8b8ad")
var checkpoint := false

func _ready():
	spawn_point = Vector3(0,0.38,113)
	landing_mark = Vector3(0,8,-109)
	goal = Vector3(0,9.2,-106.5)
	landing_radius = 5
	course_label = "SWIMMING HALL"
	free_swing = true
	reel_speed = 23
	sunlight_energy = 0.55
	launch_tutorial = false
	super._ready()

func configure_environment(env: Environment):
	env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	env.ambient_light_energy = 0.90
	env.background_color = Color("#a6aaaa")

func surface(label_name: String, pos: Vector3, size: Vector3, color: Color):
	var model := box(pos,size,color,"floor") as MeshInstance3D
	model.name = label_name

func build_room():
	# 65 m across and 240 m from the changing rooms to the end wall.
	for side in [-1,1]:
		box(Vector3(side*24.25,-0.5,0),Vector3(16.5,1,240),DECK,"floor")
		box(Vector3(0,-0.5,side*109),Vector3(32,1,22),DECK,"floor")
		box(Vector3(side*32.5,13,0),Vector3(0.5,26,240),CONCRETE,"fixture")
		box(Vector3(0,13,side*120),Vector3(65,26,0.5),CONCRETE,"fixture")
		box(Vector3(side*16.2,-3.1,0),Vector3(0.4,6.2,196),CONCRETE,"fixture")
		box(Vector3(0,-3.1,side*98.2),Vector3(32,6.2,0.4),CONCRETE,"fixture")
	box(Vector3(0,-6.5,0),Vector3(32,1,196),CONCRETE,"floor")
	pool_surface(Vector3(0,-0.65,0),Vector2(32,196),5.35)
	surface("Roof",Vector3(0,26,0),Vector3(65,0.6,240),CONCRETE)
	surface("Canopy",Vector3(0,6.8,104),Vector3(19,0.48,4),STEEL)
	for side in [-1,1]:
		box(Vector3(side*9,3.3,106),Vector3(0.5,6.6,0.5),CONCRETE,"start_stall")
		# Long faces leave the space between the rails entirely open.
		var h := 16.0 if side<0 else 18.5
		surface("WestTruss" if side<0 else "EastTruss",Vector3(side*9,h,-1),Vector3(1.3,1.2,200),STEEL)
		for z in [-99,-50,0,50,97]:
			box(Vector3(side*9,(26+h)/2,z),Vector3(.35,26-h,.35),STEEL,"fixture")
		surface("LowGalleryWest" if side<0 else "LowGalleryEast",Vector3(side*17,7,-51),Vector3(5,.65,94),CONCRETE)
		for z in [-95,-50,-8]:
			box(Vector3(side*19,3.4,z),Vector3(.6,6.8,.6),STEEL,"fixture")
	surface("DeepEndCrossbeam",Vector3(0,20,-100),Vector3(54,1.4,2),STEEL)
	for x in [-26,26]:
		box(Vector3(x,10,-100),Vector3(1,20,1),CONCRETE,"fixture")
	surface("DivePlatform",Vector3(0,12,-109),Vector3(9,0.6,9),STEEL)
	box(Vector3(0,6,-113),Vector3(2.2,12,2.5),CONCRETE,"fixture")
	box(Vector3(0,7.75,-111.5),Vector3(17,.5,10),DECK,"floor")

func build_finish():
	build_roll()

func on_dry_contact(_body: Node3D):
	if player.position.z < -6: checkpoint = true

func begin():
	if checkpoint and mode == "end" and not roll_secured:
		reset()
		player.position = Vector3(21,0.38,-12)
		ready_to_swing()
	super.begin()

func _physics_process(dt: float):
	var before := player.position
	super._physics_process(dt)
	if mode != "play" or roll_secured or before.is_equal_approx(player.position): return
	var nearest := Geometry3D.get_closest_point_to_segment(goal,before,player.position)
	if nearest.distance_to(goal)<1.5 and surface_hit(nearest,goal,1).is_empty():
		collect_roll()
