extends RefCounted
## Physical scenery and aim surfaces for the civilian FM/astronomy ridge.
## Each tension member/ceramic drum has the same primitive for draw and hit.
## Static parts are batched by pigment; the turning feed uses local coordinates.
const MINT:=Color("#71d3bd")
const ICE:=Color("#d6e4d9")
const IRON:=Color("#465866")
const GUN:=Color("#627987")
const OXIDE:=Color("#b7664f")
const GOLD:=Color("#f0b352")
const WARM:=Color("#fce0a0")
const DARK:=Color("#394e58")
const STONE:=Color("#817971")
var h
var roots:Array[Node3D]=[]
var shape_cache:Dictionary={}
var paints:Dictionary={}
var packs:Dictionary={}
var render:Node3D
var station:Node3D
var body:StaticBody3D
var relative:=false
var fuse:=false
var static_faces:Dictionary={}
var sample_pipe:=PackedVector3Array()
var sample_box:=PackedVector3Array()
var terrain_grid:=PackedVector3Array()
const COLS:=72
const ROWS:=70
const SPACING:=13.0
var spine:Array[Vector3]=[]
var unit_box:=BoxMesh.new()
var unit_pipe:=CylinderMesh.new()

func _init(g):
	h=g
	unit_box.size=Vector3.ONE
	unit_pipe.top_radius=.5;unit_pipe.bottom_radius=.5;unit_pipe.height=1;unit_pipe.radial_segments=8;unit_pipe.rings=0
	sample_pipe=unit_pipe.get_faces();sample_box=unit_box.get_faces()
	render=Node3D.new();render.name="SaddleRadioObservatory";h.add_child(render)

func coat(c:Color)->StandardMaterial3D:
	if not paints.has(c):
		var m:=StandardMaterial3D.new();m.albedo_color=c;m.roughness=.96;m.metallic_specular=.17;paints[c]=m
	return paints[c]

func origin(title:String,pos:Vector3,par:Node3D=null)->void:
	station=Node3D.new();station.name=title
	if not par:par=render
	par.add_child(station);station.position=pos
	body=StaticBody3D.new();body.name="SolidAerial";station.add_child(body);body.add_to_group("fixture")
	relative=par!=render
	if relative:body.set_meta("pivot",par)

func primitive(pipe:bool,a:Vector3,b:Basis,s:Vector3,c:Color,solid:bool)->void:
	var scale_b:=b*Basis.from_scale(s)
	var tr:=Transform3D(scale_b,a if relative else a+station.position)
	if relative:
		var part:=MeshInstance3D.new();part.mesh=unit_pipe if pipe else unit_box;part.material_override=coat(c)
		part.set_meta("solid_fixture",true);station.add_child(part);part.transform=tr
	else:
		# Separate ridge sectors for frustum culling rather than one hill-wide draw.
		var key:="%d_%s_%d"%[int(pipe),c.to_html(false),floori((station.position.x+132)/118.)]
		if not packs.has(key):packs[key]={"poses":[],"paint":c,"mesh":unit_pipe if pipe else unit_box}
		packs[key].poses.append(tr)
	if not solid:return
	if fuse and not relative:
		# The lattice remains an open, solid lattice. Bake low-poly bars into
		# one triangle collider per fixed mast instead of a shape for every rivet.
		if not static_faces.has(body):static_faces[body]=PackedVector3Array()
		var xf:=Transform3D(scale_b,a)
		var faces:PackedVector3Array=sample_pipe if pipe else sample_box
		var baked:PackedVector3Array=xf*faces
		static_faces[body].append_array(baked)
		return
	var code:="%d_%s"%[int(pipe),s]
	if not shape_cache.has(code):
		if pipe:
			var sh:=CylinderShape3D.new();sh.radius=s.x*.5;sh.height=s.y;shape_cache[code]=sh
		else:
			var sh:=BoxShape3D.new();sh.size=s;shape_cache[code]=sh
	var coll:=CollisionShape3D.new();coll.shape=shape_cache[code];body.add_child(coll);coll.transform=Transform3D(b,a)

func brick(p:Vector3,s:Vector3,c:Color,b:=Basis.IDENTITY,phys:=true)->void:
	primitive(false,p,b,s,c,phys)
