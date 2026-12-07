extends RefCounted
## Flight B01's last arrival: three asymmetric carousel islands, stacks of real
## luggage and an air-side glazing ribbon. The fast belt dives out of arrivals.
const Set := preload("res://expansion/HotelBaggageDressing.gd")
const STEEL:=Color("#465c62")
const SLATE:=Color("#738888")
const SHUTTER:=Color("#acb4a9")
const BLUE:=Color("#51757d")
const INK:=Color("#343f47")
const LIME:=Color("#e6ca5e")
const AMBER:=Color("#edaa59")
const SHELL:=Color("#dfd7b6")
const FLOOR:=Color("#9da49c")
const GLASS:=Color("#84a6ad")
const SCREEN:=Color("#9bd4d5")
const BAGS:=[Color("#bf6e57"),Color("#bd954f"),Color("#688a86"),Color("#795879"),Color("#9d7770")]
static func decorate(g:Node3D):
	var d=Set.new(g,"ArrivalsAndSortHall")
	var hull=preload("res://expansion/GalleryContact.gd")
	g.player.collision_mask |= hull.LAYER
	var raw:Array=[Vector3(0,0,25),g.START]
	for mark:Array in g.TARGETS:raw.append(mark[1])
	raw.append(g.FINISH)
	raw.append(g.FINISH+Vector3(-14,0,-18))
	var path=d.paths(raw,-16.96)
	d.strip(path,-22.0,23.0,FLOOR,"ArrivalsFloor")
	hull.mesh(d.world.get_child(-1),"ArrivalsFloorContact")
	_terminals(d,raw)
	var guide=d.paths(raw,-16.88)
	d.strip(guide,-9.1,-8.6,LIME,"HighVisibilityGuide")
	d.strip(guide,8.6,9.1,LIME,"ReturnGuide")
	# Physically recognise the bag carousels: metal annulus with radial black
	# strips, tilted chute, bags with carry handles, body-coloured straps.
	_island(d,Vector3(12,-16.8,-106),23,41,0)
	_island(d,Vector3(52,-16.8,-161),19,30,1)
	_island(d,Vector3(44,-16.8,-307),23,35,2)
	_island(d,Vector3(-32,-16.8,-352),12,24,3)
	# All three terminal pieces point somewhere: check-in canopy, customs
	# passenger bridge, upper control gallery. They do not hem in the turns.
	for j in g.TARGETS.size():
		var p:Vector3=g.TARGETS[j][1]
		var prev:Vector3=g.START if j==0 else g.TARGETS[j-1][1]
		var next:Vector3=g.FINISH if j==g.TARGETS.size()-1 else g.TARGETS[j+1][1]
		var along:Vector3=((next-prev)*Vector3(1,0,1)).normalized()
		var right:Vector3=along.cross(Vector3.UP)
		var bank:float=1 if j<5 or j in [10,11,12] else -1
		var foot:=p+right*bank*(19.0 if j<5 else 20.0)
		foot.y=-16.6
		var top:=Vector3(foot.x,p.y+0.1,foot.z)
		# The pin is always the coloured face, never a loose airborne platform.
		d.rod(foot-Vector3.UP*.4,top,0.9,STEEL)
		d.beam(top,p+right*bank*5.0,0.8,0.7,STEEL)
		d.rod(top-Vector3.UP*4.5,p+right*bank*7.0,0.35,SLATE)
		d.cube(p+Vector3(0,0.9,-1.9),Vector3(10.3,1.2,1.1),INK)
		if j in [0,2,5,8,10,13,15]:
			var code:String=["ARRIVALS","CLAIM  01","TRANSFER","SCAN  02","GATE  5","INTL  BAGS","CUSTOMS"][[0,2,5,8,10,13,15].find(j)]
			d.text(p+Vector3(0,0.96,-1.28),code,1.0,SHELL)
		for x in [-1,1]:
			d.cube(p+Vector3(x*5.8,0.12,3.55),Vector3(0.7,0.9,0.12),SHELL)
		if j in [1,2,3,9,10,15]:
			var o:=top+right*bank*5
			var fy:=21.0 if j<5 else 17.0
			_window_bay(d,Vector3(o.x,-16.9,o.z),along,right*bank,fy,j)
	# Repurpose the exposed span between the lost bags desk and oversize claim.
	# A parked control cabin and oversized two-tone suitcases make it a real
	# drop rather than another anonymous dark patch under a floating grip.
	_control(d,Vector3(-18,-16.9,-296),0.1,0)
	_control(d,Vector3(120,-16.9,-163),0.65,1)
	_sorter(g,d)
	_finish(d,g.FINISH)
	_plane(d,Vector3(112,-9,-308))
	d.seal()
	for piece in d.world.find_children("*","MeshInstance3D",false,false):
		if String(piece.name)=="OversizeClaim" or String(piece.name).contains("Canopy"):
			hull.mesh(piece,"TerminalSurfaceContact")

