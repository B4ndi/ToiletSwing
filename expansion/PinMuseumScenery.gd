extends RefCounted
## Low-poly brush for the arcade table and museum. All static ink is batched
## into one vertex-colored, render-only mesh; it never generates aim colliders.
var st := SurfaceTool.new()
var count := 0

func _init():
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

func tri(a: Vector3, b: Vector3, c: Vector3, shade: Color, outward: Vector3) -> void:
	var n := (c-a).cross(b-a)
	if n.length_squared() < 0.00001: return
	if n.dot(outward) < 0:
		var t := b
		b = c
		c = t
		n = -n
	n = n.normalized()
	for p: Vector3 in [a,b,c]:
		st.set_normal(n)
		st.set_color(shade.srgb_to_linear())
		st.add_vertex(p)
	count += 3

func quad(a: Vector3, b: Vector3, c: Vector3, d: Vector3, shade: Color, out: Vector3):
	tri(a,b,c,shade,out)
	tri(a,c,d,shade,out)

func block(p: Vector3, size: Vector3, shade: Color, pose := Basis.IDENTITY):
	var h := size * 0.5
	var verts: Array[Vector3] = []
	for y: float in [-1,1]:
		for z: float in [-1,1]:
			for x: float in [-1,1]:
				verts.append(p + pose * (Vector3(x,y,z)*h))
	for ids: Array in [[0,1,3,2],[4,6,7,5],[0,4,5,1],[2,3,7,6],[0,2,6,4],[1,5,7,3]]:
		var center := (verts[ids[0]] + verts[ids[2]])*0.5
		quad(verts[ids[0]],verts[ids[1]],verts[ids[2]],verts[ids[3]],shade,center-p)

func rod(a: Vector3, b: Vector3, r: float, shade: Color, sides := 7, end_r := -1.0):
	if a.distance_squared_to(b) < 0.0001: return
	var forward := a.direction_to(b)
	var tangent := forward.cross(Vector3.UP if absf(forward.y) < 0.91 else Vector3.RIGHT).normalized()
	var bitangent := forward.cross(tangent)
	var end := r if end_r < 0 else end_r
	for i in sides:
		var t := (tangent*cos(TAU*i/sides) + bitangent*sin(TAU*i/sides))
		var u := (tangent*cos(TAU*(i+1)/sides) + bitangent*sin(TAU*(i+1)/sides))
		quad(a+t*r,b+t*end,b+u*end,a+u*r,shade,t+u)
		tri(a,a+t*r,a+u*r,shade,-forward)
		tri(b,b+u*end,b+t*end,shade,forward)

func disc(c: Vector3, rx: float, rz: float, depth: float, shade: Color, edge: Color, sides := 36):
	for i in sides:
		var t := TAU * i / sides
		var u := TAU * (i+1) / sides
		var a := c+Vector3(cos(t)*rx,0,sin(t)*rz)
		var b := c+Vector3(cos(u)*rx,0,sin(u)*rz)
		tri(c,a,b,shade,Vector3.UP)
		quad(a,b,b-Vector3.UP*depth,a-Vector3.UP*depth,edge,0.5*(a+b)-c)

func ring(c: Vector3, rx: float, rz: float, w: float, shade: Color, sides := 36):
	for i in sides:
		var t := TAU*i/sides
		var u := TAU*(i+1)/sides
		var a := Vector3(cos(t),0,sin(t))
		var b := Vector3(cos(u),0,sin(u))
		quad(c+a*Vector3(rx,0,rz),c+b*Vector3(rx,0,rz),c+b*Vector3(rx-w,0,rz-w),c+a*Vector3(rx-w,0,rz-w),shade,Vector3.UP)

func path(points: Array, width: float, y: float, shade: Color, offset := 0.0):
	var prev: Array[Vector3] = []
	for i in range(points.size()):
		var a: Vector3 = points[maxi(i-1,0)]
		var b: Vector3 = points[i]
		var c: Vector3 = points[mini(i+1,points.size()-1)]
		var d: Vector3 = points[mini(i+2,points.size()-1)]
		for j in (1 if i == points.size()-1 else 4):
			var t := j*0.25
			var p := 0.5*((2*b)+(-a+c)*t+(2*a-5*b+4*c-d)*t*t+(-a+3*b-3*c+d)*t*t*t)
			var dir := 0.5*((-a+c)+2*(2*a-5*b+4*c-d)*t+3*(-a+3*b-3*c+d)*t*t)
			var right := Vector3(-dir.z,0,dir.x).normalized()
			p.y = y
			var left := p + right*(offset - width*0.5)
			var edge := p + right*(offset + width*0.5)
			if not prev.is_empty(): quad(prev[0],prev[1],edge,left,shade,Vector3.UP)
			prev = [left,edge]

func flush(host: Node3D, label: String) -> MeshInstance3D:
	var out := MeshInstance3D.new()
	out.name = label
	out.set_meta("solid_fixture",true)
	out.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.roughness = 0.91
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	out.material_override = mat
	if count: out.mesh = st.commit()
	host.add_child(out)
	return out

static func label(host: Node3D, p: Vector3, words: String, px: float, shade: Color, yaw := 0.0) -> Label3D:
	var out := Label3D.new()
	out.text = words
	out.font_size = 60
	out.pixel_size = px
	out.outline_size = 6
	out.outline_modulate = Color("#212637")
	out.modulate = shade
	out.position = p
	out.rotation.y = yaw
	host.add_child(out)
	return out
