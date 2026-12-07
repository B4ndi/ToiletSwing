extends RefCounted
## Vertex-painted, matte seaside fittings; every tappable surface is exactly
## the illustrated shape. Scenery and spars use rider-only solids.
const Brush:=preload("res://expansion/PinMuseumScenery.gd")
const INK:=Color("#27505e")
const SLATE:=Color("#55727a")
const SUN:=Color("#f0ad3f")
const CREAM:=Color("#fff1cf")
const CORAL:=Color("#ed6753")
const RED:=Color("#af3a37")
const JADE:=Color("#48a296")
const TEAL:=Color("#29756f")
const WOOD:=Color("#a47554")
const TIDE:=Color("#81d3c7")
const SAND:=Color("#e6c389")
const RUSH:=Color("#a7ae76")
const GRASS:=Color("#738e72")
const VIOLET:=Color("#805280")
const L:=1<<8
const CENTER:=Vector3(-106,0,-20)
const GRIPS:={
	"LaunchSpool":"reel","RescueRing":"ring","PennantShackle":"shackle","BoardRack":"board","ForkHalyard":"block",
	"DuneBell":"bell","StationSpool":"reel","ShelterLifeRing":"ring","RampCleat":"cleat","WalkwayFloat":"float",
	"TugCleat":"red","CrossBridle":"bridle","OuterMarker":"bell","HarbourEye":"shackle","FoilBoard":"board",
	"HeadlandPennant":"block","DavitRing":"ring","CoastSpool":"reel","WindsockMouth":"sock","ReturnRack":"board",
}

static func solid(m:MeshInstance3D,layer:int,group:String)->StaticBody3D:
	var b:=StaticBody3D.new();b.name="PhysicalSurface";b.collision_layer=layer;b.collision_mask=0
	b.add_to_group(group);m.add_child(b)
	var c:=CollisionShape3D.new();var shape:=m.mesh.create_trimesh_shape()
	shape.backface_collision=true;c.shape=shape;b.add_child(c)
	return b

static func torus(k,c:Vector3,h:Vector3,v:Vector3,r:float,tint:Color,quartered:=false):
	for n in 16:
		var a:=TAU*n/16.;var b:=TAU*(n+1)/16.
		var color:=tint if not quartered or n%4>=2 else CREAM
		k.rod(c+h*cos(a)+v*sin(a),c+h*cos(b)+v*sin(b),r,color,7)