static func _oval(center:Vector3,rx:float,rz:float,t:float)->Vector3:
	# Flattened toward its transfer feeder, not a bank of rectangular tiles.
	return center+Vector3(rx*cos(t)*(1.0+0.1*sin(t)),0,rz*sin(t))
static func _island(d,base:Vector3,rx:float,rz:float,idx:int):
	d.ellipse_contact(base+Vector3.UP*1.16,rx*0.992,rz*0.992,2.32,"ClaimIsland")
	d.cyl(base+Vector3.UP*1.25,Vector3(rx*2,2.5,rz*2),SLATE)
	d.cyl(base+Vector3.UP*2.7,Vector3(rx*2.02,0.52,rz*2.02),SHELL)
	d.cyl(base+Vector3.UP*3.0,Vector3(rx*1.96,0.48,rz*1.96),INK)
	d.cyl(base+Vector3.UP*3.35,Vector3(rx*1.54,0.50,rz*1.55),BLUE)
	d.cyl(base+Vector3.UP*3.68,Vector3(rx*1.46,0.32,rz*1.45),SLATE)
	# Each raised carousel shelf has its own real contact radius/height;
	# the old single core ended below all four polished claim surfaces.
	for ledge:Array in [[2.70,2.02,2.02,.52],[3.0,1.96,1.96,.48],[3.35,1.54,1.55,.5],[3.68,1.46,1.45,.32]]:
		d.ellipse_contact(base+Vector3.UP*ledge[0],rx*ledge[1]*.5,rz*ledge[2]*.5,ledge[3],"CarouselSurface")
	for i in 48:
		var ang:float=i*TAU/48
		var a:=_oval(base+Vector3.UP*3.26,rx*0.78,rz*0.79,ang)
		var b:=_oval(base+Vector3.UP*3.26,rx*0.96,rz*0.96,ang+0.022)
		d.rod(a,b,0.18,SHUTTER)
	for j in 7+idx%2:
		var t:float=(j*TAU/(7+idx%2))+idx*0.38
		var at:=_oval(base+Vector3.UP*3.39,rx*0.88,rz*0.87,t)
		_bag(d,at,t+0.22,0.8+0.20*(j%3),BAGS[(j+idx*2)%BAGS.size()])
	# Infeed portal and arrow head: dull-steel lids tilt down onto the belt.
	var rear:=base+Vector3(0,3,-rz*0.31)
	d.cube(rear+Vector3.UP*1.7,Vector3(8,3.8,8),STEEL)
	d.cube(rear+Vector3(0,1.85,4.1),Vector3(6,2.3,0.3),INK)
	d.cube(rear+Vector3(0,3.35,4.2),Vector3(8.2,0.25,0.47),LIME)
	d.beam(rear+Vector3(0,1.37,4.3),rear+Vector3(0,0.3,7.5),6.2,0.34,SHUTTER)
	d.cube(base+Vector3(0,8.45,0),Vector3(0.5,9.4,0.5),STEEL)
	d.cube(base+Vector3(0,14.4,0),Vector3(8.9,4.2,0.7),INK)
	d.text(base+Vector3(0,14.45,0.39),"%02d"%(idx+1),3.3,LIME)

static func _bag(d,base:Vector3,yaw:float,f:float,color:Color):
	var t:=Basis(Vector3.UP,yaw)
	d.cube(base+Vector3.UP*(0.82*f),Vector3(2.35,1.52,1.08)*f,color,yaw)
	d.cube(base+t*Vector3(-0.46,0.82,0)*f,Vector3(0.17,1.58,1.13)*f,SHELL,yaw)
	d.cube(base+t*Vector3(0.76,0.49,-0.55)*f,Vector3(0.47,0.36,0.13)*f,AMBER,yaw)
	for sign_x in [-1,1]:
		d.rod(base+t*Vector3(sign_x*0.30,1.62,0)*f,base+t*Vector3(sign_x*0.30,1.95,0)*f,0.12*f,INK)
		d.ball(base+t*Vector3(sign_x*0.76,0.08,0.24)*f,Vector3(0.28,0.28,0.20)*f,INK)
	d.beam(base+t*Vector3(-0.31,1.95,0)*f,base+t*Vector3(0.31,1.95,0)*f,0.13*f,0.14*f,INK)

