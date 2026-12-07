extends RefCounted
## The slope is one closed, swept excavation with curved benches cut into
## its sandstone strata. Scenery, bones and real tool grips share their mesh
## with their collider. No invisible rectangular substitutes for open holes.
const Ink := preload("res://expansion/PinMuseumScenery.gd")
const STONE:=Color("#b56f54")
const CLAY:=Color("#ce8a69")
const SAND:=Color("#e2af83")
const SHALE:=Color("#985d57")
const WOOD:=Color("#996941")
const STEEL:=Color("#455852")
const JADE:=Color("#78bfac")
const BLUE:=Color("#477f7c")
const CREAM:=Color("#fae7bb")
const IVORY:=Color("#e8cea0")
const BONE:=Color("#ad916d")
const GOLD:=Color("#db9b3f")
const BURNT:=Color("#aa653b")
const INK:=Color("#504a47")
const ROPE:=Color("#9e9071")
const UP:=Vector3.UP
const X:=Vector3.RIGHT
const Z:=Vector3.BACK

static func solid(n:MeshInstance3D,kind:String,body_name:="Surface")->MeshInstance3D:
	var b:=StaticBody3D.new();b.name=body_name;b.add_to_group(kind);n.add_child(b)
	var c:=CollisionShape3D.new()
	var s:=n.mesh.create_trimesh_shape();s.backface_collision=true
	c.shape=s;b.add_child(c);return n

static func ell(k,c:Vector3,rad:Vector3,col:Color,sides:=12,rings:=6):
	for j in rings:
		var a:float=-PI/2.+PI*j/rings;var b:float=-PI/2.+PI*(j+1)/rings
		for i in sides:
			var u:float=TAU*i/sides;var v:float=TAU*(i+1)/sides
			var p:=Vector3(cos(a)*cos(u),sin(a),cos(a)*sin(u))*rad
			var q:=Vector3(cos(a)*cos(v),sin(a),cos(a)*sin(v))*rad
			var r:=Vector3(cos(b)*cos(v),sin(b),cos(b)*sin(v))*rad
			var s:=Vector3(cos(b)*cos(u),sin(b),cos(b)*sin(u))*rad
			k.quad(c+p,c+q,c+r,c+s,col,(p+q+r+s)*.25)

static func bone(k,a:Vector3,b:Vector3,r:float,col:Color):
	var d:=a.direction_to(b)
	k.rod(a+d*.4,b-d*.4,r*.73,col,9,r*.82)
	ell(k,a,Vector3(1.23,1.11,1.1)*r,col,9,5)
	ell(k,b,Vector3(1.33,1.14,1.1)*r,col,9,5)

static func handle(k,c:Vector3,w:float,h:float,col:Color):
	var last:=c+Vector3(w,0,0)
	for j in range(1,17):
		var t:=TAU*j/16.
		var at:=c+Vector3(w*cos(t),h*sin(t),0)
		k.rod(last,at,.65,col,7);last=at