func bar(a:Vector3,b:Vector3,r:float,c:Color,phys:=true)->void:
	if a.distance_squared_to(b)<.0001:return
	primitive(true,(a+b)*.5,Basis(Quaternion(Vector3.UP,a.direction_to(b))),Vector3(r*2,a.distance_to(b),r*2),c,phys)
func ring(p:Vector3,r:float,t:float,c:Color,b:=Basis.IDENTITY)->void:
	for i in 8:
		var u:=TAU*i/8.;var v:=TAU*(i+1)/8.
		bar(p+b*Vector3(cos(u),sin(u),0)*r,p+b*Vector3(cos(v),sin(v),0)*r,t,c)

func seal()->void:
	for target:StaticBody3D in static_faces:
		var sh:=ConcavePolygonShape3D.new();sh.backface_collision=true;sh.set_faces(static_faces[target])
		var coll:=CollisionShape3D.new();coll.shape=sh;target.add_child(coll)
	for key:String in packs:
		var rec:Dictionary=packs[key]
		var mm:=MultiMesh.new();mm.transform_format=MultiMesh.TRANSFORM_3D;mm.mesh=rec.mesh;mm.instance_count=rec.poses.size()
		for i in rec.poses.size():mm.set_instance_transform(i,rec.poses[i])
		var batch:=MultiMeshInstance3D.new();batch.name="Paint_"+key;batch.multimesh=mm;batch.material_override=coat(rec.paint);render.add_child(batch)

func prepare_land()->void:
	for r:Array in h.ENTRY+h.LOW+h.HOME:spine.append(r[1])
	spine.push_front(h.START);spine.append(h.PAPER)

func ridge_dist(p:Vector2)->float:
	var d:=INF
	for i in range(1,spine.size()):
		var a:=Vector2(spine[i-1].x,spine[i-1].z);var b:=Vector2(spine[i].x,spine[i].z)
		var q:=b-a;d=minf(d,p.distance_to(a+q*clampf((p-a).dot(q)/maxf(.001,q.length_squared()),0,1)))
	return d

func ground(x:float,z:float)->float:
	var p:=Vector2(x,z);var dist:=ridge_dist(p)
	var wave:=4.*sin(.036*x+.008*z)+3.*cos(.034*z-.016*x)
	var ridge:=13.*exp(-pow(dist/39.,2.))+wave
	# High rear silhouettes close the entire valley, with dips between peaks.
	var center:=Vector2(60,-150)
	var d:=p.distance_to(center);var theta:=atan2(z-center.y,x-center.x)
	var ranges:=51+40*pow(absf(sin(theta*5.3+sin(theta*3.4))),2.)+26*pow(absf(cos(theta*8.0)),3.)
	return -39.+ridge+smoothstep(221.,420.,d)*ranges

func terrain()->void:
	var st:=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var faces:=PackedVector3Array()
	var palette:=[Color("#535853"),Color("#596e61"),Color("#60816a"),Color("#808867"),Color("#8f866f")]
	var step:=SPACING;var nx:=COLS;var nz:=ROWS
	var grid:=PackedVector3Array()
	for iz in nz+1:
		for ix in nx+1:
			var x:float=-420+step*ix+sin(float(ix*37+iz*9))*2.5;var z:float=-616+step*iz+cos(float(ix*17+iz*31))*2.5
			grid.append(Vector3(x,ground(x,z),z))
	terrain_grid=grid
	for iz in nz:
		for ix in nx:
			var a:=iz*(nx+1)+ix;var b:=a+1;var c:=a+nx+1;var d:=c+1
			var tris:=[a,b,d,a,d,c] if (ix+iz)%2 else [a,b,c,b,d,c]
			for j in [0,3]:
				var v0:=grid[tris[j]];var v1:=grid[tris[j+1]];var v2:=grid[tris[j+2]]
				var normal:Vector3=(v2-v0).cross(v1-v0).normalized()
				var center:Vector3=(v0+v1+v2)/3.
				# Distant facets shift through rock and clipped patches of snow.
				var q:=.48+.25*sin(center.x*.049+center.z*.011)+.22*cos(center.z*.052-center.x*.025)
				var col:Color=palette[clampi(int(q*5),0,4)]
				if center.y<7. and sin(center.z*.055+sin(center.x*.03)*2.6) > .80 and normal.y>.83:
					col=Color("#70716c")
				if normal.y<.92 and center.y<8.:
					col=Color("#60646a").lerp(Color("#858278"),q)
				if center.y>9. and normal.y<.98: col=Color("#9295a3").lerp(Color("#ccd0d5"),smoothstep(6,42,center.y)*.65)
				if center.y>32. and center.y+normal.y*28.>63.:col=Color("#e3e6df")
				for v:Vector3 in [v0,v1,v2]:
					st.set_normal(normal);st.set_color(col);st.add_vertex(v);faces.append(v)
	st.index()
	var land:=MeshInstance3D.new();land.name="FoldedGraniteAndAlpineHeath";land.mesh=st.commit();land.set_meta("solid_fixture",true)
	var m:=StandardMaterial3D.new();m.vertex_color_use_as_albedo=true;m.roughness=.98;m.metallic_specular=.09;land.material_override=m;render.add_child(land)
	var ground_body:=StaticBody3D.new();ground_body.add_to_group("break_floor");land.add_child(ground_body)
	var shell:=ConcavePolygonShape3D.new();shell.backface_collision=true;shell.set_faces(faces)
	var shape:=CollisionShape3D.new();shape.shape=shell;ground_body.add_child(shape)

