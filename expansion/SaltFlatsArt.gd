extends RefCounted
const Ink:=preload("res://expansion/PinMuseumScenery.gd")
const SALT:=Color("#e2dbcc")
const CREAM:=Color("#f1e7d2")
const STEEL:=Color("#586e73")
const IRON:=Color("#384e58")
const RUST:=Color("#ba7866")
const DEEP:=Color("#855851")
const JADE:=Color("#9acdc4")
const GOLD:=Color("#d8ac69")
const SHALE:=Color("#ac9488")
const WET:=Color("#a5a59e")
const UP:=Vector3.UP
const X:=Vector3.RIGHT
const Z:=Vector3.BACK
# Brine ponds have actual damp sediment and collision at the clipped water
# height. These knots shape shallow basins in the same connected terrain.
const PONDS:=[
	[Vector2(41,-103),Vector2(73,102),-.18],[Vector2(-56,-204),Vector2(68,72),.72],
	[Vector2(72,-277),Vector2(64,124),.04],[Vector2(-42,-369),Vector2(82,84),-.14],
	[Vector2(20,-492),Vector2(71,92),-.22],[Vector2(-73,-588),Vector2(89,67),.13],
	[Vector2(-67,-707),Vector2(71,74),.14],[Vector2(-160,-700),Vector2(62,78),-.15],
	[Vector2(154,-593),Vector2(57,90),.18],[Vector2(-225,-362),Vector2(75,102),-.55],
	[Vector2(151,-72),Vector2(61,64),-.15]]
static func solid(n:MeshInstance3D,kind:String,body_name:="Surface")->MeshInstance3D:
	var b:=StaticBody3D.new();b.name=body_name;b.add_to_group(kind);n.add_child(b)
	var c:=CollisionShape3D.new();var s:=n.mesh.create_trimesh_shape();s.backface_collision=true;c.shape=s;b.add_child(c);return n

static func nearest_uv(pos:Vector2)->Vector2:
	var best:=10.;var num:=0
	for i:int in PONDS.size():
		var p:Array=PONDS[i];var d:Vector2=(pos-Vector2(p[0])).rotated(p[2])/Vector2(p[1])
		var r:=d.length()+.075*sin(d.x*3.1+d.y*4.0)+.040*sin(d.y*7.-d.x*2.)
		if r<best:best=r;num=i
	return Vector2(best,num)

static func height(pos:Vector2) -> float:
	var d:=nearest_uv(pos).x
	var y:float=-8.7+2.1*sin(pos.x*.009+pos.y*.008)+.8*cos(pos.y*.027)
	y-=17.*(1.-smoothstep(.39,1.12,d))
	# The launch bank actually meets the stall, falls away into exposed salt
	# strata, and never spans the player's flight or hangs over the horizon.
	var start:=Vector2(pos.x+4,(pos.y-17.)*.71).length()
	y+=49.*(1.-smoothstep(10.,73.,start))
	var outer:=maxf(absf((pos.x+30.)/337.),absf((pos.y+338.)/544.))
	y+=smoothstep(.81,1.,outer)*(64.+9.*sin(pos.x*.047)+12.*cos(pos.y*.018)+8.*cos(pos.x*.024+pos.y*.013))
	return y

static func sample_grid(i:int,j:int)->Vector3:
	var x:float=-432.+i*12.+sin(float(i*19+j*41))*1.67
	var z:float=-992.+j*12.+cos(float(i*53-j*11))*1.28
	return Vector3(x,height(Vector2(x,z)),z)

static func bed_surface(pos:Vector2)->float:
	# Exact interpolated face of the tessellated salt bed, not the continuous
	# sampling function, for joined props at the shoreline.
	var ci:=floori((pos.x+432.)/12.);var cj:=floori((pos.y+992.)/12.)
	for i in range(ci-1,ci+2):
		for j in range(cj-1,cj+2):
			var a:=sample_grid(i,j);var b:=sample_grid(i+1,j);var c:=sample_grid(i+1,j+1);var d:=sample_grid(i,j+1)
			for tri in [[a,b,d],[d,b,c]]:
				var u:Vector3=tri[0];var v:Vector3=tri[1];var w:Vector3=tri[2]
				if not Geometry2D.is_point_in_polygon(pos,PackedVector2Array([Vector2(u.x,u.z),Vector2(v.x,v.z),Vector2(w.x,w.z)])):continue
				var n:Vector3=(v-u).cross(w-u)
				return u.y-(n.x*(pos.x-u.x)+n.z*(pos.y-u.z))/n.y
	return height(pos)

