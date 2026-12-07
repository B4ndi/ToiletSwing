extends RefCounted
## Sizable fittings are not proxy boxes. The exact rendered triangles are also
## used for glasses, porcelain lip, overhead plumbing and every tap target.
const Brush:=preload("res://expansion/PinMuseumScenery.gd")
const FLOOR:=-18.
const ROOF:=59.
const TILE:=Color("#b3d4cd")
const CREAM:=Color("#f2debc")
const CHROME:=Color("#adcbd4")
const DARK:=Color("#414c68")
const PLUM:=Color("#704966")
const VELVET:=Color("#a54b63")
const RED:=Color("#d76770")
const GOLD:=Color("#eabd68")
const SUN:=Color("#ffe298")
const BRASS:=Color("#b58651")
const GREEN:=Color("#508e89")
const PEACOCK:=Color("#418781")
const INK:=Color("#434963")
# z, west, east: an intimate tiled vestibule widens into an asymmetric oval.
const PLAN:=[
	[43.,-40.,42.],[13.,-44.,47.],[-30.,-50.,54.],[-60.,-66.,77.],
	[-90.,-69.,175.],[-116.,-74.,204.],[-157.,-73.,218.],[-190.,-63.,211.],
	[-217.,-45.,198.],[-243.,-26.,179.],[-265.,-7.,156.],[-279.,4.,137.]]

static func bake(g,b,label:String,group:String,at:=Vector3.ZERO)->MeshInstance3D:
	var m:MeshInstance3D=b.flush(g,label);m.position=at
	var body:=StaticBody3D.new();body.name="Solid";body.collision_layer=1;body.collision_mask=0;body.add_to_group(group);m.add_child(body)
	var sh:=CollisionShape3D.new();var mesh:=m.mesh.create_trimesh_shape();mesh.backface_collision=true;sh.shape=mesh;body.add_child(sh)
	return m

static func lathe(b,profile:Array,tints:Array,pos:=Vector3.ZERO,xscale:=1.,zscale:=1.,n:=16):
	for j in range(1,profile.size()):
		var lower:Vector2=profile[j-1];var upper:Vector2=profile[j]
		for i in n:
			var u:=TAU*i/n;var v:=TAU*(i+1)/n
			var p:=Vector3(cos(u)*xscale,0.,sin(u)*zscale);var q:=Vector3(cos(v)*xscale,0.,sin(v)*zscale)
			var normal:=Vector3(cos((u+v)*.5)*(upper.y-lower.y)/xscale,lower.x-upper.x,sin((u+v)*.5)*(upper.y-lower.y)/zscale)
			b.quad(pos+p*lower.x+Vector3.UP*lower.y,pos+q*lower.x+Vector3.UP*lower.y,pos+q*upper.x+Vector3.UP*upper.y,pos+p*upper.x+Vector3.UP*upper.y,tints[(j-1)%tints.size()],normal)

static func tubing(b,pts:Array,rad:float,color:Color):
	for i in range(1,pts.size()):b.rod(pts[i-1],pts[i],rad,color,10)

static func circle(b,p:Vector3,rx:float,ry:float,tube:float,color:Color):
	for j in 18:
		var a:=TAU*j/18.;var c:=TAU*(j+1)/18.
		b.rod(p+Vector3(rx*cos(a),ry*sin(a),0),p+Vector3(rx*cos(c),ry*sin(c),0),tube,color,8)

