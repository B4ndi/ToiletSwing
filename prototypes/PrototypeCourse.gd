extends "res://GiantBathroom.gd"
## Shared environment builder for the five new layouts. Movement stays in Bathroom.gd.

func prototype_spec() -> Dictionary:
	return {}

var prototype: Dictionary = {}
var route_points := PackedVector3Array()
var route_distances := PackedFloat32Array()
var route_length := 0.0
# Route geometry is presentation/wayfinding metadata, never a movement spline.
const GripSilhouettes := preload("res://GripSilhouettes.gd")
const ROUTE_VERTICAL_WEIGHT := 0.40
const EXPANDED_RECORD := "expanded_v1"

func configure_route() -> void:
	if not prototype.has("route_points"): return
	var start: Vector3 = prototype.get("spawn", Vector3(0, 0.38, 0))
	var finish := level_goal()
	route_points.append(start)
	for point: Vector3 in prototype.route_points:
		if route_points[-1].distance_to(point) > 1.0:
			route_points.append(point)
	if not route_points[-1].is_equal_approx(finish):
		if route_points[-1].distance_to(finish) > 1.0:
			route_points.append(finish)
		else:
			route_points[-1] = finish
	route_distances.append(0.0)
	for i in range(1, route_points.size()):
		route_length += route_points[i - 1].distance_to(route_points[i])
		route_distances.append(route_length)


func _ready():
	prototype = prototype_spec()
	configure_route()
	super._ready()
	var start: Vector3 = prototype.get("spawn", Vector3(0, 0.38, 0))
	spawn_point = Vector3(start.x, 0.38 if is_zero_approx(start.y) else start.y, start.z)
	fall_limit = float(prototype.get("floor_y", -16.0)) - 5.0

func level_key() -> String:
	return String(prototype.get("key", "prototype"))

func level_goal() -> Vector3:
	return prototype.get("goal", Vector3(0, 5, -145))

func build_start_stall():
	var start: Vector3 = prototype.get("spawn", Vector3(0, 0.38, 0))
	spawn_point = Vector3(start.x, 0.38 if is_zero_approx(start.y) else start.y, start.z)
	super.build_start_stall()

func opening_floor() -> void:
	var start: Vector3 = prototype.get("spawn", Vector3(0, 0.38, 0))
	box(Vector3(start.x, start.y - (0.88 if not is_zero_approx(start.y) else 0.5), start.z + 3), Vector3(22, 1, 14), Color("#adbbbf"), "floor")

func build_room():
	var tint: Color = prototype.get("accent", Color("#81b2ac"))
	var floor_y: float = prototype.get("floor_y", -16.0)
	course_label = String(prototype.get("title", "Prototype")).to_upper()
	opening_floor()
	if bool(prototype.get("custom_ground", false)):
		var low := Vector3.ZERO
		var high := Vector3.ZERO
		for point in route_points:
			low = low.min(point)
			high = high.max(point)
		var center := (low + high) * 0.5
		center.y = floor_y - 0.5
		var span := high - low + Vector3(160, 0, 160)
		span.y = 1.0
		# Floor impacts still wipe out, but only the course's own terrain is rendered.
		var floor_mesh := box(center, span, prototype.get("floor_color", tint), "break_floor")
		floor_mesh.hide()
	elif not bool(prototype.get("open_void", false)):
		box(Vector3(0, floor_y - 0.5, goal.z * 0.5), Vector3(180, 1, absf(goal.z) + 100), prototype.get("floor_color", Color("#68767d")), "break_floor")
	for fixture: Array in prototype.get("fixtures", []):
		box(fixture[0], fixture[1], tint.darkened(0.57), "fixture")
	var first := true
	var ordinal := 0
	for target: Array in prototype.get("reach_targets", []):
		var anchor := box(target[1], target[2], tint, "fixture")
		anchor.name = target[0]
		var size: Vector3 = target[2]
		var p: Vector3 = target[1]
		GripSilhouettes.apply(anchor, size, GripSilhouettes.style(level_key(), String(target[0]), ordinal))
		GripSilhouettes.identify(self, anchor, level_key(), size, ordinal)
		ordinal += 1
		box(p - Vector3.UP * (size.y * 0.5 + 0.03), Vector3(size.x * 0.80, 0.06, 0.32), Color("#f6e3aa")).set_meta("solid_fixture", true)
		if first:
			mark_first_beam(anchor)
			first = false
	var art_path := "res://prototypes/%s_art.gd" % level_key()
	if ResourceLoader.exists(art_path):
		var art: Script = ResourceLoader.load(art_path)
		if art != null and art.can_instantiate():
			var before := get_children()
			art.decorate(self, prototype)
			for child in get_children():
				if child in before: continue
				if child is MeshInstance3D: child.set_meta("solid_fixture", true)
				for decoration in child.find_children("*", "MeshInstance3D", true, false):
					decoration.set_meta("solid_fixture", true)

