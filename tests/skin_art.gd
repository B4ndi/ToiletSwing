extends SceneTree
## Real production Shitter/toilet rig. The artist is allowed to paint and add
## render-only hats or fixtures, never to change its joints, eyes, aim or physics.
const Reward := preload("res://SkinReward.gd")
const Catalog := preload("res://SkinCatalog.gd")
const LEVELS := {"common":0, "uncommon":1, "rare":2, "legendary":3, "royal_flush":4}
var failures := 0
var checks := 0

func _initialize() -> void: call_deferred("run")

func expect(pass_check: bool, message: String) -> void:
	checks += 1
	if not pass_check:
		failures += 1
		push_error(message)

func joints(rig: Node3D) -> Array:
	var out := []
	for part: Node in rig.get_children():
		if part.has_meta("collision_size"):
			out.append([part.get_instance_id(), part.transform, part.get_meta("collision_size"),
				part.get_child(0).mesh.get_instance_id()])
	return out

func shapes(game: Node) -> Array:
	var out := []
	for n: Node in game.find_children("*","CollisionObject3D",true,false):
		out.append([n.get_instance_id(),n.global_transform,n.collision_layer,n.collision_mask])
		for s: Node in n.get_children():
			if s is CollisionShape3D: out.append([s.get_instance_id(),s.shape,s.transform,s.disabled])
	return out

func eye_state(game: Node) -> Array:
	var out := []
	for i in range(1,5):
		var eye: MeshInstance3D = game.silhouette.head.get_child(i)
		out.append([eye.get_instance_id(),eye.mesh.get_instance_id(),eye.material_override,eye.transform])
	return out

func render_nodes(part: Node) -> Array[Node]:
	var nodes: Array[Node] = part.find_children("*","MeshInstance3D",true,false)
	if part is MeshInstance3D: nodes.push_front(part)
	return nodes

func layers(part: Node) -> int:
	var out := 0
	for node in render_nodes(part):
		var m := node as MeshInstance3D
		var paints: Array[Material] = [m.material_override]
		for i in m.get_surface_override_material_count():
			paints.append(m.get_surface_override_material(i))
		for source in paints:
			var ink := source as ShaderMaterial
			if ink == null: continue
			for prop in ink.shader.get_shader_uniform_list():
				if prop.name not in [&"motion_layers", &"layers"]: continue
				var value: Variant = ink.get_shader_parameter(prop.name)
				if value is float or value is int: out = maxi(out,int(value))
	return out

func geometry(part: Node) -> Array:
	var out := []
	for node in render_nodes(part):
		var m := node as MeshInstance3D
		out.append([m.name,m.transform,m.mesh.get_aabb()])
	return out

func render_only(part: Node, id: String) -> void:
	expect(part.find_children("*","CollisionObject3D",true,false).is_empty()
		and part.find_children("*","CollisionShape3D",true,false).is_empty()
		and part.find_children("*","Light3D",true,false).is_empty()
		and part.find_children("*","Camera3D",true,false).is_empty(),id+" render-only")
	var draws := 0
	for node in render_nodes(part):
		var m := node as MeshInstance3D
		draws += m.mesh.get_surface_count()
		expect(m.has_meta("solid_fixture") and m.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF,
			id+" isn't promoted into a world anchor")
	expect(draws > 0 and draws <= 28,id+" has real custom mesh inside mobile draw budget")
	var before := geometry(part)
	for i in 3: await process_frame
	expect(geometry(part)==before,id+" moves ink, not the hat or the fixture")

