extends RefCounted
const Brush:=preload("res://expansion/CanopyDesertScenery.gd")
const CLAY:=Color("#bb7154")
const SAND:=Color("#dcac77")
const SHALE:=Color("#a36b59")
const RIDGE:=Color("#d88c63")
const RUST:=Color("#914a37")
const IRON:=Color("#646d67")
const TIMBER:=Color("#856c50")
const FLAX:=Color("#eed7a5")
const ORANGE:=Color("#e86a3d")
const MINT:=Color("#79ad9b")

static func decorate(game: Node3D,spec: Dictionary):
	var stone:=Brush.new();var world:=Brush.new();var settings:=Brush.new()
	var g: float=spec.floor_y
	var path:=PackedVector3Array([Vector3(-2,g,37),Vector3(0,g,0)])
	for r: Array in spec.reach_targets:path.append(Vector3(r[1].x,g,r[1].z))
	path.append(Vector3(spec.goal.x,g,spec.goal.z));path.append(Vector3(78,g,-435))
	var smooth:=preload("res://RoundedCourseMesh.gd").sample_line(path,5)
	var banks: Array=[[],[]]
	for i in smooth.size():
		var p:=smooth[i];var next:=smooth[mini(smooth.size()-1,i+1)];var pre:=smooth[maxi(0,i-1)]
		var side:=Vector3.UP.cross(next-pre).normalized()
		for j in 2:
			var sg:=-1.0 if j==0 else 1.0
			var x:=float(i)/(smooth.size()-1)
			# The wash really opens at the crossing rather than maintaining a
			# parallel corridor. Offset and elevation differ on the two banks.
			var shoulder:=8.0*sin(x*21.0+j*1.5)+4.0*sin(x*45.0+j*.63)
			var widening:=26.0*exp(-pow((x-.53)/.083,2.0))
			var width:=32.0+shoulder+widening + (6.0 if j==0 else 1.0)
			var h:=30.0+14.0*sin(x*16+j*3.0)+7.0*cos(x*30.0+j)*sin(x*11)+7*j
			var shore:=p+side*sg*width
			var lift:=Vector3.UP
			banks[j].append([shore,shore+side*sg*3+lift*3.0,shore+side*sg*(5.4+sin(x*44+j))+lift*(h*.37),
				shore+side*sg*(9+cos(x*39+j))+lift*(h*.43),shore+side*sg*(12.0+3.0*sin(x*31+j))+lift*(h*.68),
				shore+side*sg*(14.0+3.2*cos(x*29+j))+lift*(h*.74),shore+side*sg*20.0+lift*h,
				shore+side*sg*37.0+lift*(h+.42),shore+side*sg*65.0+lift*(h-6.0)])
	for i in range(smooth.size()-1):
		stone.quad(banks[0][i][0],banks[1][i][0],banks[1][i+1][0],banks[0][i+1][0],Color("#c59471"))
		for j in 2:
			var cols:=[Color("#c89367"),CLAY,RIDGE,Color("#c28366"),Color("#ecc38a"),SHALE,SAND,Color("#ce9a70")]
			for k in cols.size():
				var a: Vector3=banks[j][i][k];var b: Vector3=banks[j][i][k+1]
				var c: Vector3=banks[j][i+1][k+1];var d: Vector3=banks[j][i+1][k]
				stone.quad(a,b,c,d,(cols[k] as Color).darkened(.04 if (i+j*3)%11<3 else .0))
			if i%12==3:
				var location: Vector3=banks[j][i][7]
				mesa(world,location+Vector3((j*2-1)*11,-4,-8),7.3+float(i%8)*.85,17.0+float((i+j*9)%17),i+j)
			if i%7==1:
				var o: Vector3=banks[j][i][2].lerp(banks[j][i][0],.2)
				world.mound(o,Vector3(2.5+float(i%4),1.4+float(j%2),3.2),RIDGE,i*.51,7)
			if i%9==2:
				var o: Vector3=banks[j][i][0].lerp(smooth[i],.10)
				cactus(world,o,3.6+float(i%5)*.65,i+j)
	var shell=stone.finish(game,"CutBanksAndDryWash",true)
	var collider:=shell.get_child(0).get_child(0) as CollisionShape3D
	if collider.shape is ConcavePolygonShape3D:collider.shape.backface_collision=true
	# Receivers are actual road, timber and rock, not identical platforms in
	# different paint. Their narrow ivory edge is the recurring grab language.
	for i in spec.reach_targets.size():
		var r: Array=spec.reach_targets[i];var p: Vector3=r[1];var size: Vector3=r[2]
		var a: Vector3=spec.reach_targets[maxi(0,i-1)][1] if i>0 else Vector3.ZERO
		var b: Vector3=spec.reach_targets[i+1][1] if i+1<spec.reach_targets.size() else spec.goal
		var tangent:=Vector3(b.x-a.x,0,b.z-a.z).normalized()
		var side:=Vector3.UP.cross(tangent);var sg:=-1.0 if i in [0,1,4,5,6,11,14,15] else 1.0
		var bank:=side*sg
		var grip:=game.get_node(String(r[0])) as MeshInstance3D
		var color:=Color("#ba8d65")
		if i in [2,6,10,11]:
			color=RIDGE;lip(settings,p,bank,CLAY)
		elif i in [4,5,8,9,14]:
			color=TIMBER;trestle(settings,p,size,bank,i)
		elif i in [1,7,13]:
			color=IRON;derrick(settings,p,bank,i)
		elif i in [0,16]:
			color=ORANGE;station_sign(settings,p,bank,i)
		elif i==3:
			color=CLAY
			var left:=p+side*15.8;var right:=p-side*16.5
			for q: Vector3 in [left,right]:
				var foot:=Vector3(q.x,g,q.z)
				settings.tube(foot,q-Vector3.UP*10,6.8,4.5,CLAY,7,i)
				settings.tube(q-Vector3.UP*10,q,4.7,3.4,RIDGE,7,i+.38)
			settings.tube(left,p+side*2,3.8,2.0,SHALE,8)
			settings.tube(right,p-side*2,3.3,1.9,RIDGE,8)
		elif i==12:
			color=Color("#789797");water_tank(settings,p,bank)
		else:
			color=Color("#679c95");trestle(settings,p,size,bank,i)
		grip.material_override=game.material(color)
		settings.slab(p+Vector3(0,-size.y*.5-.07,size.z*.12),Vector3(size.x*.65,.07,.46),FLAX)
		for xx: float in [-1,1]:
			settings.slab(p+Vector3(xx*size.x*.39,-size.y*.54,size.z*.12),Vector3(.34,.095,.48),MINT if i in [7,8,9,10] else RUST)
	# Above the canyon, the bridge runs side to side across the old highway,
	# not down the player's route like a floating decorative rail.
	var aa:=Vector3(40,30,-121);var bb:=Vector3(108,30,-131);old_highway(settings,aa,bb,g)
	var mouth: Vector3=game.WIND_MOUTH;var jet: Vector3=game.WIND_HEADING;var crossway:=Vector3.UP.cross(jet)
	for j in 2:
		var foot:=mouth+crossway*(-8.9 if j==0 else 9.0)-jet*.8
		windsock(settings,foot+Vector3.UP*(4.75 if j==0 else 3.2),jet,g)
	var receiver: Vector3=game.TARGETS[10][1]
	windsock(settings,receiver+Vector3(-14.0,1,6.8),jet,g)
	var dust:=Brush.new()
	for i in 16:
		var d:=fmod(i*11.37,40.0);var lat:=sin(i*3.62)*5.5
		var y:=-6.5+fmod(i*3.4,12.0)
		var p:=mouth+jet*d+crossway*lat+Vector3.UP*y
		dust.beam(p,p+jet*(1.35+i%4*.62)+Vector3.UP*.20,.11 if i%3 else .18,.13,FLAX)
	var trace=dust.finish(game,"DustStreamers")
	trace.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	stop(settings,game.STOP)
	# Echo the layered canyon at the destination and imply the road beyond
	# the station, instead of ending the ground underneath the prize.
	for i: int in range(7):
		var rear: Vector3 = game.STOP + Vector3(-116.0+i*36.0,-34.4,-74.0-13.0*cos(i*0.81))
		mesa(world,rear,23.0+5.0*(i%3),14.5+13.0*absf(sin(i*1.31)),11+i)
	world.finish(game,"MesasAndSaguaro")
	var venue=preload("res://expansion/GalleryContact.gd")
	game.player.collision_mask |= venue.LAYER
	venue.mesh(settings.finish(game,"RoadsideCutAndWaterWorks"),"TimberPlantAndMotorCourtContact")
	Brush.label(game,game.STOP+Vector3(9.1,4.15,-15.3),"LAST CHANCE",Color("#f7e6b5"),.035,-.18)
	Brush.label(game,game.STOP+Vector3(9.1,1.95,-15.15),"FUEL  /  WC",Color("#c7e2ca"),.021,-.18)

