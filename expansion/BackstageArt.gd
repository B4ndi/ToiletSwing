extends RefCounted
## Original low-poly stage machinery. Physical contact & aim use the very same
## mesh as the visible catch, moving curtain and painted scenery, including
## the holes in the fly bridge, the arbor frame and the crescent.
const Ink:=preload("res://expansion/PinMuseumScenery.gd")
const STEEL:=Color("#535b68")
const INK:=Color("#383946")
const CREAM:=Color("#f4dfbb")
const BRASS:=Color("#c59a61")
const SAFFRON:=Color("#f4b65d")
const WHITE:=Color("#b8d7ce")
const TEAL:=Color("#649698")
const PLUM:=Color("#67475b")
const WINE:=Color("#985764")
const VELVET:=Color("#af5d68")
const NAVY:=Color("#40526e")
const BLUE:=Color("#659296")
const OAK:=Color("#a48065")
const DARKWOOD:=Color("#71594f")
const RIGGING:=Color("#998c76")
const SIDE:=Vector3.RIGHT
const UP:=Vector3.UP

static func solid(n:MeshInstance3D,label:String,kind:="fixture"):
	var body:=StaticBody3D.new()
	body.name=label
	body.add_to_group(kind)
	n.add_child(body)
	var c:=CollisionShape3D.new()
	var shape:=n.mesh.create_trimesh_shape()
	shape.backface_collision=true;c.shape=shape;body.add_child(c)
	return n

static func shield(k,c:Vector3,rx:float,ry:float,h:float,col:Color,axis:Vector3,sides:int):
	var a:=Vector3.RIGHT if absf(axis.x)<.1 else Vector3.BACK
	var b:=Vector3.UP
	for i in sides:
		var d:=float(i)*TAU/sides;var e:=float(i+1)*TAU/sides
		var u:=a*cos(d)*rx+b*sin(d)*ry;var v:=a*cos(e)*rx+b*sin(e)*ry
		k.tri(c+axis*h*.5,c+u+axis*h*.5,c+v+axis*h*.5,col,axis)
		k.tri(c-axis*h*.5,c+u-axis*h*.5,c+v-axis*h*.5,col,-axis)
		k.quad(c+u-axis*h*.5,c+v-axis*h*.5,c+v+axis*h*.5,c+u+axis*h*.5,col.darkened(.14),(u+v)*.5)