func colmesh(vertices:PackedVector3Array,c:Color,par:Node3D)->void:
	var st:=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES);st.set_smooth_group(-1)
	for v:Vector3 in vertices:st.add_vertex(v)
	st.generate_normals();st.index()
	var part:=MeshInstance3D.new();part.set_meta("solid_fixture",true);part.mesh=st.commit()
	var paint:=coat(c).duplicate() as StandardMaterial3D;paint.cull_mode=BaseMaterial3D.CULL_DISABLED;part.material_override=paint;par.add_child(part)
	var phys:=StaticBody3D.new();part.add_child(phys);phys.add_to_group("fixture")
	if relative and is_instance_valid(h.mount):phys.set_meta("pivot",h.mount)
	var sh:=ConcavePolygonShape3D.new();sh.backface_collision=true;sh.set_faces(vertices)
	var shape:=CollisionShape3D.new();shape.shape=sh;phys.add_child(shape)

func dish(par:Node3D,p:Vector3,normal:Vector3,r:float,c:Color)->void:
	# Actual rim/bowl, not a sphere: a tilted twelve-petal paraboloid, with
	# physical triangles only where the aluminum is visible.
	var n:=normal.normalized();var u:=n.cross(Vector3.UP).normalized();if u.length()<.1:u=Vector3.RIGHT
	var v:=u.cross(n).normalized()
	var base:=PackedVector3Array();var alt:=PackedVector3Array()
	for i in 12:
		var a:float=TAU*i/12;var b:float=TAU*(i+1)/12
		var unit:Vector3=u*cos(a)+v*sin(a);var unit2:Vector3=u*cos(b)+v*sin(b)
		var pp:Vector3=p+unit*r*.52+n*r*.07;var pq:Vector3=p+unit2*r*.52+n*r*.07
		var cp:Vector3=p+unit*r+n*r*.29;var cq:Vector3=p+unit2*r+n*r*.29
		var bucket:=alt if i%4==0 else base
		bucket.append_array([p,pp,pq,pp,cp,cq,pp,cq,pq])
	colmesh(base,c,par);colmesh(alt,c.darkened(.10),par)

func tower(leg:Vector3,side:Vector3,tall:float,color:Color)->void:
	var hgt:=maxf(10.,tall)
	var up:=Vector3.UP;var along:=side.cross(up).normalized()
	var foot:=leg-up*hgt;var spread:=2.35
	for n in 3:
		var aa:=TAU*n/3.;var bb:=TAU*(n+1)/3.
		var radial:=side*cos(aa)+along*sin(aa);var nxt:=side*cos(bb)+along*sin(bb)
		var a:=foot+radial*spread;var b:=leg+radial*.70
		bar(a,b,.32,color)
		var steps:=4
		for k in steps:
			var f:=float(k)/steps;var t:=float(k+1)/steps
			var other:Vector3=(foot+nxt*spread).lerp(leg+nxt*.70,t)
			bar(a.lerp(b,f),other,.16,GUN)
	brick(foot+up*1.2,Vector3(6,4.0,6),STONE)

