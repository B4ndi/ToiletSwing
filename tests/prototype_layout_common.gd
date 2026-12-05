extends SceneTree
## Checks centerline geometry and old records without synthesizing a swing win.
const Course := preload("res://prototypes/PortaPottyFestival.tscn")
const Progression := preload("res://CourseProgression.gd")
var failures := 0

func check(condition: bool, label: String) -> void:
	if not condition:
		failures += 1
		push_error(label)

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var course := Course.instantiate()
	root.add_child(course)
	course.route_points.clear()
	course.route_distances.clear()
	course.route_length = 0.0
	course.prototype = {
		"key": "festival", "spawn": Vector3.ZERO, "goal": Vector3(100, 9, 0),
		"route_points": [Vector3(0, 1, -56), Vector3(60, 25, -56), Vector3(100, 7, -40)],
	}
	course.configure_route()
	check(course.route_length > 185, "Distance should measure the trip around, not net depth")
	check(course.route_point_at(0).is_equal_approx(Vector3.ZERO), "Route sample starts at start")
	check(course.route_point_at(course.route_length).is_equal_approx(Vector3(100, 9, 0)), "Route sample ends at finish")
	var previous := -1.0
	for waypoint: Vector3 in course.route_points:
		var distance: float = course.route_distance_at(waypoint)
		check(distance > previous, "Progress should continue after turn")
		previous = distance
	var old_data := ConfigFile.new()
	old_data.set_value("festival", "best_ms", 7100)
	old_data.set_value("festival", "best_attempt", 240.0)
	old_data.set_value("player", "coins", 840)
	course.read_course_record(old_data)
	check(course.best_ms == 0 and course.best_attempt == 0, "Smaller layout times cannot be records for the longer course")
	course.write_course_record(old_data)
	check(Progression.cleared_courses(old_data).has("festival"), "Existing unlock should survive an expanded-route wipeout")
	course.best_ms = 17230
	course.best_attempt = 418.0
	course.write_course_record(old_data)
	course.best_ms = 0
	course.best_attempt = 0.0
	course.read_course_record(old_data)
	check(course.best_ms == 17230 and course.best_attempt == 418.0, "Long layout record did not round trip")
	check(old_data.get_value("festival", "best_ms") == 7100, "Historical time was overwritten")
	check(old_data.get_value("player", "coins") == 840, "Coins changed while setting course records")
	var fresh_data := ConfigFile.new()
	course.write_course_record(fresh_data)
	check(Progression.cleared_courses(fresh_data).has("festival"), "New clear should unlock the next course")
	course.queue_free()
	await process_frame
	print("Prototype layout common checks: %d failures" % failures)
	quit(failures)
