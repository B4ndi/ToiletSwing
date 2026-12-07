extends RefCounted
## Continuous three-pocket poured concrete; paint shares the same vertex mesh,
## not a floating/depth-fighting decal or a stand-in plane. All fixed solid art
## exposes its true triangles to rider-only impact, including the vault.
const Brush:=preload("res://expansion/PinMuseumScenery.gd")
const L:=1<<8
const INK:=Color("#344750")
const PINE:=Color("#2c6f69")
const MINT:=Color("#75b9a3")
const IVORY:=Color("#f6e1b2")
const OAT:=Color("#cec2a0")
const MAPLE:=Color("#c28e5a")
const IRON:=Color("#58717b")
const ORANGE:=Color("#e87947")
const RED:=Color("#a84d39")
const BLACK:=Color("#333b41")
const BLUE:=Color("#89b4bf")
const CTR:=Vector3(85,0,-87)
const RX:=157.
const RZ:=156.
const ROOF:=47.
const FORMS:={
	"GateDeck":"board","CheckerTruck":"truck","DeepEndWheel":"wheel","PoolBushing":"bush","SpineCradle":"cradle",
	"JudgeClock":"clock","HelmetCage":"helmet","WarmUpTruck":"truck","BannerHoop":"hoop","DropTruck":"drop","HipReceiver":"receiver","CutbackTruck":"truck",
	"PoolLadder":"hoop","CopingElbow":"elbow","VertWheel":"wheel","GripTapeRoll":"roll","VertDeck":"board",
	"RafterTruck":"truck","ScoreClock":"clock","HalfpipeBushing":"bush","PodiumDeck":"board"}
const LOBES:=[
	Vector4(37,-43,63,49),Vector4(125,-40,68,49),
	Vector4(135,-104,63,58),Vector4(100,-165,62,49)
]

static func contact(m:MeshInstance3D,layer:int,group:String)->StaticBody3D:
	var b:=StaticBody3D.new();b.name="PhysicalSurface";b.add_to_group(group)
	b.collision_layer=layer;b.collision_mask=0;m.add_child(b)
	var c:=CollisionShape3D.new();var mesh:=m.mesh.create_trimesh_shape()
	mesh.backface_collision=true;c.shape=mesh;b.add_child(c)
	return b

static func height(p:Vector3)->float:
	# Smooth-min distance over unequal pockets opens the throats between bowls;
	# the coping rises around the perimeter, not in overlapping bowl pieces.
	var nearest:=INF
	var shoulder:=INF
	for q:Vector4 in LOBES:
		var d:=Vector2((p.x-q.x)/q.z,(p.z-q.y)/q.w).length()
		if d<nearest:shoulder=nearest;nearest=d
		elif d<shoulder:shoulder=d
	var softness:=.26
	var blend:=maxf(0.,softness-absf(shoulder-nearest))/softness
	var s:=nearest-blend*blend*.25*softness
	var rim:=smoothstep(.53,1.09,s)
	return -16.5+16.7*rim*rim+1.1*sin(p.x*.025)*cos(p.z*.023)*(1.-rim)

static func floor_point(s:int,ring:int)->Vector3:
	var t:=TAU*s/104.;var r:=ring/54.
	var p:=CTR+Vector3(RX*r*cos(t),0,RZ*r*sin(t));p.y=height(p)
	return p

static func concrete(g):
	var k:=Brush.new()
	for j in 104:
		for n in 54:
			var a:=floor_point(j,n);var b:=floor_point(j+1,n)
			var c:=floor_point(j+1,n+1);var d:=floor_point(j,n+1)
			var avg:=(a+b+c+d)*.25
			var h:=avg.y;var tint:=OAT
			if h< -13.3:tint=Color("#b4b6a2")
			elif h< -6.0:tint=Color("#c2bfa9")
			elif h< -3.2:tint=Color("#8db9ae")
			elif h< -1.45:tint=Color("#79a9a1")
			elif h< -.35:tint=Color("#c9c2a6")
			else:tint=Color("#d3c5a4")
			# Painted quarter-pool checker rhythm near the top of the transition.
			if h>=-1.6 and h<=-.3 and (j<29 or j>58) and (j/2)%2==0:tint=INK
			var gain:=.013*(1.+sin(j*.78+n*.73))
			k.tri(a,b,c,tint.lightened(gain),Vector3.UP)
			k.tri(a,c,d,tint.lightened(gain*.4),Vector3.UP)
	var m:=k.flush(g,"PouredLinkedBowls");contact(m,L,"break_floor")
	var surface:=ShaderMaterial.new();surface.shader=preload("res://expansion/SkateBowlConcrete.gdshader");m.material_override=surface