static func wet_face(wet,a:Vector3,b:Vector3,c:Vector3,water_y:float):
	var pts:Array[Vector3]=[]
	for pair in [[a,b],[b,c],[c,a]]:
		var f:Vector3=pair[0];var t:Vector3=pair[1]
		if f.y<water_y:pts.append(Vector3(f.x,water_y,f.z))
		if (f.y<water_y)!=(t.y<water_y):
			pts.append(f.lerp(t,(water_y-f.y)/(t.y-f.y)))
	if pts.size()<3:return
	var bank:=int(nearest_uv(Vector2(a.x+b.x+c.x,a.z+b.z+c.z)/3.).y)
	for j in range(1,pts.size()-1):wet[bank].tri(pts[0],pts[j],pts[j+1],CREAM,UP)

static func terrain(g):
	var k:=Ink.new();var wet:Array=[];var points:Array[PackedVector3Array]=[]
	for i:int in PONDS.size():wet.append(Ink.new())
	for i in 68:
		var col:=PackedVector3Array()
		for j in 102:col.append(sample_grid(i,j))
		points.append(col)
	for i in 67:
		for j in 101:
			var a:=points[i][j];var b:=points[i+1][j];var c:=points[i+1][j+1];var d:=points[i][j+1]
			for tri:Array in [[a,b,d],[d,b,c]]:
				var u:Vector3=tri[0];var v:Vector3=tri[1];var w:Vector3=tri[2]
				var center:Vector3=(u+v+w)/3.
				var stone:=smoothstep(-18.,-8.,center.y)
				var shade:=WET.lerp(SALT,stone).lerp(SHALE,smoothstep(14.,42.,center.y)*.85)
				shade=shade.darkened(.022*(1.+sin(center.x*.03+center.z*.015)))
				k.tri(u,v,w,shade,UP)
				if minf(u.y,minf(v.y,w.y))<g.WATER:wet_face(wet,u,v,w,g.WATER)
	var n:=solid(k.flush(g,"ContinuousSaltBed"),"break_floor")
	var shaders:=ShaderMaterial.new();shaders.shader=preload("res://expansion/SaltFlatsPan.gdshader");n.material_override=shaders
	for i:int in wet.size():
		if wet[i].count==0:continue
		var pool:=solid(wet[i].flush(g,"BrinePond%02d"%i),"water")
		var material:=preload("res://WaterLook.gd").surface("")
		if i%4==1:preload("res://WaterLook.gd").tint(material,"#b5757d","#d6a9a1","#eee5cf",.46,.34,.90,.17)
		else:preload("res://WaterLook.gd").tint(material,"#608c98","#9bc1c3","#eee7d4",.48,.38,.90,.17)
		pool.material_override=material
		var body:StaticBody3D=pool.get_node("Surface");body.collision_layer=g.WATER_LAYER
		var bounds:=pool.mesh.get_aabb();bounds.position-=UP*7.;bounds.size.y=7.
		body.set_meta("pool_bounds",bounds);g.water_pans.append(body)

static func ring(k,c:Vector3,rx:float,ry:float,col:Color,thick:float,axis:=Vector3.BACK):
	var ax:=axis.normalized();var r:=UP.cross(ax).normalized();var last:=c+r*rx
	for j in range(1,17):
		var t:=TAU*j/16.;var p:=c+r*rx*cos(t)+UP*ry*sin(t)
		k.rod(last,p,thick,col,7);last=p

