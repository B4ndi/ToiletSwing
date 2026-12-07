extends RefCounted
## A garment sample loft: smoked-oak trestles, enamel machines, linen swatches
## and a giant wheeled cutting table. Visible surfaces supply actual collision.
const Ink:=preload("res://expansion/PinMuseumScenery.gd")
const LINEN:=Color("#dfcfb8")
const SKY:=Color("#adcac5")
const TEAL:=Color("#639c99")
const BLUE:=Color("#537b91")
const SLATE:=Color("#51616a")
const PLUM:=Color("#866875")
const WINE:=Color("#ac6e7e")
const ROSE:=Color("#ce8796")
const BRASS:=Color("#d1a270")
const GOLD:=Color("#eac286")
const WOOD:=Color("#ab866a")
const OAK:=Color("#806758")
const PEARL:=Color("#e6dbc3")
const COOL:=Color("#afc1c1")
const STEEL:=Color("#85979b")
const FLOOR:=Color("#baa592")

static func solid(k,parent:Node3D,title:String,group:String,p:=Vector3.ZERO)->MeshInstance3D:
	var n:MeshInstance3D=k.flush(parent,title);n.position=p
	var b:=StaticBody3D.new();b.name="PhysicalFace";b.collision_layer=1;b.collision_mask=0;b.add_to_group(group);n.add_child(b)
	var c:=CollisionShape3D.new();var sh:=n.mesh.create_trimesh_shape();sh.backface_collision=true;c.shape=sh;b.add_child(c);return n

static func ring(k,c:Vector3,a:Vector3,b:Vector3,r:float,shade:Color,n:=18):
	for i in n:
		var aa:=TAU*i/n;var bb:=TAU*(i+1)/n
		k.rod(c+a*cos(aa)+b*sin(aa),c+a*cos(bb)+b*sin(bb),r,shade,6)

static func seam(k,from:Vector3,to:Vector3,r:float,col:Color,q:int):
	var stride:=(to-from)/q
	for j in q:
		var p:=from+stride*j
		k.rod(p,p+stride*.48,r,col,5)

