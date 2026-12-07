extends RefCounted
## Solid scenery. The grippable steel under each cabin is owned by the route.
const SNOW := Color("#c6dbe2")
const ICE := Color("#9eb9c9")
const STONE := Color("#839aa8")
const RIDGE := Color("#678699")
const STEEL := Color("#3a5865")
const SLATE := Color("#304956")
const GLASS := Color("#264857")
const WINDOW_BLUE := Color("#608e9d")
const ORANGE := Color("#cf4f32")
const DARK_RED := Color("#973d36")
const LOW_TEAL := Color("#257e7f")
const CREAM := Color("#f7e8c9")
const WOOD := Color("#845747")
const PINE := Color("#254e52")
const PINE_LIT := Color("#365e65")
const CABLE_Y := 13.2

static func decorate(game: Node3D, spec: Dictionary) -> void:
	var art := Node3D.new()
	art.name = "Alpine Lift Scenery"
	game.add_child(art)
	var spawn: Vector3 = spec.get("spawn", Vector3.ZERO)
	var goal: Vector3 = spec["goal"]
	var bottom: float = spec["floor_y"]
	var targets: Array = spec["reach_targets"]
	var route: PackedVector3Array = spec["route_points"]
	landscape(game, art, route, bottom)
	if game.has_method("powder_surface"):
		powder_bowl(game, art)
	var stations: Array[Vector3] = [spawn + Vector3(-8.0, 15.0, 12.5)]
	for index in targets.size():
		var target: Array = targets[index]
		var center: Vector3 = target[1]
		var size: Vector3 = target[2]
		cabin(game, art, center, size, index, String(target[0]) == "RescueLift")
		stations.append(center + cabin_offset(index) + Vector3(0.0, CABLE_Y, 0.0))
	stations.append(goal + Vector3(0.0, 13.0, -11.8))
	for index in stations.size() - 1:
		lift_span(game, art, stations[index], stations[index + 1])
	for index in range(1, stations.size() - 1, 2):
		var point := stations[index]
		var direction := stations[mini(index + 1, stations.size() - 1)] - stations[maxi(index - 1, 0)]
		direction.y = 0.0
		var cross := Vector3(-direction.z, 0.0, direction.x).normalized()
		var side := -1.0 if index % 4 == 1 and index!=17 else 1.0
		var foot := point + cross * side * 32.0
		foot.y = bottom - 0.60
		pylon(game, art, foot, point)
	base_station(game, art, spawn)
	arrival_station(game, art, goal, bottom)
	# Cabins already have precise static bodies; their trim is not a second obstacle.
	var occupied: Array = art.find_children("Gondola *","Node3D",true,false)
	occupied.append(art.find_child("Ski surface paint",true,false))
	preload("res://prototypes/VenueShell.gd").install(game,[art],occupied)
	# Child _ready builds the Environment before generating course geometry. The
	# local resource can be tuned without modifying another course or physics.
	for child in game.get_children():
		if child is WorldEnvironment:
			var env: Environment = child.environment
			env.background_color = Color("#a8cfe1")
			env.ambient_light_color = Color("#d6eaf2")
			env.ambient_light_energy = 0.30
			env.fog_enabled = true
			env.fog_light_color = Color("#becfe1")
			env.fog_density = 0.00105
			break

static func cube(game: Node3D, parent: Node3D, p: Vector3, dims: Vector3, shade: Color) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = dims
	var model := game.part(parent, p, mesh, shade) as MeshInstance3D
	model.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return model

static func beam(game: Node3D, parent: Node3D, a: Vector3, b: Vector3, width: float, shade: Color) -> void:
	var heading := b - a
	if heading.length_squared() < 0.0001:
		return
	var frame := cube(game, parent, (a + b) * 0.5, Vector3(width, heading.length(), width), shade)
	frame.basis = Basis(Quaternion(Vector3.UP, heading.normalized()))

