extends RefCounted
## Mesh faces are shared by renderer and physics. Only tiny paint, windows
## and drizzle are non-solid; an antenna's open spaces are actually open.
const Brush:=preload("res://expansion/PinMuseumScenery.gd")
const COPPER:=Color("#ca8557")
const PATINA:=Color("#448d88")
const LIGHT:=Color("#f6ddaa")
const IRON:=Color("#536473")
const INK:=Color("#344956")
const RED:=Color("#d27154")
const CLOTH:=Color("#e87d58")
const LINEN:=Color("#f1dbae")
const SLATE:=Color("#617782")
const FLUE:=Color("#a27469")
const RAIL:=Color("#839699")
const FIXTURES:=["flue","aerial","scupper","drum","vane","steps","aerial","drum","scupper","drum","flue","scupper","aerial","scupper"]
static func solid(mesh:MeshInstance3D,group:String):
	var body:=StaticBody3D.new();body.name="WorkingSurface";body.add_to_group(group)
	var shape:=CollisionShape3D.new()
	var triangles:=mesh.mesh.create_trimesh_shape();triangles.backface_collision=true
	shape.shape=triangles;body.add_child(shape);mesh.add_child(body)
static func grip(g,row:Array,idx:int)->MeshInstance3D:
	var b:=Brush.new()
	match FIXTURES[idx]:
		"flue":
			b.rod(Vector3(0,-.85,0),Vector3(0,1.25,0),2.8,COPPER,12)
			b.rod(Vector3(0,-1,0),Vector3(0,-.62,0),3.4,LIGHT,12)
			for x in [-1.7,1.7]:
				for z in [-1.15,1.15]:b.rod(Vector3(x,1.25,z),Vector3(x,2.45,z),.20,INK,6)
			b.rod(Vector3(0,2.35,0),Vector3(0,3.8,0),3.7,PATINA,12,.36)
		"aerial":
			b.rod(Vector3(-5.4,0,0),Vector3(5.4,0,0),.72,LIGHT,8)
			for n in 5:
				var x:float=(n-2)*2.1; var d:float=3.2-n*.38
				b.rod(Vector3(x,0,-d),Vector3(x,0,d),.37,PATINA if n%2 else COPPER,8)
			b.block(Vector3.ZERO,Vector3(2.2,1.6,2.8),COPPER)
		"scupper":
			# Open, half-round rain gutter: no invisible rectangular hit box.
			for j in 8:
				var a:=PI*j/8.;var t:=PI*(j+1)/8.
				var v:=Vector3(0,-sin(a)*1.65,cos(a)*1.9);var u:=Vector3(0,-sin(t)*1.65,cos(t)*1.9)
				b.quad(v-Vector3.RIGHT*5.5,v+Vector3.RIGHT*5.5,u+Vector3.RIGHT*5.5,u-Vector3.RIGHT*5.5,COPPER,v+u)
			for z in [-1.9,1.9]:b.rod(Vector3(-5.65,0,z),Vector3(5.65,0,z),.36,LIGHT,8)
			b.rod(Vector3(-4.3,-1.2,0),Vector3(-4.3,-2.5,0),.92,PATINA,9)
		"drum":
			b.rod(Vector3(-2.9,0,0),Vector3(2.9,0,0),1.65,PATINA,12)
			for xx in [-2.85,2.85]:
				b.rod(Vector3(xx-.28,0,0),Vector3(xx+.28,0,0),2.32,COPPER,12)
			for xx in [-1.6,-.8,0,.8,1.6]:b.rod(Vector3(xx-.12,0,0),Vector3(xx+.12,0,0),1.73,LIGHT,12)
		"vane":
			b.rod(Vector3(-5.1,0,0),Vector3(5.1,0,0),.68,LIGHT,8)
			b.rod(Vector3(0,-1.75,0),Vector3(0,1.55,0),.78,PATINA,10)
			b.rod(Vector3(-3.7,0,0),Vector3(-6.5,0,0),1.62,COPPER,4,.04)
			b.block(Vector3(3.8,.92,0),Vector3(2.6,2,.44),PATINA,Basis(Vector3.BACK,.24))
		"steps":
			for x in [-4.9,4.9]:
				b.rod(Vector3(x,0,-2.4),Vector3(x,.75,2.4),.65,COPPER,8)
			for z in [-1.95,0,1.95]:b.rod(Vector3(-4.9,.35+z*.145,z),Vector3(4.9,.35+z*.145,z),.54,LIGHT,8)
	var m:=b.flush(g,String(row[0]));m.position=row[1];solid(m,"fixture")
	return m
