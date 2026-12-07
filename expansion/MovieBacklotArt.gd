extends RefCounted
## Backlot props use simple wood/steel silhouettes and the same triangle
## meshes for drawing and physical contact. Paper stars are paint, not pickups.
const Ink := preload("res://expansion/PinMuseumScenery.gd")
const U:=Vector3.UP
const X:=Vector3.RIGHT
const Z:=Vector3.BACK
const INK:=Color("#344551")
const IRON:=Color("#566773")
const MINT:=Color("#8cd9c3")
const CREAM:=Color("#fff1c7")
const YELLOW:=Color("#f4bc53")
const WOOD:=Color("#a27350")
const EDGE:=Color("#e4ba86")
const RED:=Color("#b75d4f")
const SAGE:=Color("#789888")
const MOON:=Color("#aaa9bd")
const INDIGO:=Color("#53587b")
const SCREEN:=Color("#47516f")
const SAND:=Color("#d9b188")

static func solid(n:MeshInstance3D,label:="Physical",kind:="fixture")->MeshInstance3D:
	var b:=StaticBody3D.new();b.name=label;b.add_to_group(kind);n.add_child(b)
	var c:=CollisionShape3D.new();var s:=n.mesh.create_trimesh_shape()
	s.backface_collision=true;c.shape=s;b.add_child(c)
	return n

static func ribbon(k,a:Vector3,b:Vector3,width:float,color:Color):
	var cross:=Vector3(b.y-a.y,a.x-b.x,0).normalized()*width*.5
	k.quad(a-cross,b-cross,b+cross,a+cross,color,Z)

static func grip(g,r:Array,stunt:bool)->MeshInstance3D:
	var k:=Ink.new()
	var p:=YELLOW if stunt else MINT
	match r[2]:
		"slate":
			# The striped hinged jaw is open. The thin gap stays a true miss.
			k.block(Vector3(0,-.60,0),Vector3(8.8,2.50,1.08),INK)
			k.block(Vector3(0,.92,0),Vector3(9.0,.65,1.28),p)
			var slope:=.18
			k.rod(Vector3(-3.98,1.13,0),Vector3(-3.98,1.13,.8),.51,CREAM,12)
			k.block(Vector3(.15,2.04,0),Vector3(9.15,.72,1.26),INK,Basis(Z,slope))
			for i in 5:
				var x:float=-3.57+i*1.65
				k.quad(Vector3(x,1.74+x*slope,.64),Vector3(x+.78,1.74+(x+.78)*slope,.64),Vector3(x+1.22,2.42+(x+1.22)*slope,.64),Vector3(x+.44,2.42+(x+.44)*slope,.64),p,Z)
			for i in 3:k.block(Vector3(-1.8,-.13-i*.49,.56),Vector3(3.75-i*.72,.13,.11),CREAM)
			k.block(Vector3(2.45,-.52,.57),Vector3(1.9,1.08,.14),p)
		"camera":
			# Twin film magazines, body, lens hood and handgrip.
			k.block(Vector3(-.7,0,0),Vector3(4.55,2.90,2.36),p)
			for x:float in [-1.86,.47]:
				k.rod(Vector3(x,1.75,-.85),Vector3(x,1.75,.93),1.37,INK,12)
				k.rod(Vector3(x,1.75,.94),Vector3(x,1.75,1.02),1.05,IRON,12)
				k.rod(Vector3(x,1.75,1.03),Vector3(x,1.75,1.11),.36,CREAM,10)
			k.rod(Vector3(1.38,.12,0),Vector3(3.72,.12,0),.82,INK,12,1.54)
			k.rod(Vector3(3.73,.12,0),Vector3(3.81,.12,0),1.31,MINT,12)
			k.rod(Vector3(-2.1,-1.72,0),Vector3(1.0,-1.72,0),.40,CREAM,8)
		"clamp":
			# A screw C-clamp with a jaw, threaded stem and tommy bar.
			k.rod(Vector3(-2.85,-1.9,0),Vector3(-2.85,1.87,0),.83,p,10)
			k.rod(Vector3(-2.85,1.87,0),Vector3(2.1,1.87,0),.78,p,10,.60)
			k.rod(Vector3(-2.85,-1.9,0),Vector3(2.25,-1.9,0),.70,p,10)
			k.rod(Vector3(1.78,-3.15,0),Vector3(1.78,.84,0),.38,IRON,10)
			k.rod(Vector3(1.78,.65,0),Vector3(1.78,.94,0),.89,CREAM,10)
			k.rod(Vector3(-.26,-3.10,0),Vector3(3.67,-3.10,0),.24,YELLOW,8)
			for j in 4:k.rod(Vector3(1.78,-1.66+.56*j,0),Vector3(1.78,-1.54+.56*j,0),.47,CREAM,8)
		"track":
			# Wheeled dolly on paired rails. Catch either real rail or axle.
			for z:float in [-1.2,1.2]:
				k.rod(Vector3(-6,-.8,z),Vector3(6,-.8,z),.46,p,8)
				for x:float in [-2.42,2.42]:
					k.rod(Vector3(x,.24,z-.32),Vector3(x,.24,z+.42),.7,INK,10)
			for x:float in [-4.5,0,4.5]:k.block(Vector3(x,-1.25,0),Vector3(.65,.45,3.6),WOOD)
			k.block(Vector3(0,.83,0),Vector3(6.1,.62,3.4),MINT)
			k.rod(Vector3(0,1.12,0),Vector3(0,2.03,0),.9,IRON,10,.70)
			k.rod(Vector3(-1.28,2.12,0),Vector3(1.28,2.12,0),.34,YELLOW,8)
		"dish":
			# Eight-sided studio reflector with a recessed silver bowl and barn yoke.
			for i in 8:
				var a:=Vector2.from_angle(TAU*i/8.+PI/8.);var b:=Vector2.from_angle(TAU*(i+1)/8.+PI/8.)
				var va:=Vector3(a.x*3.97,a.y*2.69,.97);var vb:=Vector3(b.x*3.97,b.y*2.69,.97)
				k.tri(Vector3(0,0,-.42),va,vb,CREAM if i%2 else Color("#ccdad4"),Z)
				k.tri(Vector3(0,0,-1.57),va,vb,IRON,-Z)
				k.rod(va,vb,.18,p,6)
			k.rod(Vector3(0,0,-.27),Vector3(0,0,1.44),.22,IRON,7,.44)
			k.rod(Vector3(-4.18,0,0),Vector3(-3.75,-2.75,0),.39,p,7)
			k.rod(Vector3(-3.75,-2.75,0),Vector3(3.75,-2.75,0),.42,p,7)
			k.rod(Vector3(3.75,-2.75,0),Vector3(4.18,0,0),.39,p,7)
	var n:=solid(k.flush(g,r[0]),"TouchSurface");n.position=r[1]
	return n

