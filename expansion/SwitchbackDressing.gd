extends RefCounted
## An interrupted mountain road: blue-grey asphalt on umber cut stone,
## a blasted-out gap, work pods on the outside and a folded return road.
const Kit:=preload("res://expansion/HotelBaggageDressing.gd")
const STONE:=Color("#ae896f")
const STRATA:=Color("#bf9e81")
const SHALE:=Color("#866c69")
const ROAD:=Color("#64696a")
const LINE:=Color("#eee6c5")
const RUBBER:=Color("#424a4c")
const YELLOW:=Color("#eba850")
const RUST:=Color("#bf7753")
const SEA:=Color("#69999d")
const IRON:=Color("#53696b")
const PINE:=Color("#647c68")
static func ribbon(raw:Array)->PackedVector3Array:
	var res:=PackedVector3Array()
	for i in raw.size()-1:
		var a:Vector3=raw[i];var b:Vector3=raw[i+1]
		for j in 7:res.append(a.cubic_interpolate(b,raw[maxi(0,i-1)],raw[mini(raw.size()-1,i+2)],j/7.0))
	res.append(raw[-1]);return res
static func deck(d,raw:Array,label:String,w:float=12.5):
	var p:=ribbon(raw)
	d.strip(p,-w,w,ROAD,label);d.strip(p,-w-1.1,-w,STRATA,label+"ShoulderA");d.strip(p,w,w+1.1,STRATA,label+"ShoulderB")
	var raised:=PackedVector3Array()
	for v in p:raised.append(v+Vector3.UP*.06)
	d.strip(raised,-w+1.1,-w+1.31,LINE,label+"PaintL")
	d.strip(raised,w-1.31,w-1.1,LINE,label+"PaintR")
	for i in range(0,p.size()-1):
		var a:=p[i];var b:=p[i+1]
		# Colliders live on the road, not in the sky between its two legs.
		if a.distance_squared_to(b)>.16: d.deck_contact(a-Vector3.UP*.5,b-Vector3.UP*.5,w*2,1.0,label+"Surface")
		if i%3==1:d.beam(a+Vector3.UP*.085,a.lerp(b,.75)+Vector3.UP*.085,.27,.05,LINE)
		if i%3 not in [0,1]:continue
		var side:=a.direction_to(b).cross(Vector3.UP).normalized()
		var edge:=a+side*(w+.7)
		d.rod(edge-Vector3.UP*.08,edge+Vector3.UP*1.36,.26,IRON)
		if i+2<p.size():
			var edge2:=p[i+2]+(p[i+1].direction_to(p[i+2]).cross(Vector3.UP).normalized())*(w+.7)
			d.beam(edge+Vector3.UP*1.14,edge2+Vector3.UP*1.14,.29,.42,IRON)
	rock_cut(d,p,w,label)
	for i in range(0,p.size()-1,12):
		var c:=p[i];var side:=p[i].direction_to(p[i+1]).cross(Vector3.UP).normalized()
		var at:=c-side*(w+.6)
		d.cube(at+Vector3.UP*.22,Vector3(1.55,.29,1.55),RUBBER)
		d.obj("cone",at+Vector3.UP*1.24,Vector3(1.2,2.21,1.2),YELLOW)
		d.cyl(at+Vector3.UP*1.28,Vector3(.7,.27,.7),LINE)

static func quad(st:SurfaceTool,a:Vector3,b:Vector3,c:Vector3,e:Vector3,tint:Color):
	var n:Vector3=(b-a).cross(c-a).normalized()
	if n.length_squared()<.01:return
	for p:Vector3 in [a,b,c,a,c,e]:st.set_color(tint);st.set_normal(n);st.add_vertex(p)
static func cliff_mesh(d,st:SurfaceTool,label:String):
	var target:=MeshInstance3D.new()
	var tint:=StandardMaterial3D.new();tint.vertex_color_use_as_albedo=true
	tint.roughness=.96;tint.metallic_specular=.04;tint.cull_mode=BaseMaterial3D.CULL_DISABLED
	target.mesh=st.commit();target.material_override=tint;target.name=label
	target.set_meta("solid_fixture",true);d.world.add_child(target)
	# A late/low run cannot fly through a cliff face visible on the phone.
	# Distant mountain silhouettes stay render-only; no new grapple surfaces.
	if label.ends_with("CutStone") or label=="OldQuarrySpine":
		var rock_hull:=target.mesh.create_trimesh_shape()
		if rock_hull:
			rock_hull.backface_collision=true
			d.contact(Vector3.ZERO,rock_hull,Basis.IDENTITY,"RockFace")
