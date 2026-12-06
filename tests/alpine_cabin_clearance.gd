extends "res://tests/prototype_gondola.gd"
## Native geometry and route regression. The course replay remains in charge of
## every touch; the observer checks real rider/animated skull against the three
## solid pieces of every cabin. Invoke with a variant name for a per-run minimum.
var covered := -1
var cabin_shapes: Array[AABB] = []
var radius_min := 10000.0
var skull_min := 10000.0
var closed := false
var contacts_verified := false

func _initialize():
	physics_frame.connect(_audit_cabins)
	super._initialize()

func _audit_cabins():
	var g = current_scene
	if g==null or not g.has_method("level_key") or g.level_key()!="gondola":return
	if covered!=g.get_instance_id():
		covered=g.get_instance_id()
		cabin_shapes.clear()
		closed=false
		contacts_verified=false
		radius_min=10000
		skull_min=10000
		for b in g.find_children("Occupied car","StaticBody3D",true,false):
			assert(b.collision_layer==(1<<8) and b.collision_mask==0)
			for col: CollisionShape3D in b.get_children():
				var size:Vector3=col.shape.size
				cabin_shapes.append(AABB(col.global_position-size*.5,size))
		if cabin_shapes.size()!=51 or (g.player.collision_mask&(1<<8))==0:
			push_error("Expected 17 solid cabins and 51 matched floor/body/roof boxes.")
			quit(1)
			return
		return
	if g.mode!="play":
		if not closed and radius_min<9999 and g.mode in ["win","victory","crash","wipeout"]:
			closed=true
			print("CABIN_CLEARANCE rider-sphere margin %.3fm, animated-skull margin %.3fm" % [radius_min,skull_min])
		return
	if not contacts_verified and g.race_seconds>.12:
		contacts_verified=true
		var count:=0
		for b in g.find_children("Occupied car","StaticBody3D",true,false):
			var col:CollisionShape3D=b.get_child(1)
			var half:Vector3=col.shape.size*.5
			var center:=col.global_position
			for side:Vector3 in [Vector3.RIGHT,Vector3.LEFT,Vector3.BACK,Vector3.FORWARD]:
				var skin:=center+side*half
				var a:=skin+side*1.40
				var z:=skin-side*.80
				var hit:Dictionary=g.surface_hit(a,z,1<<8)
				if hit.get("collider")!=b or hit.position.distance_to(skin)>.04:
					push_error("Rendered cabin wall failed the real rider-only contact ray: "+str(b.get_path()))
					quit(1);return
				var move:=KinematicCollision3D.new()
				if not g.player.test_move(Transform3D(Basis.IDENTITY,a),z-a,move) or move.get_collider()!=b:
					push_error("An actual player-body sweep crossed a cabin side: "+str(b.get_path()))
					quit(1);return
				count+=1
		print("CABIN_WALL contacts: ",count," real rays + player-body sweeps")
	var pos:Vector3=g.player.global_position
	var head:Vector3=g.silhouette["head"].global_position
	# A 0.34 m sphere is the shipping rider body. Skull render is ~0.2m wide.
	for bounds in cabin_shapes:
		var low:=bounds.position
		var high:=bounds.end
		if pos.distance_squared_to(bounds.get_center())>125.0:continue
		radius_min=minf(radius_min,pos.distance_to(pos.clamp(low,high))-.34)
		skull_min=minf(skull_min,head.distance_to(head.clamp(low,high))-.11)
	if radius_min<-.025 or skull_min<-.025:
		push_error("Shitter entered a cabin: radius margin %.3f m, skull margin %.3f m, at %s time %.3f" % [radius_min,skull_min,pos,g.race_seconds])
		quit(1)

func _finalize():
	if covered!=-1:
		print("CABIN_CLEARANCE measured real 17/51: rider-sphere %.3fm, animated skull %.3fm" % [radius_min,skull_min])