static func lettering(parent: Node3D, p: Vector3, words: String, pixel: float, shade := CREAM) -> void:
	var text := Label3D.new()
	text.text = words
	text.font_size = 70
	text.pixel_size = pixel
	text.modulate = shade
	text.outline_size = 8
	text.outline_modulate = SLATE
	parent.add_child(text)
	text.position = p

# The rider shell and ski animation share this exact piste. The plunger ignores it.
static func powder_bowl(game: Node3D, parent: Node3D) -> void:
	var root := Node3D.new()
	root.name = "Powder Bowl Ski Jump"
	parent.add_child(root)
	var paint := Node3D.new()
	paint.name = "Ski surface paint"
	root.add_child(paint)
	var surface := SurfaceTool.new()
	var edge := SurfaceTool.new()
	var stripe := SurfaceTool.new()
	var tracks := SurfaceTool.new()
	var markings := SurfaceTool.new()
	for tool in [surface, edge, stripe, tracks, markings]: tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var steps := 64
	for i in steps:
		var s0 := float(i)
		var s1 := float(i + 1)
		var w0: float = game.powder_width(s0)
		var w1: float = game.powder_width(s1)
		# The banks are nonlinear across X. A single edge-to-edge panel
		# bridges above the true trough and visibly swallows the rider.
		powder_strip(game, surface, s0, s1, w0, w1, -0.092, 20)
		# Faint paired groom lines give snow texture without cluttering the path.
		for lane: float in [-1.45, 1.45]:
			var t0: Vector3 = game.powder_surface(s0,lane-0.07)+Vector3.UP*-0.071
			var t1: Vector3 = game.powder_surface(s0,lane+0.07)+Vector3.UP*-0.071
			var t2: Vector3 = game.powder_surface(s1,lane+0.07)+Vector3.UP*-0.071
			var t3: Vector3 = game.powder_surface(s1,lane-0.07)+Vector3.UP*-0.071
			quad(tracks,t0,t1,t2,t3,false)
		for side: float in [-1.0,1.0]:
			var e0: Vector3 = game.powder_surface(s0, side*w0)
			var e1: Vector3 = game.powder_surface(s1, side*w1)
			quad(edge,e0,e1,e1+Vector3.DOWN*1.7,e0+Vector3.DOWN*1.7,false)
			var m0: Vector3 = game.powder_surface(s0, side*(w0-0.43)) + Vector3.UP*-0.071
			var m1: Vector3 = game.powder_surface(s1, side*(w1-0.43)) + Vector3.UP*-0.071
			var n0: Vector3 = game.powder_surface(s0, side*(w0-0.14)) + Vector3.UP*-0.071
			var n1: Vector3 = game.powder_surface(s1, side*(w1-0.14)) + Vector3.UP*-0.071
			quad(stripe,m0,n0,n1,m1,false)
	finish_mesh(root,surface,Color("#aacbd4"))
	finish_mesh(root,edge,Color("#548da7"))
	finish_mesh(paint,stripe,Color("#f58a52"))
	finish_mesh(paint,tracks,Color("#76a6b2"))
	# Red flags start where the player may tap; the rider remains clear.
	for distance: float in [5.0, 15.0, 25.0, 35.0, 44.0, 52.0, 63.0]:
		var width: float = game.powder_width(distance)
		for side: float in [-1.0,1.0]:
			var foot: Vector3 = game.powder_surface(distance,side*(width+0.5))
			var height := 3.4 if distance >= 52.0 else 2.4
			beam(game,root,foot,foot+Vector3.UP*height,0.14,SLATE)
			var flag := cube(game,root,foot+Vector3.UP*(height-0.52)+Vector3.RIGHT*side*0.65,Vector3(1.3,0.75,0.10),ORANGE if distance >= 52.0 else LOW_TEAL)
			flag.rotation.y = 0.1
	# The launch paints hug the bank instead of bridging it as fake rails.
	for distance: float in [52.0, 56.0, 60.0, 63.0]:
		var left := distance - 0.10
		var right := distance + 0.10
		powder_strip(game, markings, left, right, game.powder_width(left)-0.25, game.powder_width(right)-0.25, -0.071, 20)
	finish_mesh(paint,markings,ORANGE)
	# Modest lead-in sign faces the approach and explains the choice.
	var entry: Vector3 = game.powder_surface(5.0,-game.powder_width(5.0)-2.1)
	beam(game,root,entry,entry+Vector3.UP*4.8,0.24,STEEL)
	var board := cube(game,root,entry+Vector3.UP*4.0,Vector3(6.4,1.55,0.24),SLATE)
	lettering(board,Vector3(0,0,0.15),"POWDER RUN",0.009,CREAM)
	for side: float in [-1.0,1.0]:
		var finish: Vector3 = game.powder_surface(63.0,side*game.powder_width(63.0)*0.78)
		var support := Vector3(finish.x,float(game.prototype_spec().floor_y)-1.0,finish.z)
		beam(game,root,support,finish+Vector3.DOWN*0.12,0.65,STEEL)
