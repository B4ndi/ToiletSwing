extends "res://prototypes/PrototypeCourse.gd"
## Stage left stays open. Loading the gold counterweight starts a real fly
## sequence: standby, go, a rising mooncloth and a falling stack of weights.
## No change to the rope, rider velocity, aim, or release.
const Art := preload("res://expansion/BackstageArt.gd")
const ENTRY := [
	["CallBell",Vector3(0,19,-25),Vector3(13,2.1,6),"bell"],
	["FocusLantern",Vector3(7,20,-50),Vector3(12,2.4,7),"spot"],
	["PropCleat",Vector3(21,22,-72),Vector3(12,2,6),"cleat"],
	["FollowSpot",Vector3(28,23,-98),Vector3(13,2.2,7),"spot"],
	["StandbyBatten",Vector3(19,24,-124),Vector3(14,2.2,6),"batten"]]
const WINGS := [
	["PromptBridge",Vector3(-2,24,-143),Vector3(13,2.2,6),"bridge"],
	["RopeLock",Vector3(-25,25,-160),Vector3(13,2.2,6),"cleat"],
	["CrossoverBridge",Vector3(-32,25,-186),Vector3(13,2.2,6),"bridge"],
	["WardrobeHoist",Vector3(-20,26,-211),Vector3(13,2.2,6),"pulley"]]
const FLY := [
	["GoldenArbor",Vector3(17,25,-151),Vector3(13,2.2,6),"arbor"],
	["MoonCradle",Vector3(13,26,-180),Vector3(13,2.2,6),"moon"],
	["CloudCleat",Vector3(7,26,-206),Vector3(12,2.2,6),"cleat"]]
const RECOVERY := [
	["PromptRope",Vector3(0,17,-156),Vector3(11,2.2,6),"pulley"],
	["SideLeg",Vector3(-16,21,-177),Vector3(12,2.1,6),"cleat"]]
const CALL := [
	["CrossStageBatten",Vector3(2,27,-230),Vector3(14,2.2,6),"batten"],
	["OrchestraSpot",Vector3(23,29,-247),Vector3(12,2.2,6),"spot"],
	["CanopyYoke",Vector3(46,30,-260),Vector3(13,2.2,6),"pulley"],
	["GalleryBridge",Vector3(64,31,-280),Vector3(13,2.2,6),"bridge"],
	["BalconyBell",Vector3(69,29,-305),Vector3(12,2.2,6),"bell"],
	["FinalBatten",Vector3(55,26,-326),Vector3(14,2.2,6),"batten"],
	["CurtainCall",Vector3(34,24,-340),Vector3(12,2.2,6),"spot"]]
const PAPER :=Vector3(16,12.25,-343)
const CLOTH :=Vector3(13,-15,-168)
const LIFT :=44.0
var mooncloth:Node3D
var counterweight:Node3D
var cue_lamps:Array[MeshInstance3D]=[]
var cue_on:Material
var cue_off:Material
var holding_arbor:=false
var fly_cued:=false
var fly_age:=0.0
var fly_fraction:=0.0
var tension_time:=0.0
var fly_used:=false
var outside_used:=false
var before_cross:=Vector3.INF

func prototype_spec()->Dictionary:
	var spine:Array[Vector3]=[]
	for row:Array in ENTRY+WINGS+CALL: spine.append(row[1]-Vector3.UP*14)
	spine.append(PAPER)
	return {"key":"backstage","title":"Backstage Theatre","hint":"Black-and-cream rigging leads around stage left. Hold the GOLD weight until GO to fly the mooncloth, then catch the moon.",
		"spawn":Vector3(0,.38,0),"goal":PAPER,"floor_y":-15.0,"custom_ground":true,
		"reach_targets":ENTRY+WINGS+CALL,"route_points":spine,"route_camera":true,"route_intro":true,
		"accent":Color("#bcdecf"),"floor_color":Color("#a58364"),"sky":Color("#373847"),"gold":19400,"silver":26200}

func configure_environment(env:Environment):
	env.background_mode=Environment.BG_COLOR;env.background_color=Color("#4a4852")
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color=Color("#eadfce");env.ambient_light_energy=.72
	env.tonemap_mode=Environment.TONE_MAPPER_LINEAR
	sunlight_energy=.40
	var fill:=DirectionalLight3D.new()
	fill.rotation_degrees=Vector3(-45,115,5);fill.light_color=Color("#fad3ae");fill.light_energy=.38;add_child(fill)

