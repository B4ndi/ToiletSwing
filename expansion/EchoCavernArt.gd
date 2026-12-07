extends RefCounted
## Water-cut limestone with a rising floor, bell-shaped ceiling and dry
## crystalline flowstone. Static shells and equipment use their drawn faces.
const K:=preload("res://expansion/PinMuseumScenery.gd")
const U:=Vector3.UP
const X:=Vector3.RIGHT
const Z:=Vector3.BACK
const L:=1<<8
const JADE:=Color("#77ccb1")
const IVORY:=Color("#d4dfc7")
const MINT:=Color("#afdbcd")
const SHALE:=Color("#556f75")
const IRON:=Color("#395557")
const BRONZE:=Color("#b58b56")
const GOLD:=Color("#f0bd63")
const F:=Vector3(-.9238795,0,.3826834)
const C:=Vector3(74,0,-121)
const SEG:=48
const RINGS:=[0.,.32,.63,.83,1.]
static func body(m:MeshInstance3D,layer:int,group:String)->StaticBody3D:
	var b:=StaticBody3D.new();b.name="Contact";b.collision_layer=layer;b.collision_mask=0;b.add_to_group(group);m.add_child(b)
	var s:=CollisionShape3D.new();var shape:=m.mesh.create_trimesh_shape();shape.backface_collision=true;s.shape=shape;b.add_child(s)
	return b
static func solid(k,g,n:String,layer:=L|1,kind:="break_floor")->MeshInstance3D:
	var m:MeshInstance3D=k.flush(g,n);body(m,layer,kind);return m
static func vertex(t:float,r:float,upper:bool)->Vector3:
	var f:=1.+.055*sin(3*t+.35)+.035*cos(5*t-.8)+.015*sin(9*t)
	var p:=C+Vector3(222*cos(t)*r*f,0,196*sin(t)*r*f)
	var h:=(-35.+.025*(p.x-C.x)+3.*sin(p.x*.026)*cos(p.z*.037)+6.*pow(r,2.))
	if upper:h=70.+8.*cos(p.x*.017)-4.5*sin(p.z*.027)-14.*r*r
	p.y=h;return p
static func bary_y(q:Vector2,a:Vector3,b:Vector3,c:Vector3)->float:
	var av:=Vector2(a.x,a.z);var ab:=Vector2(b.x-a.x,b.z-a.z);var ac:=Vector2(c.x-a.x,c.z-a.z)
	var d:=ab.cross(ac);if absf(d)<.00001:return INF
	var u:float=(q-av).cross(ac)/d;var v:float=ab.cross(q-av)/d
	if u>=-.0001 and v>=-.0001 and u+v<=1.0001:return a.y+(b.y-a.y)*u+(c.y-a.y)*v
	return INF
static func shell_y(p:Vector3,upper:bool)->float:
	var q:=Vector2(p.x,p.z)
	if p.distance_squared_to(Vector3(C.x,p.y,C.z))<.0001:return vertex(0.,0.,upper).y
	var angle:=fposmod(atan2((p.z-C.z)/196.,(p.x-C.x)/222.),TAU)
	var i:=floori(angle/TAU*SEG)%SEG
	for j in RINGS.size()-1:
		var a:=vertex(TAU*i/SEG,RINGS[j],upper);var b:=vertex(TAU*(i+1)/SEG,RINGS[j],upper)
		var c:=vertex(TAU*(i+1)/SEG,RINGS[j+1],upper);var d:=vertex(TAU*i/SEG,RINGS[j+1],upper)
		var y:=bary_y(q,a,b,c);if is_finite(y):return y
		y=bary_y(q,a,c,d);if is_finite(y):return y
	return -40. if not upper else 75.
