extends RefCounted
## The old flour mill has become a bakery. Warm cut timber, petrol-green
## enamel ironwork and terracotta floor tile; copper means moving equipment.
## All visible equipment, counters and walls have their actual mesh as collision.
const Ink:=preload("res://expansion/PinMuseumScenery.gd")
const DARK:=Color("#403c38")
const WALNUT:=Color("#865c46")
const CRUMB:=Color("#f0ce96")
const FLOUR:=Color("#f5e6c8")
const HONEY:=Color("#d89253")
const TOAST:=Color("#a86b46")
const JADE:=Color("#458e82")
const GREEN:=Color("#35726e")
const PALE:=Color("#a8c9af")
const COPPER:=Color("#c76a46")
const BRASS:=Color("#e3aa5a")
const SILVER:=Color("#c6cdc2")
const METAL:=Color("#85979a")
const SWEEP:=Color("#355f62")
const TAUL:=Color("#c9957f")

static func solid(parent:Node3D,k,title:String,group:String,position:Vector3=Vector3.ZERO)->MeshInstance3D:
	var m:MeshInstance3D=k.flush(parent,title)
	m.position=position
	var b:=StaticBody3D.new();b.name="Surface";b.collision_layer=1;b.collision_mask=0;b.add_to_group(group);m.add_child(b)
	var shape:=CollisionShape3D.new()
	var tri:=m.mesh.create_trimesh_shape()
	tri.backface_collision=true;shape.shape=tri;b.add_child(shape)
	return m

static func profile(k,p:Vector3,rings:Array,aspect:Vector2,colors:Array,n:=20):
	# profile is (radius, height), ordered along the cross-section. Same
	# vertices make inside, outside and lip: missing the rim misses the hook.
	for j in range(1,rings.size()):
		var a:Vector2=rings[j-1];var b:Vector2=rings[j]
		for i in n:
			var u:=Vector3(aspect.x*cos(TAU*i/n),0,aspect.y*sin(TAU*i/n))
			var v:=Vector3(aspect.x*cos(TAU*(i+1)/n),0,aspect.y*sin(TAU*(i+1)/n))
			var normal:=(u+v)*(b.y-a.y)+Vector3.UP*(a.x-b.x)*2.
			k.quad(p+u*a.x+Vector3.UP*a.y,p+v*a.x+Vector3.UP*a.y,p+v*b.x+Vector3.UP*b.y,p+u*b.x+Vector3.UP*b.y,colors[(j-1)%colors.size()],normal)

static func line(k,p:Array,r:float,c:Color,sides:=8):
	for i in range(1,p.size()):k.rod(p[i-1],p[i],r,c,sides)

static func oval_ring(k,center:Vector3,rx:float,rz:float,rad:float,col:Color,pieces:=18):
	for i in pieces:
		var a:=TAU*i/pieces;var b:=TAU*(i+1)/pieces
		k.rod(center+Vector3(rx*cos(a),0,rz*sin(a)),center+Vector3(rx*cos(b),0,rz*sin(b)),rad,col,6)

