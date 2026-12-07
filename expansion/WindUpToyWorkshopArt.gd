extends RefCounted
## Batched, low-poly painted wood. Colliders are cut from the same mesh as the
## object. Small painted labels sit above existing solid casing.
const K := preload("res://expansion/PinMuseumScenery.gd")
const U := Vector3.UP
const X := Vector3.RIGHT
const Z := Vector3.BACK
const L := 1 << 8
const PAINT := Color("#477a76")
const SEAFOAM := Color("#95d3b2")
const IVORY := Color("#fff0c9")
const WOOD := Color("#bc8657")
const OAK := Color("#b29370")
const DARK := Color("#654d47")
const INK := Color("#394456")
const CORAL := Color("#d87561")
const GOLD := Color("#f0ac49")
const PEACH := Color("#f3c384")
const NAVY := Color("#52658c")
const ROOF := 65.
const BRACKET := 3.44
static func solid(m: MeshInstance3D,layer: int,group: String,label := "Contact") -> StaticBody3D:
	var b := StaticBody3D.new()
	b.name = label
	b.collision_layer = layer
	b.collision_mask = 0
	b.add_to_group(group)
	m.add_child(b)
	var c := CollisionShape3D.new()
	var s := m.mesh.create_trimesh_shape()
	s.backface_collision = true
	c.shape = s
	b.add_child(c)
	return b

static func flush(k,host: Node3D,name_: String,layer := L | 1,group := "break_floor") -> MeshInstance3D:
	var m: MeshInstance3D = k.flush(host,name_)
	solid(m,layer,group)
	return m

static func band(k,c: Vector3,a: Vector3,b: Vector3,r: float,col: Color,count := 13):
	for i in count:
		var p := TAU*i/count; var q := TAU*(i+1)/count
		k.rod(c+a*cos(p)+b*sin(p),c+a*cos(q)+b*sin(q),r,col,8)

static func peg(k,org: Vector3,tip: Vector3,r: float,c: Color,n := 12,r2 := -1.0):
	k.rod(org,tip,r,c,n,r2)
	var axis := org.direction_to(tip)
	k.rod(tip-axis*.15,tip+axis*.06,r*.58,IVORY,8)

