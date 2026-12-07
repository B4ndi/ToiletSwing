extends "res://tests/expansion_forge_green_replay.gd"
## A real portrait touch replay: launches from Levels, never writes player state.
const KEY:="giant_dog_groomer"
var frames:=OS.get_environment("TS_GROOMER_FRAMES")
var saves:={}
func _initialize():
	if not frames.is_empty() and DisplayServer.get_name()!="headless":RenderingServer.render_loop_enabled=false
	call_deferred("run")
func snap(tag:String):
	if frames.is_empty() or saves.has(tag) or DisplayServer.get_name()=="headless":return
	saves[tag]=true;RenderingServer.force_draw(false);root.get_texture().get_image().save_png(frames.path_join("groomer_"+tag+".png"))
func stop(g,ok:bool,message:String):
	print(message)
	if not ok:push_error(message)
	if g:
		for snd:AudioStreamPlayer in g.find_children("*","AudioStreamPlayer",true,false):
			snd.stop();snd.stream=null
		g.queue_free()
	if DisplayServer.get_name()!="headless":RenderingServer.render_loop_enabled=true
	for i in 10:await process_frame
	quit(0 if ok else 1)
func aim(g,row:Array)->Vector2:
	var c:Vector3=row[1]
	if g.player.position.distance_to(c)>45:return Vector2.INF
	for y:float in [0.,-1.,1.,-1.8,1.8,-.55,.55]:
		for x:float in [0.,-1.5,1.5,-3.,3.,-4.4,4.4]:
			for z:float in [0.,.65,-.65,1.33,-1.33]:
				var w:=c+Vector3(x,y,z)
				if not g.camera.is_position_in_frustum(w):continue
				var pt:Vector2=g.camera.unproject_position(w)
				if not root.get_visible_rect().grow(-7).has_point(pt) or g.restart_button.get_global_rect().grow(3).has_point(pt):continue
				var hit:Dictionary=g.aim_hit(pt)
				if g.reachable_hit(hit) and hit.collider.get_parent().name==row[0] and g.player.position.distance_to(hit.position)<39.35:return pt
	return Vector2.INF
func off_target(g) -> Vector2:
	var rect:=root.get_visible_rect()
	var center:Vector2=g.camera.unproject_position(g.dryer_position())
	for radius:float in [.13,.19,.26,.34,.45]:
		for j in 12:
			var at:=center+Vector2.RIGHT.rotated(j*TAU/12.)*rect.size.x*radius
			if not rect.grow(-20.).has_point(at) or g.restart_button.get_global_rect().grow(9.).has_point(at):continue
			var good:=false;var hit:Dictionary=g.aim_hit(at)
			if g.reachable_hit(hit) or not g.lower_surface_catch(hit,at).is_empty():continue
			for ring:int in [1,2]:
				for k in 8:
					var near:=at+Vector2.RIGHT.rotated(k*TAU/8.)*rect.size.x*.025*ring
					if rect.has_point(near) and g.reachable_hit(g.aim_hit(near)):good=true
			if not good:return at
	return Vector2.INF
func reach_finish(g)->bool:
	var p:Vector3=g.player.position;var v:Vector3=g.player.velocity
	if g.shot_time<g.flight or v.dot(p.direction_to(g.goal))<=0:return false
	if g.tension>0:
		var tan:=v.slide(p.direction_to(g.anchor))
		v+=(tan*.24*smoothstep(2,8,tan.length())).limit_length(5)
	for i in 35:
		v.y-=14.5*.05;v=v.limit_length(31);p+=v*.05
		if p.distance_to(g.goal)<5.8 and p.y>g.goal.y-3.2:return true
	return false
## Sphere casts use the live rider body against its real collision masks.
func cast(g,from:Vector3,to:Vector3)->Dictionary:
	var q:=PhysicsTestMotionParameters3D.new()
	q.from=Transform3D(Basis.IDENTITY,from);q.motion=to-from;q.margin=.01
	var h:=PhysicsTestMotionResult3D.new()
	if not PhysicsServer3D.body_test_motion(g.player.get_rid(),q,h):return {}
	return {"name":h.get_collider().get_parent().name,"at":h.get_collision_point()}
