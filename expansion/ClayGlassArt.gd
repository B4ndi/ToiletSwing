extends RefCounted
## Kiln furniture and greenhouse fittings. Large static assemblies are batched.
## Each new grapple has an authored footprint; its mesh and convex plunger
## hull come from the SAME vertices. Decorative fittings cannot catch a shot.
const Brush := preload("res://expansion/PinMuseumScenery.gd")
const BRICK:=Color("#aa604e")
const DARK:=Color("#654749")
const CREAM:=Color("#f1d8ad")
const TEAL:=Color("#4c9896")
const JADE:=Color("#78bcaa")
const MARIGOLD:=Color("#e9ad66")
const IRON:=Color("#516961")
const FRAME:=Color("#638476")
const LINEN:=Color("#f2e3ba")
const FOLIAGE:=Color("#4f8663")
const LEAF:=Color("#91a96e")

# Deep wheel-thrown pots and bell kiln skins, not piles of broad discs.
# Profile rows: radius, height, glaze on the band ending at the next row.
static func turn(s,c:Vector3,profile:Array,rx:float,rz:float,n:int=24,yaw:float=0.):
	for j in range(profile.size()-1):
		var a:Array=profile[j];var b:Array=profile[j+1]
		for i in n:
			var ang:=TAU*i/n+yaw;var end:=ang+TAU/n
			var va:=Vector3(cos(ang)*rx,0,sin(ang)*rz);var vb:=Vector3(cos(end)*rx,0,sin(end)*rz)
			var shade:Color=a[2]
			s.quad(c+va*float(a[0])+Vector3.UP*float(a[1]),c+vb*float(a[0])+Vector3.UP*float(a[1]),c+vb*float(b[0])+Vector3.UP*float(b[1]),c+va*float(b[0])+Vector3.UP*float(b[1]),shade,va+vb)
static func vase(s,c:Vector3,w:float,h:float,col:Color):
	turn(s,c,[[.54,0.,col.darkened(.19)],[.57,.07*h,col],[.89,.21*h,col],[1.,.52*h,col],[.65,.76*h,col.lightened(.08)],[.44,.88*h,TEAL],[.53,.94*h,CREAM],[.54,h,col],[.40,h-.15,DARK],[.36,.84*h,DARK]],w,w*.85,14)
	s.disc(c+Vector3.UP*(.835*h),w*.37,w*.31,.1,DARK,DARK,14)

static func install_grip(g,row:Array,index:int,garden:bool):
	var target:=g.get_node(String(row[0])) as MeshInstance3D
	var sz:Vector3=row[2];var kind:=index%3
	var shape:=PackedVector3Array()
	var bottom:=PackedVector3Array();var top:=PackedVector3Array()
	# Sequential families: broad round potter's wheel, triangular-ended kiln
	# bat and oval glaze ware vs rain gutters, slatted seed trays and basket rims.
	var outline:Array
	if (not garden and kind==0) or (garden and kind==2):
		outline=[]
		for j in 12:outline.append(Vector2(cos(TAU*j/12),sin(TAU*j/12)))
	elif kind==1:
		outline=[Vector2(-1,-.52),Vector2(-.72,-1),Vector2(.69,-1),Vector2(1,-.38),Vector2(1,.43),Vector2(.64,1),Vector2(-.75,1),Vector2(-1,.49)]
	else:
		outline=[Vector2(-1,-.48),Vector2(-.83,-1),Vector2(.80,-1),Vector2(1,-.42),Vector2(1,.5),Vector2(.83,1),Vector2(-.82,1),Vector2(-1,.42)]
	var base:Color
	if garden:base=[Color("#6e9892"),Color("#b98c59"),Color("#bd7654")][kind]
	else:base=[Color("#c16e4e"),Color("#ad7955"),Color("#519792")][kind]
	var strip:Color=LINEN if garden else JADE
	var bk:=Brush.new()
	var inset:=.89 if kind!=1 else .97
	for xy:Vector2 in outline:
		bottom.append(Vector3(xy.x*sz.x*.5*inset,-sz.y*.5,xy.y*sz.z*.5*inset))
		top.append(Vector3(xy.x*sz.x*.5,sz.y*.5,xy.y*sz.z*.5))
	for j in outline.size():
		var k:=(j+1)%outline.size()
		var a:Vector3=bottom[j];var b:Vector3=bottom[k];var c:Vector3=top[k];var d:Vector3=top[j]
		bk.tri(Vector3(0,-sz.y*.5,0),a,b,base.darkened(.08),Vector3.DOWN)
		bk.tri(Vector3(0,sz.y*.5,0),d,c,base.lightened(.06),Vector3.UP)
		bk.quad(a,b,b.lerp(c,.20),a.lerp(d,.20),strip,(a+b)*.5)
		bk.quad(a.lerp(d,.20),b.lerp(c,.20),c,d,base,(a+b)*.5)
	for a in bottom:shape.append(a)
	for a in top:shape.append(a)
	var hull:=ConvexPolygonShape3D.new();hull.points=shape
	(target.get_child(0).get_child(0) as CollisionShape3D).shape=hull
	# Existing generic aim stripe is a separate node. It sits below the hull;
	# the new bottom finishing band replaces it and follows its actual edge.
	for c in g.get_children():
		if c is MeshInstance3D and c!=target and c.position.distance_squared_to(target.position-Vector3.UP*(sz.y*.5+.03))<.00001:
			c.hide()
	target.mesh=bk.st.commit()
	var mat:=StandardMaterial3D.new();mat.vertex_color_use_as_albedo=true;mat.roughness=.89;mat.cull_mode=BaseMaterial3D.CULL_DISABLED
	target.material_override=mat
	target.set_meta("solid_fixture",true)

