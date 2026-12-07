extends RefCounted
const Ink:=preload("res://expansion/PinMuseumScenery.gd")
const UP:=Vector3.UP
const X:=Vector3.RIGHT
const Z:=Vector3.BACK
const SNOW:=Color("#cfdee9")
const SLOPE:=Color("#9eafc8")
const DRIFT:=Color("#acaccb")
const BRINE:=Color("#53829f")
const ICE:=Color("#8bbfda")
const CREAM:=Color("#fff0d5")
const DARK:=Color("#334f66")
const MID:=Color("#526d83")
const BLUE:=Color("#7bacbf")
const TEAL:=Color("#b3e3de")
const BRASS:=Color("#f5ad65")
const DEEP_AMBER:=Color("#99604f")
const ROSE:=Color("#cb819c")
const GRID:=6.8
const X0:=-202.
const Z0:=-431.
const COLS:=64
const ROWS:=86

static func solid(m:MeshInstance3D, tag:="fixture", moving:Node3D=null)->MeshInstance3D:
	var b:=StaticBody3D.new()
	b.name="Surface"
	b.add_to_group(tag);m.add_child(b)
	if is_instance_valid(moving):b.set_meta("pivot",moving)
	var c:=CollisionShape3D.new()
	var shape:=m.mesh.create_trimesh_shape();shape.backface_collision=true
	c.shape=shape;b.add_child(c)
	return m

static func height(x:float,z:float)->float:
	var h:float=-27.5+2.27*cos(x*.049+z*.046)+1.67*sin(x*.028-z*.044)
	var start:=Vector2(x+7.,(z-10.)*.78).length()
	h+=52.*(1.-smoothstep(12.,53.,start))
	var dx:=absf((x-11.)/146.);var dz:=absf((z+134.)/223.)
	var d:=pow(pow(dx,5.0)+pow(dz,5.0),.2)
	h+=smoothstep(.82,1.24,d)*(63.+11.*sin(x*.037+z*.053)+7.*cos(z*.11))
	return h

static func grid(i:int,j:int)->Vector3:
	var x:=X0+i*GRID+sin(float(i*23+j*3))*.93
	var z:=Z0+j*GRID+cos(float(i*13+j*17))*1.1
	return Vector3(x,height(x,z),z)

static func ground(x:float,z:float)->float:
	var p:=Vector2(x,z)
	var i0:=floori((x-X0)/GRID);var j0:=floori((z-Z0)/GRID)
	for i in range(i0-1,i0+2):
		for j in range(j0-1,j0+2):
			var a:=grid(i,j);var b:=grid(i+1,j);var c:=grid(i+1,j+1);var d:=grid(i,j+1)
			for sub in [[a,b,d],[d,b,c]]:
				var u:Vector3=sub[0];var v:Vector3=sub[1];var w:Vector3=sub[2]
				if not Geometry2D.is_point_in_polygon(p,PackedVector2Array([Vector2(u.x,u.z),Vector2(v.x,v.z),Vector2(w.x,w.z)])):continue
				var n:Vector3=(v-u).cross(w-u)
				return u.y-(n.x*(x-u.x)+n.z*(z-u.z))/n.y
	return height(x,z)

