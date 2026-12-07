extends RefCounted
## A dusk port built around the river, not a plane under a rectangle:
## coping, stone banks, water and quays share the exact same winding shoreline.
const K:=preload("res://expansion/PinMuseumScenery.gd")
const INK:=Color("#3f4155")
const SLATE:=Color("#858296")
const STONE:=Color("#a09baf")
const HONEY:=Color("#f8c982")
const SUN:=Color("#ffd684")
const PEARL:=Color("#fff1ce")
const PAPER:=Color("#e58b78")
const WATER:=Color("#557b8e")
const JADE:=Color("#92cab7")
const TEAL:=Color("#3d7f80")
const GREEN:=Color("#789985")
const PLUM:=Color("#85617e")
const WOOD:=Color("#a17c64")
const DARK:=Color("#685465")
const RED:=Color("#cb756e")
const UP:=Vector3.UP
const X:=Vector3.RIGHT
const Z:=Vector3.BACK
const L:=1<<8
# (left bank X, right bank X, Z). C1-smooth interpolation between surveyed
# points makes real points and coves; the waterline is never a stamped box.
const BANK:=[
	Vector3(-7,64,100),Vector3(-12,53,68),Vector3(-19,45,45),Vector3(-22,44,0),Vector3(-34,60,-42),
	Vector3(-27,117,-67),Vector3(-12,161,-96),Vector3(42,173,-130),
	Vector3(98,182,-159),Vector3(102,187,-180),Vector3(83,178,-202),
	Vector3(55,150,-227),Vector3(25,131,-251),Vector3(14,111,-277),
	Vector3(-12,92,-302),Vector3(-23,87,-328),Vector3(-25,70,-354),
	Vector3(-20,53,-385),Vector3(-33,68,-415)]
const AWNING:=[Color("#a77186"),Color("#608d88"),Color("#d18478"),Color("#8c829e"),Color("#ddaa6f")]
const HOUSES:=[Color("#d1a18e"),Color("#bbaa99"),Color("#b6a7aa"),Color("#b59c9c"),Color("#aba6b1")]
static func shores(z:float)->Vector2:
	if z>=BANK[0].z:return Vector2(BANK[0].x,BANK[0].y)
	for i in range(BANK.size()-1):
		var a:Vector3=BANK[i];var b:Vector3=BANK[i+1]
		if z<b.z:continue
		var t:=inverse_lerp(a.z,b.z,z)
		var c:Vector3=BANK[maxi(0,i-1)];var d:Vector3=BANK[mini(BANK.size()-1,i+2)]
		var p:=Vector2(a.x,a.y).cubic_interpolate(Vector2(b.x,b.y),Vector2(c.x,c.y),Vector2(d.x,d.y),t)
		return p
	return Vector2(BANK[-1].x,BANK[-1].y)
static func solid(m:MeshInstance3D,layer:int,kind:String,label:="Contact")->StaticBody3D:
	var b:=StaticBody3D.new();b.name=label;b.collision_layer=layer;b.collision_mask=0;b.add_to_group(kind);m.add_child(b)
	var c:=CollisionShape3D.new();var shape:=m.mesh.create_trimesh_shape();shape.backface_collision=true;c.shape=shape;b.add_child(c);return b
static func hoop(k,c:Vector3,h:Vector3,v:Vector3,r:float,col:Color,n:=12):
	for j in n:
		var a:=TAU*j/n;var b:=TAU*(j+1)/n
		k.rod(c+h*cos(a)+v*sin(a),c+h*cos(b)+v*sin(b),r,col,7)
static func lamp(k,p:Vector3,s:float,paint:Color):
	# Cut-paper lantern with folded brass edges and a little silk tassel.
	var profile:=[Vector2(-1.73,.79),Vector2(-1.31,1.43),Vector2(-.65,1.83),Vector2(.7,1.94),Vector2(1.43,1.38),Vector2(1.68,.81)]
	for j in range(1,profile.size()):
		var a:Vector2=profile[j-1];var b:Vector2=profile[j]
		k.rod(p+UP*a.x*s,p+UP*b.x*s,a.y*s,paint.lightened(.09 if j%2==1 else 0.),8,b.y*s)
	for y:float in [-1.83,1.64]:k.rod(p+UP*y*s,p+UP*(y+.21)*s,.91*s,HONEY,8)
	for ang:float in [0.,PI*.5,PI,PI*1.5]:
		var u:=Vector3(cos(ang),0,sin(ang))
		for j in range(1,profile.size()):
			var a:Vector2=profile[j-1];var b:Vector2=profile[j]
			k.rod(p+(UP*a.x+u*a.y)*s,p+(UP*b.x+u*b.y)*s,.065*s,PEARL,5)
	k.rod(p-UP*2.53*s,p-UP*1.84*s,.17*s,RED,7)
	k.rod(p+UP*1.83*s,p+UP*2.35*s,.22*s,DARK,7)