static func capsule(k,p:Vector3,u:Vector3,shade:Color):
	# Large painted circle or a hanging scoring disk.
	k.rod(p-u*.31,p+u*.31,3.44,shade,16)

static func vault(g):
	var k:=Brush.new();var trim:=Brush.new();var roof:=Brush.new()
	var beams:=Brush.new();var ledge:=.2
	var faces:=80
	for j in faces:
		var a:=TAU*j/faces;var b:=TAU*(j+1)/faces
		var u:=Vector3(RX*cos(a),0,RZ*sin(a));var v:=Vector3(RX*cos(b),0,RZ*sin(b))
		var p:=CTR+u;var q:=CTR+v
		var wallcol:=Color("#97ab9d") if j%16<10 else Color("#a1b8ac")
		k.quad(p+Vector3.UP*ledge,q+Vector3.UP*ledge,q+Vector3.UP*4.5,p+Vector3.UP*4.5,PINE,-u)
		k.quad(p+Vector3.UP*4.5,q+Vector3.UP*4.5,q+Vector3.UP*5.3,p+Vector3.UP*5.3,IVORY,-u)
		k.quad(p+Vector3.UP*5.3,q+Vector3.UP*5.3,q+Vector3.UP*18.,p+Vector3.UP*18.,wallcol,-u)
		k.quad(p+Vector3.UP*18.,q+Vector3.UP*18.,q+Vector3.UP*31.,p+Vector3.UP*31.,Color("#bcd6cf") if j%11<8 else wallcol,-u)
		k.quad(p+Vector3.UP*31.,q+Vector3.UP*31.,q+Vector3.UP*ROOF,p+Vector3.UP*ROOF,wallcol,-u)
		if j%4==0:
			trim.rod(p+Vector3.UP*.35,p+Vector3.UP*ROOF,.47,IRON,7)
		roof.tri(CTR+Vector3.UP*ROOF,p+Vector3.UP*ROOF,q+Vector3.UP*ROOF,Color("#d3cbb5") if (j+2)%10>4 else Color("#e6ddbc"),Vector3.DOWN)
	# Spaced bowed laminated joists with diagonal knee-bracing. Horizontal
	# geometry ends at actual inside wall intersections rather than open air.
	for iz in range(-210,63,26):
		var dist:=((iz-CTR.z)/RZ)
		if absf(dist)>=1.:continue
		var dx:=RX*sqrt(1.-dist*dist)
		var left:=Vector3(CTR.x-dx+1.,ROOF-3.3,iz);var right:=Vector3(CTR.x+dx-1.,ROOF-3.3,iz)
		beams.block((left+right)*.5,Vector3(2.*dx-1.8,1.1,1.55),MAPLE)
		for q:float in [-1.,1.]:
			var tip:=Vector3(CTR.x+q*(dx-.8),ROOF-10.9,iz)
			beams.rod(tip,tip+Vector3(-q*8.2,7.6,0),.46,MAPLE,7)
			beams.rod(tip+Vector3(0,7.1,0),tip+Vector3(0,10.8,0),.41,IRON,7)
		# Light strips are inset, not independently floating.
		for w:float in [-.64,0.,.64]:
			beams.block(Vector3(CTR.x+w*dx,ROOF-3.94,iz),Vector3(minf(15.,dx*.29),.20,1.17),IVORY)
	contact(k.flush(g,"EllipticArenaWalls"),L,"break_floor")
	contact(roof.flush(g,"DaylightCeiling"),L,"break_floor")
	contact(trim.flush(g,"WallPiers"),L,"break_floor")
	contact(beams.flush(g,"LaminatedRoofTrusses"),L,"break_floor")

static func ring(k,c:Vector3,a:Vector3,b:Vector3,w:float,col:Color,sides:=14):
	for i in sides:
		var t:=i*TAU/sides;var j:=(i+1)*TAU/sides
		k.rod(c+a*cos(t)+b*sin(t),c+a*cos(j)+b*sin(j),w,col,7)

