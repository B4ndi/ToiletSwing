extends Node3D
## Small decorative pearl spray during the existing landing animation.
## No physics nodes, shadows, rope surfaces, or extra camera motion.
const LIFE := 1.25
const ORBS := 15
var _player: Node3D
var _age := 0.0
var _drops: Array[MeshInstance3D] = []

static func play(game: Node3D) -> Node3D:
	var spray := new()
	spray.name = "RoyalPearlFinish"
	spray._player = game.get("player") as Node3D
	game.add_child(spray)
	return spray

func _ready() -> void:
	var bubble := SphereMesh.new()
	bubble.radius = 0.5
	bubble.height = 1.0
	bubble.radial_segments = 8
	bubble.rings = 5
	var sheen := ShaderMaterial.new()
	sheen.shader = preload("res://PearlBubble.gdshader")
	var pearl := StandardMaterial3D.new()
	pearl.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	pearl.albedo_color = Color("#fff0bd")
	for i in ORBS:
		var drop := MeshInstance3D.new()
		drop.name = "PearlDrop%d" % (i + 1)
		drop.mesh = bubble
		drop.material_override = pearl if i % 4 == 0 else sheen
		drop.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		drop.set_meta("solid_fixture", true)
		drop.scale = Vector3.ZERO
		add_child(drop)
		_drops.append(drop)

func _process(dt: float) -> void:
	if not is_instance_valid(_player) or _age >= LIFE or get_parent().get("mode") != "landing":
		queue_free()
		return
	_age += dt
	var t := clampf(_age / LIFE, 0.0, 1.0)
	global_position = _player.global_position + Vector3.UP * 0.72
	for i in _drops.size():
		var u := float(i) / ORBS
		var angle := u * TAU + t * 2.7
		var radius := lerpf(0.38, 2.15, 1.0 - pow(1.0 - t, 2.0))
		var y := sin(t * PI) * (0.33 + 0.75 * (i % 3) / 2.0) + u * 0.35
		_drops[i].position = Vector3(cos(angle) * radius, y, sin(angle) * radius)
		var size := (0.17 + 0.03 * (i % 3)) * smoothstep(0.0, 0.14, t) * (1.0 - smoothstep(0.65, 1.0, t))
		_drops[i].scale = Vector3.ONE * size
