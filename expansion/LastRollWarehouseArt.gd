extends RefCounted
const K:=preload("res://expansion/PinMuseumScenery.gd")
const U:=Vector3.UP
const X:=Vector3.RIGHT
const Z:=Vector3.BACK
const L:=1<<8
const CREAM:=Color("#ecd9ac")
const GREEN:=Color("#4d7977")
const DARK:=Color("#38495a")
const GOLD:=Color("#e6a440")
const RED:=Color("#bf644e")
static func contact(k,host:Node3D,label:String,layer:int=1,group:="fixture",body_name:="Contact")->MeshInstance3D:
	var m:MeshInstance3D=k.flush(host,label)
	var b:=StaticBody3D.new();b.name=body_name;b.collision_layer=layer;b.collision_mask=0;b.add_to_group(group);m.add_child(b)
	var c:=CollisionShape3D.new();var s:=m.mesh.create_trimesh_shape();s.backface_collision=true;c.shape=s;b.add_child(c)
	return m
const PAPER:=Color("#f1e5c7")
const INK:=Color("#303d48")
const CORE:=Color("#a27852")
const SAND:=Color("#ccb28c")
const WALL:=Color("#b9c9ba")
const STEEL:=Color("#577f7b")
const PLUM:=Color("#836773")
const F:= -24.
const XMIN:= -112.
const XMAX:=157.
const ZMAX:=51.
const ZMIN:= -334.
static func tube(k,mid:Vector3,axis:Vector3,h:float,r:float,bore:float,shell:Color,end:Color,inside:Color,edges:=18):
	var u:=axis.normalized();var v:=u.cross(U if absf(u.y)<.90 else Z).normalized();var w:=u.cross(v)
	var lo:=mid-u*h*.5;var hi:=mid+u*h*.5
	for i in edges:
		var a:=TAU*i/edges;var b:=TAU*(i+1)/edges
		var n:=v*cos(a)+w*sin(a);var m:=v*cos(b)+w*sin(b)
		k.quad(lo+n*r,hi+n*r,hi+m*r,lo+m*r,shell,n+m)
		k.quad(lo+n*bore,hi+n*bore,hi+m*bore,lo+m*bore,inside,-n-m)
		k.quad(hi+n*r,hi+m*r,hi+m*bore,hi+n*bore,end,u)
		k.quad(lo+n*r,lo+m*r,lo+m*bore,lo+n*bore,end,-u)
static func strap(k,p:Vector3,hw:float,height:float,c:Color):
	k.rod(p-X*hw,p+X*hw,.65,c,10)
	for side:float in [-1.,1.]:
		k.rod(p+X*(hw*side),p+X*(hw*side)+U*height,.56,c,10)
	k.rod(p-X*hw+U*height,p+X*hw+U*height,.48,c,10)
