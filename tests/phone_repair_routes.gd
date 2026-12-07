extends "res://tests/expansion_forge_green_replay.gd"
## Uses touch events through the sticker book and real aim rays. No teleport,
## artificial velocity, contact injection or advancing the cue by hand.
const KEY:="phone_repair"
var frame_dir:=OS.get_environment("PHONE_FRAMES")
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
# An independent fast/glancing body sweep using the shipped player RID, but
# not moving the rider. The actual route / crash loop below uses real input only.
func glass_probe(g,point:Vector3,dir:Vector3)->String:
	var params:=PhysicsTestMotionParameters3D.new()
	params.from=Transform3D(Basis.IDENTITY,point);params.motion=dir;params.margin=.01
	var result:=PhysicsTestMotionResult3D.new()
	if PhysicsServer3D.body_test_motion(g.player.get_rid(),params,result):
		return str(result.get_collider().get_parent().name)
	return ""
func path_at(g,dy:float,dz:float)->String:
	var pt:Vector3=g.HINGE+Vector3(0,dy,dz);var h:Dictionary=g.surface_hit(pt+Vector3.RIGHT*2.8,pt-Vector3.RIGHT*2.8,1)
	return "" if h.is_empty() else str(h.collider.get_parent().name)

# Sample the glazing through its swing against actual OTHER static geometry.
# Ignore only the intentionally interlocking hinge and perimeter at the seat.
func check_lid_clearance(g):
	var dot:=SphereShape3D.new();dot.radius=.34
	var q:=PhysicsShapeQueryParameters3D.new();q.shape=dot;q.collision_mask=1
	q.exclude=[g.player.get_rid(),g.glass.get_node("DisplayContact").get_rid()]
	var first:=""
	for angle in range(0,88,3):
		var m:=Basis(Vector3.BACK,-deg_to_rad(float(angle)))
		for y in range(3,29,2):
			for z in range(-9,10,2):
				var p:Vector3=g.HINGE+m*Vector3(0,-float(y),float(z))
				q.transform=Transform3D(Basis.IDENTITY,p)
				var hits:Array=g.get_world_3d().direct_space_state.intersect_shape(q,1)
				if not hits.is_empty() and first=="":first="%s at %s°, point %s"%[hits[0].collider.get_parent().name,angle,p]
	expect(first=="","Display swept through another fixture: "+first)