static func crown(b,at:Vector3,scale_:float,tip:Color):
	# Folded, physically cut metal points, not a solid triangle hanging in air.
	var n:=12
	for i in n:
		var a:=TAU*i/n;var c:=TAU*(i+1)/n
		var u:=Vector3(cos(a),0,sin(a));var v:=Vector3(cos(c),0,sin(c))
		var y:=2.30 if i%2==0 else .58;var yy:=2.30 if i%2!=0 else .58
		var base_a:=at+(u*2.3-Vector3.UP*1.2)*scale_;var base_b:=at+(v*2.3-Vector3.UP*1.2)*scale_
		var cap_a:=at+(u*(2.6+y*.22)+Vector3.UP*y)*scale_;var cap_b:=at+(v*(2.6+yy*.22)+Vector3.UP*yy)*scale_
		b.quad(base_a,base_b,cap_b,cap_a,GOLD,u+v)
		b.quad(base_a-u*.16*scale_,cap_a-u*.16*scale_,cap_b-v*.16*scale_,base_b-v*.16*scale_,BRASS,-u-v)
		b.quad(cap_a,cap_b,cap_b-v*.16*scale_,cap_a-u*.16*scale_,SUN,Vector3.UP)
		if i%2==0:b.rod(cap_a,cap_a+Vector3.UP*.49*scale_,.28*scale_,tip,7,.08*scale_)
		b.rod(base_a,base_b,.21*scale_,SUN,8)

static func fitting(g,row:Array)->MeshInstance3D:
	var k=Brush.new();var tag:String=row[2];var joint:=Vector3(0,2.2,0)
	match tag:
		"lever":
			k.rod(Vector3(0,-.8,-.5),Vector3(0,-.8,.6),1.8,CREAM,14)
			k.rod(Vector3(0,-.65,.65),Vector3(3.2,.1,.65),.55,CHROME,10)
			k.rod(Vector3(2.45,-.05,.65),Vector3(4.3,.38,.65),.83,GOLD,9,.61)
			joint=Vector3(0,.98,0)
		"tap":
			lathe(k,[Vector2(0,-2.4),Vector2(1.43,-2.4),Vector2(1.7,-1.78),Vector2(.91,-.79),Vector2(.86,1.22),Vector2(0,1.22)],[GOLD,CHROME,CREAM,BRASS,SUN])
			for i in 4:
				var d:=Vector3(cos(TAU*i/4.+.29),0,sin(TAU*i/4.+.29))
				k.rod(Vector3.UP*.56,Vector3.UP*.56+d*2.9,.42,CHROME,9)
				k.rod(Vector3.UP*.56+d*2.3,Vector3.UP*.56+d*3.4,.75,CREAM,10,.41)
			joint=Vector3(0,1.21,0)
		"rail":
			tubing(k,[Vector3(-3.75,1.5,-.9),Vector3(-3.75,.5,.45),Vector3(-3.17,-1.19,1.04),Vector3(3.17,-1.19,1.04),Vector3(3.75,.5,.45),Vector3(3.75,1.5,-.9)],.47,GOLD)
			k.rod(Vector3(-3.75,1.44,-.91),Vector3(3.75,1.44,-.91),.43,CHROME,10)
			joint=Vector3(0,1.81,-.91)
		"rose":
			lathe(k,[Vector2(0,-1.65),Vector2(2.16,-1.65),Vector2(2.85,-.94),Vector2(2.6,-.13),Vector2(1.1,1.25),Vector2(.53,1.75),Vector2(0,1.75)],[BRASS,CHROME,CREAM,GOLD,CHROME,BRASS],Vector3.ZERO,1.1,1.,16)
			for j in 8:
				var p:=Vector3(1.45*cos(TAU*j/8),-1.65,1.45*sin(TAU*j/8))
				k.rod(p,p+Vector3.DOWN*.22,.23,DARK,7)
			joint=Vector3(0,1.74,0)
		"wheel":
			circle(k,Vector3.ZERO,2.72,2.72,.52,PEACOCK)
			for j in 5:
				var p:=Vector3(2.72*cos(TAU*j/5.-PI*.5),2.72*sin(TAU*j/5.-PI*.5),0)
				k.rod(Vector3.ZERO,p,.32,CREAM,8)
			k.rod(Vector3.FORWARD*.63,Vector3.BACK*.71,.82,GOLD,10)
			joint=Vector3(0,2.79,0)
		"spout":
			tubing(k,[Vector3(-2.7,-1.8,0),Vector3(-2.7,.3,0),Vector3(-1.92,1.59,0),Vector3(-.8,2.14,0),Vector3(.81,2.14,0),Vector3(1.99,1.62,0),Vector3(2.69,.39,0),Vector3(2.7,-.66,0)],.63,CHROME)
			k.rod(Vector3(2.7,-.65,0),Vector3(2.7,-1.13,0),.83,GOLD,10)
			k.rod(Vector3(-2.7,-1.73,0),Vector3(-2.7,-2.34,0),.85,CREAM,10,1.06)
			joint=Vector3(0,2.71,0)
		"bell","royal","mouth":
			var r:=1.24 if tag=="royal" else 1.
			lathe(k,[Vector2(.12,1.86),Vector2(.59,1.88),Vector2(1.3,1.33),Vector2(1.59,.47),Vector2(1.8,-.73),Vector2(2.6,-1.73),Vector2(2.61,-2.01),Vector2(2.27,-2.04),Vector2(.54,1.41),Vector2(0,1.43)],[SUN,BRASS,VELVET if tag=="royal" else CHROME,GOLD,VELVET if tag=="royal" else BRASS,SUN,GOLD,PLUM,BRASS],Vector3.ZERO,r,1.,16)
			k.rod(Vector3(0,1.4,0),Vector3(0,-2.03,0),.19,BRASS,8)
			k.rod(Vector3(0,-1.94,0),Vector3(0,-2.91,0),.58,RED if tag=="royal" else CREAM,10,.30)
			joint=Vector3(0,1.87,0)
		_:
			crown(k,Vector3.ZERO,1.,RED)
			k.rod(Vector3(-2.35,-.68,0),Vector3(2.35,-.68,0),.42,CREAM,8)
			joint=Vector3(0,-.69,0)
	var m:=bake(g,k,row[0],"fixture",row[1])
	# Wall-fed plumbing is supported by the continuous ceiling. Different
	# anchor forms pick up different hang points, not invisible proxy tops.
	var p:Vector3=row[1]+joint;var up:=Vector3(p.x,ROOF,p.z);var rig=Brush.new()
	rig.rod(p-Vector3.UP*.09,up,.28,CHROME,8)
	rig.rod(p+Vector3.UP*.13,p+Vector3.UP*.85,.44,BRASS,9)
	rig.rod(up-Vector3.UP*.82,up,.79,GOLD,11)
	bake(g,rig,row[0]+"Mount","break_floor")
	return m

