extends SceneTree
## Toilet-only contract, using Bathroom.toilet's actual 3D seat + passenger.
## Optional: -- --sheet=/tmp/name writes native tier ladder, fronts, and rears.
## --ladder-only limits native output to the label-free comparison.
## For slow devices each edition is 1 instance / 7 opaque draws, no CPU animation.
const Edition := preload("res://ToiletEdition.gd")
const BathroomScene := preload("res://GiantBathroom.tscn")
var failures := 0
var checks := 0
var triangles := 0
var frames_path := ""
const LADDER := ["locker_t_cabana_stripe","locker_t_terracotta_corner","locker_t_koi_basin","locker_t_lava_kiln","locker_t_moonlit_lotus"]
var ladder_only := false
var game: Node
func _initialize() -> void: call_deferred("run")
func expect(ok: bool, label: String) -> void:
	checks+=1
	if not ok:
		failures+=1
		push_error("ToiletEdition: "+label)
func signature(rig: Node3D) -> Array:
	var out:= []
	for c: Node3D in rig.get_children():
		if c.has_meta("collision_size"): out.append([c.get_instance_id(),c.transform,c.get_meta("collision_size")])
	return out
func run() -> void:
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--sheet="): frames_path=arg.trim_prefix("--sheet=")
		if arg=="--ladder-only": ladder_only=true
	root.size=Vector2i(390,844)
	game=BathroomScene.instantiate()
	root.add_child(game)
	await process_frame
	var stage:=Node3D.new(); root.add_child(stage)
	game.toilet(stage,Vector3.ZERO,true)
	var rig:=stage.get_child(0) as Node3D
	var bones:=signature(rig)
	var original: Array=[]
	for i in 3:
		var piece:=rig.get_child(i) as MeshInstance3D
		original.append([piece.get_instance_id(),piece.mesh,piece.material_override,piece.transform])
	var rows:=Edition.entries()
	var ids: Dictionary={}
	var form_meshes: Dictionary={}
	var counts:={}
	for r: Dictionary in rows: counts[r.tier]=1+int(counts.get(r.tier,0))
	expect(rows.size()==15 and counts.values().count(3)==5,"three new full fixtures in every tier")
	for raw: Array in Edition.PREVIOUS: rows.append(Edition.previous_look(raw[0]))
	for data: Dictionary in rows:
		var key:=String(data.id)
		expect(not ids.has(key),"stable unique "+key)
		ids[key]=true
		for enabled: bool in [true,false]:
			Edition.apply(rig,key,enabled)
			var g:=rig.get_node_or_null("ToiletEdition")
			expect(g!=null,key+" has a rendered edition")
			if g==null: continue
			var fixture:=g.get_node("GlazedFixture") as MeshInstance3D
			var glaze:=fixture.get_surface_override_material(0) as ShaderMaterial
			var n:=fixture.mesh.get_surface_count()
			expect(n==7 and g.get_child_count()==1,key+" only seven opaque surfaces, one batch")
			expect(fixture.has_meta("solid_fixture") and fixture.cast_shadow==GeometryInstance3D.SHADOW_CASTING_SETTING_OFF and g.find_children("*","CollisionObject3D",true,false).is_empty(),key+" cannot affect aim or physics")
			expect(signature(rig)==bones,key+" passenger and sockets stay put")
			for i in 3:
				var piece:=rig.get_child(i) as MeshInstance3D
				expect(not piece.visible and original[i]==[piece.get_instance_id(),piece.mesh,piece.material_override,piece.transform],key+" stock components unchanged")
			expect(glaze!=null and glaze.shader == Edition.GLAZE,key+" actual object-UV shader")
			expect(glaze.get_shader_parameter("rarity")==Edition.TIERS.find(data.tier),key+" keeps the same authored print even with effects off")
			expect(glaze.get_shader_parameter("motion_layers")==(Edition.TIERS.find(data.tier) if enabled else 0),key+" freezes under reduced FX")
			if enabled:
				var mesh:=fixture.mesh as ArrayMesh
				var aabb:=mesh.get_aabb()
				expect(aabb.position.y>=-.3501 and aabb.end.y<=.850 and aabb.position.z>=-.62 and aabb.end.z<=.625 and aabb.size.x<.96,key+" within the stock rider envelope")
				var geometry:=0
				for s in n:
					var arrays:=mesh.surface_get_arrays(s)
					geometry+=int(arrays[Mesh.ARRAY_INDEX].size()/3.0) if arrays[Mesh.ARRAY_INDEX]!=null else int(arrays[Mesh.ARRAY_VERTEX].size()/3.0)
				triangles=maxi(triangles,geometry)
				expect(geometry<3300,key+" under 3300 triangles")
				form_meshes[g.get_meta("fixture_form")]=mesh.get_rid()
				var well:=mesh.surface_find_by_name("Porcelain well")
				var submerged:=mesh.surface_find_by_name("Waterline")
				expect(well>=0 and submerged>=0 and mesh.surface_get_arrays(well)[Mesh.ARRAY_VERTEX].size()>24,key+" has open bowl with concave inner surface and low water")
			if enabled and data.animated:
				var remember:=int(glaze.get_shader_parameter("motion_layers"))
				Edition.apply(rig,key,false)
				expect(glaze.get_shader_parameter("motion_layers")==remember,key+" a preview may freeze without mutating equipped shared material")
	Edition.apply(rig,"Classic")
	for i in 3: expect(rig.get_child(i).visible and rig.get_child(i).material_override==original[i][2],"Classic restores original object, including the lever")
	expect(rig.get_node_or_null("ToiletEdition")==null,"no edition under restored Classic")
	expect(form_meshes.size()>=17,"genuinely different fixture moulds: "+str(form_meshes.size()))
	if not frames_path.is_empty():
		await capture(rows)
	stage.queue_free(); game.queue_free(); await process_frame; await process_frame
	print("TOILET EDITIONS: ",checks," checks; ",failures," failed; forms ",form_meshes.size(),", max ",triangles," tris.")
	quit(0 if failures==0 else 1)
