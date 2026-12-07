extends RefCounted
## Rider-only backing for the actual faceted scenery in venues 7–12. Grapple
## rays remain on layer 1. Do not pass animated, liquid or particle subtrees:
## they retain the contact behaviour implemented by their individual course.
const LAYER := 1 << 17

static func install(level: Node3D, roots: Array, skip: Array = [], mount: Node3D = null) -> void:
	var chunks := {}
	var cache := {}
	var owner := mount if mount else level
	var inverse := owner.global_transform.affine_inverse()
	for root: Node3D in roots:
		var nodes: Array = [root]
		nodes.append_array(root.find_children("*", "MeshInstance3D", true, false))
		for node: Node in nodes:
			var mesh_node := node as MeshInstance3D
			if not mesh_node or not mesh_node.mesh or not mesh_node.is_visible_in_tree(): continue
			var omitted := false
			for ignore: Node in skip:
				if ignore and (ignore == node or ignore.is_ancestor_of(node)):
					omitted = true
					break
			if omitted: continue
			var mesh := mesh_node.mesh
			var xf := inverse * mesh_node.global_transform
			if not cache.has(mesh):
				cache[mesh] = mesh.get_faces()
			var faces: PackedVector3Array = cache[mesh]
			if faces.is_empty(): continue
			var id := floori((xf * mesh.get_aabb().get_center()).z / 65.0)
			if not chunks.has(id): chunks[id] = PackedVector3Array()
			var transformed: PackedVector3Array = xf * faces
			chunks[id].append_array(transformed)
	if chunks.is_empty(): return
	level.player.collision_mask |= LAYER
	var backing := AnimatableBody3D.new() if mount else StaticBody3D.new()
	if backing is AnimatableBody3D: backing.sync_to_physics = false
	backing.name = "SolidVenueScenery"
	backing.add_to_group("break_floor")
	backing.collision_layer = LAYER
	backing.collision_mask = 0 # live rider only; wrecks keep their stock behaviour
	owner.add_child(backing)
	for id in chunks:
		var shell := ConcavePolygonShape3D.new()
		shell.backface_collision = true
		shell.set_faces(chunks[id])
		var collider := CollisionShape3D.new()
		collider.name = "Section%d" % int(id)
		collider.shape = shell
		backing.add_child(collider)