static func shell(g):
	var rock:=K.new()
	var lo:=K.new()
	var roof:=K.new()
	for i in SEG:
		var t:=TAU*i/SEG;var n:=TAU*(i+1)/SEG
		for j in RINGS.size()-1:
			for upper:bool in [false,true]:
				var a:=vertex(t,RINGS[j],upper);var b:=vertex(n,RINGS[j],upper);var c:=vertex(n,RINGS[j+1],upper);var d:=vertex(t,RINGS[j+1],upper)
				var tint:Color=[Color("#677f80"),Color("#77938c"),Color("#8dafa0"),Color("#89a6a0")][j]
				if upper:tint=[Color("#6f898f"),Color("#96aaa2"),Color("#acbcb0"),Color("#a7b7a8")][j]
				var brush = roof if upper else lo
				var norm:Vector3=-U if upper else U
				brush.tri(a,b,c,tint.lightened(.033*(i%3)),norm);brush.tri(a,c,d,tint.darkened(.026*((i+2*j)%3)),norm)
		var low:=vertex(t,1.,false);var low_n:=vertex(n,1.,false)
		var high:=vertex(t,1.,true);var high_n:=vertex(n,1.,true)
		var prev:=low;var prev_n:=low_n
		for j in 8:
			var f:float=[.09,.21,.30,.37,.52,.71,.80,1.][j]
			var wave:=sin(f*PI)
			var e:=low.lerp(high,f);var h:=low_n.lerp(high_n,f)
			e.y+=wave*(5.2*sin(t*3.0+f)+2.7*cos(t*5.-f*2.))
			h.y+=wave*(5.2*sin(n*3.0+f)+2.7*cos(n*5.-f*2.))
			var band:float=[.018,.054,.031,.056,.023,.045,.02,0][j]
			e=e.lerp(Vector3(C.x,e.y,C.z),band*(1.+.33*sin(3*t)));h=h.lerp(Vector3(C.x,h.y,C.z),band*(1.+.33*sin(3*n)))
			var tint:Color=[Color("#729b93"),Color("#87b0a1"),Color("#b7c9b3"),Color("#849596"),Color("#b4b8aa"),Color("#beccbb"),Color("#889a96"),Color("#9eada4")][j]
			rock.quad(prev,prev_n,h,e,tint.darkened(.035*(i%3)),C-prev)
			prev=e;prev_n=h
	solid(lo,g,"DryLimestoneBed");solid(rock,g,"FoldedLimestoneWalls");solid(roof,g,"KarstCeiling")
static func ellipse(k,c:Vector3,ax:Vector3,ay:Vector3,r:float,col:Color,n:=12):
	for i in n:
		var a:=TAU*i/n;var b:=TAU*(i+1)/n
		k.rod(c+ax*cos(a)+ay*sin(a),c+ax*cos(b)+ay*sin(b),r,col,8)