static func truck(k,low:bool):
	# Actual skatable axle with cast hanger flares, four conical bushings
	# and two urethane wheels. The open centre and wheel gaps stay open.
	k.rod(Vector3(-4.65,0,0),Vector3(4.65,0,0),.55,IRON,10)
	k.rod(Vector3(-2.72,.04,0),Vector3(2.72,.04,0),1.08,ORANGE if low else PINE,10)
	k.rod(Vector3(0,.45,0),Vector3(0,1.72,-.38),1.06,INK,9,.78)
	k.block(Vector3(0,1.95,-.46),Vector3(4.2,.47,2.9),MAPLE)
	for sign_:float in [-1.,1.]:
		k.rod(Vector3(sign_*3.17,0,0),Vector3(sign_*4.44,0,0),1.74,IVORY,13)
		k.rod(Vector3(sign_*4.44,0,0),Vector3(sign_*4.63,0,0),1.47,ORANGE if low else MINT,13)
		k.rod(Vector3(sign_*4.64,0,0),Vector3(sign_*4.81,0,0),.61,BLACK,10)

static func board(k,i:int):
	var xy:=[Vector2(-5.5,-.95),Vector2(-4.66,-1.95),Vector2(3.92,-1.97),Vector2(5.35,-1.28),Vector2(5.81,0),Vector2(5.32,1.28),Vector2(3.87,1.96),Vector2(-4.68,1.96),Vector2(-5.50,.94)]
	for n in xy.size():
		var p:Vector2=xy[n];var q:Vector2=xy[(n+1)%xy.size()]
		var a:=Vector3(p.x,maxf(0,absf(p.x)-3.6)*.36,p.y);var b:=Vector3(q.x,maxf(0,absf(q.x)-3.6)*.36,q.y)
		k.tri(Vector3(0,.16,0),a,b,BLACK,Vector3.UP)
		k.tri(Vector3(0,-.42,0),a-Vector3.UP*.53,b-Vector3.UP*.53,ORANGE if n%3 else IVORY,Vector3.DOWN)
		k.quad(a,b,b-Vector3.UP*.53,a-Vector3.UP*.53,MAPLE,a+b)
	for xp:float in [-3.32,3.32]:
		k.rod(Vector3(xp,-.61,-2.),Vector3(xp,-.61,2.),.34,INK,9)
		for sign_:float in [-1,1]:
			k.rod(Vector3(xp,-.61,sign_*1.47),Vector3(xp,-.61,sign_*2.13),.83,IVORY if i%2 else MINT,10)

