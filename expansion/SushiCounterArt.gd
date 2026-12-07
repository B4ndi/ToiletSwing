extends RefCounted
## Matte, batched low-poly scenery. Catch faces, the room and the working chef
## all get collision from the geometry you see; no invisible catch boxes.
const Ink:=preload("res://expansion/PinMuseumScenery.gd")
const INK:=Color("#354242")
const NORI:=Color("#344643")
const TIMBER:=Color("#bf8d62")
const PALE:=Color("#eed9b1")
const RICE:=Color("#eee5ca")
const CEDAR:=Color("#b47753")
const EDGE:=Color("#84573f")
const CORAL:=Color("#eb856f")
const TUNA:=Color("#bb6558")
const TEAL:=Color("#6a9da0")
const TEA:=Color("#9eb88a")
const SPRIG:=Color("#629079")
const INDIGO:=Color("#536b7d")
const BRASS:=Color("#c8a471")
const LAYER_SCENERY:=1
const HAND_LAYER:=256

static func body_for(n:MeshInstance3D,group:String,layer:int):
	var b:=StaticBody3D.new();b.name="KitchenSurface";b.collision_layer=layer;b.collision_mask=0
	b.add_to_group(group);n.add_child(b)
	var c:=CollisionShape3D.new();var tri:=n.mesh.create_trimesh_shape();tri.backface_collision=true;c.shape=tri;b.add_child(c)
	return b

## Revolved ceramics and folded shades. Non-circular footprint, lathe has
## genuine underside, lips and cavities instead of a solid bounding cylinder.
static func lathe(k,c:Vector3,profile:Array,aspect:Vector2,shades:Array,sides:=18,shallow_heel:=false):
	for j in range(1,profile.size()):
		var p:Vector2=profile[j-1];var q:Vector2=profile[j]
		for i in sides:
			var a:=TAU*i/sides;var b:=TAU*(i+1)/sides
			var u:=Vector3(aspect.x*cos(a),0,aspect.y*sin(a));var v:=Vector3(aspect.x*cos(b),0,aspect.y*sin(b))
			var n:Vector3=(u+v)*(q.y-p.y)+Vector3.UP*(p.x-q.x)*2
			var a0:=u*p.x+Vector3.UP*p.y;var a1:=v*p.x+Vector3.UP*p.y
			var b0:=u*q.x+Vector3.UP*q.y;var b1:=v*q.x+Vector3.UP*q.y
			if shallow_heel:
				a0=saucer_foot(a0);a1=saucer_foot(a1);b0=saucer_foot(b0);b1=saucer_foot(b1)
			k.quad(c+a0,c+a1,c+b1,c+b0,shades[(j-1)%shades.size()],n)

static func saucer_foot(p:Vector3)->Vector3:
	# Flatten the underside toward the serving lip. The left heel stays full
	# depth: that is the physical side grip on a missed chef's-cut rejoin.
	var lift:=maxf(0.,-.30-p.y)*.92
	p.y=lerpf(p.y,p.y+lift,smoothstep(-2.05,-.70,p.x))
	return p
static func lantern(k,p:Vector3,f:Color):
	lathe(k,p,[Vector2(0,-3.7),Vector2(1.65,-3.7),Vector2(2,-3.2),Vector2(3.25,-2.3),Vector2(3.75,-.8),Vector2(3.75,1.1),Vector2(3.2,2.65),Vector2(1.9,3.4),Vector2(1.65,3.75),Vector2(0,3.75)],Vector2(1,.85),[INK,BRASS,f,f,f,f,f,BRASS,INK],18)
	for ring:Vector2 in [Vector2(3.52,-1.64),Vector2(3.77,0),Vector2(3.60,1.7)]:
		lathe(k,p,[Vector2(ring.x,ring.y-.065),Vector2(ring.x+.04,ring.y+.065)],Vector2(1,.85),[PALE])
static func label(g,p:Vector3,words:String,px:float,col:Color,angle:=0.0):
	var l:Label3D=Ink.label(g,p,words,px,col,angle);l.outline_size=2
	return l
