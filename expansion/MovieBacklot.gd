extends "res://prototypes/PrototypeCourse.gd"
## Two sets shot in one take: round the backs of the Western flats, or
## commit to the stunt mark and knock the door into the fake moon set.
## The practical changes scenery, never Shitter's velocity or the rope.
const Art := preload("res://expansion/MovieBacklotArt.gd")
const BOARD := [
	["FirstSlate",Vector3(0,19,-24),"slate"],
	["CameraHead",Vector3(3,20,-48),"camera"],
	["SaloonClamp",Vector3(15,22,-70),"clamp"],
	["MainStreetDolly",Vector3(36,23,-86),"track"],
	["TakeTwoSlate",Vector3(58,24,-101),"slate"]]
const SERVICE := [
	["SheriffBrace",Vector3(62,23,-127),"clamp"],
	["LensTrolley",Vector3(56,24,-150),"track"],
	["DaisyReflector",Vector3(65,26,-172),"dish"],
	["BlueScreenClamp",Vector3(84,26,-189),"clamp"]]
const STUNT := [
	["StuntSlate",Vector3(79,24,-122),"slate"],
	["MoonCamera",Vector3(91,24,-149),"camera"],
	["StarFilter",Vector3(94,25,-173),"dish"]]
const RESCUE := [["SceneryJack",Vector3(57,18,-136),"clamp"]]
const WRAP := [
	["LunarJib",Vector3(106,26,-187),"camera"],
	["OrbitDolly",Vector3(121,27,-199),"track"],
	["KeyReflector",Vector3(145,26,-192),"dish"],
	["RoverClamp",Vector3(163,25,-161),"clamp"],
	["CreditSlate",Vector3(153,24,-134),"slate"]]
const PAPER := Vector3(134,9,-111)
const WALL := Vector3(86,8,-134)
const HALF := 9.0
const FLOOR_Y := -14.0
const STUNT_TOP := 17.
const STUNT_LOW := -21.9
var leaves:Array[Node3D]=[]
var split := false
var split_t := 0.0
var used_stunt := false
var took_alley := false
var before_move := Vector3.INF

func prototype_spec()->Dictionary:
	var spine:Array[Vector3]=[]
	for row:Array in BOARD+SERVICE+WRAP: spine.append(row[1]-Vector3.UP*14.)
	return {"key":"movie_backlot","title":"Movie Backlot","hint":"Follow the mint camera gear behind the Western set, or aim through the yellow stunt star. The roll is on the moon.",
		"spawn":Vector3(0,.38,0),"goal":PAPER,"floor_y":FLOOR_Y,"custom_ground":true,
		"reach_targets":BOARD+SERVICE+WRAP,"route_points":spine,"route_camera":true,"route_intro":true,
		"accent":Color("#9ddacb"),"floor_color":Color("#c09d78"),"sky":Color("#c9dedb"),"gold":18200,"silver":23600}

func configure_environment(env:Environment):
	env.background_mode=Environment.BG_COLOR;env.background_color=Color("#c7dad8")
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color=Color("#fff0dd");env.ambient_light_energy=.77
	env.tonemap_mode=Environment.TONE_MAPPER_LINEAR
	sunlight_energy=.52
	var bounce:=DirectionalLight3D.new();bounce.rotation_degrees=Vector3(-38,135,-8)
	bounce.light_energy=.25;bounce.light_color=Color("#d8e5f6");add_child(bounce)

func build_room():
	var rows:Array=prototype.reach_targets
	prototype.reach_targets=[]
	super.build_room()
	prototype.reach_targets=rows
	for row:Array in BOARD+SERVICE+STUNT+RESCUE+WRAP:
		var n:=Art.grip(self,row,row==STUNT[0])
		if row==BOARD[0]:mark_first_beam(n)
	Art.decorate(self)
	_set_practical()

func build_finish():
	build_roll();roll.scale=Vector3.ONE*3.0
	Art.moon_pedestal(self,PAPER)

func _set_practical():
	# Hinges sit at the OUTER jambs, so both moving panels swing away from
	# the incoming rider, with their same mesh colliders active throughout.
	var open:=smoothstep(0.,.175,split_t)
	for i in leaves.size():
		leaves[i].rotation.y=(1. if i==0 else -1.)*(PI*.55)*open

func prepare_course_move(dt:float):
	super.prepare_course_move(dt)
	before_move=player.position
	if split or player.velocity.z>=-2.0:return
	# The anticipated rider sweep must actually hit the marked panel: a
	# nearby catch, a rope ray, or passing behind the flat won't cue it.
	var front_z:=WALL.z+.40
	var dz:=before_move.z-front_z
	if dz < -.08 or dz > .80-player.velocity.z*.14:return
	var crossing:Vector3=before_move+player.velocity*(dz/-player.velocity.z)
	if absf(crossing.x-WALL.x)>HALF-.72 or crossing.y<WALL.y+STUNT_LOW+.80 or crossing.y>WALL.y+STUNT_TOP-.78:return
	split=true;split_t=dt;_set_practical()
	aim_message="BREAKAWAY!  ·  KEEP ROLLING";aim_message_time=.9

func advance_swivels(dt:float):
	super.advance_swivels(dt)
	if split and split_t<.22:split_t+=dt;_set_practical()

func finish_course_move(impact:KinematicCollision3D):
	super.finish_course_move(impact)
	if not before_move.is_finite() or before_move.z<=WALL.z or player.position.z>WALL.z:return
	var at:=before_move.lerp(player.position,inverse_lerp(before_move.z,player.position.z,WALL.z))
	if split and absf(at.x-WALL.x)<HALF-.6 and at.y>WALL.y+STUNT_LOW and at.y<WALL.y+STUNT_TOP:used_stunt=true
	elif at.x<WALL.x-HALF-1:took_alley=true

func crossed_free_swing_goal(from:Vector3,to:Vector3)->bool:
	return not roll_secured and not from.is_equal_approx(to) and Geometry3D.get_closest_point_to_segment(goal,from,to).distance_to(goal)<=6.9

func reset():
	super.reset();split=false;split_t=0.;used_stunt=false;took_alley=false;before_move=Vector3.INF;_set_practical()
