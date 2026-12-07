extends "res://prototypes/PrototypeCourse.gd"
## A kilometre of deliberate releases; the elevation falls in long steps, then
## the harvest road curls all the way back around the final evaporation pond.
## Loading a cracked salt cornice tips it, and leaving it makes it calve. The
## player is never given a velocity or sent along a path by this course.
const Art:=preload("res://expansion/SaltFlatsArt.gd")
const S:=Vector3(10.34,3,5.64)
const START:=Vector3(0,56.38,0)
const PAPER:=Vector3(-150.,13.5,-632.)
const WATER:=-16.0
const HINGE:=Vector3(29.14,46,-473.76)
const TIP:=Vector3(-14.85,0.8,0)
const ENTRY:=[
	["HeadwaterRake",Vector3(0,75,-22.56),S,"rake"],["WindGauge",Vector3(3.76,76,-51.7),S,"wind_vane"],
	["HeadgateWheel",Vector3(18.,56.,-133.),S,"wheel"],
	["WhitePanScoop",Vector3(36.,69.,-179.),S,"bucket"],["PumpHoist",Vector3(52.,56.,-223.),S,"hoist"],
	["CutwaterRake",Vector3(58.28,57,-284.82),S,"rake"],["BrineGauge",Vector3(50.76,53,-329),S,"gauge"],
	["SpinDrum",Vector3(34.78,53,-380.7),S,"auger"],["SplitWindlass",Vector3(15.04,50,-426.76),S,"hoist"]]
const RIM:=[
	["RimHeadwheel",Vector3(-15.04,48,-462.48),S,"wheel"],["OutsideRake",Vector3(-36.66,45,-503.84),S,"rake"],
	["RimBucket",Vector3(-38.54,41,-548.96),S,"bucket"],["RimTurbine",Vector3(-23.5,39,-593.14),S,"auger"]]
const CUT:=[
	["BreakawayLip",HINGE+TIP,S,"crust"],["LowBrineScoop",Vector3(7.52,37,-521.7),S,"bucket"],
	["ThroatWheel",Vector3(-0.94,33,-572.46),S,"sector_valve"]]
const HOME:=[
	["LongPanHoist",Vector3(-11.5,32.,-619.),S,"hoist"],["ManganeseLevel",Vector3(-16,34,-659),S,"gauge"],
	["TailraceScrew",Vector3(-24,33,-692),S,"auger"],["HookRake",Vector3(-43,32,-721),S,"rake"],
	["BasinWheel",Vector3(-66,32,-744),S,"wheel"],["HeelPump",Vector3(-94,31,-759),S,"bucket"],
	["LeveeAuger",Vector3(-126,30,-765),S,"auger"],["SpillWheel",Vector3(-157,29,-758),S,"wheel"],
	["SwitchWindlass",Vector3(-185,36,-739),S,"hoist"],["HookHoist",Vector3(-202,28,-712),S,"bucket"],
	["FilterWheel",Vector3(-206,28,-681),S,"wheel"],["SaltRiddle",Vector3(-192,27,-654),S,"rake"],
	["TruckScale",Vector3(-169,26,-637),S,"gauge"]]
var crust:Node3D
var crack:Node3D
var cue:Node
var strain:=0.
var lean:=0.
var drop_age:=0.
var tipped:=false
var calved:=false
var settled:=false
var tip_grabs:=0
var low_grabs:=0
var rim_grabs:=0
var initial_tip:=Vector3.ZERO
var attached_travel:=0.
var resting_y:=-20.0
var water_pans:Array[StaticBody3D]=[]

func prototype_spec()->Dictionary:
	var spine:Array[Vector3]=[]
	for row:Array in ENTRY+RIM+HOME:spine.append(row[1]-Vector3.UP*16.)
	return {"key":"salt_flats","title":"Salt Flats Mirage","hint":"Rust-red pumps mark the long rim. Catch the cracked white salt shelf, then drop to the low bucket before the shelf falls.",
		"spawn":START,"goal":PAPER,"floor_y":-36.,"custom_ground":true,"reach_targets":ENTRY+RIM+HOME,"route_points":spine,
		"route_camera":true,"route_intro":true,"accent":Color("#92c5c1"),"sky":Color("#c3dce8"),"floor_color":Color("#cfc0b1"),"gold":44500,"silver":57000}

func configure_environment(env:Environment):
	var sky:=Sky.new();var haze:=ProceduralSkyMaterial.new()
	haze.sky_top_color=Color("#86aac7");haze.sky_horizon_color=Color("#e4d8c9");haze.sky_curve=.18
	haze.ground_horizon_color=Color("#e4d8c9");haze.ground_bottom_color=Color("#bbb1a8");haze.sun_angle_max=0.
	sky.sky_material=haze;env.background_mode=Environment.BG_SKY;env.sky=sky
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR;env.ambient_light_color=Color("#d2d9e1");env.ambient_light_energy=.74
	env.tonemap_mode=Environment.TONE_MAPPER_LINEAR;sunlight_energy=.32
	var fill:=DirectionalLight3D.new();fill.rotation_degrees=Vector3(-53,100,0);fill.light_color=Color("#f5e8db");fill.light_energy=.23;add_child(fill)