const WALLS:=[Color("#bd9285"),Color("#d9af83"),Color("#9ba4a7"),Color("#ae7880"),Color("#c2a799"),Color("#929b94")]
const TILES:=[Color("#5a7480"),Color("#a9695f"),Color("#67747c"),Color("#7f6880")]
const HUB:=Vector3(62,0,-48)
# X is the direction of the street, Z faces the piazza. All tiles and windows
# are paint on the same physical building shell. The roof uses two true slopes.
static func house(b,ink,p:Vector3,side:Vector3,front:Vector3,w:float,d:float,eave:float,pitch:float,idx:int,details:bool):
	var feet:=-14.1
	var wall:Color=WALLS[posmod(idx,WALLS.size())];var tile:Color=TILES[posmod(idx,TILES.size())]
	var pose:=Basis(side,Vector3.UP,front)
	var base:=Vector3(p.x,0,p.z)
	b.block(base+Vector3.UP*((feet+eave)/2),Vector3(w,eave-feet,d),wall,pose)
	for lr:float in [-1.,1.]:
		var face:=base+side*lr*(w*.5)
		b.tri(face+front*d*.5+Vector3.UP*eave,face-front*d*.5+Vector3.UP*eave,face+Vector3.UP*(eave+pitch),wall.lightened(.04),side*lr)
	var ridge:=base+Vector3.UP*(eave+pitch)
	for j:float in [-1.,1.]:
		var f:=front*j
		var lo:=base+f*(d*.5+.7)+Vector3.UP*(eave-.15)
		var l:=side*(w*.5+.55)
		b.quad(lo-l,lo+l,ridge+l,ridge-l,tile if j>0 else tile.darkened(.07),Vector3.UP+f)
		b.quad(lo-l,lo+l,lo+l-Vector3.UP*.52,lo-l-Vector3.UP*.52,INK,f)
		if not details:continue
		# Short staggered rows of roof slates, not a high-frequency wireframe.
		for a in [1.,2.,3.]:
			var q:Vector3=lo.lerp(ridge,a/4.)+Vector3.UP*.018
			ink.quad(q-l*.96,q+l*.96,q+l*.96+f*.12,q-l*.96+f*.12,tile.darkened(.15),Vector3.UP)
		for k in 3:
			var u:float=(-.3+k*.3)*w
			var a:=lo.lerp(ridge,.19)+side*u+Vector3.UP*.04
			var c:=lo.lerp(ridge,.45)+side*u+Vector3.UP*.04
			ink.quad(a-side*.07,a+side*.07,c+side*.07,c-side*.07,tile.lightened(.13),Vector3.UP)
		b.rod(lo-l,lo+l,.31,PATINA,7)
	if not details:return
	# Chimney stack with thick coping and twin terracotta pots.
	var chimney:=base+side*w*.25-front*d*.08+Vector3.UP*(eave+pitch+.45)
	b.block(chimney,Vector3(2.8,4.7,2.15),FLUE,pose)
	b.block(chimney+Vector3.UP*2.08,Vector3(3.2,.56,2.5),LIGHT.darkened(.18),pose)
	for j:float in [-.65,.65]:
		var pot:=chimney+side*j+Vector3.UP*2.35
		b.rod(pot,pot+Vector3.UP*1.53,.53,RED,8,.42)
	# A projecting dormer and two-pitch dormer cap on the street-facing roof.
	if idx%3!=1:
		var c:=base-side*w*.22+front*d*.25+Vector3.UP*(eave+pitch*.48+1.)
		b.block(c,Vector3(3.8,3.2,3.),wall.lightened(.05),pose)
		var n:=c+front*1.66+Vector3.UP*1.44
		var back:=n-front*3.75
		for a:float in [-1.,1.]:
			b.quad(n+side*2.25*a,back+side*2.25*a,back+Vector3.UP*1.5,n+Vector3.UP*1.5,tile,Vector3.UP+side*a)
		b.tri(n-side*2.25,n+side*2.25,n+Vector3.UP*1.5,wall,front)
		ink.block(c+front*1.51,Vector3(2.1,1.9,.045),INK,pose)
	var ff:=base+front*(d*.5+.025)
	var gutter:=ff-side*w*.43
	b.rod(gutter+Vector3.UP*(eave-.42),gutter+Vector3.UP*(feet+.65),.26,PATINA,7)
	var levels:=clampi(floori((eave-feet)/6.2),2,7)
	for a in levels:
		var y:=eave-3.8-a*6.0
		for k in 4:
			var x:float=(k-1.5)*w*.205
			var window:=ff+side*x+Vector3.UP*y
			var glass:=Color("#c3b08d") if (a+k+idx)%5==0 else Color("#647889")
			ink.block(window,Vector3(2.25,3.18,.06),INK,pose)
			ink.block(window+front*.047,Vector3(1.83,2.72,.045),glass,pose)
			ink.block(window+front*.083,Vector3(1.87,.15,.045),wall.lightened(.09),pose)
			ink.block(window-Vector3.UP*1.62+front*.092,Vector3(2.75,.25,.28),wall.lightened(.13),pose)