static func star(k,p:Vector3,r:float,col:Color,stretch:=1.0):
	for i in 10:
		var a:=Vector2.from_angle(PI*.5+TAU*i/10.)*(r if i%2==0 else r*.41)
		var b:=Vector2.from_angle(PI*.5+TAU*(i+1)/10.)*(r if i%2!=0 else r*.41)
		k.tri(p,p+Vector3(a.x*stretch,a.y,0),p+Vector3(b.x*stretch,b.y,0),col,Z)

static func closed_lot(k):
	var c:=Vector3(72,-14,-94)

	for i in 76:
		var a:=TAU*i/76.;var b:=TAU*(i+1)/76.
		var v:=Vector3(cos(a)*(140+9*sin(3*a)),0,sin(a)*(164+6*cos(3*a)))
		var w:=Vector3(cos(b)*(140+9*sin(3*b)),0,sin(b)*(164+6*cos(3*b)))
		var va:=c+v;var vb:=c+w
		k.tri(c,vb,va,SAND,U)
		# Faceted mesas form a continuous rim and hide the skybox edge. The
		# studio is outdoors; the far collision dome reads as clear blue sky.
		var lowa:=va+v.normalized()*8+U*(12+6*sin(3*a))
		var lowb:=vb+w.normalized()*8+U*(12+6*sin(3*b))
		var ta:=va+v.normalized()*14+U*(42+9*sin(5*a))
		var tb:=vb+w.normalized()*14+U*(42+9*sin(5*b))
		k.quad(va,vb,lowb,lowa,Color("#c59375"),-v)
		k.quad(lowa,lowb,tb,ta,Color("#c69c88"),-v)
		var ka:=va+v*.30+U*111;var kb:=vb+w*.30+U*111
		k.quad(ta,tb,kb,ka,Color("#b8d0ce"),-v)
		k.tri(ka,kb,c+U*176,Color("#c9dedb"),-U)
	# Two actual dolly-track paths winding around the flats, not racing-lane paint.
	var path:Array=[Vector3(-5,0,18),Vector3(-4,0,-43),Vector3(24,0,-72),Vector3(55,0,-94),Vector3(51,0,-126),Vector3(49,0,-156),Vector3(71,0,-190),Vector3(110,0,-213),Vector3(155,0,-204),Vector3(179,0,-163),Vector3(164,0,-113),Vector3(129,0,-96)]
	for off:float in [-1.25,1.25]:k.path(path,.40,-13.82,IRON,off)
	for i in range(1,path.size()):
		var f:Vector3=path[i-1];var z:Vector3=path[i]
		for j in range(0,8):
			var p:=f.lerp(z,j/8.0);p.y=-13.91
			var side:=f.direction_to(z).cross(U).normalized()*1.9
			k.rod(p-side,p+side,.13,WOOD,6)