static func clay(g)->Node3D:
	var s:=Brush.new()
	var rows:Array=g.ENTRY+g.OUTSIDE+g.THROUGH+g.HOME
	var hub:=Vector3(63,-23,-60)
	var walk:Array=[Vector3(0,0,15)]
	for r in g.ENTRY+g.OUTSIDE+g.HOME:walk.append(r[1])
	walk.append(g.ROLL)
	_studio_envelope(s,g,hub)
	s.path(walk,37.,hub.y,Color("#a38373"))
	s.path(walk,24.,hub.y+.12,Color("#bb9e81"))
	s.disc(hub+Vector3.UP*.28,69,68,3.,Color("#bc947a"),BRICK)
	# A bottle kiln with brick joints, three inspection eyes, a stepped
	# shoulder and a striped chimney. Opening above keeps it from reading as a silo.
	turn(s,hub,[[1.,0.,DARK],[1.,2.,BRICK],[.95,5.,BRICK],[.94,22.,Color("#cf876b")],[.83,33.,BRICK],[.69,39.,Color("#ad6952")],[.48,43.,BRICK],[.26,46.,DARK],[.23,48.,BRICK],[.22,58.,CREAM],[.27,59.,BRICK],[.27,60.5,DARK],[.19,60.5,DARK],[.17,56.,DARK]],27,25,32)
	s.disc(hub+Vector3.UP*56.,4.8,4.3,.3,DARK,DARK,20)
	for hi:float in [7.,13.,20.,27.,33.]:
		var w:=lerpf(25.4,22.1,smoothstep(18,33,hi))
		s.ring(hub+Vector3.UP*hi,w+1,w*.93+1,1.65,BRICK.darkened(.27),32)
		for j in range(15):
			var a:=TAU*(j+.5*(int(hi)%2))/15.
			var bot:=hub+Vector3(cos(a)*w,hi,sin(a)*w*.93)
			s.rod(bot,bot+Vector3.UP*2.2,.15,DARK,4)
	for j in 7:
		var t:=TAU*(j+.5)/7.;var outward:=Vector3(cos(t),0,sin(t));var side:=Vector3(-outward.z,0,outward.x)
		var p:=hub+outward*25.;p.y=-7.5
		var basis_:=Basis(side,Vector3.UP,outward)
		s.block(p+outward*.22,Vector3(5.7,5.2,1.8),Color("#81534d"),basis_)
		s.block(p+outward*1.30,Vector3(3.6,3.8,.5),Color("#493a43"),basis_)
		s.block(p+outward*1.58-Vector3.UP*.44,Vector3(2.8,.73,.26),MARIGOLD,basis_)
	# The kiln keeps its round centre; the route hangs off one helical set
	# of cantilevered ware shelves, climbing a storey on every quarter turn.
	var ap:=0
	for r in rows:
		install_grip(g,r,ap,false)
		var p:Vector3=r[1];var wh:Vector3=r[2]
		var outward:=Vector3(p.x-hub.x,0,p.z-hub.z).normalized()
		if ap>=g.ENTRY.size():outward=Vector3(-1,0,0) if ap<g.ENTRY.size()+g.OUTSIDE.size() else Vector3(1,0,0)
		var side:=Vector3(-outward.z,0,outward.x)
		# Hangers sit on the far shoulder of each shape; keep eyes off the
		# centre so the actual lowest continuous plane remains tappable.
		var beam:=p-outward*1.7+Vector3.UP*1.3
		var cantilever:=18.0 if r[0] in ["LongShelf","CoolingRack"] else 9.+.35*(ap%3)
		var top:=beam+outward*cantilever+Vector3.UP*(5.2+float(ap%2))
		s.rod(p-outward*1.7+Vector3.UP*(wh.y*.5-.05),beam,.58,CREAM,6)
		s.rod(beam,top,.45,CREAM,6)
		s.rod(top,Vector3(top.x,-22.9,top.z),.56,Color("#8f6758"),8)
		s.rod(top-Vector3.UP*8.,beam,.3,Color("#956f5f"),6)
		if ap%3==0:
			# Low wooden axle below the back edge of the potter's wheel.
			s.rod(p-outward*1.55+Vector3.UP*.95,p-outward*1.55+Vector3.UP*2.4,1.6,CREAM,12,1.)
			s.ring(p+Vector3.UP*(wh.y*.5+.035),wh.x*.38,wh.z*.38,.28,TEAL,16)
		elif ap%3==1:
			for j in [-1.,1.]:
				var tag:=p+Vector3(j*wh.x*.27,wh.y*.5+.34,0)
				s.block(tag,Vector3(.28,.53,wh.z*.80),CREAM)
		else:
			turn(s,p+Vector3.UP*(wh.y*.5),[[.70,0.,JADE],[.51,1.15,TEAL],[.49,1.25,TEAL]],wh.x*.4,wh.z*.37,12)
		if ap<g.ENTRY.size() and ap%3==1:
			var feet:=top+outward*8.
			s.block(feet-Vector3.UP*6.,Vector3(12,1.,9),BRICK)
			s.rod(top-Vector3.UP*6.1,feet-Vector3.UP*6.1,.46,Color("#8f6758"),7)
			s.rod(top-Vector3.UP*10.,feet-Vector3.UP*6.1,.41,Color("#8f6758"),7)
			vase(s,feet-Vector3.UP*5.55,3.2,7.,TEAL if ap%2 else CREAM)
		ap+=1
	# Kiln's ordinary floor as an actual village of ceramic workstations,
	# not an endless void. Towers remain OUTSIDE the sightlines.
	for j in 10:
		var v:=TAU*j/10.+.10
		var loc:=hub+Vector3(cos(v)*(93+12*(j%2)),.4,sin(v)*(88+14*(j%3)))
		s.disc(loc,16.5,12.6,2.5,Color("#c6a182"),BRICK,20)
		s.disc(loc+Vector3.UP*.2,13.5,10.1,.4,Color("#ae8d79"),BRICK,20)
		vase(s,loc+Vector3.UP*.30,6.+j%3,11.+j%4*2.4,[TEAL,CREAM,BRICK][j%3])
		vase(s,loc+Vector3(8,.3,3.),2.7,5.5,[BRICK,TEAL,CREAM][j%3])
	# Giant handled glaze cup with real opposite openings: the deep ceramic
	# foot and pale/green edge remain a bowl, not a coloured floating ring.
	var c:Vector3=g.BOWL-Vector3.UP*3.8
	turn(s,c,[[.38,-10.,DARK],[.43,-9.0,TEAL],[.67,-8.1,JADE],[.77,-6.9,TEAL]],14,11,32)
	s.disc(c-Vector3.UP*7.35,9.3,6.65,.5,Color("#497f7f"),DARK,28)
	for i in 40:
		var t:=TAU*i/40.;var u:=TAU*(i+1)/40.
		var a:=Vector3(cos(t),0,sin(t));var b:=Vector3(cos(u),0,sin(u))
		# A scalloped side wall descends to saddle height at the openings.
		var h1:=lerpf(-6.7,11.4,smoothstep(.62,.90,absf(a.x)))
		var h2:=lerpf(-6.7,11.4,smoothstep(.62,.90,absf(b.x)))
		var lo1:=c+Vector3(a.x*10.77,-7.0,a.z*8.46);var lo2:=c+Vector3(b.x*10.77,-7.0,b.z*8.46)
		var p1:=c+Vector3(a.x*14.0,h1,a.z*11.);var p2:=c+Vector3(b.x*14.0,h2,b.z*11.)
		s.quad(lo1,lo2,p2,p1,TEAL if i%5 else JADE,a+b)
		s.quad(p1,p2,p2-Vector3(b.x*.72,.25,b.z*.72),p1-Vector3(a.x*.72,.25,a.z*.72),CREAM,Vector3.UP)
		s.rod(p1,p2,.34,CREAM,7)
	for sign_:float in [-1,1]:
		var ring_c:=c+Vector3(sign_*13,7.6,0)
		for i in 12:
			var t:=TAU*i/12;var u:=TAU*(i+1)/12
			s.rod(ring_c+Vector3(cos(t)*3.0,sin(t)*3.6,0),ring_c+Vector3(cos(u)*3.0,sin(u)*3.6,0),.58,MARIGOLD,6)
	# The heavy cup and collection dais sit on workshop stands, not in empty air.
	s.rod(Vector3(c.x-13,-23.5,c.z+2),c+Vector3(-13,-10.8,2),1.18,DARK,9)
	s.rod(c+Vector3(-13,-10.8,2),c-Vector3.UP*10.4,.89,TEAL,8)
	s.disc(c-Vector3.UP*9.98,7.2,6.2,.95,DARK,TEAL,24)
	s.disc(g.ROLL-Vector3.UP*5.1,11,9,2.5,TEAL,DARK)
	s.rod(Vector3(g.ROLL.x,-23.5,g.ROLL.z),g.ROLL-Vector3.UP*7.56,2.65,DARK,10,2.3)
	s.disc(g.ROLL+Vector3(9,-10.04,-3),4.3,3.8,1.1,TEAL,DARK,18)
	s.rod(g.ROLL+Vector3(9,-11,-3),g.ROLL-Vector3.UP*12,.68,DARK,7)
	vase(s,g.ROLL+Vector3(9,-10,-3),3.2,7.8,CREAM)
	preload("res://expansion/WorksContacts.gd").mesh_surface(g,s.flush(g,"BottleKilnShelvesAndHandThrownGlazeWare"))
	var m:=Brush.new()
	for i in 8:
		var t:=TAU*i/8
		var p:=Vector3(cos(t)*14.6,-6.5,sin(t)*11.6)
		m.rod(p,p+Vector3.UP*.9,.32,CREAM,6,.12)
	var marks:=m.flush(g,"BowlGlazeFlashes")
	marks.position=c;marks.hide()
	return marks

