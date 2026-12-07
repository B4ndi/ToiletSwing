extends RefCounted
## Pigment on rigid card, not another invisible hitbox. The paper city,
## the wire handles and moving leaves use the exact same render/collision mesh.
const K := preload("res://expansion/PinMuseumScenery.gd")
const ROUND := preload("res://RoundedCourseMesh.gd")
const SHEET_INK := preload("res://expansion/PaperCityBlueprintSheet.gdshader")
const PLAN := preload("res://expansion/PaperCityBlueprintPlan.png")
const X := Vector3.RIGHT
const Y := Vector3.UP
const Z := Vector3.BACK
const FLOOR := -14.6
const BLUE := Color("#7289bc")
const BASE := Color("#839bbd")
const PALE := Color("#c2d6e7")
const BONE := Color("#faf0d5")
const CREAM := Color("#e1debe")
const SHADOW := Color("#706f93")
const INK := Color("#495778")
const METAL := Color("#9b9eae")
const CORAL := Color("#ef8462")
const PEACH := Color("#f1b68e")
const GOLD := Color("#ffe49b")
const MINT := Color("#a2cfc5")
const FROST := Color("#c6bcdb")
const LEAF := Color("#d8a47d")
const EDGE := Color("#c78361")

static func solid(node: MeshInstance3D,name_: String,group := "fixture") -> MeshInstance3D:
	var b := StaticBody3D.new()
	b.name = name_
	b.add_to_group(group)
	node.add_child(b)
	var hit := CollisionShape3D.new()
	var m := node.mesh.create_trimesh_shape()
	m.backface_collision = true
	hit.shape = m
	b.add_child(hit)
	return node

static func stroke(k,a: Vector3,b: Vector3,r: float,col: Color):
	k.rod(a,b,r,col,6)
static func plate(k,pts: Array,thick: float,color: Color,edge: Color):
	var center := Vector3.ZERO
	for p: Vector3 in pts: center += p
	center /= float(pts.size())
	var down := Y*thick
	for j in pts.size():
		var a: Vector3 = pts[j]
		var b: Vector3 = pts[(j+1)%pts.size()]
		k.tri(center,a,b,color,Y)
		k.tri(center-down,a-down,b-down,edge,-Y)
		k.quad(a,b,b-down,a-down,edge,(a+b)*.5-center)

static func wire_loop(k,a: Vector3,rx: float,ry: float,thick: float,tint: Color,n := 12):
	for i in n:
		var p := Vector2.from_angle(TAU*i/n)
		var q := Vector2.from_angle(TAU*(i+1)/n)
		k.rod(a+Vector3(p.x*rx,p.y*ry,0),a+Vector3(q.x*rx,q.y*ry,0),thick,tint,7)

