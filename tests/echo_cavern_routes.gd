extends "res://tests/kite_beach_routes.gd"
## Levels album → course → Start; actual touch/drag/release commands. Never
## pushes or repositions a rider, camera or gate. Fresh career for every run.
func key()->String:return "echo_cavern"
func photo(label:String):
	if capture.is_empty() or DisplayServer.get_name()=="headless" or seen.has(label):return
	seen[label]=true;RenderingServer.force_draw(false);root.get_texture().get_image().save_png(capture.path_join("echo_"+label+".png"))
func shot_point(g,row:Array)->Vector2:
	var center:Vector3=row[1]
	if row[0]=="SurveyLadder":center=g.rung_position()
	if g.player.position.distance_to(center)>45.:return Vector2.INF
	for yy:float in [0.,-.82,.85,-1.62,1.7,-2.3,2.55]:
		for xx:float in [0.,-1.68,1.68,-2.9,2.9,-4.,4.]:
			for zz:float in [0.,.65,-.65,1.36,-1.36]:
				var w:=center+Vector3(xx,yy,zz);if not g.camera.is_position_in_frustum(w):continue
				var s:Vector2=g.camera.unproject_position(w)
				if not root.get_visible_rect().grow(-7.).has_point(s) or g.restart_button.get_global_rect().grow(3.).has_point(s):continue
				var hit:Dictionary=g.aim_hit(s)
				if not g.reachable_hit(hit) or hit.collider.get_parent().name!=row[0] or g.player.position.distance_to(hit.position)>39.35:continue
				return s
	return Vector2.INF
func sweep(g,a:Vector3,b:Vector3)->String:
	var q:=PhysicsTestMotionParameters3D.new();q.from=Transform3D(Basis.IDENTITY,a);q.motion=b-a;q.margin=.003
	var h:=PhysicsTestMotionResult3D.new()
	if not PhysicsServer3D.body_test_motion(g.player.get_rid(),q,h):return ""
	return h.get_collider().get_parent().name
func rung_physical(g)->bool:
	var mid:Vector3=g.rung_position()+Vector3.UP*.90
	return sweep(g,mid+Vector3(1.28,.06,3.),mid+Vector3(.76,-.05,-3.))=="SurveyLadder"
func geometry(g)->bool:
	var fixed:Array=g.ENTRY+g.RIM+g.HOME+g.SIGNAL+[g.BACKUP]
	var mesh_count:=0
	for child:Node in g.get_children():
		if child is not MeshInstance3D or not child.has_node("Contact"):continue
		var sh=child.get_node("Contact").get_child(0).shape
		if not sh is ConcavePolygonShape3D or sh.get_faces().size()!=child.mesh.get_faces().size():return false
		mesh_count+=1
	for r:Array in fixed:
		var m=g.get_node_or_null(r[0]);if not m or not m.get_node("Contact").get_child(0).shape is ConcavePolygonShape3D:return false
	var origin:=Vector3(59,2,-127)
	for d:Vector3 in [Vector3.DOWN,Vector3.UP,Vector3.LEFT,Vector3.RIGHT,Vector3.BACK,Vector3.FORWARD,Vector3(.41,.11,-.88).normalized()]:
		if g.surface_hit(origin,origin+d*600.,1|g.L).is_empty():return false
	if g.get_node("DaylightLedge/Contact").is_in_group("finish_pad")==false:return false
	if g.tapes.size()!=2 or g.pulse.size()!=7:return false
	var c:Vector3=g.Art.C;var floor_y:float=g.Art.shell_y(c,false);var roof_y:float=g.Art.shell_y(c,true)
	var rim:Vector3=g.Art.vertex(0.,1.,false);rim.y=2.
	var first:Vector3=g.ENTRY[0][1]
	var probes:Array=[
		["DryLimestoneBed",Vector3(c.x,floor_y+6,c.z),Vector3(c.x+1.3,floor_y-5,c.z-.6)],
		["KarstCeiling",Vector3(c.x,roof_y-6,c.z),Vector3(c.x-1.1,roof_y+6,c.z+.3)],
		["FoldedLimestoneWalls",rim-Vector3.RIGHT*24,rim+Vector3.RIGHT*4],
		["DaylightLedge",g.PAPER+Vector3(0,5,-3),g.PAPER+Vector3(1.,-10.,-2.4)],
		["SleevesAndBuriedPins",first+Vector3(0,4.8,3),first+Vector3(.24,4.5,-3.)],
		["CaveOrganDrops",first+Vector3(.2,10.,3),first+Vector3(-.18,10.7,-3.)],
		["AntiphonStoneOrgan",Vector3(59,g.Art.shell_y(Vector3(59,0,-229),false)+9.,-211),Vector3(59.6,g.Art.shell_y(Vector3(59,0,-229),false)+10.,-231)],
	]
	for pr:Array in probes:
		var found:=sweep(g,pr[1],pr[2]);if found!=pr[0]:print("Echo physical sweep expected ",pr[0]," got ",found);return false
	if not rung_physical(g):return false
	print("Echo geometry: ",mesh_count," drawn mesh/solid pairs, ",fixed.size()," suspended catches, 7 closure rays and 8 real rider-shape sweeps")
	return true
