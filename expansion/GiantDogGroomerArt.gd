extends RefCounted
## Matte enamel wash stations, rounded porcelain and a terrier as the landmark.
## Painted faces and the real contacts come from the same triangle batches.
const K:=preload("res://expansion/PinMuseumScenery.gd")
const L:=1<<8
const X:=Vector3.RIGHT
const Y:=Vector3.UP
const Z:=Vector3.BACK
const CREAM:=Color("#ffedc9")
const MINT:=Color("#85c7af")
const DEEP:=Color("#385b65")
const JADE:=Color("#397e78")
const SALMON:=Color("#e58e77")
const HONEY:=Color("#ffbb49")
const OAT:=Color("#d09f70")
const INK:=Color("#433e46")
const ROOF:=54.
const FLOOR:=-18.
static func solid(m:MeshInstance3D,layer:int,group:String,label:="Solid")->StaticBody3D:
	var body:=StaticBody3D.new(); body.name=label
	body.collision_layer=layer;body.collision_mask=0;body.add_to_group(group);m.add_child(body)
	var c:=CollisionShape3D.new();var shape:=m.mesh.create_trimesh_shape();shape.backface_collision=true
	c.shape=shape;body.add_child(c);return body
static func solid_batch(kit,host:Node3D,label:String,layer:=1|L,group:="break_floor")->MeshInstance3D:
	var m:MeshInstance3D=kit.flush(host,label);solid(m,layer,group);return m
static func hoop(k,c:Vector3,rx:float,ry:float,r:float,tone:Color,n:=12):
	for i in n:
		var a:=TAU*i/n;var b:=TAU*(i+1)/n
		k.rod(c+X*(cos(a)*rx)+Y*(sin(a)*ry),c+X*(cos(b)*rx)+Y*(sin(b)*ry),r,tone,8)
static func hook(host:Node3D,row:Array)->MeshInstance3D:
	var k:=K.new();var style:String=row[3]
	var col:=HONEY if style in ["bow","dryer"] else SALMON
	match style:
		"shower":
			k.rod(-X*4.5,X*4.5,.68,CREAM,10)
			for i:int in [-1,1]:k.rod(i*X*4.35,i*X*4.45+Y*1.45,.70,col,9)
			k.rod(-Y*.79,Y*1.05,1.13,JADE,12)
		"snap":
			hoop(k,Vector3.ZERO,3.75,1.86,.65,col)
			k.rod(-X*3.25+Y*.5,X*2.6+Y*.71,.47,CREAM,8)
			k.rod(X*2.1+Y*.56,X*1.8-Y*.57,.71,DEEP,8)
		"roller":
			k.rod(-X*4.5,X*2.2,1.51,CREAM,12);k.rod(X*2.2,X*4.85,.63,col,9)
			for i in 4:
				var a:float=-3.9+i*1.55;k.rod(X*a,X*(a+.12),1.54,MINT,12)
		"brush":
			k.block(Vector3.ZERO, Vector3(7.6,1.80,3.25),col)
			k.rod(X*3.4,X*5.7,.68,JADE,10)
			for i in 8:
				for j:int in [-1,1]:k.rod(Vector3(i*.88-3.05,-.88,j*.8),Vector3(i*.88-3.,-1.56,j*.8),.21,CREAM,7)
		"comb":
			k.rod(-X*4.65+Y*.8,X*4.6+Y*.8,.64,col,10)
			for i in 9:
				var p:=Vector3(-4.+i,0.91,0)
				k.rod(p,p+Y*(2.4-.09*absf(i-4)),.29,CREAM,8,.17)
		"latch":
			k.rod(-X*4.,X*4.+Y*.65,.65,col,10)
			for i:int in [-1,1]:
				var p:=Vector3(i*3.5,.31+i*.26,0)
				k.rod(p-Z*.69,p+Z*.87,1.06,CREAM,10)
		"clamp":
			k.rod(-X*3.92-Y*.45,X*3.86-Y*.45,.7,CREAM,9)
			for i:int in [-1,1]:
				k.rod(X*i*3.75-Y*.48,X*i*3.27+Y*1.56,.75,col,9)
			k.rod(-X*3.21+Y*1.47,X*3.23+Y*1.47,.52,JADE,9)
			k.rod(Y*1.54,-Y*.27,.51,JADE,8)
		"dryer":
			# A real flared nozzle with recessed, open mouth and a solid guard.
			# Local Y points into the moving elbow; lower bell faces the player.
			k.rod(Y*3.8,Y*.8,1.0,JADE,12,2.0)
			k.rod(Y*.8,-Y*.42,2.,HONEY,14,3.1)
			k.rod(-Y*.42,-Y*.75,3.22,CREAM,14,3.25)
			for i in [-1,0,1]:
				var p:=Vector3(0,-.85,i*.85)
				var h:=2.55-absf(i)*.3
				k.rod(p-X*h,p+X*h,.17,DEEP,8)
		"bow":
			for i:int in [-1,1]:
				k.rod(i*X*.4,i*X*3.88,.83,col,8,2.04)
				k.rod(i*X*.58-Y*.2,i*X*1.9-Y*2.02,.53,CREAM,6,.84)
			k.rod(-Y*.89,Y*1.1,1.,JADE,10)
	var top:float=3.7 if style=="dryer" else 1.05
	if style!="dryer":k.rod(Vector3(0,.12,0),Y*(top+.28),.50,JADE,9)
	var m:MeshInstance3D=k.flush(host,row[0]);m.position=row[1]
	solid(m,1,"fixture","Grip")
	m.set_meta("crown",top)
	return m

