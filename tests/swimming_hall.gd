extends SceneTree

func _initialize(): call_deferred("run")

func run():
	change_scene_to_file(ProjectSettings.get_setting("application/run/main_scene"))
	await scene_changed
	await physics_frame
	var hall = current_scene
	hall.ready_to_swing()
	hall.begin()
	var target := Vector3(0,6.57,105)
	var point: Vector2 = hall.camera.unproject_position(target)
	hall.pointer_down(point,0)
	var caught: bool = hall.attached and hall.anchor.distance_to(target)<1
	hall.pointer_move(point+Vector2(60,60),0)
	var controlled: bool = hall.steer>0.5 and hall.reel>0.5
	hall.pointer_up(0,false)
	var passed: bool = caught and controlled and not hall.attached and hall.get_node("Roof").mesh.size.z==240
	print("Touch, steer, reel, release and hall length: ",passed)
	quit(0 if passed else 1)
