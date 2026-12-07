extends RefCounted
const Brush:=preload("res://expansion/CanopyDesertScenery.gd")
const WOOD:=Color("#815532")
const COPPER:=Color("#ba7945")
const BARK:=Color("#654735")
const MOSS:=Color("#618957")
const DARK:=Color("#38694f")
const FERN:=Color("#7eae68")
const RAIN:=Color("#b2cd83")
const TIMBER:=Color("#8f6949")
const MANILA:=Color("#e5c185")
const BRASS:=Color("#e2af62")
const VERDIGRIS:=Color("#419187")
const GRIP:=Color("#cbde9e")
const ROOTS:=[Vector3(-9,-28,-116),Vector3(-77,-28,-107),Vector3(-2,-28,-248),Vector3(67,-28,-215),Vector3(-5,-28,-331),Vector3(-68,-28,-178)]
const RADS:=[11.7,8.4,13.4,10.4,8.6,7.3]

static func decorate(game: Node3D,spec: Dictionary):
	var scenery:=Brush.new();var canopy:=Brush.new();var grove:=Brush.new()
	var g: float=spec.floor_y
	# Fern floor, not an unbounded square room. Visible moss follows both
	# meanders, backed by more distant layered crowns rather than grey walls.
	var path:=PackedVector3Array([Vector3(0,g,-1)])
	for r: Array in spec.reach_targets:path.append(Vector3(r[1].x,g,r[1].z))
	path.append(Vector3(spec.goal.x,g,spec.goal.z))
	var smooth:=preload("res://RoundedCourseMesh.gd").sample_line(path,3)
	for j in range(smooth.size()-1):
		var a:=smooth[j];var b:=smooth[j+1]
		var u:=Vector3.UP.cross(b-a).normalized()
		var v:=u if j+2>=smooth.size() else Vector3.UP.cross(smooth[j+2]-b).normalized()
		var w:=108+10*sin(j*.26)
		var w2:=108+10*sin((j+1)*.26)
		scenery.quad(a+u*w,a-u*(w+16),b-v*(w2+16),b+v*w2,Color("#6c8d61"))
		for k in 2:
			var bank:=-1.0 if k==0 else 1.0
			if j%3==0:
				var far:=a+bank*u*(63.0+fmod(j*4.2,31.0))
				forest_silhouette(grove,far,29.0+fmod(float(j*17+k*7),16.0),j+k,bank)
			if j%4==1:
				var fern_at:=a+bank*u*(11.0+fmod(j*7+14*k,17.0))
				fan(grove,fern_at,3.0+float(j%3)*.65,j+k)
	# Six landmark trees, physically grounded. Walkways wrap the trunk,
	# leaving the route-side quadrant open so the next catch stays readable.
	for k in ROOTS.size():
		var base: Vector3=ROOTS[k]; var radius: float=RADS[k]
		hero_tree(scenery,canopy,base,radius,k)
		if k in [0,2,4]:ring_walk(scenery,base+Vector3.UP*(35 if k!=2 else 40),radius+3.6,k*.9)
		var body:=StaticBody3D.new();body.name="KapokCore%d"%k;body.position=base+Vector3.UP*26.0;body.add_to_group("fixture")
		var c:=CollisionShape3D.new();var cyl:=CylinderShape3D.new();cyl.radius=radius*.6;cyl.height=52.0;c.shape=cyl
		body.add_child(c);game.add_child(body)
	for j in spec.reach_targets.size():
		var r: Array=spec.reach_targets[j];var p: Vector3=r[1];var sz: Vector3=r[2]
		var anchor:=game.get_node(String(r[0])) as MeshInstance3D
		Brush.carve_wood(anchor,sz,j)
		anchor.material_override=game.material(TIMBER.lightened(.10) if j%3==0 else WOOD)
		var bc: Vector3=ROOTS[0];var best:=INF
		for t: Vector3 in ROOTS:
			var d:=Vector2(t.x,t.z).distance_squared_to(Vector2(p.x,p.z))
			if d<best:best=d;bc=t
		var toward:=Vector3(bc.x-p.x,0,bc.z-p.z).normalized()
		var mount:=Vector3(bc.x,p.y-5.0,bc.z)
		# Lower bark brackets sit on the OUTSIDE of the climb, never down
		# the centre of the swing. The named game's plate is the only grip.
		if j==0: mount=p+Vector3(17,-2,1);toward=Vector3.RIGHT
		elif j==1: mount=p+Vector3(-18,-4,7);toward=Vector3.LEFT
		var knee:=p+toward*9+Vector3.DOWN*2.1
		scenery.tube(mount,knee,2.2,1.22,BARK,8,j*.22)
		scenery.tube(knee,p+toward*(sz.x*.35),1.30,.96,COPPER,8,j*.22)
		if j<2:
			scenery.tube(Vector3(mount.x,g,mount.z),mount+Vector3.UP*2.7,2.70,1.55,BARK,9)
			fan(canopy,mount+Vector3.UP,5,j)
		for x: float in [-1,1]:
			# Side lashing pairs, keeping the broad centre a stable, quiet target.
			Brush.lashing(scenery,p+Vector3(x*sz.x*.34,0,0),sz.y*.54,sz.z*.419,.18,MANILA)
			Brush.lashing(scenery,p+Vector3(x*sz.x*.39,0,0),sz.y*.54,sz.z*.38,.11,DARK)
		scenery.slab(p+Vector3(0,-sz.y*.5-.095,sz.z*.12),Vector3(sz.x*.61,.07,.52),GRIP)
		if j in [2,5,7,10,12]:
			var root:=mount.lerp(knee,.68)
			fan(canopy,root+Vector3.UP,3.7,j)
	# Breakaway attaches to its own sap-stained socket on the west trunk;
	# bands on the actual branch fall with it instead of hanging in mid-air.
	scenery.tube(Vector3(-76,21,-109),Vector3(-65.4,26,-120),2.4,1.55,BARK,9)
	scenery.tube(Vector3(-67.8,25.8,-118.0),Vector3(-65.5,26,-119.9),1.68,1.49,COPPER,9)
	# Ring-walk crossings off the line: sagging parallel ropes against sky,
	# with each plank perpendicular to travel.
	bridge(scenery,Vector3(-21,8,-113),Vector3(-66,7,-109),3.5)
	# The original shallow footbridge crossed the actual saddle swing at
	# chest height. Lower only its suspended middle; its two ring-walk
	# landings and the genuine wood grips stay where they are.
	bridge(scenery,Vector3(14,12,-243),Vector3(57,14,-221),4.2,10.6)
	bridge(scenery,Vector3(-13,9,-254),Vector3(-18,10,-314),3.6)
	observatory(scenery,spec.goal)
	# Let the observatory overlook a forest, not the end of a green mesh.
	for j: int in range(19):
		var row := int(j / 7)
		var band: float = float(j % 7)
		var foot: Vector3 = spec.goal + Vector3(-88.0+band*27.0+row*10.0,-45.0,-38.0-19.0*row+sin(j*1.81)*11.0)
		forest_silhouette(grove,foot,13.0+8.0*absf(sin(j*1.783)),j,1.0 if j%2 else -1.0)
	grove.finish(game,"HazeAndFernUnderstorey")
	var venue=preload("res://expansion/GalleryContact.gd")
	game.player.collision_mask |= venue.LAYER
	venue.mesh(scenery.finish(game,"KapokFieldStation"),"WalkwayTrunksAndTimberContact")
	canopy.finish(game,"SunlitEmergentCrowns")
	Brush.label(game,Vector3(-20.3,17.9,-320.1),"CANOPY  •  04",Color("#f3dfa7"),.027,.65)

