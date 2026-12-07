extends SceneTree
## Off-line rider-mask ray checks of visible, load-bearing pieces. Route replays
## exercise input/range/timing separately; this verifies what happens off the tape.
var failures:=0
var checks:=0
func _initialize():call_deferred("run")
func expect(ok:bool,note:String):
	checks+=1
	if ok:return
	failures+=1;push_error(note)
func ray(g,a:Vector3,b:Vector3,mask:=0)->Dictionary:
	var q:=PhysicsRayQueryParameters3D.create(a,b,int(g.player.collision_mask if mask==0 else mask),[g.player.get_rid()])
	q.hit_back_faces=true
	return g.get_world_3d().direct_space_state.intersect_ray(q)
func has_owner(g,a:Vector3,b:Vector3,node_name:String)->void:
	var hit:=ray(g,a,b)
	var path:="" if hit.is_empty() else str(g.get_path_to(hit.collider))
	expect(node_name in path,"%s: expected %s from %s to %s; got %s"%[g.name,node_name,a,b,path])
func run():
	for name_:String in ["RecordShop","MailTrain","Backstage","RainyRooftops","SushiBar","RadioArray"]:
		change_scene_to_file("res://expansion/"+name_+".tscn");await scene_changed;await physics_frame
		var g=current_scene
		match name_:
			"RecordShop":
				var p:=Vector3(64,15,-173.5)
				has_owner(g,p+Vector3.BACK*3,p+Vector3.FORWARD*3,"VuMeterCase/FurnitureCollision")
				expect(ray(g,p+Vector3.BACK*3,p+Vector3.FORWARD*3,1).is_empty(),"Meter must stop rider, not become a rope target")
				var last:Vector3=g.PAPER+Vector3(0,-4.2,-3.15)
				has_owner(g,last+Vector3.RIGHT*3+Vector3.UP,last+Vector3.RIGHT*3-Vector3.UP*.5,"LastPressingsCounter/FurnitureCollision")
				has_owner(g,last+Vector3.RIGHT*3.9-Vector3.UP*2.30,last+Vector3.RIGHT*3.9-Vector3.UP*1.2,"LastPressingsCounter/FurnitureCollision")
				has_owner(g,Vector3(12,-3,-245),Vector3(12,-3,-269),"RecordBinsSleevesAndTonearms/FurnitureCollision")
			"MailTrain":
				var jib:Vector3=g.van.to_global(Vector3.ZERO)
				has_owner(g,jib+Vector3.UP*2,jib-Vector3.UP*2,"PostalRoofJib/RealSurface")
				expect(g.letter.get_node("RealSurface").collision_layer & g.player.collision_mask!=0 and g.arrived.get_node("RealSurface").collision_layer==0,"Only the currently visible pouch occupies the world")
				var d:Vector3=(g.PAPER-g.ROWS[-1][1])*Vector3(1,0,1);d=d.normalized()
				var cross_:=d.cross(Vector3.UP)
				var post:Vector3=g.PAPER+d*3.2+cross_*8.25;post.y=-7
				has_owner(g,post+d,post-d,"SignalArmsAndDepots/RealSurface")
				var station:Vector3=g.PAPER+Vector3(-14,-12,-13)
				var pose:=Basis(Vector3.UP,.83)
				var stile:=station+pose*Vector3(17.*1.12*.5-.9,-9,12.*1.12*.5-.65)
				has_owner(g,stile-pose.x*1.2,stile+pose.x*1.2,"SignalArmsAndDepots/RealSurface")
			"Backstage":
				var rope:=Vector3(-22.+9*.45,35.,-42.)
				has_owner(g,rope-Vector3.BACK,rope+Vector3.BACK,"StageHouseAndFlyGallery/ClosedStageSurfaces")
			"RainyRooftops":
				var z:=Vector3(-.37,0,.929).normalized();var x:=Vector3(z.z,0,-z.x)
				var a:Vector3=g.PAPER+z*5.24+x*3.-Vector3.UP*10.7
				var b:Vector3=g.PAPER-z*3.25+x*3.-Vector3.UP*5.69
				var bracket:Vector3=a.lerp(b,.48)
				has_owner(g,bracket+x*1.2,bracket-x*1.2,"CrescentCourtyard/WorkingSurface")
			"SushiBar":
				var old_head:=Vector3(-4.11142,17.91492,-49.39434)
				expect(ray(g,old_head-Vector3.BACK,old_head+Vector3.BACK).is_empty(),"FirstOrder curl still occupies the old head path at 2.600s")
				var rod:=Vector3(0,71.40,-24)
				has_owner(g,rod-Vector3.RIGHT*.55,rod+Vector3.RIGHT*.55,"CurvedOmakaseCounter")
				var arm=g.sleeve
				var side:Vector3=arm.global_basis.x.normalized()
				has_owner(g,arm.global_position+side*7.,arm.global_position-side*7.,"ServingSleeve")
			"RadioArray":
				var leg:Vector3=g.PAPER-Vector3.UP*6.75
				has_owner(g,leg-Vector3.RIGHT*1.9,leg+Vector3.RIGHT*1.9,"FMControlRoom/SolidAerial")
	print("Tour 25–30 solid contact: ",checks-failures,"/",checks)
	quit(int(failures>0))