static func fixture(g,row:Array)->MeshInstance3D:
	var k:=Brush.new()
	var id:=String(row[0]);var p:Vector3=row[1]
	match GRIPS[id]:
		"reel":
			# Horizontal windlass with flanges, wound cord and offset crank.
			k.rod(Vector3(-3.7,0,0),Vector3(3.7,0,0),2.05,WOOD,12)
			for i in 7:k.rod(Vector3(-3.33+i*.95,0,0),Vector3(-2.92+i*.95,0,0),2.13,CREAM,12)
			for side:float in [-1.,1.]:
				k.rod(Vector3(side*3.36,0,0),Vector3(side*4.02,0,0),2.74,TEAL,12)
				k.rod(Vector3(side*4.08,0,0),Vector3(side*4.43,0,0),.66,INK)
			k.rod(Vector3(4.43,0,0),Vector3(4.43,-1.3,1),.34,SUN)
			k.rod(Vector3(4.43,-1.3,1),Vector3(5.5,-1.3,1),.42,SUN)
		"ring":
			torus(k,Vector3.ZERO,Vector3(4.1,0,0),Vector3(0,3.15,0),.99,CORAL,true)
			# A loose grabline threads the four white bands, leaving an open center.
			torus(k,Vector3.ZERO,Vector3(5.25,0,0),Vector3(0,4.36,0),.16,CREAM)
		"shackle":
			var points:=[Vector3(-3.75,-1.3,0),Vector3(-3.5,1.28,0),Vector3(-2.35,3.1,0),Vector3(0,3.72,0),Vector3(2.35,3.1,0),Vector3(3.5,1.28,0),Vector3(3.75,-1.3,0)]
			for n in points.size()-1:k.rod(points[n],points[n+1],.79,SUN,8)
			k.rod(Vector3(-4.45,-1.42,0),Vector3(4.45,-1.42,0),.83,TEAL,10)
			k.rod(Vector3(4.50,-1.42,0),Vector3(4.94,-1.42,0),1.01,CREAM,8)
		"board":
			# Palm-sized (to Shitter) rescue surfboard stored across a fork:
			# pinched tail, vee nose and one dark fin, no rectangle collider.
			var shape:=[Vector2(-5.6,-.50),Vector2(-3.7,-1.69),Vector2(.7,-1.81),Vector2(4.,-1.13),Vector2(5.85,0),Vector2(3.8,1.17),Vector2(.39,1.86),Vector2(-3.8,1.63),Vector2(-5.6,.50)]
			for i in shape.size():
				var u:Vector2=shape[i];var v:Vector2=shape[(i+1)%shape.size()]
				var a:=Vector3(u.x,-.38,u.y);var b:=Vector3(v.x,-.38,v.y)
				k.tri(Vector3(0,-.69,0),a,b,CREAM,Vector3.DOWN)
				k.tri(Vector3(0,.51,0),a+Vector3.UP*.82,b+Vector3.UP*.82,SUN,Vector3.UP)
				k.quad(a,b,b+Vector3.UP*.82,a+Vector3.UP*.82,CORAL,a+b)
			k.tri(Vector3(-3.7,-.6,0),Vector3(-3.1,-2.6,0),Vector3(-1.8,-.6,0),TEAL,Vector3.BACK)
			k.rod(Vector3(-4.2,.54,0),Vector3(2.8,.54,0),.25,CREAM,6)
		"block":
			for xx:float in [-2.52,2.52]:
				k.rod(Vector3(xx-.62,0,0),Vector3(xx+.62,0,0),2.08,TEAL,12)
			k.rod(Vector3(-3.8,0,0),Vector3(3.8,0,0),.97,SUN,12)
			torus(k,Vector3.ZERO,Vector3(3.65,0,0),Vector3(0,3.06,0),.51,CREAM)
		"bell":
			k.rod(Vector3(0,-1.84,0),Vector3(0,-1.39,0),3.55,CREAM,12,3.65)
			k.rod(Vector3(0,-1.39,0),Vector3(0,1.83,0),3.65,SUN,12,1.22)
			k.rod(Vector3(0,1.83,0),Vector3(0,2.74,0),.88,TEAL)
			k.rod(Vector3(0,-2.39,0),Vector3(0,-1.78,0),.67,INK)
		"cleat","red":
			var col:=CORAL if GRIPS[id]=="red" else TEAL
			k.rod(Vector3(-2,-1.58,0),Vector3(-1.7,.8,0),.9,INK)
			k.rod(Vector3(2,-1.58,0),Vector3(1.7,.8,0),.9,INK)
			k.rod(Vector3(-2.7,.6,0),Vector3(2.7,.6,0),1.26,col,10)
			for side:float in [-1.,1.]:
				k.rod(Vector3(side*1.4,.48,0),Vector3(side*5.3,1.55,0),1.28,col,10,.50)
				k.rod(Vector3(side*3.9,1.17,0),Vector3(side*4.35,1.3,0),.90,CREAM,10,.79)
			if GRIPS[id]=="red":
				# Two arrowlike tug ropes stitched to the cleat are visible from beneath.
				for side:float in [-1.,1.]:
					k.rod(Vector3(side*2.1,-.39,0),Vector3(0,-2.75,0),.39,CREAM)
		"bridle":
			for n in 8:
				var x:float=-4.9+n*1.23
				k.rod(Vector3(x,.025*x*x,0),Vector3(x+1.23,.025*(x+1.23)*(x+1.23),0),.95,CREAM if n%2 else RED,9)
			for side:float in [-1.,1.]:
				k.rod(Vector3(side*4.92,.61,0),Vector3(side*5.62,2.28,0),.44,INK,7)
				k.rod(Vector3(side*.63,-.08,0),Vector3(0,-1.86,0),.37,CORAL,6)
		"sock":
			torus(k,Vector3.ZERO,Vector3(3.4,0,0),Vector3(0,2.73,0),.36,INK)
			for n in 4:
				var a:=Vector3(.72*n,.39*n,-float(n));var b:=a+Vector3(.72,.39,-1.)
				k.rod(a,b,3.1-.55*n,CREAM if n%2 else CORAL,11,2.55-.55*n)
		_:
			k.rod(Vector3(-4.9,0,0),Vector3(-3.65,0,0),.45,CREAM,10,1.45)
			k.rod(Vector3(-3.65,0,0),Vector3(3.65,0,0),1.45,TEAL,10)
			k.rod(Vector3(3.65,0,0),Vector3(4.9,0,0),1.45,CREAM,10,.45)
			for x:float in [-2.31,1.90]:k.rod(Vector3(x,0,0),Vector3(x+.4,0,0),1.48,SUN,10)
	var m:MeshInstance3D=k.flush(g,id)
	m.position=p
	var b:=solid(m,1,"fixture")
	if id=="CrossBridle":g.bridle=m;g.bridle_body=b
	return m

