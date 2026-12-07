extends SceneTree
## Native portrait replay: only the previous clear is seeded in a disposable
## career. Both route choices, including bailout and Retry, use screen touches.
const KEY := "wind_up_toy_workshop"
var traces := false
var capture := ""
var viewport_size := Vector2(390,844)
const FRAME_STOPS := ["leg_01","leg_02","leg_04","leg_08","choice","click_3","tooth","leg_12","leg_17","victory","wipeout","retry"]
func _initialize():
	traces = "--trace" in OS.get_cmdline_user_args()
	capture = OS.get_environment("TS_TOY_FRAMES")
	if DisplayServer.get_name() != "headless": RenderingServer.render_loop_enabled = false
	call_deferred("run")
func touch(p: Vector2,down: bool):
	var e := InputEventScreenTouch.new(); e.index=0; e.position=p; e.pressed=down
	root.push_input(e,true)
func drag(p: Vector2):
	var e := InputEventScreenDrag.new(); e.index=0; e.position=p
	root.push_input(e,true)
func click(p: Vector2):
	touch(p,true);touch(p,false)
func flat(v: Vector3) -> Vector3: return v * Vector3(1,0,1)
func frame(tag: String):
	if tag in FRAME_STOPS and not capture.is_empty() and DisplayServer.get_name() != "headless":
		RenderingServer.force_draw(false)
		root.get_texture().get_image().save_png(capture.path_join(KEY+"_"+tag+".png"))
func visible_fixture(g,n: String,p: Vector3) -> bool:
	for d:Vector3 in [Vector3.ZERO,Vector3.RIGHT*2.3,Vector3.LEFT*2.3,Vector3.UP*.9,Vector3.DOWN*.9,Vector3(1.8,-.75,.35),Vector3(-1.8,.75,-.35)]:
		var w := p + d
		if not g.camera.is_position_in_frustum(w): continue
		if not root.get_visible_rect().grow(-9.).has_point(g.camera.unproject_position(w)): continue
		var eye: Vector3 = g.camera.position
		var h: Dictionary = g.surface_hit(eye,w+eye.direction_to(w)*3,1 | g.Art.L | g.START_STALL_LAYER)
		if not h.is_empty() and h.collider.get_parent().name == n:return true
	return false
func pick(g,name_: String,center: Vector3) -> Vector2:
	if g.player.position.distance_to(center) > 45.: return Vector2.INF
	for yy: float in [0.,-.85,.85,-1.85,1.85,2.65]:
		for xx: float in [0.,-2.4,2.4,-3.7,3.7,-5.,5.]:
			for zz: float in [0.,.85,-.85,1.55,-1.55]:
				var w := center + Vector3(xx,yy,zz)
				if not g.camera.is_position_in_frustum(w): continue
				var p: Vector2 = g.camera.unproject_position(w)
				if not root.get_visible_rect().grow(-6.).has_point(p) or g.restart_button.get_global_rect().grow(4.).has_point(p): continue
				var h: Dictionary = g.aim_hit(p)
				if g.reachable_hit(h) and h.collider.get_parent().name == name_ and g.player.position.distance_to(h.position) < 38.8:
					# Route offers must actually be visible, including geometry only
					# queried by bodies or camera protection, not just aim objects.
					var eye: Vector3 = g.camera.position
					var covered: Dictionary = g.surface_hit(eye,h.position-eye.direction_to(h.position)*.16,g.Art.L)
					if covered.is_empty():return p
	return Vector2.INF
func want_finish(g) -> bool:
	var p: Vector3 = g.player.position
	var v: Vector3 = g.player.velocity
	if g.shot_time < g.flight or v.dot(p.direction_to(g.goal)) <= 0.: return false
	if g.tension > 0.:
		var tangent := v.slide(p.direction_to(g.anchor))
		v += (tangent * .24 * smoothstep(2,8,tangent.length())).limit_length(5)
	for j in 36:
		v.y -= 14.5*.05;v=v.limit_length(31);p+=v*.05
		if p.y>g.goal.y-3.55 and p.distance_to(g.goal)<6.75:return true
	return false
