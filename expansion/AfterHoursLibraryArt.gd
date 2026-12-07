extends RefCounted
## A closed walnut and celadon reading room. Books are grouped into contiguous
## runs by casing, not hundreds of MeshInstances. Collision is created from
## the same geometry; the holes in handles and lamp harps really are holes.
const Ink:=preload("res://expansion/PinMuseumScenery.gd")
const PARCH:=Color("#f4e8ba")
const JADE:=Color("#71b7a1")
const ENAMEL:=Color("#287969")
const BRASS:=Color("#cb9851")
const GOLD:=Color("#f4bb59")
const OAK:=Color("#a97d57")
const WALNUT:=Color("#765444")
const WALL:=Color("#d2c3a8")
const INK:=Color("#514c52")
const RED:=Color("#bb6d64")
const UP:=Vector3.UP
const EAST:=Vector3.RIGHT
const Z:=Vector3.BACK
const CENTER:=Vector3(25,-22,-42)
const PAINT:=[Color("#81748c"),Color("#bb8070"),Color("#668f83"),Color("#a28367"),Color("#758da1"),Color("#a49469")]
static func solid(m:MeshInstance3D,label:String,kind:="fixture")->MeshInstance3D:
	var body:=StaticBody3D.new();body.name=label;body.add_to_group(kind);m.add_child(body)
	var c:=CollisionShape3D.new();var shape:=m.mesh.create_trimesh_shape()
	shape.backface_collision=true;c.shape=shape;body.add_child(c)
	return m
static func ellipse(k,center:Vector3,a:Vector3,b:Vector3,r:float,col:Color,n:=12):
	for j in n:
		var u:=TAU*j/n;var v:=TAU*(j+1)/n
		k.rod(center+a*cos(u)+b*sin(u),center+a*cos(v)+b*sin(v),r,col,7)
static func station(g,r:Array)->MeshInstance3D:
	var k:=Ink.new()
	# Keep the catches lighter than the walnut behind them. Only equipment
	# takes this pale brass and milk-glass trim; ungrabbable background
	# ornament never masquerades as a route marker.
	var brass:=Color("#f1d69c")
	var milk:=Color("#d2f2df")
	var jade:=Color("#70b6a3")
	match r[3]:
		"lamp":
			# An oversize banker's lamp with glazeware, ivory underside and a
			# pierced brass harp. The center has a real optical hit surface.
			var shade:=Vector3(0,.35,0)
			for i in 9:
				var t:float=PI*i/9.;var u:float=PI*(i+1)/9.
				var s:=Vector3(0,sin(t)*1.9,-cos(t)*1.75);var e:=Vector3(0,sin(u)*1.9,-cos(u)*1.75)
				k.quad(shade+s-EAST*3.55,shade+s+EAST*3.55,shade+e+EAST*3.55,shade+e-EAST*3.55,milk if i in [3,4] else jade,s+e)
				k.tri(shade-EAST*3.55,shade+s-EAST*3.55,shade+e-EAST*3.55,brass,-EAST)
				k.tri(shade+EAST*3.55,shade+s+EAST*3.55,shade+e+EAST*3.55,brass,EAST)
			k.block(Vector3(0,.32,0),Vector3(6.85,.25,3.42),PARCH)
			ellipse(k,Vector3(0,.15,0),EAST*4.34,UP*2.65,.36,brass,16)
			for x:float in [-3.8,3.8]:k.rod(Vector3(x,-.1,0),Vector3(x,.85,0),.43,brass,8)
		"ladder":
			for x:float in [-3.15,3.15]:
				k.rod(Vector3(x,-2.8,1.1),Vector3(x,4.3,-1.3),.47,OAK,8)
				k.rod(Vector3(x-.40,3.5,-1.42),Vector3(x+.40,3.5,-1.42),.88,INK,10)
			for j in 4:
				var p:Vector3=Vector3(0,-2.2+1.72*j,.85-.54*j)
				k.rod(p-EAST*3.4,p+EAST*3.4,.44,milk if j==1 else brass,8)
		"handle","fork":
			var p:=Vector3(0,-.5,0)
			for side:float in [-1,1]:
				k.rod(p+EAST*side*4.45+UP*1.72,p+EAST*side*3.45-UP*.35,.53,brass,8)
				k.rod(p+EAST*side*4.45+UP*1.72,p+EAST*side*4.45+UP*2.2,.59,milk,8)
			k.rod(p-EAST*3.55-UP*.35,p+EAST*3.55-UP*.35,.75,GOLD if r[3]=="fork" else milk,12)
		"press","stamp":
			var c:=GOLD if r[3]=="stamp" else milk
			k.rod(UP*-2.3,UP*1.3,1.07,INK,10)
			for j in 5:k.rod(UP*(-1.95+.60*j),UP*(-1.69+.60*j),1.36,brass,10)
			k.rod(Vector3(-4.65,.5,0),Vector3(4.65,.5,0),.48,brass,10)
			for x:float in [-4.2,4.2]:
				k.rod(Vector3(x-.54,.5,0),Vector3(x+.54,.5,0),.86,c,9)
			if r[3]=="stamp":
				for x:float in [-2.7,2.7]:
					k.rod(EAST*(x-.44)+UP*.5,EAST*(x+.44)+UP*.5,.58,PARCH,10)
				k.rod(UP*1.1,UP*2.24,.78,WALNUT,10,1.63)
				k.rod(UP*2.24,UP*2.63,1.63,GOLD,10)
				k.block(UP*-2.25,Vector3(6.3,.78,2.95),GOLD)
			else:k.block(UP*-1.99,Vector3(5.8,.75,3.1),OAK)
		"book":
			# Two leaves meet at a real central spine, not a painted cuboid.
			for side:float in [-1,1]:
				var b:=Basis(Z,-side*.25)
				k.block(Vector3(side*2.27,.11,0),Vector3(4.65,1.25,3.65),PARCH,b)
				k.block(Vector3(side*2.27,-.59,0),Vector3(4.82,.20,3.92),RED,b)
			k.rod(-Z*2.12,Z*2.12,.44,brass,9)
		"spindle":
			k.rod(-EAST*4.8,EAST*4.8,.53,brass,12)
			for x:float in [-3.9,3.9,0]:
				k.rod(EAST*(x-.72),EAST*x,.68,jade,10,1.31)
				k.rod(EAST*x,EAST*(x+.72),1.31,milk,10,.68)
		"roller":
			k.rod(-EAST*4.75,EAST*4.75,.69,INK,10)
			for j in 5:
				var x:float=-3.65+1.55*j
				k.rod(EAST*x,EAST*(x+.83),1.49,GOLD if j%2==0 else OAK,12)
	var obj:MeshInstance3D=k.flush(g,r[0]);obj.position=r[1]
	return solid(obj,"GripSurface")
