extends RefCounted
## Workshop meshes. Visible metal/chip faces and rider colliders use the
## same triangles. Holes (including the pressed-out phone frame) stay open.
const K:=preload("res://expansion/PinMuseumScenery.gd")
const ROUND:=preload("res://RoundedCourseMesh.gd")
const X:=Vector3.RIGHT
const Y:=Vector3.UP
const Z:=Vector3.BACK
const DARK:=Color("#304750")
const STEEL:=Color("#647b83")
const PLATE:=Color("#b9c8c4")
const MAT:=Color("#80aaa6")
const PAD:=Color("#afd3ca")
const BONE:=Color("#f6eacb")
const MINT:=Color("#8fe2d0")
const PINE:=Color("#547c70")
const COPPER:=Color("#c08c60")
const GOLD:=Color("#efd08d")
const RUST:=Color("#c77856")
const TAB:=Color("#ff9d71")
const BLUE:=Color("#73c8ec")
const GLASS:=Color("#587580")
const INK:=Color("#344d58")
const FLOOR:=-14.98

static func solid(v:MeshInstance3D,label:="MetalContact",group:="fixture")->MeshInstance3D:
	var b:=StaticBody3D.new();b.name=label;b.add_to_group(group);v.add_child(b)
	var s:=CollisionShape3D.new();var shape:=v.mesh.create_trimesh_shape();shape.backface_collision=true;s.shape=shape;b.add_child(s)
	return v
static func segment(k,p:Vector3,ex:Vector3,ey:Vector3,ez:Vector3,shape:Vector2,dep:float,c:Color):
	k.block(p,Vector3(shape.x,shape.y,dep),c,Basis(ex,ey,ez).orthonormalized())
static func annulus(k,c:Vector3,rx:float,ry:float,w:float,h:float,col:Color,n:=18):
	for i in n:
		var a:=Vector2.from_angle(TAU*i/n);var b:=Vector2.from_angle(TAU*(i+1)/n)
		var p:=Vector3(a.x*rx,a.y*ry,0);var q:=Vector3(b.x*rx,b.y*ry,0)
		var r:=Vector3(a.x*(rx-w),a.y*(ry-w),0);var s:=Vector3(b.x*(rx-w),b.y*(ry-w),0)
		for z:float in [-.5,.5]:k.quad(c+p+Z*z*h,c+q+Z*z*h,c+s+Z*z*h,c+r+Z*z*h,col,Z*signf(z))
		k.quad(c+p-Z*h*.5,c+q-Z*h*.5,c+q+Z*h*.5,c+p+Z*h*.5,col.darkened(.09),p)
		k.quad(c+r-Z*h*.5,c+s-Z*h*.5,c+s+Z*h*.5,c+r+Z*h*.5,STEEL,-r)
static func arm(k,a:Vector3,b:Vector3,r:float,color:Color):
	k.rod(a,b,r,color,8)
	var d:=a.direction_to(b)
	k.rod(a-d*.14,a+d*.53,r*1.29,DARK,8)
	k.rod(b-d*.53,b+d*.14,r*1.29,PLATE,8)