static func station(g,row:Array,is_gold:bool)->MeshInstance3D:
	var k:=Ink.new()
	var paint:=SAFFRON if is_gold else WHITE
	match row[3]:
		"bell":
			# Real flare in the mouth of the call bell, not a square pad.
			for q:Array in [[-1.3,-.65,3.8,3.5],[-.65,.35,3.5,2.1],[.35,1.5,2.1,1.1],[1.5,2.15,1.1,.7]]:
				k.rod(UP*q[0],UP*q[1],q[2],paint,16,q[3])
			k.rod(UP*-1.5,UP*-1.13,3.92,CREAM,16)
			k.rod(UP*-1.8,UP*-1.35,1.10,BRASS,10)
			k.rod(Vector3(-4.7,2.0,0),Vector3(4.7,2.0,0),.49,STEEL,9)
		"spot":
			# Fresnel lantern, yoke and barn doors. Barrel aimed toward house.
			for q:Array in [[-2.3,-1.4,1.65,2.12],[-1.4,.8,2.12,2.3],[.8,1.20,2.4,2.5],[1.2,1.63,2.5,2.0]]:
				k.rod(Vector3(0,0,q[0]),Vector3(0,0,q[1]),float(q[2]),paint if q[0]<1 else INK,12,float(q[3]))
			k.rod(Vector3(0,0,1.61),Vector3(0,0,1.70),1.88,CREAM,12)
			for j:float in [-1,1]:
				k.rod(Vector3(j*2.8,-.6,.1),Vector3(j*2.8,2.55,.1),.44,STEEL,7)
				k.block(Vector3(j*2.15,0,1.83),Vector3(.32,2.9,1.6),INK,Basis(Vector3.UP,j*.40))
				k.block(Vector3(0,j*2.0,1.74),Vector3(2.9,.28,1.45),INK,Basis(Vector3.RIGHT,-j*.40))
			k.rod(Vector3(-4.75,2.55,0),Vector3(4.75,2.55,0),.55,BRASS,9)
		"cleat":
			k.rod(Vector3(-5.75,1.17,.1),Vector3(-1.95,0,0),.49,paint,10,.98)
			k.rod(Vector3(-1.95,0,0),Vector3(1.95,0,0),.98,paint,10)
			k.rod(Vector3(1.95,0,0),Vector3(5.75,1.17,.1),.98,paint,10,.49)
			for j:float in [-1,1]:
				k.rod(Vector3(j*1.16,-1.54,.05),Vector3(j*1.16,.1,0),.49,STEEL,9)
				k.rod(Vector3(j*1.7,-1.6,-.64),Vector3(j*.55,-1.6,.64),.4,BRASS,9)
			for i in 4:
				k.rod(Vector3(-1.35+i*.72,-.5,-.8),Vector3(-.67+i*.72,.53,.8),.25,CREAM,7)
		"batten","bridge":
			var length:=6.3 if row[3]=="bridge" else 6.9
			k.rod(Vector3(-length,-.8,.9),Vector3(length,-.8,.9),.67,paint,9)
			k.rod(Vector3(-length,-.8,-.9),Vector3(length,-.8,-.9),.54,STEEL,9)
			k.rod(Vector3(-length,1.35,0),Vector3(length,1.35,0),.4,BRASS,9)
			for j in 6:
				var x:=lerpf(-length,length,j/6.0);var nx:=lerpf(-length,length,(j+1.0)/6)
				for zz:float in [-.9,.9]:
					k.rod(Vector3(x,-.8,zz),Vector3((x+nx)*.5,1.35,0),.23,paint,6)
					k.rod(Vector3((x+nx)*.5,1.35,0),Vector3(nx,-.8,zz),.23,paint,6)
			if row[3]=="batten":
				for x:float in [-3.8,0,3.8]:
					k.rod(Vector3(x,-1.05,.1),Vector3(x,-2.15,.65),.44,STEEL,8,.9)
					k.rod(Vector3(x,-2.15,.65),Vector3(x,-2.23,.69),.88,CREAM,8)
		"pulley":
			for x:float in [-2.44,2.44]:
				shield(k,Vector3(x,.18,0),1.93,2.1,.85,paint,Vector3.BACK,14)
				k.rod(Vector3(x,.18,.46),Vector3(x,.18,.65),.52,BRASS,10)
			k.rod(Vector3(-3.05,1.64,0),Vector3(3.05,1.64,0),.41,BRASS,9)
			k.rod(Vector3(-3.23,-1.3,0),Vector3(3.23,-1.3,0),.42,STEEL,9)
		"arbor":
			for x:float in [-3.85,3.85]:k.rod(Vector3(x,-2.85,0),Vector3(x,3.25,0),.55,paint,10)
			k.rod(Vector3(-4.36,3.25,0),Vector3(4.36,3.25,0),.59,CREAM,10)
			k.rod(Vector3(-4.36,-2.85,0),Vector3(4.36,-2.85,0),.65,paint,10)
			for j in 3:k.block(Vector3(0,-1.82+.64*j,0),Vector3(7.0,.52,2.3),paint if j%2==0 else BRASS)
		"moon":
			# A crescent strikingly unlike a generic bar: a thick gently bent
			# cradle with upturned horns, all of it physical.
			var prev:=Vector3(-5.5,2.25,0)
			for i in range(1,15):
				var t:=i/14.0
				var pt:=Vector3((t*2-1)*5.5,2.25-sin(t*PI)*4.15,-sin(t*PI)*.45)
				k.rod(prev,pt,.27+sin((t-.5/14.0)*PI)*.95,SAFFRON,9);prev=pt
			for x:float in [-4.85,4.85]:
				k.rod(Vector3(x,2.04,0),Vector3(x,2.58,0),.39,CREAM,9)
	var n:MeshInstance3D=k.flush(g,row[0]);n.position=row[1]
	return solid(n,"TouchSurface")

static func pleat_z(x:float)->float:
	# Piecewise-linear; graphic paint follows the underlying pleated cloth.
	var u:=fposmod(x+16.,4.)/2.
	return (.70 if u<1.0 else -.70)+(-1.40*u if u<1.0 else 1.40*(u-1.0))

