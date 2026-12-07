extends RefCounted
## Real basin geometry: the lake polygon and the first bank ring share each
## edge. Buoys are tall, ballasted race markers; sailor's eyes ride on masts,
## not sky-red rectangles. Every built solid uses its own visible triangles.
const Brush := preload("res://expansion/PinMuseumScenery.gd")
const Water := preload("res://WaterLook.gd")
const L := 1<<8
const TEAL := Color("#388c80")
const CELADON := Color("#92cdbc")
const RED := Color("#db654f")
const GOLD := Color("#edbd61")
const IVORY := Color("#fff0cf")
const INK := Color("#334e59")
const WOOD := Color("#b88f65")
const CEDAR := Color("#915c49")
const BASIN := Vector3(53,0,-154)
const STEPS := 112
const UP := Vector3.UP
const X := Vector3.RIGHT
const Z := Vector3.BACK

static func solid(mesh: MeshInstance3D, layer: int, kind: String) -> StaticBody3D:
	var body:=StaticBody3D.new()
	body.name="PhysicalSurface"
	body.collision_layer=layer
	body.collision_mask=0
	body.add_to_group(kind)
	mesh.add_child(body)
	var shape:=CollisionShape3D.new()
	var triangles:=mesh.mesh.create_trimesh_shape()
	triangles.backface_collision=true
	shape.shape=triangles
	body.add_child(shape)
	return body

static func edge(a: float) -> Vector3:
	var s:=1.+.093*sin(3.*a+.22)+.08*cos(2.*a+.63)+.038*sin(7.*a-2.25)
	return BASIN+Vector3(141.*s*cos(a)+13.*sin(a),0,228.*s*sin(a))

static func shore(a: float, r: float, water_y: float) -> Vector3:
	var p:=BASIN.lerp(edge(a),r)
	var shelves:=smoothstep(1.,1.09,r)
	var foothills:=smoothstep(1.11,1.58,r)
	var back:=smoothstep(1.46,2.74,r)
	var hills:=.39+.44*pow(.5+.5*sin(3.*a-.57),1.85)+.22*cos(9.*a-.96)
	p.y=water_y+shelves*(3.6+.65*sin(5.0*a))+foothills*(4.8+9.5*hills)+back*(18.+32.*hills)
	return p

static func basin(g):
	var lake:=Brush.new()
	var land:=Brush.new()
	var bands:=[1.,1.023,1.054,1.092,1.145,1.24,1.39,1.60,1.89,2.25,2.74,3.43,4.4]
	var shades:=[Color("#d8caa0"),Color("#bfba82"),Color("#a3ab78"),Color("#83a178"),Color("#78936d"),Color("#708c68"),
		Color("#6e8a68"),Color("#6b8978"),Color("#6e8e80"),Color("#7b9990"),Color("#8caaa6"),Color("#8caaa6")]
	for i in STEPS:
		var a:=TAU*i/STEPS
		var b:=TAU*(i+1)/STEPS
		lake.tri(BASIN+UP*g.WATER_Y,shore(a,1.,g.WATER_Y),shore(b,1.,g.WATER_Y),CELADON,UP)
		for j in bands.size()-1:
			var tint: Color=shades[j]
			tint=tint.lightened(.035*(1.+sin(a*12.+j*.43))*float(j<8))
			land.quad(shore(a,bands[j],g.WATER_Y),shore(b,bands[j],g.WATER_Y),
				shore(b,bands[j+1],g.WATER_Y),shore(a,bands[j+1],g.WATER_Y),tint,UP)
	var m:=lake.flush(g,"RegattaLakeWater")
	var surface:=Water.surface("level4")
	Water.tint(surface,"#235369","#539894","#cfeae0",.81,.57,.99,.24)
	m.material_override=surface
	var liquid:=solid(m,g.WATER_LAYER,"water")
	liquid.set_meta("pool_bounds",AABB(Vector3(-121.,g.WATER_Y-16.,-429.),Vector3(362.,16.,550.)))
	solid(land.flush(g,"RoundedLakeBank"),L,"break_floor")

static func circle_ring(k,c: Vector3,u: Vector3,v: Vector3,r: float,shade: Color,bands:=false):
	for n in 18:
		var a:=TAU*n/18.
		var b:=TAU*(n+1)/18.
		var tint:=IVORY if bands and n%6 in [0,1] else shade
		k.rod(c+u*cos(a)+v*sin(a),c+u*cos(b)+v*sin(b),r,tint,8)

