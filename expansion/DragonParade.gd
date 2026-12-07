extends "res://prototypes/PrototypeCourse.gd"
## Two linked lanterns bring a physical moon into the inner line. The game
## still makes every release and recatch with the ordinary plunger and rope.
const Art:=preload("res://expansion/DragonParadeArt.gd")
const ENTRY:=[
	["PeachLantern",Vector3(0,18.6,-22),"peach"],
	["PaintedFan",Vector3(7.,21.2,-41.5),"fan"],
	["DrumHandle",Vector3(24.,21.,-58.5),"drum"],
	["WillowCage",Vector3(25.,24.5,-76.7),"pagoda"],
	["CloudHook",Vector3(14.,24.6,-96.),"cloud"]]
const BANNERS:=[
	["IndigoTassel",Vector3(-4.8,25.3,-115.),"banner"],
	["PaperPlum",Vector3(-26.,26.8,-133.),"plum"],
	["AzureBell",Vector3(-31.,23.9,-156.),"pagoda"],
	["WhiteKnot",Vector3(-28.,24.7,-176.),"cloud"]]
const FORK:=[
	["WishLantern",Vector3(5.0,27.8,-117.2),"wish"],
	["DragonMoon",Vector3(-11.9,24.3,-142.5),"moon"],
	["DragonJawLoop",Vector3(-12.5,24.8,-164.5),"jaw"]]
const FINISH:=[
	["DragonTailKnot",Vector3(-14.8,26.2,-192.),"cloud"],
	["CeladonGateFan",Vector3(3.8,29.,-211.),"fan"],
	["WhiteLotus",Vector3(22.5,26.6,-227.2),"plum"],
	["GoldBell",Vector3(36.9,26.3,-248.5),"pagoda"],
	["HingedSign",Vector3(32.1,29.4,-268.),"banner"],
	["FirecrackerCollar",Vector3(14.4,28.2,-284.),"drum"],
	["OverShopDoorMoon",Vector3(-6.8,27.4,-307.),"moon"],
	["ThunderCloud",Vector3(-18.6,27.2,-328.),"cloud"]]
const SPAWN:=Vector3(0,.38,0)
const PAPER:=Vector3(-31,12,-339)
const FLOOR_Y:=-19.5
const MOON_PIVOT:=Vector3(-7.5,41.,-142.5)
const WISH_PIVOT:=Vector3(5.0,38.8,-117.2)
const MOON_ARM:=15.9
const WISH_ARM:=11.
var wish_arm:Node3D
var moon_arm:Node3D
var moon:MeshInstance3D
var wish:MeshInstance3D
var moon_line:MeshInstance3D
var wish_line:MeshInstance3D
var wish_grips:=0
var moon_grips:=0
var banner_grips:=0
var wait_pull:=0.
var opened:=false
var phase:=0.
var opened_catch:=false
var latch_count:=0

func prototype_spec()->Dictionary:
	var points:Array[Vector3]=[]
	for row:Array in ENTRY+BANNERS+FINISH:points.append(row[1]-Vector3.UP*12.)
	return {"key":"dragon_parade","title":"Night Dragon Parade","hint":"Tug the scarlet wish lantern, then catch the gold moon. Indigo banners mark the regular line.","spawn":SPAWN,"goal":PAPER,"floor_y":FLOOR_Y,"custom_ground":true,"reach_targets":[],"route_points":points,"route_camera":true,"route_intro":true,"accent":Color("#ebbe92"),"sky":Color("#252a51"),"floor_color":Color("#565970"),"gold":18550,"silver":23200}

func build_room():
	super.build_room()
	Art.street(self)
	for row:Array in ENTRY+BANNERS+[FORK[2]]+FINISH:
		var m:=Art.mount_grip(self,row)
		if row==ENTRY[0]:
			mark_first_beam(m)
			for c in m.get_children():
				if c is Label3D:c.position=Vector3(0.,-.7,2.75)
	Art.relay(self)
	pose_relay()

func build_finish():
	build_roll();roll.scale=Vector3.ONE*3.
	Art.prize_float(self)

func configure_environment(e:Environment):
	e.background_mode=Environment.BG_COLOR;e.background_color=Color("#23294b")
	e.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color=Color("#a6abdc");e.ambient_light_energy=.79
	e.tonemap_mode=Environment.TONE_MAPPER_LINEAR;sunlight_energy=.43
	var fill:=DirectionalLight3D.new();fill.rotation_degrees=Vector3(-32,42,0);fill.light_color=Color("#ffc6a2");fill.light_energy=.36;add_child(fill)

func pose_relay():
	if not is_instance_valid(wish_arm) or not is_instance_valid(moon_arm):return
	# Suspended extension lines and lantern centers ride one transform.
	wish_arm.rotation.x=lerpf(0.,.14,phase)
	moon_arm.rotation.z=lerpf(.84,-.285,phase)

func grip(pt:Vector2,id:int):
	var held:=attached;super.grip(pt,id)
	if held or not attached:return
	wait_pull=0.
	if moving_anchor==wish:wish_grips+=1
	if moving_anchor==moon:
		moon_grips+=1;opened_catch=opened and phase>.71
	if anchor.distance_to(BANNERS[0][1])<6.:banner_grips+=1

func advance_swivels(dt:float):
	if mode=="play" and not waiting_for_first_shot:
		if not opened and attached and moving_anchor==wish and shot_time>=flight and reel>.10:
			wait_pull+=dt
			if wait_pull>.12:
				opened=true;latch_count+=1
				aim_message="THE DRAGON BOWS!";aim_message_time=.74
		if opened and phase<1.:
			phase=minf(phase+dt/.72,1.);pose_relay()
	super.advance_swivels(dt)

func camera_target()->Vector3:
	var regular:=super.camera_target()
	if mode!="play" or not is_instance_valid(player):return regular
	var z:float=-player.position.z
	var weight:=smoothstep(73.,91.,z)*(1.-smoothstep(165.,187.,z))
	if weight<.001:return regular
	var upcoming:Vector3=BANNERS[0][1].lerp(FORK[0][1],.55)-Vector3.UP*10.5
	if wish_grips or opened:
		upcoming=wish.global_position.lerp(moon.global_position,smoothstep(102.,131.,z))-Vector3.UP*11.
		upcoming=upcoming.lerp(FORK[2][1]-Vector3.UP*13.,smoothstep(132.,158.,z))
	elif banner_grips or z>120:
		upcoming=BANNERS[1][1].lerp(BANNERS[2][1],smoothstep(127.,152.,z))-Vector3.UP*12.
	return regular.lerp(upcoming,weight*.97)

func reset():
	super.reset()
	wish_grips=0;moon_grips=0;banner_grips=0;wait_pull=0.;opened=false;phase=0.;opened_catch=false;latch_count=0;pose_relay()

func crossed_free_swing_goal(a:Vector3,b:Vector3)->bool:
	return not roll_secured and not a.is_equal_approx(b) and Geometry3D.get_closest_point_to_segment(goal,a,b).distance_to(goal)<=7.45
