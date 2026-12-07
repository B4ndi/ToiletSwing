extends "res://tests/expansion_forge_green_replay.gd"
## Uses touch events through the sticker book and real aim rays. No teleport,
## artificial velocity, contact injection or advancing the cue by hand.
const KEY:="movie_backlot"
var frame_dir:=OS.get_environment("BACKLOT_FRAMES")
var failures:=0
func _initialize():
	if not frame_dir.is_empty() and DisplayServer.get_name()!="headless":RenderingServer.render_loop_enabled=false
	call_deferred("run")

func expect(ok:bool,why:String):
	if not ok:failures+=1;push_error(why)
func img(label:String):
	if frame_dir=="" or DisplayServer.get_name()=="headless":return
	RenderingServer.force_draw(false)
	root.get_texture().get_image().save_png(frame_dir.path_join(label+".png"))
func close_game(g):
	if g!=null:
		g.wind.stop();g.wind.stream=null;g.queue_free()
	if DisplayServer.get_name()!="headless":
		for i in 11:OS.delay_msec(10);await process_frame
	for i in 4:await process_frame
	quit(0 if failures==0 else 1)
func aim(g,r:Array)->Vector2:
	var c:Vector3=r[1]
	if g.player.position.distance_to(c)>47.:return Vector2.INF
	for y:float in [0.,-1.,1.,-2.,2.,-2.8,2.8]:
		for x:float in [0.,-1.8,1.8,-3.6,3.6,-5.0,5.0]:
			for z:float in [0.,.82,-.82,1.55]:
				var w:=c+Vector3(x,y,z)
				if not g.camera.is_position_in_frustum(w):continue
				var pt:Vector2=g.camera.unproject_position(w)
				if not root.get_visible_rect().grow(-4).has_point(pt) or g.restart_button.get_global_rect().grow(2).has_point(pt):continue
				var hit:Dictionary=g.aim_hit(pt)
				if g.reachable_hit(hit) and str(hit.collider.get_parent().name)==r[0] and g.player.position.distance_to(hit.position)<=39.5:return pt
	return Vector2.INF
func finish_line(g)->bool:
	var p:Vector3=g.player.position;var v:Vector3=g.player.velocity
	if g.shot_time<g.flight or v.dot(p.direction_to(g.goal))<=0:return false
	if g.tension>0:
		var tan:=v.slide(p.direction_to(g.anchor));v+=(tan*.24*smoothstep(2,8,tan.length())).limit_length(5)
	for j in 37:
		v.y-=14.5*.05;v=v.limit_length(31);p+=v*.05
		if p.y>g.goal.y-3.2 and p.distance_to(g.goal)<5.98:return true
	return false
func ray_at(g,x:float)->String:
	var p:Vector3=g.WALL+Vector3.RIGHT*x
	var h:Dictionary=g.surface_hit(p+Vector3.BACK*2,p+Vector3.FORWARD*2,1)
	return "" if h.is_empty() else str(h.collider.get_parent().name)