static func grip(g,r: Array) -> MeshInstance3D:
	var k := K.new()
	var y := 2.85
	match String(r[2]):
		"binder":
			for side: float in [-1.,1.]:
				var c := Vector3(0,.19,side*.77)
				k.block(c,Vector3(5.85,1.16,1.42),INK)
				k.rod(Vector3(-2.4,-.43,side*.26),Vector3(2.4,-.43,side*.26),.38,GOLD,8)
				var u := Vector3(-2.16,1.30,side*.72)
				var v := Vector3(-1.56,2.93,side*1.60)
				var w := Vector3(1.56,2.93,side*1.60)
				k.rod(u,v,.28,METAL,8)
				k.rod(v,w,.28,BONE,8)
				k.rod(w,Vector3(2.16,1.30,side*.72),.28,METAL,8)
			k.rod(Vector3(-2.4,.85,0),Vector3(2.4,.85,0),.40,INK,10)
			y = 1.12
		"pin":
			k.rod(Vector3(0,-2.6,0),Vector3(0,.22,0),.24,METAL,7,.42)
			k.rod(Vector3(0,-.21,0),Vector3(0,.88,0),2.35,GOLD,12,2.29)
			k.rod(Vector3(0,.86,0),Vector3(0,2.11,0),1.42,PEACH,10,1.32)
			k.rod(Vector3(0,2.08,0),Vector3(0,2.61,0),2.13,BONE,12,1.9)
			y = 2.55
		"arch":
			# Die-cut pass-through in a heavy folded outline; thick enough to see while moving.
			for i in 10:
				var a := Vector2.from_angle(PI*i/10.)
				var b := Vector2.from_angle(PI*(i+1)/10.)
				var aa := Vector3(a.x*4.0,a.y*3.05-.98,0)
				var bb := Vector3(b.x*4.0,b.y*3.05-.98,0)
				var t := aa.direction_to(bb)
				k.block((aa+bb)*.5,Vector3(aa.distance_to(bb)+.13,1.10,1.8),GOLD,Basis(t,Vector3(-t.y,t.x,0),Z))
			for side: float in [-1.,1.]:
				k.block(Vector3(side*3.94,-1.61,0),Vector3(1.1,1.3,1.8),BONE)
				k.block(Vector3(side*3.94,-2.24,.38),Vector3(1.76,.26,2.14),PEACH)
			y = 2.48
		"triangle":
			var points := [Vector3(-3.65,-1.53,0),Vector3(3.68,-1.53,0),Vector3(1.07,2.7,0)]
			for i in 3:
				var a: Vector3 = points[i]
				var b: Vector3 = points[(i+1)%3]
				var q := a.direction_to(b)
				k.block((a+b)*.5,Vector3(a.distance_to(b)+.15,1.05,1.83),BONE if i==0 else GOLD,Basis(q,Vector3(-q.y,q.x,0),Z))
			for i in 5:
				k.block(Vector3(-2.40+i*.68,-1.36,.941),Vector3(.083,.33,.066),INK)
			y = 2.89
		"bulldog":
			k.block(Vector3(0,.38,0),Vector3(4.79,1.54,2.3),INK)
			k.block(Vector3(0,-.53,.18),Vector3(5.08,.53,2.5),GOLD)
			k.rod(Vector3(-2.4,.58,1.12),Vector3(2.4,.58,1.12),.35,METAL,8)
			k.rod(Vector3(0,.76,0),Vector3(0,1.72,0),.95,METAL,8,1.13)
			wire_loop(k,Vector3(0,2.52,0),1.43,1.1,.29,BONE,10)
			y = 3.70
		"staple":
			k.rod(Vector3(-3.73,.56,0),Vector3(3.73,.56,0),.55,GOLD,8)
			for side: float in [-1.,1.]:
				k.rod(Vector3(side*3.66,.56,0),Vector3(side*3.66,-2.11,.26),.55,BONE,8)
				k.rod(Vector3(side*3.66,-2.11,.26),Vector3(side*3.10,-2.50,.72),.49,METAL,8)
				k.block(Vector3(side*2.91,-2.43,1.15),Vector3(1.74,.42,1.87),SHADOW)
			y = 1.08
		"wing":
			var q1 := Vector3(-3.9,.88,0)
			var q2 := Vector3(0.,-.3,.0)
			var q3 := Vector3(4.0,1.68,0)
			for pts: Array in [[q1,q2],[q2,q3]]:
				var t: Vector3 = pts[0].direction_to(pts[1])
				k.block((pts[0]+pts[1])*.5,Vector3(pts[0].distance_to(pts[1])+.12,1.62,2.06),GOLD,Basis(t,Vector3(-t.y,t.x,0),Z))
			k.rod(Vector3(0,.38,0),Vector3(0,1.85,0),.45,METAL,8)
			y = 1.82
		"tab":
			wire_loop(k,Vector3(0,-.49,0),3.03,2.20,.69,CORAL,14)
			k.block(Vector3(0,2.28,0),Vector3(2.63,1.38,1.65),CORAL)
			k.block(Vector3(0,2.96,0),Vector3(2.72,.25,1.69),BONE)
			k.block(Vector3(0,-2.82,.39),Vector3(1.57,.48,.59),BONE)
			y = 3.03
	var out := solid(k.flush(g,r[0]),"VisibleGrip")
	out.position = r[1]
	var yaw := 0.
	if r in g.ENTRY:
		yaw = -.19*g.ENTRY.find(r)
	elif r in g.BYPASS:
		yaw = -.55-.49*g.BYPASS.find(r)
	elif r in g.EXIT:
		yaw = 2.05+.39*g.EXIT.find(r)
	else:
		yaw = -1.12
	out.rotation.y = yaw
	out.set_meta("mount",out.position+Y*y)
	return out