static func rock_cut(d,p:PackedVector3Array,w:float,label:String):
	# Conforming strata share exactly the tarmac's slope. No flat disc can
	# poke through lower asphalt at a bend; the near face is uninterrupted.
	var rock:=SurfaceTool.new();rock.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rows:Array=[]
	for i in p.size():
		var ahead:Vector3=p[mini(i+1,p.size()-1)]-p[maxi(i-1,0)]
		var sd:Vector3=ahead.cross(Vector3.UP).normalized()
		var t:=i*.37; var row:Array=[]
		for hand in [-1.0,1.0]:
			var verts:Array[Vector3]=[]
			for k in 6:
				var smooth:=sin(t*.65+hand*.47)
				var scale_k:float=[1.0,1.06,1.10,1.30,1.45,1.7][k]
				var h:float=[-.14,-3.0,-7.6,-17,-32,-76][k]
				var rough:=0.0 if k==0 else (sin(t*.93+k*1.3)+smooth)*minf(2.4,k*.7)
				if label=="UpperRoad" and hand>0.0:
					# A vertical blasted face leaves clearance where the lower
					# return approaches the depot beneath the outbound road.
					scale_k=1.0+(scale_k-1.0)*.19
					rough*=.28
				verts.append(p[i]+sd*hand*((w+1.05)*scale_k+rough)+Vector3.UP*(h+rough*.55))
			row.append(verts)
		rows.append(row)
	for i in rows.size()-1:
		for hand in 2:
			for k in 5:
				var a:Vector3=rows[i][hand][k];var b:Vector3=rows[i+1][hand][k]
				var c:Vector3=rows[i+1][hand][k+1];var e:Vector3=rows[i][hand][k+1]
				var tone:Color=[STRATA,STONE,SHALE,STONE,SHALE][k]
				tone=tone.darkened(.038*(.5+.5*sin(i*.83+hand*2.11)))
				if hand==0:quad(rock,e,c,b,a,tone)
				else:quad(rock,a,b,c,e,tone)
	for i in [0,rows.size()-1]:
		for k in 5:quad(rock,rows[i][0][k],rows[i][1][k],rows[i][1][k+1],rows[i][0][k+1],[STRATA,STONE,SHALE,STONE,SHALE][k])
	cliff_mesh(d,rock,label+"CutStone")

static func butte(d,base:Vector3,rx:float,rz:float,h:float,phase:float,far:bool):
	var surf:=SurfaceTool.new();surf.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rows:Array=[]
	for k in 4:
		var row:Array[Vector3]=[]
		for j in 11:
			var a:=TAU*j/11.0
			var wobble:=1.0+.16*sin(a*3.0+phase)+.07*cos(a*5.0+phase*.63)
			var s:float=[1.28,1.0,.91,.65][k]
			var y:float=[0,.41,.58,.91][k]*h
			var top_noise:=h*.09*sin(a*2+phase)+h*.05*cos(a*3+phase)
			row.append(base+Vector3(rx*s*wobble*cos(a),y+top_noise,float(rz)*s*wobble*sin(a)))
		rows.append(row)
	var palette:Array=[Color("#788f83"),Color("#92a595"),Color("#8a9d8d"),Color("#9fae94")] if far else [SHALE,STONE,STRATA,Color("#8d9970")]
	for j in 11:
		var nx:=(j+1)%11
		for k in 3:quad(surf,rows[k][j],rows[k][nx],rows[k+1][nx],rows[k+1][j],palette[k])
		var a:Vector3=rows[3][j];var b:Vector3=rows[3][nx];var c:=base+Vector3(rx*.1,h,rz*.13)
		for v in [a,b,c]:surf.set_color(palette[3]);surf.set_normal(Vector3.UP);surf.add_vertex(v)
	cliff_mesh(d,surf,"BackCountry" if far else "OldQuarrySpine")