static func mounted_terrace(b,ink,row:Array,idx:int):
	var p:Vector3=row[1]
	var radial:Vector3=(p-HUB)*Vector3(1,0,1);radial=radial.normalized()
	var side:=Vector3(-radial.z,0,radial.x);var inward:=-radial
	var near_len:=22. if idx not in [4,5] else 21.4
	var pos:=p+radial*near_len;var d:=18.+1.5*(idx%3);var w:=21.+2.*(idx%4)
	var h:float=p.y-16.-float(idx%3)*2.8
	var rise:float=4.0+float(idx%4)*.8
	house(b,ink,pos,side,inward,w,d,h,rise,idx,true)
	var pivot:=Vector3(pos.x,h+rise-.6,pos.z)
	# Each projecting fixture is anchored into the ridge instead of hovering.
	# Cables stay above or outboard of the tap face; they are physical too.
	var type:String=FIXTURES[idx]
	var end:=p+Vector3(signf(radial.x),.25,0)
	if type=="scupper":end=p+Vector3(3.*signf(radial.x),-1.4,.4*signf(radial.z))
	if type=="flue":end=p-Vector3.UP*.83
	if type=="steps":end=p+Vector3(4.6*signf(radial.x),.38,1.75)
	var base:=pivot+inward*3.4
	match type:
		"flue":
			var neck:=end+radial*3.3-Vector3.UP*.25
			b.rod(end,neck,1.12,PATINA,10);b.rod(neck,base,.97,PATINA,10)
			for t in [.15,.55,.91]:
				var m:Vector3=base.lerp(neck,t)
				b.rod(m,m+base.direction_to(neck)*.26,1.19,LIGHT.darkened(.13),10)
		"drum","aerial","vane":
			var pole:=base+Vector3.UP*(p.y+5.-base.y)
			b.rod(base-Vector3.UP*.9,pole,.36,IRON,8);b.rod(pole,end,.26,IRON,8)
			b.rod(base+inward*.6,pole+inward*4.-Vector3.UP*.3,.22,IRON,7)
			if type=="drum":
				var mast2:=base+side*6.+Vector3.UP*(p.y+3.-base.y)
				b.rod(base+side*6.-Vector3.UP*2.2,mast2,.34,IRON,7)
				b.rod(mast2,end+Vector3.UP*.88,.12,LIGHT,6)
		_:
			var wall:=base+Vector3.UP*(p.y+1.2-base.y)
			b.rod(base,wall,.48,IRON,8);b.rod(wall,end,.43,PATINA,8)
			b.rod(base+Vector3.UP*1.,end.lerp(wall,.42),.30,COPPER,6)