static func mesa(b,p: Vector3,r: float,h: float,seed: int):
	var lean:=Vector3(sin(seed)*2.0,0,cos(seed*2)*2)
	b.tube(p,p+Vector3.UP*h*.30,r*1.19,r*.9,Color("#bb846a"),8,seed*.18,1.6)
	b.tube(p+Vector3.UP*h*.30,p+lean*.5+Vector3.UP*h*.80,r*.91,r*.67,Color("#cf946f"),8,seed*.18,1.61)
	b.tube(p+lean*.5+Vector3.UP*h*.80,p+lean+Vector3.UP*h,r*.70,r*.74,Color("#d6aa83"),8,seed*.18,1.62)
static func cactus(b,p: Vector3,h: float,j: int):
	var color:=Color("#729074")
	b.tube(p,p+Vector3.UP*h,h*.11,h*.077,color,7,j*.4)
	for s: float in [-1,1]:
		var a:=p+Vector3.UP*(h*(.35 if s<0 else .55))
		var elbow:=a+Vector3(s*h*.27,.21*h,0)
		b.tube(a,elbow,h*.073,h*.060,color,6);b.tube(elbow,elbow+Vector3.UP*h*.30,h*.060,h*.04,color,6)
static func lip(b,p: Vector3,out: Vector3,col: Color):
	var bank:=p+out*31;var root:=Vector3(bank.x,-33.0,bank.z)
	b.tube(root,bank-Vector3.UP*5,6.5,3.55,col,8,.3,1.45)
	b.tube(bank-Vector3.UP*5,p+out*12-Vector3.UP*1.6,4.9,2.55,col,8,.5)
	b.tube(p+out*12-Vector3.UP*1.6,p+out*3.4,2.55,1.00,RIDGE,7,.5)
