extends RefCounted
## All static dressing is one vertex-coloured mesh. The moving label and
## flip-sleeve are separate. Hard furniture stops the rider without becoming a
## new grapple target. Each catch *is*
## a piece of equipment: its trimesh is cooked from the visible material.
const Brush := preload("res://expansion/PinMuseumScenery.gd")
const INK := Color("#292d3b")
const VINYL := Color("#32394b")
const GROOVE := Color("#464b62")
const CREAM := Color("#f1deb0")
const WOOD := Color("#ae7659")
const WALNUT := Color("#704d4a")
const OAK := Color("#c79365")
const MINT := Color("#84d8be")
const PALE := Color("#bfe3cd")
const ROSE := Color("#de7890")
const RUST := Color("#bd6151")
const STEEL := Color("#819299")
const PLUM := Color("#64516d")
const BRASS := Color("#d9aa69")
const FIXTURES := ["phones","plug","knob","phones","fader","needle","plug","phones","phones","fader","plug","knob","phones","plug"]

static func surround(ink,center: Vector3,axis: Vector3, up: Vector3, rings: Array, shades: Array, sides:=18):
	var f := axis.normalized()
	var v := up.slide(f).normalized()
	var u := v.cross(f)
	for j in range(1,rings.size()):
		var s: Vector2 = rings[j-1]
		var e: Vector2 = rings[j]
		for i in sides:
			var a := u*cos(TAU*i/sides)+v*sin(TAU*i/sides)
			var b := u*cos(TAU*(i+1)/sides)+v*sin(TAU*(i+1)/sides)
			var p := center+f*s.x
			var q := center+f*e.x
			var normal := (a+b)*(e.x-s.x)+f*2*(s.y-e.y)
			ink.quad(p+a*s.y,p+b*s.y,q+b*e.y,q+a*e.y,shades[(j-1)%shades.size()],normal)

static func wedge(ink,c: Vector3,lo: Vector2,hi: Vector2,height: float,col: Color,top_col: Color):
	var low: Array[Vector3]=[]
	var high: Array[Vector3]=[]
	for xz: Vector2 in [Vector2(-1,-1),Vector2(1,-1),Vector2(1,1),Vector2(-1,1)]:
		low.append(c+Vector3(xz.x*lo.x,-height*.5,xz.y*lo.y))
		high.append(c+Vector3(xz.x*hi.x,height*.5,xz.y*hi.y))
	ink.quad(low[0],low[1],low[2],low[3],col.darkened(.1),Vector3.DOWN)
	ink.quad(high[0],high[1],high[2],high[3],top_col,Vector3.UP)
	for j in 4:
		ink.quad(low[j],low[(j+1)%4],high[(j+1)%4],high[j],col,(low[j]+low[(j+1)%4])*0.5-c)

