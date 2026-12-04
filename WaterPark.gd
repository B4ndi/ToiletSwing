extends "res://GiantBathroom.gd"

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

func build_room():
	course_label = "WATER PARK"
	spawn_point.y += 4.0
	pool_surface(Vector3(120, -15, -140), Vector2(380, 420), 2.0)
	box(Vector3(120, -16.5, -140), Vector3(380, 1, 420), Color("#389aab"), "break_floor")
	var apron := box(Vector3(0, -6, 4), Vector3(30, 20, 18), Color("#e2cfaa"), "break_floor") as MeshInstance3D
	apron.material_override = park_matte(Color("#baa68b"))
	# Existing solid bodies now read as the island's retaining wall and the
	# smaller turnaround lookout. Their original collision and aim stay put.
	var plinth := box(Vector3(120, 7, -110), Vector3(56, 46, 260), Color("#8bacc1"), "fixture") as MeshInstance3D
	plinth.material_override = park_matte(Color("#a3947d"))
	# The turnaround splits around a simple obstacle, then the routes rejoin.
	var divide := box(Vector3(120, 7, -300), Vector3(48, 46, 24), Color("#7093aa"), "fixture") as MeshInstance3D
	divide.material_override = park_matte(Color("#968c75"))
	paint_park_structure()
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
		[Vector3(240, 0, -185), "bucket"],
		[Vector3(240, 0, -105), "ring"],
		[Vector3(240, 0, -25), "shower"]
	]
	for fixture in fixtures:
		build_park_fixture(fixture[0], fixture[1])
	# Perimeter scenery is visual only; do not register aim or physics surfaces.
	preload("res://ParkScenery.gd").build(self)

func build_park_fixture(origin: Vector3, kind: String):
	var teal := Color("#53938d")
	var yellow := Color("#e6ad50")
	var coral := Color("#dc856f")
	var ivory := Color("#e8dfbd")
	if kind == "lifeguard":
		for x in [-12.0, 12.0]:
			for z in [-6.0, 6.0]:
				box(origin + Vector3(x, 7, z), Vector3(3, 46, 3), ivory, "fixture")
		for side in [-1, 1]:
			conduit(origin + Vector3(side*12,4,-6),origin + Vector3(side*12,23,6),0.8,coral,true)
			box(origin + Vector3(side*12,27,0),Vector3(1,1,15),ivory)
		box(origin + Vector3(0, 29, 0), Vector3(30, 4, 18), coral, "fixture")
		box(origin + Vector3(0, 25, 0), Vector3(22, 2, 14), yellow, "fixture")
		return
	if kind == "shower":
		var column := origin + Vector3(-18, 0, 0)
		box(column + Vector3(0, 8, 0), Vector3(4, 48, 4), teal, "fixture")
		box(origin + Vector3(-9, 31, 0), Vector3(22, 4, 4), teal, "fixture")
		var head := CylinderMesh.new()
		head.top_radius = 7
		head.bottom_radius = 8
		head.height = 3
		head.radial_segments = 12
		part(self, origin + Vector3(0, 28, 0), head, ivory)
		turned(self, origin + Vector3.UP * 28, [[6.2,1.4],[7.1,1.4],[8.2,-1.3],[7.8,-1.7]], Vector2.ONE, yellow, 12)
		for i in 8:
			var angle := TAU * i / 8.0
			var nozzle := origin + Vector3(4.8*cos(angle),26.45,4.8*sin(angle))
			turned(self,nozzle,[[0.45,0],[0.38,-0.22],[0.12,-0.22]],Vector2.ONE,teal,6).set_meta("solid_fixture",true)
		return
	# Supports stand outside the swing lane; the broad overhead frame is a target.
	for side in [-1, 1]:
		box(origin + Vector3(side * 16, 9, 0), Vector3(3, 50, 3), teal, "fixture")
	box(origin + Vector3(0, 32, 0), Vector3(35, 4, 4), yellow, "fixture")
	if kind == "bucket":
		var bucket := CylinderMesh.new()
		bucket.top_radius = 6
		bucket.bottom_radius = 4
		bucket.height = 8
		bucket.radial_segments = 12
		part(self, origin + Vector3(0, 24, 0), bucket, yellow)
		turned(self, origin + Vector3.UP * 28, [[5.8,-0.6],[6.4,-0.6],[6.4,0.6],[5.8,0.6]], Vector2.ONE, coral, 12)
		for side in [-1, 1]:
			box(origin + Vector3(side * 6, 29, 0), Vector3(1.5, 5, 1.5), coral, "fixture")
	else:
		var ring := TorusMesh.new()
		ring.inner_radius = 4
		ring.outer_radius = 8
		ring.rings = 16
		ring.ring_segments = 8
		part(self, origin + Vector3(0, 24, 0), ring, ivory)
		for i in 4:
			var angle := i * PI / 2
			var strap := origin + Vector3(6*cos(angle),24,6*sin(angle))
			var band := box(strap,Vector3(4.1,3.6,1.4),coral)
			band.rotation.y = -angle
			band.set_meta("solid_fixture",true)
		for side in [-1, 1]:
			conduit(origin + Vector3(side * 5, 25, 0), origin + Vector3(0, 32, 0), 0.8, coral, true)

