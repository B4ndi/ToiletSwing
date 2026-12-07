extends RefCounted
## A dry acrylic tunnel flanked by the habitats, not a blue room with props.
const Art:=preload("res://expansion/AquaWorksArt.gd")
const INK:=Color("#24495b")
const STEEL:=Color("#4b8193")
const SILVER:=Color("#8fb6ba")
const GLOW:=Color("#9aead9")
const BRASS:=Color("#ffc46d")
const BASALT:=Color("#3c6171")
const REEF:=[Color("#e68c85"),Color("#b17ab1"),Color("#f2b16d"),Color("#759f82")]
const TANK:=Color("#3d889b")
const SAND:=Color("#92a7a0")

static func decorate(g,spec:Dictionary):
	var art=Art.new(g,"Midnight Exhibits")
	var rig:=Art.new(g,"DryGalleryIronwork")
	var route:=Art.samples(spec.spawn,g.TARGETS,spec.goal)
	var bottom:float=spec.floor_y+0.015
	var previous:Dictionary={}
	var solids:=PackedVector3Array()
	var hull=preload("res://expansion/GalleryContact.gd")
	g.player.collision_mask |= hull.LAYER
	for i in route.size():
		var q:Vector3=route[i]
		var side:=Art.side_at(route,i)
		var forward:=Vector3(side.z,0,-side.x)
		var s:=float(i)/float(route.size()-1)
		# A low footway meanders through unequal reef enclosures. Width opens
		# specifically at the ray basin and compacts below the jelly tanks.
		var width:=19.0+3.0*sin(3.0*PI*s)+10.0*exp(-pow((s-0.4)*8.0,2))
		var y0:=bottom
		var tank_width:=56.0+9.0*sin(s*TAU*2.0+0.8)
		var base:=Vector3(q.x,y0,q.z)
		var cross_section:Dictionary={"l":base-side*width,"r":base+side*width,
			"lo":base-side*tank_width,"ro":base+side*(tank_width+13.0),
			"ln":base-side*(width-1.3),"rn":base+side*(width-1.3)}
		if i>0:
			for band in [["l","r"],["lo","l"],["r","ro"]]:
				hull.quad(solids,previous[band[0]],previous[band[1]],cross_section[band[1]],cross_section[band[0]])
			for pair in [["l","r",Color("#849c9b")],["lo","l",SAND],["r","ro",SAND],["l","ln",GLOW],["rn","r",GLOW]]:
				var a:String=pair[0];var b:String=pair[1]
				var up:=Vector3.UP*(0.065 if pair[2]==GLOW else 0.0)
				art.quad(previous[a]+up,previous[b]+up,cross_section[b]+up,cross_section[a]+up,pair[2])
			for k in ["lo","ro"]:
				# Paint a layered water column *behind* the exhibit glass. The old
				# single strip stopped below the camera's height during the high
				# recatch. Deeper bays rise in silhouette without sealing the roof.
				var phase:=0.7 if k=="lo" else 2.0
				var prev_s:=float(i-1)/float(route.size()-1)
				var h0:=50.0+8.0*sin(prev_s*TAU*2.65+phase)
				var h1:=50.0+8.0*sin(s*TAU*2.65+phase)
				var far_a:Vector3=previous[k];var far_b:Vector3=cross_section[k]
				_habitat_wall(art,far_a,far_b,h0,h1,prev_s,s,phase)
				hull.quad(solids,far_a,far_b,far_b+Vector3.UP*h1,far_a+Vector3.UP*h0)
				var into:=(-side if k=="ro" else side)
				if i%4==1:
					art.beam(far_b+into*.32,far_b+into*.32+Vector3.UP*(h1+.28),.32,INK)
				# Faint reflected water streak, running along a far panel, never
				# an object in front of a tappable overhead feeder.
				if i%4!=0:
					var height:=h0*.64+2.5*sin(i*.85+phase)
					var ra:=far_a.lerp(far_b,.10)+into*.50+Vector3.UP*height
					var rb:=far_a.lerp(far_b,.81)+into*.50+Vector3.UP*(height+2.3*sin(i*.75))
					art.quad(ra,rb,rb+Vector3.UP*.36,ra+Vector3.UP*.16,Color("#62959c"))
			for k in ["l","r"]:
				var l:Vector3=cross_section[k];var pl:Vector3=previous[k]
				hull.quad(solids,pl,l,l+Vector3.UP*18,pl+Vector3.UP*18)
				art.quad(pl,l,l+Vector3.UP*18,pl+Vector3.UP*18,Color(0.58,0.87,0.92,0.13))
				art.beam(pl+Vector3.UP*5.8,l+Vector3.UP*5.8,0.23,STEEL)
		previous=cross_section
		if i%4==0 and i>0 and i<route.size()-2:
			var center:=base+Vector3.UP*11.0
			# Deliberately break the rib sequence at both exhibit openings.
			if not (i>=19 and i<=33) and not (i>=40 and i<=47):
				var h:=q.y-bottom+6.0
				rig.rim(center,side*(width+0.7),Vector3.UP*h,0.54,STEEL,14,0,PI)
				rig.rim(center+forward*0.86,side*(width+0.7),Vector3.UP*h,0.16,GLOW,14,0,PI)
				for sign_:float in [-1.0,1.0]:
					var foot:=base+side*sign_*(width+0.7)
					rig.beam(foot,foot+Vector3.UP*11,0.55,STEEL)
		if i%3==0:
			var dir:float=-1 if i%2 else 1
			var rock:=base+side*dir*(width+8.0+4*sin(i*0.9))
			art.ellipsoid(rock,Vector3(5.0+(i%3),3.3,4.2),BASALT,8,4)
			var tip:=rock+Vector3.UP*2.7
			if i%6==0: coral(art,tip,side,forward,0.8+0.4*absf(sin(i)),REEF[(i/3)%4])
			else: kelp(art,tip,side,forward,GLOW.darkened(.35))
		if i%7==1:
			var bay:=base + side*(width+12.0)*(1 if i%2 else -1)+Vector3.UP*(17+5*sin(i))
			if i<30: school(art,bay,side,forward)
			elif i>33 and i<51:
				jelly(art,bay,2.9,Color("#c197c3"));jelly(art,bay+forward*6+Vector3.UP*4,1.4,Color("#b3d6e5"))
		if i in [4,10,15,36,46,53]:
			var sign_:float=-1 if i%3 else 1
			var drift:=base+side*sign_*(width+13.5)+Vector3.UP*(33.+4.*sin(i*.67))
			exhibit_fish(art,drift,side,forward,sign_)
	# Every teal grasp plate belongs to a cantilever/lighting bar mounted on
	# the dry gallery. Do not overlay decorative faces on tappable plates.
	for i in g.TARGETS.size():
		var q:Vector3=g.TARGETS[i][1]
		var plate:=g.get_node_or_null(NodePath(g.TARGETS[i][0])) as MeshInstance3D
		var shape:Vector3=g.TARGETS[i][2]
		if g.TARGETS[i][0]=="CoralPipe":
			# Retain the physical central plunger socket at its original height.
			# Recess only the surrounding casting: the rider's tilted crown
			# was brushing its underside beside (not inside) the rope socket.
			var body:=plate.get_child(0) as StaticBody3D
			var box:=body.get_child(0).shape as BoxShape3D
			shape.y-=.30
			box.size=shape
			var socket:=CylinderMesh.new()
			socket.radial_segments=16; socket.rings=1
			socket.top_radius=.46;socket.bottom_radius=.46;socket.height=.16
			var flange:=MeshInstance3D.new();flange.mesh=socket;flange.material_override=g.material(BRASS)
			flange.position=Vector3(0,-.82,0);plate.add_child(flange)
			var hit:=CylinderShape3D.new();hit.radius=.46;hit.height=.16
			var mount:=CollisionShape3D.new();mount.shape=hit;mount.position=flange.position;body.add_child(mount)
			var old_line:Vector3=q-Vector3.UP*.93
			for piece in g.get_children():
				if piece is MeshInstance3D and piece.position.is_equal_approx(old_line):
					piece.position.y+=.15
		Art.grip_plate(plate,shape,SILVER,Color("#438a98"),GLOW)
		var side:=Art.side_at(route,(i+1)*4)
		var sign_:float=1.0 if i%2==0 else -1.0
		var end:=q+side*sign_*26+Vector3.UP*6.0
		rig.beam(q+Vector3.UP*1.1,end,0.43,STEEL)
		rig.beam(end,Vector3(end.x,bottom,end.z),0.57,STEEL)
		for dx:float in [-3.8,3.8]:
			rig.box(q+Vector3(dx,shape.y*.5+.12,0),Vector3(.60,.30,6.0),SILVER)
	var h:Vector3=g.HIGH_FEEDER[1]
	var feeder_plate:Node3D=g.get_node_or_null("UpperFeeder")
	if feeder_plate: Art.grip_plate(feeder_plate,g.HIGH_FEEDER[2],Color("#ffe0a0"),Color("#c98244"),BRASS)
	rig.beam(h+Vector3.UP*1.1,h+Vector3(-14,6,0),0.72,BRASS)
	var feeder_foot:=Vector3(h.x-18,bottom,h.z)
	rig.beam(h+Vector3(-14,6,0),feeder_foot,.72,STEEL)
	rig.box(feeder_foot+Vector3.UP*.2,Vector3(2.8,.4,2.8),BASALT)
	rig.ellipsoid(h+Vector3(-15,5,0),Vector3(2.9,4.6,3.0),BRASS,10,5)
	var feeder_sign:=h+Vector3(-2,3.0,0)
	rig.box(feeder_sign-Vector3.BACK*.3,Vector3(10.8,2.9,.42),INK)
	rig.beam(feeder_sign+Vector3(-4,-1.35,-.28),h+Vector3(-5,.8,0),.19,BRASS)
	art.label(feeder_sign,"FEEDER",BRASS,2.3)
	# Broad gold half-collar frames only the optional upper gantry.
	rig.rim(h+Vector3(-2,1.2,-1),Vector3.RIGHT*6.4,Vector3.UP*3.3,.48,BRASS,14,0,PI)
	var aerator:Vector3=g.BUBBLE_AT+Vector3.UP*(bottom+.17)
	art.disk(aerator,13.3,13.3,BASALT)
	art.rim(aerator+Vector3.UP*.4,Vector3.RIGHT*12.2,Vector3.BACK*12.2,.40,BRASS,32)
	art.rim(aerator+Vector3.UP*.43,Vector3.RIGHT*10.7,Vector3.BACK*10.7,.16,GLOW,32)
	for n in 10:
		var d:=Vector3(cos(TAU*n/10),0,sin(TAU*n/10))
		art.beam(aerator+d*5+Vector3.UP*.4,aerator+d*10+Vector3.UP*.4,.28,STEEL)
	# A manta with a readable diamond silhouette and curled tail is the
	# landmark at the outer turn, not another floating directional arrow.
	# These two rays hang over the *dry* tunnel. A keeper's mobile,
	# bolted to a side mast, makes clear that they are models. The
	# swimming rays farther on remain inside their aquatic habitat.
	var hanger:=Vector3(13,54,-83.0)
	rig.beam(Vector3(hanger.x,bottom,hanger.z),hanger,.68,STEEL)
	rig.box(Vector3(hanger.x,bottom+.23,hanger.z),Vector3(3.1,.46,3.1),BASALT)
	for model:Vector3 in [Vector3(-26,47,-78),Vector3(-15,45,-92)]:
		var socket:=Vector3(model.x,54,model.z)
		rig.beam(hanger,socket,.34,BRASS)
		rig.beam(socket,model+Vector3.UP*.55,.10,STEEL)
	manta(art,Vector3(-26,47,-78),Vector3(-.70,0,.71),.92)
	manta(art,Vector3(-15,45,-92),Vector3(-.73,0,.68),.62)
	manta(art,Vector3(-131,15,-137),Vector3(0.2,0,-0.98),1.4)
	manta(art,Vector3(-115,22,-111),Vector3(-0.82,0,-0.57),0.65)
	_sign(rig,Vector3(-110,14,-142),"RAY BAY",15.7,GLOW,bottom)
	_sign(rig,Vector3(-19,35,-258),"MOON JELLIES",22.2,Color("#dec4da"),bottom)
	var goal:Vector3=spec.goal
	var dock:=goal+Vector3.DOWN*4.85
	art.disk(dock,13,12,BASALT)
	for side:float in [-1,1]:
		# Rest the dry delivery dock on cast-iron legs down to the exhibit floor.
		var top:=dock+Vector3(side*6.5,-.12,-3.0)
		var foot:=Vector3(top.x,bottom,top.z)
		art.beam(foot,top,.78,STEEL)
		art.box(foot+Vector3.UP*.18,Vector3(2.4,.36,2.4),BASALT)
		art.beam(top,dock+Vector3(side*1.6,-.12,3),.36,STEEL)
	# Protect the real, round addition outside the existing 12 m finish pad.
	for i in 30:
		var a:=i*TAU/30; var b:=(i+1)*TAU/30
		solids.append_array(PackedVector3Array([dock,dock+Vector3(13*cos(a),0,12*sin(a)),dock+Vector3(13*cos(b),0,12*sin(b))]))
	art.rim(goal+Vector3.DOWN*4.78,Vector3.RIGHT*12.8,Vector3.BACK*11.8,.23,BRASS,30)
	_sign(rig,goal+Vector3(0,5.4,-6.7),"FEEDING DOCK",20.2,BRASS,bottom)
	art.bake()
	rig.bake()
	hull.mesh(rig.root.get_node("SculptedScenery"),"DryIronworkContact")
	hull.faces(art.root, solids, "TankWallsFloorAndDockContact")
	bubbles(g,art.root)
	for kid in g.get_children():
		if kid is WorldEnvironment:
			kid.environment.fog_enabled=true
			kid.environment.fog_light_color=Color("#78b6bb")
			kid.environment.fog_density=.0017