static func utensil(g,row:Array,inner:bool)->MeshInstance3D:
	var k=Ink.new()
	var accent:=COPPER if inner else JADE
	match row[2]:
		"pin":
			k.rod(Vector3(-4,0,0),Vector3(4,0,0),1.65,CRUMB,12)
			for side:float in [-1,1]:
				k.rod(Vector3(side*3.75,0,0),Vector3(side*4.20,0,0),1.67,TOAST,12,1.35)
				k.rod(Vector3(side*4.2,0,0),Vector3(side*5.96,0,0),.53,accent,10,.70)
		"handle":
			line(k,[Vector3(-4.4,2.4,0),Vector3(-4.4,.40,.3),Vector3(-3.75,-.58,.56),Vector3(3.75,-.58,.56),Vector3(4.4,.40,.3),Vector3(4.4,2.4,0)],.58,accent)
			for x:float in [-4.4,4.4]:k.rod(Vector3(x,2.28,0),Vector3(x,2.62,0),1.08,FLOUR,10)
		"scoop","peel","scraper":
			var peel:bool=row[2]=="peel";var scoop:bool=row[2]=="scoop"
			var w:=3.95 if peel else 3.05
			var length:=3.65 if peel else 2.72
			var h:=1.2 if scoop else .24
			var face:Array[Vector3]=[Vector3(-w,.15,length*.48),Vector3(-w*.87,.1,length*.93),Vector3(-w*.48,.08,length*1.10),Vector3(w*.48,.08,length*1.10),Vector3(w*.88,.1,length*.93),Vector3(w,.15,length*.48),Vector3(w,h,-length*.90),Vector3(w*.56,h,-length*1.1),Vector3(-w*.56,h,-length*1.1),Vector3(-w,h,-length*.90)]
			var m:Color=HONEY if peel else (SILVER if scoop else accent)
			var mid:=Vector3(0,-.5 if scoop else .07,0)
			for i in face.size():
				var a:Vector3=face[i];var b:Vector3=face[(i+1)%face.size()]
				k.tri(a,b,mid,m,Vector3.UP)
				k.quad(a,b,b-Vector3.UP*.55,a-Vector3.UP*.55,TOAST if peel else METAL,a+b)
				k.tri(b-Vector3.UP*.55,a-Vector3.UP*.55,mid-Vector3.UP*.55,m,Vector3.DOWN)
			k.rod(Vector3(0,h,-length*.87),Vector3(0,h+.6,-length-3.1),.64,accent,10,.85)
		"whisk":
			k.rod(Vector3(0,4.65,0),Vector3(0,2.05,0),1.0,accent,12,.72)
			k.rod(Vector3(0,2.28,0),Vector3(0,1.65,0),.86,SILVER,12)
			for i in 7:
				var a:=TAU*i/7;var u:=Vector3(cos(a),0,sin(a))
				line(k,[Vector3.UP*1.75+u*.48,u*2.4+Vector3.UP*.5,u*3.52-Vector3.UP*1.15,u*2.60-Vector3.UP*2.05,Vector3.DOWN*2.64],.27,SILVER,6)
		"sieve":
			profile(k,Vector3.ZERO,[Vector2(2.35,-.9),Vector2(3.75,.7),Vector2(3.75,1.22),Vector2(3.41,1.22),Vector2(3.38,.77),Vector2(2.20,-.72)],Vector2(1,.86),[METAL,accent,FLOUR,accent,SILVER])
			for f:float in [-1.5,-.75,0,.75,1.5]:
				var z:=sqrt(4.75-f*f)*.86
				k.rod(Vector3(f,-.77,-z),Vector3(f,-.77,z),.15,METAL,6)
				k.rod(Vector3(-z,-.78,f),Vector3(z,-.78,f),.15,METAL,6)
			k.rod(Vector3(-3.3,.65,0),Vector3(-6.7,.65,0),.52,accent,8)
		"basket":
			profile(k,Vector3.ZERO,[Vector2(0,-1.48),Vector2(2.5,-1.48),Vector2(3.,-.72),Vector2(3.9,1.30),Vector2(3.93,1.65),Vector2(3.52,1.65),Vector2(2.1,-.86),Vector2(0,-.86)],Vector2(1.29,.79),[WALNUT,TOAST,HONEY,JADE,FLOUR,CRUMB,CRUMB])
			for i in 3:oval_ring(k,Vector3.UP*(-.57+i*.74),(3.08+i*.32)*1.29,(3.08+i*.32)*.79,.19,CRUMB)
		"brush":
			k.rod(Vector3(0,.7,0),Vector3(0,4.6,0),.67,accent,9,1.05)
			k.block(Vector3(0,.60,0),Vector3(5.6,1.54,1.65),METAL)
			for i in 9:
				var p:=Vector3((i-4)*.56,0,0)
				k.rod(p,p+Vector3((i-4)*.17,-2.65,.34),.38,HONEY if i%2 else CRUMB,6,.27)
		"dial","bell":
			if row[2]=="dial":
				k.rod(Vector3(0,0,-.85),Vector3(0,0,.60),3.6,GREEN,20)
				k.rod(Vector3(0,0,.61),Vector3(0,0,.91),3.11,FLOUR,20)
				for i in 9:
					var a:=PI*i/8.
					var t:=Vector3(cos(a),sin(a),0)
					k.rod(t*2.40+Vector3.BACK,t*2.81+Vector3.BACK,.12,WALNUT)
				k.rod(Vector3.BACK,Vector3(1.6,1.73,1),.27,COPPER)
			else:
				profile(k,Vector3.ZERO,[Vector2(0,-1.34),Vector2(3.8,-1.34),Vector2(3.82,-.85),Vector2(3.26,-.52),Vector2(2.55,.36),Vector2(1.9,1.74),Vector2(.74,2.4),Vector2(.55,3.2),Vector2(0,3.28)],Vector2(1,.88),[GREEN,DARK,GREEN,BRASS,HONEY,BRASS,BRASS,CRUMB])
	var n:=solid(g,k,row[0],"fixture",row[1])
	if row[2]=="peel":n.rotation.z=-.24
	return n

