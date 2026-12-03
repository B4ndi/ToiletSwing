extends SceneTree

func _initialize(): call_deferred("run")

func run():
	var args:=OS.get_cmdline_user_args()
	var side := -1 if "--left" in args else 1
	var lead := 22.0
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
	for tick in 60000:
		await physics_frame
		if g.roll_secured:
			print("WIN seconds=",tick/60.0," grips=",grips," peak=",peak," recovery=",recovered," low=",min_height)
			quit()
			return
		if g.mode=="crash": break
		peak=maxf(peak,g.player.velocity.length())
		var p:Vector3=g.player.position
		if (p.z < -90 and p.z > -95 and p.x * side <= 0) or (p.z < -210 and p.z > -215 and p.x * (-side if "--switch" in args else side) <= 0):
			push_error("Pilot entered the wrong fork")
			quit(1)
			return
		var z:float=p.z-lead
		var target := Vector3.ZERO
		var best := INF
		for child in get_nodes_in_group("course_anchors"):
			var pos: Vector3 = child.position
			var lane := -side if "--switch" in args and pos.z < -160 else side
			if pos.x * lane < 0 or pos.z >= p.z - 4: continue
			var underside := pos + Vector3.DOWN * 0.5
			if p.distance_to(underside) >= g.MAX_ROPE_REACH: continue
			var score := absf(pos.z - z)
			if score < best:
				best = score
				target = underside
		if p.z < -272: target = Vector3(0, 0.01, g.goal.z)
		if g.waiting_for_first_shot: target=g.spawn_point + Vector3(0, 19.12, -28)
		if g.lesson==g.DRAG:
			g.pointer_move(Vector2(g.touch_start+side*13,g.touch_height+13),0)
		elif g.attached:
			# Neutral now gives the route pilot its usual 4 m/s pull.
			g.pointer_move(Vector2(g.touch_start + clampf((target.x-p.x)*5,-68,68),g.touch_height),0)
			if g.player.position.z<g.anchor.z+2 or g.shot_time>3.4:
				g.pointer_up(0,false)
				wait=7
				if "--recover" in args and grips==8: wait=58
		elif wait>0: wait-=1
		else:
			g.pointer_up(0,false)
			var point:Vector2=g.camera.unproject_position(target)
			if not g.camera.is_position_in_frustum(target) or not g.reachable_hit(g.aim_hit(point)):
				# From a low landing, use a visible forward catch to regain height.
				var best_progress := 0.0
				for u in [0.15, 0.35, 0.5, 0.65, 0.85]:
					for v in [0.05, 0.2, 0.4, 0.6]:
						var sample: Vector2 = g.get_viewport().get_visible_rect().size * Vector2(u,v)
						var hit: Dictionary = g.aim_hit(sample)
						if not g.reachable_hit(hit) or hit.position.y < p.y + 1: continue
						var progress: float = p.z - hit.position.z + 0.6 * (absf(p.x) - absf(hit.position.x))
						if progress > best_progress:
							best_progress = progress
							point = sample
			if g.get_viewport().get_visible_rect().has_point(point):
				g.pointer_down(point,0)
				if g.attached: grips+=1
		if grips==8 and not g.attached: min_height=minf(min_height,p.y)
		if grips>8 and min_height<4 and p.y>min_height+2: recovered=true
	print("FAIL ",g.mode," ",g.player.position," grips=",grips)
	quit(1)