static func grip(g,row:Array)->MeshInstance3D:
	var k:=K.new();var style:String=row[3];var bright:=PAPER if style not in ["pick","dispense"] else SAND
	# An actual core, axle, stock jaw, or sling is the catchable geometry.
	match style:
		"axle":
			k.rod(-X*4.6,X*4.6,1.05,STEEL,12)
			for s:float in [-1.,1.]:
				k.rod(X*s*3.45,X*s*4.23,1.77,CREAM,12);k.rod(X*s*4.20,X*s*4.58,.85,RED,10)
			tube(k,Vector3.ZERO,X,3.85,1.57,1.07,CORE,SAND,DARK)
		"roll":
			k.rod(-X*4.48,X*4.48,.67,GREEN,10)
			tube(k,Vector3.ZERO,X,7.0,1.95,.79,bright,CREAM,CORE)
			for s:float in [-1.,1.]:
				tube(k,X*s*2.13,X,.46,1.99,1.92,RED,RED,RED)
		"clip":
			k.block(Vector3.ZERO,Vector3(6.25,1.30,1.58),STEEL)
			for s:float in [-1.,1.]:
				var e:=X*s*3.27
				k.rod(e+U*.07,e-U*1.45+X*s*.58,.76,DARK,9);k.rod(e-U*1.47+X*s*.5,e-U*1.47-X*s*.63,.52,SAND,8)
			k.rod(-X*2.35+U*.8,X*2.35+U*.8,.48,RED,9)
		"hook":
			k.rod(-X*2.9-U*1.20,X*.55-U*1.20,.85,GREEN,10)
			k.rod(X*.48-U*1.2,X*2.44+U*1.67,1.15,GREEN,10,.52)
			k.rod(-X*2.90-U*1.20,-X*3.36+U*.67,.85,GREEN,10,.41)
			k.rod(X*.10-U*.89,-X*.35+U*.82,.60,CREAM,9)
		"dispense":
			k.rod(-X*3.84,X*3.84,.73,GREEN,10)
			tube(k,-X*.62,X,4.63,1.71,.78,CREAM,PAPER,CORE)
			k.block(X*1.9-U*.65,Vector3(2.42,1.95,1.60),RED)
			k.block(X*1.9-U*1.53+Z*.52,Vector3(2.15,.36,.94),SAND)
		"sling":
			k.rod(-X*3.9-U*1.22,X*3.9-U*1.22,.59,STEEL,10)
			for s:float in [-1.,1.]:
				k.rod(X*s*3.87-U*1.19,U*1.45,.52,RED,8)
			k.rod(-U*.98,U*1.25,.52,CREAM,9)
		"pick":
			k.rod(-X*4.15+U*.18,X*4.15+U*.18,.89,STEEL,10)
			for s:float in [-1.,1.]:
				var a:=X*s*3.28
				k.rod(a+U*.21,a-U*1.71,.70,STEEL,9)
				k.block(a-U*1.66+Z*.67,Vector3(1.42,.74,2.75),RED)
		"trolley":
			strap(k,-U*1.25,3.82,2.90,GOLD)
			k.block(Vector3.ZERO,Vector3(2.18,2.94,1.50),GOLD)
			k.rod(-Z*.80,Z*.80,.56,DARK,10)
	# All housings actually close at their centre; no invisible catch boxes.
	k.rod(Vector3.ZERO,U*3.00,.50,GOLD if style=="trolley" else STEEL,9)
	k.rod(U*2.68,U*3.34,.68,DARK,9)
	if style=="trolley":
		k.rod(U*3.10,U*10.49,.66,CORE,10);k.block(U*10.69,Vector3(7.75,1.68,1.52),GOLD)
		for wx:float in [-2.48,2.48]:
			for wz:float in [-1.58,1.58]:
				var wheel:=X*wx+Z*wz+U*11.60
				k.rod(wheel-Z*wz-U*.3,wheel,.32,INK,8)
				k.rod(wheel-Z*.58,wheel+Z*.58,1.07,DARK,12)
	else:
		var roof:float=roof_at(row[1].x)
		var top:Vector3=row[1]+U*3.32
		var mounted:=K.new()
		mounted.rod(top,Vector3(top.x,roof+.05,top.z),.43,DARK,9)
		mounted.rod(top,top+U*.48,.59,RED,9)
		contact(mounted,g,row[0]+"Pendant",L|1,"break_floor")
	var m:=contact(k,g,row[0],1,"fixture","Grip");m.position=row[1]
	return m
static func roof_y(x:float)->float:
	return 61.+17.*sin(PI*clampf((x-XMIN)/(XMAX-XMIN),0.,1.))
static func roof_at(x:float)->float:
	var t:=clampf((x-XMIN)/(XMAX-XMIN)*18.,0.,18.)
	var i:=floori(t);var a:=lerpf(XMIN,XMAX,i/18.);var b:=lerpf(XMIN,XMAX,minf(18.,i+1)/18.)
	return lerpf(roof_y(a),roof_y(b),t-i)
