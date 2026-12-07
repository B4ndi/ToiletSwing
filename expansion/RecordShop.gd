extends "res://prototypes/PrototypeCourse.gd"
## A single stock swing on a record player's needle has two exits. Releasing
## early cuts across the label. Hold the arc instead and the needle drops on
## the beat, the sleeve flips, and the groove points to the outer catch.
const Art := preload("res://expansion/RecordShopArt.gd")
const ENTRY := [
	["ShopBell",Vector3(0,19,-26),Vector3(11,1.7,7)],
	["PreorderClip",Vector3(7,21,-54),Vector3(12,1.6,7.5)],
	["EndcapClip",Vector3(25,22,-77),Vector3(12,1.6,8)],
	["SideA",Vector3(47,23,-96),Vector3(12,1.6,8)],
	["TempoFader",Vector3(61,24,-121),Vector3(12,1.6,8)],
	["NeedleDrop",Vector3(64,24,-149),Vector3(13,1.6,8)]
]
const GROOVE := [
	["OuterGroove",Vector3(53,23,-179),Vector3(13,1.6,8)],
	["ReturnGroove",Vector3(30,23,-200),Vector3(13,1.6,8)]
]
const CUT := [
	["Spindle",Vector3(47,22,-169),Vector3(9,1.6,7)],
	["Runout",Vector3(23,22,-193),Vector3(11,1.6,7)]
]
const RUNOUT := [
	["ListeningBooth",Vector3(4,22,-217),Vector3(12,1.6,8)],
	["BlueShelf",Vector3(-15,24,-240),Vector3(12,1.6,8)],
	["SleevePress",Vector3(-18,25,-269),Vector3(12,1.6,8)],
	["Backbeat",Vector3(-4,24,-294),Vector3(12,1.6,8)],
	["StampPad",Vector3(18,24,-316),Vector3(13,1.6,8)],
	["CounterClip",Vector3(43,22,-333),Vector3(13,1.6,8)]
]
const PAPER := Vector3(60.5,7,-352)
const CUE_AXIS := Vector3(0.1065,0,-0.9943)
const CUE_ORIGIN := Vector3(64,0,-149)
const BEATS := [-19.0, -6.5, 5.0]
var held_record := false
var furthest_beat := -1
var needle_drops := 0
var inside_catches := 0
var outer_catches := 0
var lamps: Array[MeshInstance3D] = []
var sleeve: Node3D
var platter: Node3D
var beat_sound: AudioStreamPlayer
var bright_mats: Array[StandardMaterial3D] = []
var quiet_mat: StandardMaterial3D
var spin_time := 0.0

func prototype_spec() -> Dictionary:
	var spine: Array[Vector3] = []
	for row: Array in ENTRY+GROOVE+RUNOUT:
		spine.append(row[1] - Vector3.UP*15)
	spine.append(PAPER)
	return {"key":"record_shop","title":"Giant Record Shop","hint":"Catch the mint needle. Hold for three beats around the rim, or release early across the pink center label.",
		"spawn":Vector3(0,.38,0),"goal":PAPER,"floor_y":-13.5,"custom_ground":true,
		"reach_targets":ENTRY+GROOVE+RUNOUT,"route_points":spine,"route_camera":true,"route_intro":true,
		"accent":Color("#97e6c8"),"floor_color":Color("#b89d83"),"sky":Color("#b6bcc0"),"gold":21200,"silver":28500}

func configure_environment(env: Environment):
	env.background_mode = Environment.BG_COLOR
	env.background_color = prototype.sky
	env.ambient_light_color = Color("#ece4d2")
	env.ambient_light_energy = .56
	env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	sunlight_energy = .45
	var softbox := DirectionalLight3D.new()
	softbox.rotation_degrees = Vector3(-55,-55,0)
	softbox.light_color = Color("#ffdec9")
	softbox.light_energy = .24
	add_child(softbox)

func build_room():
	# Suppress the prototype's generic beam factory; the same data places
	# physical headphone bands, plugs, knobs, faders and a real headshell.
	var rows: Array = prototype.reach_targets
	prototype.reach_targets = []
	super.build_room()
	prototype.reach_targets = rows
	for i in rows.size():
		var grip_surface = Art.surface(self,rows[i],Art.FIXTURES[i],false)
		if i==0:
			mark_first_beam(grip_surface)
			# The generic hint belongs on a real cup, not in the empty hoop.
			for child in grip_surface.get_children():
				if child is Label3D: child.position=Vector3(-4.4,-.75,2.16)
	for i in CUT.size():
		Art.surface(self,CUT[i],["knob","plug"][i],true)
	Art.decorate(self)
	beat_sound = AudioStreamPlayer.new()
	beat_sound.volume_db = -10.0
	if DisplayServer.get_name() != "headless": beat_sound.stream = _chord()
	add_child(beat_sound)