static func trestle(b,p: Vector3,size: Vector3,out: Vector3,i: int):
	var dir:=Vector3.UP.cross(out)
	for s:float in [-1,1]:
		var mount:=p+out*(12.0+(i%3)*1.3)+dir*s*(size.z*.35)
		b.tube(Vector3(mount.x,-33.0,mount.z),mount+Vector3.UP*.55,.76,.56,TIMBER,8)
		b.beam(mount,p+dir*s*(size.z*.35),.54,.7,TIMBER.lightened(.08))
		b.beam(mount-Vector3.UP*7.6,p+out*3+dir*s*(size.z*.35),.55,.55,RUST)
		b.beam(mount-Vector3.UP*11.7,mount+Vector3.UP*.8-dir*s*size.z*.7,.48,.48,TIMBER)
static func derrick(b,p: Vector3,out: Vector3,i: int):
	var mount:=p+out*10;var top:=mount+Vector3.UP*(2 if i!=7 else 5)
	var side:=Vector3.UP.cross(out)
	for k in 4:
		var a:=k*TAU/4+PI/4;var v:=cos(a)*out+sin(a)*side
		var ground:=Vector3(mount.x,-33,mount.z)+v*4.8
		b.beam(ground,top+v*1.3,.5,.57,IRON)
		var next:=mount+Vector3.UP*1.1+(cos(a+PI/2)*out+sin(a+PI/2)*side)*1.4
		b.beam(ground.lerp(top+v*1.3,.62),next,.21,.27,IRON)
	b.beam(mount,p+out*3.0,1.0,1.2,TIMBER)
	if i==13:
		b.beam(top-out*3+Vector3.UP*2,top+out*5,1,1.6,RUST)
		b.tube(top+out*4-Vector3.UP,top+out*4-Vector3.UP*9,.16,.16,IRON,6)
static func station_sign(b,p: Vector3,bank: Vector3,i: int):
	var post:=p+bank*5.0
	b.tube(Vector3(post.x,-33,post.z),post+Vector3.UP*.8,1.0,.57,IRON,9)
	b.slab(p+Vector3.UP*2.4,Vector3(9.2,3.0,1.2),MINT if i==0 else RUST)
	b.slab(p+Vector3.UP*2.55+Vector3.BACK*.65,Vector3(6.9,.33,.14),FLAX)
	for j in 3:
		b.slab(p+Vector3(-2.1+j*2.1,1.8,.65),Vector3(1.2,.21,.14),FLAX)
