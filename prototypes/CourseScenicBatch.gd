extends RefCounted
## A single low-poly, vertex-painted draw for distant scenery. No executable
## behaviour, no physics bodies, no new plunger targets. Positive Z faces camera
## on a nominal approach, with flat tints for phone-scale silhouettes.
var st := SurfaceTool.new()
var wrote := false

func _init():
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

func tri(a: Vector3,b: Vector3,c: Vector3,tint: Color) -> void:
	for v: Vector3 in [a,b,c]:
		st.set_color(tint)
		st.add_vertex(v)
	wrote = true

func quad(a: Vector3,b: Vector3,c: Vector3,d: Vector3,tint: Color) -> void:
	tri(a,b,c,tint)
	tri(a,c,d,tint)

func box(p: Vector3,size: Vector3,tint: Color) -> void:
	var l := p-size*0.5
	var r := p+size*0.5
	var a := Vector3(l.x,l.y,l.z)
	var b := Vector3(r.x,l.y,l.z)
	var c := Vector3(r.x,r.y,l.z)
	var d := Vector3(l.x,r.y,l.z)
	var e := Vector3(l.x,l.y,r.z)
	var f := Vector3(r.x,l.y,r.z)
	var g := Vector3(r.x,r.y,r.z)
	var h := Vector3(l.x,r.y,r.z)
	quad(e,h,g,f,tint)
	quad(a,b,c,d,tint.darkened(.16))
	quad(d,c,g,h,tint.lightened(.10))
	quad(a,e,f,b,tint.darkened(.24))
	quad(e,a,d,h,tint.darkened(.13))
	quad(f,g,c,b,tint.darkened(.20))

# Occupied 8-sided rectangular section: loft between face (+Z) and stern.
func hull(p: Vector3, half: Vector2, depth: float, corner: float, tint: Color) -> void:
	var w := half.x
	var h := half.y
	var c := minf(corner, minf(w,h)*.85)
	var profile := [Vector2(-w+c,-h),Vector2(w-c,-h),Vector2(w,-h+c),Vector2(w,h-c),Vector2(w-c,h),Vector2(-w+c,h),Vector2(-w,h-c),Vector2(-w,-h+c)]
	for i in profile.size():
		var a: Vector2 = profile[i]
		var b: Vector2 = profile[(i+1)%profile.size()]
		var va := p+Vector3(a.x,a.y,0)
		var vb := p+Vector3(b.x,b.y,0)
		tri(p,va,vb,tint)
		var inset := Vector3.FORWARD*depth
		quad(va,va+inset,vb+inset,vb,tint.darkened(.10+float(i%4)*.07))
		tri(p+inset,vb+inset,va+inset,tint.darkened(.20))

func finish(parent: Node3D,title: String) -> void:
	if not wrote: return
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	var g := MeshInstance3D.new()
	g.name = title
	g.mesh = st.commit()
	g.material_override = mat
	g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	g.set_meta("solid_fixture",true)
	parent.add_child(g)