static func grip_prop(g,row:Array,cut:bool,i:float)->MeshInstance3D:
	var k=Ink.new()
	var enamel:=CORAL if cut else TEAL
	match row[2]:
		"lantern": lantern(k,Vector3.ZERO,enamel)
		"clip":
			# Chef's hanging ticket, with a curled, ink-striped end.
			k.rod(Vector3(-4.2,1.5,0),Vector3(4.2,1.5,0),.95,BRASS,10)
			# At the first ticket a full-length curl swept through the head on a
			# normal catch. Fold just its lower end, not the rail or the target.
			var tuck:=1.30 if row[0]=="FirstOrder" else 0.0
			k.block(Vector3(0,-.65+tuck*.5,-tuck*.05),Vector3(5.5,4.4-tuck,.80),PALE,Basis(Vector3.RIGHT,-.10))
			k.block(Vector3(0,.28,.48),Vector3(4.5,.70,.10),enamel)
			for j in 3:k.block(Vector3(-.30,-.50-j*(.55-.17*tuck),.47+j*(.08-.026*tuck)),Vector3(2.7-j*.53,.14,.10),INK)
			k.rod(Vector3(-2.8,-2.91+tuck,.34-.10*tuck),Vector3(2.8,-2.91+tuck,.34-.10*tuck),.35,enamel)
		"whisk":
			# Chasen: the bamboo ribs/flared skirt are hollow rather than a cube.
			lathe(k,Vector3.ZERO,[Vector2(0,-1.8),Vector2(2.3,-1.8),Vector2(1.9,-.2),Vector2(1.2,1),Vector2(1.20,3.5),Vector2(0,3.5)],Vector2(1,1),[PALE,BRASS,enamel,TIMBER,INK],14)
			for j in 12:
				var a:=TAU*j/12;var d:=Vector3(cos(a),0,sin(a))
				k.rod(d*1.75+Vector3.DOWN*.82,d*3.75+Vector3.DOWN*3.25,.23,PALE,6,.13)
				k.rod(d*3.75+Vector3.DOWN*3.25,d*2.7+Vector3.DOWN*3.87,.13,TIMBER,6,.08)
		"paddle":
			# Rice server suspended by the handle. Shallow bowl has a real face.
			lathe(k,Vector3(-1.1,-.35,0),[Vector2(0,-1.35),Vector2(1.8,-1.28),Vector2(2.7,-.62),Vector2(3.03,.12),Vector2(2.79,.29),Vector2(1.85,-.69),Vector2(0,-.80)],Vector2(1.26,.85),[enamel,PALE,enamel,BRASS,PALE,PALE])
			k.rod(Vector3(.8,-.4,0),Vector3(5.6,2.0,0),.68,TIMBER,8,.42)
			k.rod(Vector3(4.65,1.56,0),Vector3(5.75,2.07,0),.56,enamel,8,.50)
		"cup":
			lathe(k,Vector3.ZERO,[Vector2(0,-2.4),Vector2(2.35,-2.4),Vector2(2.65,-1.55),Vector2(3.65,1.6),Vector2(3.72,2.1),Vector2(3.37,2.21),Vector2(2.95,.52),Vector2(0,.12)],Vector2(1,.88),[INDIGO,PALE,enamel,INDIGO,PALE,PALE,TEA],18,row[0]=="CobaltSaucer")
		_:
			lathe(k,Vector3.ZERO,[Vector2(0,-1.9),Vector2(3.9,-1.9),Vector2(3.95,-1.38),Vector2(2.85,-1.05),Vector2(2.65,.35),Vector2(1.8,1.68),Vector2(.58,2.25),Vector2(.5,2.85),Vector2(0,2.95)],Vector2(1,.9),[INDIGO,BRASS,enamel,BRASS,BRASS,BRASS,INK,PALE],16)
	var n:MeshInstance3D=k.flush(g,row[0]);n.position=row[1]
	body_for(n,"fixture",1)
	return n

