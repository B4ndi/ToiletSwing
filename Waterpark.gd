extends "res://Bathroom.gd"

const FLUME := Color("#39a4ac")
const RETURN := Color("#f3b969")
const FRAME := Color("#416a78")
const ROCK := Color("#bc967e")

func _ready():
	spawn_point = Vector3(-8,11.93,1)
	spawn_velocity = Vector3(0,-2,-11)
	landing_mark = Vector3(11,0,-75)
	landing_radius = 4.5
	goal = Vector3(11,0.95,-81)
	course_label = "WATER PARK"
	reel_speed = 13.0
	sunlight_energy = 0.55
	next_course = "res://Bathroom.tscn"
	next_course_label = "Back to the bathhouse"
	reel_speed = 13.0
	sunlight_energy = 0.55
	opening_cutscene = false
	super._ready()

func build_room():
	# The channels are offset across a bowl, with an optional launch deck
	# above the left bank and an open line across the right edge.
	box(Vector3(0,-0.35,-38),Vector3(76,0.7,110),Color("#cfb28c"),"floor")
	var basin := box(Vector3(0,0.02,-40),Vector3(52,0.04,53),FLUME)
	var water := ShaderMaterial.new()
	water.shader = preload("res://BathWater.gdshader")
	basin.material_override = water
	for side in [-1,1]:
		for i in range(7):
			var x: float = side*(27.5+2.4*cos(i*1.3))
			var height := 3.0+1.6*(i%3)
			var bluff := turned(self,Vector3(x,0,-9-10*i),[[4.8,0],[4.6,1],[3.4,height-0.5],[2.4,height],[0.01,height]],Vector2(1.35,1.85),ROCK,7)
			bluff.create_trimesh_collision()
	box(Vector3(-8,5.5,4.5),Vector3(8,11,5),FRAME,"fixture")
	box(Vector3(-10.8,12.1,3.9),Vector3(0.2,2.5,3.3),TEAL,"stall")
	toilet(self,Vector3(-9.8,11.37,4.0),false)
	sign_text("P L U N G E   P A R K",Vector3(-8,14,3),0.008)
	flume(Vector3(-8,11.7,2),Vector3(-8,6.9,-23),5.6,FLUME)
	flume(Vector3(10,4.0,-42),Vector3(11,0.20,-70),9.0,RETURN)

	for z in [-24,-35,-46,-58]:
		for side in [-1,1]:
			var x: float = side*(20.0 if z==-35 else 17.0)
			conduit(Vector3(x,0,z),Vector3(x,17,z),0.4,FRAME,true)
		conduit(Vector3(-17,17,z),Vector3(17,17,z),0.34,FRAME,true)
		# A broad snap surface reads as the underside of a maintenance span.
		box(Vector3(0,16.7,z),Vector3(32,0.4,3.4),GOLD,"fixture")
	box(Vector3(-16,12.0,-29),Vector3(6,0.36,8),TEAL,"fixture")
	for z in [-26,-32]:
		conduit(Vector3(-18.5,0,z),Vector3(-18.5,12,z),0.24,FRAME,true)
	sign_text("OLD START DECK",Vector3(-16,13.3,-24.8),0.005)
	for z in [-34,-46,-58]:
		conduit(Vector3(17,11,z),Vector3(24,11,z),0.23,FRAME,true)
	conduit(Vector3(23,11,-27),Vector3(23,11,-65),0.23,GOLD,true)
	box(Vector3(11,0.46,-81),Vector3(2.4,0.92,1.3),IVORY,"fixture")

func flume(a: Vector3, b: Vector3, width: float, color: Color):
	var direction := a.direction_to(b)
	var basis := Basis.looking_at(direction)
	var channel := box((a+b)*0.5-basis.y*0.24,Vector3(width,0.48,a.distance_to(b)),color,"slide")
	channel.basis = basis
	channel.get_child(0).set_meta("flow",direction)
	for side in [-1,1]:
		var lip: Vector3 = basis.x*side*(width*0.5-0.13)+basis.y*0.18
		conduit(a+lip,b+lip,0.16,IVORY,true)
	for point in [a.lerp(b,0.28),a.lerp(b,0.73)]:
		for side in [-1,1]:
			var post: Vector3 = point+basis.x*side*(width*0.38)
			conduit(Vector3(post.x,0,post.z),post-basis.y*0.28,0.17,FRAME,true)