static func terrain(g):
	var k:=Ink.new()
	var vertices:Array[PackedVector3Array]=[]
	for i in COLS:
		var col:=PackedVector3Array()
		for j in ROWS:col.append(grid(i,j))
		vertices.append(col)
	var guide:=PackedVector2Array([Vector2(0,1),Vector2(-12,-68),Vector2(-43,-133),Vector2(-39,-192),Vector2(-34,-251),Vector2(11,-288),Vector2(49,-280),Vector2(86,-238),Vector2(86,-192),Vector2(57,-153),Vector2(13,-124),Vector2(8,-91),Vector2(38,-69),Vector2(69,-73)])
	for i in COLS-1:
		for j in ROWS-1:
			var a:=vertices[i][j];var b:=vertices[i+1][j];var c:=vertices[i+1][j+1];var d:=vertices[i][j+1]
			for sub:Array in [[a,b,d],[d,b,c]]:
				var u:Vector3=sub[0];var v:Vector3=sub[1];var w:Vector3=sub[2];var center:Vector3=(u+v+w)/3.
				var p:=Vector2(center.x,center.z);var near:=16000.
				for n in guide.size()-1:
					var v2:=Geometry2D.get_closest_point_to_segment(p,guide[n],guide[n+1])
					near=minf(near,p.distance_squared_to(v2))
				var wash:=.06+.11*(.5+.5*sin(center.x*.062+center.z*.040))
				var shade:=SNOW.lerp(SLOPE,wash+smoothstep(5.,35.,sqrt(near))*.19)
				shade=shade.lerp(DRIFT,smoothstep(-13.,17.,center.y)*.46)
				var slope:float=1.-absf((v-u).cross(w-u).normalized().y)
				shade=shade.lerp(SLOPE,smoothstep(.16,.76,slope)*.74)
				k.tri(u,v,w,shade,UP)
	solid(k.flush(g,"ContinuousSnowbankAndRamps"),"break_floor")

static func start_plinth(g):
	var k:=Ink.new()
	var c:Vector3=g.START+Vector3(.25,-.39,2.9)
	k.rod(c-UP*11.4,c-UP*1.56,10.5,MID,16,8.7)
	k.rod(c-UP*1.56,c-UP*.36,8.7,SLOPE,16,9.1)
	k.rod(c-UP*.36,c,9.1,SNOW,16,8.85)
	solid(k.flush(g,"TicketBoothIceBank"),"floor")

static func finish_plinth(g):
	var k:=Ink.new()
	var c:Vector3=g.PAPER-UP*g.PEDESTAL_DROP
	var bed:=ground(c.x,c.z)
	k.rod(Vector3(c.x,bed-2.2,c.z),c-UP*3.15,3.15,MID,15,2.45)
	k.rod(c-UP*3.15,c-UP*.66,2.45,SLOPE,15,3.18)
	k.rod(c-UP*.66,c,3.18,CREAM,15,3.06)
	var n:=solid(k.flush(g,"WarmPaperPodium"),"finish_pad")
	n.get_node("Surface").add_to_group("break_floor")

static func clamp_fixture(k,kind:String,warm:bool,i:int):
	var tint:=BRASS if warm else BLUE
	var light:=CREAM if warm else TEAL
	var y:=2.13
	if kind=="tongs" or kind=="brake":
		# Cantilevered soft jaws hold a real lifting bar underneath.
		k.rod(Vector3(-4.72,y,0),Vector3(4.72,y,0),.41,MID,9)
		for s:float in [-1,1]:
			var a:=Vector3(4.2*s,y,0);var b:=Vector3(4.56*s,.41,.59);var c:=Vector3(3.5*s,-.47,1.37)
			k.rod(a,b,.47,tint,7)
			k.rod(b,c,.53,tint,8,.44)
			k.rod(c,c+X*(-s*.53),.50,light,8,.39)
		k.rod(Vector3(-3.82,-.43,1.12),Vector3(3.82,-.43,1.12),.61,tint,11)
		k.rod(Vector3(0,-.16,1.07),Vector3(0,2.25,0),.36,MID,8)
		if warm:
			for x:float in [-2.65,0.,2.65]:
				k.rod(Vector3(x,-.44,1.13)-X*.32,Vector3(x,-.44,1.13)+X*.32,.69,CREAM,11)
	elif kind=="fork":
		k.rod(Vector3(-4.61,1.82,0),Vector3(4.61,1.82,0),.42,MID,9)
		for s:float in [-1,1]:
			var a:=Vector3(4.3*s,1.82,0);var b:=Vector3(4.3*s,-.96,1.09);var c:=Vector3(2.73*s,-.96,1.80)
			k.rod(a,b,.48,tint,8);k.rod(b,c,.48,light,8,.34)
		k.rod(-X*1.30+Z*.48,X*1.30+Z*.48,.85,tint,10)
		k.rod(Z*.48,UP*1.89,.41,MID,8)
	elif kind=="caliper":
		k.rod(-X*4.75+UP*.88,X*4.75+UP*.88,.59,MID,9)
		for s:float in [-1,1]:
			var a:=X*(s*4.0)+UP*.90;var b:=Vector3(s*4.79,-.36,.87);var c:=Vector3(s*3.97,-1.35,1.50)
			k.rod(a,b,.45,tint,7);k.rod(b,c,.45,light,7,.31)
		k.rod(-Z*.64,Z*1.24,.83,tint,11)
		k.rod(Vector3(0,.12,0),Vector3(0,1.02,0),.53,MID,8)
	elif kind=="clamp":
		var a:=Vector3(-4.2,1.67,0);var b:=Vector3(4.2,1.67,0)
		k.rod(a,b,.49,MID,8)
		for s:float in [-1,1]:
			k.rod(Vector3(4.15*s,1.67,0),Vector3(4.15*s,.25,.10),.46,MID,8)
			k.rod(Vector3(4.6*s,.25,.10),Vector3(3.73*s,-.82,1.33),.64,light,8,.42)
		k.rod(-X*4.0+Z*.19,X*4.0+Z*.19,.44,tint,10)
		k.rod(Vector3(0,.05,0),Vector3(0,1.76,0),.37,MID,7)
	else:
		k.rod(Vector3(-5.05,.89,0),Vector3(5.05,.89,0),.59,MID,11)
		for x:float in [-3.7,0.,3.7]:
			k.rod(Vector3(x,.93,0),Vector3(x,-1.11,1.27),.63,tint,8,.34)
			k.rod(Vector3(x,-1.11,1.27),Vector3(x,-1.40,1.60),.34,light,7,.11)
		k.rod(Vector3(0,.14,-.72),Vector3(0,.14,.87),.67,MID,10)