static func rig(d,p:Vector3,i:int,g):
	var z:float=1 if i%2==0 else -1
	# Each fixture grows from a roadside upright or a clearly visible crane cable.
	var base:=p+Vector3(13.7*z,-32,-1.0)
	# On the return hairpin, a world-X offset alternated the piers INTO
	# the flight corridor. Cantilever them from the outside bank instead.
	if i>=9:
		var outward:=Vector3(p.x-90.,0,p.z+164.).normalized()
		base=p+outward*25.5-Vector3.UP*32.
	var high:=base+Vector3.UP*35.0
	# Pile extends into the road cut or quarry bed even where the
	# hairpin drops away from the mast's XY footprint.
	d.rod(Vector3(base.x,-68.2,base.z),high,1.22,IRON)
	if i in [2,3,5,8,11,14,17]:
		var tip:=p+Vector3(0,7.2,0)
		d.beam(high,tip,1.15,1.04,YELLOW)
		d.rod(high-Vector3.UP*3.8,tip,0.37,RUST)
		d.rod(tip,p+Vector3.UP*.65,.24,RUBBER)
	else:
		d.beam(high,p+Vector3.UP*.65,1.0,.8,IRON)
		d.rod(high-Vector3.UP*3.4,p+Vector3(2.4*z,2.0,0),.43,IRON)
static func digger(d,at:Vector3,rot:float,scale_factor:float):
	var b:=Basis(Vector3.UP,rot)
	var w=func(x:float,y:float,z:float)->Vector3:return at+b*Vector3(x,y,z)*scale_factor
	for x in [-2.15,2.15]:
		d.obj("box",w.call(x,.9,0),Vector3(1.24,1.72,6.8)*scale_factor,RUBBER,b)
		for z in [-2.5,-1.25,0,1.25,2.5]:
			d.rod(w.call(x-0.67,.95,z),w.call(x+.67,.95,z),.66*scale_factor,IRON)
	d.obj("box",w.call(0,2.45,.7),Vector3(4.6,2.05,5.45)*scale_factor,YELLOW,b)
	d.obj("box",w.call(-1,4.0,-.8),Vector3(2.1,2.7,2.5)*scale_factor,IRON,b)
	d.obj("box",w.call(-1,4.4,-.8),Vector3(2.12,1.32,2.52)*scale_factor,SEA,b)
	d.beam(w.call(1.45,3.1,-1),w.call(1.45,8.5,-5),1.2*scale_factor,1.12*scale_factor,YELLOW)
	d.beam(w.call(1.45,8.5,-5),w.call(1.45,4.7,-9.7),.83*scale_factor,.83*scale_factor,YELLOW)
	d.rod(w.call(1.45,3.4,-2.45),w.call(1.45,7.6,-5.5),.52*scale_factor,SHALE)
	d.obj("box",w.call(1.45,4.2,-9.7),Vector3(2.0,1.7,2.5)*scale_factor,IRON,b.rotated(b.x,-.42))