static func folds(k,mid:float,end:float,lo:float,hi:float,z:float,col:Color,step:float):
	var count:=roundi((end-mid)/step)
	for i in count:
		var x:=lerpf(mid,end,float(i)/count);var xx:=lerpf(mid,end,float(i+1)/count)
		var a:=Vector3(x,lo,z+pleat_z(x));var b:=Vector3(xx,lo,z+pleat_z(xx))
		var color:=col.lightened(.08) if i%2==0 else col.darkened(.13)
		k.quad(a,b,b+UP*(hi-lo),a+UP*(hi-lo),color,Vector3.BACK)
		k.quad(a-UP*.04,b-UP*.04,b+Vector3.FORWARD*.16,a+Vector3.FORWARD*.16,color,Vector3.DOWN)

static func cloth_paint(k,a:Vector2,b:Vector2,c:Vector2,col:Color):
	# Printed on the front, not a stencil quad the player can fly through.
	var aa:=Vector3(a.x,a.y,pleat_z(a.x)+.08);var bb:=Vector3(b.x,b.y,pleat_z(b.x)+.08);var cc:=Vector3(c.x,c.y,pleat_z(c.x)+.08)
	k.tri(aa,bb,cc,col,Vector3.BACK)

static func rig_fly(g):
	var k:=Ink.new()
	folds(k,-16,16,.12,52.0,0,Color("#59758d"),2)
	for i in 16:
		var a:float=-16.+2*i;var b:=a+2.
		var lo:=8.4+.6*cos(a*.30);var hi:=11.6+2.4*cos(a*.23)
		var lo2:=8.4+.6*cos(b*.30);var hi2:=11.6+2.4*cos(b*.23)
		cloth_paint(k,Vector2(a,.15),Vector2(b,.15),Vector2(b,lo2),PLUM)
		cloth_paint(k,Vector2(a,.15),Vector2(b,lo2),Vector2(a,lo),PLUM)
		cloth_paint(k,Vector2(a,lo),Vector2(b,lo2),Vector2(b,hi2),TEAL)
		cloth_paint(k,Vector2(a,lo),Vector2(b,hi2),Vector2(a,hi),TEAL)
		# Moon disc painted in pleat-aligned narrow strips (no z fighting).
		var ca:=clampf((a-2.)/6.,-1,1);var cb:=clampf((b-2.)/6.,-1,1)
		if b> -4. and a<8.:
			var ya:=sqrt(maxf(0,1-ca*ca))*6.;var yb:=sqrt(maxf(0,1-cb*cb))*6.
			cloth_paint(k,Vector2(a,21.-ya),Vector2(b,21.-yb),Vector2(b,21.+yb),CREAM)
			cloth_paint(k,Vector2(a,21.-ya),Vector2(b,21.+yb),Vector2(a,21.+ya),CREAM)
		k.quad(Vector3(a,1.0,pleat_z(a)+.11),Vector3(b,1.0,pleat_z(b)+.11),Vector3(b,1.33,pleat_z(b)+.11),Vector3(a,1.33,pleat_z(a)+.11),BRASS,Vector3.BACK)
	k.rod(Vector3(-16.4,.12,0),Vector3(16.4,.12,0),.28,BRASS,9)
	g.mooncloth=solid(k.flush(g,"Mooncloth"),"PhysicalCloth")
	var w:=Ink.new()
	for x:float in [-2.2,2.2]:w.rod(Vector3(x,-4,0),Vector3(x,4.6,0),.31,BRASS,7)
	for i in 6:w.block(Vector3(0,-3.3+i*.74,0),Vector3(4.5,.66,2.2),OAK if i%2==0 else INK)
	g.counterweight=solid(w.flush(g,"FlyCounterweight"),"PhysicalWeights")
	g.cue_on=StandardMaterial3D.new();g.cue_on.albedo_color=Color("#bce9bb");g.cue_on.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	g.cue_off=StandardMaterial3D.new();g.cue_off.albedo_color=Color("#bb8460")
	for j in 3:
		var n:=MeshInstance3D.new();var ball:=SphereMesh.new();ball.radius=.71;ball.height=1.42;ball.radial_segments=12;ball.rings=5;n.mesh=ball
		n.position=Vector3(28.1+1.72*j,20.3,-165.45);g.add_child(n);g.cue_lamps.append(n)
	var rig:=Ink.new()
	for x in [-3,29,34]:
		rig.rod(Vector3(x,9 if x==34 else 39,-168),Vector3(x,57,-168),.16,RIGGING,6)
		rig.rod(Vector3(x,55.9,-168.8),Vector3(x,55.9,-167.3),1.12,BRASS,10)
	rig.block(Vector3(29.8,20.3,-166.4),Vector3(6.3,2.15,1.15),INK)
	# An actual fly tower accepts the cloth fully overhead, not through a ceiling.
	solid(rig.flush(g,"FlyLinesAndCueBox"),"RiggingSolid")
	for item:Array in [[Vector3(27.5,16.5,-165.55),"FLY  3",.035],[Vector3(-30,21.7,-169.),"STAGE LEFT",.033]]:
		Ink.label(g,item[0],item[1],item[2],CREAM)

