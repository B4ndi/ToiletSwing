extends SceneTree
func _initialize(): call_deferred("run")
func run():
	change_scene_to_file(ProjectSettings.get_setting("application/run/main_scene"))
	await scene_changed
	await physics_frame
	var g=current_scene
	g.ready_to_swing()
	g.begin()
	var initial:int=g.learned
	var start:Vector3=g.player.position
	for i in 20: await physics_frame
	var ok:bool=g.player.position==start and ((initial==2 and g.lesson=="") or g.lesson==g.ATTACH)
	var first_catch: Vector3 = g.spawn_point + Vector3(0, 19.12, -28)
	ok = ok and absf(start.y - 0.38) < 0.01 and g.camera.is_position_in_frustum(first_catch)
	var point:Vector2=g.camera.unproject_position(first_catch)
	g.pointer_down(point,0)
	ok = ok and g.attached and g.anchor.distance_to(first_catch) < 3.0
	for i in 24: await physics_frame
	if initial==0:
		ok=ok and g.learned==1 and g.lesson==g.DRAG
		g.restart_button.pressed.emit()
		ok=ok and g.player.position==start and g.lesson==""
		g.pointer_down(point,0)
		for i in 24: await physics_frame
		var frozen:Vector3=g.player.position
		for i in 15: await physics_frame
		ok=ok and g.lesson==g.DRAG and g.player.position==frozen
		g.pointer_move(point+Vector2(30,-30),0)
		ok=ok and g.learned==2 and g.steer>0 and g.reel<0
	g.pointer_move(point, 0)
	var fixed_anchor: Vector3 = g.anchor
	var midpoint: Vector3 = (g.player.position + fixed_anchor) * 0.5
	g.box(midpoint, Vector3(3, 2, 1), Color.WHITE, "fixture")
	for sample in [[0, 4], [50, 10], [100, 16], [0, 4], [-50, -6], [-100, -16], [0, 4]]:
		g.pointer_move(point + Vector2.DOWN * float(sample[0]), 0)
		var before: float = g.length_now
		for i in 10: await physics_frame
		var expected: float = before - float(sample[1]) / 6.0
		ok = ok and absf(g.length_now - expected) < 0.002 and g.attached and g.anchor == fixed_anchor
	g.pointer_up(0,false)
	g.player.position=Vector3(g.ROOM_WIDTH / 2 - 1,7,-200)
	g.player.velocity=Vector3(20,0,0)
	for i in 45: await physics_frame
	ok=ok and g.mode=="crash"
	# Wipeouts intentionally give the ragdoll time to play before offering Retry.
	for i in 210: await physics_frame
	ok=ok and g.mode=="end" and g.menu.page=="Wipeout"
	var retry: Button
	for candidate in g.menu.column.find_children("*", "Button", true, false):
		if candidate.text=="Try again":
			retry=candidate
			break
	if retry: retry.pressed.emit()
	else: ok=false
	await physics_frame
	ok=ok and g.mode=="play" and g.player.position==start and g.lesson=="" and g.rider.visible and g.player.collision_layer==1
	print("Restart and tutorial check. Initial progress ",initial," passed ",ok)
	quit(0 if ok else 1)
