extends SceneTree
## Load on an isolated profile. Reports initial static geometry for the first
## twenty courses, including aim-only bodies. Render-only changes should not
## change the ordered fingerprints. Run from the baseline as an external script.
func _initialize():
	call_deferred("run")

func run():
	var progress = load("res://CourseProgression.gd")
	root.size = Vector2i(390,844)
	for item: Dictionary in progress.COURSES.slice(0,20):
		change_scene_to_file(item.scene)
		await scene_changed
		var scene := current_scene
		var items := PackedStringArray()
		for candidate in scene.find_children("*", "StaticBody3D", true, false):
			var body := candidate as StaticBody3D
			var groups := PackedStringArray(body.get_groups())
			groups.sort()
			for node in body.find_children("*", "CollisionShape3D", false, false):
				var shape := node as CollisionShape3D
				var kind := shape.shape.get_class()
				var data := ""
				if shape.shape is BoxShape3D: data = str(shape.shape.size)
				if shape.shape is SphereShape3D: data = str(shape.shape.radius)
				if shape.shape is CylinderShape3D or shape.shape is CapsuleShape3D:
					data = "%s:%s" % [shape.shape.radius, shape.shape.height]
				if shape.shape is ConvexPolygonShape3D: data = str(var_to_bytes(shape.shape.points).hex_encode().sha256_text())
				if shape.shape is ConcavePolygonShape3D: data = str(var_to_bytes(shape.shape.get_faces()).hex_encode().sha256_text())
				items.append("%s/%s/%s/%s/%s/%s/%s" % [body.collision_layer,body.collision_mask,groups, shape.global_transform, kind, data, shape.disabled])
		items.sort()
		print("COLLISION ", item.key, " ", items.size(), " ", "\n".join(items).sha256_text())
	quit()