static func grips(g):
	var support:=Ink.new()
	for lane:Array in [g.ENTRY,g.RIM,g.CUT,g.HOME]:
		for i in lane.size():
			var row:Array=lane[i];var c:Vector3=row[1];var kind:String=row[3]
			var k:=Ink.new();clamp_fixture(k,kind,lane==g.CUT,i)
			var grip:=solid(k.flush(g,row[0]));grip.position=c
			if lane==g.ENTRY and i==0:g.mark_first_beam(grip)
			var a:Vector3=lane[maxi(0,i-1)][1];var b:Vector3=lane[mini(lane.size()-1,i+1)][1]
			var along:Vector3=((b-a)*Vector3(1,0,1)).normalized()
			var normal:Vector3=along.cross(UP)
			var side:float=-1. if i%3!=1 else 1.
			if lane==g.RIM:side=-1.
			if lane==g.CUT:side=1.
			var p:=c+normal*side*(14.7+i%4*2.6)
			# Put the tight last reversal's mast on the inside shoulder,
			# away from the outgoing diagonal and behind the clamp.
			if row[0]=="WarmChisel":p=Vector3(31.6,c.y,-102.8)
			if row[0]=="CutterFork":p=Vector3(-21.6,c.y,-47.3)
			var foot:=Vector3(p.x,ground(p.x,p.z)-1.1,p.z)
			var mast:=Vector3(p.x,c.y+7.2,p.z)
			var hinge:=c+UP*5.05
			support.rod(foot,foot+UP*2.65,1.63,SLOPE,11,1.19)
			support.rod(foot+UP*.85,mast,.60,DARK,8,.48)
			support.rod(mast,hinge,.39,DARK,8)
			support.rod(mast-UP*5.36,mast.lerp(hinge,.57),.26,MID,7)
			support.rod(hinge,c+UP*.59,.22,MID,7)
			support.rod(hinge-UP*.47,hinge+UP*.34,.51,BRASS if kind=="brake" else BLUE,10)
			if i%3==0:
				var pad:=foot+along*3.22
				pad.y=ground(pad.x,pad.z)-1.26
				support.rod(pad,mast-UP*5.3,.40,MID,8)
				support.rod(foot+UP*2.90,foot+UP*3.40,.78,BLUE,8)
			if kind=="brake":
				var flag:=c+Vector3(-5.4,3.2,0)
				support.rod(hinge,flag+UP*1.28,.22,MID,7)
				support.block(flag,Vector3(3.3,2.7,.44),DEEP_AMBER)
				Ink.label(g,flag+Z*.245,"03",.032,CREAM)
	solid(support.flush(g,"ContinuallySupportedLiftJibs"))

