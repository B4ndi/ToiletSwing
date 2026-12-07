extends "res://prototypes/PrototypeCourse.gd"
## Giant omakase: follow the counter's covered dish return or cut across the
## serving board when the chef physically lifts the maki. No forced transport.
const Kitchen := preload("res://expansion/SushiCounterArt.gd")
const ENTRY := [
	["NorenBell", Vector3(0,19,-24),"lantern"],
	["FirstOrder",Vector3(-6,21,-50),"clip"],
	["TeaWhisk",Vector3(-9,22,-80),"whisk"],
	["BreamLantern",Vector3(-1,23,-107),"lantern"],
	["CarvingRack",Vector3(13,25,-133),"paddle"],
	["SalmonTicket",Vector3(35,25,-151),"clip"],
	["RadishShade",Vector3(62,26,-162),"lantern"],
	["CounterBell",Vector3(91,26,-167),"bell"],
]
const OUTSIDE := [
	["UnderShelfCup",Vector3(111,21,-151),"cup"],
	["RicePaddle",Vector3(141,21,-157.5),"paddle"],
	["CobaltSaucer",Vector3(157,23,-169),"cup"],
]
const CUT := [
	["ChefOrder",Vector3(121,29,-173),"clip"],
	["WasabiShade",Vector3(151,27,-182),"lantern"],
]
const HOME := [
	["OrderPeg",Vector3(176,26,-193),"bell"],
	["GingerStrainer",Vector3(192,25,-217),"whisk"],
	["BonitoLantern",Vector3(193,24,-244),"lantern"],
	["NoriTag",Vector3(179,28,-264),"clip"],
	["RiceServer",Vector3(154,25,-279),"paddle"],
	["TunaBowl",Vector3(124,25,-281),"cup"],
	["YuzuWhisk",Vector3(98,23,-290),"whisk"],
	["ClosingLantern",Vector3(75,23,-308),"lantern"],
	["Receipt",Vector3(61,22,-334),"clip"],
	["LastBell",Vector3(57,20,-360),"bell"],
]
const PAPER:=Vector3(53,4.2,-388)
## The entire nigiri workstation moves as one piece: the moving collision is
## literally cooked from the same faces as the lacquered sticks and nori.
const STATION:=Vector3(139,-9.06,-176.45)
const SHOULDER:=Vector3(177.8,69.3,-217.0)
const PERIOD:=3.4
const PHASE:=0.15
var service_time:=0.0
var order_hand:MeshInstance3D
var sleeve:StaticBody3D
var sleeve_mesh:MeshInstance3D
var sleeve_shape:CylinderShape3D
var crossing_lift:=-1.0
var crossing_height:=0.0
var tool_seen:=false
var hand_clearances:=0
var outer_clearances:=0
var kitchen_strikes:=0
var safe_grips:=0
var chef_grips:=0
var from_point:=Vector3.INF
func prototype_spec() -> Dictionary:
	var spine:Array[Vector3]=[]
	for station:Array in ENTRY:spine.append(station[1]-Vector3.UP*13.0)
	for p:Vector3 in [Vector3(110,10,-161),Vector3(136,10,-164),Vector3(157,11,-175)]:spine.append(p)
	for station:Array in HOME:spine.append(station[1]-Vector3.UP*13.0)
	spine.append(PAPER)
	return {"key":"sushi_bar","title":"Giant Sushi Bar","hint":"Follow the blue dish return, or swing beneath the chef’s lifted roll on the coral line.","spawn":Vector3(0,.38,0),"goal":PAPER,"floor_y":-22.0,"custom_ground":true,"reach_targets":ENTRY+OUTSIDE+CUT+HOME,"route_points":spine,"route_camera":true,"route_intro":true,"accent":Color("#e98775"),"floor_color":Color("#777a73"),"sky":Color("#c3c7b6"),"gold":23500,"silver":32000}
