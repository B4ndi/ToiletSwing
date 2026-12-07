extends RefCounted
## Exact, rider-only contact on fixed course structures. Not a rope/aim layer.
## Opt in structural geometry explicitly; ribbons, steam, flash/score FX,
## liquid rides and moving mechanisms must not acquire stale static shapes.
const LAYER := 1 << 12
static func mesh_surface(game:Node3D, model:MeshInstance3D) -> void:
	if not is_instance_valid(model) or model.mesh==null: return
	var hull := model.mesh.create_trimesh_shape()
	if not hull: return
	hull.backface_collision=true
	var body:=StaticBody3D.new()
	body.name="MaterialContact"; body.collision_layer=LAYER;body.collision_mask=0
	body.add_to_group("break_floor");model.add_child(body)
	var shape:=CollisionShape3D.new();shape.shape=hull;body.add_child(shape)
	game.player.collision_mask |= LAYER

## Batching stores route decor poses in world-space before GPU upload.
## Reading those authored poses works identically in a headless replay.
static func mounted_props(game:Node3D, kit) -> void:
	var source:Dictionary={}
	for key:String in kit.groups:
		var group:Dictionary=kit.groups[key]
		var type:String=group.type
		if not source.has(type):source[type]=kit.silhouette(type).get_faces()
		var template:PackedVector3Array=source[type]
		var out:=PackedVector3Array()
		for pose:Transform3D in group.poses:
			var scale_:=pose.basis.get_scale().abs()
			# Tiny paint strokes, rivets and sign lettering sit on an actual parent.
			if maxf(scale_.x,maxf(scale_.y,scale_.z))<1.0 or minf(scale_.x,minf(scale_.y,scale_.z))<.11:continue
			for v in template:out.append(pose*v)
		if out.is_empty():continue
		var hull:=ConcavePolygonShape3D.new();hull.set_faces(out);hull.backface_collision=true
		var body:=StaticBody3D.new();body.name="FixedProps_"+key
		body.collision_layer=LAYER;body.collision_mask=0;body.add_to_group("break_floor")
		var shape:=CollisionShape3D.new();shape.shape=hull
		body.add_child(shape);kit.world.add_child(body)
	game.player.collision_mask|=LAYER
