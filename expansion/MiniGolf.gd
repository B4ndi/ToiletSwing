extends "res://prototypes/PrototypeCourse.gd"
## The safe terrace goes around the *outside* of the mill. The short line
## crosses its working sails. There is no auto-lock, speed bonus or scripted ride.
const ENTRY := [
	["TeeAwning", Vector3(0,18,-25), Vector3(12,1.25,7)],
	["Scoreboard", Vector3(-8,23,-51), Vector3(12,1.4,7)],
	["PondPergola", Vector3(-25,17.5,-75), Vector3(12,1.2,8)],
	["CloverPavilion", Vector3(-38,18,-100), Vector3(12,1.25,8)],
	["YardageClock", Vector3(-36,19,-126), Vector3(12,1.4,8)],
	["ForkPennant", Vector3(-22,18.5,-151), Vector3(13,1.3,8)]
]
const PATIO := [
	["LemonadeParasol", Vector3(-27,19,-177), Vector3(12,1,8)],
	["TerraceLantern", Vector3(-16,20,-201), Vector3(13,1.2,8)],
	["VerandaAwning", Vector3(9,20,-216), Vector3(13,1.2,8)]
]
const MILL := [
	["MillLintel", Vector3(-1,17.0,-174), Vector3(12,1.2,6)],
	["BellBridge", Vector3(18,18.5,-199), Vector3(13,1.2,7)]
]
const HOME := [
	["KoiBridge", Vector3(32,18.5,-231), Vector3(14,1.2,8)],
	["CroquetArch", Vector3(44,19,-257), Vector3(13,1.4,8)],
	["WillowLamp", Vector3(39,18,-282), Vector3(13,1.4,8)],
]
const CUP := Vector3(30,3.2,-301)
const AXLE := Vector3(10,7,-184)
const SAIL_LENGTH := 13.0
const BLADE_RATE := 0.68
const PHASE := 0.25
const BLADE_LAYER := 64
var sails: Node3D
var green_lamp: MeshInstance3D
var mill_time := 0.0
var mill_passes := 0
var patio_passes := 0
var mill_strikes := 0
var split_resolved := false
var course_cue: Node

func prototype_spec() -> Dictionary:
	var spine: Array[Vector3] = []
	for s: Array in ENTRY: spine.append(s[1] - Vector3.UP*12.0)
	spine.append(Vector3(-11,5,-177))
	spine.append(Vector3(5,6,-202))
	for s: Array in HOME: spine.append(s[1] - Vector3.UP*12.0)
	spine.append(CUP)
	return {"key":"minigolf","title":"Mini-Golf After Hours","hint":"Cut through the turning windmill or swing past the lemonade terrace. Both lead to the ninth cup.",
		"spawn":Vector3(0,.38,0),"goal":CUP,"floor_y":-15.0,"custom_ground":true,
		"route_points":spine,"route_camera":true,"route_intro":true,
		"reach_targets":ENTRY+PATIO+MILL+HOME,"floor_color":Color("#63864f"),"accent":Color("#67cbb0"),
		"sky":Color("#e3b9ad"),"gold":16000,"silver":21500}

func configure_environment(env: Environment):
	# Outdoor stage lighting: one low sun + soft warm fill, not the full
	# indoor lighting rig that clips the lawn/iron to solid white on GLES.
	env.background_mode=Environment.BG_COLOR
	env.background_color=prototype.sky
	env.ambient_light_color=Color("#d8c9d7")
	env.ambient_light_energy=.52
	env.tonemap_mode=Environment.TONE_MAPPER_LINEAR
	sunlight_energy=.42
	var fill:=DirectionalLight3D.new()
	fill.rotation_degrees=Vector3(-35,-38,0)
	fill.light_color=Color("#ffdfbb")
	fill.light_energy=.21
	add_child(fill)