static func _window_bay(d,base:Vector3,along:Vector3,out:Vector3,h:float,j:int):
	var half:=10.5
	var a:=base-along*half
	var b:=base+along*half
	d.beam(a+Vector3.UP*2,b+Vector3.UP*2,1.2,4.0,STEEL)
	d.beam(a+Vector3.UP*(h*0.52),b+Vector3.UP*(h*0.52),0.55,h-5.6,GLASS)
	d.beam(a+Vector3.UP*(h-0.3),b+Vector3.UP*(h-0.3),1.2,0.9,SLATE)
	for i in 4:
		var p:=a.lerp(b,i/3.0)
		d.rod(p,p+Vector3.UP*h,0.50,STEEL)
		if i%2==j%2:
			var end:=p+Vector3.UP*(h+4.5)-out*11.0
			d.rod(p+Vector3.UP*h,end,0.50,SLATE)
			d.beam(end-along*2.0,end+along*2.0,0.7,0.30,SHELL)
	d.beam(a+Vector3.UP*(h*0.64),b+Vector3.UP*(h*0.64),0.85,0.28,SHUTTER)
	for face:Array in [[2.0,1.2,4.0],[h*.52,.55,h-5.6],[h-.3,1.2,.9]]:
		d.deck_contact(a+Vector3.UP*face[0],b+Vector3.UP*face[0],face[1],face[2],"WindowBayContact")

static func _control(d,base:Vector3,yaw:float,idx:int):
	var b:=Basis(Vector3.UP,yaw)
	for x in [-1,1]:
		for z in [-1,1]:
			var p:=base+b*Vector3(x*5,0,z*4)
			d.rod(p,p+Vector3.UP*10.0,0.65,STEEL)
	d.cube(base+Vector3.UP*8.9,Vector3(12,1.0,10),AMBER,yaw)
	d.cube(base+Vector3.UP*11.7,Vector3(11.5,5.3,9.4),SHELL,yaw)
	var box:=BoxShape3D.new();box.size=Vector3(11.5,5.3,9.4)
	d.contact(base+Vector3.UP*11.7,box,b,"ControlCabinContact")
	d.cube(base+b*Vector3(0,12.4,4.8),Vector3(9.2,2.6,0.3),BLUE,yaw)
	d.cube(base+Vector3.UP*14.6,Vector3(13,0.8,10.5),STEEL,yaw)
	d.text(base+b*Vector3(0,10.0,4.92),"DISPATCH" if idx==0 else "SORT CONTROL",0.9,INK,yaw)

static func _sorter(g:Node3D,d):
	# The playable strip and its moving slats are built from the exact same
	# centerline as the swept contact and rebound; the mesh cannot drift away.
	var centers:=PackedVector3Array()
	for i in 29:centers.append(g.belt_axis(i/28.0)-Vector3.UP*0.63)
	d.strip(centers,-g.BELT_HALF,g.BELT_HALF,STEEL,"ExpressBeltSurface")
	for i in centers.size()-1:
		# Protect the top and belt edges from falling through, including when
		# trying to board backwards. The controlled ride clears this backing.
		d.deck_contact(centers[i]-Vector3.UP*0.20,centers[i+1]-Vector3.UP*0.20,g.BELT_HALF*2,0.34,"ExpressRollerBacking")
	for side in [-1,1]:
		var edge:=PackedVector3Array()
		for i in 29:
			var u:=i/28.0
			edge.append(g.belt_axis(u)+g.belt_right(u)*side*g.BELT_HALF-Vector3.UP*0.49)
		for i in 28: d.beam(edge[i],edge[i+1],0.35,0.60,LIME if i%4<3 else INK)
	for i in 10:
		var u:=0.025+i/10.4
		var p:Vector3=g.belt_axis(u)
		var side:Vector3=g.belt_right(u)
		for s in [-1,1]:
			var f:Vector3=p+side*s*(g.BELT_HALF-0.53)-Vector3.UP*1.0
			d.rod(Vector3(f.x,-16.5,f.z),f,0.34,STEEL)
		var bar=g.box(p-Vector3.UP*0.32,Vector3(g.BELT_HALF*1.65,0.12,0.41),AMBER,"",g)
		bar.name="MovingSlat%02d"%i
		bar.set_meta("solid_fixture",true)
		g.belt_markers.append(bar)
	var hook:Vector3=g.BELT_START+Vector3(18.8,7.5,-4.5)
	d.cube(hook,Vector3(7.7,3.4,0.7),INK)
	d.text(hook+Vector3(0,0.35,0.39),"EXPRESS",1.20,LIME)
	d.text(hook+Vector3(0,-1.07,0.39),"↓  BELT  ↓",0.70,SHELL)
	d.rod(hook-Vector3.UP*1.67,Vector3(hook.x,-17.0,hook.z),0.52,SLATE)
	_bag(d,g.BELT_START+g.belt_right(0)*(-g.BELT_HALF-2.5)-Vector3.UP*0.63,0.2,1.42,BAGS[3])