static func salmon(k,p:Vector3,s:float):
	# Oblique fat lines follow the curved face, not a rectangular painted box.
	lathe(k,p,[Vector2(0,0)*s,Vector2(2.3,.2)*s,Vector2(2.65,.80)*s,Vector2(2.62,2.05)*s,Vector2(2.15,2.53)*s,Vector2(0,2.63)*s],Vector2(1.7,.88),[RICE,RICE,Color("#ddd5b5"),RICE,RICE],18)
	lathe(k,p,[Vector2(0,2.2)*s,Vector2(2.65,1.70)*s,Vector2(2.9,2.1)*s,Vector2(2.65,3.05)*s,Vector2(1.6,3.54)*s,Vector2(0,3.72)*s],Vector2(1.75,.96),[TUNA,TUNA,CORAL,CORAL,CORAL],20)
	for dx:float in [-2.7,-1.1,.5,2.1]:
		var half:=sqrt(maxf(.1,1.0-pow(dx/5.0,2.0)))*2.18
		var a:=p+Vector3(dx-.75,3.23,-half)*s;var b:=p+Vector3(dx+.15,3.75,0)*s;var c:=p+Vector3(dx+.93,2.87,half)*s
		k.rod(a,b,.105*s,PALE,5);k.rod(b,c,.105*s,PALE,5)
static func maki(k,p:Vector3,s:float,tall:=1.0):
	lathe(k,p,[Vector2(0,0)*s,Vector2(3.10,0)*s,Vector2(3.25,.25)*s,Vector2(3.25,3.35*tall)*s,Vector2(3.1,3.50*tall)*s,Vector2(0,3.50*tall)*s],Vector2(1,.92),[NORI,NORI,NORI,NORI,RICE],18)
	k.disc(p+Vector3(.26,3.515*tall,.12)*s,1.47*s,1.27*s,.015*s,CORAL,TUNA,10)
	k.disc(p+Vector3(-1.3,3.518*tall,-.4)*s,.78*s,.64*s,.015*s,SPRIG,TEA,8)
	k.disc(p+Vector3(.84,3.53*tall,-.88)*s,.54*s,.43*s,.015*s,PALE,PALE,8)
static func plate(k,p:Vector3,r:float,col:Color):
	lathe(k,p,[Vector2(0,-.75),Vector2(r*.65,-.75),Vector2(r*.92,-.27),Vector2(r,.44),Vector2(r,.78),Vector2(r*.90,.86),Vector2(r*.72,.15),Vector2(0,.11)],Vector2(1,.80),[INDIGO,col,col,col,PALE,col,col],22)
static func chef_hand(g,at:Vector3)->MeshInstance3D:
	var k=Ink.new()
	maki(k,Vector3.ZERO,2.35,1.56)
	# The sushi has a cut face on both ends. Shitter approaches it from
	# below, so just painting the garnish on top would look like a tyre.
	lathe(k,Vector3.ZERO,[Vector2(0,-.045),Vector2(6.70,-.045),Vector2(6.85,.06)],Vector2(1,.92),[RICE,NORI],18)
	lathe(k,Vector3(.15,-.08,-.28),[Vector2(0,0),Vector2(3.12,0)],Vector2(1,.8),[CORAL],10)
	lathe(k,Vector3(-3.35,-.09,.22),[Vector2(0,0),Vector2(1.46,0)],Vector2(1,.84),[TEA],8)
	for j in 18:
		var a:=TAU*j/18;var d:=Vector3(cos(a),0,.92*sin(a));var t:=Vector3(-d.z,0,d.x)
		for f:float in [3.2,8.5]:
			var p:=d*7.61+Vector3.UP*(f+.40*sin(j*2.7))
			k.rod(p-t*.46,p+t*.46+Vector3.UP*.13,.075,Color("#597064"),5)
	# Lacquered gripping ends are angled into either side of the maki. Pale
	# tips stay legible against the dark nori when they lift it off the plate.
	for side:float in [-1,1]:
		var a:=Vector3(-.8,5.3,side*6.62)
		var b:=Vector3(5.4,17.4,side*6.55)
		var c:=Vector3(15.8,37.4,side*4.80)
		k.rod(a,b,.68,PALE,8,.92);k.rod(b,c,.93,CORAL,8,1.26)
		for f:float in [.65,.76,.88]:k.rod(b.lerp(c,f),b.lerp(c,f+.018),1.24,BRASS,8)
	# Sleeve and flesh wrap the sticks rather than two magic floating rods.
	k.rod(Vector3(14.7,35,-3),Vector3(20,40,-6),4.0,Color("#d6ae91"),10,4.7)
	k.rod(Vector3(14.1,34.2,-3.7),Vector3(15.5,33.1,4.5),1.45,Color("#e2b8a1"),9,1.30)
	k.rod(Vector3(15.45,33.1,4.5),Vector3(17.7,35.0,5.4),1.30,Color("#dfb19a"),9,.9)
	k.rod(Vector3(18.6,38.5,-5.7),Vector3(23,42.8,-12),4.9,Color("#ece1c9"),12,5.4)
	k.rod(Vector3(22.6,42.4,-11.6),Vector3(30,55,-28),5.25,Color("#ded6bb"),12,6.0)
	var n:MeshInstance3D=k.flush(g,"ChefsWorkingChopsticks")
	n.position=at
	var b:StaticBody3D=body_for(n,"break_floor",HAND_LAYER);b.add_to_group("serving_maki")
	return n