static func fixture(k,kind:String,alt:bool):
	var paint:=GOLD if alt else RUST
	match kind:
		"rake":
			k.rod(Vector3(-5.6,.82,0),Vector3(5.6,.82,0),.64,paint,9)
			for j in 7:
				var xx:float=-4.85+j*1.61
				k.rod(Vector3(xx,.81,0),Vector3(xx,-.92,1.06),.38,STEEL,8,.24)
				k.rod(Vector3(xx,-.92,1.06),Vector3(xx,-1.56,2.14),.24,CREAM,7,.14)
			k.rod(Vector3(-2,.85,0),Vector3(0,2.78,-.3),.36,IRON,7)
			k.rod(Vector3(0,2.78,-.3),Vector3(2,.85,0),.36,IRON,7)
		"gauge","wind_vane":
			# Wind vane has a high yoke above the axle. An across-the-middle
			# gauge boom would sit directly inside the chase-camera sweep.
			var y:=3.95 if kind=="wind_vane" else .81
			k.rod(Vector3(-4.8,y,0),Vector3(4.8,y,0),.47,STEEL,9)
			if kind=="wind_vane":
				for px:float in [-3.5,2.7]:k.rod(Vector3(px,1.77,0),Vector3(px,y,0),.36,IRON,8)
				k.rod(Vector3(0,-.69,0),Vector3(0,.72,0),.26,IRON,8)
			for x:float in [-3.5,2.7]:
				k.block(Vector3(x,-.1,0),Vector3(1.33,4.73,1.14),paint)
				for j in 3:k.block(Vector3(x,-1.29+j*1.17,.58),Vector3(1.21,.4,.12),CREAM)
			k.rod(Vector3(0,-.79,-1.3),Vector3(0,-.79,1.44),.8,STEEL,10)
		"auger":
			k.rod(-X*5.1,X*5.1,.73,IRON,12)
			var last:=Vector3(-4.5,1.18,0)
			for i in range(1,31):
				var t:=i/30.;var p:=Vector3(-4.5+9*t,cos(TAU*t*2.5)*1.21,sin(TAU*t*2.5)*1.21)
				k.rod(last,p,.49,paint,8);last=p
			for x:float in [-4.9,4.9]:
				k.rod(Vector3(x-.2,0,0),Vector3(x+.2,0,0),1.41,STEEL,11)
		"wheel","sector_valve":
			if kind=="wheel":
				ring(k,Vector3.ZERO,3.24,2.62,paint,.57)
			else:
				# The shallow transfer uses a three-quarter sluice handwheel:
				# its cut-away lower quadrant clears the rider's head on the arc.
				# The hub and facing surfaces still sit exactly on the spindle.
				var r:=Vector3(3.24,0,0)
				for j in range(1,17):
					var t:=TAU*j/16.;var next:=Vector3(3.24*cos(t),2.62*sin(t),0)
					if j<10 or j>15:k.rod(r,next,.57,paint,7)
					r=next
			k.rod(-Z*1.2,Z*1.2,.72,STEEL,11)
			for i in 6:
				if kind=="sector_valve" and i>=4:continue
				var t:=TAU*i/6.;k.rod(Vector3.ZERO,Vector3(3.24*cos(t),2.62*sin(t),0),.30,CREAM,8)
		"bucket":
			# Convex scoop side cheeks and a visibly hollow, curved mouth.
			var corners:Array=[Vector3(-3.1,1.35,-.8),Vector3(-3.8,.2,-.94),Vector3(-3.7,-1.25,-.1),Vector3(-3.27,-1.8,1.51),Vector3(-3.14,-1.56,2.11)]
			for i in range(1,corners.size()):
				var p:Vector3=corners[i-1];var q:Vector3=corners[i];var r:=Vector3(-q.x,q.y,q.z);var s:=Vector3(-p.x,p.y,p.z)
				k.quad(p,q,r,s,paint if i<3 else STEEL,UP+Z)
			for s:float in [-1,1]:
				var t:=Vector3(3.24*s,1.59,.1)
				for i in range(1,corners.size()):
					var p:Vector3=corners[i-1];var q:Vector3=corners[i]
					k.tri(t,Vector3(absf(p.x)*s,p.y,p.z),Vector3(absf(q.x)*s,q.y,q.z),paint,X*s)
				k.rod(t,Vector3(0,3.11,0),.38,STEEL,7)
			k.rod(Vector3(-3.75,-1.6,1.84),Vector3(3.75,-1.6,1.84),.37,CREAM,8)
		"hoist":
			for x:float in [-2.45,2.45]:
				ring(k,X*x,1.2,1.65,paint,.52)
				k.rod(Vector3(x,0,-1.),Vector3(x,0,.76),.67,STEEL,9)
			k.rod(Vector3(-4.,1.44,0),Vector3(4.,1.44,0),.53,CREAM,8)
			k.rod(Vector3(-4.,-1.37,0),Vector3(4.,-1.37,0),.57,STEEL,8)