func find_missed_tap(g) -> bool:
	for y: float in [.79,.31,.21,.67,.90]:
		for x: float in [.10,.86,.13,.91]:
			var at:=viewport_size * Vector2(x,y)
			if g.reachable_hit(g.aim_hit(at)): continue
			var near := false
			for ring in [1,2]:
				for spoke in 8:
					var p: Vector2 = at + Vector2.RIGHT.rotated(TAU*spoke/8.) * viewport_size.x * .025 * ring
					if root.get_visible_rect().has_point(p) and g.reachable_hit(g.aim_hit(p)):
						near = true
			if near:continue
			touch(at,true)
			var missed: bool = not g.attached
			touch(at,false)
			if missed:return true
			return false
	return false
func teeth_seated(g) -> bool:
	for tooth:Vector3 in [g.tooth_position(),g.tooth_position(true)]:
		var stem:Vector3=tooth+Vector3.UP*(g.Art.BRACKET-.35)
		var contact:Dictionary=g.surface_hit(stem,stem+Vector3.UP*1.60,g.Art.L)
		if contact.is_empty() or contact.collider.get_parent().name!="IndexedGearWheel":
			return false
	return true

func stop(g,success: bool):
	if DisplayServer.get_name()!="headless": RenderingServer.render_loop_enabled=true
	for snd: AudioStreamPlayer in g.find_children("*","AudioStreamPlayer",true,false):
		snd.stop();snd.stream=null
	g.wind.stop();g.wind.stream=null
	g.queue_free()
	for i in 12:
		if DisplayServer.get_name()!="headless":OS.delay_msec(16)
		await process_frame
	quit(0 if success else 1)
func fail(note: String):
	push_error(KEY+" "+note)
	quit(1)