static func boom(k,a: Vector3,b: Vector3,r: float,base: Color):
	for j in 5:
		k.rod(a.lerp(b,j/5.),a.lerp(b,(j+1)/5.),r,IVORY if j%2 else base,9)

static func shaped_grip(g,row: Array,tint: Color) -> Dictionary:
	var k:=Brush.new()
	var style: String=row[3]
	var foot:=Vector3(0,.9,0)
	match style:
		"hook":
			var pts:=[Vector3(-3.9,1.63,.34),Vector3(-3.8,.17,.34),Vector3(-2.73,-1.36,.12),Vector3(-.98,-2.03,0),Vector3(.92,-1.6,-.25),Vector3(2.21,-.43,-.25),Vector3(2.34,.96,-.25)]
			for j in pts.size()-1:k.rod(pts[j],pts[j+1],.79,IVORY if j in [1,4] else tint,9)
			k.rod(pts[0],Vector3(0,2.31,0),.72,tint,9)
			foot=Vector3(0,2.25,0)
		"spreader","start","oar":
			var r:=5.2 if style!="oar" else 3.55
			boom(k,-X*r,X*r,.65,tint)
			k.rod(-UP*.19,UP*1.67,.68,INK,8)
			for s: float in [-1.,1.]:
				var x:=X*s*r*.83
				k.rod(x-UP*.3,x+UP*.78+X*s*.62,.57,tint,8)
				k.rod(x+UP*.75,x+UP*1.54+X*s*.25,.47,IVORY,8)
				if style=="oar":k.rod(x-UP*1.08,x+UP*.34,1.28,tint,9,1.04)
				elif style=="start":
					k.tri(x-UP*.49,x+Vector3(-1.45,-.49,-.08),x+Vector3(-.64,-2.17,-.08),GOLD,Z)
			foot=UP*1.61
		"ring","shackle":
			var u:=X*(3.75 if style=="ring" else 2.77);var v:=UP*2.65
			circle_ring(k,UP*.16,u,v,.76,tint,true)
			k.rod(-X*2.18-UP*.62,X*2.17-UP*.62,.39,IVORY,8)
			foot=UP*3.3
		"yoke":
			k.rod(Vector3(-4.55,.58,0),Vector3(4.55,.58,0),.71,tint,9)
			for s:float in [-1.,1.]:
				var p:=X*s*3.8
				k.rod(p+UP*.58,p+UP*1.87+.76*X*s,.48,IVORY,9)
				circle_ring(k,p-UP*.22,UP*1.13,Z*.93,.43,tint)
			k.rod(UP*.49,UP*1.92,.76,INK,10)
			foot=UP*1.86
		"bell":
			k.rod(-UP*1.98,-UP*1.36,1.22,INK,12)
			k.rod(-UP*1.41,-UP*.95,2.98,GOLD,14,2.77)
			k.rod(-UP*.95,UP*.79,2.77,GOLD,14,1.54)
			k.rod(UP*.79,UP*1.53,1.54,IVORY,14,.90)
			k.rod(UP*1.49,UP*2.08,.60,INK,9)
			k.rod(-X*3.54+UP*.69,-X*4.79+UP*.69,.38,IVORY,7)
			k.rod(-X*3.54+UP*.69,UP*1.97,.61,tint,9)
			foot=UP*2.0
		"crown":
			k.rod(-UP*1.7,-UP*.81,2.4,tint,12,3.81)
			k.rod(-UP*.81,UP*.52,3.81,IVORY,12)
			k.rod(UP*.52,UP*1.86,3.81,tint,12,2.15)
			for x:float in [-1.55,1.55]: k.rod(X*x+UP*1.64,X*x+UP*2.69,.33,INK,8)
			k.rod(UP*2.68-X*1.75,UP*2.68+X*1.75,.40,INK,8)
			foot=UP*2.65
		"winch":
			k.rod(-X*3.39,X*3.39,1.11,INK,10)
			for j in 7:k.rod(X*(-2.66+.74*j),X*(-2.37+.74*j),1.51,GOLD if j%2==0 else IVORY,11)
			for x:float in [-3.55,3.14]:k.rod(X*x,X*(x+.40),2.28,tint,14)
			k.rod(X*3.57,Vector3(4.36,1.97,0),.49,INK,9)
			k.rod(Vector3(4.35,1.94,0),Vector3(5.,2.31,-.08),.6,IVORY,8)
			k.rod(UP*.49,UP*2.08,.54,tint,9)
			foot=UP*2.04
		"triangle":
			# A jib headboard, wide enough for a thumb but genuinely hollow.
			var p:=Vector3(-4.54,-1.75,.02)
			var q:=Vector3(4.59,-1.75,.02)
			var cap:=Vector3(.16,3.41,-.34)
			boom(k,p,q,.69,GOLD)
			k.rod(p,cap,.69,GOLD,11)
			k.rod(q,cap,.69,GOLD,11)
			k.rod(cap,cap+UP*.52,.71,IVORY,9,.47)
			foot=cap+UP*.49
	var m:=k.flush(g,row[0]);m.position=row[1]
	var body:=solid(m,1,"fixture")
	if style=="triangle":
		g.receiver=m
		g.receiver_body=body
	return {"mesh":m,"foot":foot}