static func grip(host,row: Array) -> MeshInstance3D:
	var k := K.new()
	var style: String = row[3]
	var mount_point := U*.58
	var c := SEAFOAM if style not in ["key","tooth","pallet"] else GOLD
	if row[0] in ["RedDriveWheel","StaggeredAxle","TeddyButton","StarterCoupler"]: c=CORAL
	match style:
		"coupler":
			k.rod(-X*4.46,X*4.02,.98,c,10)
			k.rod(-X*4.12-U*1.8,-X*4.12+U*.64,.86,IVORY,8)
			k.rod(X*3.4-U*1.8,X*3.4+U*.64,.93,c,10)
			k.rod(-U*1.15,U*1.12,1.24,c.lightened(.12),10)
		"rail","ruler":
			k.rod(-X*4.87,X*4.87,.58,c,10)
			for i in [-1.,1.]:
				k.rod(X*i*4.72,X*i*4.72+U*1.6,.54,c,10)
				k.rod(X*i*4.72+U*1.57,X*i*4.43+U*1.73,.69,IVORY,9)
			k.block(U*.06,Vector3(5.66,1.18,1.40),c)
			for i in 7:
				var d: float=(i-3)*.78
				k.block(Vector3(d,.19,.711),Vector3(.12,.52 if i%2 else .72,.034),PAINT)
		"wheel","button","key":
			var rw:=3.55 if style!="button" else 2.92
			if style=="key": rw=3.21
			if style=="button":
				k.rod(-Z*.94,Z*.66,rw,c,12)
				for dx: float in [-1.,1.]:
					k.rod(Z*.61+X*dx*.95-U*.29,Z*.79+X*dx*.95-U*.29,.34,DARK,10)
			else:
				band(k,U*.16,X*rw,U*2.35,.56,c,14)
				for i in 3:
					var a := TAU*i/3.
					k.rod(Vector3.ZERO,Vector3(cos(a)*rw,sin(a)*2.34,0),.49,c,10)
				k.rod(-Z*.93,Z*.65,1.26,c,12)
				k.rod(Z*.65,Z*.92,.72,IVORY,9)
			if style=="key":
				for dx: float in [-1.,1.]:
					band(k,X*dx*3.20,X*1.52,U*1.46,.53,GOLD,12)
			mount_point=U*(2.62 if style=="button" else 2.62)
		"spool","axle":
			k.rod(-X*4.24,X*4.24,1.30,IVORY,12)
			for xx: float in [-3.60,3.60]:
				k.rod(X*(xx-.48),X*(xx+.48),2.17,c,12)
				k.rod(X*xx-U*1.75,X*xx+U*1.75,.36,PAINT,8)
			for i in 6:
				var off: float=i*.92-2.28
				k.rod(X*off,X*(off+.31),1.45,c.lightened(.14 if i%2 else 0.),10)
		"lever","paddle":
			k.rod(-X*3.99,X*3.72+U*1.2,.75,c,9)
			k.rod(-X*4.3-U*.22,-X*3.45+U*.15,1.33,PEACH,9)
			k.rod(X*1.4+U*.70,X*4.9+U*1.29,1.25,c,10,.83)
		"vise","pallet":
			k.rod(-X*4.27,X*4.27,.76,c,10)
			for dx: float in [-1.,1.]:
				k.block(X*dx*3.21-U*.6,Vector3(1.77,3.10,2.5),c)
				k.block(X*dx*2.42-U*.69,Vector3(.49,2.80,2.40),IVORY)
			k.rod(-U*1.15,U*1.0,1.11,style_color(style),10)
		"spring":
			for j in 22:
				var a := TAU*j/9.; var b := TAU*(j+1.)/9.
				k.rod(Vector3(-4.4+j*.4,1.24*cos(a),1.24*sin(a)),Vector3(-4.0+j*.4,1.24*cos(b),1.24*sin(b)),.35,c,7)
			k.rod(-X*4.4,X*4.4,.52,IVORY,9)
		"weights":
			k.rod(-X*4.60,X*4.60,.48,c,9)
			for dx: float in [-1.,1.]:
				k.rod(X*dx*2.8-U*1.8,X*dx*2.8+U*.37,.41,IVORY,8)
				k.rod(X*dx*2.8-U*2.05,X*dx*2.8-U*.86,1.64,c,10,1.16)
		"fan":
			k.rod(-X*4.32,X*4.32,.55,c,9)
			for i in 4:
				var a: float=i*TAU/4.+.33
				var v:=Vector3(cos(a)*3.88,sin(a)*2.9,0)
				k.rod(v*.2,v,.78,c if i%2 else IVORY,8,1.19)
			k.rod(-Z*.81,Z*.72,1.04,c,12)
		"tooth":
			# Wedge-shaped high-contrast faces with open forked ends. Their
			# overhung steel carriers rise to the actual indexed escape wheel.
			k.block(U*.1,Vector3(5.5,2.2,2.12),GOLD)
			for dx: float in [-1.,1.]:
				var v:=X*dx*2.86
				k.rod(v+U*.2,v-U*1.7+X*dx*.65,1.17,IVORY,10,.84)
				k.block(v-U*.30,Vector3(1.2,.74,2.32),GOLD)
			k.rod(-Z*1.01,Z*1.30,1.04,PEACH,10)
	if mount_point.y < 1.:
		k.rod(Vector3.ZERO,U*1.18,.68,PAINT if style!="tooth" else DARK,9)
	k.rod(mount_point,U*BRACKET,.44,DARK if style!="tooth" else GOLD,9)
	var m: MeshInstance3D = k.flush(host,row[0])
	m.position = row[1]
	solid(m,1,"fixture","Grip")
	return m

static func style_color(style: String) -> Color:
	return PEACH if style=="pallet" else IVORY

static func mount(g,row: Array):
	var p: Vector3 = row[1]
	var tip := p+U*(BRACKET-.10)
	var center := tip+U*6.6
	var k := K.new()
	k.rod(tip,center,.36,DARK,9)
	k.rod(tip,tip+U*.48,.69,IVORY,9)
	k.rod(center-U*.25,center+U*.72,1.06,PAINT,10,.74)
	k.rod(center,Vector3(center.x,ROOF+.1,center.z),.42,DARK,8)
	k.rod(Vector3(center.x,ROOF-1.4,center.z),Vector3(center.x,ROOF+.12,center.z),1.08,WOOD,10)
	flush(k,g,row[0]+"Mount")

static func rim(c: Vector3,t: float) -> Vector3:
	var stretch := 1. + .036*cos(t*3.+.2) + .043*sin(t*2.-.84)
	return c + Vector3(157*cos(t)*stretch,0,124*sin(t)*stretch)

