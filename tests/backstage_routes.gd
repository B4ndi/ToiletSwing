extends "res://tests/expansion_forge_green_replay.gd"
## Finger events through the real native portrait camera. Checks a normal
## crossover with cloth physically down, a cue followed by an actual pass
## under the moving scenery, timing tolerance, and Wipeout → Retry.
func course_key()->String:return "backstage"
func scene_path()->String:return "res://expansion/Backstage.tscn"
func pick(g,row:Array)->Vector2:
	var c:Vector3=row[1]
	if g.player.position.distance_to(c)>46.:return Vector2.INF
	var viewport:=root.get_visible_rect().grow(-4)
	for y:float in [0.,-.95,.95,-1.8,1.8,2.55,-2.55]:
		for x:float in [0.,-2.,2.,-3.6,3.6,-4.8,4.8,-5.5,5.5]:
			for z:float in [0.,.78,-.78,1.45]:
				var w:=c+Vector3(x,y,z)
				if not g.camera.is_position_in_frustum(w):continue
				var pt:Vector2=g.camera.unproject_position(w)
				if not viewport.has_point(pt) or g.restart_button.get_global_rect().grow(2).has_point(pt):continue
				var hit:Dictionary=g.aim_hit(pt)
				if g.reachable_hit(hit) and hit.collider.get_parent().name==row[0] and g.player.position.distance_to(hit.position)<=39.6:return pt
	return Vector2.INF

func want_finish(g)->bool:
	var p:Vector3=g.player.position;var v:Vector3=g.player.velocity
	if g.shot_time<g.flight or v.dot(p.direction_to(g.goal))<=0:return false
	if g.tension>0:
		var tangent:=v.slide(p.direction_to(g.anchor))
		v+=(tangent*.24*smoothstep(2,8,tangent.length())).limit_length(5)
	for j in 37:
		v.y-=14.5*.05;v=v.limit_length(31);p+=v*.05
		if p.y>g.goal.y-3.2 and p.distance_to(g.goal)<6.15:return true
	return false

func aperture(g)->Dictionary:
	var a:=Vector3(g.CLOTH.x,11.,g.CLOTH.z)
	return g.surface_hit(a+Vector3.BACK*3.,a+Vector3.FORWARD*3.,1)

func pic(tag:String):
	var folder:=OS.get_environment("BACKSTAGE_FRAMES")
	if folder.is_empty() or DisplayServer.get_name()=="headless":return
	RenderingServer.force_draw(false)
	root.get_texture().get_image().save_png(folder.path_join(tag+".png"))

func done(g,code:int):
	if g.wind:
		g.wind.stop();g.wind.stream=null
	g.queue_free()
	if DisplayServer.get_name()!="headless":
		for j in 10:
			OS.delay_msec(12);await process_frame
	for j in 4:await process_frame
	quit(code)