static func hull(k,p: Vector3,basis: Basis,w: float,length_: float,shade: Color,cat:=false):
	# Ballasted race tender, tinted sideboard and pointed bow welded to the
	# deck. p is the actual deck elevation.
	var outline:=[Vector2(0,-1),Vector2(.69,-.64),Vector2(1.,-.13),Vector2(.95,.66),Vector2(.72,1.),Vector2(-.72,1.),Vector2(-.95,.66),Vector2(-1.,-.13),Vector2(-.69,-.64)]
	for j in outline.size():
		var u:Vector2=outline[j];var v:Vector2=outline[(j+1)%outline.size()]
		var a:=p+basis*Vector3(u.x*w,0,u.y*length_);var b:=p+basis*Vector3(v.x*w,0,v.y*length_)
		var a0:=p+basis*Vector3(u.x*w*.67,-2.38,u.y*length_*.86)
		var b0:=p+basis*Vector3(v.x*w*.67,-2.38,v.y*length_*.86)
		var n:=a+b-2.*p
		k.tri(p,a,b,IVORY if cat else WOOD,UP)
		k.quad(a,b,b0,a0,shade,n)
		k.tri(p-UP*2.38,a0,b0,INK,-UP)
		k.rod(a+UP*.05,b+UP*.05,.135,IVORY,6)

static func shield(k,a: Vector3,b: Vector3,c: Vector3,shade: Color,trim: Color,flip: bool):
	# Slightly bowed 3-panel triangular fabric, using shared vertices.
	var vectors:=[a,a.lerp(b,.33).lerp(c,.045),a.lerp(b,.69).lerp(c,.077),b]
	for j in 3:k.tri(vectors[j],vectors[j+1],c,shade if (j%2==0)!=flip else trim,Z)
	k.rod(a,b,.14,trim,6)
	k.rod(a,c,.14,trim,6)
	k.rod(b,c,.14,trim,6)