static func facade(g,p:Vector3,w:float,h:float,yaw:float,typ:int):
	var k:=Ink.new()
	var col:Color=[SAGE,RED,Color("#d8a161"),Color("#7594a3")][typ%4]
	k.block(Vector3(0,h/2.,0),Vector3(w,h,.80),col)
	# Rise and stepped parapet are on the front; on the BACK they're naked timber.
	for j in 3:
		k.block(Vector3(0,h+1.14+j*1.49,0),Vector3(w*(.98-j*.17),2.36,.86),col)
	k.block(Vector3(0,h*.67,.57),Vector3(w*1.04,.72,.84),EDGE)
	k.block(Vector3(0,h*.92,.57),Vector3(w*1.05,.46,.89),CREAM)
	k.block(Vector3(0,h*.82,.62),Vector3(w*.67,2.45,.46),INK)
	for j in 5:k.block(Vector3(-w*.28+w*.14*j,h*.82,.89),Vector3(w*.054,1.08,.10),CREAM)
	for sx:float in [-1,1]:
		var x:=sx*w*.29
		k.block(Vector3(x,h*.40,.49),Vector3(w*.25,h*.27,.44),EDGE)
		k.block(Vector3(x,h*.40,.73),Vector3(w*.19,h*.21,.12),Color("#435f66"))
		k.block(Vector3(x,h*.40,.83),Vector3(.29,h*.22,.12),CREAM)
		k.block(Vector3(x,h*.40,.85),Vector3(w*.20,.28,.12),CREAM)
		k.rod(Vector3(x,-.5,-.7),Vector3(x,h+3.8,-.7),.31,WOOD,6)
		k.rod(Vector3(x,.18,-h*.42),Vector3(x,h*.73,-.7),.42,EDGE,6)
	k.rod(Vector3(-w*.45,1.4,-.69),Vector3(w*.45,h-.65,-.69),.43,EDGE,5)
	k.rod(Vector3(-w*.45,h*.45,-.68),Vector3(w*.45,h*.45,-.68),.28,EDGE,5)
	var n:=solid(k.flush(g,"WesternFlat"+str(typ)));n.position=p;n.rotation.y=yaw