static func forest_silhouette(b,p: Vector3,h: float,j: int,side: float):
	var c:=Color("#87a98c") if j%2 else Color("#759c82")
	b.tube(p,p+Vector3(1.4,h,side),1.4,1.0,Color("#79957a"),7,j*.4)
	for k in 3:
		var a:=k*TAU/3+j*.6
		b.mound(p+Vector3(cos(a)*5,h-.8*k,sin(a)*5),Vector3(11,5.8,10),c.lightened(.035*k),j*.28,7)

static func hero_tree(b,leaves,base: Vector3,r: float,i: int):
	var lean:=Vector3(sin(i*3.2)*2.2,0,cos(i*2.3)*3)
	var upper:=base+lean+Vector3.UP*(58.0+float(i%3)*2)
	b.tube(base,base+Vector3.UP*11,r*1.12,r*.85,BARK,10,.1*i)
	b.tube(base+Vector3.UP*11,upper,r*.85,r*.57,WOOD,10,.1*i)
	for j in 7:
		var a:=TAU*j/7.0+i*.62;var outward:=Vector3(cos(a),0,sin(a));var right:=Vector3.UP.cross(outward)
		var root:=base+outward*(r*2.25)
		var shoulder:=base+Vector3.UP*(10+j%4)+outward*r*.8
		b.tri(root+right*1.2,base+outward*r*.73-right*r*.45,shoulder,COPPER.darkened(.20))
		b.tri(root-right*.95,shoulder,base+outward*r*.75+right*r*.48,BARK)
		if j%2:
			var end:=upper+outward*(r*1.55)+Vector3.UP*(13+(j%3)*2)
			var elbow:=upper+outward*r*.66+Vector3.UP*6
			b.tube(upper,elbow,r*.48,r*.37,WOOD,8,a);b.tube(elbow,end,r*.37,r*.20,COPPER.darkened(.12),8,a)
			leaves.mound(end+Vector3.UP*3,Vector3(13.3,6.3,13),DARK.lightened(.045*(i%3)),a,9)
			leaves.mound(end+outward*3+Vector3.UP*6,Vector3(11.1,5.4,10.3),FERN,a+.5,8)
	var top:=upper+Vector3.UP*18
	leaves.mound(top,Vector3(r*1.57,6.8,r*1.52),MOSS,i*.83,9)
	leaves.mound(top+Vector3(1,4,-1),Vector3(r*1.22,5.3,r*1.22),FERN,i*.61,8)