static func room(g):
	var floor := K.new()
	var wall := K.new()
	var beams := K.new()
	var c := Vector3(33,g.FLOOR,-23)
	for i in 64:
		var a := TAU*i/64.; var b := TAU*(i+1)/64.
		var p := rim(c,a);var q := rim(c,b)
		var normal := (c-p)*Vector3(1,0,1)
		var turn := a + TAU/128.
		# A broad stained radius around the oak workspace, flush inlaid bands.
		for strip:Array in [[0.,.69,OAK],[.69,.74,Color("#d6b282")],[.74,.812,Color("#a99c79")],[.812,.836,Color("#eac58b")],[.836,1.,Color("#a29477")]]:
			floor.quad(c.lerp(p,strip[0]),c.lerp(q,strip[0]),c.lerp(q,strip[1]),c.lerp(p,strip[1]),(strip[2] as Color).lightened(.027*(i%3)),U)
		var bottom := p+U*7.4; var side := q+U*7.4
		wall.quad(p,q,side,bottom,PAINT,(c-p)*Vector3(1,0,1))
		var roofp := Vector3(p.x,ROOF,p.z);var roofq := Vector3(q.x,ROOF,q.z)
		var tint:Color=[Color("#e3d6bb"),Color("#dadac3"),Color("#e8ccaf"),Color("#d8c7c1")][floori(i/16.)]
		wall.quad(bottom,side,roofq,roofp,tint.darkened(.035*(i%3)),normal)
		wall.tri(Vector3(c.x,ROOF,c.z),roofp,roofq,Color("#f1dbbf").darkened(.045 if i%4 else .12),-U)
		for y:float in [8.0,55.5,81.4]:
			beams.rod(p+U*y+normal.normalized()*.12,q+U*y+normal.normalized()*.12,.38,WOOD if y<9. else Color("#b18c68"),8)
		if i%4==1:
			var m := rim(c,turn).lerp(c,.019)
			beams.rod(m,m+U*(ROOF-g.FLOOR),1.1,WOOD,9,.84)
		if i%8 in [2,3,4,5]:
			var inside:=normal.normalized()*1.45
			var wp:=p.lerp(q,.06)+inside
			var wq:=p.lerp(q,.94)+inside
			# Frosted mullions have thickness and their backing is an actual
			# wall. They do not show a fake void if the rider reaches them.
			for z:Vector2 in [Vector2(40.7,48.),Vector2(48.72,54.7)]:
				var A:=wp+U*z.x;var B:=wq+U*z.x;var D:=wp+U*z.y;var C:=wq+U*z.y
				wall.quad(A,B,C,D,Color("#a4cfca") if i%3 else Color("#c6d9c9"),normal)
				for e:Array in [[A,B],[B,C],[C,D],[D,A]]:
					beams.rod(e[0],e[1],.31,Color("#ad815e"),7)
				for j in [1,2]:
					beams.rod(A.lerp(B,float(j)/3.),D.lerp(C,float(j)/3.),.19,IVORY,6)
	flush(floor,g,"SolidInlaidOakFloor",L|1)
	flush(wall,g,"CurvedToyWorkshop",L|1)
	flush(beams,g,"WorkshopJoinery")
	var base := K.new()
	# Real wooden staging platform stays below the stationary starting toilet.
	base.disc(Vector3(0,0,3),10.8,7.0,1.68,Color("#c28f62"),PAINT,24)
	base.ring(Vector3(0,.014,3),10.3,6.60,.20,PEACH,24)
	for at: Vector3 in [Vector3(-5.4,0,-1),Vector3(5.4,0,-1),Vector3(-5.4,0,7),Vector3(5.4,0,7)]:
		base.rod(Vector3(at.x,g.FLOOR,at.z),Vector3(at.x,-1.59,at.z),1.23,WOOD,9)
	flush(base,g,"DispatchRiser",L|1,"floor")