static func grip_mesh(g,r:Array)->MeshInstance3D:
	var k=Ink.new()
	match r[2]:
		"bobbin","roller":
			var bob:bool=r[2]=="bobbin"
			var l:=3.2 if bob else 4.
			var taper:bool=r[0]=="HemmerSpool"
			k.rod(Vector3((-1.30 if taper else -l),0,0),Vector3((1.30 if taper else l),0,0),1.65,ROSE if bob else TEAL,16)
			if taper:
				for end:float in [-1,1]:k.rod(Vector3(end*1.30,0,0),Vector3(end*l,0,0),1.65,ROSE,16,.72)
			for s:float in [-1,1]:
				k.rod(Vector3(s*l,0,0),Vector3(s*(l+.48),0,0),.76 if taper else (2.45 if bob else 2.03),PEARL,16)
				k.rod(Vector3(s*(l+.49),0,0),Vector3(s*(l+1.22),0,0),.66,BRASS,10)
			for j in 6:
				var x:float=-l+.45+j*(2*l-.9)/5.
				var rr:=lerpf(1.69,.76,clampf((absf(x)-1.3)/(l-1.3),0.,1.)) if taper else 1.69
				k.rod(Vector3(x-.06,0,0),Vector3(x+.06,0,0),rr,WINE if bob else SKY,14)
		"loop":
			# Clamp wings and twin cherrywood rings: the opening is really open.
			if r[0]=="PearlHoop":
				# This is the open spring hoop on the return bend. The cut below
				# its left jaw gives a late rejoin a real gap, not painted clearance.
				for z:float in [-.5,.5]:
					for j in 18:
						if z<0 and j in [9,10,11]:continue
						var a:=TAU*j/18.;var b:=TAU*(j+1)/18.
						var aa:=Vector3(4.8*cos(a),3.55*sin(a),z);var bb:=Vector3(4.8*cos(b),3.55*sin(b),z)
						k.rod(aa,bb,.50,WOOD,6)
						if z<0 and j==12:k.rod(aa,aa.lerp(bb,.34),.56,PEARL,6)
						if z<0 and j==8:k.rod(bb,bb.lerp(aa,.34),.56,PEARL,6)
			else:
				for z:float in [-.5,.5]:ring(k,Vector3.BACK*z,Vector3.RIGHT*4.8,Vector3.UP*3.55,.50,WOOD,18)
			k.block(Vector3(0,3.75,0),Vector3(2.45,.85,2.0),BRASS)
			k.rod(Vector3(-1.8,4.15,0),Vector3(1.8,4.15,0),.32,STEEL)
		"eye":
			k.rod(Vector3(-4.25,0,0),Vector3(-1.85,0,0),.84,BLUE,12)
			ring(k,Vector3(.49,0,0),Vector3.RIGHT*2.64,Vector3.UP*2.33,.80,SKY,16)
			k.rod(Vector3(-4.45,1.,0),Vector3(-4.45,-1.,0),1.2,SLATE,10)
		"pin":
			var pearl:bool=r[0]=="PearlGlassPin"
			k.rod(Vector3(-4.55,0,0),Vector3(2.45,0,0),.45,COOL,10,.62)
			k.rod(Vector3(1.95,0,0),Vector3(2.55,0,0),1.31,TEAL,14,2.0)
			k.rod(Vector3(2.55,0,0),Vector3(4.16,0,0),2.0,PEARL if pearl else BLUE,14,2.25)
			k.rod(Vector3(4.16,0,0),Vector3(5.36,0,0),2.25,SKY if pearl else TEAL,14,.74)
		"comb":
			k.block(Vector3(0,1.,0),Vector3(8.4,1.37,1.83),BLUE)
			for i in 7:k.rod(Vector3(-3.45+i*1.15,.47,0),Vector3(-3.45+i*1.15,-1.68,0),.36,COOL,7,.17)
		"clamp":
			k.rod(Vector3(-3.6,.75,0),Vector3(3.6,.75,0),.67,STEEL,9)
			for s:float in [-1,1]:
				k.rod(Vector3(s*2.72,-1.9,0),Vector3(s*3.38,.85,0),.62,TEAL,9)
				k.rod(Vector3(s*2.72,-1.9,0),Vector3(s*.98,-1.57,0),.50,PEARL,9)
			k.rod(Vector3(-4.4,.74,0),Vector3(-4.95,.74,0),1.1,WOOD,10)
		"shuttle":
			# Solid boat-shuttle keel beneath the thread. Leaving the wooden
			# bottom out would create a rider-sized trap in the spindle cavity.
			var rim:Array[Vector3]=[Vector3(-5.5,.22,0),Vector3(-2.7,.64,1.8),Vector3(0,.78,2.16),Vector3(3.2,.64,1.55),Vector3(5.55,.22,0),Vector3(3.2,.64,-1.55),Vector3(0,.78,-2.16),Vector3(-2.7,.64,-1.8)]
			for j in rim.size():
				var a:=rim[j];var b:=rim[(j+1)%rim.size()]
				var c:=Vector3(b.x,-.28,b.z);var d:=Vector3(a.x,-.28,a.z)
				k.quad(a,b,c,d,WOOD,(a+b)*.5)
				k.tri(d,c,Vector3(0,-1.08,0),OAK,Vector3.DOWN)
				k.tri(a,b,Vector3(0,.08,0),WOOD,Vector3.UP)
			k.rod(Vector3(-3.8,.67,0),Vector3(3.4,.67,0),.66,ROSE,12)
	var n:=solid(k,g,r[0],"fixture",r[1])
	return n

static func support_pos(row:Array)->Vector3:
	match row[2]:
		"bobbin":return Vector3(-4.25,0,0)
		"roller":return Vector3(-5.1,0,0)
		"loop":return Vector3(-1.52,4.17,0)
		"eye":return Vector3(-4.38,.86,0)
		"pin":return Vector3(-4.35,.17,0)
		"comb":return Vector3(-3.65,1.4,0)
		"clamp":return Vector3(-3.53,.86,0)
	return Vector3(-5.25,.2,0)