static func ring_shell(k):
	# A rounded sequence of wings and fat backstage pockets, not a box with
	# right-angle bends. The bowl opens from 71 m to 127 m around the moon.
	var knots:=PackedVector3Array([Vector3(0,38,54),Vector3(-2,37,7),Vector3(2,35,-24),Vector3(15,40,-59),Vector3(22,44,-96),Vector3(12,50,-128),Vector3(-3,62,-160),Vector3(-8,63,-187),Vector3(-5,46,-225),Vector3(24,49,-253),Vector3(52,51,-278),Vector3(65,46,-306),Vector3(53,43,-335),Vector3(23,46,-360),Vector3(6,42,-392)])
	var path:=preload("res://RoundedCourseMesh.gd").sample_line(knots,3)
	for j in range(1,path.size()):
		var a:Vector3=path[j-1];var b:Vector3=path[j]
		var la:=Vector3(a.x-a.y,-15,a.z);var ra:=Vector3(a.x+a.y,-15,a.z)
		var lb:=Vector3(b.x-b.y,-15,b.z);var rb:=Vector3(b.x+b.y,-15,b.z)
		k.quad(la,ra,rb,lb,OAK if j%3!=0 else OAK.darkened(.04),UP)
		var roofy:=90.0
		k.quad(Vector3(la.x,roofy,la.z),Vector3(ra.x,roofy,ra.z),Vector3(rb.x,roofy,rb.z),Vector3(lb.x,roofy,lb.z),Color("#70747b"),Vector3.DOWN)
		# Low contrast backstage brick dado; burgundy shell from eye level up.
		for sign_:float in [-1,1]:
			var u:=la if sign_<0 else ra;var v:=lb if sign_<0 else rb
			for band:Array in [[-15.,-9.,DARKWOOD],[-9.,2.,Color("#aa9285")],[2.,3.3,BRASS],[3.3,28.,Color("#a58a8d")],[28.,29.,Color("#ad8e88")],[29.,56.,Color("#8b7282")],[56.,90.,Color("#77747b")]]:
				var lo:float=band[0];var hi:float=band[1]
				k.quad(Vector3(u.x,lo,u.z),Vector3(v.x,lo,v.z),Vector3(v.x,hi,v.z),Vector3(u.x,hi,u.z),band[2],-sign_*SIDE)
			if j%3==1:
				# Wrapped triangular galleries and warm work lamps along walls.
				var w:=u.lerp(v,.35)-sign_*SIDE*1.8
				k.rod(Vector3(w.x,38,w.z),Vector3(w.x,90,w.z),.72,STEEL,8)
				k.rod(Vector3(w.x,43,w.z),Vector3(w.x-sign_*11,50,w.z),.65,BRASS,8)
				k.rod(Vector3(w.x+sign_*1.9,9.9,w.z),Vector3(w.x-sign_*1.0,9.9,w.z),.38,STEEL,8)
				k.block(Vector3(w.x-sign_*1.2,9.9,w.z),Vector3(1.5,4.3,1.8),CREAM)
			if j%4==1:
				var wall:=u.lerp(v,.60);var edge:=wall-sign_*SIDE*4.
				k.block(Vector3(wall.x-sign_*2.05,10.65,wall.z),Vector3(4.5,.73,8.25),PLUM)
				for off:float in [-2.6,2.6]:
					k.rod(Vector3(wall.x,7.0,wall.z+off),Vector3(edge.x,10.45,edge.z+off),.27,STEEL,7)
				var r:=4.
				# Curving gallery balustrades with simple turned uprights.
				k.rod(Vector3(edge.x,11.,edge.z-3.1),Vector3(edge.x,13.8,edge.z-3.1),.35,BRASS,8)
				k.rod(Vector3(edge.x,11.,edge.z+3.1),Vector3(edge.x,13.8,edge.z+3.1),.35,BRASS,8)
				k.rod(Vector3(edge.x,13.8,edge.z-r),Vector3(edge.x,13.8,edge.z+r),.33,BRASS,8)
		if j%5==1:
			k.rod(Vector3(la.x,55,la.z),Vector3(ra.x,55,la.z),.65,STEEL,8)
			k.rod(Vector3(la.x,57,la.z),Vector3(ra.x,57,la.z),.52,STEEL,8)
			for h in 10:
				var t:=h/10.;var nxt:=(h+1.)/10.
				k.rod(Vector3(lerpf(la.x,ra.x,t),55,la.z),Vector3(lerpf(la.x,ra.x,nxt),57,la.z),.27,RIGGING,7)
	for j:int in [0,path.size()-1]:
		var p:Vector3=path[j];var l:=p.x-p.y;var r:=p.x+p.y
		k.quad(Vector3(l,-15,p.z),Vector3(r,-15,p.z),Vector3(r,90,p.z),Vector3(l,90,p.z),PLUM,Vector3.FORWARD if j==0 else Vector3.BACK)