static func _sign(art,p:Vector3,caption:String,w:float,color:Color,bottom:float):
	var c:=p-Vector3.BACK*.34
	art.box(c,Vector3(w,3.5,.45),INK)
	for side:float in [-1,1]:
		var end:=c+Vector3(side*(w*.5-.42),-1.7,0)
		art.beam(Vector3(end.x,bottom,end.z),end,.33,STEEL)
	art.label(p,caption,color,2.18)

static func coral(a,base:Vector3,side:Vector3,fwd:Vector3,scale:float,tint:Color):
	var stalk:=base+Vector3.UP*4.8*scale
	a.beam(base,stalk,.60*scale,tint,.41*scale,6)
	for j in 5:
		var dir:=side*cos(j*2.399)+fwd*sin(j*2.399)
		var fork:=base+Vector3.UP*(1.4+.7*(j%3))*scale
		var arm:=fork+(dir*2.5+Vector3.UP*2.2)*scale
		a.beam(fork,arm,.39*scale,tint,.28*scale,6)
		a.beam(arm,arm+(Vector3.UP*2.4+dir*0.5)*scale,.27*scale,tint,.12*scale,6)
		a.beam(arm,arm+(dir*1.5+Vector3.UP*1.4)*scale,.22*scale,tint,.09*scale,6)

