extends RefCounted
const Brush:=preload("res://expansion/PinMuseumScenery.gd")
const OCHRE:=Color("#eeb962")
const BUFF:=Color("#ffdeb1")
const INK:=Color("#344447")
const ROUGE:=Color("#c54e44")
const MAIL:=Color("#e76e55")
const GLASS:=Color("#86b4b5")
const PINE:=Color("#476656")
const SHALE:=Color("#777f74")
const STONE:=Color("#999b86")
const WOOD:=Color("#97715b")
const SNOW:=Color("#e5e6d5")
const TYPES:=["punch","clock","drum","signal","signal","token","comb","bell","lantern","drum","clock","signal","bell","drum","lantern","punch"]

static func body_for(n: MeshInstance3D,layer:=1, group:="fixture") -> StaticBody3D:
	var body:=StaticBody3D.new()
	body.name="RealSurface"
	body.add_to_group(group)
	body.collision_layer=layer
	body.collision_mask=0
	n.add_child(body)
	var hit:=CollisionShape3D.new()
	var shape:=n.mesh.create_trimesh_shape()
	shape.backface_collision=true
	hit.shape=shape
	body.add_child(hit)
	return body

static func loop_(k,center:Vector3,h:Vector3,v:Vector3,r:float,c:Color):
	for i in 14:
		var a:=TAU*i/14
		var b:=TAU*(i+1)/14
		k.rod(center+h*cos(a)+v*sin(a),center+h*cos(b)+v*sin(b),r,c,6)

static func fixture(g,row:Array,i:int)->MeshInstance3D:
	var k=Brush.new()
	match TYPES[i]:
		"clock":
			# An overhead winding barrel stands proud of the clock. The dial
			# is above the moving player's head, not a wall across the line.
			var centre:=Vector3(0,4.15,-.92)
			k.rod(centre+Vector3.FORWARD*1.12,centre+Vector3.BACK*.98,3.55,INK,20)
			k.rod(centre+Vector3.BACK,centre+Vector3.BACK*1.23,3.25,BUFF,20)
			for h in 12:
				var v:=Vector3(sin(TAU*h/12),cos(TAU*h/12),0)
				k.rod(centre+v*2.62+Vector3.BACK*1.27,centre+v*3.00+Vector3.BACK*1.27,.14,INK,5)
			k.rod(centre+Vector3.BACK*1.35,centre+Vector3(-1.72,1.3,1.35),.16,INK,6)
			k.rod(centre+Vector3.BACK*1.45,centre+Vector3(.96,2.4,1.45),.14,ROUGE,6)
			k.rod(Vector3(-4.18,-.1,0),Vector3(4.18,-.1,0),1.21,OCHRE,10)
		"signal":
			k.rod(Vector3(-4.7,0,0),Vector3(5.4,0,0),1.49,OCHRE,8)
			k.block(Vector3(2.45,0,0),Vector3(1.28,2.84,2.59),BUFF)
			k.rod(Vector3(-4.1,0,-1.7),Vector3(-4.1,0,1.68),1.88,INK,10)
			k.rod(Vector3(-4.1,0,1.69),Vector3(-4.1,0,1.81),1.12,MAIL,10)
		"token":
			loop_(k,Vector3.ZERO,Vector3(5.2,0,0),Vector3(0,3.3,0),.81,OCHRE)
			k.rod(Vector3(-4.0,0,0),Vector3(4,0,0),.63,BUFF,7)
		"comb":
			k.block(Vector3.ZERO,Vector3(11.6,1.18,2.2),OCHRE)
			for j:float in [-4.1,-1.35,1.35,4.1]:
				for a in 3:k.rod(Vector3(j,.35+a*.62,0),Vector3(j,.7+a*.62,0),.95,BUFF,9,.64)
		"bell":
			k.rod(Vector3(0,1.75,0),Vector3(0,2.45,0),1.48,INK,12)
			k.rod(Vector3(0,-1.6,0),Vector3(0,1.8,0),4.45,OCHRE,14,2.4)
			k.rod(Vector3(0,-2.0,0),Vector3(0,-1.6,0),4.83,BUFF,14,4.45)
			k.rod(Vector3(0,-2.7,0),Vector3(0,-1.9,0),.8,INK,9)
		"drum":
			k.rod(Vector3(-5.18,0,0),Vector3(5.18,0,0),2.05,OCHRE,12)
			for x:float in [-4.25,3.95]:k.rod(Vector3(x,0,0),Vector3(x+.38,0,0),2.17,INK,12)
		"lantern":
			k.rod(Vector3(0,-1.95,0),Vector3(0,1.75,0),3.13,BUFF,8,2.34)
			k.rod(Vector3(0,1.75,0),Vector3(0,2.8,0),3.55,INK,8,1.20)
			k.rod(Vector3(0,-2.45,0),Vector3(0,-1.95,0),2.47,OCHRE,8,3.43)
			for x:float in [-1.72,1.72]:k.rod(Vector3(x,-1.9,2.05),Vector3(x*0.8,1.8,1.72),.15,INK,6)
		_:
			k.block(Vector3(0,.56,0),Vector3(10.4,1.0,3.1),OCHRE)
			k.rod(Vector3(0,-.18,0),Vector3(0,.45,0),3.42,INK,12)
			k.rod(Vector3(0,-1.5,0),Vector3(0,-.18,0),3.8,BUFF,12,3.42)
	var n:MeshInstance3D=k.flush(g,row[0])
	n.position=row[1]
	body_for(n)
	return n