static func fitting(g,row:Array,i:int)->MeshInstance3D:
	var k:=Brush.new();var pos:Vector3=row[1];var id:=String(row[0])
	match FORMS[id]:
		"truck","drop":truck(k,id=="DropTruck")
		"board":board(k,i)
		"bush":
			k.rod(Vector3(0,-2.25,0),Vector3(0,2.12,0),.9,IRON,9)
			k.rod(Vector3(0,-1.78,0),Vector3(0,-.3,0),2.59,ORANGE,12,2.11)
			k.rod(Vector3(0,-.25,0),Vector3(0,.18,0),2.77,IVORY,12)
			k.rod(Vector3(0,.21,0),Vector3(0,1.71,0),2.38,PINE,12,1.63)
			k.rod(Vector3(0,1.66,0),Vector3(0,2.1,0),2.,IRON,9)
		"wheel","roll":
			# Wheel and its central bearing have a genuine through bore.
			for j in 16:
				var t:=TAU*j/16;var q:=TAU*(j+1)/16
				var a:=Vector3(cos(t),sin(t),0);var b:=Vector3(cos(q),sin(q),0)
				var r:=3.32 if FORMS[id]=="wheel" else 2.95
				var h:=1.33 if FORMS[id]=="wheel" else 2.53
				k.quad(a*r+Vector3.BACK*h,b*r+Vector3.BACK*h,b*1.04+Vector3.BACK*h,a*1.04+Vector3.BACK*h,IVORY if j%4 else ORANGE,Vector3.BACK)
				k.quad(a*r-Vector3.BACK*h,b*r-Vector3.BACK*h,b*1.04-Vector3.BACK*h,a*1.04-Vector3.BACK*h,MAPLE,Vector3.FORWARD)
				k.quad(a*r-Vector3.BACK*h,b*r-Vector3.BACK*h,b*r+Vector3.BACK*h,a*r+Vector3.BACK*h,BLACK if FORMS[id]=="roll" else MINT,a+b)
				k.quad(a*1.04-Vector3.BACK*h,b*1.04-Vector3.BACK*h,b*1.04+Vector3.BACK*h,a*1.04+Vector3.BACK*h,IRON,-a-b)
		"clock":
			var front:=Vector3.BACK*1.02
			k.rod(Vector3.FORWARD*.87,front,3.89,INK,16)
			k.rod(front,front+Vector3.BACK*.13,3.39,IVORY,16)
			for j in 12:
				var v:=Vector3(sin(TAU*j/12),cos(TAU*j/12),0)
				k.rod(front+v*2.6+Vector3.BACK*.15,front+v*3.03+Vector3.BACK*.15,.15,BLACK,5)
			k.rod(front+Vector3.BACK*.22,front+Vector3(1.97,1.15,.22),.18,ORANGE,6)
			k.rod(front+Vector3.BACK*.26,front+Vector3(-1.15,1.03,.26),.21,INK,6)
		"helmet":
			var last:=Vector3(-3.7,0,0)
			for n in 12:
				var a:=PI*(n+1)/12
				var v:=Vector3(-3.7*cos(a),3.58*sin(a),.05)
				k.rod(last,v,.70,PINE,7);last=v
			k.rod(Vector3(-3.7,0,0),Vector3(3.7,0,0),.63,IVORY,8)
			for z:float in [-.86,.86]:
				k.rod(Vector3(-3.58,.3,z),Vector3(0,-2.52,z),.42,ORANGE,7)
				k.rod(Vector3(0,-2.52,z),Vector3(3.58,.3,z),.42,ORANGE,7)
		"elbow","cradle":
			var pts:=[Vector3(-4.2,1.9,0),Vector3(-3.8,.3,0),Vector3(-2.15,-1.1,0),Vector3(0,-1.45,0),Vector3(2.23,-1.07,0),Vector3(3.78,.22,0),Vector3(4.2,1.87,0)]
			for n in pts.size()-1:
				k.rod(pts[n],pts[n+1],.91,IRON if n not in [0,5] else IVORY,10)
			if FORMS[id]=="cradle":k.rod(Vector3(-4.07,.84,-.34),Vector3(4.07,.84,-.34),.63,PINE,7)
		_: # open pool ladder/striped receiver hoop
			ring(k,Vector3.ZERO,Vector3(4.0,0,0),Vector3(0,2.93,0),.76,ORANGE if FORMS[id]=="receiver" else PINE)
			if FORMS[id]=="receiver":
				for sign_:float in [-1.,1.]:k.rod(Vector3(sign_*2.7,-2.,0),Vector3(sign_*3.5,-1.3,0),.84,IVORY,8)
	var m:MeshInstance3D=k.flush(g,id);m.position=pos;contact(m,1,"fixture");return m

static func hardware(g):
	var t:=Brush.new();var idx:=0
	for row:Array in g.ENTRY+g.HIGH+g.LOW+g.HOME:
		var grip:=fitting(g,row,idx);var p:Vector3=row[1];var tag:String=FORMS[String(row[0])]
		if idx==0:g.mark_first_beam(grip)
		# Feet actually touch the prop. Wheels and hoops hang by the outer rim;
		# boards are cradled by their two upturned tips, not invisible centre.
		var feet:Array[Vector3]=[Vector3(0,2.,-.42)]
		if tag in ["wheel","roll","clock"]:feet=[Vector3(0,3.24,0)]
		elif tag in ["board"]:feet=[Vector3(-4.4,.31,0),Vector3(4.4,.36,0)]
		elif tag in ["hoop","receiver","helmet"]:feet=[Vector3(0,2.94 if tag!="helmet" else 3.56,0)]
		elif tag in ["cradle","elbow"]:feet=[Vector3(-4.17,1.9,0),Vector3(4.17,1.9,0)]
		var sleeve:=p+Vector3.UP*(8.4 if feet.size()>1 else 4.9)
		for f in feet:t.rod(p+f,sleeve,.19,IRON,7)
		t.rod(sleeve,sleeve+Vector3.UP*.65,.34,INK,7)
		t.rod(sleeve+Vector3.UP*.63,Vector3(sleeve.x,ROOF-.03,sleeve.z),.19,IRON,7)
		t.rod(Vector3(sleeve.x,ROOF-.43,sleeve.z),Vector3(sleeve.x,ROOF,sleeve.z),.78,MAPLE,8)
		idx+=1
	contact(t.flush(g,"ActualSuspensionEyes"),L,"break_floor")

static func hip_entry(v:Vector3)->Vector3:
	# The plywood nose rises into a double-curved hip where a low rider
	# arrives. Higher on the bank it blends into the long crossfall.
	v.y-=.76*(1.-smoothstep(100.35,102.,v.x))
	return v

