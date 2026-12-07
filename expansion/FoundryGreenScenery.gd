extends RefCounted
## Stage-specific low-poly scenery. Batch opaque geometry by zone rather than
## visiting hundreds of independent drawables every mobile frame.
var points:=PackedVector3Array()
var normals:=PackedVector3Array()
var colors:=PackedColorArray()
static var paint: StandardMaterial3D

func tri(a:Vector3,b:Vector3,c:Vector3,col:Color,normal_hint:Vector3=Vector3.ZERO)->void:
	var n:Vector3=(c-a).cross(b-a)
	if n.length_squared()<.000001: return
	if not normal_hint.is_zero_approx() and n.dot(normal_hint)<0:
		var sw:=b; b=c; c=sw; n=-n
	n=n.normalized()
	for p:Vector3 in [a,b,c]:
		points.append(p); normals.append(n); colors.append(col)

func quad(a:Vector3,b:Vector3,c:Vector3,d:Vector3,col:Color,hint:Vector3)->void:
	tri(a,b,c,col,hint); tri(a,c,d,col,hint)

func cube(at:Vector3,size:Vector3,col:Color,base:Basis=Basis.IDENTITY)->void:
	var h:=size*.5
	var x:=base.x*h.x; var y:=base.y*h.y; var z:=base.z*h.z
	quad(at-x+y-z,at+x+y-z,at+x+y+z,at-x+y+z,col,base.y)
	quad(at-x-y-z,at+x-y-z,at+x-y+z,at-x-y+z,col,-base.y)
	quad(at-x-y-z,at-x+y-z,at+x+y-z,at+x-y-z,col,-base.z)
	quad(at-x-y+z,at-x+y+z,at+x+y+z,at+x-y+z,col,base.z)
	quad(at-x-y-z,at-x+y-z,at-x+y+z,at-x-y+z,col,-base.x)
	quad(at+x-y-z,at+x+y-z,at+x+y+z,at+x-y+z,col,base.x)

func beam(a:Vector3,b:Vector3,w:float,d:float,col:Color):
	var span:=b-a
	if span.length_squared()<.01: return
	cube((a+b)*.5,Vector3(w,span.length(),d),col,Basis(Quaternion(Vector3.UP,span.normalized())))

func column(at:Vector3,r0:float,r1:float,h:float,col:Color,sides:=12,zscale:=1.0):
	for i in sides:
		var a:=TAU*i/sides; var z:=TAU*(i+1)/sides
		var t:=Vector3(cos(a),0,sin(a)*zscale); var u:=Vector3(cos(z),0,sin(z)*zscale)
		var lo:=at-Vector3.UP*h*.5; var hi:=at+Vector3.UP*h*.5
		quad(lo+t*r0,lo+u*r0,hi+u*r1,hi+t*r1,col,(t+u).normalized())
		tri(lo,lo+t*r0,lo+u*r0,col,Vector3.DOWN)
		tri(hi,hi+t*r1,hi+u*r1,col,Vector3.UP)

# Organic patch with a distinct cap and edge; no axis-aligned rectangular ground.
func island(at:Vector3,rx:float,rz:float,depth:float,top:Color,edge:Color,phase:=0.0,wobble:=.11):
	var n:=28
	for i in n:
		var a:=TAU*i/n; var b:=TAU*(i+1)/n
		var ra:=1.0+wobble*sin(3.0*a+phase)+wobble*.5*cos(2.0*a-phase)
		var rb:=1.0+wobble*sin(3.0*b+phase)+wobble*.5*cos(2.0*b-phase)
		var p:=at+Vector3(rx*cos(a),0,rz*sin(a))*ra
		var q:=at+Vector3(rx*cos(b),0,rz*sin(b))*rb
		tri(at,p,q,top,Vector3.UP)
		quad(p,q,q-Vector3.UP*depth,p-Vector3.UP*depth,edge,(p+q)*.5-at)