static func _finish(d,finish:Vector3):
	d.rounded(finish+Vector3(0,-5.7,-4.6),Vector3(23.5,1.8,14.0),5.6,STEEL,"OversizeClaim")
	for x: float in [-8.4,8.4]:
		for z: float in [-6.0,2.0]:
			var pier:=finish+Vector3(x,-6.6,z)
			d.rod(Vector3(pier.x,-17.0,pier.z),pier,.84,STEEL)
	d.cube(finish+Vector3(0,1.0,-8.8),Vector3(19,10.5,2.1),SHELL)
	d.cube(finish+Vector3(0,0.2,-7.6),Vector3(10.8,5.1,0.4),INK)
	for i in 12:
		d.cube(finish+Vector3(-4.7+i*0.87,0.08,-7.30),Vector3(0.68,4.45,0.22),STEEL)
	d.cube(finish+Vector3(0,6.1,-7.6),Vector3(19,3.4,0.7),INK)
	d.text(finish+Vector3(0,6.2,-7.20),"OVERSIZE  /  CLAIM",1.45,SHELL)
	_bag(d,finish+Vector3(8,-4.7,-2.8),0.16,1.88,BAGS[2])
static func _plane(d,p:Vector3):
	# Distinct silhouette through the side windows: fuselage, engines and swept wing.
	d.ball(p+Vector3.UP*2,Vector3(9,8.5,59),SHELL)
	d.beam(p+Vector3(-23,1.5,9),p+Vector3(0,3,-2),5.4,0.74,SLATE)
	d.beam(p+Vector3(23,1.5,9),p+Vector3(0,3,-2),5.4,0.74,SLATE)
	d.ball(p+Vector3(10.9,0.5,4.2),Vector3(3.7,3.8,9.0),SHELL)
	d.ball(p+Vector3(-10.9,0.5,4.2),Vector3(3.7,3.8,9.0),SHELL)
	d.beam(p+Vector3(0,4,17),p+Vector3(0,14,25),2.5,2.9,BLUE)

