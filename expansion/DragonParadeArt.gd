extends RefCounted
## Enclosed, crooked night street. The brush batches low-poly triangles.
## Every opaque play-space mesh below is used as its own solid surface.
const Ink:=preload("res://expansion/PinMuseumScenery.gd")
const STONE:=Color("#72728c")
const BASE:=Color("#414969")
const COBBLE:=Color("#6f7289")
const SKY:=Color("#28335a")
const NIGHT:=Color("#303957")
const WOOD:=Color("#734d63")
const INK:=Color("#56435e")
const DEEP:=Color("#48526d")
const WIRE:=Color("#7986a9")
const BLUE:=Color("#708bd4")
const TEAL:=Color("#85b4bd")
const INDIGO:=Color("#6e7dc8")
const APRICOT:=Color("#f1c78d")
const GOLD:=Color("#f3b45d")
const PEARL:=Color("#ffe3af")
const RED:=Color("#d85c66")
const FLAME:=Color("#f47a65")
const ROSE:=Color("#d4779f")
const PLUM:=Color("#b779b4")
const FACE:=Color("#eb7277")

# Each slice is z, left wall, right wall, and the shallow crown of the street.
const PLAN:=[
	[30.,-47.,52.,1.],[6.,-48.,55.,3.],[-21.,-46.,66.,8.],[-46.,-37.,80.,20.],
	[-72.,-30.,86.,24.],[-95.,-44.,78.,18.],[-115.,-59.,69.,1.],[-139.,-80.,67.,-13.],
	[-164.,-85.,59.,-19.],[-190.,-78.,59.,-17.],[-216.,-62.,69.,0.],[-242.,-43.,90.,22.],
	[-267.,-37.,91.,25.],[-289.,-56.,81.,11.],[-315.,-69.,65.,-9.],[-342.,-83.,62.,-18.],
	[-367.,-85.,60.,-21.],[-386.,-75.,51.,-22.]]
const ROOF_Y:=60.
const GROUND:=-19.5

static func shell(g,ink,parent:Node3D,name_:String,group:String,at:=Vector3.ZERO,emissive:=false)->MeshInstance3D:
	var m:MeshInstance3D=ink.flush(parent,name_);m.position=at
	if emissive:
		var mat:StandardMaterial3D=m.material_override
		mat.emission_enabled=true;mat.emission=Color("#f8ca8a");mat.emission_energy_multiplier=.10
	var b:=StaticBody3D.new();b.name="Solid";b.collision_layer=1;b.collision_mask=0;b.add_to_group(group);m.add_child(b)
	var c:=CollisionShape3D.new();var s:=m.mesh.create_trimesh_shape();s.backface_collision=true;c.shape=s;b.add_child(c)
	return m

static func support(k,p:Vector3):
	var h:=Vector3(p.x,ROOF_Y,p.z)
	k.rod(p,h-.03*Vector3.UP,.23,WIRE,6)
	k.rod(h-Vector3.UP*1.27,h-Vector3.UP*.40,.51,APRICOT,8)
	k.rod(h-Vector3.UP*.44,h+Vector3.UP*.12,.73,TEAL,8)