static func bearings(g):
	var rigs:=Brush.new();var pennants:=Brush.new();var bank_boats:=Brush.new()
	var j:=0
	var attach_notes: Array[Dictionary]=[]
	for row: Array in g.ENTRY+g.OUTSIDE+g.INSIDE+g.RECOVERY+g.HOME:
		var p: Vector3=row[1];var flavor: String=row[3]
		var tint:=GOLD if row in g.INSIDE else (TEAL if j%5 in [0,1,4] else RED)
		var piece:=shaped_grip(g,row,tint)
		if j==0:g.mark_first_beam(piece.mesh)
		var side:=signf(sin(j*1.9+.88))
		# Used true offsets, never underneath the center of a planned swing.
		var base:=Vector3(p.x+(10.8+j%3)*side,g.WATER_Y+1.94,p.z+2.8*cos(j*1.72))
		match String(row[0]):
			"PierCraneHook":base=Vector3(-10.8,g.WATER_Y+1.9,-24.8)
			"LaunchSpreader":base=Vector3(25.9,g.WATER_Y+2.0,-46.)
			"BellBuoy":base=Vector3(46.3,g.WATER_Y+2.0,-83.9)
			"ClubRescueRing":base=Vector3(65.,g.WATER_Y+2.05,-65.2)
			"RedPortCrown":base=Vector3(109.9,g.WATER_Y+2.0,-82.)
			"StartPennantSpreader":base=Vector3(65.4,g.WATER_Y+1.9,-96.)
			"CommitteeSailRing":base=Vector3(102.5,g.WATER_Y+2.1,-148.6)
			"SafetyPontoonWinch":base=Vector3(58.,g.WATER_Y+2.0,-152.)
			"WillowMooringHook":base=Vector3(3.4,g.WATER_Y+2.,-215.5)
			"NorthGeneralAlarm":base=Vector3(9.9,g.WATER_Y+2.0,-235.4)
			"FarReedSpreader":base=Vector3(25.4,g.WATER_Y+2.,-252.5)
			"JuniorsRiggingYoke":base=Vector3(36.3,g.WATER_Y+2.,-251.3)
			"CoralFinial":base=Vector3(69.9,g.WATER_Y+2.,-254.3)
			"CanoeCoxwainRing":base=Vector3(88.6,g.WATER_Y+2.,-268.9)
			"CoxwainOarlock":base=Vector3(66.,g.WATER_Y+2.,-190.)
			"GreenRoundingBuoy":base=Vector3(32.,g.WATER_Y+2.,-193.7)
			"SafetyBoatShackle":base=Vector3(21.9,g.WATER_Y+2.,-173.5)
			"FinishBeamTraveler":base=Vector3(125.9,g.WATER_Y+2.,-304.)
		var contact: Vector3=p+piece.foot
		var mast:=Vector3(base.x,p.y+4.95+.64*(j%3),base.z)
		var b:=Basis(UP,-.75+sin(j*1.26)*.8)
		if flavor in ["crown","bell","start"]:
			# Coke-bottle shaped buoy with real bolted tripod and visible ballast.
			bank_boats.rod(base-UP*2.65,base-UP*.65,3.25,INK,14,5.6)
			bank_boats.rod(base-UP*.65,base+UP*.01,5.6,tint,14)
			bank_boats.rod(base,base+UP*.78,5.6,tint,14,4.3)
			bank_boats.rod(base+UP*.72,base+UP*1.21,4.4,IVORY,14,3.7)
			for t in 3:
				var a:=TAU*t/3.
				var pt:=Vector3(cos(a),0,sin(a))
				rigs.rod(base+pt*2.81+UP*.79,base+pt*.5+UP*11.2,.43,INK,7)
				rigs.rod(base+pt*2.84+UP*.73,base+pt*3.41+UP*.91,.54,IVORY,8)
			rigs.rod(base+UP*10.96,mast,.65,tint,10,.40)
			rigs.rod(mast-UP*.53,mast+UP*.04,.55,IVORY,9)
		else:
			# The rest hang from actual working boats or boarded race pontoons.
			var cat:=flavor in ["triangle","winch","oar"]
			if cat:
				for side_:float in [-1.,1.]:
					hull(bank_boats,base+b.x*side_*2.54,b,1.58,9.4 if flavor=="triangle" else 7.1,tint,true)
				bank_boats.block(base-UP*.33,Vector3(7.46,.67,8.25),WOOD,b)
				for t:float in [-1.,1.]:
					bank_boats.rod(base+b.z*t*3.81+UP*.11-b.x*3.45,base+b.z*t*3.81+UP*.11+b.x*3.45,.23,IVORY,8)
			else:
				hull(bank_boats,base,b,3.06,6.15+float(j%3),tint)
				bank_boats.block(base+b.z*2.1+UP*.31,Vector3(3.31,.62,1.22),IVORY,b)
			rigs.rod(base-UP*.07,mast,.56,INK,9,.34)
			rigs.rod(base-UP*.01,base+UP*1.26,.86,WOOD,10)
			for t:float in [-1.,1.]:
				rigs.rod(base+b.z*t*3.48+UP*.05,mast-UP*.77,.115,INK,6)
			# So there is never a sail draped through the swing, the sail
			# extends away from its world-space attachment to the grip.
			var away:=Vector3(base.x-p.x,0,base.z-p.z).normalized()
			var foot:=base+UP*4.22
			var sheet:=foot+away*(6.8 if flavor=="triangle" else 5.8)+UP*.49
			var top:=mast-UP*6.18
			shield(pennants,foot,sheet,top,IVORY,tint.lightened(.17),j%2==0)
			rigs.rod(foot,sheet,.34,WOOD,8)
			rigs.rod(sheet,base+away*2.+UP*.02,.12,INK,6)
		var bend:=mast.lerp(Vector3(contact.x,mast.y,contact.z),.75)
		rigs.rod(mast,bend,.47,IVORY,9)
		rigs.rod(bend,contact,.42,tint,9)
		rigs.rod(mast-UP*4.23,bend,.23,INK,7)
		var plate:=bend.lerp(contact,.5)
		rigs.rod(plate+(bend-contact).normalized()*.33,plate-(bend-contact).normalized()*.33,.51,INK,8)
		attach_notes.append({"target":row[0],"contact":contact,"mast":mast,"base":base})
		j+=1
	g.set_meta("regatta_mounts",attach_notes)
	solid(rigs.flush(g,"ClubRiggingAndBuoyCages"),L,"break_floor")
	solid(bank_boats.flush(g,"BallastedDinghiesAndPontoons"),L,"break_floor")
	solid(pennants.flush(g,"ClothBoatSails"),L,"break_floor")