func build_room():
	super.build_room()
	player.collision_mask |= BLADE_LAYER
	course_cue = preload("res://prototypes/SignatureCue.gd").install(self,&"bell")
	sails = Node3D.new()
	sails.name = "WorkingWindmill"
	add_child(sails)
	sails.position = AXLE
	for i in 3:
		var arm := Node3D.new()
		sails.add_child(arm)
		arm.rotation.z = i*TAU/3.0
		# Broad paddle is the actual collider. The little fabric battens are art.
		var blade := box(Vector3(0,SAIL_LENGTH*.5,0),Vector3(1.85,SAIL_LENGTH,.64),Color("#fff0be"),"break_floor",arm)
		blade.name = "StripedSail%d" % i
		var body := blade.get_child(0) as StaticBody3D
		body.collision_layer = BLADE_LAYER
		body.collision_mask = 0
		body.add_to_group("mill_sail")
		for j in 5:
			var band := box(Vector3(0,3.0+j*2.0,.34),Vector3(1.86,.65,.06),Color("#d66457"),"",arm)
			band.set_meta("solid_fixture",true)
	sails.rotation.z = PHASE
	preload("res://expansion/FoundryGreenScenery.gd").golf(self)
	_build_nineteenth_hole()
	_seat_fairways_and_ponds()
	preload("res://prototypes/VenueShell.gd").install(self,[get_node("PuttingClubAndTurningMill"),get_node("NinthGreenClubhouseAndBoundaryHedges"),get_node("AfterHoursPinFlags")])

# The main turf batch also contains four shallow ornamental ponds. Give the
# wet surfaces their exact shapes and ordinary splash response, rather than
# turning a turquoise patch into concrete or making the whole green liquid.
func _seat_fairways_and_ponds() -> void:
	var mesh: Mesh = get_node("CloverGreensAndPonds").mesh
	var arrays := mesh.surface_get_arrays(0)
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var paints: PackedColorArray = arrays[Mesh.ARRAY_COLOR]
	var wet := Color("#57a9a7")
	var centers := [Vector3(-8,-14.69,-71),Vector3(-59,-14.69,-138),Vector3(25,-14.69,-222),Vector3(59,-14.69,-255)]
	var regions := [PackedVector3Array(),PackedVector3Array(),PackedVector3Array(),PackedVector3Array(),PackedVector3Array()]
	for i in range(0,points.size(),3):
		var region := 4
		if paints[i].to_html(false) == wet.to_html(false):
			var nearest := INF
			for j in centers.size():
				var distance := points[i].distance_squared_to(centers[j])
				if distance < nearest:
					nearest = distance
					region = j
		for k in 3: regions[region].append(points[i+k])
	for j in regions.size():
		if regions[j].is_empty(): continue
		var body := StaticBody3D.new()
		body.collision_layer = preload("res://prototypes/VenueShell.gd").LAYER
		body.collision_mask = 0
		if j==4:
			body.name = "SolidFairways"
			body.add_to_group("break_floor")
		else:
			body.name = "KoiPond%d" % j
			body.add_to_group("water")
			body.set_meta("pool_bounds",AABB(centers[j]-Vector3(13,1.8,9),Vector3(26,1.8,18)))
		var shape := ConcavePolygonShape3D.new()
		shape.backface_collision = true
		shape.set_faces(regions[j])
		var collider := CollisionShape3D.new()
		collider.shape = shape
		body.add_child(collider)
		add_child(body)

func advance_swivels(dt: float):
	if mode == "play" and is_instance_valid(sails):
		mill_time = fmod(mill_time+dt,TAU/BLADE_RATE)
		sails.rotation.z = PHASE+mill_time*BLADE_RATE
	super.advance_swivels(dt)

func finish_course_move(impact: KinematicCollision3D):
	super.finish_course_move(impact)
	if mode!="play" or split_resolved: return
	if impact and impact.get_collider().is_in_group("mill_sail"):
		mill_strikes += 1
		return
	# Count only an actually crossed plane, not just a shot on the mill.
	if player.position.z > AXLE.z-.8: return
	split_resolved = true
	if Vector2(player.position.x-AXLE.x,player.position.y-AXLE.y).length() <= SAIL_LENGTH+.4:
		mill_passes += 1
		aim_message = "THROUGH THE SAILS!"
		aim_message_time = .8
		course_cue.fire()
	else:
		patio_passes += 1

func reset():
	super.reset()
	mill_time=0.0; mill_passes=0; patio_passes=0; mill_strikes=0; split_resolved=false
	if is_instance_valid(sails): sails.rotation.z=PHASE

func crossed_free_swing_goal(from: Vector3, to: Vector3) -> bool:
	return not roll_secured and not from.is_equal_approx(to) and Geometry3D.get_closest_point_to_segment(goal,from,to).distance_to(goal)<=7.6

