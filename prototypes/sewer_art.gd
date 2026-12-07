extends RefCounted
## Egg-section interceptors, two settling vats and a real diagonal overflow.
## The arch is never filled by a fake collidable door: the sluice opening is
## always navigable, its side regulator controls the surge, not the passage.
const Art:=preload("res://expansion/AquaWorksArt.gd")
const BRICK:=Color("#916f60")
const LIME:=Color("#7f8474")
const STONE:=Color("#878d80")
const IRON:=Color("#3f5655")
const RED:=Color("#b06b51")
const YELLOW:=Color("#f4bf67")
const CREAM:=Color("#e9dfbc")
const MOSS:=Color("#698c79")
const RIVER:=Color("#45776e")
const DARK:=Color("#294f50")
const GO:=Color("#9ae8aa")
const STOP:=Color("#ff8976")

static func decorate(g,spec:Dictionary):
	var art=Art.new(g,"Stormwater Infrastructure")
	var route:=Art.samples(spec.spawn,g.TARGETS,spec.goal)
	var bed:float=spec.floor_y+0.018
	var prev:Dictionary={}
	var current := SurfaceTool.new()
	current.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in route.size():
		var p:Vector3=route[i];p.y=bed
		var side:=Art.side_at(route,i)
		var heading:=Vector3(side.z,0,-side.x)
		var s:=float(i)/float(route.size()-1)
		var w:=15.0+2.5*sin(s*TAU*2.1)+3.2*exp(-pow((s-0.60)*8.0,2))
		if i>=16 and i<=26: w+=10.5 # Wide atmosphere of the settling works.
		var wl:=w*(1+0.08*sin(s*TAU*3.2))
		var wr:=w*(1-0.12*sin(s*TAU*2.6+1.1))
		var x:Dictionary={"a":p-side*wl,"b":p+side*wr,"aw":p-side*(wl+4.8),"bw":p+side*(wr+4.8)}
		if i>0:
			# Visible shallow water and its actual first-impact face agree.
			for vertex: Vector3 in [prev.a,x.a,x.b,prev.a,x.b,prev.b]:
				current.set_normal(Vector3.UP)
				current.add_vertex(vertex+Vector3.UP*0.045)
			for factors in [["a","aw"],["b","bw"]]:
				var k:String=factors[0];var kk:String=factors[1]
				var u:=Vector3.UP*2.3
				art.quad(prev[k],x[k],x[k]+u,prev[k]+u,DARK)
				art.quad(prev[k]+u,x[k]+u,x[kk]+u,prev[kk]+u,STONE)
				# Wrap raised navigation stripe around the service walk.
				art.beam(prev[k]+u,x[k]+u,.24,CREAM)
				art.quad(prev[kk],x[kk],x[kk]-u,prev[kk]-u,IRON)
				if i<15 or i>38:
					var height:=8.2+1.2*sin(i*.4)
					art.quad(prev[kk]+u,x[kk]+u,x[kk]+Vector3.UP*height,prev[kk]+Vector3.UP*height,BRICK)
			# A bank elsewhere rather than an infinite flat rectangle.
			for k in ["aw","bw"]:
				var sign_:float=1 if k=="bw" else -1
				var o:=side*sign_*(17+5*sin(i*0.36))
				art.quad(prev[k],x[k],x[k]+o+Vector3.UP*4.0,prev[k]+o+Vector3.UP*4.0,LIME)
		prev=x
		# Closed masonry vaults at the mouth / outfall. Open up completely
		# over the central tanks to make the fast chicane feel different.
		if (i>=2 and i<15 or i>=39 and i<=route.size()-3) and i%4==2:
			var center:=p+Vector3.UP*9.2
			var top:=route[i].y-bed-2.0
			# Broad masonry outfall clears the long, low optional return.
			vault(art,center,side,heading,w+3.8+(9.0 if i>=39 else 4.0),top+(6.0 if i>=39 else 10.0))
		if i%4==1 and (i<15 or i>37):
			var bp:Vector3=x.aw+Vector3.UP*3.8
			art.beam(bp,bp+Vector3.UP*3,.23,IRON)
			art.ellipsoid(bp+Vector3.UP*3.1,Vector3(.72,.85,.72),YELLOW,8,4)
		if i%6==1:
			for k in 3:
				var off:=side*float(k-1)*3.7+heading*(k*1.5)
				art.beam(p+off+Vector3.UP*.08,p+off+heading*(2.5+0.6*k)+Vector3.UP*.08,.10,Color("#90ad95"))
	# A true tank-rim setting. The rider actually traces the outside of the
	# digesters on the orange pipes; both water surfaces are deeply recessed.
	var foam=Art.new(art.root,"WaterMarkings")
	vessel(art,foam,Vector3(40,bed,-114),19,24,"EastSettlingWater")
	vessel(art,foam,Vector3(1,bed,-199),17,19,"WestSettlingWater")
	for i in g.TARGETS.size():
		var p:Vector3=g.TARGETS[i][1]
		var span:Vector3=g.TARGETS[i][2]
		Art.grip_plate(g.get_node_or_null(NodePath(g.TARGETS[i][0])),span,Color("#c88754"),Color("#765d51"),YELLOW)
		var side:=Art.side_at(route,(i+1)*4)
		var k:float=1 if i%2==0 else -1
		var pole:=p+side*k*(25 if i in [4,5,6] else 20)
		# Drain bars are real selectable stock boxes; we sculpt flanged
		# hangers above and beside them, never a false skin underneath.
		art.beam(p+Vector3.UP*1.25,pole+Vector3.UP*4,0.60,RED)
		art.beam(pole+Vector3.UP*4,Vector3(pole.x,bed+1,pole.z),.8,IRON)
		for edge: float in [-1,1]:
			art.box(p+Vector3(span.x*.42*edge,1.02,0),Vector3(.7,.28,span.z*.95),IRON)
		if i in [0,2,6,10]:
			var q:=pole+Vector3.UP*1.8
			art.rim(q,side*1.9,Vector3.UP*1.9,.20,RED,12)
			art.beam(q-side*1.65,q+side*1.65,.13,RED);art.beam(q-Vector3.UP*1.65,q+Vector3.UP*1.65,.13,RED)
	# The play path is a short concrete raceway curved beneath quay level.
	var flowing=Art.new(art.root,"OverflowFlow")
	var old_left:=Vector3.ZERO;var old_right:=Vector3.ZERO
	var old_bank_height := 0.0
	for n in 29:
		var t:=float(n)/28
		var q:Vector3=g.surge_point(t)
		var d:Vector3=g.surge_tangent(t).slide(Vector3.UP).normalized()
		var side:=Vector3(-d.z,0,d.x)
		var wide:=lerpf(8.4,4.8,smoothstep(0,.4,t))
		# Widen the mouth and leave sight to the upper brackets.
		var water:=q-Vector3.UP*maxf(1.25,(7.5*(1-smoothstep(0.0,.55,t))))
		var l:=water-side*wide;var r:=water+side*wide
		# This approach is a flared mouth. At full height the old side
		# rail pierced the ordinary route just beyond the inlet. Ramp
		# the wall up only once the ride has entered the channel.
		var bank_height := 1.5*smoothstep(0.12,0.36,t)
		if n:
			flowing.quad(old_left,l,r,old_right,Color("#69a291"))
			for pair in [[old_left,l],[old_right,r]]:
				var a:Vector3=pair[0];var b:Vector3=pair[1]
				if bank_height > .05:
					art.quad(a,b,b+Vector3.UP*bank_height,a+Vector3.UP*old_bank_height,STONE)
					art.beam(a+Vector3.UP*(old_bank_height+.03),b+Vector3.UP*(bank_height+.03),.12,CREAM)
			if n%3==0:
				var head:=water+d*1.8+Vector3.UP*.12
				foam.beam(head,water-side*.85+Vector3.UP*.12,.19,Color("#d5e6bd"))
				foam.beam(head,water+side*.85+Vector3.UP*.12,.19,Color("#d5e6bd"))
		old_left=l;old_right=r;old_bank_height=bank_height
	# Physical inlet aperture and its persistent side-mounted dual signal.
	var inlet:Vector3=g.INLET
	var right:=Vector3(-g.ENTRY_DIR.z,0,g.ENTRY_DIR.x)
	for sign_:float in [-1,1]:
		var foot:Vector3=inlet+right*sign_*(g.ENTRY_RADIUS+.8)+Vector3.DOWN*7.6
		art.beam(foot,foot+Vector3.UP*18.6,.46,IRON)
		for j in 6:
			art.beam(foot+Vector3.UP*(2.3+2.6*j),foot+Vector3.UP*(3.45+2.6*j),.49,YELLOW)
	var top:=inlet+Vector3.UP*10.8
	art.beam(top-right*(g.ENTRY_RADIUS+1),top+right*(g.ENTRY_RADIUS+1),.54,IRON)
	art.label(top+Vector3.UP*2.3,"OVERFLOW  02",CREAM,1.9,-g.ENTRY_DIR)
	signals(g,art,top+right*6.6-g.ENTRY_DIR*.8,right)
	var out:Vector3=g.surge_point(.80)
	art.label(out+Vector3(6.5,7.8,-1),"OUTFALL",CREAM,1.45,-g.surge_tangent(.8).slide(Vector3.UP).normalized())
	liquid_channel(g,current,bed+0.045)
	var finish:Vector3=spec.goal
	# A dark closed bend behind the end arch adds tunnel depth. The jambs
	# run to the ground and the rear wall is well beyond the finish trigger.
	var heel: Vector3 = finish + Vector3(0,-4.25,-18.4)
	var back: Node3D = g.box(heel,Vector3(30,24.2,2.5),Color("#3e4b49"),"break_floor")
	back.name="SolidOutfallBackWall"
	for side: float in [-1.0,1.0]:
		var wall: Node3D = g.box(heel+Vector3(side*13.7,0,5.2),Vector3(2.45,24.2,11.1),STONE,"break_floor")
		wall.name="SolidOutfallJamb"
		art.beam(heel+Vector3(side*12.2,-9.7,9.8),heel+Vector3(side*12.2,-9.7,-0.8),0.31,CREAM)
		for k in 4:
			var stripe: Vector3 = heel+Vector3(side*12.45,float(k)*5.0-8.5,10.55)
			art.beam(stripe,stripe+Vector3.UP*0.6,0.29,LIME)
	art.rim(finish+Vector3(0,2.2,-8),Vector3.RIGHT*13,Vector3.UP*13,.95,BRICK,24,0,PI)
	art.rim(finish+Vector3(0,2.2,-9.7),Vector3.RIGHT*13,Vector3.UP*13,.60,CREAM,24,0,PI)
	art.label(finish+Vector3(0,7.2,-7.7),"DRY GOODS",YELLOW,2.05)
	# Wet regulator/arrow faces are not a wall. Only the masonry, pipework and gate get hard surfaces.
	var shelf:Vector3=finish-Vector3.UP*4.85
	art.beam(Vector3(shelf.x,bed,shelf.z),shelf,.98,IRON)
	art.beam(Vector3(out.x+6.5,bed,out.z-1),out+Vector3(6.5,7.7,-1),.30,IRON)
	art.box(out+Vector3(6.5,7.8,-1.3),Vector3(8.,2.8,.42),IRON)
	art.beam(top,top+Vector3.UP*2.3,.38,IRON)
	art.bake();flowing.bake();foam.bake()
	var flow_mesh:MeshInstance3D=flowing.root.get_node("SculptedScenery")
	flow_mesh.material_override=preload("res://WaterLook.gd").surface("sewer")
	var spillway:=wet_surface(flow_mesh,flow_mesh.get_aabb().end.y)
	spillway.set_meta("sloped_flow_surface",true)
	preload("res://expansion/WorksContacts.gd").mesh_surface(g,art.root.get_node("SculptedScenery"))
	g.update_lamps()