static func powder_strip(game: Node3D, tool: SurfaceTool, s0: float, s1: float, w0: float, w1: float, raised: float, lanes: int) -> void:
	var lift := Vector3.UP * raised
	for j in lanes:
		var x0 := -1.0 + 2.0*float(j)/lanes
		var x1 := -1.0 + 2.0*float(j+1)/lanes
		var a: Vector3 = game.powder_surface(s0, x0*w0) + lift
		var b: Vector3 = game.powder_surface(s0, x1*w0) + lift
		var c: Vector3 = game.powder_surface(s1, x1*w1) + lift
		var d: Vector3 = game.powder_surface(s1, x0*w1) + lift
		quad(tool,a,b,c,d,false)

static func cabin_offset(index: int) -> Vector3:
	if index in [7,8]: return Vector3(8.2,0,-8.2)
	# The fast ravine line rises above the West Cornice and High Ridge decks.
	if index in [11,13]: return Vector3(-9.3,0,3.4)
	if index in [15,16]: return Vector3(12.2,0,3.4)
	return Vector3.ZERO

static func cabin(game: Node3D, parent: Node3D, target: Vector3, size: Vector3, index: int, shortcut: bool) -> void:
	var width := clampf(size.x * 0.86, 5.3, 10.0)
	var depth := clampf(size.z * 0.76, 3.6, 6.9)
	var ledge_y := size.y * 0.5 + 0.05
	var shade := LOW_TEAL if shortcut else (ORANGE if index % 2 == 0 else DARK_RED)
	var model := Node3D.new()
	model.name = "Gondola %02d" % (index + 1)
	parent.add_child(model)
	var offset := cabin_offset(index)
	if not offset.is_zero_approx():
		# Keep the passenger car out of the flight lane while leaving its real
		# grip deck in place. The connector joins the nearest edges of both.
		var outboard := signf(offset.x)
		var seam := target+Vector3(outboard*size.x*.44,ledge_y-.11,-outboard*size.z*.42)
		var foot := target+offset+Vector3(-outboard*width*.43,ledge_y+.30,outboard*depth*.37)
		beam(game,parent,seam,foot,.39,STEEL)
	model.position = target+offset
	# Body only above the real mount. Underbody does not extend the collider.
	cube(game, model, Vector3(0, ledge_y + 0.40, 0), Vector3(width + 0.40, 0.8, depth + 0.36), SLATE)
	cube(game, model, Vector3(0, ledge_y + 2.3, 0), Vector3(width, 3.3, depth), shade)
	cube(game, model, Vector3(0, ledge_y + 4.16, 0), Vector3(width + 0.28, 0.52, depth + 0.27), CREAM)
	# The floor, cabin and roof match their three visual boxes exactly.
	# A rider-only mask leaves all grip rays and the normal deck unchanged.
	var shell := StaticBody3D.new()
	shell.name = "Occupied car"
	shell.collision_layer = 1<<8
	shell.collision_mask = 0
	shell.add_to_group("break_floor")
	model.add_child(shell)
	for part: Array in [[.40,width+.40,.8,depth+.36],[2.3,width,3.3,depth],[4.16,width+.28,.52,depth+.27]]:
		var shape := BoxShape3D.new()
		shape.size = Vector3(part[1],part[2],part[3])
		var solid := CollisionShape3D.new()
		solid.shape = shape
		solid.position = Vector3(0,ledge_y+float(part[0]),0)
		shell.add_child(solid)
	for side: float in [-1.0, 1.0]:
		cube(game, model, Vector3(0, ledge_y + 2.60, side * (depth * 0.5 + 0.022)), Vector3(width * 0.84, 1.84, 0.05), GLASS)
		cube(game, model, Vector3(0, ledge_y + 3.2, side * (depth * 0.5 + 0.058)), Vector3(width * 0.79, 0.24, 0.025), WINDOW_BLUE)
		cube(game, model, Vector3(side * (width * 0.5 + 0.025), ledge_y + 2.57, 0), Vector3(0.055, 1.88, depth * 0.78), WINDOW_BLUE)
		for pane in [-0.23, 0.0, 0.23]:
			cube(game, model, Vector3(width * pane, ledge_y + 2.60, side * (depth * 0.5 + 0.079)), Vector3(0.13, 1.93, 0.09), SLATE)
		var brace_a := Vector3(side * width * 0.24, ledge_y + 4.33, 0.0)
		var brace_b := Vector3(side * 0.69, ledge_y + 6.1, 0.0)
		beam(game, model, brace_a, brace_b, 0.24, STEEL)
		beam(game, model, brace_b, Vector3(side * 0.82, CABLE_Y - 0.20, 0.0), 0.30, STEEL)
	if shortcut:
		var front := depth * 0.5
		cube(game, model, Vector3(0, ledge_y + 1.05, front + 0.035), Vector3(width * 0.78, 0.74, 0.12), SLATE)
		lettering(model, Vector3(0, ledge_y + 1.05, front + 0.115), "EXPRESS", 0.011)
		var light := CREAM.lightened(0.14)
		for side: float in [-1.0, 1.0]:
			cube(game, model, Vector3(side * width * 0.44, ledge_y + 0.4, front + 0.13), Vector3(.39, .43, .13), light)
	cube(game, model, Vector3(0, CABLE_Y - 0.35, 0), Vector3(2.2, 0.50, 1.15), SLATE)
	cube(game, model, Vector3(0, CABLE_Y + 0.06, 0), Vector3(2.6, 0.31, 1.45), STEEL)

