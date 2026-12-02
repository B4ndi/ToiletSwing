extends "res://Bathroom.gd"

# Plan coordinates are east and north in metres. Paired cubic sections keep
# the surrounding deck joined to the waterline, including at the bridge neck.
const SHORE := [
	Vector2(-39,-4), Vector2(-40,-15), Vector2(-33,-20), Vector2(-22,-20),
	Vector2(-10,-20), Vector2(-5,-11), Vector2(3,-11),
	Vector2(13,-11), Vector2(12,-21), Vector2(25,-20),
	Vector2(36,-19), Vector2(40,-12), Vector2(40,-1),
	Vector2(40,13), Vector2(34,21), Vector2(23,21),
	Vector2(13,21), Vector2(11,13), Vector2(3,13),
	Vector2(-5,13), Vector2(-9,20), Vector2(-22,19),
	Vector2(-34,19), Vector2(-40,11), Vector2(-39,-4)]
const BASIN := [
	Vector2(-32,0), Vector2(-32,-7), Vector2(-26,-12), Vector2(-19,-12),
	Vector2(-10,-12), Vector2(-5,-2), Vector2(2,-2),
	Vector2(10,-2), Vector2(14,-12), Vector2(23,-12),
	Vector2(30,-12), Vector2(33,-7), Vector2(33,0),
	Vector2(33,9), Vector2(28,13), Vector2(23,13),
	Vector2(14,13), Vector2(10,4), Vector2(2,4),
	Vector2(-6,4), Vector2(-8,12), Vector2(-18,12),
	Vector2(-26,12), Vector2(-32,8), Vector2(-32,0)]
const DECK := Color("#b5b5b0")
const FRAME := Color("#777d80")
const SLAB := Color("#a1a5a5")
const WATER := Color("#709b9e")
const WATERLINE := -0.65
var pool_outline: PackedVector2Array

func _ready():
	spawn_point = Vector3(-30,0.38,15.3)
	landing_mark = Vector3(32.0,7.3,-5.0)
	goal = landing_mark + Vector3.UP*1.1
	landing_radius = 4
	course_label = "THE LIDO"
	next_course = "res://Bathroom.tscn"
	launch_tutorial = false
	free_swing = true
	sunlight_energy = 0.65
	chase.stall_clearance_height = 9.0
	super._ready()

func configure_environment(environment: Environment):
	environment.background_color = Color("#d0d4d5")
	environment.ambient_light_energy = 0.32
	environment.tonemap_mode = Environment.TONE_MAPPER_LINEAR

func outline(points: Array) -> PackedVector2Array:
	var result := PackedVector2Array()
	for i in range(0,points.size()-1,3):
		var a: Vector2 = points[i]
		for step in 8:
			result.append(a.bezier_interpolate(points[i+1],points[i+2],points[i+3],step/8.0))
	return result

func world_point(point: Vector2, height: float) -> Vector3:
	return Vector3(point.x,height,-point.y)

func triangle(surface: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, outward: Vector3):
	# Godot renders clockwise faces.
	if (b-a).cross(c-a).dot(outward)>0:
		var swap := b
		b = c
		c = swap
	for vertex in [a,b,c]:
		surface.set_normal(outward.normalized())
		surface.add_vertex(vertex)

func add_surface(label_name: String, surface: SurfaceTool, color: Color, group: String) -> StaticBody3D:
	var model := MeshInstance3D.new()
	model.name = label_name
	model.mesh = surface.commit()
	var finish := StandardMaterial3D.new()
	finish.albedo_color = color
	finish.roughness = 0.95
	if group == "water":
		finish.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		finish.albedo_color.a = 0.72
	model.material_override = finish
	add_child(model)
	model.create_trimesh_collision()
	var body := model.get_child(0) as StaticBody3D
	body.add_to_group(group)
	if group == "water": body.collision_layer = WATER_LAYER
	return body

func basin_floor_y(x: float) -> float:
	return lerpf(-3.5,-6.5,clampf((x+4)/12,0,1))

func build_ground():
	var outside := outline(SHORE)
	pool_outline = outline(BASIN)
	var paving := SurfaceTool.new()
	var walls := SurfaceTool.new()
	var bed := SurfaceTool.new()
	var water := SurfaceTool.new()
	for surface in [paving,walls,bed,water]: surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in outside.size():
		var j := (i+1)%outside.size()
		var a := world_point(outside[i],0)
		var b := world_point(outside[j],0)
		var c := world_point(pool_outline[j],0)
		var d := world_point(pool_outline[i],0)
		triangle(paving,a,b,c,Vector3.UP)
		triangle(paving,a,c,d,Vector3.UP)
		var low_c := world_point(pool_outline[j],basin_floor_y(c.x))
		var low_d := world_point(pool_outline[i],basin_floor_y(d.x))
		var inward := Vector3.UP.cross(c-d)
		triangle(walls,d,c,low_c,inward)
		triangle(walls,d,low_c,low_d,inward)
		var outer_normal := (b-a).cross(Vector3.UP)
		triangle(walls,b,a,a+Vector3.DOWN,outer_normal)
		triangle(walls,b,a+Vector3.DOWN,b+Vector3.DOWN,outer_normal)
	var indices := Geometry2D.triangulate_polygon(pool_outline)
	for i in range(0,indices.size(),3):
		var a := world_point(pool_outline[indices[i]],WATERLINE)
		var b := world_point(pool_outline[indices[i+1]],WATERLINE)
		var c := world_point(pool_outline[indices[i+2]],WATERLINE)
		triangle(water,a,b,c,Vector3.UP)
		a.y = basin_floor_y(a.x)
		b.y = basin_floor_y(b.x)
		c.y = basin_floor_y(c.x)
		triangle(bed,a,b,c,Vector3.UP)
	add_surface("PerimeterDeck",paving,DECK,"floor")
	add_surface("PoolWalls",walls,SLAB,"fixture")
	add_surface("PoolBed",bed,FRAME,"floor")
	var liquid := add_surface("ConnectedPools",water,WATER,"water")
	liquid.set_meta("pool_bounds",AABB(Vector3(-32,-6.5,-13),Vector3(65,6.5+WATERLINE,25)))

