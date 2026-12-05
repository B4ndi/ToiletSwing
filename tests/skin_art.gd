extends SceneTree
## Actual production rig, all twenty designs, both directions of equip and
## preview swapping. Optional native contact sheets:
## godot --path . -s tests/skin_art.gd -- --sheet=/tmp/toilet-locker
const Catalog := preload("res://SkinCatalog.gd")
const Art := preload("res://SkinFinishes.gd")
const LegacyRider := preload("res://RiderCosmetics.gd")
var failed: Array[String] = []
var max_tri := 0
var max_draws := 0

func _initialize() -> void: call_deferred("run")

func expect(ok: bool, message: String) -> void:
	if not ok:
		failed.append(message)
		push_error("Locker art: " + message)

func get_groups(rig: Node, rider: bool) -> Array[Node]:
	return rig.find_children("LockerRiderFinish" if rider else "LockerToiletFinish","Node3D",true,false)

func all_art_nodes(rig: Node, rider: bool) -> Array[Node]:
	var out: Array[Node] = []
	for part: Node in get_groups(rig,rider):
		out.append(part)
		out.append_array(part.find_children("*","Node",true,false))
	return out

func joint_signature(rig: Node3D) -> Array:
	var out := []
	for child: Node in rig.get_children():
		if child.has_meta("collision_size"):
			out.append([child.get_instance_id(),child.transform,child.get_meta("collision_size")])
	return out

func shape_signature(game: Node) -> Array:
	var out := []
	for n: Node in game.find_children("*","CollisionObject3D",true,false):
		out.append([n.get_instance_id(),n.global_transform,n.collision_layer,n.collision_mask])
		for s: Node in n.get_children():
			if s is CollisionShape3D: out.append([s.get_instance_id(),s.shape,s.transform,s.disabled])
	return out

func apply(rig: Node3D, data: Dictionary, enabled := true) -> void:
	if data.kind == "rider": Art.apply_rider(rig,data.id,enabled)
	else: Art.apply_toilet(rig,data.id,enabled)

func examine(rig: Node3D, row: Dictionary, enabled: bool) -> Dictionary:
	var moving := 0
	var tri := 0
	var draws := 0
	var meshes := 0
	for n: Node in all_art_nodes(rig,row.kind == "rider"):
		expect(not (n is CollisionObject3D or n is CollisionShape3D or n is Light3D or n is Camera3D or n is Control),row.id+" render-only")
		if n.has_meta("locker_animation"):
			moving += 1
			var before: Transform3D = n.transform
			for k in 9: n._process(1.0/60.0)
			expect(not before.is_equal_approx(n.transform),row.id+" moving part actually changes relative pose")
		if n is not MeshInstance3D: continue
		meshes += 1
		expect(n.has_meta("solid_fixture") and n.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF,row.id+" excluded from automatic aim registration")
		var item := n as MeshInstance3D
		draws += item.mesh.get_surface_count()
		for i in item.mesh.get_surface_count():
			var m := item.mesh.surface_get_material(i) as StandardMaterial3D
			expect(m != null and not m.emission_enabled and m.transparency == BaseMaterial3D.TRANSPARENCY_DISABLED,row.id+" opaque and non-flashing")
			var a := item.mesh.surface_get_arrays(i)
			var verts: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
			var idx: Variant = a[Mesh.ARRAY_INDEX]
			tri += int((verts.size() if idx == null else idx.size())/3.0)
			for v: Vector3 in verts:
				var local := rig.to_local(item.to_global(v))
				if absf(local.x)>0.52 or absf(local.z)>0.67 or local.y < -0.47 or local.y > 1.87:
					expect(false,row.id+" stays inside the stock rider's compact visual envelope: "+str(local))
					break
	expect(meshes>=1 and tri>30,row.id+" actual custom mesh")
	expect(tri<3300 and draws<=28,row.id+" mobile ornament budget %d tris/%d surfaces"%[tri,draws])
	if not enabled or not row.animated: expect(moving==0,row.id+" static when effects are off")
	elif row.tier=="rare": expect(moving>=1,row.id+" at least one real animation")
	else: expect(moving>=2,row.id+" premium layered animation")
	max_tri=maxi(max_tri,tri); max_draws=maxi(max_draws,draws)
	return {"moving":moving,"tri":tri,"draws":draws,"meshes":meshes}

func build_preview(game: Node, stage: Node3D, with_rider: bool) -> Node3D:
	# Same generator as gameplay; the production shop swaps these two
	# registries when building a rider preview too.
	var old_bones: Dictionary = game.silhouette
	var old_sockets: Dictionary = game.sockets
	game.silhouette={}; game.sockets={}
	game.toilet(stage,Vector3.ZERO,with_rider)
	game.silhouette=old_bones; game.sockets=old_sockets
	return stage.get_child(stage.get_child_count()-1) as Node3D

