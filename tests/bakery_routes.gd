extends SceneTree
## Starts on the sticker-book's real Continue button with an isolated radio
## clear. All grips, steering, misses and Retry go through single-finger input.
## No moving Shitter, fixture transforms or velocity overrides in these runs.
const Fixture:=preload("res://tests/course_prototype_fixture.gd")
const KEY:="bakery"
var trace:=false
var capture:=""
var compact:=false

func _initialize():
	var args:=OS.get_cmdline_user_args()
	trace="--trace" in args
	compact=("--compact" in args or "--small" in args or OS.get_environment("TS_BAKERY_COMPACT")=="1")
	capture=OS.get_environment("TS_BAKERY_FRAMES")
	if not capture.is_empty() and DisplayServer.get_name()!="headless":RenderingServer.render_loop_enabled=false
	call_deferred("run")

func touch(at:Vector2,down:bool):
	var e:=InputEventScreenTouch.new();e.index=0;e.position=at;e.pressed=down;root.push_input(e,true)
func drag(at:Vector2):
	var e:=InputEventScreenDrag.new();e.index=0;e.position=at;root.push_input(e,true)
func tap(b:Button):
	var p:=b.get_global_rect().get_center();touch(p,true);touch(p,false)
func snap_file(tag:String):
	if capture.is_empty() or DisplayServer.get_name()=="headless":return
	RenderingServer.force_draw(false);root.get_texture().get_image().save_png(capture.path_join("bakery_"+tag+".png"))
func flat(v:Vector3)->Vector3:return Vector3(v.x,0.,v.z)
func fail(msg:String):
	push_error("Bakery: "+msg);quit(1)
func close(g,ok:bool):
	g.wind.stop();g.wind.stream=null;g.queue_free()
	for i in 6:await process_frame
	quit(0 if ok else 1)

func launch():
	root.size=Vector2i(375,667) if compact else Vector2i(390,844)
	if not Fixture.unlock_for_replay(self,KEY,true):return null
	remove_meta("launch_selected_level")
	change_scene_to_file("res://GiantBathroom.tscn");await scene_changed
	for i in 6:await process_frame
	var b:=current_scene.menu.find_child("ContinueCourseButton",true,false) as Button
	if not b or b.disabled or not b.is_visible_in_tree():return null
	tap(b)
	for i in 60:
		await process_frame
		if current_scene and current_scene.level_key()==KEY:break
	if not current_scene or current_scene.level_key()!=KEY:return null
	var g=current_scene
	for i in 640:
		await physics_frame
		if g.mode=="ready":break
	if g.mode!="ready":return null
	tap(g.button)
	for n in 5:await physics_frame
	if not (g.mode=="play" and g.waiting_for_first_shot and g.player.position.is_equal_approx(g.spawn_point)):return null
	return g

func pick(g,row:Array)->Vector2:
	var mid:Vector3=row[1]
	if g.player.position.distance_to(mid)>46.0:return Vector2.INF
	if not g.camera.is_position_in_frustum(mid) and g.camera.is_position_behind(mid):return Vector2.INF
	for y:float in [0.,-.92,.87,-1.65,1.80,-2.4]:
		for x:float in [0.,-1.3,1.3,-2.55,2.55,-3.8,3.8,-4.75,4.75]:
			for z:float in [0.,-.77,.77,-1.58,1.58,2.85,-2.85]:
				var w:=mid+Vector3(x,y,z)
				if not g.camera.is_position_in_frustum(w):continue
				var at:Vector2=g.camera.unproject_position(w)
				if not root.get_visible_rect().grow(-5).has_point(at) or g.restart_button.get_global_rect().grow(2).has_point(at):continue
				var h:Dictionary=g.aim_hit(at)
				if g.reachable_hit(h) and h.collider.get_parent().name==row[0] and g.player.position.distance_to(h.position)<39.5:return at
	return Vector2.INF

func visible_target(g,row:Array)->bool:
	var center:Vector3=row[1]
	for delta:Vector3 in [Vector3.ZERO,Vector3.RIGHT*1.6,Vector3.LEFT*1.6,Vector3.DOWN*1.8,Vector3.BACK*1.75]:
		var w:=center+delta
		if not g.camera.is_position_in_frustum(w):continue
		var screen:Vector2=g.camera.unproject_position(w)
		if not root.get_visible_rect().grow(-7).has_point(screen):continue
		var eye:Vector3=g.camera.global_position
		var h:Dictionary=g.surface_hit(eye,w+eye.direction_to(w)*3.2,1)
		if not h.is_empty() and h.collider.get_parent().name==row[0]:return true
	return false