static func fan(b,p: Vector3,s: float,j: int):
	for k in 6:
		var a:=TAU*k/6+j*.78;var dir:=Vector3(cos(a),0,sin(a));var side:=Vector3.UP.cross(dir)
		var hub:=p+Vector3.UP*.6;var centre:=hub+dir*s*.67+Vector3.UP*s*.72;var tip:=hub+dir*s*1.38+Vector3.UP*s*.25
		b.tri(hub,centre+side*s*.24,tip,FERN if (j+k)%3 else RAIN)
		b.tri(hub,tip,centre-side*s*.26,MOSS)

static func ring_walk(b,p: Vector3,r: float,phase: float):
	for j in 16:
		var a:=phase+TAU*j/16; var c:=phase+TAU*(j+1)/16
		var r1:=Vector3(cos(a),0,sin(a));var r2:=Vector3(cos(c),0,sin(c))
		b.quad(p+r1*(r-1.3),p+r1*(r+1.9),p+r2*(r+1.9),p+r2*(r-1.3),TIMBER.lightened((j%2)*.10))
		var edge:=p+r1*(r+1.9);var next:=p+r2*(r+1.9)
		b.beam(edge-Vector3.UP*.28,next-Vector3.UP*.28,.37,.55,WOOD)
		b.tube(edge,edge+Vector3.UP*2.4,.17,.13,BARK,5)
		b.beam(edge+Vector3.UP*2.15,next+Vector3.UP*2.15,.11,.14,MANILA)