static func palace(g):
	var k=Brush.new();var ribs=Brush.new();var prev:Array[Vector3]=[]
	for j in PLAN.size():
		var s:Array=PLAN[j];var z:float=s[0];var l:float=s[1];var r:float=s[2];var w:=r-l
		var section:Array[Vector3]=[Vector3(l,FLOOR,z),Vector3(l,2,z),Vector3(l,22,z),Vector3(l,37,z),Vector3(l+5.5,48,z),Vector3(l+13,ROOF,z),Vector3(r-13,ROOF,z),Vector3(r-5.5,48,z),Vector3(r,37,z),Vector3(r,22,z),Vector3(r,2,z),Vector3(r,FLOOR,z)]
		if j>0:
			var past:Array=PLAN[j-1];var pl:float=past[1];var pr:float=past[2];var pz:float=past[0]
			var colors:Array = [GREEN,TILE,CREAM,TILE,DARK,PLUM,DARK,TILE,CREAM,TILE,GREEN] if j<5 else [PLUM,CREAM,RED,PLUM,DARK,DARK,DARK,PLUM,RED,CREAM,PLUM]
			for h in section.size()-1:k.quad(prev[h],prev[h+1],section[h+1],section[h],colors[h],Vector3((l+r)*.5,4,z)-(section[h]+section[h+1])*.5)
			var cuts:=[0.,.165,.18,.455,.468,.532,.545,.82,.835,1.]
			var tints:=[TILE,GOLD,CREAM,BRASS,VELVET,BRASS,CREAM,GOLD,TILE]
			for h in cuts.size()-1:
				var a:float=cuts[h];var b:float=cuts[h+1]
				var c:Color=tints[h]
				k.quad(Vector3(pl+(pr-pl)*a,FLOOR,pz),Vector3(pl+(pr-pl)*b,FLOOR,pz),Vector3(l+w*b,FLOOR,z),Vector3(l+w*a,FLOOR,z),c.darkened(.145 if j%2 else .10),Vector3.UP)
		if j==0 or j==PLAN.size()-1:
			var center:=Vector3((r+l)*.5,FLOOR,z)
			for h in section.size()-1:k.tri(center,section[h],section[h+1],TILE if j==0 else DARK,Vector3.FORWARD if j==0 else Vector3.BACK)
		if j in [2,3,5,6,7,8,9,10]:
			# Each cornice is physically stitched into the wall at this slice.
			for side in [0,1]:
				var edge:float=r if side else l;var toward:float=-1. if side else 1.
				var foot:=Vector3(edge+toward*2.,FLOOR,z)
				ribs.rod(foot,foot+Vector3.UP*3.1,2.10,PLUM,10)
				ribs.rod(foot+Vector3.UP*3.1,foot+Vector3.UP*53.4,1.44,CREAM,12,1.12)
				ribs.rod(foot+Vector3.UP*53.4,foot+Vector3.UP*54.4,2.04,GOLD,12)
				var p:=foot+Vector3.UP*54.4;var q:=Vector3(edge+toward*6.,49.,z)
				ribs.rod(p,q,1.1,BRASS,8)
				ribs.rod(q,Vector3(edge+toward*13.8,ROOF-.22,z),.8,GOLD,8)
			ribs.rod(Vector3(l+13.8,ROOF-.22,z),Vector3(r-13.8,ROOF-.22,z),.68,GOLD,8)
		prev=section
	bake(g,k,"RoyalVaultEnvelope","break_floor");bake(g,ribs,"CeramicVaultRibs","break_floor")
	var foundation=Brush.new()
	foundation.block(Vector3(0,(FLOOR-.99)*.5,3.),Vector3(18.3,-.98-FLOOR,12.8),GREEN)
	bake(g,foundation,"VestibulePlinth","break_floor")
	# Graduated pipe organ on the end wall. Tubes are grounded in a stepped
	# wind chest: their black mouths are actual hollows, not painted boxes.
	var organ=Brush.new()
	for side:float in [-1.,1.]:
		var base:=Vector3(72.+side*28.,FLOOR,-263.)
		organ.block(base+Vector3.UP*2.5,Vector3(41.,5.,11.),PLUM)
		for j in 7:
			var pos:=base+Vector3(side*(float(j)-3.)*5.3,5.,0)
			var h:=19.+float(j)*4.5
			lathe(organ,[Vector2(2.06,0),Vector2(2.06,2.1),Vector2(1.7,2.55),Vector2(1.7,h-.83),Vector2(2.02,h-.52),Vector2(2.02,h),Vector2(1.52,h),Vector2(1.52,h-3.05),Vector2(0,h-3.05)],[GOLD,BRASS,CHROME,GOLD,SUN,CREAM,DARK,INK],pos,1.,1.,10)
	bake(g,organ,"PipeOrganChoir","break_floor")
	# The color-and-shape memory of the first public bathroom: tiled walls
	# with freestanding washbasins, built out of bowls rather than blocks.
	var tubs=Brush.new()
	for j in 3:
		var pos:=Vector3(25.+j*6.,FLOOR,-13.-j*20.)
		lathe(tubs,[Vector2(2.35,0),Vector2(2.31,1.1),Vector2(1.47,1.75),Vector2(1.44,6.15),Vector2(2.3,7.0),Vector2(4.68,7.77),Vector2(5.13,9.89),Vector2(4.45,9.9),Vector2(2.8,8.2),Vector2(0,8.07)],[CREAM,GOLD,TILE,CREAM,TILE,CREAM,CREAM,TILE,DARK],pos,1.27,.95)
		var tap:=pos+Vector3(4.,8.95,0)
		tubing(tubs,[tap,tap+Vector3(0,3,0),tap+Vector3(-1.2,4.,0),tap+Vector3(-3.1,4.,0),tap+Vector3(-3.1,3.18,0)],.37,CHROME)
	bake(g,tubs,"PearlyVestibuleBasins","break_floor")
	glasswork(g)