func finish(parent:Node3D,label:String)->MeshInstance3D:
	if points.is_empty(): return null
	if paint==null:
		paint=StandardMaterial3D.new(); paint.vertex_color_use_as_albedo=true
		paint.vertex_color_is_srgb=true; paint.roughness=.91; paint.cull_mode=BaseMaterial3D.CULL_DISABLED
	var arrays:=[]; arrays.resize(Mesh.ARRAY_MAX); arrays[Mesh.ARRAY_VERTEX]=points; arrays[Mesh.ARRAY_NORMAL]=normals; arrays[Mesh.ARRAY_COLOR]=colors
	var mesh:=ArrayMesh.new(); mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	var n:=MeshInstance3D.new(); n.name=label; n.mesh=mesh; n.material_override=paint; n.set_meta("solid_fixture",true)
	parent.add_child(n); points=PackedVector3Array(); normals=PackedVector3Array(); colors=PackedColorArray()
	return n

# Curved strip with authored widths along splined points, adaptable to cut banks.
func ribbon(knots:PackedVector3Array,widths:Array,shade:Color,side:Color,depth:float,seed_:float=0.0,edge:=0.0)->PackedVector3Array:
	var out:=PackedVector3Array()
	var previous_l:=Vector3.ZERO; var previous_r:=Vector3.ZERO
	for j in (knots.size()-1)*8+1:
		var i:=mini(j/8,knots.size()-2)
		var t:=clampf(float(j-i*8)/8.0,0,1)
		var left:=knots[maxi(0,i-1)]; var a:=knots[i]; var b:=knots[i+1]; var right:=knots[mini(knots.size()-1,i+2)]
		var c:=a.cubic_interpolate(b,left,right,t)
		var dp:=a.cubic_interpolate(b,left,right,minf(1,t+.02))-a.cubic_interpolate(b,left,right,maxf(0,t-.02))
		var across:=Vector3(-dp.z,0,dp.x).normalized()
		var hw:=lerpf(widths[i],widths[i+1],smoothstep(0,1,t))
		var l:=c-across*hw*(1+edge*sin(float(j)*.22+seed_))
		var r:=c+across*hw*(1+edge*cos(float(j)*.26+seed_))
		if j>0:
			quad(previous_l,previous_r,r,l,shade,Vector3.UP)
			quad(previous_l,l,l-Vector3.UP*depth,previous_l-Vector3.UP*depth,side,-across)
			quad(previous_r,r,r-Vector3.UP*depth,previous_r-Vector3.UP*depth,side,across)
		previous_l=l; previous_r=r; out.append(c)
	return out

static func sign_at(game,words:String,p:Vector3,ink:Color,height:float,rotation_y:=0.0):
	var s:=Label3D.new(); s.name="Wayfinding"; s.text=words; s.modulate=ink; s.outline_size=0
	s.font_size=64; s.pixel_size=height/64.0; s.position=p; s.rotation.y=rotation_y; s.double_sided=true
	game.add_child(s,true)

static func solid_bar(game,center:Vector3,size:Vector3,which:String,layer:int):
	var body:=StaticBody3D.new(); body.name=which; body.collision_layer=layer; body.collision_mask=0; body.add_to_group("break_floor")
	var col:=CollisionShape3D.new(); var shape:=BoxShape3D.new(); shape.size=size; col.shape=shape; body.add_child(col)
	game.add_child(body); body.position=center