static func build(g):
	var shell:=K.new();var frame:=K.new()
	var colA:=Color("#acc1c4");var colB:=Color("#c1c9be")
	var rounded_ends:=24.
	for side:float in [XMIN,XMAX]:
		var nx:=X if side==XMIN else -X
		for t in 22:
			var a:=lerpf(ZMIN+rounded_ends,ZMAX-rounded_ends,t/22.);var b:=lerpf(ZMIN+rounded_ends,ZMAX-rounded_ends,(t+1)/22.)
			shell.quad(Vector3(side,F,a),Vector3(side,F,b),Vector3(side,61.,b),Vector3(side,61.,a),colA if t%2 else colB,nx)
			frame.block(Vector3(side+nx.x*.65,18.4,a+.6),Vector3(1.3,84.8,1.2),STEEL)
			frame.block(Vector3(side+nx.x*.42,6.0,(a+b)*.5),Vector3(.45,.63,b-a),CREAM)
	for i in 18:
		var a:=lerpf(XMIN,XMAX,i/18.);var b:=lerpf(XMIN,XMAX,(i+1)/18.);var ay:=roof_y(a);var by:=roof_y(b)
		var am:=clampf(minf(a-XMIN,XMAX-a),0.,rounded_ends);var bm:=clampf(minf(b-XMIN,XMAX-b),0.,rounded_ends)
		var da:=rounded_ends-sqrt(maxf(0.,rounded_ends*rounded_ends-(rounded_ends-am)*(rounded_ends-am)));var db:=rounded_ends-sqrt(maxf(0.,rounded_ends*rounded_ends-(rounded_ends-bm)*(rounded_ends-bm)))
		shell.quad(Vector3(a,F,ZMAX-da),Vector3(b,F,ZMAX-db),Vector3(b,F,ZMIN+db),Vector3(a,F,ZMIN+da),Color("#a6b4ae"),U)
		shell.quad(Vector3(a,ay,ZMAX-da),Vector3(b,by,ZMAX-db),Vector3(b,by,ZMIN+db),Vector3(a,ay,ZMIN+da),Color("#b8c4bf") if i not in [5,6,11,12] else Color("#e3e9d8"),-U)
		for z:float in [ZMIN,ZMAX]:
			var norm:=Z if z==ZMIN else -Z
			var za:=z+norm.z*da;var zb:=z+norm.z*db
			shell.quad(Vector3(a,F,za),Vector3(b,F,zb),Vector3(b,by,zb),Vector3(a,ay,za),colA if i%2 else colB,norm)
		for z:float in [-298.,-234.,-169.,-103.,-37.,26.]:
			frame.rod(Vector3(a,ay-.3,z),Vector3(b,by-.3,z),.66,STEEL,7)
			if i%3==1:
				frame.block(Vector3(a+2.5,ay-1.09,z),Vector3(4.7,.54,1.42),CREAM)
	contact(shell,g,"FreightHallShell",1,"break_floor")
	contact(frame,g,"BarrelTrusses",L|1,"break_floor")
	# Double rails cradle each wheel at its two flanges. Direction has a small
	# dockward cant; every check uses the true local track line and two end hangers.
	var rail:=K.new()
	var cart:Vector3=g.CART[1]
	for side:float in [-1.58,1.58]:
		var a:=cart+Vector3(-5.,10.21,side-.19);var b:Vector3=a+g.CART_RUN+Vector3(9.,0,.35)
		# The rail surface is tangent to the lower rim, not a box around the wheel.
		rail.rod(a,b,.34,STEEL,8)
	for f:float in [-.20,1.21]:
		var c:Vector3=cart+g.CART_RUN*f+U*10.20
		rail.block(c-U*.47,Vector3(1.80,.66,8.10),DARK)
		for dz:float in [-4.01,4.01]:
			rail.rod(c-U*.43+Z*dz,Vector3(c.x,roof_at(c.x),c.z+dz),.34,STEEL,8)
	contact(rail,g,"ExpressCarrierRails",L|1,"break_floor")
	inventory(g)