static func noren(k,p:Vector3,yaw:float,shade:Color,variant:int):
	var u:=Vector3.RIGHT.rotated(Vector3.UP,yaw);var facing:=Vector3.BACK.rotated(Vector3.UP,yaw)
	for side:float in [-1,1]:
		k.rod(p+u*side*19,p+u*side*19+Vector3.UP*47,1.05,CEDAR,8)
	k.rod(p-u*21+Vector3.UP*46,p+u*21+Vector3.UP*46,.85,PALE,10)
	# Individually folded leaves with inverted-V notches to create a fabric
	# silhouette; stylised rice/sun mon is printed, not a floating decal.
	for j in 5:
		var c:=p+u*(j-2)*7.25
		var bottom:=Vector3.UP*(24.0+1.2*sin(j+variant))
		var a:=c-u*3.53+Vector3.UP*45.5;var b:=c+Vector3.UP*45.5+facing*.7
		var d:=c+u*3.53+Vector3.UP*45.5;var l:=c-u*3.4+bottom;var r:=c+u*3.4+bottom
		var m:=c+bottom+Vector3.UP*(1.6+.25*j)+facing*.70
		k.quad(a,b,m,l,shade,facing);k.quad(b,d,r,m,shade.lightened(.045),facing)
		k.quad(l+Vector3.UP*.9,r+Vector3.UP*.9,r+Vector3.UP*1.15,l+Vector3.UP*1.15,PALE,facing)
		if j in [1,3]:
			for side:float in [-1,1]:
				var ctr:Vector3=c+Vector3.UP*35.3+facing*(1 if side>0 else -.25)
				for i in 15:
					var aa:=TAU*i/15;var bb:=TAU*(i+1)/15
					var n:=u*cos(aa)+Vector3.UP*.95*sin(aa);var m2:=u*cos(bb)+Vector3.UP*.95*sin(bb)
					k.quad(ctr+n*2.72,ctr+m2*2.72,ctr+m2*2.34,ctr+n*2.34,PALE,facing*side)
				for jj in 3:
					var da:Vector3=ctr+u*(jj-1)*.78
					k.rod(da-Vector3.UP*.88-u*.15,da+Vector3.UP*.88+u*.15,.19,PALE,5)
static func bottle(k,p:Vector3,s:float):
	var pr:Array=[]
	for v:Vector2 in [Vector2(0,0),Vector2(2.7,0),Vector2(3,.45),Vector2(3,4.6),Vector2(1.7,6.15),Vector2(1.5,6.70),Vector2(1.9,6.75),Vector2(1.9,7.55),Vector2(.55,7.95),Vector2(0,7.95)]:pr.append(v*s)
	lathe(k,p,pr,Vector2(1,1),[INK,INK,Color("#5b5648"),Color("#5b5648"),BRASS,TUNA,CORAL,CORAL,INK],14)
	lathe(k,p,[Vector2(3.05,1.66)*s,Vector2(3.05,3.64)*s],Vector2(1,1),[PALE],14)
	static_sprig(k,p+Vector3(0,2.71,3.14)*s,s)
static func static_sprig(k,p:Vector3,s:float):
	k.rod(p+Vector3(-.9,-.4,0)*s,p+Vector3(.5,.55,0)*s,.11*s,SPRIG,6)
	k.rod(p+Vector3(-.05,0,0)*s,p+Vector3(-.75,.52,0)*s,.14*s,SPRIG,6)
