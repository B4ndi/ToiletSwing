extends SceneTree
## Test collision at representative newly visible boundaries, not just metadata.
var failures := 0

func _initialize(): call_deferred("run")

func expect(check: bool, why: String):
	if check: return
	failures += 1
	push_error(why)

func crossing(g: Node3D, body: StaticBody3D, start: Vector3, end: Vector3) -> Dictionary:
	var ray := PhysicsRayQueryParameters3D.create(start,end,body.collision_layer,[g.player.get_rid()])
	ray.hit_back_faces = true
	return g.get_world_3d().direct_space_state.intersect_ray(ray)

func run():
	root.size = Vector2i(390,844)
	for spec: Array in [
		["Hotel","SolidSuiteWing"],
		["Baggage","ClaimConnectorGlassWall"],
		["Sewer","SolidOutfallBackWall"],
	]:
		change_scene_to_file("res://expansion/"+spec[0]+".tscn")
		await scene_changed
		await physics_frame
		var g := current_scene
		var target := g.find_child(spec[1],true,false)
		var body := target as StaticBody3D
		if body == null and target != null: body = target.get_child(0) as StaticBody3D
		expect(body != null,spec[0]+": named solid body not found")
		if body == null: continue
		expect((g.player.collision_mask & body.collision_layer) != 0,spec[0]+": rider can ignore its wall")
		var shape := body.get_child(0) as CollisionShape3D
		var half_width: float = shape.shape.size.x * 0.5
		var normal: Vector3 = body.global_basis.x.normalized()
		# The outfall wall presents its face along Z. Drop at its center length,
		# not at a side jamb that could legitimately be hit first.
		if spec[0] == "Sewer":
			half_width = shape.shape.size.z * 0.5
			normal = body.global_basis.z.normalized()
		var center := shape.global_position
		var hit := crossing(g,body,center+normal*(half_width+0.55),center-normal*(half_width+0.3))
		expect(not hit.is_empty() and hit.collider==body,spec[0]+": visible wall has no near-face collision")
		print("Venue boundary ",spec[0],": ",hit.get("position",Vector3.INF))
	var g := current_scene
	var channel := g.find_child("SolidContactFlowChannel",true,false) as MeshInstance3D
	expect(channel != null,"Flowing channel is missing")
	if channel != null:
		var liquid := channel.get_child(0) as StaticBody3D
		var verts: PackedVector3Array = channel.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
		var i := 3 * floori(float(verts.size())/9.0)
		var middle := (verts[i]+verts[i+1]+verts[i+2])/3.0
		var water_hit := crossing(g,liquid,middle+Vector3.UP*1.2,middle-Vector3.UP*0.4)
		expect(not water_hit.is_empty() and water_hit.collider==liquid and liquid.is_in_group("water"),"Visible channel was not a liquid impact surface")
		expect((g.player.collision_mask & liquid.collision_layer) != 0,"Player can pass through visible channel")
		print("Water ray ",water_hit.get("position",Vector3.INF))
	quit(int(failures>0))