static func surface(g,row: Array,which: String,inside: bool) -> MeshInstance3D:
	var ink = Brush.new()
	var paint := ROSE if inside else MINT
	match which:
		"phones":
			# The pad faces inward, the rounded headband bridges the space above.
			var before := Vector3(-4.4,-.4,0)
			for i in range(1,13):
				var t: float=PI*i/12.0
				var next := Vector3(-4.4*cos(t),-.4+3.1*sin(t),0)
				ink.rod(before,next,.62,paint,8)
				ink.rod(before+Vector3(0,.32,-.18),next+Vector3(0,.32,-.18),.28,CREAM,7)
				before=next
			for side: float in [-1,1]:
				var axis:=Vector3(side,0,0)
				surround(ink,Vector3(side*4.45,-.8,0),axis,Vector3.UP,[Vector2(-1.1,0),Vector2(-1.1,1.65),Vector2(-.7,2.17),Vector2(0,2.21),Vector2(.42,2.0),Vector2(1.05,1.65),Vector2(1.05,0)],[INK,VINYL,VINYL,CREAM,paint,paint],14)
		"plug":
			surround(ink,Vector3.ZERO,Vector3.RIGHT,Vector3.UP,[Vector2(-5.8,0),Vector2(-5.8,1.32),Vector2(-5.25,1.8),Vector2(-1.7,1.8),Vector2(-1.3,1.48),Vector2(-1.1,1.48),Vector2(-.94,.95),Vector2(1.9,.95),Vector2(2.05,.88),Vector2(2.32,.88),Vector2(2.5,.95),Vector2(3.8,.95),Vector2(3.95,.76),Vector2(4.25,.76),Vector2(4.55,1.04),Vector2(5.0,.95),Vector2(5.7,.28),Vector2(5.76,0)],[INK,paint,paint,CREAM,INK,STEEL,BRASS,INK,INK,BRASS,BRASS,INK,INK,BRASS,BRASS,BRASS,BRASS],14)
			for x: float in [-4.5,-3.85,-3.2]: surround(ink,Vector3(x,0,0),Vector3.RIGHT,Vector3.UP,[Vector2(-.075,1.81),Vector2(.075,1.81)],[VINYL])
		"knob":
			surround(ink,Vector3.ZERO,Vector3.UP,Vector3.FORWARD,[Vector2(-1.5,0),Vector2(-1.5,4.2),Vector2(-1.18,4.8),Vector2(.7,4.8),Vector2(1.48,4.1),Vector2(1.48,0)],[INK,CREAM,paint,paint,VINYL],20)
			for i in 12:
				var a: float=TAU*i/12
				ink.block(Vector3(4.77*cos(a),-.24,4.77*sin(a)),Vector3(.18,1.4,.33),INK,Basis(Vector3.UP,-a))
			ink.block(Vector3(0,1.51,2.45),Vector3(.58,.09,2.6),CREAM)
		"fader":
			wedge(ink,Vector3.ZERO,Vector2(5.4,2),Vector2(4.4,1.13),3.15,paint,VINYL)
			for x: float in [-.7,.7]: ink.block(Vector3(x,.35,1.65),Vector3(.25,2.45,.2),CREAM,Basis(Vector3.RIGHT,-.25))
			ink.block(Vector3(0,-1.68,0),Vector3(1,1,2),STEEL)
		"needle":
			# Angled slotted headshell: two rails leave the centre genuinely
			# open on the raycast. A narrow cartridge and stylus sit underneath.
			for x: float in [-2.5,2.5]:
				ink.rod(Vector3(x,.8,-2.0),Vector3(x*1.7,.25,2.2),.83,paint,10)
			ink.rod(Vector3(-2.5,.8,-2),Vector3(2.5,.8,-2),.86,CREAM,10)
			ink.rod(Vector3(-4.25,.25,2.2),Vector3(4.25,.25,2.2),.82,paint,10)
			wedge(ink,Vector3(0,-.95,1.6),Vector2(2.65,1.0),Vector2(3.6,1.2),1.7,RUST,CREAM)
			ink.rod(Vector3(.5,-1.68,2.1),Vector3(1,-2.5,3.05),.33,CREAM,7,.09)
	var n: MeshInstance3D = ink.flush(g,row[0])
	n.position=row[1]
	var body := StaticBody3D.new()
	body.name="PlayableSurface"
	body.add_to_group("fixture")
	n.add_child(body)
	var hit:=CollisionShape3D.new()
	var solid=n.mesh.create_trimesh_shape()
	solid.backface_collision=true
	hit.shape=solid
	body.add_child(hit)
	return n

static func label(host: Node3D,p: Vector3,txt: String,px: float,col: Color,yaw:=0.0):
	var n: Label3D=Brush.label(host,p,txt,px,col,yaw)
	n.outline_size=2
	n.shaded=false
	return n

# Rider-only surfaces: normal and off-line contacts meet the actual sides of
# the racks, not a filled AABB across the whole shop or a new aim target.
static func furniture(n:MeshInstance3D, role:="break_floor") -> void:
	var b:=StaticBody3D.new()
	b.name="FurnitureCollision"
	b.collision_layer=256
	b.collision_mask=0
	b.add_to_group(role)
	if role=="finish_pad": b.add_to_group("break_floor")
	n.add_child(b)
	var shape:=n.mesh.create_trimesh_shape()
	shape.backface_collision=true
	var hit:=CollisionShape3D.new()
	hit.shape=shape
	b.add_child(hit)