static func kelp(a,base:Vector3,side:Vector3,fwd:Vector3,tint:Color):
	for j in 3:
		var last:=base+fwd*j
		for k in 4:
			var tip:=last+Vector3.UP*(2+j*0.25)+side*sin(0.6+j+k)
			a.quad(last-fwd*.35,last+fwd*.35,tip+fwd*.45,tip-fwd*.45,tint)
			last=tip

static func school(a,base:Vector3,side:Vector3,fwd:Vector3):
	for n in 7:
		var p:=base+side*((n%3)*2.4)+fwd*(int(n/3)*2.0)+Vector3.UP*sin(n*2)*1.4
		var size:=0.9+0.22*(n%3)
		var head:=p+fwd*1.45*size; var tail:=p-fwd*1.05*size
		var top:=p+Vector3.UP*.53*size;var low:=p-Vector3.UP*.44*size
		a.tri(head,top,p+side*.28*size,Color("#edc173"));a.tri(top,tail,p+side*.28*size,Color("#e9b46f"))
		a.tri(head,low,p+side*.28*size,Color("#ebcf95"));a.tri(low,tail,p+side*.28*size,Color("#e9c385"))
		a.tri(tail,tail-fwd*.8*size+Vector3.UP*.62*size,tail-fwd*.8*size-Vector3.UP*.62*size,Color("#d9936d"))

