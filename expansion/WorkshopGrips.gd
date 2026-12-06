extends RefCounted
## Compact compound anchors: the visible barrel, stamped jaw, timber skid or
## tube is also the grabbable AND solid shape. A wrench hole has no collider.
const SAFETY:=Color("#f2bd68")
const IRON:=Color("#44505a")
const SILVER:=Color("#b6c7bf")
const ORANGE:=Color("#cd6a42")
const BLUE:=Color("#488e91")
const WHITE:=Color("#fff0ca")
const YELLOW:=Color("#e3a748")
const GRIP:=Color("#556c66")
const ASPHALT:=Color("#55535b")
var host:Node3D
var root:Node3D
var body:StaticBody3D
var paints:Dictionary={}
var buckets:Dictionary={}
var zone:=0
func _init(g:Node3D): host=g
func coat(c:Color) -> StandardMaterial3D:
	if not paints.has(c):
		var p:=StandardMaterial3D.new()
		p.albedo_color=c;p.roughness=.94;p.metallic_specular=.12
		paints[c]=p
	return paints[c]
func begin(rec:Array,first:bool):
	root=Node3D.new(); root.name=rec[0];host.add_child(root);root.position=rec[1]
	body=StaticBody3D.new();body.name="GripSurface";root.add_child(body);body.add_to_group("fixture")
	if first:host.mark_first_beam(root)
func part(p:Vector3,mesh:Mesh,shape:Shape3D,c:Color,basis:=Basis.IDENTITY):
	# Batch static visible pieces by local run of stations and pigment. Each
	# collider remains the exact unscaled primitive beneath its own named grip.
	var cyl:=mesh is CylinderMesh
	var scale_:Vector3=Vector3(mesh.top_radius*2,mesh.height,mesh.top_radius*2) if cyl else mesh.size
	var key:="%s_%s_%d"%["round" if cyl else "square",c.to_html(false),zone]
	if not buckets.has(key):buckets[key]={"round":cyl,"paint":c,"poses":[]}
	buckets[key].poses.append(Transform3D(basis*Basis.from_scale(scale_),root.position+p))
	if shape!=null:
		var solid:=CollisionShape3D.new();solid.shape=shape
		body.add_child(solid);solid.transform=Transform3D(basis,p)
func seal():
	var box:=BoxMesh.new();box.size=Vector3.ONE
	var cyl:=CylinderMesh.new();cyl.radial_segments=12;cyl.rings=1;cyl.top_radius=.5;cyl.bottom_radius=.5;cyl.height=1
	var model:=Node3D.new();model.name="WorkingGripSilhouettes";host.add_child(model)
	for key:String in buckets:
		var data:Dictionary=buckets[key]
		var mm:=MultiMesh.new();mm.transform_format=MultiMesh.TRANSFORM_3D
		mm.mesh=cyl if data.round else box; mm.instance_count=data.poses.size()
		for i in data.poses.size():mm.set_instance_transform(i,data.poses[i])
		var ins:=MultiMeshInstance3D.new();ins.name=key;ins.multimesh=mm
		ins.material_override=coat(data.paint);model.add_child(ins)
func cube(p:Vector3,s:Vector3,c:Color,basis:=Basis.IDENTITY,solid:=true):
	var m:=BoxMesh.new(); m.size=s
	var sh:=BoxShape3D.new(); sh.size=s
	part(p,m,sh if solid else null,c,basis)
func rod(a:Vector3,b:Vector3,r:float,c:Color):
	var h:=a.distance_to(b);if h<.01:return
	var m:=CylinderMesh.new();m.height=h;m.radial_segments=12;m.rings=1;m.top_radius=r;m.bottom_radius=r
	var sh:=CylinderShape3D.new();sh.height=h;sh.radius=r
	part((a+b)*.5,m,sh,c,Basis(Quaternion(Vector3.UP,a.direction_to(b))))
func bar(a:Vector3,b:Vector3,w:float,h:float,c:Color):
	var bse:=Basis(Quaternion(Vector3.BACK,a.direction_to(b)))
	cube((a+b)*.5,Vector3(w,h,a.distance_to(b)),c,bse)
func ring(center:Vector3,radius:float,tube:float,start:float,end:float,n:int,c:Color):
	# In the XY plane. In particular, looking through the eye is not a hit.
	for j in n:
		var q:=lerpf(start,end,float(j)/n);var t:=lerpf(start,end,float(j+1)/n)
		rod(center+Vector3(cos(q),sin(q),0)*radius,center+Vector3(cos(t),sin(t),0)*radius,tube,c)