static func room(k):
	# Rounded floor plan widens with the pin rack, necks beside the workbench,
	# then opens again for the final chalk seam. The barrel vault, its glazed
	# north lights and the lower solid walls meet edge-to-edge, never coplanar.
	var zl:Array=[36.,16.,-18.,-52.,-85.,-116.,-147.,-178.,-210.,-240.,-267.]
	var xl:Array=[-38.,-51.,-60.,-72.,-86.,-92.,-78.,-60.,-53.,-47.,-38.]
	var xr:Array=[39.,48.,54.,58.,60.,65.,83.,88.,74.,55.,42.]
	var prev:Array[Vector3]=[]
	for j in zl.size():
		var z:float=zl[j];var l:float=xl[j];var r:float=xr[j]
		var c:float=(l+r)*.5;var w:float=(r-l)*.5
		var rim:Array[Vector3]=[Vector3(l,-18.,z),Vector3(l,2.5,z),Vector3(l,27.,z)]
		for i in range(1,13):
			var a:=PI-PI*i/12.
			rim.append(Vector3(c+w*cos(a),27.+35.*sin(a),z))
		rim.append(Vector3(r,2.5,z));rim.append(Vector3(r,-18.,z))
		for i in range(2,14):
			k.rod(rim[i]+Vector3.DOWN*.52,rim[i+1]+Vector3.DOWN*.52,.52,SLATE,7)
		if not prev.is_empty():
			k.quad(prev[0],rim[0],rim[-1],prev[-1],FLOOR if j%3 else FLOOR.darkened(.035),Vector3.UP)
			for i in rim.size()-1:
				var tint:Color
				if i in [0,rim.size()-2]:tint=TEAL
				elif i in [1,rim.size()-3]:tint=LINEN
				elif i in [9,10,11]:tint=SKY if j%3 else COOL
				else:tint=Color("#d7caba") if i%2 else Color("#cfc4b4")
				k.quad(prev[i],prev[i+1],rim[i+1],rim[i],tint,Vector3(c,0,z)-(rim[i]+rim[i+1])*.5)
			# Window mullions touch the outer frame at either end.
			for i in [9,10,11,12]:
				var a:=prev[i]+Vector3.DOWN*.28;var b:=rim[i]+Vector3.DOWN*.28
				k.rod(a,b,.34,SLATE,7)
		if j in [0,zl.size()-1]:
			var low:=Vector3(c,-18.,z)
			for i in rim.size()-1:k.tri(low,rim[i],rim[i+1],LINEN,Vector3.FORWARD if j==0 else Vector3.BACK)
		prev=rim

static func pattern_table(k,c:Vector3,xr:float,zr:float,angle:float,top:float):
	var basis_:=Basis(Vector3.UP,angle)
	var mid:=Vector3(c.x,top,c.z)
	var corner:Array=[]
	for i in 24:
		var a:=TAU*i/24
		var xx:=xr*signf(cos(a))*pow(absf(cos(a)),.71);var zz:=zr*signf(sin(a))*pow(absf(sin(a)),.70)
		corner.append(mid+basis_*Vector3(xx,0,zz))
	for i in corner.size():
		var l:Vector3=corner[i];var r:Vector3=corner[(i+1)%corner.size()]
		k.tri(mid,l,r,WOOD,Vector3.UP);k.tri(mid-Vector3.UP*1.5,l-Vector3.UP*1.5,r-Vector3.UP*1.5,OAK,Vector3.DOWN)
		k.quad(l,r,r-Vector3.UP*1.5,l-Vector3.UP*1.5,OAK,l+r-mid*2)
	for s0:float in [-1,1]:
		for s1:float in [-1,1]:
			var p:=mid+basis_*Vector3(xr*.52*s0,-1.5,zr*.55*s1);var f:=p+basis_*Vector3(s0*.82,0,s1*.82)
			f.y=-17.8;k.rod(f,p,.92,SLATE,8)
			k.rod(f-Vector3.UP*.2,f+Vector3.UP*.31,1.53,STEEL,10)

static func roll(k,p:Vector3,length:float,r:float,c:Color,direction:Vector3):
	var end:=p+direction.normalized()*length
	k.rod(p,end,r,c,20)
	for at:Vector3 in [p,end]:
		var sign_:float=-1 if at==p else 1.
		var ext:=direction.normalized()*sign_
		k.rod(at,at+ext*.10,r*.96,c.lightened(.13),20)
		k.rod(at+ext*.12,at+ext*.30,r*.25,OAK,12)
		k.rod(at+ext*.33,at+ext*.36,r*.14,SLATE,12)

static func bolts(k,p:Vector3):
	# Three actual fabric rolls stacked against a retaining rail, not
	# boxes with painted ends. The radius and contact height agree.
	var l:=Vector3(1,0,.12).normalized()
	for j in 2:roll(k,p+Vector3(0,3.,6.*j),16.-j*2,3.,ROSE if j==0 else BLUE,l)
	roll(k,p+Vector3(.6,8.20,3.),13.7,3.,PEARL,l)
	for side:float in [-1.,1.]:
		var zz:=3.+side*7.3
		k.rod(p+Vector3(0,.46,zz),p+Vector3(17,.46,zz),.50,WOOD)

static func tape(k,start:Vector3,end:Vector3):
	var axis:=start.direction_to(end);var side:=axis.cross(Vector3.UP)
	k.quad(start-side*1.22,start+side*1.22,end+side*1.22,end-side*1.22,GOLD,Vector3.UP)
	for i in 23:
		var at:=start.lerp(end,i/23.)
		var tip:=at+side*(.05 if i%4 else -.70)
		k.rod(at+side*1.07+Vector3.UP*.065,tip+Vector3.UP*.065,.07,SLATE,5)