static func ice_m() -> ShaderMaterial:
	var m:=ShaderMaterial.new();m.shader=preload("res://expansion/IceSculptureTrailOpaque.gdshader")
	return m

static func loop_cross(i:int,t:float,j:int,r:Vector2)->Vector3:
	var knot:=Vector2(cos(t),sin(t))
	var tphase:=float(i)*1.79
	var cut:=.5+.5*cos(t*3.+tphase)
	var rim:=3.8+cut*2.2
	var thickness:=2.25+.47*cos(t*3.+tphase)
	var twist:=1.47*sin(t*2.+tphase)
	var chamfer:Array[Vector2]=[Vector2(-1.,.45),Vector2(-.64,.05),Vector2(.36,0.),Vector2(.94,.31),Vector2(.94,.72),Vector2(.54,.96),Vector2(-.55,1.),Vector2(-1.,.74)]
	var a:=chamfer[j]
	var off:=rim*a.y
	return Vector3(twist+thickness*a.x,(r.y+off)*knot.x,(r.x+off)*knot.y)

static func spinning_knot(g):
	var base:=Ink.new()
	var c:Vector3=(g.LOOP_CENTER[0]+g.LOOP_CENTER[1])*.5
	var lp:=Vector3(c.x,-21.4,c.z)
	base.rod(lp-UP*9.2,lp-UP*.7,14.0,MID,19,14.5)
	base.rod(lp-UP*.7,lp,14.5,BRINE,19,13.8)
	solid(base.flush(g,"FixedKnotFoundation"),"break_floor")
	for i in g.LOOP_CENTER.size():
		var hub:=Node3D.new();hub.name="Pivot%02d"%i;g.add_child(hub);hub.position=g.LOOP_CENTER[i];g.rotors.append(hub)
		var k:=Ink.new()
		var colors:=[BRINE,ICE,TEAL,ICE,TEAL,BRINE,ICE,SLOPE]
		for m in 34:
			var t:=TAU*m/34.;var t2:=TAU*(m+1)/34.
			for j in 8:
				var j2:=(j+1)%8
				var a:=loop_cross(i,t,j,g.LOOP_R);var b:=loop_cross(i,t2,j,g.LOOP_R)
				var cc:=loop_cross(i,t2,j2,g.LOOP_R);var d:=loop_cross(i,t,j2,g.LOOP_R)
				var center:=Vector3(1.43*sin(2.*t+float(i)*1.79),g.LOOP_R.y*cos(t),g.LOOP_R.x*sin(t))
				var color:Color=colors[j].lerp(ROSE,.33*(.5+.5*cos(2.*t+i*.9)))
				k.quad(a,b,cc,d,color,(a+cc)*.5-center)
		for s:float in [-1,1]:
			k.rod(Vector3(0,lp.y-hub.position.y+.36,s*.67),Vector3(0,-17.50,s*5.08),1.57,BRINE,9,1.1)
		k.rod(Vector3(0,lp.y-hub.position.y+.05,0),Vector3(0,lp.y-hub.position.y+1.45,0),3.15,DARK,16,2.86)
		var frost:=solid(k.flush(hub,"SpinningKnot%02d"%i),"fixture",hub)
		frost.material_override=ice_m()

static func ell(k,c:Vector3,r:Vector3,color:Color,angle:=0.,sides:=13,rows:=8):
	var pose:=Basis(Vector3.FORWARD,angle)
	for i in rows:
		var a:float=-PI*.5+PI*i/rows
		var b:float=-PI*.5+PI*(i+1)/rows
		for j in sides:
			var t:=TAU*j/sides;var t2:=TAU*(j+1)/sides
			var va:=c+pose*Vector3(r.x*cos(t)*cos(a),r.y*sin(a),r.z*sin(t)*cos(a))
			var vb:=c+pose*Vector3(r.x*cos(t2)*cos(a),r.y*sin(a),r.z*sin(t2)*cos(a))
			var vc:=c+pose*Vector3(r.x*cos(t2)*cos(b),r.y*sin(b),r.z*sin(t2)*cos(b))
			var vd:=c+pose*Vector3(r.x*cos(t)*cos(b),r.y*sin(b),r.z*sin(t)*cos(b))
			k.quad(va,vb,vc,vd,color.lerp(CREAM,.11*(1.+sin(j*1.28+i*2.7))),.5*(va+vc)-c)

