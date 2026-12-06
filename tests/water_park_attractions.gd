extends SceneTree
## Verify true visible park geometry, not just colors, shape counts or the HUD.
var fails:=PackedStringArray()

func _initialize():call_deferred("run")

func ck(ok:bool,msg:String):
	if not ok:fails.append(msg)

func cast(g,a:Vector3,b:Vector3,layer:int=1)->Dictionary:
	return g.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(a,b,layer))

func run():
	change_scene_to_file("res://WaterPark.tscn");await scene_changed;await physics_frame
	var g=current_scene
	var s=preload("res://ParkScenery.gd")
	var ids:={}
	var count:=0
	for child in g.get_children():
		if child.has_meta("attraction"):
			count+=1;ids[child.get_meta("attraction")]=true
			var hit=child.get_child(0).get_child(0).shape
			ck(hit is ConcavePolygonShape3D and hit.get_faces()==child.mesh.get_faces(),"Art differs from solid on "+child.name)
			ck(child.get_child(0).collision_layer==1,"Real grasp surface missing on "+child.name)
	ck(count==17 and ids.size()>=8,"Repeated generic park gantries")
	var gap:=cast(g,Vector3(155,27.6,-340),Vector3(155,21.5,-340))
	var grip:=cast(g,Vector3(161,28,-340),Vector3(161,20,-340))
	ck(gap.is_empty() and not grip.is_empty() and grip.collider.get_parent().get_meta("attraction","")=="Rescue Float",
		"The ring hole is not open, or the ring itself isn't solid")
	var deck:=cast(g,Vector3(120,1,10),Vector3(120,-14.5,10))
	ck(not deck.is_empty() and deck.collider.name.begins_with("Timber bridge span"),"Boardwalk is painted above empty water")
	var pier:=cast(g,Vector3(109,-12.4,8.5556),Vector3(119,-12.4,8.5556))
	ck(not pier.is_empty() and pier.collider.name.begins_with("Bridge pier"),"Bridge footing is not solid")
	ck(s.ISLAND_Y+15.0<8.0,"Pool deck must sit near water level")
	var ridge:=g.get_node_or_null("Coastal park headland") as MeshInstance3D
	ck(ridge!=null and ridge.get_child(0).get_child(0).shape.get_faces()==ridge.mesh.get_faces(),
		"Missing solid horizon")
	var well:=cast(g,Vector3(120,80,-110),Vector3(120,3,-110))
	ck(well.is_empty(),"Tower decks close off their own staircase")
	var water:=cast(g,Vector3(-94,-11,-89),Vector3(-94,-16,-89),1|g.WATER_LAYER)
	ck(not water.is_empty() and water.collider.is_in_group("water"),"Side splash pond isn't a real liquid")
	for issue in fails:push_error(issue)
	print("Park: %d true mesh attractions / %d silhouettes; open ring, solid bridge and headland, low island bank and splash pool verified; %d errors"%[count,ids.size(),fails.size()])
	quit(0 if fails.is_empty() else 1)