# Elliptical cove with locally independent widening, sand shelves and dunes.
# Shared curve samples give the sand/sea intersection a continuous coast,
# even when the rider is looking back toward the far side of the headland.
static func coast(theta:float,band:int)->Vector3:
	var ripple:=.035*sin(theta*3.+.65)+.030*sin(theta*5.-.84)+.018*cos(theta*7.)
	var factors:=[.63,.88,.97,1.08,1.20,1.41,1.76,2.30,4.15]
	var shift:float=(factors[band]+ripple*(.35 if band==0 else 1.)+.018*sin(theta*6.6+.3*band))
	var heights:=[-28.,-20.4,-14.9,-10.2,-9.8,-6.0,9.,23.,37.]
	var amp:float=[.5,.35,1.1,1.5,2.4,5.,12.,13.,12.][band]
	var y:float=heights[band]+amp*(.51*sin(theta*5.+band*.47)+.49*cos(theta*3.0-.22*band))
	return CENTER+Vector3(134.*shift*cos(theta),y,157.*shift*sin(theta))

static func coast_surface(g):
	var k:=Brush.new()
	var colors:=[Color("#82bcb3"),Color("#c9ae7d"),Color("#e8ce9c"),Color("#efcf95"),Color("#dad19a"),Color("#a5ae77"),Color("#90a878"),Color("#8eaa89")]
	for j in 96:
		var t:=TAU*j/96.;var u:=TAU*(j+1)/96.
		for n in 8:
			var a:=coast(t,n);var b:=coast(u,n);var c:=coast(u,n+1);var d:=coast(t,n+1)
			var base:Color=colors[n]
			var tint:=base.lightened(.021*(1.+sin(t*11.3+n)))
			k.tri(a,b,c,tint,Vector3.UP)
			k.tri(a,c,d,base,Vector3.UP)
	var m:=k.flush(g,"CrescentSandAndDunes");solid(m,L,"break_floor")
	# Same analytical water top as the box collider. Land covers the water
	# where it rises above the tide; misses in deep water produce real splashes.
	var ocean:MeshInstance3D=g.box(CENTER-Vector3.UP*25.65,Vector3(990,13,990),TIDE,"water")
	ocean.name="SaltWater";ocean.set_meta("solid_fixture",true)
	ocean.material_override=preload("res://WaterLook.gd").surface("kite_beach")
	ocean.get_child(0).set_meta("pool_bounds",AABB(ocean.position-Vector3(495,6.5,495),Vector3(990,13,990)))
	var swash:=Brush.new()
	# Broken curving tongues at the exact wet edge, never a repeated grid.
	for j in 96:
		if j%7 in [0,1]:continue
		var a:=coast(TAU*j/96.,1).lerp(coast(TAU*j/96.,2),.21)
		var b:=coast(TAU*(j+.91)/96.,1).lerp(coast(TAU*(j+.91)/96.,2),.21)
		a.y=-19.09;b.y=-19.09
		var r:Vector3=((a+b)*.5-CENTER)*Vector3(1,0,1);r=r.normalized()
		swash.quad(a,b,b-r*.71,a-r*.28,Color("#e0edce"),Vector3.UP)
	swash.flush(g,"BrokenSwashEdge")
	var stems:=Brush.new()
	for j in 93:
		if (j+1)%5<2:continue
		var theta:=TAU*j/93.;var origin:=coast(theta,5)
		for q in 5:
			var p:=origin+Vector3(sin(j*2.13+q*.85)*1.77,-.3,cos(float(q)*1.51)*2.01)
			var tip:=p+Vector3(1.3+q*.2,3.+fmod(float(q*j),3.),-.60)
			stems.tri(p-Vector3.RIGHT*.21,p+Vector3.RIGHT*.21,tip,GRASS if q%2 else RUSH,Vector3.FORWARD)
	stems.flush(g,"BentMarramGrass")

