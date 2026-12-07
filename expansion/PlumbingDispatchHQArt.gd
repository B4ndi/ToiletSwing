extends RefCounted
## Vertex-painted enamel, brass and Bakelite. Each object and the building
## shell get collision from these same triangles, not oversized catch boxes.
const B:=preload("res://expansion/PinMuseumScenery.gd")
const L:=1<<8
const TEAL:=Color("#26847b")
const GREEN:=Color("#8bc4a5")
const RED:=Color("#cf5549")
const AMBER:=Color("#e7b75e")
const CREAM:=Color("#f4e2bd")
const INK:=Color("#344e50")
const CLAY:=Color("#b67a64")
const WOOD:=Color("#98714d")
const U:=Vector3.UP
const X:=Vector3.RIGHT
const Z:=Vector3.BACK
const CAP:=62.
const CENTRE:=Vector3(2,0,-114.)
const N:=48
static func solid(host:Node3D,brush,name_:String,layer:int,group:String)->MeshInstance3D:
	var mesh:MeshInstance3D=brush.flush(host,name_)
	var body:=StaticBody3D.new();body.name="Contact";body.collision_layer=layer;body.collision_mask=0;body.add_to_group(group);mesh.add_child(body)
	var collider:=CollisionShape3D.new();var triangles:=mesh.mesh.create_trimesh_shape();triangles.backface_collision=true;collider.shape=triangles;body.add_child(collider);return mesh
static func hoop(k,p:Vector3,r:float,h:float,gauge:float,tint:Color):
	for j in 16:
		var a:=TAU*j/16.;var b:=TAU*(j+1)/16.
		k.rod(p+Vector3(cos(a)*r,sin(a)*h,0),p+Vector3(cos(b)*r,sin(b)*h,0),gauge,tint,9)
static func sleeve(k,a:Vector3,b:Vector3,r:float,ends:float,tint:Color):
	# Alloy collars sit end-to-end on the real pipe, not over another skin.
	k.rod(a,a.lerp(b,.13),r*ends,INK,12)
	k.rod(a.lerp(b,.13),a.lerp(b,.20),r*ends,AMBER,12,r)
	k.rod(a.lerp(b,.20),a.lerp(b,.82),r,tint,12)
	k.rod(a.lerp(b,.82),a.lerp(b,.88),r,AMBER,12,r*ends)
	k.rod(a.lerp(b,.88),b,r*ends,INK,12)
static func handset(k,tint:Color):
	var pts:=[Vector3(-3.8,-.65,0),Vector3(-2.7,.82,0),Vector3(-1.42,1.33,0),Vector3(1.42,1.33,0),Vector3(2.7,.82,0),Vector3(3.8,-.65,0)]
	for j in pts.size()-1:k.rod(pts[j],pts[j+1],.84,tint,10)
	for side:float in [-1.,1.]:
		var p:=Vector3(3.65*side,-.38,0)
		k.rod(p,p+Vector3(.41*side,-.88,.12),1.0,tint,12,1.52)
		k.rod(p+Vector3(.41*side,-.88,.12),p+Vector3(.55*side,-1.21,.15),1.55,CREAM,12)
	k.rod(U*1.4,U*2.28,.72,AMBER,10)