static func lift_span(game: Node3D, parent: Node3D, begin: Vector3, end: Vector3) -> void:
	# A modest continuous sag sells the sense of real weight between cabins.
	var sag := minf(begin.distance_to(end) * 0.045, 2.9)
	for side: float in [-1.0, 1.0]:
		var offset := Vector3(side * 0.53, 0, 0)
		var previous := begin + offset
		for i in range(1, 6):
			var t := float(i) * 0.2
			var next := begin.lerp(end, t) + offset + Vector3.DOWN * (4.0 * sag * t * (1.0 - t))
			beam(game, parent, previous, next, 0.14, SLATE)
			previous = next

static func pylon(game: Node3D, parent: Node3D, foot: Vector3, top: Vector3) -> void:
	var crown := Vector3(foot.x, top.y + 1.1, top.z)
	# Cantilevers stay above the cabins; no support bisects an active swing lane.
	beam(game, parent, foot, crown, 1.48, STEEL)
	beam(game, parent, crown, top + Vector3.UP * 1.1, 0.53, STEEL)
	beam(game, parent, crown - Vector3.UP * 3.0, top + Vector3.UP * 1.1, 0.28, STEEL)
	cube(game, parent, foot, Vector3(3.10, 0.88, 2.80), STONE)
	cube(game, parent, top + Vector3.UP * 0.58, Vector3(3.1, 0.4, 2.7), ORANGE)