static func mounted_gear(g):
	var posts:=Brush.new()
	for row:Array in g.ENTRY+g.DUNES+g.OFFSHORE+g.HOME:
		var m:=fixture(g,row)
		if row[0]=="LaunchSpool":g.mark_first_beam(m)
		if row[0]=="CrossBridle":continue
		var p:Vector3=row[1];var outward:Vector3=(p-CENTER)*Vector3(1,0,1)
		outward=outward.normalized()
		if row[0] in ["TugCleat","OuterMarker"]:outward=-outward
		# The final davit is mounted behind the catch, not in the swing lane.
		if row[0]=="ReturnRack":outward=Vector3(0.32,0,-0.947).normalized()
		var perp:=outward.cross(Vector3.UP).normalized()
		var post:=p+outward*14.9
		post.y=-18.45
		var hanger:=p+Vector3.UP*5.12
		var head:=post;head.y=hanger.y
		posts.rod(post-Vector3.UP*3.,head,.63,CREAM,7,.40)
		posts.rod(head,hanger,.32,WOOD,7,.24)
		posts.rod(head-Vector3.UP*5.,hanger+outward*8.8,.26,TEAL,7)
		# Each line lands on the actual piece, rather than stopping at the
		# generic grip height (a surfboard is much thinner than a lifering).
		var sockets:Dictionary={"reel":1.99,"float":1.43,"ring":4.22,"shackle":4.35,"board":.59,"block":3.40,
			"bell":2.69,"cleat":1.76,"red":1.76,"sock":2.88}
		var tie:=p+Vector3.UP*float(sockets.get(GRIPS.get(row[0],""),1.39))
		posts.rod(hanger,tie,.21,INK,7)
		if row[0] in ["TugCleat","OuterMarker","ForkHalyard","HeadlandPennant"]:
			posts.rod(head,head+Vector3.UP*4.,.18,INK,6)
			var pennant:=head+Vector3.UP*4.
			posts.tri(pennant,pennant-Vector3.UP*2.1,pennant+Vector3(3.2,-.75,-1.39),CORAL if row[0]=="TugCleat" else SUN,perp)
	var m:=posts.flush(g,"DavitFramesAndPennants");solid(m,L,"break_floor")