static func room(g):
	var k=Ink.new();var last:Array=[]
	for j in PLAN.size():
		var s:Array=PLAN[j];var z:float=s[0];var a:float=s[1];var b:float=s[2];var cx:float=s[3]
		var r:Array[Vector3]=[Vector3(a,GROUND,z),Vector3(a,9.,z),Vector3(a,34.,z),Vector3(a+5,55.,z),Vector3(a+14,ROOF_Y,z),Vector3(b-14,ROOF_Y,z),Vector3(b-5,55.,z),Vector3(b,34.,z),Vector3(b,9.,z),Vector3(b,GROUND,z)]
		if not last.is_empty():
			for i in r.size()-1:
				var color:Color=[STONE,BASE,NIGHT,SKY,SKY,SKY,NIGHT,BASE,STONE][i]
				k.quad(last[i],last[i+1],r[i+1],r[i],color,Vector3(cx,17.,z)-(r[i]+r[i+1])*.5)
			# Asphalt/cobbled bands meet edge-to-edge around the curved center.
			var foot:float=PLAN[j-1][3];var q:float=PLAN[j-1][0]
			var edges:=[Vector3(a,GROUND,z),Vector3(cx-21,GROUND,z),Vector3(cx+23,GROUND,z),Vector3(b,GROUND,z)]
			var prev:=[last[0],Vector3(foot-21,GROUND,q),Vector3(foot+23,GROUND,q),last[-1]]
			for d in 3:k.quad(prev[d],edges[d],edges[d+1],prev[d+1],COBBLE.lightened(.06 if d!=1 else .0),Vector3.UP)
		if j in [0,PLAN.size()-1]:
			var foot:=Vector3(cx,GROUND,z)
			for i in r.size()-1:k.tri(foot,r[i],r[i+1],NIGHT,Vector3.FORWARD if j==0 else Vector3.BACK)
		last=r
	shell(g,k,g,"WindingNightStreet","break_floor")
	var rafters=Ink.new()
	for s:Array in PLAN:
		var x:float=s[1];var xx:float=s[2];var z:float=s[0]
		var a:=Vector3(x+2.4,45.,z);var aa:=Vector3(x+13.2,ROOF_Y-.34,z)
		var b:=Vector3(xx-2.4,45.,z);var bb:=Vector3(xx-13.2,ROOF_Y-.34,z)
		rafters.rod(a,aa,.52,INDIGO,8)
		rafters.rod(aa,bb,.65,INDIGO,8)
		rafters.rod(bb,b,.52,INDIGO,8)
		for p:Vector3 in [aa,bb]:rafters.rod(p-Vector3.UP*.90,p+Vector3.UP*.42,.77,APRICOT,8)
	shell(g,rafters,g,"RoofBents","break_floor")

static func hoop(k,c:Vector3,x:float,y:float,r:float,col:Color,n:=16):
	for i in n:
		var a:=TAU*i/n;var b:=TAU*(i+1)/n
		k.rod(c+Vector3(x*cos(a),y*sin(a),0),c+Vector3(x*cos(b),y*sin(b),0),r,col,7)

static func lantern(k,kind:String):
	# The fully closed paper is the tap target; ribs are set above it, never coplanar.
	var ty:float=1.0;var rx:float=2.78;var rz:float=2.16;var ly:float=-2.1;var hy:float=2.2
	var bands:Array=[GOLD,APRICOT,FLAME,PEARL];var rings:Array=[.55,.92,1.,.92,.52]
	match kind:
		"wish":rx=3.45;rz=2.45;ly=-2.42;hy=2.32;bands=[Color("#c94866"),RED,FLAME,GOLD]
		"moon":ly=-2.5;hy=2.6;rx=3.15;rz=2.35;bands=[APRICOT,GOLD,PEARL,GOLD];rings=[.38,.86,1.,.86,.39]
		"pagoda":ly=-2.65;hy=2.25;rx=2.56;rz=2.;bands=[BLUE,INDIGO,TEAL,APRICOT];rings=[.96,.87,.71,.64,1.21]
		"plum":ly=-1.95;hy=2.3;rx=3.0;rz=2.07;bands=[ROSE,PLUM,APRICOT,PEARL];rings=[.38,.90,1.,.89,.68]
		"small":ty=.49;rx=2.60;rz=2.26;ly=-2.1;hy=2.25
	for f in rings.size()-1:
		var y:=lerpf(ly,hy,float(f)/4.)*ty;var yy:=lerpf(ly,hy,float(f+1)/4.)*ty
		var a:float=rings[f]*ty;var b:float=rings[f+1]*ty
		for j in 14:
			var u:=TAU*j/14.;var v:=TAU*(j+1)/14.
			var p:=Vector3(rx*cos(u)*a,y,rz*sin(u)*a);var q:=Vector3(rx*cos(v)*a,y,rz*sin(v)*a)
			var pp:=Vector3(rx*cos(u)*b,yy,rz*sin(u)*b);var qq:=Vector3(rx*cos(v)*b,yy,rz*sin(v)*b)
			var tint:Color=bands[f]
			k.quad(p,q,qq,pp,tint.darkened(.115 if j%3==1 else .01),Vector3(p.x+q.x,0,p.z+q.z))
			if j%2==0:
				var step:=Vector3(cos(u),0,sin(u))*.035
				k.rod(p+step,pp+step,.058*ty,APRICOT if kind!="pagoda" else DEEP,5)
	for d:float in [-1.,1.]:
		var y:float=(ly-.22 if d<0 else hy)*ty
		k.rod(Vector3(0,y,0),Vector3(0,y+.25*ty,0),(.83 if d<0 else 1.15)*ty,GOLD if kind!="pagoda" else TEAL,12)
		var end:float=(ly if d<0 else hy)*ty;var taper:float=rings[0 if d<0 else 4]*ty
		for i in 14:
			var a:=TAU*i/14.;var b:=TAU*(i+1)/14.
			k.tri(Vector3(0,end,0),Vector3(rx*cos(a)*taper,end,rz*sin(a)*taper),Vector3(rx*cos(b)*taper,end,rz*sin(b)*taper),APRICOT,Vector3.UP*d)
	var stem:=Vector3(0,hy*ty,0)
	k.rod(stem,stem+Vector3.UP*.55*ty,.32*ty,WOOD,7)
	if kind in ["moon","wish","peach","small"]:
		k.rod(Vector3.DOWN*(absf(ly)*ty+.22),Vector3.DOWN*(absf(ly)*ty+1.44*ty),.26*ty,ROSE if kind=="moon" else RED,7)
		k.rod(Vector3.DOWN*(absf(ly)*ty+1.28*ty),Vector3.DOWN*(absf(ly)*ty+1.59*ty),.36*ty,GOLD,8,.12*ty)

