extends SceneTree
func _initialize(): call_deferred("run")
func touch(pressed: bool, dx:=0.0):
	var p:=Vector2(175,580)
	var e:=InputEventScreenTouch.new()
	e.position=p
	e.pressed=pressed
	root.push_input(e,true)
	if pressed and dx!=0:
		var d:=InputEventScreenDrag.new()
		d.position=p+Vector2(dx,-12)
		d.relative=Vector2(dx,-12)
		root.push_input(d,true)
func run():
	var east := "--east" in OS.get_cmdline_user_args()
	var timing := 0.94 if east else 0.7
	var checked_choice := false
	root.size=Vector2i(390,844)
	change_scene_to_file(ProjectSettings.get_setting("application/run/main_scene"))
	await scene_changed
	await physics_frame
	var g=current_scene
	g.ready_to_swing()
	g.begin()
	var down:=false
	var delay:=0
	var count:=0
	for tick in 1800:
		await physics_frame
		if g.mode!="play":
			print("DONE ",g.mode," ",g.player.position)
			quit(0 if g.roll_secured and checked_choice else 1);return
		if g.attached and count==2 and not checked_choice:
			checked_choice = true
			if g.lanes.current.name != ("EastTruss" if east else "WestTruss"):
				push_error("Drag selected the wrong side")
				quit(1)
				return
		if down and ((g.attached and g.lanes.window(g)>timing) or (not g.attached and g.press_time<=0)):
			touch(false);down=false;delay=5
		elif not down and delay<=0:
			var dx:=0.0
			if count==1: dx=50.0 if east else -50.0
			if count>=2:
				var goal_delta: Vector3 = g.landing_mark-g.player.position
				var steer: float = g.camera.global_basis.x.dot(goal_delta.normalized())
				if absf(steer)>0.11: dx=signf(steer)*50
			touch(true,dx);down=true;count+=1
		else: delay-=1
	print("timeout ",g.player.position);quit(1)
