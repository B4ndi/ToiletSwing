extends RefCounted
## One opaque, vertex-painted draw per attraction. Mouths, undersides and
## stripes are real mesh faces; there are no decals stacked onto painted planes.
const PIPE := Color("#477973")
const DEEP := Color("#345b61")
const INK := Color("#304c52")
const MILK := Color("#f7e4be")
const SPLASH := Color("#77c6ba")
const SUN := Color("#eeb955")
const RED := Color("#e77b63")
const BLUE := Color("#7aa5bd")
const PINK := Color("#c97982")
var footing_y := -16.05
var st := SurfaceTool.new()
var paint: StandardMaterial3D

func tri(a:Vector3,b:Vector3,c:Vector3,hint:Vector3,col:Color):
	var norm := -(b-a).cross(c-a).normalized()
	if norm.is_zero_approx(): return
	if norm.dot(hint)<0:
		var swap:=b
		b=c;c=swap;norm=-norm
	for p in [a,b,c]:
		st.set_color(col)
		st.set_normal(norm)
		st.add_vertex(p)

func quad(a:Vector3,b:Vector3,c:Vector3,d:Vector3,hint:Vector3,col:Color):
	tri(a,b,c,hint,col);tri(a,c,d,hint,col)

func rod(a:Vector3,b:Vector3,r:float,col:Color,endr:float=-1.0,n:int=10):
	if endr < 0: endr = r
	var axis := a.direction_to(b)
	if axis.length_squared()<0.9: return
	var ax := axis.cross(Vector3.FORWARD if absf(axis.z)<0.85 else Vector3.UP).normalized()
	var az := axis.cross(ax).normalized()
	for k in n:
		var v:=ax*cos(TAU*k/n)+az*sin(TAU*k/n)
		var w:=ax*cos(TAU*(k+1)/n)+az*sin(TAU*(k+1)/n)
		quad(a+r*v,b+endr*v,b+endr*w,a+r*w,v+w,col)
		tri(a,a+w*r,a+v*r,-axis,col); tri(b,b+endr*v,b+endr*w,axis,col)

func shell(at:Vector3, profile:Array, colours:Array, n:int=16, sectors:bool=false, oval:=Vector2.ONE):
	# Profile [radius, height] ordered bottom -> outside -> inside. Reverse
	# segments and enclosed cap faces are intentional (e.g. open bucket).
	for j in range(profile.size()-1):
		var a:Vector2=profile[j];var b:Vector2=profile[j+1]
		for k in n:
			var angle:=TAU*k/n;var next:=TAU*(k+1)/n
			var u:=Vector3(cos(angle)*oval.x,0,sin(angle)*oval.y)
			var v:=Vector3(cos(next)*oval.x,0,sin(next)*oval.y)
			var c:Color=colours[mini(j,colours.size()-1)]
			if sectors and (k/2)%2==1: c=c.lerp(MILK,0.35)
			var norm:=(u+v).normalized()*(b.y-a.y)+Vector3.UP*(a.x-b.x)
			quad(at+u*a.x+Vector3.UP*a.y,at+u*b.x+Vector3.UP*b.y,
				at+v*b.x+Vector3.UP*b.y,at+v*a.x+Vector3.UP*a.y,norm,c)

func arch_pipe(root:Vector3):
	var shape:=[Vector3(-18,footing_y,0),Vector3(-18,25,0),Vector3(-17.55,28.35,0),
		Vector3(-15.4,30.65,0),Vector3(-12.9,31.25,0),Vector3(-3.2,31.25,0),
		Vector3(-1.0,30.6,0),Vector3(0,28.5,0)]
	for j in range(shape.size()-1):
		rod(root+shape[j],root+shape[j+1],2.04,PIPE)
	for at in [Vector3(-18,-13.4,0),Vector3(-18,10,0),Vector3(-18,23.1,0)]:
		rod(root+at,root+at+Vector3.UP*0.56,2.27,SPLASH)
	rod(root+Vector3(-8.4,31.25,0),root+Vector3(-7.7,31.25,0),2.31,MILK)

func post(x:float, height:=32.0):
	rod(Vector3(x,footing_y,0),Vector3(x,height,0),1.45,PIPE,1.30)
	rod(Vector3(x,footing_y+0.06,0),Vector3(x,-9.9,0),2.1,DEEP,1.73)
	rod(Vector3(x,18,0),Vector3(x,19,0),1.61,SPLASH)

