extends RefCounted

# The same region supplies the physical grip, the camera guide and the visible finish.
class Region:
	var mesh: MeshInstance3D
	var axis: Vector3
	var half_span: float
	var bias: float
	var role: String
	var resume: int
	var branch_at: int
	var quiet: Material
	var highlighted: Material

	func point(offset: float = 0.0) -> Vector3:
		return mesh.to_global(axis * clampf(bias + offset, -half_span, half_span))

var main: Array[Region] = []
var branches: Array[Region] = []
var next_index := 0
var current: Region
var previous: Region
var lit: Region
var preview: Region
var lockout := 0.0
var persistence := 0.0
var cached: Region
var misses := 0
var release_along := 0.0
var entry := Vector3.FORWARD
var recovering := false
var reverse_lap := false
var final_pass := false
var last_visible: Region
var grace := 0.0
var scan_time := 0.0
var lane_light := OmniLight3D.new()

func setup(parent: Node3D):
	parent.add_child(lane_light)
	lane_light.light_color = Color("#ffe7b6")
	lane_light.light_energy = 1.1
	lane_light.omni_range = 10
	lane_light.shadow_enabled = false

func brackets(region: Region):
	var mesh := region.mesh
	var band: PrimitiveMesh
	if mesh.mesh is CylinderMesh:
		var ring := CylinderMesh.new()
		ring.top_radius = mesh.mesh.top_radius+0.10
		ring.bottom_radius = ring.top_radius
		ring.height = 0.42
		ring.radial_segments = 12
		ring.rings = 0
		band = ring
	else:
		var strap := BoxMesh.new()
		strap.size = mesh.get_aabb().size + Vector3.ONE*0.10
		strap.size.x = 0.42
		band = strap
	var paint := StandardMaterial3D.new()
	paint.albedo_color = Color("#b47e4e")
	paint.roughness = 0.46
	for side in [-1,1]:
		var clamp_mesh := MeshInstance3D.new()
		clamp_mesh.mesh = band
		clamp_mesh.material_override = paint
		clamp_mesh.position = region.axis*region.half_span*side
		mesh.add_child(clamp_mesh)


func add(mesh: MeshInstance3D, axis: Vector3, span: float, bias := 0.0, role := "main", branch_at := -1, resume := -1):
	var region := Region.new()
	region.mesh = mesh
	region.axis = axis
	region.half_span = span * 0.5 * 0.89
	region.bias = bias
	region.role = role
	region.branch_at = branch_at
	region.resume = main.size()+1 if role == "main" else resume
	var metal := StandardMaterial3D.new()
	metal.roughness = 0.42
	metal.metallic = 0.38
	metal.albedo_color = Color("#aaa18a") if role == "main" else (Color("#708885") if role == "recovery" else Color("#826e64"))
	region.quiet = metal
	var active := metal.duplicate() as StandardMaterial3D
	active.albedo_color = Color("#e8bf79") if role != "recovery" else Color("#96cabb")
	active.emission_enabled = true
	active.emission = active.albedo_color
	active.emission_energy_multiplier = 0.16
	region.highlighted = active
	mesh.material_override = metal
	brackets(region)
	if role == "main": main.append(region)
	else: branches.append(region)

func reset():
	next_index = 0
	current = null
	previous = null
	cached = null
	lockout = 0
	persistence = 0
	misses = 0
	grace = 0
	scan_time = 0
	last_visible = null
	final_pass = false
	reverse_lap = false
	recovering = false
	highlight(main[0])

func highlight(region: Region):
	preview = region
	if lit == region: return
	if lit: lit.mesh.material_override = lit.quiet
	lit = region
	if lit: lit.mesh.material_override = lit.highlighted

func nearest_main(pos: Vector3) -> int:
	var nearest := 0
	for i in range(1,main.size()):
		if pos.distance_squared_to(main[i].point()) < pos.distance_squared_to(main[nearest].point()):
			nearest = i
	return nearest

