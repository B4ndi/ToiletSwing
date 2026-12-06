extends "res://tests/expansion_forge_green_replay.gd"
## Actual touch-only route replays. Checks which physical fixture held the
## rope, the third beat on the needle, the accessible inside/outer transfer,
## an ordinary delayed release and the real Wipeout / Try again flow.
func course_key() -> String: return "record_shop"
func scene_path() -> String: return "res://expansion/RecordShop.tscn"

func gear_aim(game, row: Array) -> Vector2:
	var mid:Vector3=row[1]
	if game.player.position.distance_to(mid)>46.0: return Vector2.INF
	for y: float in [-.5,.9,2.5,-1.4]:
		for xx: float in [0,-.30,.30,-.42,.42,-.18,.18]:
			for zz: float in [.16,-.16,0,.30]:
				var at:Vector3=mid+Vector3(xx*float(row[2].x),y,zz*float(row[2].z))
				if not game.camera.is_position_in_frustum(at): continue
				var pt:Vector2=game.camera.unproject_position(at)
				var hit:Dictionary=game.aim_hit(pt)
				if game.reachable_hit(hit) and hit.collider.get_parent().name==row[0]: return pt
	return Vector2.INF

func _pic(key:String):
	var dir:=OS.get_environment("TS_RECORD_PREVIEW")
	if DisplayServer.get_name()=="headless" or dir.is_empty(): return
	RenderingServer.force_draw(false)
	root.get_texture().get_image().save_png(dir+"/"+key+".png")

