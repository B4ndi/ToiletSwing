extends "res://prototypes/PrototypeCourse.gd"
## Travel from the rim camp down around a folded canyon, across the quarry,
## and back up the east wash. A second, lower line threads three fossil ribs.
## Only the rubbing display changes: rope, timing, velocity and rewards are shared.
const Art := preload("res://expansion/FossilDigArt.gd")
const S := Vector3(10,3,5)
const START := Vector3(0,19.38,0)
const PAPER := Vector3(131,0.5,114)
const ENTRY := [
	["CampBrush",Vector3(0,37,-24),S,"brush"],["SampleCaliper",Vector3(0,37,-51),S,"caliper"],
	["SurveyJaw",Vector3(7,35,-78),S,"jaw"],["QuarryTrowel",Vector3(20,33,-103),S,"trowel"],
	["SurveyLevel",Vector3(40,30,-124),S,"level"],["TalusVertebra",Vector3(64,28,-138),S,"bone"],
	["FieldTripod",Vector3(90,26,-146),S,"level"]]
const RIM := [
	["NorthSieve",Vector3(112,25,-164),S,"sieve"],["NorthSighting",Vector3(138,25,-175),S,"level"],
	["OuterSpiral",Vector3(166,23,-178),S,"spiral"],["FieldTrestle",Vector3(192,21,-166),S,"sieve"],
	["BenchTrowel",Vector3(213,19,-147),S,"trowel"]]
const RIBS := [
	["JacketBrush",Vector3(113,19,-137),S,"brush"],["FirstVertebra",Vector3(141,15,-140),S,"bone"],
	["SecondVertebra",Vector3(170,13,-142),S,"bone"],["AtlasVertebra",Vector3(198,16,-138),S,"bone"]]
const HOME := [
	["SkullCaliper",Vector3(228,17,-119),S,"caliper"],["BrushWinch",Vector3(241,17,-92),S,"brush"],
	["WashJaw",Vector3(242,15,-64),S,"jaw"],["MarlLevel",Vector3(233,14,-37),S,"level"],
	["BedrockTrowel",Vector3(216,12,-15),S,"trowel"],["OuterGride",Vector3(194,12,4),S,"sieve"],
	["SplitAmmonite",Vector3(169,11,20),S,"spiral"],["CastCaliper",Vector3(148,13,41),S,"caliper"],
	["PathBrush",Vector3(137,15,66),S,"brush"],["CampHoist",Vector3(134,15,94),S,"jaw"]]
# A crossing must fit beneath the actual arch's lower rim at that lateral
# offset. The three shrinking openings are not box triggers or collectible rings.
const GATES := [Vector3(129,-12,-139),Vector3(151,-14,-141),Vector3(174,-16,-142)]
const RADIUS := Vector3(13.8,31.,0.)
var ribs_read := 0
var rubbing_found := false
var crossed_at := Vector3.INF
var trace_positions: Array[Vector3] = []
var rim_catches := 0
var inner_catches := 0
var display: Node3D
var ink_reveal: Node3D
var flag: Node3D
var plates: Array[Node3D] = []
var cue: Node
var reveal_age := 0.0

func prototype_spec() -> Dictionary:
	var line: Array[Vector3] = []
	for r: Array in ENTRY + RIM + HOME: line.append(r[1] - Vector3.UP*14.5)
	return {"key":"fossil_dig","title":"Fossil Dig","hint":"Blue survey gear follows the rim. Drop to the amber field brush and trace the skeleton through three ribs.",
		"spawn":START,"goal":PAPER,"floor_y":-34.,"custom_ground":true,"route_points":line,"route_camera":true,"route_intro":true,
		"reach_targets":ENTRY+RIM+HOME,"accent":Color("#8cd2bf"),"floor_color":Color("#d1a07e"),"sky":Color("#bbdae1"),"gold":27500,"silver":36000}

func build_room():
	var rows: Array = prototype.reach_targets
	prototype.reach_targets=[]; super.build_room(); prototype.reach_targets=rows
	Art.build(self)
	cue=preload("res://prototypes/SignatureCue.gd").install(self,&"field_note")
	_update_display()

func opening_floor() -> void:
	# A camp platform at rim elevation, not a square tile floating over the wash.
	var k:=Art.Ink.new()
	var c:=START+Vector3(0,-.88,2.)
	k.rod(c-Vector3.UP*16.,c-Vector3.UP,7.5,Art.STONE,14,8.9)
	k.rod(c-Vector3.UP,c+Vector3.UP*.5,8.9,Art.WOOD,14,9.)
	Art.solid(k.flush(self,"FieldCampPlatform"),"floor")