func restart_near(pos: Vector3):
	next_index = nearest_main(pos)
	final_pass = false
	current = null
	previous = null
	cached = null
	highlight(main[next_index])

func guide(game) -> Vector3:
	if preview: return preview.point()
	return game.landing_mark + Vector3.UP*1.3 if game.uses_landing_goal() else game.goal

func planar(delta: Vector3) -> Vector3:
	return Vector3(delta.x,0,delta.z)

func open_from_rider(game, region: Region) -> bool:
	var origin: Vector3 = game.player.position+Vector3.UP*0.35
	for offset in [0.0,region.half_span*0.7,-region.half_span*0.7]:
		var hit: Dictionary = game.surface_hit(origin,region.point(offset),1|game.START_STALL_LAYER)
		if not hit.is_empty() and hit.collider.get_parent()==region.mesh: return true
	return false

func update(game, dt: float):
	lockout = maxf(0,lockout-dt)
	persistence = maxf(0,persistence-dt)
	grace = maxf(0,grace-dt)
	scan_time -= dt
	lane_light.visible = preview != null
	if preview:
		var lamp_pos := preview.point() + Vector3.DOWN*1.5
		lane_light.global_position = lane_light.global_position.lerp(lamp_pos,1-exp(-7*dt))
		lane_light.light_color = Color("#b4ded2") if recovering else Color("#ffe7b6")
	var pos: Vector3 = game.player.position
	var speed: Vector3 = game.player.velocity
	if final_pass:
		highlight(null)
		if not game.roll_secured and (game.dry_landing or pos.y < game.landing_mark.y-3) and not game.attached:
			restart_near(pos)
		return
	var next := main[next_index]
	recovering = not game.attached and not game.waiting_for_first_shot and (game.dry_landing or (speed.y < -5 and pos.y < next.point().y-18))
	var choice := next
	var best := INF
	for branch in branches:
		if branch.role == "recovery":
			if not recovering: continue
		else:
			if reverse_lap or recovering or next_index != branch.branch_at or game.attached or release_along < 0.82 or speed.length() < 9: continue
			if planar(speed).normalized().dot(planar(branch.point()-pos).normalized()) < 0.78: continue
		if branch == previous and lockout > 0: continue
		var d := branch.point().distance_to(pos)
		if d < best and d < minf(33.0,next.point().distance_to(pos)+4.0) and open_from_rider(game,branch):
			best = d
			choice = branch
	if recovering and choice == next and (misses>0 or not open_from_rider(game,next)):
		for region in main:
			var d := region.point().distance_to(pos)
			if d < best and d < 37 and region != previous and open_from_rider(game,region):
				choice = region
				best = d
	if persistence > 0 and cached and not game.attached and (cached == next or recovering) and open_from_rider(game,cached):
		choice = cached
	highlight(choice)