static func floor_record(k,center: Vector3,r: float,face: Color,angle:=0.0):
	k.disc(center,r,r,.8,VINYL,INK,56)
	for f: float in [.52,.61,.70,.80,.91,.965]:
		k.ring(center+Vector3.UP*.023,r*f,r*f,maxf(.12,.011*r),GROOVE,52)
	k.disc(center+Vector3.UP*.049,r*.32,r*.32,.02,face,face,40)
	k.disc(center+Vector3.UP*.084,r*.05,r*.05,.02,CREAM,CREAM,14)
	for i in 2:
		var pos := center + Vector3.UP*.085 + Vector3(0,0,r*.16*(1 if i==0 else -1)).rotated(Vector3.UP,angle)
		k.block(pos,Vector3(r*.27,.014,.38),CREAM,Basis(Vector3.UP,angle))

static func display(k,p: Vector3,face: Color,angle: float,scale_: float):
	# A half-exposed LP stands in its tall paper sleeve. Both faces are drawn
	# in one mesh; they stay recognizable passing in either direction.
	var u:=Vector3.RIGHT.rotated(Vector3.UP,angle)
	var n:=Vector3.BACK.rotated(Vector3.UP,angle)
	var s:=scale_
	var c:=p+Vector3.UP*13.0*s
	surround(k,c,n,Vector3.UP,[Vector2(-.48*s,0),Vector2(-.48*s,9.0*s),Vector2(.48*s,9.0*s),Vector2(.48*s,0)],[VINYL,INK,VINYL],36)
	for sign_: float in [-1,1]:
		var facep:=c+n*sign_*.5*s
		for r: float in [8.2,6.8,5.6,3.0]:
			for j in 30:
				var a:=TAU*j/30
				var b:=TAU*(j+1)/30
				var rad:=r*s
				var edge0:Vector3=(u*cos(a)+Vector3.UP*sin(a))
				var edge1:Vector3=(u*cos(b)+Vector3.UP*sin(b))
				k.quad(facep+edge0*rad,facep+edge1*rad,facep+edge1*(rad-.13*s),facep+edge0*(rad-.13*s),GROOVE,sign_*n)
		surround(k,facep+n*.02*sign_,n*sign_,Vector3.UP,[Vector2(0,3.2*s),Vector2(.04,3.2*s),Vector2(.04,0)],[face,face],24)
	k.block(p+Vector3.UP*(6.85*s),Vector3(20*s,13.6*s,2.25*s),face,Basis(Vector3.UP,angle))
	for sign_: float in [-1,1]:
		var front:=p+sign_*n*1.14*s
		var banners: Array=[[-6.8,2.1,4.4],[-6.8,2.85,4.4],[-5.3,10.8,7.1],[-6.15,11.65,5.4]]
		for stripe: Array in banners:
			k.block(front+u*float(stripe[0])*s+Vector3.UP*float(stripe[1])*s,Vector3(float(stripe[2])*s,.38*s,.055*s),CREAM,Basis(Vector3.UP,angle))
		var sun:=front+u*4.8*s+Vector3.UP*7.8*s
		for i in 18:
			var a:=PI*i/18
			var b:=PI*(i+1)/18
			k.tri(sun,sun+(u*cos(a)+Vector3.UP*sin(a))*4.8*s,sun+(u*cos(b)+Vector3.UP*sin(b))*4.8*s,INK,n*sign_)
		for i in 3:
			k.block(sun-Vector3.UP*(.65+i*.77)*s,Vector3((9.5-i*1.7)*s,.37*s,.06*s),INK,Basis(Vector3.UP,angle))
	k.block(p+Vector3.UP*.45*s,Vector3(22*s,.92*s,7*s),WALNUT,Basis(Vector3.UP,angle))

