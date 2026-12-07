extends "res://GiantBathroom.gd"

const Shore := preload("res://ParkScenery.gd")

const AttractionArt := preload("res://ParkAttractions.gd")

var slide_shortcut: Node3D


func _ready():
	super._ready()
	slide_shortcut = preload("res://SlideShortcut.gd").new()
	slide_shortcut.name = "SlideShortcut"
	add_child(slide_shortcut)
	slide_shortcut.build()


func reset():
	super.reset()
	if is_instance_valid(slide_shortcut):
		slide_shortcut.reset()


func _physics_process(dt: float):
	super._physics_process(dt)
	if is_instance_valid(slide_shortcut) and mode != "play":
		slide_shortcut.cancel()


func prepare_course_move(dt: float):
	super.prepare_course_move(dt)
	if is_instance_valid(slide_shortcut):
		slide_shortcut.prepare_move(self, dt)


func finish_course_move(impact: KinematicCollision3D):
	super.finish_course_move(impact)
	if is_instance_valid(slide_shortcut):
		slide_shortcut.finish_move(self, impact)


func pointer_down(point: Vector2, pointer: int):
	# A launched rider regains normal aim immediately; an active slide is a
	# committed path and a stray phone touch cannot pull them back off it.
	if is_instance_valid(slide_shortcut) and slide_shortcut.active:
		return
	super.pointer_down(point, pointer)


func level_key() -> String: return "level2"
func level_goal() -> Vector3: return Vector3(240, 6, 0)

func camera_target() -> Vector3:
	# Look into the bend before reaching the last outbound fixture. The target
	# moves smoothly across the turnaround and then toward the finish.
	var position := player.position
	var approach := smoothstep(195.0, 275.0, -position.z)
	var turn_target := Vector3(0, 10, -300).lerp(Vector3(150, 10, -300), approach)
	var return_weight := smoothstep(140.0, 220.0, position.x)
	return turn_target.lerp(goal, return_weight)

func course_distance() -> float:
	var course_pos := player.position / 2.0
	if course_pos.x < 55 and course_pos.z > -130:
		return clampf(-course_pos.z, 0, 150) * 600.0 / 420.0
	if course_pos.z < -110 and course_pos.x < 100:
		return (150 + clampf(course_pos.x, 0, 120)) * 600.0 / 420.0
	return (270 + clampf(course_pos.z + 150, 0, 150)) * 600.0 / 420.0

func configure_environment(env: Environment):
	super.configure_environment(env)
	env.background_color = Color("#a1d3d7")
	env.ambient_light_color = Color("#e5eee3")
	env.ambient_light_energy = 0.50

func build_room():
	course_label = "WATER PARK"
	spawn_point.y += 4.0
	var basin := Shore.pool_outline()
	build_curved_basin(basin)
	Shore.build_headland(self,basin)
	var apron := Rounded.place(self, Vector3(0, -6, 4), Rounded.prism(Vector3(30, 20, 18), 7.5), park_matte(Color("#baa68b")), "Rounded launch terrace")
	landscape_body(apron, apron.mesh, "break_floor")
	build_curved_island(Shore.island_outline(), Color("#a3947d"), "Promenade island")
	build_curved_island(Shore.lookout_outline(), Color("#968c75"), "Turn lookout")
	build_slide_tower()
	# Tall fixtures are spaced for larger swings along each leg and both forks.
	var fixtures := [
		[Vector3(0, 0, -25), "shower"],
		[Vector3(0, 0, -105), "bucket"],
		[Vector3(0, 0, -185), "lifeguard"],
		[Vector3(0, 0, -265), "shower"],
		[Vector3(20, 0, -315), "shower"],
		[Vector3(65, 0, -340), "bucket"],
		[Vector3(110, 0, -340), "shower"],
		[Vector3(155, 0, -340), "ring"],
		[Vector3(70, 0, -260), "ring"],
		[Vector3(110, 0, -255), "shower"],
		[Vector3(155, 0, -260), "bucket"],
		[Vector3(214, 0, -310), "shower"],
		[Vector3(240, 0, -265), "shower"],
		# Return leg: steer out to the tall dump bucket, then cut back down under the low ring.
		[Vector3(247, 4, -188), "bucket"],
		[Vector3(231, -3, -111), "ring"],
		[Vector3(230, 0, -76), "lane"],
		[Vector3(240, 0, -25), "shower"]
	]
	for fixture in fixtures:
		build_park_fixture(fixture[0], fixture[1])
	# Dry banks and built park furniture are physical; splashes use real water contact.
	Shore.build(self)