static func canvas(g,b,d):
	# Faces, physically projected from the draper's wall. The lip hangs
	# down toward the courtyard, and the concave cloth is cut in stripes.
	var aw:=Brush.new();var hem:=Brush.new()
	for k in 11:
		var a:float=lerpf(-g.HALF_L,g.HALF_L,k/11.);var z:float=lerpf(-g.HALF_L,g.HALF_L,(k+1)/11.)
		var pa:Vector3=g.AWNING_AXIS*a;var pz:Vector3=g.AWNING_AXIS*z
		var col:Color=CLOTH if k%2==0 else LINEN
		for j in 5:
			var qa:=float(j)/5.;var qz:=float(j+1)/5.
			var ca:Vector3=g.AWNING_CROSS*lerpf(-g.HALF_W,g.HALF_W,qa)+Vector3.UP*(lerpf(1.48,-.50,qa)-.3*sin(PI*qa))
			var cz:Vector3=g.AWNING_CROSS*lerpf(-g.HALF_W,g.HALF_W,qz)+Vector3.UP*(lerpf(1.48,-.50,qz)-.3*sin(PI*qz))
			aw.quad(pa+ca,pz+ca,pz+cz,pa+cz,col,Vector3.UP)
		# Rounded edge on each sewn strip, grouped in one small moving valance.
		var mid:Vector3=pa.lerp(pz,.5)
		hem.quad(pa,pz,pz-Vector3.UP*.78,pa-Vector3.UP*.78,col,g.AWNING_CROSS)
		hem.tri(pa-Vector3.UP*.78,pz-Vector3.UP*.78,mid-Vector3.UP*1.35,col,g.AWNING_CROSS)
	var cloth:=aw.flush(g,"DrapersStripedSpring");cloth.position=g.AWNING;solid(cloth,"courtyard_awning")
	g.awning_hem=hem.flush(g,"ScallopedValance");g.awning_hem.position=g.AWNING+g.AWNING_CROSS*g.HALF_W-Vector3.UP*.50
	var back:Vector3=g.AWNING-g.AWNING_CROSS*g.HALF_W+Vector3.UP*1.45
	b.rod(back-g.AWNING_AXIS*(g.HALF_L+.2),back+g.AWNING_AXIS*(g.HALF_L+.2),.32,COPPER,8)
	var wall:Vector3=g.AWNING-g.AWNING_CROSS*(g.HALF_W+5.3)
	var shopfloor:=Vector3(wall.x,g.AWNING.y-.6,wall.z)
	var basis_:Basis=Basis(g.AWNING_AXIS,Vector3.UP,g.AWNING_CROSS)
	# Shallow continuous storefront over the older lane; the roller meets
	# the facade, not a solid block under the jumper's feet.
	b.block(shopfloor-Vector3.UP*15.8,Vector3(20,39,10.8),Color("#977b7e"),basis_)
	var sign:Vector3=back+g.AWNING_CROSS*.15+Vector3.UP*1.25
	b.block(sign,Vector3(17.2,1.65,.46),PATINA,basis_)
	for q in [-.89,.89]:
		var mount:Vector3=back+g.AWNING_AXIS*(q*g.HALF_L)
		b.rod(mount-Vector3.UP*4.7,mount+g.AWNING_CROSS*(g.HALF_W*1.8)-Vector3.UP*1.97,.16,IRON,7)
		b.rod(mount-Vector3.UP*4.7,mount,.20,IRON,7)
	var nameplate:Label3D=Brush.label(g,sign+g.AWNING_CROSS*.28,"PARAPLUIE",.021,LIGHT,atan2(g.AWNING_CROSS.x,g.AWNING_CROSS.z));nameplate.no_depth_test=false
	# Simple twin upward chevrons stitched into the stripe, legible at the
	# approach rather than a floating HUD instruction.
	for n in [-1.,1.]:
		var ctr:Vector3=g.AWNING+g.AWNING_AXIS*(n*2.)+Vector3.UP*.38
		for side:float in [-1.,1.]:
			var a:Vector3=ctr-g.AWNING_AXIS*.62+g.AWNING_CROSS*(1.1*side);var z:Vector3=ctr+g.AWNING_AXIS*.68
			d.quad(a-g.AWNING_AXIS*.24,a+g.AWNING_AXIS*.24,z+g.AWNING_AXIS*.24,z-g.AWNING_AXIS*.24,INK,Vector3.UP)