func run():
	if not OS.get_environment("BACKSTAGE_FRAMES").is_empty() and DisplayServer.get_name()!="headless":RenderingServer.render_loop_enabled=false
	var g=await launch()
	if not g:push_error("Backstage launch failed");quit(1);return
	var args:=OS.get_cmdline_user_args()
	var strike:bool="--strike" in args
	var alt:bool="--feature" in args or "--late" in args or "--abort" in args or strike
	var early:bool="--early" in args
	var late:bool="--late" in args
	var abort:bool="--abort" in args
	var miss:bool="--miss" in args or strike
	var trace:bool="--trace" in args
	var closed:=aperture(g)
	if closed.is_empty() or closed.collider.get_parent()!=g.mooncloth:
		push_error("The closed mooncloth must be physically solid");await done(g,1);return
	for row:Array in g.ENTRY+g.FLY+g.WINGS+g.RECOVERY+g.CALL:
		var n=g.get_node_or_null(NodePath(String(row[0])))
		if n==null or not n.get_node("TouchSurface").get_child(0).shape is ConcavePolygonShape3D:
			push_error("Missing physical theatre equipment: "+String(row[0]));await done(g,1);return
	# Outside shell surrounds in ±X, +Y, down and longitudinally, not
	# just opaque planes facing the player.
	for d:Vector3 in [Vector3.LEFT,Vector3.RIGHT,Vector3.UP,Vector3.DOWN,Vector3.BACK,Vector3.FORWARD]:
		var x:=Vector3(10,12,-260)
		if g.surface_hit(x,x+d*500,1).is_empty():
			push_error("Unsealed stage house: "+str(d));await done(g,1);return
	var path:Array=g.ENTRY+(g.FLY if alt else g.WINGS)+g.CALL
	if abort: path=g.ENTRY+[g.FLY[0]]+g.RECOVERY+[g.WINGS[2],g.WINGS[3]]+g.CALL
	var grabs:=0;var air:=0;var turns:=0;var sign_x:=0;var minx:=0.;var maxx:=0.;var total:=0.;var reach:=0.;var prev:Vector3=g.player.position
	var eye_block:=0;var capture:Dictionary={};var grabber:=0.;var cue_at:=INF;var cue_preview:=0.;var going:=false
	var common_preview:=0;var open_probe:=false;var fallback_probe:=false
	for tick in 3300:
		await physics_frame
		var p:Vector3=g.player.position;var v:Vector3=g.player.velocity
		total+=prev.distance_to(p);prev=p;minx=minf(minx,p.x);maxx=maxf(maxx,p.x)
		if absf(v.x)>8:
			var sg:=signi(roundi(v.x))
			if sign_x!=0 and sg!=sign_x:turns+=1
			sign_x=sg
		if not g.roll_secured and g.mode=="play" and p.z<-115 and p.z> -207:
			# True ray into Shitter's upper torso from the actual eye.
			var focus:Vector3=g.player.position+Vector3.UP*.62
			var h:Dictionary=g.surface_hit(g.camera.global_position,focus,1)
			if not h.is_empty() and h.position.distance_to(focus)>.9:eye_block+=1
			var intended:Vector3=g.FLY[0][1]
			if not going and g.camera.is_position_in_frustum(intended):cue_preview+=1./60.
			if grabs==g.ENTRY.size() and g.camera.is_position_in_frustum(g.FLY[0][1]) and g.camera.is_position_in_frustum(g.WINGS[0][1]):common_preview+=1
		if g.holding_arbor and g.attached:grabber+=1./60.;going=true
		if g.fly_cued and cue_at==INF:cue_at=tick/60.
		if g.fly_fraction>.85:open_probe=aperture(g).is_empty()
		if g.mode=="play" and not g.roll_secured:
			var cap:=""
			if grabs==3 and g.attached and g.shot_time>.40:cap="01_proplights"
			if grabs==5 and g.attached and g.shot_time>.36:cap="02_choice"
			if g.holding_arbor and g.attached and not g.fly_cued:cap="03_standby"
			if g.fly_fraction>.44 and g.fly_fraction<.60:cap="04_scene_change"
			if g.fly_used and grabs==7 and g.attached:cap="05_moon"
			if g.outside_used and grabs==8 and g.attached:cap="06_left_wing"
			if grabs==path.size()-2 and g.shot_time>.35:cap="07_auditorium"
			if cap!="" and not capture.has(cap):capture[cap]=true;pic(cap)
		if g.roll_secured:
			for i in 190:
				await physics_frame
				if g.mode=="end":break
			var good:bool=g.mode=="end" and g.menu.page=="Victory" and grabs==path.size() and not miss and reach<=39.61 and turns>=2 and maxx-minx>=60 and total>=365 and common_preview>=8 and eye_block==0
			if abort:good=good and not g.fly_used and g.outside_used and fallback_probe
			else:good=good and g.fly_used==alt and g.fly_cued==alt and g.outside_used!=alt
			if alt and not abort:good=good and open_probe and grabber>.32 and cue_preview>.40
			else:good=good and not aperture(g).is_empty()
			print("Backstage ",args," Victory ",g.race_seconds,"s ",grabs," catches; ",snapped(total,.1),"m ridden/",snapped(g.route_length,.1),"m stage, ",snapped(maxx-minx,.1),"m side travel, ",turns," turns, max rope ",snapped(reach,.01),"m. Cued, through, outside ",g.fly_cued,"/",g.fly_used,"/",g.outside_used,". Cue hold ",snapped(grabber,.01),"s, approaching arbor in frame ",snapped(cue_preview,.01),"s; both options simultaneously in portrait ",snapped(common_preview/60.,.01),"s, obscured torso frames ",eye_block,", checks ",good)
			if not good:push_error("Backstage route integrity")
			await done(g,0 if good else 1);return
		if g.mode in ["end","crash"]:
			if miss and g.mode=="crash":
				var held_cue:bool=g.fly_cued
				var struck:bool=not strike or (grabs==6 and absf(p.z-g.CLOTH.z)<2.0 and absf(p.x-g.CLOTH.x)<15.6 and not g.fly_cued)
				for i in 230:
					await physics_frame
					if g.mode=="end":break
				var retry:Button
				for btn in g.menu.find_children("*","Button",true,false):
					if btn.text=="Try again":retry=btn
				var good:bool=g.menu.page=="Wipeout" and retry!=null and struck and (held_cue if alt and not strike else not held_cue)
				if good:
					g.menu.scroller.ensure_control_visible(retry)
					for i in 4:await process_frame
					tap(retry)
					for i in 4:await physics_frame
					good=good and g.mode=="play" and g.waiting_for_first_shot and not g.attached and g.player.position.is_equal_approx(g.spawn_point) and is_zero_approx(g.fly_fraction) and not g.fly_used and not g.fly_cued and not aperture(g).is_empty()
				print("Backstage ",args," Wipeout → Retry, cloth reclosed: ",good,", opened before wipeout ",held_cue,", struck closed cloth ",strike and struck)
				if not good:push_error("Backstage retry")
				await done(g,0 if good else 1);return
			break
		if g.attached:
			var j:=grabs-1
			var at:=hflat(path[j][1]);var dest:=hflat(path[grabs][1] if grabs<path.size() else g.goal);var before:=hflat(path[j-1][1] if j else g.spawn_point)
			var inc:=before.direction_to(at);var out:=at.direction_to(dest)
			var ahead:float=(hflat(p)-at).dot(inc)
			var desired:=hflat(p).direction_to(at+out*maxf(4.,ahead+15.))
			var steer:=clampf((desired*maxf(12.,hflat(v).length())-hflat(v)).dot(g.steering_right())*6.,-78,78)
			drag(Vector2(g.touch_start+steer,g.touch_height+(62 if j else 57)))
			var off:=5.1-(1.8 if early and j in [2,4,8,11] else 0.)
			if alt and j==5:off=7.3 if late else 5.85
			var released:bool=(hflat(p)-hflat(g.anchor)).dot(inc.lerp(out,.5).normalized())>=off
			if (abort or strike) and j==5:released=g.shot_time>=g.flight+.03;fallback_probe=not g.fly_cued
			if grabs==path.size():
				released=want_finish(g)
				if trace and tick%12==0:print("end arc ",tick,": ",p," v ",v)
			if released or g.shot_time>4.1:
				if trace:print("release ",tick," ",path[j][0]," ",p," v=",v," cue ",g.fly_cued," / ",g.fly_fraction)
				touch(Vector2.ZERO,false);air=0
		elif grabs<path.size():
			air+=1
			if miss and grabs>=(6 if strike else (8 if alt else 5)):continue
			if late and grabs in [3,7,11] and air<8:continue
			var pt:=pick(g,path[grabs])
			if not pt.is_finite():
				if trace and air%15==0:print("seek ",tick," ",path[grabs][0]," p=",p," v=",v," in frame ",g.camera.is_position_in_frustum(path[grabs][1])," d=",p.distance_to(path[grabs][1])," cue ",g.fly_cued," / ",g.fly_fraction)
				continue
			touch(pt,true)
			if g.attached:
				if trace:print("catch ",tick," ",path[grabs][0]," at ",p," anchor ",g.anchor)
				grabs+=1;reach=maxf(reach,g.length_now)
			else:touch(Vector2.ZERO,false)
	push_error("Backstage stopped %s after %s at %s %s; args %s"%[g.mode,grabs,g.player.position,g.player.velocity,args]);await done(g,1)