static func paper_room(g):
	var k := K.new()
	var c := Vector3(82,FLOOR,-31)
	var outline := ROUND.rounded_rect(Vector2(344,263),21.0)
	var top: Array = []
	for p: Vector2 in outline: top.append(c+Vector3(p.x,0,p.y))
	plate(k,top,.62,BLUE,INK)
	var paper := solid(k.flush(g,"SolidDraftingPaper"),"BoardContact","break_floor")
	var finish := ShaderMaterial.new()
	finish.shader = SHEET_INK
	finish.set_shader_parameter("plan",PLAN)
	paper.material_override = finish
	var env := K.new()
	for i in top.size():
		var a: Vector3 = top[i]
		var b: Vector3 = top[(i+1)%top.size()]
		var n := c-(a+b)*.5
		for strip: Array in [[-1.,.45,BONE],[.45,1.64,CREAM],[1.64,3.15,SHADOW],[3.15,27.,Color("#acb9ce")],[27.,29.,Color("#b7c6da")],[29.,63.,Color("#a6b2ce")]]:
			env.quad(a+Y*strip[0],b+Y*strip[0],b+Y*strip[1],a+Y*strip[1],strip[2],n)
		env.tri(c+Y*72.,a+Y*63.,b+Y*63.,Color("#c5cee1"),-Y)
	solid(env.flush(g,"RolledMapMarginAndLid"),"RoomContact")
static func standing_building(k,o: Vector3,w: float,d: float,h: float,a: float,paper: Color,cap: Color,form: int):
	var u := Basis(Y,a)
	var shell := [Vector3(-w/2,0,-d/2),Vector3(w/2,0,-d/2),Vector3(w/2,0,d/2),Vector3(-w/2,0,d/2)]
	if form==2:
		shell = []
		for i in 8:
			var t := TAU*i/8.
			shell.append(Vector3(cos(t)*w*.55,0,sin(t)*d*.55))
	for j in shell.size():
		var p: Vector3 = shell[j]
		var q: Vector3 = shell[(j+1)%shell.size()]
		var a0 := o+u*p
		var b0 := o+u*q
		var n := (u*(p+q)).normalized()
		k.quad(a0,b0,b0+Y*h,a0+Y*h,paper.darkened(.13) if j%2==0 else paper,n)
		var columns := 2 if form==2 else 3
		for c in columns:
			for floor_ in range(1,3 if h<14 else 4):
				var t := a0.lerp(b0,(c+.61)/float(columns+.22))+n*.055+Y*h*(float(floor_)/(3.7 if h<14 else 4.8))
				var d0 := a0.direction_to(b0)
				var bf := Basis(d0,Y,d0.cross(Y)).orthonormalized()
				k.block(t,Vector3(minf(1.70,a0.distance_to(b0)*.18),1.22,.17),INK,bf)
				k.block(t+Y*.71,Vector3(minf(2.,a0.distance_to(b0)*.21),.23,.21),BONE,bf)
		var fold := a0.lerp(b0,.11)+n*.024
		k.rod(fold+Y*.18,fold+Y*(h-.22),.085,cap,6)
		if form==2:
			k.tri(a0+Y*h,b0+Y*h,o+Y*(h+2.25),cap,Y)
			k.rod(a0+Y*h,b0+Y*h,.16,BONE,6)
			continue
		var aa := o+u*Vector3(clampf(p.x,-w*.31,w*.31),h+(3.0 if form==1 else 2.3),0)
		var bb := o+u*Vector3(clampf(q.x,-w*.31,w*.31),h+(3.0 if form==1 else 2.3),0)
		k.quad(a0+Y*h,b0+Y*h,bb,aa,cap if j%2==0 else cap.darkened(.12),Y)
		k.rod(a0+Y*h,b0+Y*h,.125,BONE,6)
		if j%2==0:k.rod(aa,bb,.14,BONE,6)
	# Folded foot tabs and small tracing pad match the prototype's flat base.
	k.block(o+Y*.12,Vector3(w+2.,.24,d+2.),paper.darkened(.24),u)
	for sg: float in [-1.,1.]:
		k.block(o+u*Vector3(sg*(w*.50+.78),.24,0),Vector3(2.28,.46,d*.61),BONE,u)

