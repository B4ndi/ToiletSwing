extends "res://tests/kite_beach_routes.gd"
## Native portrait input only; the separate *test bodies* below verify actual
## off-line rider-size contacts without repositioning the game's own rider.
func key()->String:return "skate_bowl"

func shot(label:String):
	if capture.is_empty() or DisplayServer.get_name()=="headless" or seen.has(label):return
	seen[label]=true;RenderingServer.force_draw(false)
	var im:=root.get_texture().get_image()
	if im and im.get_size()==root.size:im.save_png(capture.path_join("skate_"+label+".png"))

func audit_architecture(g)->bool:
	var names:=["PouredLinkedBowls","EllipticArenaWalls","DaylightCeiling","WallPiers","LaminatedRoofTrusses","ActualSuspensionEyes","CheckerPaintedHip","HipSidewalls","HipPennantPin","HipFlag","RakedGrandstandBenches","CloverClubWallBadge","ArenaEnamelSigns","WinnersWheel"]
	var vertices:=0
	for label in names:
		var art:=g.get_node_or_null(label) as MeshInstance3D
		if not art or art.mesh==null:return false
		var b:=art.get_node("PhysicalSurface") as StaticBody3D
		var col:=b.get_child(0) as CollisionShape3D
		if col==null or not col.shape is ConcavePolygonShape3D:return false
		var faces:PackedVector3Array=col.shape.get_faces()
		var drawn:PackedVector3Array=art.mesh.get_faces()
		if faces.size()!=drawn.size():return false
		for i in range(0,faces.size(),29):
			if not faces[i].is_equal_approx(drawn[i]):return false
		vertices+=drawn.size()
	for row:Array in g.ENTRY+g.LOW+g.HIGH+g.HOME:
		if not g.has_node(row[0]+"/PhysicalSurface"):return false
	var body:=CharacterBody3D.new();body.name="TestSphereOnly";body.collision_layer=0;body.collision_mask=g.RIDER_LAYER
	var shape:=CollisionShape3D.new()
	for child:Node in g.player.get_children():
		if child is CollisionShape3D:shape.shape=child.shape.duplicate();break
	if shape.shape==null:return false
	body.add_child(shape);g.add_child(body)
	var points:=[
		["PouredLinkedBowls",Vector3(38,6,-41),Vector3(10,-29,4)],
		["PouredLinkedBowls",Vector3(144,9,-97),Vector3(-11,-35,6)],
		["PouredLinkedBowls",Vector3(103,6,-167),Vector3(8,-32,-9)],
		["DaylightCeiling",Vector3(104,39,-90),Vector3(2.1,13,3)],
		["EllipticArenaWalls",Vector3(227,15,-83),Vector3(23,.7,1.9)],
		["CheckerPaintedHip",g.BANK+g.BANK_NORMAL*7.,-g.BANK_NORMAL*16.+Vector3(1.3,0,.2)],
	]
	for r:Array in points:
		body.position=r[1]
		var hit:=body.move_and_collide(r[2])
		if hit==null or hit.get_collider().get_parent().name!=r[0] or body.position.distance_to(r[1]+r[2])<.3:
			print("Surface sweep mismatch: ",r[0]," contact=",hit.get_collider().get_parent().name if hit else "none")
			body.queue_free();return false
	body.queue_free()
	print("Skate hull: ",names.size()," exact solids / ",vertices/3," triangles; 6 normal and glancing rider-size sweeps stopped")
	return true