static func decorate(g):
	train(g,Vector3(-10.,g.FLOOR,-51.),0.,1.,PAINT,"WoodenBlueLocomotive")
	train(g,Vector3(52.,g.FLOOR,-120.),PI*.57,.74,CORAL,"RedLocomotiveAndTrack")
	paint_bench(g,Vector3(78.,g.FLOOR,-49.),-.31)
	lathe(g,Vector3(-66.,g.FLOOR,-50.),-.47)
	duck(g,Vector3(-23.,g.FLOOR,22.),.36)
	blocks(g,Vector3(127.,g.FLOOR,47.),.2)
	blocks(g,Vector3(-77.,g.FLOOR,-5.),-.23)
	blocks(g,Vector3(0.,g.FLOOR,-105.),.17)
	var felt:=K.new()
	runner(felt,[Vector3(14,0,-19),Vector3(26,0,-51),Vector3(55,0,-74),
		Vector3(84,0,-65),Vector3(94,0,-37),Vector3(85,0,-9),Vector3(62,0,4),Vector3(24,0,0)],g.FLOOR,Color("#709e93"))
	runner(felt,[Vector3(91,0,35),Vector3(63,0,44),Vector3(31,0,32),Vector3(6,0,13),
		Vector3(-27,0,-14),Vector3(-40,0,-43),Vector3(-36,0,-71)],g.FLOOR,Color("#bb8577"))
	flush(felt,g,"ChamferedFeltRunners")
	roll_cart(g,Vector3(105,g.FLOOR,50),-.48,PAINT)
	roll_cart(g,Vector3(35,g.FLOOR+.145,2),.28,CORAL)
	spare_gears(g,Vector3(74,g.FLOOR,-24),.73)
	spare_gears(g,Vector3(-26,g.FLOOR,-63),-1.14)
	# On the inside of the split, a curved assembly stand is in view under
	# the activation and the exit. The margins leave all approach arcs clear.
	low_bench(g,Vector3(59.,g.FLOOR+.145,6.),9.2,6.8,3.4,"EscapementAssemblyStand",WOOD)
	wayfinder(g,Vector3(84,32.49,-6),"HOLD THE KEY",.039,PEACH,PI+.17,20.2)
	wayfinder(g,Vector3(120.,32.42,9.),"BENCH AISLE",.040,SEAFOAM,PI-.14,18.)
	wayfinder(g,Vector3(-31.,16.4,-112.5),"SPARE PAPER",.042,IVORY,.06,19.)

static func runner(k,points: Array,y:float,c:Color):
	var tail: Array[Vector3]=[]
	for i in points.size():
		var a:Vector3=points[maxi(0,i-1)]
		var b:Vector3=points[i]
		var d:Vector3=points[mini(i+1,points.size()-1)]
		var e:Vector3=points[mini(i+2,points.size()-1)]
		for j in (1 if i==points.size()-1 else 5):
			var t:=float(j)*.2
			var p:=b.cubic_interpolate(d,a,e,t)
			var dir:Vector3=(b.cubic_interpolate(d,a,e,minf(t+.02,1.))-b.cubic_interpolate(d,a,e,maxf(t-.02,0.))).normalized()
			if i==points.size()-1:dir=(b-a).normalized()
			var side:=dir.cross(U).normalized()
			var progress:=float(i)+t
			p.y=y+.145
			var taper:=smoothstep(-.18,.49,progress)*(1.-smoothstep(points.size()-1.52,points.size()-.88,progress))
			var width:float=lerpf(4.,8.5,taper)+.72*sin(progress*.85)
			var rim:=width+.27
			var now: Array[Vector3]=[p-side*width,p-side*(width-.73),p+side*(width-.73),p+side*width,
				p-side*rim-U*.145,p+side*rim-U*.145]
			if tail.is_empty():
				k.quad(now[0],now[3],now[5],now[4],c.darkened(.20),-dir)
			else:
				for section in 3:
					k.quad(tail[section],tail[section+1],now[section+1],now[section],c if section==1 else c.lightened(.30),U)
				k.quad(tail[4],tail[0],now[0],now[4],c.darkened(.22),-side)
				k.quad(tail[3],tail[5],now[5],now[3],c.darkened(.22),side)
			tail=now
	k.quad(tail[0],tail[3],tail[5],tail[4],c.darkened(.20),(points[-1]-points[-2]).normalized())