static func liquid_channel(game: Node3D, surface: SurfaceTool, y: float):
	var panel := MeshInstance3D.new()
	panel.name = "SolidContactFlowChannel"
	panel.mesh = surface.commit()
	panel.material_override = preload("res://WaterLook.gd").surface("sewer")
	panel.set_meta("solid_fixture",true)
	panel.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	game.add_child(panel)
	wet_surface(panel,y)

static func wet_surface(panel:MeshInstance3D,y:float)->StaticBody3D:
	var water := StaticBody3D.new()
	water.collision_layer = 1 << 9
	water.collision_mask = 0
	water.add_to_group("water")
	panel.add_child(water)
	var shape := CollisionShape3D.new()
	var hull := panel.mesh.create_trimesh_shape()
	hull.backface_collision = true
	shape.shape = hull
	water.add_child(shape)
	var bounds := panel.mesh.get_aabb()
	bounds.position.y = y-1.7
	bounds.size.y = 1.7
	water.set_meta("pool_bounds",bounds)
	return water

static func vault(a,c:Vector3,right:Vector3,forward:Vector3,r:float,h:float):
	a.rim(c,right*r,Vector3.UP*h,.72,BRICK,16,0,PI)
	a.rim(c+forward*.9,right*r,Vector3.UP*h,.23,CREAM,16,0,PI)
	for j in 7:
		var phi:=PI*(j+.5)/7.0
		var off:=right*r*cos(phi)+Vector3.UP*h*sin(phi)
		a.beam(c+off-forward*1.3,c+off+forward*1.3,.41,STONE)
	for sign_:float in [-1,1]:
		var p:=c+right*r*sign_
		a.beam(p,p+Vector3.DOWN*9.6,.76,BRICK)