static func city(g,b,ink):
	var s:=Vector3(HUB.x,-13.94,HUB.z)
	b.disc(s,43,29,.32,Color("#879799"),Color("#596c75"),40)
	ink.ring(s+Vector3.UP*.016,40,26,1.4,Color("#aeb9b3"),40)
	for i in 6:
		var t:float=i*TAU/6.+.34;var e:=s+Vector3(cos(t)*31,0,sin(t)*21)
		b.disc(e+Vector3.UP*1.05,3.7,2.8,1.05,Color("#99a589"),Color("#978d85"),12)
		b.rod(e+Vector3.UP*.76,e+Vector3.UP*5.8,.61,Color("#7d6d60"),8,.38)
		b.rod(e+Vector3.UP*3.6,e+Vector3.UP*6.6,2.8,Color("#608679"),8,3.8)
		b.rod(e+Vector3.UP*6.6,e+Vector3.UP*9.5,3.8,Color("#76968a"),8,1.24)
	# Several second-floor mews lanes run *inside* the crescent. Looking
	# downward reveals tiled roofs and the little square, not a box/glass void.
	for i in [0,1,2,3,4,5]:
		var t:float=i*TAU/6.+.1;var outward:=Vector3(cos(t),0,sin(t));var side:=Vector3(-outward.z,0,outward.x)
		var pp:=HUB+outward*Vector3(38.,0,24.);var roof_height:float=1.+(i%3)*2.5
		house(b,ink,pp,side,-outward,14.+i%3*2.,10,roof_height,4.,12+i,true)
	# Darker, tiled street beyond the playable crest. Varied heights and
	# spacing provide a city horizon with towers, rather than a circular wall.
	for layer in 2:
		var count:=22+layer*6
		for i in count:
			var t:=TAU*(i+.24*layer)/count
			var rr:=Vector3(cos(t),0,sin(t));var side:=Vector3(-rr.z,0,rr.x)
			var pt:=HUB+rr*Vector3(116.+layer*57.+6.*sin(3.*t),0,99.+layer*50.+6.*cos(4.*t))
			house(b,ink,pt,side,-rr,24.+(i%4)*1.8,18.+float(i%3)*2.,24.+(i*7%13)+layer*5.,4.8+float(i%4)*1.7,17+i+layer,i%3==0 and layer==0)
	# Water tower: polygonal tank on four splayed legs, breaker copper band.
	# A fixed landmark to meet again after the street's near-180° turn.
	var p:=Vector3(76,-14,-174)
	for xx:float in [-1.,1.]:
		for zz:float in [-1.,1.]:
			var foot:=p+Vector3(xx*8.,0,zz*8.)
			b.rod(foot,p+Vector3(xx*5.8,64,zz*5.8),.68,IRON,8)
			b.rod(foot+Vector3.UP*16,p+Vector3(-xx*6.4,51,zz*6.4),.33,RAIL,7)
	b.rod(p+Vector3.UP*62.,p+Vector3.UP*66.,7.9,INK,14,10.6)
	b.rod(p+Vector3.UP*66.,p+Vector3.UP*78.,10.6,PATINA,14)
	for yy in [68.,73.,77.5]:b.rod(p+Vector3.UP*yy,p+Vector3.UP*(yy+.6),10.8,LIGHT.darkened(.15),14)
	b.rod(p+Vector3.UP*78.0,p+Vector3.UP*83.8,11.4,Color("#7a6c6e"),14,.35)