static func grip(g,row:Array)->MeshInstance3D:
	var k:=K.new();var style:String=row[3];var c:=JADE
	if style in ["call","answer","ladder","rail"]:c=GOLD if style!="rail" else MINT
	match style:
		"piton":
			ellipse(k,U*.28,X*3.5,U*2.,.80,c,12)
			k.rod(-X*3.36+U*.28,X*3.36+U*.28,.52,IVORY,9)
			k.rod(U*1.95,U*3.4,.63,IRON,9)
		"ring":
			ellipse(k,U*.22,X*3.02,U*2.45,.74,c,14)
			k.rod(-X*2.90+U*.35,X*2.9-U*.36,.45,IRON,8)
			k.rod(U*2.47,U*3.4,.69,BRONZE,9)
		"yoke":
			k.rod(-X*4.-U*.5,X*4.-U*.5,.78,c,10)
			for dx:float in [-1.,1.]:
				k.rod(X*dx*3.76-U*.5,X*dx*2.51+U*1.86,.62,c,8);k.rod(X*dx*2.51+U*1.86,U*3.2,.52,IRON,8)
			k.rod(U*2.82,U*3.4,.68,BRONZE,9)
		"pick":
			k.rod(-X*4.-U*1.2,-X*2.07+U*.8,.35,c,7,.97);k.rod(-X*2.07+U*.8,X*1.92+U*.61,.97,c,7,.82);k.rod(X*1.92+U*.61,X*4.3-U*.92,.82,c,7,.26)
			k.rod(-U*2.1,U*3.4,.59,BRONZE,9)
		"node":
			k.rod(-U*.9,U*1.55,2.12,c,6,1.70);k.rod(-U*.9,-U*2.45,2.12,IVORY,6,.12)
			for dx:float in [-1.,1.]:k.rod(X*dx*.74+U*.91,X*dx*3.45-U*.08,1.19,MINT,5,.34)
			k.rod(U*1.55,U*3.4,.63,BRONZE,8)
		"rail":
			k.rod(-X*4.3-U*.40,X*4.3-U*.4,.74,c,9)
			for dx:float in [-1.,1.]:k.rod(X*dx*3.6-U*.4,U*3.38,.51,IRON,8)
		"call":
			k.rod(-X*2.6-U*1.36,X*2.6-U*1.36,.69,GOLD,9)
			for dx:float in [-1.,1.]:
				k.rod(X*dx*2.6-U*1.36,X*dx*2.6+U*2.21,.69,GOLD,9)
				k.rod(X*dx*2.6+U*2.21,X*dx*2.6+U*2.5,.71,IVORY,9)
			k.rod(-U*1.35,U*3.4,.50,BRONZE,9)
		"answer":
			k.rod(-U*1.32,U*.46,2.94,GOLD,12,1.83);k.rod(U*.46,U*1.87,1.83,GOLD,12,.66)
			k.rod(-U*1.24,-U*2.07,.65,BRONZE,8);k.rod(U*1.87,U*3.4,.53,IRON,8)
		"ladder":
			for dx:float in [-1.,1.]:k.rod(X*dx*3.-U*1.25,X*dx*3.+U*3.45,.51,BRONZE,10)
			for h:float in [-.84,.9,2.65]:k.rod(-X*3.+U*h,X*3.+U*h,.57,GOLD,9)
	var m:=solid(k,g,row[0],1,"fixture");m.position=row[1]
	if style=="call":m.rotation.y=1.24
	return m
static func pillar(k,p:Vector3,q:Vector3,r:float,tip:float,col:Color,sides:=9):
	var delta:=q-p
	for i in 4:
		var a:=i/4.;var b:=(i+1)/4.
		var h:=delta.cross(X).normalized()*.18
		var pa:=p+delta*a+h*sin(a*PI)*r*.32
		var pb:=p+delta*b+h*sin(b*PI)*r*.32
		k.rod(pa,pb,lerpf(r,tip,pow(a,.73)),col.darkened(.022*i),sides,lerpf(r,tip,pow(b,.73)))
static func suspensions(g,rows:Array):
	var rock:=K.new();var fittings:=K.new()
	for i in rows.size():
		var row:Array=rows[i];var p:Vector3=row[1]
		var top_y:=shell_y(p,true);var base:=Vector3(p.x,top_y+.10,p.z)
		if row[3]=="ladder":
			for side:float in [-1.,1.]:
				var xz:Vector3=p+X*side*3.
				var top:=Vector3(xz.x,shell_y(xz,true)+.07,xz.z)
				var cap:=Vector3(xz.x,p.y+g.RUNG_TRAVEL+4.25,xz.z)
				pillar(rock,top,cap,2.34,.82,IVORY,8)
				fittings.rod(cap-U*.52,cap,.88,IRON,10)
				var part:=K.new();part.rod(Vector3.ZERO,U,.30,BRONZE,8)
				var m:=solid(part,g,"LadderTape"+str(g.tapes.size()),L,"fixture");m.set_meta("ceiling",cap.y-.51);g.tapes.append(m)
			continue
		var collar:=p+U*6.8
		var size:=3.43+.82*(i%4)
		pillar(rock,base,collar,size,.91,IVORY if i%4 else MINT,7+i%3)
		fittings.rod(collar-U*.92,collar+U*.20,1.04,BRONZE,10)
		fittings.rod(p+U*3.34,collar-U*.78,.57,IRON,10)
		# Welded side-set bolts in the large cut limestone collar.
		fittings.rod(collar-X*1.03-U*.24,collar+X*1.03-U*.24,.31,JADE,8)
	solid(rock,g,"CaveOrganDrops",L);solid(fittings,g,"SleevesAndBuriedPins",L)