static func tailor_form(k,p:Vector3,shade:Color):
	# A dress form on its own turned tripod: familiar dressmaker's silhouette.
	for i in 3:
		var a:=TAU*i/3.;k.rod(p+Vector3(cos(a)*4,.32,sin(a)*4),p+Vector3.UP*2.6,.65,WOOD,8)
	k.rod(p+Vector3.UP*1.8,p+Vector3.UP*13,.60,BRASS,10)
	var profile:Array[Vector2]=[Vector2(2.6,11.8),Vector2(4.7,13.6),Vector2(4.85,15.2),Vector2(3.0,18.),Vector2(3.5,20.),Vector2(5.5,22.5),Vector2(4.45,24.05),Vector2(1.58,25.45),Vector2(1.25,26.8),Vector2(0.,26.83)]
	for j in range(1,profile.size()):
		var a:=profile[j-1];var b:=profile[j]
		for i in 18:
			var l:=Vector3(cos(TAU*i/18),0,.67*sin(TAU*i/18));var r:=Vector3(cos(TAU*(i+1)/18),0,.67*sin(TAU*(i+1)/18))
			var c:=BRASS if j>=8 else (shade if i%6 else shade.darkened(.055))
			k.quad(p+l*a.x+Vector3.UP*a.y,p+r*a.x+Vector3.UP*a.y,p+r*b.x+Vector3.UP*b.y,p+l*b.x+Vector3.UP*b.y,c,l+r)
static func roof_height(x:float,z:float)->float:
	# Hanger plates land on the same faceted barrel sections as the visible
	# vault (not a flat guessed ceiling). A small mounting flange covers joints.
	var zz:Array=[36.,16.,-18.,-52.,-85.,-116.,-147.,-178.,-210.,-240.,-267.]
	var left:Array=[-38.,-51.,-60.,-72.,-86.,-92.,-78.,-60.,-53.,-47.,-38.]
	var right:Array=[39.,48.,54.,58.,60.,65.,83.,88.,74.,55.,42.]
	for i in range(1,zz.size()):
		if z>zz[i-1] or z<zz[i]:continue
		var f:=inverse_lerp(float(zz[i-1]),float(zz[i]),z)
		var l:=lerpf(float(left[i-1]),float(left[i]),f);var r:=lerpf(float(right[i-1]),float(right[i]),f)
		var c:float=(l+r)*.5;var w:float=(r-l)*.5
		for j in 12:
			var a:=PI-PI*j/12.;var b:=PI-PI*(j+1)/12.
			var x0:=c+w*cos(a);var x1:=c+w*cos(b)
			if x>=x0 and x<=x1:return 27.+35.*lerpf(sin(a),sin(b),inverse_lerp(x0,x1,x))
	return 52.

static func bodice(k,c:Vector3,along:Vector3,front:Vector3,scale_factor:float,paint:Color):
	# Paper pattern display: shoulder slope, cut-back armhole, waist dart and
	# flare. Not a generic flat partition. A dowel and real clothes rail hold
	# the panel above each hem sample; the exact pattern is the solid.
	var left:=[-9.3,-9.05,-7.5,-7.55,-9.2,-10.7,-10.6,-4.3,-2.6]
	var right:=[9.8,9.75,7.7,7.8,9.2,10.8,10.7,4.3,2.6]
	var level:=[0.,3.,9.,13.,17.,19.6,21.5,23.8,24.8]
	for i in range(1,left.size()):
		var aa:=c+(along*float(left[i-1])+Vector3.UP*float(level[i-1]))*scale_factor
		var ab:=c+(along*float(right[i-1])+Vector3.UP*float(level[i-1]))*scale_factor
		var ba:=c+(along*float(left[i])+Vector3.UP*float(level[i]))*scale_factor
		var bb:=c+(along*float(right[i])+Vector3.UP*float(level[i]))*scale_factor
		var d:=front*.25
		k.quad(aa,ab,bb,ba,paint.darkened(.025*(i%2)),front)
		k.quad(aa-d,ab-d,bb-d,ba-d,paint.darkened(.05),-front)
		k.quad(aa,ba,ba-d,aa-d,WOOD,-along);k.quad(ab,bb,bb-d,ab-d,WOOD,along)
		if i==1:k.quad(aa,ab,ab-d,aa-d,WOOD,Vector3.DOWN)
		if i==left.size()-1:k.quad(ba,bb,bb-d,ba-d,WOOD,Vector3.UP)
		seam(k,aa.lerp(ab,.055)+front*.11,ba.lerp(bb,.055)+front*.11,.09,PLUM,4)
		seam(k,ab.lerp(aa,.055)+front*.11,bb.lerp(ba,.055)+front*.11,.09,PLUM,4)
	for sign_:float in [-1,1]:
		var up:=c+Vector3.UP*18.4*scale_factor+along*sign_*5.4*scale_factor
		var tip:=c+Vector3.UP*8.0*scale_factor+along*sign_*3.6*scale_factor
		seam(k,up+front*.13,tip+front*.13,.10,PLUM,9)
		seam(k,up+along*1.3+front*.13,tip+front*.13,.10,PLUM,9)
	var top:=c+Vector3.UP*(25.38*scale_factor)
	k.rod(top-along*10.8*scale_factor,top+along*10.8*scale_factor,.49,OAK,9)
	for sign_:float in [-1,1]:
		var peg:=c+Vector3.UP*float(level[6])*scale_factor+along*sign_*8.0*scale_factor
		k.rod(peg,peg+Vector3.UP*(3.98*scale_factor),.29,BRASS,7)
		var sleeve:=top+along*sign_*8.1*scale_factor
		k.rod(sleeve,Vector3(sleeve.x,roof_height(sleeve.x,sleeve.z)+.13,sleeve.z),.23,STEEL,7)

