extends RefCounted
## Low-poly static scenery in two draw surfaces. No decorative item is an
## aim target or a collider. Coordinates are deliberately shared with the
## playable route and field mouths instead of decorating a rectangular arena.
var triangles := PackedVector3Array()
var colors := PackedColorArray()
var glass_triangles := PackedVector3Array()
var glass_colors := PackedColorArray()
var root: Node3D

func _init(parent:Node3D, label:String):
	root=Node3D.new();root.name=label;parent.add_child(root)

func tri(a:Vector3,b:Vector3,c:Vector3,tint:Color):
	var ns:Vector3=(b-a).cross(c-a)
	if ns.length_squared()<0.00001: return
	var k:=0.86+0.14*absf(ns.normalized().dot(Vector3(-0.35,0.83,0.43)))
	var paint:=Color(tint.r*k,tint.g*k,tint.b*k,tint.a)
	if tint.a<0.99:
		glass_triangles.append(a);glass_triangles.append(b);glass_triangles.append(c)
		glass_colors.append(paint);glass_colors.append(paint);glass_colors.append(paint)
	else:
		triangles.append(a);triangles.append(b);triangles.append(c)
		colors.append(paint);colors.append(paint);colors.append(paint)

func quad(a:Vector3,b:Vector3,c:Vector3,d:Vector3,tint:Color):
	tri(a,b,c,tint);tri(a,c,d,tint)

func frame(at:Vector3,side:Vector3,up:Vector3,depth:Vector3,paint:Color):
	var pts: Array[Vector3]=[]
	for k in 8:
		pts.append(at + side*(1 if k&1 else -1) + up*(1 if k&2 else -1) + depth*(1 if k&4 else -1))
	for f in [[0,1,3,2],[6,7,5,4],[2,3,7,6],[4,5,1,0],[0,2,6,4],[1,5,7,3]]:
		quad(pts[f[0]],pts[f[1]],pts[f[2]],pts[f[3]],paint)

func box(at:Vector3,size:Vector3,paint:Color):
	frame(at,Vector3.RIGHT*size.x/2,Vector3.UP*size.y/2,Vector3.BACK*size.z/2,paint)

func beam(a:Vector3,b:Vector3,r:float,tint:Color,r2:float=-1.0,segments:int=6):
	var delta:=b-a
	if delta.length()<0.001:return
	if r2<0:r2=r
	var d:=delta.normalized()
	var u:=d.cross(Vector3.UP if absf(d.y)<0.90 else Vector3.BACK).normalized()
	var v:=d.cross(u).normalized()
	for i in segments:
		var first:=u*cos(i*TAU/segments)+v*sin(i*TAU/segments)
		var second:=u*cos((i+1)*TAU/segments)+v*sin((i+1)*TAU/segments)
		quad(a+r*first,a+r*second,b+r2*second,b+r2*first,tint)
		tri(b,b+first*r2,b+second*r2,tint)
		tri(a,a+second*r,a+first*r,tint)

func ellipsoid(at:Vector3,size:Vector3,tint:Color,steps:int=12,lats:int=6):
	for k in lats:
		var a:=PI*k/lats; var b:=PI*(k+1)/lats
		for j in steps:
			var lo:=TAU*j/steps;var hi:=TAU*(j+1)/steps
			quad(at+size*Vector3(sin(a)*cos(lo),cos(a),sin(a)*sin(lo)),
				at+size*Vector3(sin(a)*cos(hi),cos(a),sin(a)*sin(hi)),
				at+size*Vector3(sin(b)*cos(hi),cos(b),sin(b)*sin(hi)),
				at+size*Vector3(sin(b)*cos(lo),cos(b),sin(b)*sin(lo)),tint)

func disk(at:Vector3,rx:float,rz:float,tint:Color,segments:int=36):
	for j in segments:
		var a:=TAU*j/segments;var b:=TAU*(j+1)/segments
		tri(at,at+Vector3(rx*cos(a),0,rz*sin(a)),at+Vector3(rx*cos(b),0,rz*sin(b)),tint)

func rim(at:Vector3,a:Vector3,b:Vector3,tube:float,paint:Color,steps:int,angle0:float=0.0,angle1:float=TAU):
	for j in steps:
		var u:=lerpf(angle0,angle1,float(j)/steps)
		var v:=lerpf(angle0,angle1,float(j+1)/steps)
		beam(at+a*cos(u)+b*sin(u),at+a*cos(v)+b*sin(v),tube,paint)