static func manta(a,p:Vector3,d:Vector3,s:float):
	var side:=Vector3(-d.z,0,d.x)
	var snout:=p+d*4.8*s;var tail:=p-d*4.0*s
	for v:float in [-1,1]:
		var tip:=p+side*v*10.6*s-d*4.1*s+Vector3.UP*2.8*s
		var fold:=p+side*v*4.5*s+Vector3.UP*.62*s
		a.tri(snout,fold,p+Vector3.UP*1.0*s,Color("#608ea5"))
		a.tri(snout,tip,fold,Color("#486d86"));a.tri(tip,tail,fold,Color("#385a72"))
		a.tri(tail,fold,p+Vector3.UP*1.0*s,Color("#486f84"))
		a.tri(snout,tip,p-Vector3.UP*.62*s,Color("#84a7b7"))
		a.tri(tail,tip,p-Vector3.UP*.62*s,Color("#7292a8"))
		a.beam(snout+side*v*1.2*s,snout+d*1.5*s+side*v*1.9*s,.25*s,Color("#60849a"),.12*s)
	a.beam(tail,tail-d*6.7*s+Vector3.UP*.8*s,.45*s,Color("#476b80"),.19*s)
	a.beam(tail-d*6.7*s+Vector3.UP*.8*s,tail-d*11.8*s+side*1.2*s+Vector3.UP*2.3*s,.19*s,Color("#476b80"),.07*s)