static func mount(g,row:Array):
	var k:=K.new();var p:Vector3=row[1];var a:=p+Y*1.24
	var b:=p+Y*5.+Vector3(1.25,0,-.65)
	k.rod(a,b,.42,DEEP,9);k.rod(b,b+Y*1.35,.72,CREAM,10)
	var bend:=b+Y*3.+Vector3(1.15,0,.75)
	k.rod(b+Y*1.33,bend,.40,DEEP,9)
	var ceiling:=Vector3(bend.x,ROOF,bend.z)
	k.rod(bend,ceiling,.32,DEEP,9)
	k.rod(ceiling-Y*.35,ceiling,1.48,MINT,10)
	solid_batch(k,g,row[0]+"Flex",L)
static func arm(g):
	g.dryer_arm=Node3D.new();g.dryer_arm.name="SwingArm";g.add_child(g.dryer_arm);g.dryer_arm.position=g.PIVOT
	var fixed:=K.new();fixed.rod(g.PIVOT,g.PIVOT+Y*(ROOF-g.PIVOT.y),1.24,DEEP,12)
	fixed.rod(g.PIVOT+Y*.06,g.PIVOT+Y*1.64,2.3,MINT,12)
	solid_batch(fixed,g,"CeilingDryerHub",L)
	var k:=K.new();var pts:Array[Vector3]=[Vector3.ZERO,Vector3(0,-.4,-7.5),Vector3(0,-2,-15.),Vector3(0,-4,-18),g.TIP+Y*3.72]
	for i in range(1,pts.size()):
		k.rod(pts[i-1],pts[i],.77 if i<3 else .98,JADE,12)
		if i>=3:
			var len2:=pts[i].distance_to(pts[i-1]);var axis:=pts[i-1].direction_to(pts[i])
			for j in range(1,ceili(len2/.83)):
				var c:=pts[i-1]+axis*j*.83;k.rod(c,c+axis*.2,1.08,MINT,12)
	solid_batch(k,g.dryer_arm,"ArticulatedDryerHose",L)
	var row:Array=g.NOZZLE.duplicate();row[1]=g.TIP
	g.dryer=hook(g.dryer_arm,row);g.dryer.get_node("Grip").set_meta("pivot",g.dryer_arm)
static func rim(t:float,y:float)->Vector3:
	var w:=1.+.075*cos(3.*t+.7)+.04*sin(2.*t)
	return Vector3(-61.+123.*cos(t)*w,y,-33.+105.*sin(t)*w)
