extends RefCounted
## Maison Minuit: curved galleries on the rim of a midnight courtyard. Wall
## bays, cast iron arms, oculus roofs and the staff lift share the same motifs.
const Set := preload("res://expansion/HotelBaggageDressing.gd")
const PLUM:=Color("#51445c")
const VIOLET:=Color("#786679")
const STUCCO:=Color("#c58e88")
const ROSE:=Color("#a06d74")
const TEAL:=Color("#779e93")
const BRASS:=Color("#e9b46f")
const CREAM:=Color("#ffe5ac")
const RUG:=Color("#a74f61")
const GARDEN:=Color("#516f63")
const BLUE:=Color("#749294")
const SHADE:=Color("#444958")
const MOON:=Color("#f8e8ba")
const JADE:=Color("#a6d5bc")
static func decorate(g: Node3D):
	var d=Set.new(g,"MaisonMinuit")
	var contact=preload("res://expansion/GalleryContact.gd")
	g.player.collision_mask |= contact.LAYER
	var marks:Array=g.TARGETS
	var mounts:Array[Vector3]=[]
	var terrace:Array[Vector3]=[]
	var raw:Array=[Vector3(0,0,25),g.START]
	for mark:Array in marks: raw.append(mark[1])
	raw.append(g.FINISH)
	raw.append(g.FINISH+Vector3(-1,0,-32))
	var path=d.paths(raw,-17.96)
	# A broad but winding floor of tesserae. Its brass pinstripes lead up to the lift.
	d.strip(path,-20.0,21.0,TEAL,"CrescentTerrazzo")
	contact.mesh(d.world.get_child(-1),"TerrazzoContact")
	d.strip(d.paths(raw,-17.89),-5.2,5.2,RUG,"GuestRunner")
	for s in [-1,1]:
		d.strip(d.paths(raw,-17.85),s*4.2-0.15,s*4.2+0.15,BRASS,"RunnerStitch")
	# The side you hug alternates. In the first crescent an enclosed garden
	# and roofed gazebo occupy the hollow, not a rectangular wall of scenery.
	_garden(d,Vector3(-17,-17.3,-123),21.0,30.0)
	_garden(d,Vector3(-4,-17.2,-264),15.5,24.5)
	var gazebo:=Vector3(-15,-17.5,-128)
	d.cyl(gazebo+Vector3.UP*1.1,Vector3(14,2.2,14),ROSE)
	for j in 8:
		var a:=j*TAU/8.0
		var q:=gazebo+Vector3(cos(a)*5.2,2,sin(a)*5.2)
		d.cyl(q+Vector3.UP*5.5,Vector3(0.65,11,0.65),CREAM)
	d.obj("cone",gazebo+Vector3.UP*15.5,Vector3(16,8.2,16),PLUM)
	d.ball(gazebo+Vector3.UP*20.7,Vector3(1.6,2.6,1.6),BRASS)
	# Facades are groups of fan bays, not four enclosing walls. Their warm
	# windows follow the bend and the occupied floors climb over the courtyard.
	for j in range(0,marks.size()):
		var pos:Vector3=marks[j][1]
		var next:Vector3=g.FINISH if j==marks.size()-1 else marks[j+1][1]
		var before:Vector3=g.START if j==0 else marks[j-1][1]
		var front:Vector3=(next-before)*Vector3(1,0,1)
		front=front.normalized()
		var side:Vector3=front.cross(Vector3.UP)
		var bank:float=-1.0 if j<8 else 1.0
		side*=bank
		var mount:=pos+side*(22.5 if j not in [4,5,6] else 25.0)
		mounts.append(mount)
		terrace.append(mount+side*2.6)
		var yaw:=atan2(side.x,side.z)
		var face_basis:=Basis(Vector3.UP,yaw)
		var floors:=2 if j<3 else (3 if j<10 else 4)
		_fan_bay(d,mount,face_basis,floors,j)
		# The canopy stays high for the swinging line; the original diagonal
		# stays ended in empty air above each fan bay roof.
		var mast_foot:=Vector3(mount.x,-17.3,mount.z)+side*1.35
		var mast_top:=mount+Vector3.UP*2.8
		d.rod(mast_foot,mast_top,.78,PLUM)
		d.rod(mast_top-Vector3.UP*7.1,mount-Vector3.UP*4.3,.36,BRASS)
		# Each mint grip is a brass-tipped real awning, mounted from the side.
		d.rod(mount+Vector3.UP*2.8,pos+side*5.4+Vector3.UP*0.45,0.34,PLUM)
		d.rod(mount-Vector3.UP*4.3,pos+side*5.9,0.25,BRASS)
		for dx in [-1,1]:
			d.ball(pos+Vector3(dx*5.8,0.10,0),Vector3(1.0,1.18,1.0),BRASS)
		if j in [2,7,10,13]:
			var num: String=["I","II","III","IV"][[2,7,10,13].find(j)]
			var label:=pos+Vector3(0,2.2,-0.8)
			d.cube(label,Vector3(5.0,2.75,0.42),PLUM)
			d.text(label+Vector3(0,0,0.25),num,2.1,CREAM)
	# Continuous, curved stone gallery and balcony bands explicitly link the
	# scalloped bays into one hotel. The roofed rotunda is a pace-setter on
	# the first bend, not an obstruction hanging in front of a catch.
	for span in [[0,7,1],[8,13,-1]]:
		var ring:Array=[]
		for j in range(span[0],span[1]+1):ring.append(terrace[j])
		var rail_side:float=span[2]
		var ribbon=d.paths(ring,-16.96)
		for f in 3:
			var y:float=-14.7+8.5*f
			var middle:=PackedVector3Array()
			var hline:=PackedVector3Array()
			for q:Vector3 in ribbon:
				middle.append(Vector3(q.x,y,q.z))
				hline.append(Vector3(q.x,y-0.74,q.z))
			d.strip(middle,-5.4,5.4,PLUM,"CurveGalleryWalk")
			d.strip(hline,-5.4,5.4,ROSE,"CurveGallerySoffit")
			for i in middle.size()-1:
				d.deck_contact(middle[i]-Vector3.UP*0.42,middle[i+1]-Vector3.UP*0.42,10.8,0.72,"StoneGalleryFloor")
			var edge:=PackedVector3Array()
			for i in ribbon.size():
				var tangent:Vector3=(ribbon[mini(i+1,ribbon.size()-1)]-ribbon[maxi(i-1,0)]).normalized()
				var q:Vector3=middle[i]+tangent.cross(Vector3.UP)*5.4*rail_side
				edge.append(q)
				if i%2==0:
					d.rod(q,q+Vector3.UP*1.4,0.18,BRASS)
			for i in edge.size()-1:
				d.beam(edge[i]-Vector3.UP*0.32,edge[i+1]-Vector3.UP*0.32,0.47,0.78,STUCCO)
				d.rod(edge[i]+Vector3.UP*1.4,edge[i+1]+Vector3.UP*1.4,0.20,BRASS)
	# Crescent hotel tower rises over the earlier little garden gazebo.
	var rotunda:=Vector3(-10,-18.0,-142)
	d.cyl(rotunda+Vector3.UP*16,Vector3(15.0,31.8,15.0),ROSE)
	for y in [6.0,12.0,19.0,26.0,30.0]:
		d.cyl(rotunda+Vector3.UP*y,Vector3(16.0,0.72,16.0),BRASS)
		for i in 8:
			var ang:=i*TAU/8.0
			var w:=rotunda+Vector3(sin(ang)*7.45,y-2.8,cos(ang)*7.45)
			d.cube(w,Vector3(2.1,3.7,0.44),PLUM,ang)
			d.cube(w+Vector3(sin(ang)*0.25,0,cos(ang)*0.25),Vector3(1.2,2.75,0.17),CREAM,ang)
	d.obj("ell",rotunda+Vector3.UP*32.3,Vector3(15.6,8.6,15.6),PLUM)
	d.rod(rotunda+Vector3.UP*34,rotunda+Vector3.UP*41,0.4,BRASS)
	var marquee:=Vector3(-15.9,9.7,-135.0)
	d.cube(marquee,Vector3(5.6,19.0,1.45),PLUM,-0.26)
	d.cube(marquee+Vector3(-2.55,0,0.56),Vector3(0.26,19.0,0.34),BRASS,-0.26)
	d.cube(marquee+Vector3(2.55,0,0.9),Vector3(0.26,19.0,0.34),BRASS,-0.26)
	for i in 5:
		d.text(marquee+Vector3(-0.20,6.65-i*3.30,0.84),"HOTEL"[i],2.85,CREAM,-0.26)
	# Lift is recognisable even from its lower approach: two diagonal brass
	# guide tracks, a permanent call sign and a tiny uniformed ghost attendant.
	var start:Vector3=g.LIFT_BOARD
	var end:Vector3=g.LIFT_TOP
	for side in [-1,1]:
		var off:=Vector3(side*5.8,2,0)
		d.rod(start+off+Vector3(0,-1,3),end+off+Vector3(0,1,-3),0.25,BRASS)
		var rail_end:=start+off+Vector3(0,-1,3)
		d.rod(Vector3(rail_end.x,-18.0,rail_end.z),rail_end,.72,PLUM)
		d.rod(rail_end,start+Vector3(side*4.5,3.7,-2.3),.38,BRASS)
	d.cube(start+Vector3(0,3.7,-2.3),Vector3(10.5,2.5,0.5),PLUM)
	d.text(start+Vector3(0,3.7,-2.02),"EXPRESS  ↑",1.55,CREAM)
	_lift_car(g,d)
	var suite:Vector3=g.FINISH
	# An attached roof suite, not a piece of balcony floating above a
	# suddenly truncated carpet. Mass sits BEHIND the roll's final approach.
	var suite_back := Vector3(suite.x,-5.0,suite.z-21.4)
	d.rounded(suite_back,Vector3(28,25.8,21.5),5.2,ROSE,"PenthouseMasonry")
	var wall := BoxShape3D.new()
	wall.size = Vector3(24.8,24.0,15.0)
	d.contact(suite_back + Vector3.BACK*-1.2,wall,Basis.IDENTITY,"SolidSuiteWing")
	d.rounded(suite_back+Vector3.UP*12.8,Vector3(30,1.45,23.7),4.0,PLUM,"SlateCoping")
	for off: float in [-8.4,0.0,8.4]:
		var jamb := suite_back + Vector3(off,2.1,9.6)
		d.rounded(jamb,Vector3(4.2,7.8,0.44),0.22,PLUM,"TallSuiteRecess")
		d.rounded(jamb+Vector3(0,0.18,0.28),Vector3(2.7,5.7,0.17),0.08,CREAM,"WindowsOfTheSuite")
	for side: float in [-1.0,1.0]:
		var base := suite+Vector3(side*8.8,-17.8,-5.4)
		d.rod(Vector3(base.x,-18.0,base.z),base+Vector3.UP*12.6,1.55,PLUM)
		d.cyl(base + Vector3.UP*12.6,Vector3(2.08,0.94,2.08),BRASS)
		d.rod(base + Vector3.UP*7.0,suite+Vector3(side*7.7,-5.2,-13.4),0.45,ROSE)
	d.rounded(suite+Vector3(0,-5.7,-4),Vector3(25,1.6,19),6.8,PLUM,"PenthouseTerrace")
	d.rounded(suite+Vector3(0,-4.94,-4),Vector3(23.8,0.35,18),7.2,STUCCO,"PenthouseParapet")
	d.cube(suite+Vector3(0,2.0,-8.0),Vector3(14,10,1.0),ROSE)
	var portal:=BoxShape3D.new();portal.size=Vector3(14,10,1.0)
	d.contact(suite+Vector3(0,2,-8),portal,Basis.IDENTITY,"SuiteEntryContact")
	d.cube(suite+Vector3(0,2.1,-7.4),Vector3(7.5,9,0.48),PLUM)
	d.cube(suite+Vector3(0,7.6,-7.5),Vector3(14.8,2.3,0.9),PLUM)
	d.text(suite+Vector3(0,7.6,-6.98),"THE LOO SUITE",1.4,CREAM)
	# Far cupolas and moon complete the silhouette, outside the actual flight.
	for i in 5:
		var x:=(-95.0 if i%2==0 else 84.0)+9.0*sin(i*3)
		var p:=Vector3(x,0,-45.0-i*71)
		d.cyl(p,Vector3(16,35+i%3*7,16),VIOLET)
		d.obj("cone",p+Vector3.UP*(22+i%3*3.5),Vector3(18,15,18),PLUM)
		d.ball(p+Vector3.UP*(30+i%3*3.5),Vector3(1,2,1),BRASS)
	d.ball(Vector3(136,99,-363),Vector3(26,26,23),MOON)
	d.seal()
	var hull=preload("res://expansion/GalleryContact.gd")
	for item in d.world.find_children("*","MeshInstance3D",false,false):
		if item.name in ["PenthouseMasonry","PenthouseTerrace","PenthouseParapet","SlateCoping"] or String(item.name).begins_with("TallSuiteRecess") or String(item.name).begins_with("WindowsOfTheSuite"):
			hull.mesh(item,"SuiteSurfaceContact")