static func grip_mesh(host,r:Array)->MeshInstance3D:
	var k:=K.new();var style:String=r[3]
	match style:
		"lamp":
			lamp(k,Vector3.ZERO,1.22,PAPER)
			hoop(k,UP*1.77,X*2.19,UP*1.66,.34,HONEY)
		"scales":
			k.rod(-X*4.5,X*4.5,.54,HONEY,10)
			k.rod(-UP*.50,UP*2.35,.50,TEAL,9)
			for sign_:float in [-1,1]:
				var p:=X*sign_*3.35
				for side:float in [-1,1]:
					k.rod(p,p+Z*side*1.35-UP*2.15,.16,PEARL,6)
				k.rod(p-UP*2.71,p-UP*2.13,.72,JADE,10,1.69)
		"float","eye":
			var cc:=SUN if style=="eye" else JADE
			hoop(k,UP*.2,X*3.63,UP*2.35,.70,cc,14)
			k.rod(Vector3(-3.6,.2,0),Vector3(3.6,.2,0),.42,PEARL if style=="eye" else TEAL,9)
			if style=="eye":
				for xx:float in [-3.77,3.77]:k.rod(Vector3(xx,-.1,0),Vector3(xx,.50,0),.83,RED,9)
		"basket":
			k.rod(-UP*1.65,UP*.16,1.81,WOOD,10,2.94)
			k.rod(UP*.16,UP*.55,3.03,HONEY,10)
			hoop(k,UP*.63,X*2.29,UP*1.89,.29,JADE)
			for j in 7:
				var t:=TAU*j/7.;var dot_pos:=Vector3(cos(t)*1.49,.61,sin(t)*1.49)
				k.rod(dot_pos,dot_pos+UP*.56,.56,RED if j%2 else SUN,7,.38)
		"yard","cleat":
			var spread:=5.25 if style=="yard" else 3.8
			k.rod(-X*spread,X*spread,.67,JADE if style=="yard" else HONEY,10)
			for xx:float in [-1,1]:
				k.rod(X*xx*(spread-1.22),X*xx*(spread+.23)+UP*1.53,.65,PEARL,9,.37)
			if style=="yard":
				for i in 5:
					var p:=X*(-3.8+i*1.82)
					k.tri(p-UP*.5,p+X*1.09-UP*.5,p+X*.43-UP*2.64,JADE if i%2 else RED,Z)
			else:
				for xx:float in [-1.2,1.2]:k.rod(X*xx-UP*1.44,X*xx,.54,TEAL,8)
		"fan":
			for i in 9:
				var a:=lerpf(-1.20,1.20,i/9.);var b:=lerpf(-1.20,1.20,(i+1.)/9.)
				var o:=-UP*1.7;var p:=o+Vector3(sin(a),cos(a),0)*4.33+Z*(i%2)*.44
				var q:=o+Vector3(sin(b),cos(b),0)*4.33+Z*((i+1)%2)*.44
				k.tri(o,p,q,PAPER if i%2 else HONEY,Z);k.rod(o,p,.15,PEARL,6)
			k.rod(-X*1.15-UP*1.7,X*1.15-UP*1.7,.52,JADE,9)
		"bell":
			for a:Array in [[-1.5,-1.1,2.73,2.54],[-1.1,.55,2.54,1.59],[.55,1.66,1.59,.70]]:
				k.rod(UP*a[0],UP*a[1],a[2],HONEY,12,a[3])
			k.rod(-UP*1.97,-UP*1.51,.67,JADE,8)
		"winch":
			k.rod(-X*3.7,X*3.7,1.23,TEAL,12)
			for xx:float in [-3.29,3.29]:
				k.rod(X*(xx-.37),X*(xx+.37),2.32,SUN,12)
			for i in 6:
				var xx:float=-2.35+.83*i;k.rod(X*xx,X*(xx+.35),1.39,PEARL,10)
			k.rod(X*3.78,X*3.78+UP*2.87,.43,HONEY,8)
			k.rod(X*3.66+UP*2.87,X*5.25+UP*2.87,.57,RED,9)
	# Every fixed usable item has a tied, closed mounting eye immediately
	# above its own geometry. This rod starts inside a real face, not above
	# the centre of a torus or above a zero-thickness illustrated flag.
	var contact:=Vector3.UP*.25
	match style:
		"float","eye":contact=UP*2.68
		"lamp":contact=UP*3.14
		"basket":contact=UP*2.37
		"fan":contact=UP*2.51+Z*.21
		"bell":contact=UP*1.62
		"winch":contact=X*(-3.29)+UP*1.92
	var tip:=UP*4.05
	k.rod(contact,tip,.23,INK,7)
	k.rod(tip-UP*.24,tip+UP*.08,.30,HONEY,8)
	var m:MeshInstance3D=k.flush(host,r[0]);m.position=r[1];solid(m,1,"fixture","Grip")
	return m
static func sky_triangle(k,a:Vector3,b:Vector3,c:Vector3,ca:Color,cb:Color,cc:Color):
	# One continuous vertical gradient, with explicitly shared colors at
	# every height. Lighting must not turn the upper cap into a dark lid.
	for row:Array in [[a,ca],[b,cb],[c,cc]]:
		k.st.set_normal(UP);k.st.set_color((row[1] as Color).srgb_to_linear());k.st.add_vertex(row[0])
	k.count+=3