static func swag(k,mid:Vector3,width:float,height:float):
	# Scalloped proscenium valances, distinctly above the flight path.
	for i in 16:
		var t:=i/16.;var n:=(i+1.)/16.
		var x:=mid.x+(t-.5)*width;var x2:=mid.x+(n-.5)*width
		var base:=mid.y-height*(.40+.60*sin(PI*t));var b2:=mid.y-height*(.40+.60*sin(PI*n))
		var z:=mid.z+(i%2)*.54;var nz:=mid.z+((i+1)%2)*.54
		k.quad(Vector3(x,base,z),Vector3(x2,b2,nz),Vector3(x2,mid.y,nz),Vector3(x,mid.y,z),WINE if i%2==0 else VELVET,Vector3.BACK)
		k.rod(Vector3(x,base,z),Vector3(x2,b2,nz),.19,BRASS,6)

static func crescent_flat(k,mid:Vector3,r:float):
	# Pierced plywood crescent in the wings, not a boxed-off painted billboard.
	for i in 20:
		var a:float=-PI*.5+i*PI/20.;var b:float=-PI*.5+(i+1)*PI/20.
		var p:=mid+Vector3(-cos(a)*r,sin(a)*r,0);var q:=mid+Vector3(-cos(b)*r,sin(b)*r,0)
		var h:=mid+Vector3(-cos(a)*r*.33,sin(a)*r,0);var t:=mid+Vector3(-cos(b)*r*.33,sin(b)*r,0)
		k.quad(p,q,t,h,CREAM,Vector3.BACK)
		k.quad(p,p+Vector3.FORWARD*.9,q+Vector3.FORWARD*.9,q,BRASS,Vector3.LEFT)
		k.quad(q+Vector3.FORWARD*.9,p+Vector3.FORWARD*.9,h+Vector3.FORWARD*.9,t+Vector3.FORWARD*.9,CREAM,Vector3.FORWARD)