static func sorter(g):
	var k:=Ink.new()
	var half:Vector2=g.HALF_SLOT
	var base:Vector3=g.SLOT
	for s:float in [-1,1]:
		var side:=base+Z*s*(half.x+1.55)
		k.block(side,Vector3(4.4,half.y*2.+4.,3.1),WALNUT)
		k.block(side+Vector3(2.28,0,0),Vector3(.28,half.y*2.+4.,1.6),BRASS)
	for sy:float in [-1,1]:
		var p:=base+UP*sy*(half.y+1.05)
		k.block(p,Vector3(5.3,2.1,half.x*2.+6.1),OAK)
		k.block(p+EAST*2.69,Vector3(.16,1.55,half.x*2.+4.8),BRASS)
	# Short, inclined brass "feed rollers" form the visible lower lip.
	for j in 5:
		var p:=base+Vector3(6.-j*2.2,-half.y-2.38-j*.35,0)
		k.rod(p-Z*8.2,p+Z*8.2,.61,BRASS,9)
	var top:=base+UP*(half.y+3.65)
	# An actual pair of roof stays carries the sorter at the outside of
	# the slot. Nothing crosses the aperture, even with the jaws open.
	for side:float in [-1,1]:
		var socket:=base+Z*side*(half.x+1.54)+UP*(half.y+1.9)
		var over:=Vector3(socket.x,91.,socket.z)
		k.rod(socket,over,.34,WALNUT,8)
		k.rod(over,Vector3(CENTER.x,122.85,CENTER.z),.31,OAK,8)
		var cheek:=top+EAST*side*1.98
		k.rod(cheek-UP*1.2,cheek+UP*1.7,.34,INK,8)
		k.rod(cheek+UP*1.7,top+EAST*side*1.52+UP*1.7,.29,BRASS,8)
	# small spindle and old-fashioned date dial to animate with the gate
	g.date_wheel=Node3D.new();g.date_wheel.name="IndexingDateDrum";g.add_child(g.date_wheel);g.date_wheel.position=top+UP*1.7
	var w:=Ink.new()
	w.rod(-EAST*1.8,EAST*1.8,2.08,INK,10)
	for i in 10:
		var a:=i*TAU/10.;var b:=a+.05
		var q:=Vector3(0,cos(a)*2.11,sin(a)*2.11);var t:=Vector3(0,cos(b)*2.11,sin(b)*2.11)
		w.quad(q-EAST*1.7,q+EAST*1.7,t+EAST*1.7,t-EAST*1.7,GOLD,q)
	solid(w.flush(g.date_wheel,"BrassDateWheel"),"DateDrumSolid")
	var face:=Ink.label(g,base+Vector3(2.83,half.y+1.02,0),"BOOK RETURN",.032,PARCH,PI*.5)
	face.outline_size=3
	g.receipt=Ink.label(g,base+Vector3(-2.77,half.y+1.02,0),"FILED  ✓",.039,PARCH,-PI*.5)
	g.receipt.hide()
	for s:float in [-1,1]:
		var j:=Ink.new()
		var p:=Z*s*.1
		j.block(p,Vector3(1.1,half.y*2.,half.x),ENAMEL)
		j.block(p+EAST*.62,Vector3(.15,.8,half.x*.88),GOLD)
		j.block(p+EAST*.65+UP*1.2,Vector3(.15,.3,half.x*.88),JADE)
		var n:MeshInstance3D=solid(j.flush(g,"SortJawL" if s<0 else "SortJawR"),"SorterJaw")
		g.jaws.append(n)
	solid(k.flush(g,"BookReturnCasing"),"ReturnCase")
	g.set_slot(0.)