static func loaf(k,p:Vector3,s:float,yaw:float,baguette:=false):
	# A scored sourdough cross-section, not a coloured shoebox. Pointed
	# ends and asymmetric ears make the crust read at chase-camera distance.
	var r:=3.2*s;var len:float=(7.4 if baguette else 4.8)*s
	var side:=Vector3.RIGHT.rotated(Vector3.UP,yaw)
	var longitudinal:=side.cross(Vector3.UP)
	var layers:Array[Vector3]=[];var prev:Array[Vector3]=[]
	for j in 11:
		var f:=j/10.;var t:float=sin(PI*(f*.94+.03));var center:=p+longitudinal*lerpf(-len,len,f)
		layers=[]
		for i in 9:
			var a:=PI*i/8.
			layers.append(center+side*cos(a)*r*sqrt(t)+Vector3.UP*(.18+s*2.8*sqrt(t)*sin(a)))
		if j>0:
			for i in 8:k.quad(prev[i],prev[i+1],layers[i+1],layers[i],HONEY.lightened(.03*(i%3)),layers[i]-center+Vector3.UP)
		else:
			for i in 8:k.tri(center, layers[i+1],layers[i],TOAST,-longitudinal)
		if j==10:
			for i in 8:k.tri(center,layers[i],layers[i+1],TOAST,longitudinal)
		prev=layers.duplicate()
	for d:float in [-.54,0,.54]:
		var center:=p+longitudinal*len*d
		var rise:=2.8*s*sqrt(cos(d*PI*.48))
		k.rod(center-side*r*.50-longitudinal*r*.20+Vector3.UP*rise*.89,center+Vector3.UP*(rise+.22*s),.24*s,FLOUR,6)
		k.rod(center+Vector3.UP*(rise+.22*s),center+side*r*.48+longitudinal*r*.22+Vector3.UP*rise*.89,.24*s,FLOUR,6)

static func piece_floor(k,chain:Array):
	var last_l:=Vector3.INF;var last_r:=Vector3.INF
	for i in chain.size()-1:
		var a:Vector3=chain[maxi(0,i-1)];var b:Vector3=chain[i];var c:Vector3=chain[i+1];var d:Vector3=chain[mini(chain.size()-1,i+2)]
		for j in (5 if i==chain.size()-2 else 4):
			var f:=j*.25;var p:=b.cubic_interpolate(c,a,d,f);var q:=b.cubic_interpolate(c,a,d,f+.013)
			var side:=Vector3(-(q-p).z,0,(q-p).x).normalized()
			var girth:=13.+2.8*sin((i+f)*.78)
			p.y=-8.3+(i+f)*.09
			var l:=p-side*girth;var r:=p+side*girth
			if last_l.is_finite():
				k.quad(last_l,last_r,r,l,Color("#d9bd9c"),Vector3.UP)
				k.quad(last_l-Vector3.UP*2.4,last_r-Vector3.UP*2.4,r-Vector3.UP*2.4,l-Vector3.UP*2.4,WALNUT,Vector3.DOWN)
				k.quad(last_l,l,l-Vector3.UP*2.4,last_l-Vector3.UP*2.4,TOAST,-side)
				k.quad(last_r,r,r-Vector3.UP*2.4,last_r-Vector3.UP*2.4,WALNUT,side)
				for xx:float in [.085,.90]:
					k.quad(last_l.lerp(last_r,xx)+Vector3.UP*.035,last_l.lerp(last_r,xx+.013)+Vector3.UP*.035,l.lerp(r,xx+.013)+Vector3.UP*.035,l.lerp(r,xx)+Vector3.UP*.035,HONEY,Vector3.UP)
			if j==0 and i%2==0:
				for edge:Vector3 in [l.lerp(r,.10),l.lerp(r,.90)]:
					k.rod(edge-Vector3.UP*(edge.y+23),edge-Vector3.UP*2.3,.87,GREEN)
			if not last_l.is_finite() or (i==chain.size()-2 and j==4):
				k.quad(l,r,r-Vector3.UP*2.4,l-Vector3.UP*2.4,TOAST,q-p)
			last_l=l;last_r=r