func shower(variant:String):
	arch_pipe(Vector3.ZERO)
	# All broad heads occupy the same graspable underside, but the silhouettes
	# and underside patterns are legible at projected phone scale.
	var at:=Vector3(0,28,0)
	if variant=="Rainflower":
		shell(at,[Vector2(0,-1.46),Vector2(7.75,-1.46),Vector2(8.0,-1.12),
			Vector2(7.8,-0.64),Vector2(5.3,1.30),Vector2(2.1,1.76),Vector2(0,1.76)],
			[MILK,RED,SUN,RED,PIPE,DEEP],14)
		for k in 8:
			var a:=TAU*k/8;var p:=at+Vector3(cos(a)*4.9,-1.47,sin(a)*4.9)
			rod(p,p-Vector3.UP*0.23,0.56,DEEP,0.37,8)
	elif variant=="Jellybell":
		shell(at,[Vector2(0,-1.42),Vector2(7.62,-1.42),Vector2(8,-1.06),
			Vector2(7.78,-0.44),Vector2(5.9,1.65),Vector2(2.8,2.65),Vector2(0,2.8)],
			[MILK,DEEP,SPLASH,BLUE,BLUE,SPLASH],16,true)
		for k in 6:
			var a:=TAU*k/6
			var p:=at+Vector3(cos(a)*6.3,-1.52,sin(a)*6.3)
			rod(p,p+Vector3(0,-0.48,0),0.68,BLUE,0.40)
	else:
		# Broad parasol sectors, with a scalloped hem rather than a flat disc.
		for k in 12:
			var a:=TAU*k/12;var b:=TAU*(k+1)/12
			var p:=at+Vector3(cos(a)*7.9,-1.25,sin(a)*7.9)
			var q:=at+Vector3(cos(b)*7.9,-1.25,sin(b)*7.9)
			var h:=(p+q)/2.0-Vector3.UP*0.43
			var center:=at+Vector3.UP*2.4
			var c:Color=(SUN if variant=="Sunshade" else RED) if k%2==0 else MILK
			tri(center,p,q,Vector3.UP,c)
			tri(p,q,h,((p+q)/2.0-at).normalized(),c.darkened(0.12))
			tri(at-Vector3.UP*1.48,p,q,Vector3.DOWN,c.darkened(0.08))
		shell(at,[Vector2(0,-1.73),Vector2(2.55,-1.73),Vector2(2.66,-1.43),Vector2(0,-1.43)],
			[PIPE,SPLASH,PIPE],12)

func hot_bucket(tint:Color):
	# Two swept fork arms support the pivot. There is no doorframe drawn
	# over the bucket mouth. The empty space is genuinely empty to a shot.
	for side:float in [-1.0,1.0]:
		post(side*16.0,18.7)
		var p:=Vector3(side*16.0,18.4,0)
		var elbow:=Vector3(side*14.8,21.6,0)
		var joint:=Vector3(side*11.4,24.1,0)
		var ax:=Vector3(side*5.0,25.0,0)
		rod(p,elbow,1.45,PIPE,1.38);rod(elbow,joint,1.38,PIPE,1.24);rod(joint,ax,1.24,PIPE,1.08)
		var rivet:=Vector3(side*6.0,25.0,0)
		rod(rivet-Vector3.FORWARD*1.45,rivet+Vector3.FORWARD*1.45,1.48,MILK)
		rod(rivet-Vector3.FORWARD*1.53,rivet-Vector3.FORWARD*1.60,0.76,tint)
	shell(Vector3(0,24,0),[Vector2(0,-3.97),Vector2(3.95,-3.97),Vector2(4.35,-3.15),
		Vector2(5.65,2.2),Vector2(6.16,3.45),Vector2(6.4,3.9),Vector2(6.35,4.35),
		Vector2(5.72,4.35),Vector2(5.65,3.66),Vector2(4.02,-2.9),Vector2(0,-2.9)],
		[MILK,tint,MILK if tint==RED else tint,tint,MILK,DEEP,MILK,SPLASH,PIPE,DEEP],14)
	# Crest sits on the outside, never in front of the central catch.
	for z in [-1.0,1.0]:
		var dz:float=z*5.32
		tri(Vector3(-1.36,25.05,dz),Vector3(1.36,25.05,dz),Vector3(0,22.5,z*4.82),Vector3(0,0,z),MILK)

func life_ring():
	# A mooring derrick, not another two-post goal. Three slim stays hang
	# the ring from the outer cantilever; the return lane stays open.
	post(-16.0,30.0)
	rod(Vector3(-16,28.5,0),Vector3(-11,32.4,0),1.44,PIPE,1.1)
	rod(Vector3(-11,32.4,0),Vector3(0,34,0),1.1,PIPE,0.73)
	rod(Vector3(-16,24.0,0),Vector3(-4.6,33.1,0),0.44,RED)
	for k in 3:
		var a:=TAU*k/3
		rod(Vector3(5.7*cos(a),25.2,5.7*sin(a)),Vector3(0,33.65,0),0.30,MILK)
	var center:=Vector3(0,24,0)
	for k in 28:
		var a:=TAU*k/28;var b:=TAU*(k+1)/28
		var u:=Vector3(cos(a),0,sin(a));var v:=Vector3(cos(b),0,sin(b))
		var c:=RED if k%7 in [0,1,6] else MILK
		for j in 8:
			var h:=TAU*j/8;var t:=TAU*(j+1)/8
			var s1:=u*(6+2*cos(h))+Vector3.UP*2*sin(h)
			var s2:=v*(6+2*cos(h))+Vector3.UP*2*sin(h)
			var s3:=v*(6+2*cos(t))+Vector3.UP*2*sin(t)
			var s4:=u*(6+2*cos(t))+Vector3.UP*2*sin(t)
			quad(center+s1,center+s2,center+s3,center+s4,(u+v)*cos((h+t)/2)+Vector3.UP*2*sin((h+t)/2),c)