static func hut(k,p:Vector3,tint:Color,turn:float):
	var basis:=Basis(Vector3.UP,turn)
	var h:=8.3
	for xx:float in [-3.9,3.9]:
		for zz:float in [-3.3,3.3]:
			k.rod(p+basis*Vector3(xx,-5.,zz),p+basis*Vector3(xx,2.5,zz),.50,WOOD,7)
	k.block(p+Vector3.UP*1.5,Vector3(9.7,.75,8.4),CREAM,basis)
	k.block(p+Vector3.UP*4.45,Vector3(8.6,5.4,7.7),tint,basis)
	k.block(p+basis*Vector3(0,4.25,3.91),Vector3(2.22,4.9,.17),CREAM,basis)
	k.block(p+basis*Vector3(2.55,4.92,3.92),Vector3(2.15,1.66,.18),INK,basis)
	for side:float in [-1.,1.]:
		var a:=p+basis*Vector3(-4.92,6.8,side*4.7);var b:=p+basis*Vector3(4.92,6.8,side*4.7)
		var c:=p+basis*Vector3(0,h,side*4.7)
		k.tri(a,b,c,CREAM,side*(basis*Vector3.BACK))
		var left:=p+basis*Vector3(side*5.0,6.8,-4.72);var right:=p+basis*Vector3(side*5.0,6.8,4.72)
		k.quad(left,right,p+basis*Vector3(0,h,4.72),p+basis*Vector3(0,h,-4.72),RED,Vector3.UP)

static func village(g):
	var huts:=Brush.new()
	for j in 18:
		var t:=(-PI+.15)+j*TAU/18.;var p:=coast(t,5)
		hut(huts,p,[CORAL,TEAL,Color("#7c98ad"),Color("#e1b65e")][j%4],-t+PI*.51)
	var booth:=Vector3(25.,-11.,12.)
	hut(huts,booth,TEAL,.18)
	# The red-and-white beach station gives the cove an identifiable landmark.
	var tower:=coast(-1.98,5)
	for q:float in [-1,1]:
		for w:float in [-1,1]:
			huts.rod(tower+Vector3(q*4.4,-4.,w*4.4),tower+Vector3(q*3.45,11.8,w*3.45),.37,CREAM,7)
		huts.rod(tower+Vector3(q*4.1,1.,-4.),tower+Vector3(q*3.7,9.,3.7),.24,CREAM,7)
	huts.block(tower+Vector3.UP*11.3,Vector3(9.9,.72,10.),WOOD)
	hut(huts,tower+Vector3.UP*10.,CORAL,.0)
	for side:float in [-1.,1.]:
		for q in 5:
			huts.rod(tower+Vector3(side*5.55,11.4,(-4.+q*2.)),tower+Vector3(side*5.55,12.9,(-4.+q*2.)),.16,CREAM,5)
		huts.rod(tower+Vector3(side*5.55,12.9,-4.5),tower+Vector3(side*5.55,12.9,4.5),.21,CREAM,6)
	solid(huts.flush(g,"BeachHutsAndLookout"),L,"break_floor")
	var parasols:=Brush.new()
	for i in 17:
		var theta:float=-2.94+i*.24;var p:=coast(theta,3)
		var height:float=3.1+(i%3)*.7
		parasols.rod(p-Vector3.UP*.6,p+Vector3.UP*height,.16,WOOD,7)
		for q in 10:
			var a:=p+Vector3(cos(TAU*q/10.)*2.78,height-.38,sin(TAU*q/10.)*2.78)
			var b:=p+Vector3(cos(TAU*(q+1)/10.)*2.78,height-.38,sin(TAU*(q+1)/10.)*2.78)
			parasols.tri(p+Vector3.UP*(height+.8),a,b,[CORAL,CREAM,JADE,SUN][(i%2)*2+q%2],Vector3.UP)
	solid(parasols.flush(g,"StripedParasols"),L,"break_floor")