static func jelly(a,p:Vector3,s:float,tint:Color):
	a.ellipsoid(p,Vector3(s,s*.65,s),tint,12,5)
	for j in 6:
		var d:=Vector3(cos(j*TAU/6),0,sin(j*TAU/6))
		var last:=p+d*s*.64
		for n in 4:
			var tip:=last+Vector3.DOWN*s*.57+d*sin(j+n*1.6)*s*.22
			a.beam(last,tip,s*.075,tint);last=tip

static func bubbles(g,parent:Node3D):
	var mesh:=SphereMesh.new();mesh.radius=1;mesh.height=2;mesh.radial_segments=8;mesh.rings=3
	var mat:=StandardMaterial3D.new();mat.albedo_color=Color("#bfece4");mat.roughness=.28
	mesh.material=mat
	var multi:=MultiMesh.new();multi.transform_format=MultiMesh.TRANSFORM_3D;multi.mesh=mesh;multi.instance_count=37
	var draw:=MultiMeshInstance3D.new();draw.name="Aerator Bubbles";draw.multimesh=multi
	draw.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	draw.custom_aabb=AABB(g.BUBBLE_AT+Vector3(-15,-24,-15),Vector3(30,55,30))
	parent.add_child(draw);g.bubble_visuals=draw

static func _habitat_wall(a,p:Vector3,q:Vector3,ha:float,hb:float,sa:float,sb:float,phase:float):
	# Four wide depth bands bend independently, reading as water in perspective
	# rather than four identical stripes. One batched opaque surface, no shader.
	var bands:=[0.0,.30,.56,.84,1.0]
	var shades:=[Color("#274d62"),Color("#34667a"),Color("#427d8b"),Color("#528995")]
	for k in 4:
		var low_wave_a:=sin(sa*TAU*3.3+phase+k*.91)*2.0 if k>0 else 0.0
		var low_wave_b:=sin(sb*TAU*3.3+phase+k*.91)*2.0 if k>0 else 0.0
		var hi_wave_a:=sin(sa*TAU*3.3+phase+(k+1)*.91)*2.0 if k<3 else 0.0
		var hi_wave_b:=sin(sb*TAU*3.3+phase+(k+1)*.91)*2.0 if k<3 else 0.0
		var lo:float=bands[k];var hi:float=bands[k+1]
		a.quad(p+Vector3.UP*(ha*lo+low_wave_a),q+Vector3.UP*(hb*lo+low_wave_b),
			q+Vector3.UP*(hb*hi+hi_wave_b),p+Vector3.UP*(ha*hi+hi_wave_a),shades[k])

static func exhibit_fish(a,at:Vector3,side:Vector3,fwd:Vector3,hand:float):
	# Three tangs at different depths: broad fins, forked tails, dark nose and
	# a pale side stripe. They stay behind the glass without per-frame updates.
	for j in 3:
		var p:=at+side*hand*(j*2.2)+fwd*(j*5.2)+Vector3.UP*(2.6*sin(j*2.0))
		var scale_:=1.25 if j==0 else .90
		var flank:Vector3=-side*hand*.58*scale_
		var snout:=p+fwd*3.6*scale_;var tail:=p-fwd*2.55*scale_
		var top:=p+Vector3.UP*1.65*scale_;var belly:=p-Vector3.UP*1.12*scale_
		a.tri(snout,top,p+flank,Color("#a9c4bd"));a.tri(top,tail,p+flank,Color("#89adb1"))
		a.tri(snout,belly,p+flank,Color("#dcd0ae"));a.tri(belly,tail,p+flank,Color("#99b2ac"))
		a.tri(tail,tail-fwd*1.65*scale_+Vector3.UP*1.36*scale_,tail-fwd*1.65*scale_-Vector3.UP*.95*scale_,Color("#c6a385"))
		a.tri(top,top-fwd*1.55*scale_+Vector3.UP*.55*scale_,p-fwd*2.0*scale_,Color("#678fa1"))
		a.tri(p+flank+Vector3.UP*.45,p+flank+fwd*1.75,p+flank-fwd*1.60,Color("#ddcca9"))