static func build_van(g):
	var p=g.van
	var k=Brush.new()
	k.block(Vector3.ZERO,Vector3(8.6,1.8,4.8),MAIL)
	k.block(Vector3(-1.9,0,0),Vector3(.64,1.88,4.90),BUFF)
	k.block(Vector3(2.0,0,0),Vector3(.64,1.88,4.90),BUFF)
	k.rod(Vector3(3,.5,-1.6),Vector3(10,1.3,-1.6),.57,ROUGE,8)
	k.rod(Vector3(3,.5,1.6),Vector3(10,1.3,1.6),.57,ROUGE,8)
	g.catcher=k.flush(p,"PostalRoofJib")
	body_for(g.catcher,32 | (1<<8)).set_meta("pivot",p)
	k=Brush.new()
	k.block(Vector3(13.3,-4.0,0),Vector3(10.6,6.4,18.5),ROUGE)
	k.block(Vector3(13.3,-6.92,0),Vector3(11.0,.85,19.8),INK)
	k.block(Vector3(13.3,-.82,0),Vector3(11.0,1.36,19.1),BUFF)
	# Gently barrelled mail coach roof, correct bogies and buffer stops.
	for j in 10:
		var a:=PI*j/10;var b:=PI*(j+1)/10
		var u:=Vector3(13.3+cos(a)*5.53,-.29+.97*sin(a),0)
		var v:=Vector3(13.3+cos(b)*5.53,-.29+.97*sin(b),0)
		k.quad(u-Vector3.BACK*9.58,u+Vector3.BACK*9.58,v+Vector3.BACK*9.58,v-Vector3.BACK*9.58,INK,Vector3.UP)
		for sign_:float in [-1,1]:
			k.tri(Vector3(13.3,-.30,sign_*9.58),u+Vector3.BACK*sign_*9.58,v+Vector3.BACK*sign_*9.58,INK,Vector3.BACK*sign_)
	for sg:float in [-1,1]:
		k.block(Vector3(13.3,-7.23,sg*6.92),Vector3(4.9,1.34,2.38),WOOD)
		for xx:float in [-2.52,2.52]:
			k.rod(Vector3(13.3+xx,-6.75,sg*9.35),Vector3(13.3+xx,-6.75,sg*10.62),.29,INK,8)
			k.rod(Vector3(13.3+xx,-6.75,sg*10.62),Vector3(13.3+xx,-6.75,sg*10.95),.55,WOOD,8)
	for sign_:float in [-1,1]:
		k.block(Vector3(13.3+5.35*sign_,-4.78,0),Vector3(.13,.41,18.2),BUFF)
		for z:float in [-6.2,-2.2,2.2,6.2]:
			k.block(Vector3(13.3+5.34*sign_,-2.9,z),Vector3(.17,1.56,2.36),GLASS)
		for z:float in [-5.9,5.9]:
			k.rod(Vector3(13.3+3.5*sign_,-8.0,z),Vector3(13.3+4.15*sign_,-8.0,z),1.37,INK,12)
			k.rod(Vector3(13.3+4.16*sign_,-8.0,z),Vector3(13.3+4.23*sign_,-8.0,z),.48,STONE,10)
	k.block(Vector3(13.3,-3.7,9.32),Vector3(7.35,2.3,.13),BUFF)
	for side:float in [-1,1]:k.rod(Vector3(13.3+side*3.4,-2.66,9.42),Vector3(13.3,-4.1,9.42),.16,ROUGE,5)
	body_for(k.flush(p,"RailcarCoachwork"),1<<8)
	k=Brush.new()
	k.rod(Vector3(3.9,-1.65,0),Vector3(3.9,-.7,0),.66,BUFF,8)
	k.rod(Vector3(3.9,-3.4,0),Vector3(3.9,-1.6,0),1.32,ROUGE,9,.82)
	g.letter=k.flush(p,"MailPouch")
	body_for(g.letter,1<<8)