static func golf(game):
	var s:=new()
	var rough:=Color("#62886b"); var bank:=Color("#445d53")
	var turf:=Color("#8ac382"); var felt:=Color("#6cab83"); var chalk:=Color("#f7dfad")
	var cream:=Color("#fae8b8"); var timber:=Color("#70564a"); var berry:=Color("#ac5360")
	var pine:=Color("#37695b"); var pole:=Color("#45665f"); var sand:=Color("#e7c78e")
	var sea:=Color("#57a9a7"); var rail:=Color("#e0b677")
	var park:=PackedVector3Array([Vector3(0,-15.25,24),Vector3(-1,-15.25,-30),Vector3(-26,-15.25,-75),Vector3(-41,-15.25,-108),Vector3(-28,-15.25,-145),Vector3(-10,-15.25,-172),Vector3(4,-15.25,-197),Vector3(31,-15.25,-232),Vector3(45,-15.25,-263),Vector3(36,-15.25,-287),Vector3(21,-15.25,-309),Vector3(13,-15.25,-326)])
	s.ribbon(park,[15,32,38,38,34,50,52,36,42,30,28,4],rough,bank,6.5,.3,.13)
	var c:=park.duplicate()
	for j in c.size(): c[j].y=-15.04
	s.ribbon(c,[7,13,12,17,12,20,18,15,15,13,14,5],turf,felt,.35,1.1,.24)
	# Each hole has its own asymmetric green, a sand lip and a tiny real cup silhouette.
	var holes:=[Vector3(-17,-14.9,-42),Vector3(-42,-14.9,-83),Vector3(-53,-14.9,-115),
		Vector3(-20,-14.9,-137),Vector3(-37,-14.9,-173),Vector3(18,-14.9,-202),
		Vector3(46,-14.9,-226),Vector3(60,-14.9,-270),Vector3(26,-14.9,-307)]
	for j in holes.size():
		var p:Vector3=holes[j]
		s.island(p,12.3,8.8,.40,felt,bank,j*.8,.14)
		s.island(p+Vector3(j%3-1,.08,-.8),1.05,1.05,.08,Color("#314e48"),pine,0,.03)
		s.column(p+Vector3.UP*3.6,.15,.15,7.2,cream,8)
		var top:=p+Vector3.UP*7.1
		s.tri(top,top+Vector3(3.5,-.75,0),top-Vector3.UP*1.65,berry,Vector3.BACK)
		if j%2==0: s.island(p+Vector3(-9,.01,-5),5.7,3.8,.12,sand,rail,j,.12)
	for p:Vector3 in [Vector3(-8,-14.82,-71),Vector3(-59,-14.82,-138),Vector3(25,-14.82,-222),Vector3(59,-14.82,-255)]:
		s.island(p,11.8,8.3,1.0,Color("#c4b98b"),rough,p.x)
		s.island(p+Vector3.UP*.13,10.9,7.5,.15,sea,sea,p.x)
		for k in 3:
			var q:=p+Vector3(k*3.1-3,.16,2*sin(k*1.5))
			s.island(q,1.6,1.2,.07,Color("#8aa970"),felt,.3)
	s.finish(game,"CloverGreensAndPonds")
	# Visible practice infrastructure: mint grip undersides read as the lit edge of real shelters.
	var data:Array=game.ENTRY+game.PATIO+game.MILL+game.HOME
	for j in data.size():
		var t:Array=data[j]; var p:Vector3=t[1]; var size:Vector3=t[2]
		var side:float=-1.0 if j%2==0 else 1.0
		var foot:=Vector3(p.x+side*(size.x*.5+5),-15.05,p.z+.2)
		var cap:=Vector3(foot.x,p.y+.15,p.z)
		s.column(foot+Vector3.UP*1.0,1.65,1.1,2.0,rail)
		s.beam(foot+Vector3.UP,cap,.9,1.0,timber)
		s.beam(cap,p+Vector3.UP*.15,1.1,1.1,timber)
		s.beam(cap-Vector3.UP*4.4,cap-Vector3.RIGHT*side*3.8,.6,.65,cream)
		if j%3==0 or t[0] in ["LemonadeParasol","VerandaAwning"]:
			var apex:=p+Vector3.UP*3.65
			var q:=[p+Vector3(-size.x*.57,.5,-size.z*.56),p+Vector3(size.x*.57,.5,-size.z*.56),p+Vector3(size.x*.57,.5,size.z*.56),p+Vector3(-size.x*.57,.5,size.z*.56)]
			for k in 4:
				s.tri(q[k],q[(k+1)%4],apex,berry if k%2==0 else Color("#e2a079"),Vector3.UP)
		else:
			s.cube(p+Vector3.UP*(size.y*.52),Vector3(size.x+1,.44,size.z+.45),chalk)
		for k in [-1,1]: s.column(p+Vector3(k*size.x*.4,.38,size.z*.51),.34,.34,1.05,cream,8)
	# Manor mill lives ABOVE the playable aperture. Wide, shallow portals let
	# the rider re-emerge naturally; real paddles occupy the actual opening.
	var a:Vector3=game.AXLE
	for x:float in [-13.0,13.0]:
		var post:=a+Vector3(x,-4,-1)
		s.cube(post,Vector3(2.25,32,2.6),timber)
		solid_bar(game,post,Vector3(2.25,32,2.6),"WindmillPier",game.BLADE_LAYER)
		s.cube(post+Vector3.UP*8.8,Vector3(2.4,3.4,2.75),cream)
	var house:=a+Vector3(0,13,-3.7)
	s.cube(house,Vector3(26.5,11.0,8.0),cream)
	solid_bar(game,house,Vector3(26.5,11,8),"WindmillLoft",game.BLADE_LAYER)
	s.cube(house+Vector3(0,-4,.2),Vector3(28.3,1.15,9.2),berry)
	var peak:=house+Vector3(0,13,0)
	for side:float in [-1.0,1.0]:
		var ee:=house+Vector3(side*15,5,0)
		s.quad(ee+Vector3.BACK*5.3,ee+Vector3.FORWARD*5.3,peak+Vector3.FORWARD*5.3,peak+Vector3.BACK*5.3,berry,Vector3.UP)
	for dz:float in [-4.5,4.5]:
		s.tri(house+Vector3(-14,5,dz),house+Vector3(14,5,dz),peak+Vector3.BACK*dz,timber,Vector3(0,0,signf(dz)))
	for x:float in [-8.,8.]:
		s.cube(house+Vector3(x,.4,4.06),Vector3(3.7,5.2,.15),pine)
		s.cube(house+Vector3(x,.35,4.19),Vector3(3.4,.25,.14),chalk)
	s.beam(a,a+Vector3.UP*8.6,1.8,1.3,timber)
	s.column(a+Vector3(0,.6,.6),.82,.52,1.2,rail)
	# Fork sign and lights are world objects, not a HUD covering the next catch.
	var board:=Vector3(-14,9,-148)
	s.cube(board,Vector3(13,3.9,.52),pine)
	sign_at(game,"←  PATIO     MILL  ↗",board+Vector3.BACK*.29,cream,.96)
	# Patio tables/parasols make the longer outside line read very differently from the mill lane.
	var terrace:=Vector3(-28,-14.55,-183)
	s.island(terrace,19,24,.9,rail,bank,.45,.04)
	for j in 4:
		var p:=terrace+Vector3((j%2-.5)*13,.3,(j/2-.5)*18)
		s.column(p+Vector3.UP*4,.23,.23,8.0,timber)
		s.column(p+Vector3.UP*7.4,4.4,.35,2.5,berry if j%2==0 else rail,8)
		s.column(p+Vector3.UP*2,2.4,2.4,.38,cream,10)
	s.finish(game,"PuttingClubAndTurningMill")
	# Nine-hole landmark, enclosed like a real club cup instead of a generic floating exit pad.
	var p:Vector3=game.CUP
	s.column(p-Vector3.UP*5.0,9.4,9.6,.9,Color("#548a65"),20)
	s.column(p-Vector3.UP*4.49,4.25,4.25,.15,Color("#d9e5b0"),20)
	s.column(p-Vector3.UP*4.38,3.85,3.85,.12,pine,20)
	var flag:=p+Vector3(7,0,-3)
	s.column(flag+Vector3.UP*4.1,.34,.34,16,cream)
	var flagtip:=flag+Vector3.UP*12
	s.tri(flagtip,flagtip+Vector3(5.8,-1.0,0),flagtip-Vector3.UP*3.1,berry,Vector3.BACK)
	sign_at(game,"9",flagtip+Vector3(2,-1.6,.1),cream,1.58)
	for i in 18:
		var lane:=park[i%(park.size()-1)]; var dir:=1 if i%2==0 else -1
		var origin:=Vector3(lane.x+dir*(31+i%4*4),-15.4,lane.z+sin(i*1.77)*9.0)
		s.column(origin+Vector3.UP*3,.6,.42,6.0,timber,8)
		s.column(origin+Vector3.UP*6.5,4.1,2.6,3.4,pine,9)
		s.column(origin+Vector3.UP*8.9,3.2,.3,3.0,Color("#5b8e70"),9)
	s.finish(game,"AfterHoursPinFlags")

