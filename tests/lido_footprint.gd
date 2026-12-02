extends SceneTree

func _initialize():
	call_deferred("run")

func run():
	change_scene_to_file("res://Lido.tscn")
	await scene_changed
	await physics_frame
	await physics_frame
	var lido = current_scene
	var issues := PackedStringArray()
	var shore: PackedVector2Array = lido.outline(lido.SHORE)
	for i in shore.size():
		var middle: Vector2 = shore[i].lerp(lido.pool_outline[i],0.5)
		var p: Vector3 = lido.world_point(middle,0.2)
		var deck: Dictionary = lido.surface_hit(p,p+Vector3.DOWN*0.4,1|lido.WATER_LAYER)
		if deck.is_empty() or not deck.collider.is_in_group("floor") or lido.water_contains(p):
			issues.append("Dry perimeter broken at "+str(p))
	for x in [-18,2,23]:
		var p := Vector3(x,0,0)
		var surface: Dictionary = lido.surface_hit(p,p+Vector3.DOWN*1.5,lido.WATER_LAYER)
		var bed: Dictionary = lido.surface_hit(p,p+Vector3.DOWN*8,1)
		if surface.is_empty() or bed.is_empty() or surface.position.y-bed.position.y<3.0:
			issues.append("Missing water or depth at "+str(p))
	if not lido.surface_hit(Vector3(-5,2,-1),Vector3(9,2,-1),1).is_empty():
		issues.append("Passage under the rescue bridge is blocked")
	var eye: Vector3 = lido.spawn_point+Vector3.UP
	var tower_hit: Dictionary = lido.surface_hit(eye,Vector3(33,14,-7.8),1|lido.START_STALL_LAYER)
	if tower_hit.is_empty() or not lido.get_node("HighDive").is_ancestor_of(tower_hit.collider):
		issues.append("High-dive platform cannot be seen from the stall")
	for issue in issues: push_error(issue)
	quit(0 if issues.is_empty() else 1)