func capture(rows: Array[Dictionary]) -> void:
	# Render only the inspect viewport. The actual fixture art and production
	# collection lighting/camera demonstrate true Godot captures, not iPhone.
	game.hide()
	game.menu.hide()
	game.set_physics_process(false)
	root.disable_3d=true
	# Use production phone collection lighting, lens and angle. 208px cells
	# also make silhouette critique possible without claiming iPhone footage.
	var vp:=SubViewport.new()
	var side:=208
	vp.size=Vector2i(side,side); vp.own_world_3d=true
	vp.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	root.add_child(vp)
	var stage:=Node3D.new(); vp.add_child(stage)
	var env:=Environment.new()
	env.background_mode=Environment.BG_COLOR; env.background_color=Color("#eadfc7")
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR; env.ambient_light_color=Color("#d1e6ee")
	env.ambient_light_energy=.46
	var sky:=WorldEnvironment.new(); sky.environment=env; stage.add_child(sky)
	var light:=DirectionalLight3D.new(); light.rotation_degrees=Vector3(-45,-30,0); light.light_energy=1.5; stage.add_child(light)
	var cam:=Camera3D.new(); stage.add_child(cam); cam.projection=Camera3D.PROJECTION_ORTHOGONAL
	cam.size=1.63; cam.current=true
	var tag:=Label.new(); vp.add_child(tag); tag.position=Vector2(7,side-24)
	tag.add_theme_font_size_override("font_size",13); tag.add_theme_color_override("font_color",Color("#27464d"))
	game.toilet(stage,Vector3.ZERO,false)
	var fixture:=stage.get_child(stage.get_child_count()-1) as Node3D
	tag.visible=false
	for rear in [false,true]:
		cam.position=Vector3(1.4,1.15,2.0 if rear else -2.0); cam.look_at(Vector3(0,.23,0),Vector3.UP)
		var ladder:=Image.create(side*LADDER.size(),side,false,Image.FORMAT_RGB8)
		for i in LADDER.size():
			Edition.apply(fixture,LADDER[i],false)
			await process_frame; await RenderingServer.frame_post_draw; await RenderingServer.frame_post_draw
			var shot:=vp.get_texture().get_image()
			shot.convert(Image.FORMAT_RGB8)
			ladder.blit_rect(shot,Rect2i(0,0,side,side),Vector2i(side*i,0))
		var suffix:="-ladder-rear.png" if rear else "-ladder.png"
		expect(ladder.save_png(frames_path+suffix)==OK,"blind tier ladder output")
		print("Native tier ladder: ",frames_path+suffix)
	if ladder_only:
		vp.queue_free()
		return
	tag.visible=true
	for rear in [false,true]:
		var sheet:=Image.create(side*5,side*ceili(float(rows.size())/5.0),false,Image.FORMAT_RGB8)
		sheet.fill(Color("#eadfc7"))
		cam.position=Vector3(1.4,1.15,2.0 if rear else -2.0); cam.look_at(Vector3(0,.23,0),Vector3.UP)
		for i in rows.size():
			var row:=rows[i]
			Edition.apply(fixture,row.id,false)
			tag.text=row.name
			await process_frame; await RenderingServer.frame_post_draw
			var shot:=vp.get_texture().get_image()
			shot.convert(Image.FORMAT_RGB8)
			sheet.blit_rect(shot,Rect2i(0,0,side,side),Vector2i(i%5*side,floori(float(i)/5.0)*side))
		var suffix:="-rear.png" if rear else "-front.png"
		expect(sheet.save_png(frames_path+suffix)==OK,"contact sheet output")
		print("Native 3D contact sheet: ",frames_path+suffix)
	tag.visible=false
	cam.position=Vector3(1.4,1.15,-2.0); cam.look_at(Vector3(0,.23,0),Vector3.UP)
	for id: String in LADDER:
		for enabled: bool in [true,false]:
			Edition.apply(fixture,id,enabled)
			await process_frame; await RenderingServer.frame_post_draw
			var old:=vp.get_texture().get_image()
			var changed:=0
			# Royal sequences have moments of stillness. Sample multiple beats
			# so a rest in the sequence does not fail the movement assertion.
			for beat in (3 if enabled else 1):
				for i in 10: await RenderingServer.frame_post_draw
				var recent:=vp.get_texture().get_image()
				var delta:=0
				for xx in range(38,174,2):
					for yy in range(30,168,2):
						var before:=old.get_pixel(xx,yy); var after:=recent.get_pixel(xx,yy)
						if absf(before.r-after.r)+absf(before.g-after.g)+absf(before.b-after.b)>.020: delta+=1
				changed=maxi(delta,changed)
			var signature_moves: bool = enabled and id!=LADDER[0]
			expect((changed>3) if signature_moves else (changed==0),id+" native shader time / freeze "+str(changed))
			print("Native delta ",id," FX ",enabled,": ",changed," sampled pixel areas")
	vp.queue_free()