# The entire valley is built from the gameplay route, not world-aligned
# walls. Organic widths and staggered mountain heights make the three turns
# feel like different regions while keeping every piece render-only.
static func landscape(game: Node3D, parent: Node3D, route: PackedVector3Array, low: float) -> void:
	var snow := SurfaceTool.new()
	var rocks := SurfaceTool.new()
	var ice := SurfaceTool.new()
	var basin := SurfaceTool.new()
	var backcountry := SurfaceTool.new()
	var groomed := SurfaceTool.new()
	var tracks := SurfaceTool.new()
	var grove: Array[Vector4] = []
	for surf: SurfaceTool in [snow, rocks, ice, basin, backcountry, groomed, tracks]:
		surf.begin(Mesh.PRIMITIVE_TRIANGLES)
	var prev: Array = []
	var prior_outer: Array = []
	var samples := 80
	for i in range(samples + 1):
		var t := lerpf(-0.11, 1.11, float(i) / float(samples))
		var center := sample_route(route, t)
		var before := sample_route(route, t - 0.01)
		var after := sample_route(route, t + 0.01)
		var tangent := after - before
		tangent.y = 0.0
		var normal := Vector3(-tangent.z, 0, tangent.x).normalized()
		var edges: Array = []
		for side: float in [-1.0, 1.0]:
			var phase := t * TAU * 2.15 + side * 1.73
			var wobble := sin(phase) * 6.0 + sin(phase * 2.15 + 0.9) * 2.6
			var inner := 34.0 + wobble
			var middle := 65.0 + wobble * 1.3
			var outer := 118.0 + wobble * 1.75
			# A low valley floor never clips the active swinging lane.
			var inner_pt := center + normal * side * inner
			inner_pt.y = low - 0.32
			var mid_pt := center + normal * side * middle
			mid_pt.y = low + 19.0 + sin(phase * 0.7) * 5.0
			var rim_pt := center + normal * side * outer
			rim_pt.y = low + 65.0 + sin(phase * 1.35) * 18.0 + t * 16.0
			edges.append([inner_pt, mid_pt, rim_pt])
			# After the chute the valley is much farther below the rider.
			# Offset, asymmetrical tributaries of pine establish distance and
			# speed against the snow. Use the actual slope samples: trees
			# follow the mountain instead of floating on its surface.
			if t>.52 and t<1.085:
				var thicket := sin(t*15.0+side*1.55)+.35*cos(t*32.0)
				if thicket>-.45:
					for cluster in 3:
						var between := .16+.12*cluster+.08*sin(t*54.0+2.4*cluster)
						var tree := inner_pt.lerp(mid_pt,between)
						tree += tangent.normalized()*(cluster-1)*1.7
						grove.append(Vector4(tree.x,tree.y-.29,tree.z,1.34+.38*cos(t*81.0+cluster*2.0)))
				if thicket>.28 and i%2==0:
					var tree := mid_pt.lerp(rim_pt,.18+.11*sin(t*34+side))
					grove.append(Vector4(tree.x,tree.y-.35,tree.z,1.46+.21*cos(t*45.0)))
			if i % 4 == 0 and i < samples - 5:
				var tree := inner_pt.lerp(mid_pt, 0.31 + 0.2 * absf(sin(phase * 4.0)))
				grove.append(Vector4(tree.x, tree.y, tree.z, 0.7 + absf(sin(phase * 2.4)) * 0.6))
		var far_left := center - normal * (270.0 + sin(t * 9.0) * 25.0)
		var far_right := center + normal * (270.0 + cos(t * 8.0) * 25.0)
		far_left.y = low - 19.0
		far_right.y = low - 19.0
		if i > 0:
			quad(backcountry, prior_outer[0], prior_outer[1], far_right, far_left, false)
			# Carve a meandering run *into* the valley surface instead of
			# placing a coplanar strip over snow. Two quiet groomed tracks
			# establish scale from above without suggesting a swinging rail.
			if i>=38:
				var ta := lerpf(-.11,1.11,float(i-1)/float(samples))
				var ub := .48+.29*sin(t*21.0-1.1)+.08*sin(t*53.0)
				var ua := .48+.29*sin(ta*21.0-1.1)+.08*sin(ta*53.0)
				var bounds := [-.070,-.018,-.013,.013,.018,.070]
				var pa: Vector3 = prev[0][0]
				var pb: Vector3 = edges[0][0]
				for stop in bounds.size()+1:
					var xa: Vector3 = prev[1][0] if stop==bounds.size() else prev[0][0].lerp(prev[1][0],ua+float(bounds[stop]))
					var xb: Vector3 = edges[1][0] if stop==bounds.size() else edges[0][0].lerp(edges[1][0],ub+float(bounds[stop]))
					var surf: SurfaceTool = basin if stop in [0,6] else (tracks if stop in [2,4] else groomed)
					quad(surf,pa,xa,xb,pb,false)
					pa=xa
					pb=xb
			else:
				quad(basin,prev[0][0],prev[1][0],edges[1][0],edges[0][0],false)
			for j in 2:
				quad(snow, prev[j][0], edges[j][0], edges[j][1], prev[j][1], j == 1)
				quad(rocks if (i / 9 + j) % 3 == 0 else ice, prev[j][1], edges[j][1], edges[j][2], prev[j][2], j == 1)
		prev = edges
		prior_outer = [far_left, far_right]
	finish_mesh(parent, backcountry, RIDGE.darkened(0.1))
	finish_mesh(parent, basin, SNOW.darkened(0.12))
	finish_mesh(parent, groomed, Color("#8daaba"))
	finish_mesh(parent, tracks, Color("#7794a6"))
	finish_mesh(parent, snow, SNOW)
	finish_mesh(parent, rocks, STONE)
	finish_mesh(parent, ice, ICE)
	forest(game, parent, grove)
	# Peaks lie outside the swinging corridor, follow each bend, and provide
	# distinct memorable landmarks rather than a single square mountain wall.
	for item: Array in [
		[0.17, -1.0, 165.0, 113.0], [0.32, 1.0, 173.0, 154.0],
		[0.53, -1.0, 180.0, 126.0], [0.70, 1.0, 170.0, 172.0],
		[0.90, -1.0, 175.0, 134.0], [1.0, 1.0, 190.0, 150.0]
	]:
		var t: float = item[0]
		var center := sample_route(route, t)
		var a := sample_route(route, maxf(0.0, t - 0.015))
		var b := sample_route(route, minf(1.0, t + 0.015))
		var direction := b - a
		direction.y = 0
		var normal := Vector3(-direction.z, 0, direction.x).normalized()
		var base := center + normal * float(item[1]) * float(item[2])
		base.y = low - 17.0
		mountain(parent, base, float(item[3]), int(t * 100))