static func outline(theta:float)->Vector3:
	var swell:=1.+.036*cos(3*theta)-.041*sin(2*theta)
	return CENTER+Vector3(141.*cos(theta)*swell,0,117.*sin(theta)*swell)
static func decorate(g):
	var k:=Ink.new()
	# Double-height pierced galleries and continuous reading-room drum: the
	# roof curves up to a glazed lantern, and the perimeter never opens to void.
	var roof_center:=Vector3(CENTER.x,123.,CENTER.z)
	for i in 48:
		var a:float=TAU*i/48.;var b:float=TAU*(i+1)/48.
		var p:=outline(a);var q:=outline(b);var mid:=(p+q)*.5
		var inward:Vector3=(CENTER-mid).normalized()
		k.tri(CENTER,p,q,Color("#b69c7e") if i%4 else Color("#baa084"),UP)
		for band:Array in [[0.,3.2,OAK],[3.2,95.,WALL],[95.,101.,Color("#97b4a6")],[101.,112.,Color("#c6c5ac")]]:
			k.quad(p+UP*band[0],q+UP*band[0],q+UP*band[1],p+UP*band[1],band[2],inward)
		var rim1:=p+UP*112.;var rim2:=q+UP*112.
		var high1:Vector3=roof_center.lerp(rim1,.32);var high2:Vector3=roof_center.lerp(rim2,.32)
		k.quad(rim1,rim2,high2,high1,Color("#b5bea8") if (i/3)%2 else Color("#c8d0b7"),Vector3.DOWN)
		k.tri(high1,high2,roof_center,Color("#c1d8ce"),Vector3.DOWN)
		if i%4==0:k.rod(rim1,roof_center,.53,OAK,7)
		if i%2==0:
			var tangent:=p.direction_to(q)
			var glass:=mid+UP*88.4+inward*.55
			var rx:=p.distance_to(q)*.43;var ry:=7.7
			var bottom:=glass-UP*5.0
			k.quad(bottom-tangent*rx,bottom+tangent*rx,glass+tangent*rx,glass-tangent*rx,Color("#8ba7ae"),inward)
			for arc in 9:
				var t:float=PI*arc/9.;var u:float=PI*(arc+1)/9.
				var va:=glass+tangent*(rx*cos(t))+UP*(ry*sin(t));var vb:=glass+tangent*(rx*cos(u))+UP*(ry*sin(u))
				k.tri(glass,va,vb,Color("#9cb6bd"),inward)
				k.rod(va+inward*.13,vb+inward*.13,.31,OAK,6)
			k.rod(bottom+inward*.13,glass+UP*ry+inward*.13,.21,WALL,6)
			k.rod(glass-tangent*rx+inward*.13,glass+tangent*rx+inward*.13,.23,WALL,6)
		# Real wraparound balconies, placed against the wall so neither high
		# nor low swinging lines disappear behind a floor. Shelf fronts are
		# five colours, large grouped spines not noisy texture flecks.
		for floor_i in 3:
			var y:float=6.+floor_i*29.0
			var inner_p:=p+(CENTER-p).normalized()*(11.8+floor_i*1.4)
			var inner_q:=q+(CENTER-q).normalized()*(11.8+floor_i*1.4)
			k.quad(p+UP*y,q+UP*y,inner_q+UP*y,inner_p+UP*y,OAK,UP)
			k.quad(inner_p+UP*y,inner_q+UP*y,inner_q+UP*(y-1.6),inner_p+UP*(y-1.6),WALNUT,inward)
			k.quad(p+UP*(y-1.6),q+UP*(y-1.6),inner_q+UP*(y-1.6),inner_p+UP*(y-1.6),WALL,Vector3.DOWN)
			k.rod(inner_p+UP*y,inner_p+UP*(y+3.1),.32,WALNUT,7)
			k.rod(inner_p+UP*(y+3.1),inner_q+UP*(y+3.1),.39,BRASS,7)
			var dir:Vector3=p.direction_to(q);var basis:=Basis(UP,atan2(-dir.z,dir.x))
			var width:=p.distance_to(q)
			for shelf in 2:
				var base:=mid+UP*(y+1.7+shelf*6.7)+inward*1.40
				k.block(base,Vector3(width*.93,.67,2.75),WALNUT,basis)
				for part in 5:
					var t:float=(part-2)*width*.15
					var top_h:float=3.0+float(posmod(i*5+part*7+shelf+floor_i*3,9))*.29
					var spine:=base+dir*t+UP*(.34+top_h*.5)
					k.block(spine,Vector3(width*.141,top_h,1.80),PAINT[posmod(i+part+floor_i+shelf*3,PAINT.size())],basis)
					if part in [1,4]:k.block(spine+inward*.93+UP*(top_h*.22),Vector3(width*.095,.27,.12),PARCH,basis)
		if i%4==1:
			var col:=mid+inward*3.4
			k.rod(col,col+UP*109.,1.13,OAK,10,1.02)
	# Tiled compass and curved central stairs: past levels are physically
	# visible below the upper lap rather than abstract suspended rows.
	k.disc(CENTER+UP*.06,35.,27.,.12,Color("#a8b8a1"),OAK,32)
	k.ring(CENTER+UP*.09,34.,26.,1.35,PARCH,32)
	for j in 25:
		var a:float=-2.30+j*.107;var b:float=a+.107;var h:=.09+j*.55
		var u:=Vector3(cos(a),0,sin(a));var v:=Vector3(cos(b),0,sin(b))
		var lo:=CENTER+u*26.;var hi:=CENTER+u*32.;var nlo:=CENTER+v*26.;var nhi:=CENTER+v*32.
		k.quad(lo+UP*h,hi+UP*h,nhi+UP*h,nlo+UP*h,OAK,UP)
		k.quad(lo+UP*h,lo,hi,hi+UP*h,WALNUT,-v)
		k.quad(nlo+UP*h,nlo,lo,lo+UP*h,WALNUT,-u)
	# Reading desks with jade shades on green insets in the central well.
	for j in 5:
		var a:float=j*TAU/5.+.28;var loc:=CENTER+Vector3(cos(a)*16.,.08,sin(a)*14.)
		var ba:=Basis(UP,-a)
		k.block(loc+UP*2.6,Vector3(6.4,.66,3.1),OAK,ba)
		for xx:float in [-2.45,2.45]:
			for zz:float in [-1,1]:k.rod(loc+ba*Vector3(xx,.1,zz),loc+ba*Vector3(xx,2.6,zz),.28,WALNUT,7)
		k.rod(loc+UP*2.92,loc+UP*4.45,.19,BRASS,8)
		k.rod(loc+UP*4.45-ba.x,loc+UP*4.45+ba.x,.55,ENAMEL,8)
	# Mount each object to the high, radial overhead lattice. These fine
	# supports stop at the item's top; they don't hang across the flight.
	for row:Array in g.ENTRY+g.OUTER+g.SORTER+[g.BYPASS]+g.ARCHIVE:
		var p:Vector3=row[1]
		# Wire the actual bracket, not a generic point above an empty
		# handle or the hollow center of a ladder. Thin mounting joints
		# remain at the back of the same equipment.
		var at:=p+UP*2.67
		match row[3]:
			"ladder":at=p+Vector3(3.15,4.14,-1.23)
			"handle","fork":at=p+Vector3(4.45,1.62,0)
			"book":at=p+Vector3(0,.32,-1.71)
			"press":at=p+Vector3(0,1.20,0)
			"stamp":at=p+Vector3(0,2.50,0)
			"spindle":at=p+Vector3(0,1.20,0)
			"roller":at=p+Vector3(-3.18,1.36,0)
		var head:=Vector3(at.x,91.,at.z)
		k.rod(at,head,.10,WALNUT,6)
		k.rod(head,roof_center,.15,OAK,6)
	# One common, flanged roof socket, physically touching the lantern.
	k.rod(roof_center-UP*1.18,roof_center+UP*.04,1.47,BRASS,12,.95)
	solid(k.flush(g,"ThreeReadingGalleries"),"ReadingRoomSurfaces")