static func vessel(a,foam,c:Vector3,rx:float,rz:float,label:String):
	var tank=Art.new(a.root,label)
	tank.disk(c+Vector3.UP*.32,rx,rz,Color("#547e6e"),40)
	tank.bake()
	var panel:MeshInstance3D=tank.root.get_node("SculptedScenery")
	panel.material_override=preload("res://WaterLook.gd").surface("sewer")
	wet_surface(panel,c.y+.32)
	# Half-submerged concrete walls with a clean annular edge and a narrow
	# maintenance bridge across the off-route tank centre.
	for j in 40:
		var ti:=TAU*j/40.0;var tj:=TAU*(j+1)/40.0
		var p:=c+Vector3(cos(ti)*rx,0,sin(ti)*rz);var q:=c+Vector3(cos(tj)*rx,0,sin(tj)*rz)
		a.quad(p,q,q+Vector3.UP*4.4,p+Vector3.UP*4.4,STONE)
		a.beam(p+Vector3.UP*4.4,q+Vector3.UP*4.4,.62,CREAM)
		if j%3==0:
			a.beam(p+Vector3.UP*4.5,p+Vector3.UP*6.5,.16,IRON)
	a.rim(c+Vector3.UP*6.5,Vector3.RIGHT*rx,Vector3.BACK*rz,.14,IRON,40)
	a.beam(c+Vector3.UP*.25,c+Vector3.UP*4,.73,IRON)
	a.beam(c+Vector3.UP*4,c+Vector3.UP*4+Vector3.RIGHT*(rx-0.5),.7,RED)
	a.beam(c+Vector3.UP*4,c+Vector3.UP*4-Vector3.RIGHT*(rx-0.5),.42,IRON)
	foam.rim(c+Vector3.UP*.38,Vector3.RIGHT*rx*.72,Vector3.BACK*rz*.72,.11,MOSS,26)

