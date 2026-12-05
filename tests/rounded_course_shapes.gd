extends SceneTree
## The change must be in world geometry, not just a painted minimap.
var problems: Array[String] = []

func _initialize(): call_deferred("run")

func check(ok: bool, why: String):
	if not ok: problems.append(why)

func visit(path: String) -> Node:
	change_scene_to_file("res://%s.tscn" % path)
	await scene_changed
	await physics_frame
	return current_scene

func ray(scene: Node3D, a: Vector3, b: Vector3) -> Dictionary:
	return scene.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(a,b,1))

func run():
	var park := await visit("WaterPark") as Node3D
	var terrace := park.get_node("Rounded launch terrace") as MeshInstance3D
	var center := ray(park, Vector3(0,5,4), Vector3(0,3,4))
	var corner := ray(park, Vector3(14,5,12), Vector3(14,3,12))
	check(not center.is_empty() and center.collider.get_parent() == terrace, "Water Park rounded deck lost its playable center")
	check(corner.is_empty(), "Water Park round launch still has an invisible rectangular corner")
	check(park.find_children("Slide tower curved deck*", "MeshInstance3D", true, false).size() == 3,
		"Water Park tower must have three curved levels")
	check(park.find_children("Scalloped splash pond*", "MeshInstance3D", true, false).size() == 6,
		"Water Park side pools lost their layered shape")

	var yard := await visit("CraneYard") as Node3D
	for side in ["West", "East"]:
		var bank := yard.get_node(side + " retaining bank") as MeshInstance3D
		check(bank.mesh.get_faces().size() > 500, side + " quay is still using coarse straight sections")
		check(bank.get_child(0).get_child(0).shape.get_faces() == bank.mesh.get_faces(),
			side + " quay art and collision have different faces")

	var ship := await visit("CruiseShip") as Node3D
	var hull := ship.find_children("Swept hull band*", "MeshInstance3D", false, false)
	check(hull.size() == 3, "Cruise Ship hull stripes should each be one continuous surface")
	if not hull.is_empty():
		check(hull[0].mesh.get_faces().size() > 900, "Cruise Ship hull still lacks between-station curvature")
	check(ship.find_children("Rounded passenger block", "MeshInstance3D", false, false).size() == 1,
		"Cruise Ship still has a rectangular passenger block")

	var mall := await visit("ShoppingAtrium") as Node3D
	check(mall.find_children("Arched skylight glazing*", "MeshInstance3D", false, false).size() == 2,
		"Mall is missing arched skylight panes")
	var near := ray(mall, Vector3(28,39,5),Vector3(39,39,5))
	var middle := ray(mall, Vector3(28,39,-82),Vector3(39,39,-82))
	check(not near.is_empty() and not middle.is_empty() and middle.position.x - near.position.x > 4.5,
		"Mall arcade walls must physically flare outward through the atrium")
	for issue in problems: push_error(issue)
	print("Rounded map shapes: %s issue(s)" % problems.size())
	quit(0 if problems.is_empty() else 1)