static func laid_out(k,p:Vector3,s:float):
	# The dotted dress pattern lies flush ON the cutting mat. Notched paper
	# and its colored felt meet at a narrow but positive depth separation.
	var ground:=p
	var edge:Array[Vector3]=[]
	for v:Vector2 in [Vector2(-7.4,-7),Vector2(-4.3,-11),Vector2(-2.,-9.2),Vector2(1.,-9.3),Vector2(3.,-11),Vector2(7.7,-7),Vector2(5.,-2.0),Vector2(4.6,1.5),Vector2(8.,8.9),Vector2(6.,11.),Vector2(-7.,10.),Vector2(-5.1,1.),Vector2(-4.8,-1.6)]:
		edge.append(ground+Vector3(v.x,.09,v.y)*s)
	for i in edge.size():
		var a:=edge[i];var b:=edge[(i+1)%edge.size()]
		k.tri(ground+Vector3.UP*.09*s,a,b,PALE_PAPER,Vector3.UP)
		seam(k,a.lerp(ground,.06)+Vector3.UP*.14,b.lerp(ground,.06)+Vector3.UP*.14,.065,PLUM,5)
	# Triangular pressed chalk block and tailor's marking pencil.
	k.rod(ground+Vector3(5.,.21,0)*s,ground+Vector3(5.,.58,0)*s,1.12,TEAL,3)
	k.rod(ground+Vector3(7.,.32,-4.)*s,ground+Vector3(5.8,.32,2.1)*s,.18,BLUE,6)
const PALE_PAPER:=Color("#ded7ae")

static func scissors_rack(k,heel:Vector3):
	# Tailor's bent-handled shears hanging on two actual pegs. The blades
	# share a brass pivot and sit on opposite faces of the joint. Long
	# fabric shears have one round finger ring and one much larger oval.
	var c:=heel+Vector3.UP*24.5
	for dz:float in [-11.,11.]:
		k.rod(heel+Vector3(-2.,0,dz),heel+Vector3(-2.,41.,dz),.84,SLATE,8)
		k.rod(heel+Vector3(-2.,.35,dz-3.4),heel+Vector3(-2.,.35,dz+3.4),.68,PLUM,8)
	for y:float in [27.,35.]:
		k.rod(heel+Vector3(-2.,y,-12.8),heel+Vector3(-2.,y,12.8),1.15,WOOD,10)
	var axis:=Vector3.BACK;var up:=Vector3.UP
	var left:=c-axis*5.70+up*7.62;var right:=c+axis*6.45+up*8.85
	ring(k,left,axis*3.03,up*3.50,1.05,Color("#a95784"),20)
	ring(k,right,axis*3.41,up*5.42,1.22,Color("#b85887"),20)
	k.rod(left+axis*1.7-up*2.7,c-Vector3.RIGHT*.32,.89,PLUM,10,1.18)
	k.rod(right-axis*1.9-up*4.08,c+Vector3.RIGHT*.38,.99,PLUM,10,1.19)
	# Tapered blades have genuine cutting-tool silhouettes, blunt toy-scale
	# tips, flat backs, and solid tapered bevels rather than two silver rods.
	for sgn:float in [-1.,1.]:
		var pos:=c+Vector3.RIGHT*sgn*.42
		var lead:=pos+axis*sgn*7.25-up*17.2
		var poly:Array[Vector3]=[pos-axis*sgn*1.47+up*1.25,pos+axis*sgn*1.2+up*.25,lead+axis*sgn*.26,lead-axis*sgn*.26]
		for j in range(1,poly.size()-1):
			k.tri(poly[0],poly[j],poly[j+1],COOL,Vector3.RIGHT)
			k.tri(poly[0]-Vector3.RIGHT*.52,poly[j]-Vector3.RIGHT*.52,poly[j+1]-Vector3.RIGHT*.52,STEEL,Vector3.LEFT)
		for j in poly.size():
			var a:=poly[j];var b:=poly[(j+1)%poly.size()]
			k.quad(a,b,b-Vector3.RIGHT*.52,a-Vector3.RIGHT*.52,STEEL,a+b-2*pos)
	k.rod(c-Vector3.RIGHT*1.15,c+Vector3.RIGHT*1.03,1.38,BRASS,14)
	for z:float in [-6.9,5.7]:
		var y:=35.4 if z<0 else 38.4
		k.rod(heel+Vector3(-2.,35.,z),heel+Vector3(-2.,y,z),.77,WOOD,8)
		k.rod(heel+Vector3(-2.,y,z),heel+Vector3(1.,y,z),.54,STEEL,8)
		k.rod(heel+Vector3(1.,y,z),heel+Vector3(1.,y+.82,z),.58,BRASS,8)

