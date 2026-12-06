extends RefCounted
## Visible low-poly body of an existing swing target. Its original collider,
## anchor origin, surface groups and broad central contact face stay in place.
const DISH := [[-0.5,0.98,0.90],[-0.22,1.0,0.96],[0.15,0.98,1.0],[0.5,0.88,0.86]]
const DUCT := [[-0.5,0.97,0.80],[-0.25,1.0,0.96],[0.0,1.0,1.0],[0.37,0.99,0.91],[0.5,0.98,0.74]]
const BRACKET := [[-0.5,0.95,0.94],[-0.31,1.0,1.0],[0.03,0.99,0.96],[0.20,0.93,0.79],[0.5,0.92,0.74]]
const CANOPY := [[-0.5,0.98,0.93],[-0.16,1.0,1.0],[0.18,0.98,0.97],[0.5,0.90,0.62]]
const ROCK := [[-0.5,0.94,0.91],[-0.19,1.0,0.97],[0.08,0.94,1.0],[0.34,0.99,0.91],[0.5,0.89,0.84]]
const RIB := [[-0.5,0.97,0.94],[-0.32,1.0,1.0],[0.26,0.98,0.97],[0.5,0.85,0.85]]

static func style(course: String, fixture: String, index: int) -> String:
	var name := fixture.to_lower()
	match course:
		"festival":
			return "dish" if index % 3 == 1 else "canopy"
		"laundry":
			return "bracket" if "rack" in name or "shelf" in name else "duct"
		"clock":
			return "rib" if "gear" in name or "bell" in name else "bracket"
		"gondola":
			return "canopy" if "hut" in name or "deck" in name else "rib"
		"orbit":
			return "dish" if "solar" in name or "array" in name or "dish" in name else "bracket"
		"pinball":
			return "dish" if index % 3 != 1 else "rib"
		"minigolf":
			return "canopy" if index % 3 == 1 else "rib"
		"aquarium":
			return "bracket" if "gantry" in name else "duct"
		"canopy":
			return "bracket" if "deck" in name or "roof" in name else "rock"
		"baggage":
			return "duct" if "belt" in name or "sort" in name else "rib"
		"hotel":
			return "canopy" if index % 3 != 1 else "bracket"
		"museum":
			return "bracket" if index % 3 == 1 else "rib"
		"desert":
			return "rock" if index in [2,3,6,10,11] else "bracket"
		"sewer":
			return "rib" if "gate" in name else "duct"
		"foundry":
			return "bracket" if index % 3 != 2 else "duct"
	return ""

static func apply(face: MeshInstance3D, size: Vector3, silhouette: String) -> void:
	if not is_instance_valid(face) or not face.mesh is BoxMesh or silhouette == "": return
	var profile: Array = BRACKET
	var corner := 0.08
	match silhouette:
		"dish":
			profile = DISH
			corner = 0.26
		"duct":
			profile = DUCT
			corner = 0.10
		"canopy":
			profile = CANOPY
			corner = 0.10
		"rock":
			profile = ROCK
			corner = 0.16
		"rib":
			profile = RIB
			corner = 0.09
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	surface.set_smooth_group(-1)
	var rings: Array[PackedVector3Array] = []
	for row: Array in profile:
		var x := size.x * 0.5 * float(row[1])
		var z := size.z * 0.5 * float(row[2])
		var y := size.y * float(row[0])
		var cut := minf(x,z) * corner
		rings.append(PackedVector3Array([
			Vector3(-x+cut,y,z),Vector3(x-cut,y,z),Vector3(x,y,z-cut),
			Vector3(x,y,-z+cut),Vector3(x-cut,y,-z),Vector3(-x+cut,y,-z),
			Vector3(-x,y,-z+cut),Vector3(-x,y,z-cut),
		]))
	for i in range(rings.size()-1):
		var lower := rings[i]
		var upper := rings[i+1]
		for k in lower.size():
			var n := (k+1) % lower.size()
			tri(surface, lower[k],upper[k],upper[n])
			tri(surface, lower[k],upper[n],lower[n])
	var low := rings[0]
	var high := rings[-1]
	for k in range(1,high.size()-1):
		tri(surface, low[0],low[k],low[k+1])
		tri(surface, high[0],high[k+1],high[k])
	surface.generate_normals()
	face.mesh = surface.commit()
	face.set_meta("grip_silhouette", silhouette)

static func tri(surface: SurfaceTool, a: Vector3, b: Vector3, c: Vector3):
	surface.add_vertex(a)
	surface.add_vertex(b)
	surface.add_vertex(c)

static func identify(game: Node3D, face: MeshInstance3D, course: String, size: Vector3, index: int):
	# Distinct hardware that is attached to a real receiver, never a false
	# handle lower than its collision. The plate's center remains legible.
	match course:
		"baggage":
			if index % 3 != 1: return
			var roller := CylinderMesh.new()
			roller.top_radius = 0.44
			roller.bottom_radius = 0.44
			roller.height = size.x*0.81
			roller.radial_segments = 10
			for z: float in [-size.z*.30,0.0,size.z*.30]:
				decoration(game,face,Vector3(0,size.y*0.49,z),roller,Color("#788d89")).rotation.z = PI*0.5
		"hotel":
			if index % 3 != 1: return
			for j in range(7):
				var tab := SphereMesh.new()
				tab.radial_segments = 8
				tab.rings = 4
				tab.radius = 0.7
				tab.height = 0.72
				var cloth := decoration(game,face,Vector3((j-3)*size.x*.114,-size.y*.18,size.z*.50-.11),tab,Color("#967283") if j%2 else Color("#af8f8c"))
				cloth.scale = Vector3(size.x*.087,0.96,0.25)
		"museum":
			if index % 4 != 2: return
			for side: float in [-1.0,1.0]:
				var medallion := CylinderMesh.new()
				medallion.top_radius = 0.62
				medallion.bottom_radius = 0.76
				medallion.height = 0.23
				medallion.radial_segments = 10
				decoration(game,face,Vector3(side*size.x*.32,0.03,size.z*.5-.04),medallion,Color("#dcc19a")).rotation.x = PI*0.5
		"foundry":
			if index % 3 != 0: return
			for side: float in [-1.0,1.0]:
				var flange := CylinderMesh.new()
				flange.top_radius = 0.63
				flange.bottom_radius = 0.72
				flange.height = 0.36
				flange.radial_segments = 8
				decoration(game,face,Vector3(side*size.x*.36,.14,size.z*.47),flange,Color("#596366")).rotation.x = PI*.5

static func decoration(game: Node3D, host: MeshInstance3D, at: Vector3, mesh: PrimitiveMesh, tint: Color) -> MeshInstance3D:
	var prop := game.part(host,at,mesh,tint) as MeshInstance3D
	prop.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	prop.set_meta("solid_fixture",true)
	return prop
