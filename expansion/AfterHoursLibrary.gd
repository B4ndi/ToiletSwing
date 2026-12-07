extends "res://prototypes/PrototypeCourse.gd"
## Circulation desk → east reading gallery → roof archive. The date grip
## indexes a pair of horizontal sorter jaws. No velocity, rope or input
## values are altered: crossing the opening is the player's own swing.
const Art:=preload("res://expansion/AfterHoursLibraryArt.gd")
const S:=Vector3(10,4,5)
const ENTRY:=[
	["DeskLamp",Vector3(0,18,-23),S,"lamp"],["CatalogPull",Vector3(2,20,-47),S,"handle"],
	["RollingLadder",Vector3(10,23,-73),S,"ladder"],["MapPress",Vector3(28,27,-91),S,"press"],
	["ReadingHalo",Vector3(52,30,-100),S,"lamp"],["FolioRest",Vector3(78,33,-97),S,"book"],
	["AtlasLatch",Vector3(100,36,-85),S,"handle"],["BalconySpindle",Vector3(117,40,-64),S,"spindle"],
	["EastLamp",Vector3(121,44,-40),S,"lamp"],["OakBookstand",Vector3(113,48,-16),S,"book"],
	["IndexLadder",Vector3(96,51,4),S,"ladder"]]
const OUTER:=[
	["MezzanineLamp",Vector3(81,54,26),S,"lamp"],["CatalogPress",Vector3(59,57,42),S,"press"],
	["UpperBaluster",Vector3(33,60,39),S,"spindle"],["BinderyCradle",Vector3(13,63,24),S,"book"]]
const SORTER:=[
	["DateHandle",Vector3(76,54,8),S,"stamp"],["InfeedRoller",Vector3(47,57,7),S,"roller"],
	["FilingFork",Vector3(20,60,9),S,"fork"]]
const BYPASS:=["BrassHandrail",Vector3(66,54,30),S,"spindle"]
const ARCHIVE:=[
	["ReadingRail",Vector3(-6,64,7),S,"handle"],["LadderCrown",Vector3(-31,67,1),S,"ladder"],
	["StacksLamp",Vector3(-49,71,-18),S,"lamp"],["WestBookstand",Vector3(-57,73,-45),S,"book"],
	["ArchiveSpindle",Vector3(-49,76,-71),S,"spindle"],["RoofHinge",Vector3(-32,77,-91),S,"handle"],
	["LanternLamp",Vector3(-8,76,-102),S,"lamp"],["ReturnPress",Vector3(14,76,-105),S,"press"]]
const PAPER:=Vector3(33,60,-107)
const SLOT:=Vector3(61,39.5,7.25)
const HALF_SLOT:=Vector2(10.8,10.5) # z, y; visible opening matches collision.
var jaws:Array[Node3D]=[]
var date_wheel:Node3D
var receipt:Node3D
var indexed:=false
var stamped:=false
var gallery_visits:=0
var slot_fraction:=0.0
func prototype_spec()->Dictionary:
	var line:Array=[]
	for r:Array in ENTRY+OUTER+ARCHIVE:line.append(r[1]-Vector3.UP*14)
	return {"key":"after_hours_library","title":"After-Hours Library","hint":"Climb the green reading lamps, or pull the amber date handle and file yourself through the book return.","spawn":Vector3(0,.38,0),"goal":PAPER,"floor_y":-22.,"custom_ground":true,"route_points":line,"route_intro":true,"route_camera":true,"reach_targets":ENTRY+OUTER+SORTER+[BYPASS]+ARCHIVE,"accent":Color("#9dbf9f"),"sky":Color("#d9cbb3"),"gold":31500,"silver":40000}
func build_room():
	var rows:Array=prototype.reach_targets
	prototype.reach_targets=[]
	super.build_room()
	prototype.reach_targets=rows
	Art.decorate(self)
	for row:Array in rows:
		var f:MeshInstance3D=Art.station(self,row)
		if row[0]=="DeskLamp":mark_first_beam(f)
	Art.sorter(self)
func build_finish():
	build_roll();roll.scale=Vector3.ONE*3.
	Art.roof_desk(self)
func configure_environment(e:Environment):
	e.background_mode=Environment.BG_COLOR;e.background_color=Color("#d3d2be")
	e.ambient_light_color=Color("#f1ead8");e.ambient_light_energy=.73
	e.tonemap_mode=Environment.TONE_MAPPER_LINEAR
	sunlight_energy=.40
	var rim:=DirectionalLight3D.new()
	rim.rotation_degrees=Vector3(-43,108,0);rim.light_color=Color("#e1efeb");rim.light_energy=.16;add_child(rim)
func set_slot(f:float):
	slot_fraction=clampf(f,0.,1.)
	var ease:=smoothstep(0.,1.,slot_fraction)
	for i in jaws.size():
		jaws[i].position=SLOT+Vector3.BACK*(1.0 if i else -1.)*(HALF_SLOT.x*.5+(HALF_SLOT.x+.35)*ease)
	if is_instance_valid(date_wheel):date_wheel.rotation.x=ease*PI*.5
	if is_instance_valid(receipt):receipt.visible=stamped
func grip(point:Vector2,id:int):
	var was:=attached
	super.grip(point,id)
	if was or not attached:return
	if anchor.distance_to(SORTER[0][1])<7 and not indexed:
		indexed=true;aim_message="RETURN SLOT OPEN";aim_message_time=.95
	if anchor.distance_to(OUTER[1][1])<7:gallery_visits+=1
func _physics_process(dt:float):
	var tracking:=mode=="play" and not roll_secured and not waiting_for_first_shot
	var a:=player.position
	if tracking and indexed and slot_fraction<1.:set_slot(slot_fraction+dt*2.85)
	super._physics_process(dt)
	if tracking and mode=="play" and indexed and not stamped and slot_fraction>.88:
		var b:=player.position
		if a.x>SLOT.x and b.x<=SLOT.x:
			var q:=a.lerp(b,inverse_lerp(a.x,b.x,SLOT.x))-SLOT
			if absf(q.y)<HALF_SLOT.y and absf(q.z)<HALF_SLOT.x:
				stamped=true
				set_slot(slot_fraction)
				aim_message="RETURNED ON TIME!";aim_message_time=1.05
func reset():
	super.reset();indexed=false;stamped=false;gallery_visits=0;set_slot(0.)
func camera_target()->Vector3:
	# Chord and rim occupy the same X range but look toward separate grips.
	# Only the local visual wayfinder branches; common chase physics are intact.
	var result:=super.camera_target()
	if not indexed or not is_instance_valid(player) or mode!="play":return result
	var p:=player.position
	if p.x<2.0 or p.x>87 or p.y<20. or p.z< -8. or p.z>32.:return result
	var t:=smoothstep(2.,19.,p.x)*(1.-smoothstep(73.,87.,p.x))*(1.-smoothstep(15.,31.,p.z))
	return result.lerp(Vector3(p.x-24.,p.y+3.,8.),t*.95)
func crossed_free_swing_goal(a:Vector3,b:Vector3)->bool:
	return not roll_secured and not a.is_equal_approx(b) and Geometry3D.get_closest_point_to_segment(goal,a,b).distance_to(goal)<7.4