func run():
	var a:=OS.get_cmdline_user_args()
	var alt:bool="--feature" in a;var miss:bool="--miss" in a;var early:bool="--early" in a;var late:bool="--late" in a;var strike:bool="--strike" in a;var bail:bool="--bailout" in a;var debug:bool="--trace" in a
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

	check_lid_clearance(g)
	expect(path_at(g,-13.,0.)=="HingedGlassDisplay","Intact screen must stop aim")
	var forward:=Vector3(-11.,.9,1.5)
	expect(glass_probe(g,g.HINGE+Vector3(5.,-15.,-2.),forward)=="HingedGlassDisplay","A fast diagonal body path crossed intact glass")
	expect(glass_probe(g,g.HINGE+Vector3(-5.,-15.,3.),-forward)=="HingedGlassDisplay","Underside of intact screen")
	expect(path_at(g,-13.,g.HALF+1.)=="EmptyHandsetAndVise","Fixed chassis side missing")
	for d:Vector3 in [Vector3.LEFT,Vector3.RIGHT,Vector3.FORWARD,Vector3.BACK,Vector3.UP,Vector3.DOWN]:
		var q:=Vector3(-135,20,-85)
		expect(not g.surface_hit(q,q+d*520.,1).is_empty(),"Escaped bench enclosure "+str(d))
	var list:Array=g.BENCH+(g.INSIDE if alt or strike else g.OUTSIDE)+g.RETURN
	if bail:list=g.BENCH+[g.INSIDE[0]]+g.OUTSIDE+g.RETURN
	var grips:=0;var air:=0;var maxr:=0.;var dist:=0.;var minx:=0.;var leftv:=0.;var returnv:=0.;var prev:Vector3=g.player.position
	var off_view:=0;var mesh_hits:=0;var prev_parts:Array[Vector3]=[];var obstructed:=0;var crossings:=0;var loaded_ticks:=0;var visible_ticks:=0;var open_body:=false;var photos:={}
	for tick in 3500:
		await physics_frame
		var p:Vector3=g.player.position;var v:Vector3=g.player.velocity
		dist+=prev.distance_to(p);minx=minf(minx,p.x);leftv=minf(leftv,v.x);returnv=maxf(returnv,v.x)
		if not g.roll_secured and g.mode=="play":
			var parts:Array[Vector3]=[g.silhouette.body.global_position,g.silhouette.head.global_position]
			for i in parts.size():
				var pos:Vector3=parts[i]
				if g.camera.is_position_behind(pos) or not root.get_visible_rect().has_point(g.camera.unproject_position(pos)):
					off_view+=1
					if debug:print("offscreen ",tick," part ",i," at ",pos," cam ",g.camera.position)
				if prev_parts.size()==2 and pos.distance_to(prev_parts[i])>.12:
					var touched:Dictionary=g.surface_hit(prev_parts[i],pos,1)
					if not touched.is_empty():
						mesh_hits+=1
						if debug:print("visual crossing ",tick," part ",i," ",touched.collider.get_parent().name)
			prev_parts=parts
			var subject:=p+Vector3.UP*.6;var visible:Dictionary=g.surface_hit(g.camera.position,subject,1)
			if not visible.is_empty() and visible.position.distance_to(subject)>.9:
				obstructed+=1;if debug:print("eye ",tick," ",visible.collider.get_parent().name," from ",g.camera.position," p=",p)
			if prev.distance_to(p)>.16:
				var h:Dictionary=g.surface_hit(prev,p,1)
				if not h.is_empty():crossings+=1
			if p.x< -62. and p.x> -101. and g.camera.is_position_in_frustum(g.INSIDE[0][1]):visible_ticks+=1
			if g.tab_loaded:loaded_ticks+=1
			if g.hinge_fraction>.98 and not open_body:
				var under:Vector3=g.HINGE+Vector3(-9,-3.,2.)
				open_body=path_at(g,-13.,0.)=="" and path_at(g,-13.,g.HALF+1.)=="EmptyHandsetAndVise" and glass_probe(g,under,Vector3(0,6.,0))=="HingedGlassDisplay"
			var take:=""
			if grips==3 and g.attached and g.shot_time>.4:take="01_repair_bench"
			if grips==5 and g.attached and g.shot_time>.32:take="02_split"
			if g.tab_loaded and g.attached:take="03_loaded"
			if g.hinge_fraction>.42 and g.hinge_fraction<.58:take="04_screen_lifting"
			if g.hinge_fraction>.98 and grips<8 and not photos.has("05_open_screen"):take="05_open_screen"
			if grips==8 and g.shot_time>.41:take="06_around_phone"
			if grips==list.size()-2 and g.shot_time>.32:take="07_return"
			if take!="" and not photos.has(take):photos[take]=true;img(take)
		prev=p
		if g.roll_secured:
			for j in 185:
				await physics_frame
				if g.mode=="end":break
			expect(not miss and not strike and g.mode=="end" and g.menu.page=="Victory" and grips==list.size(),"Victory and catch count")
			expect(maxr<=39.51 and minx< -193. and leftv < -14. and returnv>10. and dist>290.,"Long left bank and harder return")
			expect(g.hinge_released==alt and g.used_ribbon==alt and g.used_outside!=alt,"Wrong phone branch")
			expect(path_at(g,-13.,g.HALF+1.)=="EmptyHandsetAndVise","Chassis disappeared when lifted")
			expect(not alt or (open_body and loaded_ticks>=2 and visible_ticks>15),"Latch/lid behavior or cue visibility")
			expect(obstructed==0 and crossings==0 and off_view==0 and mesh_hits==0,"Obscured/center crossing/animated part offview or through collider: %d/%d/%d/%d"%[obstructed,crossings,off_view,mesh_hits])
			print("Giant Phone Repair ",a," ",root.size," Victory ",snapped(g.race_seconds,.01),"s; ",grips," catches, ",snapped(dist,.1),"m ridden, ",snapped(maxr,.01),"m max reach; return +X ",snapped(returnv,.1),"m/s; tab ",snapped(visible_ticks/60.,.01),"s in view, lid ",g.hinge_released," / threaded ",g.used_ribbon," / exterior ",g.used_outside,"; chase obstructions ",obstructed,", geometry crossings ",crossings,", checks ",failures==0)
			await close_game(g);return
		if g.mode in ["crash","end"]:
			if debug:print("stopped ",p," v ",v," open ",g.hinge_released," / ",g.hinge_fraction)
			if (miss or strike) and g.mode=="crash":
				if strike:expect(not g.hinge_released and absf(p.x-g.HINGE.x)<1.8 and absf(p.z-g.HINGE.z)<g.HALF,"Expected actual hit on intact glass")
				if alt and not strike:expect(g.used_ribbon and g.hinge_released,"Not a post-ribbon wipe")
				for j in 220:
					await physics_frame
					if g.mode=="end":break
				var retry:Button
				for btn in g.menu.find_children("*","Button",true,false):
					if btn.text=="Try again":retry=btn
				expect(g.menu.page=="Wipeout" and retry!=null,"Missing retry")
				if retry:
					g.menu.scroller.ensure_control_visible(retry)
					for j in 5:await process_frame
					tap(retry)
					for j in 5:await physics_frame
					expect(g.mode=="play" and g.waiting_for_first_shot and not g.attached and g.player.position.distance_to(g.spawn_point)<.05 and not g.hinge_released and not g.tab_loaded and not g.used_ribbon and path_at(g,-13.,0.)=="HingedGlassDisplay","Retry did not reset glass")
				print("Giant Phone Repair ",a," ",root.size," real Wipeout → Retry, closed solid display ",failures==0)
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
			if strike and j==5:rel=g.shot_time>g.flight+.09
			if bail and j==5:rel=g.shot_time>=.065
			if grips==list.size():rel=finish_line(g)
			if rel or g.shot_time>4.1:
				if debug:print(tick," release ",list[j][0]," p=",p," v=",v)
				touch(Vector2.ZERO,false);air=0
		elif grips<list.size():
			air+=1
			if (miss and grips>=8) or (strike and grips>=6):continue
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
	expect(false,"Giant Phone Repair stalled after %d/%d catches in %s at %s; args %s"%[grips,list.size(),g.mode,g.player.position,a]);await close_game(g)