static func canal(g):
	var quay:=K.new();var water:=K.new();var sky:=K.new();var o_left:=-126.;var o_right:=307.
	var z:=100.
	while z>-415.:
		var next:=maxf(-415.,z-5.);var a:=shores(z);var b:=shores(next)
		var wl:=Vector3(a.x,g.WATER_Y,z);var wr:=Vector3(a.y,g.WATER_Y,z)
		var nl:=Vector3(b.x,g.WATER_Y,next);var nr:=Vector3(b.y,g.WATER_Y,next)
		water.quad(wl,wr,nr,nl,WATER,UP)
		for side:float in [-1,1]:
			var p:=wl if side<0. else wr;var q:=nl if side<0. else nr
			var endx:=o_left if side<0. else o_right
			var footp:=p-UP*10.;var footq:=q-UP*10.
			var top:=p+UP*5.7;var topq:=q+UP*5.7
			quay.quad(footp,footq,topq,top,STONE,-X*side)
			quay.quad(top,topq,Vector3(endx,top.y,next),Vector3(endx,top.y,z),Color("#b7a29a"),UP)
			# Flush, painted tile borders avoid coplanar overlay.
			quay.rod(top+UP*.17,topq+UP*.17,.39,Color("#e6c1ac"),7)
			if int((45.-z)/5.)%4==1:
				var mid:=p.lerp(q,.45);var e:=X*side*.09
				quay.rod(mid+UP*.2-e,mid+UP*4.95-e,.27,SLATE,7)
		z=next
	var land:=quay.flush(g,"WindingStoneQuays");solid(land,L,"break_floor")
	var liquid:=water.flush(g,"LanternCanalWater")
	var m:=preload("res://WaterLook.gd").surface("level4")
	preload("res://WaterLook.gd").tint(m,"#384f65","#729d9a","#edd3ae",1.18,.84,.96,.22)
	liquid.material_override=m
	var w:=solid(liquid,g.WATER_LAYER,"water");w.set_meta("pool_bounds",AABB(Vector3(-35,g.WATER_Y-12,-415),Vector3(225,12,460)))
	# Batched dusk horizon: opaque shell is present in all directions even
	# in a long ragdoll. A low contrast sky gradient and roofline read as
	# a true outdoor evening, not the wall of a rectangular warehouse.
	var center:=Vector3(83,0,-182)
	for i in 56:
		var t:=TAU*i/56.;var u:=TAU*(i+1)/56.
		var a:=center+Vector3(320*cos(t),0,317*sin(t));var b:=center+Vector3(320*cos(u),0,317*sin(u))
		for band:Array in [[-31.,5.,Color("#ad95a7"),Color("#d5a6aa")],[5.,27.,Color("#d5a6aa"),Color("#f4b8a2")],[27.,77.,Color("#f4b8a2"),Color("#b5adc3")],[77.,156.,Color("#b5adc3"),Color("#808ea9")]]:
			sky_triangle(sky,a+UP*band[0],b+UP*band[0],b+UP*band[1],band[2],band[2],band[3])
			sky_triangle(sky,a+UP*band[0],b+UP*band[1],a+UP*band[1],band[2],band[3],band[3])
		sky.tri(a+UP*156.,b+UP*156.,center+UP*166.,Color("#808ea9"),-UP)
		sky.tri(a-UP*31.,b-UP*31.,center-UP*31.,Color("#777887"),UP)
		var h:=10.+sin(i*1.77)*3.1+cos(i*.92)*4.6
		var rim:=a.lerp(b,.5);var off:Vector3=(center-rim).normalized()*.65
		sky.quad(a+off-UP*10.,b+off-UP*10.,b+off+UP*h,a+off+UP*h,Color("#a493a9"),off)
		if i%2==0:sky.tri(a+off+UP*h,b+off+UP*h,rim+off+UP*(h+8.+i%3),Color("#a493a9"),off)
	var bg:=sky.flush(g,"DuskSkyAndOldTown")
	(bg.material_override as StandardMaterial3D).shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	solid(bg,L,"break_floor")
static func canopy(k,p:Vector3,b:Basis,w:float,h:float,depth:float,paint:Color):
	# Hand-sewn rows follow a real ridged pitched canvas. Each stripe shares
	# an edge with the next one, not a second surface painted over the roof.
	for j in 6:
		var x:float=-w*.5+w*j/6.;var xx:float=-w*.5+w*(j+1)/6.
		for s:float in [-1,1]:
			var corners:=[p+b*Vector3(x,h+1.6,0),p+b*Vector3(xx,h+1.6,0),p+b*Vector3(xx,h,s*depth*.5),p+b*Vector3(x,h,s*depth*.5)]
			var shade:Color=paint if j%2==0 else paint.lerp(PEARL,.42)
			k.quad(corners[0],corners[1],corners[2],corners[3],shade,UP)
			k.quad(corners[2],corners[3],corners[3]-UP*(.75+.21*(j%2)),corners[2]-UP*(.75+.21*((j+1)%2)),shade.darkened(.12),b.z*s)
	for sx:float in [-1,1]:
		for sz:float in [-1,1]:
			var f:=p+b*Vector3(sx*(w*.5-.25),0,sz*(depth*.5-.25))
			k.rod(f-UP*.16,f+UP*(h+.06),.24,WOOD,7)