func build_finish():
	build_roll()
	roll.scale = Vector3.ONE * 3.0
	var tint: Color = prototype.get("accent", Color("#81b2ac"))
	box(goal - Vector3(0, 4.8, 0), Vector3(12, 1.2, 12), tint, "finish_pad")

func configure_environment(env: Environment):
	env.ambient_light_color = Color("#e6efff")
	env.ambient_light_energy = 0.68
	env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	env.background_mode = Environment.BG_COLOR
	env.background_color = prototype.get("sky", Color("#a0b7c7"))
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-48, -28, 0)
	sun.light_color = Color("#fff0da")
	sun.light_energy = 0.57
	add_child(sun)

func ready_to_swing():
	learned = 2
	super.ready_to_swing()
	menu.hide()
	title.text = String(prototype.get("title", "Prototype"))
	detail.text = "%d m  ·  COURSE LENGTH\n%s\n★★★ %.1f s   ·   ★★ %.1f s" % [roundi(route_length if route_length > 0.0 else absf(goal.z - spawn_point.z)), String(prototype.get("hint", "Grab the paper.")), float(prototype.get("gold", 20000)) / 1000.0, float(prototype.get("silver", 30000)) / 1000.0]
	if best_ms > 0: detail.text += "\nBest on this layout: %.2f s" % (best_ms / 1000.0)

func collect_roll():
	super.collect_roll()
	touchdown_at = goal - Vector3.UP * 3.83

func stars_for_time(ms: int) -> int:
	if ms <= int(prototype.get("gold", 20000)): return 3
	if ms <= int(prototype.get("silver", 30000)): return 2
	return 1

func read_course_record(data: ConfigFile) -> void:
	if route_length <= 0.0:
		super.read_course_record(data)
		return
	best_ms = maxi(0, data.get_value(level_key(), EXPANDED_RECORD + "_best_ms", 0))
	best_attempt = clampf(data.get_value(level_key(), EXPANDED_RECORD + "_best_attempt", 0.0), 0.0, LENGTH)

func write_course_record(data: ConfigFile) -> void:
	if route_length <= 0.0:
		super.write_course_record(data)
		return
	data.set_value(level_key(), EXPANDED_RECORD + "_best_ms", best_ms)
	data.set_value(level_key(), EXPANDED_RECORD + "_best_attempt", best_attempt)
	# The original record remains an unlock marker. A fresh clear sets it too.
	if best_ms > 0 and data.get_value(level_key(), "best_ms", 0) <= 0:
		data.set_value(level_key(), "best_ms", best_ms)

func route_distance_at(point: Vector3) -> float:
	var nearest_sq := INF
	var along := 0.0
	var weight := Vector3(1.0, ROUTE_VERTICAL_WEIGHT, 1.0)
	for i in range(1, route_points.size()):
		var a := route_points[i - 1]
		var edge := (route_points[i] - a) * weight
		var progress := clampf(((point - a) * weight).dot(edge) / maxf(0.0001, edge.length_squared()), 0.0, 1.0)
		var d_sq := ((point - a) * weight - edge * progress).length_squared()
		if d_sq < nearest_sq:
			nearest_sq = d_sq
			along = lerpf(route_distances[i - 1], route_distances[i], progress)
	return along

func route_point_at(distance_along: float) -> Vector3:
	for i in range(1, route_distances.size()):
		if route_distances[i] < distance_along: continue
		return route_points[i - 1].lerp(route_points[i], clampf(
			inverse_lerp(route_distances[i - 1], route_distances[i], distance_along), 0.0, 1.0))
	return route_points[-1] if not route_points.is_empty() else goal

func camera_target() -> Vector3:
	if route_length <= 0.0 or not bool(prototype.get("route_camera", false)):
		return super.camera_target()
	var lookahead := clampf(player.velocity.length() * 1.15, 20.0, 42.0)
	return route_point_at(route_distance_at(player.position) + lookahead)

func intro_camera(t: float):
	if route_length <= 0.0 or not bool(prototype.get("route_intro", false)):
		super.intro_camera(t)
		return
	var fraction := smoothstep(0.0, 1.0, t)
	var remaining := 1.0 - fraction
	var offset := minf(60.0, route_length * 0.22)
	var preview := route_point_at(offset * remaining)
	var close_up := spawn_point + Vector3(-0.12, 1.0, -1.83)
	var lift := Vector3.UP * lerpf(1.0, 6.5, remaining)
	camera.position = preview + (close_up - spawn_point - Vector3.UP) * fraction + lift
	camera.look_at(spawn_point + Vector3(-0.16, 0.68, 0.0))

func course_distance() -> float:
	if route_length > 0.0:
		return maxf(attempt_progress, clampf(route_distance_at(player.position) / route_length, 0.0, 1.0) * LENGTH)
	return clampf(inverse_lerp(spawn_point.z, goal.z, player.position.z), 0.0, 1.0) * LENGTH