static func shell(k):
	var center:=Vector3(49,0,-99)
	var size:=Vector2(147,167)
	for i in 40:
		var a:=TAU*i/40;var b:=TAU*(i+1)/40
		var l:=center+Vector3(cos(a)*size.x,0,sin(a)*size.y);var r:=center+Vector3(cos(b)*size.x,0,sin(b)*size.y)
		var tangent:=l.direction_to(r);var norm:=center.direction_to((l+r)*.5)
		var w:Color=FLOUR.darkened(.025*(i%3))
		k.quad(l-Vector3.UP*8,r-Vector3.UP*8,r+Vector3.UP*76,l+Vector3.UP*76,w,-norm)
		k.quad(l-Vector3.UP*23,r-Vector3.UP*23,r-Vector3.UP*8,l-Vector3.UP*8,GREEN,-norm)
		k.tri(center-Vector3.UP*23,l-Vector3.UP*23,r-Vector3.UP*23,TAUL if i%2 else TAUL.darkened(.035),Vector3.UP)
		k.tri(center+Vector3.UP*76,l+Vector3.UP*76,r+Vector3.UP*76,Color("#c9b8a0"),Vector3.DOWN)
		var h:=(l+r)*.5-norm*.4+Vector3.UP*17
		if i%4!=1:
			var win:=Color("#d5e5d9");var extent:float=l.distance_to(r)*.78
			k.quad(h-tangent*extent*.5-Vector3.UP*12,h+tangent*extent*.5-Vector3.UP*12,h+tangent*extent*.5+Vector3.UP*9,h-tangent*extent*.5+Vector3.UP*9,win,-norm)
			var origin:=h+Vector3.UP*9
			for jj in 9:
				var ang0:=PI*jj/9.;var ang1:=PI*(jj+1)/9.
				var p0:=origin+(tangent*cos(ang0)+Vector3.UP*sin(ang0))*extent*.5
				var p1:=origin+(tangent*cos(ang1)+Vector3.UP*sin(ang1))*extent*.5
				k.tri(origin,p0,p1,win,-norm)
				k.rod(p0-norm*.28,p1-norm*.28,.43,WALNUT)
			for frac:float in [-.5,0.,.5]:k.rod(h+tangent*extent*frac-Vector3.UP*12-norm*.35,origin+tangent*extent*frac-norm*.35,.41,WALNUT)
			k.rod(h-tangent*extent*.5+Vector3.UP*1.4-norm*.38,h+tangent*extent*.5+Vector3.UP*1.4-norm*.38,.30,WALNUT)
			k.rod(h-tangent*extent*.54-Vector3.UP*12,h+tangent*extent*.54-Vector3.UP*12,.76,COPPER)
		if i%3==0:
			k.rod(l-norm*.70-Vector3.UP*22,l-norm*.70+Vector3.UP*74,1.23,TOAST)
			k.rod(l+Vector3.UP*74,center+Vector3.UP*70,.88,WALNUT)