func run() -> void:
	var sheet := ""
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--sheet="): sheet=arg.trim_prefix("--sheet=")
	change_scene_to_file("res://GiantBathroom.tscn")
	await scene_changed
	var game := current_scene
	await physics_frame
	var rig: Node3D = game.rider
	var joints := joint_signature(rig)
	var collision := shape_signature(game)
	var bare_rider: Material = game.silhouette.body.get_child(0).material_override
	var bare_bowl: Material = rig.get_child(0).material_override
	var eyes: Array = []
	for i in range(1,5):
		var eye: MeshInstance3D = game.silhouette.head.get_child(i)
		eyes.append([eye.get_instance_id(),eye.material_override,eye.transform])
	var ids: Dictionary = {}
	var all := Catalog.entries()
	expect(all.size()==20,"20 added, not counting legacy cosmetics")
	expect(Catalog.lookup("Original").is_empty() and Catalog.lookup("locker_t_pool_shift").is_empty(),"unknown/wrong-slot IDs rejected")
	for tier: String in Catalog.TIERS:
		for kind in ["rider","toilet"]:
			expect(Catalog.entries(kind,tier).size()==2,tier+" "+kind+" has two authored options")
	for row: Dictionary in all:
		expect(not ids.has(row.id) and Catalog.lookup(row.id)==row,row.id+" stable, unique ID")
		ids[row.id]=true
		apply(rig,row)
		var live := examine(rig,row,true)
		apply(rig,row,false)
		var still := examine(rig,row,false)
		expect(live.meshes==still.meshes and live.tri==still.tri,row.id+" motion toggle retains the entire designed look")
		expect(shape_signature(game)==collision and joint_signature(rig)==joints,row.id+" gameplay bodies, aims and joints untouched")
		for i in 4:
			var eye: MeshInstance3D = game.silhouette.head.get_child(i+1)
			expect(eyes[i] == [eye.get_instance_id(),eye.material_override,eye.transform], row.id+" preserves Shitter's eyes")
		if row.kind=="rider": Art.apply_rider(rig,"Original")
		else: Art.apply_toilet(rig,"Classic")
		expect(get_groups(rig,true).is_empty() and get_groups(rig,false).is_empty(),row.id+" ornaments removed on unequip")
		expect(game.silhouette.body.get_child(0).material_override==bare_rider and rig.get_child(0).material_override==bare_bowl,row.id+" restores stock materials")
	# Repeated switches between parts cannot affect the other slot or preview.
	Art.apply_rider(rig,"locker_r_two_ply"); Art.apply_toilet(rig,"locker_t_last_roll")
	var rider_ink: Material=game.silhouette.body.get_child(0).material_override
	var bowl_ink: Material=rig.get_child(0).material_override
	var preview_stage := Node3D.new()
	root.add_child(preview_stage)
	var copy := build_preview(game,preview_stage,true)
	Art.apply_rider(copy,"locker_r_deep_diver")
	Art.apply_toilet(copy,"locker_t_moon_hopper")
	expect(game.silhouette.body.get_child(0).material_override==rider_ink and rig.get_child(0).material_override==bowl_ink,"independent preview")
	LegacyRider.apply(rig,"Glitch",Color("#266268"))
	var legacy_ink: Material=game.silhouette.body.get_child(0).material_override
	Art.apply_rider(rig,"Glitch")
	expect(legacy_ink==game.silhouette.body.get_child(0).material_override and rig.get_child(0).material_override==bowl_ink,"return to premium legacy does not erase its paint or other slot")
	preview_stage.queue_free()
	if not sheet.is_empty() and DisplayServer.get_name()!="headless":
		await render_sheets(game,sheet,all)
	print("Locker art: ",all.size()," individual finish/effect toggles; max added ",max_tri," triangles, ",max_draws," material surfaces; failures=",failed.size())
	quit(0 if failed.is_empty() else 1)

func render_sheets(game: Node, path: String, rows: Array[Dictionary]) -> void:
	var v := SubViewport.new()
	var w := 220
	var h := 174
	v.size = Vector2i(w,h); v.own_world_3d=true
	v.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	root.add_child(v)
	var stage:=Node3D.new(); v.add_child(stage)
	var env:=Environment.new()
	env.background_mode=Environment.BG_COLOR; env.background_color=Color("#dfebdf")
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color=Color("#e1e9f5"); env.ambient_light_energy=0.85
	var sky:=WorldEnvironment.new(); sky.environment=env; stage.add_child(sky)
	var key:=DirectionalLight3D.new(); key.rotation_degrees=Vector3(-43,-33,0); key.light_energy=1.0; stage.add_child(key)
	var fill:=DirectionalLight3D.new(); fill.rotation_degrees=Vector3(-25,145,0); fill.light_color=Color("#ffecda");fill.light_energy=0.61;stage.add_child(fill)
	var cam:=Camera3D.new(); stage.add_child(cam); cam.projection=Camera3D.PROJECTION_ORTHOGONAL; cam.current=true
	var tier_text:=Label.new(); v.add_child(tier_text)
	tier_text.position=Vector2(5,2);tier_text.add_theme_font_size_override("font_size",11);tier_text.add_theme_color_override("font_color",Color("#3d6761"))
	var name_text:=Label.new();v.add_child(name_text)
	name_text.position=Vector2(5,h-23);name_text.add_theme_font_size_override("font_size",15);name_text.add_theme_color_override("font_color",Color("#273938"))
	for rear in [false,true]:
		var sheet:=Image.create(w*4,h*5,false,Image.FORMAT_RGBA8)
		for i in rows.size():
			var row:=rows[i]
			var rider:bool=row.kind=="rider"
			var preview:=build_preview(game,stage,rider)
			apply(preview,row)
			cam.size=2.60 if rider else 1.57
			var target:=Vector3(0,0.64 if rider else 0.20,0)
			cam.position=target+Vector3(1.39,0.79,-2.48 if not rear else 2.48)
			cam.look_at(target,Vector3.UP)
			tier_text.text=Catalog.tier_label(row.tier).to_upper()+"  /  "+("SHITTER" if rider else "TOILET")
			name_text.text=row.name
			await RenderingServer.frame_post_draw
			var img:=v.get_texture().get_image()
			img.convert(Image.FORMAT_RGBA8)
			sheet.blit_rect(img,Rect2i(0,0,w,h),Vector2i((i%4)*w,floori(i/4.0)*h))
			stage.remove_child(preview);preview.free()
		var location:=path+("-back.png" if rear else "-front.png")
		expect(sheet.save_png(location)==OK,"write native contact sheet")
		print("Native locker contact sheet: ",location)
	v.queue_free()