static func blade(k,points:Array,axis:Vector3,thickness:float,shade:Color):
	# Convex bevels and a sharply carved central spine, not flat planes.
	var center:=Vector3.ZERO
	for p:Vector3 in points:center+=p/points.size()
	var front:=center+axis*thickness;var rear:=center-axis*thickness*.66
	for i:int in points.size():
		var a:Vector3=points[i];var b:Vector3=points[(i+1)%points.size()]
		k.tri(front,a,b,shade.lerp(TEAL,.15*float(i%3)),axis)
		k.tri(rear,b,a,shade.darkened(.19),-axis)

static func sculpture_plinth(g,at:Vector2,r:float,y:float,name_:String,heading:float)->Vector3:
	var k:=Ink.new();var center:=Vector3(at.x,ground(at.x,at.y),at.y)
	var p:=center+UP*y
	k.rod(center-UP*3.,p-UP*1.24,r*1.09,MID,19,r*.98)
	k.rod(p-UP*1.24,p-UP*.61,r*.98,BLUE,19,r*.93)
	k.rod(p-UP*.61,p,r*.93,SNOW,19,r*.93)
	var front:=Vector3(sin(heading),0,cos(heading));var plaque:=p+front*(r*.76)+UP*1.92
	k.rod(plaque-UP*5.2,plaque-UP*.42,.45,MID,8)
	k.block(plaque,Vector3(6.74,2.16,.5),DARK,Basis(UP,heading))
	var piece:=solid(k.flush(g,name_+"Pedestal"))
	var bits:=name_.split("_")
	Ink.label(piece,plaque+front*.256,("  ".join(bits)).to_upper(),.025,CREAM,heading)
	return p

static func orca(g):
	var c:=sculpture_plinth(g,Vector2(34.1,-33.),14.0,4.4,"01_ORCA",-.65)
	var k:=Ink.new()
	# A compound sea-leap supported by a sculpted wave, from flared base to
	# a blue notch under the whale belly. The whale is a closed mesh.
	blade(k,[c+Vector3(-11,-.2,-6.7),c+Vector3(3.7,11.7,-4.),c+Vector3(1.2,21.35,-1.4),c+Vector3(7.3,26.25,0.05),c+Vector3(10.1,14.1,5.),c+Vector3(7.45,-.2,7.75)],Z,4.61,ICE)
	var form:Array=[
		[Vector3(-18.9,30.6,0),2.2,1.86],[Vector3(-15.,32.1,0),4.18,3.25],
		[Vector3(-10.4,33.7,0),5.50,4.54],[Vector3(-3.8,32.8,.20),5.6,5.15],
		[Vector3(4.52,29.5,.32),5.57,4.44],[Vector3(10.1,25.3,.24),4.56,3.26],
		[Vector3(15.65,22.4,.03),2.57,2.42],[Vector3(20.4,23.4,-.13),1.47,1.43],
	]
	for i in range(1,form.size()):
		var aa:Vector3=c+form[i-1][0];var bb:Vector3=c+form[i][0]
		for j in 14:
			var t:=TAU*j/14.;var u:=TAU*(j+1)/14.
			var a:=aa+Vector3(-.2*sin(t),form[i-1][2]*cos(t),form[i-1][1]*sin(t))
			var b:=bb+Vector3(-.2*sin(t),form[i][2]*cos(t),form[i][1]*sin(t))
			var near_corner:=aa+Vector3(-.2*sin(u),form[i-1][2]*cos(u),form[i-1][1]*sin(u))
			var e:=bb+Vector3(-.2*sin(u),form[i][2]*cos(u),form[i][1]*sin(u))
			var shade:=BRINE.lerp(DARK,.43+.11*cos(t))
			if j in [5,6,7,8] or (i in [2,3] and j in [2,3,10,11]):shade=SNOW
			k.quad(a,b,e,near_corner,shade,(a+e-aa-bb)*.5)
			if i==1:k.tri(aa,near_corner,a,ICE,-X)
			if i==form.size()-1:k.tri(bb,b,e,BRINE,X)
	blade(k,[c+Vector3(-5.7,35.8,0),c+Vector3(1.1,46.0,-.35),c+Vector3(4.3,45.5,-.28),c+Vector3(4.9,39.05,.05),c+Vector3(8.,33.1,.12)],Z,1.17,BRINE)
	for s:float in [-1,1]:
		blade(k,[c+Vector3(-4.9,29.7,s*3.6),c+Vector3(-1.4,24.5,s*10.9),c+Vector3(4.5,22.,s*15.6),c+Vector3(6.4,24.6,s*10.0),c+Vector3(2.1,29.1,s*3.66)],UP,1.4,BRINE)
		blade(k,[c+Vector3(18.5,23.1,s*.26),c+Vector3(21.0,22.73,s*7.1),c+Vector3(25.7,21.5,s*10.1),c+Vector3(24.9,24.3,s*5.53),c+Vector3(22.5,25.36,s*.18)],UP,1.35,DARK)
		var q:=c+Vector3(-14.45,32.4,s*3.57)
		k.rod(q-Z*(s*.21),q+Z*(s*.03),.29,DARK,10,.23)
	var mesh:=solid(k.flush(g,"IceOrcaLeapingFromWave"));mesh.material_override=ice_m()