static func tool(k,type:String,alt:bool):
	var enamel:=GOLD if alt else JADE
	match type:
		"brush":
			k.rod(Vector3(-5.2,1.4,0),Vector3(-2.4,1.05,0),.65,WOOD,10,.86)
			k.rod(Vector3(-2.4,1.05,0),Vector3(2.8,-.65,0),.86,enamel,10,1.46)
			k.rod(Vector3(.4,.14,0),Vector3(2.8,-.65,0),1.29,STEEL,10,1.46)
			for i in 5:
				for j in 3:
					var p:=Vector3(2.5+(i-2)*.19,-.54+(i-2)*.4,(j-1)*.65)
					k.rod(p,p+Vector3(2.15,-.82-(i%2)*.14,0),.49,CREAM if i%2==0 else IVORY,7,.37)
		"trowel":
			handle(k,Vector3(-3.65,1.2,0),1.21,.92,enamel)
			k.rod(Vector3(-2.62,1.0,0),Vector3(.1,.1,0),.64,WOOD,9)
			var e:=Vector3(4.95,-1.5,.2)
			for z:float in [-1.,1.]:
				var a:=Vector3(.08,-.15,z*.64);var b:=Vector3(1.1,1.11,z*1.18);var c:=Vector3(2.8,.85,z*.92);var d:=Vector3(1.4,-1.57,z*.94)
				k.tri(a,b,d,STEEL,Z*z);k.tri(b,c,d,enamel,Z*z);k.tri(c,e,d,CREAM,Z*z)
			k.rod(Vector3(.2,0,0),e,.48,STEEL,8,.19)
		"level":
			k.rod(Vector3(-4.4,.8,.15),Vector3(3.2,.8,.15),1.,enamel,12,1.36)
			k.rod(Vector3(3.2,.8,.15),Vector3(4.45,.8,.15),1.36,STEEL,12,1.5)
			k.rod(Vector3(4.44,.8,.15),Vector3(4.62,.8,.15),1.1,CREAM,12)
			k.rod(Vector3(0,-1.8,0),Vector3(0,.65,0),.82,WOOD,8)
			k.rod(Vector3(0,-1.6,-1.4),Vector3(0,-1.6,1.48),.64,STEEL,10)
		"caliper":
			k.rod(Vector3(-5.1,.75,0),Vector3(4.7,.75,0),.59,enamel,9)
			for x:float in [-3.5,2.3]:
				k.rod(Vector3(x,1.25,0),Vector3(x,-1.5,0),.60,STEEL,8)
				k.rod(Vector3(x,-1.5,0),Vector3(x*.72,-2.12,0),.60,IVORY,8,.27)
				k.block(Vector3(x,1.0,0),Vector3(1.65,1.4,1.58),enamel)
			for i in 6:k.rod(Vector3(-2.4+.84*i,1.18,.16),Vector3(-2.4+.84*i,1.42,.16),.13,CREAM,6)
		"bone":
			# Lobed vertebral body, two transverse processes and an open canal.
			ell(k,Vector3(0,-.25,0),Vector3(1.88,1.10,1.62),CREAM,12,6)
			for s:float in [-1,1]:
				bone(k,Vector3(s*1.,-.14,0),Vector3(s*4.80,.75,.12),.88,IVORY)
				k.rod(Vector3(s*1.14,.05,0),Vector3(s*.94,1.65,0),.45,IVORY,8)
				k.rod(Vector3(s*.94,1.65,0),Vector3(0,2.40,0),.46,CREAM,8)
			k.rod(Vector3(0,2.2,0),Vector3(0,3.7,-.32),.56,IVORY,8,.28)
		"jaw":
			for s:float in [-1,1]:
				var a:=Vector3(s*4.6,1.14,-.35);var b:=Vector3(s*2.,-.62,.6)
				bone(k,a,b,.85,IVORY);bone(k,b,Vector3(0,-1.26,1.25),.85,CREAM)
				for j in 3:
					var p:=b.lerp(a,j*.29)
					k.rod(p,p+Vector3(.1,-1.52+j*.10,.25),.41,CREAM,7,.07)
		"spiral":
			var last:=Vector3(4.3,-1.3,0)
			for i in range(1,31):
				var t:=i/30.;var ph:float=-.31-t*TAU*1.32;var at:=Vector3(cos(ph)*(4.5-3.81*t),sin(ph)*(3.64-3.02*t),t*.43)
				k.rod(last,at,1.12-.61*t,IVORY if i%3!=0 else BONE,9);last=at
			k.rod(Vector3(4.1,-1.31,0),Vector3(4.96,-.89,-.1),1.09,CREAM,9,1.20)
		"sieve":
			for z:float in [-1.1,1.1]:
				k.rod(Vector3(-4.8,-.90,z),Vector3(4.8,-.90,z),.50,WOOD,9)
				k.rod(Vector3(-5.1,1.12,z),Vector3(5.1,1.12,z),.51,enamel,9)
				for x:float in [-4.7,0.,4.7]:k.rod(Vector3(x,-.90,z),Vector3(x,1.12,z),.44,WOOD,8)
			for i in 7:k.rod(Vector3(-4.5+i*1.42,-.78,-1.05),Vector3(-3.45+i*1.35,-.78,1.05),.19,STEEL,7)