func static_grip(row:Array,i:int,before:Vector3,after:Vector3,accent:Color)->void:
	var point:Vector3=row[1]
	origin(row[0],point)
	var flat:Vector3=(after-before)*Vector3(1,0,1);flat=flat.normalized()
	var side:=flat.cross(Vector3.UP).normalized()*(-1. if i%4 in [1,2] else 1.)
	if i==10:side=-side # The outer guy mast must not intrude into the low saddle's rejoining swing.
	var along:=side.cross(Vector3.UP).normalized()
	var mantle:Vector3=side*(20.0 if i%3==0 else 15.0)
	var ws:=point+mantle
	var leg:=mantle+Vector3.UP*1.15
	fuse=true
	tower(leg,side,point.y-surface_y(ws.x,ws.z)+2.,OXIDE if i%4==0 else GUN)
	# Side jibs bear every grip: the leading silhouette is hardware, never a
	# repeated floating box. The open space between rods is physically open.
	var lug:=Vector3(2.55 if side.x>=0 else -2.55,.24,0)
	bar(leg,lug,.46,IRON)
	bar(leg+Vector3.UP*3.1,lug+Vector3.RIGHT*signf(lug.x)*.63,.25,IRON)
	fuse=false
	if i%4==0:
		# Broad three-element Yagi: long silver directors with painted tips.
		bar(Vector3(-5.65,0,0),Vector3(5.65,0,0),.91,accent)
		for x:float in [-4.25,0.,3.8]:
			var wid:=3.2-x*.16
			bar(Vector3(x,0,-wid),Vector3(x,0,wid),.37,ICE)
			bar(Vector3(x-.44,0,0),Vector3(x+.44,0,0),1.03,accent)
	elif i%4==1:
		# Ceramic bobbins stepped around a coax strain bar, with exposed axle.
		bar(Vector3(-5.5,0,0),Vector3(5.5,0,0),.76,accent)
		for xx:float in [-4.1,-2.55,-1.,1.,2.55,4.1]:
			bar(Vector3(xx-.25,0,0),Vector3(xx+.25,0,0),1.52,ICE)
	elif i%4==2:
		# Offset dish aimed into the visible throat/receiver.
		bar(Vector3(-4.9,0,0),Vector3(4.9,0,0),1.17,accent)
		for side2 in [-1,1]:
			bar(Vector3(side2*3.65,0,0),Vector3(side2*4.6,0,0),1.52,ICE)
		var p:=side*11.-Vector3.UP*1.5
		dish(station,p,(-side+Vector3.UP*.40).normalized(),5.9,ICE)
		for flip in [-1,1]:bar(p+along*flip*4.2+Vector3.UP*.25,side*2.0,.23,IRON)
	else:
		# Twin contact horns, rounded ferrule and the square profile of an
		# actual waveguide connecting them, not an oversized aim platform.
		brick(Vector3.ZERO,Vector3(7.4,1.46,1.84),accent)
		for flip in [-1,1]:
			bar(Vector3(flip*3.,0,0),Vector3(flip*4.65,0,0),1.25,ICE)
			bar(Vector3(flip*4.65,0,0),Vector3(flip*5.45,0,0),1.83,accent)
	if i==0:h.mark_first_beam(station)
	# Only the low route has the twin black aerial cables, carried just
	# off the travel corridor at mast height.
	if i in [8,9,10]:
		bar(leg+along*1.1,leg+along*1.1+flat*11.-Vector3.UP*1.15,.18,DARK)
		bar(leg-along*1.1,leg-along*1.1+flat*11.-Vector3.UP*1.15,.18,DARK)