static func throne(g):
	var k=Brush.new();var p:Vector3=g.goal;var foot:=Vector3(p.x,FLOOR,p.z)
	# A real, enormous high-tank WC is the throne. Seat center is kept open
	# except for a shallow padded inner dais below the secured roll.
	lathe(k,[Vector2(0,0),Vector2(8.7,0),Vector2(8.4,1.6),Vector2(6.4,2.3),Vector2(4.4,4.2),Vector2(4.3,9.1),Vector2(7.7,10.6),Vector2(9.1,15.4),Vector2(11.8,20.4),Vector2(12.2,22.7),Vector2(11.9,23.05),Vector2(9.53,23.05),Vector2(8.18,20.15),Vector2(4.7,18.2),Vector2(0,18.18)],[PLUM,BRASS,CREAM,TILE,CREAM,TILE,CREAM,CREAM,GOLD,CREAM,GOLD,CREAM,TILE,TILE],foot+Vector3.FORWARD*3.8,1.06,.94,32)
	# Fixed base and golden seat lip have a full side profile.
	lathe(k,[Vector2(0,18.17),Vector2(4.36,18.17),Vector2(4.25,24.55),Vector2(4.9,24.60),Vector2(4.9,24.82),Vector2(0,24.82)],[BRASS,BRASS,VELVET,GOLD,VELVET],foot+Vector3.FORWARD*2.3,1.,1.,24)
	var altar:=foot+Vector3.UP*24.82
	var holder:=altar+Vector3(3.30,0.,-.35)
	tubing(k,[holder,holder+Vector3(0,2.95,0),holder+Vector3(-.57,3.94,0),holder+Vector3(-2.34,4.10,0)],.21,BRASS)
	# The cistern is actually supported by paired supply pipes and a drain
	# chase, not hung over the departure route. A real tall ceramic crown.
	var back:=foot+Vector3(0,0,-20.0)
	for x:float in [-7.2,7.2]:
		var a:=back+Vector3(x,0,0)
		k.rod(a,a+Vector3.UP*4.1,2.27,BRASS,12)
		k.rod(a+Vector3.UP*4.1,a+Vector3.UP*31.,1.5,CREAM,12)
		k.rod(a+Vector3.UP*14.7,a+Vector3.UP*15.8,1.74,GOLD,12)
		tubing(k,[a+Vector3.UP*11.2,a+Vector3(0,9.5,3.5),foot+Vector3(x*.46,9.5,-5.6)],.88,GREEN)
	lathe(k,[Vector2(0,30.6),Vector2(8.5,30.6),Vector2(9.7,32.),Vector2(10.3,36.),Vector2(10.65,46.),Vector2(11.3,47.),Vector2(11.45,47.65),Vector2(10.7,48.),Vector2(0,48.)],[CREAM,GOLD,TILE,CREAM,GOLD,BRASS,SUN,TILE],back,1.52,.58,24)
	crown(k,back+Vector3.UP*51.08,2.6,RED)
	bake(g,k,"CrownedCisternAndSeat","break_floor")
	# Three inset flush-button escutcheons become bright stage by stage.
	for i in 3:
		var z_offset:float=6.06 if i==1 else 5.81
		var at:=back+Vector3((i-1)*4.35,39.7,z_offset)
		var medal=Brush.new();var verts:=[Vector3(-1.63,0,0),Vector3(0,2.21,0),Vector3(1.63,0,0),Vector3(0,-1.8,0)]
		for j in 4:
			medal.tri(at+Vector3.BACK*.46,at+verts[j],at+verts[(j+1)%4],SUN if j<2 else GOLD,Vector3.BACK)
			medal.rod(at+verts[j],at+verts[(j+1)%4],.18,BRASS,7)
		medal.rod(at-Vector3.BACK*.6,at+Vector3.BACK*.08,.79,BRASS,8)
		g.seals.append(bake(g,medal,"FlushSeal%d"%(i+1),"break_floor"))