static func props(k):
	for r:Array in [[-12.,-34.,2.4],[16.,-70.,1.7],[25.,-112.,2.5],[45.,-88.,1.8],[57.,-149.,1.5],[-21.,-52.,2.0]]:
		var b:=Vector3(r[0],-13.95,r[1]);var s:float=r[2]
		k.rod(b,b+U*3.9*s,.74*s,SAGE,8,.58*s)
		for j:float in [-1,1]:
			var a:=b+U*(1.55+.27*j)*s;var t:=a+X*j*1.2*s
			k.rod(a,t,.34*s,SAGE,8);k.rod(t,t+U*(1.20+.33*j)*s,.35*s,SAGE,8,.26*s)
	# The fake lunar set is a sloped platform on wooden risers, with large
	# punched-out craters, foil landing legs, and stars visibly held on wires.
	var center:=Vector3(121,-13.7,-162)
	k.disc(center,60,58,.26,MOON,Color("#817e97"),64)
	for data:Array in [[-21.,-19.,8.,5.],[20.,4.,11.,6.],[4.,30.,5.,4.],[31.,-21.,6.,5.],[-40.,10.,5.,4.],[-16.,-32.,4.,3.]]:
		var p:=center+Vector3(data[0],.12,data[1]);var rx:float=data[2];var rz:float=data[3]
		k.disc(p,rx*.86,rz*.85,.08,Color("#89869f"),INDIGO,14)
		for i in 14:
			var a:=Vector3(cos(TAU*i/14.),0,sin(TAU*i/14.));var b:=Vector3(cos(TAU*(i+1)/14.),0,sin(TAU*(i+1)/14.))
			var ra:=a*Vector3(rx,0,rz);var rb:=b*Vector3(rx,0,rz)
			k.quad(p+ra*1.14,p+rb*1.14,p+rb+U*.65,p+ra+U*.65,Color("#c7bfd0"),U)
			k.quad(p+ra+U*.65,p+rb+U*.65,p+rb*.78,p+ra*.78,Color("#9691aa"),U)
	# Rear-projection screen with visible side/bottom edge, lens stand and seams.
	var root:=Vector3(124,-13.75,-226)
	k.block(root+U*21,Vector3(123,43,1.),SCREEN)
	for j in 37:
		var xx:=fmod(j*17.39,113.)-56.5;var yy:=5.+fmod(j*7.7,34.)
		star(k,root+Vector3(xx,yy,.53),.25+fmod(j*.37,.68),CREAM)
	for x:float in [-62.,62.]:
		k.rod(root+X*x,root+X*x+U*48,.72,WOOD,8)
		k.rod(root+X*x+Z*-8,root+X*x+U*40,.48,EDGE,6)
	k.rod(root+Vector3(-63,43,0),root+Vector3(63,43,0),.61,EDGE,8)
	var lander:=Vector3(122,-13.6,-165)
	k.rod(lander+U*3.4,lander+U*5.8,4.,YELLOW,8,3.3)
	k.rod(lander+U*5.8,lander+U*8.1,3.,CREAM,8,1.8)
	for j in 4:
		var d:=Vector3(cos(j*PI*.5+.5),0,sin(j*PI*.5+.5))
		k.rod(lander+d*2.2+U*4.2,lander+d*6+U*.39,.30,IRON,7)
		k.rod(lander+d*6+U*.17,lander+d*6+U*.39,1.1,EDGE,8)
	k.rod(lander+U*7.5,lander+U*13,.14,IRON,7)
	var flag:=lander+U*12.6
	k.quad(flag,flag+X*4.55,flag+X*4.55-U*2.5,flag-U*2.5,YELLOW,Z)
	for r:Array in [[113.,-204.,29.,3.5],[172.,-191.,26.,2.8],[177.,-140.,23.,3.15]]:
		var p:=Vector3(r[0],r[2],r[1]);star(k,p,r[3],CREAM)
		# These are practical star flats: terminate the wire at a proper
		# scenery boom with a rear-lot foot, rather than loose ends in sky.
		var top:=p+U*17.
		var foot:=Vector3(p.x,-14.08,-227.5) if p.x<146. else Vector3(194.,-14.08,p.z)
		var mast:=Vector3(foot.x,top.y,foot.z)
		k.rod(p+U*(r[3]-.2),top,.14,IRON,7)
		k.rod(top,mast,.42,IRON,8)
		k.rod(foot,mast,.58,IRON,8)
		k.rod(mast-U*5.2,mast.lerp(top,.32),.26,EDGE,7)
		k.rod(foot-U*.04,foot+U*.42,1.33,WOOD,8)

static func practical(g):
	var base:Vector3=g.WALL;var half:float=g.HALF
	var low:float=g.STUNT_LOW;var high:float=g.STUNT_TOP
	var k:=Ink.new()
	for side:float in [-1,1]:
		var x:=side*(half+1.45)
		k.block(Vector3(x,(high+low)*.5,0),Vector3(2.9,high-low,.95),RED)
		k.block(Vector3(side*(half+.41),(high+low)*.5,.6),Vector3(.78,high-low+1.1,.47),EDGE)
		k.rod(Vector3(x,-21.95,0),Vector3(x,high+1.7,0),.62,WOOD,8)
		k.rod(Vector3(x,-21.95,-4.0),Vector3(x,high-2.,-.45),.49,WOOD,7)
	k.block(Vector3(0,high+1.5,0),Vector3(2*half+6.25,3.3,.97),RED)
	k.block(Vector3(0,high+1.55,.64),Vector3(2*half+5.75,1.75,.45),INK)
	for j in 8:
		var x:float=-half-2.+j*3.1
		k.quad(Vector3(x,high+.92,.89),Vector3(x+1.,high+.92,.89),Vector3(x+2.1,high+2.18,.89),Vector3(x+1.1,high+2.18,.89),YELLOW,Z)
	var frame:=solid(k.flush(g,"PermanentStuntFacade"));frame.position=base
	for side:float in [-1,1]:
		var t:=Ink.new()
		var center:float=-side*half*.5
		var mid:=Vector3(center,(high+low)*.5,0)
		t.block(mid,Vector3(half-.03,high-low,.75),Color("#cba47b"))
		# Painted half-stars align only when the balsa door is intact.
		var seam:float=-side*half
		var inner:=Vector3(seam,1.6,.39)
		var outer:=Vector3(seam+side*5.1,2.8,.39)
		t.tri(inner+U*6,inner+U*1.25,inner+side*X*1.47+U*1.5,YELLOW,Z)
		t.quad(inner+U*1.25,inner-U*3.15,inner+side*X*2.74-U*4.30,inner+side*X*2.1-U*.76,YELLOW,Z)
		t.tri(outer,inner+side*X*2.1-U*.76,inner+U*1.25,YELLOW,Z)
		for j in 4:
			var y:float=low+2.6+j*7.2
			t.block(Vector3(center,y,-.44),Vector3(half-.2,.47,.46),WOOD)
		for j in 6:
			var x:=seam+side*(.8+j*1.37)
			ribbon(t,Vector3(x,low+.3,.40),Vector3(x+.11,low+2.87,.40),.055,WOOD)
			ribbon(t,Vector3(x,high-3.7,.40),Vector3(x-.18,high-.25,.40),.064,WOOD)
		var leaf:=solid(t.flush(g,"LeftBreakaway" if side<0 else "RightBreakaway"));leaf.position=base+X*side*half;g.leaves.append(leaf)