static func skiff(k,p:Vector3,b:Basis,w:float,l:float,tint:Color):
	# Shallow chine and pinched bow. Deck lies against hull top, no paper-
	# thin floating rectangle. Keel reaches down through the waterline.
	var vs:=[[0.,-.5],[.72,-.35],[1.,-.15],[1.,.24],[.72,.44],[.0,.5],[-.72,.44],[-1.,.24],[-1.,-.15],[-.72,-.35]]
	for i in vs.size():
		var u:Array=vs[i];var v:Array=vs[(i+1)%vs.size()]
		var a:=p+b*Vector3(u[0]*w,0,u[1]*l);var c:=p+b*Vector3(v[0]*w,0,v[1]*l)
		var d:=p+b*Vector3(u[0]*w*.72,-2.1,u[1]*l*.92);var e:=p+b*Vector3(v[0]*w*.72,-2.1,v[1]*l*.92)
		k.tri(p,a,c,WOOD,UP);k.quad(a,c,e,d,tint,((a+c)*.5-p).normalized())
		k.tri(p-UP*2.1,d,e,DARK,-UP)
		k.rod(a+UP*.04,c+UP*.04,.16,HONEY,6)
static func stall(k,p:Vector3,yaw:float,a:int):
	var b:=Basis(UP,yaw);var color:Color=AWNING[posmod(a,AWNING.size())]
	var w:=8.3+(a%3)*1.15;var hh:=5.5+(a%2)*.7
	canopy(k,p,b,w,hh,5.0,color)
	k.block(p+UP*1.35,Vector3(w*.86,2.70,3.65),WOOD,b)
	k.block(p+UP*2.80,Vector3(w*.94,.21,4.10),PEARL,b)
	for j in 3:
		var c:=p+b*Vector3((j-1)*w*.24,2.95,0)
		if (a+j)%3==0:
			for m in 3:k.rod(c+b.x*(m-1)*.57,c+b.x*(m-1)*.57+UP*.64,.44,RED if j%2 else HONEY,8,.33)
		elif (a+j)%3==1:
			k.rod(c,c+UP*.75,.79,TEAL,8,.62);k.rod(c+UP*.75,c+UP*1.00,.40,PEARL,8,.38)
		else:
			k.rod(c,c+UP*.76,.60,WOOD,9,1.04);k.rod(c+UP*.76,c+UP*.89,1.08,HONEY,9)
static func pavilion(k,p:Vector3,w:float,d:float,roof:Color):
	# Columned terrace, shallow curved tiled eaves and a narrow lantern
	# crown. The deck stands on real piles with continuous four-sided sides.
	var h:=w*.63
	k.block(p-UP*.41,Vector3(w*2.03,.82,d*2.03),WOOD)
	for sx:float in [-1,1]:
		for sz:float in [-1,1]:
			var base:=p+Vector3(sx*w*.85,0,sz*d*.85)
			k.rod(base-UP*20.,base, .52,DARK,8)
			k.rod(base,base+UP*h,.50,RED,9)
			lamp(k,base+Vector3(-sx*.94,h-1.48,-sz*.72),.59,HONEY)
			k.rod(base+UP*(h-.08),base+Vector3(-sx*.94,h-.08,-sz*.72),.12,WOOD,6)
			k.rod(base+Vector3(-sx*.94,h-.08,-sz*.72),base+Vector3(-sx*.94,h-1.48+.59*2.35,-sz*.72),.09,DARK,6)
	# Curved corners sweep upward, not another rectangular tarp.
	var plan:=[Vector2(-1,-1),Vector2(0,-1),Vector2(1,-1),Vector2(1,0),Vector2(1,1),Vector2(0,1),Vector2(-1,1),Vector2(-1,0)]
	for j in 8:
		var a:Vector2=plan[j];var b:Vector2=plan[(j+1)%8]
		var lower:=p+Vector3(a.x*w*1.07,h+(.74 if j%2==0 else 0.),a.y*d*1.07)
		var next:=p+Vector3(b.x*w*1.07,h+(.74 if j%2==1 else 0.),b.y*d*1.07)
		var upper:=p+Vector3(a.x*w*.48,h+3.8,a.y*d*.45);var high:=p+Vector3(b.x*w*.48,h+3.8,b.y*d*.45)
		k.quad(lower,next,high,upper,roof,UP)
		k.rod(lower,next,.23,HONEY,7)
		var crown:=p+Vector3(a.x*w*.48,h+5.84,a.y*d*.45);var top:=p+Vector3(b.x*w*.48,h+5.84,b.y*d*.45)
		k.quad(upper,high,top,crown,PEARL if j%2 else HONEY,Vector3(a.x+b.x,0,a.y+b.y))
		k.tri(crown,top,p+UP*(h+8.44),roof.darkened(.1),UP)
	for sign_:float in [-1,1]:
		k.rod(p+Vector3(sign_*w*.85,2.,-d*.87),p+Vector3(sign_*w*.85,2.,d*.87),.18,JADE,7)