static func salon(g):
	var k:=K.new();var deck:=K.new();var ctr:=Vector3(-61,0,-33)
	var n:=64
	for i in n:
		var a:=TAU*i/n;var b:=TAU*(i+1)/n;var pa:=rim(a,FLOOR);var pb:=rim(b,FLOOR)
		var ca:=Color("#b9d5bf") if (i/4)%2==0 else Color("#c4ddc5")
		deck.tri(ctr+Y*FLOOR,pa,pb,ca,Y);k.tri(ctr+Y*ROOF,rim(a,ROOF),rim(b,ROOF),CREAM,-Y)
		for band:Array in [[FLOOR,-13.,JADE],[-13.,2.,MINT],[2.,3.3,CREAM],[3.3,4.5,SALMON],[4.5,ROOF,Color("#f2d8ba")]]:
			k.quad(rim(a,band[0]),rim(b,band[0]),rim(b,band[1]),rim(a,band[1]),band[2],ctr-pa)
	solid_batch(k,g,"WashSalonShell")
	var fl:=solid_batch(deck,g,"PawTileFloor")
	var surf:=ShaderMaterial.new();surf.shader=preload("res://expansion/GroomerTerrazzo.gdshader");fl.material_override=surf
	# The start is a sectioned, ground-bearing shower step, not a floating plate.
	var start:=K.new();start.block(Vector3(0,FLOOR*.5,5),Vector3(19.,-FLOOR,14.),JADE)
	solid_batch(start,g,"StartingWashStep",1,"floor")
	dog(g,Vector3(-16,FLOOR,-94))
	tub(g,Vector3(-70,FLOOR,-103),Vector2(21,11),8.8,"Wash")
	tub(g,Vector3(-85,FLOOR,-14),Vector2(17,11),6.8,"Rinse")
	shelf(g,Vector3(-145,FLOOR,7),-.76)
	shelf(g,Vector3(18,FLOOR,-70),.71)
	house_sign(g)
	ceiling_lamps(g)
	mirrors(g)
	towel_rack(g,Vector3(-143,FLOOR,-99),.38)
	towel_rack(g,Vector3(-150,FLOOR,22),.90)
	prize_wall(g)

# Faceted ovals used for the terrier form; rings share vertices exactly.
static func oval(k,p:Vector3,v:Vector3,tint:Color,b:=Basis.IDENTITY,n:=14,lats:=9):
	for j in lats:
		var u:float=-PI/2.+PI*float(j)/lats;var w:float=-PI/2.+PI*float(j+1)/lats
		for i in n:
			var a:=TAU*i/n;var f:=TAU*(i+1)/n
			var p0:Vector3=b*(Vector3(cos(a)*cos(u),sin(u),sin(a)*cos(u))*v)
			var p1:Vector3=b*(Vector3(cos(f)*cos(u),sin(u),sin(f)*cos(u))*v)
			var p2:Vector3=b*(Vector3(cos(f)*cos(w),sin(w),sin(f)*cos(w))*v)
			var p3:Vector3=b*(Vector3(cos(a)*cos(w),sin(w),sin(a)*cos(w))*v)
			k.quad(p+p0,p+p1,p+p2,p+p3,tint,p0+p1+p2+p3)

