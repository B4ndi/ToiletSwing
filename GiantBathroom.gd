extends "res://Bathroom.gd"

const PIPE := preload("res://assets/props/overhead_pipe.glb")
const SINK := preload("res://assets/props/sink.glb")
const DRYER := preload("res://assets/props/hand_dryer.glb")
# A 12 m sink represents a 0.6 m basin at the bathroom fixture scale.
const FIXTURE_SCALE := 20.0
const STALL_DEPTH := 1.6 * FIXTURE_SCALE
const STALL_FRONT := 36.5
const ROOM_WIDTH := 2.0 * (STALL_FRONT + STALL_DEPTH + 0.5)
const LENGTH := 600.0
const FLOOR_HEIGHT := -16.0
const CEILING_HEIGHT := 63.75
const PROGRESS := "user://level1_controls.cfg"
const ATTACH := "Touch the spot you want to attach to."
const DRAG := "Hold to reel in slowly. Drag down to reel faster or up to let rope out."
const WALL_TILE := Color("#53938d")
const ROOF := Color("#465674")
const HONEY := Color("#e6ad50")
const CORAL := Color("#dc856f")
const CREAM := Color("#e8dfbd")
const GREY := Color("#949a9c")
const CAREER := "user://career.cfg"
const GOLD_MS := 25000
const SILVER_MS := 35000
const PAYOUT := [0, 50, 75, 100]
var race_seconds := 0.0
var best_ms := 0
var wallet := 0
var earned_stars := 0
var reward_saved := false
var race_bar := PanelContainer.new()
var race_time := Label.new()
var race_speed := Label.new()
var race_rating := Label.new()
var course_progress := ProgressBar.new()
var learned := 0
var lesson := ""
var restart_button := Button.new()
var instruction := Label.new()

func _ready():
	var career := ConfigFile.new()
	if career.load(CAREER) == OK:
		wallet = maxi(0, career.get_value("player", "cash", 0))
		best_ms = maxi(0, career.get_value("level1", "best_ms", 0))
	var saved := ConfigFile.new()
	if saved.load(PROGRESS)==OK: learned = clampi(saved.get_value("controls","completed",0),0,2)
	spawn_point = Vector3(0, 0.38, 0)
	goal = Vector3(0,6,-LENGTH)
	landing_mark = goal
	course_label = "GIANT PUBLIC BATHROOM"
	fall_limit = FLOOR_HEIGHT - 4
	free_swing = true
	launch_tutorial = false
	super._ready()
	camera.far = LENGTH + 100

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

func dress_surface(panel: MeshInstance3D, surface: int):
	var finish := ShaderMaterial.new()
	finish.shader = preload("res://RoomFinish.gdshader")
	finish.set_shader_parameter("surface", surface)
	panel.material_override = finish

func build_room():
	var center := -LENGTH / 2
	var room_length := LENGTH + 24
	# The stall opens onto a short launch apron above the sunken course floor.
	dress_surface(box(Vector3(0,-0.5,5), Vector3(ROOM_WIDTH,1,14), Color("#688c89"),"break_floor"), 0)
	dress_surface(box(Vector3(0,FLOOR_HEIGHT - 0.5,center),Vector3(ROOM_WIDTH,1,room_length),Color("#688c89"),"break_floor"), 0)
	dress_surface(box(Vector3(0,CEILING_HEIGHT + 0.5,center),Vector3(ROOM_WIDTH,1,room_length),ROOF,"fixture"), 2)
	for x in [-ROOM_WIDTH / 2, ROOM_WIDTH / 2]:
		dress_surface(box(Vector3(x,(CEILING_HEIGHT + FLOOR_HEIGHT) / 2,center),Vector3(1,CEILING_HEIGHT - FLOOR_HEIGHT,room_length),WALL_TILE,"fixture"), 1)
	for z in [12.0,-12-LENGTH]:
		dress_surface(box(Vector3(0,(CEILING_HEIGHT + FLOOR_HEIGHT) / 2,z),Vector3(ROOM_WIDTH,CEILING_HEIGHT - FLOOR_HEIGHT,1),WALL_TILE,"fixture"), 1)
	for side in [-1, 1]:
		for depth in [58, 198, 369, 503]:
			build_outer_stalls(side, -depth)
	# Shared launch and finish catches connect the two divided sections.
	for depth in [28, 198, 265, 332, 507, 570]:
		var anchor := mount_fixture(PIPE, Vector3(0, 20, -depth), Vector3(PI / 2, 0, 0), Vector3(0, 3.18, -1))
		for x in [-5.55, 5.55]:
			var bottom := anchor.position + Vector3(x, 6.55, 0)
			conduit(bottom, Vector3(x, CEILING_HEIGHT, -depth), 0.58, METAL, true)
		if depth == 28: mark_first_beam(anchor)
	for span in [Vector2(55, 135), Vector2(367, 489)]:
		dress_surface(box(Vector3(0, (CEILING_HEIGHT + FLOOR_HEIGHT) / 2, -(span.x + span.y) / 2),
			Vector3(5, CEILING_HEIGHT - FLOOR_HEIGHT, span.y - span.x), WALL_TILE, "fixture"), 1)
		for side in [-1, 1]:
			var small_target: bool = span.x == 367 and side == 1
			var depths := [76, 134] if span.x == 55 else [385, 453]
			for depth in depths:
				var reach := 9.0 if depth in [134, 385] else 14.0
				var pos := Vector3(side * reach, 19, -depth)
				var counter_width := reach - 2.5 - (4.5 if small_target else 3.0)
				box(Vector3(side * (2.5 + counter_width / 2), 21, -depth),
					Vector3(counter_width, 1, 6), WALL_TILE, "fixture")
				if not small_target:
					var pipe_base := Vector3(side * 3.05, FLOOR_HEIGHT, pos.z)
					var elbow := Vector3(pipe_base.x, pos.y - 2, pos.z)
					var inlet := Vector3(pos.x - side * 1.7, pos.y - 0.2, pos.z)
					conduit(pipe_base, elbow, 0.53, GREY, true)
					var bend := Vector3(inlet.x, elbow.y, inlet.z)
					conduit(elbow, bend, 0.53, GREY, true)
					conduit(bend, inlet, 0.56, GREY, true)
					conduit(pipe_base, pipe_base + Vector3.UP * 0.55, 0.82, METAL, true)
				mount_fixture(DRYER if small_target else SINK, pos,
					Vector3(0, side * PI / 2, 0), Vector3(-side * 2.0 if small_target else 0.0, -0.5, 0))
			for depth in range(int(span.x) + 11, int(span.y), 19):
				box(Vector3(side * 4, -5, -depth), Vector3(3, 22, 9), GREY, "fixture")