static func grips(g):
	var structures:=Ink.new()
	for lane:Array in [g.ENTRY,g.RIM,g.CUT,g.HOME]:
		for i:int in lane.size():
			var row:Array=lane[i]
			if row[3]=="crust":continue
			var c:Vector3=row[1];var k:=Ink.new();fixture(k,row[3],lane==g.CUT)
			var target:=solid(k.flush(g,row[0]),"fixture");target.position=c
			if lane==g.ENTRY and i==0:g.mark_first_beam(target)
			var before:Vector3=lane[maxi(0,i-1)][1];var after:Vector3=lane[mini(i+1,lane.size()-1)][1]
			var tangent:Vector3=((after-before)*Vector3(1,0,1)).normalized()
			var axis:=tangent.cross(UP);var s:float=-1. if i%3!=1 else 1.
			if lane==g.RIM:s=-1.
			if lane==g.CUT:s=1.
			var foot:=c+axis*s*(19.+2.7*(i%3));foot.y=height(Vector2(foot.x,foot.z))
			var top:=Vector3(foot.x,c.y+6.5,foot.z);var elbow:=c+UP*4.15
			# Instrument mast and compression strut meet the actual hub.
			# Foundations are below the substrate, not floating on brine.
			var v:=foot-UP*3.
			var co:=Vector3(foot.x,c.y,foot.z)
			if row[3] in ["rake","auger"]:
				# Draglines pivot on broad salt-harvester towers. An open
				# triangular jib and counterweight read differently to a gauge.
				var rear:=top+axis*s*6.6
				structures.rod(rear,top,.68,RUST,9)
				structures.block(rear-UP*.88,Vector3(3.24,2.6,2.95),DEEP)
				var lower:=top-UP*3.6
				structures.rod(lower,elbow,.42,RUST,8)
				for jj in 4:
					var a:=top.lerp(elbow,jj/4.)
					var b:=lower.lerp(elbow,(jj+.52)/4.)
					var c2:=top.lerp(elbow,(jj+1.)/4.)
					structures.rod(a,b,.19,STEEL,7);structures.rod(b,c2,.19,STEEL,7)
				var d:=v+tangent*3.55
				structures.rod(d,co-UP*6.,.61,STEEL,8)
			elif row[3] in ["hoist","bucket"]:
				# A paired A-frame of weathered derrick legs carries a pulley,
				# with the returning side of the wire wound onto a real drum.
				var p2:=v+tangent*6.35
				structures.rod(p2,top,.62,IRON,8)
				structures.rod(p2+UP*5.2,v+UP*5.2,.43,STEEL,7)
				var pulley:=elbow+UP*1.24
				structures.rod(pulley-tangent*.45,pulley+tangent*.45,1.22,DEEP,12)
				structures.rod(top+UP*1.08,pulley,.15,STEEL,7)
				structures.rod(top+UP*1.08,top-UP*.83,.32,RUST,8)
			else:
				# Thin guy wires mimic survey installations only at gauge
				# stations, not on each of the harvesting machines.
				var gnd:=Vector3(v.x,bed_surface(Vector2(v.x,v.z)),v.z)+axis*s*3.7
				structures.rod(gnd,co-UP*3.5,.16,STEEL,7)
			structures.rod(v,top,.79,STEEL,10,.57)
			structures.rod(v-UP*.35,v+UP*3.1,2.3,SHALE,12,1.78)
			structures.rod(top,elbow,.42,IRON,8)
			structures.rod(top-UP*5.,top.lerp(elbow,.65),.28,STEEL,8)
			structures.rod(elbow,c+UP*.52,.22,IRON,7)
			structures.rod(v+UP*5.,v+UP*7.,.89,RUST,10)
			if i%3==0:
				# Offset vertical brine pipe with flanges feeding the elevated
				# salt scoop; rotating visual language needn't be a floating block.
				var b:=v+tangent*2.35;var cap:=Vector3(b.x,c.y+1.,b.z)
				structures.rod(b,cap,1.12,JADE,10)
				for t:float in [.15,.48,.81]:structures.rod(b.lerp(cap,t)-UP*.15,b.lerp(cap,t)+UP*.15,1.29,STEEL,10)
				structures.rod(cap,top-UP*3.8,.67,JADE,9)
			elif i%3==1:
				var other:=v+tangent*4.6;structures.rod(other,top-UP*8.,.46,STEEL,8)
				var vv:=v+tangent*1.62+UP*1.3
				structures.block(vv,Vector3(4.1,2.7,3.15),RUST)
	solid(structures.flush(g,"PumpAndBrineLineFoundations"),"fixture")

