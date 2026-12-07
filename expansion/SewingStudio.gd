extends "res://prototypes/PrototypeCourse.gd"
## The portrait run is an offset seam rather than a lap. A physical treadle
## shortens the projected width (not the fabric length) of an eight-pleat screen.
## Nothing moves the player, changes aim, or resets a missed swing.
const Art:=preload("res://expansion/SewingStudioArt.gd")
const ENTRY:=[
	["SelvageBobbin",Vector3(0,18.8,-23),"bobbin"],
	["EmbroiderySeat",Vector3(-6,20.3,-43.5),"loop"],
	["CeramicEye",Vector3(-21,22.8,-57.5),"eye"],
	["BindingRoller",Vector3(-28,24,-76),"roller"]]
const OUTER:=[
	["BlueGlassPin",Vector3(-44,24.8,-91),"pin"],
	["PearlGlassPin",Vector3(-49,25.6,-112),"pin"],
	["ThreadComb",Vector3(-32.5,25.5,-130),"comb"]]
const INNER:=[
	["BrassTreadle",Vector3(-21.2,24.8,-93.5),"pedal"],
	["HemmerSpool",Vector3(-11,28.7,-117.8),"bobbin"]]
const LAST:=[
	["PresserGuide",Vector3(-10.0,27.5,-137.2),"eye"],
	["ChalkClamp",Vector3(6.2,28.8,-152.5),"clamp"],
	["WindingShuttle",Vector3(26,30,-158.5),"shuttle"],
	["PearlHoop",Vector3(30.,29.0,-175.),"loop"],
	["SilkGauge",Vector3(26,26,-193),"comb"],
	["FinalBobbin",Vector3(11.5,29.5,-210.5),"bobbin"]]
const START:=Vector3(0,.38,0)
const PAPER:=Vector3(3,12,-222)
const ROOT_HINGE:=Vector3(3.2,0,-105.7)
const PLEAT_W:=3.85
const HEM_LOW:=-8.9
const HEM_HIGH:=38.
const PLEATS:=8
var folds:Array[MeshInstance3D]=[]
var treadle:MeshInstance3D
var rod:MeshInstance3D
var rod_sleeve:MeshInstance3D
var drive_arm:MeshInstance3D
var catch_pedal:=false
var dwell:=0.
var sewn:=false
var phase:=0.
var fold_fraction:=0.
var inner_cross:=false
var outer_cross:=false
var before_move_pos:=Vector3.INF
var selected_pedals:=0
var outer_pin_grabs:=0

func prototype_spec()->Dictionary:
	var pts:Array[Vector3]=[]
	for row:Array in ENTRY+OUTER+LAST:pts.append(row[1]-Vector3.UP*13.)
	pts.append(PAPER)
	return {"key":"sewing_studio","title":"Giant Sewing Studio","hint":"Tug the brass treadle to pleat the pink curtain. The blue pin rack stays open.","spawn":START,"goal":PAPER,"floor_y":-18.0,"custom_ground":true,"reach_targets":ENTRY+OUTER+INNER+LAST,"route_points":pts,"route_camera":true,"route_intro":true,"accent":Color("#b5d8d3"),"sky":Color("#dde2d4"),"floor_color":Color("#a49c90"),"gold":12600,"silver":16400}

func build_room():
	var all:Array=prototype.reach_targets
	prototype.reach_targets=[];super.build_room();prototype.reach_targets=all
	Art.workshop(self)
	for row:Array in ENTRY+OUTER+[INNER[1]]+LAST:
		var m:MeshInstance3D=Art.grip_mesh(self,row)
		if row==ENTRY[0]:
			mark_first_beam(m)
			for c in m.get_children():
				if c is Label3D:c.position=Vector3(.1,-.3,2.55)
	Art.machine(self)
	pose_pleats()

func build_finish():
	build_roll();roll.scale=Vector3.ONE*3.
	Art.pattern_weight(self,goal)

func configure_environment(e:Environment):
	e.background_mode=Environment.BG_COLOR;e.background_color=Color("#b6c3c0")
	e.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color=Color("#e6e3d6");e.ambient_light_energy=.64
	e.tonemap_mode=Environment.TONE_MAPPER_LINEAR;sunlight_energy=.36
	var window:=DirectionalLight3D.new();window.rotation_degrees=Vector3(-42,68,0);window.light_color=Color("#dcebdd");window.light_energy=.23;add_child(window)