static func gate(g):
	var stands:=Brush.new();var lenses:=Brush.new()
	for side: float in [-1.,1.]:
		var x:float=g.GATE_LEFT if side<0. else g.GATE_RIGHT
		var p:=Vector3(x,g.WATER_Y+1.55,g.GATE_Z)
		var tint:=RED if side<0. else TEAL
		stands.rod(p-UP*2.6,p-UP*.25,3.55,INK,14,4.55)
		stands.rod(p-UP*.3,p+UP*.25,4.61,tint,14)
		stands.rod(p+UP*.21,p+UP*.91,4.52,IVORY,14,3.58)
		for j in 8:
			var t:=j/8.
			var u:=(j+1.)/8.
			var y:=lerpf(p.y,g.GATE_TOP+1.4,t)
			var yy:=lerpf(p.y,g.GATE_TOP+1.4,u)
			stands.rod(Vector3(x,y,g.GATE_Z),Vector3(x,yy,g.GATE_Z),lerpf(1.11,.53,t),IVORY if j%2 else tint,12,lerpf(1.11,.53,u))
		var top:=Vector3(x,g.GATE_TOP+1.32,g.GATE_Z)
		stands.rod(top,top+UP*.54,1.02,GOLD,11)
		var f:=top+UP*.68
		var tip:=f+Vector3(side*7.8,-1.62,-.89)
		shield(stands,f,tip,f-UP*3.53,IVORY,GOLD,side>0.)
		for yy: float in [-5.,1.5,8.0,14.5]:
			var c:=Vector3(x,yy,g.GATE_Z+1.04)
			stands.rod(c-Z*.43,c+Z*.11,.73,INK,9)
			lenses.rod(c+Z*.085,c+Z*.28,.60,IVORY,9)
		var sign_center:=Vector3(x+side*2.87,14.8,g.GATE_Z+.11)
		stands.rod(sign_center-X*side*3.12,sign_center-X*side*1.7,.28,INK,8)
		stands.block(sign_center,Vector3(4.95,2.32,.31),INK)
		Brush.label(g,sign_center+Z*.18,"START",.026,IVORY)
	solid(stands.flush(g,"StripedRegattaStartPosts"),L,"break_floor")
	var lm:=lenses.flush(g,"RaceStartSignalLenses")
	solid(lm,L,"break_floor")
	g.signal_lenses=lm
	var sm:=StandardMaterial3D.new()
	sm.roughness=.78
	sm.emission=GOLD
	g.signal_material=sm
	lm.material_override=sm

