extends "res://tests/kite_beach_routes.gd"
## Test real portrait album/Start, touch catches, detached gate, recovery,
## water ragdoll and Retry. Additional independent tests use the actual
## rider-sized shape with physical mesh collisions, never move the player.
func key()->String:return "lake_buoy_regatta"

func shot(label: String):
	if capture.is_empty() or DisplayServer.get_name()=="headless" or seen.has(label):return
	seen[label]=true;RenderingServer.force_draw(false)
	var image:=root.get_texture().get_image()
	if image and image.get_size()==root.size:image.save_png(capture.path_join("regatta_"+label+".png"))

func target(g,row: Array)->Vector2:
	if row[0]=="CommitteeSailRing" and not g.start_signaled:return Vector2.INF
	for y:float in [0.,-1.3,1.27,-2.14,2.60,.58,3.29,-.55]:
		for x:float in [0.,-2.12,2.12,-3.3,3.3,-4.45,4.45,-1.13,1.13]:
			for z:float in [0.,.82,-.85,1.57,-1.5]:
				var q:Vector3=row[1]+Vector3(x,y,z)
				if not g.camera.is_position_in_frustum(q):continue
				var at:Vector2=g.camera.unproject_position(q)
				if not root.get_visible_rect().grow(-9.).has_point(at) or g.restart_button.get_global_rect().grow(3.).has_point(at):continue
				var hit:Dictionary=g.aim_hit(at)
				if g.reachable_hit(hit) and g.player.position.distance_to(hit.position)<39.2 and hit.collider.get_parent().name==row[0]:return at
	return Vector2.INF

func audit_lake(g)->bool:
	var inside:=Vector3((g.GATE_LEFT+g.GATE_RIGHT)*.5,8.,g.GATE_Z)
	var before:=inside+Vector3(2.6,-.78,3.15)
	var after:=inside+Vector3(-.86,.56,-2.41)
	var side:=Vector3(g.GATE_RIGHT-g.GATE_LEFT,0.,0.)
	if not g.crossed_start(before,after) or g.crossed_start(after,before) or g.crossed_start(before+side,after+side) or g.crossed_start(before+Vector3.UP*30.,after+Vector3.UP*30.):return false
	var labels:=["RegattaLakeWater","RoundedLakeBank","ClubLaunchJetty","ClubRiggingAndBuoyCages","BallastedDinghiesAndPontoons","ClothBoatSails","StripedRegattaStartPosts","RaceStartSignalLenses","ForestEdge","ShoreGravelAndBoulders","ReedBeds","ShorelineBoatClub","CommitteeFinishJetty"]
	var face_count:=0
	for label:String in labels:
		var art:=g.get_node_or_null(label) as MeshInstance3D
		if not art or not art.mesh:return false
		var b:=art.get_node("PhysicalSurface") as StaticBody3D
		var c:=b.get_child(0) as CollisionShape3D
		if label=="CommitteeFinishJetty" and (not b.is_in_group("finish_pad") or not b.is_in_group("break_floor")):return false
		if not c.shape is ConcavePolygonShape3D:return false
		var actual:PackedVector3Array=c.shape.get_faces()
		var drawn:PackedVector3Array=art.mesh.get_faces()
		if actual.size()!=drawn.size():return false
		for i in range(0,actual.size(),37):
			if not actual[i].is_equal_approx(drawn[i]):return false
		face_count+=drawn.size()/3
	var records: Array=g.ENTRY+g.OUTSIDE+g.INSIDE+g.RECOVERY+g.HOME
	var attached: Array=g.get_meta("regatta_mounts")
	if records.size()!=attached.size():return false
	for i in records.size():
		var item: Dictionary=attached[i]
		var grip:=g.get_node_or_null(records[i][0]) as MeshInstance3D
		if not grip or not grip.get_node("PhysicalSurface").get_child(0).shape is ConcavePolygonShape3D or item.target!=records[i][0]:return false
		# Check two physical endpoints on each off-axis mount are local to its
		# expected scale and that the tapered deep-water support has a real hull.
		var p:Vector3=item.contact
		var h:Vector3=item.mast
		var base:Vector3=item.base
		if p.distance_to(h)>24. or base.y-g.WATER_Y>2.13 or h.y-p.y<.25:return false
		var foot:Dictionary=g.surface_hit(base+Vector3(0,3.,0),base-Vector3(0,3.,0),g.WATER_LAYER|g.RIDER_LAYER)
		if foot.is_empty() or foot.collider.get_parent().name=="RegattaLakeWater":return false
	var body:=CharacterBody3D.new();body.name="RegattaSweepSphereOnly";body.collision_layer=0;body.collision_mask=g.RIDER_LAYER|g.WATER_LAYER
	var shape:=CollisionShape3D.new()
	for child: Node in g.player.get_children():
		if child is CollisionShape3D:shape.shape=child.shape.duplicate();break
	if not shape.shape:return false
	body.add_child(shape);g.add_child(body)
	var bank:Vector3=g.Art.shore(2.65,1.05,g.WATER_Y)
	var bank2:Vector3=g.Art.shore(4.21,1.08,g.WATER_Y)
	var probes:=[
		["RegattaLakeWater",Vector3(20,12,-77),Vector3(12,-39,-7)],
		["RegattaLakeWater",Vector3(75,9,-219),Vector3(-19,-48,9)],
		["RoundedLakeBank",bank+Vector3(-3,14,3),Vector3(3,-27,-3)],
		["RoundedLakeBank",bank2+Vector3(6,12,1),Vector3(-6,-30,-1)],
		["StripedRegattaStartPosts",Vector3(g.GATE_LEFT-9.,-1.,g.GATE_Z-1.1),Vector3(14.,.35,1.5)],
		["CommitteeFinishJetty",g.PAPER+Vector3(-4.,7.,-3.4),Vector3(3.5,-23,-.3)],
	]
	for rec:Array in probes:
		body.position=rec[1]
		var hit:=body.move_and_collide(rec[2])
		if not hit or hit.get_collider().get_parent().name!=rec[0]:
			print("Regatta physical sweep mismatch ",rec," hit ",hit.get_collider().get_parent().name if hit else "none")
			body.queue_free();return false
	body.queue_free()
	print("Regatta geometry: ",labels.size()," exact solids/water, ",face_count," triangles; ",attached.size()," mounted grips; ",probes.size()," actual rider-sized sweeps stopped")
	return true