func build_park_fixture(origin: Vector3, kind: String):
	var style := "Rainflower"
	if kind == "bucket":
		style = "Coral Tipping Cup" if origin.x < 10 else ("Golden Tipping Cup" if origin.x < 160 else "Tidal Tipping Cup")
	elif kind == "lifeguard": style = "Lifeguard Perch"
	elif kind == "ring": style = "Rescue Float"
	elif kind == "lane": style = "Lap Line"
	elif origin.z < -335 or (origin.x > 210 and origin.z > -40): style = "Sunshade"
	elif origin.z < -290: style = "Jellybell"
	elif origin.z < -205: style = "Coralshade"
	var attraction := AttractionArt.new().install(self,origin,style)
	# The physical contact and the eligible plunger surface are the rendered
	# mesh itself, not invisible boxes in front of an open bucket or ring.
	landscape_body(attraction,attraction.mesh,"fixture")

func landscape_face(surface: SurfaceTool, poly: PackedVector2Array, y: float, up := true):
	var indices := Geometry2D.triangulate_polygon(poly)
	for i in range(0, indices.size(), 3):
		for k in (range(3) if up else [0,2,1]):
			var p := poly[indices[i+k]]
			surface.set_normal(Vector3.UP if up else Vector3.DOWN)
			surface.set_tangent(Plane(Vector3.RIGHT, 1.0))
			surface.set_uv(p)
			surface.add_vertex(Vector3(p.x,y,p.y))

func cap_mesh(outline: PackedVector2Array, y: float) -> ArrayMesh:
	var faces := SurfaceTool.new()
	faces.begin(Mesh.PRIMITIVE_TRIANGLES)
	landscape_face(faces, outline, y)
	return faces.commit()

func wall_mesh(outline: PackedVector2Array, low: float, high: float, bottom_cap := true) -> ArrayMesh:
	var faces := SurfaceTool.new()
	faces.begin(Mesh.PRIMITIVE_TRIANGLES)
	if bottom_cap:
		landscape_face(faces, outline, high)
		landscape_face(faces, outline, low, false)
	for i in outline.size():
		var a := outline[i]
		var b := outline[(i+1) % outline.size()]
		var normal := Vector3(b.y-a.y, 0.0, a.x-b.x).normalized()
		var bl := Vector3(a.x,low,a.y)
		var br := Vector3(b.x,low,b.y)
		var tl := Vector3(a.x,high,a.y)
		var tr := Vector3(b.x,high,b.y)
		for p in [bl,br,tr,bl,tr,tl]:
			faces.set_normal(normal)
			faces.add_vertex(p)
	return faces.commit()

func landscape_body(parent: Node3D, mesh: ArrayMesh, kind: String) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.add_to_group(kind)
	if kind == "water": body.collision_layer = WATER_LAYER
	parent.add_child(body)
	var collision := CollisionShape3D.new()
	var shape := mesh.create_trimesh_shape()
	shape.backface_collision = true
	collision.shape = shape
	body.add_child(collision)
	return body

func build_curved_basin(outline: PackedVector2Array):
	# The painted water boundary and dry bank are also their exact collision
	# hulls; no rectangular water sheet remains underneath the land.
	var water_mesh := cap_mesh(outline, -15.0)
	var water := park_art_surface(Vector3.ZERO, water_mesh, Color("#408889"))
	water.name = "Curved pool surface"
	water.material_override = preload("res://WaterLook.gd").surface("level2")
	var water_contact := landscape_body(water, water_mesh, "water")
	var bounds := water_mesh.get_aabb()
	bounds.position.y -= 2.0
	bounds.size.y = 2.0
	water_contact.set_meta("pool_bounds", bounds)
	# Water remains the first contact; underlying bed only catches debug or
	# out-of-bounds motion below the actual surface.
	var floor_mesh := cap_mesh(outline, -16.0)
	var floor := park_art_surface(Vector3.ZERO, floor_mesh, Color("#377c80"))
	landscape_body(floor, floor_mesh, "break_floor")
	var dry_bank := Shore.turf_mesh(outline, -14.36, Vector2(120,-145), 0.0, 72.0)
	landscape_body(self, dry_bank, "break_floor")

