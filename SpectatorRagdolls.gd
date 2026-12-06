extends Node3D
## Optional slapstick. The rider never collides with a spectator: a read-only
## swept contact wakes that spectator's ragdoll, not a second kind of obstacle.
## All six pieces share layer zero, see only static scenery, and ignore Shitter.
const MAX_LIVE := 2
const SETTLE_MIN := 2.6
const SETTLE_LIMIT := 10.0
const SEAT_RADIUS := 0.34
const PERSON_RADIUS := 0.265
const GUARD_A := Vector3(-1.37, 4.025, -4.35)
const GUARD_B := Vector3(10.4, 31.01, -183.2)
const SHOPPER := Vector3(20.1, 29.87, -171.5)
const CLERK := Vector3(25.0, 29.87, -181.5)
const SKIN_A := Color("#c88c6b")
const SKIN_B := Color("#8e624c")
const NAVY := Color("#293c49")
const RED := Color("#d86d57")
const PAPER := Color("#f3dfba")
const TEAL := Color("#57847d")
const VIOLET := Color("#756381")
const PARTS := ["Torso", "Head", "ArmL", "ArmR", "LegL", "LegR"]
const REST := [Vector3(0,1.045,0),Vector3(0,1.609,-0.015),Vector3(-0.32,1.10,-0.024),Vector3(0.32,1.10,-0.024),Vector3(-0.147,0.365,0),Vector3(0.147,0.365,0)]
const SIZES := [Vector3(0.49,0.71,0.30),Vector3(0.385,0.40,0.355),Vector3(0.176,0.57,0.18),Vector3(0.176,0.57,0.18),Vector3(0.215,0.68,0.239),Vector3(0.215,0.68,0.239)]
const PINS := [Vector3(0,1.432,0),Vector3(-0.28,1.358,0),Vector3(0.28,1.358,0),Vector3(-0.144,0.713,0),Vector3(0.144,0.713,0)]

var host: Node3D
var people: Array[Dictionary] = []
var active: Array[Dictionary] = []
var hit_count := 0
var _last := Vector3.INF
var _last_wreck := Vector3.INF
var _mesh_cache := {}
var _mat_cache := {}

static func install(game: Node3D) -> Node3D:
	var key: String = game.level_key()
	if key not in ["level2","level5"]: return null
	var system := new()
	system.name = "SpectatorRagdolls"
	system.host = game
	system.process_physics_priority = 30 # Read the completed movement and mode transition.
	game.add_child(system)
	if key == "level2":
		system.make_person("TerraceLifeguard", GUARD_A, -2.50, true, false)
		system.make_person("TowerLifeguard", GUARD_B, -1.91, true, true)
	else:
		system.make_person("PaperShopCustomer", SHOPPER, -1.90, false, true)
		system.make_person("PaperShopClerk", CLERK, -1.12, false, false)
	return system

func finish(tint: Color) -> StandardMaterial3D:
	if not _mat_cache.has(tint):
		var m := StandardMaterial3D.new()
		m.albedo_color = tint
		m.roughness = 0.88
		_mat_cache[tint] = m
	return _mat_cache[tint]

# A clipped rectangular cross-section with a small bevel at both ends gives
# silhouettes the same faceted clay treatment as Shitter, even in sunlight.
func soft_block(size: Vector3) -> ArrayMesh:
	if _mesh_cache.has(size): return _mesh_cache[size]
	var x := size.x*0.5
	var y := size.y*0.5
	var z := size.z*0.5
	var c := minf(x,z)*0.36
	var e := minf(c,y*0.25)
	var rim := PackedVector2Array([Vector2(-x+c,-z),Vector2(x-c,-z),Vector2(x,-z+c),
		Vector2(x,z-c),Vector2(x-c,z),Vector2(-x+c,z),Vector2(-x,z-c),Vector2(-x,-z+c)])
	var rings: Array[PackedVector3Array] = []
	for band in 4:
		var ring := PackedVector3Array()
		var margin := e if band in [0,3] else 0.0
		var height: float = [-y,-y+e,y-e,y][band]
		for v in rim:
			ring.append(Vector3(v.x*(1.0-margin/x),height,v.y*(1.0-margin/z)))
		rings.append(ring)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 8:
		var j := (i+1)%8
		for band in 3:
			var a := rings[band][i]; var b := rings[band][j]
			var d := rings[band+1][i]; var c2 := rings[band+1][j]
			var norm := (d-a).cross(b-a).normalized()
			for v in [a,b,c2,a,c2,d]:
				st.set_normal(norm); st.add_vertex(v)
		for top in [false,true]:
			var r := 3 if top else 0
			var norm := Vector3.UP if top else Vector3.DOWN
			var vtx := [Vector3(0,y,0),rings[r][i],rings[r][j]] if top else [Vector3(0,-y,0),rings[r][j],rings[r][i]]
			# Ring winds clockwise when viewed from above in Godot.
			for v in vtx:
				st.set_normal(norm); st.add_vertex(v)
	var mesh := st.commit()
	_mesh_cache[size] = mesh
	return mesh