static func build_valley(g):
	var k=Brush.new()
	k.block(Vector3(0,-36,-185),Vector3(368,3,550),PINE)
	body_for(k.flush(g,"AlpineDistrict"),1<<8,"break_floor")
	scenery(g)
	var post=g.BOARD.lerp(g.EXCHANGE,g.POST_AT)+Vector3(4.15,-2.95,0)
	k=Brush.new()
	var base_of_post:float=-33.5-post.y
	k.block(Vector3(0,(base_of_post+.10)*.5,0),Vector3(.72,.10-base_of_post,1.1),INK)
	k.block(Vector3(0,-.93,0),Vector3(3.25,1.35,3.5),WOOD)
	var post_mesh:MeshInstance3D=k.flush(g,"WaysideMailExchange")
	post_mesh.position=post
	body_for(post_mesh,1<<8)
	k=Brush.new()
	k.block(Vector3(-1.3,.55,0),Vector3(2.58,1.02,.28),MAIL)
	g.dispatch_flag=k.flush(g,"PostalFlag");g.dispatch_flag.position=post
	body_for(g.dispatch_flag,1<<8)
	k=Brush.new()
	k.rod(Vector3(0,0,0),Vector3(0,1.68,0),1.17,ROUGE,9,.65)
	g.arrived=k.flush(g,"ReceivedPouch");g.arrived.position=post
	body_for(g.arrived,0)
	g.arrived.hide()

static func _flat(p:Vector3)->Vector3:return Vector3(p.x,0,p.z)
static func _tree(k,p:Vector3,height:float,seed_:int):
	var trunk:=height*.34
	k.rod(p,p+Vector3.UP*(trunk+.15),height*.055,WOOD,5,.40)
	for i in 3:
		var from:=p+Vector3.UP*height*(.18+i*.21)
		k.rod(from,from+Vector3.UP*height*(.50-i*.045),height*(.25-i*.056),[PINE,Color("#577966"),Color("#658373")][(i+seed_)%3],7,.17)

