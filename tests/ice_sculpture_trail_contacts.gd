extends SceneTree
## Match rendered ice and its real swept physics, including each of the
## brake's moving orientations, snow outside the corridor, and lamp/jib seats.
const Art:=preload("res://expansion/IceSculptureTrailArt.gd")
var checks:=0
var failures:=0

func _initialize():call_deferred("run")
func check(value:bool,what:String):
	checks+=1
	if not value:
		failures+=1;push_error("Ice Sculpture Trail physical contacts: "+what)
func hits_as_rendered(g,thing:MeshInstance3D,a:Vector3,b:Vector3,others:Array[RID]=[])->bool:
	var shape:=thing.mesh.generate_triangle_mesh()
	var ink:=shape.intersect_segment(thing.to_local(a),thing.to_local(b))
	var query:=PhysicsRayQueryParameters3D.create(a,b,1,others+[g.player.get_rid()])
	var real:Dictionary=g.get_world_3d().direct_space_state.intersect_ray(query)
	return not ink.is_empty() and not real.is_empty() and real.collider==thing.get_node("Surface") and real.position.distance_to(thing.to_global(ink.position))<.065

func sweep(g,a:Vector3,b:Vector3,where:MeshInstance3D,tag:String):
	var contact:=KinematicCollision3D.new()
	var hit:bool=g.player.test_move(Transform3D(Basis.IDENTITY,a),b-a,contact,.001)
	check(hit and contact.get_collider()==where.get_node("Surface") and contact.get_travel().length()<(b-a).length()-.035,tag)

func run():
	change_scene_to_file("res://expansion/IceSculptureTrail.tscn");await scene_changed
	for i in 3:await physics_frame
	var g=current_scene
	var terrain:MeshInstance3D=g.get_node("ContinuousSnowbankAndRamps")
	var banks:=terrain.mesh.generate_triangle_mesh()
	var tested:=0
	for i in range(1,13):
		for j in range(1,16):
			var x:=i*21.45-142.3;var z:=j*24.82-391.17
			var y:=Art.ground(x,z)
			var a:=Vector3(x,y+5.7,z);var b:=Vector3(x,y-6.4,z)
			var surface:Dictionary=banks.intersect_segment(a,b)
			check(not surface.is_empty() and absf(surface.position.y-y)<.025,"terrain interpolation, x %.1f z %.1f"%[x,z])
			var physics:Dictionary=g.surface_hit(a,b,1)
			if not physics.is_empty() and physics.collider==terrain.get_node("Surface"):
				check(absf(physics.position.y-y)<.025,"no ghost snow at x %.1f z %.1f"%[x,z])
				if (i*7+j*17)%11==0:
					sweep(g,a,a.lerp(b,1.)+Vector3(-3.0,0,1.6),terrain,"diagonal snow ramp")
				tested+=1
	check(tested>150,"read real hillside and gallery samples")
	var supports:MeshInstance3D=g.get_node("ContinuallySupportedLiftJibs")
	var hanger:=supports.mesh.generate_triangle_mesh()
	for lane:Array in [g.ENTRY,g.RIM,g.CUT,g.HOME]:
		for index in lane.size():
			var r:Array=lane[index];var p:Vector3=r[1];var t:MeshInstance3D=g.get_node(r[0])
			var fixture:=t.mesh.generate_triangle_mesh()
			var weld:=hanger.intersect_segment(p+Vector3(-1.8,2.22,0),p+Vector3(1.8,2.22,0))
			var join_hit:=fixture.intersect_segment(Vector3(0,2.7,0),Vector3(0,.08,0))
			check(not weld.is_empty() and not join_hit.is_empty(),"real yoke and axle overlap for "+r[0])
			check(t.get_node("Surface").is_in_group("fixture"),"grip remains actual physical equipment "+r[0])
	var sculptures:=[["01_ORCAPedestal","IceOrcaLeapingFromWave"],["02_CRANEPedestal","IceCraneWithCarvedWings"],["04_HAREPedestal","IceHareWithRoseEars"]]
	for names:Array in sculptures:
		for n:String in names:
			var art:MeshInstance3D=g.get_node(n)
			check(art.mesh.get_faces().size()>100 and art.get_node("Surface").get_child(0).shape.get_faces().size()==art.mesh.get_faces().size(),"matching sculpture/pedestal "+n)
	check(g.rotors.size()==2,"two separate real openings")
	var initial_angles:Array[float]=[]
	var initial_rids:Array[RID]=[]
	for i in 2:
		var loom:Node3D=g.rotors[i]
		initial_angles.append(loom.rotation.y)
		initial_rids.append(loom.get_child(0).get_node("Surface").get_rid())
	for phase:float in [0.,.28,g.TURN_TIME]:
		g.brake_pressed=phase>0.
		g.aligned_angles=PackedFloat32Array(initial_angles)
		g.brake_age=phase
		g.locked=phase>=g.TURN_TIME
		g._update_loom()
		for tick in 4:await physics_frame
		for i in 2:
			var loom:Node3D=g.rotors[i]
			var ring:MeshInstance3D=loom.get_child(0)
			var from_local:=Vector3(-8.,1.05,g.LOOP_R.x+2.42)
			var to_local:=Vector3(8.,1.05,g.LOOP_R.x+2.42)
			var a:=loom.to_global(from_local);var b:=loom.to_global(to_local)
			check(hits_as_rendered(g,ring,a,b,[initial_rids[1-i]]),"matching turning ring mesh phase %.2f ring %d"%[phase,i])
			# The thin edge stops a real body with an off-axis approach.
			# Exclude the companion hoop from this test by staying on each
			# rim's lateral shoulder rather than passing through the plinth.
			var sole:=Vector3(from_local.x,from_local.y+.38,from_local.z+1.16)
			var hit:=KinematicCollision3D.new()
			var aa:=loom.to_global(sole)
			var bb:=loom.to_global(Vector3(.72,from_local.y-.44,from_local.z-.13))
			check(g.player.test_move(Transform3D(Basis.IDENTITY,aa),bb-aa,hit,.002),"oblique full capsule against ring phase %.2f ring %d"%[phase,i])
	if is_instance_valid(g.brake_signal):
		check(g.brake_signal.get_node("Surface").is_in_group("fixture"),"status lens remains physically backed")
	for i in 2:
		var c:Vector3=g.LOOP_CENTER[i]
		var query:=PhysicsRayQueryParameters3D.create(c-Vector3.RIGHT*6.5,c+Vector3.RIGHT*6.5,1,[g.player.get_rid()])
		check(g.get_world_3d().direct_space_state.intersect_ray(query).is_empty(),"clear indexed opening "+str(i))
	g.reset()
	check(not g.locked and not g.brake_pressed and absf(g.rotors[0].rotation.y-initial_angles[0])<.004,"state and physical pivot restored together")
	print("ICE CONTACTS ",checks-failures,"/",checks," matched constraints; ",tested," direct snow contacts plus diagonal capsule/winter hinge/attachment tests.")
	quit(int(failures>0))