static func update_tape(g,i:int):
	var m:MeshInstance3D=g.tapes[i]
	var p:Vector3=g.rung_position()+X*(-3. if i==0 else 3.)+U*3.42
	var h:float=m.get_meta("ceiling")
	m.position=p;m.scale=Vector3(1,maxf(.05,h-p.y),1)
static func lens(g,n:String,p:Vector3,rad:float)->MeshInstance3D:
	var k:=K.new();k.rod(-Z*.15,Z*.15,rad,Color.WHITE,9)
	var m:=solid(k,g,n,L,"fixture");m.position=p;m.rotation.y=atan2(F.x,F.z)
	var mat:=StandardMaterial3D.new();mat.roughness=.77;mat.emission_enabled=true;m.material_override=mat
	return m
static func light_state(m:MeshInstance3D,t:float):
	var mat:=m.material_override as StandardMaterial3D
	mat.albedo_color=Color("#7a958b").lerp(Color("#ffdb9b"),t);mat.emission=Color("#efaa49");mat.emission_energy_multiplier=.04+t*.57
static func resonator(g):
	# The acoustic witness diaphragms touch the two copper runs. Outbound line
	# turns against an actual above-route sounding board, then comes back.
	var k:=K.new();var a:Vector3=g.SIGNAL[0][1]+U*6.15
	var b:Vector3=g.SIGNAL[1][1]+U*6.15
	var reflect:=Vector3(37,39,-253)
	var crown:=Vector3(reflect.x,shell_y(reflect,true)+.05,reflect.z)
	k.rod(reflect,crown,.58,BRONZE,9);k.rod(reflect-F*.72,reflect+F*.72,3.88,JADE,12);k.rod(a,reflect,.48,BRONZE,9);k.rod(reflect,b,.48,BRONZE,9)
	for i in 7:
		var t:=float(i+1)/8.;var p:Vector3=a.lerp(reflect,t*2.) if t<.5 else reflect.lerp(b,(t-.5)*2.)
		var r:=1.09 if i!=3 else 2.57
		if i!=3:k.rod(p-F*.25,p+F*.25,r+.20,IRON,10)
		g.pulse.append(lens(g,"ResonanceWitness"+str(i),p+F*(.87 if i==3 else .40),r))
	# Housings are junctions at the ceiling collars, not unsupported effects.
	k.rod(a-F*.44,a+F*.44,1.24,IRON,10);k.rod(b-F*.44,b+F*.44,1.24,IRON,10)
	g.call_face=lens(g,"SendingDiaphragm",a+F*.59,.96);g.answer_face=lens(g,"ReturningDiaphragm",b+F*.59,.96)
	solid(k,g,"MountedEchoIndicators",L)
static func shelf(g,at:Vector3,start:bool):
	var k:=K.new();var c:=at+Vector3(0,0,3.3 if start else -2.8)
	var bottom:=shell_y(c,false)
	var radius:=8.8 if start else 6.5
	var base:=Color("#6d8785");var top:=Color("#b8cec0")
	for i in 13:
		var t:=TAU*i/13.;var u:=TAU*(i+1)/13.
		var v:=Vector3(cos(t)*(1.+.055*cos(3*t))*radius,0,sin(t)*radius*(1.15 if start else .92))
		var w:=Vector3(cos(u)*(1.+.055*cos(3*u))*radius,0,sin(u)*radius*(1.15 if start else .92))
		var p:=c+v;var q:=c+w;var p1:=c+v*.84-U*3.4;var q1:=c+w*.84-U*3.4
		var p2:=Vector3(c.x+v.x*.94,bottom-1.,c.z+v.z*.94);var q2:=Vector3(c.x+w.x*.94,bottom-1.,c.z+w.z*.94)
		k.tri(c,p,q,top.darkened(.022*(i%3)),U);k.quad(p,q,q-U*.55,p-U*.55,JADE,v);k.quad(p-U*.55,q-U*.55,q1,p1,IVORY,v);k.quad(p1,q1,q2,p2,base.darkened(.035*(i%3)),v)
	var m:=solid(k,g,"MouthLedge" if start else "DaylightLedge",1,"floor" if start else "break_floor")
	if not start:m.get_node("Contact").add_to_group("finish_pad")