static func decorate(g):
	var d:=Kit.new(g,"SwitchbackCivilWorks")
	var high:Array=[g.START+Vector3(0,-1.0,8),g.START+Vector3(0,-1.0,0)]
	for mark:Array in g.ENTRY:high.append(mark[1]-Vector3.UP*31.0)
	var low:Array=[]
	for mark:Array in g.HOME:low.append(mark[1]-Vector3.UP*34.0)
	low.append(g.FINISH-Vector3.UP*5.0);low.append(g.FINISH+Vector3(-19,-5,8))
	deck(d,high,"UpperRoad");deck(d,low,"LowerRoad")
	# The former through-road is torn out. The thinner detachable scaffold
	# heads west around the visible drop rather than paving over the short cut.
	var split:Array=[high[-1]]
	for station:Array in g.OUTSIDE:split.append(station[1]-Vector3(14,29,0))
	split.append(low[0]+Vector3(-21,-11,4)); split.append(low[0]+Vector3(-11,-3,-1))
	var cat:=ribbon(split)
	d.strip(cat,-3.6,3.6,RUST,"ScaffoldGallery")
	for i in range(0,cat.size()-1):
		d.deck_contact(cat[i]-Vector3.UP*.36,cat[i+1]-Vector3.UP*.36,7.2,.72,"Gallery")
		if i%3==0:
			d.beam(cat[i]-Vector3(3.6,-.03,0),cat[i]+Vector3(3.6,.03,0),.32,.2,IRON)
			d.rod(cat[i]-Vector3(2.9,0,0),Vector3(cat[i].x-2.9,-67.4,cat[i].z),.54,IRON)
			d.rod(cat[i]+Vector3(2.9,0,0),Vector3(cat[i].x+2.9,-67.4,cat[i].z),.54,IRON)
	for j in (g.ENTRY+g.OUTSIDE+g.CUT+g.HOME).size():
		var t:Array=(g.ENTRY+g.OUTSIDE+g.CUT+g.HOME)[j]
		rig(d,t[1],j,g)
	# Distinct quarry bed, slanted terraces, pines and the old tunnel mouth.
	d.rounded(Vector3(82,-68,-142),Vector3(630,2.0,590),48.0,SEA,"TheSound")
	# A long fractured bluff stands between the two roads. The high shoulders
	# screen the turn and the lower leg later reveals the delivery shed.
	butte(d,Vector3(102,-65,-175),16.3,42.0,81.0,.75,false)
	butte(d,Vector3(97,-65,-153),17,31,62,2.47,false)
	for k in 11:
		var ang:=k*TAU/11.0
		var pine:=Vector3(97+cos(ang)*250,-71,-149+sin(ang)*227)
		butte(d,pine,74+13*sin(k*1.7),70+17*cos(k),81+27*cos(k*1.2),k*.72,true)
	for j in [2,4,6,8,10]:
		var q:Vector3=low[mini(j,low.size()-1)]
		for k in 4:
			var p:=q+Vector3(-26-j%3*1.4,-15,7*k-10)
			d.rod(p,p+Vector3.UP*4.2,.72,IRON)
			d.obj("cone",p+Vector3.UP*7.5,Vector3(5.4,10.8,5.4),PINE)
	# Keep the moving gap's background quiet: construction vehicles sit
	# on actual lay-bys, not floating across the rider's line.
	for datum in [[high[4],-1.0,1.1],[low[7],1.0,.94]]:
		var base:Vector3=datum[0]+Vector3(float(datum[1])*24,-2,1)
		d.rounded(base-Vector3.UP*1.2,Vector3(28,2.4,22),6,STONE,"MachineryLayby")
		digger(d,base,float(datum[1])*.7,float(datum[2]))
	# A severed concrete bridge barrier bears the optional grind; the gold
	# coping is the solver surface. The footings are well below the usable top.
	var ga:Vector3=g.GUARD_START
	var gb:Vector3=g.GUARD_END
	var guide:Vector3=ga.direction_to(gb)
	var right_v:Vector3=guide.cross(Vector3.UP).normalized()
	# A white reflector and paired diagonal stencils specifically read as a
	# driveable top, not a decorative floating plank. Leave the center clear.
	var normal:=right_v.cross(guide).normalized()
	for hand in [-1.0,1.0]:
		var ra:Vector3=ga+right_v*hand*2.05+normal*.045
		var rb:Vector3=gb+right_v*hand*2.05+normal*.045
		d.beam(ra,rb,.148,.044,LINE)
	for segment in [1.7,2.9,8.2,9.4]:
		var mid:Vector3=ga+guide*segment+normal*.062
		for hand in [-1.0,1.0]:
			d.beam(mid+right_v*hand*.38,mid+right_v*hand*1.72-guide*.58,.26,.053,RUBBER)
	for i in 9:
		var c:Vector3=ga.lerp(gb,.05+i*.11)
		d.beam(c-right_v*2.3-Vector3.UP*.95,c+right_v*2.3-Vector3.UP*.95,2.2,.58,LINE if i%2==0 else RUST)
		if i%3==1:
			d.rod(c-Vector3.UP*1.1,Vector3(c.x,-67.4,c.z),.95,IRON)
			d.beam(c-Vector3.UP*3.2-right_v*2,c-Vector3.UP*1.2+right_v*2,.45,.45,IRON)
	var finish:Vector3=g.FINISH-Vector3.UP*4.5
	var depot:=d.rounded(finish-Vector3.UP*.75,Vector3(19,1.4,14),3.5,IRON,"SupplyDepot")
	preload("res://expansion/WorksContacts.gd").mesh_surface(g,depot)
	var canopy:=finish+Vector3(-9,8,-7)
	d.cube(canopy,Vector3(16,1,8.5),RUST)
	for x in [-6.5,6.5]:d.rod(canopy+Vector3(x,-7.4,-1),canopy+Vector3(x,0,-1),.68,IRON)
	d.text(canopy+Vector3(0,-1.2,4.35),"ROLL  DEPOT",1.35,LINE)
	preload("res://expansion/WorksContacts.gd").mounted_props(g,d)
	for node in d.world.get_children():
		if node is MeshInstance3D and (str(node.name).contains("Shoulder") or str(node.name).begins_with("MachineryLayby")):
			preload("res://expansion/WorksContacts.gd").mesh_surface(g,node)
	d.seal()