static func start(g):
	var k:=Brush.new()
	for x:float in [-10.2,10.2]:
		for z:float in [1.,8.2]:
			k.rod(Vector3(x,g.WATER_Y-3.8,z),Vector3(x,-.36,z),.74,CEDAR,10)
			k.rod(Vector3(x,g.WATER_Y+.7,z),Vector3(x,-.65,z+3.4),.37,WOOD,8)
		k.rod(Vector3(x,-.42,9.9),Vector3(x,-.42,-1.66),.68,INK,9)
	for z:float in [-1.81,1.05,3.91,6.77,9.63]:
		k.block(Vector3(0,-.625,z),Vector3(21.96,.29,2.86),WOOD.lightened(.06 if z>2. else 0.))
	# Boathouse launch banner and rail in safe positions behind the launch.
	for x:float in [-11.2,11.2]:
		k.rod(Vector3(x,-.58,6.8),Vector3(x,10.7,6.8),.47,INK,8)
		k.rod(Vector3(x,-.45,-.82),Vector3(x,2.76,-.82),.38,INK,8)
		k.rod(Vector3(x,2.7,-.8),Vector3(x,2.7,6.8),.27,IVORY,7)
	k.rod(Vector3(-11.2,10.35,6.8),Vector3(11.2,10.35,6.8),.35,INK,9)
	k.block(Vector3(0,8.59,6.8),Vector3(20.8,3.40,.38),TEAL)
	Brush.label(g,Vector3(0,8.62,6.56),"LAKE REGATTA",.044,IVORY,PI)
	solid(k.flush(g,"ClubLaunchJetty"),L,"break_floor")

static func finish(g):
	var k:=Brush.new()
	var p: Vector3=g.PAPER-UP*3.83
	var b:=Basis(UP,-.45)
	# Upper finish deck and tapered eaves are real geometry; approach from
	# the north-west opening, no obstruction on the player's landing arc.
	var pad:=p+Vector3(3.1,0,-4.85)
	k.disc(pad-UP*.38,10.4,8.3,.79,WOOD,INK,28)
	k.disc(pad-UP*1.15,8.45,6.48,1.15,INK,TEAL,24)
	for x: float in [-7.45,7.45]:
		for z: float in [-5.2,5.2]:
			var a:=pad+b*Vector3(x*.79,-.78,z*.86)
			k.rod(a,a-UP*23.,.63,CEDAR,9)
			k.rod(a,a-UP*.85+b.x*x*.49,.32,WOOD,7)
	var rear:=pad+b.z*(-6.08)
	for side:float in [-1.,1.]:
		var flat:=rear+b.x*side*7.27
		k.rod(flat-UP*.52,flat+UP*9.21,.58,INK,9)
		k.rod(flat+UP*7.46,flat-b.x*side*3.04+UP*8.87,.30,IVORY,7)
	k.rod(rear-b.x*7.27+UP*8.78,rear+b.x*7.27+UP*8.78,.58,INK,11)
	k.block(rear+UP*10.03,Vector3(14.8,2.83,.59),RED,b)
	Brush.label(g,rear+UP*10.11+b.z*.34,"ROLL REGATTA",.029,IVORY,-.45)
	for j in 7:
		var a:=rear+b.x*(-7.82+j*2.57)+UP*8.32
		k.tri(a,a+b.x*1.58,a+b.x*.78-UP*1.91,TEAL if j%2 else GOLD,b.z)
	# The shared finish sweep checks both groups when paper collection and
	# valid top contact arrive in the same tick. Side impacts still wreck.
	solid(k.flush(g,"CommitteeFinishJetty"),L,"finish_pad").add_to_group("break_floor")

