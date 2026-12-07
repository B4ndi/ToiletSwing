extends Node3D
## A tiny cosmetic afterimage for selected premium rider colors. The pooled
## meshes cannot be aimed at or collide, and never add light to the scene.

const Catalog := preload("res://SkinCatalog.gd")
const EMBER := "Afterburn"
const GLITCH := "Glitch"
const PEARL_BUBBLE := "pearl_bubbles"
const COUNT := 10
const LIFE := 0.18
const SPACING := 0.45
const LENGTH_LIMIT := 2.35
const MIN_SPEED := 7.0
const TELEPORT_GAP := 4.0
const EMBER_COLORS := [Color("#d45d33"), Color("#f19546"), Color("#bd472e")]
const GLITCH_COLORS := [Color("#58babb"), Color("#b665a9"), Color("#7497c5")]

var _game: Node3D
var _player: CharacterBody3D
var _slots: Array[MeshInstance3D] = []
var _ages := PackedFloat32Array()
var _sizes: Array[Vector3] = []
var _ember_materials: Array[StandardMaterial3D] = []
var _glitch_materials: Array[StandardMaterial3D] = []
var _ember_mesh := SphereMesh.new()
var _glitch_mesh := BoxMesh.new()
var _bubble_mesh := SphereMesh.new()
var _bubble_material: ShaderMaterial
var _last := Vector3.INF
var _distance := 0.0
var _next := 0
var _sequence := 0
var _active_skin := ""
var _look_key := ""
var _resolved_skin := ""
var _collector_art: Dictionary = {}
var _collector_palette: Array[StandardMaterial3D] = []

func _selected_trail() -> String:
	var rider_id := String(_game.get("equipped"))
	var toilet_id := String(_game.get("toilet_skin"))
	var bubbles: bool = _game.has_method("pearl_reward_enabled") and _game.pearl_reward_enabled(PEARL_BUBBLE)
	var key := rider_id + "|" + toilet_id + ("|bubbles" if bubbles else "")
	if key == _look_key: return _resolved_skin
	_look_key = key
	_resolved_skin = ""
	_collector_art = {}
	_collector_palette.clear()
	if bubbles:
		_resolved_skin = PEARL_BUBBLE
		return _resolved_skin
	if rider_id in [EMBER, GLITCH]:
		_resolved_skin = rider_id
		return _resolved_skin
	for id: String in [rider_id, toilet_id]:
		var entry := Catalog.lookup(id)
		if entry.get("tier","") not in ["legendary","royal_flush"]: continue
		_resolved_skin = id
		_collector_art = entry
		for tone: Color in [entry.accent.darkened(0.16),entry.trim.darkened(0.16),entry.base.lightened(0.10)]:
			_collector_palette.append(_paint(tone))
		break
	return _resolved_skin

static func install(game: Node3D) -> Node3D:
	var existing := game.get_node_or_null("CosmeticTrail") as Node3D
	if existing:
		return existing
	var trail := new()
	trail.name = "CosmeticTrail"
	trail._game = game
	trail._player = game.get("player") as CharacterBody3D
	game.add_child(trail)
	return trail

func _ready():
	_ember_mesh.radius = 0.5
	_ember_mesh.height = 1.0
	_ember_mesh.radial_segments = 5
	_ember_mesh.rings = 2
	_glitch_mesh.size = Vector3.ONE
	_bubble_mesh.radius = 0.5
	_bubble_mesh.height = 1.0
	_bubble_mesh.radial_segments = 9
	_bubble_mesh.rings = 5
	_bubble_material = ShaderMaterial.new()
	_bubble_material.shader = preload("res://PearlBubble.gdshader")
	for colour in EMBER_COLORS:
		_ember_materials.append(_paint(colour))
	for colour in GLITCH_COLORS:
		_glitch_materials.append(_paint(colour))
	for index in COUNT:
		var slot := MeshInstance3D.new()
		slot.name = "TrailFleck%d" % index
		slot.top_level = true
		slot.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		# Also excludes these from any room-wide automatic aim registration.
		slot.set_meta("solid_fixture", true)
		slot.hide()
		add_child(slot)
		_slots.append(slot)
		_ages.append(LIFE)
		_sizes.append(Vector3.ZERO)