static func dog(g,p:Vector3):
	var stand:=K.new();var k:=K.new()
	# A molded salon sign dog planted with all four paws on its oval plinth;
	# the chin and drooping ears hang away from the silhouette of the enclosure.
	stand.disc(p+Y*2.2,12.,10.2,2.2,DEEP,JADE)
	stand.disc(p+Y*3.05,11.9,10.1,.85,SALMON,CREAM)
	solid_batch(stand,g,"TerrierPlinth")
	var yaw:=Basis(Y,-.22);var body:=p+Y*3.05
	var fur:=Color("#c89469");var caramel:=Color("#976447")
	oval(k,Vector3(0,8.3,-.8),Vector3(7.6,8.9,5.65),fur)
	for i:int in [-1,1]:
		oval(k,Vector3(i*5.5,4.1,-1.2),Vector3(3.95,3.9,4.9),caramel)
		oval(k,Vector3(i*2.93,3.45,2.22),Vector3(2.1,3.54,2.15),fur)
		oval(k,Vector3(i*3,1.22,3.78),Vector3(2.48,1.22,2.34),CREAM)
	k.rod(Vector3(0,4.2,-4.5),Vector3(1.,6.4,-8.8),1.75,caramel,9,1.5)
	k.rod(Vector3(1.,6.4,-8.8),Vector3(1.95,10.7,-10.6),1.5,caramel,9,.84)
	oval(k,Vector3(0,15.1,.5),Vector3(5.9,3.15,4.85),SALMON)
	k.rod(Vector3(0,13.4,5.3),Vector3(0,13.4,5.77),1.38,HONEY,8)
	oval(k,Vector3(0,20.95,1.02),Vector3(7.26,7.02,5.7),fur)
	for i:int in [-1,1]:
		oval(k,Vector3(i*6.76,19.61,.38),Vector3(2.4,5.52,2.05),caramel,Basis(Z,i*.18))
		oval(k,Vector3(i*2.92,22.35,5.85),Vector3(1.04,1.22,.62),INK)
		oval(k,Vector3(i*2.90-.21,22.71,6.35),Vector3(.22,.26,.13),CREAM)
		oval(k,Vector3(i*2.91,24.11,5.34),Vector3(1.51,.37,.44),caramel,Basis(Z,i*-.11))
		oval(k,Vector3(i*1.62,18.61,5.86),Vector3(3.1,2.21,2.53),CREAM)
	oval(k,Vector3(0,19.45,8.03),Vector3(1.85,1.10,1.22),INK)
	oval(k,Vector3(.65,16.79,6.64),Vector3(.93,1.10,.44),SALMON)
	var m:=solid_batch(k,g,"TerrierShopMascot");m.position=body;m.basis=yaw

static func tub(g,p:Vector3,rad:Vector2,h:float,name_:String):
	var k:=K.new();var w:=K.new();var f:=K.new()
	var center:=p+Y*h;var water_y:=h-1.22;var interior:=rad-Vector2(1.32,1.32)
	var count:=38
	# External, rim and inner wall surfaces all continue into the basin. The
	# water has the basin's actual outline, not a square rectangular trigger.
	for i in count:
		var a:=TAU*i/count;var b:=TAU*(i+1)/count
		var v:=Vector3(cos(a),0,sin(a));var u:=Vector3(cos(b),0,sin(b))
		var ra:=Vector3(rad.x,0,rad.y);var ia:=Vector3(interior.x,0,interior.y)
		var baseA:=p+v*ra*.76;var baseB:=p+u*ra*.76
		var oa:=center+v*ra;var ob:=center+u*ra;var iaa:=center+v*ia;var ib:=center+u*ia
		var innerA:=p+v*ia+Y*1.9;var innerB:=p+u*ia+Y*1.9
		k.quad(baseA,baseB,ob-Y*.89,oa-Y*.89,JADE,v+u)
		k.quad(oa-Y*.89,ob-Y*.89,ob,oa,CREAM,v+u)
		k.quad(oa,ob,ib,iaa,CREAM,Y)
		k.quad(iaa,ib,innerB,innerA,MINT,-v-u)
		k.tri(p+Y*1.9,innerA,innerB,MINT,Y)
		w.tri(p+Y*water_y,p+Y*water_y+v*ia,p+Y*water_y+u*ia,Color("#8de5df"),Y)
	solid_batch(k,g,name_+"Bath")
	var wm:MeshInstance3D=w.flush(g,name_+"Water")
	wm.material_override=preload("res://WaterLook.gd").surface("level2")
	var wc:=solid(wm,g.WATER_LAYER,"water")
	wc.set_meta("pool_bounds",AABB(p+Vector3(-interior.x,1.88,-interior.y),Vector3(interior.x*2.,water_y-1.88,interior.y*2.)))
	# Goose-neck faucet with a spout over the water; support runs to the floor.
	var axis:=p+Vector3(0,0,-rad.y+.72)
	var a0:=axis;var a1:=axis+Y*(h+7.);var a2:=a1+Z*3.4+Y*2.2
	var a3:=a1+Z*6.9+Y*1.38;var a4:=a3-Y*1.53
	for seg:Array in [[a0,a1],[a1,a2],[a2,a3],[a3,a4]]:f.rod(seg[0],seg[1],.76,DEEP,11)
	f.rod(a4+Y*.24,a4-Y*.2,1.01,CREAM,10)
	for i:int in [-1,1]:
		var base:=axis+X*i*2.05+Y*(h-.1)
		f.rod(base,base+Y*1.32,.48,DEEP,9)
		f.rod(base+Y*1.32-X*.90,base+Y*1.32+X*.90,.4,SALMON if i<0 else MINT,8)
	solid_batch(f,g,name_+"Mixer")