static func crust_feature(g):
	# A monolith embedded in the brine bed carries the crystalline cornice.
	# The tooth root seats into the notch; the tip is a real plunger surface.
	var h:Vector3=g.HINGE;var tower:=Ink.new();var foot:=Vector3(h.x+9.,height(Vector2(h.x+9.,h.z))-1.,h.z)
	var ring_a:Array[Vector3]=[];var ring_b:Array[Vector3]=[]
	for j in 9:
		var t:=TAU*j/9.;var k:=1.+.13*sin(j*4.)
		ring_a.append(foot+Vector3(13.5*cos(t)*k,0,14.3*sin(t)*k))
	for layer in 5:
		var f:float=(layer+1.)/5.;var c:=foot.lerp(h+X*3.25,f)
		for j in 9:
			var t:=TAU*j/9.;var rad:=lerpf(14.,4.6,f)*(1.+.14*cos(3.*t+f*3.2))
			ring_b.append(c+Vector3(cos(t)*rad,.32*sin(t*3.)*f,sin(t)*(rad+.38)))
		for j in 9:
			var n:=(j+1)%9
			tower.quad(ring_a[j],ring_a[n],ring_b[n],ring_b[j],[SHALE,SALT,WET,CREAM,SALT][layer],ring_a[j]-c)
			if layer==4:tower.tri(c+UP*.05,ring_b[j],ring_b[n],CREAM,UP)
		ring_a=ring_b.duplicate();ring_b.clear()
	solid(tower.flush(g,"RootedSaltButtress"),"fixture")
	g.crust=Node3D.new();g.crust.name="CalvingSaltShelf";g.add_child(g.crust);g.crust.position=h
	var tooth:=Ink.new()
	var plan:=PackedVector2Array([Vector2(2.,-3.4),Vector2(-4.4,-3.95),Vector2(-10.4,-4.34),Vector2(-16.7,-2.79),Vector2(-18.,.1),Vector2(-16.,3.3),Vector2(-8.3,4.4),Vector2(.5,3.5),Vector2(2.,2.)])
	var top:=PackedVector3Array();var bottom:=PackedVector3Array()
	for p:Vector2 in plan:
		top.append(Vector3(p.x,.84+sin(p.x*.3)*.34,p.y))
		bottom.append(Vector3(p.x+.25,-.83-absf(p.y)*.35,p.y*.84))
	for j in plan.size():
		var n:=(j+1)%plan.size();var cen:=Vector3(-7.4,1.12,0)
		tooth.tri(cen,top[j],top[n],SALT if j%3 else CREAM,UP)
		tooth.quad(top[j],top[n],bottom[n],bottom[j],SHALE if j%4==0 else SALT.darkened(.14),top[j]-cen)
		tooth.tri(Vector3(-7.,-2.56,0),bottom[j],bottom[n],WET,-UP)
	# Offset honey-colored oyster crystals identify a grabbable lip, not a
	# hovering target marker. On reset the entire shelf is back in its notch.
	for j in 4:
		var c:=Vector3(-14.4-.55*j,.85,-2.11+.99*j)
		tooth.rod(c,c+Vector3(-.39,.94+.24*(j%2),.28),.68,GOLD if j%2==0 else CREAM,6,.31)
	var tip:=solid(tooth.flush(g.crust,"BreakawayLip"),"fixture")
	var mineral:=ShaderMaterial.new();mineral.shader=preload("res://expansion/SaltFlatsCrust.gdshader");tip.material_override=mineral
	tip.get_node("Surface").set_meta("pivot",g.crust)
	# A dark fracture is already visible while the shelf is stable; after
	# loading, a contrasting branching seam appears before the whole calving.
	var seam:=Ink.new()
	var line:Array[Vector3]=[Vector3(-4.2,1.32,-3.3),Vector3(-3.65,1.34,-1.5),Vector3(-5.25,1.35,-.1),Vector3(-4.6,1.33,1.2),Vector3(-5.8,1.34,3.44)]
	for j in range(1,line.size()):seam.rod(line[j-1],line[j],.16,DEEP,6)
	var stable:=solid(seam.flush(g.crust,"HairlineFracture"),"fixture")
	stable.get_node("Surface").set_meta("pivot",g.crust)
	var scored:=Ink.new()
	scored.rod(line[2],Vector3(-8.9,1.33,-1.2),.19,DEEP,6);scored.rod(Vector3(-8.9,1.33,-1.2),Vector3(-12.4,1.30,-.5),.18,DEEP,6)
	g.crack=scored.flush(g.crust,"CrackOpens")

