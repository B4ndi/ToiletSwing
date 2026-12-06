extends "res://prototypes/PrototypeCourse.gd"
## Left-to-right crescents of pitched townhouses. The optional spring is a
## physical contact on striped cloth, never an invisible trigger or a homing pull.
const Art := preload("res://expansion/RainyRooftopsArt.gd")
const START:=Vector3(0,26.38,0)
const PAPER:=Vector3(82,29,-1)
const ENTRY:=[
	["TeaRoomFlue",Vector3(0,44,-23)],
	["AerialYoke",Vector3(2,46,-46)],
	["CrescentGutter",Vector3(16,49,-66)],
	["DrapersHoist",Vector3(36,46,-82)],
]
const HIGH:=[
	["BlueRidgeVane",Vector3(58,52,-96)],
	["ChimneySteps",Vector3(82,53,-101)],
]
const LOWER:=[
	["CopperScupper",Vector3(82,40,-106)],
]
const EAVE:=[["MewsReceiver",Vector3(71,30,-92)],["LoftGutter",Vector3(88,39,-87)]]
const HOME:=[
	["BakeryAerial",Vector3(104,51,-91)],
	["CornerHoist",Vector3(120,49,-73)],
	["SwanNeckPipe",Vector3(126,46,-50)],
	["LaundryDrum",Vector3(116,44,-27)],
	["RainCrown",Vector3(98,44,-10)],
]
const AWNING:=Vector3(60,21,-97)
const AWNING_AXIS:=Vector3(.83205,0,-.55470)
const AWNING_CROSS:=Vector3(.55470,0,.83205)
const HALF_W:=8.5
const HALF_L:=8.0
var awning_rebounds:=0
var rebound_velocity:=Vector3.ZERO
var landing_velocity:=Vector3.ZERO
var awning_pulse:=0.0
var awning_hem:Node3D
var drizzle:GPUParticles3D
func prototype_spec()->Dictionary:
	var spine:Array[Vector3]=[]
	for row:Array in ENTRY+HIGH+HOME:spine.append(row[1]-Vector3.UP*14)
	spine.append(PAPER)
	return {"key":"rainy_rooftops","title":"Rainy Rooftops","hint":"Swing the high copper ridge, or let go at the draper’s pulley and fall onto the striped awning. The low copper scupper is your way back.",
		"spawn":START,"goal":PAPER,"floor_y":-14.0,"custom_ground":true,"reach_targets":ENTRY+HIGH+HOME+LOWER+EAVE,"route_points":spine,"route_camera":true,"route_intro":true,
		"accent":Color("#dca46f"),"floor_color":Color("#637881"),"sky":Color("#9dadb8"),"gold":14500,"silver":19000}
func build_room():
	var rows:Array=prototype.reach_targets
	prototype.reach_targets=[]
	super.build_room()
	prototype.reach_targets=rows
	for i in rows.size():
		var mesh:MeshInstance3D=Art.grip(self,rows[i],i)
		if i==0:mark_first_beam(mesh)
	Art.decorate(self)
func crossed_free_swing_goal(from:Vector3,to:Vector3)->bool:
	return not roll_secured and not from.is_equal_approx(to) and Geometry3D.get_closest_point_to_segment(goal,from,to).distance_to(goal)<=6.9
func ride_contact(body:Node3D,normal:Vector3)->bool:
	if not body.is_in_group("courtyard_awning"):return super.ride_contact(body,normal)
	# Only the downward-moving seat on the upper, stretched canvas bounces.
	# The underside, frame, a suspended rope, and the pavement cannot launch it.
	if mode!="play" or attached or awning_pulse>.72 or normal.y<.72 or player.velocity.y>-2.8:return false
	landing_velocity=player.velocity
	player.velocity.y=clampf(-player.velocity.y*.83+10.5,13.5,22.0)
	# The angled membrane returns the incoming horizontal motion; no lock,
	# redirection or target selection. The next grip is still a real tap.
	player.velocity=(player.velocity+AWNING_AXIS*2.4).limit_length(31.0)
	rebound_velocity=player.velocity
	awning_rebounds+=1;awning_pulse=1.0
	aim_message="AWNING REBOUND!";aim_message_time=.90
	return true
func _physics_process(dt:float):
	super._physics_process(dt)
	if awning_pulse>0:
		awning_pulse=maxf(0,awning_pulse-dt*2.3)
	if is_instance_valid(awning_hem):
		awning_hem.rotation.x=.20*sin((1.-awning_pulse)*PI*2.4)*awning_pulse
	if is_instance_valid(drizzle) and is_instance_valid(player):drizzle.position=player.position+Vector3.UP*9
func reset():
	super.reset();awning_rebounds=0;awning_pulse=0.;rebound_velocity=Vector3.ZERO;landing_velocity=Vector3.ZERO
func configure_environment(env:Environment):
	env.background_mode=Environment.BG_COLOR;env.background_color=Color("#a1b2bc")
	env.ambient_light_color=Color("#c3d4d8");env.ambient_light_energy=.77
	env.tonemap_mode=Environment.TONE_MAPPER_LINEAR
	env.fog_enabled=true;env.fog_light_color=Color("#a8bec5");env.fog_density=.0019
	sunlight_energy=.48
	var warm:=DirectionalLight3D.new();warm.rotation_degrees=Vector3(-28,120,0);warm.light_color=Color("#ffe0ba");warm.light_energy=.24;add_child(warm)
