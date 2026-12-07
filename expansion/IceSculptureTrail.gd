extends "res://prototypes/PrototypeCourse.gd"
## Work gradually downhill through the sculpture gardens. The silver object
## the player can brake is the sculpture itself: only the openings move.
## The bypass does not slow, grab, carry or propel Shitter.
const Art:=preload("res://expansion/IceSculptureTrailArt.gd")
const SIZE:=Vector3(10.3,4.1,5.2)
const START:=Vector3(0,31.38,0)
const PAPER:=Vector3(80,5.6,-55)
const PEDESTAL_DROP:=5.64
const ENTRY:=[
	["WelcomeTongs",Vector3(0,49,-24),SIZE,"tongs"],
	["CutterFork",Vector3(-5,47,-50),SIZE,"fork"],
	["FeatherCaliper",Vector3(-16,43,-76),SIZE,"caliper"],
	["FinClamp",Vector3(-31,39,-102),SIZE,"clamp"],
	["BlueChisel",Vector3(-42,34,-131),SIZE,"chisel"],
	["CraneTongs",Vector3(-45,29,-161),SIZE,"tongs"],
	["CarouselLookout",Vector3(-36,24,-190),SIZE,"fork"],
]
const RIM:=[
	["NorthCaliper",Vector3(-42,22,-222),SIZE,"caliper"],
	["DoveClamp",Vector3(-36,19,-252),SIZE,"clamp"],
	["AuroraChisel",Vector3(-17,16,-274),SIZE,"chisel"],
	["FestivalFork",Vector3(11,15,-285),SIZE,"fork"],
	["CrackleTongs",Vector3(40,13,-281),SIZE,"tongs"],
	["FarCaliper",Vector3(65,14,-268),SIZE,"caliper"],
	["HareClamp",Vector3(83,15,-245),SIZE,"clamp"],
]
const CUT:=[
	["PlinthBrake",Vector3(-12,23,-211),SIZE,"brake"],
	["LensFork",Vector3(13,17,-228),SIZE,"fork"],
	["KnotTongs",Vector3(49,13,-237),SIZE,"tongs"],
	["GrooveCaliper",Vector3(71,15,-235),SIZE,"caliper"],
]
const HOME:=[
	["SharedHoist",Vector3(89,16,-222),SIZE,"tongs"],
	["HareChisel",Vector3(87,15,-195),SIZE,"chisel"],
	["BlueCaliper",Vector3(76,15,-171),SIZE,"caliper"],
	["IceDancerFork",Vector3(57,16,-152),SIZE,"fork"],
	["ArcClamp",Vector3(31,14,-140),SIZE,"clamp"],
	["TaperTongs",Vector3(11,14,-120),SIZE,"tongs"],
	["ReturnFork",Vector3(8,17,-94),SIZE,"fork"],
	["WarmChisel",Vector3(25,17,-71),SIZE,"chisel"],
	["FinalClamp",Vector3(49,17,-54),SIZE,"clamp"],
]
const LOOP_CENTER:=[Vector3(26,0,-233),Vector3(38,-1,-236)]
const LOOP_TURN:=[1.46,-1.39]
const LOOP_R:=Vector2(16.8,17.6)
const TURN_TIME:=.84
var rotors:Array[Node3D]=[]
var brake_lever:Node3D
var brake_signal:MeshInstance3D
var brake_pressed:=false
var locked:=false
var brake_age:=0.
var wind_age:=0.
var aligned_angles:=PackedFloat32Array()
var rim_hits:=0
var brake_hits:=0
var cut_hits:=0
var sights:=0
var old_position:=Vector3.INF
var through:Array[Vector3]=[]
var cue:Node
var latest_impact:=""

func prototype_spec()->Dictionary:
	var spine:Array[Vector3]=[]
	for row:Array in ENTRY+RIM+HOME:spine.append(row[1]-Vector3.UP*13.)
	return {"key":"ice_sculpture_trail","title":"Ice Sculpture Trail","hint":"Follow the blue clamps downhill. Or hold the brass brake, then swing through the two aligned ice windows.",
		"spawn":START,"goal":PAPER,"floor_y":-40.,"custom_ground":true,"reach_targets":ENTRY+RIM+HOME,"route_points":spine,
		"route_camera":true,"route_intro":true,"accent":Color("#a7dce7"),"sky":Color("#a7bacd"),"floor_color":Color("#d0e3e5"),"gold":28500,"silver":36000}

func configure_environment(env:Environment):
	var sky:=Sky.new();var grad:=ProceduralSkyMaterial.new()
	grad.sky_top_color=Color("#56778e");grad.sky_horizon_color=Color("#f5c9be");grad.sky_curve=.13
	grad.ground_horizon_color=Color("#ecbbc0");grad.ground_bottom_color=Color("#6c89a1");grad.sun_angle_max=0.
	sky.sky_material=grad;env.sky=sky;env.background_mode=Environment.BG_SKY
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR;env.ambient_light_color=Color("#cadae9");env.ambient_light_energy=.65
	env.tonemap_mode=Environment.TONE_MAPPER_LINEAR;sunlight_energy=.39
	var sweep:=DirectionalLight3D.new();sweep.light_color=Color("#ffdfd0");sweep.light_energy=.26
	sweep.rotation_degrees=Vector3(-32,128,0);add_child(sweep)