static func distant_house(k,p:Vector3,w:float,h:float,id:int):
	var d:=5.2+id%3
	k.block(p+UP*h*.5,Vector3(w*2.,h,d*2.),HOUSES[id%HOUSES.size()])
	var base:=p+UP*h
	for s:float in [-1,1]:
		var e:=base+X*(w+.39)*s
		k.quad(e-Z*(d+.32),e+Z*(d+.32),base+UP*3.95+Z*(d+.32),base+UP*3.95-Z*(d+.32),PLUM if id%3 else TEAL,UP)
		k.tri(base+X*w+Z*s*d,base-X*w+Z*s*d,base+UP*3.93+Z*s*d,HOUSES[id%HOUSES.size()],Z*s)
		for j in 4:
			var wy:=h*.23+float(j/2)*h*.43
			var face:=p+Vector3((j%2-.5)*w*.99,wy,s*(d+.08))
			k.block(face,Vector3(.98+.50*(id%2),1.85,.23),HONEY if (id+j)%4==0 else SLATE)
static func market(g):
	var k:=K.new()
	# Banks carry independent clusters with deliberate open space at turns.
	for j in 25:
		var zz:=19.-j*16.6
		for s:float in [-1,1]:
			var sh:=shores(zz);var bx:=sh.x if s<0 else sh.y
			var setback:=18.*smoothstep(123.,151.,-zz)*(1.-smoothstep(195.,219.,-zz)) if s>0 else 0.
			var grid:=Vector3(bx+s*(17.1+setback+5.6*sin(j*.83+s)),g.WATER_Y+5.70,zz)
			# Alternating tighter corners / little open wharfs, not a repeated arcade.
			if j%6 not in [1,5] or s<0:stall(k,grid,1.24*s+.20*sin(j*.85),j+(2 if s>0 else 0))
			if j%3==2 and s>0:continue
			var home:=grid+X*s*(15.+5.*sin(j))+Z*(1.5+j%3)
			var h:=12.+float((j*7+int(s>0)*3)%13)
			var size:=Vector3(11.0, h,12.+j%3)
			k.block(home+UP*h*.5,size,HOUSES[posmod(j+int(s>0),HOUSES.size())])
			var rb:=home+UP*h;var side:=size.x*.5;var depth:=size.z*.53
			var gable:=Vector3(0,3.7+(j%3),0)
			for side_s:float in [-1,1]:
				k.quad(rb+X*side_s*(side+.5)-Z*depth,rb+X*side_s*(side+.5)+Z*depth,rb+gable+Z*depth,rb+gable-Z*depth,DARK if j%3 else PLUM,UP)
				k.tri(rb-X*side+Z*depth*side_s,rb+X*side+Z*depth*side_s,rb+gable+Z*depth*side_s,HOUSES[posmod(j+int(s>0),HOUSES.size())],Z*side_s)
			for floor_ in 2:
				for win in 3:
					var c:=home+Vector3(-s*(side+.07),4.7+floor_*h*.4,-4.0+win*3.9)
					k.block(c,Vector3(.16,2.49,1.59),HONEY if posmod(j+win+floor_,3)==0 else SLATE)
			# A real cut-stone door and projecting eaves on the canal face.
			var door:=home+Vector3(-s*(side+.13),1.8,.62)
			k.block(door,Vector3(.23,3.6,2.42),DARK)
			k.rod(door+Vector3(-s*.18,.05,.57),door+Vector3(-s*.22,.05,.57),.12,HONEY,7)
			k.block(rb+Vector3(-s*(side+.21),.05,0),Vector3(.63,.38,depth*2.02),WOOD)
			for win in 2:
				var stair:=home+Vector3(-2.55+win*4.6,h*.69,depth-.09)
				k.block(stair,Vector3(1.85,2.24,.33),HONEY if (j+win)%3==0 else SLATE)
			if j%3==0:
				k.block(home+Vector3(2.2,h+3.01,-2.15),Vector3(1.35,2.8,1.54),STONE)
	# A raised tea pavilion occupies the open inside of the first turn; later
	# the canal's concrete weighing house takes over the view.
	pavilion(k,Vector3(98.,-4.2,-32.),13.,10.,PLUM)
	pavilion(k,Vector3(250.,-7.0,-151.),16.,13.,TEAL)
	pavilion(k,Vector3(-30.,-7.7,-301.),10.,8.,RED)
	# The first outward swing looks back *past* the riverfront row. Give
	# that street a proper old-town silhouette, not a blank ground apron
	# ending abruptly at the horizon.
	for j in 12:
		var zz:=61.0+sin(j*1.42)*3.7
		var xx:=70.+j*15.8
		distant_house(k,Vector3(xx,-8.3,zz),6.5+j%3,11.+(j%4)*2.8,j)
	for j in 9:
		distant_house(k,Vector3(235.+7.0*sin(j*.7),-8.3,-98.+j*16.4),6.4+j%2,13.+j%4*2.4,j+5)
	distant_house(k,Vector3(188,-8.3,16),12.1,27.,3)
	# Finial and onion roof over the night customs house read even from the
	# distant arc where individual crates have dropped below eye level.
	var dome:=Vector3(188,18.7,16)
	k.rod(dome,dome+UP*4.7,6.4,TEAL,16,7.5)
	k.rod(dome+UP*4.7,dome+UP*8.5,7.5,JADE.darkened(.21),16,4.8)
	k.rod(dome+UP*8.5,dome+UP*12.6,4.8,TEAL,16,.80)
	k.rod(dome+UP*12.6,dome+UP*15.8,.32,HONEY,8,.12)
	# End of the water beyond the launch: an actual buttressed gatehouse,
	# with an arch opening low over the river instead of a visible water seam.
	var arch:=Vector3(26.,-8.3,80.)
	for si:float in [-1,1]:
		k.block(arch+Vector3(si*24.,1.1,0),Vector3(17.,15.,8.),STONE)
	for j in 16:
		var aa:=PI*j/16.;var bb:=PI*(j+1)/16.
		var p:=arch+Vector3(cos(aa)*19.,sin(aa)*10.+1.,0);var q:=arch+Vector3(cos(bb)*19.,sin(bb)*10.+1.,0)
		k.quad(p+Z*3.9,q+Z*3.9,q-Z*3.9,p-Z*3.9,STONE,-UP)
		for si:float in [-1,1]:
			k.quad(p+Z*3.9*si,q+Z*3.9*si,Vector3(q.x,arch.y+14.,q.z+3.9*si),Vector3(p.x,arch.y+14.,p.z+3.9*si),STONE,Z*si)
	k.block(arch+UP*14.15,Vector3(66.,.30,8.1),WOOD)
	# A portable market clock and hung paper lanterns by the short return.
	for p:Vector3 in [Vector3(63.,-8.3,-275.),Vector3(24.,-8.3,-111.),Vector3(211.,-8.3,-204.)]:
		k.rod(p-UP*9.,p+UP*13.,.36,DARK,8)
		k.rod(p+UP*12.8-X*2.3,p+UP*12.8+X*2.3,.23,WOOD,7)
		for sign_:float in [-1,1]:
			var center:=p+UP*10.63+X*(sign_*1.98)
			lamp(k,center,.76,HONEY if sign_>0 else PAPER)
			k.rod(center+UP*1.75,p+UP*12.8+X*(sign_*1.98),.1,DARK,6)
	# Deck to the winch post tied into the western quay, and piers to the
	# ferry. These are intentional landings rather than unmounted platforms.
	var pivot:Vector3=g.PIER
	var left:=shores(pivot.z).x
	k.block(Vector3((left+pivot.x)*.5,pivot.y-.35,pivot.z),Vector3(pivot.x-left+.8,.81,5.7),WOOD)
	k.rod(pivot-UP*15.,pivot-UP*.37,4.25,STONE,12)
	# A real matching landing on the far bank: open span fits the narrow
	# reveal; when folded the physical, visible gap is completely navigable.
	var far:=shores(pivot.z).y+1.5
	var joint:=pivot.x+29.78
	k.block(Vector3((joint+far)*.5,pivot.y-.24,pivot.z),Vector3(far-joint,.91,5.55),WOOD)
	for s:float in [-1,1]:
		k.rod(Vector3(joint+1.,g.WATER_Y-6.,pivot.z+s*2.19),Vector3(joint+1.,pivot.y-.68,pivot.z+s*2.19),.58,STONE,8)
		for j in 6:
			var u:=lerpf(joint+1.,far-1.,j/5.)
			k.rod(Vector3(u,pivot.y+.22,pivot.z+s*2.63),Vector3(u,pivot.y+2.78,pivot.z+s*2.63),.22,TEAL,8)
		k.rod(Vector3(joint+1.,pivot.y+2.78,pivot.z+s*2.63),Vector3(far-1.,pivot.y+2.78,pivot.z+s*2.63),.27,JADE,8)
	# A piled dispatch dock ties the launch stall to the west bank.
	var origin:=shores(4.).x
	k.block(Vector3((origin-11.)*.5,-.42,4.),Vector3(-11.-origin+.09,.71,9.11),WOOD)
	for xx:float in [-8.5,8.5,origin+2.]:
		for zz:float in [1.,8.]:
			k.rod(Vector3(xx,-20.8,zz),Vector3(xx,-.80,zz),.59,DARK,8)

	for r:Array in [[Vector3(25,-13.2,-66),.36,TEAL],[Vector3(106,-13.2,-116),-.28,RED],[Vector3(122,-13.2,-241),.56,PLUM],[Vector3(30,-13.2,-360),.21,TEAL]]:
		var p:Vector3=r[0];var b:=Basis(UP,r[1]);skiff(k,p,b,2.45,13.0,r[2])
		# One produce skiff, one little covered passenger launch.
		if p.x>100.:
			canopy(k,p+UP*.1,b,3.9,2.72,5.1,PAPER)
		else:
			for j in 3:
				var c:=p+b*Vector3(0,.06,(j-1)*2.24)
				k.rod(c,c+UP*1.15,1.02,WOOD,10);k.rod(c+UP*.7,c+UP*.93,1.07,TEAL,10)
	# Distinct roofed food hall, not just more stalls on the bank. A high,
	# swooping ridge follows the bend while the street below stays open.
	var arc:=[Vector3(-11,0,-22),Vector3(-10,0,-48),Vector3(0,0,-77),Vector3(21,0,-101),Vector3(49,0,-112),Vector3(77,0,-106)]
	for j in range(1,arc.size()):
		var a:Vector3=arc[j-1];var c:Vector3=arc[j];var along:=a.direction_to(c)
		var right:=along.cross(UP).normalized();var ya:=39.+j*1.5;var yb:=ya+1.5
		for u in 5:
			var st:float=u*.2;var end:float=(u+1)*.2
			var p:=a.lerp(c,st);var q:=a.lerp(c,end);var py:=lerpf(ya,yb,st);var qy:=lerpf(ya,yb,end)
			for s:float in [-1,1]:
				var w:=5.9 if s<0 else 8.5
				k.quad(p+UP*py,p+right*s*w+UP*(py-4.),q+right*s*w+UP*(qy-4.),q+UP*qy,PLUM if u%2==0 else PLUM.lerp(PAPER,.30),UP)
		for s:float in [-1,1]:
			# Long beams sit on the column tops at the outer edge of the roof.
			var col:=a+right*s*(5.9 if s<0 else 8.5)
			k.rod(col+UP*(g.WATER_Y-1.),col+UP*(ya-4.),.39,DARK,8)
			var top:=a+UP*ya
			k.rod(col+UP*(ya-4.),top,.28,WOOD,8)
	# One light mast per station, not full-height center posts in the flight
	# line. The arm and cable meet the real fixture's top eye at y+4.05.
	for r:Array in g.ENTRY+g.TOWPATH+g.DRAW+[g.RECOVERY]+g.EXIT:
		if r[0]=="BridgeEye":continue
		var p:Vector3=r[1];var sign_:float=1. if posmod((r[0] as String).length(),2) else -1.
		if r[0] in ["BridgeWinch","TowropeFork"]:sign_=-1.
		var shore:=shores(p.z)
		var ax:float=(shore.y+3.6 if sign_>0 else shore.x-3.6)
		var clearance:=25.4 if r[0]=="SailBrace" else 14.6
		if absf(ax-p.x)<clearance:ax=p.x+sign_*clearance
		var mount_z:float=p.z-9.5 if r[0]=="TowropeFork" else p.z
		var top:=Vector3(ax,p.y+7.6,mount_z)
		var base:=Vector3(ax,g.WATER_Y-8.0,mount_z)
		k.rod(base,top,.52,DARK,8,.36)
		var beam:=top.lerp(Vector3(p.x,top.y,p.z),.73)
		k.rod(top,beam,.38,WOOD,7,.24)
		k.rod(top-UP*3.2,top.lerp(beam,.58),.22,WOOD,7)
		var eye_top:=p+UP*4.08
		k.rod(beam,eye_top,.145,HONEY,6)
		if posmod((r[0] as String).length(),3)==0:
			# The pendant is suspended by its top mounting eye.
			var pos:=top.lerp(beam,.28)
			k.rod(pos,pos-UP*1.25,.08,INK,5);lamp(k,pos-UP*(1.25+.53*2.35),.53,HONEY)
	var c:Vector3=g.DRAW[0][1];var hinge:Vector3=g.PIER
	var guide:=Vector3(hinge.x,39.,hinge.z-6.85)
	k.rod(guide-UP*59.,guide,.53,TEAL,8)
	k.rod(c-X*3.25+UP*2.12,Vector3(c.x-7.,c.y+8.,c.z),.17,INK,7)
	k.rod(Vector3(c.x-7.,c.y+8.,c.z),guide,.19,INK,7)
	k.rod(guide,hinge+UP*1.18,.19,INK,7)
	k.rod(guide-X*.58,guide+X*.58,1.04,HONEY,10)
	solid(k.flush(g,"AwningMarketAndLampDavits"),L,"break_floor")