func _ready() -> void:
	super._ready()
	player.collision_mask |= 256

func build_finish() -> void:
	# The circular LP counter built by decorate() is the actual finish pad.
	build_roll()
	roll.scale=Vector3.ONE*3.0

func _lamp_mat(color: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color=color
	m.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	return m

func camera_target() -> Vector3:
	var ordinary:=super.camera_target()
	if not is_instance_valid(player) or mode!="play": return ordinary
	var p:=player.position
	# At 390 px the little spindle was physically within reach but outside the
	# frame on the first prototype. Look between the two exits, never rotate
	# the steering frame, and fade back to the route after the decision.
	var w:=smoothstep(119.0,139.0,-p.z)*(1.0-smoothstep(164.0,185.0,-p.z))
	if w<=0: return ordinary
	var fork:=Vector3(46,p.y,-177)
	if p.z < -153:
		fork=Vector3(31,p.y,-196)
	return ordinary.lerp(fork,w*.78)

func grip(point: Vector2,id: int):
	var before := attached
	super.grip(point,id)
	if before or not attached: return
	# Measure the surface *actually attached to*, including stock aim assist.
	held_record = _on_grip(anchor,ENTRY[-1])
	if held_record: furthest_beat = -1
	if _on_grip(anchor,CUT[0]): inside_catches += 1
	if _on_grip(anchor,GROOVE[0]): outer_catches += 1

func _on_grip(at: Vector3, row: Array) -> bool:
	var e: Vector3 = (at-Vector3(row[1])).abs()
	var half: Vector3 = Vector3(8.5,6.0,5.0)
	return e.x<=half.x and e.y<=half.y and e.z<=half.z

func advance_swivels(dt: float):
	super.advance_swivels(dt)
	if mode!="play" or waiting_for_first_shot: return
	spin_time = fmod(spin_time+dt,100.0)
	if is_instance_valid(platter): platter.rotation.y = -spin_time*.64
	if not attached: held_record=false
	if held_record and attached and shot_time>=flight and needle_drops==0:
		var progress := (player.position-CUE_ORIGIN).dot(CUE_AXIS)
		for i in BEATS.size():
			if i<=furthest_beat or progress<BEATS[i]: continue
			furthest_beat=i
			lamps[i].material_override=bright_mats[i]
			if i==2:
				needle_drops+=1
				aim_message="NEEDLE DROP!"
				aim_message_time=.7
				if beat_sound.stream!=null: beat_sound.play()
	if is_instance_valid(sleeve):
		var tilt := -0.74 if needle_drops>0 else 0.25
		sleeve.rotation.x = lerpf(sleeve.rotation.x,tilt,1.0-exp(-5.0*dt))

func reset():
	super.reset()
	held_record=false
	furthest_beat=-1
	needle_drops=0
	inside_catches=0
	outer_catches=0
	spin_time=0.0
	if is_instance_valid(sleeve): sleeve.rotation.x=.25
	if is_instance_valid(platter): platter.rotation.y=0
	for lamp in lamps: lamp.material_override=quiet_mat
	if is_instance_valid(beat_sound): beat_sound.stop()

func crossed_free_swing_goal(from: Vector3,to: Vector3) -> bool:
	return not roll_secured and not from.is_equal_approx(to) and Geometry3D.get_closest_point_to_segment(goal,from,to).distance_to(goal)<=7.5

# A short original plucked triad; generated once per loaded course, never from
# licensed music and never on the simulation tick.
static func _chord() -> AudioStreamWAV:
	const SR := 16000
	var raw := PackedByteArray()
	raw.resize(2*int(.66*SR))
	for n in int(raw.size()/2):
		var t := float(n)/SR
		var s := 0.0
		for i in 3:
			var d := t-.025*i
			if d <= 0: continue
			var f: float = [174.61,220.0,261.63][i]
			s+=(sin(TAU*f*d)+.23*sin(2*TAU*f*d))*exp(-7.5*d)*smoothstep(.0,.008,d)*.19
		raw.encode_s16(n*2,roundi(s*32767*(1.0-smoothstep(.57,.66,t))))
	var w:=AudioStreamWAV.new()
	w.mix_rate=SR
	w.format=AudioStreamWAV.FORMAT_16_BITS
	w.data=raw
	return w