static func sprig(s,c:Vector3,rad:float,h:float,tint:Color,spin:float=0.):
	s.rod(c,c+Vector3.UP*h,.22,tint.darkened(.2),6,.13)
	for i in 7:
		var a:=i*2.399+spin
		var b:=Vector3(cos(a),0,sin(a))
		var across:=Vector3(-b.z,0,b.x)
		var root:=c+Vector3.UP*((.13+.095*i)*h)
		var spread:=root+b*rad*.63+Vector3.UP*h*.23
		var end:=root+b*rad+Vector3.UP*h*(.33-.036*i)
		var left:=spread+across*rad*.36;var right:=spread-across*rad*.36
		var ridge:=spread+Vector3.UP*rad*.27
		var pale:=tint.lightened(.12*(i%3))
		s.tri(root,left,ridge,tint,Vector3.UP);s.tri(left,end,ridge,pale,Vector3.UP)
		s.tri(ridge,end,right,tint,Vector3.UP);s.tri(right,root,ridge,tint.darkened(.12),Vector3.UP)
static func green(g)->Node3D:
	var s:=Brush.new()
	var glass:=Brush.new()
	var walk:Array=[Vector3(0,0,14)]
	for r in g.ENTRY+g.RIM+g.HOME:walk.append(r[1])
	walk.append(g.ROLL)
	var ground:=-25.
	var soil:=Color("#9f8d6b");var pale:=Color("#c5bd91")
	_glasshouse_horizon(s,glass,g,ground)
	s.path(walk,47.,ground,Color("#8d9b73"))
	s.path(walk,15.8,ground+.16,pale)
	var beds:Array=[
		[Vector3(-26,ground,-43),20,37],[Vector3(-20,ground,-88),34,28],[Vector3(22,ground,-119),43,30],
		[Vector3(63,ground,-134),65,49],[Vector3(92,ground,-107),44,44],[Vector3(59,ground,-75),38,32],
		[Vector3(9,ground,-151),39,49],[Vector3(-31,ground,-195),38,48],[Vector3(-56,ground,-235),42,28]]
	for j in beds.size():
		var bed:Array=beds[j];var p:Vector3=bed[0]
		s.disc(p-Vector3.UP*(.12+.11*j),bed[1],bed[2],2.,Color("#a5ad7a").darkened(.04*(j%3)),soil,30)
		s.ring(p+Vector3.UP*(.04+.09*j),bed[1]*.81,bed[2]*.76,1.2,Color("#c1bd8a"),30)
	# A small family of greenhouse roof assemblies: pitched propagation house
	# at the crossing, scalloped shade house at the first bend, a palm rotunda.
	var c:Vector3=g.VENT_CENTER
	var drift:float=-.13
	var at:=func(x:float,z:float):return c+Vector3(x,z*drift,z)
	# Central aperture must exactly match the swept scoring dimensions.
	# No front wall crosses the low, earlier trip through this same structure.
	# West service lane skirts the scoring opening. Its own open bay
	# must not be covered by a fake pane on the ordinary upper line.
	const WEST_EAVE := -34.0
	const WEST_JAMB := -23.5
	for edge:Array in [[WEST_EAVE,WEST_JAMB,-35.,35.],[11.,24.,-35.,35.],[WEST_JAMB,11.,-35.,-17.5],[WEST_JAMB,11.,17.5,35.]]:
		var p1:Vector3=at.call(edge[0],edge[2]);var p2:Vector3=at.call(edge[1],edge[2])
		var p3:Vector3=at.call(edge[1],edge[3]);var p4:Vector3=at.call(edge[0],edge[3])
		glass.quad(p1,p2,p3,p4,Color("#b6d5c5"),Vector3.UP)
		s.rod(p1,p2,.29,FRAME,6);s.rod(p3,p4,.29,FRAME,6)
		for edge_rib:Array in [[p2,p3],[p4,p1]]:
			var a:Vector3=edge_rib[0];var b:Vector3=edge_rib[1]
			if absf(absf(a.x-c.x)-11.)<.05 and absf(a.z-b.z)>40:
				# The louver uses split rails so the open centre cannot
				# masquerade as a beam running through Shitter's rope.
				s.rod(a,a.lerp(b,.27),.25,FRAME,6)
				s.rod(b,b.lerp(a,.27),.25,FRAME,6)
			else:s.rod(a,b,.29,FRAME,6)
	for side:float in [-1,1]:
		var xo:=WEST_EAVE if side<0 else 24.0
		var vent_x:=WEST_JAMB if side<0 else 11.0
		var rail1:Vector3=at.call(vent_x,-17.5)
		var rail2:Vector3=at.call(vent_x,17.5)
		# Vent flaps are OPEN and pivot AWAY from the gap. Cream lips against
		# muted glass expose the hole even when viewed almost edge-on.
		var folded:=Vector3(side*6.8,5.8,0)
		glass.quad(rail1,rail2,rail2+folded,rail1+folded,Color("#9ec7b3"),Vector3.UP)
		# Full bright rails previously lined up with the plunger cord in chase
		# view. A slim sash and two contrasting hinge caps mark the corners
		# without drawing a false grab or crash bar through the centre.
		s.rod(rail1,rail1.lerp(rail2,.15),.14,Color("#74968a"),6)
		s.rod(rail2,rail2.lerp(rail1,.15),.14,Color("#74968a"),6)
		s.rod(rail1,rail1.lerp(rail2,.058),.31,LINEN,7)
		s.rod(rail2,rail2.lerp(rail1,.058),.31,LINEN,7)
		s.rod(rail1+folded,rail1.lerp(rail2,.24)+folded,.24,FRAME)
		s.rod(rail2+folded,rail2.lerp(rail1,.24)+folded,.24,FRAME)
		for z:float in [-17.5,0.,17.5]:
			var tip:Vector3=at.call(vent_x,z)
			if absf(z)>1.:
				s.rod(tip,tip+folded,.20,Color("#88a395"),6)
			else:
				s.rod(tip+folded*.72,tip+folded,.12,FRAME,6)
		for zz:float in [-35.,-17.5,0.,17.5,35.]:
			var beam:Vector3=at.call(xo,zz)
			s.rod(beam+Vector3(0,0,0),Vector3(beam.x,ground+1.,beam.z),.47,FRAME,6)
			var across:Vector3=at.call(vent_x,zz)
			s.rod(beam,across,.23,FRAME,6)
			if absf(zz)>34.:
				s.rod(beam-Vector3.UP*6.,beam-Vector3(side*3.4,0,0),.20,FRAME,6)
	# Tinted side panels are too high to mask the underpass; leave openings
	# for the first lap instead of faking a passage through dressing.
	var rot:=Vector3(71,ground,-112)
	s.disc(rot,22.8,22.8,2.,soil,IRON)
	s.ring(rot+Vector3.UP*.25,21.,21.,4.3,pale)
	for j in 18:
		var t:=TAU*j/18.;var u:=TAU*(j+1)/18.
		var a:=Vector3(cos(t),0,sin(t));var b:=Vector3(cos(u),0,sin(u))
		var beam:=rot+a*21.2;var high:=beam+Vector3.UP*31.
		var ridge:=rot+a*8+Vector3.UP*42.;var ridge_b:=rot+b*8+Vector3.UP*42.
		s.rod(beam,high,.43,FRAME)
		s.rod(high,rot+b*21.2+Vector3.UP*31.,.41,LINEN)
		s.rod(high,ridge,.30,FRAME);s.rod(ridge,ridge_b,.35,LINEN)
		if j%3:
			glass.quad(high,rot+b*21.2+Vector3.UP*31.,ridge_b,ridge,Color("#abc8b5"),Vector3.UP)
	for j in 4:
		var a:=j*TAU/4
		sprig(s,rot+Vector3(cos(a)*8,1,sin(a)*8),7.3,23.+2.8*j,FOLIAGE,j*.58)
	# Repeat one coherent set of REAL attachable fixtures with different
	# recognizable silhouettes: flared gutter lips, seed slats, terracotta
	# baskets holding tall leaves that don't mask the underside.
	var all:Array=g.ENTRY+g.RIM+g.VENT+g.HOME
	for j in all.size():
		var row:Array=all[j];install_grip(g,row,j,true)
		var p:Vector3=row[1];var wh:Vector3=row[2]
		var kind:=j%3
		var side:=1. if p.x>53 else -1.
		var strut:=p+Vector3(side*(.5*wh.x+4.5),3.7,0)
		# Upper hangers used to drive their uprights through the
		# lower lap. Offsetting the uprights keeps the actual grip pose.
		match row[0]:
			"RidgeBracket":strut.x-=8.
			"LouverBrace":strut.x+=18.
			"RidgeGirder":strut.z+=9.
			"RoofFork":strut.x-=12.
			"FerneryRim":strut.z+=13.
			"GlasshouseDoor":strut.x-=12.
		s.rod(Vector3(strut.x,ground+.3,strut.z),strut,.55,FRAME,8)
		s.rod(strut-Vector3.UP*5.4,p+Vector3(side*wh.x*.37,.9,0),.34,FRAME,6)
		s.rod(strut,p+Vector3(side*wh.x*.38,1.,0),.38,LINEN,6)
		if kind==2:
			s.rod(p+Vector3.UP*(wh.y*.5),p+Vector3.UP*3.9,wh.z*.42,Color("#bf8361"),12,wh.z*.51)
			s.rod(p+Vector3.UP*3.9,p+Vector3.UP*4.35,wh.z*.55,Color("#d69769"),12)
			sprig(s,p+Vector3.UP*4.,3.5,4.7,FOLIAGE,.51*j)
		elif kind==0:
			# Rolled metal half-pipe seen from below, with two rolled lips
			# and a toothed row of actual mist nozzles on the far edge.
			for z:float in [-.34,.34]:
				s.rod(p+Vector3(-wh.x*.43,1.0,wh.z*z),p+Vector3(wh.x*.43,1.0,wh.z*z),.39,LINEN,7)
			for xx:float in [-.28,0.,.28]:
				var nozzle:=p+Vector3(wh.x*xx,-.1,-wh.z*.39)
				s.rod(nozzle,nozzle+Vector3(0,.6,-1.05),.31,Color("#dfb270"),6,.19)
		else:
			for x:float in [-.34,-.17,0.,.17,.34]:
				s.block(p+Vector3(x*wh.x,wh.y*.5+.16,0),Vector3(.45,.32,wh.z*.69),Color("#e4c399"))
			for k in [-1.,1.]:
				var handle:=p+Vector3(k*wh.x*.31,.9,-wh.z*.19)
				s.rod(handle,handle+Vector3(0,2.,0),.28,IRON,6)
				s.rod(handle+Vector3.UP*2.,handle+Vector3(0,2.,wh.z*.34),.31,IRON,6)
		# Outboard benches put display plants near the chase horizon outside
		# the action. Stem/leaf pairs visibly mark the greenhouse reading.
		if j in [0,2,4,6,7,9,11,13,16,19]:
			var foot:=p+Vector3(side*20.,0,5.)
			foot.y=ground+.36
			s.disc(foot,10.,8.,2.,soil,IRON,18)
			for b in 3:
				var loc:=foot+Vector3((b-1)*4.8,0,sin(j+b)*2.)
				var h:=4.0+float((j+b)%4)
				s.rod(loc,loc+Vector3.UP*h,2.1,Color("#a86f53"),9,3.1)
				s.rod(loc+Vector3.UP*h,loc+Vector3.UP*(h+.55),3.3,Color("#cf9371"),9)
				sprig(s,loc+Vector3.UP*(h+.52),3.8,h*1.35,[LEAF,FOLIAGE,Color("#acaa67")][(j+b)%3],b*.60+j*.25)
	s.disc(g.ROLL-Vector3.UP*5.,10.3,9.5,1.9,Color("#cda97c"),IRON,22)
	for hand:float in [-1,1]:
		var support:Vector3=g.ROLL+Vector3(hand*6.,-6.86,-3.)
		s.rod(Vector3(support.x,ground-1.1,support.z),support,.83,FRAME,8)
	s.rod(g.ROLL+Vector3(-6,-7,-3),g.ROLL+Vector3(6,-7,-3),.57,IRON,8)
	preload("res://expansion/WorksContacts.gd").mesh_surface(g,s.flush(g,"GreenhouseGardenBedsGuttersAndNurseryBaskets"))
	var glass_mesh:=glass.flush(g,"OpenLouverGlazing")
	preload("res://expansion/WorksContacts.gd").mesh_surface(g,glass_mesh)
	var mat:=glass_mesh.material_override as StandardMaterial3D
	mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color=Color(1,1,1,.18);mat.roughness=.75
	var m:=Brush.new()
	for j in 8:
		var t:=TAU*j/8.
		var root:=Vector3(10.5*cos(t),0,15.5*sin(t))
		var tip:=root+Vector3(1.6*cos(t),1.5,1.6*sin(t))
		var side:=Vector3(-sin(t),0,cos(t))*.76
		m.tri(root,tip+side,tip-side,Color("#e6b784"),Vector3.UP)
	var leaves:=m.flush(g,"SkylightPetals");leaves.position=c;leaves.hide()
	return leaves