static func finish_roof(g,b,ink):
	# The paper is collected on a loft balcony; the faceted bay sits behind,
	# not on, the flight line. It replaces the appearance of a floating pad.
	var f:Vector3=g.PAPER
	var z:=Vector3(-.37,0,.929).normalized();var x:=Vector3(z.z,0,-z.x)
	var p:=f+z*12.;house(b,ink,p,x,-z,24,13.8,f.y-6.4,4.4,35,true)
	var k:Vector3=f+z*5.15-Vector3.UP*4.55
	for side:float in [-1.,1.]:
		b.rod(k+x*side*5.45,k+x*side*5.45+Vector3.UP*1.8,.2,COPPER,8)
		# The roll deck projects from the loft wall. Its steel corbels carry the
		# outer edge; a real diagonal continues all the way back into the masonry.
		var wall:=f+z*5.24+x*side*3.0
		var outer:=f-z*3.25+x*side*3.0-Vector3.UP*5.69
		b.rod(wall-Vector3.UP*5.69,outer,.34,INK,8)
		b.rod(wall-Vector3.UP*10.7,outer,.32,IRON,8)
		b.rod(wall-Vector3.UP*11.1,wall-Vector3.UP*5.19,.44,COPPER,8)
	b.rod(k-x*5.45+Vector3.UP*1.8,k+x*5.45+Vector3.UP*1.8,.22,PATINA,8)
static func rain(g):
	if DisplayServer.get_name()=="headless":return
	g.drizzle=GPUParticles3D.new();g.drizzle.name="FineRain";g.drizzle.amount=85;g.drizzle.lifetime=.85;g.drizzle.preprocess=.85;g.drizzle.local_coords=false
	g.drizzle.visibility_aabb=AABB(Vector3(-28,-24,-28),Vector3(56,48,56))
	var mat:=ParticleProcessMaterial.new();mat.emission_shape=ParticleProcessMaterial.EMISSION_SHAPE_BOX;mat.emission_box_extents=Vector3(17,6,17)
	mat.direction=Vector3(-.21,-1,-.05);mat.spread=1.;mat.initial_velocity_min=15.;mat.initial_velocity_max=19.;mat.gravity=Vector3(0,-1,0)
	# Keep droplets short, sparse, and out of the targeting vocabulary.
	g.drizzle.process_material=mat
	var drops:=BoxMesh.new();drops.size=Vector3(.022,.34,.022)
	var pale:=StandardMaterial3D.new();pale.albedo_color=Color("#99b1bb");pale.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	drops.material=pale;g.drizzle.draw_pass_1=drops;g.drizzle.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF;g.add_child(g.drizzle)
static func decorate(g):
	var b:=Brush.new();var ink:=Brush.new()
	b.block(Vector3(57,-14.54,-54),Vector3(510,1,500),Color("#71828b"))
	var rows:Array=g.ENTRY+g.HIGH+g.HOME
	for i in rows.size():mounted_terrace(b,ink,rows[i],i)
	# The lower scupper belongs to a single corner downpipe, not a second
	# building intersecting the two high ridges.
	var low:Vector3=g.LOWER[0][1]
	var outer:=Vector3(87,44,-118)
	b.rod(low+Vector3(3,-1.63,.0),outer,.53,PATINA,7);b.rod(outer,outer+Vector3.UP*7.3,.48,IRON,7)
	var mast:Vector3=g.EAVE[0][1]+Vector3(0,1.,5.4)
	b.rod(g.EAVE[0][1]+Vector3(0,.4,2.8),mast,.22,IRON,7);b.rod(mast,mast+Vector3(2.,-22.,3.5),.31,IRON,7)
	var ledge:Vector3=g.EAVE[1][1]
	b.rod(ledge+Vector3(3,-1.4,.2),ledge+Vector3(4,-.8,7.),.35,PATINA,7);b.rod(ledge+Vector3(4,-.8,7.),ledge+Vector3(1,-24.,14.),.32,PATINA,7)
	city(g,b,ink);finish_roof(g,b,ink);canvas(g,b,ink)
	var courtyard:=b.flush(g,"CrescentCourtyard");solid(courtyard,"break_floor");ink.flush(g,"PaintedSashesAndWetSlates");rain(g)