static func fan(k,col:Color):
	var root:=Vector3(0,-2.5,0)
	for side:float in [-1,1]:
		var z:=side*.63
		for i in 10:
			var a:=lerpf(.36,2.78,i*.1);var b:=lerpf(.36,2.78,(i+1)*.1)
			var p:=root+Vector3(5.4*cos(a),5.4*sin(a),z);var q:=root+Vector3(5.4*cos(b),5.4*sin(b),z)
			k.tri(root+Vector3.BACK*z,p,q,col.darkened(.17 if i%2 else .02),Vector3.BACK*side)
			k.rod(p,q,.16,APRICOT,6)
			if i%2==0:k.rod(root+Vector3.BACK*z,p,.11,TEAL,5)
		k.rod(root+Vector3.BACK*z,root+Vector3(0,1,0)+Vector3.BACK*z,.24,APRICOT,7)
	k.rod(Vector3(0,-2.5,-.74),Vector3(0,-2.5,.74),.66,GOLD,10)

static func cloud(k):
	var pts:=[Vector3(-4,-.6,0),Vector3(-3.54,1.1,0),Vector3(-2.2,1.42,0),Vector3(-.9,2.55,0),Vector3(.71,2.07,0),Vector3(1.8,1.28,0),Vector3(3.65,.85,0),Vector3(4.05,-.9,0),Vector3(2.82,-1.45,0),Vector3(-1.,-1.44,0),Vector3(-3.,-1.18,0)]
	for j in pts.size():
		var a:Vector3=pts[j];var b:Vector3=pts[(j+1)%pts.size()]
		k.rod(a,b,.44,APRICOT if j%4==0 else TEAL,8)
	k.rod(Vector3(-2.04,-.3,0),Vector3(1.99,-.3,0),.38,BLUE,8)
	k.rod(Vector3(0,2.38,0),Vector3(0,2.78,0),.41,GOLD,8)