static func bank(g):
	var k:=Brush.new();var base:Vector3=g.BANK
	# The orange, cross-checked face is also the physics shape. Sides and
	# underside are separately solid: their contact is never a transfer.
	var x:Vector3=g.BANK_X;var z:Vector3=g.BANK_Z;var normal:Vector3=g.BANK_NORMAL
	var len:=20.;var wid:=6.2
	var boundary:Array[Vector3]=[]
	for i in 81:
		var f:=float(i)/80.;var u:=lerpf(-len,len,f)
		var w:=wid*(.6+.4*pow(maxf(sin(f*PI),0.),.63))
		boundary.append(hip_entry(base+x*u-z*w))
	for i in range(80,-1,-1):
		var f:=float(i)/80.;var u:=lerpf(-len,len,f)
		var w:=wid*(.6+.4*pow(maxf(sin(f*PI),0.),.63))
		boundary.append(hip_entry(base+x*u+z*w))
	for i in 80:
		for j in 5:
			var aa:Vector3=boundary[i];var bb:Vector3=boundary[i+1]
			var cc:Vector3=boundary[160-i];var dd:Vector3=boundary[161-i]
			var a:=aa.lerp(dd,j/5.);var b:=bb.lerp(cc,j/5.)
			var c:=bb.lerp(cc,(j+1)/5.);var d:=aa.lerp(dd,(j+1)/5.)
			var color:=ORANGE if j>0 else (IVORY if (i/10)%2 else BLACK)
			if j==4:color=IVORY
			if (i in [18,19,20,48,49,50] and j==2) or (i in [20,21,22,50,51,52] and j==1):color=IVORY
			k.quad(a,b,c,d,color,normal)
	var m:=k.flush(g,"CheckerPaintedHip");contact(m,L,"skate_hip")
	k=Brush.new()
	# Bent plywood ribs flare out to the actual bowl underfloor. The ends
	# are quarter-pipes instead of vertical end faces like a shipping crate.
	for i in boundary.size():
		var a:Vector3=boundary[i];var b:Vector3=boundary[(i+1)%boundary.size()]
		var edge:Vector3=(a-base)*Vector3(1,0,1);var next_edge:Vector3=(b-base)*Vector3(1,0,1)
		var da:=Vector3(edge.x*.66,0,edge.z*2.9).normalized()
		var db:=Vector3(next_edge.x*.66,0,next_edge.z*2.9).normalized()
		var l:=8. if i in [80,161] else 7.4
		var foot_a:=a+da*l;var foot_b:=b+db*l
		foot_a.y=height(foot_a)-.35;foot_b.y=height(foot_b)-.35
		var profile:=[Vector2(0.,0.),Vector2(.10,.22),Vector2(.27,.46),Vector2(.54,.73),Vector2(.8,.92),Vector2(1.,1.)]
		for n in profile.size()-1:
			var c0:Vector2=profile[n];var c1:Vector2=profile[n+1]
			var a0:=a.lerp(foot_a,c0.x);a0.y=lerpf(a.y,foot_a.y,c0.y)
			var a1:=a.lerp(foot_a,c1.x);a1.y=lerpf(a.y,foot_a.y,c1.y)
			var b0:=b.lerp(foot_b,c0.x);b0.y=lerpf(b.y,foot_b.y,c0.y)
			var b1:=b.lerp(foot_b,c1.x);b1.y=lerpf(b.y,foot_b.y,c1.y)
			var panel:=Color("#c58f63") if (i/10)%2==0 else Color("#d0a172")
			if n==0:panel=PINE
			k.quad(a0,b0,b1,a1,panel,(da+db)*.5+Vector3.UP*.6)
	var side:=k.flush(g,"HipSidewalls");contact(side,L,"break_floor")
	# The indicator flag hinges on a narrow peg, outside the usable orange face.
	var peg:=base+x*(len+.82)+z*(wid-1.42)
	k=Brush.new();k.rod(Vector3(peg.x,height(peg)-.3,peg.z),peg+Vector3.UP*1.75,.25,INK,7)
	contact(k.flush(g,"HipPennantPin"),L,"break_floor")
	k=Brush.new();k.tri(Vector3.ZERO,Vector3.UP*2.2,Vector3(1.8,1.42,0),PINE,Vector3.FORWARD)
	g.vane=k.flush(g,"HipFlag");g.vane.position=peg+Vector3.UP*1.75
	contact(g.vane,L,"break_floor")

