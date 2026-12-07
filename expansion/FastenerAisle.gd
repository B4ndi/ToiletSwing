extends RefCounted
## The showroom is one continuous room, with aisle rows arranged around
## two connected loops and a raised crossing at fasteners. No floating tiles.
const Set:=preload("res://expansion/HotelBaggageDressing.gd")
const STEEL:=Color("#5b7374")
const FACE:=Color("#e09954")
const TIN:=Color("#b5c2b7")
const BLUE:=Color("#518888")
const CLAY:=Color("#b6795c")
const INK:=Color("#4a4d50")
const PAPER:=Color("#eee6c8")
const WOOD:=Color("#bc9b72")
const PEG:=Color("#b2966e")
const ACCENTS:=[Color("#a35f4c"),Color("#658780"),Color("#bd9049"),Color("#687483")]
static func rack(d,at:Vector3,yaw:float,length:float,num:int):
	var b:=Basis(Vector3.UP,yaw)
	var h:=16.8+num%3*1.8
	for x in [-.5,.5]:
		for z in [-2.0,2.0]:
			var p:=at+b*Vector3(x*length,0,z)
			d.rod(p,p+Vector3.UP*h,.59,STEEL)
			var pin:=CylinderShape3D.new();pin.radius=.295;pin.height=h
			d.contact(p+Vector3.UP*h*.5,pin,Basis.IDENTITY,"RackPost")
	for j in 3:
		var floor:=at+Vector3.UP*(2+j*(h-3)/2.0)
		d.obj("box",floor,Vector3(length+1,.7,4.9),FACE,b)
		d.obj("box",floor+Vector3.UP*.39,Vector3(length+.88,.18,4.75),WOOD,b)
		# Only the steel shelf itself has a hull; never block the empty aisle.
		var shelf:=BoxShape3D.new();shelf.size=Vector3(length+1,.83,4.85)
		d.contact(floor+Vector3.UP*.07,shelf,b,"ShelfDeck")
		for k in 5:
			var f:Vector3=floor+b*Vector3(length*(k/5.0-.38),.48,0)
			match (num+j)%3:
				0:
					# Item: paint tins with inset paper labels and lids.
					d.cyl(f+Vector3.UP*1.23,Vector3(2.1,2.5,2.1),TIN)
					d.cyl(f+Vector3.UP*1.3,Vector3(2.13,1.65,2.13),ACCENTS[(k+j)%4])
					d.cyl(f+Vector3.UP*2.52,Vector3(2.3,.19,2.3),TIN)
				1:
					d.obj("box",f+Vector3.UP*1.28,Vector3(length*.14,2.55,3.15),WOOD,b)
					d.obj("box",f+b*Vector3(0,1.5,1.59),Vector3(1.45,.72,.08),PAPER,b)
				_:
					spool(d,f+Vector3.UP*1.4,b.z,1.3,ACCENTS[(k+j)%4])
	var top:=at+Vector3.UP*(h+2.4)
	for hand:float in [-1,1]:
		var p:=at+b*Vector3(hand*3.6,h-1.15,0)
		d.rod(p,p+Vector3.UP*2.3,.39,STEEL)
	d.obj("box",top,Vector3(10.6,3.3,.65),BLUE,b)
	d.text(top+b.z*.35,"AISLE  %02d"%num,1.52,PAPER,yaw)
static func spool(d,mid:Vector3,axis:Vector3,r:float,tint:Color):
	d.rod(mid-axis*.9,mid+axis*.9,r,tint)
	for s in [-1,1]:
		d.rod(mid+axis*(s*.98-.08),mid+axis*(s*.98+.08),r*1.28,WOOD)
		d.rod(mid+axis*(s*1.08-.04),mid+axis*(s*1.08+.04),r*.27,INK)