static func decorate(g):
	var k:=Ink.new();closed_lot(k);props(k)
	# Rig sockets and outriggers make the grips part of the set, not
	# interchangeable floating bars. Their columns sit outside both routes.
	var n:=0
	for row:Array in g.BOARD+g.SERVICE+g.STUNT+g.RESCUE+g.WRAP:
		var p:Vector3=row[1];var side:float=-1. if n%2==0 else 1.
		var high:=p+U*(13.+n%3*1.5)
		var stand_x:=p.x+side*23.
		if p.z< -107.:stand_x=32. if p.x<78. else (187. if p.x>=104. else 114.)
		var reach:=stand_x-p.x
		# Catchable props have real openings. Put the hanging wire at a
		# real hinge, film magazine, clamp shoulder, dolly axle or rim.
		var socket:=Vector3(0,2.22,0)
		match row[2]:
			"slate":socket=Vector3(-3.94,1.44,0)
			"camera":socket=Vector3(-1.86,3.0,.15)
			"clamp":socket=Vector3(-2.55,2.37,0)
			"dish":socket=Vector3(1.53,2.49,.96)
		k.rod(p+socket,high,.17,IRON,6)
		k.rod(high,high+X*reach,.40,IRON,8)
		k.rod(high+X*reach,high+X*reach-U*(high.y+13.7),.56,IRON,8)
		k.rod(high+X*(reach-signf(reach)*6.),high+X*reach-U*5,.27,IRON,7)
		n+=1
	solid(k.flush(g,"BacklotTerrainAndMoonStage"),"StudioSurfaces")
	for d:Array in [[-16.,-33.,18.,19.,1.75,0],[21.,-45.,16.,16.,-1.33,1],[-5.,-76.,20.,20.,1.05,2],[15.,-99.,18.,15.,.67,3],[47.,-113.,14.,18.,.34,1],[35.,-146.,23.,23.,1.36,0],[37.,-170.,19.,16.,1.91,3],[60.,-194.,20.,19.,2.44,2]]:
		facade(g,Vector3(d[0],-13.81,d[1]),d[2],d[3],d[4],d[5])
	practical(g)

static func moon_pedestal(g,at:Vector3):
	var k:=Ink.new();var deck:=at-U*4.25;var f:=Vector3(at.x,-13.7,at.z)
	# The wrap roll waits in the trophy cup of the lunar camera tripod.
	for j in 3:
		var d:=Vector3(cos(TAU*j/3.),0,sin(TAU*j/3.))
		k.rod(f+d*5.8+U*.10,deck+d*1.23-U*2.1,.49,IRON,8)
		k.rod(f+d*5.8, f+d*5.8+U*.28,1.36,YELLOW,10)
	k.rod(deck-U*2.2,deck-U*.23,1.68,IRON,14,3.65)
	k.rod(deck-U*.25,deck,3.65,CREAM,14)
	var n:=solid(k.flush(g,"LunarCameraTripod"),"SolidTripod","finish_pad")
	n.get_node("SolidTripod").add_to_group("break_floor")