static func grip(g,r:Array)->MeshInstance3D:
	var k:=K.new();var start_y:=0.
	match r[2]:
		"loupe":
			annulus(k,Vector3.ZERO,3.75,2.95,.78,1.6,MINT,18)
			annulus(k,Vector3(0,0,-.88),3.38,2.6,.41,.20,DARK,18)
			k.rod(Vector3(0,2.76,0),Vector3(0,3.65,0),.56,STEEL,8)
			start_y=3.65
		"tweezers":
			# The tapered tips, forged shoulder and open gap remain tangible.
			for s:float in [-1.,1.]:
				var p:=Vector3(s*1.34,1.22,0)
				k.rod(Vector3(0,2.73,0),p,.64,PLATE,6,.76)
				k.rod(p,Vector3(s*2.57,-.36,0),.76,MINT,6,.62)
				k.rod(Vector3(s*2.57,-.36,0),Vector3(s*2.36,-2.59,.38),.62,PLATE,6,.20)
				k.rod(Vector3(s*2.36,-2.59,.38),Vector3(s*1.68,-3.25,.51),.22,DARK,6,.10)
			start_y=2.73
		"socket":
			annulus(k,Vector3(0,-.23,0),3.05,2.79,1.07,2.7,MINT,6)
			annulus(k,Vector3(0,-.23,-1.53),2.68,2.49,.66,.43,STEEL,6)
			k.rod(Vector3(0,2.08,0),Vector3(0,3.1,0),.77,STEEL,8);start_y=3.1
		"clip":
			k.rod(Vector3(-3.6,1.24,0),Vector3(.39,.04,0),.74,MINT,6,.85)
			k.rod(Vector3(-3.6,-1.19,0),Vector3(.39,.04,0),.75,DARK,6,.85)
			k.rod(Vector3(.39,.04,0),Vector3(3.78,.83,0),.83,PLATE,6,.39)
			k.rod(Vector3(.39,.04,0),Vector3(3.64,-.84,0),.83,PLATE,6,.31)
			k.rod(Vector3(.1,.1,-1.),Vector3(.1,.1,1.),.68,GOLD,10)
			k.rod(Vector3(-.82,.52,-.51),Vector3(0,2.26,0),.46,STEEL,8);start_y=2.26
		"flex","blue":
			var blue:bool=r[2]=="blue";var hue:=BLUE if blue else COPPER
			k.block(Vector3(0,1.44,0),Vector3(5.3,1.42,2.24),DARK)
			k.block(Vector3(0,.62,.26),Vector3(4.32,.55,1.72),MINT if not blue else BLUE)
			# Flex cable folds out of the clamping jaw, gold contacts at its tip.
			var a:=Vector3(0,.62,.45);var b:=Vector3(0,-.65,1.22);var c:=Vector3(0,-1.6,.47);var e:=Vector3(0,-2.2,-.50)
			for span:Array in [[a,b],[b,c],[c,e]]:
				var d:=Vector3(span[0]).direction_to(span[1]);var norm:=X.cross(d).normalized()
				segment(k,Vector3(span[0]).lerp(span[1],.5),X,d,norm,Vector2(4.38,Vector3(span[0]).distance_to(span[1])),.25,hue)
				for j in 5:k.rod(Vector3(span[0])+X*(-1.58+.79*j)+norm*.135,Vector3(span[1])+X*(-1.58+.79*j)+norm*.135,.052,GOLD,5)
			for j in 6:k.block(e+Vector3(-1.67+j*.66,-.19,-.09),Vector3(.44,.56,.24),GOLD)
			start_y=2.15
		"latch":
			# Warm silicone pull loop with a pale alignment stripe, not a pickup.
			annulus(k,Vector3(0,-.7,0),3.67,2.70,1.12,1.39,TAB,14)
			k.block(Vector3(0,2.05,0),Vector3(2.63,1.57,1.45),RUST)
			k.block(Vector3(0,2.72,0),Vector3(3.25,.59,1.65),PLATE)
			k.block(Vector3(0,-2.82,.72),Vector3(1.58,.27,.10),BONE)
			start_y=3.0
	var n:=solid(k.flush(g,r[0]),"TouchSurface");n.position=r[1]
	var travel_yaw:=0.
	if r in g.BENCH:travel_yaw=.24*g.BENCH.find(r)
	elif r in g.RETURN:travel_yaw=1.60+g.RETURN.find(r)*.43
	else:travel_yaw=1.4
	n.rotation.y=travel_yaw
	n.set_meta("arm_joint",Vector3(r[1])+Y*start_y)
	return n