static func shelf(g,p:Vector3,yaw:float):
	var k:=K.new()
	k.block(Y*3.,Vector3(19.,6.,8.),JADE);k.block(Y*6.22,Vector3(19.6,.44,8.8),CREAM)
	for i in 3:
		var x:float=(i-1)*5.02;var h:float=4.8+i*1.75;var a:=Vector3(x,6.44,0)
		k.rod(a,a+Y*h,1.75,[SALMON,OAT,MINT][i],12)
		k.rod(a+Y*h,a+Y*(h+.75),1.74,[SALMON,OAT,MINT][i],12,.90)
		k.rod(a+Y*(h+.75),a+Y*(h+1.51),.83,DEEP,10)
		k.rod(a+Y*(h+1.50),a+Y*(h+1.80)+X*1.25,.35,CREAM,9)
		k.rod(a+Y*h*.39,a+Y*h*.70,1.77,CREAM,12)
	var m:=solid_batch(k,g,"ShampooCabinet");m.position=p;m.rotation.y=yaw

static func house_sign(g):
	var k:=K.new();var p:=Vector3(-53,18,-125)
	k.block(Vector3.ZERO,Vector3(38.,12.,1.30),JADE)
	for i:int in [-1,1]:k.rod(X*(i*13.5)+Y*6.,X*(i*13.5)+Y*(ROOF-p.y),.46,DEEP,9)
	var m:=solid_batch(k,g,"WashhouseSign");m.position=p
	var label:=K.label(m,Vector3(0,.15,.67),"WASH   &   WAG",.063,CREAM)
	label.outline_size=0

static func ceiling_lamps(g):
	var k:=K.new()
	for p:Vector3 in [Vector3(-22,ROOF,-55),Vector3(-80,ROOF,-67),Vector3(-107,ROOF,-1),Vector3(-50,ROOF,0),Vector3(1,ROOF,-82)]:
		k.rod(p-Y*1.92,p,1.1,DEEP,12)
		k.rod(p-Y*1.90,p-Y*4.68,1.5,JADE,16,4.20)
		k.rod(p-Y*4.67,p-Y*4.87,4.19,CREAM,16)
	solid_batch(k,g,"WashhouseLighting",L)

static func mirrors(g):
	var k:=K.new()
	# Chamfered salon mirrors meet the actual faceted wall on rear brackets,
	# rather than hovering parallel to an approximate smooth ellipse.
	for i in range(0,64,2):
		if i in [46,48]:continue
		var pa:=rim(TAU*i/64.,0.);var pb:=rim(TAU*(i+1)/64.,0.)
		var side:=pa.direction_to(pb);var inward:=side.cross(Y).normalized()
		if inward.dot(Vector3(-61,0,-33)-(pa+pb)*.5)<0:inward=-inward
		var c:Vector3=(pa+pb)*.5
		var width:=minf(7.8,pa.distance_to(pb)*.83)
		var pts:Array[Vector2]=[Vector2(-.5,0),Vector2(.5,0),Vector2(.5,12.6),Vector2(.39,14.1),Vector2(-.39,14.1),Vector2(-.5,12.6)]
		var ctr:=c+Y*16.5+inward*.48
		var prev:=Vector3.ZERO
		for j in 6:
			var u:Vector2=pts[j];var v:Vector2=pts[(j+1)%6]
			var a:=c+side*u.x*width+Y*(10.+u.y)+inward*.42
			var b:=c+side*v.x*width+Y*(10.+v.y)+inward*.42
			k.tri(ctr,a,b,Color("#9cbebe") if j not in [1,2] else Color("#afd0c6"),inward)
			k.rod(a,b,.29,CREAM,8)
			k.quad(a-inward*.42,b-inward*.42,b,a,JADE,side)
		k.rod(c+Y*11.-side*(width*.35)+inward*.47,c+Y*14.4+side*(width*.03)+inward*.47,.16,CREAM,7)
		k.rod(c+Y*11.5-side*(width*.40)+inward*.48,c+Y*13.05-side*(width*.20)+inward*.48,.10,CREAM,7)
	solid_batch(k,g,"SalonglassAndRails",L)