# Opaque enamel "glass": each colored pane is in the same solid surface,
# fixed to its masonry bay. Readable cold/rose/gold bands even on a dark phone.
static func glasswork(g):
	var k=Brush.new()
	for i in range(1,PLAN.size()):
		var a:Array=PLAN[i-1];var b:Array=PLAN[i]
		for edge in [1,2]:
			var p:=Vector3(a[edge],0,a[0]);var q:=Vector3(b[edge],0,b[0]);var axis:=p.direction_to(q)
			var inward:=Vector3(-axis.z,0,axis.x)*(1. if edge==1 else -1.)
			var c:Vector3=p.lerp(q,.5)+inward*.10
			var w:=minf(p.distance_to(q)*.31,10.2)
			var base:float=4.;var shoulder:float=22.9;var top:float=31.5
			var bottom1:=c-axis*w+Vector3.UP*base;var bottom2:=c+axis*w+Vector3.UP*base
			var left:=c-axis*w+Vector3.UP*shoulder;var right:=c+axis*w+Vector3.UP*shoulder;var peak:=c+Vector3.UP*top
			var spine:=c+Vector3.UP*16.8
			var panes:=[bottom1,bottom2,right,c+axis*w*.65+Vector3.UP*(top-2.6),peak,c-axis*w*.65+Vector3.UP*(top-2.6),left]
			var colors:=[PEACOCK,TILE,PLUM,RED,GREEN,TILE,DARK]
			for j in panes.size():k.tri(spine,panes[j],panes[(j+1)%panes.size()],colors[(j+i*(edge%2))%colors.size()],inward)
			# Real half-round mullions and bullnose sill; pane points share
			# endpoints with actual wall so the setting isn't a floating decal.
			for j in panes.size():k.rod(panes[j],panes[(j+1)%panes.size()],.51,BRASS,8)
			for j in [0,1,3,4,5]:k.rod(spine,panes[j],.21,GOLD,7)
			k.rod(spine-inward*.48,spine+inward*.43,.91,SUN,10)
			k.rod(bottom1-axis*.7,bottom2+axis*.7,.66,CREAM,8)
	# A concentric rose mosaic faces the whole horseshoe aisle. The tile
	# behind it seals the back: this is not a hole through the level.
	var center:=Vector3(72,24.7,PLAN[-1][0]+.11)
	var n:=32
	for i in n:
		var a:=TAU*i/n;var b:=TAU*(i+1)/n
		var u:=Vector3(cos(a),sin(a),0);var v:=Vector3(cos(b),sin(b),0)
		for j in 4:
			var rad:float=[0.,6.3,11.3,16.6,21.8][j];var rr:float=[0.,6.3,11.3,16.6,21.8][j+1]
			var col:Color=([CREAM,BRASS,TILE,DARK] if i%3==0 else [SUN,GREEN,PLUM,PEACOCK])[j]
			k.quad(center+u*rad,center+v*rad,center+v*rr,center+u*rr,col,Vector3.BACK)
			if j in [1,3]:k.rod(center+u*rr,center+v*rr,.44 if j==3 else .29,GOLD,8)
		if i%2==0:k.rod(center+u*6.3,center+u*21.8,.23,BRASS,7)
	# A throne motif (three-lobed coronet) on the center of the window.
	var pts:=[Vector3(-9,-3,.48),Vector3(-10,4,.48),Vector3(-5,1.8,.48),Vector3(0,7,.48),Vector3(5,1.8,.48),Vector3(10,4,.48),Vector3(9,-3,.48)]
	var base:=center+Vector3(0,-2.,.46)
	for i in pts.size():
		var p:Vector3=center+pts[i];var q:Vector3=center+pts[(i+1)%pts.size()]
		k.tri(base,p,q,VELVET if i%2==0 else PLUM,Vector3.BACK);k.rod(p,q,.48,SUN,8)
	bake(g,k,"EnamelWindowsAndRose","break_floor")