static func trays(k):
	# Actual inset, resin/ESD trays set into the bench: a lip wraps each pocket.
	for r:Array in [[-13.,-15.,6.,4.2],[-35.,-28.,7.5,5.1],[-57.,-43.,7.,3.9],[-82.,-39.,10.,5.],[-92.,-124.,8.,6.],[-156.,-125.,12.,6.],[-192.,-90.,7.,4.5]]:
		var c:=Vector3(r[0],FLOOR+.10,r[1]);var w:float=r[2];var h:float=r[3]
		k.disc(c,w,h,.15,Color("#608d8c"),MAT,24)
		k.ring(c+Y*.10,w,h,.56,PAD,24)
		for j in 3:
			var q:=c+Vector3((j-1)*w*.37,.13,(j%2-.5)*h*.56)
			k.rod(q,q+Y*.52,.49,STEEL,8);k.rod(q+Y*.52,q+Y*.68,.75,PLATE,10)
			k.block(q+Y*.695,Vector3(.77,.035,.15),DARK,Basis(Y,j*.71))
static func room(k):
	var c:=Vector3(-100,FLOOR,-47)
	for i in 80:
		var a:=TAU*i/80.;var b:=TAU*(i+1)/80.
		var va:=Vector3(cos(a)*(166+8*sin(3*a)),0,sin(a)*(104+8*cos(2.0*a)))
		var vb:=Vector3(cos(b)*(166+8*sin(3*b)),0,sin(b)*(104+8*cos(2.0*b)))
		var p:=c+va;var q:=c+vb
		k.tri(c,p,q,MAT,Y)
		var v1:=p+Y*.49;var w1:=q+Y*.49
		var v2:=c+va*.985+Y*.51;var w2:=c+vb*.985+Y*.51
		k.quad(v1,w1,w2,v2,PAD,Y)
		k.quad(p,q,w1,v1,PAD,-va)
		var roof:=64.+3.5*sin(2.0*a);var rb:=64.+3.5*sin(2.0*b)
		for band:Array in [[.49,4.4,Color("#a4bcb3")],[4.4,7.,Color("#d0ccad")],[7.,35.,Color("#c8d4c9")],[35.,36.,Color("#a3b6ad")],[36.,63.,Color("#b8c9bd")]]:
			k.quad(p+Y*band[0],q+Y*band[0],q+Y*band[1],p+Y*band[1],band[2],-va)
		k.quad(p+Y*63,q+Y*63,(c+Y*rb)+vb*.95,(c+Y*roof)+va*.95,Color("#aabdb1"),-va)
		k.tri(c+Y*72,(c+Y*roof)+va*.95,(c+Y*rb)+vb*.95,Color("#d5dfd4"),-Y)
		if i%4==0:
			var mark:=p-va.normalized()*1.2
			k.rod(mark+Y*.53,mark+Y*.53-va.normalized()*3.2,.091,BONE,6)
	# Printed flowing board traces and registration marks, physically on mat.
	for path:Array in [[Vector3(4,0,-8),Vector3(5,0,-30),Vector3(-7,0,-55),Vector3(-34,0,-81),Vector3(-71,0,-91)],[Vector3(-108,0,-60),Vector3(-135,0,-55),Vector3(-164,0,-51),Vector3(-182,0,-32),Vector3(-165,0,-12),Vector3(-146,0,1)]]:
		for off:float in [-1.1,.0,1.1]:k.path(path,.27,FLOOR+.026,PAD,off)
	trays(k)
static func stands(k,g):
	for item:Array in g.BENCH+g.OUTSIDE+g.INSIDE+g.RETURN:
		var n=g.get_node(NodePath(item[0]));var j:Vector3=n.get_meta("arm_joint")
		# Counterweighted articulated arms. The tip meets the brazed socket
		# exactly; the feet seat on the mat outside both intended lines.
		var base:=j+Z*27.
		if item in g.OUTSIDE:base=j-Z*25.
		if item in g.RETURN:base=j-X*27.
		if item==g.INSIDE[2]:base=j+Z*24.
		if item==g.BENCH[0]:base=j-X*18.
		base.y=FLOOR+.02
		var elbow:=Vector3(lerpf(base.x,j.x,.40),j.y+10.8,lerpf(base.z,j.z,.40))
		var nose:=Vector3(j.x,j.y+2.8,j.z)
		k.rod(base,base+Y*.9,2.7,DARK,12,2.51);k.rod(base+Y*.9,base+Y*1.34,2.28,STEEL,12,1.98)
		arm(k,base+Y*1.31,elbow,.53,STEEL);arm(k,elbow,nose,.46,PLATE)
		k.rod(nose,j,.40,DARK,8)
		k.rod(elbow-X*.82,elbow+X*.82,.96,GOLD,10)
