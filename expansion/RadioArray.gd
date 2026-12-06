extends "res://prototypes/PrototypeCourse.gd"
## Follow the FM repeaters around two mountain shoulders. The tracking feed
## rotates on its real turntable: only position and angle change, never the
## rider's velocity, input or the rope. The lower cable saddle is always open.
const Art:=preload("res://expansion/RadioArrayArt.gd")
const S := Vector3(12,2,6)
const START:=Vector3(0,0.38,0)
const PAPER:=Vector3(231,10,-258)
const ENTRY:=[
	["BaseDipole",Vector3(0,19,-26),S],["TwinLead",Vector3(-4,21,-53),S],
	["ValleyFeed",Vector3(-16,24,-77),S],["AzimuthYoke",Vector3(-36,27,-96),S],
	["RidgeDipole",Vector3(-60,28,-110),S],["Interferometer",Vector3(-83,30,-129),S],
	["SignalBridge",Vector3(-95,30,-153),S],["ForkBeacon",Vector3(-94,31,-182),S]
]
const LOW:=[
	["DownlinkOne",Vector3(-103,24,-210),S],["SaddleCable",Vector3(-97,21,-238),S],
	["CableDrum",Vector3(-76,22,-254),S],["ReturnFeed",Vector3(-50,26,-263),S]
]
const CENTER:=Vector3(-60,34,-208)
const FEED_OFFSET:=Vector3(-22,0,0)
const HIGH:=[
	["TrackingFeed",CENTER+FEED_OFFSET,S],
	["SummitHorn",Vector3(-50,35,-247),S]
]
const HOME:=[
	["EastRelay",Vector3(-25,29,-273),S],["LongWave",Vector3(2,28,-276),S],
	["TripodReceiver",Vector3(27,26,-270),S],["HighGain",Vector3(50,24,-254),S],
	["NorthRepeater",Vector3(64,23,-231),S],["WindSaddle",Vector3(70,24,-203),S],
	["FMArray",Vector3(83,27,-179),S],["Cryostat",Vector3(106,30,-163),S],
	["ReceiverDeck",Vector3(132,32,-155),S],["KnifeEdge",Vector3(158,33,-151),S],
	["SummitDipole",Vector3(185,32,-155),S],["AerialBridge",Vector3(209,30,-169),S],
	["UplinkHorn",Vector3(229,28,-189),S],["CallSign",Vector3(241,28,-215),S],
	["SignOff",Vector3(238,28,-242),S]
]
var mount:Node3D
var feed:Node3D
var sector_started:=false
var sweep_clock:=0.0
var focus_grabs:=0
var summit_grabs:=0
var low_grabs:=0
var swept_distance:=0.0
var aligned:=false
var vanes:Array[Node3D]=[]
var dial:Node3D

func prototype_spec()->Dictionary:
	var spine:Array[Vector3]=[]
	for row:Array in ENTRY+LOW+HOME: spine.append(row[1]-Vector3.UP*15)
	return {"key":"radio_array","title":"Mountain Radio Array","hint":"The mint cables dive into the saddle. Catch the gold telescope feed as it sweeps across to the summit horn.","spawn":START,"goal":PAPER,"floor_y":-95,"custom_ground":true,"route_points":spine,"route_camera":true,"route_intro":true,"reach_targets":ENTRY+LOW+HIGH+HOME,"accent":Color("#b3ded4"),"floor_color":Color("#856e66"),"sky":Color("#c0d4df"),"gold":36500,"silver":47000}

func build_room()->void:
	var rows:Array=prototype.reach_targets
	prototype.reach_targets=[]
	super.build_room()
	prototype.reach_targets=rows
	var art:=Art.new(self)
	art.build()
	_set_sweep(0.0)