static func buildings(g):
	var k := K.new()
	# Grouped skyline instead of putting buildings in successful swing lanes.
	for b: Array in [
		[-27.,-45.,15.,12.,19.,-.1,BONE,PEACH,0],[-28.,-68.,17.,13.,26.,-.24,FROST,BONE,1],[-9.,-95.,12.,17.,14.,.34,MINT,CREAM,0],
		[26.,-108.,14.,15.,18.,.22,PEACH,BONE,2],[51.,-112.,22.,15.,26.,.24,CREAM,FROST,1],[69.,-119.,11.,12.,17.,-.33,FROST,CREAM,0],
		[82.,-133.,15.,13.,22.,-.12,MINT,CREAM,1],[111.,-139.,17.,16.,25.,.1,PEACH,BONE,2],[135.,-140.,14.,10.,15.,-.13,CREAM,FROST,0],
		[166.,-108.,15.,15.,21.,.27,FROST,BONE,2],[184.,-94.,15.,16.,27.,.19,BONE,PEACH,1],[189.,-69.,12.,11.,17.,-.07,PEACH,CREAM,0],
		[203.,-30.,12.,14.,25.,.21,MINT,CREAM,0],[207.,-7.,15.,16.,22.,.36,FROST,CREAM,2],[195.,18.,16.,13.,17.,-.18,CREAM,PEACH,1],
		[171.,47.,15.,13.,16.,.3,PEACH,CREAM,0],[147.,52.,14.,12.,15.,-.16,MINT,BONE,0],[85.,10.,16.,11.,16.,.09,MINT,BONE,2],
		[47.,-28.,16.,14.,13.,-.21,PEACH,CREAM,2],[67.,-35.,18.,14.,20.,-.11,CREAM,FROST,1],[122.,-92.,11.,10.,7.,.19,FROST,CREAM,2],
		[100.,-87.,12.,13.,12.,.12,BONE,PEACH,1],[29.,-14.,11.,13.,15.,.08,FROST,BONE,1],[14.,13.,13.,10.,13.,-.2,CREAM,PEACH,2]
	]:
		standing_building(k,Vector3(b[0],FLOOR+.02,b[1]),b[2],b[3],b[4],b[5],b[6],b[7],b[8])
	solid(k.flush(g,"CreasedPaperStreetBlocks"),"Buildings")