static func bridge(b,a: Vector3,c: Vector3,width: float,sag:=2.6):
	var side:=Vector3.UP.cross(c-a).normalized();var n:=ceili(a.distance_to(c)/2.3)
	# Rope ends need an abutment at the live tree, not just a disconnected
	# line where a walk ends in the gap between its landing and the trunk.
	for end:Vector3 in [a,c]:
		var near:Vector3=ROOTS[0]
		for root:Vector3 in ROOTS:
			if Vector2(root.x-end.x,root.z-end.z).length_squared()<Vector2(near.x-end.x,near.z-end.z).length_squared(): near=root
		var socket:=Vector3(near.x,end.y,near.z)
		b.beam(socket,end,width*.89,.54,WOOD)
		for hand:float in [-1,1]:
			var eye:=end+side*width*.5*hand+Vector3.UP*1.9
			var bolt:=socket+side*width*.5*hand+Vector3.UP*2.7
			b.beam(bolt,eye,.18,.18,MANILA)
	for j in n:
		var t:=float(j)/n;var t2:=float(j+1)/n
		var p:=a.lerp(c,t)-Vector3.UP*sin(PI*t)*sag
		var q:=a.lerp(c,t2)-Vector3.UP*sin(PI*t2)*sag
		b.beam(p.lerp(q,.06),p.lerp(q,.94),width,.35,TIMBER.lightened(.10 if j%2 else .03))
		for sign_side: float in [-1,1]:
			var x:=p+side*width*.5*sign_side;var y:=q+side*width*.5*sign_side
			b.beam(x+Vector3.UP*1.9,y+Vector3.UP*1.9,.14,.14,MANILA)
			if j%2==0:b.beam(x,x+Vector3.UP*1.9,.10,.10,MANILA)

static func observatory(b,goal: Vector3):
	# Finish on the near viewing balcony. The slit dome and telescope are
	# beyond, not above or in front of the roll.
	var hub:=goal+Vector3(-7,-5.9,-14)
	# Stand the observatory and its finish balcony on an actual timber frame.
	# The tall tree on the far side alone does not support either footprint.
	for off: Vector3 in [Vector3(-4.5,0,-4.2),Vector3(4.5,0,-4.2),Vector3(0,0,5)]:
		var leg:=hub+off
		b.tube(Vector3(leg.x,-28.0,leg.z),leg,.81,.65,TIMBER,8)
	for x:float in [-3.8,3.8]:
		var front:=goal+Vector3(x,-5.49,.45)
		var back:=hub+Vector3(x,0,1.9)
		b.beam(back,front,1.25,.6,WOOD)
		b.beam(Vector3(back.x,-7.9,back.z),front,.59,.56,TIMBER)
	b.tube(hub,hub+Vector3.UP*8.2,9.2,8.8,Color("#d0b581"),12,.13)
	b.tube(hub+Vector3.UP*8.10,hub+Vector3.UP*8.85,9.4,9.15,VERDIGRIS,14,.13)
	b.tube(hub+Vector3.UP*8.8,hub+Vector3.UP*12.0,9.15,7.6,VERDIGRIS,14,.13)
	b.tube(hub+Vector3.UP*12.0,hub+Vector3.UP*15.2,7.6,3.5,Color("#68b2a1"),14,.13)
	b.tube(hub+Vector3.UP*15.2,hub+Vector3.UP*15.8,3.5,1.0,Color("#a5c5a2"),14,.13)
	var mount:=hub+Vector3(2,11,4)
	b.tube(mount,mount+Vector3(5,5.3,6),1.28,1.78,Color("#425a57"),10)
	b.tube(mount+Vector3(4.1,4.4,5),mount+Vector3(5.3,5.55,6.3),1.83,1.83,BRASS,10)
	for off: float in [-5.5,-2.3,2.3,5.5]:
		b.slab(hub+Vector3(off,4.1,7.0 if absf(off)>3 else 8.5),Vector3(1.8,3.1,.5),VERDIGRIS)