static func oven(k,p:Vector3):
	# Brick oven cut as an actual barrel vault. The opening is not a sticker
	# on a box; the hood, sill, blackened tile and scored loaves have depth.
	for i in 15:
		var a:=PI*i/15.;var b:=PI*(i+1)/15.
		var dir0:=Vector3(0,sin(a),cos(a));var dir1:=Vector3(0,sin(b),cos(b))
		var o:=p+Vector3.UP*7
		var a0:=o+dir0*12.;var b0:=o+dir1*12.;var a1:=o+dir0*16.;var b1:=o+dir1*16.
		k.quad(a0,b0,b1,a1,COPPER.lightened(.035*(i%3)),Vector3.LEFT)
		k.quad(a0,b0,b0+Vector3.RIGHT*18,a0+Vector3.RIGHT*18,WALNUT,-(dir0+dir1))
		k.quad(a1,b1,b1+Vector3.RIGHT*19,a1+Vector3.RIGHT*19,TOAST,dir0+dir1)
		k.tri(o+Vector3.RIGHT*18,a0+Vector3.RIGHT*18,b0+Vector3.RIGHT*18,Color("#92482f"),Vector3.LEFT)
	for side:float in [-1,1]:
		k.block(p+Vector3(9,3.5,side*14.),Vector3(18,7.,4.),COPPER)
	# Masonry below the hearth, behind the dough counter. The playable
	# oven floor is unchanged; these piers visibly carry the vaulted oven.
	for xx:float in [1.,14.]:
		for zz:float in [-12.,12.]:
			var bottom:=Vector3(p.x+xx,-23.06,p.z+zz)
			k.rod(bottom,Vector3(bottom.x,p.y-.68,bottom.z),2.38,TOAST,8,2.13)
	k.block(p+Vector3(6,.2,0),Vector3(26,2,33),DARK)
	k.block(p+Vector3(14,5,0),Vector3(2,10,26),Color("#9a5842"))
	for z:float in [-6.5,2.,8.]:
		loaf(k,p+Vector3(6.8,1.25,z),1.16,-.9,true)

static func furnish(g):
	var kit=Ink.new();shell(kit)
	solid(g,kit,"ArchedFlourMillHall","break_floor")
	var counter=Ink.new()
	var chain:Array=[Vector3(1,0,18),g.START]
	for r:Array in g.ENTRY+g.RACK+g.HOME:chain.append(r[1])
	chain.append(g.PAPER);chain.append(g.PAPER+Vector3(-6,0,13))
	piece_floor(counter,chain)
	# Counter under the early arc is used for weighing flour and shaping
	# dough. Leave the mixer opening clear. No paper-thin collision proxies.
	var loaves=Ink.new()
	for i in range(1,chain.size()-1):
		var t:Vector3=chain[i+1]-chain[i-1]
		var normal:=Vector3(-t.z,0,t.x).normalized()
		var spot:Vector3=chain[i]+normal*(-8. if i%3 else 8.)
		spot.y=-8.15+i*.09
		if i in [1,3,8,9,10,12,14,15,17]:loaf(loaves,spot,.85+(i%3)*.22,i*.84,i%2==1)
		if i in [5,13,16]:
			profile(loaves,spot,[Vector2(0,0),Vector2(2.2,0),Vector2(3.6,1.88),Vector2(3.64,2.4),Vector2(3.23,2.4),Vector2(2.,.60),Vector2(0,.6)],Vector2.ONE,[GREEN,JADE,CRUMB,FLOUR,PALE,PALE])
	oven(loaves,Vector3(125.,-9.,-151.))
	# Tall proofing rack behind the outer lane. The shelf ribs are real
	# surfaces but stay behind Shitter, never in his swing or camera line.
	for pos:Vector3 in [Vector3(-23.,-22.8,-173.),Vector3(39.,-22.8,-220.)]:
		for x:float in [-10.,10.]:
			for z:float in [-6.,6.]:loaves.rod(pos+Vector3(x,0.,z),pos+Vector3(x,45.,z),.70,GREEN)
		for y:float in [7.,17.,27.,37.]:
			loaves.block(pos+Vector3.UP*y,Vector3(22.,.8,15.),WALNUT)
			for x:float in [-5.,4.]:loaf(loaves,pos+Vector3(x,y+.40,0),.93,0.,false)
	# Ceiling rod tracks follow the winding line, carrying the actual hanging
	# kitchen equipment. Overhead objects aren't free-floating magic blocks.
	for r:Array in g.ENTRY+g.RACK+[g.CUT[1]]+g.HOME:
		var p:Vector3=r[1]
		var offset:=Vector3(0,2.35,0)
		if r[2]=="whisk" or r[2]=="brush":offset=Vector3(0,4.42,0)
		elif r[2]=="pin":offset=Vector3(-4.17,.30,0)
		elif r[2]=="handle":offset=Vector3(4.4,2.60,0)
		elif r[2]=="scoop" or r[2]=="peel" or r[2]=="scraper":offset=Vector3(0,1.,-5.30)
		elif r[2]=="sieve":offset=Vector3(-4.40,.65,0)
		elif r[2]=="basket":offset=Vector3(4.82,1.37,0)
		var hanger:=p+offset
		loaves.rod(hanger,Vector3(hanger.x,73.,hanger.z),.22,METAL,6)
		loaves.rod(Vector3(hanger.x,73.,hanger.z),Vector3(hanger.x,76.,hanger.z),.86,HONEY,10)
	solid(g,counter,"CurvingProofingWorktop","break_floor")
	solid(g,loaves,"BreadOvenAndRacks","break_floor")