static func stripe(k,c:Vector3,tan_:Vector3,right:Vector3,width:float,h:float,index:int):
	# Five-sided, rounded excavation pennant; survey stakes touch the ground.
	k.rod(c,c+UP*h,.24,WOOD,7,.19)
	var top:=c+UP*(h-.25)
	var d:=tan_*.9+right*.18
	k.quad(top,top+d*width-UP*.32,top+d*width-UP*2.02,top-UP*2.40,JADE if index%2==0 else GOLD,right)

static func solid_wire(k,from:Vector3,to:Vector3,r:float):
	var mid:=from.lerp(to,.5)-UP*.92
	k.rod(from,mid,r,ROPE,6);k.rod(mid,to,r,ROPE,6)

static func fit_grips(g,works):
	for lane in [g.ENTRY,g.RIM,g.RIBS,g.HOME]:
		for i:int in lane.size():
			var row:Array=lane[i];var c:Vector3=row[1]
			var before:Vector3=lane[maxi(0,i-1)][1];var after:Vector3=lane[mini(lane.size()-1,i+1)][1]
			var tangent:Vector3=((after-before)*Vector3(1,0,1)).normalized()
			var right:=tangent.cross(UP)
			var k:=Ink.new();tool(k,row[3],lane==g.RIBS)
			var grip:=solid(k.flush(g,row[0]),"fixture");grip.position=c
			if lane==g.ENTRY and i==0:
				g.mark_first_beam(grip)
				for child in grip.get_children():
					if child is Label3D:child.position=Vector3(-1.,-1.2,1.9)
			if lane==g.RIBS and i>0:continue # The Cretaceous bones sit on the spine, not survey hoists.
			var side:=(-1. if i%3!=0 else 1.)
			if lane==g.RIM:side=-1. # North rim has its own open-sided gantries.
			if lane==g.RIBS:side=1.
			var pole:Vector3=c+right*side*(25.+(i%3)*2)
			var top:Vector3=pole+UP*(13.5+(i%2)*3.6)
			works.rod(Vector3(pole.x,-32,pole.z),top,.74,WOOD,9,.55)
			var foot:=pole+tangent*3.+right*side*1.
			works.rod(Vector3(foot.x,-32,foot.z),top-UP*2.,.43,WOOD,8)
			var boom:=Vector3(c.x,top.y+.4,c.z)
			works.rod(top,boom,.33,STEEL,8)
			works.rod(top-UP*5.,top.lerp(boom,.36),.35,WOOD,7)
			# A jaw's centre is negative space and a sieve is open-topped.
			# Sling the physical bone/frame at its sides rather than tie
			# to an invisible centre point.
			if row[3]=="jaw":
				var knot:=c+UP*5.4
				solid_wire(works,boom,knot,.12)
				for sx:float in [-1,1]: works.rod(knot,c+Vector3(sx*4.5,1.65,-.29),.13,ROPE,7)
			elif row[3]=="sieve":
				var knot:=c+UP*4.0
				solid_wire(works,boom,knot,.12)
				for sz:float in [-1,1]: works.rod(knot,c+Vector3(0,1.42,sz*1.1),.13,ROPE,7)
			else:solid_wire(works,boom,c+UP*.86,.12)
			var flag:=top+UP*.22
			works.tri(flag,flag+right*side*2.15-UP*.18,flag-UP*1.42,GOLD if lane==g.RIBS else JADE,tangent)

