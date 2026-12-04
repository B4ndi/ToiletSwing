extends Node3D
## Optional low rescue below the second right-side hand dryer, not a tether target.
const MIN_X := 15.5
const MAX_X := 25.0
const MIN_Y := -12.0
const MAX_Y := 10.5
const MIN_Z := -460.0
const MAX_Z := -442.0
const UP_ACCEL := 54.0
const UP_SPEED := 15.0

var wisps: Array[MeshInstance3D] = []
var wind_time := 0.0

func build() -> void:
	if not wisps.is_empty():
		return
	var mesh := PrismMesh.new()
	mesh.size = Vector3(0.64, 2.30, 0.14)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.albedo_color = Color(0.52, 0.96, 1.0, 0.70)
	for i in 15:
		var wisp := MeshInstance3D.new()
		wisp.mesh = mesh
		wisp.material_override = mat
		wisp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		wisp.set_meta("solid_fixture", true)
		add_child(wisp)
		wisps.append(wisp)
	animate_air()

func _process(dt: float) -> void:
	wind_time = fposmod(wind_time + dt, 2.0)
	animate_air()

func animate_air() -> void:
	for i in wisps.size():
		var band := fposmod(wind_time * 0.5 + float(i) / 15.0, 1.0)
		var strand := (float(i % 5) - 2.0) * 1.30
		wisps[i].position = Vector3(20.0 + strand - band * 2.0, lerpf(MIN_Y, 16.5, band), -451.0 + strand * 2.9)
		var fade := smoothstep(0.0, 0.12, band) * (1.0 - smoothstep(0.84, 1.0, band))
		wisps[i].scale = Vector3.ONE * maxf(0.001, fade)

func reset() -> void:
	wind_time = 0
	animate_air()

func before_move(game, dt: float) -> void:
	if not can_process() or game.mode != "play" or game.attached or game.grinding:
		return
	var p: Vector3 = game.player.position
	if p.x <= MIN_X or p.x >= MAX_X or p.y <= MIN_Y or p.y >= MAX_Y or p.z <= MIN_Z or p.z >= MAX_Z:
		return
	var weight := smoothstep(MIN_X, MIN_X + 2.0, p.x) * (1.0 - smoothstep(MAX_X - 2.0, MAX_X, p.x))
	weight *= smoothstep(MIN_Z, MIN_Z + 3.0, p.z) * (1.0 - smoothstep(MAX_Z - 3.0, MAX_Z, p.z))
	weight *= smoothstep(MIN_Y, MIN_Y + 2.0, p.y) * (1.0 - smoothstep(MAX_Y - 2.0, MAX_Y, p.y))
	var velocity: Vector3 = game.player.velocity
	# A rider crossing the grille faster has less time in the airflow.
	# Give the greatest push to low, descending falls, then taper into ascent.
	var crossing := smoothstep(18.0, 32.0, absf(velocity.z))
	var rise_speed := UP_SPEED + crossing * 4.0
	if velocity.y < rise_speed:
		var falling := smoothstep(0.0, 12.0, -velocity.y)
		var acceleration := UP_ACCEL + crossing * (52.0 + falling * 55.0)
		velocity.y = minf(rise_speed, velocity.y + acceleration * dt * weight)
		game.player.velocity = velocity
