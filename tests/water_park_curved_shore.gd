extends SceneTree
## Check authored shoreline collision on both sides of the visible waterline.

const Shore := preload("res://ParkScenery.gd")
var failed := false

func _initialize(): call_deferred("run")
func check(ok: bool, what: String):
	if not ok:
		failed = true
		push_error(what)
func ray_group(game, at: Vector2, group: String) -> bool:
	var from := Vector3(at.x,-11.6,at.y)
	var to := from - Vector3.UP * 9.0
	var q := PhysicsRayQueryParameters3D.create(from,to,game.WATER_LAYER|1)
	var hit: Dictionary = game.get_world_3d().direct_space_state.intersect_ray(q)
	return not hit.is_empty() and hit.collider.is_in_group(group)
func run():
	root.size = Vector2i(390, 844)
	change_scene_to_file("res://WaterPark.tscn")
	await scene_changed
	await physics_frame
	var game := current_scene
	var center := Vector2(120,-145)
	var outline := Shore.pool_outline()
	for idx in [0, 4, 12, 20, 27, 39, 46, 54, 60]:
		var point := outline[idx]
		var inside := Shore.loop_point(point, center, -5.0)
		var bank := Shore.loop_point(point, center, 5.0)
		check(ray_group(game,inside,"water"), "Visible wet shore has no water collider at " + str(inside))
		check(ray_group(game,bank,"break_floor"), "Dry curved bank retains old water at " + str(bank))
	# The new wall is broader at midcourse, while the old southern box
	# cannot block the empty water where the bridge begins.
	var space: PhysicsDirectSpaceState3D = game.get_world_3d().direct_space_state
	var side_ray := PhysicsRayQueryParameters3D.create(Vector3(65,Shore.ISLAND_Y-2,-110),Vector3(92,Shore.ISLAND_Y-2,-110),1)
	var side_hit: Dictionary = space.intersect_ray(side_ray)
	check(not side_hit.is_empty() and side_hit.collider.is_in_group("fixture")
		and side_hit.position.x > 68 and side_hit.position.x < 75, "Rounded island side is missing or still at the old width")
	var old_wall := PhysicsRayQueryParameters3D.create(Vector3(120,7,24),Vector3(120,7,-39),1)
	check(space.intersect_ray(old_wall).is_empty(), "Old rectangular barrier remained at the bridge-side setback")
	var near_edge := Shore.loop_point(outline[16],center,-4)
	game.learned = 2
	game.restart()
	game.waiting_for_first_shot = false
	game.player.position = Vector3(near_edge.x,-12,near_edge.y)
	game.player.velocity = Vector3(0,-21,0)
	for i in 35:
		await physics_frame
		if game.mode == "crash": break
	check(game.mode == "crash" and game.wreck_water.has_volume(),"Rider at newly curved wet edge did not splash")
	game.restart()
	await physics_frame
	check(game.player.position.distance_to(game.spawn_point) < 0.01 and game.waiting_for_first_shot,"Edge crash failed to restart")
	print("Curved shore wet/dry checks across 9 corners, real water wipeout, and restart: ",not failed)
	quit(1 if failed else 0)
