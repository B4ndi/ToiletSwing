extends "res://prototypes/PrototypeCourse.gd"
## A full-size swing route through a little model city. The switch only
## unfolds physical street geometry; player steering, camera and rope are stock.
const Art := preload("res://expansion/PaperCityBlueprintArt.gd")
const ENTRY := [
	["DraftingClip",Vector3(0,18,-24),"binder"],
	["MapNeedle",Vector3(10,19,-49),"pin"],
	["CutoutArch",Vector3(24,22,-62),"arch"],
	["TriangleNotch",Vector3(43,22,-69),"triangle"],
	["ScaleClamp",Vector3(62,24,-69),"bulldog"]]
const BYPASS := [
	["NorthClip",Vector3(79,25,-81),"binder"],
	["BlockCrown",Vector3(101,23,-106),"arch"],
	["CornerStaple",Vector3(124,25,-105),"staple"],
	["AvenueArm",Vector3(141,24,-88),"wing"]]
const TAB := ["OrangePullLoop",Vector3(79,24,-64),"tab"]
const TIP := ["UnfoldedCrossing",Vector3(113,23.2,-67.4),"deck"]
const EXIT := [
	["EnvelopeArch",Vector3(145,23,-63),"arch"],
	["SurveyNeedle",Vector3(169,24,-50),"pin"],
	["GateClamp",Vector3(179,23,-21),"bulldog"],
	["RoofFold",Vector3(165,25,0),"wing"],
	["StreetStaple",Vector3(146,22,13),"staple"],
	["SealNotch",Vector3(124,23,21),"triangle"]]
const FINISH := Vector3(99,10,32)
const STREET_BASE := Vector3(125.96804,12.5,-44.23330)
const FOLD_YAW := 28.
const LEAF_LENGTH := 11.25
const CLOSED_ANGLES := [76.,-87.,78.]
const OPEN_ANGLES := [58.,-13.,18.]
var leaves: Array[MeshInstance3D] = []
var switch_lamp: MeshInstance3D
var tip_mesh: MeshInstance3D
var toggle_held := false
var unfolded := false
var fold_time := 0.
var grip_clock := 0.
var fold_fraction := 0.
var tip_catches := 0

func prototype_spec() -> Dictionary:
	var spine: Array[Vector3] = []
	for row: Array in ENTRY+BYPASS+EXIT:
		spine.append(row[1]-Vector3.UP*13.)
	return {"key":"paper_city_blueprint","title":"Paper City Blueprint",
		"hint":"Take the skyline clips, or hold the orange loop until the paper street unfolds.",
		"spawn":Vector3(0,.38,0),"goal":FINISH,"floor_y":Art.FLOOR,"open_void":true,
		"route_camera":true,"route_intro":true,"reach_targets":ENTRY+BYPASS+EXIT,
		"route_points":spine,"gold":15500,"silver":21800,
		"accent":Color("#ffe0a3"),"floor_color":Color("#7488b1"),"sky":Color("#c1cddd")}

func configure_environment(env: Environment):
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("#c1cddd")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#f3f4fc")
	env.ambient_light_energy = .78
	env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	sunlight_energy = .58
	var fill := DirectionalLight3D.new()
	fill.light_color = Color("#ffd8b7")
	fill.light_energy = .33
	fill.rotation_degrees = Vector3(-30,-70,0)
	add_child(fill)

func opening_floor():
	var start: Vector3 = prototype.spawn
	box(start + Vector3(0,-.88,3),Vector3(22.,1.,14.),Color("#e4d3b4"),"floor")

func build_room():
	var registered: Array = prototype.reach_targets
	prototype.reach_targets = []
	super.build_room()
	prototype.reach_targets = registered
	for row: Array in ENTRY+BYPASS+[TAB]+EXIT:
		var fixture := Art.grip(self,row)
		if row == ENTRY[0]: mark_first_beam(fixture)
	Art.decorate(self)
	Art.make_folds(self)
	apply_fold(0.)

func build_finish():
	build_roll()
	roll.scale = Vector3.ONE*2.8
	Art.seal(self,goal)

func grip(point: Vector2,id: int):
	var was_attached := attached
	super.grip(point,id)
	if was_attached or not attached: return
	toggle_held = false
	grip_clock = 0.
	if moving_anchor == tip_mesh:
		if fold_fraction > .84: tip_catches += 1
		return
	if unfolded: return
	var p := player.position + Vector3.UP*.35
	var hit := surface_hit(p, anchor + p.direction_to(anchor)*.23, 1)
	toggle_held = not hit.is_empty() and hit.collider.get_parent().name == TAB[0]

func let_go():
	super.let_go()
	toggle_held = false
	grip_clock = 0.

func advance_swivels(dt: float):
	super.advance_swivels(dt)
	if mode != "play" or waiting_for_first_shot: return
	if toggle_held and attached and not unfolded and shot_time >= flight:
		grip_clock += dt
		if grip_clock >= .18:
			unfolded = true
			aim_message = "STREET POPPING UP  /  CATCH THE GOLD RIM"
			aim_message_time = 1.15
			if is_instance_valid(switch_lamp): switch_lamp.show()
	if unfolded and fold_fraction < 1.:
		fold_time += dt
		apply_fold(smoothstep(0.,.77,fold_time))

func fold_tip() -> Vector3:
	return tip_mesh.global_position if is_instance_valid(tip_mesh) else Vector3.INF

func apply_fold(amount: float):
	fold_fraction = amount
	var hinge := STREET_BASE
	for i in leaves.size():
		var angle := deg_to_rad(lerpf(CLOSED_ANGLES[i],OPEN_ANGLES[i],amount))
		var pose := Basis(Vector3.UP,deg_to_rad(FOLD_YAW))*Basis(Vector3.RIGHT,angle)
		leaves[i].transform = Transform3D(pose,hinge)
		hinge += pose*Vector3.FORWARD*LEAF_LENGTH
	if is_instance_valid(tip_mesh):
		tip_mesh.position = hinge
		tip_mesh.rotation.y = deg_to_rad(FOLD_YAW)

func crossed_free_swing_goal(from: Vector3,to: Vector3) -> bool:
	return not roll_secured and not from.is_equal_approx(to) and Geometry3D.get_closest_point_to_segment(goal,from,to).distance_to(goal) <= 6.8

func reset():
	super.reset()
	toggle_held = false
	unfolded = false
	fold_time = 0.
	grip_clock = 0.
	tip_catches = 0
	apply_fold(0.)
	if is_instance_valid(switch_lamp): switch_lamp.hide()
