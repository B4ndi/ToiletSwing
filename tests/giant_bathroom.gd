extends SceneTree
# Recorded touch inputs: downward drag (pixels) and release distance past each anchor (metres).
const ROUTES := {
	"left": [Vector2i(75, 3), Vector2i(100, 10), Vector2i(50, 8), Vector2i(100, 3), Vector2i(70, 12), Vector2i(95, 0), Vector2i(45, 3), Vector2i(95, 0), Vector2i(35, 10), Vector2i(35, 10)],
	"right": [Vector2i(75, 3), Vector2i(50, 8), Vector2i(50, 8), Vector2i(100, 3), Vector2i(75, 9), Vector2i(85, 2), Vector2i(75, 9), Vector2i(35, 10), Vector2i(35, 10), Vector2i(75, 9)],
	"left_switch": [Vector2i(75, 3), Vector2i(100, 10), Vector2i(50, 8), Vector2i(100, 3), Vector2i(70, 12), Vector2i(90, 4), Vector2i(50, 8), Vector2i(65, 3), Vector2i(65, 3), Vector2i(85, 5)],
	"right_switch": [Vector2i(75, 3), Vector2i(50, 8), Vector2i(50, 8), Vector2i(100, 3), Vector2i(75, 9), Vector2i(90, 4), Vector2i(100, 10), Vector2i(75, 3), Vector2i(65, 3), Vector2i(85, 5)],
}

func _initialize(): call_deferred("run")
func run():
	var args := OS.get_cmdline_user_args()
	var side := -1 if "--left" in args else 1
	root.size=Vector2i(390,844)
	change_scene_to_file(ProjectSettings.get_setting("application/run/main_scene"))
	await scene_changed
	await physics_frame
	var g=current_scene
	g.ready_to_swing()
	g.begin()
	var anchors: Array[Vector3] = []
	for node in get_nodes_in_group("course_anchors"):
		var pos:Vector3=node.position
		var lane := -side if "--switch" in args and pos.z < -160 else side
		if pos.x*lane >= 0: anchors.append(pos+Vector3.DOWN*0.5)
	anchors.sort_custom(func(a,b): return a.z>b.z)
	var route := "left" if side < 0 else "right"
	if "--switch" in args: route += "_switch"
	var inputs: Array = ROUTES[route]
	var grips:=0
	for tick in 3600:
		await physics_frame
		var p:Vector3=g.player.position
		if (p.z < -90 and p.z > -95 and p.x * side <= 0) or (p.z < -410 and p.z > -415 and p.x * (-side if "--switch" in args else side) <= 0):
			push_error("Pilot entered the wrong fork")
			quit(1)
			return
		if g.roll_secured:
			print("WIN grips=",grips," time=",tick/60.0)
			quit(0 if grips == anchors.size() else 1)
			return
		if g.mode=="crash": break
		var next:Vector3=anchors[grips] if grips<anchors.size() else g.goal
		if g.lesson==g.DRAG: g.pointer_move(Vector2(g.touch_start,g.touch_height+20),0)
		elif g.attached:
			var swing: Vector2i = inputs[grips - 1]
			var steer_x := next.x
			if grips == 3 and p.z > -133: steer_x = side * 8
			if grips == 8 and p.z > -485: steer_x = g.anchor.x
			var steer := clampf((steer_x-p.x)*3-g.player.velocity.x*6,-70,70)
			g.pointer_move(Vector2(g.touch_start+steer,g.touch_height+swing.x),0)
			if p.z < g.anchor.z-swing.y or g.shot_time>3.8: g.pointer_up(0,false)
		elif grips<anchors.size():
			var point:Vector2=g.camera.unproject_position(next)
			var hit: Dictionary = g.aim_hit(point)
			if not g.camera.is_position_in_frustum(next) or not g.reachable_hit(hit): continue
			var surface: Node3D = hit.collider.get_parent()
			if surface.is_in_group("course_anchors") and surface.position.distance_to(next) < 1:
				g.pointer_down(point,0)
				if g.attached: grips+=1
				else: g.pointer_up(0,false)
	print("FAIL ",g.mode," ",g.player.position," grips=",grips)
	quit(1)