func pose_pleats():
	if folds.is_empty() or not is_instance_valid(treadle):return
	var angle:=lerpf(.17,1.38,fold_fraction)
	var pin:=ROOT_HINGE
	for i in folds.size():
		var a:=(-angle if i%2 else angle)
		folds[i].position=pin;folds[i].rotation.y=a
		pin+=Vector3.LEFT.rotated(Vector3.UP,a)*PLEAT_W
	# Hinge and piston are connected in every pose. Arm rotation is carried
	# by its own pivot; the same visible mesh supplies the rider collider.
	treadle.rotation.x=-.23+.22*fold_fraction
	drive_arm.rotation.z=-.36+.57*fold_fraction
	var top:Vector3=drive_arm.to_global(Vector3(-3.7,0,0))
	var bottom:Vector3=treadle.to_global(Vector3(3.95,0,1.92))
	var delta:=top-bottom
	var alignment:=Basis(Quaternion(Vector3.UP,delta.normalized()))
	rod.position=bottom;rod.basis=alignment;rod_sleeve.position=top;rod_sleeve.basis=alignment

func grip(pt:Vector2,id:int):
	var held_already:=attached;super.grip(pt,id)
	if held_already or not attached:return
	catch_pedal=moving_anchor==treadle;dwell=0.
	if catch_pedal:selected_pedals+=1
	if anchor.distance_to(OUTER[1][1])<7:outer_pin_grabs+=1

func advance_swivels(dt:float):
	if mode=="play" and not waiting_for_first_shot:
		if not attached:catch_pedal=false
		if catch_pedal and not sewn and attached and shot_time>=flight and reel>.08:
			dwell+=dt
			if dwell>=.14:sewn=true;aim_message="PLEAT THE HEM!";aim_message_time=.72
		if sewn and fold_fraction<1:
			phase+=dt;fold_fraction=smoothstep(0.,.61,phase);pose_pleats()
	super.advance_swivels(dt)

func prepare_course_move(dt:float):
	super.prepare_course_move(dt);before_move_pos=player.position
func finish_course_move(hit:KinematicCollision3D):
	super.finish_course_move(hit)
	if not before_move_pos.is_finite() or before_move_pos.z<=ROOT_HINGE.z or player.position.z>ROOT_HINGE.z:return
	var p:=before_move_pos.lerp(player.position,inverse_lerp(before_move_pos.z,player.position.z,ROOT_HINGE.z))
	if p.x<ROOT_HINGE.x-PLEAT_W*PLEATS-1.:outer_cross=true
	elif p.x<ROOT_HINGE.x-2.5 and p.y>HEM_LOW and p.y<HEM_HIGH:
		var far_tip:Vector3=folds[-1].to_global(Vector3.LEFT*PLEAT_W)
		inner_cross=sewn and p.x<far_tip.x-.65

func camera_target()->Vector3:
	var regular:=super.camera_target()
	if mode!="play" or not is_instance_valid(player):return regular
	var p:Vector3=player.position
	if p.z> -60 or p.z< -132:return regular
	var w:=smoothstep(60.,74.,-p.z)*(1.-smoothstep(119.,132.,-p.z))
	var fork:Vector3=OUTER[0][1].lerp(INNER[0][1],.68)-Vector3.UP*12.
	var chosen_inner:=catch_pedal or sewn
	var chosen_pin:bool=attached and anchor.distance_to(OUTER[0][1])<7.
	var target:Vector3=(INNER[1][1] if chosen_inner else OUTER[1][1])-Vector3.UP*12.
	if not chosen_inner and not chosen_pin and p.z> -95.:
		target=OUTER[0][1].lerp(INNER[0][1],.64)-Vector3.UP*12.
	return regular.lerp(fork.lerp(target,smoothstep(78.,98.,-p.z)),w*.96)

func reset():
	super.reset();catch_pedal=false;dwell=0.;sewn=false;phase=0.;fold_fraction=0.;inner_cross=false;outer_cross=false;before_move_pos=Vector3.INF;selected_pedals=0;outer_pin_grabs=0;pose_pleats()

func crossed_free_swing_goal(a:Vector3,b:Vector3)->bool:
	return not roll_secured and not a.is_equal_approx(b) and Geometry3D.get_closest_point_to_segment(goal,a,b).distance_to(goal)<=7.45
