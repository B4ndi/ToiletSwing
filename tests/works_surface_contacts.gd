extends SceneTree
## Run each course in an isolated XDG_DATA_HOME:
## godot --headless --path . --script res://tests/works_surface_contacts.gd -- garden
## Positives prove actual rider-only surfaces; negatives protect specific
## formerly blocked body/head volumes. This complements actual touch replays.
const Contacts:=preload("res://expansion/WorksContacts.gd")
const Fixture:=preload("res://tests/course_prototype_fixture.gd")
const LEVELS := {"sewer":"Sewer", "foundry":"Foundry", "roadworks":"Roadworks",
	"hardware":"Hardware","pottery":"Pottery","garden":"Garden"}
var failures:=0
var checks:=0
func check(ok:bool,caption:String):
	checks+=1
	if not ok:
		failures+=1
		push_error(caption)
func probe(g:Node3D,label:String,a:Vector3,b:Vector3):
	var query:=PhysicsRayQueryParameters3D.create(a,b,Contacts.LAYER)
	query.hit_back_faces=true
	var hit:=g.get_world_3d().direct_space_state.intersect_ray(query)
	check(not hit.is_empty() and hit.collider.is_in_group("break_floor"),label+" has no rider impact")
func no_sight_block(g:Node3D,label:String,a:Vector3,b:Vector3,mask:int):
	var ray:=PhysicsRayQueryParameters3D.create(a,b,mask)
	ray.hit_back_faces=true
	check(g.get_world_3d().direct_space_state.intersect_ray(ray).is_empty(),label+" in the chase sightline")
func open_lane(g:Node3D,at:Vector3,label:String):
	var query:=PhysicsShapeQueryParameters3D.new()
	var ball:=SphereShape3D.new();ball.radius=.37
	query.shape=ball;query.transform=Transform3D(Basis.IDENTITY,at);query.collision_mask=Contacts.LAYER
	for rise:float in [0,.95]:
		query.transform.origin=at+Vector3.UP*rise
		check(g.get_world_3d().direct_space_state.intersect_shape(query).is_empty(),label+" intrudes on rider/head")
func _initialize():call_deferred("run")
func run():
	var args:=OS.get_cmdline_user_args()
	if args.size()!=1 or not LEVELS.has(args[0]):push_error("Pass one of "+str(LEVELS.keys()));quit(1);return
	var key:String=args[0]
	if not Fixture.unlock_for_replay(self,key):quit(1);return
	var g=load("res://expansion/"+LEVELS[key]+".tscn").instantiate()
	root.add_child(g);current_scene=g
	for _i in 4:await physics_frame
	check((g.player.collision_mask & Contacts.LAYER)!=0,key+" not seeing structural surfaces")
	match key:
		"sewer":
			probe(g,"Outfall-cover post",Vector3(10,-12,-258),Vector3(14,-12,-258))
			open_lane(g,Vector3(3.04,24.64,-37.50),"High red-signal return beneath vault")
			open_lane(g,Vector3(-24.82,8.31,-239.40),"Long overflow return")
			for target:String in ["OverflowFlow","EastSettlingWater","WestSettlingWater"]:
				var model:Node3D=g.get_node("Stormwater Infrastructure/"+target+"/SculptedScenery")
				var wet:=model.get_child(0)
				check(wet.is_in_group("water") and not wet.is_in_group("break_floor"),target+" is not physical water")
			check(g.get_node("Stormwater Infrastructure/WaterMarkings/SculptedScenery").get_child_count()==0,"Foam caught the rider")
			# An off-route fall, not a claim about human input: physics must
			# hit this inclined surface rather than the bed 15m beneath it.
			var from:=Vector3(50,3,-114)
			var water_ray:=PhysicsRayQueryParameters3D.create(from,from-Vector3.UP*16,1<<9)
			var wet_hit:Dictionary=g.get_world_3d().direct_space_state.intersect_ray(water_ray)
			check(not wet_hit.is_empty(),"Side-channel water has no real impact")
			if not wet_hit.is_empty():
				g.mode="play";g.waiting_for_first_shot=false;g.player.position=from;g.player.velocity=Vector3.DOWN*29.
				for _tick in 42:
					await physics_frame
					if g.mode=="crash":break
				check(g.mode=="crash" and g.wreck_water.has_volume() and absf(g.wreck_water.end.y-wet_hit.position.y)<.3,"Missed spillway did not splash at the visible slope")
		"foundry":
			probe(g,"Root of first blast furnace",Vector3(-7,-13,-111),Vector3(14,-13,-111))
			check(g.get_node("CondenserVapor").get_child_count()==0 and g.get_node("MoltenSkims").get_child_count()==0,"Vapor or molten highlights treated as solids")
			check(g.get_node("LiquidIron/MoltenContact").is_in_group("break_floor"),"Molten river lost its real impact")
		"roadworks":
			probe(g,"Deep roadside pile",Vector3(11,-62,-28),Vector3(17,-62,-28))
			open_lane(g,Vector3(61.98,21.11,-238.12),"Crossing below hairpin lookout")
		"hardware":
			probe(g,"Western showroom wall",Vector3(-122,5,-39),Vector3(-129,5,-39))
			open_lane(g,Vector3(-76.38,28.17,-38.25),"Upper pegboard exit above Box Fans")
			no_sight_block(g,"Clamp at upper pegboard exit",Vector3(-75.1,28.78,-33),Vector3(-75.1,28.78,-41),1)
		"pottery":
			probe(g,"Glaze basin stand",Vector3(-11,0,-66),Vector3(0,0,-66))
			open_lane(g,Vector3(-31.45,46,-92.50),"Long shelf lower flyby")
			open_lane(g,Vector3(24.50,40.31,-162.71),"Cooling rack lower flyby")
		"garden":
			probe(g,"Physical outer greenhouse glazing",Vector3(193,10,-113),Vector3(174,10,-113))
			probe(g,"Prize trestle",Vector3(-61,0,-228),Vector3(-55,0,-228))
			open_lane(g,Vector3(-1.89,5.13,-32.16),"First-lap approach, former green glass")
			open_lane(g,Vector3(-6.86,11.96,-114.60),"Lower lap below Ridge Bracket")
			no_sight_block(g,"Glasshouse Door post",Vector3(-42.93,24.66,-185.43),Vector3(-41.78,22.32,-196.15),Contacts.LAYER)
	print(key," rider and structure probes: ",checks-failures,"/",checks)
	g.queue_free();await process_frame;quit(int(failures>0))