static func scenery(g):
	var controls:Array[Vector3]=[Vector3(8,0,48),Vector3(0,0,0)]
	for row:Array in g.ROWS:controls.append(_flat(row[1]))
	controls.append(_flat(g.PAPER));controls.append(_flat(g.PAPER)+Vector3(-35,0,-23))
	var pts:Array[Vector3]=[]
	for i in range(controls.size()-1):
		for step in 6:
			var t:=step/6.0
			pts.append(controls[i].cubic_interpolate(controls[i+1],controls[maxi(i-1,0)],controls[mini(i+2,controls.size()-1)],t))
	pts.append(controls[-1])
	var rights:Array[Vector3]=[]
	var frames:Array[Basis]=[]
	for i in pts.size():
		var tangent:=pts[maxi(i-1,0)].direction_to(pts[mini(i+1,pts.size()-1)])
		var right:=tangent.cross(Vector3.UP).normalized()
		rights.append(right)
		frames.append(Basis(right,Vector3.UP,-tangent))
	# These formed shoulders, rails and sleepers are the exact solid meshes in
	# the play space, not thin floating rectangles over an invisible floor.
	var railway=Brush.new()
	var landscape=Brush.new()
	var trees=Brush.new()
	var detail=Brush.new()
	for i in range(1,pts.size()):
		var a:=pts[i-1];var b:=pts[i]
		var r:=rights[i-1];var s:=rights[i]

		var deck:bool=i>=21 and i<=53
		var crest:=Vector3.UP*(-11.8)
		var earth:=STONE if not deck else Color("#b0a18a")
		railway.quad(a-r*7+crest,b-s*7+crest,b+s*7+crest,a+r*7+crest,earth,Vector3.UP)
		for sign_:float in [-1,1]:
			var shoulder:=3.1 if not deck else .4
			var drop:=3.1 if not deck else 2.1
			railway.quad(a+sign_*r*7+crest,b+sign_*s*7+crest,b+sign_*s*(7+shoulder)+crest-Vector3.UP*drop,a+sign_*r*(7+shoulder)+crest-Vector3.UP*drop,WOOD if deck else SHALE,sign_*s)
			if not deck:
				# Anchor the embankment's ballast all the way to the valley floor.
				var foot0:=a+r*sign_*20.0-Vector3.UP*33.5
				var foot1:=b+s*sign_*20.0-Vector3.UP*33.5
				railway.quad(a+r*sign_*(7+shoulder)+crest-Vector3.UP*drop,b+s*sign_*(7+shoulder)+crest-Vector3.UP*drop,foot1,foot0,Color("#828a72"),sign_*s+Vector3.UP*.65)
			var rail:=3.61*sign_
			railway.rod(a+r*rail+crest+Vector3.UP*.4,b+s*rail+crest+Vector3.UP*.4,.25,INK,6)
			railway.rod(a+r*rail+crest+Vector3.UP*.64,b+s*rail+crest+Vector3.UP*.64,.23,Color("#98a5a2"),6)
		for tie in 2:
			var t:float=(tie+.15)/2
			var p:=a.lerp(b,t)+crest+Vector3.UP*.12
			railway.block(p,Vector3(9.8,.29,.84),WOOD,frames[i])
		# A glacial trough: valley bottom broadens beneath the bridge; two
		# irregular valley sides and a distant ridge surround the entire route.
		var floor_y:=-33.1
		for sign_:float in [-1,1]:
			var back:=float(i-1);var now:=float(i)
			var can0:=cos(back*.065);var can1:=cos(now*.065)
			var w0:=40.0+7*sin(back*.113+sign_*.8)+10*can0*can0
			var w1:=40.0+7*sin(now*.113+sign_*.8)+10*can1*can1
			var top0:=31.0+15*sin(back*.149+sign_*2)+10*sin(back*.053)
			var top1:=31.0+15*sin(now*.149+sign_*2)+10*sin(now*.053)
			var near0:=a+sign_*Vector3.RIGHT*w0+Vector3.UP*floor_y
			var near1:=b+sign_*Vector3.RIGHT*w1+Vector3.UP*floor_y
			var foot0:=a+sign_*Vector3.RIGHT*(w0+21)+Vector3.UP*(top0*.14-16)
			var foot1:=b+sign_*Vector3.RIGHT*(w1+21)+Vector3.UP*(top1*.14-16)
			var peak0:=a+sign_*Vector3.RIGHT*(w0+65)+Vector3.UP*top0
			var peak1:=b+sign_*Vector3.RIGHT*(w1+65)+Vector3.UP*top1
			landscape.quad(a+Vector3.UP*floor_y,b+Vector3.UP*floor_y,near1,near0,Color("#879281"),Vector3.UP)
			landscape.quad(near0,near1,foot1,foot0,Color("#87917d"),Vector3.UP-sign_*Vector3.RIGHT)
			landscape.quad(foot0,foot1,peak1,peak0,Color("#778a7c"),Vector3.UP-sign_*Vector3.RIGHT)
			landscape.quad(peak0,peak1,peak1+sign_*Vector3.RIGHT*55-Vector3.UP*14,peak0+sign_*Vector3.RIGHT*55-Vector3.UP*14,Color("#939e8d"),Vector3.UP)
			if i%3==1:
				var pos:=near1.lerp(foot1,.22+.54*absf(sin(i*15.1+sign_)))
				_tree(trees,pos,7.0+absf(sin(i*1.85+sign_*3))*9.0,i%3)
	# A continuous wider bottom and capped distant peaks behind the valley's
	# bends avoid accidental holes where the inside shore gets very tight.
	landscape.block(Vector3(-15,-36,-185),Vector3(430,5.5,584),Color("#899282"))
	for i in 31:
		var side:float=1 if i%2==0 else -1
		var z:=80-i*16
		var peak:=Vector3(side*(172+24*sin(i*.91)),-53,z)
		var height:=97+46*absf(sin(i*.78+.4))
		var radius:=55+38*absf(cos(i*1.26))
		var peak2:=peak+Vector3(12*cos(i*1.64),height,8*sin(i*.81))
		var band0:Array[Vector3]=[];var band1:Array[Vector3]=[]
		for j in 8:
			var v:=Vector3(cos(TAU*j/8+i*.13)*radius,0,sin(TAU*j/8+i*.13)*radius*.85)
			band0.append(peak+v)
			band1.append((peak+v).lerp(peak2,.68+.08*cos(j*2.04+i)))
		for j in 8:
			var q: int=(j+1)%8
			var outward:=(_flat(band0[j]-peak)+_flat(band0[q]-peak)).normalized()+Vector3.UP
			landscape.quad(band0[j],band0[q],band1[q],band1[j],[Color("#84968b"),Color("#839087"),Color("#91a295")][(i+j)%3],outward)
			landscape.tri(band1[j],band1[q],peak2,[SNOW,Color("#c8d5c9"),Color("#d4dccf")][(i+j)%3],outward)
	# Solid stone viaduct: true arches with open valley visible underneath,
	# laid out following the outer curve rather than a single big slab.
	for i in range(21,53,4):
		var j:=mini(i+4,pts.size()-1)
		var a:=pts[i];var b:=pts[j];var d:=a.direction_to(b)
		var side:=d.cross(Vector3.UP)
		for sign_:float in [-1,1]:
			var side_offset:=side*5.65*sign_
			railway.block(a+side_offset-Vector3.UP*24.2,Vector3(2.35,21.2,3.2),STONE,frames[i])
			for section in 8:
				var x:float=section/8.0;var y:float=(section+1)/8.0
				var ha:float=-25+sin(PI*x)*9;var hb:float=-25+sin(PI*y)*9
				var aa:=a.lerp(b,x)+side_offset;var bb:=a.lerp(b,y)+side_offset
				var tint:Color=[Color("#aa9d86"),Color("#a3957d"),Color("#b1a181")][section%3]
				for thick:float in [-1,1]:
					var h:=side*thick
					railway.quad(aa+h+Vector3.UP*ha,bb+h+Vector3.UP*hb,bb+h-Vector3.UP*13.83,aa+h-Vector3.UP*13.83,tint,side*thick)
				railway.quad(aa+side+Vector3.UP*ha,bb+side+Vector3.UP*hb,bb-side+Vector3.UP*hb,aa-side+Vector3.UP*ha,WOOD,Vector3.DOWN)
	# Postal branch is built at wheel height. Two tracks visibly diverge; the
	# cream upper track and red car cross the receiver once, on the same rail.
	var tangent:=_flat(g.EXCHANGE-g.BOARD).normalized()
	var across:=tangent.cross(Vector3.UP)
	var align:=Basis(across,Vector3.UP,-tangent)
	g.van.rotation.y=atan2(-tangent.x,-tangent.z)
	var railzero:Vector3=g.BOARD+align*Vector3(13.3,-9.60,0)
	var a:=railzero-tangent*24.0;var b:Vector3=railzero+tangent*(g.BOARD.distance_to(g.EXCHANGE)+25.0)
	for ss:float in [-1,1]:
		railway.rod(a+across*ss*3.84,b+across*ss*3.84,.23,INK,8)
		railway.rod(a+across*ss*3.84+Vector3.UP*.2,b+across*ss*3.84+Vector3.UP*.2,.15,STONE,7)
		railway.block((a+b)*.5+across*ss*3.85-Vector3.UP*1.76,Vector3(.88,2.5,a.distance_to(b)),Color("#6d785e"),align)
		for j in 5:
			var p:=a.lerp(b,(j+.15)/5.0)+across*ss*3.85-Vector3.UP*2.63
			railway.rod(p,p-Vector3.UP*38.0,.83,WOOD,8,1.10)
			railway.rod(p,p+tangent*9-Vector3.UP*10,.30,STONE,6)
	for j in 30:railway.block(a.lerp(b,(j+.5)/30)-Vector3.UP*.37,Vector3(9.8,.33,.77),WOOD,align)
	# Mount fittings on a real platform cantilever, not suspended stock blocks.
	# The arm is well above its fixture while its thin hanger ends against the
	# back surface. Keep the inside of the mail exchange clear for the live van.
	for i in g.ROWS.size():
		var at:Vector3=g.ROWS[i][1]
		var j:int=(i+2)*6
		var side:=rights[j]
		var f:Vector3=-frames[j].z
		var hand:float=-1 if i in [3,4,5,6,7,12,13] else 1
		var reach:=16.0+2.5*float(i%3)
		var top:=at+Vector3.UP*(8.7 if TYPES[i]=="clock" else 6.8)
		var outside:=top+side*reach*hand
		if i not in [8,9]: # tunnel lanterns hang from vaulted masonry
			detail.rod(outside,Vector3(outside.x,-33.5,outside.z),.78,Color("#52634f"),8,.98)
			detail.rod(outside,top,.48,INK,7)
			detail.rod(outside-Vector3.UP*5.6,outside-side*hand*6,.38,Color("#657b6c"),6)
			for j2 in 3:
				var pt:=outside-Vector3.UP*(2.3+j2*1.1)
				detail.rod(pt-Vector3.UP*.20,pt+Vector3.UP*.20,.84,BUFF if j2!=1 else ROUGE,7)
		var h:float={"clock":7.6,"bell":2.45,"lantern":2.80,"token":3.34,"punch":1.06,"comb":.59,"signal":1.40,"drum":1.96}[TYPES[i]]
		var head:=Vector3(at.x,top.y+11 if i in [8,9] else top.y,at.z)
		detail.rod(head,at+Vector3.UP*h,.28,INK,7)
	# A real short daylight tunnel bored through a spur. Arch faces are solid
	# with a true open centre; light at the far mouth remains the destination.
	var tunnel=Brush.new()
	for i in range(55,69):
		var aa:=pts[i];var bb:=pts[i+1]
		var r:=rights[i];var s:=rights[i+1]
		for j in 14:
			var angle:float=PI*j/14.0;var next:float=PI*(j+1)/14.0
			var va:=r*cos(angle)*27+Vector3.UP*(1.0+38*sin(angle))
			var wa:=r*cos(next)*27+Vector3.UP*(1.0+38*sin(next))
			var vb:=s*cos(angle)*27+Vector3.UP*(1.0+38*sin(angle))
			var wb:=s*cos(next)*27+Vector3.UP*(1.0+38*sin(next))
			var stone:Color=Color("#78887c") if j in [0,1,12,13] else Color("#82908a")
			if i%4==0:stone=stone.lightened(.04)
			tunnel.quad(aa+va,bb+vb,bb+wb,aa+wa,stone,-(va+wa).normalized())
			# An unbroken outer shell. Without this the tunnel is paper-thin from uphill.
			var oa:=r*cos(angle)*34+Vector3.UP*(1+44*sin(angle))
			var ob:=s*cos(angle)*34+Vector3.UP*(1+44*sin(angle))
			var oc:=r*cos(next)*34+Vector3.UP*(1+44*sin(next))
			var od:=s*cos(next)*34+Vector3.UP*(1+44*sin(next))
			tunnel.quad(aa+oa,bb+ob,bb+od,aa+oc,Color("#83927c"),(oa+oc).normalized())
			for pair in [[aa,r,va,wa],[bb,s,vb,wb]]:
				if (i==55 and pair[0]==aa) or (i==68 and pair[0]==bb):
					var c:Vector3=pair[0];var rr:Vector3=pair[1];var v:Vector3=pair[2];var w:Vector3=pair[3]
					var vv:=rr*cos(angle)*34+Vector3.UP*(1+44*sin(angle));var ww:=rr*cos(next)*34+Vector3.UP*(1+44*sin(next))
					tunnel.quad(c+v,c+w,c+ww,c+vv,[STONE,Color("#a9a28a"),Color("#b4ae95")][j%3],-frames[i].z if i==68 else frames[i].z)
			if i in [55,59,63,68]:
				detail.rod(aa+va*.984,aa+wa*.984,.47,Color("#c2ba9e"),6)
		for sign_:float in [-1,1]:
			var v:=aa+r*27*sign_;var w:=bb+s*27*sign_
			tunnel.quad(v+Vector3.UP,v-Vector3.UP*32,w-Vector3.UP*32,w+Vector3.UP,Color("#8b927e"),-r*sign_)
			var vtrim:=v-r*sign_*.06;var wtrim:=w-s*sign_*.06
			tunnel.quad(vtrim+Vector3.UP*.97,vtrim+Vector3.UP*.17,wtrim+Vector3.UP*.17,wtrim+Vector3.UP*.97,BUFF,-r*sign_)
			# Broad cladding behind the portal, never fills its open centre.
			var p0:=aa+r*sign_*32+Vector3.UP*18
			var p1:=bb+s*sign_*32+Vector3.UP*18
			var foot0:=aa+r*sign_*54-Vector3.UP*33
			var foot1:=bb+s*sign_*54-Vector3.UP*33
			tunnel.quad(p0,p1,foot1,foot0,Color("#88937f"),Vector3.UP)
			if i==55 or i==68:
				var at:=aa if i==55 else bb
				var capside:=r if i==55 else s
				var crest_:=p0 if i==55 else p1
				var toe:=foot0 if i==55 else foot1
				var inner:=at+capside*sign_*27
				var out:Vector3=frames[i].z if i==55 else -frames[i].z
				tunnel.quad(inner-Vector3.UP*33,inner+Vector3.UP,crest_,toe,Color("#9f9f88"),out)
				tunnel.tri(inner+Vector3.UP,at+capside*sign_*34+Vector3.UP,crest_,STONE,out)
				tunnel.block(inner-Vector3.UP*13.7,Vector3(3.7,30.9,4.1),STONE,frames[i])
				tunnel.block(inner+Vector3.UP*1.5,Vector3(4.6,1.3,4.9),BUFF,frames[i])
	# Depot roofs: coloured standing seams with real eaves and a mail-door
	# emblem. Away from the catch margins; all shed surfaces are solid.
	_station(detail,Vector3(19,-10,4),-.18,true)
	_station(detail,g.PAPER+Vector3(-14,-12,-13),.83,false)
	# A track-spanning postal loading gantry carries the roll deck. Leave the
	# sleepers and both rail lines unobstructed instead of dropping a post into them.
	var f:Vector3=g.PAPER
	var travel:Vector3=_flat(f-g.ROWS[-1][1]).normalized();var cross_:=travel.cross(Vector3.UP)
	for zside:float in [-1,1]:
		var beam:=f+travel*zside*3.2-Vector3.UP*5.77
		detail.rod(beam-cross_*8.25,beam+cross_*8.25,.48,WOOD,8)
		for xside:float in [-1,1]:
			var leg:=beam+cross_*xside*8.25
			detail.rod(leg,Vector3(leg.x,-33.5,leg.z),.57,INK,8,.75)
			detail.rod(leg-Vector3.UP*3.7,beam+cross_*xside*4.0,.37,WOOD,8)
	_station(detail,Vector3(72,-13,-275),.23,true)
	body_for(landscape.flush(g,"FoldedAlpineValley"),1,"break_floor")
	body_for(railway.flush(g,"ViaductAndPostalRails"),1,"break_floor")
	body_for(tunnel.flush(g,"HewnDayTunnel"),1,"break_floor")
	body_for(detail.flush(g,"SignalArmsAndDepots"),1<<8,"break_floor")
	body_for(trees.flush(g,"MountainFirs"),1<<8,"break_floor")

