extends "res://prototypes/PrototypeCourse.gd"
## Finale: mundane plumbing gives way to an organ gallery which curls back
## to the golden-roll seat. No rails, forced transfers, or movement modifiers.
const Art := preload("res://expansion/RoyalThroneArt.gd")
const STALL := [
	["PorcelainFlushBar",Vector3(0,18.8,-22),"lever"],
	["MixerRosette",Vector3(6,24,-44),"tap"],
	["PalaceTowelRail",Vector3(-6,22,-64),"rail"],
	["PearlShowerRose",Vector3(-14,24,-86),"rose"],
	["GateValve",Vector3(-18,26,-109),"wheel"],
	["GiltOverflow",Vector3(-14,27,-134),"spout"]]
const NAVE := [
	["TopazFaucet",Vector3(-5,29,-160),"tap"],
	["OrganMouth",Vector3(9,30,-184),"mouth"],
	["FirstCornet",Vector3(30,29,-204),"mouth"]]
const GALLERY := [
	["OuterChoir",Vector3(52,27,-224),"bell"],
	["ChoirWheel",Vector3(77,27,-233),"wheel"],
	["FarCornet",Vector3(103,28,-230),"mouth"],
	["CantorsBell",Vector3(124,28,-214),"bell"]]
const INSIDE := [
	["RoyalBell",Vector3(59,28,-208),"royal"],
	["InnerCrown",Vector3(89,27,-209),"crown"],
	["ChoirReturn",Vector3(111,25.4,-203),"rail"]]
const HOME := [
	["GallerySwan",Vector3(144,27,-192),"spout"],
	["MauveValve",Vector3(159,26,-165),"wheel"],
	["SouthRose",Vector3(163,28,-138),"rose"],
	["VelvetBail",Vector3(154,27,-116),"rail"],
	["EastSpout",Vector3(137,25,-101),"spout"],
	["RubyCradle",Vector3(115,25,-95),"crown"],
	["CoronetRail",Vector3(94,26,-103),"rail"],
	["FleurHandle",Vector3(80,26,-118),"tap"],
	["ScepterBar",Vector3(74,26,-139),"lever"]]
const PAPER := Vector3(72,11,-164)
var seals:Array[MeshInstance3D]=[]
var lit:=0
var bell_rung:=false
var crowned:=false
var carillon:AudioStreamPlayer
var bell_note:AudioStreamWAV
var final_notes:AudioStreamWAV

func _ready():
	super._ready()
	# Keep the text readable against both the navy vault and pale porcelain.
	hud.add_theme_color_override("font_color",Color("#fff7de"))
	hud.add_theme_color_override("font_outline_color",Color("#221b2f"))
	hud.add_theme_constant_override("outline_size",4)

func prototype_spec()->Dictionary:
	var points:Array[Vector3]=[]
	for r:Array in STALL+NAVE+GALLERY+HOME:points.append(r[1]-Vector3.UP*13.)
	return {"key":"royal_throne","title":"The Royal Throne","hint":"Follow the choir around the vault, or ring the ruby bell on the inside. The golden paper is yours to catch.","spawn":Vector3(0,.38,0),"goal":PAPER,"floor_y":Art.FLOOR,"open_void":true,"reach_targets":[],"route_points":points,"route_camera":true,"route_intro":true,"gold":22300,"silver":31500,"sky":Color("#efe1c9"),"accent":Art.GOLD}

func configure_environment(e:Environment):
	e.background_mode=Environment.BG_COLOR;e.background_color=Art.TILE
	e.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color=Color("#f3edf7");e.ambient_light_energy=.77
	e.tonemap_mode=Environment.TONE_MAPPER_LINEAR;sunlight_energy=.46
	var fill:=DirectionalLight3D.new();fill.rotation_degrees=Vector3(-34,63,0);fill.light_color=Color("#ffe2bd");fill.light_energy=.26;add_child(fill)