static func shoreline_scenery(g):
	var brush:=Brush.new();var rock:=Brush.new();var reed:=Brush.new()
	for j in 100:
		var a:=(j+.26)*TAU/100.
		var p:=shore(a,1.113+.032*sin(j*1.37),g.WATER_Y)
		var shade:=Color("#819561").lerp(Color("#8eaa6c"),.5+.5*sin(j*.65))
		for i in 4:
			var t:=i*TAU/4.+j*.09
			var b:=p+Vector3(cos(t),-.17,sin(t))*(.71+.45*i)
			reed.rod(b,b+Vector3(cos(t)*.4,1.11+.16*i,sin(t)*.48),.082,shade,5,.031)
		if j%3==1:
			rock.rod(p-UP*.42,p+UP*.97,1.8+.7*((j%7)/7.),Color("#a7a68c"),7,.85)
		var q:=shore(a,1.19+.16*(.5+.5*cos(j*1.83)),g.WATER_Y)
		var tall:=8.4+3.2*sin(1.71*j)+3.45*(.5+.5*sin(.29*j))
		brush.rod(q-UP*.25,q+UP*tall*.79,.39,CEDAR,6,.24)
		for layer in 3:
			var yy:=tall*(.31+.21*layer)
			var rr:=tall*(.28-.065*layer)
			brush.rod(q+UP*yy,q+UP*(yy+tall*.33),rr,Color("#58806b").lightened(.075*layer+.025*(j%3)),7,maxf(.10,rr*.095))
		if j%3==2:
			var v:=shore(a+.017,1.36+.082*sin(j*.648),g.WATER_Y)
			var h:=6.4+(j%6)*.68
			brush.rod(v-UP*.13,v+UP*h*.63,.39,WOOD,6)
			brush.rod(v+UP*h*.38,v+UP*h,1.9+(j%4)*.31,Color("#89a176"),9,1.24)
			brush.rod(v+UP*h,v+UP*(h+.83),1.25,Color("#97af7d"),9,.22)
	var rock_mesh:=rock.flush(g,"ShoreGravelAndBoulders")
	solid(rock_mesh,L,"break_floor")
	solid(brush.flush(g,"ForestEdge"),L,"break_floor")
	# Stems can bend, but are outside the play area and have true touch
	# triangles rather than contributing an invisible collision sheet.
	solid(reed.flush(g,"ReedBeds"),L,"break_floor")

static func clubhouse(g):
	# Boat club and junior sailing sheds occupy actual dry lakeside shelves,
	# above a shallow slip with piers grounded in the same sloping bank.
	var k:=Brush.new()
	for j in 3:
		var a:=.18-.244*j
		var p:=shore(a,1.13+.019*j,g.WATER_Y)+UP*.61
		var toward:=p.direction_to(BASIN)
		var yaw:=atan2(toward.x,toward.z)
		var b:=Basis(UP,yaw)
		var w:=11.7 if j==0 else 7.9
		var d:=8.1 if j==0 else 6.5
		var h:=8.0 if j==0 else 5.2
		var paint:=Color("#9d5145") if j==0 else (TEAL if j==1 else Color("#b4825f"))
		k.disc(p-UP*.17,w*1.33,d*1.48,.62,WOOD,INK,24)
		k.block(p+UP*(h*.5),Vector3(w*2.,h,d*2.),paint,b)
		# Open triangular end gables and zinc standing seams, not a second
		# surface on top of the roof. Gutters meet the fascia at its edge.
		var l:=p-b.x*(w+.7)+UP*h
		var r:=p+b.x*(w+.7)+UP*h
		var top:=p+UP*(h+3.8)
		for side: float in [-1.,1.]:
			var o:=b.z*side*(d+.68)
			k.tri(l+o,r+o,top+o,IVORY,b.z*side)
		for rib in 8:
			var z0:=lerpf(-d-.8,d+.8,rib/8.)
			var z1:=lerpf(-d-.8,d+.8,(rib+1.)/8.)
			var slate:=Color("#566f69").lightened(.06*(rib%3))
			k.quad(l+b.z*z0,top+b.z*z0,top+b.z*z1,l+b.z*z1,slate,UP)
			k.quad(r+b.z*z0,r+b.z*z1,top+b.z*z1,top+b.z*z0,slate,UP)
			k.rod(l+b.z*z0,top+b.z*z0,.11,INK,6)
			k.rod(r+b.z*z0,top+b.z*z0,.11,INK,6)
		for x:float in [-.72,0.,.72]:
			var f:=p+b.x*x*w+b.z*(d+.11)
			k.block(f+UP*h*.43,Vector3(w*.55,h*.63,.2),INK,b)
			for r2 in 3:
				k.block(f+UP*(h*.33+r2*.5)+b.z*.14,Vector3(w*.44,.082,.12),CELADON,b)
		for side:float in [-1.,1.]:
			var end:=p+b.x*side*w*.73+b.z*(d+3.9)
			k.rod(end-UP*7.15,end+UP*.02,.58,CEDAR,8)
		if j==0:
			Brush.label(g,p+b.z*(d+.27)+UP*(h+1.24),"REGATTA CLUB",.039,IVORY,yaw)
	solid(k.flush(g,"ShorelineBoatClub"),L,"break_floor")

static func build(g):
	basin(g)
	shoreline_scenery(g)
	clubhouse(g)
	start(g)
	bearings(g)
	gate(g)