static func finish_tray(g,p:Vector3):
	var k=Ink.new()
	var at:=p-Vector3.UP*4.8
	plate(k,at,7.55,TEAL)
	var tray:MeshInstance3D=k.flush(g,"BlueBillSaucer")
	var b:StaticBody3D=body_for(tray,"finish_pad",LAYER_SCENERY);b.add_to_group("break_floor")
	var machine=Ink.new()
	lathe(machine,at,[Vector2(3.8,-11),Vector2(3.8,-1.0),Vector2(5.6,-.7)],Vector2(1,.72),[EDGE,TEAL])
	var pr:=p+Vector3(0,-3.4,-16.5)
	# Printer stand meets the counter; the paper is fed through a real slot.
	for x:float in [-3.9,3.9]:
		for z:float in [-2.65,2.65]:
			var foot:=pr+Vector3(x,0,z)
			machine.rod(Vector3(foot.x,-10.5,foot.z),foot-Vector3.UP*2.2,.42,EDGE,8)
	machine.block(pr,Vector3(11,5.4,7.8),INDIGO,Basis(Vector3.RIGHT,-.09))
	machine.block(pr+Vector3(0,2.25,2.7),Vector3(9.1,.65,1.5),INK)
	machine.block(pr+Vector3(0,.85,4.0),Vector3(6.8,.85,.2),TEAL)
	var prev:=pr+Vector3(0,2.6,2.7)
	for i in range(1,9):
		var t:=i/8.0;var at2:=pr+Vector3(0,2.6+sin(t*PI*.95)*4.2,2.7+5.7*t)
		machine.quad(prev+Vector3.LEFT*2,prev+Vector3.RIGHT*2,at2+Vector3.RIGHT*2,at2+Vector3.LEFT*2,RICE,Vector3.UP+Vector3.BACK)
		prev=at2
	body_for(machine.flush(g,"OmakaseReceiptPrinter"),"break_floor",LAYER_SCENERY)