func build_curved_island(outline: PackedVector2Array, stone: Color, label_text: String):
	var height := Shore.ISLAND_Y
	var solid := wall_mesh(outline, -16.0, height)
	var wall := park_art_surface(Vector3.ZERO, wall_mesh(outline, -16.0, height, false), stone)
	wall.name = label_text
	landscape_body(wall, solid, "fixture")
	var deck := park_art_surface(Vector3.ZERO, cap_mesh(outline, height), Color("#ceb68e"))
	deck.name = "Island walking terrace"
	# A pale waterline and a coping stone, sharing the same actual wall.
	var center := Vector2.ZERO
	for point in outline: center += point
	center /= float(outline.size())
	var emboss := PackedVector2Array()
	for point in outline: emboss.append(Shore.loop_point(point,center,0.075))
	park_art_surface(Vector3.ZERO,wall_mesh(emboss,-14.85,-13.98,false),Color("#7baa9b"))
	park_art_surface(Vector3.ZERO,wall_mesh(emboss,height-0.49,height-0.08,false),Color("#e9dabe"))


# Shared park materials keep the original gold catch fixtures brighter than the scenery.
const FLUME_SIDES := 24
const FLUME_SUBDIVISIONS := 4
const SUPPORT_PAINT := Color("#82938a")
const SUPPORT_FOOT := Color("#5e756e")
const DECK_PORCELAIN := Color("#d9cbb2")
const DECK_TEAL := Color("#56796d")
const SLIDE_ROSE := Color("#a8757b")
const SLIDE_APRICOT := Color("#b98867")
const SLIDE_TEAL := Color("#63897c")
const SLIDE_BLUE := Color("#6d8994")
var park_matte_cache := {}

func park_matte(colour: Color, roughness := 0.72) -> StandardMaterial3D:
	var key := "%s/%s" % [colour.to_html(), roughness]
	if not park_matte_cache.has(key):
		var finish := StandardMaterial3D.new()
		finish.albedo_color = colour
		finish.metallic = 0
		finish.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
		finish.roughness = roughness
		park_matte_cache[key] = finish
	return park_matte_cache[key]

func park_art_surface(pos: Vector3, mesh: Mesh, colour: Color, roughness := 0.72) -> MeshInstance3D:
	var model := MeshInstance3D.new()
	model.mesh = mesh
	model.material_override = park_matte(colour, roughness)
	model.set_meta("solid_fixture", true)
	add_child(model)
	model.position = pos
	return model

func park_round_prism(pos: Vector3, size: Vector3, radius: float, colour: Color):
	# A near-square footprint rounds the visible edge just inside the existing hull.
	var outline := PackedVector3Array()
	var normals := PackedVector3Array()
	var half := Vector3(size.x, 0, size.z) * 0.5
	var r := minf(radius, minf(half.x, half.z))
	for corner in 4:
		var mid := PI * 0.5 * corner + PI * 0.25
		var center := Vector3(signf(cos(mid)) * (half.x-r), 0, signf(sin(mid)) * (half.z-r))
		for step in 5:
			var angle := PI * 0.5 * corner + PI * 0.5 * step / 4.0
			var normal := Vector3(cos(angle), 0, sin(angle))
			outline.append(center + normal * r)
			normals.append(normal)
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var up := Vector3.UP * size.y * 0.5
	for i in outline.size():
		var j := (i + 1) % outline.size()
		park_vertex(surface, outline[i]-up, normals[i])
		park_vertex(surface, outline[j]-up, normals[j])
		park_vertex(surface, outline[j]+up, normals[j])
		park_vertex(surface, outline[i]-up, normals[i])
		park_vertex(surface, outline[j]+up, normals[j])
		park_vertex(surface, outline[i]+up, normals[i])
		park_vertex(surface, up, Vector3.UP)
		park_vertex(surface, outline[i]+up, Vector3.UP)
		park_vertex(surface, outline[j]+up, Vector3.UP)
		park_vertex(surface, -up, Vector3.DOWN)
		park_vertex(surface, outline[j]-up, Vector3.DOWN)
		park_vertex(surface, outline[i]-up, Vector3.DOWN)
	park_art_surface(pos, surface.commit(), colour)

const Rounded := preload("res://RoundedCourseMesh.gd")