func run():
	var args:=OS.get_cmdline_user_args()
	var miss:bool="--miss" in args;var rescue:bool="--fallback" in args
	var opt:bool="--feature" in args or miss or rescue;var early:bool="--early" in args;var late:bool="--late" in args
	var trace:bool="--trace" in args
	root.size=Vector2i(375,667) if "--compact" in args else Vector2i(390,844)
	capture=OS.get_environment("TS_ECHO_FRAMES")
	if not capture.is_empty() and DisplayServer.get_name()!="headless":RenderingServer.render_loop_enabled=false
	if not preload("res://tests/course_prototype_fixture.gd").unlock_for_replay(self,key()):quit(1);return
	remove_meta("launch_selected_level");change_scene_to_file("res://GiantBathroom.tscn");await scene_changed
	for tick in 6:await process_frame
	var open:Button=current_scene.menu.find_child(key()+"CourseButton",true,false)
	if not open or open.disabled:fail("Echo course campaign slot missing");return
	current_scene.menu.scroller.ensure_control_visible(open)
	for tick in 5:await process_frame
	click(open.get_global_rect().get_center())
	for tick in 120:
		await process_frame
		if current_scene and current_scene.level_key()==key():break
	var g=current_scene
	if not g or g.level_key()!=key():fail("Echo could not launch from album");return
	for tick in 665:
		await physics_frame
		if g.mode=="ready":break
	if g.mode!="ready":fail("Echo no ready card");return
	click(g.button.get_global_rect().get_center())
	for tick in 5:await physics_frame
	if g.mode!="play" or not g.waiting_for_first_shot or g.player.position.distance_to(g.spawn_point)>.01 or not geometry(g):fail("Echo start or geometry failed");return
	var route:Array=g.ENTRY.duplicate()
	if rescue:route+=[g.SIGNAL[0],g.SIGNAL[1],g.BACKUP,g.SIGNAL[3]]
	elif opt:route+=g.SIGNAL
	else:route+=g.RIM
	route+=g.HOME
	var n:=0;var air:=0;var longest:=0;var reach:=0.;var dist:=0.;var center_cross:=0;var pose_cross:=0;var eye:=0;var off:=0
	var failed_tap:=false;var fork:=0;var return_visible:=0;var up:=0.;var lo:=INF;var hi:=-INF
	var s0:Vector3=g.player.position;var skull0:Vector3=g.silhouette.head.global_position;var hip0:Vector3=g.silhouette.body.global_position
	var rung0:Vector3=g.rung_position()
	var alt_index:int=g.ENTRY.size()
	for t in 4200:
		await physics_frame
		var pos:Vector3=g.player.position;var v:Vector3=g.player.velocity;var skull:Vector3=g.silhouette.head.global_position;var hip:Vector3=g.silhouette.body.global_position
		dist+=s0.distance_to(pos);lo=minf(lo,pos.y);hi=maxf(hi,pos.y)
		if n>0 and g.mode=="play" and not g.roll_secured:
			for seg:Array in [[s0,pos,0],[skull0,skull,1],[hip0,hip,1]]:
				var w:float=seg[0].distance_to(seg[1]);if w<.015 or w>3.2:continue
				var h:Dictionary=g.surface_hit(seg[0],seg[1],1|g.L)
				if h.is_empty():continue
				if seg[2]==0:center_cross+=1
				else:pose_cross+=1
				print("Echo crossing ",seg[2]," ",h.collider.get_parent().name," ",t," ",h.position)
			var at:Vector2=g.camera.unproject_position(hip);var obstruction:Dictionary=g.surface_hit(g.camera.position,hip,1|g.L)
			if not obstruction.is_empty() and obstruction.position.distance_to(hip)>.8:eye+=1
			if g.camera.is_position_behind(hip) or not root.get_visible_rect().has_point(at):off+=1
		s0=pos;skull0=skull;hip0=hip
		if n in [alt_index-1,alt_index] and shot_point(g,g.SIGNAL[0]).is_finite() and shot_point(g,g.RIM[0]).is_finite():fork+=1
		if g.echo_elapsed>0 and g.echo_elapsed<g.RETURN_BEAT:
			var visible:=false
			for witness:MeshInstance3D in g.pulse:
				if (witness.material_override as StandardMaterial3D).emission_energy_multiplier<.24:continue
				if g.camera.is_position_in_frustum(witness.global_position):visible=true
			if visible:return_visible+=1
		if trace and n==alt_index+1 and not g.attached and t%25==0:
			var mid:Vector3=g.SIGNAL[1][1];var at:Vector2=g.camera.unproject_position(mid);var h:Dictionary=g.aim_hit(at);print("answer debug ",n," ",at," ",g.camera.is_position_in_frustum(mid)," ",g.player.position.distance_to(mid)," aim ",h.collider.get_parent().name if not h.is_empty() else "none"," ready ",g.echo_elapsed)
		if t%32==0 and trace:print("echo t",t," n",n," pos",pos," v",v)
		if n in [2,5,8,10,13,18] and g.attached and g.shot_time>.31:photo("gallery_%02d"%n)
		if return_visible==6:photo("call_travelling")
		if g.rung_count==1 and g.attached and g.shot_time>.29:photo("ladder")
		up=maxf(up,rung0.distance_to(g.rung_position()))
		if g.roll_secured:
			for k in 180:
				await physics_frame
				if g.menu.page=="Victory":break
			var good:bool=g.menu.page=="Victory" and n==route.size() and not miss and dist>450. and hi-lo>18. and reach<=39.36 and fork>=4 and center_cross==0 and pose_cross==0 and eye==0 and off==0
			if opt:good=good and g.call_count==1 and g.answer_count==1 and up>13.1 and return_visible>=5 and rung_physical(g) and (failed_tap and g.rescue_count==1 and g.rung_count==0 if rescue else g.rung_count==1)
			else:good=good and g.call_count==0 and not g.answered and up<.01
			print("Echo Cavern ",args," ",root.size,": ",g.menu.page," %.2fs / %d catches / %.1fm ridden / %.1fm designed; range %.2fm; %.2fs longest free; altitudes %.2f..%.2f; fork visible frames %d, echo frames %d, lowering %.1fm, call/answer/rung/rescue %d/%d/%d/%d; center/head/eye/framing %d/%d/%d/%d; pass %s"%[g.race_seconds,n,dist,g.route_length,reach,longest/60.,lo,hi,fork,return_visible,up,g.call_count,g.answer_count,g.rung_count,g.rescue_count,center_cross,pose_cross,eye,off,good])
			await stop_game(g,good);return
		if g.mode!="play":
			if miss and g.mode=="crash":
				for k in 250:
					await physics_frame
					if g.menu.page=="Wipeout":break
				var retry:Button
				for b:Button in g.menu.find_children("*","Button",true,false):
					if b.text=="Try again":retry=b;break
				if not retry or not g.answered or not failed_tap:fail("Echo missing genuine echo-miss/retry");return
				g.menu.scroller.ensure_control_visible(retry)
				for k in 4:await process_frame
				click(retry.get_global_rect().get_center())
				for k in 5:await physics_frame
				var clean:bool=g.mode=="play" and g.waiting_for_first_shot and not g.answered and g.echo_elapsed<0 and g.rung_position().distance_to(rung0)<.005 and g.ladder_body.collision_layer==g.L
				print("Echo real missed rung → cavern floor → Wipeout → Retry; reset ",clean)
				await stop_game(g,clean);return
			fail("Echo "+g.mode+" at catch "+str(n)+" "+str(pos));return
		if g.attached:
			var j:=n-1;var here:=flat(route[j][1]);var next:=flat(route[n][1] if n<route.size() else g.goal);var before:=flat(route[j-1][1] if j else g.spawn_point)
			var inc:=before.direction_to(here);var out:=here.direction_to(next);var adv:float=(flat(pos)-here).dot(inc)
			var w:=flat(pos).direction_to(here+out*maxf(4.,adv+14.))
			var steer:=clampf((w*maxf(12.,flat(v).length())-flat(v)).dot(g.steering_right())*6.,-78,78)
			drag(Vector2(g.touch_start+steer,g.touch_height+(54. if j==0 else 65.)))
			var threshold:=.90 if j==0 else 5.0
			if early and j in [3,5,12]:threshold-=1.15
			var rel:bool=(flat(pos)-flat(g.anchor)).dot(inc.lerp(out,.56).normalized())>=threshold
			if n==route.size():rel=finish_arc(g)
			if rel or g.shot_time>4.35:
				touch(Vector2.ZERO,false);air=0
				if trace:print("release ",route[j][0]," ",pos," v ",v)
		elif n<route.size():
			air+=int(n>0);longest=maxi(longest,air)
			if n==alt_index+2 and (miss or rescue) and not failed_tap:
				var real:=shot_point(g,g.SIGNAL[2])
				if real.is_finite():failed_tap=near_miss(g,real)
				if not failed_tap:continue
			if n==alt_index+2 and miss:continue
			if late and n in [3,alt_index+2] and air<8:continue
			var point:=shot_point(g,route[n]);if not point.is_finite():continue
			touch(point,true)
			if g.attached:
				if trace:print("catch ",route[n][0]," pos=",pos," anchor=",g.anchor)
				n+=1;reach=maxf(reach,g.length_now)
			else:touch(Vector2.ZERO,false)
	fail("Echo timed out")
