extends RefCounted

var surfaces: Array[MeshInstance3D] = []
var current: MeshInstance3D
var entry := Vector3.FORWARD
var recovering := false

func reset():
	current = null
	entry = Vector3.FORWARD
	recovering = false

func planar(v: Vector3) -> Vector3:
	return Vector3(v.x,0,v.z)

func guide(game) -> Vector3:
	var velocity := planar(game.player.velocity)
	var heading: Vector3 = velocity.normalized() if velocity.length()>2 else entry
	return game.player.position+heading*16+Vector3.UP*7

func select(game, drag: Vector2) -> Dictionary:
	var origin: Vector3 = game.player.position+Vector3.UP*0.35
	var forward := planar(-game.camera.global_basis.z).normalized()
	var view: Vector2 = game.get_viewport().get_visible_rect().size
	var indicated := drag.length()>=12
	var aim := Vector2(0.5,0.35)
	if indicated: aim += drag.normalized()*Vector2(0.34,0.24)
	var best := {}
	var lowest := INF
	for mesh in surfaces:
		var bounds := mesh.get_aabb()
		var projected := mesh.to_local(origin+planar(-game.camera.global_basis.z)*12)
		# Include local samples on both axes, including the reachable part of a long face.
		var nearest := projected.clamp(bounds.position,bounds.end)
		for x in [nearest.x-8,nearest.x,nearest.x+8,bounds.position.x+0.2,bounds.end.x-0.2]:
			for z in [nearest.z-16,nearest.z-8,nearest.z,nearest.z+8,nearest.z+16,bounds.position.z+0.2,bounds.end.z-0.2]:
				var local := Vector3(x,bounds.position.y+0.12,z).clamp(bounds.position,bounds.end)
				var target := mesh.to_global(local)
				if planar(target-origin).dot(forward)<1.0: continue
				var distance := target.distance_to(origin)
				if distance>34 or distance<2 or not game.camera.is_position_in_frustum(target): continue
				var screen: Vector2 = game.camera.unproject_position(target)/view
				if indicated and absf(drag.normalized().x)>0.55 and (screen.x-0.5)*signf(drag.x)<-0.035: continue
				var cost := screen.distance_to(aim)+0.22*distance/34
				if mesh.name == "Roof": cost += 0.20
				if mesh == current or cost >= lowest: continue
				var hit: Dictionary = game.surface_hit(origin,target,1|game.START_STALL_LAYER)
				if hit.is_empty() or hit.collider.get_parent()!=mesh: continue
				var sight: Dictionary = game.surface_hit(game.camera.position,hit.position,1)
				if not sight.is_empty() and sight.collider!=hit.collider: continue
				lowest = cost
				best = hit
	return best

func caught(game, hit: Dictionary):
	current = hit.collider.get_parent()
	entry = planar(hit.position-game.player.position).normalized()

func dropped():
	current = null

func window(game) -> float:
	if not current: return 0.0
	var lead := clampf(game.player.velocity.length()*0.25,2.0,6.0)
	return (1.0-smoothstep(-1,lead+4,planar(game.anchor-game.player.position).dot(entry)))*smoothstep(0.18,0.42,game.shot_time)