func run():
	if not OS.get_environment("TS_RECORD_PREVIEW").is_empty() and DisplayServer.get_name()!="headless":
		RenderingServer.render_loop_enabled=false
	var g=await launch()
	if not g: push_error("Record shop failed real start.");quit(1);return
	# A tap through the headphone opening must not hit an invisible old beam;
	# the adjacent cup and all named equipment are real raycast geometry.
	var p0:Vector3=g.ENTRY[0][1]+Vector3.DOWN*.75
	var gap:Dictionary=g.surface_hit(p0+Vector3.BACK*8,p0+Vector3.FORWARD*8,1)
	var cup:Dictionary=g.surface_hit(p0+Vector3.LEFT*4.4+Vector3.BACK*8,p0+Vector3.LEFT*4.4+Vector3.FORWARD*8,1)
	if not gap.is_empty() or cup.is_empty() or cup.collider.get_parent().name!="ShopBell":
		push_error("Record headphone opening is not a real opening");await finish_scene(g,1);return
	for row: Array in g.ENTRY+g.GROOVE+g.RUNOUT+g.CUT:
		var eq=g.get_node_or_null(NodePath(String(row[0])))
		if not eq or not eq.get_node("PlayableSurface").get_child(0).shape is ConcavePolygonShape3D:
			push_error("Record station is not the physical audio equipment: "+String(row[0]));await finish_scene(g,1);return
	var args:=OS.get_cmdline_user_args()
	var inside:bool="--cut" in args
	var miss:bool="--miss" in args
	var delay:bool="--delayed" in args
	var trace:bool="--trace" in args
	var route:Array=g.ENTRY+(g.CUT if inside else g.GROOVE)+g.RUNOUT
	var caught:=0
	var detached_frames:=0
	var max_rope:=0.0
	var distance:=0.0
	var prev:Vector3=g.player.position
	var last_dir:=0
	var reversals:=0
	var needle_release:=INF
	var pictured:Dictionary={}
	for tick in 2600:
		await physics_frame
		var p:Vector3=g.player.position
		var v:Vector3=g.player.velocity
		distance+=prev.distance_to(p); prev=p
		if absf(v.x)>8:
			var sg:=signi(roundi(v.x))
			if last_dir!=0 and sg!=last_dir: reversals+=1
			last_dir=sg
		if g.roll_secured:
			print("record_shop %s won %.2fs with %d catches, %.1fm actual / %.1fm route, %d turns, max rope %.2f, needle release %.1fm, beat %d, drops %d, inside/outer %d/%d"%["label cut" if inside else "hold outer",g.race_seconds,caught,distance,g.route_length,reversals,max_rope,needle_release,g.furthest_beat,g.needle_drops,g.inside_catches,g.outer_catches])
			for i in 190:
				await physics_frame
				if g.mode=="end": break
			var ok:bool=g.mode=="end" and g.menu.page=="Victory" and caught==route.size() and reversals>=2 and max_rope<=40.01 and distance>375 and not miss
			ok=ok and (g.inside_catches==1 and g.outer_catches==0 and g.needle_drops==0 and needle_release<1 if inside else g.inside_catches==0 and g.outer_catches==1 and g.needle_drops==1 and needle_release>5)
			if not ok: push_error("Record gear route assertion")
			await finish_scene(g,0 if ok else 1);return
		if g.mode in ["crash","end"]:
			if miss:
				var ok:bool=g.mode=="crash" and caught>=6
				for i in 220:
					await physics_frame
					if g.mode=="end": break
				ok=ok and g.menu.page=="Wipeout"
				var retry: Button
				for b in g.menu.find_children("*","Button",true,false):
					if b.text=="Try again": retry=b
				if retry:
					g.menu.scroller.ensure_control_visible(retry)
					for i in 4: await process_frame
					tap(retry)
					for i in 3: await physics_frame
				ok=ok and g.mode=="play" and g.waiting_for_first_shot and not g.attached and g.needle_drops==0 and g.inside_catches==0 and g.outer_catches==0 and g.furthest_beat==-1
				print("Record needle miss → Wipeout → Retry: ",ok)
				if not ok: push_error("Record retry assertion");quit(1);return
				await finish_scene(g,0);return
			break
		if not pictured.has("opening") and caught==1 and g.shot_time>.35:
			pictured.opening=true; _pic("01-phones")
		if not pictured.has("approach") and caught==5 and g.shot_time>.45:
			pictured.approach=true; _pic("02-needle-approach")
		if not pictured.has("decide") and caught==6 and g.shot_time>.50:
			pictured.decide=true; _pic("03-choice")
		if not pictured.has("drop") and g.needle_drops==1:
			pictured.drop=true; _pic("04-needle-drop")
		if not pictured.has("payoff") and caught==7 and g.shot_time>.15:
			pictured.payoff=true; _pic("04-payoff")
		if not pictured.has("exit") and caught==11 and g.shot_time>.50:
			pictured.exit=true; _pic("05-sleeve-bins")
		if g.attached:
			var j:=caught-1
			var at:=hflat(route[j][1])
			var dest:=hflat(route[caught][1] if caught<route.size() else g.goal)
			var prev_grip:=hflat(route[j-1][1] if j else g.spawn_point)
			var incoming:=prev_grip.direction_to(at)
			var out:=at.direction_to(dest)
			var along:float=(hflat(p)-at).dot(incoming)
			var want:=hflat(p).direction_to(at+out*maxf(4.0,along+15.0))
			var steer:=clampf((want*maxf(12,hflat(v).length())-hflat(v)).dot(g.steering_right())*6,-70,70)
			var reel:=63.0 if j>0 else 57.0
			drag(Vector2(g.touch_start+steer,g.touch_height+reel))
			var release_offset:=5.1
			var passed:bool=(hflat(p)-hflat(g.anchor)).dot(incoming.lerp(out,.5).normalized())>=release_offset
			if j==g.ENTRY.size()-1:
				var needle_pos:float=(p-g.CUE_ORIGIN).dot(g.CUE_AXIS)
				passed=needle_pos>=( -4.8 if inside else (10.3 if delay else 7.3))
				if passed: needle_release=needle_pos
			if caught==route.size(): passed=passed and ((p.y>g.goal.y+2 and v.y>=-1) or v.y>8)
			if passed or g.shot_time>3.9:
				if trace: print("release ",tick," #",j," ",route[j][0]," p=",p," v=",v," elapsed=",g.shot_time)
				touch(Vector2.ZERO,false); detached_frames=0
		elif caught<route.size():
			detached_frames+=1
			if miss and caught>=6: continue
			if delay and caught in [3,8,11] and detached_frames<9: continue
			var next:Array=route[caught]
			var pos:=gear_aim(g,next)
			if not pos.is_finite():
				if trace and detached_frames%25==0: print("seek ",next[0]," p=",p," d=",p.distance_to(next[1])," v=",v," front=",g.camera.is_position_in_frustum(next[1]))
				continue
			touch(pos,true)
			if g.attached:
				caught+=1
				max_rope=maxf(max_rope,g.length_now)
				if trace: print("catch ",tick," #",caught," ",next[0]," p=",p," a=",g.anchor)
			else: touch(Vector2.ZERO,false)
	push_error("Record shop %s stopped %s after %d at %s, v %s" %[str(args),g.mode,caught,g.player.position,g.player.velocity]);quit(1)


func finish_scene(game,code: int):
	for sound in game.find_children("*","AudioStreamPlayer",true,false):
		sound.stop()
		sound.stream=null
	game.queue_free()
	# Fixed-FPS headless/render captures can complete five frames before the
	# audio mix thread releases its final looped Ogg buffer.
	if DisplayServer.get_name()!="headless":
		for i in 12:
			OS.delay_msec(12)
			await process_frame
	for i in 3: await process_frame
	quit(code)