func opening_floor():Art.start_plinth(self)
func build_finish():
	build_roll();roll.scale=Vector3.ONE*3.
	Art.finish_plinth(self)

func collect_roll():
	super.collect_roll()
	touchdown_at=goal-Vector3.UP*(PEDESTAL_DROP-.37)

func build_room():
	var rows:Array=prototype.reach_targets
	prototype.reach_targets=[]
	super.build_room()
	prototype.reach_targets=rows
	Art.build(self)
	cue=preload("res://prototypes/SignatureCue.gd").install(self,&"bell")
	_update_loom()

func grip(at:Vector2,id:int):
	var was:=attached
	super.grip(at,id)
	if was or not attached:return
	var material_hit:=surface_hit(anchor+contact_normal*.46,anchor-contact_normal*.27,1)
	if material_hit.is_empty():return
	var piece:String=material_hit.collider.get_parent().name
	if piece=="PlinthBrake":
		brake_hits+=1
		if not brake_pressed:
			brake_pressed=true;aligned_angles.clear()
			for rotor in rotors:aligned_angles.append(rotor.rotation.y)
			aim_message="PLINTH 03  ·  ALIGNING";aim_message_time=1.1
	for row:Array in RIM:
		if row[0]==piece:rim_hits+=1;return
	for row:Array in CUT:
		if row[0]==piece:cut_hits+=1;return

func advance_swivels(dt:float):
	if mode=="play" and not waiting_for_first_shot and not locked:
		wind_age+=dt
		if brake_pressed:
			brake_age=minf(brake_age+dt,TURN_TIME)
			if brake_age>=TURN_TIME:
				locked=true;aim_message="WINDOWS ALIGNED";aim_message_time=.85
		_update_loom()
	super.advance_swivels(dt)

func _update_loom():
	for i:int in rotors.size():
		var a:float=LOOP_TURN[i]+sin(wind_age*.61)*(.19 if i==0 else -.21)
		if brake_pressed:
			a=lerpf(aligned_angles[i],0.,smoothstep(0.,TURN_TIME,brake_age))
		rotors[i].rotation.y=a
	if is_instance_valid(brake_lever):
		brake_lever.rotation.z=-.57*smoothstep(0.,TURN_TIME,brake_age)
	if is_instance_valid(brake_signal):
		var lamp:StandardMaterial3D=brake_signal.material_override
		var shade:=Color("#a0e4d3") if locked else Color("#f7b865")
		lamp.albedo_color=shade;lamp.emission=shade.darkened(.23);lamp.emission_energy_multiplier=.55

func prepare_course_move(dt:float):
	super.prepare_course_move(dt);old_position=player.position

func finish_course_move(impact:KinematicCollision3D):
	super.finish_course_move(impact)
	if is_instance_valid(impact):latest_impact=String(impact.get_collider().get_parent().name)
	if not locked or sights>=LOOP_CENTER.size() or old_position==Vector3.INF or not is_instance_valid(player) or mode!="play":return
	var p:Vector3=player.position;var c:Vector3=LOOP_CENTER[sights]
	if old_position.x>=c.x or p.x<c.x:return
	var across:Vector3=old_position.lerp(p,inverse_lerp(old_position.x,p.x,c.x))
	var inset:=Vector2((across.z-c.z)/(LOOP_R.x-2.0),(across.y-c.y)/(LOOP_R.y-2.0))
	if inset.length_squared()>=1.:return
	through.append(across)
	sights+=1
	aim_message="FIRST WINDOW" if sights==1 else "ICE KNOT THROUGH!"
	aim_message_time=.82 if sights==1 else 1.
	if sights==2 and is_instance_valid(cue):cue.fire()

func camera_target()->Vector3:
	var standard:=super.camera_target()
	if not is_instance_valid(player) or mode!="play":return standard
	var p:Vector3=player.position
	# A small look-ahead down the branch, not a camera rig or physical guide.
	if p.z> -188. or p.z< -282. or p.x>77. or p.x< -47.:return standard
	var enter:=smoothstep(183.,203.,-p.z)
	var exit:=1.-smoothstep(57.,77.,p.x)
	var committed:=smoothstep(-20.,2.,p.x)*(1.-smoothstep(239.,261.,-p.z))
	var watch:=Vector3(-15.,p.y+3.,-223.).lerp(Vector3(minf(p.x+34.,83.),p.y+3.,-233.),committed)
	return standard.lerp(watch,enter*exit*(.38 if committed<.18 else .71))

func reset():
	super.reset()
	brake_pressed=false;locked=false;brake_age=0.;wind_age=0.;aligned_angles.clear()
	sights=0;through.clear();old_position=Vector3.INF;brake_hits=0;rim_hits=0;cut_hits=0
	_update_loom()
	if is_instance_valid(cue):cue.stop()
	latest_impact=""

func crossed_free_swing_goal(a:Vector3,b:Vector3)->bool:
	return not roll_secured and not a.is_equal_approx(b) and Geometry3D.get_closest_point_to_segment(goal,a,b).distance_to(goal)<=7.1