# Doors and partitions occupy only the new recess beyond the original 72 m hall.
func build_outer_stalls(side: int, z: float):
	var front := STALL_FRONT * side
	var divider_height := 1.9 * FIXTURE_SCALE
	var bay_width := 1.05 * FIXTURE_SCALE
	var door_width := 0.96 * FIXTURE_SCALE
	var paint := Color("#50787b")
	for i in range(4):
		var divider_z := z - bay_width * i
		box(Vector3(front + STALL_DEPTH * 0.5 * side, FLOOR_HEIGHT + divider_height * 0.5, divider_z),
			Vector3(STALL_DEPTH, divider_height, 0.035 * FIXTURE_SCALE), paint, "fixture")
		if i == 3: break
		var hinge := Vector3(front, FLOOR_HEIGHT + FIXTURE_SCALE, divider_z - (bay_width - door_width) * 0.5)
		var angle := -side * 0.9 if i == 1 else 0.0
		var door := box(hinge + Vector3(0, 0, -door_width * 0.5).rotated(Vector3.UP, angle),
			Vector3(0.035, 1.65, 0.96) * FIXTURE_SCALE, Color("#698e90"), "fixture")
		door.rotation.y = angle
		box(Vector3(-side * 0.028, 0, -0.38) * FIXTURE_SCALE,
			Vector3(0.024, 0.115, 0.04) * FIXTURE_SCALE, METAL, "", door)

func mount_fixture(scene: PackedScene, pos: Vector3, angles: Vector3, offset: Vector3) -> Node3D:
	var anchor := Node3D.new()
	add_child(anchor)
	anchor.position = pos
	anchor.add_to_group("course_anchors")
	var model := scene.instantiate() as Node3D
	anchor.add_child(model)
	model.position = offset
	model.rotation = angles
	var body := StaticBody3D.new()
	anchor.add_child(body)
	body.add_to_group("floor")
	for part_mesh: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		part_mesh.set_meta("solid_fixture", true)
		var collider := CollisionShape3D.new()
		collider.shape = part_mesh.mesh.create_trimesh_shape()
		body.add_child(collider)
		collider.global_transform = part_mesh.global_transform
	return anchor

func mark_first_beam(first_beam: Node3D):
	var mark := Label3D.new()
	first_beam.add_child(mark)
	mark.position = Vector3(0, -0.6, 0.55)
	mark.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	mark.text = "◎"
	mark.font_size = 64
	mark.outline_size = 10
	mark.pixel_size = 0.014

func build_finish():
	build_roll()
	roll.scale = Vector3.ONE*3
	var pad := box(Vector3(0,-0.09,goal.z),Vector3(29,0.2,21),GREY,"break_floor") as MeshInstance3D
	var slate := StandardMaterial3D.new()
	slate.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	slate.albedo_color = Color("#485b70")
	pad.material_override = slate
	for pool in [true, false]:
		var quad := QuadMesh.new()
		quad.size = Vector2(23, 20) if pool else Vector2(13, 19)
		var glow := part(self, Vector3(0, 0.06 if pool else 9.56, goal.z), quad, IVORY)
		if pool: glow.rotation.x = -PI / 2
		glow.set_meta("solid_fixture", true) # Light has no plunger collision.
		glow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var aura := ShaderMaterial.new()
		aura.shader = preload("res://RollAura.gdshader")
		aura.set_shader_parameter("pool", pool)
		glow.material_override = aura