static func water_tank(b,p: Vector3,bank: Vector3):
	var tower:=p+bank*14.5;var deck:=tower+Vector3.UP*1.4
	b.tube(deck,deck+Vector3.UP*6.1,4.7,4.7,Color("#749c99"),12)
	b.tube(deck+Vector3.UP*6.1,deck+Vector3.UP*7.65,4.9,.25,IRON,12)
	for k in 4:
		var a:=k*TAU/4+PI/4;var x:=Vector3(cos(a),0,sin(a))
		var root:=tower+x*4.9;root.y=-33
		b.beam(root,deck+x*3.4,.44,.55,IRON)
	b.beam(tower,p+bank*3.4,.65,.85,TIMBER)
static func old_highway(b,a: Vector3,c: Vector3,g: float):
	var z:=a.direction_to(c);var side:=Vector3.UP.cross(z).normalized()
	b.beam(a,c,7.8,1.0,Color("#8b8370"))
	for sg:float in [-1,1]:
		var l:=a+side*3.7*sg;var r:=c+side*3.7*sg
		b.beam(l+Vector3.UP*4,r+Vector3.UP*4,.33,.45,RUST)
		b.beam(l,r,.54,.52,RUST)
		for j in 7:
			var p:=l.lerp(r,j/7.0);var q:=l.lerp(r,(j+1)/7.0)
			b.beam(p,p+Vector3.UP*4,.27,.27,IRON)
			b.beam(p,q+Vector3.UP*4,.26,.28,RUST)
			if j in [1,6]: b.tube(Vector3(p.x,g,p.z),p,1.1,.91,TIMBER,8)
static func windsock(b,tip: Vector3,dir: Vector3,g: float):
	b.tube(Vector3(tip.x,g,tip.z),tip,.20,.14,IRON,7)
	var p:=tip+Vector3.UP*.55
	b.tube(tip,p,.14,.12,IRON,6)
	for j in 5:
		var n:=p+dir*(.86 if j==0 else 1.05)-Vector3.UP*(.05+j*.015)
		b.tube(p,n,.83-j*.11,.83-(j+1)*.11,ORANGE if j%2==0 else FLAX,10)
		p=n
static func stop(b,goal: Vector3):
	# The roll hangs on the near forecourt, framed by last-chance pump
	# islands and the motel restroom's sage/tangerine scalloped roof.
	var hub:=goal+Vector3(10,-6,-22)
	# Stepped sandstone station lot down to the dry wash: the restroom and
	# pumps used to sit thirty metres above the floor with no supports.
	var grade:=goal.y-4.83
	var court:=Vector3(goal.x+5,-33,goal.z-12)
	b.tube(court,Vector3(court.x,grade-.55,court.z),16.5,13.8,CLAY,12,0,1.65)
	b.tube(Vector3(court.x,grade-.55,court.z),Vector3(court.x,grade,court.z),14.2,14.3,SAND,12,0,1.65)
	for side:float in [-1,1]:
		var pier:=goal+Vector3(5.4*side,-4.75,1.7)
		b.tube(Vector3(pier.x,-33,pier.z),pier,.82,.64,SHALE,8)
	b.slab(hub+Vector3.UP*3.2,Vector3(23,6.4,11),Color("#e2c497"))
	b.slab(hub+Vector3.UP*6.8,Vector3(24.7,1.2,12.4),RUST)
	b.slab(hub+Vector3.UP*6.5+Vector3.BACK*6.13,Vector3(24.2,.46,.34),ORANGE)
	b.slab(hub+Vector3(0,4.9,5.66),Vector3(13.8,2.12,.35),IRON)
	for xx:float in [-9,9]:
		b.slab(hub+Vector3(xx,2.3,5.7),Vector3(3.1,4.5,.35),MINT)
		for j in 4:b.slab(hub+Vector3(xx-1.15+j*.75,3.95,5.92),Vector3(.41,.72,.085),FLAX)
	for xx:float in [-8.8,8.8]:
		var pump:=goal+Vector3(xx,-4.65,-5.2)
		b.slab(pump,Vector3(2.4,.32,4.8),RIDGE)
		b.slab(pump+Vector3.UP*1.3,Vector3(1.65,2.5,1.25),ORANGE)
		b.slab(pump+Vector3(0,2.7,.03),Vector3(1.85,1.34,1.45),FLAX)
		b.slab(pump+Vector3(0,2.83,.83),Vector3(1.13,.5,.08),IRON)