static func shape(k,mode:String,tint:Color):
	match mode:
		"receiver":handset(k,tint)
		"bell":
			k.rod(-U*1.48,-U*.90,2.25,INK,14,2.57)
			k.rod(-U*.90,-U*.57,2.9,AMBER,14)
			k.rod(-U*.57,U*.64,2.85,tint,14,2.15)
			k.rod(U*.64,U*1.26,2.15,tint,14,1.14)
			k.rod(U*1.26,U*2.25,.62,CREAM,10)
		"fork":
			for s:float in [-1.,1.]:
				k.rod(Vector3(0,1.7,0),Vector3(3.85*s,1.06,0),.70,tint,10)
				k.rod(Vector3(3.85*s,1.06,0),Vector3(3.25*s,-1.04,0),.73,tint,10)
				k.rod(Vector3(3.25*s,-1.04,0),Vector3(1.95*s,-1.32,0),.79,CREAM,10)
			k.rod(U*1.7,U*2.75,.72,INK,10)
		"dial","valve":
			hoop(k,Vector3.ZERO,3.3,2.9,.63,tint)
			k.rod(-Z*.81,Z*.65,.83,AMBER,11)
			for j in 3:
				var a:=TAU*j/3.+.24
				k.rod(Vector3.ZERO,Vector3(3.25*cos(a),2.83*sin(a),0),.45,INK if mode=="dial" else AMBER,9)
			k.rod(U*2.82,U*3.58,.68,INK,9)
		"jacks","socket","union":
			# A real hex union, opposed switchboard jacks or branch ferrule.
			var r:=1.25 if mode=="jacks" else 1.57
			sleeve(k,-X*3.9,X*3.90,r,1.34,tint)
			var a:=X*2.03
			if mode=="jacks":
				k.rod(-a+U*.43,-a-U*1.86,.67,CREAM,9)
				k.rod(a+U*.43,a-U*1.15,.68,AMBER,9)
			elif mode=="socket":
				k.rod(-U*.8,-U*1.92,1.66,INK,12,2.07)
			else:k.rod(-X*.86,X*.86,2.06,AMBER,6)
			k.rod(U*.86,U*2.65,.76,INK,10)
		"rocker":
			k.rod(-X*3.65,X*3.65,.67,tint,10)
			k.rod(-X*3.65-U*.8,-X*3.65+U*.96,.74,CREAM,10)
			k.rod(X*3.65-U*.8,X*3.65+U*.96,.74,CREAM,10)
			k.rod(-Z*.68,Z*.68,1.55,AMBER,8)
			k.rod(U*.80,U*2.22,.67,INK,10)
static func tip_h(s:String)->float:
	return 3.58 if s in ["dial","valve"] else (2.75 if s=="fork" else (2.65 if s in ["union","jacks","socket"] else (2.28 if s=="receiver" else (2.25 if s=="bell" else 2.22))))
static func fixture(g,r:Array)->MeshInstance3D:
	var col:=TEAL
	if r==g.EXPRESS or r==g.INSIDE[1]:col=RED
	elif r in g.ENTRY:col=[TEAL,CLAY,AMBER][g.ENTRY.find(r)%3]
	elif r in g.EXIT:col=[GREEN,TEAL,AMBER][g.EXIT.find(r)%3]
	elif r==g.RECOVER:col=AMBER
	var kit:=B.new();shape(kit,r[2],col)
	var m:=solid(g,kit,r[0],1,"fixture");m.position=r[1]
	# Each fitting meets an actual beveled riser at its own crown.
	var bk:=B.new();var p:Vector3=r[1]+U*tip_h(r[2]);var upper:=p+U*(3.2+posmod(int(absf(r[1].z)),3))
	bk.rod(p,upper,.58,INK,10)
	var direction:float=1. if int(absf(p.z))%2==0 else -1.
	var bend:=upper+Vector3(2.8*direction,2.3,1.8)
	bk.rod(upper,bend,.60,AMBER,10)
	bk.rod(bend,Vector3(bend.x,CAP-1.1,bend.z),.63,col,9)
	bk.rod(Vector3(bend.x,CAP-1.1,bend.z),Vector3(bend.x,CAP,bend.z),1.35,INK,12)
	solid(g,bk,"Mount"+String(r[0]),L,"fixture");return m
static func rim(a:float)->Vector3:
	var r:=1.+.058*sin(3.*a+.4)+.052*cos(2.*a)-.032*sin(5.*a)
	return CENTRE+Vector3(182.*r*cos(a),0,206.*r*sin(a))
