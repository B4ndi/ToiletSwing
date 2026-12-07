extends SceneTree
## Native framebuffer regression. Looks at actual rendered pixels of all 32
## dressable riders on unmodified production meshes, pinned camera and lights.
## Run with a display (e.g. Xvfb / Xorg), optional: -- --sheet=/tmp/riders.png
const Edition:=preload("res://RiderEdition.gd")
const Reward:=preload("res://SkinReward.gd")
const COLS:=8
const ROWS:=4
const CELL:=Vector2i(154,200)
const REFERENCE := ["diner_dash","mushroom_forager","Frostbite","spooder_swing","royal_high_tea"]
const STUDY := ["Frostbite","spooder_swing","royal_high_tea"]
var failures:=0
var checks:=0

func _initialize() -> void: call_deferred("run")

func test(ok: bool, text: String) -> void:
	checks+=1
	if not ok:
		failures+=1
		push_error("Rider framebuffer: "+text)

func capture(v: SubViewport) -> Image:
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var img:=v.get_texture().get_image()
	img.convert(Image.FORMAT_RGB8)
	return img

func changed(a: PackedByteArray,b: PackedByteArray, tile: int) -> int:
	@warning_ignore("integer_division")
	var y_start: int = (tile / COLS)*CELL.y
	var x_start: int = (tile % COLS)*CELL.x
	var diff:=0
	for y in range(y_start+12,y_start+CELL.y-28):
		for x in range(x_start+7,x_start+CELL.x-7):
			var off: int=(y*CELL.x*COLS+x)*3
			var delta:=absi(a[off]-b[off])+absi(a[off+1]-b[off+1])+absi(a[off+2]-b[off+2])
			if delta>11: diff+=1
	return diff

func freeze_clock(seat: Node3D, t: float) -> void:
	# Duplicate the cached paint before freezing an isolated preview. Gameplay
	# and neighboring previews continue to use the usual render clock.
	var bone: Node3D
	for child in seat.get_children():
		if child is Node3D and child.has_meta("collision_size"):
			bone=child
			break
	if not bone: return
	var body:=bone.get_child(0) as MeshInstance3D
	var paint:=body.material_override as ShaderMaterial
	var independent:=paint.duplicate() as ShaderMaterial
	independent.set_shader_parameter("clock_override",t)
	body.material_override=independent

func ref_id(key: String) -> String:
	return key if key=="Frostbite" else "locker_r_"+key