static func support(k,s: Vector3,m: Vector3,look: Vector3,st: int):
	var sh := Color("#b6b3be")
	var cross := look.cross(Y).normalized()
	var knee := s+Y*(m.y-s.y-4.7)
	var neck := m+Y*4.
	var pad_rot := atan2(cross.x,cross.z)
	k.block(s+Y*.29,Vector3(7.4,.58,5.2),CREAM,Basis(Y,pad_rot))
	k.block(s+Y*.69,Vector3(5.9,.23,4.16),FROST,Basis(Y,pad_rot))
	for sg: float in [-1.,1.]:
		var bottom := s+Y*.77+cross*sg*1.7
		var up := knee+cross*sg*.73
		var bow := s.lerp(m,.66)+Y*((m.y-s.y)*.34+3.60)+cross*sg*.57
		k.rod(bottom,up,.34,sh,7,.44)
		k.rod(up,bow,.38,BONE,7)
		k.rod(bow,neck+cross*sg*.55,.34,BONE,7)
		k.rod(neck+cross*sg*.55,m+cross*sg*.16,.34,sh,7)
		if st%2==0:
			k.quad(bottom+cross*.05,up+cross*.05,bottom+look*2.8+cross*.05,bottom+look*1.3+cross*.05,FROST,cross)
	var hub := neck.lerp(knee,.4)
	k.rod(hub-cross*.79,hub+cross*.79,1.0,INK,8)
	k.rod(neck-cross*.77,neck+cross*.77,.72,PEACH,8)

static func civic_support(k,m: Vector3):
	# Give the outside hairpin a lateral cantilever with no upper post in its
	# crest. A visible folded gusset connects it directly to the paper wing.
	var leg := Vector3(m.x+25.,FLOOR+.02,m.z-1.6)
	var seat := Vector3(leg.x-2.0,m.y+1.08,leg.z+.11)
	k.block(leg+Y*.34,Vector3(8.4,.67,6.5),CREAM)
	k.block(leg+Y*.75,Vector3(6.0,.15,4.8),PEACH)
	for z: float in [-.68,.68]:
		k.rod(leg+Vector3(1.0,.82,z*2),seat+Z*z,.52,CREAM,8)
		k.rod(seat+Z*z,m+Vector3(.3,.11,z*.40),.33,BONE,8)
		k.rod(seat+Vector3(.2,-3.7,z),seat+Vector3(-7.,.05,z),.34,PEACH,7)
	k.block(m+Vector3(.56,.24,0),Vector3(1.27,.67,1.61),METAL)
	k.rod(seat-Z*1.02,seat+Z*1.02,.80,INK,8)

static func furniture(g):
	var k := K.new()
	var ordinal := 0
	for row: Array in g.ENTRY+g.BYPASS+[g.TAB]+g.EXIT:
		var fixture: MeshInstance3D = g.get_node(NodePath(row[0]))
		var m: Vector3 = fixture.get_meta("mount")
		var off := Vector3(-4,0,19)
		if row in g.BYPASS: off = Vector3(4,0,-27)
		if row == g.BYPASS[3]:
			civic_support(k,m)
			continue
		if row == g.TAB: off = Vector3(2,0,20)
		if row in g.EXIT: off = Vector3(26,0,-6)
		# The return staple sits over a low regrab. Plant its yoke beyond
		# the street rather than underneath the compact return arc.
		if row == g.EXIT[4]: off = Vector3(3,0,25)
		if row == g.EXIT[5]: off = Vector3(4,0,17)
		var s := m+off
		s.y = FLOOR+.02
		support(k,s,m,-off.normalized(),ordinal)
		ordinal += 1
	# A ribbed cutting ruler doubles as long skyline at board's boundary.
	for slot in 2:
		var p := Vector3(99+slot*19,FLOOR+.36,-149+slot*3)
		k.block(p,Vector3(111,1.0,6.45),CREAM,Basis(Y,.045))
		for i in 20:
			var t := p+Basis(Y,.045)*Vector3(-51+i*5.21,.511,(.38 if i%2==0 else .67))
			k.block(t,Vector3(.11,.046,3.85 if i%2==0 else 2.31),INK)
	# Compass and two roll ends firmly seated on the left hand side.
	var q := Vector3(-48,FLOOR+.03,-16)
	for sg: float in [-1.,1.]:
		var p := q+Vector3(sg*8.1,.24,0)
		k.rod(p,p+Y*.62,3.4,INK,12)
		k.rod(p+Y*.62,q+Vector3(0,19,0),.57,BONE,7)
	k.rod(q+Vector3(-2.14,19,0),q+Vector3(2.14,19,0),1.12,METAL,9)
	k.rod(q+Y*19.1,q+Y*24.8,.94,PEACH,9,.64)
	solid(k.flush(g,"DraftingYokesAndScaleTools"),"PlantedSupports")