func build_room():
	super.build_room()
	Art.palace(self)
	carillon=AudioStreamPlayer.new();carillon.name="CisternCarillon";carillon.volume_db=-13.;add_child(carillon)
	bell_note=make_chime([523.25]);final_notes=make_chime([392.,493.88,659.25])
	for r:Array in STALL+NAVE+GALLERY+INSIDE+HOME:
		var m:=Art.fitting(self,r)
		if r==STALL[0]:mark_first_beam(m)

func build_finish():
	build_roll();roll.scale=Vector3.ONE*3.6
	for i in roll.get_child_count():
		var m:=roll.get_child(i) as MeshInstance3D
		if not m:continue
		var mat:=StandardMaterial3D.new();mat.albedo_color=[Color("#fff194"),Color("#845024"),Color("#ffcf64")][mini(i,2)]
		mat.metallic=.19;mat.roughness=.5;m.material_override=mat
	Art.throne(self)

func set_seals(n:int):
	lit=n
	for i in seals.size():
		var mat:=seals[i].material_override as StandardMaterial3D
		mat.emission_enabled=i<lit
		mat.emission=Art.GOLD;mat.emission_energy_multiplier=.70
		mat.albedo_color=Color.WHITE if i<lit else Color("#847d88")

func grip(pt:Vector2,id:int):
	var held:=attached;super.grip(pt,id)
	if held or not attached:return
	var origin:=player.position+Vector3.UP*.35
	var h:=surface_hit(origin,anchor+origin.direction_to(anchor)*.25,1)
	if h.is_empty():return
	var which:String=h.collider.get_parent().name
	if which==INSIDE[0][0] and not bell_rung:
		bell_rung=true;aim_message="THE QUEEN'S BELL";aim_message_time=.80;play_chime(bell_note)

func advance_swivels(dt:float):
	super.advance_swivels(dt)
	# The two gallery seals are scene lighting, not route gates. A player
	# who skips any particular catch still gets the finale's visual cadence.
	if mode!="play" or waiting_for_first_shot or not is_instance_valid(player):return
	if lit==0 and player.position.z< -142.:set_seals(1)
	if lit==1 and player.position.x>121. and player.position.z> -155.:set_seals(2)

func collect_roll():
	if roll_secured:return
	super.collect_roll()
	crowned=true;set_seals(3);play_chime(final_notes)
	hud.text="THE GOLDEN ROLL IS YOURS"

func reset():
	super.reset()
	bell_rung=false;crowned=false;set_seals(0)
	if is_instance_valid(carillon):carillon.stop()

func crossed_free_swing_goal(a:Vector3,b:Vector3)->bool:
	return not roll_secured and not a.is_equal_approx(b) and Geometry3D.get_closest_point_to_segment(goal,a,b).distance_to(goal)<=6.6

# Tiny locally synthesized carillon, not an unlock or a time advantage.
# The matching flush-button lights communicate the same beat on a muted phone.
func make_chime(notes:Array)->AudioStreamWAV:
	var hz:=16000
	var span:=.76+.13*(notes.size()-1)
	var data:=PackedByteArray();data.resize(roundi(span*hz)*2)
	for i in data.size()/2:
		var t:=float(i)/hz;var mix_:float=0.
		for n in notes.size():
			var dt:=t-.13*n
			if dt<0:continue
			var w:float=TAU*float(notes[n])*dt
			mix_+=minf(dt*250.,1.)*exp(-dt*6.1)*(sin(w)+.36*sin(w*2.52)+.18*sin(w*4.18))
		data.encode_s16(i*2,roundi(clampf(mix_*.36*clampf((span-t)/.045,0.,1.),-.96,.96)*32767.))
	var stream:=AudioStreamWAV.new();stream.format=AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate=hz;stream.stereo=false;stream.data=data;return stream

func play_chime(s:AudioStreamWAV):
	if not is_instance_valid(carillon) or s==null:return
	carillon.stream=s
	if DisplayServer.get_name()!="headless":carillon.play()