static func pier(k,p:Vector3,r:float,top:float):
	var c:=Vector3(p.x,top,p.z)
	k.disc(c,r,r,.72,CREAM,WOOD,20)
	k.ring(c+Vector3.UP*.025,r*.94,r*.94,.42,TEAL,20)
	for j in 7:
		var v:=Vector3(cos(TAU*j/7.)*r*.73,0,sin(TAU*j/7.)*r*.73)
		k.rod(c+v-Vector3.UP*30.,c+v-Vector3.UP*.7,.62,WOOD,7)
		k.rod(c+v-Vector3.UP*2.9,c+v+Vector3(-v.x,1.5,-v.z)*.8-Vector3.UP*2.9,.23,SLATE,6)

static func finish(g):
	var k:=Brush.new()
	pier(k,g.goal,4.5,g.goal.y-4.17)
	var m:=k.flush(g,"HarbourMarker");var b:=solid(m,1,"finish_pad");b.add_to_group("break_floor")

static func kite_mesh(k,span:float,color:Color,tip:Color):
	# Faceted dual-line stunt kite rather than a flat diamond billboard.
	var nose:=Vector3(0,span*.75,-span*.12);var center:=Vector3(0,-span*.17,span*.24)
	for side:float in [-1.,1.]:
		var wing:=Vector3(side*span,0,0)
		var notch:=Vector3(side*.29*span,-.39*span,0)
		var tip1:=nose.lerp(wing,.56)
		k.tri(nose,tip1,center,CREAM,Vector3.BACK)
		k.tri(tip1,wing,center,color,Vector3.BACK)
		k.tri(wing,notch,center,tip,Vector3.BACK)
		k.rod(nose,wing,.12,INK,5)
		k.rod(wing,notch,.13,INK,5)
		k.rod(notch,nose,.10,INK,5)
		var last:=wing
		for j in 6:
			var next:=wing+Vector3(side*.64*(j+1)+sin(j*.9),-1.22*(j+1),-.18*(j+1))
			var w:=Vector3(.32,0,0)
			k.quad(last-w,last+w,next+w,next-w,color if j%2 else CREAM,Vector3.BACK)
			last=next

static func stretch(n:MeshInstance3D,a:Vector3,b:Vector3):
	var length:float=a.distance_to(b)
	n.position=a.lerp(b,.5)
	var rot:=Basis(Quaternion(Vector3.UP,a.direction_to(b)))
	n.basis=rot.scaled_local(Vector3(1,maxf(.02,length),1))

static func kites(g):
	for i in 2:
		var k:=Brush.new();kite_mesh(k,8.25,CORAL if i==0 else JADE,RED if i==0 else INK)
		var mesh:=k.flush(g,"StuntKite"+str(i+1))
		mesh.rotation.y=.58 if i==0 else -.32
		g.wings.append(mesh);solid(mesh,L,"break_floor")
		for j in 2:
			var line:=CylinderMesh.new();line.radial_segments=5;line.rings=0;line.height=1.;line.top_radius=.09;line.bottom_radius=.09
			var n:=MeshInstance3D.new();n.mesh=line;n.name="FlyingLine";n.material_override=g.material(CREAM);n.set_meta("solid_fixture",true)
			g.add_child(n);g.bridles.append(n)
		# Punched-out textile pennons flank the deployed collar: color is not
		# the sole cue for the offshore crossing.
		var k2:=Brush.new();var base:Vector3=g.OFFSHORE[1][1]
		var x:=(-1 if i==0 else 1)*4.2
		k2.tri(base+Vector3(x,.27,.12),base+Vector3(x+(-1 if i==0 else 1)*1.7,-.18,.24),base+Vector3(x,-2.12,.13),SUN,Vector3.BACK)
		g.bulbs.append(k2.flush(g,"StripePennon"+str(i)))

static func build(g):
	coast_surface(g)
	mounted_gear(g)
	village(g)
	kites(g)
	var k:=Brush.new();pier(k,Vector3(0,0,3.),11.,-.29)
	solid(k.flush(g,"LaunchPier"),L,"break_floor")