static func grip(g,r:Array,parent:Node3D,at:Vector3)->MeshInstance3D:
	var k=Ink.new()
	match r[2]:
		"fan":fan(k,ROSE if r[0]=="PaintedFan" else TEAL)
		"drum":
			k.rod(Vector3.LEFT*2.3,Vector3.RIGHT*2.3,2.11,RED,16)
			for s:float in [-1,1]:
				k.rod(Vector3.RIGHT*s*2.20,Vector3.RIGHT*s*2.64,2.28,APRICOT,16)
				k.rod(Vector3.RIGHT*s*2.62,Vector3.RIGHT*s*2.76,1.88,PEARL,16)
			k.rod(Vector3(-3,1.7,0),Vector3(3,1.7,0),.35,GOLD,8)
		"cloud":cloud(k)
		"banner","jaw":
			var col:=INDIGO if r[2]=="banner" else GOLD
			hoop(k,Vector3(0,-.6,0),3.2,2.0,.42,col)
			k.rod(Vector3(-4.,1.35,0),Vector3(4.,1.35,0),.43,APRICOT,10)
			for side:float in [-1.,1.]:
				var a:=Vector3(side*3.66,1.33,0);var b:=a+Vector3(side*.52,-3.25,0)
				k.rod(a,b,.19,col,7)
				k.rod(b,b+Vector3.DOWN*.68,.28,ROSE,8,.14)
		_:lantern(k,r[2])
	return shell(g,k,parent,r[0],"fixture",at,true)

static func grip_top(tag:String)->Vector3:
	match tag:
		"fan":return Vector3(0,2.88,-.58)
		"cloud":return Vector3(0,2.77,0)
		"banner","jaw":return Vector3(2.65,1.55,0)
		"drum":return Vector3(0,2.03,0)
		"pagoda":return Vector3(0,2.62,0)
		"plum":return Vector3(0,2.66,0)
		"moon":return Vector3(0,3.1,0)
		"wish":return Vector3(0,2.82,0)
	return Vector3(0,2.61,0)

static func mount_grip(g,row:Array)->MeshInstance3D:
	var m:=grip(g,row,g,row[1]);return m

static func relay(g):
	var frame=Ink.new()
	for pivot:Vector3 in [g.WISH_PIVOT,g.MOON_PIVOT]:
		for d:float in [-1.,1.]:
			var p:=pivot+Vector3(0,0,1.15*d)
			support(frame,p)
			frame.rod(p,p+Vector3.UP*1.33,.48,WOOD,9)
		frame.rod(pivot+Vector3.BACK*1.44,pivot+Vector3.FORWARD*1.44,.52,WIRE,10)
	var h0:Vector3=g.WISH_PIVOT+Vector3.UP*5.85
	var h1:Vector3=g.MOON_PIVOT+Vector3.UP*5.74
	for h:Vector3 in [h0,h1]:
		frame.rod(h-Vector3.UP*5.77,h,.21,GOLD,8)
		for d:float in [-1.,1.]:
			frame.rod(h+Vector3.BACK*(d*1.15)-Vector3.UP*.5,h+Vector3.BACK*(d*1.15)+Vector3.UP*.48,.73,WOOD,10)
	var bight:=h0.lerp(h1,.52)-Vector3.UP*.85
	frame.rod(h0,bight,.21,APRICOT,8);frame.rod(bight,h1,.21,APRICOT,8)
	shell(g,frame,g,"LanternPulleySupports","break_floor")
	g.wish_arm=Node3D.new();g.wish_arm.name="WishHinge";g.add_child(g.wish_arm);g.wish_arm.position=g.WISH_PIVOT
	g.moon_arm=Node3D.new();g.moon_arm.name="MoonHinge";g.add_child(g.moon_arm);g.moon_arm.position=g.MOON_PIVOT
	g.wish=grip(g,g.FORK[0],g.wish_arm,Vector3.DOWN*g.WISH_ARM)
	g.moon=grip(g,g.FORK[1],g.moon_arm,Vector3.DOWN*g.MOON_ARM)
	g.wish.get_node("Solid").set_meta("pivot",g.wish)
	g.moon.get_node("Solid").set_meta("pivot",g.moon)
	for group:Array in [[g.wish_arm,g.wish,g.FORK[0],"ScarletWishSuspension"],[g.moon_arm,g.moon,g.FORK[1],"GoldMoonSuspension"]]:
		var k=Ink.new()
		var tip:Vector3=group[1].position+grip_top(group[2][2])
		k.rod(Vector3.ZERO,tip,.25,GOLD,7)
		k.rod(Vector3.ZERO,Vector3.DOWN*1.22,.73,WOOD,10)
		k.rod(tip+Vector3.UP*.46,tip-Vector3.UP*.12,.43,GOLD,9)
		var line:=shell(g,k,group[0],group[3],"break_floor")
		if group[2][2]=="wish":g.wish_line=line
		else:g.moon_line=line

