extends RefCounted
## One vertex-colour mesh per scenery group rather than a draw call per leaf,
## board or rock. Never add an aim shape merely because trim is visible.
var st := SurfaceTool.new()
var faces := 0
func _init(): st.begin(Mesh.PRIMITIVE_TRIANGLES)
func tri(a: Vector3,b: Vector3,c: Vector3,col: Color):
	var normal := (b-a).cross(c-a)
	if normal.length_squared()<0.000001:return
	normal=normal.normalized()
	for p: Vector3 in [a,c,b]:
		st.set_normal(normal);st.set_color(col.srgb_to_linear());st.add_vertex(p)
	faces+=1
func quad(a: Vector3,b: Vector3,c: Vector3,d: Vector3,col: Color):
	tri(a,b,c,col);tri(a,c,d,col)
func slab(p: Vector3,size: Vector3,col: Color,basis:=Basis.IDENTITY):
	var x:=basis.x*size.x*.5;var y:=basis.y*size.y*.5;var z:=basis.z*size.z*.5
	quad(p-x+y+z,p+x+y+z,p+x+y-z,p-x+y-z,col)
	quad(p-x-y-z,p+x-y-z,p+x-y+z,p-x-y+z,col.darkened(.06))
	quad(p-x-y+z,p+x-y+z,p+x+y+z,p-x+y+z,col)
	quad(p+x-y-z,p-x-y-z,p-x+y-z,p+x+y-z,col)
	quad(p+x-y+z,p+x-y-z,p+x+y-z,p+x+y+z,col)
	quad(p-x-y-z,p-x-y+z,p-x+y+z,p-x+y-z,col)
func tube(a: Vector3,b: Vector3,lo: float,hi: float,col: Color,n:=7,phase:=0.0,stretch:=1.0):
	var up:=a.direction_to(b)
	if up.is_zero_approx():return
	var right:=(Vector3.UP if absf(up.y)<0.94 else Vector3.FORWARD).cross(up).normalized()
	var depth:=up.cross(right)*stretch
	for i in n:
		var ang:=phase+TAU*i/n;var ang2:=phase+TAU*(i+1)/n
		var e:=cos(ang)*right+sin(ang)*depth;var f:=cos(ang2)*right+sin(ang2)*depth
		var c:=col.darkened(0.032 if i%3==0 else 0)
		quad(a+f*lo,b+f*hi,b+e*hi,a+e*lo,c)
		tri(b,b+e*hi,b+f*hi,col)
		tri(a,a+f*lo,a+e*lo,col)
func beam(a: Vector3,b: Vector3,w: float,h: float,col: Color):
	var z:=a.direction_to(b);if z.is_zero_approx():return
	var x:=Vector3.UP.cross(z).normalized()
	if x.is_zero_approx():x=Vector3.RIGHT
	var y:=z.cross(x).normalized()
	slab((a+b)*.5,Vector3(w,h,a.distance_to(b)),col,Basis(x,y,z))
func mound(p: Vector3,r: Vector3,col: Color,phase:=0.0,n:=8):
	var rings:=PackedFloat32Array([.07,.82,1,.63,.045])
	var ys:=PackedFloat32Array([-1,-.48,.05,.68,1.])
	for i in n:
		var ang:=phase+TAU*i/n;var end:=phase+TAU*(i+1)/n
		for k in 4:
			var a:=p+Vector3(cos(ang)*r.x*rings[k],r.y*ys[k],sin(ang)*r.z*rings[k])
			var b:=p+Vector3(cos(ang)*r.x*rings[k+1],r.y*ys[k+1],sin(ang)*r.z*rings[k+1])
			var c:=p+Vector3(cos(end)*r.x*rings[k+1],r.y*ys[k+1],sin(end)*r.z*rings[k+1])
			var d:=p+Vector3(cos(end)*r.x*rings[k],r.y*ys[k],sin(end)*r.z*rings[k])
			quad(a,b,c,d,col.darkened((3-k)*.035))