static func route_clear(g,p:Vector3)->bool:
	var all_rows:Array=g.ENTRY+g.RIM+g.SIGNAL+[g.BACKUP]+g.HOME
	for item:Array in all_rows:
		var q:Vector3=item[1]
		if Vector2(q.x-p.x,q.z-p.z).length()<29.:return false
	return true
static func chambers(g):
	# Banks of organ-pipe drapery, flat-faced coralloid cones, and a quiet dry
	# mineral channel. Randomness is local and deterministic.
	var rng:=RandomNumberGenerator.new();rng.seed=470617
	var formations:=K.new()
	for i in 76:
		var a:=TAU*i/76.+rng.randf_range(-.04,.04)
		var p:=vertex(a,rng.randf_range(.55,.93),false)
		if not route_clear(g,p):continue
		var sy:=shell_y(p,false);p.y=sy-.4
		var high:=rng.randf_range(8.,24.)
		pillar(formations,p,p+Vector3(rng.randf_range(-1.9,1.9),high,1.),rng.randf_range(4.6,9.1),.24,IVORY if i%3 else MINT)
		for j in 3:
			var theta:=TAU*j/3.+a
			var side:=p+Vector3(5.6*cos(theta),0,5.6*sin(theta));side.y=shell_y(side,false)-.27
			pillar(formations,side,side+U*high*(.27+.08*j),2.04+.56*j,.12,IVORY.lightened(.09),7)
	for i in 27:
		var a:=TAU*i/27.;var p:=vertex(a,.84,true);p.y=shell_y(p,true)+.20
		for j in 5:
			var q:=p+Vector3(3.4*cos(a+PI*.5)*j,0,3.4*sin(a+PI*.5)*j)
			q.y=shell_y(q,true)+.28
			var drop:=11.+5.*cos(j*.86+a)
			pillar(formations,q,q-U*drop,2.75,.25,IVORY if j%2 else MINT,7)
	solid(formations,g,"PipeOrganFlowstone",L)
static func antiphon(g):
	# A freestanding limestone "organ" grows from a continuous folded pedestal
	# separating the low rim and the upper cut. Real fluting, not giant markers.
	var k:=K.new();var c:=Vector3(59,0,-229)
	var shades:Array[Color]=[Color("#94adae"),Color("#c0cec1"),Color("#cfd1b4"),Color("#94b2ad")]
	for i in 11:
		var off:=float(i-5)
		var p:=Vector3(c.x+off*2.53,0,c.z+absf(off)*.63+.63*cos(off*.60))
		p.y=shell_y(p,false)-.36
		var h:=40.-3.0*absf(off)+4.*sin(i*2.26)
		var base:=2.05+.19*cos(i*1.2);var top:=p+Vector3(.3*cos(off),h,.53)
		var shade:=shades[i%4]
		k.rod(p,p+U*(h*.21),base*1.45,shade.darkened(.18),9,base)
		k.rod(p+U*(h*.21),top,base,shade,9,base*.79)
		k.rod(top,top+U*(2.5+1.1*sin(off)),base*.79,shade.lightened(.06),9,.19)
		var tongue:=p+Z*base*.9
		k.rod(tongue+U*(h*.11),tongue+U*(h*.83),.42,shade.darkened(.15),7,.18)
	# A diverging patch of small mineral candles makes the scale intelligible.
	for i in 15:
		var a:=TAU*i/15.;var p:=c+Vector3(17.5*cos(a),0,6.75*sin(a))
		p.y=shell_y(p,false)-.26
		pillar(k,p,p+U*(3.+2.7*cos(a)*cos(a)),1.46,.22,MINT,7)
	solid(k,g,"AntiphonStoneOrgan",L)
static func build(g):
	shell(g);var rows:Array=g.ENTRY+g.RIM+g.SIGNAL+[g.BACKUP]+g.HOME
	for i in rows.size():
		var row:Array=rows[i];var m:=grip(g,row)
		if i==0:g.mark_first_beam(m)
		if row[3]=="ladder":g.ladder=m;g.ladder_body=m.get_node("Contact")
	suspensions(g,rows);resonator(g);chambers(g);antiphon(g)