static func measuring_coil(k,p:Vector3):
	# A wide cloth tape unspools flat onto the front table. Edge, readable
	# alternating ten/five-unit strokes and a brass end follow the curve.
	var line_:Array[Vector3]=[]
	for i in 27:
		var a:=TAU*.93*i/26
		line_.append(p+Vector3(4.4*cos(a),0,4.2*sin(a)))
	line_.append(p+Vector3(5.8,0,1.1));line_.append(p+Vector3(7.1,0,4.6));line_.append(p+Vector3(7.8,0,8.3));line_.append(p+Vector3(7.35,0,12.))
	var left:Vector3;var right:Vector3
	for i in line_.size():
		var at:=line_[i]
		var dir:Vector3=line_[mini(i+1,line_.size()-1)]-line_[maxi(0,i-1)]
		var side:=dir.normalized().cross(Vector3.UP)
		var la:=at-side*.94;var ra:=at+side*.94
		if i:
			k.quad(left,right,ra,la,GOLD if i%4 else BRASS,Vector3.UP)
			k.quad(left,la,la-Vector3.UP*.10,left-Vector3.UP*.10,WOOD,-side)
			k.quad(right,ra,ra-Vector3.UP*.10,right-Vector3.UP*.10,WOOD,side)
			var mark:=la.lerp(ra,.54 if i%4 else .23)
			k.rod(ra-side*.11+Vector3.UP*.05,mark+Vector3.UP*.05,.075,SLATE,5)
		left=la;right=ra

static func workshop(g):
	var skin=Ink.new();room(skin);solid(skin,g,"DaylightSampleLoft","break_floor")
	var fixtures=Ink.new()
	pattern_table(fixtures,Vector3(-9,0,-47),14,33,.25,-8.5)
	pattern_table(fixtures,Vector3(17,0,-175),18,38,-.29,-8.4)
	pattern_table(fixtures,Vector3(-13,0,-226),18,19,.34,-6.8)
	tape(fixtures,Vector3(-16.,-8.37,-65),Vector3(-5.,-8.37,-33))
	tape(fixtures,Vector3(16.,-8.22,-200.),Vector3(25.,-8.22,-161.))
	bolts(fixtures,Vector3(32.,-17.98,-50.))
	bolts(fixtures,Vector3(-71.,-17.98,-155.))
	bolts(fixtures,Vector3(46.,-17.98,-202.))
	tailor_form(fixtures,Vector3(32.0,-17.97,-80),PEARL)
	tailor_form(fixtures,Vector3(40.0,-17.97,-88),WINE)
	tailor_form(fixtures,Vector3(-36.0,-17.97,-191),BLUE)
	bodice(fixtures,Vector3(-11.,-7.,-173.5),Vector3.RIGHT,Vector3.BACK,1.43,PALE_PAPER)
	bodice(fixtures,Vector3(-55.,-7.,-54.),Vector3(.08,0,1).normalized(),Vector3.RIGHT,1.01,PEARL)
	bodice(fixtures,Vector3(60.,-10.,-142.),Vector3(.05,0,1).normalized(),Vector3.LEFT,.96,PALE_PAPER)
	laid_out(fixtures,Vector3(15.,-8.4,-178.0),.97)
	laid_out(fixtures,Vector3(-10.,-8.5,-48.),.72)
	scissors_rack(fixtures,Vector3(-65.5,-17.98,-99.))
	measuring_coil(fixtures,Vector3(-2.6,-8.37,-42.5))
	var struts=Ink.new()
	for r:Array in g.ENTRY+g.OUTER+[g.INNER[1]]+g.LAST:
		var at:Vector3=r[1]+support_pos(r)
		if r[2]=="pin":
			# Pin rack locations point away from the running corridor. The blue
			# pin is actually mounted in a pincushion, not hanging in empty air.
			var base:=Vector3(at.x-10.,-18.,at.z)
			struts.rod(base,base+Vector3.UP*3.7,3.2,WOOD,16,2.7)
			struts.rod(base+Vector3.UP*3.65,Vector3(base.x,at.y,base.z),1.02,TEAL,10)
			struts.rod(Vector3(base.x,at.y,at.z),at,.63,COOL,10,.43)
			ring(struts,Vector3(base.x,at.y-4.5,at.z),Vector3.RIGHT*2.2,Vector3.UP*2.2,.62,BLUE,12)
		else:
			var ytop:=roof_height(at.x,at.z)
			struts.rod(at,Vector3(at.x,ytop-.19,at.z),.20,STEEL,7)
			struts.rod(Vector3(at.x,ytop-.42,at.z),Vector3(at.x,ytop+.28,at.z),.75,SLATE,10)
	solid(struts,g,"RafterHangersAndPinRack","fixture")
	solid(fixtures,g,"CuttingTablesAndDressForms","break_floor")