func road(rec:Array,idx:int):
	zone=floori(idx/5.0);begin(rec,idx==0)
	match String(rec[0]):
		"WorkZone","RockfallSign","BreakwaterSign","QuarryLookout","LowerReturn","DepotSign":
			# Real folded steel direction board, amber corner lights, pole mount.
			cube(Vector3.ZERO,Vector3(10.8,3.0,.82),IRON)
			cube(Vector3(0,0,.42),Vector3(10.2,2.55,.12),ORANGE,Basis.IDENTITY,false)
			cube(Vector3(0,0,-.42),Vector3(10.2,2.55,.12),ORANGE,Basis.IDENTITY,false)
			for side in [-1,1]:
				for j in 3:
					var x:float=(j-1)*2.9
					bar(Vector3(x-.63,.85,side*.51),Vector3(x+.63,0,side*.51),.36,.36,WHITE)
					bar(Vector3(x+.63,0,side*.51),Vector3(x-.63,-.85,side*.51),.36,.36,WHITE)
				rod(Vector3(side*4.7,1.48,0),Vector3(side*4.7,2.22,0),.34,SAFETY)
		"CutBank","SurveyStation","HairpinApex","LowerCut","DrillMast":
			# Hanging rock anchor: chunky C-hook with an actual gap to the right.
			rod(Vector3(-4.2,.9,0),Vector3(.65,.9,0),1.60,ORANGE)
			ring(Vector3(1.55,-.13,0),1.95,.71,deg_to_rad(105),deg_to_rad(366),7,IRON)
			rod(Vector3(-3,1.5,0),Vector3(-3,3.5,0),.45,SILVER)
		"BridgeAbutment","WestDerrick","SwitchbackEntry","LowerGantry","BlastingFlag":
			# An open triangular truss, not an opaque platform.
			for z in [-1.4,1.4]:
				rod(Vector3(-6,-.64,z),Vector3(6,-.64,z),.47,ORANGE)
			rod(Vector3(-6,1.5,0),Vector3(6,1.5,0),.52,SAFETY)
			for x in [-6,-3,0,3]:
				for z in [-1.4,1.4]:
					rod(Vector3(x,-.64,z),Vector3(x+1.5,1.5,0),.26,IRON)
					rod(Vector3(x+1.5,1.5,0),Vector3(x+3,-.64,z),.26,IRON)
		_:
			# Cable sheave axle and flange with recesses and outlined hubs.
			rod(Vector3(-5,0,0),Vector3(5,0,0),1.37,ASPHALT)
			for x in [-4,4]:
				rod(Vector3(x-.55,0,0),Vector3(x+.55,0,0),2.22,ORANGE)
				rod(Vector3(x*1.12-.25,0,0),Vector3(x*1.12+.25,0,0),.78,SAFETY)
func hardware(rec:Array,idx:int):
	zone=floori(idx/5.0);begin(rec,idx==0)
	match String(rec[0]):
		"DoorChime","HardwareHeader","CableReturn","StockNumber","ReturnsDesk":
			# A ring spanner: long pressed shank with one open jaw and one eye.
			bar(Vector3(-3.6,0,0),Vector3(3.3,0,0),.98,.8,SILVER)
			ring(Vector3(-4.35,0,0),1.42,.49,0,TAU,8,SILVER)
			ring(Vector3(4.05,0,0),1.42,.56,deg_to_rad(65),deg_to_rad(300),6,SILVER)
			cube(Vector3(-.2,0,.12),Vector3(4.4,1.11,1.04),BLUE)
		"SpoolBay","CrossAisle","PackingTape","TillRoll":
			# Giant electrical spool. Its through-hole is open in both directions.
			for z in [-.62,.62]: ring(Vector3(0,0,z),2.95,.63,0,TAU,12,ORANGE if z>0 else YELLOW)
			for j in 12:
				var t:=float(j)*TAU/12.0
				var p:=Vector3(cos(t),sin(t),0)*2.5
				rod(p-Vector3.BACK*.64,p+Vector3.BACK*.64,.55,YELLOW)
			bar(Vector3(2.6,-1.5,0),Vector3(5.7,-1.3,0),1.43,.28,ORANGE)
		"SamplePeg","PaintAisle","PaintMixer","ShadeSamples":
			# Sleeve, stalk, bend and rubber hand grip have independent silhouettes.
			rod(Vector3(-4.6,0,0),Vector3(2.55,0,0),1.19,BLUE)
			rod(Vector3(2.5,0,0),Vector3(3.9,0,0),.34,IRON)
			rod(Vector3(3.9,0,0),Vector3(3.9,2.4,0),.34,IRON)
			rod(Vector3(3.9,2.4,0),Vector3(1.4,2.4,0),.34,IRON)
			rod(Vector3(1.4,2.4,0),Vector3(1.4,4.7,0),.62,ORANGE)
		"ToolHook","BroomRacks","BoltCounter","FastenerBay":
			# A giant claw hammer, not a beam with a hammer printed on it.
			rod(Vector3(-5.1,.25,0),Vector3(3.15,.25,0),.57,YELLOW)
			rod(Vector3(-5.15,.25,0),Vector3(-2.3,.25,0),.84,GRIP)
			cube(Vector3(3.05,.40,0),Vector3(2.6,2.05,1.7),IRON)
			rod(Vector3(3.05,-.44,0),Vector3(3.05,-2.03,0),1.08,SILVER)
			for z in [-.55,.55]:
				bar(Vector3(2.95,.97,z),Vector3(1.65,2.1,z),.57,.62,SILVER)
		_:
			# Giant bulldog clamp, twin jaw plates with wired handles.
			cube(Vector3.ZERO,Vector3(7.4,1.65,2.15),BLUE)
			for x in [-2.35,2.35]:
				ring(Vector3(x,2.15,0),1.42,.25,0,TAU,8,SILVER)
			for z in [-1.17,1.17]:
				rod(Vector3(-3.85,-.62,z),Vector3(3.85,-.62,z),.29,YELLOW)