static func street_mount(g):
	var k := K.new()
	var p: Vector3 = g.STREET_BASE
	var pose := Basis(Y,deg_to_rad(g.FOLD_YAW))
	var right := pose.x
	var back := pose.z
	var base := p+back*4.1
	base.y = FLOOR+.025
	k.block(base+Y*.37,Vector3(16.9,.74,12.4),CREAM,pose)
	for sg: float in [-1.,1.]:
		var shoe := base+right*sg*4.5+Y*.74
		var upper := p+right*sg*4.5+Vector3.DOWN*.48+back*.16
		var butt := shoe+back*4.9
		var facade := sg*right
		var far := butt+right*sg*.52
		k.quad(shoe,upper,upper+back*1.42,butt,BONE,facade)
		k.quad(shoe-right*sg*.55,upper-right*sg*.55,upper-right*sg*.55+back*1.42,butt-right*sg*.55,LEAF,-facade)
		k.rod(shoe,upper,.48,EDGE,8)
		k.rod(upper+back*1.43,far,.42,PEACH,8)
		k.rod(shoe,far,.42,EDGE,8)
		k.block(upper+back*.30-Y*.93,Vector3(2.2,1.88,3.43),BONE,pose)
	k.rod(p-right*4.98,p+right*4.98,.71,EDGE,10)
	for side: float in [-1.,1.]:
		var end := p+right*4.94*side
		k.rod(end,end+right*.42*side,.87,GOLD,10)
	solid(k.flush(g,"FoldOutStreetSaddle"),"FixedHinge")
	var light := K.new()
	var m: Vector3 = g.TAB[1]+Vector3(0,2.94,.8)
	light.block(m,Vector3(.72,.29,.24),GOLD)
	g.switch_lamp = light.flush(g,"SunlitPullMarker")
	g.switch_lamp.hide()

static func make_folds(g):
	var l: float = g.LEAF_LENGTH
	for i in 3:
		var k := K.new()
		# Three thick folded strips with profile and perforated-looking scores.
		# Don't draw a decorative fake road over the actual solid leaves.
		k.block(Vector3(0,0,-l*.50),Vector3(6.40,.46,l-.14),PEACH if i%2==0 else CORAL)
		for side: float in [-1.,1.]:
			k.block(Vector3(side*2.74,.259,-l*.5),Vector3(.44,.10,l-.30),GOLD)
			k.block(Vector3(side*3.01,-.26,-l*.5),Vector3(.41,.11,l-.28),BONE)
		# The underside is visible from the rider's cut-through. The long
		# arrow and metric ticks make the leaf look printed, not an arm.
		for side: float in [-1.,1.]:
			var a := Vector3(0,side*.236,-8.2)
			var b := Vector3(1.36,side*.236,-6.12)
			var c := Vector3(-1.36,side*.236,-6.12)
			k.tri(a,b,c,GOLD,Y*side)
			k.quad(c+X*.87,b-X*.87,b+Vector3(-.87,0,3.7),c+Vector3(.87,0,3.7),GOLD,Y*side)
			for j in 5:
				for edge: float in [-1.,1.]:
					var t := Vector3(edge*(1.91+(j%2)*.22),side*.237,-1.2-j*1.81)
					k.quad(t,t+X*edge*.66,t+X*edge*.66-Z*.075,t-Z*.075,BONE,Y*side)
		# Hinge barrel holds the next sheet at the edge; the joints don't vanish.
		k.rod(Vector3(-3.27,0,0),Vector3(3.27,0,0),.36,EDGE,10)
		for end: float in [-1.,1.]:
			k.rod(Vector3(end*2.87,0,0),Vector3(end*3.34,0,0),.48,GOLD,10)
		var n := solid(k.flush(g,"ScoredStreetLeaf"+str(i+1)),"MovingContact")
		n.get_node("MovingContact").set_meta("pivot",n)
		g.leaves.append(n)
	var tip := K.new()
	tip.rod(Vector3(-3.25,.0,0),Vector3(3.25,.0,0),.63,GOLD,10)
	for sg: float in [-1.,1.]:
		tip.rod(Vector3(sg*3.13,0,0),Vector3(sg*3.47,0,0),.82,BONE,8)
		tip.rod(Vector3(sg*1.2,0,0),Vector3(sg*1.2,-1.04,-.44),.34,EDGE,7)
	tip.rod(Vector3(-1.20,-1.06,-.44),Vector3(1.20,-1.06,-.44),.36,CORAL,7)
	g.tip_mesh = solid(tip.flush(g,g.TIP[0]),"MovingRim")
	g.tip_mesh.get_node("MovingRim").set_meta("pivot",g.tip_mesh)

