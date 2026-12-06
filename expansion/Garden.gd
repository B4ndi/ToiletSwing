extends "res://prototypes/PrototypeCourse.gd"
## The low arrival and upper return cross over the same propagation benches.
## The roof opening is a real (optional) route decision, not a speed pickup.
const Art := preload("res://expansion/ClayGlassArt.gd")
const REED := Color("#659b74")
const ENTRY := [
	["SeedCanopy",Vector3(0,19,-26),Vector3(12,1.6,8)],
	["HerbShelf",Vector3(-13,21,-51),Vector3(12,1.6,8)],
	["FernBasket",Vector3(-21,22,-77),Vector3(12,1.6,8)],
	["ColdFrame",Vector3(-11,19,-102),Vector3(11,1.6,8)],
	["MistingRail",Vector3(10,20,-123),Vector3(12,1.6,8)],
	["TrellisHook",Vector3(33,22,-141),Vector3(12,1.6,8)],
	["PottingBay",Vector3(57,26,-155),Vector3(12,1.6,8)],
	["OrchidGate",Vector3(82,30,-151),Vector3(12,1.6,8)],
	["CanopyTie",Vector3(100,35,-132),Vector3(12,1.6,8)],
	["PalmCrown",Vector3(104,39,-106),Vector3(12,1.6,8)],
	["HoseReel",Vector3(91,43,-83),Vector3(12,1.6,8)],
	["RidgeGirder",Vector3(67,46,-72),Vector3(12,1.6,8)],
	["FerneryRim",Vector3(42,47,-77),Vector3(12,1.6,8)],
	["RoofFork",Vector3(24,47,-96),Vector3(12,1.6,8)],
]
const RIM := [
	["RidgeBracket",Vector3(4,49,-115),Vector3(12,1.6,8)],
	["GutterEave",Vector3(-19,49,-134),Vector3(12,1.6,8)],
	["WeatherVane",Vector3(-37,46,-155),Vector3(12,1.6,8)]]
const VENT := [
	["LouverBrace",Vector3(22,36,-124),Vector3(10.8,1.6,8)],
	["BasketRail",Vector3(8,27,-147),Vector3(10.8,1.6,8)],
	["NurseryTruss",Vector3(-13,31,-167),Vector3(11,1.6,8)]]
const HOME := [
	["GlasshouseDoor",Vector3(-32,34,-187),Vector3(12,1.6,8)],
	["RoseArch",Vector3(-47,29,-210),Vector3(12,1.6,8)]]
const ROLL := Vector3(-52,17,-225)
const VENT_CENTER := Vector3(20,22,-117)
var through_vent:=false
var upper_walk:=false
var vent_leaves: Node3D
var bloom_time:=0.
func prototype_spec() -> Dictionary:
	var points:Array=[]
	for r in ENTRY+RIM+HOME:points.append(r[1]-Vector3.UP*15)
	return {"key":"garden","title":"Garden Centre","hint":"Loop above the nursery. Stay on the sunlit rim or drop through the open greenhouse skylight.","goal":ROLL,
		"route_points":points,"route_camera":true,"route_intro":true,"custom_ground":true,"floor_y":-25.,
		"reach_targets":ENTRY+RIM+HOME,"sky":Color("#c3d9ce"),"accent":REED,"gold":26000,"silver":34800}
func configure_environment(env: Environment):
	super.configure_environment(env)
	env.ambient_light_color=Color("#dceade");env.ambient_light_energy=.51;sunlight_energy=.58
func build_room():
	super.build_room()
	for r in VENT:
		var k:=box(r[1],r[2],Color("#d8b76f"),"fixture")
		k.name=r[0]
	vent_leaves=Art.green(self)
func reset():
	super.reset();through_vent=false;upper_walk=false;bloom_time=0
	if is_instance_valid(vent_leaves):vent_leaves.hide()
func _physics_process(dt: float):
	var track:=mode=="play" and not waiting_for_first_shot and not roll_secured
	var a:=player.position
	super._physics_process(dt)
	if not track:return
	if player.position.x>84 and player.position.y>9:upper_walk=true
	if upper_walk and not through_vent and crosses_skylight(a,player.position):
		through_vent=true;bloom_time=1.
		aim_message="INTO THE GLASSHOUSE";aim_message_time=.8
		vent_leaves.show()
	if bloom_time>0:
		bloom_time=maxf(0,bloom_time-dt)
		vent_leaves.rotation.y=(1.-bloom_time)*2.1
		vent_leaves.position.y=VENT_CENTER.y+1.8*(1.-bloom_time)
		if bloom_time<=0:vent_leaves.hide()
func crosses_skylight(a:Vector3,b:Vector3)->bool:
	var da:=a.y-(VENT_CENTER.y+(a.z-VENT_CENTER.z)*-.13)
	var db:=b.y-(VENT_CENTER.y+(b.z-VENT_CENTER.z)*-.13)
	if da<0 or db>=0 or da-db<.00001:return false
	var q:=a.lerp(b,da/(da-db))-VENT_CENTER
	return absf(q.x)<11 and absf(q.z)<17.5
func camera_target() -> Vector3:
	var out:=super.camera_target()
	if mode!="play" or not upper_walk:return out
	var p:=player.position
	if p.x<32 and p.x> -17 and p.z< -98 and p.z> -165:
		var w:=smoothstep(98,118,-p.z)*(1.-smoothstep(148,165,-p.z))*smoothstep(-14,8,p.x)
		out=out.lerp(Vector3(p.x-7,p.y-4,p.z-25),w*.77)
	return out
func crossed_free_swing_goal(a:Vector3,b:Vector3)->bool:
	return not roll_secured and not a.is_equal_approx(b) and Geometry3D.get_closest_point_to_segment(ROLL,a,b).distance_to(ROLL)<7.75