static func _garden(d,center:Vector3,rx:float,rz:float):
	d.ellipse_contact(center,rx,rz,1.8,"CourtyardGarden")
	d.cyl(center,Vector3(rx*2,1.8,rz*2),ROSE)
	d.cyl(center+Vector3.UP,Vector3(rx*1.86,0.6,rz*1.90),GARDEN)
	d.cyl(center+Vector3.UP*1.42,Vector3(rx*0.77,0.25,rz*0.74),BLUE)
	for j in 10:
		var a:=j*TAU/10
		var q:=center+Vector3(cos(a)*rx*0.78,2.3,sin(a)*rz*0.82)
		d.ball(q,Vector3(4.7,4,4),GARDEN.darkened(0.05 if j%2 else 0.14))
		if j%3==1:
			d.rod(q,q+Vector3.UP*9.4,0.32,PLUM)
			d.ball(q+Vector3.UP*9.6,Vector3(1.5,2.1,1.5),CREAM)

static func _fan_bay(d,mount:Vector3,b:Basis,floors:int,j:int):
	# Local +z points away from the playable lane. Front face is at -z.
	var base:=Vector3(mount.x,-17.3,mount.z)
	var h:=8.5*floors+5.4
	var yaw:=b.get_euler().y
	var w:=18.0 if j in [1,6,9] else 22.2
	d.cube(base+b*Vector3(0,h*0.5,4),Vector3(w,h,8.0),ROSE if j%3==1 else STUCCO,yaw)
	var facade:=BoxShape3D.new()
	facade.size=Vector3(w,h,8.0)
	d.contact(base+b*Vector3(0,h*.5,4),facade,b,"FanBayMasonry")
	d.cyl(base+b*Vector3(w*0.42,h*0.5,2.7),Vector3(6.6,h,6.6),ROSE)
	d.obj("cone",base+b*Vector3(w*0.42,h+3.1,2.7),Vector3(7.6,6.4,7.6),PLUM)
	var tower:=CylinderShape3D.new();tower.radius=3.3;tower.height=h
	d.contact(base+b*Vector3(w*.42,h*.5,2.7),tower,Basis.IDENTITY,"TurretContact")
	var cap:=ConvexPolygonShape3D.new();var verts:=PackedVector3Array()
	for i in 12:
		var angle:=TAU*i/12.0
		var dir:=Vector3(sin(angle),0,cos(angle))
		verts.append(dir*3.8+Vector3.DOWN*3.2)
		verts.append(dir*.38+Vector3.UP*3.2)
	cap.points=verts
	d.contact(base+b*Vector3(w*.42,h+3.1,2.7),cap,Basis.IDENTITY,"TurretRoofContact")
	for f in floors:
		var fy:=f*8.5+5.8
		d.cube(base+b*Vector3(0,fy-3.6,-0.8),Vector3(w+1.5,0.6,2.3),PLUM,yaw)
		var sill:=BoxShape3D.new();sill.size=Vector3(w+1.5,.6,2.3)
		d.contact(base+b*Vector3(0,fy-3.6,-.8),sill,b,"StoneSillContact")
		for col in [-1,0,1]:
			var x:float=col*w*0.29
			d.cube(base+b*Vector3(x,fy,0),Vector3(3.8,5.9,0.8),PLUM,yaw)
			d.cube(base+b*Vector3(x,fy+0.3,-0.48),Vector3(2.75,4.25,0.32),CREAM if (j+f+col)%4 else TEAL,yaw)
			d.cube(base+b*Vector3(x,fy+0.3,-0.70),Vector3(0.22,4.30,0.15),ROSE,yaw)
		d.cube(base+b*Vector3(0,fy+2.9,0),Vector3(w+0.70,0.38,1.4),BRASS,yaw)
	d.cube(base+b*Vector3(0,h+0.1,3),Vector3(w+1.3,0.85,9.5),PLUM,yaw)