static func decorate(g):
	paper_room(g)
	buildings(g)
	furniture(g)
	street_mount(g)

static func seal(g,goal: Vector3):
	var k := K.new()
	var v := Vector3(goal.x,FLOOR+.02,goal.z)
	var top := goal-Y*4.0
	k.rod(v,v+Y*.68,5.88,INK,14,5.58)
	k.rod(v+Y*.68,top-Y*.64,2.25,CREAM,10,2.34)
	k.rod(top-Y*.64,top,5.4,CORAL,18)
	k.rod(top-Y*.12,top+Y*.13,4.5,PEACH,18)
	k.ring(top+Y*.14,4.28,4.28,.18,BONE,24)
	var node := solid(k.flush(g,"OfficialPlanRollSeal"),"SealContact","finish_pad")
	node.get_node("SealContact").add_to_group("break_floor")
	# Unfurled signed plan on an A-frame, beyond and behind the real roll.
	var blank := K.new()
	var base := v+Vector3(-15,0,8.)
	var ctr := base+Vector3(0,15,2.0)
	for s: float in [-1.,1.]:
		var foot := base+Vector3(s*3.73,.07,s*4.1)
		var mast := ctr+Vector3(s*4.2,-1.3,1.3)
		blank.rod(foot,mast,.53,METAL,8)
		blank.block(foot+Y*.24,Vector3(4.6,.51,3.1),CREAM)
	blank.block(ctr,Vector3(1.1,10.5,19.),BONE)
	blank.block(ctr+X*.595,Vector3(.18,9.31,17.9),BLUE)
	for zz in 6:
		blank.block(ctr+Vector3(.71,0,-7.7+zz*3.03),Vector3(.054,8.36,.092),PALE)
	for yy in 3:
		blank.block(ctr+Vector3(.73,-3.24+yy*3.15,0),Vector3(.054,.097,17.5),PALE)
	for r: Array in [[-5.,-2.,4.0,2.5],[-2.5,1.7,6.2,2.3],[2.4,-1.0,2.3,5.1],[5.,1.3,3.2,2.0]]:
		var q := ctr+Vector3(.78,r[1],r[0])
		blank.block(q,Vector3(.067,r[3],r[2]),BONE)
	blank.rod(ctr+Vector3(0,-4.64,-9.5),ctr+Vector3(0,-4.64,9.5),.74,PEACH,8)
	blank.rod(ctr+Vector3(0,4.62,-9.5),ctr+Vector3(0,4.62,9.5),.74,PEACH,8)
	solid(blank.flush(g,"SignedBlueprintOnItsEasel"),"PaperAndFrame")
