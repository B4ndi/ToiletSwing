extends "res://Bathroom.gd"

const LENGTH := 3960.0
const START_DECK_HEIGHT := 21.25
const PROGRESS := "user://level1_controls.cfg"
const ATTACH := "Touch the spot you want to attach to."
const DRAG := "Hold to reel in slowly. Drag down to reel faster or up to let rope out."
const WALL_TILE := Color("#53938d")
const ROOF := Color("#465674")
const HONEY := Color("#e6ad50")
const CORAL := Color("#dc856f")
const CREAM := Color("#e8dfbd")
const GREY := Color("#949a9c")
var learned := 0
var lesson := ""
var restart_button := Button.new()
var instruction := Label.new()

func _ready():
	var saved := ConfigFile.new()
	if saved.load(PROGRESS)==OK: learned = clampi(saved.get_value("controls","completed",0),0,2)
	spawn_point = Vector3(0, START_DECK_HEIGHT + 0.38, 0)
	goal = Vector3(0,9,-LENGTH+28)
	landing_mark = goal
	course_label = "GIANT PUBLIC BATHROOM"
	free_swing = true
	launch_tutorial = false
	super._ready()
	camera.far = 7000

func configure_environment(env: Environment):
	env.ambient_light_color = Color("#c9deeb")
	env.ambient_light_energy = 0.37
	# Broad window light gives faces inside the closed hall distinct values.
	var window_light := DirectionalLight3D.new()
	window_light.rotation_degrees = Vector3(-36, -55, 0)
	window_light.light_color = Color("#fff0dc")
	window_light.light_energy = 0.64
	add_child(window_light)
	env.tonemap_mode = Environment.TONE_MAPPER_LINEAR

func build_room():
	var center := -LENGTH/2+12
	box(Vector3(0,-0.5,center),Vector3(112,1,LENGTH),Color("#688c89"),"floor")
	box(Vector3(0,43,center),Vector3(112,1,LENGTH),ROOF,"fixture")
	for x in [-56,56]:
		box(Vector3(x,21,center),Vector3(1,43,LENGTH),WALL_TILE,"fixture")
	for z in [12.0,12-LENGTH]:
		box(Vector3(0,21,z),Vector3(112,43,1),WALL_TILE,"fixture")
	var first_beam := box(Vector3(0, START_DECK_HEIGHT + 6.0, -9),Vector3(12,0.6,4),HONEY,"floor")
	var mark := Label3D.new()
	first_beam.add_child(mark)
	mark.position = Vector3(0, -0.31, 1.95)
	mark.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	mark.text = "◎"
	mark.font_size = 64
	mark.outline_size = 10
	mark.pixel_size = 0.014
	# Overlapping broad faces leave freedom to cross between bays or fly past them.
	for i in ceili((LENGTH-16)/96):
		var z := -50.0-i*96
		for side in [-1,1]:
			var x: float = side*(8+3*sin(i*0.75))
			var y: float = 16+side*3+2*sin(i*0.48)
			box(Vector3(x,y,z),Vector3(6,0.8,89),CREAM,"floor")
			build_pad(Vector3(side*30,8+2*cos(i),z-16), 3 if (i + int(side > 0)) % 2 else 8)
		if i%3!=1: box(Vector3(0,25,z-32),Vector3(82,1,5),HONEY,"floor")

func build_pad(pos: Vector3, sides: int):
	var mesh := CylinderMesh.new()
	mesh.radial_segments = sides
	mesh.rings = 0
	mesh.height = 1
	mesh.top_radius = 1
	mesh.bottom_radius = 1
	var pad := part(self, pos, mesh, CORAL)
	# Bake the elongated footprint into the collider to keep physics at unit scale.
	pad.scale = Vector3(7, 1, 29)
	var points := mesh.get_mesh_arrays()[Mesh.ARRAY_VERTEX] as PackedVector3Array
	for i in points.size():
		points[i] *= pad.scale
	var shape := ConvexPolygonShape3D.new()
	shape.points = points
	var body := StaticBody3D.new()
	add_child(body)
	body.position = pos
	body.add_to_group("floor")
	var collider := CollisionShape3D.new()
	collider.shape = shape
	body.add_child(collider)

func build_finish():
	build_roll()
	roll.scale = Vector3.ONE*3
	var ring := TorusMesh.new()
	ring.inner_radius = 10.4
	ring.outer_radius = 11
	part(self,goal,ring,IVORY).rotation.x = PI/2
	box(Vector3(0,-0.09,goal.z),Vector3(29,0.2,21),GREY,"floor")

func build_ui():
	super.build_ui()
	var layer := hud.get_parent()
	layer.add_child(restart_button)
	restart_button.text = "Restart"
	restart_button.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	restart_button.offset_left = -108
	restart_button.offset_right = -12
	restart_button.offset_top = 36
	restart_button.offset_bottom = 88
	restart_button.pressed.connect(restart)
	restart_button.gui_input.connect(handle_menu_touch.bind(restart_button))
	layer.add_child(instruction)
	instruction.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	instruction.offset_left = -195
	instruction.offset_right = 195
	instruction.offset_top = 112
	instruction.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	instruction.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	instruction.mouse_filter = Control.MOUSE_FILTER_IGNORE
	instruction.add_theme_constant_override("outline_size",6)
	instruction.add_theme_font_size_override("font_size",22)

func ready_to_swing():
	super.ready_to_swing()
	title.text = "Giant Public Bathroom"
	detail.text = "Reach the paper at the far end."

func begin():
	if mode == "end":
		restart()
		return
	super.begin()
	if mode=="play" and learned==0: lesson=ATTACH

func restart():
	lesson=""
	gesture_pointer=-2
	reset()
	ready_to_swing()
	begin()

func remember(step: int):
	learned=step
	var saved:=ConfigFile.new()
	saved.set_value("controls","completed",step)
	if saved.save(PROGRESS)!=OK: push_warning("Could not save tutorial progress")
	lesson=""

func pointer_down(point: Vector2, id: int):
	super.pointer_down(point,id)
	if lesson==ATTACH and attached: remember(1)

func pointer_move(point: Vector2,id: int):
	if lesson==DRAG and (id!=held or point.distance_to(Vector2(touch_start,touch_height))<12): return
	super.pointer_move(point,id)
	if lesson==DRAG and attached and id==held: remember(2)

func pointer_up(id: int,canceled: bool):
	if lesson==DRAG and id==held: lesson=""
	super.pointer_up(id,canceled)

func uses_landing_goal() -> bool: return false

func ride_contact(body: Node3D, normal: Vector3) -> bool:
	if attached:
		if normal.y > 0.65 and body.is_in_group("floor"): return false
		player.velocity = player.velocity.slide(normal)
		return true
	if normal.y>0.65 or -player.velocity.dot(normal)>12: return false
	player.velocity=player.velocity.slide(normal)
	return true

func _physics_process(dt: float):
	restart_button.visible=mode=="play"
	if mode=="crash" and clock>=0.35:
		restart()
		return
	if mode=="play" and learned==1 and attached and shot_time>=flight: lesson=DRAG
	instruction.text=lesson
	if mode=="play" and lesson!="": return
	var before:=player.position
	super._physics_process(dt)
	if mode=="play" and not roll_secured and not before.is_equal_approx(player.position):
		if Geometry3D.get_closest_point_to_segment(goal,before,player.position).distance_to(goal)<=11:
			collect_roll()
