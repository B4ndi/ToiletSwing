extends "res://prototypes/PrototypeCourse.gd"
## A brisk return circuit, from the flour bench to the front counter. The
## dough hook both turns and dips on a real eccentric. Attaching to it uses
## the game's ordinary moving-anchor path; the player is never repositioned.
const Art := preload("res://expansion/BakeryArt.gd")
const ENTRY := [
	["BreakfastPin",Vector3(0,19,-24),"pin"],
	["FlourScoop",Vector3(-3,21,-50),"scoop"],
	["FirstWhisk",Vector3(-10,22,-76),"whisk"],
	["SieveLatch",Vector3(-7,23,-100),"sieve"],
	["BakersMeasure",Vector3(4,25,-122),"pin"]]
const RACK := [
	["Banneton",Vector3(-3,25,-149),"basket"],
	["RyeSieve",Vector3(8,27,-175),"sieve"],
	["ProofingClothPin",Vector3(31,29,-190),"pin"],
	["LoadedRyeBanneton",Vector3(57,30,-190),"basket"]]
const CUT := [
	["DoughHook",Vector3(23,26,-147),"hook"],
	["BowlScraper",Vector3(50,28,-157),"scraper"]]
const HOME := [
	["OvenPeel",Vector3(78,32.5,-176),"peel"],
	["OvenDial",Vector3(105,31,-171),"dial"],
	["SteamHoodHandle",Vector3(106,31.2,-138),"handle"],
	["PastryBrush",Vector3(103,32,-122),"brush"],
	["GlazeWhisk",Vector3(93,29,-109),"whisk"],
	["CoolingBasket",Vector3(91,28,-93),"basket"],
	["GlazeComb",Vector3(100,29,-80),"scraper"],
	["SugarSieve",Vector3(119,33,-79),"sieve"],
	["ClosingBell",Vector3(142,31,-96),"bell"]]
const START:=Vector3(0,.38,0)
const AXLE:=Vector3(31,28,-151)
const PAPER:=Vector3(155,8,-115)
const PERIOD:=5.8
var mixer_pivot:Node3D
var tool:Node3D
var indicator:Node3D
var mixer_time:=0.
var started_mixer:=false
var bakery_hook_grabs:=0
var outside_grabs:=0
var inside_grabs:=0
var hook_arc:=0.
var hook_entry:=Vector3.ZERO
var hook_exit:=Vector3.ZERO

func prototype_spec() -> Dictionary:
	var spine:Array[Vector3]=[]
	for r:Array in ENTRY+RACK+HOME:spine.append(r[1]-Vector3.UP*14.)
	spine.append(PAPER)
	return {"key":"bakery","title":"Giant Bakery","hint":"Follow the fixed green tools around the bread rack, or catch the copper dough hook as it dips. Both reach the oven peel.","spawn":START,"goal":PAPER,"custom_ground":true,"floor_y":-23.,"reach_targets":ENTRY+RACK+CUT+HOME,"route_points":spine,"route_camera":true,"route_intro":true,"accent":Color("#eeca93"),"floor_color":Color("#938778"),"sky":Color("#eed9ba"),"gold":17600,"silver":22400}

func configure_environment(env:Environment):
	env.background_mode=Environment.BG_COLOR
	env.background_color=Color("#eee3ca")
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color=Color("#f5ead7")
	env.ambient_light_energy=.76
	env.tonemap_mode=Environment.TONE_MAPPER_LINEAR
	sunlight_energy=.36
	var rim:=DirectionalLight3D.new()
	rim.rotation_degrees=Vector3(-42,88,10);rim.light_color=Color("#ffe5bd");rim.light_energy=.30;add_child(rim)

func build_room():
	var rows:Array=prototype.reach_targets
	prototype.reach_targets=[]
	super.build_room()
	prototype.reach_targets=rows
	for r:Array in ENTRY+RACK+[CUT[1]]+HOME:
		var n:MeshInstance3D=Art.utensil(self,r, r==CUT[1])
		if r==ENTRY[0]:
			mark_first_beam(n)
			for c in n.get_children():
				if c is Label3D:c.position=Vector3(0,-.35,2.2)
	Art.furnish(self)
	Art.machine(self)
	pose_mixer()

func build_finish():
	build_roll()
	roll.scale=Vector3.ONE*3.
	Art.till(self,goal)

func pose_mixer():
	if not is_instance_valid(mixer_pivot):return
	# The eccentric shaft is not the centre of its hook. Its grip presents to
	# the incoming bench once per revolution, low near the player, high away.
	var a:float=TAU*mixer_time/PERIOD-.65
	mixer_pivot.position=AXLE-Vector3.UP*(1.7+2.4*cos(a))
	mixer_pivot.rotation.y=a
	if is_instance_valid(indicator):indicator.rotation.z=a

func hook_point()->Vector3:
	return tool.global_position

func advance_swivels(dt:float):
	if mode=="play" and not waiting_for_first_shot and is_instance_valid(player):
		if not started_mixer and player.position.z< -75:started_mixer=true
		if started_mixer:
			var old:=hook_point()
			mixer_time=fmod(mixer_time+dt,PERIOD);pose_mixer()
			if attached and moving_anchor==mixer_pivot:
				hook_arc+=old.distance_to(hook_point());hook_exit=hook_point()
	super.advance_swivels(dt)

func grip(p:Vector2,id:int):
	var held:=attached
	super.grip(p,id)
	if held or not attached:return
	if moving_anchor==mixer_pivot:
		bakery_hook_grabs+=1;hook_entry=hook_point();aim_message="DOUGH HOOK!";aim_message_time=.65
	elif anchor.distance_to(CUT[1][1])<7:inside_grabs+=1
	elif anchor.distance_to(RACK[1][1])<7.:outside_grabs+=1

func reset():
	super.reset()
	mixer_time=0.;started_mixer=false;bakery_hook_grabs=0;outside_grabs=0;inside_grabs=0;hook_arc=0.;hook_entry=Vector3.ZERO;hook_exit=Vector3.ZERO;pose_mixer()

func camera_target()->Vector3:
	var ordinary:=super.camera_target()
	if mode!="play" or not is_instance_valid(player) or not is_instance_valid(tool):return ordinary
	var p:Vector3=player.position
	if p.x>67 or p.z> -100 or p.z< -201:return ordinary
	# Fork framing only: show both the bowl and the larger recovery grip before
	# the release, then look back toward the fixed peel. No camera/input
	# constants or gameplay movement are modified.
	var w:=smoothstep(99.,119.,-p.z)*(1.-smoothstep(54.,71.,p.x))
	if w<=0:return ordinary
	var tgt:Vector3=RACK[0][1].lerp(hook_point(),.50)-Vector3.UP*13.
	if (p.z< -145 and p.x<17):
		tgt=tgt.lerp(RACK[1][1].lerp(CUT[1][1],.22)-Vector3.UP*14.,smoothstep(137.,165.,-p.z))
	if (bakery_hook_grabs>0 or p.x>20):
		tgt=CUT[1][1]-Vector3.UP*13. if (p.x<36 and bakery_hook_grabs>0) else HOME[0][1]-Vector3.UP*14.
	if not bakery_hook_grabs and p.z < -157: return ordinary
	return ordinary.lerp(tgt,w*.90)

func crossed_free_swing_goal(a:Vector3,b:Vector3)->bool:
	return not roll_secured and not a.is_equal_approx(b) and Geometry3D.get_closest_point_to_segment(goal,a,b).distance_to(goal)<=7.45