static func blade(k,width:float,low:float,high:float,i:int):
	var base:=ROSE if i%2 else WINE
	# Pieced chevron fabric rather than a painted mesh on top of another mesh.
	# Divide the face into bands once; each triangle occupies exactly one band.
	for j in 9:
		var y0:float=lerpf(low,high,j/9.);var y1:float=lerpf(low,high,(j+1)/9.)
		var ink:Color=base
		if j in [1,6]:ink=PEARL
		elif j in [2,7]:ink=PLUM
		var a:=Vector3(0,y0,0);var b:=Vector3(-width,y0,0)
		var c:=Vector3(-width,y1,0);var d:=Vector3(0,y1,0)
		k.tri(a,b,c,ink,Vector3.BACK)
		k.tri(a,c,d,ink.lightened(.055) if j%2==i%2 else ink.darkened(.04),Vector3.BACK)
	k.rod(Vector3(0,high,0),Vector3(-width,high,0),.23,BRASS,7)
	k.rod(Vector3(0,low,0),Vector3(-width,low,0),.17,PLUM,7)
	k.rod(Vector3(0,high,0),Vector3(0,high+1.1,0),.18,COOL,7)
	# Open C saddle cups the fixed z=0 track as its hinge rolls in x.
	# Every even hinge remains on track; the alternating z-drifting hinge is
	# sewn to neighboring fabric, not falsely attached to the rail.
	if i%2==0:
		k.rod(Vector3(0,high+1.05,0),Vector3(0,high+1.9,0),.28,BRASS,8)