func geometry(g)->bool:
	var ok:=true;var count:=0
	var checks:Array=[
		[Vector3(-49,-14,-44),Vector3(-46,-22,-40),"PawTileFloor"],
		[Vector3(-5,49,-78),Vector3(-5,58,-78),"WashSalonShell"],
		[Vector3(-70,9,-104),Vector3(-70,-12,-104),"WashWater"],
		[Vector3(-85,4,-15),Vector3(-85,-16,-15),"RinseWater"],
		[Vector3(-44,-11.05,-103),Vector3(-53,-11.05,-103),"WashBath"],
		[Vector3(-106.5,-12.55,-14),Vector3(-98,-12.55,-14),"RinseBath"],
		[Vector3(-16,-17.6,-109),Vector3(-16,-17.6,-99),"TerrierPlinth"],
		[g.PAPER+g.STAND_OFFSET+Vector3(0,0,-1),g.PAPER+g.STAND_OFFSET+Vector3(0,-7,.3),"RibbonPrizeStand"]
	]
	for phi:float in [.11,1.22,2.61,3.82,4.78,5.73]:
		var to:Vector3=g.Art.rim(phi,6.)
		var dir:Vector3=(to-Vector3(-61,6,-33)).normalized()
		checks.append([to-dir*6.,to+dir*6.,"WashSalonShell"])
	for c:Array in checks:
		var h:=cast(g,c[0],c[1])
		if h.get("name","")!=c[2]:push_error("Missing real salon solid: "+str(c[2])+" got "+str(h));ok=false
		count+=1
	for row:Array in g.ENTRY+g.OUTSIDE+[g.INSIDE,g.RECOVERY]+g.RETURN:
		var p:Vector3=row[1]
		var crown:Dictionary=g.surface_hit(p+Vector3(0,1.11,1.),p+Vector3(0,1.11,-1.),1)
		var stem:Dictionary=g.surface_hit(p+Vector3(0,1.31,1.),p+Vector3(0,1.31,-1.),g.Art.L)
		if crown.is_empty() or crown.collider.get_parent().name!=row[0] or stem.is_empty() or stem.collider.get_parent().name!=row[0]+"Flex":
			push_error("Unsocketed grip "+row[0]);ok=false
		count+=2
	var water:Dictionary=g.surface_hit(Vector3(-72,-8,-102),Vector3(-71,-14,-102),g.WATER_LAYER)
	if water.is_empty() or not water.collider.is_in_group("water") or not water.collider.has_meta("pool_bounds"):ok=false
	for nm:String in ["WashBath","TerrierShopMascot","PrizePhotoBackdrop","SalonglassAndRails","ArticulatedDryerHose","SweepingDryer","PrizePawBadge"]:
		var m:=g.find_child(nm,true,false) as MeshInstance3D
		if not m or not m.is_visible_in_tree():ok=false;continue
		var matching:=false
		for cs:CollisionShape3D in m.find_children("*","CollisionShape3D",true,false):
			if cs.get_parent().get_parent()==m and cs.shape is ConcavePolygonShape3D and cs.shape.get_faces().size()==m.mesh.get_faces().size():matching=true
		if not matching:push_error("Visual and physical surfaces differ on "+nm);ok=false
	print("Groomer contacts: ",count," real shape/paired mount checks + open baths & 7 silhouettes, ", ok)
	return ok