func _paint(colour: Color) -> StandardMaterial3D:
	var paint := StandardMaterial3D.new()
	paint.albedo_color = colour
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	return paint

func _reset():
	for i in COUNT:
		_slots[i].hide()
		_ages[i] = LIFE
	_last = Vector3.INF
	_distance = 0.0
	_next = 0
	_sequence = 0
	_active_skin = ""

func _process(dt: float):
	if not is_instance_valid(_player):
		return
	var skin := _selected_trail()
	var preference: Variant = _game.get("trails_enabled")
	var allowed: bool = preference != false and not skin.is_empty() and _game.get("mode") == "play"
	if not allowed or _player.velocity.length_squared() < MIN_SPEED * MIN_SPEED or _game.get("waiting_for_first_shot"):
		if _last.is_finite():
			_reset()
		return
	if _active_skin != skin:
		_reset()
		_active_skin = skin
	var origin := _player.global_position
	for i in COUNT:
		if not _slots[i].visible: continue
		_ages[i] += dt
		if _ages[i] >= LIFE or _slots[i].global_position.distance_squared_to(origin) > LENGTH_LIMIT * LENGTH_LIMIT:
			_slots[i].hide()
			continue
		var remaining := 1.0 - _ages[i]/LIFE
		_slots[i].scale = _sizes[i] * (0.27 + 0.73*remaining)
	if _last.is_finite():
		var travelled := _last.distance_to(origin)
		if travelled > TELEPORT_GAP:
			_reset()
			_active_skin = skin
		elif travelled > 0.001:
			var direction := _last.direction_to(origin)
			var next_step := SPACING - _distance
			while next_step <= travelled:
				_emit(_last + direction*next_step, direction, skin)
				next_step += SPACING
			_distance = travelled - next_step + SPACING
	_last = origin

func _emit(pos: Vector3, direction: Vector3, skin: String):
	# Glitch deliberately skips a couple of positions, never flashes.
	_sequence += 1
	if skin == GLITCH and _sequence % 4 == 0: return
	if skin == PEARL_BUBBLE and _sequence % 2 == 0: return
	var slot := _slots[_next]
	var side := direction.cross(Vector3.UP).normalized()
	if side.is_zero_approx(): side = Vector3.RIGHT
	var sign_side := -1.0 if _sequence % 2 == 0 else 1.0
	slot.global_position = pos - direction*0.28 + side*sign_side*0.11 + Vector3.UP*0.18
	var reference := Vector3.UP if absf(direction.dot(Vector3.UP)) < 0.95 else side
	slot.global_basis = Basis.looking_at(direction, reference)
	var colour_index := _sequence % 3
	if skin == PEARL_BUBBLE:
		slot.mesh = _bubble_mesh
		slot.material_override = _bubble_material
		slot.global_position += side * sign_side * 0.10 + Vector3.UP * 0.06
		var radius: float = [0.17, 0.25, 0.20][colour_index]
		_sizes[_next] = Vector3.ONE * float(radius)
	elif skin == EMBER:
		slot.mesh = _ember_mesh
		slot.material_override = _ember_materials[colour_index]
		_sizes[_next] = Vector3(0.14, 0.11, 0.38) if colour_index == 1 else Vector3(0.11, 0.085, 0.25)
	elif skin == GLITCH:
		slot.mesh = _glitch_mesh
		slot.material_override = _glitch_materials[colour_index]
		_sizes[_next] = Vector3(0.17, 0.095, 0.28) if colour_index == 0 else Vector3(0.12, 0.07, 0.36)
	elif not _collector_palette.is_empty():
		var flush: bool = _collector_art.get("tier") == "royal_flush"
		slot.mesh = _glitch_mesh if flush or skin.ends_with("arcade_champ") else _ember_mesh
		slot.material_override = _collector_palette[colour_index]
		# A few small paper slips or polished flecks only, below the player,
		# retaining the legacy pooled lifetime and teleport/reset behavior.
		slot.global_position += Vector3.DOWN * 0.16
		_sizes[_next] = Vector3(0.14, 0.036, 0.27) if flush else Vector3(0.092, 0.075, 0.20)
	slot.scale = _sizes[_next]
	_ages[_next] = 0.0
	slot.show()
	_next = (_next + 1) % COUNT