static func street(g):
	room(g)
	panels(g)
	pennants(g)
	sculpture(g)
	var lines=Ink.new()
	for r:Array in g.ENTRY+g.BANNERS+[g.FORK[2]]+g.FINISH:
		support(lines,r[1]+grip_top(r[2])-Vector3.UP*.10)
	shell(g,lines,g,"ParadeRigging","break_floor")

static func prize_float(g):
	var k=Ink.new()
	var p:Vector3=g.goal
	var foot:=Vector3(p.x,GROUND,p.z)
	# Narrow the upper barrel and keep weight on trestles beneath the lower
	# landing float. Long, low corner approaches don't clip an unseen rim.
	for x:float in [-5.8,5.8]:
		for z:float in [-4.45,4.45]:
			var a:=foot+Vector3(x*1.43,0,z*1.48)
			var b:=foot+Vector3(x,9.65,z)
			k.rod(a,b,.95,WOOD,8)
			k.rod(a-Vector3.UP*.09,a+Vector3.UP*.63,1.34,DEEP,10)
		k.rod(foot+Vector3(x,8.5,-5.28),foot+Vector3(x,8.5,5.58),1.08,WOOD,7)
	k.rod(foot+Vector3.UP*9.44,foot+Vector3.UP*10.7,8.58,TEAL,16)
	k.rod(foot+Vector3.UP*10.48,p-Vector3.UP*8.73,5.95,RED,18,4.32)
	k.rod(p-Vector3.UP*8.90,p-Vector3.UP*6.1,4.32,ROSE,18)
	k.rod(p-Vector3.UP*6.2,p-Vector3.UP*4.78,4.30,GOLD,18,5.4)
	shell(g,k,g,"FinalFloatDrum","break_floor")
	var top=Ink.new()
	top.rod(p-Vector3.UP*4.82,p-Vector3.UP*3.84,5.40,APRICOT,18)
	var deck:=shell(g,top,g,"FloatDrumHead","break_floor")
	deck.get_node("Solid").add_to_group("finish_pad")

static func block_wall(k,mid:Vector3,front:Vector3,along:Vector3,dims:Vector3,col:Color):
	k.block(mid,dims,col,Basis(along,Vector3.UP,front))

static func pitch_roof(k,mid:Vector3,along:Vector3,front:Vector3,w:float,col:Color):
	# Squared ridge with swept corner eaves. Each bay widens as tiles drop.
	var before:Array=[]
	for d:Array in [[-1.3,2.65,w*.39],[.9,1.6,w*.45],[3.4,.05,w*.49],[5.8,-.85,w*.51],[7.35,-.48,w*.54]]:
		var row:Array=[]
		for q in 9:
			var t:=float(q)/8.*2.-1.
			row.append(mid+along*d[2]*t+front*d[0]+Vector3.UP*(d[1]+pow(absf(t),6.)*.68))
		if not before.is_empty():
			for n in row.size()-1:
				k.quad(before[n],before[n+1],row[n+1],row[n],col.lightened(.06 if n%2 else .0),Vector3.UP)
				k.rod(before[n],row[n],.10,col.darkened(.19),5)
		before=row
	k.rod(before.front()+Vector3.DOWN*.17,before.back()+Vector3.DOWN*.17,.25,WOOD,7)
	for t:float in [-.39,.39]:
		var y:=mid+along*t*w+front*.31-Vector3.UP*2.8
		var e:=mid+along*t*w+front*6.1-Vector3.UP*.44
		k.rod(y,e,.24,WOOD,7)

