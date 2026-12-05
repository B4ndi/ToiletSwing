extends "res://prototypes/PrototypeCourse.gd"
## Front desk, crescent courtyard, stepped fire escapes, and the moon suite.
## Climb via the galleries or ring the call bell by catching the service lift.
const Art := preload("res://expansion/HotelArt.gd")
const START := Vector3(0, 0.38, 0)
const FINISH := Vector3(4, 13, -321)
const TARGETS := [
	["PorticoValance", Vector3(0,18,-23), Vector3(12,1.7,7)],
	["DeskCanopy", Vector3(-6,19,-46), Vector3(12,1.7,7)],
	["KeyCabinetCornice", Vector3(-20,19,-67), Vector3(12,1.7,7)],
	["CloisterBell", Vector3(-41,20,-84), Vector3(13,1.7,8)],
	["VerandaA", Vector3(-62,20,-104), Vector3(13,1.7,8)],
	["VerandaB", Vector3(-71,21,-127), Vector3(13,1.7,8)],
	["VerandaC", Vector3(-68,23,-151), Vector3(13,1.7,8)],
	["LandingTwo", Vector3(-52,25,-171), Vector3(13,1.7,8)],
	["GalleryLantern", Vector3(-31,25,-188), Vector3(12,1.7,7)],
	["BellhopsBalcony", Vector3(-7,26,-204), Vector3(12,1.7,7)],
	["LandingThree", Vector3(15,27,-222), Vector3(12,1.7,7)],
	["LinenBridge", Vector3(26,29,-244), Vector3(12,1.7,7)],
	["CupolaCornice", Vector3(29,30,-268), Vector3(12,1.7,7)],
	["PenthouseSign", Vector3(20,31,-293), Vector3(13,1.7,8)],
]
const LIFT_BOARD := Vector3(-52,19.5,-114)
const LIFT_TOP := Vector3(-57,28,-148)
const LIFT_SIZE := Vector3(10,1.35,6.6)
const TRIP := 1.75
var lift: Node3D
var lift_roof: Node3D
var lift_time := 0.0
var lift_called := false
var bell: Node

func prototype_spec() -> Dictionary:
	var spine: Array[Vector3] = [START]
	for grip_info: Array in TARGETS:
		var p: Vector3 = grip_info[1]
		spine.append(p - Vector3.UP*18.0)
	spine.append(FINISH)
	return {"key":"hotel","title":"Haunted Hotel","hint":"Follow the lit galleries. Catch the brass lift roof for express service to floor two.","spawn":START,"goal":FINISH,"custom_ground":true,"floor_y":-18.0,"accent":Color("#a6d5bc"),"sky":Color("#937f9c"),"reach_targets":TARGETS,"route_camera":true,"route_intro":true,"route_points":spine,"gold":17500,"silver":23000}

func build_room():
	super.build_room()
	lift = Node3D.new()
	lift.name = "GhostLiftCar"
	add_child(lift)
	lift.position = LIFT_BOARD
	lift_roof = box(Vector3.ZERO,LIFT_SIZE,Color("#ffc477"),"fixture",lift)
	lift_roof.name = "GhostLiftRoof"
	lift_roof.set_meta("solid_fixture",true)
	var body := lift_roof.get_child(0) as StaticBody3D
	body.collision_layer = PLUNGE_SURFACE_LAYER
	body.collision_mask = 0
	body.set_meta("pivot",lift)
	bell = preload("res://prototypes/SignatureCue.gd").install(self,&"bell")
	Art.decorate(self)

func grip(point: Vector2, id: int):
	var previous := attached
	super.grip(point,id)
	if not previous and attached and moving_anchor == lift and not lift_called:
		lift_called = true
		bell.fire()

func advance_swivels(dt: float):
	if lift_called and mode == "play" and not waiting_for_first_shot:
		lift_time = minf(TRIP,lift_time+dt)
		# A diagonal rack-and-pinion service lift: no abrupt acceleration at either landing.
		lift.position = LIFT_BOARD.lerp(LIFT_TOP,smoothstep(0.0,1.0,lift_time/TRIP))
	super.advance_swivels(dt)

func reset():
	super.reset()
	lift_time = 0.0
	lift_called = false
	if is_instance_valid(lift): lift.position = LIFT_BOARD

func _ready():
	super._ready()
	player.collision_mask |= 1<<8