static func machine(g):
	var k=Ink.new()
	var center:=Vector3(g.AXLE.x,-9.4,g.AXLE.z)
	# Bowl and blade share a coordinate system. A real hollow basin with its
	# swept lip BELOW the two playable lines; a miss can land in the dough.
	profile(k,center,[Vector2(0,-8),Vector2(9.,-8),Vector2(13,-6.5),Vector2(17.8,-2.),Vector2(20.,2.9),Vector2(20.2,4.1),Vector2(19.9,4.64),Vector2(18.95,4.65),Vector2(18.8,3.8),Vector2(16.6,-1.1),Vector2(11.8,-5.4),Vector2(0.,-5.5)],Vector2.ONE,[DARK,JADE,GREEN,JADE,SILVER,CRUMB,SILVER,METAL,SILVER,METAL,METAL],32)
	profile(k,center,[Vector2(0,-4.33),Vector2(8.5,-3.74),Vector2(13.5,-3.2),Vector2(15.4,-2.1),Vector2(12.3,-1.6),Vector2(9.,-2.55),Vector2(6.7,-2.22),Vector2(2.,-3.30),Vector2(0,-3.26)],Vector2(1,.97),[CRUMB,CRUMB,HONEY,CRUMB,FLOUR,CRUMB,CRUMB,CRUMB],24)
	# A low flared pedestal bolts the bowl to the tile floor. The bottom
	# of the enamel bowl is y=-17.4; the floor is y=-23.
	var foot:=Vector3(center.x,-23.08,center.z)
	k.rod(foot,foot+Vector3.UP*.65,7.9,GREEN,24,7.5)
	k.rod(foot+Vector3.UP*.58,Vector3(center.x,-17.32,center.z),5.8,JADE,20,7.25)
	var pillar:=Vector3(g.AXLE.x+9.,0,g.AXLE.z-24.)
	k.rod(pillar-Vector3.UP*23.08,pillar+Vector3.UP*36,5.0,GREEN,14,4.)
	k.rod(pillar+Vector3.UP*32,pillar+Vector3.UP*45.,5.2,JADE,14)
	k.rod(pillar+Vector3.UP*44.,Vector3(g.AXLE.x,45.5,g.AXLE.z),5.0,JADE,14,6.)
	k.rod(Vector3(g.AXLE.x,46.,g.AXLE.z),Vector3(g.AXLE.x,40.1,g.AXLE.z),6.2,GREEN,18,4.1)
	solid(g,k,"PlanetaryMixerCasting","break_floor")
	g.mixer_pivot=Node3D.new();g.mixer_pivot.name="PlanetaryDrive";g.add_child(g.mixer_pivot)
	var drive=Ink.new()
	drive.rod(Vector3.ZERO,Vector3.UP*22.,1.42,METAL,12)
	drive.rod(Vector3.UP*7.,Vector3(-9.,7.,0),1.34,BRASS,12)
	var drive_mesh:=solid(g.mixer_pivot,drive,"TurningMixingArm","fixture")
	drive_mesh.get_node("Surface").set_meta("pivot",g.mixer_pivot)
	var hook=Ink.new()
	var bent:Array=[Vector3(0,7.5,0),Vector3(0,4.5,0),Vector3(-1.15,2.61,-.45),Vector3(-2.65,1.12,-1.00),Vector3(-3.05,-.17,-1.80),Vector3(-2.2,-1.24,-2.04),Vector3(-.25,-1.81,-1.35),Vector3(2.30,-1.5,-.30),Vector3(3.42,-.60,.36),Vector3(3.66,.30,.5)]
	for i in range(1,bent.size()):
		var coat:Color=BRASS if i in [1,5,6,7,8] else COPPER
		hook.rod(bent[i-1],bent[i],1.14 if i<8 else .97,coat,10,.96 if i==9 else 1.14)
	g.tool=solid(g.mixer_pivot,hook,"DoughHook","fixture",Vector3.LEFT*9.)
	g.tool.get_node("Surface").set_meta("pivot",g.mixer_pivot)
	# A front-facing mechanical speed dial and the sweep marks identify the
	# mouth even when the hook is on the far side of the mixing bowl.
	var dial=Ink.new()
	var dial_pos:=Vector3(pillar.x,28.,pillar.z+5.8)
	dial.rod(dial_pos-Vector3.BACK*.8,dial_pos+Vector3.BACK*.3,3.3,DARK,18)
	dial.rod(dial_pos+Vector3.BACK*.31,dial_pos+Vector3.BACK*.5,2.76,FLOUR,18)
	for i in 7:
		var a:=PI*i/6;var v:=Vector3(cos(a),sin(a),0)
		dial.rod(dial_pos+v*2.06+Vector3.BACK*.59,dial_pos+v*2.52+Vector3.BACK*.60,.12,TOAST)
	solid(g,dial,"BakersMixerDial","break_floor")
	g.indicator=Node3D.new();g.add_child(g.indicator);g.indicator.position=dial_pos+Vector3.BACK*.67
	var pointer=Ink.new();pointer.rod(Vector3.ZERO,Vector3.UP*1.98,.20,COPPER)
	solid(g.indicator,pointer,"TurningDialNeedle","break_floor")