static func signals(g,a,top:Vector3,side:Vector3):
	# Signal geometry is separate from the static combined mesh so red X /
	# green chevrons can change instantly and remain accessible without colour.
	var face:Vector3=-g.ENTRY_DIR
	a.frame(top,side*2.1,Vector3.UP*1.8,face*.25,IRON)
	var mount:Vector3=top+face*.32
	var go=Art.new(a.root,"Forward Arrows");g.signal_lit=go.root
	for j in 2:
		var c:=mount+side*(j*.90-.6)
		go.beam(c+side*.34,c-side*.32+Vector3.UP*.80,.19,GO)
		go.beam(c+side*.34,c-side*.32-Vector3.UP*.80,.19,GO)
	go.bake()
	var no=Art.new(a.root,"Closed Cross");g.signal_red=no.root
	no.beam(mount-side*.8+Vector3.UP*.8,mount+side*.8-Vector3.UP*.8,.22,STOP)
	no.beam(mount+side*.8+Vector3.UP*.8,mount-side*.8-Vector3.UP*.8,.22,STOP);no.bake()
	# The upstream side valve rises visibly; it never spans the player's dry
	# route and is therefore not a pretend wall when the flow stops.
	var panel=Art.new(a.root,"Flow Regulator");g.surge_gate=panel.root
	var source:Vector3=g.INLET-side*11.0+g.ENTRY_DIR*2.6+Vector3.DOWN*5.2
	panel.frame(source,side*.35,Vector3.UP*3.1,g.ENTRY_DIR*2.0,RED)
	for k in 3:
		panel.beam(source-side*.45+Vector3.UP*(k-1)*1.8-g.ENTRY_DIR*1.75,source-side*.45+Vector3.UP*(k-1)*1.8+g.ENTRY_DIR*1.75,.18,CREAM)
	panel.bake()
	preload("res://expansion/WorksContacts.gd").mesh_surface(g,panel.root.get_node("SculptedScenery"))