static func roll_cart(g,p:Vector3,yaw:float,c:Color):
	var k:=K.new()
	for xx:float in [-4.79,4.79]:
		k.rod(Vector3(xx,1.60,-3.52),Vector3(xx,1.60,3.52),.33,DARK,9)
		for dir:float in [-1.,1.]:
			k.rod(Vector3(xx,1.60,dir*2.94),Vector3(xx,1.60,dir*3.61),1.60,DARK,12)
			k.rod(Vector3(xx,1.60,dir*3.60),Vector3(xx,1.60,dir*3.82),.86,PEACH,12)
	k.block(U*2.78,Vector3(13.44,1.46,6.18),c.darkened(.25))
	k.block(U*4.17,Vector3(12.48,1.52,5.87),c)
	for x:float in [-3.96,0.,3.96]:
		k.rod(Vector3(x,3.81,2.98),Vector3(x,4.63,3.12),.17,IVORY,8)
	k.rod(Vector3(-6.30,4.59,-1.72),Vector3(-7.41,5.77,-1.72),.28,IVORY,9)
	k.rod(Vector3(-6.30,4.59,1.72),Vector3(-7.41,5.77,1.72),.28,IVORY,9)
	k.rod(Vector3(-7.41,5.77,-1.72),Vector3(-7.41,5.77,1.72),.32,PEACH,9)
	var m:=flush(k,g,"WoodenToolTrundle")
	m.position=p;m.rotation.y=yaw

static func spare_gears(g,p:Vector3,yaw:float):
	var k:=K.new()
	lows(k,Vector3.ZERO,9.6,5.96,4.7,WOOD)
	for i in 2:
		var center:=Vector3(float(i)*7.-3.5,8.48+.7*i,0)
		var size:=3.5+.5*i
		var c:=PAINT if i else CORAL
		k.rod(Vector3(center.x,4.63,-.78),center-Z*.78,.85,DARK,9)
		k.rod(center-Z*1.03,center+Z*.9,size,c,16)
		k.rod(center+Z*.90,center+Z*1.24,size*.37,IVORY,12)
		for j in 12:
			var t:=TAU*j/12.
			var dir:=Vector3(cos(t),sin(t),0)
			var pose:=Basis(Z,t)
			k.block(center+dir*(size-.24),Vector3(1.6,1.17,1.6),PEACH if i%2 else c.lightened(.18),pose)
		k.rod(center+Z*1.24,center+Z*1.54,.52,DARK,12)
	var m:=flush(k,g,"BenchTestGears")
	m.position=p;m.rotation.y=yaw

static func lows(k,p: Vector3,rx: float,rz: float,top: float,wood: Color):
	k.disc(p+U*top,rx,rz,.96,wood.lightened(.18),wood,20)
	k.ring(p+U*(top+.025),rx-.18,rz-.16,.28,wood.lightened(.40),20)
	for a: float in [.63,.63+PI,2.36,2.36+PI]:
		var b:=p+Vector3(cos(a)*rx*.61,0,sin(a)*rz*.62)
		k.rod(b,b+U*(top-.89),.60,wood,8,.46)
		k.rod(b,b+U*.31,.81,DARK,8)

static func low_bench(g,p: Vector3,rx: float,rz: float,top: float,name_:String,wood:Color):
	var k:=K.new()
	lows(k,p,rx,rz,top,wood)
	flush(k,g,name_)

