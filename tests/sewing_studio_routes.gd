extends "res://tests/bakery_routes.gd"
## Reuse only touch/screen ray/release prediction from the existing portrait
## harness. Real Continue → Go, sweep both routes with real physics. All geometry
## witnesses below query the actual shipped scene and actual moving player.
const STUDIO:="sewing_studio"
func _initialize():
	var a:=OS.get_cmdline_user_args();trace="--trace" in a;compact="--small" in a or "--compact" in a
	capture=OS.get_environment("TS_SEWING_FRAMES")
	if not capture.is_empty() and DisplayServer.get_name()!="headless":RenderingServer.render_loop_enabled=false
	call_deferred("run")

func launch():
	root.size=Vector2i(375,667) if compact else Vector2i(390,844)
	if not Fixture.unlock_for_replay(self,STUDIO,true):return null
	remove_meta("launch_selected_level")
	change_scene_to_file("res://GiantBathroom.tscn");await scene_changed
	for i in 6:await process_frame
	var b:=current_scene.menu.find_child("ContinueCourseButton",true,false) as Button
	if not b or b.disabled or not b.is_visible_in_tree():return null
	tap(b)
	for i in 60:
		await process_frame
		if current_scene and current_scene.level_key()==STUDIO:break
	if not current_scene or current_scene.level_key()!=STUDIO:return null
	var g=current_scene
	for i in 650:
		await physics_frame
		if g.mode=="ready":break
	if g.mode!="ready":return null
	tap(g.button)
	for n in 5:await physics_frame
	return g if g.mode=="play" and g.waiting_for_first_shot and g.player.position==g.spawn_point else null

func image_(name_:String):
	if capture.is_empty() or DisplayServer.get_name()=="headless":return
	RenderingServer.force_draw(false);root.get_texture().get_image().save_png(capture.path_join("sewing_"+name_+".png"))

func fail_(msg:String):push_error("Sewing Studio: "+msg);quit(1)

func ray_part(g,start:Vector3,end:Vector3,title_:String)->bool:
	var h:Dictionary=g.surface_hit(start,end,1)
	return not h.is_empty() and String(h.collider.get_parent().name).begins_with(title_)

func finite_stop(g,a:Vector3,b:Vector3,expected:String)->bool:
	# Use the built CharacterBody's real shape, not a point ray or guessed
	# radius. The supplied hypothetical start poses don't move Shitter.
	var params:=PhysicsTestMotionParameters3D.new()
	var from:Transform3D=g.player.global_transform;from.origin=a
	params.from=from;params.motion=b-a;params.margin=.001
	var res:=PhysicsTestMotionResult3D.new()
	var stopped:=PhysicsServer3D.body_test_motion(g.player.get_rid(),params,res)
	var body:Node3D=res.get_collider() as Node3D if stopped and res.get_collision_count()>0 else null
	var good:bool=is_instance_valid(body) and String(body.get_parent().name).begins_with(expected) and res.get_collision_safe_fraction()>0.0 and res.get_collision_safe_fraction()<1.0
	if not good:push_error("Finite studio probe "+expected+" met "+str(body.get_parent().name if body else "air")+" from "+str(a)+" to "+str(b))
	return good

func studio_probes(g,at:Vector3)->bool:
	var seam_pt:Vector3=g.folds[4].position+Vector3.UP*8.
	return (finite_stop(g,at+Vector3(1.8,.7,5.4),at+Vector3(-1.8,-.7,-6.2),"HemPleat")
		and finite_stop(g,seam_pt+Vector3(.24,.9,4.6),seam_pt+Vector3(-.24,-.9,-5.2),"HemPleat")
		and finite_stop(g,Vector3(-9.,23.,-166.),Vector3(-10.8,19.,-180.),"CuttingTablesAndDressForms")
		and finite_stop(g,Vector3(-76.,13.,-96.),Vector3(-98.,9.,-103.),"DaylightSampleLoft")
		and finite_stop(g,Vector3(6.,18.,-249.),Vector3(9.,13.,-278.),"DaylightSampleLoft")
		and finite_stop(g,Vector3(19.5,-5.,-166.),Vector3(22.,-12.,-168.),"CuttingTablesAndDressForms")
		and finite_stop(g,Vector3(-4.,16.,-226.),Vector3(5.,5.,-220.),"TailorsPatternWeight"))