static func panel(k,c:Vector3,size:Vector2,rad:float,depth:float,fill:Color,side:Color):
	var outline:=ROUND.rounded_rect(size,rad)
	for j in outline.size():
		var p:=outline[j];var q:=outline[(j+1)%outline.size()]
		var a:=c+Z*p.x+Y*p.y;var b:=c+Z*q.x+Y*q.y
		k.tri(c+X*depth*.5,a+X*depth*.5,b+X*depth*.5,fill,X)
		k.tri(c-X*depth*.5,a-X*depth*.5,b-X*depth*.5,side,-X)
		k.quad(a-X*depth*.5,b-X*depth*.5,b+X*depth*.5,a+X*depth*.5,side,a-c)
static func surround(k,c:Vector3,size:Vector2,rad:float,w:float,depth:float,col:Color):
	var an:=ROUND.rounded_rect(size,rad)
	var bn:=ROUND.rounded_rect(size-Vector2.ONE*w*2.,rad-w)
	for j in an.size():
		var a:=an[j];var b:=an[(j+1)%an.size()];var u:=bn[j];var v:=bn[(j+1)%bn.size()]
		var aa:=c+Z*a.x+Y*a.y;var bb:=c+Z*b.x+Y*b.y;var uu:=c+Z*u.x+Y*u.y;var vv:=c+Z*v.x+Y*v.y
		for xx:float in [-1.,1.]:
			var t:=X*xx*depth*.5
			k.quad(aa+t,bb+t,vv+t,uu+t,col,xx*X)
		k.quad(aa-X*depth*.5,bb-X*depth*.5,bb+X*depth*.5,aa+X*depth*.5,DARK,aa-c)
		k.quad(uu-X*depth*.5,vv-X*depth*.5,vv+X*depth*.5,uu+X*depth*.5,STEEL,c-uu)
static func board(k,b:Vector3,sy:float,sz:float):
	# Solder mask in the X-normal plane; routed copper traces lie on its face.
	panel(k,b,Vector2(sz,sy),1.25,1.05,PINE,DARK)
	for j in 5:
		var c:=b+Vector3(.59,-sy*.35+sy*.13*j,-sz*.22+(j%2)*sz*.12)
		k.block(c+X*.21,Vector3(.54,sy*.078,sz*.24),DARK)
		for signo:float in [-1,1]:
			for p in 5:k.block(c+Vector3(.12,sy*.014*(p-2),signo*sz*.145),Vector3(.24,.17,sz*.04),PLATE)
		var ex:=b+Vector3(.59,-sy*.34+sy*.14*j,sz*.38)
		k.rod(c+Z*(sz*.14),ex-Y*.55,.115,GOLD,6)
		k.rod(ex-Y*.55,ex,.115,GOLD,6)
		k.rod(ex,ex+X*.12,.38,GOLD,8)
	for s:float in [-1,1]:
		for t:float in [-1,1]:
			var c:=b+Vector3(.51,sy*.41*s,sz*.40*t)
			k.rod(c,c+X*.18,.55,GOLD,8);k.rod(c+X*.18,c+X*.20,.27,DARK,8)