func part(parent: Node3D, at: Vector3, size: Vector3, tint: Color) -> MeshInstance3D:
	var v := MeshInstance3D.new()
	v.mesh = soft_block(size)
	v.material_override = finish(tint)
	v.position = at
	v.set_meta("solid_fixture", true) # Excluded even if room aiming is registered again.
	parent.add_child(v)
	return v

func make_person(label_text: String, feet: Vector3, yaw: float, guard: bool, variant: bool):
	var root := Node3D.new()
	root.name = label_text
	add_child(root)
	root.position = feet
	root.rotation.y = yaw
	var bones: Array[Node3D] = []
	var skin := SKIN_A if not variant else SKIN_B
	var shirt := RED if guard else (VIOLET if variant else TEAL)
	for i in PARTS.size():
		var b := Node3D.new()
		b.name = PARTS[i]
		root.add_child(b)
		b.position = REST[i]
		bones.append(b)
		var dims: Vector3 = SIZES[i]
		if i == 0:
			part(b, Vector3.ZERO, dims, shirt)
			part(b, Vector3(0,-0.224,0), Vector3(0.51,0.24,0.313), NAVY)
			if guard:
				# Cream rescue sling; no floating exclamation mark or target ring.
				part(b,Vector3(0.015,0.09,-0.156),Vector3(0.068,0.52,0.026),PAPER).rotation.z=-0.57
			else:
				part(b, Vector3(-0.108,0.134,-0.159),Vector3(0.11,0.072,0.022),PAPER)
		elif i == 1:
			part(b,Vector3.ZERO,dims,skin)
			part(b,Vector3(0,0.153,0.003),Vector3(0.405,0.123,0.37), RED if guard else NAVY)
			if guard:
				part(b,Vector3(0,0.112,-0.187),Vector3(0.414,0.047,0.143),PAPER)
				part(b,Vector3(0,0.03,-0.182),Vector3(0.327,0.084,0.026),NAVY)
			else:
				for side in [-1.0,1.0]:
					part(b,Vector3(side*0.082,0.034,-0.18),Vector3(0.050,0.064,0.025),NAVY)
		elif i in [2,3]:
			part(b, Vector3.ZERO, dims, skin)
			part(b, Vector3(0,0.174,0),Vector3(0.186,0.226,0.197),shirt)
			if i == 3 and not guard and variant:
				part(b,Vector3(0,-0.326,0),Vector3(0.23,0.065,0.06),NAVY)
				part(b,Vector3(0,-0.512,0),Vector3(0.313,0.309,0.188),Color("#c4a47c"))
				part(b,Vector3(0,-0.422,-0.04),Vector3(0.121,0.244,0.135),PAPER)
		else:
			part(b, Vector3.ZERO, dims, skin if guard else NAVY)
			if guard: part(b,Vector3(0,0.218,0),Vector3(0.229,0.256,0.249),NAVY)
			part(b,Vector3(0,-0.293,-0.053),Vector3(0.237,0.136,0.362),PAPER)
	people.append({"root":root, "bones":bones, "spent":false})

func reset_attempt() -> void:
	for it in active.duplicate(): settle(it)
	for p in people:
		p.spent = false
		p.root.show()
		var bones: Array = p.bones
		for i in bones.size():
			bones[i].transform = Transform3D(Basis.IDENTITY,REST[i])
	_last = Vector3.INF
	_last_wreck = Vector3.INF
	hit_count = 0

func settle(it: Dictionary, keep_pose := true) -> void:
	# Bake each final limb pose back into the original render-only figure.
	# Sleeping bodies don't accumulate and a downed spectator doesn't pop upright.
	var p: Dictionary = it.person
	for b: Node3D in p.bones:
		b.reparent(p.root, true)
	if not keep_pose: p.root.hide()
	var rag: Node3D = it.rag
	remove_child(rag)
	rag.queue_free()
	active.erase(it)