# The second coordinate carries the valley-floor elevation. Half-width is
# expanded around the fork; a sweeping inside knuckle divides the two lines.
static func terrain(g):
	var knots:=PackedVector3Array([Vector3(0,-4,58),Vector3(0,-5,9),Vector3(3,-8,-45),Vector3(14,-13,-88),Vector3(44,-18,-126),Vector3(87,-23,-145),Vector3(121,-25,-153),Vector3(159,-27,-157),Vector3(197,-28,-151),Vector3(225,-29,-124),Vector3(241,-29,-88),Vector3(240,-29,-58),Vector3(222,-29,-19),Vector3(185,-29,9),Vector3(151,-28,38),Vector3(136,-24,77),Vector3(132,-23,122),Vector3(130,-22,161)])
	var path:=preload("res://RoundedCourseMesh.gd").sample_line(knots,5)
	var k:=Ink.new()
	var old:Array=[];var cross:Array=[];var last_t:=Vector3.FORWARD
	var tags:=Ink.new()
	for i in path.size():
		var c:Vector3=path[i]
		var tan_:Vector3=((path[mini(i+1,path.size()-1)]-path[maxi(i-1,0)])*Vector3(1,0,1)).normalized()
		var r:=tan_.cross(UP)
		var width:float=(31.+3.6*sin(i*.17)+15.*smoothstep(72.,115.,c.x)*(1.-smoothstep(-131.,-110.,c.z)))
		cross=[]
		for side:float in [-1,1]:
			var sx:=r*side
			var w:=width*(1.+side*.072*cos(i*.31))
			var top:=c.y+52.+8.*sin(i*.21+side*.77)
			var edge: Array = [
				c+sx*(w*.58)+UP*(.95+.5*sin(i*.18)),
				c+sx*w+UP*(3.5+1.45*cos(i*.29+side)),
				c+sx*(w+4.)+UP*(10.+2.4*sin(i*.19)),
				c+sx*(w+8.1)+UP*(10.6+2.4*sin(i*.19)),
				c+sx*(w+11.)+UP*(21.+2.7*sin(i*.21+.3)),
				c+sx*(w+13.4)+UP*(22.0+2.7*sin(i*.21+.3)),
				c+sx*(w+18.4)+UP*(31.3+3.7*cos(i*.24+side)),
				c+sx*(w+22.1)+UP*(32.3+3.7*cos(i*.24+side)),
				Vector3(c.x,top,c.z)+sx*(w+30.+3.*sin(i*.29)),
				Vector3(c.x,top-1.2,c.z)+sx*(w+65.),
				Vector3(c.x,top+24.+8.*sin(i*.37),c.z)+sx*(w+100.)]
			cross.append(edge)
		if i>0:
			var lo:Vector3=cross[0][0];var ro:Vector3=cross[1][0]
			k.quad(old[0][0],old[1][0],ro,lo,SAND,UP)
			for j in 2:
				var inn:Vector3=r*(1 if j==0 else -1)
				var shades:=[CLAY,STONE,SAND,SHALE,IVORY,CLAY,SAND,STONE,SAND,CLAY]
				for h in shades.size():
					var shade:Color=shades[h]
					shade=shade.darkened(.027*(1.+sin(i*.28+h*.71)))
					k.quad(old[j][h],cross[j][h],cross[j][h+1],old[j][h+1],shade,inn+UP*.40)
				if i%3==1:
					var a:Vector3=(old[j][3] as Vector3).lerp(cross[j][3],.29)
					var b:Vector3=(old[j][3] as Vector3).lerp(cross[j][3],.82)
					k.rod(a+UP*.26,b+UP*.40,.17,IVORY,6)
				if i%9==3:
					var p:Vector3=old[j][8];ell(k,p+UP*1.7,Vector3(4.4,2.95,3.5),CLAY,8,4)
					ell(k,p+tangent_spread(tan_,i)+UP*.85,Vector3(2.70,1.43,2.4),STONE,8,4)
				if i%10==3:
					var p:Vector3=cross[j][1]
					stripe(tags,p,tan_,inn,3.5,8.,i+j)
		if i==0 or i==path.size()-1:
			# Sheer exterior end faces lie well past the spawn/roll. The
			# sawtooth of distant rock still reads as an outdoor skyline.
			var dir:Vector3=tan_ if i==0 else -tan_
			k.quad(c-r*(width+110.)-UP*2.,c+r*(width+110.)-UP*2.,c+r*(width+110.)+UP*70.,c-r*(width+110.)+UP*70.,STONE,dir)
		old=cross.duplicate(true);last_t=tan_
	solid(k.flush(g,"FoldedSandstoneCut"),"break_floor")
	solid(tags.flush(g,"SurveyMarkers"),"fixture")

static func tangent_spread(t:Vector3,i:int)->Vector3:
	return t*(3.+(i%4))

