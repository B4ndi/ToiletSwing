extends RefCounted
## Distant venue fabric; not a playable catch. Close rider-facing surfaces
## are authored in their courses. The landing keeps its old collision.
static func crane(game: Node3D) -> void:
	var horizon := Node3D.new()
	horizon.name = "Harbour beyond delivery berth"
	game.add_child(horizon)
	var water := visual(game,horizon,Vector3(38,-29,-453),Vector3(680,0.18,430),Color("#6d9097"))
	water.material_override = preload("res://WaterLook.gd").surface("level4")
	water.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var islet := CylinderMesh.new()
	islet.top_radius = 1.0
	islet.bottom_radius = 1.08
	islet.height = 1.0
	islet.radial_segments = 23
	var bank := game.part(horizon,Vector3(29,-24.5,-468),islet,Color("#8c9d91")) as MeshInstance3D
	bank.scale = Vector3(189.0,11.5,79.0)
	bank.rotation.y = -0.15
	bank.set_meta("solid_fixture",true)
	# Three distinctly long, low transit sheds on ONE quay.
	for spec: Array in [[-63.0,-453.0,42.0,23.0,16.0],[-10.0,-483.0,40.0,24.0,13.0],[52.0,-458.0,47.0,19.0,16.0]]:
		var pos := Vector3(spec[0],-18.70,spec[1])
		var width: float = spec[2]
		var depth: float = spec[3]
		var tall: float = spec[4]
		visual(game,horizon,pos+Vector3.UP*(tall*0.5),Vector3(width,tall,depth),Color("#7c8683"))
		var cap := PrismMesh.new()
		cap.size = Vector3(width+1.6,tall*0.39,depth+2.0)
		var roof := game.part(horizon,pos+Vector3.UP*(tall*1.195),cap,Color("#566974")) as MeshInstance3D
		roof.set_meta("solid_fixture",true)
		for door in range(3):
			var trim := Vector3((door-1)*width*.245,tall*.26,depth*.50+.09)
			visual(game,horizon,pos+trim,Vector3(width*.17,tall*.47,.18),Color("#65787c"))
	# Silos and crane jibs break the rectilinear skyline without competing
	# with the playable orange boom or creating a fake grip.
	for j in range(3):
		var p := Vector3(91+10*j,-5.0+1.1*j,-461.0-6.3*j)
		var silo := CylinderMesh.new()
		silo.top_radius=4.75; silo.bottom_radius=5.3; silo.height=26.5+2.2*j
		silo.radial_segments=13
		var body := game.part(horizon,p,silo,Color("#748d8e")) as MeshInstance3D
		body.set_meta("solid_fixture",true)
		var head := CylinderMesh.new()
		head.top_radius=2.5;head.bottom_radius=4.9;head.height=2.9;head.radial_segments=13
		var top := game.part(horizon,p+Vector3.UP*(silo.height*0.5+1.4),head,Color("#536d78")) as MeshInstance3D
		top.set_meta("solid_fixture",true)
	for i in range(2):
		var base := Vector3(-113.0+247.0*i,-18.6,-452.0-13.0*i)
		var top := base + Vector3.UP*(34.0-3.0*i)
		var end := top + Vector3(-27.0 if i else 29.0,-4.0,-7.0)
		beam(game,horizon,base,top,1.9,Color("#54626a"))
		beam(game,horizon,top,end,1.4,Color("#54626a"))
		beam(game,horizon,base.lerp(top,.72),end.lerp(top,.36),0.80,Color("#54626a"))
		beam(game,horizon,end,end-Vector3.UP*10.0,0.19,Color("#54626a"))

static func visual(game: Node3D, venue: Node3D, p: Vector3, sz: Vector3, tint: Color) -> MeshInstance3D:
	var model := game.box(p,sz,tint,"",venue) as MeshInstance3D
	model.set_meta("solid_fixture",true)
	return model

static func beam(game: Node3D, venue: Node3D, a: Vector3, b: Vector3, width: float, tint: Color):
	var stick := visual(game,venue,(a+b)*0.5,Vector3(width,width,a.distance_to(b)),tint)
	stick.basis = Basis.looking_at(a.direction_to(b),Vector3.UP if absf(a.direction_to(b).y)<0.99 else Vector3.FORWARD)