static func dress_peg(d,g):
	var center:Vector3=g.WINDOW
	var face:Vector3=g.PEG_DIR
	var side:=face.cross(Vector3.UP).normalized()
	var frame:=Basis(side,Vector3.UP,-face)
	for hand:float in [-1,1]:
		var top:=center+side*hand*8.25-Vector3.UP*2.8
		d.rod(Vector3(top.x,-16.12,top.z),top,.68,STEEL)
	# This display has a REAL hole and a legal underpass. Each board and the
	# painted band have a single matching inert rider-contact surface.
	for a in [[-6.7,0.4,5.0,8.4],[6.7,.4,5.0,8.4],[0,4.20,8.4,1.60],[0,-3.70,8.4,1.18]]:
		var w:=float(a[2]);var h:=float(a[3]);var c:Vector3=center+side*float(a[0])+Vector3.UP*float(a[1])
		d.obj("box",c,Vector3(w,h,.76),PEG,frame)
		var box:=BoxShape3D.new();box.size=Vector3(w,h,.76);d.contact(c,box,frame,"PegboardWood")
		for ix in maxi(1,int(w)):
			for iy in maxi(1,int(h)):
				var at:Vector3=c+side*(ix-floor(w)*.5+.62)+Vector3.UP*(iy-floor(h)*.5+.54)
				d.obj("cyl",at-face*.395,Vector3(.16,.03,.16),INK,Basis(Quaternion(Vector3.UP,face)))
	# Teal face trim and a dotted sample arrow read before the fork.
	for x in [-4.23,4.23]:
		d.rod(center+side*x-face*.43-Vector3.UP*3.08,center+side*x-face*.43+Vector3.UP*3.38,.15,BLUE)
	d.rod(center-side*4.17-face*.43+Vector3.UP*3.33,center+side*4.17-face*.43+Vector3.UP*3.33,.16,BLUE)
	d.rod(center-side*4.17-face*.43-Vector3.UP*3.1,center+side*4.17-face*.43-Vector3.UP*3.1,.16,BLUE)
	for sign_ in [-1,1]:
		var hook:Vector3=center+side*sign_*7.2-face*.6
		d.rod(hook+Vector3.UP*2,hook+Vector3.UP*1.3-face*1.1,.19,STEEL)
		d.rod(hook+Vector3.UP*1.3-face*1.1,hook-face*1.1,.32,FACE)