static func till(g,goal:Vector3):
	var k=Ink.new();var bottom:=goal-Vector3.UP*4.8
	profile(k,bottom,[Vector2(0,-1.1),Vector2(4.,-1.1),Vector2(5.4,-.53),Vector2(5.55,.18),Vector2(5.30,.46),Vector2(0,.46)],Vector2(1,.83),[GREEN,JADE,BRASS,CRUMB,CRUMB],20)
	var n:=solid(g,k,"TheLastLoafScale","finish_pad");n.get_node("Surface").add_to_group("break_floor")
	var under=Ink.new()
	var mount:=Vector3(bottom.x,-23.08,bottom.z)
	under.rod(mount,bottom-Vector3.UP*.98,2.75,GREEN,14)
	# The dial and weighing tray share one base; the old dial column
	# ended in open air behind the tray.
	under.rod(bottom-Vector3.UP*4.2,bottom+Vector3(3,-4.2,-10.5),.92,GREEN,9)
	under.rod(bottom+Vector3(3,-4.,-10.5),bottom+Vector3(3,3.,-10.5),.75,JADE,10)
	var face:=bottom+Vector3(3,3.8,-10.5)
	under.rod(face+Vector3.FORWARD*.58,face,3.22,GREEN,18)
	under.rod(face,face+Vector3.BACK*.09,2.79,FLOUR,18)
	under.rod(face+Vector3.BACK*.16,face+Vector3(-1.53,1.22,.2),.22,COPPER)
	solid(g,under,"VintageBakeryScale","break_floor")