static func stands(g):
	var k:=Brush.new()
	for j in 26:
		var t:=TAU*j/26.;var f:=Vector3(cos(t),0,sin(t));var r:=f.cross(Vector3.UP)
		var frame:=Basis(r,Vector3.UP,-f);var p:=CTR+Vector3(cos(t)*RX*.88,0,sin(t)*RZ*.88)
		p.y=height(p)
		for i in 3:
			var foot:=p+f*(1.9*i);var seat:=foot+Vector3.UP*(.98+i*.76)
			k.block(seat,Vector3(10.4,.44,1.28),MAPLE,frame)
			for s:float in [-1.,1.]:
				var leg:=seat+r*s*3.6
				k.rod(Vector3(leg.x,height(leg)-.22,leg.z),leg-Vector3.UP*.22,.21,IRON,6)
	contact(k.flush(g,"RakedGrandstandBenches"),L,"break_floor")
	# A large circular clubhouse badge fixed to the near wall, with inset
	# wheel and crossed deck silhouettes rather than floating brand text.
	var t:=-.41;var n:=Vector3(cos(t),0,sin(t));var p:=CTR+Vector3(RX*cos(t),17,RZ*sin(t))
	var tangent:=n.cross(Vector3.UP).normalized()
	k=Brush.new();k.rod(p-n*.72,p-n*.05,9.35,INK,24)
	ring(k,p-n*.78,tangent*8.,Vector3.UP*8.,.39,IVORY,24)
	for i in 2:
		var dir:Vector3=(tangent+Vector3.UP*(-.67 if i else .67)).normalized()
		k.rod(p-n*(1.02+i*.27)-dir*5.6,p-n*(1.02+i*.27)+dir*5.6,.74,MINT if i else ORANGE,8)
	contact(k.flush(g,"CloverClubWallBadge"),L,"break_floor")

static func wall_graphics(g):
	var k:=Brush.new()
	for i in 4:
		var theta:float=[-1.65,-.12,1.43,2.80][i]
		var n:=Vector3(cos(theta),0,sin(theta)).normalized()
		var toward:=-n;var right:=Vector3.UP.cross(toward)
		var basis:=Basis(right,Vector3.UP,toward)
		var p:=CTR+Vector3(RX*cos(theta),19.,RZ*sin(theta))-n*1.66
		var width:=30.
		# A framed, flush-backed enamel sponsor board on the arena wall, not
		# a billboard facing the player. The mounting blocks bridge the shell.
		for q:float in [-.36,.36]:
			k.block(p+right*(width*q)+n*.86,Vector3(2.4,6.0,1.88),IRON,basis)
		k.block(p,Vector3(width,13.,.59),INK,basis)
		k.block(p+Vector3.UP*5.62+toward*.32,Vector3(width-.9,.97,.09),ORANGE,basis)
		k.block(p-Vector3.UP*5.62+toward*.32,Vector3(width-.9,.97,.09),MINT,basis)
		for j in 6:
			var patch:=p-right*(width*.45-j*1.56)-Vector3.UP*3.99+toward*.32
			k.block(patch,Vector3(.92,.65,.11),IVORY if j%2 else ORANGE,basis)
		var nameplate:=Label3D.new();nameplate.name="ClubSign"+str(i+1)
		nameplate.text=["CLOVER  CLUB","DEEP  END","ROLL  CALL","BOWL  03"][i]
		nameplate.font_size=72;nameplate.pixel_size=.039;nameplate.outline_size=0
		nameplate.modulate=IVORY;nameplate.position=p+toward*.355+Vector3.UP*.65
		nameplate.basis=basis;g.add_child(nameplate)
	contact(k.flush(g,"ArenaEnamelSigns"),L,"break_floor")

static func podium(g):
	var k:=Brush.new();var finish:Vector3=g.goal-Vector3.UP*4.16
	k.disc(finish,4.65,4.65,1.02,IVORY,PINE,20)
	k.rod(Vector3(finish.x,height(finish)-.3,finish.z),finish-Vector3.UP*1.02,2.64,IRON,12,2.28)
	k.ring(finish+Vector3.UP*.018,3.96,3.96,.44,ORANGE,20)
	var m:=k.flush(g,"WinnersWheel");contact(m,1,"finish_pad").add_to_group("break_floor")

static func build(g):
	concrete(g);vault(g);hardware(g);bank(g);stands(g);wall_graphics(g)
