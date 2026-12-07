extends RefCounted
## Exact rider-only contact for the static architecture in these six exhibits.
## No plunger hit layer; an open doorway stays a doorway. Moving fixtures,
## habitat animals, airborne dust, signs and HUD are not baked indiscriminately.
const LAYER := 1 << 8

static func faces(parent: Node3D, data: PackedVector3Array, label: String) -> StaticBody3D:
	if data.is_empty(): return null
	var shape := ConcavePolygonShape3D.new()
	shape.backface_collision = true
	shape.set_faces(data)
	var body := StaticBody3D.new()
	body.name = label
	body.collision_layer = LAYER
	body.collision_mask = 0
	body.add_to_group("break_floor")
	parent.add_child(body, true)
	var holder := CollisionShape3D.new()
	holder.shape = shape
	body.add_child(holder)
	return body

static func mesh(item: MeshInstance3D, label: String):
	if item != null and item.mesh != null:
		faces(item, item.mesh.get_faces(), label)

static func quad(into: PackedVector3Array, a: Vector3,b: Vector3,c: Vector3,d: Vector3):
	into.append_array(PackedVector3Array([a,c,b,a,d,c]))
