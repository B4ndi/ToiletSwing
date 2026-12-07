extends SceneTree
## Real rider-body sweep against dry ground, wet ground and its water plane.
## Test visible/physical agreement and load-bearing junctions, not just bounds.
const Art:=preload("res://expansion/SaltFlatsArt.gd")
var checks:=0
var bad:=0
func _initialize():call_deferred("go")
func check(ok:bool,msg:String):
	checks+=1
	if not ok:bad+=1;push_error("Salt Flats contact: "+msg)
func sky_ray(g,p:Vector2):
	var eye:=Vector3(p.x,90.,p.y)
	return g.surface_hit(eye,eye-Vector3.UP*135.,1|g.WATER_LAYER)
func tilt_contact(g,p:Vector2,h:float,kind:String):
	var a:=Vector3(p.x-1.2,h+3.8,p.y+1.);var b:=Vector3(p.x+1.2,h-3.6,p.y-1.)
	var hit:=KinematicCollision3D.new()
	var ok:bool=g.player.test_move(Transform3D(Basis.IDENTITY,a),b-a,hit,.001)
	check(ok and hit.get_collider().is_in_group(kind),"diagonal capsule sweep "+str(p)+" -> "+kind)
func go():
	change_scene_to_file("res://expansion/SaltFlats.tscn");await scene_changed;await physics_frame
	var g=current_scene
	var n:MeshInstance3D=g.get_node("ContinuousSaltBed");var triangles:=n.mesh.generate_triangle_mesh()
	var wet:=0;var dry:=0
	for j in range(1,17):
		for i in range(1,9):
			var p:=Vector2(-161.+29.7*i+1.11*j,-49.-45.2*j)
			var hit:Dictionary=sky_ray(g,p)
			if hit.is_empty():check(false,"gap in enclosed terrain "+str(p));continue
			var h:float=Art.bed_surface(p)
			var face:Dictionary=triangles.intersect_segment(Vector3(p.x,99.,p.y),Vector3(p.x,-100.,p.y))
			check(not face.is_empty() and absf(face.position.y-h)<.035,"rendered ground interpolates at "+str(p))
			if absf(h-g.WATER)<1.3:continue
			if h<g.WATER and hit.collider.is_in_group("water"):
				wet+=1
				check(absf(hit.position.y-g.WATER)<.035,"wet surface contact below visible water")
				if wet<=10:tilt_contact(g,p,g.WATER,"water")
			elif h>g.WATER and hit.collider==n.get_node("Surface"):
				dry+=1
				check(absf(hit.position.y-h)<.035,"dry collision differs from clean surface")
				if dry<=10:tilt_contact(g,p,h,"break_floor")
			elif hit.collider==n.get_node("Surface") or hit.collider.is_in_group("water"):
				check(false,"a colored pan does not match the actual shoreline")
	check(wet>=20 and dry>=20 and g.water_pans.size()>=8,"expected samples of both sides of the pond shore")
	var scaffold:TriangleMesh=g.get_node("PumpAndBrineLineFoundations").mesh.generate_triangle_mesh()
	for lane:Array in [g.ENTRY,g.CUT,g.RIM,g.HOME]:
		for row:Array in lane:
			if row[3]=="crust":continue
			var c:Vector3=row[1];var fixture:MeshInstance3D=g.get_node(row[0])
			check(fixture.get_node("Surface").is_in_group("fixture") and fixture.position==c,"wrong physical "+row[0])
			var r:=scaffold.intersect_segment(c+Vector3(-2.,3.08,0),c+Vector3(2.,3.08,0))
			check(not r.is_empty(),"instrument has no real hanging wire: "+row[0])
			# There must be actual material where the wire ends or crosses the
			# upper part of the grip, not merely an AABB fallback.
			var joint:TriangleMesh=fixture.mesh.generate_triangle_mesh()
			var jhit:=joint.intersect_segment(Vector3(0,4.30,0),Vector3(0,-1.4,0))
			check(not jhit.is_empty(),"grip does not meet its load-bearing wire: "+row[0])
	var tip:MeshInstance3D=g.crust.get_node("BreakawayLip")
	var origin:Vector3=g.tip_position();var a:=origin+Vector3.UP*3.
	var first:Dictionary=g.surface_hit(a,origin-Vector3.UP*4.,1)
	check(not first.is_empty() and first.collider==tip.get_node("Surface"),"cantilever not a physical solid")
	g.tipped=true;g.lean=.94;g.calved=true;g.drop_age=1.73;g._apply_crust()
	for t in 4:await physics_frame
	check(g.surface_hit(a,origin-Vector3.UP*4.,1).is_empty(),"ghost collision where shelf fell")
	var final_tip:Vector3=g.tip_position();var world_hit:Dictionary=g.surface_hit(final_tip+Vector3.UP*4.,final_tip-Vector3.UP*6.,1)
	check(not world_hit.is_empty() and world_hit.collider==tip.get_node("Surface"),"settled shelf no longer physical")
	var min_clear:=INF
	for v:Vector3 in tip.mesh.get_faces():
		var loc:=tip.to_global(v)
		min_clear=minf(min_clear,loc.y-Art.bed_surface(Vector2(loc.x,loc.z)))
	check(min_clear>=-.055 and min_clear<.24,"resting shelf must actually rest above the precise bed: "+str(min_clear))
	print("SALT CONTACT ",checks-bad,"/",checks,", ",wet," water, ",dry," dry comparisons, closed buttress/pivot. Min settled shelf to bed ",min_clear,"m.")
	quit(int(bad>0))