static func crane(g):
	var c:=sculpture_plinth(g,Vector2(-79.3,-147.2),12.2,3.4,"02_CRANE",.97)
	var k:=Ink.new()
	# One crane foot carries the sculpted pose; the other is visibly raised.
	for side:float in [-1,1]:
		var a:=c+Vector3(side*.95,0,0);var b:=c+Vector3(side*1.17,9.2,.35);var d:=c+Vector3(side*1.36,19.2,-.36)
		if side>0:
			a=c+Vector3(3.33,12.1,-4.55)
			b=c+Vector3(3.88,8.1,4.8)
		k.rod(a,b,.68,ROSE,10,.59);k.rod(b,d,.59,BRINE,10,.70)
		for i in 3:k.rod(a,a+Vector3(-1.2+1.0*i,-.43,2),.27,ROSE,7,.16)
	ell(k,c+Vector3(0,21.4,1.3),Vector3(5.41,4.70,10.2),CREAM)
	var last:=c+Vector3(0,22.5,5.)
	for i in range(1,18):
		var t:=i/17.;var p:=c+Vector3(.68*t,22.5+15.6*t,5.+5.8*sin(t*2.63))
		k.rod(last,p,2.72-1.55*t,TEAL,10,2.60-1.55*t);last=p
	ell(k,last+Vector3(0,.65,0),Vector3(2.22,2.08,3.48),CREAM)
	k.rod(last+Vector3(0,.47,2.28),last+Vector3(.32,.36,8.05),1.05,BRASS,10,.07)
	for s:float in [-1,1]:
		var q:=last+Vector3(s*2.04,1.25,1.12)
		k.rod(q,q+X*(s*.23),.31,DARK,9,.25)
		blade(k,[c+Vector3(s*2.7,22.7,4.2),c+Vector3(s*10.1,29.5,3.9),c+Vector3(s*16.55,39.8,0),c+Vector3(s*21.22,40.46,-4.43),c+Vector3(s*17.0,28.6,-4.68),c+Vector3(s*8.9,22.45,-4.29)],UP,2.3,TEAL)
		for i in 5:
			var j:=float(i)
			blade(k,[c+Vector3(s*(8.+j*2.2),26.9+j*2.06,-1.7),c+Vector3(s*(12.9+j*2.45),28.1+j*2.51,-3.35),c+Vector3(s*(15.+j*1.52),25.94+j*2.19,-11.17+j*.80),c+Vector3(s*(10.1+j*2.15),25.6+j*1.78,-8.9+j*.58)],UP,.62,ICE)
	k.rod(c+Vector3(-.10,13.55,-1.72),c+Vector3(-.09,.2,-1.4),.94,ICE,10,2.1)
	var mesh:=solid(k.flush(g,"IceCraneWithCarvedWings"));mesh.material_override=ice_m()