static func phone(g):
	var k:=K.new();var a:Vector3=g.HINGE
	var h:float=g.DEPTH;var w:float=g.HALF*2.
	var c:=a-Y*h*.5
	# The screen is removed from its case, clamped in a hinged metal jig.
	# Its midframe stays in place and is genuinely empty, not a solid box.
	surround(k,c-X*.91,Vector2(w+3.35,h+3.25),3.4,1.44,.92,PLATE)
	for sign_:float in [-1.,1.]:
		var pin:=a+Z*sign_*(w*.5+.87)
		k.rod(pin-Z*.54,pin+Z*.54,1.35,DARK,12)
		k.rod(pin+X*.1-Z*.53,pin+X*.1+Z*.53,.91,GOLD,12)
		var lip:=Vector3(a.x-.92,c.y-.1,c.z+sign_*(w*.5+1.45))
		k.block(lip+Z*sign_*.83,Vector3(3.,4.3,1.65),DARK)
		var f:=Vector3(lip.x+.2,FLOOR+.03,lip.z+sign_*4.10)
		k.rod(f,f+Y*.88,3.,STEEL,12,2.5)
		arm(k,f+Y*.9,lip+Z*sign_*1.18,.86,PLATE)
	# A large open-screen casing, realistic speaker dots and a single side key.
	k.block(c+Vector3(-.9,-h*.50-.84,0),Vector3(.96,1.,4.95),INK)
	for j in 4:
		var p:=c+Vector3(-.44,-h*.5-.70,3.8+j*.91)
		k.rod(p,p+X*.08,.25,INK,9)
	k.block(c+Vector3(-.95,3.03,-w*.5-1.77),Vector3(.78,3.58,.39),DARK)
	# Folded rear module on the workstand, not inside the door's swept sector.
	var pcb:=a+Vector3(-6.8,-11.,20.3)
	board(k,pcb,21.,10.0)
	for s:float in [-1.,1.]:
		var end:=pcb+Vector3(-.52,s*7.0,-4.55)
		var st:=c+Vector3(-1.38,s*6.9,w*.5+1.18)
		arm(k,st,end,.36,STEEL)
	solid(k.flush(g,"EmptyHandsetAndVise"),"ChassisContact")
	# The lower pane moves with its digitizer coating, bezel, earpiece and
	# two barrels. Its rendered mask and the back-face-enabled collision
	# are generated from the same mesh, including the rounded corners.
	var d:=K.new();var cc:=-Y*h*.5
	panel(d,cc,Vector2(w,h),2.6,.84,GLASS,Color("#43585e"))
	surround(d,cc+X*.45,Vector2(w-.2,h-.2),2.3,.69,.12,DARK)
	var face:=cc+X*.435
	for dat:Array in [[-.20,4.8,2.8],[-.03,7.70,2.25]]:
		var aa:=face+Vector3(0,dat[1],w*dat[0]);var bb:=aa+Vector3(0,2.29,3.89)
		d.quad(aa,bb,bb+Z*dat[2],aa+Z*dat[2],Color("#81999b"),X)
	d.block(cc+Vector3(.51,h*.43,0),Vector3(.13,.39,3.68),INK)
	d.block(cc+Vector3(.52,-h*.42,0),Vector3(.14,.29,3.8),BONE)
	# Big battery-test glyph etched into the glass; its pivot is legible
	# from the rider's decision angle even when the setting is daylight.
	var meter:=cc+Vector3(.48,-.8,0)
	d.block(meter,Vector3(.10,4.55,8.),Color("#384f59"))
	d.block(meter+X*.065,Vector3(.10,3.78,7.35),GLASS)
	for j in 3:d.block(meter+Vector3(.15,0,-2.45+j*1.61),Vector3(.14,2.42,1.08),MINT)
	d.block(meter+Vector3(.12,0,4.39),Vector3(.17,1.55,.65),BONE)
	for s:float in [-1.,1.]:
		var pin:=Z*s*(w*.5-.36)
		d.rod(pin-Z*.46,pin+Z*.46,1.09,STEEL,12)
	g.glass=solid(d.flush(g,"HingedGlassDisplay"),"DisplayContact");g.glass.position=a
	var led:=K.new();led.rod(a+Vector3(.68,.35,w*.5+.89),a+Vector3(.91,.35,w*.5+.89),.53,MINT,10)
	g.pilot_light=led.flush(g,"ReleaseIndicator")