static func train(g,p: Vector3,yaw: float,scale_:float,c:Color,name_:String):
	var k:=K.new()
	# Every wheel touches a rail; the ties seat on the same oak floor the
	# player sees. Front buffers and axle ends are continuous shapes.
	for z in range(-27,28,4):
		k.block(Vector3(0,.27,z),Vector3(14.5,.54,1.1),DARK)
	for dx: float in [-4.8,4.8]:
		k.block(Vector3(dx,.94,0),Vector3(.68,.80,55.),IVORY)
		k.block(Vector3(dx,.68,0),Vector3(.93,.28,54.8),DARK)
	var wheel_y:=4.65
	for z: float in [-8.8,.0,9.]:
		k.rod(Vector3(-5.89,wheel_y,z),Vector3(5.89,wheel_y,z),.67,DARK,10)
		for side: float in [-1.,1.]:
			var a:=Vector3(side*4.45,wheel_y,z)
			var b:=Vector3(side*5.32,wheel_y,z)
			var wheel:=CORAL if c==PAINT else GOLD
			k.rod(a,b,3.31,DARK,16)
			k.rod(b,b+X*side*.37,3.19,wheel,16,3.07)
			var face:=b+X*side*.38
			for j in 5:
				var t:=TAU*j/5.
				k.rod(face,face+Vector3(0,cos(t)*2.61,sin(t)*2.61),.17,PEACH,6)
			peg(k,face,face+X*side*.31,.98,IVORY,12,.73)
	k.block(Vector3(0,6.24,0),Vector3(9.6,1.88,27.8),c.darkened(.28))
	k.block(Vector3(0,7.35,.48),Vector3(9.29,.59,26.5),WOOD)
	k.rod(Vector3(0,11.30,-5.),Vector3(0,11.30,10.9),4.17,c,16)
	k.rod(Vector3(0,11.30,10.9),Vector3(0,11.30,11.93),4.19,PEACH,16,3.80)
	k.rod(Vector3(0,11.30,11.94),Vector3(0,11.30,12.48),3.44,NAVY,14,2.8)
	k.rod(Vector3(0,11.3,12.4),Vector3(0,11.3,12.81),1.53,GOLD,12,1.30)
	for z: float in [-1.,7.8]:
		k.rod(Vector3(0,11.3,z),Vector3(0,11.3,z+.74),4.24,PEACH,16)
	k.rod(Vector3(0,14.62,7.90),Vector3(0,19.5,7.91),1.19,c.darkened(.19),12,1.76)
	k.rod(Vector3(0,19.42,7.90),Vector3(0,20.09,7.90),1.8,GOLD,12)
	k.rod(Vector3(0,15.39,.23),Vector3(0,17.2,.23),1.62,PEACH,12,1.29)
	k.block(Vector3(0,12.5,-10.8),Vector3(8.92,10.15,8.0),c)
	var c0:=Vector3(0,17.25,-10.8)
	for i in 12:
		var a:=PI*i/12.; var b:=PI*(i+1)/12.
		var e:=Vector3(cos(a)*5.4,sin(a)*2.14,0)
		var f:=Vector3(cos(b)*5.4,sin(b)*2.14,0)
		k.quad(c0+e+Z*4.61,c0+f+Z*4.61,c0+f-Z*4.61,c0+e-Z*4.61,c.darkened(.22),e+f)
		for side:float in [-1.,1.]:
			k.tri(c0+Z*4.61*side,c0+e+Z*4.61*side,c0+f+Z*4.61*side,c,Z*side)
	for xx: float in [-1.,1.]:
		k.block(Vector3(xx*4.47,14.2,-10.18),Vector3(.18,3.64,3.83),PEACH)
		k.block(Vector3(xx*4.59,14.2,-10.18),Vector3(.14,2.64,2.89),NAVY)
		k.block(Vector3(xx*4.68,14.2,-10.18),Vector3(.14,.24,2.90),IVORY)
		k.rod(Vector3(xx*2.61,6.7,13.30),Vector3(xx*3.55,4.62,17.0),.61,CORAL,8)
	k.block(Vector3(0,4.94,16.8),Vector3(7.87,.88,1.29),CORAL)
	var m:=flush(k,g,name_)
	m.position=p
	m.rotation.y=yaw
	m.scale=Vector3.ONE*scale_

static func paint_bench(g,p: Vector3,yaw: float):
	var station:=Node3D.new()
	station.position=p;station.rotation.y=yaw
	station.name="PaintAndStampStation";g.add_child(station)
	var k:=K.new()
	lows(k,Vector3.ZERO,11.28,7.14,4.83,WOOD)
	for i in 5:
		var tx:=Vector3((i-2)*3.10,4.84,-2.57 if i%2 else .86)
		var size:=1.16+.17*(1-i%2)
		var tint:Color=[PEACH,PAINT,CORAL,NAVY,SEAFOAM][i]
		k.rod(tx,tx+U*2.34,size,tint,12,size*.94)
		k.rod(tx+U*2.23,tx+U*2.57,size*1.03,IVORY,12)
		band(k,tx+U*2.57,X*size*.62,Z*size*.62,.11,DARK,10)
	for i in 6:
		var a:=Vector3(-4.5+.63*i,4.98,4.)
		k.rod(a,a+Vector3(2.42,.13,-1.05),.13,WOOD,8)
		k.rod(a+Vector3(2.34,.13,-1),a+Vector3(3.34,.17,-1.45),.23,PAINT if i%2 else CORAL,8,.14)
	flush(k,station,"ClosedPaintPotsAndBrushes")

