extends "res://prototypes/PrototypeCourse.gd"
## A rising orbit around a brick bottle kiln. In the top gallery the
## wide shelving and the cutaway glaze bowl are two genuine swing lines.
const Ink := preload("res://expansion/PinMuseumScenery.gd")
const Art := preload("res://expansion/ClayGlassArt.gd")
const GLAZE := Color("#549f9a")
const CLAY := Color("#b76043")
const ENTRY := [
	["ApronRail",Vector3(0,19,-26),Vector3(11,1.8,7)],
	["WedgingBench",Vector3(0,22,-53),Vector3(11,1.8,7)],
	["ClayHopper",Vector3(5,25,-79),Vector3(11,1.8,8)],
	["BirchShelf",Vector3(17,28,-102),Vector3(12,1.8,8)],
	["Footring",Vector3(36,31,-118),Vector3(12,1.8,8)],
	["SpyholeRack",Vector3(60,34,-125),Vector3(12,1.8,8)],
	["FiremouthLintel",Vector3(84,37,-121),Vector3(12,1.8,8)],
	["ConeShelf",Vector3(106,40,-106),Vector3(12,1.8,8)],
	["BatShelf",Vector3(121,43,-84),Vector3(12,1.8,8)],
	["KilnHoop",Vector3(126,46,-59),Vector3(12,1.8,8)],
	["CobaltBridle",Vector3(121,49,-35),Vector3(12,1.8,8)],
	["StudioBeam",Vector3(106,52,-14),Vector3(12,1.8,8)],
	["BisqueRack",Vector3(83,55,0),Vector3(12,1.8,8)],
	["BucketRail",Vector3(57,57,3),Vector3(12,1.8,8)],
	["GlazeApron",Vector3(32,59,-4),Vector3(12,1.8,8)],
	["GlazeCounter",Vector3(12,60,-22),Vector3(12,1.8,8)],
]
const OUTSIDE := [
	["OuterLedge",Vector3(-11,62,-41),Vector3(13,1.8,8)],
	["CobaltGallery",Vector3(-25,63,-66),Vector3(12,1.8,8)],
	["LongShelf",Vector3(-24,64,-93),Vector3(13,1.8,8)],
	["DisplayRail",Vector3(-9,64,-115),Vector3(12,1.8,8)]]
const THROUGH := [
	["GlazeLip",Vector3(6,63,-49),Vector3(11,1.7,8)],
	["BiscuitFork",Vector3(9,55,-101),Vector3(12,1.7,7)],
	["HighJigger",Vector3(6,61,-121),Vector3(12,1.7,8)]]
const HOME := [
	["CoolingTrolley",Vector3(8,61,-141),Vector3(12,1.8,8)],
	["CoolingRack",Vector3(18,59,-163),Vector3(12,1.8,8)],
	["ShowpieceBracket",Vector3(30,56,-185),Vector3(12,1.8,8)]]
const ROLL := Vector3(38,40,-203)
const BOWL := Vector3(6,40,-68)
var threaded := false
var glaze_marks: Node3D
var flash := 0.0
func prototype_spec() -> Dictionary:
	var points: Array=[]
	for r in ENTRY+OUTSIDE+HOME: points.append(r[1]-Vector3.UP*14)
	return {"key":"pottery","title":"Pottery Studio","hint":"Spiral up the kiln. Peel outside to the shelves, or cut through the notched turquoise bowl.","goal":ROLL,
		"route_points":points,"route_camera":true,"route_intro":true,"custom_ground":true,"floor_y":-23.,
		"reach_targets":ENTRY+OUTSIDE+HOME,"sky":Color("#dfc6b9"),"accent":GLAZE,"gold":32000,"silver":42900}
func configure_environment(env: Environment):
	super.configure_environment(env)
	env.ambient_light_color=Color("#e9d4bd"); env.ambient_light_energy=.53; sunlight_energy=.56
func build_room():
	super.build_room()
	for r in THROUGH:
		var k:=box(r[1],r[2],Color("#68bdb1"),"fixture")
		k.name=r[0]
	glaze_marks=Art.clay(self)
func reset():
	super.reset();threaded=false; flash=0
	if is_instance_valid(glaze_marks):glaze_marks.hide()
func _physics_process(dt: float):
	var track:=mode=="play" and not waiting_for_first_shot and not roll_secured
	var a:=player.position
	super._physics_process(dt)
	if track and not threaded and crosses_bowl(a,player.position):
		threaded=true; flash=.85
		glaze_marks.show()
		aim_message="CLEAN GLAZE!"; aim_message_time=.78
	if flash>0:
		flash=maxf(0.,flash-dt)
		glaze_marks.rotation.y=(.85-flash)*1.8
		if flash<=0:glaze_marks.hide()
func crosses_bowl(a: Vector3,b: Vector3) -> bool:
	if a.z <= BOWL.z or b.z > BOWL.z: return false
	var q:=a.lerp(b,inverse_lerp(a.z,b.z,BOWL.z))-BOWL
	return absf(q.x)<11.8 and q.y> -6.8 and q.y<12.3
func camera_target() -> Vector3:
	var out:=super.camera_target()
	if mode!="play" or player.position.y<30:return out
	var p:=player.position
	if p.z< -22 and p.z> -113 and p.x<20 and p.x> -12:
		var w:float=smoothstep(22,42,-p.z)*(1.-smoothstep(92,113,-p.z))*smoothstep(-12,2,p.x)
		out=out.lerp(Vector3(8,p.y+3,p.z-28),w*.86)
	return out
func crossed_free_swing_goal(a: Vector3,b: Vector3) -> bool:
	return not roll_secured and not a.is_equal_approx(b) and Geometry3D.get_closest_point_to_segment(ROLL,a,b).distance_to(ROLL)<7.8