static func foundry(game):
	var s:=new()
	var ore:=Color("#4a444a"); var brick:=Color("#846259"); var tar:=Color("#484452")
	var slate:=Color("#6d7780"); var teal:=Color("#426c6e"); var bone:=Color("#dcc0a5")
	var rust:=Color("#a96d50"); var coal:=Color("#393944"); var gold:=Color("#e4ad5b")
	var slag:=Color("#ad5945"); var molten:=Color("#fa8550"); var skim:=Color("#ffc376")
	# Meandering scar with copper banks and islands of slag. Crossing it is real:
	# a body on the glowing ribbon wipes out at its surface rather than falling through.
	var lava:=PackedVector3Array([Vector3(140,-.8,-104),Vector3(108,-.8,-131),Vector3(81,-.8,-148),Vector3(72,-.8,-164),Vector3(62,-.8,-183),Vector3(48,-.8,-197),Vector3(24,-.8,-208),Vector3(2,-.8,-224),Vector3(-30,-.8,-242),Vector3(-71,-.8,-248),Vector3(-108,-.8,-266)])
	s.ribbon(lava,[10.,13.,10.,18.,19.,14.,12.,17.,11.,12.,7.],molten,slag,1.5,.7,.1)
	var river:=s.finish(game,"LiquidIron")
	var glow := ShaderMaterial.new()
	glow.shader = preload("res://MoltenFlow.gdshader")
	river.material_override = glow
	var body:=StaticBody3D.new()
	body.name="MoltenContact"; body.collision_layer=64; body.collision_mask=0; body.add_to_group("break_floor")
	var cs:=CollisionShape3D.new(); cs.shape=river.mesh.create_trimesh_shape(); body.add_child(cs); river.add_child(body)
	game.player.collision_mask |= 64
	# Warm skims streak across the channel, never another grapple target.
	for i in 17:
		var j:=i%(lava.size()-1); var p:=lava[j].lerp(lava[j+1],.24+.48*(i%3)/2.0)+Vector3(sin(i)*4,.06,0)
		s.island(p,2.6+(i%3),.5+(i%2)*.25,.02,skim,molten,float(i),.17)
	s.finish(game,"MoltenSkims")
	var valley:=PackedVector3Array([Vector3(-3,-18.95,25),Vector3(0,-18.95,-36),Vector3(28,-18.95,-88),Vector3(68,-18.95,-127),Vector3(77,-18.95,-165),Vector3(50,-18.95,-212),Vector3(4,-18.95,-250),Vector3(-24,-18.95,-312),Vector3(-9,-18.95,-349),Vector3(48,-18.95,-394),Vector3(75,-18.95,-447)])
	s.ribbon(valley,[29.,57.,71.,68.,84.,66.,58.,64.,66.,55.,31.],ore,tar,5.5,.3,.16)
	# Raised river banks lie on the sides rather than filling the river aperture.
	for datum:Array in [
		[Vector3(23,-4.3,-116),39,19],[Vector3(115,-4.3,-177),31,48],
		[Vector3(74,-4.3,-224),35,21],[Vector3(-17,-4.3,-198),36,19],
		[Vector3(8,-4.3,-272),39,26],[Vector3(-55,-4.3,-306),38,38]]:
		s.island(datum[0],datum[1],datum[2],15.1,brick,ore,datum[0].z*.13,.14)
	preload("res://expansion/WorksContacts.gd").mesh_surface(game,s.finish(game,"BasaltBanksAndCoolingReach"))
	# Heavy footings and lateral brackets distinguish bright grapple caps from plant steel.
	var parts:Array=game.ENTRY+game.CATWALK+game.TOWERS
	for i in parts.size():
		var t:Array=parts[i]; var p:Vector3=t[1]; var wh:Vector3=t[2]
		var side:float=-1.0 if i in [0,1,2,5,8,10,11,14,15] else 1.0
		var top:=p+Vector3(side*(wh.x*.5+7),.7,0)
		# The optional low approach looks diagonally across the river.
		# Its open sightline is a lane in its own right: piers live on a bank.
		if i in [4,5,6,7]: top.x = maxf(top.x,104.0)
		if i in [8,9]: top.x = minf(top.x,-7.0)
		side = signf(top.x-p.x)
		var foot:=Vector3(top.x,-9.8 if i<3 or i>11 else -3.9,top.z)
		s.cube(foot,Vector3(4.9,4.6,5.6),brick)
		s.beam(Vector3(foot.x,-19.2,foot.z),foot-Vector3.UP*2.2,3.7,4.3,brick)
		s.beam(foot,top,1.05,1.65,teal)
		if i not in [5,6,7,8]: s.beam(foot+Vector3(0,0,-2.2),top+Vector3(0,0,-2.2),.6,.55,slate)
		s.beam(top,p,1.2,2.1,coal)
		s.beam(top-Vector3.UP*6.5,top-Vector3.RIGHT*side*6.3,.87,.9,slate)
		s.cube(p+Vector3.UP*(wh.y*.5+.18),Vector3(wh.x+1.5,.36,wh.z+1.2),slate)
		s.cube(p+Vector3(0,.38,-wh.z*.52),Vector3(wh.x,.45,.36),rust)
		for d in 3:
			s.cube(p+Vector3((d-1)*wh.x*.26,-.02,wh.z*.505),Vector3(.90,wh.y*.85,.1),bone)
		if i in [1,4,6,7,8,13,16]:
			# Handrail on the far parapet, no silhouette in front of its grip.
			for x:float in [-.48,0.,.48]:
				var base:=p+Vector3(x*wh.x,.75,-wh.z*.5)
				s.beam(base,base+Vector3.UP*2.55,.22,.22,rust)
			s.cube(p+Vector3(0,3.20,-wh.z*.5),Vector3(wh.x+.25,.24,.24),gold)
	# Blast furnace and feed conveyor at the first crest, unmistakable from the spawn.
	for item:Array in [[Vector3(13,-6,-111),12.,34.],[Vector3(100,-6,-135),14.,40.],[Vector3(-49,-6,-260),9.,29.]]:
		var f:Vector3=item[0]; var r:float=item[1]; var h:float=item[2]
		s.column(Vector3(f.x,(f.y-19.2)/2.,f.z),r*1.03,r,f.y+19.2,brick,14)
		s.column(f+Vector3.UP*h*.35,r,r*.78,h*.70,brick,14)
		s.column(f+Vector3.UP*h*.85,r*.78,r*.44,h*.30,tar,14)
		for j in 3: s.column(f+Vector3.UP*(h*(.20+.19*j)),r*(.96-.07*j),r*(.96-.07*j),.95,slate,14)
		s.cube(f+Vector3(0,h*.32,r*.90),Vector3(r*.85,r*.54,.48),coal)
		s.cube(f+Vector3(0,h*.32,r*.90+.28),Vector3(r*.55,r*.30,.44),skim)
		s.column(f+Vector3.UP*(h+6),r*.31,r*.28,13.5,coal,10)
		s.beam(f+Vector3(r*.5,h*.62,0),f+Vector3(r*2.15,2,10),2.8,4.1,slate)
	# Diagonal travelling gantry spans the optional crossing itself. A twin
	# runway, wheels and suspended bail explain why the moving point can carry you.
	var mid:Vector3=game.LADLE_MID+Vector3.UP*17
	var track:Vector3=game.LADLE_AXIS*27
	for side:float in [-1.0,1.0]:
		var off:=Vector3(-game.LADLE_AXIS.z,0,game.LADLE_AXIS.x)*side*3.4
		s.beam(mid-track+off,mid+track+off,1.45,1.65,gold)
	# Two cantilevers keep all four feet on opposite dry banks, never straddling the rider.
	for e:float in [-1.0,1.0]:
		var end:=mid+track*e
		var cap:=Vector3(110.0 if e<0 else 5.0,mid.y,end.z)
		s.beam(cap,end,1.1,2.15,gold)
		for side:float in [-1.,1.]:
			s.beam(cap+Vector3(0,-52,side*3.9),cap+Vector3(0,0,side*2.0),1.15,1.50,rust)
		s.beam(cap-Vector3.UP*7,cap.lerp(end,.23),1.0,1.0,slate)

	# Hyperboloid silhouettes replace a backdrop of interchangeable square factories.
	var steam:=new()
	for datum:Array in [[Vector3(-56,-8,-308),15.,61.],[Vector3(28,-10,-321),18.,66.],[Vector3(74,-7,-355),13.,50.]]:
		var at:Vector3=datum[0]; var radius:float=datum[1]; var h:float=datum[2]
		s.column(Vector3(at.x,(at.y-19.2)/2.,at.z),radius*1.06,radius*1.03,at.y+19.2,bone,16)
		var profile:=[Vector2(0,1.03),Vector2(.18,.88),Vector2(.45,.65),Vector2(.72,.59),Vector2(.88,.63),Vector2(1,.72)]
		for j in profile.size()-1:
			var a:Vector2=profile[j]; var b:Vector2=profile[j+1]
			s.column(at+Vector3.UP*(a.x+b.x)*.5*h,a.y*radius,b.y*radius,(b.x-a.x)*h,bone if j%2==0 else Color("#c0aca0"),16)
		s.column(at+Vector3.UP*(h+.1),.75*radius,.75*radius,1.05,rust,16)
		s.column(at+Vector3.UP*(h+.65),radius*.63,radius*.63,.25,tar,16)
		# Stylized stepped vapor plumes only above towers, far from aim.
		for j in 3:
			var puff:=at+Vector3(j*2.3,h+2+j*3.1,-j*1.2)
			steam.column(puff,radius*(.34+j*.035),radius*(.28+j*.035),2.8,Color("#d9c8bd"),10)
	steam.finish(game,"CondenserVapor")
	preload("res://expansion/WorksContacts.gd").mesh_surface(game,s.finish(game,"BlastFurnacesAndCoolingTowers"))
	s.cube(Vector3(0,16.3,0),Vector3(9.3,1.15,6.3),tar)
	for x:float in [-4.5,4.5]:
		s.beam(Vector3(x*.76,16,0),Vector3(x,3.0,0),.47,.47,gold)
		s.beam(Vector3(x,3.0,0),Vector3(x*.92,.15,0),.80,.8,gold)
		s.cube(Vector3(x*.92,-.12,0),Vector3(1.4,1.25,6.9),gold)
	s.cube(Vector3(0,-.25,.15),Vector3(9.5,.80,1.4),gold)
	s.finish(game.ladle_carrier,"BrassBailAndHoist")
	# Broad belly with an eccentric pouring spout, copper trunnions, and a
	# visible glowing overflow lip. The recognised object IS the grapple.
	s.column(Vector3(0,.02,0),3.25,5.10,3.16,rust,14,.77)
	s.column(Vector3(0,1.65,0),5.27,5.27,.58,coal,14,.77)
	s.column(Vector3(0,1.97,0),4.72,4.72,.16,skim,14,.77)
	s.column(Vector3(0,-.75,0),4.00,4.24,.48,gold,14,.77)
	s.beam(Vector3(-4.55,.65,1.3),Vector3(-7.2,2.1,1.5),1.16,2.3,rust)
	s.beam(Vector3(-4.72,1.55,1.3),Vector3(-7.1,2.32,1.5),.32,1.6,skim)
	s.finish(game.tipped_bowl,"RefractoryLining")

	# Ingot dies and a finished-paper headstock frame the last descending carry.
	var p:Vector3=game.CASTING
	# Set the delivery landing into a real casting bay with tapered supports
	# down into the yard. Rear bulk stays beyond the roll's flight path.
	s.island(Vector3(p.x,-18.70,p.z-17.0),37.0,36.0,4.0,ore,tar,0.3,0.07)
	for x: float in [-7.2,7.2]:
		var column_at := Vector3(p.x+x,-0.7,p.z-3.1)
		s.column(column_at,1.9,0.92,36.8,rust,8)
		s.beam(column_at + Vector3(0,-12.0,0),p+Vector3(x,-7.2,-1.0),0.66,0.84,slate)
	for i: int in range(3):
		var rear := p + Vector3((i-1)*15.0,-2.5,-34.0 + (i%2)*3.8)
		s.cube(rear,Vector3(15.1,30.6,17.2),brick)
		s.cube(rear+Vector3(0,15.5,0),Vector3(15.9,1.1,17.7),coal)
		s.cube(rear+Vector3(0,6.7,8.68),Vector3(8.6,5.0,0.17),slate)
	s.cube(p+Vector3(0,-5.9,0),Vector3(17.2,2.0,14.5),tar)
	for x:float in [-8.,8.]:
		s.cube(p+Vector3(x,-11.3,0),Vector3(2.0,10.5,6.5),rust)
		s.cube(p+Vector3(x,1.4,-8.5),Vector3(1.45,13.3,1.65),teal)
	s.cube(p+Vector3(0,8.0,-8.5),Vector3(18.2,2.5,1.75),coal)
	sign_at(game,"CAST  No. 20",p+Vector3(0,8,-7.58),bone,1.55)
	# A silhouette and schematic catwalk read first; short text is secondary.
	var q:=Vector3(88,32,-155)
	s.beam(q+Vector3(9.,-51.2,-.55),q+Vector3(9.,0,-.55),.9,1.12,coal)
	s.cube(q,Vector3(19.6,6.0,.62),Color("#393d46"))
	s.cube(q+Vector3(-4.8,2.28,.35),Vector3(8.4,.31,.20),gold)
	s.cube(q+Vector3(4.8,2.28,.35),Vector3(8.4,.31,.20),Color("#85d7bb"))
	var front:=q+Vector3.BACK*.43
	s.tri(front+Vector3(-8.9,.3,0),front+Vector3(-6.9,1.40,0),front+Vector3(-6.9,-.8,0),gold,Vector3.BACK)
	s.quad(front+Vector3(-6.3,1.05,0),front+Vector3(-2.15,1.05,0),front+Vector3(-2.9,-.34,0),front+Vector3(-5.7,-.34,0),gold,Vector3.BACK)
	s.beam(front+Vector3(-5.85,1.0,0),front+Vector3(-4.22,1.95,0),.24,.2,gold)
	s.beam(front+Vector3(-4.22,1.95,0),front+Vector3(-2.75,1.0,0),.24,.2,gold)
	s.beam(front+Vector3(2.5,-.1,0),front+Vector3(6.3,-.1,0),.37,.20,bone)
	for ix:float in [2.8,5.9]: s.beam(front+Vector3(ix,-.56,0),front+Vector3(ix,1.53,0),.34,.2,bone)
	s.beam(front+Vector3(2.75,1.05,0),front+Vector3(6.03,1.05,0),.28,.2,bone)
	s.tri(front+Vector3(8.95,.3,0),front+Vector3(7.0,1.40,0),front+Vector3(7.0,-.8,0),bone,Vector3.BACK)
	sign_at(game,"LADLE        WALK",front+Vector3(0,-1.72,.15),cream_color(),1.36)

	preload("res://expansion/WorksContacts.gd").mesh_surface(game,s.finish(game,"CastHouseFinish"))
static func cream_color() -> Color: return Color("#ffe8b6")