static func duck(g,p: Vector3,yaw: float):
	var k:=K.new()
	for z:float in [-3.25,3.30]:
		k.rod(Vector3(-4.3,2.19,z),Vector3(4.3,2.19,z),.52,DARK,9)
		for d:float in [-1.,1.]:
			k.rod(Vector3(d*3.54,2.20,z),Vector3(d*4.31,2.20,z),2.20,CORAL,12)
			k.rod(Vector3(d*4.31,2.20,z),Vector3(d*4.61,2.20,z),.81,IVORY,12)
	k.rod(U*3.07,U*5.22,4.27,PAINT,14)
	k.rod(U*5.05-U*.02,U*8.20,4.73,GOLD,14,3.68)
	k.rod(U*8.20,U*9.08,3.68,GOLD,14,2.16)
	k.rod(Vector3(0,8.47,2.42),Vector3(0,13.05,2.61),2.14,PEACH,12,1.51)
	k.rod(Vector3(0,10.38,3.5),Vector3(0,10.38,6),1.09,CORAL,10,.51)
	for d:float in [-1.,1.]:
		k.rod(Vector3(d*1.45,11.84,3.20),Vector3(d*1.90,11.84,3.42),.43,IVORY,10)
		k.rod(Vector3(d*1.88,11.84,3.36),Vector3(d*1.995,11.84,3.43),.26,INK,10)
		k.rod(Vector3(d*3.10,7.15,-1.03),Vector3(d*4.61,6.62,-.76),1.69,PEACH,12,1.51)
		k.rod(Vector3(d*4.48,6.60,-.75),Vector3(d*4.73,6.60,-.75),1.34,GOLD,12)
	k.rod(Vector3(0,4.8,5.94),Vector3(0,.32,16.9),.26,NAVY,8)
	var m:=flush(k,g,"DuckPullToyOnFourWheels")
	m.position=p;m.rotation.y=yaw

static func blocks(g,p: Vector3,yaw:float):
	var k:=K.new()
	k.disc(Vector3.ZERO,12.3,9.2,.88,Color("#af856d"),DARK,20)
	for i in 3:
		var off:=float(i)*5.3-5.3
		var tint:Color=[PAINT,CORAL,NAVY][i]
		k.block(Vector3(off,2.05,0),Vector3(4.98,4.12,4.92),tint)
		k.block(Vector3(off,4.08,0),Vector3(3.68,.43,3.81),IVORY)
		k.rod(Vector3(off,1.98,2.46),Vector3(off,1.98,2.59),1.45,PEACH if i%2 else SEAFOAM,10)
		if i==1:continue
		k.rod(Vector3(off,4.19,0),Vector3(off,6.06,0),1.68,PEACH,12,1.17)
	var hip:=Vector3(0,4.27,0)
	for i in 9:
		var a:=PI*i/9.;var b:=PI*(i+1)/9.
		var d:=Vector3(cos(a)*2.02,sin(a)*2.57,0)
		var e:=Vector3(cos(b)*2.02,sin(b)*2.57,0)
		k.quad(hip+d+Z*1.91,hip+e+Z*1.91,hip+e-Z*1.91,hip+d-Z*1.91,SEAFOAM,d+e)
		for side:float in [-1.,1.]:
			k.tri(hip+Z*side*1.91,hip+d+Z*side*1.91,hip+e+Z*side*1.91,SEAFOAM,Z*side)
	for j in 5:
		var t:=float(j)*TAU/5.
		var q:=Vector3(9.3*cos(t),.02,6.4*sin(t))
		var c:Color=[CORAL,PEACH,NAVY][j%3]
		k.rod(q,q+U*(1.9+.25*j),1.35,c,10,1.11)
	var m:=flush(k,g,"PaintedBuildingBlocks")
	m.position=p;m.rotation.y=yaw

static func lathe(g,p: Vector3,yaw:float):
	var k:=K.new()
	lows(k,Vector3.ZERO,10.9,6.2,5.72,WOOD)
	for d:float in [-1.,1.]:
		var center:=X*d*6.34+U*5.69
		k.block(center+U*1.82,Vector3(4.57,3.61,4.18),PAINT)
		k.rod(center+U*3.32-U*.22,center+U*4.39,2.19,PEACH,12,1.76)
	peg(k,Vector3(-7.24,8.50,0),Vector3(7.42,8.50,0),.78,DARK,12)
	for i in 6:
		var a:=float(i)*1.42-4.23
		k.rod(Vector3(a,8.5,0),Vector3(a+1.39,8.5,0),1.31 if i%2 else 1.8,PEACH,12,1.8 if i%2 else 1.31)
	var m:=flush(k,g,"WoodLatheAndWhittledAxle")
	m.position=p;m.rotation.y=yaw