func build_finish()->void:
	# A narrow tuning-dial cap, not a square platform protruding across the
	# final flight. Its visible cap and its round collision share dimensions.
	build_roll()
	roll.scale=Vector3.ONE*3.
	var house:=Node3D.new();house.name="SignalDesk";add_child(house);house.position=goal-Vector3.UP*4.82
	# Use native mesh + cylinder physics, not a runtime CSG bake.
	var m:=CylinderMesh.new();m.radial_segments=16;m.rings=0;m.height=1.22;m.top_radius=3.9;m.bottom_radius=3.9
	var model:=MeshInstance3D.new();model.mesh=m;model.material_override=material(Color("#87c4b6"));model.set_meta("solid_fixture",true);house.add_child(model)
	var b:=StaticBody3D.new();b.add_to_group("finish_pad");b.add_to_group("break_floor");model.add_child(b)
	var sh:=CylinderShape3D.new();sh.radius=m.top_radius;sh.height=m.height;var c:=CollisionShape3D.new();c.shape=sh;b.add_child(c)

func configure_environment(env:Environment)->void:
	env.background_mode=Environment.BG_COLOR;env.background_color=Color("#bdcede")
	env.ambient_light_color=Color("#d5e2e6");env.ambient_light_energy=.61
	env.tonemap_mode=Environment.TONE_MAPPER_LINEAR
	sunlight_energy=.37
	var rim:=DirectionalLight3D.new()
	rim.rotation_degrees=Vector3(-25,105,0);rim.light_energy=.20;rim.light_color=Color("#ffe5bd");add_child(rim)

func crossed_free_swing_goal(a:Vector3,b:Vector3)->bool:
	return not roll_secured and not a.is_equal_approx(b) and Geometry3D.get_closest_point_to_segment(goal,a,b).distance_to(goal)<=7.45

func feed_position()->Vector3:
	return feed.global_position if is_instance_valid(feed) else HIGH[0][1]

func _set_sweep(t:float)->void:
	if not is_instance_valid(mount):return
	# One reciprocal drift per 5.6 sec. A late approach sees the feed recede;
	# nothing switches it on when hit, and the low saddle is never locked.
	var f:=.5+.5*cos(TAU*t/5.6)
	mount.rotation.y=lerpf(.19,-1.51,f)
	aligned=f>.70
	if is_instance_valid(dial): dial.rotation.z=-mount.rotation.y-.5
	for i in vanes.size():
		vanes[i].rotation.z=lerpf(-.86,.1,f) * (-1 if i==1 else 1)

func advance_swivels(dt:float)->void:
	if mode=="play" and not waiting_for_first_shot:
		if not sector_started and is_instance_valid(player) and player.position.z<-139.0:sector_started=true
		if sector_started:
			var before:=feed_position()
			sweep_clock+=dt;_set_sweep(sweep_clock)
			if attached and moving_anchor==mount:swept_distance+=before.distance_to(feed_position())
	super.advance_swivels(dt)

func grip(point:Vector2,id:int):
	var was:=attached
	super.grip(point,id)
	if was or not attached:return
	if moving_anchor==mount:
		focus_grabs+=1;aim_message="TRACKING FEED";aim_message_time=.7
	elif anchor.distance_to(HIGH[1][1])<8.5:summit_grabs+=1
	elif anchor.distance_to(LOW[1][1])<8.5:low_grabs+=1

func reset():
	super.reset();sweep_clock=0.0;sector_started=false;focus_grabs=0;summit_grabs=0;low_grabs=0;swept_distance=0.0
	_set_sweep(0.0)

func camera_target()->Vector3:
	var ordinary:=super.camera_target()
	if not is_instance_valid(player) or mode!="play":return ordinary
	var p:=player.position
	if p.x > -35 or p.z> -152 or p.z< -259:return ordinary
	var join_weight:=smoothstep(152.,174.,-p.z)*(1.-smoothstep(242.,258.,-p.z))
	var fork:Vector3=LOW[0][1].lerp(feed_position(),.65)-Vector3.UP*14
	var next:Vector3=LOW[2][1].lerp(HIGH[1][1],.58)-Vector3.UP*14
	var q:=smoothstep(169.,213.,-p.z)
	if p.z < -218:next=next.lerp(HOME[0][1]-Vector3.UP*15,smoothstep(218.,257.,-p.z))
	return ordinary.lerp(fork.lerp(next,q),join_weight*.92)