static func decorate(g):
	var k:=Ink.new()
	ring_shell(k)
	# Permanent proscenia outline the three acts; main header is never
	# lowered. At the fly tower only the 32 m mooncloth changes collision.
	for entry:Array in [[10.,-68.,52.,42.],[6.,-164.,87.,42.],[43.,-274.,80.,46.],[16.,-371.,70.,43.]]:
		var x:float=entry[0];var z:float=entry[1];var width:float=entry[2];var h:float=entry[3]
		for sign_:float in [-1,1]:
			var xx:=x+sign_*width*.5
			k.rod(Vector3(xx,-15,z),Vector3(xx,h+.24,z),1.65,PLUM,10)
			k.rod(Vector3(xx,-15,z+1.65),Vector3(xx,h+.24,z+1.65),.29,BRASS,8)
			for j in 8:k.rod(Vector3(xx,1+j*5,z+1.65),Vector3(xx,1+j*5,z+1.94),.43,CREAM,10)
		k.block(Vector3(x,h+2.0,z),Vector3(width+4.,3.6,2.5),PLUM)
		for j in 3:swag(k,Vector3(x+float(j-1)*width/3.,h+1.4,z+1.6),width/3.,5.2)
	# Flat carts / crescent scenes at the side of the actor's changing room.
	for e:Array in [[-22.,-58.,0.],[50.,-101.,1.],[44.,-146.,2.],[-48.,-186.,1.],[38.,-216.,0.],[27.,-293.,2.],[82.,-333.,0.]]:
		var b:=Vector3(e[0],-14.75,e[1]);var variant:=int(e[2])
		k.block(b+UP*1.8,Vector3(13.3,1.45,6.6),DARKWOOD)
		for x:float in [-4.8,4.8]:
			for z:float in [-2.1,2.1]:k.rod(b+Vector3(x-.5,.63,z),b+Vector3(x+.5,.63,z),.88,INK,8)
		k.rod(b+Vector3(0,2.,0),b+Vector3(0,8.,0),.59,BRASS,8)
		if variant==0:crescent_flat(k,b+UP*13.,8.)
		elif variant==1:
			for i in 3:
				var c:=b+Vector3(-3.8+i*3.4,8.8+sin(i)*2.8,0)
				shield(k,c,3.75,3.2,1.25,WHITE,Vector3.BACK,12)
		else:
			for i in 3:
				var c:=b+Vector3(0,6.3+i*2.7,-.17*i)
				k.tri(c+SIDE*(-5.8+i*1.1),c+SIDE*(5.8-i*1.1),c+UP*(8.5-i),TEAL if i%2==1 else BLUE,Vector3.BACK)
	# Rig lines end on the actual named objects; different stations have
	# recognisable bell, Fresnel, cleat, pulley, truss and curved moon shapes.
	for row:Array in g.ENTRY+g.WINGS+g.FLY+g.RECOVERY+g.CALL:
		var pos:Vector3=row[1]
		var mount:Vector2={"bell":Vector2(2.3,2.0),"spot":Vector2(2.3,2.55),"cleat":Vector2(2.3,.2),"batten":Vector2(4.2,1.35),"bridge":Vector2(4.2,1.35),"pulley":Vector2(2.44,1.95),"arbor":Vector2(2.3,3.25),"moon":Vector2(4.85,2.5)}[row[3]]
		for sx:float in [-1,1]:
			var xx:=pos.x+sx*mount.x
			k.rod(Vector3(xx,pos.y+mount.y,pos.z),Vector3(xx,55,pos.z),.115,RIGGING,6)
	# Closed-back horseshoe apron, each tier a swept arc with rounded ends,
	# contrasting the straight-line gridiron above the actor.
	var apron:=Vector3(13,-14.8,-347)
	for i in 32:
		var a:float=PI*i/32.;var b:float=PI*(i+1)/32.
		for j in 4:
			var r:float=18.0+j*5.5;var outer:=r+5.5;var ht:float=.45+j*.85
			var u:=Vector3(cos(a),0,-sin(a));var v:=Vector3(cos(b),0,-sin(b))
			k.quad(apron+u*r+UP*ht,apron+v*r+UP*ht,apron+v*outer+UP*ht,apron+u*outer+UP*ht,Color("#8c6969") if j%2==0 else VELVET,UP)
			k.quad(apron+u*r+UP*ht,apron+u*r+UP*(ht-.9),apron+v*r+UP*(ht-.9),apron+v*r+UP*ht,DARKWOOD,-u)
	for i in 20:
		var a:float=(i+.5)*PI/20.;var p:=apron+Vector3(cos(a)*39,4.0,-sin(a)*39)
		k.rod(p,p+UP*.33,.63,CREAM,9)
	# Walking crew leaves spike-tape marks. Thin marks are printed, not
	# additional floaty objects to collide with.
	var lane:Array=[]
	for row:Array in g.ENTRY+g.WINGS+g.CALL:lane.append(Vector3(row[1].x,-14.96,row[1].z))
	k.path(lane,.50,-14.95,Color("#e2c3a0"))
	for label:Array in [[Vector3(-27,4,-75),"PROPS  /  WARDROBE",.034],[Vector3(-29,28,-193),"CROSSOVER",.030],[Vector3(13,15,-371),"CURTAIN CALL",.052]]:
		Ink.label(g,label[0],label[1],label[2],CREAM)
	stage_business(k,g)
	solid(k.flush(g,"StageHouseAndFlyGallery"),"ClosedStageSurfaces")
	rig_fly(g)