func run() -> void:
	change_scene_to_file("res://GiantBathroom.tscn")
	await scene_changed
	await physics_frame
	var game := current_scene
	game.set_physics_process(false)
	var rig: Node3D = game.rider
	var original_joints := joints(rig)
	var original_eyes := eye_state(game)
	var original_shapes := shapes(game)
	var body: Node3D = game.silhouette.body
	var stock_ink: Material = body.get_child(0).material_override
	var stock_fixture: Array = []
	for i in 3:
		var mesh: MeshInstance3D = rig.get_child(i)
		stock_fixture.append([mesh.get_instance_id(),mesh.transform,mesh.material_override])
	var count := 0
	var forms := {}
	var by_tier := {}
	expect(Reward.entries().size() == 67 and Catalog.entries().size() == 50,"all edition and legacy IDs are shipped")
	expect("TIME" in preload("res://RiderEdition.gdshader").code and "TIME" in preload("res://ToiletEdition.gdshader").code,
		"both rarities animate the actual shaders, not inert animation controls")
	expect(Reward.lookup("locker_r_spooder_swing").get("tier") == "legendary", "Spooder Swing is a real Legendary wheel skin")
	for entry: Dictionary in Reward.entries():
		if entry.get("starter",false): continue
		var key: String = entry.id
		var is_rider: bool = entry.kind == "rider"
		var artwork: Node3D
		if is_rider:
			game.apply_rider_skin(rig,key,true)
			artwork = rig.find_child("RiderEditionHat",true,false) as Node3D
			expect(rig.find_children("RiderEditionHat","Node3D",true,false).size()==1,
				key+" puts exactly one hat on the original rig")
		else:
			game.apply_toilet_skin(rig,key,true)
			artwork = rig.get_node_or_null("ToiletEdition") as Node3D
			if artwork != null: forms[artwork.get_meta("fixture_form","")] = true
			for i in 3: expect(not rig.get_child(i).visible,key+" does not stack a new prop over the stock toilet")
		expect(is_instance_valid(artwork), key+" has real render-only artwork")
		if not is_instance_valid(artwork): continue
		await render_only(artwork,key)
		var motion := layers(body if is_rider else artwork)
		var band: String = entry.kind+"_"+entry.tier
		by_tier[band] = maxi(by_tier.get(band,0),motion)
		var known: int = LEVELS[entry.tier]
		expect(motion == (maxi(0,known-1) if is_rider else known),key+" matches its advertised animation tier")
		var still_shape := geometry(artwork)
		if is_rider:
			game.apply_rider_skin(rig,key,false)
			artwork = rig.find_child("RiderEditionHat",true,false) as Node3D
		else:
			game.apply_toilet_skin(rig,key,false)
			artwork = rig.get_node_or_null("ToiletEdition") as Node3D
		expect(is_instance_valid(artwork) and geometry(artwork)==still_shape and layers(body if is_rider else artwork)==0,
			key+" keeps the full static design when effects are off")
		if is_rider: game.apply_rider_skin(rig,"Original")
		else: game.apply_toilet_skin(rig,"Classic")
		expect(rig.find_child("RiderEditionHat",true,false)==null and rig.get_node_or_null("ToiletEdition")==null,
			key+" removes only its own art when switching to a starter")
		expect(body.get_child(0).material_override==stock_ink,key+" restores original body material")
		expect(joints(rig)==original_joints and shapes(game)==original_shapes and eye_state(game)==original_eyes,
			key+" preserves stock bones, face and all world physics/aim shapes")
		for i in 3:
			var mesh: MeshInstance3D = rig.get_child(i)
			expect(mesh.visible and stock_fixture[i]==[mesh.get_instance_id(),mesh.transform,mesh.material_override],
				key+" restores the exact native toilet outline/mounting")
		count += 1
	expect(count==64 and forms.size()>=6,"all 64 non-starters and several distinct toilet fixture families")
	for kind in ["rider","toilet"]:
		var previous := -1
		for tier: String in Catalog.TIERS:
			var current: int = by_tier.get(kind+"_"+tier,-1)
			expect(current>=previous,kind+" texture motion grows with rarity")
			previous=current

	# A second independently rendered rig cannot mutate the live rider or the
	# separate toilet slot, and changing one slot leaves the other untouched.
	game.apply_rider_skin(rig,"Glitch",true)
	game.apply_toilet_skin(rig,"Disco Bowl",true)
	var live_paint: Material = body.get_child(0).material_override
	var live_toilet: Node = rig.get_node("ToiletEdition")
	var stage := Node3D.new()
	root.add_child(stage)
	var preview: Node3D = game.build_rider_skin_preview(stage,"locker_r_two_ply")
	game.apply_toilet_skin(preview,"locker_t_crown_jewel",true)
	expect(body.get_child(0).material_override==live_paint and rig.get_node("ToiletEdition")==live_toilet,
		"menu previews do not change the live rig or its separate toilet")
	game.apply_rider_skin(rig,"Original")
	expect(rig.get_node("ToiletEdition")==live_toilet,"equipping a rider leaves the toilet in place")
	stage.queue_free()
	print("Skin art: ",count," original/refitted unowned looks, ",checks," checks; failures=",failures)
	quit(0 if failures==0 else 1)