static func bridge(g):
	g.bridge=Node3D.new();g.bridge.name="SwingBridgeTurntable";g.add_child(g.bridge);g.bridge.position=g.PIER
	var k:=K.new()
	var mid:=Vector3(13.6,0,0)
	k.block(mid-UP*.6,Vector3(32.,1.3,5.2),TEAL)
	k.block(mid+UP*.17,Vector3(31.9,.24,5.16),WOOD)
	# Cantilevered lattice deck comes to a point over the canal.
	for s:float in [-1,1]:
		var z:float=s*2.52
		k.rod(Vector3(-2.,2.2,z),Vector3(28.,2.2,z),.23,JADE,8)
		for j in 9:
			var xx:float=-2.+j*3.7
			k.rod(Vector3(xx,.24,z),Vector3(xx,2.2,z),.22,JADE,7)
			if j<8:k.rod(Vector3(xx,.42,z),Vector3(xx+3.7,1.85,z),.14,JADE,6)
	for z:float in [-2.15,2.15]:
		k.rod(Vector3(0,.28,z),Vector3(0,22.,z),.63,TEAL,9,.33)
		k.rod(Vector3(0,22.,z),Vector3(25.,.39,z),.20,PEARL,7)
	# This boom is visibly rooted in the deck. A pair of mainstays and one
	# cantilever reach out to the eye's TOP; no pole runs below the hook.
	k.rod(Vector3(9,.25,-2.1),Vector3(9,38.,-2.1),.72,TEAL,9,.45)
	k.rod(Vector3(2,.38,2.18),Vector3(9,29.,-2.1),.30,TEAL,8)
	k.rod(Vector3(9,38.,-2.1),g.EYE+UP*4.08,.42,HONEY,8,.22)
	k.rod(Vector3(9,30.,-2.1),Vector3(19,37.53,-1.05),.23,TEAL,7)
	var d:MeshInstance3D=k.flush(g.bridge,"RivetedBridge");var body:=solid(d,L,"break_floor");body.set_meta("pivot",g.bridge)
	g.eye=grip_mesh(g.bridge,["BridgeEye",g.EYE,g.S,"eye"])
	g.eye.get_node("Grip").set_meta("pivot",g.bridge)
	var crank:=g.get_node("BridgeWinch") as Node3D
	g.winch_drum=Node3D.new();g.winch_drum.name="IndexWheel";crank.add_child(g.winch_drum);g.winch_drum.position=-X*3.85
	var wheel:=K.new()
	for j in 4:
		var t:=TAU*j/4.;var uu:=Vector3(0,cos(t),sin(t));wheel.rod(Vector3.ZERO,uu*2.05,.20,SUN,7)
	wheel.rod(-X*.18,X*.18,.50,RED,8)
	var wh:=wheel.flush(g.winch_drum,"WinchIndexSpokes");solid(wh,L,"break_floor")
	g.catch_signal=Node3D.new();g.catch_signal.name="BridgeSemaphore";g.bridge.add_child(g.catch_signal);g.catch_signal.position=Vector3(0,21.98,-2.1)
	var flag:=K.new();flag.rod(Vector3.ZERO,UP*3.21,.18,TEAL,7)
	flag.quad(UP*3.12,UP*3.12+X*2.45,UP*1.71+X*2.45,UP*1.71,HONEY,Z)
	var f:=flag.flush(g.catch_signal,"SilkSignal");solid(f,L,"break_floor")