static func flight_case(k,b:Vector3,s:float,body:Color):
	var wh:=Vector3(6.5,4.7,4.2)*s
	k.block(b+UP*(wh.y*.51+.72*s),wh,body)
	for sx:float in [-1,1]:
		for sz:float in [-1,1]:
			var x:=b+Vector3(sx*wh.x*.49,.68*s,sz*wh.z*.49)
			k.rod(x+UP*.14*s,x+UP*wh.y,.16*s,CREAM,6)
			k.rod(x-SIDE*.26*s,x+SIDE*.26*s,.56*s,INK,8)
	for y:float in [.12,.75,.99]:k.block(b+UP*(wh.y*y+.72*s),Vector3(wh.x+.20*s,.21*s,wh.z+.18*s),RIGGING)
	for j:float in [-1,1]:k.block(b+Vector3(j*wh.x*.23,wh.y*.71+.72*s,wh.z*.51),Vector3(.46*s,.82*s,.2*s),CREAM)
	k.block(b+Vector3(0,wh.y*.47+.72*s,wh.z*.51),Vector3(1.54*s,.59*s,.23*s),INK)

static func wardrobe(k,p:Vector3):
	for sx:float in [-1,1]:
		var b:=p+SIDE*sx*6.9
		k.rod(b+Vector3.FORWARD*2.1+UP*.6,b+Vector3.BACK*2.1+UP*.6,.25,STEEL,8)
		k.rod(b+UP*.55,b+UP*12.,.25,CREAM,8)
		for zz:float in [-1.6,1.6]:k.rod(b+Vector3(-.3,.35,zz),b+Vector3(.3,.35,zz),.48,INK,9)
	k.rod(p+Vector3(-7.,12,0),p+Vector3(7.,12,0),.34,CREAM,9)
	for j in 5:
		var c:=p+Vector3(-5.2+j*2.63,0,(j%2)*.34)
		var ink:Color=[TEAL,WINE,BRASS,BLUE,PLUM][j]
		k.rod(c+UP*12.,c+UP*10.6,.13,BRASS,6)
		var shape:=PackedVector2Array([Vector2(-.35,10.65),Vector2(-1.55,9.95),Vector2(-2.05,7.7),Vector2(-1.18,7.39),Vector2(-.85,8.5),Vector2(-.64,6.55),Vector2(-1.50,2.80+j%2),Vector2(1.5,2.80+j%2),Vector2(.64,6.55),Vector2(.85,8.5),Vector2(1.18,7.39),Vector2(2.05,7.7),Vector2(1.55,9.95),Vector2(.35,10.65)])
		var ts:=Geometry2D.triangulate_polygon(shape)
		for i in range(0,ts.size(),3):
			var a:=shape[ts[i]];var b:=shape[ts[i+1]];var d:=shape[ts[i+2]]
			k.tri(c+Vector3(a.x,a.y,0),c+Vector3(b.x,b.y,0),c+Vector3(d.x,d.y,0),ink,Vector3.BACK)
		k.block(c+Vector3(0,6.63,.035),Vector3(1.2,.3,.07),CREAM)

