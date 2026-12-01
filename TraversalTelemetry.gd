extends Node3D
# Enabled with -- --traversal-debug. Ray samples use the same reach and masks as the plunger.
const PERIOD := 0.20
var game
var elapsed := 0.0
var route := PackedStringArray()
var losses := PackedFloat32Array()
var deaths := PackedVector3Array()
var samples := 0
var seen := 0
var without := 0.0
var max_without := 0.0
var choices := 0
var attempts := 0
var recoveries := 0
var in_recovery := false
var previous_speed := 0.0
var direction := Vector3.ZERO
var straight_time := 0.0
var longest_straight := 0.0
var blocked_samples := 0
var label := Label.new()
var lines := ImmediateMesh.new()
var ink := StandardMaterial3D.new()
var mesh_node := MeshInstance3D.new()
var had_choices := false
var obstructed_samples := 0

func setup(course):
	game = course
	ink.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ink.vertex_color_use_as_albedo = true
	ink.no_depth_test = true
	mesh_node.mesh = lines
	mesh_node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mesh_node)
	var layer := CanvasLayer.new()
	add_child(layer)
	layer.add_child(label)
	label.position = Vector2(12,66)
	label.add_theme_font_size_override("font_size",13)
	label.add_theme_constant_override("outline_size",5)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	begin_attempt()

func begin_attempt():
	attempts += 1
	in_recovery = false
	route.clear()
	losses.clear()
	without = 0
	straight_time = 0
	direction = Vector3.ZERO

func ended(won: bool):
	if not won: deaths.append(game.player.position)
	print("Bathhouse metrics ", JSON.stringify(report()))

func report() -> Dictionary:
	return {"route":route,"zone_speed_losses":losses,"deaths":str(deaths),"forced_landings":game.floor_contacts,
		"failed_shots":game.missed_shots,"camera_contacts":game.chase.obstruction_events,
		"max_seconds_without_anchor":max_without,"visible_anchors_mean":float(seen)/maxi(1,samples),
		"route_choices":choices,"recovered_attempts_pct":100.0*recoveries/maxi(1,attempts),
		"longest_heading_seconds":longest_straight,"boom_retracted_pct":100.0*blocked_samples/maxi(1,samples),
		"sightline_blocked_pct":100.0*obstructed_samples/maxi(1,samples)}

func segment(a: Vector3, b: Vector3, tint: Color):
	lines.surface_set_color(tint)
	lines.surface_add_vertex(a)
	lines.surface_set_color(tint)
	lines.surface_add_vertex(b)

func record(dt: float):
	elapsed += dt
	if elapsed < PERIOD: return
	var interval := elapsed
	elapsed = 0
	var p: Vector3 = game.player.position
	var v: Vector3 = game.player.velocity
	var volume: String = game.zone_at(p)
	if route.is_empty() or volume != route[-1]:
		route.append(volume)
		if route.size()>1: losses.append(snappedf(previous_speed - v.length(),0.1))
	if volume == "Pump undercroft": in_recovery = true
	elif in_recovery and p.y > 8:
		if not game.has_meta("telemetry_recovered"):
			recoveries += 1
			game.set_meta("telemetry_recovered",true)
		in_recovery = false
	previous_speed = v.length()
	var planar := Vector3(v.x,0,v.z)
	if planar.length() > 2:
		if planar.normalized().dot(direction) < 0.8:
			straight_time = 0
			direction = planar.normalized()
		straight_time += interval
		longest_straight = maxf(longest_straight,straight_time)
	var visible_count := 0
	var sectors := {}
	lines.clear_surfaces()
	lines.surface_begin(Mesh.PRIMITIVE_LINES,ink)
	var chase = game.chase
	for i in range(1,chase.arc.size()):
		segment(chase.arc[i-1],chase.arc[i],Color.CYAN)
	if game.attached: segment(p,game.anchor,Color.GOLD)
	for plane in [Vector3.RIGHT,Vector3.UP]:
		segment(chase.sweep_start+plane*chase.RADIUS,chase.sweep_end+plane*chase.RADIUS,Color.PINK)
		segment(chase.sweep_start-plane*chase.RADIUS,chase.sweep_end-plane*chase.RADIUS,Color.PINK)
	for item in game.target_meshes:
		var point: Vector3 = item.global_position
		if p.distance_to(point)>game.MAX_ROPE_REACH or not game.camera.is_position_in_frustum(point): continue
		var hit: Dictionary = game.surface_hit(game.camera.position,point,1|8|16|32)
		if hit.is_empty() or hit.collider.get_parent() != item or not game.clear_line(hit.position): continue
		visible_count += 1
		var delta := point-p
		sectors[roundi(atan2(delta.x,delta.z)/(PI/5))] = true
		segment(hit.position+Vector3.LEFT*0.5,hit.position+Vector3.RIGHT*0.5,Color.GREEN)
		segment(hit.position+Vector3.UP*0.5,hit.position+Vector3.DOWN*0.5,Color.GREEN)
	lines.surface_end()
	samples += 1
	seen += visible_count
	if sectors.size()>1 and not had_choices: choices += 1
	had_choices = sectors.size()>1
	if chase.sight_obstructed: obstructed_samples += 1
	if chase.blocked: blocked_samples += 1
	without = without + interval if visible_count == 0 else 0
	max_without = maxf(max_without,without)
	label.text = "%s  /  %s\nv %s  ·  rope %.1f m\n%d visible headers  ·  %.1f s without\n%d misses  ·  %d camera contacts\n%s" % [
		volume,chase.state,str(v.snapped(Vector3.ONE*0.1)),game.length_now if game.attached else 0.0,
		visible_count,without,game.missed_shots,chase.obstruction_events," → ".join(route.slice(-3))]