func balcony_ring(size:Vector3,radius:float)->ArrayMesh:
	# The stair physically rises inside an open well; neither paint nor
	# collision should place a solid plate across each flight.
	var st:=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var loop:=Rounded.rounded_rect(Vector2(size.x,size.z),radius)
	var up:=Vector3.UP*size.y*0.5
	for i in loop.size():
		var a:=Vector3(loop[i].x,0,loop[i].y)
		var q:=loop[(i+1)%loop.size()]
		var b:=Vector3(q.x,0,q.y)
		var u:=a.normalized()*12.05;var v:=b.normalized()*12.05
		for quad in [[a+up,b+up,v+up,u+up,Vector3.UP],[a-up,b-up,v-up,u-up,Vector3.DOWN],
			[a-up,b-up,b+up,a+up,(a+b).normalized()],[u-up,v-up,v+up,u+up,-(u+v).normalized()]]:
			var point_a:Vector3=quad[0];var point_b:Vector3=quad[1];var point_c:Vector3=quad[2]
			var front:bool=-(point_b-point_a).cross(point_c-point_a).dot(quad[4])>0
			for j in ([0,1,2,0,2,3] if front else [0,2,1,0,3,2]):
				st.set_normal(quad[4]);st.add_vertex(quad[j])
	return st.commit()

func build_slide_tower():
	var center := Vector3(120, 0, -110)
	for x in [-19.0, 19.0]:
		for z in [-19.0, 19.0]:
			var pos := center + Vector3(x, 30, z)
			box(pos, Vector3(4, 92, 4), SUPPORT_PAINT, "fixture").hide()
			park_round_prism(pos, Vector3(4, 92, 4), 0.42, SUPPORT_PAINT)
			park_round_prism(center + Vector3(x, 32.4, z), Vector3(4.25, 1.5, 4.25), 0.55, SUPPORT_FOOT)
	for height in [35.0, 52.0, 69.0]:
		var pos := center + Vector3(0, height, 0)
		var fascia := SLIDE_ROSE.darkened(0.12) if height == 69.0 else DECK_TEAL
		# Deep curves read as balconies from the water, not softened cubes.
		# Retain broad shoulders where the flumes touch the two sides.
		var deck := Rounded.place(self, pos, balcony_ring(Vector3(44, 2, 44), 10.5),
			park_matte(fascia), "Slide tower curved deck")
		landscape_body(deck, deck.mesh, "fixture")
		# Outer caps sit above the fascia instead of sharing its faces.
		for y in [-1.054, 1.054]:
			var cap:=Rounded.place(self, pos + Vector3.UP * y, balcony_ring(Vector3(44.06, 0.15, 44.06), 10.52),
				park_matte(DECK_PORCELAIN), "Porcelain coping")
			landscape_body(cap,cap.mesh,"fixture")
	build_tower_stair(center)
	build_slide(center + Vector3(-22, 70, -10), Vector3(-18, 29, -200), SLIDE_ROSE)
	build_slide(center + Vector3(-22, 66, 10), Vector3(-22, 29, -55), SLIDE_APRICOT)
	build_slide(center + Vector3(22, 70, -10), Vector3(260, 29, -200), SLIDE_TEAL)
	build_slide(center + Vector3(22, 66, 10), Vector3(262, 29, -55), SLIDE_BLUE)

func build_tower_stair(center:Vector3):
	var st:=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var steps:=111
	var lo:=Shore.ISLAND_Y+0.03;var hi:=70.02
	for i in steps:
		var p:=float(i)/steps;var q:=float(i+1)/steps
		var a:=(p*2.5-0.2)*TAU;var b:=(q*2.5-0.2)*TAU
		var axis:=Vector3(cos(a),0,sin(a));var bx:=Vector3(cos(b),0,sin(b))
		var ya:=lerpf(lo,hi,p);var yb:=lerpf(lo,hi,q)
		var A:=axis*7.2+Vector3.UP*yb;var B:=bx*7.2+Vector3.UP*yb
		var C:=bx*12.4+Vector3.UP*yb;var D:=axis*12.4+Vector3.UP*yb
		var drop:=Vector3.DOWN*(yb-ya+0.30)
		for spec in [[A,B,C,Vector3.UP],[A,C,D,Vector3.UP],[A,D,D+drop,-axis.cross(Vector3.UP)],[A,D+drop,A+drop,-axis.cross(Vector3.UP)],
			[D,C,C+drop,axis],[D,C+drop,D+drop,axis]]:
			for j in 3:
				st.set_normal(spec[3]);st.add_vertex(spec[j])
	var mesh:=st.commit()
	var model:=park_art_surface(center,mesh,Color("#e9d3ae"));model.name="Helical tower stair"
	var mat:=park_matte(Color("#e9d3ae")).duplicate() as StandardMaterial3D
	mat.cull_mode=BaseMaterial3D.CULL_DISABLED;model.material_override=mat
	landscape_body(model,mesh,"fixture")