static func stockrack(g,center:Vector3,angle:float,code:String,tiers:int,style:int):
	# Components meet at face/face on tier levels. Crossbraces are behind stock.
	var k:=K.new();var w:=25.;var d:=10.;var h:=tiers*9.0+.42
	for x:float in [-w*.5,w*.5]:
		for z:float in [-d*.5,d*.5]:
			k.block(Vector3(x,h*.5,z),Vector3(.65,h,.70),STEEL)
			k.block(Vector3(x,.15,z),Vector3(1.1,.3,1.2),DARK)
	for j in tiers:
		var y:=.5+j*9.
		k.block(Vector3(0,y,0),Vector3(w-.66,.7,d+.60),Color("#c69a66"))
		for z:float in [-5.25,5.25]:
			k.block(Vector3(0,y-.15,z),Vector3(w+.65,.66,.48),RED)
		if j+1<tiers:
			for x:float in [-12.62,12.62]:
				k.rod(Vector3(x,y+.35,-4.66),Vector3(x,y+8.65,4.66),.29,DARK,6)
		var count:=3 if (j+style)%4!=1 else 1
		for n in count:
			var xx:float=n*7.64-7.64
			var c:=Vector3(xx,y+3.78,0)
			var ink:=PAPER if (n+j+style)%3 else Color("#ddc9a1")
			tube(k,c,U,6.86,3.54,.95,ink,CREAM,CORE,14)
			if (n+j+style)%3==2:
				tube(k,c+U*.10,U,2.10,3.59,3.49,STEEL,STEEL,STEEL,14)
		if j+1==tiers: # last shelf's backed badge, beneath sight line
			k.block(Vector3(8,y-.06,5.60),Vector3(4.6,.76,.12),CREAM)
			for stripe in 8:
				k.block(Vector3(6.25+stripe*.34,y-.06,5.68),Vector3(.12+.06*(stripe%2),.55,.022),INK)
	var m:=contact(k,g,code,L|1,"break_floor");m.position=center;m.rotation.y=angle
static func bulk_reels(g,origin:Vector3,angle:float,code:String):
	var k:=K.new()
	for x:float in [-7.4,0.,7.4]:k.block(Vector3(x,.62,0),Vector3(2.5,1.24,12.0),CORE)
	for z:float in [-4.8,-2.4,0.,2.4,4.8]:k.block(Vector3(0,1.54,z),Vector3(24.,.60,2.0),SAND)
	var r:=4.9
	for i in 3:
		var c:=Vector3(-r if i==0 else (r if i==1 else 0.),1.84+r+(8.48 if i==2 else 0.),0.)
		tube(k,c,Z,11.0,r,1.42,CREAM if i!=1 else PAPER,PAPER,CORE,18)
		for pos:float in [-3.5,3.5]:tube(k,c+Z*pos,Z,.72,r+.035,r-.05,RED,RED,RED,18)
	# Real end chocks seat the outside rolls on the pallet.
	for x:float in [-9.94,9.94]:k.block(Vector3(x,2.70,0),Vector3(2.05,1.72,11.),DARK)
	var m:=contact(k,g,code,L|1,"break_floor");m.rotation.y=angle;m.position=origin
static func floor_arrow(k,at:Vector3,forward:Vector3,color:Color):
	var f:=forward.normalized();var r:=U.cross(f).normalized();var p:=at+U*.023
	k.tri(p+f*1.40,p-f*.76+r*1.28,p-f*.76-r*1.28,color,U)