static func sample_route(route: PackedVector3Array, t: float) -> Vector3:
	var scaled := t * float(route.size() - 1)
	if scaled < 0.0: return route[0] + (route[1] - route[0]) * scaled
	if scaled > route.size() - 1:
		return route[-1] + (route[-1] - route[-2]) * (scaled - float(route.size() - 1))
	var i := mini(int(floor(scaled)), route.size() - 2)
	var a := route[maxi(0, i - 1)]
	var b := route[i]
	var c := route[i + 1]
	var d := route[mini(route.size() - 1, i + 2)]
	return b.cubic_interpolate(c, a, d, scaled - float(i))

static func mountain(parent: Node3D, base: Vector3, height: float, seed: int) -> void:
	var stone := SurfaceTool.new()
	var snow := SurfaceTool.new()
	stone.begin(Mesh.PRIMITIVE_TRIANGLES)
	snow.begin(Mesh.PRIMITIVE_TRIANGLES)
	var tip := base + Vector3(sin(float(seed) * 2.8) * 13.0, height, cos(float(seed) * 3.2) * 11.0)
	var feet: Array[Vector3] = []
	var band: Array[Vector3] = []
	for facet in 7:
		var angle := float(facet) * TAU / 7.0 + float(seed) * 0.28
		var radius := 46.0 + sin(float(facet * 3 + seed) * 0.8) * 11.0
		var foot := base + Vector3(cos(angle) * radius, sin(angle * 2.0) * 6.0, sin(angle) * radius)
		feet.append(foot)
		band.append(foot.lerp(tip, 0.61 + sin(float(facet * 19 + seed) * 0.73) * 0.15))
	for facet in 7:
		var next := (facet + 1) % 7
		quad(stone, feet[facet], feet[next], band[next], band[facet], false)
		for point: Vector3 in [band[facet], band[next], tip]:
			snow.add_vertex(point)
	finish_mesh(parent, stone, RIDGE)
	finish_mesh(parent, snow, SNOW)