func build_room():
	var rows:Array=prototype.reach_targets
	prototype.reach_targets=[];super.build_room();prototype.reach_targets=rows
	for row:Array in ENTRY+WINGS+FLY+RECOVERY+CALL:
		var n=Art.station(self,row,row in FLY)
		if row==ENTRY[0]:
			mark_first_beam(n)
			for child in n.get_children():
				if child is Label3D:child.position=Vector3(0,-.4,1.95)
	Art.decorate(self)
	_apply_fly()

func build_finish():
	build_roll();roll.scale=Vector3.ONE*3.0
	Art.prompt_desk(self,goal)

func _apply_fly():
	if not is_instance_valid(mooncloth) or not is_instance_valid(counterweight):return
	mooncloth.position=CLOTH+Vector3.UP*(fly_fraction*LIFT)
	counterweight.position=Vector3(34,33,-168)+Vector3.DOWN*(fly_fraction*23.8)
	for j in cue_lamps.size():
		cue_lamps[j].material_override=cue_on if (fly_cued and (j==0 or fly_fraction>(.25 if j==1 else .77))) else cue_off

func grip(point:Vector2,id:int):
	var was:=attached
	super.grip(point,id)
	if was or not attached:return
	var row:Array=FLY[0]
	var diff:Vector3=(anchor-Vector3(row[1])).abs()
	holding_arbor=diff.x<7.5 and diff.y<4.7 and diff.z<4
	tension_time=0.0

func advance_swivels(dt:float):
	super.advance_swivels(dt)
	if mode!="play" or waiting_for_first_shot:return
	if not attached:holding_arbor=false
	if not fly_cued and holding_arbor and attached and shot_time>=flight:
		# Pull is consent to change the set; grazing or tapping the rig is not.
		if reel>=-.08:tension_time+=dt
		if tension_time>=.22:
			fly_cued=true
			aim_message="FLY CUE  ·  STAND BY";aim_message_time=.6
	if fly_cued:
		fly_age+=dt
		var old:=fly_fraction
		fly_fraction=smoothstep(.12,.98,fly_age)
		if fly_fraction!=old:_apply_fly()
		if old<.77 and fly_fraction>=.77:
			aim_message="GO  ·  CATCH THE MOON";aim_message_time=.8

func camera_target()->Vector3:
	var standard:=super.camera_target()
	if mode!="play" or not is_instance_valid(player):return standard
	var p:Vector3=player.position
	var fork:=smoothstep(96.0,119.0,-p.z)*(1.0-smoothstep(184.0,216.0,-p.z))
	if fork<=0:return standard
	# Keep both alternatives visible from the common batten; follow through
	# the parted scenery only if the player has actually chosen that route.
	var to:=Vector3(-4,p.y+5,-147)
	if p.z< -135:
		to=Vector3(12,p.y+5,-190) if (fly_cued or holding_arbor) else Vector3(-29,p.y+5,-188)
	if p.z< -166:
		to=Vector3(4,p.y+5,-207) if (fly_cued or p.x>0) else Vector3(-21,p.y+5,-213)
	return standard.lerp(to,fork*.90)

func prepare_course_move(dt:float):
	super.prepare_course_move(dt);before_cross=player.position

func finish_course_move(impact:KinematicCollision3D):
	super.finish_course_move(impact)
	if not before_cross.is_finite() or before_cross.z<=CLOTH.z or player.position.z>CLOTH.z:return
	var at:=before_cross.lerp(player.position,inverse_lerp(before_cross.z,player.position.z,CLOTH.z))
	if absf(at.x-CLOTH.x)<15.5 and at.y<CLOTH.y+34.0:
		fly_used=fly_cued and at.y<mooncloth.position.y-.15
	elif at.x<CLOTH.x-16:outside_used=true

func reset():
	super.reset();holding_arbor=false;fly_cued=false;fly_age=0.0;fly_fraction=0.0;tension_time=0.0;fly_used=false;outside_used=false;before_cross=Vector3.INF;_apply_fly()

func crossed_free_swing_goal(from:Vector3,to:Vector3)->bool:
	return not roll_secured and not from.is_equal_approx(to) and Geometry3D.get_closest_point_to_segment(goal,from,to).distance_to(goal)<=7.45