static func hall(g):
	var k:=B.new();var floor_:=B.new();var fixtures:=B.new()
	for i in N:
		var a:=rim(TAU*i/N);var b:=rim(TAU*(i+1)/N)
		floor_.tri(CENTRE+U*g.FLOOR,a+U*g.FLOOR,b+U*g.FLOOR,Color("#d4c5a5"),U)
		var normal:Vector3=(CENTRE-(a+b)*.5).normalized()
		for band:Array in [[g.FLOOR,-8.,Color("#4e7772")],[-8.,9.,Color("#9dbbaa")],[9.,10.5,TEAL],[10.5,40.,Color("#ddc9a6")],[40.,41.8,AMBER],[41.8,CAP,Color("#cec2a6")]]:
			k.quad(a+U*band[0],b+U*band[0],b+U*band[1],a+U*band[1],band[2],normal)
		k.tri(CENTRE+U*CAP,a+U*CAP,b+U*CAP,Color("#c9baa6"),-U)
		# Every other bay carries a municipal ticket board or utility lamp.
		if i%2==0:
			var p:Vector3=(a+b)*.5
			var x:=a.direction_to(b);var pose:=Basis(x,U,x.cross(U)).orthonormalized()
			var c:=p+normal*.6+U*24.
			fixtures.block(c,Vector3(10.,13.,1.2),INK,pose)
			for j in 3:
				fixtures.block(c+U*(2.5-j*2.5)+normal*.67,Vector3(6.5-j*1.0,.46,.16),CREAM if j!=0 else AMBER,pose)
	var lin:=solid(g,floor_,"LinoleumFloor",L,"break_floor")
	var lin_mat:=ShaderMaterial.new();lin_mat.shader=preload("res://expansion/DispatchLinoleum.gdshader");lin.material_override=lin_mat
	solid(g,k,"TelephoneExchangeShell",L,"fixture")
	solid(g,fixtures,"WallMountedServiceBoards",L,"fixture")
	var desk:=B.new()
	# A giant crescent back-counter hugs the outside of the call floor. A
	# continuous wood fascia and recessed cabinet panels meet the tile.
	for i in 25:
		var a:=2.28+i*.087;var b:=a+.087
		var p:=rim(a).lerp(CENTRE,.058);var q:=rim(b).lerp(CENTRE,.058)
		var p2:=p.lerp(CENTRE,.074);var q2:=q.lerp(CENTRE,.074)
		var inward:=((p+q)*-.5+CENTRE).normalized()
		desk.quad(p2+U*g.FLOOR,q2+U*g.FLOOR,q2+U*2.3,p2+U*2.3,WOOD.lightened((i%2)*.035),inward)
		desk.quad(p+U*g.FLOOR,q+U*g.FLOOR,q+U*2.3,p+U*2.3,WOOD,-inward)
		desk.quad(p+U*2.3,q+U*2.3,q2+U*2.3,p2+U*2.3,TEAL,U)
		desk.rod(p2+U*2.1,q2+U*2.1,.32,CREAM,7)
		if i in [0,24]:
			var pp:Vector3=p if i==0 else q
			var pp2:Vector3=p2 if i==0 else q2
			desk.quad(pp+U*g.FLOOR,pp2+U*g.FLOOR,pp2+U*2.3,pp+U*2.3,CLAY,pp.direction_to(pp2).cross(U))
	solid(g,desk,"CrescentAdviceCounter",L,"fixture")
	telephone(g)
	dispatch_furnishings(g)
static func telephone(g):
	# Oversize tabletop desk set on a real pedestal, with rotary plate,
	# Bakelite receiver cups and button legend. Sits outside all swing lines.
	var k:=B.new();var p:=Vector3(-125,g.FLOOR,-140)
	k.rod(p,p+U*9.,8.9,TEAL,12,6.4)
	k.rod(p+U*9.,p+U*11.5,8.4,INK,12,12.3)
	k.rod(p+U*11.5,p+U*17.5,12.3,TEAL,12,9.4)
	var base:=p+U*17.5
	k.rod(base,base+U*.85,5.85,CREAM,20,5.4)
	for j in 10:
		var d:=TAU*j/10.
		var hole:=base+Vector3(cos(d)*4.12,.85,sin(d)*4.12)
		k.rod(hole,hole+U*.13,.68,INK,8)
	for s:float in [-1.,1.]:
		k.rod(base+Vector3(5.2*s,-.2,-4.),base+Vector3(5.2*s,3.1,-4.),.85,INK,10)
	var handle:=base+Vector3(0,3.85,-4.)
	k.rod(handle-X*9.3,handle+X*9.3,1.51,RED,12)
	for s:float in [-1.,1.]:
		var ear:=handle+X*s*8.9
		k.rod(ear+U*.48,ear-U*1.97,1.47,RED,12,2.7)
	solid(g,k,"CityOfficeTelephone",L,"fixture")