func label(at:Vector3, caption:String, color:Color, size:float, direction:Vector3 = Vector3.BACK):
	var text:=Label3D.new()
	root.add_child(text);text.text=caption;text.font_size=56;text.pixel_size=size/56.0
	text.modulate=color;text.outline_size=8;text.outline_modulate=Color("#18353d")
	text.position=at;text.double_sided=true
	text.basis=Basis.looking_at(direction,Vector3.UP,true)

func bake(parent:Node3D = null):
	if parent==null:parent=root
	_bake(parent,triangles,colors,false);_bake(parent,glass_triangles,glass_colors,true)
	triangles.clear();colors.clear();glass_triangles.clear();glass_colors.clear()

func _bake(parent:Node3D,points:PackedVector3Array,paint:PackedColorArray,alpha:bool):
	if points.is_empty():return
	var arr:=[];arr.resize(Mesh.ARRAY_MAX);arr[Mesh.ARRAY_VERTEX]=points;arr[Mesh.ARRAY_COLOR]=paint
	var mesh:=ArrayMesh.new();mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arr)
	var mat:=StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo=true;mat.vertex_color_is_srgb=true
	mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED;mat.cull_mode=BaseMaterial3D.CULL_DISABLED
	if alpha:mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	mesh.surface_set_material(0,mat)
	var model:=MeshInstance3D.new();model.mesh=mesh;model.set_meta("solid_fixture",true)
	model.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	model.name="WindowGlass" if alpha else "SculptedScenery"
	parent.add_child(model)

## Catmull sampling of varying-width route features. Arc sides remain
## tangent to the local path; they do not inherit the world/grid axes.
static func samples(start:Vector3,anchors:Array,goal:Vector3) -> Array[Vector3]:
	var path:Array[Vector3]=[start]
	for t in anchors:path.append(t[1])
	path.append(goal)
	var out:Array[Vector3]=[]
	for k in range(path.size()-1):
		var a:=path[k];var b:=path[k+1]
		for j in 4:
			out.append(a.cubic_interpolate(b,path[maxi(0,k-1)],path[mini(k+2,path.size()-1)],j/4.0))
	out.append(goal);return out

static func side_at(path:Array[Vector3],i:int) -> Vector3:
	var axis:Vector3=(path[mini(i+1,path.size()-1)]-path[maxi(0,i-1)]).slide(Vector3.UP).normalized()
	return Vector3(-axis.z,0,axis.x)

## Keep the actual reachable plate and its central aim surface intact.
## A milled bevel and colored underside give the rectangular contact box a
## physical silhouette instead of a generic, unlit prototyping cube.
static func grip_plate(model:MeshInstance3D,dims:Vector3,cap:Color,wall:Color,underside:Color):
	if not model:return
	var builder:=new(model,"Plate Mesh Source")
	var hx:=dims.x*.5;var hy:=dims.y*.5;var hz:=dims.z*.5
	var corner:=minf(.72,hz*.29)
	var outline: Array[Vector2]=[Vector2(-hx+corner,-hz),Vector2(hx-corner,-hz),Vector2(hx,-hz+corner),Vector2(hx,hz-corner),Vector2(hx-corner,hz),Vector2(-hx+corner,hz),Vector2(-hx,hz-corner),Vector2(-hx,-hz+corner)]
	for j in 8:
		var a:=outline[j]; var b:=outline[(j+1)%8]
		var ta:=Vector3(a.x*.96,hy,a.y*.92); var tb:=Vector3(b.x*.96,hy,b.y*.92)
		var am:=Vector3(a.x,hy-.20,a.y); var bm:=Vector3(b.x,hy-.20,b.y)
		var al:=Vector3(a.x,-hy+.20,a.y); var bl:=Vector3(b.x,-hy+.20,b.y)
		var ba:=Vector3(a.x*.98,-hy,a.y*.96);var bb:=Vector3(b.x*.98,-hy,b.y*.96)
		builder.tri(Vector3.UP*hy,ta,tb,cap);builder.quad(ta,tb,bm,am,cap)
		builder.quad(am,bm,bl,al,wall);builder.quad(al,bl,bb,ba,underside)
		builder.tri(Vector3.DOWN*hy,ba,bb,underside)
	builder.bake()
	var source:=builder.root.get_child(0) as MeshInstance3D
	model.mesh=source.mesh;model.material_override=null
	model.remove_child(builder.root);builder.root.free()