static func _station(k,c:Vector3,yaw:float,small:bool):
	var sc:=.8 if small else 1.12
	var pose:=Basis(Vector3.UP,yaw)
	var w:=17*sc;var d:=12*sc;var h:=10*sc
	# Stilt foundations meet the folded valley/ballast under every depot. The
	# deck and X braces keep the high finish depot readable from below.
	k.block(c-Vector3.UP*(h*.03+.34),Vector3(w+.85,.68,d+.85),WOOD,pose)
	for zside:float in [-1,1]:
		var near:=c+pose.z*zside*(d*.5-.65)-Vector3.UP*(h*.03+.52)
		for xside:float in [-1,1]:
			var leg:=near+pose.x*xside*(w*.5-.9)
			k.rod(leg,Vector3(leg.x,-33.55,leg.z),.62,INK,8,.82)
			k.rod(leg-Vector3.UP*5.5,near-pose.x*xside*(w*.5-.9),.31,WOOD,7)
	k.block(c+Vector3.UP*h*.47,Vector3(w,h,d),Color("#ba8662"),pose)
	k.block(c+Vector3.UP*(h+.1),Vector3(w+2.0,.7,d+2.6),BUFF,pose)
	for sign_:float in [-1,1]:
		var p:=c+Vector3.UP*h+pose*Vector3(0,0,sign_*(d*.5+1.7))
		var q:=c+Vector3.UP*(h+4.2*sc)
		var x:=pose.x*(w*.5+1.1)
		k.quad(p-x,p+x,q+x,q-x,ROUGE if sign_>0 else Color("#a8594d"),Vector3.UP)
		k.tri(c+pose.x*sign_*w*.5+Vector3.UP*h+pose.z*d*.5,c+pose.x*sign_*w*.5+Vector3.UP*h-pose.z*d*.5,c+pose.x*sign_*w*.5+Vector3.UP*(h+4.1*sc),BUFF,pose.x*sign_)
		for a:float in [-.30,0,.30]:
			var at:=c+pose*Vector3(w*a,h*.53,sign_*(d*.5+.1))
			k.block(at,Vector3(w*.15,h*.40,.28),INK,pose)
			k.block(at+pose.z*sign_*.17,Vector3(w*.11,h*.32,.15),GLASS,pose)