static func bin(k,p: Vector3,yaw: float,scale_: float,variant: int):
	var f :=Vector3.BACK.rotated(Vector3.UP,yaw)
	var u :=Vector3.RIGHT.rotated(Vector3.UP,yaw)
	var rot:=Basis(Vector3.UP,yaw)
	var s:=scale_
	k.block(p+Vector3.UP*2.6*s,Vector3(14*s,5.2*s,17*s),WOOD,rot)
	k.block(p+Vector3.UP*4.7*s+f*8.45*s,Vector3(14.1*s,.7*s,.38*s),BRASS,rot)
	for sign_: float in [-1,1]:
		k.block(p+u*6.85*sign_*s+Vector3.UP*5.25*s,Vector3(.5*s,2.2*s,17.35*s),OAK,rot)
	for i in 5:
		var face: Color=[CREAM,RUST,PLUM,MINT,ROSE][(i+variant)%5]
		var h:=4.5+(i%3)*.6
		var plate:=p+Vector3.UP*(5+h*.47)*s+f*(i-2)*2.6*s
		var tilt:=rot*Basis(Vector3.RIGHT,-.18-i*.024)
		k.block(plate,Vector3(12*s,h*s,.47*s),face,tilt)
		k.block(plate+u*3.2*s+f*.34*s+Vector3.UP*h*.23*s,Vector3(4*s,.46*s,.13*s),INK,tilt)
		k.block(plate-u*3.7*s+f*.35*s,Vector3(2.5*s,h*.5*s,.16*s),CREAM,tilt)