static func placard(g,at:Vector3,yaw:float,value:String,span:Vector2,ink:Color,bg:Color,scale_:float):
	# Free-standing freighter route board; its pole ends exactly at the panel base.
	var k:=K.new()
	var height:=at.y-F
	k.rod(Vector3(0,-height,0),Vector3(0,-span.y*.48,0),.42,DARK,8)
	k.block(Vector3.ZERO,Vector3(span.x,span.y,.52),bg)
	k.block(Vector3(0,span.y*.39,.28),Vector3(span.x*.85,.14,.12),ink)
	var n:=contact(k,g,"Board"+str(g.get_child_count()),L|1,"break_floor");n.position=at;n.rotation.y=yaw
	var label:=K.label(n,Vector3(0,-.08,.29),value,scale_,ink)
	label.outline_size=0
static func forklift(g):
	var k:=K.new()
	# A real centre counterweight, guard cage and two tines. The pallet bears
	# directly on the tines, so the last active picker has a physical payload.
	for xx:float in [-3.63,3.63]:
		for zz:float in [-3.65,3.65]:
			var at:=Vector3(xx,2.14,zz)
			k.rod(at-X*.70,at+X*.70,2.14,INK,12)
			k.rod(at-X*.74,at+X*.74,.92,STEEL,10)
	k.block(U*3.00,Vector3(6.50,2.04,9.52),RED)
	k.block(Vector3(0,4.89,-2.95),Vector3(6.50,2.16,3.56),GOLD)
	k.block(Vector3(0,5.1,-.52),Vector3(4.14,1.64,2.1),DARK)
	k.block(Vector3(0,6.08,-1.44),Vector3(3.7,2.0,.54),DARK)
	for xx:float in [-3.,3.]:
		for zz:float in [-2.1,2.8]:
			k.rod(Vector3(xx,3.98,zz),Vector3(xx,10.78,zz),.36,STEEL,7)
	k.block(Vector3(0,10.93,.35),Vector3(7.24,.55,6.3),RED)
	for xx:float in [-2.58,2.58]:
		k.block(Vector3(xx,6.93,4.91),Vector3(.72,11.48,.86),DARK)
		k.block(Vector3(xx,5.72,8.34),Vector3(1.04,.49,7.49),STEEL)
	k.block(Vector3(0,5.71,5.35),Vector3(5.89,1.16,1.00),GOLD)
	k.block(Vector3(0,6.27,8.6),Vector3(8.18,.62,6.18),CORE)
	tube(k,Vector3(0,9.93,8.6),X,6.62,3.35,.98,CREAM,PAPER,CORE,16)
	var m:=contact(k,g,"ReservePickerForklift",L|1,"break_floor")
	m.position=Vector3(52,F,-208);m.rotation.y=-.48
