extends "res://prototypes/PrototypeCourse.gd"
## The cracked-screen job is held in an oversize rotating repair jig.
## The peach adhesive pull-tab releases ONLY the jig hinge. The real lid
## swings upward on fixed pins; the rider, swing, camera and aim are stock.
const Art := preload("res://expansion/PhoneRepairArt.gd")
const BENCH := [
	["ServiceLoupe",Vector3(0,19,-23),"loupe"],
	["TrimTweezers",Vector3(-8,21,-45),"tweezers"],
	["FlexJaw",Vector3(-27,23,-63),"flex"],
	["GroundClip",Vector3(-51,25,-72),"clip"],
	["SpliceSocket",Vector3(-76,26,-75),"socket"]]
const OUTSIDE := [
	["ScopeArm",Vector3(-95,28,-92),"loupe"],
	["DriverCollet",Vector3(-116,30,-106),"socket"],
	["DustBrushClamp",Vector3(-141,31,-108),"clip"],
	["GroundSocket",Vector3(-161,28,-98),"socket"]]
const INSIDE := [
	["PeachPullTab",Vector3(-101,28,-72),"latch"],
	["BlueRibbon",Vector3(-149,20,-74),"blue"],
	["BatteryClamp",Vector3(-168,24.5,-80),"clip"]]
const RETURN := [
	["ReworkLoupe",Vector3(-187,27,-85),"loupe"],
	["ShieldTweezers",Vector3(-199,28,-71),"tweezers"],
	["PortLug",Vector3(-208,32,-45),"flex"],
	["ExitClip",Vector3(-203,26,-23),"clip"],
	["ContinuitySocket",Vector3(-188,24,-8),"socket"],
	["MeterRing",Vector3(-166,36,3.5),"loupe"]]
const PAPER:=Vector3(-151,12,8)
const HINGE:=Vector3(-117,25.5,-72)
const DEPTH:=29.3
const HALF:=11.5
var glass:MeshInstance3D
var pilot_light:MeshInstance3D
var tab_loaded:=false
var tab_held:=false
var tab_clock:=0.
var hinge_released:=false
var hinge_clock:=0.
var hinge_fraction:=0.
var used_ribbon:=false
var used_outside:=false
var previous_point:=Vector3.INF

func prototype_spec()->Dictionary:
	var spine:Array[Vector3]=[]
	for row:Array in BENCH+OUTSIDE+RETURN:spine.append(row[1]-Vector3.UP*14.)
	return {"key":"phone_repair","title":"Giant Phone Repair","hint":"The microscope arm goes around the screen. Load the peach pull-tab, then let go to lift the lid and catch the blue ribbon.",
		"spawn":Vector3(0,.38,0),"goal":PAPER,"floor_y":-15.,"custom_ground":true,"route_camera":true,"route_intro":true,
		"reach_targets":BENCH+OUTSIDE+RETURN,"route_points":spine,"gold":19700,"silver":24800,
		"accent":Color("#81c8c1"),"floor_color":Color("#87afad"),"sky":Color("#d1dfdd")}

func configure_environment(env:Environment):
	env.background_mode=Environment.BG_COLOR;env.background_color=Color("#cfdddc")
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR;env.ambient_light_color=Color("#edf2eb");env.ambient_light_energy=.8
	env.tonemap_mode=Environment.TONE_MAPPER_LINEAR;sunlight_energy=.44
	var fill:=DirectionalLight3D.new();fill.light_color=Color("#c3e5ee");fill.light_energy=.28;fill.rotation_degrees=Vector3(-28,144,-8);add_child(fill)

func build_room():
	var saved:Array=prototype.reach_targets
	prototype.reach_targets=[];super.build_room();prototype.reach_targets=saved
	for row:Array in BENCH+OUTSIDE+INSIDE+RETURN:
		var n:=Art.grip(self,row)
		if row==BENCH[0]:mark_first_beam(n)
	Art.decorate(self)
	apply_lid()

func build_finish():
	build_roll();roll.scale=Vector3.ONE*3.
	Art.meter(self,goal)

func grip(point:Vector2,id:int):
	var active:=attached
	super.grip(point,id)
	if active or not attached or hinge_released:return
	# Identify the actual named catch rather than triggering on air near it.
	var tab=get_node_or_null("PeachPullTab")
	if not is_instance_valid(tab):return
	var hit:Dictionary=surface_hit(player.position+Vector3.UP*.35,anchor+((player.position+Vector3.UP*.35).direction_to(anchor))*.22,1)
	tab_held=not hit.is_empty() and hit.collider.get_parent()==tab
	tab_loaded=false;tab_clock=0.

func advance_swivels(dt:float):
	super.advance_swivels(dt)
	if mode!="play" or waiting_for_first_shot:return
	if tab_held and attached and not tab_loaded and shot_time>=flight:
		tab_clock+=dt
		if tab_clock>=.20:
			tab_loaded=true;aim_message="TAB LOADED  ·  RELEASE";aim_message_time=.8;apply_lid()
	if hinge_released and hinge_fraction<1.:
		hinge_clock+=dt;hinge_fraction=smoothstep(0.,.56,hinge_clock)
		apply_lid()

func let_go():
	var lift:bool=mode=="play" and attached and tab_held and tab_loaded and not hinge_released
	super.let_go()
	tab_held=false;tab_loaded=false;tab_clock=0.
	if lift:
		hinge_released=true;hinge_clock=0.;aim_message="SCREEN UP  ·  BLUE RIBBON";aim_message_time=.95
	apply_lid()

func apply_lid():
	if is_instance_valid(glass):glass.rotation.z=-deg_to_rad(87.)*hinge_fraction
	if is_instance_valid(pilot_light):
		pilot_light.visible=tab_loaded or hinge_released

func prepare_course_move(dt:float):
	super.prepare_course_move(dt);previous_point=player.position
func finish_course_move(impact:KinematicCollision3D):
	super.finish_course_move(impact)
	if not previous_point.is_finite() or previous_point.x<=HINGE.x or player.position.x>HINGE.x:return
	var p:=previous_point.lerp(player.position,inverse_lerp(previous_point.x,player.position.x,HINGE.x))
	if absf(p.z-HINGE.z)<HALF-.65 and p.y<HINGE.y-1. and p.y>HINGE.y-DEPTH+1. and hinge_released:used_ribbon=true
	elif p.z<HINGE.z-HALF-1.:used_outside=true
func crossed_free_swing_goal(from:Vector3,to:Vector3)->bool:
	return not roll_secured and not from.is_equal_approx(to) and Geometry3D.get_closest_point_to_segment(goal,from,to).distance_to(goal)<=6.9
func reset():
	super.reset();tab_loaded=false;tab_held=false;tab_clock=0.;hinge_released=false;hinge_clock=0.;hinge_fraction=0.;used_ribbon=false;used_outside=false;previous_point=Vector3.INF;apply_lid()