# High course surfaces need a believable middle distance from the chase lens.
# This broken circular workshop shell encloses the field without putting a
# fake window, rafter or gallery into any playable swing or plunger ray.
static func _studio_envelope(s,g,hub:Vector3):
	var ground:=hub.y
	var centre:=Vector3(39,ground-.9,-88)
	s.disc(centre,152,186,6.,Color("#b99784"),BRICK,40)
	s.ring(centre+Vector3.UP*.09,139,171,3.2,Color("#bdac91"),40)
	# Factory brick plinth; tall, mullioned clerestories flank the kiln
	# opposite each other. Soft colours stay behind the green/coral grips.
	for j in 32:
		var a:=TAU*j/32;var b:=TAU*(j+1)/32
		var p:=centre+Vector3(cos(a)*151.,0,sin(a)*184.)
		var q:=centre+Vector3(cos(b)*151.,0,sin(b)*184.)
		var inward:Vector3=((p+q)*.5-centre).normalized()
		var x:=p.direction_to(q);var basis_:=Basis(x,Vector3.UP,x.cross(Vector3.UP))
		var c:Vector3=(p+q)*.5
		var width:=p.distance_to(q)
		var h:=68.+float(j%3)*2.4
		s.block(c+Vector3.UP*(h*.54),Vector3(width+.35,h*1.08,2.5),Color("#b39086"),basis_)
		s.block(c+Vector3.UP*17.-inward*1.45,Vector3(width+.1,31.,.4),Color("#b9a28c"),basis_)
		s.block(c+Vector3.UP*(h*.65)-inward*1.7,Vector3(width*.81,16.9,.7),Color("#bfc6b6"),basis_)
		s.block(c+Vector3.UP*(h*.65)-inward*2.11,Vector3(width*.70,13.6,.31),Color("#829d9a"),basis_)
		s.block(c+Vector3.UP*(h*.65)-inward*2.40,Vector3(.6,14.3,.20),Color("#c9c4ad"),basis_)
		s.block(c+Vector3.UP*(h*.65+1.8)-inward*2.39,Vector3(width*.72,.55,.21),Color("#c9c4ad"),basis_)
		s.rod(p+Vector3.UP*.3,p+Vector3.UP*(h*1.04),1.,Color("#957b75"),7)
		s.rod(p+Vector3.UP*h,q+Vector3.UP*h,.83,Color("#b7a495"),7)
		if j%2==0:
			var apex:=p-inward*(24.+j%3)+Vector3.UP*(h+8.)
			s.rod(p+Vector3.UP*h,apex,.68,Color("#887876"),6)
			s.rod(apex,q+Vector3.UP*h,.53,Color("#95837b"),6)
	# Potters tend the great kiln from a continuous inner helical scaffold:
	# kiln bats reach outward from its shoulder. It occupies the interior
	# of the turn, with the rider outside, never an invisible through-wall.
	var previous:=Vector3.INF
	var previous_edge:=Vector3.INF
	for j in range(1,g.ENTRY.size()):
		var shape:Vector3=g.ENTRY[j][1]
		var away:=Vector3(shape.x-hub.x,0,shape.z-hub.z).normalized()
		var deck:=shape-away*16.-Vector3.UP*5.3
		var inner:=deck-away*8.6
		if previous.is_finite():
			s.quad(previous,deck,inner,previous_edge,Color("#b48e6c"),Vector3.UP)
			s.quad(previous-Vector3.UP*1.05,deck-Vector3.UP*1.05,deck,previous,Color("#917666"),away)
			s.rod(previous_edge+Vector3.UP*2.1,inner+Vector3.UP*2.1,.30,CREAM)
		s.rod(inner,inner+Vector3.UP*2.1,.27,Color("#856f65"))
		s.rod(deck-Vector3.UP*3.,shape+Vector3.UP*.8,.47,Color("#a3886e"))
		if j<14 and j%2==0:
			vase(s,inner+Vector3.UP*.1,1.75,3.5,CREAM if j%4 else TEAL)
		previous=deck;previous_edge=inner
	# Recognisable downward-thrown outline above the highest gallery.
	turn(s,hub,[[.19,57.,Color("#b88873")],[.19,76.,CREAM],[.20,76.9,BRICK],[.19,86.,Color("#936d62")],[.235,87.4,CREAM],[.235,89.2,DARK],[.16,89.2,DARK],[.15,85.5,DARK]],27.,25.,24)
	s.disc(hub+Vector3.UP*85.4,4.3,4.0,.1,DARK,DARK,20)
	# A framed, scalloped display wall, not a blank sky behind the prize.
	for side:float in [-1.,1.]:
		var foot:Vector3=g.ROLL+Vector3(side*15.,-13.,-13.)
		s.rod(Vector3(foot.x,ground-.9,foot.z),foot,1.4,Color("#ba8064"),10)
		s.rod(foot,foot+Vector3.UP*24.,1.4,Color("#ba8064"),10,.90)
		vase(s,foot+Vector3.UP*24.,3.1,5.,CREAM)
	s.rod(g.ROLL+Vector3(-16,7.8,-13.),g.ROLL+Vector3(16,7.8,-13.),.74,Color("#ceb38c"),8)