static func switchworks(g):
	var k:=B.new()
	var hub:Vector3=g.PIVOT
	k.rod(Vector3(hub.x,CAP,hub.z),hub+U*2.92,2.5,TEAL,16)
	k.rod(hub+U*2.92,hub,3.55,INK,16,3.1)
	k.rod(hub,hub-U*2.4,3.1,AMBER,16,2.6)
	solid(g,k,"DistributionColumn",L,"fixture")
	# The fixed receiving ducts put their open circular faces on the exact
	# length of the movable joint. They climb and turn back into the ceiling.
	for side in [1,2]:
		var z:float=g.TEAL_STOP if side==1 else g.RED_STOP
		var d:=X.rotated(U,z);var col:=TEAL if side==1 else RED
		var r:=B.new();var a:Vector3=hub+d*(g.THROW+1.86)
		var b:Vector3=a+d*9.8
		r.rod(a,b,1.82,col,14)
		r.rod(b,b+d*2.8+U*1.9,1.82,col,14)
		var c:=b+d*2.8+U*1.9
		r.rod(c,c+d*1.7+U*3.3,1.82,col,14);c+=d*1.7+U*3.3
		r.rod(c,Vector3(c.x,CAP-1.15,c.z),1.82,col,14)
		r.rod(Vector3(c.x,CAP-1.15,c.z),Vector3(c.x,CAP,c.z),2.66,INK,14)
		solid(g,r,"InspectionMain" if side==1 else "HotlineMain",L,"fixture")
	g.selector=Node3D.new();g.selector.name="RotarySelector";g.add_child(g.selector);g.selector.position=hub
	var turn:=B.new()
	sleeve(turn,Vector3.ZERO,X*(g.THROW+1.86),1.58,1.15,CREAM)
	turn.rod(X*g.THROW,X*g.THROW-U*(10.-2.65),.78,AMBER,12)
	solid(g.selector,turn,"SwitchArm",L,"fixture")
	var knob:=B.new();shape(knob,"socket",RED)
	g.socket=solid(g.selector,knob,"SwitchSocket",L,"fixture");g.socket.position=Vector3(g.THROW,-10,0)
	g.socket_body=g.socket.get_node("Contact");g.socket_body.set_meta("pivot",g.socket)
static func inbox(g):
	var k:=B.new();var p:Vector3=g.PAPER+g.TRAY_BACK-U*4.70
	k.rod(Vector3(p.x,g.FLOOR,p.z),p-U*1.80,5.4,TEAL,16,5.75)
	k.rod(p-U*1.80,p,7.2,INK,20,7.05)
	k.rod(p,p+U*.65,7.0,AMBER,20)
	var m:=solid(g,k,"CompletedCallsTray",L,"break_floor")
	m.get_node("Contact").add_to_group("finish_pad")