func water_contains(point: Vector3) -> bool:
	return Geometry2D.is_point_in_polygon(Vector2(point.x,-point.z),pool_outline)

func structure(label_name: String) -> Node3D:
	var parent := Node3D.new()
	parent.name = label_name
	add_child(parent)
	return parent

func grip(center: Vector3, size: Vector3, parent: Node3D, bias := 0.0) -> MeshInstance3D:
	var beam := box(center,size,FRAME,"floor",parent) as MeshInstance3D
	lanes.add(beam,Vector3.RIGHT,size.x,bias)
	return beam

func build_room():
	build_ground()
	var changing := structure("ChangingRooms")
	box(Vector3(-25.5,2,17.45),Vector3(13,4,0.22),SLAB,"start_stall",changing)
	box(Vector3(-31.9,2,13.75),Vector3(0.22,4,3.2),SLAB,"start_stall",changing)
	# Leave the stall bay open to the sky so the opening swing clears its roof.
	box(Vector3(-22,4.0,15.1),Vector3(5.8,0.3,4.8),SLAB,"start_stall",changing)
	grip(Vector3(-24.8,5.5,12.0),Vector3(8.7,0.36,0.55),changing)
	box(Vector3(-29,2.68,12.0),Vector3(0.24,5.36,0.3),FRAME,"start_stall",changing)
	box(Vector3(-20.6,2.68,13.0),Vector3(0.24,5.36,0.3),FRAME,"start_stall",changing)
	box(Vector3(-20.6,5.50,12.5),Vector3(0.30,0.36,1.3),FRAME,"start_stall",changing)
	var canopy := structure("CoveredWaveDeck")
	box(Vector3(-22.5,8.2,-14.5),Vector3(19,0.42,3.8),SLAB,"floor",canopy)
	for x in [-30.5,-15.0]:
		box(Vector3(x,4,-15.9),Vector3(0.5,8,0.5),FRAME,"fixture",canopy)
	grip(Vector3(-22.5,7.72,-12.55),Vector3(19,0.46,0.55),canopy,-3.0)
	var bridge := structure("RescueBridge")
	box(Vector3(1.9,8.95,-1),Vector3(4.8,0.50,14),SLAB,"floor",bridge)
	for z in [-7.7,5.7]:
		for x in [-0.23,4.03]:
			box(Vector3(x,4.35,z),Vector3(0.48,8.7,0.48),FRAME,"fixture",bridge)
		# Ramps turn along each bank, leaving an east-west passage under the span.
		var side := 1.0 if z<0 else -1.0
		var top := Vector3(1.9+side*2.4,9.2,z)
		var foot := top+Vector3(side*12.5,-9.2,-side*7)
		var along := top.direction_to(foot)
		var across := along.cross(Vector3.UP).normalized()
		var up := across.cross(along).normalized()
		var ramp := box((foot+top)*0.5-up*0.16,Vector3(foot.distance_to(top),0.32,1.9),SLAB,"floor",bridge)
		ramp.basis = Basis(along,up,across)
	grip(Vector3(1.9,8.46,-1),Vector3(4.8,0.48,0.68),bridge)
	var tower := structure("HighDive")
	for x in [31.1,35.6]:
		for z in [-10.6,-7.6]:
			box(Vector3(x,3.75,z),Vector3(0.62,20.5,0.62),FRAME,"fixture",tower)
	box(Vector3(33.35,7.1,-7.1),Vector3(6.0,0.4,8.8),SLAB,"floor",tower)
	box(Vector3(33.35,14.0,-7.8),Vector3(5.7,0.5,7),SLAB,"floor",tower)
	grip(Vector3(27.5,14.0,-7.8),Vector3(7.5,0.48,1.8),tower)

func build_finish():
	build_roll()

func ready_to_swing():
	super.ready_to_swing()
	title.text = "The Lido"
	detail.text = "Hold to swing out of the changing rooms. The diving tower stands across the water."

func _physics_process(dt: float):
	var last := player.position
	super._physics_process(dt)
	if mode != "play" or roll_secured or last.is_equal_approx(player.position): return
	var nearest := Geometry3D.get_closest_point_to_segment(goal,last,player.position)
	if nearest.distance_to(goal) < 1.65 and surface_hit(nearest,goal,1).is_empty():
		collect_roll()