static func cone_heap(k,p:Vector3,r:float,h:float,n:int):
	var tip:=p+Vector3(r*.15,h,r*.05)
	for i in n:
		var a:=TAU*i/n;var b:=TAU*(i+1)/n;var u:=Vector3(cos(a),0,sin(a));var v:=Vector3(cos(b),0,sin(b))
		k.tri(p+u*r,p+v*r,tip,SALT.darkened(.025*(i%3)),u+v+UP)

static func world_dress(g):
	var k:=Ink.new()
	# Low salt piles, corrugated pan huts and a bank of crystallizers gather
	# at the shoreline; landmarks don't repeat along every instrument mast.
	for e:Array in [[-36.,-47.,13.,8.],[95.,-119.,18.,15.],[81.,-165.,12.,9.],[-6.,-260.,18.,12.],[80.,-349.,14.,11.],[62.,-428.,13.,9.],[-93.,-501.,15.,10.],[-92.,-623.,16.,12.],[-152.,-752.,14.,11.],[-265.,-705.,18.,12.],[-222.,-641.,16.,10.]]:
		var p:=Vector3(e[0],height(Vector2(e[0],e[1]))-1.,e[1])
		cone_heap(k,p,e[2],e[3],13);var p2:=p+Vector3(e[2]*.95,.2,-e[2]*.43);p2.y=height(Vector2(p2.x,p2.z))-1.
		cone_heap(k,p2,e[2]*.65,e[3]*.61,11)
	for v:Vector2 in [Vector2(-24,-29),Vector2(14,-260),Vector2(-73,-424),Vector2(51,-544),Vector2(-111,-744),Vector2(-165,-622)]:
		var p:=Vector3(v.x,height(v)-.75,v.y);k.rod(p,p+UP*1.2,6.7,SHALE,12)
		k.block(p+UP*3.35,Vector3(10.,4.6,6.6),JADE)
		k.block(p+UP*5.83,Vector3(11.2,.45,7.5),STEEL)
		k.block(p+Vector3(1.65,2.62,3.34),Vector3(2.2,3.0,.2),DEEP)
		for x:float in [-3.2,-1.2]:k.block(p+Vector3(x,3.62,3.36),Vector3(1.28,1.5,.22),CREAM)
	for i in 18:
		var t:=PI*i/17.;var p:=Vector3(-135.+98.*cos(t),0,-701.-83.*sin(t))
		p.y=height(Vector2(p.x,p.z))-.9
		k.rod(p,p+UP*4.1,.28,STEEL,7);k.rod(p+UP*2.8,p+UP*3.8,.32,GOLD,7)
	solid(k.flush(g,"HarvestAndWeighingYards"),"fixture")

static func build(g):
	terrain(g);grips(g);crust_feature(g);world_dress(g)