static func market_bay(k,lamp_ink,a:Vector3,b:Vector3,side:float,w:float,height:float,i:int):
	var along:=a.direction_to(b);var front:=Vector3(-along.z,0,along.x)*side
	var base:Vector3=(a+b)*.5+front*2.1
	var ground:=Vector3(base.x,GROUND,base.z)
	var fronts:Array=[Color("#82729b"),Color("#7188a5"),Color("#977e9d"),Color("#8b7187")]
	var roofs:Array=[Color("#638998"),Color("#874761"),Color("#827ba9")]
	var face:Color=fronts[posmod(i,fronts.size())];var roof:Color=roofs[posmod(i,roofs.size())]
	block_wall(k,ground+Vector3.UP*height*.5,front,along,Vector3(w,height,7.7),face)
	var wall_front:=ground+front*3.9
	# The timber sill and shutters stand in front of a luminous but solid
	# pane. Raised joinery stays inside the doorway rather than overlapping.
	for s:float in [-1,1]:
		var u:=wall_front+along*(w*.463*s)
		k.rod(u,u+Vector3.UP*(height+.28),.45,WOOD,6)
	for row in [6.,16.2,25.2]:
		if row+4.8>=height:continue
		var n:=2 if w<23 else 3
		for bay in n:
			var at:Vector3=wall_front+Vector3.UP*row+along*(w*.68*(float(bay)+.5)/n-w*.34)
			var pane_w:=minf(4.7,w*.57/n)
			block_wall(k,at+front*.015,front,along,Vector3(pane_w+.7,6.05,.32),INK)
			block_wall(lamp_ink,at+front*.22,front,along,Vector3(pane_w,5.41,.093),APRICOT if (i+bay)%3!=0 else PEARL)
			block_wall(k,at+front*.377,front,along,Vector3(.23,5.43,.23),WOOD)
			block_wall(k,at+front*.382,front,along,Vector3(pane_w,.25,.22),WOOD)
			block_wall(k,at+front*.42-Vector3.UP*3.04,front,along,Vector3(pane_w+.85,.42,1.25),DEEP)
	if height>18.:
		pitch_roof(k,wall_front+Vector3.UP*13.6,along,front,w*.82,roof.darkened(.04))
	pitch_roof(k,wall_front+Vector3.UP*height,along,front,w,roof)
	var shelf:=wall_front+Vector3.UP*9.7+along*w*.28+front*5.46
	k.rod(shelf,shelf+Vector3.UP*3.,.15,WIRE,6)
	# Muted café lantern (not mistaken for a flyway catch). The sleeve is
	# baked into one batch of solid stalls, supported by its little bracket.
	for y:float in [0.,2.65]:
		var d:=shelf-Vector3.UP*y
		k.rod(d,d+Vector3.UP*.15,1.03,WOOD,10)
	lamp_ink.rod(shelf-Vector3.UP*2.35,shelf-Vector3.UP*.2,1.24,APRICOT if i%3 else ROSE,10,.97)
	k.rod(shelf+Vector3.UP*3.,shelf+Vector3.UP*3.-front*5.4,.17,DEEP,7)

static func panels(g):
	var bricks=Ink.new();var glow=Ink.new()
	for i in range(1,PLAN.size()-1):
		for s:float in [-1,1]:
			var q:=1 if s>0. else 2
			var a:=Vector3(PLAN[i][q],GROUND,PLAN[i][0]);var b:=Vector3(PLAN[i+1][q],GROUND,PLAN[i+1][0])
			var t:=a.direction_to(b)
			market_bay(bricks,glow,a+t*1.55,b-t*1.55,s,a.distance_to(b)-4.2,21.+fmod(i*9.+s*3.,15.)+(3. if s<0. else .0),i+int(s)*3)
	shell(g,bricks,g,"CrookedStorefronts","break_floor")
	shell(g,glow,g,"MarketWindowsAndTeaLamps","break_floor",Vector3.ZERO,true)
	var p:=Ink.new()
	for i in range(2,PLAN.size()-2):
		var a:=Vector3(PLAN[i][3],GROUND+.055,PLAN[i][0]);var b:=Vector3(PLAN[i+1][3],GROUND+.055,PLAN[i+1][0]);var dir:=a.direction_to(b)
		var side:=Vector3(-dir.z,0,dir.x)
		for d:float in [-1.,1.]:
			for j in range(6):
				var q:=a.lerp(b,(j+.43)/6.)+side*(d*18.9)
				for s:int in range(3):
					var v:=q+side*(s*.88)+dir*(.34 if s==1 else 0.)
					var r:=[v+dir*.52,v+dir*.27+side*.38,v-dir*.38+side*.36,v-dir*.48,v-dir*.30-side*.37,v+dir*.31-side*.38]
					for k in r.size():
						var t0:Vector3=r[k];var t1:Vector3=r[(k+1)%r.size()]
						p.tri(v,t0,t1,COBBLE.lightened(.12+float((i+j)%3)*.035),Vector3.UP)
						p.quad(t0,t1,t1-Vector3.UP*.057,t0-Vector3.UP*.057,COBBLE.darkened(.08),t0+t1-v*2.)
	shell(g,p,g,"CobbledEdges","break_floor")