static func wayfinder(g,p:Vector3,words:String,px:float,c:Color,yaw:float,width:float):
	var k:=K.new()
	var norm:=Z.rotated(U,yaw)
	var base := Basis(U,yaw)
	k.block(p,Vector3(width,3.4,.65),PAINT.darkened(.32),base)
	for x:float in [-.43,.43]:
		var q:=p+(base*X)*width*x
		k.rod(q+U*1.57,Vector3(q.x,ROOF+.09,q.z),.21,WOOD,8)
		k.rod(q+norm*.34-U*.92,q+norm*.51-U*.92,.16,PEACH,8)
	flush(k,g,"EnamelWayfinder")
	K.label(g,p+norm*.38,words,px,c,yaw)

static func escapement(g):
	var gear := Node3D.new()
	gear.name = "ThreeClickEscapement"
	gear.position = g.ROTOR
	g.add_child(gear)
	g.escape_wheel = gear
	var k := K.new()
	k.rod(-U*.82,U*.83,10.36,PAINT,18)
	k.rod(U*.83,U*1.55,2.78,PEACH,12)
	for i in 15:
		var a := i*TAU/15.
		var bv := Basis(U,a)
		var d:Vector3=bv*Z
		k.block(d*10.34,Vector3(2.52,1.58,2.62),PEACH,bv)
		k.rod(d*2.8+U*.93,d*9.6+U*.93,.29,IVORY,7)
	for pt: Vector3 in [g.TOOTH_A,g.TOOTH_B]:
		var top := pt*Vector3(1,0,1)
		var b := top.normalized()
		k.rod(b*8.55+U*.11,top+U*.11,.48,DARK,9)
		k.rod(top+U*.2,pt+U*(BRACKET-.09),.48,GOLD,9)
		k.rod(top-U*.22,top+U*.32,.93,CORAL,12)
	flush(k,gear,"IndexedGearWheel",L | 1,"break_floor")
	g.tooth_a = grip(gear,["IndexedToothA",g.TOOTH_A,g.S,"tooth"])
	g.tooth_b = grip(gear,["IndexedToothB",g.TOOTH_B,g.S,"tooth"])
	for tooth: MeshInstance3D in [g.tooth_a,g.tooth_b]:
		tooth.get_node("Grip").set_meta("pivot",gear)
	var shaft := K.new()
	shaft.rod(g.ROTOR+U*1.49,Vector3(g.ROTOR.x,ROOF+.08,g.ROTOR.z),1.02,WOOD,10)
	shaft.rod(g.ROTOR+U*1.53,g.ROTOR+U*3.1,1.66,PEACH,10)
	flush(shaft,g,"EscapementJournal")
	g.key_dial = pivot_detail(g,g.KEY[1]+U*7,"WinderDial",CORAL)
	var pawl_p:Vector3=g.ROTOR+Vector3(-12.35,.22,-1.74)
	g.pawl_drum = pivot_detail(g,pawl_p,"SpringPallet",GOLD)
	var drive:=K.new()
	var drive_a:Vector3=g.KEY[1]+U*8.3
	var drive_b:Vector3=g.ROTOR+U*4.8
	drive.rod(drive_a,drive_b,.62,DARK,9)
	drive.rod(pawl_p+U*.44,Vector3(pawl_p.x,ROOF+.09,pawl_p.z),.46,WOOD,9)
	drive.rod(pawl_p+U*.39,pawl_p+U*1.59,.99,PEACH,10)
	flush(drive,g,"WindingLinkageAndPalletBearing")

static func pivot_detail(host,p: Vector3,n: String,c: Color) -> Node3D:
	var root := Node3D.new(); root.position = p; root.name = n; host.add_child(root)
	var k := K.new()
	k.rod(-U*.54,U*.54,1.28,c,10)
	k.rod(-X*.64,X*.64,.44,IVORY,8)
	k.rod(Z*.23,Z*2.0,.38,PEACH,8)
	flush(k,root,n+"Mesh")
	return root

static func finish(g):
	var c: Vector3 = g.goal-U*4.8+Vector3.FORWARD*g.CABINET_DEPTH
	var k := K.new()
	k.disc(c,8.25,5.74,1.60,IVORY,PAINT,28)
	k.ring(c+U*.016,7.65,5.13,.43,GOLD,28)
	for p: Vector3 in [Vector3(-5,0,-4),Vector3(5,0,-4),Vector3(-5,0,4),Vector3(5,0,4)]:
		k.rod(Vector3(c.x+p.x,g.FLOOR,c.z+p.z),c+p-U*1.52,1.08,WOOD,9,.66)
	flush(k,g,"SparePaperCabinet",L | 1,"finish_pad").get_child(0).add_to_group("break_floor")