func run():
	capture=OS.get_environment("TS_SKATE_FRAMES")
	var args:=OS.get_cmdline_user_args()
	var feat:bool="--feature" in args or "--optional" in args
	var fallback:bool="--fallback" in args
	var miss:bool="--miss" in args
	var late:bool="--late" in args
	var early:bool="--early" in args
	var trace:bool="--trace" in args
	root.size=Vector2i(375,667) if "--compact" in args else Vector2i(390,844)
	if not capture.is_empty() and DisplayServer.get_name()!="headless":RenderingServer.render_loop_enabled=false
	if not preload("res://tests/course_prototype_fixture.gd").unlock_for_replay(self,key()):quit(1);return
	remove_meta("launch_selected_level")
	change_scene_to_file("res://GiantBathroom.tscn");await scene_changed
	for i in 6:await process_frame
	var open:=current_scene.menu.find_child("skate_bowlCourseButton",true,false) as Button
	if not open or open.disabled:fail("Skate: campaign button locked");return
	current_scene.menu.scroller.ensure_control_visible(open)
	for i in 6:await process_frame
	if not current_scene.menu.scroller.get_global_rect().has_point(open.get_global_rect().get_center()):fail("Skate: course is offscreen");return
	click(open.get_global_rect().get_center())
	for i in 60:
		await process_frame
		if current_scene and current_scene.has_method("level_key") and current_scene.level_key()==key():break
	var g=current_scene
	if not g or not g.has_method("level_key") or g.level_key()!=key():fail("Skate: no campaign launch");return
	for i in 700:
		await physics_frame
		if g.mode=="ready":break
	if g.mode!="ready":fail("Skate: no Ready");return
	click(g.button.get_global_rect().get_center())
	for i in 4:await physics_frame
	if g.mode!="play" or not g.waiting_for_first_shot:fail("Skate: not stationary");return
	if not audit_architecture(g):fail("Skate: physical and visible arena disagree");return
	var route:Array=g.ENTRY.duplicate()+((g.LOW) if feat else g.HIGH)+g.HOME
	var n:=0;var waits:=0;var traveled:=0.;var reach:=0.;var air:=0;var max_air:=0
	var negative:=0.;var positive:=0.;var real_miss:=false;var blocked:=0;var fast:=0.
	var prev:Vector3=g.player.position
	var bank_at:Vector3=g.BANK
	var prev_head:Vector3=g.silhouette.head.global_position;var prev_chest:Vector3=g.silhouette.body.global_position;var head_cross:=0
	for t in 3100:
		await physics_frame
		var p:Vector3=g.player.position;var v:Vector3=g.player.velocity
		traveled+=p.distance_to(prev);negative=minf(negative,v.x);positive=maxf(positive,v.x);fast=maxf(fast,v.length())
		if g.mode=="play" and n>0 and prev.distance_squared_to(p)>.01:
			var hit:Dictionary=g.surface_hit(prev,p,g.RIDER_LAYER|1)
			if not hit.is_empty() and hit.position.distance_to(p)>.18 and hit.position.distance_to(prev)>.06:
				blocked+=1
				print("Sweep crossed ",hit.collider.get_parent().name," at ",hit.position," between ",prev," and ",p)
		var skull:Vector3=g.silhouette.head.global_position;var chest:Vector3=g.silhouette.body.global_position
		if g.mode=="play" and n>0 and not g.roll_secured:
			for seg in [[prev_head,skull,"head"],[prev_chest,chest,"chest"]]:
				if seg[0].distance_squared_to(seg[1])<.0001 or seg[0].distance_to(seg[1])>2.8:continue
				var crossing:Dictionary=g.surface_hit(seg[0],seg[1],g.RIDER_LAYER|1)
				if not crossing.is_empty():
					head_cross+=1
					print("Material crossing ",seg[2]," at ",crossing.position," through ",crossing.collider.get_parent().name," t=",t," rider ",p)
		prev=p;prev_head=skull;prev_chest=chest
		if trace and (t%28==0 or (feat and n==6 and t%6==0)):print("skate t",t," #",n," p",p.snapped(Vector3.ONE*.1)," v",v.snapped(Vector3.ONE*.1)," bank",g.transfers)
		if n in [2,5,8,12,route.size()-1] and g.attached and g.shot_time>.39:shot("route_%02d"%n)
		if n==route.size() and (not g.attached or g.shot_time>.17):shot("podium")
		if feat and n==6 and g.shot_time>.26:shot("hip_approach")
		if feat and g.transfers>0 and n==6:shot("hip_contact")
		if g.roll_secured:
			for j in 180:
				await physics_frame
				if g.menu.page=="Victory":break
			var ok:bool=g.menu.page=="Victory" and n==route.size() and not miss and head_cross==0 and blocked==0 and reach<39.001 and traveled>370. and negative< -9. and positive>17.
			if feat:ok=ok and g.transfers==1 and g.high_catches==0 and g.low_catches==1 and g.bank_after.length()<=g.bank_before.length()+.01 and absf(g.bank_after.z-g.bank_before.z)>2.
			else:ok=ok and g.transfers==0 and g.high_catches==1 and g.low_catches==0
			if fallback:ok=ok and real_miss
			print("skate_bowl ",root.size," ",args,": ",g.menu.page," %.2fs; %d catches / %.1fm actual; width return %.1f..%.1f m/s; peak %.2f m/s; max rope %.2fm; max detached %.2fs; bank %d at %s, incoming %s outgoing %s; pierced %d; pass %s"%[g.race_seconds,n,traveled,negative,positive,fast,reach,max_air/60.,g.transfers,g.bank_point,g.bank_before,g.bank_after,blocked,ok])
			g.restart();await physics_frame
			ok=ok and not g.attached and g.waiting_for_first_shot and g.transfers==0 and g.vane.rotation.z==0. and g.player.position==g.spawn_point
			if not ok:push_error("Skate route invariant broken")
			await stop_game(g,ok);return
		if g.mode!="play":
			if miss and g.mode=="crash":
				for j in 255:
					await physics_frame
					if g.menu.page=="Wipeout":break
				var retry:Button
				for item:Button in g.menu.find_children("*","Button",true,false):
					if item.text=="Try again":retry=item;break
				if not retry or g.menu.page!="Wipeout":fail("Skate: no Wipeout");return
				g.menu.scroller.ensure_control_visible(retry)
				for j in 4:await process_frame
				click(retry.get_global_rect().get_center())
				for j in 4:await physics_frame
				var ok:bool=g.mode=="play" and g.waiting_for_first_shot and not g.attached and g.player.position==g.spawn_point and g.transfers==0 and g.vane.rotation.z==0. and blocked==0
				print("skate_bowl ",root.size," deliberate drop, crash at ",p,", Wipeout → Try again ",ok)
				await stop_game(g,ok);return
			fail("Skate: "+g.mode+" after "+str(n)+" at "+str(p));return
		if g.attached:
			var j:=n-1;var here:=flat(route[j][1]);var next:=flat(route[n][1] if n<route.size() else g.goal)
			var prior:=flat(route[j-1][1] if j else g.spawn_point);var inc:=prior.direction_to(here)
			if feat and route[j][0]=="DropTruck":next=flat(bank_at)
			var out:=here.direction_to(next);var ahead:float=(flat(p)-here).dot(inc)
			var desired:=flat(p).direction_to(here+out*maxf(4.,ahead+15.))
			var steer:=clampf((desired*maxf(12.,flat(v).length())-flat(v)).dot(g.steering_right())*6.,-82.,82.)
			drag(Vector2(g.touch_start+steer,g.touch_height+(52. if j==0 else 63.)))
			var threshold:=.7 if j==0 else 5.0
			if feat and route[j][0]=="DropTruck":threshold=0.
			if early and j in [2,4,11]:threshold-=1.15
			var done:bool=(flat(p)-flat(g.anchor)).dot(inc.lerp(out,.5).normalized())>=threshold
			if n==route.size():done=finish_arc(g)
			if done or g.shot_time>4.25:
				if trace:print("release ",route[j][0]," ",p," ",v)
				touch(Vector2.ZERO,false);air=0
		elif n<route.size():
			air+=int(n>0);max_air=maxi(max_air,air)
			if miss and n>=g.ENTRY.size():continue
			if feat and n==6 and g.transfers==0:continue
			if fallback and n==g.ENTRY.size() and not real_miss:
				var op:=pick(g,g.LOW[0])
				if op.is_finite():
					real_miss=near_miss(g,op)
					if not real_miss:fail("Skate: missed tap registered a catch");return
					continue
			var at:=pick(g,route[n])
			if not at.is_finite():continue
			if late and n==6 and waits<10:waits+=1;continue
			touch(at,true)
			if g.attached:
				n+=1;reach=maxf(reach,g.length_now)
				if trace:print("catch ",route[n-1][0]," ",p," rope ",g.length_now)
			else:touch(Vector2.ZERO,false)
	fail("Skate: timed out at "+str(n))