static func _lift_car(g,d):
	var car:Node3D=g.lift
	for sx in [-1,1]:
		for sz in [-1,1]:
			var rail=g.box(Vector3(sx*4.0,-2.3,sz*2.5),Vector3(0.26,4.2,0.26),BRASS,"",car)
			rail.set_meta("solid_fixture",true)
	var rug=g.box(Vector3(0,-4.6,0),Vector3(8.5,0.6,5.5),RUG,"",car)
	rug.set_meta("solid_fixture",true)
	preload("res://expansion/GalleryContact.gd").mesh(rug,"LiftFloorContact")
	# An undulating hem instead of a floating ball: mesh is intentionally opaque.
	var body:=SurfaceTool.new()
	body.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rings:Array=[]
	for j in 4:
		var ring:=PackedVector3Array()
		for i in 12:
			var a:=TAU*i/12.0
			var r:float=[0.12,0.82,1.02,1.25][j]
			var y:float=[-0.9,-1.6,-2.5,-3.5][j]+(0.23*cos(4*a) if j==3 else 0.0)
			ring.append(Vector3(cos(a)*r,y,sin(a)*r*0.80))
		rings.append(ring)
	for j in 3:
		for i in 12:
			var n:=(i+1)%12
			for p:Vector3 in [rings[j][i],rings[j+1][n],rings[j][n],rings[j][i],rings[j+1][i],rings[j+1][n]]: body.add_vertex(p)
	body.generate_normals()
	var sheet:=MeshInstance3D.new()
	sheet.name="NightPorter"
	sheet.mesh=body.commit()
	sheet.material_override=d.coat(MOON)
	sheet.set_meta("solid_fixture",true)
	car.add_child(sheet)
	for dx in [-0.31,0.31]:
		var eye=g.box(Vector3(dx,-1.8,0.72),Vector3(0.17,0.38,0.18),PLUM,"",car)
		eye.set_meta("solid_fixture",true)