# A real landside/airside split. A continuous curved glazed front and a
# shallow, asymmetric barrel vault cover the first terminal, sorter and
# customs. Skylights expose strips of blue; the transfer across claim 03 is
# deliberately open. Wide enough for the camera even on the express line.
static func _terminals(d,raw:Array):
	var hull=preload("res://expansion/GalleryContact.gd")
	for span in [[0,6,0],[6,12,1],[12,15,3],[15,raw.size()-1,2]]:
		var knots:Array=[]
		for j in range(span[0],span[1]+1): knots.append(raw[j])
		var path:PackedVector3Array=d.paths(knots,0.0)
		var inner:float=[35.0,33.0,35.0,40.0][span[2]]
		var outer:float=[45.0,54.5,42.0,47.0][span[2]]
		var ceiling:float=[34.5,38.0,36.0,44.0][span[2]]
		var dark:Color=[Color("#50626a"),Color("#3c5257"),Color("#566970"),Color("#647984")][span[2]]
		var facade:=PackedVector3Array()
		var innerwall:=PackedVector3Array()
		var ribbon:=PackedVector3Array()
		for i in path.size():
			var q:=path[i]
			var along:Vector3=(path[mini(i+1,path.size()-1)]-path[maxi(i-1,0)]).normalized()
			var side:=along.cross(Vector3.UP).normalized()
			var y:=ceiling+2.0*sin(PI*float(i)/(path.size()-1))
			ribbon.append(Vector3(q.x,y,q.z))
			facade.append(q+side*outer)
			innerwall.append(q-side*inner)
			# Repetitive structure has a reason: trusses above the circulation
			# area, skylights down its centre, outside louvers acting as sunbreaks.
			if i%4==0 or i==path.size()-1:
				var a:=q-side*inner+Vector3.UP*(y-3.2)
				var b:=q+side*outer+Vector3.UP*(y-3.2)
				# Keep the truss below the flat ceiling skin. It used to
				# pierce the panels partway out from the central skylight.
				var ac:=q-side*8.0+Vector3.UP*(y-1.12)
				var bc:=q+side*8.0+Vector3.UP*(y-1.12)
				for seat: Vector3 in [ac,bc]:
					# A short hanger carries the steel into the roof, instead
					# of making a roof panel look sliced by a whole beam.
					d.rod(seat+Vector3.UP*.31,seat+Vector3.UP*1.16,.28,STEEL)
					d.cube(seat+Vector3.UP*1.05,Vector3(1.28,.16,1.28),SLATE)
				d.beam(a,ac,0.85,0.72,STEEL)
				d.beam(ac,bc,0.85,0.72,SLATE)
				d.beam(bc,b,0.85,0.72,STEEL)
				d.rod(Vector3(a.x,-16.8,a.z),a,0.8,STEEL)
				d.rod(Vector3(b.x,-16.8,b.z),b,0.8,STEEL)
				d.rod(a-Vector3.UP*5.8,a+side*7.0+Vector3.UP,0.32,STEEL)
				d.rod(b-Vector3.UP*5.8,b-side*7.0+Vector3.UP,0.32,STEEL)
				d.beam(ac+side*0.4-Vector3.UP*.41,ac+side*3.8-Vector3.UP*.41,0.55,0.23,SHELL)
		d.strip(ribbon,-inner,-8.0,dark,"GateAtriumRoof")
		hull.mesh(d.world.get_child(-1),"TerminalRoofOrApronContact")
		d.strip(ribbon,8.0,outer,dark,"AirsideVault")
		hull.mesh(d.world.get_child(-1),"TerminalRoofOrApronContact")
		# A wider terrazzo area grounds the building and the carousels.
		var base:PackedVector3Array=d.paths(knots,-17.09-float(span[2])*0.10)
		d.strip(base,-inner-3.0,outer+3.0,Color("#939d99"),"TerminalApron")
		hull.mesh(d.world.get_child(-1),"TerminalRoofOrApronContact")
		for i in facade.size()-1:
			var a:=facade[i]
			var b:=facade[i+1]
			var h:float=ribbon[i].y
			# Opaque distant bands of reflected glass cost no iOS transparency
			# sorting, and read a great deal better than an uninterrupted void.
			for tier in 3:
				var y:float=-13.7+tier*(h+11.0)/3.0
				var tall:float=(h+11.0)/3.0-0.40
				var tone:Color=[Color("#607e87"),Color("#819ca2"),Color("#a2b9b4")][tier]
				d.beam(a+Vector3.UP*(y+tall*0.5),b+Vector3.UP*(y+tall*0.5),0.48,tall,tone)
				d.beam(a+Vector3.UP*(y-0.21),b+Vector3.UP*(y-0.21),0.65,0.48,STEEL)
			var c:=innerwall[i]
			var e:=innerwall[i+1]
			d.beam(c+Vector3.UP*(-7.1),e+Vector3.UP*(-7.1),0.94,19.8,Color("#788482"))
			d.deck_contact(a+Vector3.UP*((h-17.0)*.5),b+Vector3.UP*((h-17.0)*.5),.48,h+17.0,"OuterTerminalGlass")
			if c.distance_squared_to(e) > 0.4:
				d.deck_contact(c+Vector3.UP*(-7.1),e+Vector3.UP*(-7.1),0.94,19.8,"ClaimConnectorGlassWall")
			if i%2==0:
				d.beam(c+Vector3.UP*1.6,e+Vector3.UP*1.6,1.08,2.4,AMBER)