func _build_nineteenth_hole() -> void:
	var s=preload("res://expansion/FoundryGreenScenery.gd").new()
	var lawn:=Color("#72956b")
	var shady:=Color("#506c58")
	var dark:=Color("#496252")
	var leaf:=Color("#73916e")
	var stone:=Color("#a19178")
	var red:=Color("#a46159")
	var cream:=Color("#e5cf9d")
	var slate:=Color("#526d66")
	var window:=Color("#455d58")
	# Hang the fork board from its own canopy post, just behind the sign.
	# The supports stay out of the line between the patio/mill grips.
	var post := Vector3(-10.5,18.65,-151)
	var end_rail := Vector3(-19.1,18.65,-148.2)
	s.beam(post,end_rail,.37,.37,dark)
	s.beam(post,Vector3(-9.0,18.65,-148.2),.37,.37,dark)
	for dx: float in [-19.1,-9.0]:
		s.beam(Vector3(dx,18.65,-148.2),Vector3(dx,10.85,-148.2),.20,.20,slate)
	# The ninth green now sits on a real contoured mound. The lower ring extends
	# into the old fairway and the near faces slope away from the airborne roll.
	var center:=Vector3(CUP.x,-2.18,CUP.z)
	for i in 36:
		var a:=TAU*i/36; var b:=TAU*(i+1)/36
		var n:=Vector3(cos(a),0,sin(a)); var m:=Vector3(cos(b),0,sin(b))
		var wide:=Vector3(21.8,0,20.6);var mid:=Vector3(16.7,0,15.5)
		var top:=Vector3(9.1,0,9.0)
		var aa:=center+n*wide-Vector3.UP*13.8;var ab:=center+m*wide-Vector3.UP*13.8
		var ba:=center+n*mid-Vector3.UP*8.4;var bb:=center+m*mid-Vector3.UP*8.4
		var ca:=center+n*top;var cb:=center+m*top
		s.quad(aa,ab,bb,ba,shady,n+m+Vector3.UP*.2)
		s.quad(ba,bb,cb,ca,lawn,n+m+Vector3.UP*.45)
	# Beyond, not on, the finish: clubhouse with shallow eaves, open veranda
	# and a lit equipment window. A row of putters replaces stock clip-art signs.
	var at:=Vector3(10,-8.7,-335)
	s.island(at-Vector3.UP*2.1,41.5,29.0,9.0,lawn,shady,.74,.08)
	s.cube(at+Vector3.UP*2.5,Vector3(26,9.4,10),cream)
	s.cube(at+Vector3(0,3.0,5.1),Vector3(22.7,4.7,.33),window)
	for ix in 4:
		s.cube(at+Vector3(-8.2+ix*5.4,3.0,5.31),Vector3(.32,4.8,.28),cream)
	var l:=at+Vector3(-15.2,7.0,-6.6); var r:=at+Vector3(15.2,7.0,-6.6)
	var f:=Vector3(0,0,13.2); var ridge:=Vector3(0,4.7,6.6)
	s.quad(l,r,r+ridge,l+ridge,red,Vector3(0,.5,-1))
	s.quad(l+ridge,r+ridge,r+f,l+f,red.darkened(.12),Vector3(0,.5,1))
	s.tri(l,l+ridge,l+f,slate,Vector3.LEFT);s.tri(r,r+f,r+ridge,slate,Vector3.RIGHT)
	s.cube(at+Vector3(0,5.9,8.2),Vector3(28,0.48,6),slate)
	s.cube(at+Vector3(0,-1.45,8.2),Vector3(29,1.15,8.0),stone)
	for x in [-12.8,-4.1,4.1,12.8]:
		s.cube(at+Vector3(x,2.2,10.5),Vector3(.58,7.4,.58),cream)
	for i in 5:
		var p:=at+Vector3(-7.5+i*1.14,.1,9.4)
		s.beam(p,p+Vector3(.40,3.5,-.4),.16,.16,window)
		s.cube(p+Vector3(.30,0,0),Vector3(.88,.28,.39),slate)
	# Low hedges and two curving banks contain the grounds without a box wall.
	for rec: Array in [[-71,-69,-1],[-78,-124,-1],[-58,-164,-1],[69,-194,1],[88,-246,1],[70,-299,1],[47,-330,1],[-32,-311,-1]]:
		var p:=Vector3(float(rec[0]),-14.5,float(rec[1]))
		var sign_:int=rec[2]
		s.island(p-Vector3.UP*.4,15.2,22.2,4.6,lawn,shady,p.z*.08,.095)
		for j in 4:
			var foot:=p+Vector3(sign_*sin(j*.75)*3.1,0,(j-1.5)*6.4)
			var h:=3.6+.9*sin(j+p.x)
			s.column(foot+Vector3.UP*h*.5,4.2,3.1,h,dark,8,1.25)
			s.column(foot+Vector3.UP*(h+.30),3.4,2.6,.64,leaf,8,1.20)
	s.finish(self,"NinthGreenClubhouseAndBoundaryHedges")