func lap_line():
	# The final return is long. A real, lower team of lane floats slung
	# between two stepped moorings makes a visible inside recovery line.
	for side:float in [-1.0,1.0]:
		var x:=side*17.5
		rod(Vector3(x,footing_y,0),Vector3(x,24.7,0),0.96,PIPE,0.76)
		rod(Vector3(x,footing_y+0.06,0),Vector3(x,-9.6,0),1.46,DEEP,1.26)
		rod(Vector3(x,22.6,0),Vector3(x,23.6,0),1.00,MILK)
		rod(Vector3(x,24.5,0),Vector3(x,25.2,0),0.92,RED,0.58)
	var r:=17.45
	for j in 13:
		var t:=float(j)/13.0;var u:=float(j+1)/13.0
		var a:=Vector3(lerpf(-r,r,t),20.0+4.0*pow(2.0*t-1.0,2),0)
		var b:=Vector3(lerpf(-r,r,u),20.0+4.0*pow(2.0*u-1.0,2),0)
		rod(a,b,0.39,DEEP,0.39,8)
		var c:Color=MILK if j%3==0 else (RED if j<6 else SUN)
		var d:float=1.53 if j%3==0 else 1.26
		rod(a.lerp(b,0.03),a.lerp(b,0.24),0.58,c,d,10)
		rod(a.lerp(b,0.24),a.lerp(b,0.76),d,c,d,10)
		rod(a.lerp(b,0.76),a.lerp(b,0.97),d,c,0.58,10)

func lookout():
	for x in [-12.0,12.0]:
		for z in [-6.0,6.0]:
			rod(Vector3(x,footing_y,z),Vector3(x,30,z),1.40,MILK,1.58,10)
		rod(Vector3(x,4,-6),Vector3(x,23,6),0.79,RED)
		rod(Vector3(x,26,-7.2),Vector3(x,26,7.2),0.34,PIPE)
	# A true rounded observation deck and broad, striped rescue-station shade.
	for j in 14:
		var a:=TAU*j/14;var b:=TAU*(j+1)/14
		var x:=Vector3(14.9*cos(a),0,8.9*sin(a));var y:=Vector3(14.9*cos(b),0,8.9*sin(b))
		var e:=Vector3(0,27.0,0);var f:=Vector3(0,31.0,0)
		quad(e+x,e+y,f+y,f+x,x+y,RED if j%2==0 else MILK)
		tri(f,f+x,f+y,Vector3.UP,MILK)
		tri(e,e+x,e+y,Vector3.DOWN,RED)
	shell(Vector3(0,25,0),[Vector2(0,-0.97),Vector2(1,-0.97),Vector2(1,0.94),Vector2(0,0.94)],
		[MILK,PIPE,MILK],16,false,Vector2(11,7))
	for x in [-9.4,9.4]:
		rod(Vector3(x,30,1),Vector3(x,38.1,1),0.38,PIPE)
	# Canvas has a ridge and open air beneath. Avoid a second floating slab.
	var peak:=Vector3(0,39.35,1)
	for j in 12:
		var a:=TAU*j/12;var b:=TAU*(j+1)/12
		var p:=Vector3(cos(a)*12.3,37.4,sin(a)*7.2+1)
		var q:=Vector3(cos(b)*12.3,37.4,sin(b)*7.2+1)
		tri(peak,p,q,Vector3.UP,RED if j%2==0 else MILK)

	# A vertical rescue float on the spectator side makes the post
	# recognizable as a lifeguard station even without a written sign.
	var buoy:=Vector3(6.3,30.0,7.35)
	for i in 24:
		var a:=TAU*i/24;var b:=TAU*(i+1)/24
		var c:=RED if i%6<3 else MILK
		var v:=Vector3(cos(a),sin(a),0);var w:=Vector3(cos(b),sin(b),0)
		rod(buoy+v*2.20,buoy+w*2.20,0.56,c,0.56,7)

func install(parent:Node3D, at:Vector3, style:String)->MeshInstance3D:
	footing_y = -16.05 - at.y # world pool bed, independent of the height of the catch
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	match style:
		"Coral Tipping Cup": hot_bucket(RED)
		"Golden Tipping Cup": hot_bucket(SUN)
		"Tidal Tipping Cup": hot_bucket(BLUE)
		"Rescue Float": life_ring()
		"Lap Line": lap_line()
		"Lifeguard Perch": lookout()
		_: shower(style)
	var model:=MeshInstance3D.new()
	model.name=style
	model.mesh=st.commit()
	paint=StandardMaterial3D.new()
	paint.vertex_color_use_as_albedo=true
	paint.vertex_color_is_srgb=true
	paint.roughness=0.81
	paint.specular_mode=BaseMaterial3D.SPECULAR_DISABLED
	paint.cull_mode=BaseMaterial3D.CULL_DISABLED # Fabric is visible from the swings below.
	model.material_override=paint
	model.set_meta("solid_fixture",true)
	model.set_meta("attraction",style)
	parent.add_child(model,true)
	model.position=at
	return model