static func make_loft(k,rows:Array,swatches:Array,scale_pattern:=false,n:=18,caps:=3):
	var prior:Array=[]
	for j in rows.size():
		var c:Vector3=rows[j][0];var rx:float=rows[j][1];var ry:float=rows[j][2]
		var section:Array=[]
		for v in n:
			var t:=TAU*v/n;section.append(c+Vector3(rx*cos(t),ry*sin(t),0))
		if not prior.is_empty():
			for v in n:
				var b:=(v+1)%n
				var a0:Vector3=prior[v];var b0:Vector3=prior[b];var q:Vector3=section[b];var p:Vector3=section[v]
				var face:=((p+q)*.5-c).normalized()
				var co:Color=swatches[v%swatches.size()]
				if not scale_pattern:
					k.quad(a0,b0,q,p,co,face)
				else:
					var m:Vector3=(p+q+a0+b0)*.25+face*.23
					k.tri(a0,b0,m,co.lightened(.16 if (v+j)%2==0 else .04),face)
					k.tri(b0,q,m,co.darkened(.08),face)
					k.tri(q,p,m,co.darkened(.13),face)
					k.tri(p,a0,m,co,face)
		if (j==0 and caps&1) or (j==rows.size()-1 and caps&2):
			for v in n:k.tri(c,section[v],section[(v+1)%n],swatches[v%swatches.size()],Vector3.BACK if j==0 else Vector3.FORWARD)
		prior=section