func run() -> void:
	if DisplayServer.get_name()=="headless":
		printerr("Rider framebuffer regressions require a native display, not --headless.")
		quit(2); return
	change_scene_to_file("res://GiantBathroom.tscn")
	await scene_changed
	var game:=current_scene
	game.process_mode=Node.PROCESS_MODE_DISABLED
	game.hide()
	var view:=SubViewport.new()
	view.size=CELL*Vector2i(COLS,ROWS); view.own_world_3d=true
	view.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	view.msaa_3d=Viewport.MSAA_2X
	root.add_child(view)
	var stage:=Node3D.new(); view.add_child(stage)
	var env:=Environment.new()
	env.background_mode=Environment.BG_COLOR; env.background_color=Color("#e8e5d9")
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color=Color("#f0eff5"); env.ambient_light_energy=.80
	var world:=WorldEnvironment.new(); world.environment=env; stage.add_child(world)
	var key:=DirectionalLight3D.new(); stage.add_child(key)
	key.rotation_degrees=Vector3(-45,-29,0);key.light_energy=.93
	var fill:=DirectionalLight3D.new(); stage.add_child(fill)
	fill.rotation_degrees=Vector3(-20,135,0);fill.light_energy=.24
	var cam:=Camera3D.new(); stage.add_child(cam)
	var center:=Vector3(0,.58,0)
	cam.position=center+Vector3(2.05,1.30,-6.0); cam.look_at(center)
	cam.projection=Camera3D.PROJECTION_ORTHOGONAL
	var high:=2.40
	var wide:=high*CELL.x/CELL.y
	cam.size=high*ROWS;cam.current=true
	var data:=Reward.entries("rider").filter(func(r):return not r.starter)
	data.sort_custom(func(a,b):
		if a.tier==b.tier:return a.name<b.name
		return Edition.TIERS.find(a.tier)<Edition.TIERS.find(b.tier))
	var rigs:Array[Node3D]=[]
	var max_tris:=0
	var max_draws:=0
	for i in data.size():
		var entry:Dictionary=data[i]
		var parent:=Node3D.new();stage.add_child(parent)
		var x:=i%COLS;var y:=floori(float(i)/COLS)
		parent.position=cam.basis.x*(x+.5-COLS*.5)*wide+cam.basis.y*(ROWS*.5-y-.50)*high
		var rig:Node3D=game.build_rider_skin_preview(parent,entry.id)
		# No toilet in this dressing-room contact sheet. Live toilet materials,
		# wheel and production atlas have isolated tests of their own.
		for child:Node in rig.get_children():
			if child is Node3D and not child.has_meta("collision_size"):child.hide()
		rigs.append(rig)
		var art:=rig.find_child("RiderEditionHat",true,false) as MeshInstance3D
		test(art!=null,entry.name+" hat on actual production rig")
		if art!=null:
			var mesh:=art.mesh
			var tris:=0
			for j in mesh.get_surface_count():
				var arrays:=mesh.surface_get_arrays(j)
				var indices:Variant=arrays[Mesh.ARRAY_INDEX]
				var verts:PackedVector3Array=arrays[Mesh.ARRAY_VERTEX]
				tris+=floori((indices.size() if indices!=null else verts.size())/3.0)
			max_tris=maxi(tris,max_tris);max_draws=maxi(max_draws,mesh.get_surface_count())
			test(tris<=3200 and mesh.get_surface_count()<=6,entry.name+" per-hat mesh budget (%d/%d)"%[tris,mesh.get_surface_count()])
		var caption:=Label.new();view.add_child(caption)
		caption.text=entry.name;caption.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
		caption.add_theme_color_override("font_color",Color("#34394c"));caption.add_theme_font_size_override("font_size",13)
		caption.size=Vector2(CELL.x,24);caption.position=Vector2(x*CELL.x,(y+1)*CELL.y-22)
	test(data.size()==32,"32 nonstarter riders")
	var sheet:=""
	var reference:=""
	var phases:=""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--sheet="):sheet=a.trim_prefix("--sheet=")
		if a.begins_with("--reference="):reference=a.trim_prefix("--reference=")
		if a.begins_with("--phases="):phases=a.trim_prefix("--phases=")
	# Sample actual rasterized artwork at representative times, not a shader
	# uniform count or an assertion that TIME is used. Multi-beat holds are
	# intended to be still, and don't lend themselves to a random wait time.
	var comparison: Array[PackedByteArray] = []
	for t: float in [0.48,1.39,2.16,2.88]:
		for rig: Node3D in rigs: freeze_clock(rig,t)
		var image:=await capture(view)
		comparison.append(image.get_data())
		if t==2.88 and not sheet.is_empty():test(image.save_png(sheet)==OK,"save native contact sheet")
	var moving:=0
	for i in data.size():
		var entry:Dictionary=data[i]
		var impact:=0
		for j in range(1,comparison.size()): impact=maxi(impact,changed(comparison[0],comparison[j],i))
		if entry.animated:
			test(impact>=30,entry.name+" visible material motion (changed pixels: %s)"%impact)
			moving+=1
		else:test(impact<=2,entry.name+" static early-tier finish (changed pixels: %s)"%impact)
		game.apply_rider_skin(rigs[i],entry.id,false)
	for rig: Node3D in rigs: freeze_clock(rig,.77)
	var still1:=await capture(view)
	for rig: Node3D in rigs: freeze_clock(rig,3.63)
	var still2:=await capture(view)
	var sa:=still1.get_data();var sb:=still2.get_data()
	for i in data.size():
		var diff:=changed(sa,sb,i)
		test(diff<=2,data[i].name+" effect setting freezes material pixels ("+str(diff)+")")
	# Real in-engine side-by-side reference, framed at phone portrait scale.
	# All labels/rarity borders off. Cropped to the identical hat/torso region.
	if not reference.is_empty() or not phases.is_empty():
		for child in view.get_children():
			if child is Label: child.hide()
		for rig in rigs: rig.get_parent().hide()
		await studies(game, view, stage, cam, reference, phases)
	print("Native rider framebuffer: ",checks," checks; ",moving," animated / ",data.size()-moving,
		" static looks; max ",max_tris," triangles, ",max_draws," opaque hat surfaces. Failures=",failures)
	view.queue_free();game.queue_free()
	await process_frame
	await process_frame
	quit(1 if failures else 0)