func build_room():
	var stations:Array=prototype.reach_targets
	prototype.reach_targets=[]
	super.build_room()
	prototype.reach_targets=stations
	for i in stations.size():
		var s:Array=stations[i]
		var grip_surface:MeshInstance3D=Kitchen.grip_prop(self,s,true if s in CUT else false, float(i))
		if i==0:mark_first_beam(grip_surface)
	Kitchen.decorate(self)
	order_hand=Kitchen.chef_hand(self,STATION)
	sleeve=StaticBody3D.new();sleeve.name="ServingSleeve";add_child(sleeve)
	sleeve.collision_layer=Kitchen.HAND_LAYER;sleeve.collision_mask=0;sleeve.add_to_group("break_floor")
	var tube:=CylinderMesh.new();tube.top_radius=5.4;tube.bottom_radius=5.4;tube.height=1.;tube.rings=0;tube.radial_segments=12
	sleeve_mesh=MeshInstance3D.new();sleeve_mesh.mesh=tube;sleeve_mesh.material_override=material(Color("#ded6bb"));sleeve.add_child(sleeve_mesh)
	sleeve_shape=CylinderShape3D.new();sleeve_shape.radius=5.4
	var collision:=CollisionShape3D.new();collision.shape=sleeve_shape;sleeve.add_child(collision)
	player.collision_mask|=Kitchen.HAND_LAYER
	_pose_hand()
func build_finish():
	build_roll()
	roll.scale=Vector3.ONE*3.0
	Kitchen.finish_tray(self,goal)
func configure_environment(env:Environment):
	env.background_mode=Environment.BG_COLOR
	env.background_color=Color("#bfbdac")
	env.ambient_light_color=Color("#e2e9e7")
	env.ambient_light_energy=.66
	env.tonemap_mode=Environment.TONE_MAPPER_LINEAR
	sunlight_energy=.40
	var bounce:=DirectionalLight3D.new()
	bounce.rotation_degrees=Vector3(-45,38,0);bounce.light_color=Color("#c9ddd7");bounce.light_energy=.20
	add_child(bounce)
func lift_at(t:float)->float:
	var f:=fposmod(t/PERIOD+PHASE,1.0)
	# Chef raises the order, offers it across the counter, then sets it down.
	# Two deliberate readable pauses; the lower blue return stays open always.
	return smoothstep(.17,.39,f)*(1.0-smoothstep(.63,.89,f))
func _pose_hand():
	if is_instance_valid(order_hand):
		var l:=lift_at(service_time)
		order_hand.position=STATION+Vector3(0,22.0*l,-2.2*l)
		# Sleeve and collider articulate from the same elbow and fixed shoulder.
		var elbow:=order_hand.position+Vector3(29.3,54.4,-27.3)
		sleeve.transform=Transform3D(Basis(Quaternion(Vector3.UP,elbow.direction_to(SHOULDER))),elbow.lerp(SHOULDER,.5))
		var length_:=elbow.distance_to(SHOULDER)
		sleeve_mesh.scale.y=length_;sleeve_shape.height=length_
func advance_swivels(dt:float):
	super.advance_swivels(dt)
	if mode!="play":return
	service_time=fmod(service_time+dt,PERIOD)
	_pose_hand()
func prepare_course_move(dt:float):
	super.prepare_course_move(dt)
	from_point=player.position
func finish_course_move(impact:KinematicCollision3D):
	super.finish_course_move(impact)
	if impact and impact.get_collider().is_in_group("serving_maki"):kitchen_strikes+=1
	if tool_seen or not from_point.is_finite():return
	var dx:=player.position.x-from_point.x
	if dx<=0 or from_point.x>STATION.x or player.position.x<STATION.x:return
	var at:=from_point.lerp(player.position,(STATION.x-from_point.x)/dx)
	if at.z > -137 or at.z < -200:return
	tool_seen=true
	crossing_lift=lift_at(service_time)
	crossing_height=at.y
	if absf(at.z-STATION.z)<9:
		hand_clearances+=1;aim_message="CHEF'S CUT!";aim_message_time=.8
	else:outer_clearances+=1
func grip(point:Vector2,id:int):
	var old:=attached
	super.grip(point,id)
	if old or not attached:return
	for s:Array in CUT:
		if anchor.distance_to(s[1])<8:chef_grips+=1
	for s:Array in OUTSIDE:
		if anchor.distance_to(s[1])<8:safe_grips+=1
func reset():
	super.reset()
	tool_seen=false;crossing_lift=-1.0;crossing_height=0.0;hand_clearances=0;outer_clearances=0;kitchen_strikes=0
	service_time=0;from_point=Vector3.INF;safe_grips=0;chef_grips=0;_pose_hand()
func crossed_free_swing_goal(from:Vector3,to:Vector3)->bool:
	return not roll_secured and not from.is_equal_approx(to) and Geometry3D.get_closest_point_to_segment(goal,from,to).distance_to(goal)<=7.45
