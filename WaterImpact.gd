extends RefCounted
## A short-lived splash and spreading foam owned by the wreck. No bodies,
## input hooks or fluid effects on the live rider.
static func spawn(parent: Node3D, point: Vector3, velocity: Vector3) -> void:
	var effect := Node3D.new()
	effect.name = "LiquidImpact"
	parent.add_child(effect)
	effect.global_position = point
	var force := clampf(velocity.length() / 30.0, 0.4, 1.6)
	var tint := Color("#bcf2e3")
	burst(effect, velocity, force, tint, 48, false)
	burst(effect, velocity, force, Color("#5cb7bd"), 23, true)
	var heading := Vector3(velocity.x,0.0,velocity.z).limit_length(13.0)
	for i in range(3):
		var wave := ripple(effect, tint, i)
		var material := wave.material_override as StandardMaterial3D
		var opacity := 0.70 - 0.13 * i
		var longer := 1.12 + 0.13*i
		var spread := (2.25 + i*0.67) * sqrt(force)
		wave.visible = false
		var track := effect.create_tween()
		track.tween_interval(i*0.135)
		track.tween_property(wave,"visible",true,0.0)
		track.set_parallel(true)
		track.tween_property(wave,"scale",Vector3(spread,1,spread),longer).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD).from(Vector3(0.38+i*0.18,1,0.38+i*0.18))
		track.tween_property(wave,"position",heading*0.057+Vector3.UP*(0.030+i*0.009),longer).from(Vector3.UP*(0.030+i*0.009))
		track.tween_property(material,"albedo_color:a",0.0,longer).from(opacity)
	var cleanup := effect.create_tween()
	cleanup.tween_interval(1.88)
	cleanup.tween_callback(effect.queue_free)

static func burst(parent: Node3D, v: Vector3, force: float, tint: Color, count: int, small: bool) -> void:
	var spray := CPUParticles3D.new()
	spray.name = "SkimmingSpray" if small else "FoamSplash"
	spray.emitting = false
	spray.one_shot = true
	spray.amount = count
	spray.lifetime = 0.46 if small else 0.82
	spray.explosiveness = 0.96
	spray.randomness = 0.13
	spray.direction = (Vector3(v.x,0,v.z).limit_length(23.0) * (0.045 if small else 0.016) + Vector3.UP).normalized()
	spray.spread = 76.0 if small else 53.0
	spray.initial_velocity_min = 3.0 * force
	spray.initial_velocity_max = (7.0 if small else 9.2) * force
	spray.gravity = Vector3.DOWN * 20.0
	spray.scale_amount_min = 0.38
	spray.scale_amount_max = 1.3
	var shrink := Curve.new()
	shrink.add_point(Vector2(0.0,1.0))
	shrink.add_point(Vector2(0.58,0.78))
	shrink.add_point(Vector2(1.0,0.0))
	spray.scale_amount_curve = shrink
	var drop := SphereMesh.new()
	drop.radial_segments = 5
	drop.rings = 2
	drop.radius = 0.062 if small else 0.11
	drop.height = 0.13 if small else 0.28
	var finish := StandardMaterial3D.new()
	finish.albedo_color = tint
	finish.roughness = 0.42
	drop.material = finish
	spray.mesh = drop
	parent.add_child(spray)
	spray.emitting = true

static func ripple(parent: Node3D, tint: Color, offset: int) -> MeshInstance3D:
	var mesh := SurfaceTool.new()
	mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(32):
		if (i + offset*2) % 11 == 0: continue
		var angle := TAU * i / 32.0
		var next := TAU * (i+1) / 32.0
		var a := Vector3(cos(angle),0,sin(angle))
		var b := Vector3(cos(next),0,sin(next))
		var inset := 0.93 + 0.022 * sin(angle*5 + offset)
		for p in [a,b,b*inset,a,b*inset,a*inset]:
			mesh.add_vertex(p)
	var ring := MeshInstance3D.new()
	ring.name = "ExpandingSurfaceRing"
	ring.mesh = mesh.commit()
	var finish := StandardMaterial3D.new()
	finish.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	finish.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	finish.cull_mode = BaseMaterial3D.CULL_DISABLED
	finish.albedo_color = tint
	ring.material_override = finish
	parent.add_child(ring)
	return ring