func run():
	var a:=OS.get_cmdline_user_args()
	var alt:bool="--feature" in a;var miss:bool="--miss" in a;var early:bool="--early" in a;var late:bool="--late" in a;var recover:bool="--fallback" in a;var debug:bool="--trace" in a
	root.size=Vector2i(375,667) if "--compact" in a else Vector2i(390,844)
	if not preload("res://tests/course_prototype_fixture.gd").unlock_for_replay(self,KEY):quit(1);return
	remove_meta("launch_selected_level")
	change_scene_to_file("res://GiantBathroom.tscn");await scene_changed
	for t in 5:await process_frame
	var menu=current_scene.menu
	var b:=menu.find_child(KEY+"CourseButton",true,false) as Button
	if not b or b.disabled:expect(false,"Course button");await close_game(current_scene);return
	menu.scroller.ensure_control_visible(b)
	for t in 5:await process_frame
	tap(b)
	for t in 60:
		await process_frame
		if current_scene and current_scene.level_key()==KEY:break
	var g=current_scene
	if g==null or g.level_key()!=KEY:expect(false,"Menu launch");await close_game(g);return
	for t in 650:
		await physics_frame
		if g.mode=="ready":break
	if g.mode!="ready":expect(false,"Missing intro/start");await close_game(g);return
	tap(g.button)
	for t in 6:await physics_frame
	expect(g.mode=="play" and g.waiting_for_first_shot and g.player.position.distance_to(g.spawn_point)<.05,"Stationary start")
	expect(ray_at(g,-3.)=="LeftBreakaway" and ray_at(g,3.)=="RightBreakaway" and ray_at(g,g.HALF+1.4)=="PermanentStuntFacade","Unmarked panels and scored shutters must be solid")
	for d:Vector3 in [Vector3.UP,Vector3.DOWN,Vector3.LEFT,Vector3.RIGHT,Vector3.FORWARD,Vector3.BACK]:
		var origin:=Vector3(108,30,-162)
		expect(not g.surface_hit(origin,origin+d*340.,1).is_empty(),"Void in backlot "+str(d))
	var list:Array=g.BOARD+(g.STUNT if alt else g.SERVICE)+g.WRAP
	if recover:list=g.BOARD+[g.RESCUE[0],g.SERVICE[1],g.SERVICE[2],g.SERVICE[3]]+g.WRAP
	var abort:bool="--abort" in a
	if abort:list=g.BOARD+[g.STUNT[0],g.RESCUE[0],g.SERVICE[1],g.SERVICE[2],g.SERVICE[3]]+g.WRAP
	var grips:=0;var air:=0;var ticks:=0;var maxr:=0.;var dist:=0.;var minx:=0.;var maxx:=0.;var last:Vector3=g.player.position;var forward_rev:=0.;var mark_frames:=0;var blocked:=0;var center_open:=false;var shutters_moved:=false;var shots:={}
	for tick in 3500:
		await physics_frame
		var p:Vector3=g.player.position;var v:Vector3=g.player.velocity
		dist+=last.distance_to(p);last=p;minx=minf(minx,p.x);maxx=maxf(maxx,p.x);forward_rev=maxf(forward_rev,v.z)
		if not g.roll_secured and g.mode=="play":
			var subject:=p+Vector3.UP*.60;var view:Dictionary=g.surface_hit(g.camera.position,subject,1)
			if not view.is_empty() and view.position.distance_to(subject)>1.:
				blocked+=1
				if debug:print("eye ",tick," ",view.collider.get_parent().name," at ",view.position," p=",p)
			if p.z>g.WALL.z and p.distance_to(g.WALL)<50. and g.camera.is_position_in_frustum(g.WALL+Vector3.UP*3.):mark_frames+=1
			if g.split_t>=.175 and not center_open:
				center_open=ray_at(g,0.)=="" and ray_at(g,g.HALF+1.4)=="PermanentStuntFacade"
			shutters_moved=shutters_moved or (g.leaves[0].rotation.y>1.3 and g.leaves[1].rotation.y< -1.3)
			var take:=""
			if grips==2 and g.attached and g.shot_time>.32:take="01_main_street"
			if grips==5 and g.attached and g.shot_time>.50:take="02_fork"
			if alt and grips==6 and g.attached and g.shot_time>.40:take="03_stunt_mark"
			if g.split_t>.075 and g.split_t<.11:take="04_breakaway"
			if grips==list.size()-2 and g.shot_time>.40:take="05_moon_stage"
			if take!="" and not shots.has(take):shots[take]=true;img(take)
		if g.roll_secured:
			for j in 185:
				await physics_frame
				if g.mode=="end":break
			expect(not miss and g.mode=="end" and g.menu.page=="Victory" and grips==list.size(),"Victory and catch count")
			expect(maxr<=39.51 and maxx-minx>140. and forward_rev>10. and dist>330.,"Route and reversal")
			expect(g.used_stunt==alt and g.took_alley!=alt and g.split==alt,"Split choice not followed")
			expect(not alt or (center_open and shutters_moved and mark_frames>=15),"Practical never opened")
			expect(ray_at(g,g.HALF+1.4)=="PermanentStuntFacade","Unmarked facade lost")
			expect(blocked==0,"Shitter obscured in chase camera: "+str(blocked))
			print("Movie Backlot ",a," ",root.size," Victory ",snapped(g.race_seconds,.01),"s, ",grips," catches, ",snapped(dist,.1),"m ridden; width ",snapped(maxx-minx,.1),"m; max rope ",snapped(maxr,.01),"; return +Z ",snapped(forward_rev,.1),"m/s; stunt ",g.split," • through ",g.used_stunt," • alley ",g.took_alley," • visible mark ",snapped(mark_frames/60.,.01),"s • obscured frames ",blocked," • checks ",failures==0)
			await close_game(g);return
		if g.mode in ["end","crash"]:
			if debug:print("stopped ",p," vel=",v," split=",g.split," wall ",g.WALL)
			if miss and g.mode=="crash":
				expect(not alt or g.used_stunt,"Miss happened before stunt")
				for j in 220:
					await physics_frame
					if g.mode=="end":break
				var retry:Button
				for btn in g.menu.find_children("*","Button",true,false):
					if btn.text=="Try again":retry=btn
				expect(g.menu.page=="Wipeout" and retry!=null,"No Retry")
				if retry:
					g.menu.scroller.ensure_control_visible(retry)
					for j in 5:await process_frame
					tap(retry)
					for j in 5:await physics_frame
					expect(g.mode=="play" and g.waiting_for_first_shot and not g.attached and g.player.position.distance_to(g.spawn_point)<.05 and not g.split and not g.used_stunt and ray_at(g,-3.)=="LeftBreakaway" and ray_at(g,3.)=="RightBreakaway","Retry failed to rebuild panels/start")
				print("Movie Backlot ",a," ",root.size," Wipeout → Retry, restored practical: ",failures==0)
				await close_game(g);return
			break
		if g.attached:
			var j:=grips-1;var at:=hflat(list[j][1]);var past:=hflat(list[j-1][1] if j else g.spawn_point)
			var dest:=hflat(list[grips][1] if grips<list.size() else g.goal)
			var inc:=past.direction_to(at);var out:=at.direction_to(dest);var ahead:float=(hflat(p)-at).dot(inc)
			var desired:=hflat(p).direction_to(at+out*maxf(4.,ahead+15.))
			var steering:=clampf((desired*maxf(12.,hflat(v).length())-hflat(v)).dot(g.steering_right())*6.,-75,75)
			drag(Vector2(g.touch_start+steering,g.touch_height+(58. if j==0 else 65.)))
			var off:=5.3-(1.5 if early and j == 4 else 0.)
			var rel:bool=(hflat(p)-hflat(g.anchor)).dot(inc.lerp(out,.5).normalized())>=off
			if abort and j==5:rel=g.shot_time>g.flight+.03
			if grips==list.size():rel=finish_line(g)
			if rel or g.shot_time>4.1:
				if debug:print(tick," release ",list[j][0]," p=",p," v=",v)
				touch(Vector2.ZERO,false);air=0
		elif grips<list.size():
			air+=1
			if miss and grips>=8:continue
			if late and grips in [3,7,10] and air<9:continue
			var pt:=aim(g,list[grips])
			if not pt.is_finite():
				if debug and air%20==0:print(tick," seeking ",list[grips][0]," p=",p," v=",v," in frame=",g.camera.is_position_in_frustum(list[grips][1]))
				continue
			touch(pt,true)
			if g.attached:
				if debug:print(tick," catch ",list[grips][0]," p=",p," anchor=",g.anchor)
				grips+=1;maxr=maxf(maxr,g.length_now)
			else:touch(Vector2.ZERO,false)
	expect(false,"Movie Backlot stalled after %d/%d catches in %s at %s; args %s"%[grips,list.size(),g.mode,g.player.position,a]);await close_game(g)
