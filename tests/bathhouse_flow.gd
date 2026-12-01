extends SceneTree

# Run with --headless --fixed-fps 60 --script tests/bathhouse_flow.gd -- --traversal-debug
# Add --shortcut or --recovery to exercise other timings through the same scene.
const MAIN := [
	Vector3(-32,16,7), Vector3(-30,23,-7), Vector3(-20,24,-20), Vector3(-4,27,-25),
	Vector3(12,23,-15), Vector3(27,23,-5), Vector3(34,24,1), Vector3(28,22,18),
	Vector3(21,24,26), Vector3(12.5,17,9), Vector3(23,25,-12), Vector3(22,24.9,-17)
]
const SHORTCUT := [
	Vector3(-32,16,7), Vector3(-30,23,-7), Vector3(-10,21,-2.5), Vector3(-5,21,22),
	Vector3(14,24,26), Vector3(13,17,9), Vector3(20,25,-12), Vector3(22,24.9,-17)
]

func _initialize(): call_deferred("run")

func fail(message: String):
	push_error(message)
	quit(1)

func run():
	change_scene_to_file(ProjectSettings.get_setting("application/run/main_scene"))
	await scene_changed
	current_scene.ready_to_swing()
	current_scene.course_link.pressed.emit()
	await scene_changed
	await physics_frame
	var course = current_scene
	if course.scene_file_path != "res://FoldedBathhouse.tscn":
		fail("Featured course link opened the wrong scene.")
		return
	course.ready_to_swing()
	course.button.pressed.emit()
	var args := OS.get_cmdline_user_args()
	var shortcut := "--shortcut" in args
	var recovery := "--recovery" in args
	var targets := SHORTCUT if shortcut else MAIN
	var release_radius := 6.5 if recovery else (6.0 if shortcut else 3.5)
	var hold_ticks := 66 if recovery or shortcut else 60
	var shots := 0
	var held_ticks := 0
	var previous := Vector3.ZERO
	for tick in range(1300):
		await physics_frame
		var p: Vector3 = course.player.position
		var v: Vector3 = course.player.velocity
		if course.mode != "play":
			if not course.roll_secured or not course.rail_open or shots != targets.size():
				fail("Run ended at %s after %d catches: %s" % [p,shots,course.mode])
				return
			if not shortcut and (course.collapse < 0 or course.burst < 0):
				fail("Guest route missed an authored event.")
				return
			if not shortcut and not recovery and course.floor_contacts != 0:
				fail("Primary flow required an unexpected landing.")
				return
			course.button.pressed.emit()
			if course.mode != "play" or not course.waiting_for_first_shot:
				fail("Free play did not resume inside the archive.")
				return
			print("PASS: archive glass, roll pickup and free play after ",shots," catches in ",tick," ticks.")
			quit()
			return
		if shots == targets.size():
			if course.attached and p.z < -12: course.let_go()
			continue
		var target: Vector3 = targets[shots]
		var heading := Vector2(target.x-p.x,target.z-p.z)
		var to_previous := Vector2(previous.x-p.x,previous.z-p.z)
		if course.attached and held_ticks > 16 and (to_previous.length()<release_radius or held_ticks>hold_ticks):
			course.let_go()
		if not course.attached:
			var desired := atan2(-heading.x,-heading.y)
			var turn := angle_difference(course.chase.yaw,desired)
			if absf(turn)>0.03: course.turn_view(-clampf(turn,-0.35,0.35)/0.010)
			var screen: Vector2 = course.camera.unproject_position(target)
			if not course.camera.is_position_behind(target) and root.get_visible_rect().has_point(screen):
				course.grip(screen,0)
				if course.attached:
					if course.anchor.distance_to(target)>4.5:
						course.release()
					else:
						previous = target
						held_ticks = 0
						shots += 1
		else:
			course.reel = 0.8 if p.y < 12 else 0.2
			var wanted := Vector3(heading.x,0,heading.y).normalized()*14
			course.steer = clampf((wanted-v).dot(course.steering_right())*0.12,-1,1)
		held_ticks += 1
	fail("Traversal timed out at %s after %d catches." % [course.player.position,shots])