static func slope_point(side: float, step: int, z: float, low: float) -> Vector3:
	var u := z * 0.062 + side * 0.73
	var wave := sin(u) * 0.57 + sin(u * 0.28 + 1.2) * 0.43
	match step:
		0: return Vector3(side * (26.5 + 3.3 * wave), low - 0.17, z)
		1: return Vector3(side * (51.0 + 5.7 * wave), low + 9.2 + wave * 3.5, z)
		2: return Vector3(side * (89.0 + 8.3 * wave), low + 32.0 + wave * 13.0, z)
		_: return Vector3(side * (132.0 + 14.0 * wave), low + 53.0 + wave * 24.0, z)

static func quad(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, reverse: bool) -> void:
	for pt: Vector3 in ([a, c, b, a, d, c] if reverse else [a, b, c, a, c, d]):
		st.add_vertex(pt)

static func finish_mesh(parent: Node3D, surface: SurfaceTool, shade: Color) -> void:
	surface.generate_normals()
	var render := MeshInstance3D.new()
	render.mesh = surface.commit()
	var material := StandardMaterial3D.new()
	material.albedo_color = shade.darkened(0.32)
	material.roughness = 0.95
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	render.material_override = material
	render.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(render)

static func forest(game: Node3D, parent: Node3D, grove: Array[Vector4]) -> void:
	# Four draws for the whole grove instead of four for every tree.
	for tier: Array in [
		[0.78, 0.15, 0.22, 2.0, WOOD],
		[2.70, 0.0, 1.75, 3.4, PINE],
		[4.12, 0.0, 1.36, 3.25, PINE_LIT],
		[4.90, 0.0, 0.76, 1.85, SNOW],
	]:
		var mesh := CylinderMesh.new()
		mesh.radial_segments = 5
		mesh.rings = 0
		mesh.top_radius = tier[1]
		mesh.bottom_radius = tier[2]
		mesh.height = tier[3]
		var batch := MultiMesh.new()
		batch.transform_format = MultiMesh.TRANSFORM_3D
		batch.mesh = mesh
		batch.instance_count = grove.size()
		for i in grove.size():
			var tree := grove[i]
			var factor := tree.w
			var orientation := Basis(Vector3.UP, float(i) * 0.21).scaled(Vector3.ONE * factor)
			batch.set_instance_transform(i, Transform3D(orientation, Vector3(tree.x, tree.y + float(tier[0]) * factor, tree.z)))
		var display := MultiMeshInstance3D.new()
		display.multimesh = batch
		display.material_override = game.material(tier[4])
		display.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		parent.add_child(display)