func studies(game: Node, view: SubViewport, stage: Node3D, cam: Camera3D, path: String, phases: String) -> void:
	var stencil_size:=Vector2i(206,290)
	var height:=1.51
	var width:=height*float(stencil_size.x)/float(stencil_size.y)
	var front:=Vector3(0,1.085,0)
	cam.position=front+Vector3(.88,.80,-7.0);cam.look_at(front)
	if not path.is_empty():
		var cols:=REFERENCE.size()
		view.size=Vector2i(stencil_size.x*cols,stencil_size.y)
		cam.size=height
		var reference:=Node3D.new();stage.add_child(reference)
		for i in cols:
			var parent:=Node3D.new();reference.add_child(parent)
			parent.position=cam.basis.x*(i+.5-cols*.5)*width
			var seat: Node3D=game.build_rider_skin_preview(parent,ref_id(REFERENCE[i]))
			for child in seat.get_children():
				if child is Node3D and not child.has_meta("collision_size"):child.hide()
			freeze_clock(seat,2.86 if i==4 else (2.52 if i==3 else 1.05))
		var picture:=await capture(view)
		test(picture.save_png(path)==OK,"saved unlabeled five-tier art comparison")
		reference.hide()

	var timeline := [[3.17,0.75,1.16],[.37,1.51,2.45],[.47,1.77,2.79]]
	if phases.is_empty(): return
	var cols:=3
	var rows:=3
	var composite:=Image.create(stencil_size.x*cols,stencil_size.y*rows,false,Image.FORMAT_RGB8)
	view.size=Vector2i(stencil_size.x*cols,stencil_size.y)
	cam.size=height
	for y in rows:
		var study:=Node3D.new();stage.add_child(study)
		for x in cols:
			var parent:=Node3D.new();study.add_child(parent)
			parent.position=cam.basis.x*(x+.5-cols*.5)*width
			var seat: Node3D=game.build_rider_skin_preview(parent,ref_id(STUDY[y]))
			for child in seat.get_children():
				if child is Node3D and not child.has_meta("collision_size"):child.hide()
			freeze_clock(seat,timeline[y][x])
		var raster:=await capture(view)
		composite.blit_rect(raster,Rect2i(Vector2i.ZERO,view.size),Vector2i(0,y*stencil_size.y))
		study.hide()
		study.queue_free()
	test(composite.save_png(phases)==OK,"saved true shader phase frames")
	var phase_data:=composite.get_data()
	for y in rows:
		for pair in 2:
			var differing:=phase_difference(phase_data,stencil_size,cols,y,pair,pair+1)
			test(differing>96,STUDY[y]+" visually distinct phases %s/%s (%s changed pixels)"%[pair,pair+1,differing])

	# Confirm the same three effects actually move with the GL render clock
	# unfrozen in production materials as well as at exact authored phases.
	var live:=Node3D.new();stage.add_child(live)
	for x in cols:
		var parent:=Node3D.new();live.add_child(parent)
		parent.position=cam.basis.x*(x+.5-cols*.5)*width
		var seat: Node3D=game.build_rider_skin_preview(parent,ref_id(STUDY[x]))
		for child in seat.get_children():
			if child is Node3D and not child.has_meta("collision_size"):child.hide()
	var source:=await capture(view)
	var samples:Array[Image]=[]
	for step in 3:
		for frame in 39: await process_frame
		samples.append(await capture(view))
	for x in cols:
		var impact:=0
		for sim in samples:
			impact=maxi(impact,real_time_difference(source,sim,stencil_size,x))
		test(impact>96,STUDY[x]+" native clock animation in ~2 seconds (%s changed pixels)"%impact)
	live.queue_free()

func real_time_difference(a: Image,b: Image,tile: Vector2i, col: int) -> int:
	var x0:=col*tile.x
	var change:=0
	for y in range(104,254):
		for x in range(x0+48,x0+tile.x-48):
			var v:=Vector3(a.get_pixel(x,y).r,a.get_pixel(x,y).g,a.get_pixel(x,y).b)
			var w:=Vector3(b.get_pixel(x,y).r,b.get_pixel(x,y).g,b.get_pixel(x,y).b)
			if v.distance_squared_to(w)>.006: change+=1
	return change

func phase_difference(raw: PackedByteArray, tile: Vector2i, cols: int, row: int, first: int, next: int) -> int:
	var count:=0
	for y in range(89,246):
		for x in range(45,tile.x-45):
			var off: int=((y+row*tile.y)*tile.x*cols+x)*3
			var a:=off+first*tile.x*3
			var b:=off+next*tile.x*3
			var diff:=absi(raw[a]-raw[b])+absi(raw[a+1]-raw[b+1])+absi(raw[a+2]-raw[b+2])
			if diff>18:count+=1
	return count
