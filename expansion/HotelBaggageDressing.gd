extends RefCounted
## Private static scenery kit for the service-wing pair. Cubes/cylinders are
## batched by pigment, silhouette, and room; none becomes a fake rope target.
const Round := preload("res://RoundedCourseMesh.gd")
var world: Node3D
var game: Node3D
var groups := {}
var paints := {}
var shapes := {}
func _init(host: Node3D, root_name: String):
	game = host
	world=Node3D.new()
	world.name=root_name
	game.add_child(world)
func coat(color: Color) -> StandardMaterial3D:
	if not paints.has(color):
		var m := StandardMaterial3D.new()
		m.albedo_color=color
		m.roughness=0.94
		m.metallic_specular=0.12
		paints[color]=m
	return paints[color]
func silhouette(kind: String) -> Mesh:
	if not shapes.has(kind):
		var primitive: PrimitiveMesh
		if kind=="box":
			var cube:=BoxMesh.new()
			cube.size=Vector3.ONE
			primitive=cube
		elif kind=="ell":
			var ball:=SphereMesh.new()
			ball.radial_segments=12
			ball.rings=5
			ball.radius=0.5
			ball.height=1
			primitive=ball
		else:
			var drum:=CylinderMesh.new()
			drum.top_radius=0.5 if kind!="cone" else 0.05
			drum.bottom_radius=0.5
			drum.height=1
			drum.radial_segments=12
			primitive=drum
		shapes[kind]=primitive
	return shapes[kind]
func obj(kind: String,pos: Vector3,sz: Vector3,color: Color,rot:=Basis.IDENTITY):
	var bucket: String="%s_%s_%d" % [kind,color.to_html(),floori(-pos.z/65.0)]
	if not groups.has(bucket): groups[bucket]={"type":kind,"color":color,"poses":[]}
	groups[bucket].poses.append(Transform3D(rot*Basis.from_scale(sz),pos))
func cube(p: Vector3,size: Vector3,color: Color,yaw:=0.0):
	obj("box",p,size,color,Basis(Vector3.UP,yaw))
func cyl(p: Vector3,size: Vector3,color: Color):
	obj("cyl",p,size,color)
func ball(p: Vector3,size: Vector3,color: Color):
	obj("ell",p,size,color)
func rod(a: Vector3,b: Vector3,thick: float,color: Color):
	if a.distance_squared_to(b)<0.001:return
	obj("cyl",(a+b)*0.5,Vector3(thick,a.distance_to(b),thick),color,Basis(Quaternion(Vector3.UP,a.direction_to(b))))
func beam(a: Vector3,b: Vector3,w: float,h: float,color: Color):
	if a.distance_squared_to(b)<0.001: return
	obj("box",(a+b)*0.5,Vector3(w,h,a.distance_to(b)),color,Basis.looking_at(a.direction_to(b),Vector3.UP))
func text(pos: Vector3,words: String,scale_m: float,fg: Color,angle:=0.0):
	var label:=Label3D.new()
	label.position=pos
	label.font_size=88
	label.pixel_size=scale_m/88.0
	label.outline_size=6
	label.outline_modulate=Color("#302d39")
	label.modulate=fg
	label.text=words
	label.rotation.y=angle
	label.double_sided=false
	world.add_child(label)
func rounded(pos: Vector3,size: Vector3,radius: float,color: Color,nam: String) -> MeshInstance3D:
	return Round.place(world,pos,Round.prism(size,radius),coat(color),nam)
func paths(points: Array, y: float) -> PackedVector3Array:
	var pp:=PackedVector3Array()
	for p: Vector3 in points:pp.append(Vector3(p.x,y,p.z))
	return Round.sample_line(pp,5)
func strip(centers: PackedVector3Array,left: float,right: float,color: Color,nam: String,heights:=PackedFloat32Array()):
	var mesh:=SurfaceTool.new()
	mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
	var edge:=PackedVector3Array()
	for i in centers.size():
		var right_v: Vector3 = (centers[mini(centers.size()-1,i+1)]-centers[maxi(0,i-1)]).cross(Vector3.UP).normalized()
		var p:=centers[i]
		if heights.size()>i:p.y=heights[i]
		edge.append(p+right_v*left)
		edge.append(p+right_v*right)
	for i in centers.size()-1:
		var a:=i*2
		for j in [a,a+3,a+2,a,a+1,a+3]:
			mesh.set_normal(Vector3.UP)
			mesh.add_vertex(edge[j])
	var ins:=MeshInstance3D.new()
	ins.mesh=mesh.commit()
	var mat:=coat(color).duplicate() as StandardMaterial3D
	mat.cull_mode=BaseMaterial3D.CULL_DISABLED
	ins.material_override=mat
	ins.name=nam
	ins.set_meta("solid_fixture",true)
	world.add_child(ins)
func seal():
	for bucket: String in groups:
		var group: Dictionary=groups[bucket]
		var pile:=MultiMesh.new()
		pile.transform_format=MultiMesh.TRANSFORM_3D
		pile.mesh=silhouette(group.type)
		pile.instance_count=group.poses.size()
		for i in group.poses.size(): pile.set_instance_transform(i,group.poses[i])
		var prop:=MultiMeshInstance3D.new()
		prop.name=bucket
		prop.multimesh=pile
		prop.material_override=coat(group.color)
		prop.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		world.add_child(prop)

# Only named, visible environment features are given a fail surface. This
# layer is for rider contact, not loose aiming through the viewfinder.
func contact(pos:Vector3,shape:Shape3D,basis:Basis,tag:String):
	var body:=StaticBody3D.new()
	body.name=tag
	body.collision_layer=1<<8
	body.collision_mask=0
	body.add_to_group("break_floor")
	world.add_child(body,true)
	body.transform=Transform3D(basis,pos)
	var hull:=CollisionShape3D.new()
	hull.shape=shape
	body.add_child(hull)
func deck_contact(a:Vector3,b:Vector3,width:float,height:float,tag:String):
	var shape:=BoxShape3D.new()
	shape.size=Vector3(width,height,a.distance_to(b)+0.01)
	contact((a+b)*0.5,shape,Basis.looking_at(a.direction_to(b),Vector3.UP),tag)
func ellipse_contact(center:Vector3,rx:float,rz:float,height:float,tag:String):
	var pts:=PackedVector3Array()
	for h in [-1,1]:
		for i in 16:
			var angle:=TAU*i/16.0
			pts.append(Vector3(rx*cos(angle),h*height*0.5,rz*sin(angle)))
	var hull:=ConvexPolygonShape3D.new()
	hull.points=pts
	contact(center,hull,Basis.IDENTITY,tag)