func run():
	capture=OS.get_environment("TS_REGATTA_FRAMES")
	var args:=OS.get_cmdline_user_args()
	var fallback:bool="--fallback" in args
	var wet:bool="--miss" in args
	var feat:bool="--feature" in args or "--optional" in args or wet
	var early:bool="--early" in args
	var late:bool="--late" in args
	var trace:bool="--trace" in args
	root.size=Vector2i(375,667) if "--compact" in args else Vector2i(390,844)
	if not capture.is_empty() and DisplayServer.get_name()!="headless":RenderingServer.render_loop_enabled=false
	if not preload("res://tests/course_prototype_fixture.gd").unlock_for_replay(self,key()):quit(1);return
	remove_meta("launch_selected_level")
	change_scene_to_file("res://GiantBathroom.tscn");await scene_changed
	for j in 6:await process_frame
	var open:=current_scene.menu.find_child(key()+"CourseButton",true,false) as Button
	if not open or open.disabled:fail("Regatta campaign button not enabled");return
	current_scene.menu.scroller.ensure_control_visible(open)
	for j in 6:await process_frame
	if not current_scene.menu.scroller.get_global_rect().has_point(open.get_global_rect().get_center()):fail("Regatta button outside scroll area");return
	click(open.get_global_rect().get_center())
	for j in 60:
		await process_frame
		if current_scene and current_scene.has_method("level_key") and current_scene.level_key()==key():break
	var g=current_scene
	if not g or not g.has_method("level_key") or g.level_key()!=key():fail("Campaign did not launch Regatta");return
	for j in 720:
		await physics_frame
		if g.mode=="ready":break
	if g.mode!="ready":fail("Regatta: no ready state after intro");return
	click(g.button.get_global_rect().get_center())
	for j in 4:await physics_frame
	if g.mode!="play" or not g.waiting_for_first_shot or g.player.position!=g.spawn_point:fail("Regatta start isn't stationary");return
	if g.receiver_body.collision_layer!=g.RIDER_LAYER or g.start_signaled or not audit_lake(g):fail("Regatta architecture or closed signal mismatch");return
	var route:Array=g.ENTRY.duplicate()
	if fallback:route+=[g.INSIDE[0]]+g.RECOVERY
	elif feat:route+=g.INSIDE
	else:route+=g.OUTSIDE
	route+=g.HOME
	var n:=0;var air:=0;var longest_air:=0;var reach:=0.;var traveled:=0.;var transfer_air:=0;var transfer_dist:=0.;var waits:=0
	var neg_x:=0.;var pos_x:=0.;var crest:=0.
	var body_cross:=0;var pose_cross:=0;var cam_block:=0;var cam_off:=0
	var genuine_miss:=false;var wet_seen:=false
	var plan_enter:=0;var plan_from:=Vector3.ZERO
	var prev:Vector3=g.player.position
	var prev_skull:Vector3=g.silhouette.head.global_position;var prev_torso:Vector3=g.silhouette.body.global_position
	shot("opening")
	for t in 3300:
		await physics_frame
		var p:Vector3=g.player.position
		var v:Vector3=g.player.velocity
		var skull:Vector3=g.silhouette.head.global_position
		var torso:Vector3=g.silhouette.body.global_position
		traveled+=prev.distance_to(p);crest=maxf(crest,v.length())
		neg_x=minf(neg_x,v.x);pos_x=maxf(pos_x,v.x)
		var mask:int=g.RIDER_LAYER|g.WATER_LAYER|1
		if g.mode=="play" and n>0 and not g.roll_secured:
			var body:Dictionary=g.surface_hit(prev,p,mask)
			if not body.is_empty() and body.position.distance_to(prev)>.06 and body.position.distance_to(p)>.18:
				body_cross+=1
				print("Regatta rider crossed ",body.collider.get_parent().name," at ",body.position)
			for segment:Array in [[prev_skull,skull,"head"],[prev_torso,torso,"torso"]]:
				var d:float=segment[0].distance_to(segment[1])
				if d<.015 or d>3.2:continue
				var contact:Dictionary=g.surface_hit(segment[0],segment[1],mask)
				if not contact.is_empty():
					pose_cross+=1
					print("Regatta ",segment[2]," crossed ",contact.collider.get_parent().name," at ",contact.position," t ",t)
			var at:Vector2=g.camera.unproject_position(torso)
			var occluded:Dictionary=g.surface_hit(g.camera.global_position,torso,mask)
			if not root.get_visible_rect().has_point(at) or g.camera.is_position_behind(torso):
				cam_off+=1
				if trace:print("Regatta rider outside view at ",p," t ",t," grip ",n," lens ",g.camera.global_position," px ",at)
			if not occluded.is_empty() and occluded.position.distance_to(torso)>.84:
				cam_block+=1
				if trace:print("Regatta camera blocked by ",occluded.collider.get_parent().name," at ",occluded.position," t ",t)
		prev=p;prev_skull=skull;prev_torso=torso
		if trace and (t%33==0 or n==5 and t%12==0):print("regatta t",t," n",n," p",p.snapped(Vector3.ONE*.1)," v",v.snapped(Vector3.ONE*.1)," signal ",g.start_signaled)
		if n in [3,7,10,13,route.size()-1] and g.attached and g.shot_time>.31:shot("course_%02d"%n)
		if n==5 and g.attached and g.shot_time>.40:shot("approach")
		if n==5 and not g.attached and p.z < -104.5 and p.z > g.GATE_Z:shot("race_posts")
		if g.start_signaled and n==5 and not g.attached and air>9:shot("start_line")
		if feat and n==6 and g.attached and g.shot_time>.37:shot("jib_caught")
		if g.roll_secured:
			shot("finish")
			for j in 200:
				await physics_frame
				if g.menu.page=="Victory":break
			var direction_ok:bool=neg_x< -14. and pos_x>17. and traveled>420.
			var ok:bool=g.menu.page=="Victory" and n==route.size() and not wet and direction_ok and reach<=39.2 and body_cross==0 and pose_cross==0 and cam_block<=2 and cam_off<=2
			if feat:ok=ok and g.start_crossings==1 and g.sail_catches==1 and g.pontoon_catches==0 and transfer_air>=20
			elif fallback:ok=ok and g.start_crossings==1 and g.sail_catches==0 and g.pontoon_catches==1 and genuine_miss
			else:ok=ok and g.start_crossings==0 and g.sail_catches==0 and g.pontoon_catches==0
			print("lake_buoy_regatta ",root.size," ",args,": ",g.menu.page," %.2fs / %d catches / %.1fm ridden; x-velocity %.1f..%.1f m/s; peak %.1f m/s; %.2fm rope; %.2fs max free; inside release to recatch %.2fs / %.1fm; signal %d / sail %d / bailout %d; body %d pose %d camera %d off %d; pass %s"%[g.race_seconds,n,traveled,neg_x,pos_x,crest,reach,longest_air/60.,transfer_air/60.,transfer_dist,g.start_crossings,g.sail_catches,g.pontoon_catches,body_cross,pose_cross,cam_block,cam_off,ok])
			g.restart();await physics_frame
			ok=ok and not g.attached and g.waiting_for_first_shot and g.player.position==g.spawn_point and not g.start_signaled and g.receiver_body.collision_layer==g.RIDER_LAYER
			if not ok:push_error("Regatta finish or reset invariant broken")
			await stop_game(g,ok);return
		if g.mode!="play":
			if wet and g.mode=="crash":
				wet_seen=g.wreck_water.has_volume() and is_equal_approx(g.wreck_water.end.y,g.WATER_Y)
				var wet_at:=p
				for j in 253:
					await physics_frame
					if j==26:shot("water_wipeout")
					if g.menu.page=="Wipeout":break
				var retry:Button
				for item:Button in g.menu.find_children("*","Button",true,false):
					if item.text=="Try again":retry=item;break
				if not retry or not wet_seen or g.menu.page!="Wipeout" or g.start_crossings!=1:fail("Deliberate release did not cause actual water wipeout");return
				g.menu.scroller.ensure_control_visible(retry)
				for j in 5:await process_frame
				click(retry.get_global_rect().get_center())
				for j in 4:await physics_frame
				var reset:bool=g.mode=="play" and g.waiting_for_first_shot and not g.attached and g.player.position==g.spawn_point and not g.start_signaled and g.start_crossings==0 and g.receiver_body.collision_layer==g.RIDER_LAYER and body_cross==0 and pose_cross==0
				print("lake_buoy_regatta ",root.size," actual water impact at ",wet_at,", Wipeout → Try again → closed race signal ",reset)
				await stop_game(g,reset);return
			fail("Regatta: "+g.mode+" after "+str(n)+" at "+str(p));return
		if g.attached:
			var j:=n-1
			var here:=flat(route[j][1])
			var next:=flat(route[n][1] if n<route.size() else g.goal)
			var back:=flat(route[j-1][1] if j else g.spawn_point)
			if fallback and n==5:next=flat(g.INSIDE[1][1])
			var inc:=back.direction_to(here)
			var out:=here.direction_to(next)
			var advance:float=(flat(p)-here).dot(inc)
			var desired:=flat(p).direction_to(here+out*maxf(4.,advance+14.))
			var steer:=clampf((desired*maxf(12.,flat(v).length())-flat(v)).dot(g.steering_right())*6.,-82.,82.)
			drag(Vector2(g.touch_start+steer,g.touch_height+(54. if j==0 else (76. if j in [1,2,3] else 65.))))
			var threshold:=.7 if j==0 else 4.9
			if route[j][0]=="StartPennantSpreader":threshold=7.2
			if early and j in [2,4,10]:threshold-=1.1
			var done:bool=(flat(p)-flat(g.anchor)).dot(inc.lerp(out,.54).normalized())>=threshold
			if n==route.size():done=finish_arc(g)
			if done or g.shot_time>4.38:
				if trace:print("release ",route[j][0]," ",p," ",v)
				touch(Vector2.ZERO,false);air=0
				if n==5 and (feat or fallback):plan_enter=t;plan_from=p
		elif n<route.size():
			air+=int(n>0);longest_air=maxi(longest_air,air)
			if n==5 and (feat or fallback):
				transfer_air=t-plan_enter;transfer_dist=p.distance_to(plan_from)
				if wet:continue
				if fallback and g.start_signaled and not genuine_miss:
					var s:=target(g,g.INSIDE[1])
					if s.is_finite():
						genuine_miss=near_miss(g,s)
						if not genuine_miss:fail("Off-angle start-line shot attached");return
						continue
					elif air<52:continue
			var at:=target(g,route[n])
			if not at.is_finite():continue
			if late and n==5 and waits<11:waits+=1;continue
			touch(at,true)
			if g.attached:
				n+=1;reach=maxf(reach,g.length_now)
				if trace:print("catch ",route[n-1][0]," ",p," rope ",g.length_now)
			else:touch(Vector2.ZERO,false)
	fail("Regatta: timeout after "+str(n))