static func decorate(g):
	var d:=Set.new(g,"SpoolAndSocketShowroom")
	var base:=Vector3(-6,-16.02,-39)
	d.rounded(base-Vector3.UP*.52,Vector3(238,1.14,168),18,Color("#b2ac94"),"ShopFloor")
	# The corner racks curve around the racing corridors, never fill the center
	# with anonymous cubes. Low sale islands have different endcap silhouettes.
	for data in [[Vector3(-43,-15.4,-51),.25,25,1],[Vector3(27,-15.4,-36),-.22,24,2],[Vector3(-96,-15.4,-41),1.47,26,3],[Vector3(91,-15.4,-36),1.48,26,4],[Vector3(-60,-15.4,-104),.15,29,5],[Vector3(35,-15.4,-85),-.10,26,6],[Vector3(-4,-15.4,26),.05,32,7]]:
		rack(d,data[0],data[1],data[2],data[3])
	for j in 7:
		var p:=Vector3(-77+j*26,46,-97)
		d.rod(p-Vector3.UP*62.2,p,1.23,STEEL)
		d.rod(p,p+Vector3(0,0,121),1.01,STEEL)
		d.rod(p+Vector3(0,6,0),p+Vector3(0,6,121),.61,STEEL)
		for i in 8:
			var a:=p+Vector3(0,0,15.1*i)
			d.rod(a,a+Vector3(0,6,7.5),.32,TIN);d.rod(a+Vector3(0,6,7.5),a+Vector3(0,0,15.1),.32,TIN)
			if j%2==0 and i%2==0:
				d.rod(a,a-Vector3.UP*1.2,.25,TIN)
				d.cube(a-Vector3.UP*1.25,Vector3(1.14,.38,7.3),PAPER)
	# Glass clerestory, opaque lower walls and parapet; ends of the two aisles
	# read as real locations, not sky underneath a suspended tool.
	for wall in [[Vector3(-7,0,-120),Vector3(241,37,1)],[Vector3(-7,0,43),Vector3(241,37,1)],[Vector3(-126,0,-39),Vector3(1,37,164)],[Vector3(112,0,-39),Vector3(1,37,164)]]:
		var p:Vector3=wall[0];var sz:Vector3=wall[1]
		var facade:=BoxShape3D.new();facade.size=Vector3(sz.x,52.2,sz.z)
		d.contact(p+Vector3.UP*9.0,facade,Basis.IDENTITY,"ShowroomWall")
		d.cube(p+Vector3.UP*1.6,sz,Color("#a8a993"))
		d.cube(p+Vector3.UP*27.35,Vector3(sz.x+0.1,13.1,sz.z+.1),Color("#a1b9ae"))
		d.cube(p+Vector3.UP*34.6,Vector3(sz.x+.6,.77,sz.z+.6),TIN)
	for j in 16:
		for z in [-120,43]:d.cube(Vector3(-117+j*14.8,27.5,z),Vector3(.58,13.3,1.23),STEEL)
	for j in 10:
		for x in [-126,112]:d.cube(Vector3(x,27.5,-114+j*16.7),Vector3(1.23,13.3,.58),STEEL)
	# A continuous crown and a few oversize stock adverts tie the room together;
	# these are mounted to the walls, below the pale clerestory, not HUD labels.
	for z in [-119.4,42.4]:
		d.cube(Vector3(-7,15.2,z),Vector3(236,4.7,.65),BLUE)
		d.cube(Vector3(-7,12.65,z),Vector3(236,.39,.76),FACE)
	for x in [-125.4,111.4]:
		d.cube(Vector3(x,15.2,-39),Vector3(.65,4.7,162),BLUE)
		d.cube(Vector3(x,12.65,-39),Vector3(.76,.39,162),FACE)
	var ads:=[[Vector3(-30,6,-118.9),0.0,"CABLE  &  CORD","WOUND  TO  ORDER"],[Vector3(61,6,-118.9),0.0,"THE  BOLT  BIN","WEIGH  &  PAY"],[Vector3(-125.0,7,-59),PI/2,"ROLLER  DEPOT","PAINT   /   BRUSHES"],[Vector3(110.9,7,-38),-PI/2,"PACK  &  POST","TAPE   /   DISPENSERS"],[Vector3(18,6,41.9),PI,"EASY  RETURNS","CUSTOMER  COUNTER"]]
	for ad:Array in ads:
		var q:Vector3=ad[0];var yaw:float=ad[1];var basis:=Basis(Vector3.UP,yaw)
		d.obj("box",q,Vector3(29,10.8,.65),WOOD,basis)
		d.obj("box",q+basis.z*.36,Vector3(28.5,10.2,.14),INK,basis)
		d.text(q+basis.z*.48+Vector3.UP*1.62,ad[2],2.2,PAPER,yaw)
		d.text(q+basis.z*.48-Vector3.UP*1.86,ad[3],1.0,FACE,yaw)
	var floors:=PackedVector3Array()
	var route:Array=[g.START]
	for t:Array in g.ENTRY+g.OUTSIDE+g.HOME:route.append(t[1])
	route.append(g.FINISH)
	for v:Vector3 in route:floors.append(Vector3(v.x,-15.91,v.z))
	var line:=PackedVector3Array()
	for j in floors.size()-1:
		for k in 5:line.append(floors[j].cubic_interpolate(floors[j+1],floors[maxi(0,j-1)],floors[mini(floors.size()-1,j+2)],k/5.0))
	line.append(floors[-1])
	d.strip(line,-4.4,-4.05,BLUE,"PaintedAisleMap");d.strip(line,3.9,4.24,FACE,"CartLane")
	# Vary hang points and hang heights according to the actual tool, with
	# an overhead runner to connect each stock item to the building.
	for st:Array in g.ENTRY+g.OUTSIDE+g.CUT+g.HOME:
		var p:Vector3=st[1]
		# Return bays meet another line high above the fixture. Run their
		# solid hanger from the outside end rather than through that line.
		var shoulder:=Vector3.ZERO
		if st[0]=="BoxFans":shoulder=Vector3(-5.2,0,0)
		elif st[0]=="CableReturn":shoulder=Vector3(0,0,3.5)
		elif st[0]=="StockNumber":shoulder=Vector3(4.4,0,2.8)
		var lift:=Vector3(p.x,45,p.z)+shoulder
		var joint:=p+shoulder+Vector3.UP*.55
		if shoulder!=Vector3.ZERO:d.rod(p+Vector3.UP*.55,joint,.28,STEEL)
		d.rod(joint,lift,.23,STEEL)
		var bx:float=-77+clampf(roundf((p.x+77)/26),0,6)*26
		if not is_equal_approx(lift.x,bx):d.beam(lift,Vector3(bx,46,lift.z),.68,.5,STEEL)
	dress_peg(d,g)
	# Massive cable drums and a bolt-bin display on center islands.
	for j in 4:
		var p:=Vector3(-43+5*j,-15.94+(3.4+j*.28)*1.28,-40+(j%2)*4.7)
		spool(d,p,Vector3(.87,0,.49),3.4+ j*.28,ACCENTS[j])
	for j in 3:
		var p:=Vector3(34+4.9*j,-13.95,-40)
		d.rod(p-Vector3.UP*2.0,p+Vector3.UP*3.2,1.58,STEEL)
		d.cyl(p+Vector3.UP*2.4,Vector3(4.1,1.32,4.1),TIN)
	var c:Vector3=g.FINISH-Vector3.UP*5.0
	var till:=d.rounded(c-Vector3.UP*1.24,Vector3(14,2.34,13),3.25,BLUE,"CheckoutCounter")
	preload("res://expansion/WorksContacts.gd").mesh_surface(g,till)
	for x:float in [-5.6,5.6]:
		var top:=c+Vector3(x,-2.3,0)
		d.cube(Vector3(top.x,(top.y-16.)*.5,top.z),Vector3(1.3,top.y+16.,8.7),STEEL)
	d.rod(c+Vector3(-6.1,-.2,-5),c+Vector3(-7.2,1.4,-5),.83,INK)
	d.obj("box",c+Vector3(-7.2,3.1,-5),Vector3(6.0,3.8,2.2),INK)
	d.cube(c+Vector3(-7.2,3.55,-3.81),Vector3(5.1,2.1,.20),BLUE)
	d.text(c+Vector3(-7.2,3.55,-3.69),"PAPER",.87,PAPER)
	preload("res://expansion/WorksContacts.gd").mounted_props(g,d)
	d.seal()