static func skeleton(g):
	var k:=Ink.new()
	# Broad fossil ribs across the central cut. Their real negative space
	# contracts with height; each grows from a splayed foot on the dig floor.
	for i in g.GATES.size():
		var c:Vector3=g.GATES[i]
		var last:=Vector3.ZERO
		for j in 19:
			var t:=PI*j/18.
			var p:=c+Vector3(.75*sin(2.*t),g.RADIUS.y*sin(t),g.RADIUS.x*cos(t))
			var wide:float=.94+.65*sin(t)
			if j>0:k.rod(last,p,wide,IVORY if j%5!=0 else CREAM,10,wide+.06)
			last=p
		for side:float in [-1,1]:
			var foot:Vector3=c+Z*(side*g.RADIUS.x)
			k.rod(foot,foot+Vector3(-1.2,-16,side*2.9),1.05,BONE,9,1.51)
			ell(k,foot+Vector3(-.8,-6.2,side*1.15),Vector3(1.44,2.,1.52),IVORY,10,5)
	# A run of overlapping ivory vertebrae and dorsal spines clearly
	# connects each rib into a single fossil, rather than three hoops.
	for i in 16:
		var f:=i/15.;var p:=Vector3(114.+73.*f,21.-6.7*f,-137.7-4.8*f)
		k.rod(p-X*2.35,p+X*2.35,1.34+.29*sin(i*.94),BONE,9)
		ell(k,p,Vector3(2.15,1.71,1.67),IVORY if i%3!=0 else CREAM,10,5)
		k.rod(p+UP*1.08,p+Vector3(-1.54,3.5+(1.-f)*1.9,.15),.72,IVORY,8,.23)
	# Tail sweeps off to the side. The big skull profiles around REAL eye
	# and nasal sockets. It sits on the bench, never across the inner catch.
	var last:=Vector3(114,21,-137.7)
	for i in range(1,12):
		var f:=i/11.;var p:=Vector3(114.-29.*f,21.-22.*f,-137.7+22.*f*f)
		k.rod(last,p,1.26-.94*f,IVORY,8,1.21-.94*f);last=p
	var head:=Vector3(191,11.6,-139.8)
	for side:float in [-1,1]:
		var z:=side*3.55
		var jaw_pts:Array=[Vector3(-4.3,3.0,z*.82),Vector3(-1.6,5.7,z*.95),Vector3(2.7,5.05,z*1.13),Vector3(6.15,3.65,z),Vector3(11.7,2.25,z*.74),Vector3(14.2,.85,z*.53),Vector3(13.7,-.42,z*.45)]
		var cheek:=Vector3(1.5,.05,z)
		for i in range(1,jaw_pts.size()):bone(k,head+jaw_pts[i-1],head+jaw_pts[i],.87,IVORY)
		bone(k,head+jaw_pts[0],head+cheek,1.02,CREAM);bone(k,head+cheek,head+jaw_pts[3],1.0,IVORY)
		bone(k,head+cheek,head+Vector3(9.7,1.2,z*.77),.80,CREAM)
		bone(k,head+Vector3(9.7,1.2,z*.77),head+jaw_pts[4],.77,BONE)
		bone(k,head+cheek,head+Vector3(11.4,-2.38,z*.73),.79,IVORY);bone(k,head+Vector3(11.4,-2.38,z*.73),head+Vector3(14.0,-1.6,z*.44),.69,IVORY)
		for n in 6:
			var p:=head+cheek.lerp(Vector3(12.3,-.04,z*.58),(n+1)/7.)
			k.rod(p,p+Vector3(.12,-1.39,0),.33,CREAM,7,.05)
	# Plaster support foot to the excavated bed. No floating specimen.
	for x:float in [129.,150.,174.,190.]:
		var p:=Vector3(x,0,-159.6)
		k.rod(p-UP*27,p+UP*1.,.73,WOOD,8)
		k.rod(p,p+Vector3(0,6.5,4.8),.47,WOOD,7)
	solid(k.flush(g,"ThreeRibFossil"),"fixture")
	build_display(g)