static func towel_rack(g,position_:Vector3,yaw:float):
	var k:=K.new()
	for i:int in [-1,1]:
		for j:int in [-1,1]:k.rod(Vector3(i*11.3,0,j*3.3),Vector3(i*11.3,17.,j*3.3),.56,JADE,9)
	for h:float in [1.9,8.,14.7]:
		k.block(Vector3(0,h,0),Vector3(23.5,.8,7.9),CREAM)
		for i in 3:
			var c:Vector3=Vector3((i-1)*6.85,h+.41,1.8)
			var r:=1.41 if i%2==0 else 1.76
			k.rod(c+Y*r+Z*1.7,c+Y*r-Z*3.5,r,MINT if i%2==0 else SALMON,12)
			k.rod(c+Y*r+Z*1.69,c+Y*r+Z*1.73,r*.49,CREAM,11)
			k.rod(c+Y*r+Z*1.725,c+Y*r+Z*1.75,r*.28,JADE,9)
	var m:=solid_batch(k,g,"FreshTowelStand");m.position=position_;m.rotation.y=yaw
static func prize_wall(g):
	var k:=K.new()
	var paw:=K.new()
	var at:=Vector3(-48,FLOOR,27)
	# A physical upright photo backdrop, extruded around an arch. The open
	# scallop sits safely beyond the roll's landing pedestal, not in the lane.
	var contour:Array[Vector2]=[Vector2(-14,0),Vector2(14,0),Vector2(14,20)]
	for i in range(1,13):
		var a:=PI*i/12.;contour.append(Vector2(cos(a)*14.,20.+sin(a)*10.5))
	var cf:=Vector3(0,13,1.)
	for i in contour.size():
		var a:Vector2=contour[i];var b:Vector2=contour[(i+1)%contour.size()]
		var p:=Vector3(a.x,a.y,1.);var q:=Vector3(b.x,b.y,1.)
		k.tri(cf,p,q,MINT,Z);k.tri(cf-2.*Z,p-2.*Z,q-2.*Z,JADE,-Z)
		k.quad(p,q,q-2.*Z,p-2.*Z,CREAM,p+q-cf*2.)
	var m:=solid_batch(k,g,"PrizePhotoBackdrop");m.position=at;m.rotation.y=deg_to_rad(-124.)
	var center:=Vector3(0,21.,1.)
	oval(paw,center-Y*1.7,Vector3(3.15,2.28,.67),CREAM)
	for dot:Vector2 in [Vector2(-3.05,.38),Vector2(-1.25,2.25),Vector2(1.25,2.25),Vector2(3.05,.38)]:
		oval(paw,center+Vector3(dot.x,dot.y,0),Vector3(.81,1.15,.49),CREAM)
	solid_batch(paw,m,"PrizePawBadge")
	var plaque:=K.label(m,Vector3(0,10.0,1.04),"BEST IN SHOW",.044,DEEP);plaque.outline_size=0
static func trolley(g):
	var k:=K.new();var p:Vector3=g.PAPER+g.STAND_OFFSET-Y*3.83
	k.disc(p,6.6,5.6,.88,CREAM,SALMON,22)
	var foot:=Vector3(p.x,FLOOR,p.z)
	k.rod(foot,foot+Y*.8,5.0,DEEP,16)
	k.rod(foot+Y*.78,p-Y*.82,1.4,JADE,12)
	solid_batch(k,g,"RibbonPrizeStand",1,"finish_pad").get_node("Solid").add_to_group("break_floor")