static func finish(g):
	var k:=K.new();var top:Vector3=g.PAPER-UP*4.28
	var boat:=top-Z*3.8
	skiff(k,boat,Basis.IDENTITY,3.10,11.8,TEAL)
	# Raised night-ferry landing rides on pilings rather than a hovering pad.
	for sx:float in [-1,1]:
		for sz:float in [-1,1]:
			var p:=boat+X*sx*2.10+Z*sz*2.4
			k.rod(p-UP*29.,p-UP*.62,.43,WOOD,8)
	for sx:float in [-1,1]:
		var p:=boat+X*sx*2.6-Z*1.7
		k.rod(p,p+UP*7.35,.24,DARK,8)
		lamp(k,p+UP*(7.35+.42*1.83),.42,PAPER)
	var n:=k.flush(g,"LastFerryLanding");var b:=solid(n,1,"finish_pad");b.add_to_group("break_floor")
	# Close-catch option for a player coming in wide after the missed
	# bridge. The eye is mounted in this ferry's davit, above the paper,
	# so the normal long landing remains open and unchanged.
	var davit:=K.new();var head:Vector3=g.MOORING[1]+UP*4.08
	var base:=boat+X*2.36+Z*1.42
	var topmast:=Vector3(base.x,head.y+1.53,base.z)
	davit.rod(base+UP*.02,topmast,.35,TEAL,8,.24)
	davit.rod(topmast,head,.32,HONEY,8,.23)
	davit.rod(topmast-UP*3.6,topmast.lerp(head,.57),.19,TEAL,8)
	var post:=davit.flush(g,"FerryMooringDavit");solid(post,L,"break_floor")
	var gang:=K.new();var a:=boat+Vector3(2.54,-.01,-1.10);var sh:=shores(a.z)
	var end:=Vector3(sh.y+.8,g.WATER_Y+5.71,a.z-3.2);var width:=Z*1.41
	gang.quad(a-width,end-width,end+width,a+width,WOOD,UP)
	gang.quad(a-width,end-width,end-width-UP*.57,a-width-UP*.57,DARK,-Z)
	gang.quad(a+width,end+width,end+width-UP*.57,a+width-UP*.57,DARK,Z)
	for j in 7:
		var p:=a.lerp(end,j/6.)
		for s:float in [-1,1]:gang.rod(p+width*s,p+width*s+UP*1.35,.16,TEAL,7)
	for s:float in [-1,1]:gang.rod(a+width*s+UP*1.35,end+width*s+UP*1.35,.23,HONEY,7)
	solid(gang.flush(g,"FerryBoardingRamp"),L,"break_floor")