static func inventory(g):
	# Tall stock is set behind walking aisles; the low island holds the jumbo
	# mother reels. The reserve shelf at the finish contains one single roll.
	var floor_k:=K.new();var deck:=K.new()
	deck.block(Vector3(0,(F-1.)*.5,3),Vector3(21.2,-1.-F,13.2),Color("#bf9d78"))
	for x:float in [-7.5,7.5]:
		deck.block(Vector3(x,-1.5,9.61),Vector3(2.4,1.0,.14),GOLD)
	contact(deck,g,"GroundedDispatchPlatform",L|1,"break_floor")
	var fwd:Array[Vector3]=[]
	for row:Array in g.ENTRY+g.OUTSIDE+g.EXIT:fwd.append(row[1]*Vector3(1.,0.,1.))
	# Warehouse route paint is a stencil on the hard floor, not a floating road.
	floor_k.path(fwd,1.22,F+.018,Color("#788c89"),-4.3)
	floor_k.path(fwd,.56,F+.019,CREAM,-5.25)
	for i in range(1,fwd.size(),2):floor_arrow(floor_k,fwd[i]+U*F,fwd[i]-fwd[i-1],CREAM)
	for z:float in [-286.,-235.,-181.,-125.,-69.,-11.]:
		for i in 4:
			var xx:float=-96.+i*4.20
			floor_k.quad(Vector3(xx,F+.02,z),Vector3(xx+1.77,F+.02,z),Vector3(xx+3.,F+.02,z+5.3),Vector3(xx+1.23,F+.02,z+5.3),Color("#d6bc82"),U)
	floor_k.flush(g,"LoadingAisleFloorStencils")
	for i in 6:
		stockrack(g,Vector3(-93,F,6-i*52.),PI/2,"BulkStorage"+str(i),4+(i%2),i)
	for i in 7:
		stockrack(g,Vector3(136,F,4-i*47.),-PI/2,"ReserveStorage"+str(i),4+(i%3),i+1)
	for i in 4:
		stockrack(g,Vector3(-57.+i*51,F,-314.),0.,"NorthStock"+str(i),4,i+1)
	# Keep the cross aisle open and create recognizable middle-ground silhouettes.
	for row:Array in [[Vector3(31,F,-43.),-.34],[Vector3(30,F,-116.),.54],[Vector3(-44,F,-255.),.50],[Vector3(105,F,-302.),-.21],[Vector3(78,F,-60.),.49]]:
		bulk_reels(g,row[0],row[1],"MotherReels"+str(g.get_child_count()))
	stockrack(g,Vector3(-21.,F,-134.),-.17,"PickFaceA",3,4)
	stockrack(g,Vector3(39.,F,-169.),.12,"PickFaceB",3,2)
	forklift(g)
	# Inbound wall: shutters with horizontal slats, rubber dock bumpers and a
	# cobalt shelter. Door faces touch the actual wall; no decorative fake doors
	# across the active swinging line.
	var doors:=K.new()
	for j in 4:
		var z:float=-24.-j*69.
		doors.block(Vector3(XMIN+.65,F+10.,z),Vector3(1.3,20.,26.),INK)
		for h in 9:
			doors.block(Vector3(XMIN+1.52,F+1.12+h*2.1,z),Vector3(.42,1.92,23.8),WALL if h%2 else STEEL)
		for side:float in [-14.6,14.6]:
			doors.block(Vector3(XMIN+2.2,F+1.35,z+side),Vector3(2.1,2.70,2.15),DARK)
		doors.block(Vector3(XMIN+2.4,F+21.24,z),Vector3(4.8,1.84,30.8),RED)
	contact(doors,g,"BulkBayDoors",L|1,"break_floor")
	placard(g,Vector3(-26.,14.,-45.),.14,"01   /   BULK",Vector2(14.,4.8),CREAM,GREEN,.018)
	placard(g,Vector3(11.,11.,-275.),.36,"09   /   EXPRESS",Vector2(17.,4.6),DARK,GOLD,.017)
	placard(g,Vector3(68.,24.,-121.),2.8,"RESERVE   /   1 LEFT",Vector2(18.,5.0),CREAM,RED,.017)
static func finish(g):
	var p:Vector3=g.goal-U*4.33
	var finish_top:Node3D=g.box(p,Vector3(11.,1.,10.),GREEN,"finish_pad")
	finish_top.name="LastUnitReserveShelf"
	var k:=K.new()
	for x:float in [-4.75,4.75]:
		for z:float in [-4.25,4.25]:
			k.block(Vector3(p.x+x,(F+p.y-.5)*.5,p.z+z),Vector3(.77,p.y-.5-F,.77),RED)
			k.block(Vector3(p.x+x,F+.18,p.z+z),Vector3(1.46,.36,1.42),DARK)
	for dy:float in [6.,15.,24.,33.]:
		for z:float in [-4.25,4.25]:
			k.rod(Vector3(p.x-4.75,F+dy,p.z+z),Vector3(p.x+4.75,F+dy+8.,p.z+z),.25,STEEL,7)
	contact(k,g,"ReserveShelfUprights",L|1,"break_floor")
	# A real pick sticker on the aisle-facing lip, intentionally printed not a sign
	# suspended in the lane.
	var face:=K.label(finish_top,Vector3(0,.0,-5.06),"QTY   001",.009,CREAM,PI);face.outline_size=0
