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

func ray(scene: Node3D, a: Vector3, b: Vector3, mask := 1) -> Dictionary:
	return scene.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(a,b,mask))

func run():
	var park := await visit("WaterPark") as Node3D
	var terrace := park.get_node("Rounded launch terrace") as MeshInstance3D
	var center := ray(park, Vector3(0,5,4), Vector3(0,3,4))
	var corner := ray(park, Vector3(14,5,12), Vector3(14,3,12))
	check(not center.is_empty() and center.collider.get_parent() == terrace, "Water Park rounded deck lost its playable center")
	check(corner.is_empty(), "Water Park round launch still has an invisible rectangular corner")
	check(park.find_children("Slide tower curved deck*", "MeshInstance3D", true, false).size() == 3,
		"Water Park tower must have three curved levels")
	var ponds:=park.find_children("Scalloped splash pond*","MeshInstance3D",true,false)
	check(ponds.size()==2 and park.find_children("Splash pond lip*","MeshInstance3D",true,false).size()==2,
		"Both side pools need a distinct scalloped solid coping and a single actual water surface")
	for pond:MeshInstance3D in ponds:
		var p:=pond.global_position
		var contact:=ray(park,p+Vector3.UP,p-Vector3.UP,1|park.WATER_LAYER)
		var rim_at:=p+Vector3(0,0,-25.65)
		var rim:=ray(park,rim_at+Vector3.UP,rim_at-Vector3.UP,1|park.WATER_LAYER)
		check(not contact.is_empty() and contact.collider.is_in_group("water") and is_equal_approx(contact.position.y,p.y),
			"Scalloped water layer must be water on contact, not painted dry ground")
		check(not rim.is_empty() and rim.collider.is_in_group("fixture") and rim.collider.get_parent().name.begins_with("Splash pond lip"),
			"Pond water extended through its solid visible lip")

	var yard := await visit("CraneYard") as Node3D
	for side in ["West", "East"]:
		var bank := yard.get_node(side + " retaining bank") as MeshInstance3D
		check(bank.mesh.get_faces().size() > 500, side + " quay is still using coarse straight sections")
		check(bank.get_child(0).get_child(0).shape.get_faces() == bank.mesh.get_faces(),
			side + " quay art and collision have different faces")

	var ship := await visit("CruiseShip") as Node3D
	var hull := ship.find_children("Continuous hull belt*", "MeshInstance3D", true, false)
	check(hull.size() == 3, "Cruise Ship hull stripes should each be one continuous surface")
	if not hull.is_empty():
		check(hull[0].mesh.get_faces().size() > 900, "Cruise Ship hull still lacks between-station curvature")
	check(ship.find_children("Passenger deck*", "MeshInstance3D", true, false).size() == 5,
		"Cruise Ship is missing stacked rounded passenger decks")

	var liner := preload("res://CruiseLiner.gd")
	var model := ship.get_node("SS Royal Flush")
	var solid_deck := ray(ship,Vector3(40,4,-352),Vector3(40,-16,-352),liner.SHIP_CONTACT_LAYER)
	var port_gap := ray(ship,Vector3(-24,4,-345),Vector3(-24,-16,-345),liner.SHIP_CONTACT_LAYER)
	var false_aim := ray(ship,Vector3(40,4,-352),Vector3(40,-16,-352))
	check(model.find_children("Enclosed lifeboat*", "MeshInstance3D", true, false).size() == 16
		and model.has_node("Forward bridge"), "Cruise liner needs a forward bridge and its mounted tenders")
	check(not solid_deck.is_empty() and solid_deck.collider.get_parent().name == "Continuous weather deck"
		and is_equal_approx(solid_deck.position.y,liner.WEATHER_Y), "Weather-deck collision must match the hull")
	check(port_gap.is_empty(), "Ship filled in the exposed gulf")
	check(false_aim.is_empty(), "Cruise scenery introduced a false plunger target")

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