func tracking()->void:
	var c:Vector3=h.CENTER
	origin("ObservatoryPedestal",c)
	fuse=true
	tower(Vector3.DOWN*5,Vector3.RIGHT,c.y-surface_y(c.x,c.z)-4.,OXIDE)
	bar(Vector3.DOWN*6,Vector3.DOWN*1.4,4.0,IRON)
	bar(Vector3.DOWN*2,Vector3.ZERO,3.5,ICE)
	h.mount=Node3D.new();h.mount.name="ReciprocalAzimuth";render.add_child(h.mount);h.mount.position=c
	origin("TrackingFeed",h.FEED_OFFSET,h.mount)
	fuse=false
	h.feed=station
	bar(Vector3(-3.8,0,0),Vector3(3.8,0,0),1.4,GOLD)
	for x:float in [-2.9,2.9]:bar(Vector3(x-.34,0,0),Vector3(x+.34,0,0),1.82,WARM)
	for z:float in [-1.25,1.25]:bar(Vector3(1.2,0,z),Vector3(18,-4.1,z*1.5),.39,IRON)
	var bowl:=Vector3(14,-5.,-7.5)
	# The azimuth hub and dish rotate together. A fork supports the back
	# of the bowl; it never crosses the facing surface or the feed mouth.
	var hub:Vector3=-h.FEED_OFFSET+Vector3.DOWN*.8
	for zz:float in [-1,1]:
		bar(hub+Vector3.BACK*zz*2.2,bowl+Vector3(0,-.35,zz*1.4),.60,GUN)
		bar(hub+Vector3.BACK*zz*1.5,Vector3(17.9,-4.1,zz*1.86),.45,IRON)
	var facing:=Vector3(-14.,5.,7.5).normalized()
	dish(station,bowl,facing,10.4,Color("#a9bfcd"))
	var horiz:=facing.cross(Vector3.UP).normalized()
	var vert:=horiz.cross(facing).normalized()
	for j in 12:
		var aa:=TAU*j/12.;var bb:=TAU*(j+1)/12.
		var a:Vector3=(horiz*cos(aa)+vert*sin(aa))*10.4
		var b:Vector3=(horiz*cos(bb)+vert*sin(bb))*10.4
		bar(bowl+a+facing*3.03,bowl+b+facing*3.03,.21,GOLD if j%3==0 else GUN)
		if j in [0,4,8]:bar(bowl+a+facing*3.03,Vector3.ZERO,.19,IRON)
	# Alignment is also visibly mechanical: two fins open near the register
	# and a separate pointer follows the actual turntable angle.
	for i in 2:
		var v:=Node3D.new();station.add_child(v);v.position=Vector3(i*3.8-1.9,1.,.15);h.vanes.append(v)
		var mesh:=MeshInstance3D.new();mesh.mesh=unit_box;mesh.material_override=coat(WARM);v.add_child(mesh)
		mesh.set_meta("solid_fixture",true);mesh.position=Vector3(0,.9,0);mesh.scale=Vector3(.30,1.8,.18)
	h.dial=Node3D.new();h.mount.add_child(h.dial);h.dial.position=Vector3(-2,-2.5,4.5)
	var pointer:=MeshInstance3D.new();pointer.mesh=unit_box;pointer.material_override=coat(OXIDE)
	h.dial.add_child(pointer);pointer.set_meta("solid_fixture",true);pointer.position=Vector3(0,2.,0);pointer.scale=Vector3(.65,4.,.30)

func buildings()->void:
	fuse=true
	# Low solid concrete observation houses, horns and striped red windsocks
	# sit beside (not in) Shitter's chase line. The broadcast hut frames the roll.
	for d in [[Vector3(10,0,-66),-1],[Vector3(-122,0,-202),1],[Vector3(38,0,-301),-1],[Vector3(173,0,-135),1],[Vector3(255,0,-260),1]]:
		var p:Vector3=d[0];p.y=surface_y(p.x,p.z)-.9;origin("RepeaterHut",p)
		brick(Vector3(0,4.7,0),Vector3(17.,11.5,10.),ICE)
		# The ridge is faceted: check each downhill corner rather than
		# assuming the terrain under the middle supports the entire building.
		for xx:float in [-7.1,7.1]:
			for zz:float in [-3.8,3.8]:
				var rise:float=surface_y(p.x+xx,p.z+zz)-p.y-.45
				if rise< -1.05:bar(Vector3(xx,-.8,zz),Vector3(xx,rise,zz),.65,GUN)
		brick(Vector3(0,10.3,0),Vector3(18.4,.85,11.5),IRON)
		brick(Vector3(0,6.3,5.16),Vector3(12.6,2.9,.32),DARK)
		for j in 5:brick(Vector3(-5.4+j*2.7,6.3,5.37),Vector3(.24,3.,.20),ICE)
		bar(Vector3(8,10,0),Vector3(8,19,0),.25,GUN)
		for j in 3:bar(Vector3(8+j*1.3,18.7-j*.24,.0),Vector3(9.3+j*1.3,18.46-j*.24,.0),1.02-j*.18,OXIDE if j!=1 else ICE)
	var end:Vector3=h.PAPER
	origin("FMControlRoom",end)
	# A remote signal cabinet below and behind the finish suggests a destination
	# without blocking the roll or the last transfer.
	brick(Vector3(5,-7.,-10),Vector3(17.,7.,9.),ICE)
	brick(Vector3(5,-3.15,-10),Vector3(18.6,.75,10.2),OXIDE)
	brick(Vector3(5,-5.5,-5.4),Vector3(11.,1.25,.3),DARK)
	for x:float in [-1,11]:
		var foot_y:=minf(-10.,surface_y(end.x+x,end.z-10.)-end.y-.6)
		bar(Vector3(x,-9.,-10.),Vector3(x,foot_y,-10.),.78,IRON)
	# Tuning desk and booth share a real steel mounting frame. The low
	# supports are outside the release path from the last summit horn.
	var floor_:float=minf(-7.3,surface_y(end.x,end.z)-end.y-.6)
	bar(Vector3(0,-5.43,0),Vector3(0,floor_,0),1.1,IRON)
	bar(Vector3(0,-5.43,0),Vector3(0,-6.0,0),3.05,GUN)
	for xx:float in [-1.7,1.7]:
		bar(Vector3(xx,-5.7,-.6),Vector3(xx,-7.5,-6.0),.26,GUN)
	# Distant receiving dishes: distinct silhouettes against a folded horizon.
	for at:Vector3 in [Vector3(37,0,-108),Vector3(-142,0,-265),Vector3(126,0,-309),Vector3(280,0,-177)]:
		at.y=surface_y(at.x,at.z)
		origin("RemoteReceivingDish",at)
		tower(Vector3(0,22,0),Vector3.RIGHT,24.,GUN)
		dish(station,Vector3(0,23,0),Vector3(-.47,.78,.4),9.4,ICE)
		bar(Vector3(0,23,0),Vector3(-5,32,4),.47,OXIDE)
		bar(Vector3(-6.2,32.2,4),Vector3(-3.8,32.2,4),.95,ICE)