static func big_parts(k):
	# A parked segmented rechargeable pack with compliance marks, an apron
	# full of driver bits, and a magnification lamp make the course read
	# from the chase camera even when the opening handset is behind it.
	for r:Array in [[-43.,-111.,25.,14.,-.25],[-145.,-42.,27.,12.,.20],[-180.,15.,21.,13.,.2]]:
		var p:=Vector3(r[0],FLOOR+.03,r[1])
		k.block(p+Y*2.60,Vector3(r[2],5.2,r[3]),DARK,Basis(Y,r[4]))
		k.block(p+Y*5.25,Vector3(r[2]*.93,.18,r[3]*.91),Color("#596b73"),Basis(Y,r[4]))
		for j in 4:
			var pt:=p+Basis(Y,r[4])*Vector3(-r[2]*.18+1.28*j,5.42,r[3]*.15)
			k.block(pt,Vector3(.72,.12,2.85),PLATE,Basis(Y,r[4]))
	# Upright tool index, silhouetted graduated handles across the rear wall.
	for set_:Array in [[-63.,-116.],[-153.,-130.],[-232.,-72.]]:
		var t:=Vector3(set_[0],FLOOR+.03,set_[1]);k.block(t+Y*1.3,Vector3(19.,2.6,6.2),STEEL)
		for j in 5:
			var p:=t+X*(j-2)*3.5
			k.rod(p+Y*2.6,p+Y*(8.+j*.75),.56,PLATE,8)
			k.rod(p+Y*(8.+j*.75),p+Y*(17.+j*1.42),1.21,DARK if j%2==0 else RUST,10,1.01)
			k.rod(p+Y*(17.+j*1.42),p+Y*(17.5+j*1.42),1.35,BONE,10)
	# A second, noninteractive ring belongs to the lamp at the far end of
	# the bench. It is deliberately mounted on a column, not a floating grip.
	var p:=Vector3(-220,FLOOR+.03,1);k.rod(p,p+Y*.78,5.0,STEEL,16)
	arm(k,p+Y*.76,p+Vector3(-4,23,0),.83,PLATE)
	arm(k,p+Vector3(-4,23,0),p+Vector3(4,32,0),.72,STEEL)
	annulus(k,p+Vector3(4,37.3,0),7.2,5.7,.96,1.39,BONE,22)
static func decorate(g):
	var k:=K.new()
	room(k);big_parts(k);solder_tools(k);stands(k,g)
	solid(k.flush(g,"ESDBenchAndToolArms"),"BenchSurfaces")
	phone(g)
static func solder_tools(k):
	# Cores, flanges and windings share an axle on real V-block supports.
	# Distinct copper/silver spools give the return bend a landmark.
	for info:Array in [[-212.,-96.,1.30],[-84.,-28.,.90],[-70.,13.,.74]]:
		var pos:=Vector3(info[0],FLOOR+.05,info[1]);var s:float=info[2];var c:=pos+Y*8.1*s
		for z:float in [-5.2,5.2]:
			k.block(pos+Vector3(0,.7,z)*s,Vector3(11.,1.4,3.3)*s,STEEL)
			arm(k,pos+Vector3(-3.7,1.,z)*s,c+Z*z*s,.63*s,DARK)
			arm(k,pos+Vector3(3.7,1.,z)*s,c+Z*z*s,.63*s,DARK)
		k.rod(c-Z*6.7*s,c+Z*6.7*s,.79*s,PLATE,9)
		for z:float in [-3.7,3.7]:
			# True central opening, recessed winding core and a coned flange.
			annulus(k,c+Z*z*s,7.1*s,7.1*s,5.75*s,.8*s,Color("#d7a15e"),16)
		k.rod(c-Z*3.28*s,c+Z*3.28*s,4.18*s,RUST,16)
		for j in 13:
			var z:=(-3.11+j*.51)*s
			k.rod(c+Z*z,c+Z*(z+.24*s),4.35*s,COPPER if j%2==0 else Color("#bc815d"),16)
	# Loose solder tails sit on the mat, not through the riding space.
	for shape:Array in [[[-215.,-93.],[-216.,-84.],[-222.,-81.],[-224.,-89.],[-233.,-92.]],[[-84.,-24.],[-81.,-18.],[-76.,-19.],[-72.,-23.]]]:
		var line:Array=[]
		for v:Array in shape:line.append(Vector3(v[0],0,v[1]))
		k.path(line,.38,FLOOR+.052,COPPER)