## The call centre, not an anonymous utility room. Each switchboard has a
## wedge cabinet with a real back and feet, banked lamps/jacks, and readable
## enamel numbers. Plates/markings are surface graphics, not floating props.
static func board(g,p:Vector3,yaw:float,words:String,suffix:String,shade:Color):
	var q:=Basis(U,yaw);var front:=q*Z;var right:=q*X;var k:=B.new()
	var h:=34.;var halfw:=17.4
	var frontbase:=p+front*3.5
	var top:=frontbase+U*h-front*6.
	k.block(p+U*.75,Vector3(38.,1.5,13.2),INK,q)
	var ul:=top-right*halfw;var ur:=top+right*halfw
	var bl:=frontbase+U*1.42-right*halfw;var br:=bl+right*halfw*2.
	var bu:= U*1.42;var vb:=frontbase-front*9.+bu;var vt:=top-front*3.
	k.quad(bl,br,ur,ul,shade,front)
	k.quad(vb-right*halfw,vb+right*halfw,vt+right*halfw,vt-right*halfw,TEAL,-front)
	k.quad(bl,vb-right*halfw,vt-right*halfw,ul,INK,-right)
	k.quad(br,vb+right*halfw,vt+right*halfw,ur,WOOD,right)
	k.quad(ul,ur,vt+right*halfw,vt-right*halfw,AMBER,U)
	for s:float in [-1.,1.]:k.rod(frontbase+right*s*halfw+bu,top+right*s*halfw,.38,AMBER,9)
	var normal:Vector3=(front*.982+U*.18).normalized();var up:=normal.cross(right).normalized()
	var face:=Basis(right,up,normal)
	var panel:=frontbase.lerp(top,.78)+normal*.13
	k.block(panel,Vector3(31.6,9.5,.32),INK,face)
	var label:=B.label(g,panel+normal*.185,words,.054,CREAM,yaw);label.basis=face
	for x in 6:
		for y in 3:
			var t:=.23+float(y)*.145
			var at:=frontbase.lerp(top,t)+right*(-12.5+5.*x)+normal*.07
			k.rod(at,at+normal*.59,1.49,AMBER if y==2 else INK,12,1.24)
			k.rod(at+normal*.59,at+normal*.82,.86,CREAM if (x+2*y)%4==0 else (RED if (x+y)%3==1 else GREEN),12)
	solid(g,k,"MunicipalSwitchboard"+suffix,L,"fixture")
static func trunk(g,pts:Array,shade:Color,label_:String):
	var k:=B.new()
	for j in range(pts.size()-1):
		var a:Vector3=pts[j];var b:Vector3=pts[j+1]
		k.rod(a,a.lerp(b,.24),2.0,shade,14)
		k.rod(a.lerp(b,.24),a.lerp(b,.27),2.25,CREAM,14)
		k.rod(a.lerp(b,.27),b,2.,shade,14)
	solid(g,k,label_,L,"fixture")
static func dispatch_furnishings(g):
	board(g,Vector3(-104,g.FLOOR,-107),.82,"DISTRICT  01","Service",TEAL)
	board(g,Vector3(5.,g.FLOOR,-247),-.32,"HOTLINE  02","Emergency",RED)
	board(g,Vector3(87,g.FLOOR,-118),-1.82,"CITY  WORKS","Returns",INK)
	trunk(g,[Vector3(-105,g.FLOOR,-144),Vector3(-105,17,-144),Vector3(-104,26,-146),Vector3(-99,33,-149),Vector3(-92,38,-151),Vector3(-83,39.8,-151),Vector3(-74,40,-151),Vector3(-70,43,-151),Vector3(-69,CAP,-151)],TEAL,"ServiceBellArch")
	trunk(g,[Vector3(-5,g.FLOOR,-153),Vector3(-5,20,-153),Vector3(-6,29,-155),Vector3(-11,35,-158),Vector3(-18,39,-159),Vector3(-28,40,-159),Vector3(-35,41,-159),Vector3(-38,45,-159),Vector3(-38,CAP,-159)],RED,"HotlineReturnArch")
	# Handset numbers hang from the acoustic bulkheads well above the line.
	for v:Array in [[g.SERVICE,"01",TEAL],[g.EXPRESS,"02",RED]]:
		var k:=B.new();var r:Array=v[0]
		var p:Vector3=r[1]+Vector3(0,12,-1.3)
		k.block(p,Vector3(6.2,4.65,.65),v[2])
		k.block(p+Vector3(0,0,.36),Vector3(5.64,4.13,.13),INK)
		k.rod(p+U*2.325,Vector3(p.x,CAP,p.z),.27,AMBER,8)
		solid(g,k,"CallNumber"+v[1],L,"fixture")
		B.label(g,p+Vector3(0,.08,.445),v[1],.038,CREAM)