func build_finish():
	build_roll(); roll.scale=Vector3.ONE*3.
	Art.finish_case(self,goal)

func configure_environment(env:Environment):
	env.background_mode=Environment.BG_COLOR; env.background_color=Color("#bedce0")
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color=Color("#e8d9c7"); env.ambient_light_energy=.70
	env.tonemap_mode=Environment.TONE_MAPPER_LINEAR
	sunlight_energy=.39
	var sun:=DirectionalLight3D.new()
	sun.rotation_degrees=Vector3(-39,118,0);sun.light_color=Color("#ffe8c7");sun.light_energy=.31
	add_child(sun)

func camera_target() -> Vector3:
	var tgt:=super.camera_target()
	if mode!="play" or not is_instance_valid(player): return tgt
	var p:Vector3=player.position
	if p.z> -107. or p.z< -191. or p.x<73. or p.x>219.: return tgt
	# At the rim the two slings are on opposite sides of a single portrait.
	# After committing to the ribs, look through them, not across the rim.
	var blend:=smoothstep(73.,89.,p.x)*(1.-smoothstep(202.,219.,p.x))
	var prefer_ribs:=smoothstep(-164.,-146.,p.z) if p.x>111. else .5
	var near:=Vector3(115,13,-151)
	var far:=Vector3(minf(p.x+32.,225.),p.y+4.,lerpf(-171.,-141.,prefer_ribs))
	var aim:=near.lerp(far,smoothstep(86.,118.,p.x))
	return tgt.lerp(aim,blend*.82)

func prepare_course_move(dt:float):
	super.prepare_course_move(dt);crossed_at=player.position

func finish_course_move(impact:KinematicCollision3D):
	super.finish_course_move(impact)
	if not crossed_at.is_finite() or rubbing_found or mode!="play":return
	if ribs_read>=GATES.size():return
	var gate:Vector3=GATES[ribs_read]
	var p:Vector3=player.position
	if crossed_at.x>=gate.x or p.x<gate.x:return
	var contact:=crossed_at.lerp(p,inverse_lerp(crossed_at.x,p.x,gate.x))
	var lateral:=absf(contact.z-gate.z)
	var x:=lateral / RADIUS.x
	if x>=1.0:return
	# Check an inset of the visible rib arch with space for Shitter's body.
	var top:=gate.y+RADIUS.y*sqrt(1.0-x*x)-1.25
	if contact.y>top or contact.y<gate.y+.55:return
	trace_positions.append(contact)
	ribs_read+=1
	rubbing_found=ribs_read==GATES.size()
	aim_message="FIELD RUBBING  %d / 3"%ribs_read if not rubbing_found else "FOSSIL RUBBING COMPLETE!"
	aim_message_time=.9 if rubbing_found else .6
	_update_display()
	if rubbing_found and is_instance_valid(cue):cue.fire()

func _update_display():
	if is_instance_valid(ink_reveal):ink_reveal.visible=rubbing_found
	for i in plates.size(): plates[i].visible=i<ribs_read
	if is_instance_valid(flag):
		flag.position.y=8.+smoothstep(0.,.60,reveal_age)*9.

func advance_swivels(dt:float):
	super.advance_swivels(dt)
	if mode=="play" and rubbing_found and reveal_age<.61:
		reveal_age+=dt
		_update_display()

func grip(point:Vector2,id:int):
	var was:=attached
	super.grip(point,id)
	if was or not attached:return
	for row:Array in RIM:
		if anchor.distance_to(row[1])<6.4:rim_catches+=1;return
	for row:Array in RIBS:
		if anchor.distance_to(row[1])<6.4:inner_catches+=1;return

func reset():
	super.reset();ribs_read=0;rubbing_found=false;trace_positions.clear();reveal_age=0.;crossed_at=Vector3.INF;rim_catches=0;inner_catches=0;_update_display()
	if is_instance_valid(cue):cue.stop()

func crossed_free_swing_goal(a:Vector3,b:Vector3) -> bool:
	return not roll_secured and not a.is_equal_approx(b) and Geometry3D.get_closest_point_to_segment(goal,a,b).distance_to(goal)<=7.45