static func decorate(g):
	var k=Ink.new()
	var floor_y:float=-21.98
	var surface_y:float=-10.5
	var path:Array=[Vector3(0,0,30),g.spawn_point]
	for row:Array in g.ENTRY:path.append(row[1])
	path.append(Vector3(118,0,-161));path.append(Vector3(149,0,-167))
	for row:Array in g.HOME:path.append(row[1])
	path.append(g.PAPER);path.append(g.PAPER+Vector3(0,0,-28))
	# The counter is one smooth run of uneven widths. Timber, front lacquer,
	# narrow inlay and an indigo return trough follow the same mitered rim.
	var left:Array[Vector3]=[];var right:Array[Vector3]=[]
	for i in path.size()-1:
		var a:Vector3=path[maxi(0,i-1)];var b:Vector3=path[i];var c:Vector3=path[i+1];var d:Vector3=path[mini(i+2,path.size()-1)]
		for j in range(5 if i==path.size()-2 else 4):
			var t:=j*.25;var p:=b.cubic_interpolate(c,a,d,t);var deriv:Vector3=(-a+c)+2*(2*a-5*b+4*c-d)*t+3*(-a+3*b-3*c+d)*t*t
			var r:=Vector3(-deriv.z,0,deriv.x).normalized()
			p.y=surface_y
			var w:=27.5+2.85*sin(float(i)*.76+t*.76)
			left.append(p-r*(w+2.0));right.append(p+r*w)
	for i in range(1,left.size()):
		var a:=left[i-1];var b:=right[i-1];var c:=right[i];var d:=left[i]
		k.quad(a,b,c,d,TIMBER,Vector3.UP)
		for side in 2:
			var v0:=a if side==0 else b;var v1:=d if side==0 else c;var outward:=b.direction_to(a) if side==0 else a.direction_to(b)
			k.quad(v0,v1,v1-Vector3.UP*2,v0-Vector3.UP*2,CEDAR,outward)
			k.quad(v0-Vector3.UP*2,v1-Vector3.UP*2,v1-Vector3.UP*11.6,v0-Vector3.UP*11.6,EDGE,outward)
		for band:Array in [[.07,.083,PALE],[.105,.119,PALE],[.337,.341,Color("#bc8c69")],[.53,.534,Color("#ba8966")],[.621,.625,Color("#c3936a")],[.78,.81,INDIGO],[.81,.88,Color("#739495")],[.88,.905,INDIGO]]:
			k.quad(a.lerp(b,band[0])+Vector3.UP*.04,a.lerp(b,band[1])+Vector3.UP*.04,d.lerp(c,band[1])+Vector3.UP*.04,d.lerp(c,band[0])+Vector3.UP*.04,band[2],Vector3.UP)
	# Stepped counter ends are real solids as well.
	for j in [0,left.size()-1]:
		k.quad(left[j],right[j],right[j]-Vector3.UP*11.55,left[j]-Vector3.UP*11.55,CEDAR,Vector3.BACK if j==0 else Vector3.FORWARD)
	# A real enclosed dining room and broad shoji panels; the counter's large
	# arc, not the room's rectangle, defines the player's route.
	k.block(Vector3(90,floor_y-.45,-187),Vector3(461,.9,545),Color("#827d71"))
	k.block(Vector3(90,73,-187),Vector3(461,1.5,545),Color("#c3c9bd"))
	for x:float in [-139,319]:
		k.block(Vector3(x,25.4,-187),Vector3(2,95,545),Color("#c9bca8"))
		for z in range(-431,49,32):
			var inside:=1.0 if x<0 else -1.0
			k.block(Vector3(x+inside*1.3,21,z),Vector3(.8,36,28),Color("#c9d4c3"))
			for dz:float in [-14,-7,0,7,14]:k.block(Vector3(x+inside*1.8,21,z+dz),Vector3(.5,36,.46),EDGE)
			for h:float in [3,12,21,30,39]:k.block(Vector3(x+inside*1.8,h,z),Vector3(.55,.5,28),EDGE)
	for entry:Array in [[Vector3(-53,floor_y,-71),1.0,INDIGO],[Vector3(101,floor_y,-89),-.50,TEAL],[Vector3(228,floor_y,-157),-PI*.5,INDIGO],[Vector3(91,floor_y,-217),.0,Color("#a86b59")],[Vector3(110,floor_y,-362),-.80,INDIGO],[Vector3(-2,floor_y,-412),.0,TEAL]]:
		noren(k,entry[0],entry[1],entry[2],int(absf(entry[0].x)))
	for z:float in [84,-456]:
		k.block(Vector3(90,25.4,z),Vector3(461,95,2),Color("#aaa99a"))
		for x in range(-108,319,24):k.block(Vector3(x,18,z+(1.3 if z<0 else -1.3)),Vector3(1.5,81,.9),TIMBER)
	# Salmon, nori and saucers land on the actual rim. They never spawn in
	# midair or in the player's transfer window, and each plate is physically solid.
	for i in range(1,path.size()-1):
		var p:Vector3=path[i];var t:Vector3=path[i+1]-path[i-1];var r:=Vector3(-t.z,0,t.x).normalized()
		var side:=1.0 if i%3==1 else -1.0
		p.y=surface_y+.75
		var at:=p+r*side*(17.5+2.2*sin(i*.8))
		if i in [3,7,10,15,19]:bottle(k,p-r*side*19.3-Vector3.UP*.75,1.14)
		plate(k,at,8.1,PALE if i%2 else TEAL)
		if i%3==0:
			for dz:float in [-2.65,2.65]:maki(k,at+Vector3(0,.14,dz),.9)
		elif i%3==1:salmon(k,at+Vector3.UP*.18,1.17)
		else:
			maki(k,at+Vector3(-2.35,.15,-1.9),.89)
			maki(k,at+Vector3(2.3,.15,1.85),.87)
		var seat:=p-r*side*41.0;seat.y=floor_y
		k.rod(seat+Vector3.UP*.5,seat+Vector3.UP*6.4,.66,EDGE)
		k.disc(seat+Vector3.UP*6.5,4.25,4.25,.92,INDIGO,EDGE,16)
		k.disc(seat+Vector3.UP*.45,2.45,2.45,.43,EDGE,EDGE,12)
	# Every anchor has a real support. Thin staff-side hangers lead upward so
	# they do not mimic the colour or silhouette of the catch below.
	for s:Array in g.ENTRY+g.OUTSIDE+g.CUT+g.HOME:
		var p:Vector3=s[1]
		var hook:Vector3=p+Vector3.UP*float({"lantern":3.72,"whisk":3.45,"bell":2.92,"clip":2.22,"cup":4.8,"paddle":2.00}[s[2]])
		if s[2]=="paddle":hook.x+=5.55
		if s[0]=="LastBell":
			# Hang this one from a side yoke: a late bailout comes back over
			# the bell, through the space a straight central cord used to occupy.
			hook=p+Vector3(7.6,1.1,0)
			k.rod(p+Vector3(3.4,-1.5,0),hook,.22,BRASS,7)
		if s[2]=="cup":
			for hand:float in [-1,1]:k.rod(p+Vector3(hand*3.40,2.10,0),hook,.15,BRASS,6)
		k.rod(hook,Vector3(hook.x,72.25,hook.z),.16,Color("#7b7266"),6)
		k.disc(Vector3(hook.x,72.23,hook.z),1.6,1.6,.42,BRASS,BRASS,12)
	# Protected service route: a real curved set of hanging return-shelf eaves.
	for spot:Array in [[Vector3(112,17,-143),"DISH RETURN",TEAL],[Vector3(116,30,-183),"CHEF'S CUT",CORAL]]:
		var loc:Vector3=spot[0]
		k.block(loc,Vector3(.65,3.3,10.6),spot[2])
		var txt:Label3D=label(g,loc+Vector3.LEFT*.38,spot[1],.024,RICE,-PI*.5)
		txt.outline_size=1
		k.rod(loc+Vector3(0,1.6,-3.85),loc+Vector3(0,72.25-loc.y,-3.85),.11,INK,6)
		k.rod(loc+Vector3(0,1.6,3.85),loc+Vector3(0,72.25-loc.y,3.85),.11,INK,6)
	var blue: Array[Vector3]=[Vector3(99,29,-150),Vector3(111,31,-151),Vector3(137,31,-151),Vector3(155,31,-165)]
	var miters:Array[Vector3]=[]
	var down:=Vector3.DOWN*.80
	for i in blue.size():
		var a:=blue[maxi(0,i-1)];var c:=blue[i];var b:=blue[mini(blue.size()-1,i+1)]
		var u:=a.direction_to(c).cross(Vector3.UP).normalized();var v:=c.direction_to(b).cross(Vector3.UP).normalized()
		if i==0:u=v
		if i==blue.size()-1:v=u
		var m:Vector3=(u+v).normalized()
		miters.append(m*5.0/m.dot(u))
		for sign_:float in [-1,1]:
			var eye:=c+miters[i]*sign_*.91
			k.rod(eye,Vector3(eye.x,72.25,eye.z),.14,INDIGO,7)
	for i in range(1,blue.size()):
		var a:=blue[i-1];var b:=blue[i];var r:=miters[i-1];var s:=miters[i]
		k.quad(a+r,b+s,b-s,a-r,Color("#94ada7"),Vector3.UP)
		k.quad(a+r+down,b+s+down,b-s+down,a-r+down,Color("#9bb4ae"),Vector3.DOWN)
		for sign_:float in [-1,1]:k.quad(a+r*sign_,b+s*sign_,b+s*sign_+down,a+r*sign_+down,INDIGO,s*sign_)
	for i in [0,blue.size()-1]:
		var c:=blue[i];var m:=miters[i]
		k.quad(c+m,c-m,c-m+down,c+m+down,INDIGO,blue[1].direction_to(c) if i==0 else blue[i-1].direction_to(c))
	# Stone serving board at the centre of the lift; low base allows ordinary
	# swing without an invisible boost. Nameboard is flushed to its far side.
	var base:=Vector3(g.STATION.x,surface_y,g.STATION.z)
	k.rod(base,base+Vector3.UP*.53,5.4,INDIGO,16)
	plate(k,base+Vector3.UP*1.26,10.0,CORAL)
	# A flush kitchen pass supports the working sleeve throughout the lift.
	var rail:Vector3=g.SHOULDER
	k.rod(rail-Vector3.UP*1.45,Vector3(rail.x,72.25,rail.z),5.8,PALE,14)
	k.rod(Vector3(rail.x,71.62,rail.z),Vector3(rail.x,72.25,rail.z),7.7,INDIGO,14)
	var scene:MeshInstance3D=k.flush(g,"CurvedOmakaseCounter")
	body_for(scene,"break_floor",LAYER_SCENERY)