func support_joins(g)->bool:
	var all:bool=true
	for i in range(1,g.PLEATS):
		var left:Vector3=g.folds[i-1].to_global(Vector3.LEFT*g.PLEAT_W)
		all=all and left.distance_to(g.folds[i].position)<.002
	var a:Vector3=g.rod.to_global(Vector3.ZERO);var b:Vector3=g.rod_sleeve.to_global(Vector3.ZERO)
	var q:float=a.distance_to(b)
	all=all and a.distance_to(g.treadle.to_global(Vector3(3.95,0,1.92)))<.002 and b.distance_to(g.drive_arm.to_global(Vector3(-3.7,0,0)))<.002 and q<15.09 and q>8.8
	# Rolling hinges remain on the actual traverse from rest to full fold.
	for i in range(0,g.PLEATS,2):
		var point:Vector3=g.folds[i].to_global(Vector3.UP*(g.HEM_HIGH+2.15))
		var h:Dictionary=g.surface_hit(point+Vector3.BACK*2.8,point+Vector3.FORWARD*2.8,1)
		all=all and not h.is_empty() and h.collider.get_parent().name=="TreadleMachineAndTraverse"
	return all

func run():
	var args:=OS.get_cmdline_user_args()
	var alt:bool="--feature" in args or "--late" in args or "--miss" in args
	var miss:bool="--miss" in args;var early:bool="--early" in args;var late:bool="--late" in args;var fall:bool="--fallback" in args
	var g=await launch()
	if not g:fail_("Could not launch from real album");return
	var rows:Array=(g.ENTRY+(g.INNER if alt else g.OUTER)+g.LAST).duplicate(true)
	var check_pt:=Vector3(-17,11,g.ROOT_HINGE.z)
	var start_closed:=ray_part(g,check_pt+Vector3.BACK*5.,check_pt+Vector3.FORWARD*5.,"HemPleat")
	if not start_closed or not support_joins(g) or not studio_probes(g,check_pt):fail_("Open or disconnected traverse at start");return
	for dir:Vector3 in [Vector3.LEFT,Vector3.RIGHT,Vector3.UP,Vector3.DOWN,Vector3.BACK,Vector3.FORWARD]:
		var p:=Vector3(22,16,-60.)
		if g.surface_hit(p,p+dir*650,1).is_empty():fail_("Missing solid studio envelope "+str(dir));return
	var prev:Vector3=g.player.position;var lo:=prev;var hi:=prev;var dist:=0.;var reach:=0.;var catches:=0;var air:=0;var eye:=0;var blocked_cover:={};var cross_hits:=0;var failover:=false;var shuttle_recovery:=false
	var visible_frames:=0;var both:=0;var open_sample:=false;var mid_sample:=false;var shown:={};var fastest:=INF;var last_time:=0.;var swept_surfaces:=7;var joints:Dictionary={};var pose_contacts:Dictionary={}
	for n in 3300:
		await physics_frame
		var p:Vector3=g.player.position;var v:Vector3=g.player.velocity
		if not prev.is_equal_approx(p) and not g.roll_secured and g.mode=="play":
			var h:Dictionary=g.surface_hit(prev,p,1)
			if not h.is_empty() and h.position.distance_to(p)>.22:
				cross_hits+=1
				if trace:print("rider sweep hit at ",p," on ",h.collider.get_parent().name)
		dist+=prev.distance_to(p);prev=p;lo=lo.min(p);hi=hi.max(p)
		if g.mode=="play" and not g.roll_secured:
			for key:String in ["head","body"]:
				var node:Node3D=g.silhouette.get(key)
				if node==null:continue
				var at:Vector3=node.global_position
				if joints.has(key) and at.distance_squared_to(joints[key])<9. and at.distance_squared_to(joints[key])>.000001:
					var met:Dictionary=g.surface_hit(joints[key],at,1)
					if not met.is_empty():pose_contacts[str(key)+"/"+str(met.collider.get_parent().name)]=true
				joints[key]=at
			var h:Dictionary=g.surface_hit(g.camera.global_position,p+Vector3.UP*.60,1)
			if not h.is_empty() and h.position.distance_to(p+Vector3.UP*.6)>.92:
				eye+=1
				var who:String=h.collider.get_parent().name;blocked_cover[who]=1+blocked_cover.get(who,0)
				if trace:print("occluder ",who," p ",p," at ",h.position)
			var pedal:Array=g.INNER[0].duplicate();pedal[1]=g.treadle.to_global(Vector3(0,0,3.72))
			if alt:rows[g.ENTRY.size()]=pedal
			if catches>=g.ENTRY.size()-1 and catches<=g.ENTRY.size() and visible_target(g,pedal) and visible_target(g,g.OUTER[0]):
				both+=1;visible_frames=maxi(visible_frames,both)
				if both>=8 and not shown.has("choice"):shown.choice=true;image_("choice")
			else:both=0
			if g.fold_fraction>.35 and not mid_sample:
				if not support_joins(g):fail_("Link detached while folded");return
				mid_sample=true;image_("pleat")
			if g.fold_fraction>.98 and not open_sample:
				if not support_joins(g):fail_("Full fold support disconnected");return
				var face:MeshInstance3D=g.folds[4]
				var center:Vector3=face.to_global(Vector3(-g.PLEAT_W*.49,12,0))
				var normal:Vector3=face.global_basis.z.normalized()
				if not finite_stop(g,center+normal*5.2,center-normal*3.2,"HemPleat"):fail_("Folded bank is not solid");return
				swept_surfaces+=1;open_sample=not ray_part(g,check_pt+Vector3.BACK*5.,check_pt+Vector3.FORWARD*5.,"HemPleat")
				image_("open")
			var tag:=""
			if catches==2 and g.attached and g.shot_time>.30:tag="first"
			if catches==g.ENTRY.size()+1 and g.attached and g.shot_time>.34:tag="treadle" if alt else "pins"
			if catches==rows.size()-2 and g.attached and g.shot_time>.32:tag="finishing"
			if tag!="" and not shown.has(tag):shown[tag]=true;image_(tag)
		if g.roll_secured:
			for j in 190:
				await physics_frame
				if g.mode=="end":break
			var ok:bool=not miss and g.mode=="end" and g.menu.page=="Victory" and catches==rows.size() and reach<=39.51 and g.outer_cross!=alt and g.inner_cross==alt and g.sewn==alt and g.selected_pedals==int(alt) and g.outer_pin_grabs==int(not alt) and cross_hits==0 and pose_contacts.is_empty() and eye==0 and visible_frames>=16 and (not alt or (open_sample and mid_sample)) and (not fall or failover)
			print("Sewing ",args," ",g.race_seconds,"s ",catches," catches ",snapped(dist,.1),"m ridden/",snapped(g.route_length,.1),"m plan; max ",snapped(reach,.02),"m, quickest catch interval ",snapped(fastest,.02),"s; branch, fold, outer, inner ",alt,"/",g.sewn,"/",g.outer_cross,"/",g.inner_cross,"; both choices in view ",visible_frames,"f, torso obstructions ",eye," ",blocked_cover,", rider sweep crossings ",cross_hits,", head/torso crossings ",pose_contacts,", high-speed named contacts ",swept_surfaces," recovered hoop ",shuttle_recovery,"; checks ",ok)
			if not ok:push_error("Sewing completion/geometry checks")
			await close(g,ok);return
		if g.mode in ["crash","end"]:
			if miss and g.mode=="crash":
				var worked:bool=g.sewn and g.selected_pedals==1
				for k in 240:
					await physics_frame
					if g.mode=="end":break
				var b:Button
				for c:Button in g.menu.find_children("*","Button",true,false):
					if c.text=="Try again":b=c
				var ok:bool=worked and b!=null and g.menu.page=="Wipeout"
				if ok:
					g.menu.scroller.ensure_control_visible(b)
					for k in 4:await process_frame
					tap(b)
					for k in 5:await physics_frame
					ok=g.mode=="play" and g.waiting_for_first_shot and not g.sewn and not g.attached and g.player.position==g.spawn_point and g.fold_fraction==0 and support_joins(g) and ray_part(g,check_pt+Vector3.BACK*5.,check_pt+Vector3.FORWARD*5.,"HemPleat")
				print("Sewing ",args," open → Wipeout → Retry, curtain solid and treadle reset: ",ok)
				if not ok:push_error("Sewing Wipeout retry")
				await close(g,ok);return
			break
		if g.attached:
			var i:=catches-1;var at:=flat(rows[i][1]);var dest:=flat(rows[catches][1] if catches<rows.size() else g.goal);var before:=flat(rows[i-1][1] if i else g.spawn_point)
			var inc:=before.direction_to(at);var out:=at.direction_to(dest)
			var ahead:float=(flat(p)-at).dot(inc)
			var desired:=flat(p).direction_to(at+out*maxf(4.,ahead+15.))
			var steer:=clampf((desired*maxf(12.,flat(v).length())-flat(v)).dot(g.steering_right())*6.,-78,78)
			drag(Vector2(g.touch_start+steer,g.touch_height+(57 if i==0 else 62)))
			var off:=4.25 if (i>g.ENTRY.size()+1) else 5.2
			if early and i in [2,5,7]:off-=1.6
			var release:bool=(flat(p)-flat(g.anchor)).dot(inc.lerp(out,.5).normalized())>=off
			if catches==rows.size():release=good_drop(g)
			if release or g.shot_time>4.0:
				if trace:print(n," release ",rows[i][0]," p ",p," v ",v," pleat ",g.fold_fraction)
				touch(Vector2.ZERO,false);air=0
		elif catches<rows.size():
			air+=1
			if miss and catches==g.ENTRY.size()+1:continue
			if late and catches in [2,g.ENTRY.size(),rows.size()-3] and air<8:continue
			if fall and catches==g.ENTRY.size() and not failover:
				# Miss an actual reach; do not grant the shortcut for a tap in empty air.
				var pos:=Vector2(root.get_visible_rect().get_center().x,10.)
				if g.reachable_hit(g.aim_hit(pos)):pos=Vector2(8.,16.)
				if not g.reachable_hit(g.aim_hit(pos)):
					touch(pos,true);failover=not g.attached;touch(pos,false)
				else:fail_("Fallback touch unexpectedly reachable");return
			var pos:=pick(g,rows[catches])
			# A late release can put the player beyond the little shuttle. The
			# genuine safety exit is the next embroidery hoop in front, not a
			# reverse grab behind their back. Never credit an unmade catch.
			if late and not pos.is_finite() and air>=7 and rows[catches][0]=="WindingShuttle" and p.z<rows[catches][1].z-3.:
				var next:=pick(g,rows[catches+1])
				if next.is_finite():
					rows.remove_at(catches);pos=next;shuttle_recovery=true
					if trace:print(n," use visible recovery hoop at ",p)
			if not pos.is_finite():
				if trace and air%15==0:print(n," seek ",rows[catches][0]," p ",p," v ",v," dist ",p.distance_to(rows[catches][1])," on-screen ",g.camera.is_position_in_frustum(rows[catches][1]))
				continue
			touch(pos,true)
			if g.attached:
				if trace:print(n," catch ",rows[catches][0]," p ",p," at ",g.anchor)
				if catches>0:fastest=minf(fastest,g.race_seconds-last_time)
				last_time=g.race_seconds;reach=maxf(reach,g.length_now);catches+=1
			else:touch(Vector2.ZERO,false)
	fail_("Stopped %s after %d catches at %s v=%s args=%s"%[g.mode,catches,g.player.position,g.player.velocity,args])