# No isolated floating islands: wrap an elongated listening room around the
# winding display aisle. The high continuous roof and repeated clerestories
# frame the bright catches rather than reading as more grabbable platforms.
static func shop_shell(k):
	var guides: Array[Vector2] = [
		Vector2(-4,44),Vector2(-4,8),Vector2(-1,-24),Vector2(8,-57),
		Vector2(25,-83),Vector2(43,-108),Vector2(55,-137),Vector2(54,-166),
		Vector2(38,-194),Vector2(16,-218),Vector2(-4,-243),Vector2(-9,-270),
		Vector2(-1,-294),Vector2(15,-319),Vector2(35,-343),Vector2(55,-369),Vector2(63,-400)]
	var left: Array[Vector3]=[]
	var right: Array[Vector3]=[]
	for i in guides.size():
		var v:=guides[i]
		var width:=70.5+6.5*cos(i*.74)
		left.append(Vector3(v.x-width,-13.69,v.y))
		right.append(Vector3(v.x+width,-13.69,v.y))
	var roof_y:=56.0
	for i in range(1,guides.size()):
		var l0:=left[i-1];var l1:=left[i];var r0:=right[i-1];var r1:=right[i]
		k.quad(l0,r0,r1,l1,Color("#a18a73"),Vector3.UP)
		# Large, quiet cream panels, each with a narrow exposed seam.
		k.quad(Vector3(l0.x,roof_y,l0.z),Vector3(r0.x,roof_y,r0.z),Vector3(r1.x,roof_y,r1.z),Vector3(l1.x,roof_y,l1.z),Color("#dcd3bc"),Vector3.DOWN)
		for sign_: float in [-1,1]:
			var a:Vector3=l0 if sign_<0 else r0
			var b:Vector3=l1 if sign_<0 else r1
			var inside:=Vector3.LEFT*sign_
			for band: Array in [[-13.69,-11.65,Color("#776665")],[-11.65,12.0,Color("#9ca5a2")],[12.0,21.2,Color("#c1beb0")],[21.2,22.0,Color("#60656b")],[22.0,32.0,Color("#cfdbcf")],[32.0,33.0,Color("#737376")],[33.0,roof_y,Color("#c3b9a5")]]:
				var lo:float=band[0]
				var hi:float=band[1]
				k.quad(Vector3(a.x,lo,a.z),Vector3(b.x,lo,b.z),Vector3(b.x,hi,b.z),Vector3(a.x,hi,a.z),band[2],inside)
			var di:=a.direction_to(b)
			var tang:=Vector3(di.x,0,di.z)
			for j in 3:
				var f:=float(j)/3.0
				var at:=a.lerp(b,f)+inside*.17
				k.quad(Vector3(at.x,22,at.z),Vector3(at.x,32,at.z),Vector3(at.x,32,at.z)+tang*.63,Vector3(at.x,22,at.z)+tang*.63,Color("#939b95"),inside)
			# Short teal/terracotta bands read as retail wall displays without
			# pretending to be within hook range.
			var aa:=a.lerp(b,.14)+inside*.23; var bb:=a.lerp(b,.88)+inside*.23
			var board:Color=[PLUM,Color("#8f6664"),Color("#567e78")][i%3]
			k.quad(Vector3(aa.x,-8,aa.z),Vector3(bb.x,-8,bb.z),Vector3(bb.x,6.2,bb.z),Vector3(aa.x,6.2,aa.z),board,inside)
			for j in 4:
				var x:Vector3=aa.lerp(bb,.16+float(j)*.16)+inside*.06
				var hi:=.4+float((i+j)%3)*1.2
				k.quad(Vector3(x.x,-4,x.z),Vector3(x.x,hi,x.z),Vector3(x.x,hi,x.z)+tang*.65,Vector3(x.x,-4,x.z)+tang*.65,Color("#bdb4a0"),inside)
		if i%3==1:
			# Flush acoustic strips and inset aisle lighting, above the highest
			# catch by 20+ metres, never modelled as swing targets.
			k.rod(Vector3(l1.x,roof_y-.32,l1.z),Vector3(r1.x,roof_y-.32,r1.z),.42,Color("#a9a396"),5)
			for side: float in [-1,1]:
				var p:=Vector3((l1.x+r1.x)*.5+side*36,roof_y-.40,l1.z+4)
				k.block(p,Vector3(2.6,.32,14.0),Color("#eee4c6"))
	for idx in [0,guides.size()-1]:
		var a:=left[idx]; var b:=right[idx]
		k.quad(a,b,Vector3(b.x,roof_y,b.z),Vector3(a.x,roof_y,a.z),Color("#a9aea1"),Vector3.FORWARD if idx==0 else Vector3.BACK)

