extends "res://GiantBathroom.gd"
## Shared environment builder for the five new layouts. Movement stays in Bathroom.gd.

func prototype_spec() -> Dictionary:
	return {}

var prototype: Dictionary = {}

func _ready():
	prototype = prototype_spec()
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
	if not bool(prototype.get("open_void", false)):
		box(Vector3(0, floor_y - 0.5, goal.z * 0.5), Vector3(180, 1, absf(goal.z) + 100), prototype.get("floor_color", Color("#68767d")), "break_floor")
	for fixture: Array in prototype.get("fixtures", []):
		box(fixture[0], fixture[1], tint.darkened(0.57), "fixture")
	var first := true
	for target: Array in prototype.get("reach_targets", []):
		var anchor := box(target[1], target[2], tint, "fixture")
		anchor.name = target[0]
		var size: Vector3 = target[2]
		var p: Vector3 = target[1]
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
	detail.text = "%d m  ·  COURSE PROTOTYPE\n%s\n★★★ %.1f s   ·   ★★ %.1f s" % [roundi(absf(goal.z - spawn_point.z)), String(prototype.get("hint", "Grab the paper.")), float(prototype.get("gold", 20000)) / 1000.0, float(prototype.get("silver", 30000)) / 1000.0]

func collect_roll():
	super.collect_roll()
	touchdown_at = goal - Vector3.UP * 3.83

func stars_for_time(ms: int) -> int:
	if ms <= int(prototype.get("gold", 20000)): return 3
	if ms <= int(prototype.get("silver", 30000)): return 2
	return 1

func course_distance() -> float:
	return clampf(inverse_lerp(spawn_point.z, goal.z, player.position.z), 0.0, 1.0) * LENGTH