static func machine(g):
	var k=Ink.new()
	var hinge:Vector3=g.ROOT_HINGE
	var far:Vector3=hinge+Vector3.LEFT*g.PLEATS*g.PLEAT_W
	var track_y:float=g.HEM_HIGH+2.05
	k.rod(Vector3(far.x-.5,track_y,hinge.z),Vector3(hinge.x+4.,track_y,hinge.z),.48,STEEL,10)
	for x:float in [far.x,hinge.x+2.]:
		var h:=roof_height(x,hinge.z)
		k.rod(Vector3(x,track_y,hinge.z),Vector3(x,h-.25,hinge.z),.42,STEEL,8)
		k.rod(Vector3(x,h-.40,hinge.z),Vector3(x,h+.25,hinge.z),1.15,BRASS,10)
	# Giant enamel sewing machine body. A turned handwheel, open throat,
	# table, separate presser and needle make the working end identifiable.
	var base:=Vector3(9,-17.8,-107.)
	k.block(base+Vector3(4.,4.,0),Vector3(24.,8.,17.),TEAL)
	k.rod(base+Vector3(11.,7.9,0),base+Vector3(11.,36.,0),4.65,TEAL,14,4.0)
	k.rod(base+Vector3(11.,35.,0),base+Vector3(-5.,35.,0),4.1,TEAL,14,3.4)
	k.rod(base+Vector3(-5.,36.,0),base+Vector3(-5.,23.,0),3.45,BLUE,14,2.78)
	k.rod(base+Vector3(-5.,23.,0),base+Vector3(-5.,10.7,0),.39,COOL,10,.17)
	k.block(base+Vector3(-5.,9.,0),Vector3(4.2,1.1,3.),STEEL)
	ring(k,base+Vector3(17.,34.,0),Vector3.UP*7.,Vector3.BACK*7.,.98,STEEL,20)
	for j in 6:
		var a:=TAU*j/6.;k.rod(base+Vector3(17.,34.,0),base+Vector3(17.,34.+7.*sin(a),7.*cos(a)),.48,BRASS,7)
	k.rod(base+Vector3(11.,34.,0),base+Vector3(17.9,34.,0),1.20,STEEL,10)
	# Treadle hinge and rocker sit on a real hanging support fork.
	var pedal:Vector3=g.INNER[0][1]
	var top:=Vector3(pedal.x+6,35.9,pedal.z+1.4)
	for x:float in [-4.35,4.35]:
		var p:=pedal+Vector3(x,0,0);var y:=roof_height(p.x,p.z)
		k.rod(p,Vector3(p.x,y-.35,p.z),.36,STEEL,8)
		k.rod(Vector3(p.x,y-.46,p.z),Vector3(p.x,y+.3,p.z),.88,BRASS,9)
	# Two outboard sealed bearings, not an axle through the open toe space.
	for hand:float in [-1.,1.]:k.rod(pedal+Vector3.RIGHT*(4.78*hand),pedal+Vector3.RIGHT*(3.80*hand),.69,STEEL,10)
	k.rod(top,Vector3(top.x,roof_height(top.x,top.z)+.10,top.z),.43,STEEL,8)
	# Hem drum couples the turning shaft to the fabric carriage via a belt.
	var drive:=Vector3(hinge.x+1.6,track_y,hinge.z)
	k.rod(top,drive,.19,BRASS,7)
	k.rod(top+Vector3(0,1.25,0),drive+Vector3(0,1.25,0),.18,BRASS,7)
	k.rod(drive-Vector3.BACK*.13,drive+Vector3.BACK*.42,1.15,BRASS,12)
	solid(k,g,"TreadleMachineAndTraverse","break_floor")
	for i in g.PLEATS:
		var fabric=Ink.new();blade(fabric,g.PLEAT_W,g.HEM_LOW,g.HEM_HIGH,i)
		var f:=solid(fabric,g,"HemPleat%d"%i,"break_floor")
		f.get_node("PhysicalFace").set_meta("pivot",f)
		g.folds.append(f)
	var plate=Ink.new()
	# Vertical treadle tap with interrupted perforation rows, like cast-iron
	# sewing treadles. The hole is a hole, not a transparent collider.
	for s:float in [-1,1]:
		plate.rod(Vector3(4.04*s,0,0),Vector3(4.04*s,0,3.85),.52,BRASS,9)
	plate.rod(Vector3(-4.04,0,3.85),Vector3(4.04,0,3.85),.73,GOLD,10)
	for end:float in [-1,1]:plate.rod(Vector3(end*2.4,0,3.85),Vector3(end*3.26,0,3.85),.79,PEARL,10)
	for j in 6:plate.rod(Vector3(-3.35+j*1.35,0,0),Vector3(-3.35+j*1.35,0,3.70),.30,BRASS,7)
	g.treadle=solid(plate,g,"BrassTreadle","fixture",pedal);g.treadle.get_node("PhysicalFace").set_meta("pivot",g.treadle)
	var arm=Ink.new();arm.rod(Vector3.ZERO,Vector3(-3.75,0,0),.65,GOLD,10)
	g.drive_arm=solid(arm,g,"StitchRocker","fixture",top);g.drive_arm.get_node("PhysicalFace").set_meta("pivot",g.drive_arm)
	var rod=Ink.new();rod.rod(Vector3.ZERO,Vector3.UP*8.8,.24,COOL,8)
	g.rod=solid(rod,g,"TreadleConnectingRod","fixture");g.rod.get_node("PhysicalFace").set_meta("pivot",g.rod)
	var tube=Ink.new();tube.rod(Vector3.DOWN*6.3,Vector3.ZERO,.43,BRASS,9)
	g.rod_sleeve=solid(tube,g,"TreadleSleeve","fixture");g.rod_sleeve.get_node("PhysicalFace").set_meta("pivot",g.rod_sleeve)

static func pattern_weight(g,p:Vector3):
	var k=Ink.new();var base:=p-Vector3.UP*4.8
	k.rod(base-Vector3.UP*.54,base+Vector3.UP*.16,4.3,BLUE,18)
	k.rod(base+Vector3.UP*.16,base+Vector3.UP*.48,4.0,PEARL,18,3.70)
	var n:=solid(k,g,"TailorsPatternWeight","finish_pad");n.get_node("PhysicalFace").add_to_group("break_floor")
	var stem=Ink.new()
	stem.rod(Vector3(base.x,-6.82,base.z),base-Vector3.UP*.56,2.1,TEAL,12)
	solid(stem,g,"ScaleFoot","break_floor")