func paint_park_structure():
	# Recessed lines and cool caps make the warm stone read as a retaining wall.
	var trim := Color("#50716e")
	var split_inside := Color("#7e9f90")
	var split_outside := Color("#b37e6b")
	for side in [-1.0, 1.0]:
		park_trim_box(Vector3(120 + side * 28.03, 28.2, -110), Vector3(0.08, 1.35, 255), trim)
		for z in [-214.0, -178.0, -142.0, -106.0, -70.0, -34.0, 2.0]:
			park_trim_box(Vector3(120 + side * 28.04, 8.0, z), Vector3(0.10, 36, 0.36), Color("#8b806c"))
		park_trim_box(Vector3(120 + side * 24.04, 27.5, -300), Vector3(0.1, 1.4, 22), trim)
		var side_colour := split_inside if side > 0 else split_outside
		# These are painted into existing island faces, not new obstacles or catches.
		park_trim_box(Vector3(120, 27.5, -300 + side * 12.04), Vector3(46, 1.4, 0.1), side_colour)
		for x in [106.0, 120.0, 134.0]:
			var slash := park_trim_box(Vector3(x, 24.3, -300 + side * 12.05),
				Vector3(3.5, 0.5, 0.12), side_colour)
			slash.rotation.z = side * 0.37
	park_trim_box(Vector3(120, 28.2, -240.03), Vector3(54, 1.35, 0.08), trim)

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
		box(pos, Vector3(44, 2, 44), DECK_PORCELAIN, "fixture").hide()
		# A wraparound edge rather than four disconnected strips. Retain square deck collision.
		var fascia := SLIDE_ROSE.darkened(0.12) if height == 69.0 else DECK_TEAL
		park_round_prism(pos, Vector3(44, 1.1, 44), 1.5, fascia)
		for y in [-0.76, 0.76]:
			park_round_prism(pos + Vector3.UP * y, Vector3(43.75, 0.48, 43.75), 1.45, DECK_PORCELAIN)
	build_slide(center + Vector3(-22, 70, -10), Vector3(-18, 29, -200), SLIDE_ROSE)
	build_slide(center + Vector3(-22, 66, 10), Vector3(-22, 29, -55), SLIDE_APRICOT)
	build_slide(center + Vector3(22, 70, -10), Vector3(260, 29, -200), SLIDE_TEAL)
	build_slide(center + Vector3(22, 66, 10), Vector3(262, 29, -55), SLIDE_BLUE)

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
			park_round_prism(Vector3(point.x, -14.6, point.z), Vector3(3.6, 0.75, 3.6), 0.55, SUPPORT_FOOT)
		points.append(point)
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
