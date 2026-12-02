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
	var point:Vector2=g.camera.unproject_position(Vector3(0,5.7,-9))
	g.pointer_down(point,0)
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
	var initial_length: float = g.length_now
	var fixed_anchor: Vector3 = g.anchor
	var midpoint: Vector3 = (g.player.position + fixed_anchor) * 0.5
	g.box(midpoint, Vector3(3, 2, 1), Color.WHITE, "fixture")
	for drag in [0, 50, 100, 0, -50, -100, 0]:
		g.pointer_move(point + Vector2.DOWN * drag, 0)
		var before: float = g.length_now
		for i in 10: await physics_frame
		var expected: float = before - drag / 100.0 * 4.0 / 6.0
		ok = ok and absf(g.length_now - expected) < 0.002 and g.attached and g.anchor == fixed_anchor
	ok = ok and is_equal_approx(initial_length, g.length_now)
	g.pointer_up(0,false)
	g.player.position=Vector3(55,7,-200)
	g.player.velocity=Vector3(20,0,0)
	for i in 45: await physics_frame
	ok=ok and g.mode=="play" and g.player.position==start and g.lesson==""
	print("Restart and tutorial check. Initial progress ",initial," passed ",ok)
	quit(0 if ok else 1)