static func decorate(g):
	var k=Brush.new()
	shop_shell(k)
	var road:Array=[]
	for p: Vector3 in g.route_points: road.append(p)
	# Warm curving wood-floored aisles between three different decks.
	k.path(road,93,-13.47,WOOD)
	k.path(road,55,-13.42,OAK)
	for side in [-1,1]:
		k.path(road,.36,-13.38,CREAM,side*23)
	k.disc(Vector3(-16,-11.96,-58),23.5,23.5,1.81,WALNUT,WALNUT)
	floor_record(k,Vector3(-16,-11.2,-58),30,ROSE,.28)
	var hub := Vector3(47,-10.4,-169)
	floor_record(k,hub,40.0,ROSE,-.2)
	k.disc(Vector3(-4,-12.21,-263),24.5,24.5,1.56,WALNUT,WALNUT)
	floor_record(k,Vector3(-4,-11.45,-263),31.5,MINT,-.4)
	# Walnut turntable on short feet, counterweight, S tonearm and needle.
	k.block(hub-Vector3.UP*1.85,Vector3(90,2.6,85),WALNUT)
	k.block(hub+Vector3(-40,4,-17),Vector3(8,9,8),WALNUT)
	surround(k,hub+Vector3(-40,10,-17),Vector3.UP,Vector3.FORWARD,[Vector2(-3,0),Vector2(-3,4.5),Vector2(2,4.1),Vector2(2,0)],[INK,BRASS,STEEL])
	var needle: Vector3=g.ENTRY[-1][1]
	var old:=hub+Vector3(-40,12,-17)
	for a: Vector3 in [hub+Vector3(-40,30,-17),hub+Vector3(-22,34,-25),hub+Vector3(-9,34,-18),needle+Vector3(-5,2,-1.8),needle+Vector3(0,.8,-2)]:
		k.rod(old,a,.87,STEEL,10)
		old=a
	# Spindle is a real faceted knob projecting out of the label on a narrow column.
	# Cable from the inner Runout jack to a weighted floor socket (previously
	# this second pink catch hovered on its own).
	var jack:Vector3=g.CUT[1][1] - Vector3.RIGHT*5.75
	var cleat:=jack+Vector3(-11,-3.5,1.8)
	k.rod(jack,cleat,.49,INK)
	k.rod(cleat,Vector3(cleat.x,-13.72,cleat.z),.58,STEEL)
	k.rod(Vector3(47,-10,-169),g.CUT[0][1]-Vector3.UP*1.55,1.15,INK,10)
	# Fixtures are integral to stockroom racks, hi-fi leads or mixer tracks.
	var rows:Array=g.ENTRY+g.GROOVE+g.RUNOUT
	for i in rows.size():
		var c:Vector3=rows[i][1]
		if FIXTURES[i]=="needle": continue
		var side:float=1 if i%3!=0 else -1
		if FIXTURES[i]=="phones":
			var start:=c+Vector3(0,3.2,-.1)
			var crown:=c+Vector3(side*17,3.2,-.1)
			k.rod(start,crown,.48,STEEL)
			k.rod(crown,Vector3(crown.x,-13.72,crown.z),.7,WALNUT)
		elif FIXTURES[i]=="plug":
			var last:=c+Vector3(-5.8,0,0)
			for p: Vector3 in [c+Vector3(-10,-1.4,-1),c+Vector3(-16,-6,-3.8),c+Vector3(-24,-7,-5)]:
				k.rod(last,p,.55,INK); last=p
			k.rod(last,Vector3(last.x,-13.72,last.z),1.05,STEEL)
		else:
			# At Backbeat the aisle bends around the mixing desk. Its
			# socket is cantilevered from the outside, not a post through
			# the rider's chase camera on the rising swing.
			var support_x:float=-16.0 if rows[i][0]=="Backbeat" else 0.0
			var support_top:=c+Vector3(support_x,-2.3,-6.75)
			k.rod(Vector3(support_top.x,-13.72,support_top.z),support_top,.68,WALNUT)
			if support_x!=0.0: k.rod(support_top,c+Vector3(0,-2.25,-5),.52,STEEL)
			k.block(c+Vector3(0,-2.25,-4.0),Vector3(2.4,.7,9),VINYL)
	for data: Array in [
		[Vector3(-26,-13,-51),ROSE,-.22,1.38],[Vector3(53,-13,-60),BRASS,.18,1.04],
		[Vector3(92,-13,-150),CREAM,-.43,1.52],[Vector3(10,-13,-126),RUST,.4,.91],
		[Vector3(12,-13,-259),PLUM,-.35,1.18],[Vector3(-47,-13,-281),MINT,.32,1.38],
		[Vector3(54,-13,-284),RUST,-.2,.92],[Vector3(81,-13,-330),BRASS,-.4,1.23]]:
		display(k,data[0],data[1],data[2],data[3])
	for data: Array in [[-28,-15,.32,1.25],[27,-36,-.24,1.16],[66,-80,.58,1.14],[11,-81,.32,1.0],[86,-106,-.33,1.34],[90,-186,.3,1.21],[-18,-204,.64,.94],[-39,-224,.47,1.17],[17,-237,-.28,.97],[-48,-258,.22,1.11],[31,-301,.65,1.06],[-13,-331,-.11,1.13],[90,-358,-.53,1.17]]:
		bin(k,Vector3(data[0],-13.4,data[1]),data[2],data[3],absi(int(data[0]))%5)
	# Destination: the enormous center of a roll resembles an LP label.
	var finish: Vector3=g.PAPER
	var cap:=finish+Vector3(0,-4.2,-3.15) # set back like a shop counter; keep a late rising transfer clear
	var edge_top:=cap-Vector3.UP*1.5
	k.rod(Vector3(cap.x,-13.72,cap.z),edge_top,3.25,WALNUT,18,3.6)
	var counter:=Brush.new()
	counter.disc(cap,4.25,4.25,1.52,INK,WALNUT)
	for j in 36:
		var a:=TAU*j/36;var b:=TAU*(j+1)/36
		var c:=cap-Vector3.UP*1.52
		counter.tri(c,c+Vector3(cos(a)*4.25,0,sin(a)*4.25),c+Vector3(cos(b)*4.25,0,sin(b)*4.25),WALNUT,Vector3.DOWN)
	counter.ring(cap+Vector3.UP*.025,3.74,3.74,.42,BRASS)
	furniture(counter.flush(g,"LastPressingsCounter"),"finish_pad")
	# The flip sleeve hinges on a real merch easel, not a floating card.
	for x: float in [71.5,80.5]:
		k.rod(Vector3(x,-10,-181.6),Vector3(x,11,-179),.46,WALNUT)
		k.rod(Vector3(x,-10,-175.2),Vector3(x,11,-179),.46,WALNUT)
	k.rod(Vector3(70.5,10.8,-179),Vector3(81.5,10.8,-179),.53,BRASS)
	furniture(k.flush(g,"RecordBinsSleevesAndTonearms"))
	g.platter=Node3D.new()
	g.platter.name="DeckBSpinningLabel"; g.add_child(g.platter); g.platter.position=hub+Vector3.UP*.18
	var pin=Brush.new()
	for i in 3:
		var ang:=TAU*i/3+.2
		var r:=Vector3.RIGHT.rotated(Vector3.UP,ang)
		var t:=r.cross(Vector3.UP)
		pin.quad(r*12+t*.3,r*12-t*.3,r*24-t*.52,r*21+t*.52,CREAM,Vector3.UP)
	pin.flush(g.platter,"MovingGrooveDashes")
	g.sleeve=Node3D.new(); g.sleeve.name="BeatFlipSleeve"; g.add_child(g.sleeve)
	g.sleeve.position=Vector3(76,11,-179)
	var card=Brush.new()
	display(card,Vector3.ZERO,ROSE,0,.67)
	furniture(card.flush(g.sleeve,"BsideCover"))
	g.sleeve.rotation.x=.25
	# A VU meter on the right edge of the *deck*, facing the actual approach.
	var meter:=Brush.new()
	var meter_at:=Vector3(64,15,-173)
	meter.block(meter_at-Vector3.BACK*.5,Vector3(11,4.3,.78),INK)
	meter.rod(Vector3(meter_at.x,-10.2,meter_at.z-.62),meter_at-Vector3.BACK*.62,.45,STEEL)
	furniture(meter.flush(g,"VuMeterCase"))
	g.quiet_mat=g._lamp_mat(Color("#615f63"))
	for i in 3:
		var lamp:=MeshInstance3D.new()
		var geom:=BoxMesh.new()
		geom.size=Vector3(2.4,1.45,.21)
		lamp.mesh=geom; lamp.name="VuSegment"+str(i+1); lamp.set_meta("solid_fixture",true)
		g.add_child(lamp)
		lamp.position=meter_at+Vector3((i-1)*3.35,-.80,-.03)
		lamp.material_override=g.quiet_mat
		g.lamps.append(lamp)
		g.bright_mats.append(g._lamp_mat([CREAM,BRASS,MINT][i]))
	label(g,meter_at+Vector3(0,1.05,.04),"HOLD  •  33 RPM",.015,CREAM)
	label(g,Vector3(-26,4.6,-49.0),"S I D E   A",.028,CREAM)
	label(g,Vector3(13,3.4,-257.8),"B   S I D E",.027,MINT)
	label(g,Vector3(61,9,-398.8),"L A S T   P R E S S I N G",.067,CREAM)
