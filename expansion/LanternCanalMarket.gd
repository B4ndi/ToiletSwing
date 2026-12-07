extends "res://prototypes/PrototypeCourse.gd"
## The towpath loops around a real swing bridge. A catch on its winch turns
## the span into the canal; the optional bow eye is part of the moving span.
## No route drives the rider or changes any movement constant.
const Art:=preload("res://expansion/LanternCanalMarketArt.gd")
const S:=Vector3(10,4,6)
const ENTRY:=[
	["QuaysideLamp",Vector3(0,18,-24),S,"lamp"],["FruitScales",Vector3(2,21,-49),S,"scales"],
	["ArcadeHoop",Vector3(13,25,-73),S,"float"],["SpiceBasket",Vector3(33,29,-91),S,"basket"],
	["CanopySpreader",Vector3(59,32,-94),S,"yard"],["FoldingFan",Vector3(82,34,-83),S,"fan"],
	["TeaLantern",Vector3(103,32,-68),S,"lamp"],["BargeCleat",Vector3(126,30,-70),S,"cleat"],
	["PaperParasol",Vector3(145,33,-89),S,"fan"],["SplitWeighbeam",Vector3(156,28,-113),S,"scales"]]
const TOWPATH:=[
	["HighWharfLamp",Vector3(178,30,-130),S,"lamp"],["SaffronScale",Vector3(196,29,-151),S,"scales"],
	["LanternLoft",Vector3(198,28,-176),S,"basket"],["SailBrace",Vector3(181,30,-198),S,"yard"],
	["CommonsCleat",Vector3(157,24,-209),S,"cleat"]]
const PIER:=Vector3(121,-8,-164)
const EYE:=Vector3(29,33,0)
const DRAW:=[
	["BridgeWinch",Vector3(158,26,-137),S,"winch"],["BridgeEye",PIER+EYE,S,"eye"],
	["CopperFloat",Vector3(141,24,-189),S,"float"]]
const RECOVERY:=["MarketBell",Vector3(175,27,-155),S,"bell"]
const EXIT:=[
	["TowropeFork",Vector3(133,24,-212),S,"cleat"],["TeaBoatLamp",Vector3(111,25,-225),S,"lamp"],
	["RiceMeasure",Vector3(91,22,-242),S,"basket"],["EelNetRing",Vector3(84,20,-267),S,"float"],
	["FerryBell",Vector3(90,19,-290),S,"bell"],["FruitBargeYard",Vector3(78,20,-311),S,"yard"],
	["CopperKettle",Vector3(56,28,-323),S,"lamp"],["CanalScales",Vector3(34,21,-326),S,"scales"],
	["HarbourPennant",Vector3(16,21,-339),S,"fan"],["NightFerryCleat",Vector3(4,20,-361),S,"cleat"]]
const PAPER:=Vector3(-4.5,10.0,-379.5)
const MOORING:=["FerryMooringEye",Vector3(-4.5,24.,-378.),S,"float"]
const WATER_Y:=-14.0
var bridge:Node3D
var eye:MeshInstance3D
var winch_drum:Node3D
var unlocked:=false
var fraction:=0.
var eye_grabs:=0
var high_passes:=0
var crank_taps:=0
var took_recovery:=false
var catch_signal:Node3D
func prototype_spec()->Dictionary:
	var line:Array=[]
	for r:Array in ENTRY+TOWPATH+EXIT:line.append(r[1]-Vector3.UP*14)
	return {"key":"lantern_canal_market","title":"Lantern Canal Market","hint":"Follow the lanterns around the market, or catch the brass winch and swing from the turning bridge's bow.","goal":PAPER,"floor_y":-28.,"custom_ground":true,"route_points":line,"route_intro":true,"route_camera":true,"reach_targets":ENTRY+TOWPATH+DRAW+[RECOVERY]+EXIT+[MOORING],"accent":Color("#eba59a"),"sky":Color("#c7a5ad"),"gold":31000,"silver":42000}
func build_room():
	var rows:Array=prototype.reach_targets
	prototype.reach_targets=[];super.build_room();prototype.reach_targets=rows
	Art.canal(self);Art.market(self)
	for r:Array in rows:
		if r[0]=="BridgeEye":continue
		var m:=Art.grip_mesh(self,r)
		if r[0]=="QuaysideLamp":mark_first_beam(m)
	Art.bridge(self);align_bridge(0.)
func configure_environment(env:Environment):
	env.background_mode=Environment.BG_COLOR;env.background_color=Color("#d8a7ab")
	env.ambient_light_color=Color("#e7deea");env.ambient_light_energy=.72
	env.tonemap_mode=Environment.TONE_MAPPER_LINEAR
	sunlight_energy=.43
	var twilight:=DirectionalLight3D.new();twilight.rotation_degrees=Vector3(-29,92,0)
	twilight.light_color=Color("#ffdac1");twilight.light_energy=.28;add_child(twilight)
func _ready():
	super._ready();player.collision_mask|=Art.L
func build_finish():
	build_roll();roll.scale=Vector3.ONE*3.;Art.finish(self)
func align_bridge(f:float):
	fraction=clampf(f,0.,1.)
	if is_instance_valid(bridge):bridge.rotation.y=lerpf(1.49,0.,smoothstep(0.,1.,fraction))
	if is_instance_valid(winch_drum):winch_drum.rotation.x=fraction*TAU*1.1
	if is_instance_valid(catch_signal):catch_signal.rotation.z=lerpf(-.86,0.,smoothstep(0.,1.,fraction))
func bow_position()->Vector3:return eye.global_position if is_instance_valid(eye) else PIER+EYE
func advance_swivels(dt:float):
	if mode=="play" and unlocked and fraction<1:align_bridge(fraction+dt*1.40)
	super.advance_swivels(dt)
func grip(pt:Vector2,id:int):
	var used:=attached;super.grip(pt,id)
	if used or not attached:return
	if moving_anchor==bridge:eye_grabs+=1;aim_message="MIND THE GAP!";aim_message_time=.7
	elif anchor.distance_to(DRAW[0][1])<6.2:
		crank_taps+=1;unlocked=true;aim_message="BRIDGE TURNING";aim_message_time=.72
	elif anchor.distance_to(TOWPATH[2][1])<7.:high_passes+=1
	elif anchor.distance_to(RECOVERY[1])<6.6:took_recovery=true
func reset():
	super.reset();unlocked=false;took_recovery=false;eye_grabs=0;high_passes=0;crank_taps=0;align_bridge(0.)
func camera_target()->Vector3:
	var out:=super.camera_target()
	if mode!="play" or took_recovery or not is_instance_valid(player):return out
	var p:=player.position
	if p.z> -97. or p.z< -218. or p.x<121 or p.x>194:return out
	var blend:=smoothstep(97.,127.,-p.z)*(1.-smoothstep(188.,218.,-p.z))
	var weight:=.70 if not unlocked else .98*(1.-smoothstep(166.,182.,p.x))
	var c:Vector3=Vector3(161,p.y+3.,p.z-23.)
	if p.z< -142.:c=c.lerp(DRAW[2][1]-Vector3.UP*14,smoothstep(142.,170.,-p.z))
	if unlocked and eye_grabs==0 and p.z> -175.:
		c=bow_position()-Vector3.UP*12.
	return out.lerp(c,blend*weight)
func crossed_free_swing_goal(a:Vector3,b:Vector3)->bool:
	return not roll_secured and not a.is_equal_approx(b) and Geometry3D.get_closest_point_to_segment(goal,a,b).distance_to(goal)<7.4