func knock(p: Dictionary, velocity: Vector3) -> void:
	if p.spent: return
	if active.size() >= MAX_LIVE: settle(active[0], false)
	p.spent = true
	hit_count += 1
	var rag := Node3D.new()
	rag.name = "Loose"+str(p.root.name)
	add_child(rag)
	var rigid: Array[RigidBody3D] = []
	var lateral := Vector3(velocity.z,0,-velocity.x).normalized()
	if lateral.length_squared()<.1: lateral=Vector3.RIGHT
	var impact_side: float = 1.0 if (p.root.global_position-host.player.global_position).dot(lateral)>=0.0 else -1.0
	var kick := (velocity*.64).limit_length(14.) + Vector3.UP*3.0 + lateral*impact_side*2.4
	var spin := -lateral*4.4 + Vector3.UP*impact_side*1.5
	var center: Vector3 = p.root.to_global(REST[0])
	for i in PARTS.size():
		var b: Node3D = p.bones[i]
		var rb := RigidBody3D.new()
		rb.name = "Body"+str(i)
		rb.collision_layer = 0 # Not in any rider, rope, camera or environment query.
		rb.collision_mask = 1|16 # Read static world and pool surfaces only.
		rb.mass = 1.5 if i == 0 else (0.53 if i == 1 else 0.33)
		rb.continuous_cd = true
		rb.angular_damp = 0.48
		var col := CollisionShape3D.new()
		var shape := BoxShape3D.new()
		shape.size = SIZES[i]*0.92
		col.shape = shape
		rb.add_child(col)
		rag.add_child(rb)
		rb.global_transform = b.global_transform
		# Player's layer also includes 1; forbid that pair explicitly in both
		# body solvers, in addition to layer zero on our side.
		rb.add_collision_exception_with(host.player)
		b.reparent(rb,true)
		var side := -1.0 if i in [2,4] else 1.0
		# Whole-body angular momentum first, floppy elbows and boots second:
		# at speed the flip is readable before the rider has already gone by.
		rb.linear_velocity = kick + spin.cross(rb.global_position-center)*.92 + lateral*.56*side
		rb.angular_velocity = spin + Vector3(.40*side,.35*side,.88*side)
		rigid.append(rb)
	for i in PINS.size():
		var pin := PinJoint3D.new()
		rag.add_child(pin)
		pin.global_position = p.root.to_global(PINS[i])
		pin.node_a = pin.get_path_to(rigid[0])
		pin.node_b = pin.get_path_to(rigid[i+1])
	active.append({"person":p,"rag":rag,"bodies":rigid,"seconds":0.0})

func sweep(a: Vector3, b: Vector3, speed: Vector3) -> void:
	if not a.is_finite() or not b.is_finite(): return
	var distance2 := a.distance_squared_to(b)
	if distance2 < 0.00001 or distance2 > 16.0: return # No stationary or warp hits.
	for p in people:
		if p.spent: continue
		var feet: Vector3 = p.root.global_position
		if b.distance_squared_to(feet) > 40: continue
		for offset in [0.0, 0.83]:
			var touch := Geometry3D.get_closest_points_between_segments(a+Vector3.UP*offset,b+Vector3.UP*offset,feet+Vector3.UP*0.22,feet+Vector3.UP*1.64)
			if touch[0].distance_squared_to(touch[1]) <= (SEAT_RADIUS+PERSON_RADIUS)*(SEAT_RADIUS+PERSON_RADIUS):
				knock(p,speed)
				break

func _physics_process(dt: float) -> void:
	if host.mode == "home" or host.mode == "end":
		if not active.is_empty() or hit_count > 0: reset_attempt()
		return
	for i in range(active.size()-1,-1,-1):
		var it: Dictionary = active[i]
		it.seconds += dt
		if it.seconds < SETTLE_MIN: continue
		var still := true
		for body: RigidBody3D in it.bodies:
			if not body.sleeping:
				still = false
				break
		if still: settle(it)
		# Rare out-of-world bodies cannot sit visibly frozen in midair. Retire
		# lost actors completely rather than leaving six live pieces until Retry.
		elif it.seconds >= SETTLE_LIMIT: settle(it, false)
	if host.mode == "play" and not host.waiting_for_first_shot:
		var p: Vector3 = host.player.global_position
		sweep(_last,p,host.player.velocity)
		_last = p
		_last_wreck = Vector3.INF
	elif host.mode == "crash" and is_instance_valid(host.rag_center):
		var p: Vector3 = host.rag_center.global_position
		if _last.is_finite():
			sweep(_last,host.player.global_position,host.player.velocity)
		sweep(_last_wreck,p,host.rag_center.linear_velocity)
		_last = Vector3.INF
		_last_wreck = p
	else:
		_last = Vector3.INF
		_last_wreck = Vector3.INF