func surface_y(x:float,z:float)->float:
	# Match the triangles that are actually on screen. The unjittered height
	# function alone lets the edges of a narrow road float above a coarse facet.
	var px:=floori((x+420.)/SPACING);var pz:=floori((z+616.)/SPACING)
	for iz in range(maxi(0,pz-1),mini(ROWS,pz+2)):
		for ix in range(maxi(0,px-1),mini(COLS,px+2)):
			var a:=iz*(COLS+1)+ix;var b:=a+1;var c:=a+COLS+1;var d:=c+1
			var ids:=[a,b,d,a,d,c] if (ix+iz)%2 else [a,b,c,b,d,c]
			for off in [0,3]:
				var v:=terrain_grid[ids[off]];var e:=terrain_grid[ids[off+1]]-v;var f:=terrain_grid[ids[off+2]]-v
				var denom:=e.x*f.z-e.z*f.x
				var u:=((x-v.x)*f.z-(z-v.z)*f.x)/denom;var w:=(e.x*(z-v.z)-e.z*(x-v.x))/denom
				if minf(u,w)>=-.0001 and u+w<=1.0001:return v.y+u*e.y+w*f.y
	return ground(x,z)

func roadway_strip(st:SurfaceTool,a:Vector2,b:Vector2,sa:Vector2,sb:Vector2,l:float,r:float,c:Color,y:float)->void:
	var al:=a+sa*l;var ar:=a+sa*r;var bl:=b+sb*l;var br:=b+sb*r
	for q:Vector2 in [al,ar,br,al,br,bl]:
		st.set_color(c);st.set_normal(Vector3.UP);st.add_vertex(Vector3(q.x,surface_y(q.x,q.y)+y,q.y))