func run():
	var args:=OS.get_cmdline_user_args()
	var miss:bool="--miss" in args;var alt:bool="--feature" in args or miss;var bail:bool="--bail" in args
	var early:bool="--early" in args;var late:bool="--late" in args;var trace:bool="--trace" in args
	root.size=Vector2i(375,667) if "--compact" in args else Vector2i(390,844)
	if not preload("res://tests/course_prototype_fixture.gd").unlock_for_replay(self,KEY):quit(1);return
	remove_meta("launch_selected_level")
	change_scene_to_file("res://GiantBathroom.tscn");await scene_changed
	for i in 6:await process_frame
	var b:=current_scene.menu.find_child(KEY+"CourseButton",true,false) as Button
	if not b or b.disabled:await stop(current_scene,false,"Missing course in Levels");return
	current_scene.menu.scroller.ensure_control_visible(b)
	for i in 4:await process_frame
	tap(b)
	for i in 70:
		await process_frame
		if current_scene and current_scene.level_key()==KEY:break
	var g=current_scene
	if not g or g.level_key()!=KEY:await stop(g,false,"Course did not open");return
	for i in 725:
		await physics_frame
		if g.mode=="ready":break
	if g.mode!="ready":await stop(g,false,"Intro did not finish");return
	tap(g.button)
	for i in 4:await physics_frame
	if g.mode!="play" or not g.waiting_for_first_shot or g.player.position.distance_to(g.spawn_point)>.02:await stop(g,false,"Missing stationary start");return
	if not geometry(g):await stop(g,false,"Physical salon audit failed");return
	var route:Array=g.ENTRY.duplicate()+([g.NOZZLE.duplicate(),g.INSIDE] if alt else (([g.RECOVERY]+g.OUTSIDE.slice(3)) if bail else g.OUTSIDE))+g.RETURN
	var grips:=0;var air:=0;var air_max:=0;var shift:=0.;var start_moving:=Vector3.INF
	var reach:=0.;var dist:=0.;var last:Vector3=g.player.position;var prior_heads:=[Vector3.INF,Vector3.INF]
	var crosses:=0;var blocks:=0;var lost:=0;var both:=0;var bad:=false;var min_interval:=INF;var max_interval:=0.;var tick_last:=0
	var debug_path:=[]
	for tick in 3000:
		await physics_frame
		var p:Vector3=g.player.position;var v:Vector3=g.player.velocity
		if alt:route[g.ENTRY.size()][1]=g.dryer_position()
		if g.attached and g.moving_anchor==g.dryer_arm:
			if not start_moving.is_finite():start_moving=g.anchor
			shift=maxf(shift,g.anchor.distance_to(start_moving))
		if g.mode=="play" and not g.roll_secured and p.distance_to(last)>.005:
			var head:Vector3=g.silhouette.head.global_position;var torso:Vector3=g.silhouette.body.global_position
			var mask:int=1|g.Art.L|g.START_STALL_LAYER|g.WATER_LAYER
			for pair:Array in [[last,p],[prior_heads[0],head],[prior_heads[1],torso]]:
				if not (pair[0] as Vector3).is_finite() or (pair[0] as Vector3).distance_squared_to(pair[1])>7.:continue
				var h:Dictionary=g.surface_hit(pair[0],pair[1],mask)
				if not h.is_empty():
					crosses+=1
					if trace:print("crossed ",h.collider.get_parent().name," ",h.position)
			var h:Dictionary=g.surface_hit(g.camera.position,torso,mask)
			if not h.is_empty() and h.position.distance_to(torso)>.75 and h.collider.get_parent().is_visible_in_tree():
				blocks+=1
				if trace:print("occluded ",h.collider.get_parent().name," ",h.position)
			if not g.camera.is_position_in_frustum(head) or not g.camera.is_position_in_frustum(torso):
				lost+=1
				if trace:print("lost ",tick," ",p," ",g.camera.position," ",head," ",torso)
			prior_heads=[head,torso]
			dist+=last.distance_to(p)
			if tick%12==0:debug_path.append(p)
		last=p
		if grips in [g.ENTRY.size()-1,g.ENTRY.size()] and aim(g,[g.NOZZLE[0],g.dryer_position()]).is_finite() and aim(g,g.OUTSIDE[0]).is_finite():
			both+=1
			if both==7:snap("choice")
		if g.attached and g.shot_time>.3:snap("leg_%02d"%grips)
		if g.roll_secured:
			for i in 185:
				await physics_frame
				if g.mode=="end":break
			snap("victory")
			var ok:bool=not miss and g.mode=="end" and g.menu.page=="Victory" and grips==route.size() and (g.dryer_catches==1 and g.line_catches==0 and shift>1. if alt else g.dryer_catches==0 and g.line_catches==(0 if bail else 1)) and (not bail or bad) and both>=12 and reach<=39.36 and crosses==0 and blocks==0 and lost==0
			if trace:print("path: ",debug_path)
			await stop(g,ok,"Groomer %s %s Victory %.2fs / %d catches / %.1fm ridden; moving nozzle carried %.2fm / max reach %.2f / both displayed %d ticks / beat %.2f..%.2fs / air %.2fs / body,head,eye crossed %d,%d,%d / pass %s"%[str(args),root.size,g.race_seconds,grips,dist,shift,reach,both,min_interval,max_interval,float(air_max)/60.,crosses,blocks,lost,ok]);return
		if g.mode!="play":
			if miss and g.mode=="crash":
				var had_moving:bool=g.dryer_catches==1 and shift>1.
				for i in 240:
					await physics_frame
					if g.mode=="end":break
				var retry:Button
				for candidate:Button in g.menu.find_children("*","Button",true,false):
					if candidate.text=="Try again":retry=candidate
				var ok:bool=had_moving and g.mode=="end" and g.menu.page=="Wipeout" and retry!=null
				if retry:
					g.menu.scroller.ensure_control_visible(retry)
					for i in 4:await process_frame
					tap(retry)
					for i in 4:await physics_frame
					ok=ok and g.mode=="play" and g.dryer_catches==0 and g.line_catches==0 and g.timer==0 and g.waiting_for_first_shot
				await stop(g,ok,"Groomer actual missed regrab → Wipeout → Retry "+str(ok));return
			if trace:print("path ",debug_path)
			await stop(g,false,"Groomer crashed or ended at %d/%d grips, p=%s v=%s"%[grips,route.size(),p,v]);return
		if g.attached:
			var j:=grips-1
			var at:=hflat(route[j][1]);var before:=hflat(route[j-1][1] if j else g.spawn_point)
			var after:=hflat(route[grips][1] if grips<route.size() else g.goal);var inc:=before.direction_to(at);var out:=at.direction_to(after)
			var aim_pos:=at+out*maxf(4.,(hflat(p)-at).dot(inc)+14.)
			var wish:=hflat(p).direction_to(aim_pos)*maxf(12.,hflat(v).length())
			var mv:=clampf((wish-hflat(v)).dot(g.steering_right())*6.,-73,73)
			var reel:=58. if j==0 else 65.
			if grips==route.size() and (bail or (late and not alt)):reel=-25. if bail else -15.
			drag(Vector2(g.touch_start+mv,g.touch_height+reel))
			var release:bool=(hflat(p)-hflat(g.anchor)).dot(inc.lerp(out,.5).normalized())>=5.0-(1.15 if early and j in [1,5] else 0.)
			if grips==route.size():release=reach_finish(g)
			if release or g.shot_time>4.0:
				if trace:print(tick," release ",j," ",route[j][0]," ",p," ",v)
				touch(Vector2.ZERO,false);air=0
		elif grips<route.size():
			air+=1;air_max=maxi(air_max,air)
			if miss and grips==g.ENTRY.size()+1:continue
			if bail and grips==g.ENTRY.size() and not bad:
				var off:=off_target(g)
				if not off.is_finite():continue
				touch(off,true);bad=not g.attached;touch(Vector2.ZERO,false);continue
			if bail and grips==g.ENTRY.size() and air<18:continue
			if late and grips in [2,6] and air<8:continue
			var pt:=aim(g,route[grips])
			if not pt.is_finite():
				if trace and air%30==0:print(tick," seeking ",route[grips][0]," at ",p," v ",v," from ",p.distance_to(route[grips][1]))
				continue
			touch(pt,true)
			if g.attached:
				if trace:print(tick," caught ",route[grips][0]," p=",p)
				if grips>0:
					min_interval=minf(min_interval,float(tick-tick_last)/60.);max_interval=maxf(max_interval,float(tick-tick_last)/60.)
				tick_last=tick;grips+=1;reach=maxf(reach,g.length_now)
			else:touch(Vector2.ZERO,false)
	await stop(g,false,"Groomer replay timed out")