func good_drop(g)->bool:
	var p:Vector3=g.player.position;var v:Vector3=g.player.velocity
	if g.shot_time<g.flight or v.dot(p.direction_to(g.goal))<=0:return false
	if g.tension>0:
		var tangent:=v.slide(p.direction_to(g.anchor))
		v+=(tangent*.24*smoothstep(2,8,tangent.length())).limit_length(5)
	for j in 37:
		v.y-=14.5*.05;v=v.limit_length(31);p+=v*.05
		if p.y>g.goal.y-3.2 and p.distance_to(g.goal)<6.18:return true
	return false

func run():
	var a:=OS.get_cmdline_user_args()
	var alt:bool="--feature" in a or "--late" in a or "--miss" in a
	var fall:bool="--fallback" in a;var miss:bool="--miss" in a
	var early:bool="--early" in a;var late:bool="--late" in a
	var g=await launch()
	if not g:fail("Could not start through Continue → Go");return
	for name_:String in ["PlanetaryMixerCasting","CurvingProofingWorktop","ArchedFlourMillHall","BreadOvenAndRacks","TheLastLoafScale"]:
		if not g.has_node(name_):fail("Missing solid "+name_);return
	for dir:Vector3 in [Vector3.UP,Vector3.DOWN,Vector3.LEFT,Vector3.RIGHT,Vector3.FORWARD,Vector3.BACK]:
		var c:=Vector3(75,14,-95)
		if g.surface_hit(c,c+dir*1000,1).is_empty():fail("Mill wall missing in "+str(dir));return
	var rows:Array=(g.ENTRY+(g.CUT if alt else g.RACK)+g.HOME).duplicate(true)
	var index:=0;var air:=0;var max_reach:=0.;var length:=0.;var lo:Vector3=g.player.position;var hi:=lo;var prev:=lo
	var both:=0;var streak:=0;var max_both:=0;var mask:=0;var eye_blocks:=0;var finish_wait:=0
	var fastgap:=0;var catches:Array[float]=[];var rejected:=false;var marked:={}
	for frame in 4000:
		await physics_frame
		var p:Vector3=g.player.position;var v:Vector3=g.player.velocity
		length+=prev.distance_to(p);prev=p;lo=lo.min(p);hi=hi.max(p)
		var tool_row:Array=g.CUT[0].duplicate();tool_row[1]=g.hook_point()
		if alt:rows[g.ENTRY.size()]=tool_row
		if g.mode=="play" and not g.roll_secured:
			var focus:=p+Vector3.UP*.6;var sight:Dictionary=g.surface_hit(g.camera.global_position,focus,1)
			if not sight.is_empty() and sight.position.distance_to(focus)>.86:
				eye_blocks+=1
				if trace:print("eye obstruction #",index," ",sight.collider.get_parent().name," at ",sight.position," rider ",p)
			if index in [g.ENTRY.size()-1,g.ENTRY.size()] and p.z< -92.:
				if visible_target(g,g.RACK[0]) and visible_target(g,tool_row):
					both+=1;streak+=1;max_both=maxi(max_both,streak)
					if streak>=10 and not marked.has("choice"):marked.choice=true;snap_file("fork")
				else:streak=0
			var tag:=""
			if index==2 and g.attached and g.shot_time>.45:tag="01_flour"
			if index==g.ENTRY.size()+1 and g.attached and g.shot_time>.4:tag="03_hook" if alt else "02_proofing"
			if index==rows.size()-7 and g.attached and g.shot_time>.35:tag="04_oven"
			if index==rows.size()-3 and g.attached and g.shot_time>.27:tag="05_glaze"
			if tag!="" and not marked.has(tag):marked[tag]=true;snap_file(tag)
		if g.roll_secured:
			for n in 185:
				await physics_frame
				if g.mode=="end":break
			var ok:bool=g.mode=="end" and g.menu.page=="Victory" and not miss and index==rows.size() and max_reach<=39.51 and length>325.0 and hi.x-lo.x>115. and g.bakery_hook_grabs==int(alt) and g.outside_grabs==int(not alt) and g.inside_grabs==int(alt) and (not alt or g.hook_arc>2.) and (not fall or rejected)
			print("Bakery ",a," ",g.race_seconds,"s ",index," catches ",snapped(length,.1),"m, max reach ",snapped(max_reach,.02),"m, travel on hook ",snapped(g.hook_arc,.02),"m; simultaneous real targets ",both," frames / longest ",max_both,"; blocked eye ",eye_blocks," frames, quick intervals ",fastgap,"; checks ",ok)
			if not ok:push_error("Bakery route has incomplete routing proof")
			await close(g,ok);return
		if g.mode in ["crash","end"]:
			if miss and g.mode=="crash":
				var moved:bool=g.bakery_hook_grabs==1 and g.hook_arc>2.
				for k in 245:
					await physics_frame
					if g.mode=="end":break
				var b:Button
				for candidate:Button in g.menu.find_children("*","Button",true,false):
					if candidate.text=="Try again":b=candidate
				var ready:bool=g.menu.page=="Wipeout" and b!=null and moved
				if ready:
					g.menu.scroller.ensure_control_visible(b)
					for k in 3:await process_frame
					tap(b)
					for k in 5:await physics_frame
					ready=g.mode=="play" and g.waiting_for_first_shot and not g.attached and g.moving_anchor==null and is_zero_approx(g.mixer_time) and g.bakery_hook_grabs==0 and g.player.position==g.spawn_point
				print("Bakery ",a," real hook miss → Wipeout → Retry, mixer reset: ",ready)
				if not ready:push_error("Bakery retry failure")
				await close(g,ready);return
			break
		if g.attached:
			var i:=index-1;var here:=flat(rows[i][1])
			var target:=flat(rows[index][1] if index<rows.size() else g.goal)
			var previous:=flat(rows[i-1][1] if i else g.spawn_point)
			var inc:=previous.direction_to(here);var out:=here.direction_to(target)
			var along:float=(flat(p)-here).dot(inc)
			var desired:=flat(p).direction_to(here+out*maxf(4.,along+15.))
			var steer:=clampf((desired*maxf(12.,flat(v).length())-flat(v)).dot(g.steering_right())*6.,-78,78)
			drag(Vector2(g.touch_start+steer,g.touch_height+(59 if i==0 else 64)))
			var offset:=5.2-(1.8 if early and i in [2,4,8,11] else 0.)
			if i in range(rows.size()-6,rows.size()-2):offset=3.65
			var drop:bool=(flat(p)-flat(g.anchor)).dot(inc.lerp(out,.5).normalized())>=offset
			if index==rows.size():drop=good_drop(g)
			if drop or g.shot_time>4.0:
				if trace:print(frame," release ",rows[i][0]," at ",p," v ",v)
				touch(Vector2.ZERO,false);air=0
		elif index<rows.size():
			air+=1
			if miss and index==g.ENTRY.size()+1:continue
			if late and index in [2,g.ENTRY.size(),rows.size()-3] and air<9:continue
			if fall and index==g.ENTRY.size() and not rejected:
				# One real missed touch: aim at a distant ceiling patch, then
				# immediately take the fixed route instead of resetting.
				var screen:Vector2=g.camera.unproject_position(Vector3(80,73,-190))
				if g.reachable_hit(g.aim_hit(screen)):screen=Vector2(root.get_visible_rect().get_center().x,10)
				if not g.reachable_hit(g.aim_hit(screen)):
					touch(screen,true);rejected=not g.attached;touch(screen,false)
				else:fail("Fallback fixture unexpectedly reachable");return
			var xy:=pick(g,rows[index])
			if not xy.is_finite():
				if trace and air%19==0:print(frame," seeking ",rows[index][0]," p ",p," d ",p.distance_to(rows[index][1])," v ",v," in frustum ",g.camera.is_position_in_frustum(rows[index][1]))
				continue
			touch(xy,true)
			if g.attached:
				if trace:print(frame," catch ",rows[index][0]," at ",p," anchor ",g.anchor)
				max_reach=maxf(max_reach,g.length_now)
				if not catches.is_empty() and g.race_seconds-catches[-1]<.74:fastgap+=1
				catches.append(g.race_seconds);index+=1
			else:touch(Vector2.ZERO,false)
	fail("Stopped %s after %d catches at %s v=%s args=%s"%[g.mode,index,g.player.position,g.player.velocity,a])
