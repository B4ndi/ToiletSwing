extends RefCounted
## Open-sided grip sections. Each rendered piece IS its collision volume;
## the hollow part isn't an invisible blocker or a false plunger target.
## Keep the one parent body so a plunger already holding the fixture follows
## exactly the same receiver. Bounds use part-local, axis-aligned metres.
static func build(grip: MeshInstance3D, sections: Array) -> void:
	var body := grip.get_child(0) as StaticBody3D
	for old in body.get_children():
		if old is CollisionShape3D: old.free()
	var volume := SurfaceTool.new()
	volume.begin(Mesh.PRIMITIVE_TRIANGLES)
	for section: Array in sections:
		var low: Vector3=section[0]
		var high: Vector3=section[1]
		var center := (high+low)*0.5
		var extents := high-low
		var piece := BoxMesh.new()
		piece.size = extents
		volume.append_from(piece,0,Transform3D(Basis.IDENTITY,center))
		var solid := BoxShape3D.new()
		solid.size=extents
		var collider := CollisionShape3D.new()
		collider.shape=solid
		collider.position=center
		body.add_child(collider)
	grip.mesh=volume.commit()