# Art-only parts must not generate a new aim surface in the shared room builder.
func park_trim_box(center: Vector3, size: Vector3, colour: Color) -> MeshInstance3D:
	var trim := box(center, size, colour) as MeshInstance3D
	trim.material_override = park_matte(colour)
	trim.set_meta("solid_fixture", true)
	return trim

func park_vertex(surface: SurfaceTool, vertex: Vector3, normal: Vector3):
	surface.set_normal(normal)
	surface.add_vertex(vertex)

func park_flume_centers(collision_points: PackedVector3Array) -> PackedVector3Array:
	var centers := PackedVector3Array()
	for i in range(collision_points.size() - 1):
		var a := collision_points[i]
		var b := collision_points[i+1]
		var previous := collision_points[i-1] if i > 0 else 2*a-b
		var following := collision_points[i+2] if i+2 < collision_points.size() else 2*b-a
		for sample in FLUME_SUBDIVISIONS:
			var t := float(sample) / FLUME_SUBDIVISIONS
			# Blend the curve with the original segment to stay near the aim hull.
			centers.append(a.lerp(b, t).lerp(a.cubic_interpolate(b, previous, following, t), 0.52))
	centers.append(collision_points[-1])
	return centers

func park_flume_tangent(points: PackedVector3Array, index: int) -> Vector3:
	return (points[mini(index + 1, points.size() - 1)] -
		points[maxi(index - 1, 0)]).normalized()

func park_flume_ribbon(points: PackedVector3Array, radius: float, colour: Color):
	# Keep the rounded tube, but bias light toward broad, matte sectors. The
	# silhouette is unchanged; shorter highlight bands make it feel less glossy.
	var rings: Array[PackedVector3Array] = []
	var normals: Array[PackedVector3Array] = []
	var side_axis := Vector3.ZERO
	for i in points.size():
		var along := park_flume_tangent(points, i)
		side_axis = Vector3.UP.cross(along).normalized() if i == 0 else side_axis.slide(along).normalized()
		var other_axis := side_axis.cross(along).normalized()
		var ring := PackedVector3Array()
		var radial := PackedVector3Array()
		for side in FLUME_SIDES:
			var angle := TAU * side / FLUME_SIDES
			var normal := side_axis*cos(angle) + other_axis*sin(angle)
			radial.append(normal)
			ring.append(points[i] + normal * radius)
		rings.append(ring)
		normals.append(radial)
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(1, rings.size()):
		for side in FLUME_SIDES:
			var edge := (side + 1) % FLUME_SIDES
			@warning_ignore("integer_division")
			var sector := (side / 3) * 3 + 1
			for pair in [Vector2i(i-1, side), Vector2i(i-1, edge), Vector2i(i, edge),
					Vector2i(i-1, side), Vector2i(i, edge), Vector2i(i, side)]:
				var normal := normals[pair.x][pair.y].lerp(normals[pair.x][sector], 0.44).normalized()
				park_vertex(surface, rings[pair.x][pair.y], normal)
	var start_normal := -park_flume_tangent(points, 0)
	var end_normal := park_flume_tangent(points, points.size() - 1)
	for side in FLUME_SIDES:
		var edge := (side + 1) % FLUME_SIDES
		park_vertex(surface, points[0], start_normal)
		park_vertex(surface, rings[0][edge], start_normal)
		park_vertex(surface, rings[0][side], start_normal)
		park_vertex(surface, points[-1], end_normal)
		park_vertex(surface, rings[-1][side], end_normal)
		park_vertex(surface, rings[-1][edge], end_normal)
	park_art_surface(Vector3.ZERO, surface.commit(), colour, 0.81)

func park_flume_collar(center: Vector3, direction: Vector3, width: float, radius: float, colour: Color):
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = width
	mesh.radial_segments = FLUME_SIDES
	mesh.cap_top = false
	mesh.cap_bottom = false
	var collar := park_art_surface(center, mesh, colour, 0.81)
	collar.basis = Basis(Quaternion(Vector3.UP, direction))