static func hare(g):
	var c:=sculpture_plinth(g,Vector2(126.5,-175.0),10.4,3.3,"04_HARE",-1.1)
	var k:=Ink.new()
	ell(k,c+Vector3(1.4,11.2,0),Vector3(7.35,10.9,6.8),ICE,.38)
	ell(k,c+Vector3(-4.17,17.6,.96),Vector3(5.42,7.48,5.43),TEAL,.26)
	ell(k,c+Vector3(-6.8,22.2,1.52),Vector3(5.4,5.2,4.87),SNOW,.19)
	ell(k,c+Vector3(7.34,8.88,-.85),Vector3(3.7,4.45,3.58),SNOW)
	for s:float in [-1,1]:
		ell(k,c+Vector3(-1.57,2.56,s*3.83),Vector3(7.22,2.95,3.18),TEAL,.18)
		ell(k,c+Vector3(-7.46,5.85,s*2.24),Vector3(3.15,5.23,2.06),SNOW,.26)
		ell(k,c+Vector3(-5.27+1.44*s,32.2+1.8*s,s*2.35+1.53),Vector3(2.48,8.58,1.53),ICE,.20+s*.17,11,7)
		blade(k,[c+Vector3(-7.59+1.26*s,27.6+1.8*s,2.38+s*2.33),c+Vector3(-8.12+1.30*s,35.94+1.8*s,2.38+s*2.44),c+Vector3(-6.06+1.22*s,37.34+1.8*s,2.38+s*2.33),c+Vector3(-5.05+1.16*s,29.19+1.8*s,2.46+s*2.46)],-X,.40,ROSE)
		ell(k,c+Vector3(-9.05,23.09,1.47+s*4.10),Vector3(.49,.54,.47),DARK,0.,10,5)
	ell(k,c+Vector3(-11.43,21.43,1.54),Vector3(.63,.65,.88),ROSE)
	var mesh:=solid(k.flush(g,"IceHareWithRoseEars"));mesh.material_override=ice_m()

static func edge_markers(g):
	var staff:=Ink.new();var glints:=Ink.new()
	for w:Vector3 in [
		Vector3(19,0,-30),Vector3(36,0,-93),Vector3(-75,0,-83),Vector3(-83,0,-106),Vector3(-52,0,-211),Vector3(-79,0,-245),
		Vector3(-52,0,-279),Vector3(-22,0,-310),Vector3(11,0,-323),Vector3(47,0,-315),Vector3(93,0,-287),
		Vector3(120,0,-253),Vector3(126,0,-217),Vector3(127,0,-142),Vector3(88,0,-165),Vector3(37,0,-169),
		Vector3(-24,0,-125),Vector3(-17,0,-96),Vector3(4,0,-54),Vector3(72,0,-39),Vector3(100,0,-52)]:
		var q:=Vector3(w.x,ground(w.x,w.z),w.z)
		staff.rod(q-UP*1.,q+UP*2.05,1.05,MID,9,.54)
		staff.rod(q+UP*2.05,q+UP*2.80,.63,BRINE,9,.42)
		var f:=q+UP*2.9
		ell(glints,f,Vector3(.48,.58,.48),CREAM,0.,10,5)
		for s:float in [-1,1]:
			var b:=q+Vector3(s*5.,0,s*2.3);b.y=ground(b.x,b.z)
			var tilt:=Vector3(s*.78,1.,-.15).normalized()
			var r:=1.3+.77*(.5+.5*cos(q.z*.91+s))
			glints.rod(b-UP*.38,b+tilt*(2.70+r*.73),r,ICE,6,.03)
	solid(staff.flush(g,"GalleryLampBases"))
	var star:=solid(glints.flush(g,"WinterLightingAndBeddedIce"));star.material_override=ice_m()