static func stage_business(k,g):
	for row:Array in [[-22.,-42.,9.],[43.,-82.,10.],[-19.,-115.,11.],[51.,-159.,12.],[-58.,-188.,15.],[35.,-214.,10.],[67.,-246.,9.],[23.,-278.,10.],[94.,-309.,12.],[-6.,-345.,10.]]:
		var x:float=row[0];var z:float=row[1];var w:float=row[2]
		# Fixed stage legs are tied in at their waist, with a gold tassel.
		k.rod(Vector3(x-w*.52,25.,z),Vector3(x+w*.52,25.,z),.72,STEEL,8)
		for j:float in [-.45,.45]:
			k.rod(Vector3(x+w*j,25.0,z),Vector3(x+w*j,90.,z),.16,RIGGING,6)
		var rings:Array=[[0.,.90],[4.,.82],[14.,.48],[24.,.70],[40.,1.]]
		for i in 10:
			var u:=i/10.;var v:=(i+1.)/10.;var za:=z+.72*cos(i*PI);var zb:=z+.72*cos((i+1)*PI)
			for j in range(1,rings.size()):
				var p:float=rings[j-1][1];var q:float=rings[j][1];var by:float=-15.+rings[j-1][0];var ty:float=-15.+rings[j][0]
				k.quad(Vector3(x+w*(u*p-.5),by,za),Vector3(x+w*(v*p-.5),by,zb),Vector3(x+w*(v*q-.5),ty,zb),Vector3(x+w*(u*q-.5),ty,za),VELVET if i%2==0 else WINE,Vector3.BACK)
		k.rod(Vector3(x-w*.49,-.9,z+.88),Vector3(x+w*.03,-.9,z+.88),.23,BRASS,7)
		k.rod(Vector3(x-w*.46,-.95,z+1.0),Vector3(x-w*.43,-3.9,z+1.2),.18,BRASS,7)
	for row:Array in [[-12.,-31.,1.0],[24.,-65.,.84],[-13.,-90.,1.1],[38.,-128.,1.13],[-22.,-145.,.86],[-41.,-213.,1.04],[35.,-236.,.93],[31.,-312.,.92]]:
		var p:=Vector3(row[0],-15.,row[1]);flight_case(k,p-UP*(.12*float(row[2])),row[2],TEAL);flight_case(k,p+Vector3(6.7,-.12*.77,-2.6),.77,PLUM)
	for p:Vector3 in [Vector3(-18,-14.85,-63),Vector3(47,-14.85,-121),Vector3(-42,-14.85,-193),Vector3(20,-14.85,-243)]:wardrobe(k,p)
	for row:Array in g.ENTRY+g.WINGS+g.FLY+g.RECOVERY+g.CALL:
		var c:Vector3=row[1];k.rod(Vector3(c.x-12,55,c.z),Vector3(c.x+12,55,c.z),.34,STEEL,7)
		for x:float in [-11.4,11.4]:k.rod(Vector3(c.x+x,55,c.z),Vector3(c.x+x,90,c.z),.20,RIGGING,6)
	var lx:Array=[[0.,-47.,14.,8.],[20.,-96.,15.,8.],[-14.,-144.,13.,8.],[12.,-176.,20.,12.],[-25.,-205.,12.,8.],[21.,-250.,16.,9.],[59.,-299.,17.,8.],[30.,-331.,14.,8.]]
	for a:Array in lx:
		var p:=Vector3(a[0],-14.966,a[1]);k.disc(p,a[2],a[3],.015,Color("#c39972"),OAK,28)
		k.block(p+Vector3(2,.034,3),Vector3(1.7,.022,.29),CREAM,Basis(UP,.7))
		k.block(p+Vector3(2,.042,3),Vector3(.29,.022,1.7),CREAM,Basis(UP,.7))
	var center:=Vector3(13,-14.8,-347)
	for j in 3:
		for n in 17:
			if n in [5,11]:continue
			var a:=PI*(n+1)/18.;var r:=25.3+j*5.5
			var pt:=center+Vector3(cos(a)*r,1.30+j*.85,-sin(a)*r);var bas:=Basis(UP,atan2(-cos(a),sin(a)))
			k.block(pt+UP*.63,Vector3(3.25,1.22,2.72),DARKWOOD,bas)
			k.block(pt+UP*1.41,Vector3(2.95,.63,2.46),VELVET,bas)
			k.block(pt+UP*2.18+bas*Vector3(0,0,-1.25),Vector3(3.1,2.5,.63),WINE,bas)

static func prompt_desk(g,goal:Vector3):
	# The oversized stock 12 m platform used to strike a low, successful
	# return from prompt-side before the roll. Its replacement is a real
	# solid conductor's podium with a bevelled rim and a smaller overhang.
	var k:=Ink.new();var top:=goal-UP*4.2;var foot:=Vector3(goal.x,-14.95,goal.z)
	k.rod(foot,foot+UP*1.15,4.45,DARKWOOD,16,4.05)
	k.rod(foot+UP*1.15,foot+UP*2.15,4.05,BRASS,16,3.5)
	k.rod(foot+UP*2.15,top-UP*1.55,2.6,PLUM,16,1.98)
	for s:float in [-1,1]:
		k.rod(foot+Vector3(s*2.0,2.,1.22),top+Vector3(s*1.4,-1.55,1.22),.18,BRASS,8)
	k.rod(top-UP*1.6,top-UP*.41,2.2,DARKWOOD,16,3.7)
	k.rod(top-UP*.41,top,3.7,BRASS,16,3.86)
	var n:MeshInstance3D=solid(k.flush(g,"CurtainCallPodium"),"SolidPodium","finish_pad")
	n.get_node("SolidPodium").add_to_group("break_floor")