func finish(parent: Node, label: String, solid:=false) -> MeshInstance3D:
	if faces==0:return null
	st.index()
	var m:=MeshInstance3D.new();m.mesh=st.commit();m.name=label
	var mat:=StandardMaterial3D.new();mat.vertex_color_use_as_albedo=true;mat.vertex_color_is_srgb=true;mat.roughness=0.94
	mat.cull_mode=BaseMaterial3D.CULL_DISABLED
	m.material_override=mat;m.set_meta("solid_fixture",true);parent.add_child(m)
	if solid:
		m.create_trimesh_collision()
		var body: StaticBody3D=m.get_child(0)
		body.add_to_group("break_floor")
	return m
static func label(parent: Node3D,pos: Vector3,copy: String,col: Color,px: float, yaw:=0.0) -> Label3D:
	var l:=Label3D.new(); l.position=pos;l.text=copy;l.pixel_size=px;l.font_size=56;l.outline_size=2;l.modulate=col;l.outline_modulate=Color("#473e36")
	l.double_sided=true;l.rotation.y=yaw;l.fixed_size=false;l.shaded=false;parent.add_child(l)
	return l

# For the lobed cross section use the same convex hull for the rider/aim
# shape as for the visible timber. Rounded empty corners are not targets.
static func carve_wood(node: MeshInstance3D,size: Vector3,variant: int):
	var b:=new();var ring: Array[Vector3]=[];var high:=[];var low:=[]
	var outline:=[Vector2(-.50,-.15),Vector2(-.39,-.42),Vector2(-.13,-.50),
		Vector2(.23,-.48),Vector2(.45,-.32),Vector2(.50,-.06),Vector2(.42,.33),
		Vector2(.17,.50),Vector2(-.21,.46),Vector2(-.44,.28)]
	for v: Vector2 in outline:
		var p:=Vector3(v.x*size.x,0,v.y*size.z)
		if variant%2==1:p.z=-p.z
		ring.append(p)
		high.append(p*.96+Vector3.UP*size.y*.5)
		low.append(p*.92-Vector3.UP*size.y*.5)
	for j in ring.size():
		var k:=(j+1)%ring.size()
		var a:=ring[j];var c:=ring[k];var h1:Vector3=high[j];var h2:Vector3=high[k]
		var g1:Vector3=low[j];var g2:Vector3=low[k]
		var mid_a:=a+Vector3.UP*size.y*.19;var mid_b:=c+Vector3.UP*size.y*.19
		if variant%2:
			b.tri(Vector3.UP*size.y*.5,h1,h2,Color.WHITE)
			b.tri(Vector3.DOWN*size.y*.5,g2,g1,Color.WHITE)
			b.quad(h2,h1,mid_a,mid_b,Color.WHITE);b.quad(mid_b,mid_a,g1,g2,Color.WHITE)
		else:
			b.tri(Vector3.UP*size.y*.5,h2,h1,Color.WHITE)
			b.tri(Vector3.DOWN*size.y*.5,g1,g2,Color.WHITE)
			b.quad(h1,h2,mid_b,mid_a,Color.WHITE);b.quad(mid_a,mid_b,g2,g1,Color.WHITE)
	b.st.index();var mesh:=b.st.commit();node.mesh=mesh
	var body:=node.get_child(0) as StaticBody3D;var shape:=body.get_child(0) as CollisionShape3D
	shape.shape=mesh.create_convex_shape(true,false)

static func lashing(b,mid: Vector3,h:float,d:float,thickness:float,color:Color):
	var points:=[Vector3(0,-h*.9,-d*.68),Vector3(0,-h*.95,d*.68),Vector3(0,-h*.55,d*.94),
		Vector3(0,h*.22,d),Vector3(0,h*.94,d*.78),Vector3(0,h*.96,-d*.68),
		Vector3(0,h*.3,-d*.98),Vector3(0,-h*.47,-d*.92)]
	for j in points.size():b.tube(mid+points[j],mid+points[(j+1)%points.size()],thickness,thickness,color,6)