func opening_floor():
	var k:=Art.Ink.new();var c:=START-Vector3.UP*.40+Vector3.BACK*2.
	k.rod(c-Vector3.UP*21.,c-Vector3.UP*2.2,12.,Art.SHALE,13,9.)
	k.rod(c-Vector3.UP*2.2,c,9.,Art.SALT,13,8.4)
	Art.solid(k.flush(self,"StartSaltPlug"),"floor")

func build_finish():
	build_roll();roll.scale=Vector3.ONE*3.
	var k:=Art.Ink.new();var c:=goal-Vector3.UP*4.25
	k.rod(Vector3(c.x,-28.,c.z),c-Vector3.UP*2.35,2.90,Art.STEEL,14,2.)
	k.rod(c-Vector3.UP*2.35,c-Vector3.UP*.35,2.,Art.RUST,14,3.7)
	k.rod(c-Vector3.UP*.35,c,3.7,Art.CREAM,14,3.68)
	var n:=Art.solid(k.flush(self,"SaltWeighStation"),"finish_pad")
	n.get_node("Surface").add_to_group("break_floor")

func build_room():
	var rows:Array=prototype.reach_targets
	prototype.reach_targets=[];super.build_room();prototype.reach_targets=rows
	Art.build(self)
	# The detached shelf finally comes to rest horizontally on the salt bed.
	# Its highest sampled bedding contact sets the rest height; never let the
	# crown visibly cut the dry shore or its hidden collider sink through it.
	var sample:=HINGE+Vector3(-12.,0.,-3.2)
	resting_y=-99.
	for x:float in [-18.,-10.,-2.,2.]:
		for z:float in [-4.,0.,4.]:
			resting_y=maxf(resting_y,Art.bed_surface(Vector2(sample.x+x,sample.z+z))+2.20)
	cue=preload("res://prototypes/SignatureCue.gd").install(self,&"crust")
	_apply_crust()

func tip_position()->Vector3:
	return crust.to_global(TIP) if is_instance_valid(crust) else HINGE+TIP

func grip(point:Vector2,id:int):
	var was:=attached
	super.grip(point,id)
	if was or not attached:return
	if moving_anchor==crust:
		tip_grabs+=1
		initial_tip=tip_position()
		aim_message="CRACKED SALT";aim_message_time=.7
	elif anchor.distance_to(CUT[1][1])<8:
		low_grabs+=1
	elif anchor.distance_to(RIM[1][1])<8:
		rim_grabs+=1

func _apply_crust():
	if not is_instance_valid(crust):return
	var sink:=smoothstep(0.,1.72,drop_age)
	crust.position=HINGE+Vector3(-12.*smoothstep(0.,.52,drop_age),lerpf(0.,resting_y-HINGE.y,sink),-3.2*sink)
	crust.rotation.z=lerpf(0.,.67,smoothstep(0.,.93,lean))*(1.-smoothstep(.07,1.52,drop_age))
	if is_instance_valid(crack):crack.visible=tipped

func advance_swivels(dt:float):
	if mode=="play" and not waiting_for_first_shot and is_instance_valid(crust):
		var holding:=attached and moving_anchor==crust
		if not tipped:
			if holding and shot_time>=flight:
				strain+=dt
				if strain>=.20:
					tipped=true;aim_message="SALT IS GIVING WAY";aim_message_time=.68
			elif not holding:strain=0.
		if tipped and not settled:
			lean=minf(lean+dt,.94)
			if not holding and not calved:
				calved=true;aim_message="SHELF CALVED";aim_message_time=.65
				if cue:cue.fire()
			if calved:
				drop_age=minf(drop_age+dt,1.73)
				settled=drop_age>=1.72
			_apply_crust()
			if holding:attached_travel=maxf(attached_travel,tip_position().distance_to(initial_tip))
	super.advance_swivels(dt)

func camera_target()->Vector3:
	var standard:=super.camera_target()
	if not is_instance_valid(player) or mode!="play":return standard
	var p:Vector3=player.position
	if p.x< -52 or p.z> -400. or p.z< -600.:return standard
	var blend:=smoothstep(400.,422.,-p.z)*(1.-smoothstep(545.,600.,-p.z))
	var lane:=smoothstep(-17.,3.,p.x)
	var bias:Vector3=Vector3(-3.,p.y+3.,-470.).lerp(Vector3(lerpf(-39.,6.,lane),p.y+3.,p.z-42.),smoothstep(424.,479.,-p.z))
	return standard.lerp(bias,blend*.83)

func reset():
	super.reset()
	strain=0.;lean=0.;drop_age=0.;tipped=false;calved=false;settled=false
	tip_grabs=0;low_grabs=0;rim_grabs=0;attached_travel=0.;_apply_crust()
	if is_instance_valid(cue):cue.stop()

func crossed_free_swing_goal(a:Vector3,b:Vector3)->bool:
	return not roll_secured and not a.is_equal_approx(b) and Geometry3D.get_closest_point_to_segment(goal,a,b).distance_to(goal)<=7.45