static func penguin(g):
	# Last excavation joke: a carved penguin presents the finish's paper
	# on the visitor side, safely beyond the playable plinth.
	var c:=sculpture_plinth(g,Vector2(102.2,-49.5),9.15,3.9,"05_PENGUIN",-1.06)
	var k:=Ink.new()
	ell(k,c+Vector3(.75,8.3,0),Vector3(5.50,8.56,4.41),BRINE,.09)
	ell(k,c+Vector3(-2.1,8.41,1.21),Vector3(3.37,6.75,3.29),SNOW,.05)
	ell(k,c+Vector3(-.54,15.6,.30),Vector3(3.48,3.89,3.44),DARK,0.,12,7)
	ell(k,c+Vector3(-2.72,15.74,1.0),Vector3(1.83,2.47,2.46),TEAL,.08,12,7)
	k.rod(c+Vector3(-3.7,15.38,.90),c+Vector3(-5.96,15.13,1.0),.89,BRASS,9,.08)
	for side:float in [-1,1]:
		ell(k,c+Vector3(-1.24,.9,side*2.24),Vector3(3.3,1.08,1.39),BRASS,.08,11,6)
		ell(k,c+Vector3(-2.79,16.37,.48+side*2.88),Vector3(.41,.42,.37),MID,0.,10,5)
		blade(k,[c+Vector3(1.85,12.07,side*3.59),c+Vector3(3.68,10.31,side*4.87),c+Vector3(4.58,4.75,side*6.19),c+Vector3(1.77,6.39,side*4.31)],X,.78,BRINE)
	var ice:=solid(k.flush(g,"PenguinSculptureAtRoll"));ice.material_override=ice_m()

static func brake_dressing(g):
	var k:=Ink.new()
	# An actual bearing lever on the approach mast. The bright mechanical
	# key lowers when the paired plinth indexes onto its numbered stop.
	var c:Vector3=g.CUT[0][1];var h:=c+Vector3(4.75,1.8,-.15)
	var handle:=Node3D.new();handle.name="BrassBrakeArm";g.add_child(handle);handle.position=h
	g.brake_lever=handle
	k.rod(Vector3.ZERO,Vector3(2.44,2.69,-.14),.34,DEEP_AMBER,9)
	k.rod(Vector3(2.44,2.69,-.14),Vector3(3.30,2.85,-.14),.55,BRASS,11)
	solid(k.flush(handle,"IndexedBrakeHandle"),"fixture",handle)
	var p:=c+Vector3(9.0,3.55,-.12)
	var marker:=Ink.new()
	marker.block(p,Vector3(6.65,3.5,.39),DARK)
	marker.rod(p+Vector3(-2.,-2.73,-.17),p+Vector3(-2.,1.26,-.17),.22,MID,7)
	marker.rod(p+Vector3(2.,-2.73,-.17),p+Vector3(2.,1.26,-.17),.22,MID,7)
	marker.rod(h,p+Vector3(2.,-2.71,-.17),.40,MID,8)
	solid(marker.flush(g,"BrakingInstructionAndFrame"))
	Ink.label(g,p+Z*.213,"03  BRAKE",.027,CREAM)
	# Status lamp is the same outer surface, just a changed material.
	# The lamp housing, not the texture, is the physical face behind it.
	var lamp:=Ink.new()
	lamp.rod(c+Vector3(7.18,.37,-.38),c+Vector3(7.18,2.20,-.38),.72,MID,11)
	solid(lamp.flush(g,"BrakeStatusHousing"))
	var lens:=Ink.new()
	lens.rod(c+Vector3(7.18,2.17,-.38),c+Vector3(7.18,2.83,-.38),.52,CREAM,11,.47)
	g.brake_signal=solid(lens.flush(g,"BrakeSignalLens"))
	var glow:=StandardMaterial3D.new();glow.emission_enabled=true
	glow.roughness=.48
	g.brake_signal.material_override=glow

static func build(g):
	terrain(g)
	grips(g)
	spinning_knot(g)
	orca(g)
	crane(g)
	hare(g)
	penguin(g)
	edge_markers(g)
	brake_dressing(g)
