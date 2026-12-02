extends SceneTree

func _initialize(): call_deferred("run")

func run():
	var args:=OS.get_cmdline_user_args()
	var side := -1 if "--left" in args else 1
	var lead := 16.0 if side<0 else 23.0
	root.size=Vector2i(390,844)
	change_scene_to_file(ProjectSettings.get_setting("application/run/main_scene"))
	await scene_changed
	await physics_frame
	var g=current_scene
	g.ready_to_swing()
	g.begin()
	var grips:=0
	var peak:=0.0
	var min_height:=100.0
	var recovered:=false
	var wait:=0
	for tick in 36000:
		await physics_frame
		if g.roll_secured:
			print("WIN seconds=",tick/60.0," grips=",grips," peak=",peak," recovery=",recovered," low=",min_height)
			quit()
			return
		if g.mode=="crash": break
		peak=maxf(peak,g.player.velocity.length())
		var p:Vector3=g.player.position
		var z:float=p.z-lead
		var bay:=clampi(roundi((-z-50)/96),0,40)
		var x:float=side*(8+3*sin(bay*.75))
		var y:float=16+side*3+2*sin(bay*.48)
		var target:=Vector3(x,y-.4,clampf(z,-50-bay*96-43,-50-bay*96+43))
		if g.waiting_for_first_shot: target=Vector3(0,5.7,-9)
		if g.lesson==g.DRAG:
			g.pointer_move(Vector2(g.touch_start+side*13,g.touch_height+13),0)
		elif g.attached:
			if g.player.position.z<g.anchor.z+2 or g.shot_time>2.1:
				g.pointer_up(0,false)
				wait=5 if side<0 else 12
				if "--recover" in args and grips==8: wait=58
		elif wait>0: wait-=1
		else:
			g.pointer_up(0,false)
			var point:Vector2=g.camera.unproject_position(target)
			if g.camera.is_position_in_frustum(target):
				g.pointer_down(point,0)
				if g.attached: grips+=1
		if grips==8 and not g.attached: min_height=minf(min_height,p.y)
		if grips>8 and min_height<4 and p.y>min_height+2: recovered=true
	print("FAIL ",g.mode," ",g.player.position," grips=",grips)
	quit(1)