static func roof_desk(g):
	var k:=Ink.new();var top:Vector3=g.PAPER-UP*4.3
	# The return lectern is high but visibly built from the archive floor.
	# Both front corners are rounded to avoid catching the player's roll.
	k.rod(top-UP*1.1,top,3.52,ENAMEL,16,3.89)
	k.rod(top-UP*3.1,top-UP*1.1,2.35,OAK,16,3.5)
	var steps:=Ink.new()
	# A curved oak bridge exits BEHIND the return and meets the top gallery.
	var center:Vector3=top+EAST*19.-Z*42.
	var a:Vector3=top+EAST*3.41;var end:Vector3=Vector3(52.,54.,-150.)
	for j in 12:
		var t:=j/12.;var u:=(j+1.)/12.
		var p:=a.lerp(center,t).lerp(center.lerp(end,t),t)
		var q:=a.lerp(center,u).lerp(center.lerp(end,u),u)
		var side:=p.direction_to(q).cross(UP).normalized()*3.9
		steps.quad(p-side,p+side,q+side,q-side,OAK,UP)
		steps.quad(p+side,q+side,q+side-UP*1.2,p+side-UP*1.2,WALNUT,side)
		steps.quad(p-side,q-side,q-side-UP*1.2,p-side-UP*1.2,WALNUT,-side)
		steps.quad(p-side-UP*1.2,p+side-UP*1.2,q+side-UP*1.2,q-side-UP*1.2,WALNUT,-UP)
		if j>=1:
			for s:float in [-1,1]:
				steps.rod(p+side*s,p+side*s+UP*2.25,.21,WALNUT,6)
				steps.rod(p+side*s+UP*2.25,q+side*s+UP*2.25,.24,BRASS,7)
	# Green copper roof and a large visible book slot on the far bank.
	var office:=Vector3(50.,54.,-132.)
	var width:=14.0
	# The archive counter previously stood several metres above its
	# gallery. A pile-supported bay receives both the bridge AND office.
	var bay:=Vector3(50.,53.48,-140.)
	steps.block(bay,Vector3(19.6,1.10,25.8),OAK)
	for xx:float in [-8.4,8.4]:
		for zz:float in [-11.3,11.3]:
			var pier:=bay+Vector3(xx,0,zz)
			steps.rod(Vector3(pier.x,CENTER.y-.05,pier.z),pier,.69,WALNUT,8)
	steps.block(office+UP*4.6,Vector3(width,9.2,6.),WALNUT)
	steps.block(office+UP*4.8+Z*3.12,Vector3(11.5,3.8,.26),BRASS)
	steps.block(office+UP*5.10+Z*3.27,Vector3(9.6,1.37,.10),INK)
	for side:float in [-1,1]:
		var slope:=Basis(Z,side*-.34)
		steps.block(office+UP*10.66+EAST*side*3.6,Vector3(8.4,.7,7.2),ENAMEL,slope)
	var sign3:=Ink.label(g,office+UP*7.7+Z*3.15,"ROOF RETURNS",.033,PARCH)
	sign3.outline_size=3
	solid(steps.flush(g,"RoofReturnsAndAccessBridge"),"ArchiveStructure")
	for side:float in [-1,1]:
		k.rod(top-UP*11.7+EAST*side*1.2,top-UP*3.1+EAST*side*1.4,.48,WALNUT,9)
		k.rod(top-UP*11.7+EAST*side*1.2,top-UP*1.25+EAST*(5.9+side*.78),.48,WALNUT,9)
	var n:=solid(k.flush(g,"RoofReturnDesk"),"DeskContact","finish_pad")
	n.get_node("DeskContact").add_to_group("break_floor")