static func build_display(g):
	# Museum-style field board in the forward cone of the last rib. The
	# paper is blank before the transfer; sections ink in as actual ribs
	# are passed, becoming an unbroken fossil tracing on completion.
	var holder:=Node3D.new();holder.name="FieldNotebook";g.add_child(holder)
	holder.position=Vector3(207,-6.6,-137)
	holder.rotation.y=-1.18
	g.display=holder
	var k:=Ink.new()
	for s:float in [-1,1]:
		k.rod(Vector3(s*5.2,-22,0),Vector3(s*5.2,15,0),.54,WOOD,8)
	k.block(UP*10.9,Vector3(13.8,8.2,1.03),STEEL)
	k.block(Vector3(0,10.9,.56),Vector3(12.8,7.28,.13),CREAM)
	k.rod(Vector3(-5.6,13.8,.70),Vector3(5.6,13.8,.70),.14,GOLD,7)
	# The pennant raises from 8 to 17: keep it on one actual sliding mast
	# in both positions; the former short easel post ended below the flag.
	k.rod(Vector3(-6,7.,0),Vector3(-6,17.3,0),.19,WOOD,7)
	k.rod(Vector3(-5.2,7.2,0),Vector3(-6,7.2,0),.21,STEEL,7)
	k.rod(Vector3(-5.2,14.3,0),Vector3(-6,14.3,0),.21,STEEL,7)
	solid(k.flush(holder,"FieldBookEasel"),"fixture")
	for i in 3:
		var ink:=Ink.new();var cx:float=-3.8+i*3.24
		ink.rod(Vector3(cx-1.8,11.1,.68),Vector3(cx+1.78,11.05,.68),.16,INK,8)
		for j in 3:
			var v:=Vector3(cx-1.15+j*1.03,11.05,.68)
			ink.rod(v,v+Vector3(.21,-.95,.01),.12,INK,7);ink.rod(v+Vector3(.21,-.95,.01),v+Vector3(.64,-1.33,.01),.12,INK,7)
			ink.rod(v,v+Vector3(.54,.55,.0),.15,INK,7)
		var panel:=ink.flush(holder,"Trace%d"%i);g.plates.append(panel)
	var reveal:=Ink.new()
	ell(reveal,Vector3(4.60,11.28,.72),Vector3(1.08,.66,.13),INK,12,5)
	reveal.rod(Vector3(5.0,11.17,.73),Vector3(6.19,10.98,.73),.28,INK,7)
	var stamp:=Vector3(3.68,9.22,.74)
	for j in 16:
		var a:=TAU*j/16.;var b:=TAU*(j+1)/16.
		reveal.rod(stamp+Vector3(cos(a),sin(a),0)*.68,stamp+Vector3(cos(b),sin(b),0)*.68,.10,GOLD,6)
	g.ink_reveal=reveal.flush(holder,"CataloguedFossilInk")
	var fk:=Ink.new()
	fk.tri(Vector3(-6,0,0),Vector3(-8.75,-.44,0),Vector3(-6,-1.68,0),GOLD,Z)
	g.flag=fk.flush(holder,"SpecimenPennant");g.flag.position.y=8.

static func camp(k,c:Vector3,yaw:float,s:float):
	var basis:=Basis(UP,yaw)
	# Pitched, open-front canvas shelters at four field stations.
	var p:Array=[]
	for v:Vector3 in [Vector3(-6,0,-4),Vector3(6,0,-4),Vector3(-6,0,4),Vector3(6,0,4),Vector3(0,6.8,-4),Vector3(0,6.8,4)]:
		p.append(c+basis*v*s)
	k.quad(p[0],p[2],p[5],p[4],JADE,UP);k.quad(p[1],p[3],p[5],p[4],BLUE,UP)
	k.tri(p[0],p[1],p[4],STEEL,basis*Vector3.FORWARD)
	for j in [[0,4],[4,1],[2,5],[5,3],[4,5]]:k.rod(p[j[0]],p[j[1]],s*.21,WOOD,7)
	for sign_:float in [-1,1]:
		k.rod(c+basis*Vector3(sign_*7.5,0,6)*s,p[5],s*.10,ROPE,6)
	var tab:=c+basis*Vector3(1,1.5,.0)*s
	k.block(tab,Vector3(6,.39,2.7)*s,WOOD,basis)
	for xx:float in [-2.2,2.2]:
		for zz:float in [-.87,.87]:
			var foot:=tab+basis*Vector3(xx,-1.50,zz)*s;k.rod(foot,foot+UP*s*1.44,.20*s,WOOD,7)