func service_road()->void:
	var nodes:Array[Vector2]=[Vector2(22,12),Vector2(13,-42),Vector2(-1,-68),Vector2(-48,-96),Vector2(-92,-116),Vector2(-115,-152),Vector2(-119,-201),Vector2(-105,-250),Vector2(-54,-275),Vector2(14,-286),Vector2(45,-302),Vector2(66,-270),Vector2(57,-240),Vector2(78,-204),Vector2(115,-178),Vector2(169,-140),Vector2(205,-149),Vector2(245,-182),Vector2(259,-224),Vector2(253,-263),Vector2(235,-270)]
	var pts:Array[Vector2]=[]
	for i in nodes.size()-1:
		var a:=nodes[maxi(0,i-1)];var b:=nodes[i];var c:=nodes[i+1];var d:=nodes[mini(i+2,nodes.size()-1)]
		var steps:=ceili(b.distance_to(c)/2.2)
		for j in steps:pts.append(b.cubic_interpolate(c,a,d,float(j)/steps))
	pts.append(nodes[-1])
	var st:=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(1,pts.size()):
		var sa:=pts[maxi(0,i-2)].direction_to(pts[i]).orthogonal()
		var sb:=pts[i-1].direction_to(pts[mini(i+1,pts.size()-1)]).orthogonal()
		var widths:=[-2.35,-1.75,-.85,.85,1.75,2.35]
		var colors:=[Color("#777568"),Color("#c2b39a"),Color("#9c9079"),Color("#c2b39a"),Color("#777568")]
		for j in 5:roadway_strip(st,pts[i-1],pts[i],sa,sb,widths[j],widths[j+1],colors[j],.13)
	st.index();var path:=MeshInstance3D.new();path.name="TwinRutsToTheTransmitter";path.set_meta("solid_fixture",true)
	path.mesh=st.commit();render.add_child(path)
	var m:=StandardMaterial3D.new();m.vertex_color_use_as_albedo=true;m.roughness=.98;m.metallic_specular=.05;m.cull_mode=BaseMaterial3D.CULL_DISABLED;path.material_override=m
	# Contiguous non-interactive 13cm decal over the fully modeled terrain,
	# rather than a second collision strip that could cause seam impacts.

func woodland()->void:
	var st:=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES);st.set_smooth_group(-1)
	var forest:=StaticBody3D.new();forest.name="AlpineTreeSurfaces";forest.add_to_group("fixture");render.add_child(forest)
	var rng:=RandomNumberGenerator.new();rng.seed=617404
	for cluster:Vector2 in [Vector2(-23,-42),Vector2(34,-92),Vector2(-67,-73),Vector2(-129,-137),Vector2(-139,-224),Vector2(-81,-300),Vector2(-20,-220),Vector2(14,-319),Vector2(44,-210),Vector2(100,-238),Vector2(150,-192),Vector2(197,-102),Vector2(256,-127),Vector2(289,-209),Vector2(203,-270),Vector2(-3,19)]:
		var patch:=PackedVector3Array()
		for t in 7:
			var rad:=rng.randf_range(0.,12.);var theta:=rng.randf()*TAU;var q:=cluster+Vector2(cos(theta),sin(theta))*rad
			var base:=Vector3(q.x,surface_y(q.x,q.y)-.24,q.y)
			var tall:=rng.randf_range(3.8,8.0);var wid:=rng.randf_range(1.1,2.1)
			var leaf:=Color("#254c47").lerp(Color("#4c6c4b"),rng.randf())
			for band in 3:
				var radius:=wid*(1.0-band*.20);var bottom:=base+Vector3.UP*(tall*(.025+.21*band))
				var apex:=base+Vector3.UP*(tall*(.57+.21*band))
				for j in 6:
					var aa:=j*TAU/6.+theta;var bb:=(j+1)*TAU/6.+theta
					var left:=bottom+Vector3(cos(aa)*radius,0,sin(aa)*radius);var right:=bottom+Vector3(cos(bb)*radius,0,sin(bb)*radius)
					for v:Vector3 in [apex,left,right,bottom,right,left]:
						st.set_color(leaf.lightened(band*.035));st.add_vertex(v);patch.append(v)
		var sh:=ConcavePolygonShape3D.new();sh.backface_collision=true;sh.set_faces(patch)
		var collision:=CollisionShape3D.new();collision.shape=sh;forest.add_child(collision)
	st.generate_normals();st.index();var p:=MeshInstance3D.new();p.mesh=st.commit();p.name="WindsweptPines";p.set_meta("solid_fixture",true);render.add_child(p)
	var m:=StandardMaterial3D.new();m.vertex_color_use_as_albedo=true;m.roughness=.97;m.metallic_specular=.04;m.cull_mode=BaseMaterial3D.CULL_DISABLED;p.material_override=m

func build()->void:
	prepare_land();terrain();service_road();woodland()
	var seq:Array=h.ENTRY+h.LOW+h.HOME
	for i in seq.size():static_grip(seq[i],i,seq[i-1][1] if i>0 else h.START,seq[i+1][1] if i+1<seq.size() else h.PAPER,MINT)
	static_grip(h.HIGH[1],34,h.HIGH[0][1],h.HOME[0][1],GOLD)
	tracking();buildings();seal()