static func sculpture(g):
	# Steel suspension independent of the flying anchor rig. Two narrow
	# bamboo underframes keep the paper body one continuous load-bearing object.
	var k=Ink.new();var beam=Ink.new()
	var patches:=[RED,FLAME,FLAME,GOLD,FLAME,RED,FLAME,GOLD,FLAME,RED,FACE,RED,PLUM,FACE,RED,FLAME,RED,FACE]
	var path:=[
		[Vector3(26.,42.4,-140.9),9.88,7.3],[Vector3(24.2,43.9,-151.),9.7,7.4],
		[Vector3(21.,43.,-164.),9.0,6.65],[Vector3(16.5,39.5,-179.),7.8,5.4],
		[Vector3(12.,39.6,-193.),6.6,4.25],[Vector3(9.,43.,-204.),5.5,3.4],
		[Vector3(8.,47.3,-213.),4.3,2.8],[Vector3(12.2,48.3,-221.),2.35,1.72],
		[Vector3(18.8,48.,-227.),.6,.5]]
	make_loft(k,path,patches,true,18,2)
	for i in range(0,path.size()-1,2):
		var c:Vector3=path[i][0];var y:float=path[i][2]
		support(beam,c+Vector3.UP*(y-.32))
		beam.rod(c+Vector3.UP*(y-.28),c+Vector3.UP*(y+.61),.75,WOOD,9)
	for i in range(path.size()-1):
		var c:Vector3=path[i][0];var d:Vector3=path[i+1][0]
		var a:=c+Vector3.UP*(float(path[i][2])-.10);var b:=d+Vector3.UP*(float(path[i+1][2])-.16)
		var crest:=a.lerp(b,.53)+Vector3.UP*(4.1-i*.38)+Vector3.FORWARD*2.1
		k.tri(a,b,crest,APRICOT,Vector3.LEFT);k.tri(a,crest,b,GOLD,Vector3.RIGHT)
		k.rod(a,b,.42,FLAME,8)
	make_loft(k,[[Vector3(26.1,39.0,-120.8),4.86,3.0],[Vector3(26.2,39.9,-125.9),8.87,3.82],[Vector3(26.,42.7,-132.8),10.4,6.28],[Vector3(26.,42.4,-140.9),9.88,7.3]],patches,true,18,1)
	var cheek:=Vector3(26,35.2,-132.3)
	# Open mouth with recess, jaw bones, and short unsharp ivory paper teeth.
	make_loft(k,[[cheek+Vector3(0,-2.,11.),4.8,1.39],[cheek+Vector3(0,-2.44,6.),7.66,1.86],[cheek+Vector3(0,-1.55,0.),8.6,2.2],[cheek+Vector3(0,.3,-5.),7.35,2.3]],[FACE,RED,FLAME,ROSE,RED],false,14)
	for s:float in [-1,1]:
		var eye:=Vector3(26.+s*7.8,45.5,-129.)
		k.rod(eye+Vector3.FORWARD*.88,eye+Vector3.BACK*1.12,2.75,APRICOT,14,2.54)
		k.rod(eye+Vector3.BACK*1.10,eye+Vector3.BACK*1.62,1.82,PEARL,12,1.65)
		k.rod(eye+Vector3.BACK*1.62+Vector3.LEFT*.17,eye+Vector3.BACK*1.96+Vector3.LEFT*.17,.85,INK,11,.57)
		var brow:=eye+Vector3.UP*2.32
		k.rod(brow+Vector3.LEFT*2.48,brow+Vector3.RIGHT*2.18+Vector3.UP*1.0,.46,FLAME,8,.74)
		var horn:=Vector3(26.+s*8.24,46.8,-135.7)
		var point:=horn+Vector3(s*3.36,7.1,-4.2)
		k.rod(horn,point,1.76,PEARL,10,.71)
		k.rod(point,point+Vector3(-.23*s,2.54,-2.32),.71,GOLD,10,.06)
		var jaw0:=Vector3(26.+s*5.36,36.7,-122.6)
		for j in 4:
			var at:=jaw0+Vector3(s*j*.72,j*.28,-j*2.55)
			k.rod(at,at+Vector3(0,-2.05-j*.20,-.18),.67,PEARL,8,.09)
		var w:=Vector3(26.+s*6.6,38.5,-123.8)
		var far:=w+Vector3(s*5.36,-1.03,2.56)
		var tip:=far+Vector3(s*2.35,2.13,1.45)
		k.rod(w,far,.42,GOLD,8,.27);k.rod(far,tip,.27,GOLD,8,.085)
		var nostril:=Vector3(26.+s*2.08,40.49,-121.55)
		k.rod(nostril,nostril+Vector3.BACK*.85,.73,INK,10,.61)
		for j in 3:
			var pin:=horn+Vector3(s*.52,-1.5-j*.85,-j*2.2)
			k.rod(pin,pin+Vector3(s*3.8,1.02+j*.44,-2.8),.92,FACE,9,.09)
	support(beam,Vector3(26.,49.25,-134.1))
	shell(g,beam,g,"DragonBambooHangers","break_floor")
	shell(g,k,g,"CrimsonPaperDragon","break_floor",Vector3.ZERO,true)

static func pennants(g):
	var line=Ink.new()
	for j in [3,6,11,14]:
		var row:Array=PLAN[j];var z:float=row[0]-4.
		var a:=Vector3(row[1]+6.,35.8,z+2.3);var b:=Vector3(row[2]-5.,36.5,z-2.8)
		for s:Vector3 in [a,b]:support(line,s)
		var previous:=a
		for i in range(1,13):
			var t:=float(i)/12.
			var point:=a.lerp(b,t)-Vector3.UP*(2.9*sin(PI*t))
			line.rod(previous,point,.16,WIRE,6)
			if i%2!=0:
				var near:=previous.lerp(point,.19)-Vector3.UP*.045;var end:=previous.lerp(point,.76)-Vector3.UP*.045
				var tip:=near.lerp(end,.58)+Vector3(-.5,-2.6,-.55)
				var color:Color=[ROSE,TEAL,APRICOT,INDIGO][posmod(j+i,4)]
				line.tri(near,end,tip,color,Vector3.BACK)
			previous=point
	shell(g,line,g,"StreetPennants","break_floor")