static func meter(g,goal:Vector3):
	var k:=K.new();var top:=goal-Y*4.23;var p:=Vector3(goal.x,FLOOR+.02,goal.z)
	k.rod(p,p+Y*.78,4.0,DARK,14,3.7)
	k.rod(p+Y*.78,top-Y*2.25,2.14,STEEL,12,1.61)
	k.rod(top-Y*2.26,top-Y*.35,1.71,GOLD,12,3.68)
	k.rod(top-Y*.35,top,3.68,DARK,12)
	var n:=solid(k.flush(g,"MeterTestPad"),"Terminal","finish_pad");n.get_node("Terminal").add_to_group("break_floor")
	# A real bench multimeter stands beyond the roll. Back to the mat,
	# front toward the final swing; no hidden extension of the goal radius.
	var d:=K.new();var m:=p+Vector3(14.5,17.,1.)
	panel(d,m,Vector2(24.,34.),3.4,4.5,Color("#f0b559"),Color("#ad773d"))
	surround(d,m-X*2.35,Vector2(22.7,32.7),2.77,.9,.56,Color("#f2bd6e"))
	panel(d,m-X*2.50+Y*.65,Vector2(19.9,26.8),1.92,.49,INK,STEEL)
	var lcd:=m+Vector3(-2.82,7.0,0)
	d.block(lcd,Vector3(.36,7.4,16.3),Color("#92b7a5"))
	# Three seven-segment digits on the display (1.20); painted near-black.
	for x:int in 3:
		var center:=lcd+Vector3(-.23,0,(x-1)*4.62)
		var bars:Array=[[0.,1.94,2.46,.38],[1.26,1.02,.38,1.68],[1.26,-1.02,.38,1.68],[0.,-1.94,2.46,.38],[-1.26,-1.02,.38,1.68],[-1.26,1.02,.38,1.68],[0.,0.,2.46,.38]]
		var bits:int=[6,91,63][x]
		for j in 7:
			if not (bits & (1<<j)):continue
			var b:Array=bars[j]
			d.block(center+Vector3(0,b[1],b[0]),Vector3(.07,b[3],b[2]),DARK)
	var knob:=m+Vector3(-2.83,-4.3,0)
	d.rod(knob,knob-X*.82,3.66,DARK,15)
	d.rod(knob-X*.83,knob-X*1.06,3.07,STEEL,15)
	d.block(knob-X*1.16+Vector3(0,.8,-.63),Vector3(.19,3.05,.54),BONE,Basis(X,-.59))
	for j in 11:
		var theta:=deg_to_rad(-142.+28.4*j)
		var a:=knob+Vector3(-.13,cos(theta)*4.3,sin(theta)*4.3)
		d.rod(a,a+Vector3(0,cos(theta)*.68,sin(theta)*.68),.118,BONE,6)
	var jack:=m+Vector3(-2.82,-11.4,-5.3)
	for j in 2:
		var q:=jack+Z*j*10.3
		var paint:=TAB if j==1 else DARK
		d.rod(q,q-X*1.2,1.2,paint,10);d.rod(q-X*1.2,q-X*2.1,.65,STEEL,8)
		var a:=q-X*2.13
		var b:=Vector3(a.x-1.6,FLOOR+.47,a.z-1.7)
		var e:=Vector3(b.x-3.8,FLOOR+.4,b.z-5.3)
		d.rod(a,b,.31,paint,8);d.rod(b,e,.31,paint,8)
	for ss:float in [-1.,1.]:
		var f:=Vector3(m.x,FLOOR+.20,m.z+ss*8.1)
		d.block(f,Vector3(8.,.71,2.9),DARK)
		d.rod(f+X*3.3,f+X*1.93+Y*5.,.36,STEEL,8)
	solid(d.flush(g,"BenchMultimeter"),"MeterBody")