static func dressing(g):
	var k:=Ink.new()
	var poses:= [[Vector3(-19,-5,-10),.28,1.25],[Vector3(49,-13,-85),-.71,1.],[Vector3(95,-19,-179),.71,1.22],[Vector3(227,-28,-144),.32,1.4],[Vector3(196,-25,-18),-.92,1.1],[Vector3(153,-23,85),-1.1,1.35]]
	for p in poses:camp(k,p[0],p[1],p[2])
	# Labelled find beds: shallow ellipses and a life-sized partial cast,
	# with a brush on the plank and folding stands, not repeated square props.
	var beds:=[[Vector3(14,-8.2,-55),.44],[Vector3(85,-20.,-114),-.71],[Vector3(168,-26.2,-158),.17],[Vector3(222,-26.2,-67),.90],[Vector3(171,-26.1,35),-.3]]
	for b in beds:
		var at:Vector3=b[0]
		k.disc(at,9.5,5.3,1.25,CLAY,SHALE,20)
		for i in 9:
			var t:=i/8.;var a:=at+Vector3((t-.5)*13,.62+sin(t*PI)*.36,cos(t*PI)*1.08)
			ell(k,a,Vector3(.88,.46,.58),IVORY,8,4)
			k.rod(a,a+Vector3(-.30,0,1.75*sin(PI*t)),.25,CREAM,7)
			k.rod(a,a+Vector3(-.16,.05,-2.12*sin(PI*t)),.25,CREAM,7)
		for j in 4:
			var v:float=b[1]+TAU*j/4.
			var base:=at+Vector3(cos(v)*10.7,0,sin(v)*6.6)
			k.rod(base-UP*.9,base+UP*2.8,.20,WOOD,7)
			k.tri(base+UP*2.76,base+UP*2.60+X*1.1,base+UP*1.75,GOLD,Z)
	# The outer curve exposes an ammonite seam in the rock, rather than
	# presenting a second empty sand arena after the central specimen.
	for i in 8:
		var t:=i/7.
		var c:=Vector3(209.+cos(t*PI)*13.,-24.8,-104.+124.*t)
		var last:=c+X*3.7
		for j in range(1,22):
			var f:=j/21.;var u:float=TAU*f*1.35
			var next:=c+Vector3(cos(u)*3.7*(1.-f*.86),.2,sin(u)*2.7*(1.-f*.86))
			k.rod(last,next,.55-f*.30,IVORY if j%3 else BONE,7);last=next
	# Different after the fork: survey lines and nested grading screens mark camp.
	for row in [[172.,-24.,37.],[149.,-19.,98.],[111.,-18.,118.]]:
		var c:=Vector3(row[0],row[1],row[2])
		for i in 3:
			var p:=c+X*(i-1.)*3.8
			for s:float in [-1,1]:k.rod(p+X*s*1.35-UP*1.1,p+X*s*1.4+UP*2.6,.24,WOOD,7)
			k.block(p+UP*2.35,Vector3(3.3,.49,2.75),JADE)
	solid(k.flush(g,"FieldCampsAndFindBeds"),"fixture")

static func finish_case(g,goal:Vector3):
	var k:=Ink.new();var base:=Vector3(goal.x,-23.1,goal.z);var p:=goal-UP*4.25
	k.rod(base,p-UP*2.8,2.6,WOOD,12,2.)
	k.rod(p-UP*2.8,p-UP*.53,2.0,BLUE,12,3.55)
	k.rod(p-UP*.53,p,3.55,CREAM,12,3.65)
	var n:=solid(k.flush(g,"SpecimenCase"),"finish_pad")
	n.get_node("Surface").add_to_group("break_floor")

static func build(g):
	terrain(g)
	var k:=Ink.new()
	fit_grips(g,k)
	solid(k.flush(g,"SurveyGantryTethers"),"fixture")
	skeleton(g)
	dressing(g)