func build_slide(start: Vector3, end: Vector3, colour: Color):
	var points := PackedVector3Array([start])
	for i in range(1, 17):
		var t := float(i) / 16.0
		var point := start.lerp(end, t)
		point.z += sin(t * TAU * 1.5) * 18 * sin(PI * t)
		conduit(points[i-1], point, 4.4, colour, true)
		# Only hide the render mesh; the original solid/aim collision stays active.
		var collider_segment := get_child(get_child_count() - 1) as MeshInstance3D
		collider_segment.hide()
		if i % 4 == 0:
			var height := point.y + 16.0
			var pos := Vector3(point.x, (point.y - 16) / 2, point.z)
			box(pos, Vector3(2.5, height, 2.5), SUPPORT_PAINT, "fixture").hide()
			park_round_prism(pos, Vector3(2.5, height, 2.5), 0.28, SUPPORT_PAINT)
			# Low-profile bolted saddle and shoe, not blocky pads.
			park_round_prism(point - Vector3.UP * 3.95, Vector3(4.85, 0.68, 3.3), 0.42, DECK_PORCELAIN)
			park_round_prism(point - Vector3.UP * 4.55, Vector3(3.05, 0.55, 2.85), 0.34, SUPPORT_FOOT)
			# Seat the visual footing on the -16 m pool bed instead of
			# banding the column over a full metre above the bottom.
			# The hidden pre-existing pillar is still the only collider.
			park_round_prism(Vector3(point.x, -15.57, point.z), Vector3(3.6, 0.88, 3.6), 0.55, SUPPORT_FOOT)
		points.append(point)
	# These four enclosed flumes used to end as blind flat plugs 44 m
	# above the pool. Carry their plumbing down into the water outside
	# the optional open chute. There is now no fake mid-air slide mouth.
	var out := Vector3.RIGHT if end.x > 120 else Vector3.LEFT
	var tangent := points[-2].direction_to(points[-1])
	var elbow_base:=end+tangent*5.0
	for extra:Vector3 in [elbow_base, elbow_base+out*13.0+Vector3.DOWN*2.0,
		elbow_base+out*19.1+Vector3.DOWN*8.5, elbow_base+out*23.0+Vector3.DOWN*19,
		elbow_base+out*24.6+Vector3.DOWN*33, elbow_base+out*25.4+Vector3.DOWN*47]:
		conduit(points[-1],extra,4.4,colour,true)
		var joint:=get_child(get_child_count()-1) as MeshInstance3D
		joint.hide()
		points.append(extra)
	var visual_centers := park_flume_centers(points)
	park_flume_ribbon(visual_centers, 4.28, colour)
	for i in [4, 8, 12]:
		var j: int = i * FLUME_SUBDIVISIONS
		park_flume_collar(points[i], park_flume_tangent(visual_centers, j), 0.50, 4.35, colour.darkened(0.09))
	for i in [0, visual_centers.size() - 1]:
		var inset := 0.32 if i == 0 else -0.32
		var direction := park_flume_tangent(visual_centers, i)
		park_flume_collar(visual_centers[i] + direction * inset, direction, 0.62, 4.42, DECK_PORCELAIN)

func ready_to_swing():
	super.ready_to_swing()
	title.text = "Water Park"
	detail.text = "840 m   ·   ★★★ 50 s   ·   ★★ 70 s\nCoins  %d" % wallet
	if best_ms > 0: detail.text += "   ·   Best  %.2f s" % (best_ms / 1000.0)

func stars_for_time(ms: int) -> int:
	if ms <= 50000: return 3
	if ms <= 70000: return 2
	return 1

func build_finish():
	build_roll()
	roll.scale = Vector3.ONE * 3
	box(Vector3(goal.x, -0.1, goal.z), Vector3(29, 0.2, 21), Color("#d9d4b9"), "finish_pad")

	# The pad is a viewing pier, not an unsupported tile above the pool.
	for dz: float in [-7.4, 7.4]:
		var girder := box(Vector3(goal.x, -0.62, goal.z+dz), Vector3(24.0,0.86,1.1), Color("#6f8178"), "break_floor")
		girder.name = "Finish pier girder"
		girder.get_child(0).collision_layer = preload("res://SlideShortcut.gd").STRUCTURE_LAYER
		for dx: float in [-10.5, 10.5]:
			var pile := box(Vector3(goal.x+dx,-8.52,goal.z+dz),Vector3(1.15,15.1,1.15), Color("#727d74"), "break_floor")
			pile.name = "Finish pier pile"
			pile.get_child(0).collision_layer = preload("res://SlideShortcut.gd").STRUCTURE_LAYER