func build_ui():
	super.build_ui()
	var layer := hud.get_parent()
	layer.add_child(race_bar)
	race_bar.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	race_bar.offset_left = 16
	race_bar.offset_right = -116
	race_bar.offset_top = 36
	race_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var frame := menu_surface(Color("#14282cf2"), 14)
	frame.content_margin_left = 14
	frame.content_margin_right = 14
	frame.content_margin_top = 7
	frame.content_margin_bottom = 7
	race_bar.add_theme_stylebox_override("panel", frame)
	var stack := VBoxContainer.new()
	stack.mouse_filter = Control.MOUSE_FILTER_IGNORE
	race_bar.add_child(stack)
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stack.add_child(row)
	for label in [race_time, race_speed, race_rating]:
		row.add_child(label)
		label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		label.add_theme_font_size_override("font_size", 20)
		label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	race_rating.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	race_rating.modulate = HONEY
	stack.add_child(course_progress)
	course_progress.mouse_filter = Control.MOUSE_FILTER_IGNORE
	course_progress.max_value = LENGTH
	course_progress.show_percentage = false
	course_progress.custom_minimum_size.y = 4
	course_progress.add_theme_stylebox_override("background", menu_surface(Color("#354949"), 2))
	course_progress.add_theme_stylebox_override("fill", menu_surface(HONEY, 2))
	layer.add_child(restart_button)
	style_menu_button(restart_button, Color("#263c40"), Color("#354d50"), Color("#1a3034"), IVORY)
	restart_button.text = "Restart"
	restart_button.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	restart_button.offset_left = -108
	restart_button.offset_right = -16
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
	title.modulate = Color.WHITE
	title.text = "Giant Public Bathroom"
	detail.text = "600 m   ·   ★★★ 25 s   ·   ★★ 35 s\nWallet  $%d" % wallet
	if best_ms > 0: detail.text += "   ·   Best  %.2f s" % (best_ms / 1000.0)

func begin():
	if mode == "end":
		restart()
		return
	super.begin()
	if mode=="play" and learned==0: lesson=ATTACH

func reset():
	super.reset()
	race_seconds = 0.0
	earned_stars = 0
	reward_saved = false

func stars_for_time(ms: int) -> int:
	if ms <= GOLD_MS: return 3
	if ms <= SILVER_MS: return 2
	return 1

func collect_roll():
	if roll_secured: return
	super.collect_roll()
	var ms := roundi(race_seconds * 1000)
	earned_stars = stars_for_time(ms)
	var total: int = wallet + PAYOUT[earned_stars]
	var record := ms if best_ms == 0 else mini(best_ms, ms)
	var career := ConfigFile.new()
	career.set_value("player", "cash", total)
	career.set_value("level1", "best_ms", record)
	if career.save(CAREER + ".tmp") == OK and DirAccess.rename_absolute(CAREER + ".tmp", CAREER) == OK:
		wallet = total
		best_ms = record
		reward_saved = true

func end_run(won: bool, reason: String):
	super.end_run(won, reason)
	if won and earned_stars > 0:
		title.text = "★".repeat(earned_stars) + "☆".repeat(3 - earned_stars)
		title.modulate = HONEY
		detail.text = "Finish  %.2f s" % race_seconds
		if reward_saved:
			detail.text += "   ·   Best  %.2f s\n+$%d   ·   Wallet  $%d" % [best_ms / 1000.0, PAYOUT[earned_stars], wallet]
		else:
			detail.text += "\nReward save failed"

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
	race_bar.visible = mode == "play"
	hud.visible = mode != "play" or (lesson == "" and (aim_message_time > 0 or trick_remaining > 0 or trick_feedback > 0 or waiting_for_first_shot))
	hud.position = Vector2(18, 103) if mode == "play" else Vector2(26, 28)
	restart_button.visible=mode=="play"
	if mode=="crash" and clock>=0.35:
		restart()
		return
	if mode=="play" and learned==1 and attached and shot_time>=flight: lesson=DRAG
	instruction.text=lesson
	if mode == "play":
		if lesson == "" and not waiting_for_first_shot: race_seconds += dt
		var ms := roundi(race_seconds * 1000)
		var stars := stars_for_time(ms)
		race_time.text = "%d:%02d.%d" % [int(ms / 60000), int(ms / 1000) % 60, int(ms / 100) % 10]
		race_speed.text = "%d m/s" % roundi(player.velocity.length())
		race_rating.text = "★".repeat(stars) + "☆".repeat(3 - stars)
		course_progress.value = -player.position.z
	if mode=="play" and lesson!="": return
	var before:=player.position
	super._physics_process(dt)
	if mode=="play" and not roll_secured and not before.is_equal_approx(player.position):
		if Geometry3D.get_closest_point_to_segment(goal,before,player.position).distance_to(goal)<=11:
			collect_roll()