func sample(game, region: Region, aim: Vector3) -> Dictionary:
	var start: Vector3 = game.player.position + Vector3.UP*0.35
	var hit: Dictionary = game.surface_hit(start,aim,1 | game.START_STALL_LAYER)
	if hit.is_empty() or hit.collider.get_parent() != region.mesh: return {}
	var point: Vector3 = hit.position
	var delta := point-start
	var flat := planar(delta)
	var travel := planar(game.player.velocity).normalized()
	var forward := planar(-game.camera.global_basis.z).normalized()
	var alignment := forward.dot(flat.normalized())
	var limit := 34.0 * (1.12 if recovering else 1.0) * (1.0+minf(misses,3)*0.025)
	if delta.length() < 2 or delta.length() > minf(game.MAX_ROPE_REACH,limit): return {}
	var angle_limit := 53.0 if misses > 0 or recovering else 45.0
	if region == last_visible and grace > 0: angle_limit += 9.0
	if alignment < cos(deg_to_rad(angle_limit)): return {}
	if delta.y < -flat.length()*0.36 or delta.y > flat.length()*4.1: return {}
	if not game.camera.is_position_in_frustum(point): return {}
	var sight: Dictionary = game.surface_hit(game.camera.position, point + game.camera.position.direction_to(point)*0.12,1)
	if not sight.is_empty() and sight.collider != hit.collider: return {}
	var v: Vector3 = game.player.velocity
	var radial := delta.normalized()
	var future := start + v.slide(radial)*0.32 + radial*minf(3.5,delta.length()*0.15) + Vector3.DOWN*0.74
	var clear: Dictionary = game.surface_hit(start,future,1)
	if not clear.is_empty() and clear.position.distance_to(start)<1.4 and v.length()>5: return {}
	var approach := 0.5 if travel.is_zero_approx() else travel.dot(flat.normalized())
	var arc_quality := clampf(radial.y + 0.45*approach,0.0,1.0)
	var score := 0.3*approach + 0.25*arc_quality + 0.10*alignment + 0.05*(1-delta.length()/limit)
	score += 0.10 if clear.is_empty() else 0.0
	score += 0.20 if region == preview else 0.0
	if region == cached and persistence>0: score += 0.16
	hit["inside_cone"] = alignment >= cos(deg_to_rad(45.0))
	hit["score"] = score
	hit["region"] = region
	return hit

func best_hit(game, region: Region) -> Dictionary:
	if not region or (region == previous and lockout>0): return {}
	var future: Vector3 = game.player.position + game.player.velocity*0.4
	var delta := clampf(region.mesh.to_local(future).dot(region.axis)-region.bias,-region.half_span,region.half_span)
	var best := {}
	for offset in [delta*0.18,delta*0.72,-delta*0.28]:
		var hit := sample(game,region,region.point(offset))
		if not hit.is_empty() and (best.is_empty() or hit.score > best.score): best = hit
	return best

func refresh(game, force := false) -> Dictionary:
	if final_pass: return {}
	if not force and scan_time > 0: return {}
	scan_time = 0.09
	var wanted := main[next_index]
	var best := best_hit(game,preview)
	# Safety wins when a bank, deck or moving obstruction hides the authored
	# continuation. Only consider neighbouring lanes, so crossing paths stay distinct.
	if wanted != preview:
		var alternate := best_hit(game,wanted)
		if not alternate.is_empty() and (best.is_empty() or alternate.score > best.score + 0.14): best = alternate
	if best.is_empty() and not game.waiting_for_first_shot and not game.attached and (recovering or misses>0):
		for region in branches:
			if region.role != "recovery" or region.point().distance_to(game.player.position)>34: continue
			var backup := best_hit(game,region)
			if not backup.is_empty() and (best.is_empty() or backup.score > best.score): best = backup
		if best.is_empty() and next_index+1 < main.size(): best = best_hit(game, main[next_index+1])
	if not best.is_empty():
		if cached != best.region:
			cached = best.region
			persistence = 0.22
		if best.inside_cone:
			last_visible = best.region
			grace = 0.13
		if not game.attached: highlight(best.region)
	return best

func caught(game, region: Region):
	misses = 0
	current = region
	entry = planar(region.point()-game.player.position).normalized()
	if game.roll_secured and region == main.back(): reverse_lap = true
	if game.roll_secured and region == main.front(): reverse_lap = false
	if reverse_lap and region.role == "main":
		next_index = region.resume-2
	else:
		next_index = region.resume if region.resume >= 0 else nearest_main(region.point())
	final_pass = next_index >= main.size()
	next_index = clampi(next_index,0,main.size()-1)
	highlight(null if final_pass else main[next_index])

func dropped():
	if current:
		previous = current
		lockout = 0.24
	current = null
	cached = null

func window(game) -> float:
	if not current: return 0.0
	var to_anchor := planar(game.anchor-game.player.position)
	var approach := to_anchor.dot(entry)
	var lead: float = clampf(game.player.velocity.length()*0.25,2.0,6.0)
	return (1.0-smoothstep(-1,lead+4,approach))*smoothstep(0.18,0.42,game.shot_time)