static func _glasshouse_horizon(s,glass,g,ground:float):
	var yard:=Vector3(23,ground-1.2,-118)
	s.disc(yard,180.,193.,4.,Color("#9cad83"),Color("#72896b"),46)
	s.ring(yard+Vector3.UP*.08,144.,169.,7.5,Color("#b1b18d"),42)
	# Distant shelterbelts ground the landscape. Low overlapping crowns,
	# varied species/height and a hedgerow border, not repeated green cones.
	for j in 39:
		var a:=TAU*j/39.
		var p:=yard+Vector3(cos(a)*(144.+5.*sin(j*1.73)),.55,sin(a)*(166.+7.*cos(j*1.12)))
		var h:=17.+8.*sin(j*1.63)+5.*cos(j*.61)
		s.rod(p,p+Vector3.UP*(h*.65),1.95,Color("#958975"),7,.92)
		turn(s,p,[[.12,h*.32,Color("#668b71")],[.85,h*.44,Color("#709779")],[1.,h*.68,Color("#7da180")],[.77,h*.86,Color("#91af8b")],[.08,h,Color("#91af8b")]],8.+j%4,8.4+j%3,10,j*.4)
	# A tall Victorian nursery facade wraps both shoulders. Connecting thin
	# curved ribs and misty glass panes explain why we can swing so high.
	# Ports are outside (+/- distance) the route; no panes mask the chase.
	for k in 2:
		var pc:=Vector3(23,ground,-113)
		var radius:=159. if k==0 else 163.
		for j in 10:
			var a:=(-1.43+.26*j) if k==0 else (1.55+.24*j)
			var b:=a+(.26 if k==0 else .24)
			var f:=Vector3(cos(a),0,sin(a));var v:=Vector3(cos(b),0,sin(b))
			var p:=pc+f*radius;var q:=pc+v*radius
			var high:=54.+2.5*cos(j*.65)
			var crown:=p+Vector3.UP*high;var crown2:=q+Vector3.UP*high
			var ridge:=crown-f*12.+Vector3.UP*9.6;var ridge2:=crown2-v*12.+Vector3.UP*9.6
			s.rod(p,crown,.77,Color("#729688"),7);s.rod(crown,crown2,.75,Color("#98ae96"),7)
			s.rod(crown,ridge,.56,Color("#8aa28e"),7);s.rod(ridge,ridge2,.54,Color("#b3baa0"),7)
			s.rod(p+Vector3.UP*17.,q+Vector3.UP*17.,.33,Color("#86a591"),6)
			glass.quad(p+Vector3.UP*17.,q+Vector3.UP*17.,crown2,crown,Color("#b0c9b9"),f+v)
			glass.quad(crown,crown2,ridge2,ridge,Color("#c3d6bc"),Vector3.UP)
			if j%3==0:
				sprig(s,p-f*9.+Vector3.UP*.4,6.7,27.+4.*cos(j),Color("#7b9e76"),j*.4)
	# A second (exterior) window tool gives the garden plan vertical depth
	# without a curtain of glass or a frame in the playable central opening.
	for k in 2:
		var p:=g.ENTRY[2 if k==0 else 8][1] as Vector3
		var off:float=-36. if k==0 else 30.
		for j in 7:
			var a:Vector3=p+Vector3(off,-9.,(j-3)*6.4)
			var b:Vector3=a+Vector3(signf(off)*12.5,5.0,0)
			s.rod(a,b,.43,Color("#a2ab86"),6)
			if j%3==0:s.rod(a,Vector3(a.x,ground,a.z),.57,Color("#88987d"),7)
			if j<6:
				glass.quad(a,a+Vector3.BACK*6.4,b+Vector3.BACK*6.4,b,Color("#c9d5b3"),Vector3.UP)
				s.rod(b,b+Vector3.BACK*6.4,.46,Color("#aab292"),6)