func run():
	var args := OS.get_cmdline_user_args()
	var feature: bool = "--feature" in args
	var bail: bool = "--bail" in args
	var miss: bool = "--miss" in args
	var late: bool = "--late" in args
	var second: bool = "--second" in args
	if not preload("res://tests/course_prototype_fixture.gd").unlock_for_replay(self,KEY):
		quit(1);return
	remove_meta("launch_selected_level")
	viewport_size = Vector2(375,667) if "--compact" in args else Vector2(390,844)
	root.size = Vector2i(viewport_size)
	change_scene_to_file("res://GiantBathroom.tscn")
	await scene_changed
	for n in 6: await process_frame
	var button := current_scene.menu.find_child(KEY+"CourseButton",true,false) as Button
	if button == null or button.disabled:fail("Missing unlocked course in Levels");return
	current_scene.menu.scroller.ensure_control_visible(button)
	for n in 5: await process_frame
	click(button.get_global_rect().get_center())
	for n in 120:
		await process_frame
		if current_scene and current_scene.has_method("level_key") and current_scene.level_key() == KEY:break
	if not current_scene or not current_scene.has_method("level_key") or current_scene.level_key() != KEY:fail("Course did not start from actual Levels entry");return
	var g=current_scene
	for n in 690:
		await physics_frame
		if g.mode == "ready":break
	if g.mode != "ready": fail("No Play card");return
	click(g.button.get_global_rect().get_center())
	for n in 4:await physics_frame
	if g.mode != "play" or not g.waiting_for_first_shot or g.player.position.distance_to(g.spawn_point)>.03:
		fail("Rider did not remain stationary until first grip");return
	var before: Vector3 = g.tooth_position()
	var before_b: Vector3 = g.tooth_position(true)
	var branch: Array = g.OUTSIDE
	var tooth_name := "IndexedToothB" if second else "IndexedToothA"
	if feature: branch = [g.KEY,[tooth_name,before,g.S,"tooth"],g.REJOIN]
	if bail: branch = [g.KEY,g.BAILOUT] + g.OUTSIDE.slice(2)
	var route: Array = g.ENTRY.duplicate() + branch + g.RETURN
	for row:Array in g.ENTRY + [g.KEY,g.BAILOUT,g.REJOIN]+g.OUTSIDE+g.RETURN:
		var n:Node3D = g.find_child(row[0],true,false)
		if n==null or not n.get_node("Grip").get_child(0).shape is ConcavePolygonShape3D:
			fail("Usable surface not backed by rendered toy "+row[0]);return
		var p:Vector3 = row[1] + Vector3.UP*(g.Art.BRACKET-.30)
		var h:Dictionary=g.surface_hit(p,p+Vector3.UP*.96,g.Art.L)
		if h.is_empty() or h.collider.get_parent().name!=row[0]+"Mount":
			fail("Unsocketed mounting stem on "+row[0]);return
	# Probe solid mounts from the physical teeth and wheels, not their boxes.
	var shell_origin:=Vector3(33,g.FLOOR,-23)
	for t:float in [0.18,1.7,3.3,5.06]:
		var edge:Vector3=g.Art.rim(shell_origin,t)+Vector3.UP*12.
		var radial:Vector3=(edge-shell_origin).slide(Vector3.UP).normalized()
		var shell:Dictionary=g.surface_hit(edge-radial*2.-Vector3.UP*.6,edge+radial*2.+Vector3.UP*.6,g.Art.L)
		if shell.is_empty() or shell.collider.get_parent().name!="CurvedToyWorkshop":
			fail("Diagonal opening through workshop walls");return
	for toy_name:String in ["WoodenBlueLocomotive","RedLocomotiveAndTrack"]:
		var toy:Node3D=g.get_node(toy_name)
		var rail:=toy.to_global(Vector3(4.8,1.28,-12.25))
		var contact:Dictionary=g.surface_hit(rail+Vector3.UP*.42,rail-Vector3.UP*.88,g.Art.L)
		if contact.is_empty() or contact.collider.get_parent()!=toy or contact.position.distance_to(rail)>.10:
			fail("Railway bed is not seated under the wheels");return
		var wheel:=toy.to_global(Vector3(5.91,4.65,0))
		var axle:Dictionary=g.surface_hit(wheel+toy.basis.x*1.5,wheel-toy.basis.x*.30,g.Art.L)
		if axle.is_empty() or axle.collider.get_parent()!=toy:
			fail("Locomotive has an unseated axle");return
	if not teeth_seated(g):fail("A parked tooth is unseated");return
	var old_tip: Vector3 = before
	var wait := 0
	var grips := 0
	var snapshots := {}
	var bad_tap := false
	var cut_seen := false
	var both := 0
	var eye_blocks := 0
	var seam_pass := 0
	var lost := 0
	var squashed := INF
	var min_y := 100.
	var max_y := -100.
	var reverses := 0.
	var end_velocity := Vector3.ZERO
	var prev:Vector3 = g.player.position
	var prev_head := Vector3.INF
	var prev_torso := Vector3.INF
	var span := 0.
	var max_reach := 0.
	var hold_on_key := 0.
	var index_stops := {}
	var obstruction_tags: Array = []
	var miss_after:int = g.ENTRY.size()+1 if feature or bail else 4
	for tick in 4600:
		await physics_frame
		var p:Vector3=g.player.position
		var v:Vector3=g.player.velocity
		var mask:int = g.Art.L | 1 | g.START_STALL_LAYER | g.WATER_LAYER
		if g.mode=="play" and not g.roll_secured and prev.distance_to(p)>.01:
			span += prev.distance_to(p)
			var head:Vector3=g.silhouette.head.global_position
			var torso:Vector3=g.silhouette.body.global_position
			for pair:Array in [[prev,p],[prev_head,head],[prev_torso,torso]]:
				if not (pair[0] as Vector3).is_finite() or (pair[0] as Vector3).distance_squared_to(pair[1])>9.:continue
				var h:Dictionary=g.surface_hit(pair[0],pair[1],mask)
				if not h.is_empty():
					seam_pass+=1
					if traces:print("cross ",h.collider.get_parent().name," ",h.position," t",g.race_seconds)
			prev_head=head;prev_torso=torso
			var eye:Vector3=g.camera.global_position
			var h:Dictionary = g.surface_hit(eye,torso,mask)
			if not h.is_empty() and h.position.distance_to(torso)>.76 and h.collider.get_parent().is_visible_in_tree():
				eye_blocks+=1
				if not obstruction_tags.has(h.collider.get_parent().name):
					obstruction_tags.append(h.collider.get_parent().name)
					if traces:print("eye obscured by ",g.get_path_to(h.collider)," at ",g.race_seconds," ",eye," ",torso)
			if tick>24:
				var arm:float = eye.distance_to(torso)
				squashed=minf(squashed,arm)
				if not g.camera.is_position_in_frustum(torso) and not g.camera.is_position_in_frustum(head) and arm<2.1:
					lost += 1
			min_y=minf(min_y,p.y);max_y=maxf(max_y,p.y);reverses=maxf(reverses,v.z)
		prev=p
		if grips==g.ENTRY.size() and visible_fixture(g,"WindingKey",g.KEY[1]) and visible_fixture(g,"MintHandwheel",g.OUTSIDE[0][1]):
			both+=1
			if both==20:frame("choice")
		if g.sprung:
			if g.index_count>0 and not index_stops.has(g.index_count):
				index_stops[g.index_count]=g.tooth_position()
				if not teeth_seated(g):fail("Tooth unseated at physical click "+str(g.index_count));return
				frame("click_"+str(g.index_count))
			if g.index_count>=2 and not cut_seen and visible_fixture(g,tooth_name,g.tooth_position(second)):
				cut_seen=true;frame("tooth")
		if g.attached and g.shot_time>.33 and grips in [1,2,3,4,5,7,8,10,11,12,14,16,17,route.size()] and not snapshots.has(grips):
			snapshots[grips]=true;frame("leg_%02d"%grips)
		if g.roll_secured:
			for j in 170:
				await physics_frame
				if g.mode=="end":break
			var correct:bool = grips==route.size() and g.mode=="end" and g.menu.page=="Victory" and not miss \
				and span>380 and max_reach<=38.81 and max_y-min_y>15. and reverses>7. and both>=35 and lost==0 and eye_blocks==0 and seam_pass==0
			var moved:float = g.tooth_position().distance_to(before)
			if feature:
				correct=correct and not g.has_bailed and g.key_catches==1 and g.sprung and g.tooth_catches==1 and g.outside_catches==0 and g.pallet_catches==1 and cut_seen and moved>23. and index_stops.size()==3 and hold_on_key>=.24
				if correct:
					for i in [1,2]:
						if index_stops[i].distance_to(index_stops[i+1])<7.:correct=false
			elif bail:
				correct=correct and not g.used_cut and g.has_bailed and g.key_catches==1 and g.bailout_catches==1 and g.outside_catches==1 and g.sprung and g.tooth_catches==0 and bad_tap
			else:
				correct=correct and not g.used_cut and not g.has_bailed and not g.sprung and g.outside_catches==1 and g.tooth_position(true).distance_to(before_b)<.02
			print("Toy Workshop ",args," Victory ",snapped(g.race_seconds,.01)," s; ",grips," catches; ",snapped(span,.1)," ridden m / ",snapped(g.route_length,.1)," designed m; min/max altitude ",snapped(min_y,.01),"/",snapped(max_y,.01),"; positive Z ",snapped(reverses,.01),"; max reach ",snapped(max_reach,.01),"; choices both visible ",snapped(both/60.,.01),"s; key/tooth/rejoin/outer ",g.key_catches,"/",g.tooth_catches,"/",g.pallet_catches,"/",g.outside_catches,"; indexed ",index_stops.size()," stops, moved ",snapped(moved,.01),"m; eye clips/head and body crossings/lost frames ",eye_blocks,"/",seam_pass,"/",lost," camera min ",snapped(squashed,.01)," shapes ",obstruction_tags," pass=",correct)
			frame("victory")
			await stop(g,correct);return
		if g.mode!="play":
			if traces and g.mode=="crash":
				for delta:Vector3 in [v.normalized()*4,Vector3.UP*3,Vector3.DOWN*3,Vector3.LEFT*3,Vector3.RIGHT*3,Vector3.BACK*3,Vector3.FORWARD*3]:
					var h:Dictionary=g.surface_hit(p-delta*.5,p+delta,mask)
					if not h.is_empty():print("impact ",h.collider.get_parent().name," ",h.position," n",h.normal)
			if miss and g.mode=="crash":
				var active:bool=g.sprung
				var was_index:int=g.index_count
				frame("wipeout")
				for t in 235:
					await physics_frame
					if g.mode=="end":break
				var retry:Button
				for b:Button in g.menu.find_children("*","Button",true,false):
					if b.text=="Try again":retry=b
				if retry and g.mode=="end" and g.menu.page=="Wipeout":
					g.menu.scroller.ensure_control_visible(retry)
					for t in 4:await process_frame
					click(retry.get_global_rect().get_center())
					for t in 5:await physics_frame
					var ok:bool=g.mode=="play" and g.waiting_for_first_shot and g.player.position.distance_to(g.spawn_point)<.02 and not g.sprung and not g.winding and g.index_count==0 and g.tooth_position().distance_to(old_tip)<.02 and active==(feature or bail) and (not active or was_index==3)
					print("Toy Workshop ",args," Wipeout → Retry at ",p," springs before/reset ",was_index,"/",g.index_count," pass=",ok)
					frame("retry")
					await stop(g,ok);return
			fail("ended %s after %d catches at %s velocity %s"%([g.mode,grips,p,v]));return
		end_velocity=v
		if feature:
			route[g.ENTRY.size()+1]=[tooth_name,g.tooth_position(second),g.S,"tooth"]
		if bail and not g.attached and grips==g.ENTRY.size()+1 and not bad_tap:
			bad_tap=find_missed_tap(g)
			if not bad_tap:fail("Bailout must include a real off-target tap");return
			continue
		if g.attached:
			var j:=grips-1
			var a:=flat(route[j][1])
			var n:=flat(route[grips][1] if grips<route.size() else g.goal)
			var b:=flat(route[j-1][1] if j>0 else g.spawn_point)
			var approach:=b.direction_to(a);var escape:=a.direction_to(n)
			var ahead:float=(flat(p)-a).dot(approach)
			var desired:=flat(p).direction_to(a+escape*maxf(4.,ahead+14.))
			if grips==route.size():desired=flat(p).direction_to(flat(g.goal))
			var steer:=clampf((desired*maxf(12.,flat(v).length())-flat(v)).dot(g.steering_right())*6.,-80,80)
			drag(Vector2(g.touch_start+steer,g.touch_height+(65 if j else 60)))
			var lead:=4.0
			if j<3:lead=5.8
			if feature and route[j][0]==tooth_name:lead=2.6
			if late and j in [4,12,15]:lead-=1.4
			var release_:bool=(flat(p)-flat(g.anchor)).dot(approach.lerp(escape,.5).normalized())>=lead
			if route[j][0]=="WindingKey":
				hold_on_key=maxf(hold_on_key,g.seated_time)
				release_=release_ and (g.index_count>=2)
			if grips==route.size():release_=want_finish(g)
			if release_ or g.shot_time>4.4:
				if traces:print("release ",route[j][0]," at ",p," velocity ",v," t",g.race_seconds," held ",g.shot_time)
				touch(Vector2.ZERO,false);wait=0
		elif grips<route.size():
			wait+=1
			if miss and grips>=miss_after:continue
			if wait<8 and late and grips in [4,8,10,12,15]:continue
			if feature and route[grips][0]==tooth_name and g.index_count<3:continue
			var at:=pick(g,route[grips][0],route[grips][1])
			if not at.is_finite():
				if traces and wait%20==0:print("looking ",route[grips][0]," from ",p," visible center ",g.camera.is_position_in_frustum(route[grips][1])," distance ",p.distance_to(route[grips][1]))
				continue
			touch(at,true)
			if g.attached:
				max_reach=maxf(max_reach,g.length_now)
				if traces:print("catch ",route[grips][0]," at ",p," → ",g.anchor," t",g.race_seconds)
				grips+=1
			else:touch(at,false)
	fail("Tick ceiling after "+str(grips)+" velocity "+str(end_velocity))