static func base_station(game: Node3D, parent: Node3D, spawn: Vector3) -> void:
	var pos := spawn + Vector3(-8.0, 0.0, 10.0)
	cube(game, parent, pos + Vector3(0, -2.6, 0), Vector3(21, 5.0, 14), STONE)
	cube(game, parent, pos + Vector3(0, 3.7, 2.2), Vector3(17, 7.5, 9.5), WOOD)
	cube(game, parent, pos + Vector3(0, 4.05, -2.61), Vector3(14.5, 4.0, .23), GLASS)
	roof(game, parent, pos + Vector3(0, 8.0, 2.0), 18.6, 11.0)
	lettering(parent, pos + Vector3(0, 6.65, -2.77), "BASE 01", 0.034)
	for x in [-8.0, 8.0]:
		beam(game, parent, pos + Vector3(x, 6.0, 0.0), pos + Vector3(x * 0.36, 14.9, 2.5), 0.44, STEEL)

static func arrival_station(game: Node3D, parent: Node3D, goal: Vector3, low: float) -> void:
	var pos := goal + Vector3(0.0, 0.0, -9.0)
	for side: float in [-1.0, 1.0]:
		var front := pos + Vector3(side * 8.3, -7.0, 4.4)
		var rear := pos + Vector3(side * 8.3, -7.0, -3.0)
		var ground := Vector3(rear.x + side * 3.2, low + 0.25, rear.z - 4.5)
		beam(game, parent, ground, rear, 1.46, STEEL)
		beam(game, parent, Vector3(front.x, low + 0.25, front.z), front, 0.92, STEEL)
		beam(game, parent, ground + Vector3.UP * 3.0, front, 0.62, STEEL)
		beam(game, parent, pos + Vector3(side * 3.35, 3.5, -2.9), pos + Vector3(side * 1.5, 12.9, -2.8), 0.65, STEEL)
	cube(game, parent, pos + Vector3(0, 12.78, -2.8), Vector3(3.5, 0.53, 2), SLATE)
	cube(game, parent, pos + Vector3(0, -7.6, 0), Vector3(21.0, 6.7, 11.0), STONE)
	for side: float in [-1.0, 1.0]:
		cube(game, parent, pos + Vector3(side * 8.3, -0.26, 0), Vector3(4.6, 8.2, 10.0), WOOD)
		cube(game, parent, pos + Vector3(side * 8.3, 0.76, 5.10), Vector3(3.6, 2.73, 0.22), GLASS)
		beam(game, parent, pos + Vector3(side * 7.5, -10.0, 3.7), pos + Vector3(side * 7.5, -2.9, 7.5), 0.5, STEEL)
	cube(game, parent, pos + Vector3(0.0, 2.65, 5.22), Vector3(12.0, 2.6, 0.40), SLATE)
	lettering(parent, pos + Vector3(0.0, 2.65, 5.44), "LODGE WC", 0.026)
	cube(game, parent, pos + Vector3(0, -0.72, -4.98), Vector3(12, 6.2, 0.30), WOOD)
	roof(game, parent, pos + Vector3(0, 4.3, 0), 22.0, 12.2)
	for x in [-5.6, 5.6]:
		cube(game, parent, pos + Vector3(x, 4.2, 6.08), Vector3(1.1, 0.25, 0.52), CREAM)
	# The orange station flag gives the landing a landmark from below.
	var flag := pos + Vector3(10.2, 9.7, 1.2)
	beam(game, parent, flag + Vector3.DOWN * 7.3, flag, 0.17, STEEL)
	var banner := cube(game, parent, flag + Vector3(1.65, -1.04, 0), Vector3(3.45, 2.1, 0.12), ORANGE)
	banner.rotation.y = 0.12

static func roof(game: Node3D, parent: Node3D, center: Vector3, width: float, depth: float) -> void:
	for side: float in [-1.0, 1.0]:
		var roof_slab := cube(game, parent, center + Vector3(side * width * 0.25, 1.10, 0), Vector3(width * 0.55, 0.43, depth), SLATE)
		roof_slab.rotation.z = -side * 0.20
		var snow_slab := cube(game, parent, roof_slab.position + Vector3.UP * 0.27, Vector3(width * 0.55, 0.20, depth + 0.14), SNOW)
		snow_slab.rotation.z = roof_slab.rotation.z
