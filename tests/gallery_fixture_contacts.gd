extends SceneTree
## Representative off-line regressions in the six shipped layouts. Named real
## walls/floors/supports must stop the rider; none should grab a loose plunger.
## Winning-route/input coverage belongs in the per-course replay drivers.
const RIDER_ONLY:=1 << 8
var errors:=0
var seen:=0

func _initialize(): call_deferred("check_all")

func expect(ok:bool,message:String):
	if not ok:
		errors+=1
		push_error(message)

func crosses(g:Node3D,tag:String,from:Vector3,to:Vector3):
	var state:=g.get_world_3d().direct_space_state
	var ray:=PhysicsRayQueryParameters3D.create(from,to,RIDER_ONLY,[g.player.get_rid()])
	ray.hit_back_faces=true
	var data:=state.intersect_ray(ray)
	var hit=data.get("collider")
	expect(hit!=null and String(hit.name).begins_with(tag),"%s: expected %s between %s and %s; got %s" % [g.name,tag,from,to,hit.name if hit else "air"])
	if hit==null:return
	expect(hit.collision_layer==RIDER_ONLY and hit.is_in_group("break_floor"),"%s accidentally answers a plunger or misses rider impact" % tag)
	expect((g.player.collision_mask & hit.collision_layer)!=0,"%s: rider ignores %s" % [g.name,tag])
	# A finite body must hit from the empty side, not just a specially placed ray.
	var sphere:=SphereShape3D.new();sphere.radius=.12
	var sweep:=PhysicsShapeQueryParameters3D.new();sweep.shape=sphere
	sweep.transform=Transform3D(Basis.IDENTITY,from);sweep.motion=to-from
	sweep.collision_mask=RIDER_ONLY;sweep.exclude=[g.player.get_rid()]
	var travel:=state.cast_motion(sweep)
	expect(travel.size()==2 and travel[0]>0 and travel[0]<1,"%s: finite rider probe did not meet %s" % [g.name,tag])
	seen+=1

func check_all():
	root.size=Vector2i(390,844)
	for course:String in ["Aquarium","Canopy","Baggage","Hotel","Museum","Desert"]:
		change_scene_to_file("res://expansion/"+course+".tscn")
		await scene_changed
		await physics_frame
		await physics_frame
		var g:=current_scene
		match course:
			"Aquarium":
				# Real lower acrylic pane, and the formerly unsupported feeder pylon.
				crosses(g,"TankWallsFloorAndDockContact",Vector3(-102,-14.80,-191.08),Vector3(-111,-14.80,-191.08))
				crosses(g,"DryIronworkContact",Vector3(-119,-18,-181),Vector3(-125,-18,-181))
			"Canopy":
				crosses(g,"WalkwayTrunksAndTimberContact",Vector3(-31,-9,-334.2),Vector3(-38,-9,-334.2))
				crosses(g,"WalkwayTrunksAndTimberContact",Vector3(0,-25,-12),Vector3(0,-30,-12))
			"Baggage":
				crosses(g,"ControlCabinContact",Vector3(-18,-5.2,-288),Vector3(-18,-5.2,-296))
			"Hotel":
				crosses(g,"SuiteEntryContact",Vector3(4,15,-327.9),Vector3(4,15,-329.9))
			"Museum":
				crosses(g,"RotundaExhibitContact",Vector3(-25,-12,-112),Vector3(-25,-21,-112))
				# This is the exact point where the crown intersected the former
				# column capital while entering the rotunda on the real replay.
				var cap:=Vector3(-15.3844,13.90368,-67.00182)
				var ray:=PhysicsRayQueryParameters3D.create(cap+Vector3.UP*.25,cap-Vector3.UP*.25,RIDER_ONLY)
				ray.hit_back_faces=true
				expect(g.get_world_3d().direct_space_state.intersect_ray(ray).is_empty(),"Museum entrance column again clips the rider's crown")
			"Desert":
				crosses(g,"TimberPlantAndMotorCourtContact",Vector3(45,-.8,-412),Vector3(45,-3,-412))
	print("Gallery contact: ",seen," off-line faces swept in six courses; ",errors," failures")
	quit(int(errors>0))
