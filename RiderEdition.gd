extends RefCounted
## Wardrobe, not replacement characters. Shitter's original meshes, face, eyes,
## skeleton, aim surfaces, physics and ragdoll stay exactly where they were.
## Each unlock is a single hat + printed fabric on the original joint meshes.
## Material/hat resources are immutable and shared by previews, riders and debris.
const INK := preload("res://RiderEdition.gdshader")
const FACE := preload("res://Vermilion.tres")
const HAT := &"RiderEditionHat"
const STAMP := &"rider_edition_assignment"
const TIERS := ["common","uncommon","rare","legendary","royal_flush"]
const BONES := ["body","head","arm-1","hand-1","thigh-1","boot-1","arm1","hand1","thigh1","boot1"]

# Suffix or legacy literal, name, tier, fabric, dye, piping, texel design, copy.
const NEW := [
	["diner_dash","Short Stack",0,"#f1c496","#b95c50","#fff0b6",4,"A butter-topped pancake beret and a tidy diner name tag."],
	["leaf_bag","Tea Break",0,"#426d62","#b9d779","#f6da96",5,"A folded tea-bag cap and a single leaf badge."],
	["dock_sock","Dock Sock",0,"#2c526f","#f4e4c2","#d76c57",6,"A rolled dockside watch cap and one bold deck stripe."],
	["duck_decoy","Decoy Duty",1,"#387d88","#f5b638","#f8ecbb",3,"A rubber duck balances above a matched life vest."],
	["origami_skipper","Paper Skipper",1,"#b85851","#eccfab","#4f7082",4,"A proper folded paper boat and a perforated-paper sash."],
	["mushroom_forager","Morel Support",1,"#875e6a","#edba84","#ffead1",5,"A spotted toadstool bonnet with a matching capelet print."],
	["jelly_wrangler","Jelly Wrangler",2,"#435994","#a5d8e1","#f3acd4",4,"A jellyfish bonnet and ripples radiating out from a chest emblem."],
	["lava_lamp","Lava Loafer",2,"#633a79","#ea6649","#ffc183",5,"A tiny lava lamp for a hat. Wax rises inside the chest graphic."],
	["signal_captain","Channel Surfer",2,"#416d79","#e7ad65","#c7edce",6,"A satellite-dish cap and a TV bar patch with a downward scan line."],
	["reel_operator","Reel Operator",3,"#4d554f","#d6a453","#fbebbe",4,"A movie-reel beret; sprockets and silver frames roll by."],
	["spooder_swing","Spooder Swing",3,"#5a365e","#ef8b71","#8bdbb8",5,"A plush eight-legged hat. The chest web draws outward, then its mint suction nodes land."],
	["rhythm_section","Beat Plumber",3,"#4d3462","#f0945f","#83d9be",6,"A hi-hat on a hat. The jacket keeps its own beat."],
	["cistern_oracle","Cistern Oracle",4,"#315367","#57c2b0","#ffe092",2,"A float-valve turban with a framed scene: moonrise, rising tide, and linked stars."],
	["royal_high_tea","Royal High Tea",4,"#f3d6ac","#5377aa","#bd854c",3,"A gilded teapot bonnet. The chest scene pours tea, steams, then stamps it served."],
	["lord_of_rolls","Lord of the Rolls",4,"#7b486d","#efdba3","#e9a147",4,"A crown of tiny rolls. Curtains open onto a throne and its paper crown."],
]
const OLD := [
	["locker_r_pool_shift","Pool Shift",0,"#277985","#ffbd54","#f7edcf",0],
	["locker_r_night_janitor","Night Janitor",0,"#433f62","#8cc6ab","#e5bc72",1],
	["locker_r_slip_marshal","Slip Marshal",1,"#e5a93b","#315b54","#ffedbd",0],
	["locker_r_bellhop","Grand Bellhop",1,"#a2494d","#e8b359","#3c394b",1],
	["locker_r_deep_diver","Deep Diver",2,"#276673","#d39d55","#d6e8cb",0],
	["locker_r_tape_deck","Tape Deck",2,"#b18fbe","#493e66","#9adacc",1],
	["locker_r_arcade_champ","Arcade Champ",3,"#613d72","#ed9255","#82d5bb",0],
	["locker_r_storm_chaser","Storm Chaser",3,"#4c587e","#f0be5a","#c3e2d6",1],
	["locker_r_two_ply","Two-Ply Pharaoh",4,"#f0dcaa","#408984","#c58a43",0],
	["locker_r_plunger_paladin","Plunger Paladin",4,"#774e60","#cd6652","#e7c780",1],
	["Mint","Mint",0,"#32bda2","#e9f5cd","#f5edcf",2],
	["Plum","Plum",0,"#9851ae","#f1bca8","#f5edcf",3],
	["Road Cone","Road Cone",1,"#e87529","#f3dfbc","#f5edcf",2],
	["Pearl","Pearl",2,"#f5e1ab","#d4b68d","#f5edcf",2],
	["Frostbite","Frostbite",2,"#87c9ec","#edf1e9","#f5edcf",3],
	["Afterburn","Afterburn",3,"#6d2e25","#ef8755","#f5edcf",2],
	["Glitch","Glitch",3,"#266268","#d487c1","#f5edcf",3],
]
static var _rows := {}
static var _ink := {}
static var _paints := {}
static var _meshes := {}
static var _hats := {}

static func entries() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for r: Array in NEW:
		result.append({"id":"locker_r_"+r[0],"name":r[1],"kind":"rider","tier":TIERS[r[2]],
			"base":Color(r[3]),"accent":Color(r[4]),"trim":Color(r[5]),"blurb":r[7],"animated":r[2]>=2})
	return result

static func _data(id: String) -> Array:
	if _rows.is_empty():
		for r: Array in NEW: _rows["locker_r_"+r[0]] = r
		for r: Array in OLD: _rows[r[0]] = r
	return _rows.get(id, [])

static func _paint(colour: Color) -> StandardMaterial3D:
	var hex := colour.to_html()
	if not _paints.has(hex):
		var paint := StandardMaterial3D.new()
		paint.albedo_color = colour
		paint.roughness = 0.80
		paint.metallic_specular = 0.22
		_paints[hex] = paint
	return _paints[hex]

static func _cloth(id: String, r: Array, zone: String, enabled: bool) -> ShaderMaterial:
	var richness := maxi(0, int(r[2])-1)
	var motion := richness if enabled else 0
	var ck := "%s/%s/%d" % [id,zone,motion]
	if not _ink.has(ck):
		var m := ShaderMaterial.new()
		m.shader = INK
		var fabric := Color(r[3])
		var dye := Color(r[4])
		var piping := Color(r[5])
		var height := 0.48
		var piece := 0
		# Trousers ground the suit; sleeves match its cut and jewelry.
		if zone=="sleeve":
			height=0.21
			piece=1
		elif zone=="trousers":
			height=0.30
			piece=2
			fabric=fabric.darkened(0.45)
			dye=fabric.lerp(dye,0.42)
		m.set_shader_parameter("fabric",fabric)
		m.set_shader_parameter("dye",dye)
		m.set_shader_parameter("piping",piping)
		m.set_shader_parameter("weave",r[6])
		m.set_shader_parameter("rank",r[2])
		m.set_shader_parameter("zone",piece)
		m.set_shader_parameter("layers",motion if piece==0 else 0)
		m.set_shader_parameter("half_height",height)
		_ink[ck] = m
	return _ink[ck]

static func _surface(part: Node3D, index: int, replacement: Material) -> void:
	if index>=part.get_child_count(): return
	var mesh := part.get_child(index) as MeshInstance3D
	if mesh==null: return
	if mesh.has_meta(STAMP):
		var old: Dictionary = mesh.get_meta(STAMP)
		if mesh.material_override==old.applied: mesh.material_override=old.before
		mesh.remove_meta(STAMP)
	if replacement:
		mesh.set_meta(STAMP,{"before":mesh.material_override,"applied":replacement})
		mesh.material_override=replacement

static func apply(seat: Node3D, key: String, effects_enabled: bool=true) -> void:
	if not is_instance_valid(seat): return
	var parts: Array[Node3D] = []
	for child in seat.get_children():
		if child is Node3D and child.has_meta(&"collision_size"): parts.append(child)
	if parts.size()!=BONES.size(): return
	var head := parts[1]
	var old := head.get_node_or_null(NodePath(HAT))
	if old:
		head.remove_child(old)
		old.queue_free()
	var r := _data(key)
	for i in parts.size():
		var part := parts[i]
		var zone: String = BONES[i]
		var finish: Material
		var extra: Material
		if not r.is_empty():
			if zone=="head" or zone.begins_with("hand"): finish=FACE
			elif zone=="body": finish=_cloth(key,r,"shirt",effects_enabled)
			elif zone.begins_with("arm"): finish=_cloth(key,r,"sleeve",effects_enabled)
			elif zone.begins_with("thigh"): finish=_cloth(key,r,"trousers",effects_enabled)
			else:
				finish=_paint(Color(r[3]).darkened(0.40))
				extra=_paint(Color("#c9934f") if r[2]==4 else Color(r[4]).lerp(Color(r[3]),0.18).darkened(0.18))
		_surface(part,0,finish)
		if zone.begins_with("boot"): _surface(part,1,extra)
	if r.is_empty(): return
	var hat := MeshInstance3D.new()
	hat.name=HAT
	hat.mesh=_hat(key,r)
	hat.set_meta(&"solid_fixture",true)
	hat.set_meta(&"rider_edition",key)
	hat.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	head.add_child(hat)

# Build a hat once per style, combining all shapes by opaque palette colour.
# At runtime a hat is ONE MeshInstance under the head, with no script/process.
class Milliner extends RefCounted:
	var groups: Dictionary = {}
	var scale := Vector3.ONE

	func add(mesh: Mesh, at: Vector3, size: Vector3, ink: Material, rot: Vector3) -> void:
		if not groups.has(ink):
			var tool := SurfaceTool.new()
			tool.begin(Mesh.PRIMITIVE_TRIANGLES)
			tool.set_material(ink)
			groups[ink]=tool
		var tool: SurfaceTool=groups[ink]
		var authored:=Transform3D(Basis.from_euler(rot)*Basis.from_scale(size),at)
		var perch:=Vector3(0,.145,0)
		var silhouette:=Basis.from_scale(scale)
		tool.append_from(mesh,0,Transform3D(silhouette*authored.basis,perch+silhouette*(at-perch)))

	func finish() -> ArrayMesh:
		var out:=ArrayMesh.new()
		for m: Material in groups:
			var tool: SurfaceTool=groups[m]
			tool.commit(out)
		return out

static func _form(kind: String) -> PrimitiveMesh:
	if _meshes.has(kind): return _meshes[kind]
	var mesh: PrimitiveMesh
	match kind:
		"box":
			mesh=BoxMesh.new()
		"fold":
			var p:=PrismMesh.new(); p.size=Vector3.ONE; mesh=p
		"ball","dome":
			var s:=SphereMesh.new()
			s.radius=0.5; s.height=0.5 if kind=="dome" else 1.0
			s.is_hemisphere=(kind=="dome")
			s.radial_segments=12; s.rings=4
			mesh=s
		"ring","tube":
			var t:=TorusMesh.new(); t.inner_radius=0.29 if kind=="tube" else 0.385
			t.outer_radius=0.5; t.rings=12; t.ring_segments=6; mesh=t
		_:
			var c:=CylinderMesh.new()
			c.height=1.0; c.bottom_radius=0.5; c.top_radius=0.5
			c.radial_segments=12; c.rings=0
			if kind=="taper": c.top_radius=0.33
			if kind=="flared": c.bottom_radius=0.35
			if kind=="cone": c.top_radius=0.012
			mesh=c
	_meshes[kind]=mesh
	return mesh

static func _part(hat: Milliner, shape: String, x: float,y: float,z: float, sx:float,sy:float,sz:float, color: Material, rx:=0.0,ry:=0.0,rz:=0.0) -> void:
	hat.add(_form(shape),Vector3(x,y,z),Vector3(sx,sy,sz),color,Vector3(rx,ry,rz))

static func _hat(id: String, r: Array) -> ArrayMesh:
	if _hats.has(id):return _hats[id]
	var h:=Milliner.new()
	match int(r[2]):
		1: h.scale=Vector3(1.05,1.03,1.05)
		2: h.scale=Vector3(1.07,1.06,1.08)
		3: h.scale=Vector3(1.15,1.12,1.14)
		4: h.scale=Vector3(1.21,1.20,1.18)
	var base:=_paint(Color(r[3]))
	var dye:=_paint(Color(r[4]))
	var trim:=_paint(Color(r[5]))
	var dark:=_paint(Color(r[3]).darkened(0.52))
	var paper:=_paint(Color("#fff0cf"))
	var mint:=_paint(Color("#78aa64"))
	var gold:=_paint(Color("#e6ad4d"))
	var key:=id.trim_prefix("locker_r_")
	# Stock skull's eye whites top out at y=.112. Every hat perches above
	# the brow. Negative Z is front. No faceplates or poking through eyes.
	match key:
		"pool_shift": # Open visor. Stock red crown shows through the band.
			_part(h,"ring",0,.154,0,.329,.28,.314,dye)
			_part(h,"ball",0,.142,-.112,.306,.044,.264,dye,-.10)
			_part(h,"box",0,.149,-.198,.10,.014,.037,trim)
		"night_janitor":
			_part(h,"ball",-.016,.192,.012,.308,.224,.286,base,0,0,.12)
			_part(h,"cyl",0,.148,0,.317,.056,.292,dye)
			_part(h,"ball",-.042,.305,.013,.077,.063,.073,trim)
		"slip_marshal":
			_part(h,"taper",0,.195,.008,.313,.130,.308,base)
			_part(h,"ball",0,.153,.037,.437,.053,.462,base,.10)
			_part(h,"cyl",0,.171,.009,.308,.028,.302,dye)
		"bellhop":
			_part(h,"flared",.01,.201,.012,.305,.145,.287,base,.03,0,-.10)
			_part(h,"cyl",.006,.151,.011,.294,.026,.279,dye)
			_part(h,"cyl",.018,.269,.008,.297,.016,.283,dye,.03,0,-.10)
			_part(h,"ball",.012,.199,-.133,.050,.057,.021,dye)
		"deep_diver":
			_part(h,"ball",0,.211,.014,.319,.208,.312,dye)
			_part(h,"cyl",0,.148,.013,.336,.036,.320,dark)
			_part(h,"cyl",0,.206,-.134,.122,.026,.122,base,PI/2)
			_part(h,"ring",0,.206,-.150,.126,.13,.126,trim,PI/2)
			for side: int in [-1,1]: _part(h,"cyl",side*.157,.185,.023,.068,.019,.068,trim,0,0,PI/2)
		"tape_deck":
			_part(h,"taper",0,.161,.009,.310,.066,.286,dye)
			_part(h,"box",0,.226,.013,.290,.143,.192,base,0,0,-.08)
			_part(h,"box",0,.229,-.087,.232,.081,.015,trim,0,0,-.08)
			for side: int in [-1,1]:
				_part(h,"cyl",side*.069,.229-side*.006,-.101,.051,.013,.051,dye,PI/2)
			_part(h,"box",0,.279,-.089,.098,.015,.014,paper,0,0,-.08)
		"arcade_champ":
			_part(h,"taper",0,.179,.005,.307,.100,.295,base)
			_part(h,"box",0,.233,.012,.254,.044,.197,trim,0,-.12)
			_part(h,"cyl",-.039,.289,.00,.029,.083,.029,dark,0,0,-.20)
			_part(h,"ball",-.050,.338,.00,.092,.087,.092,dye)
			_part(h,"cyl",.077,.263,-.043,.042,.025,.042,dye)
		"storm_chaser":
			_part(h,"ball",0,.179,.014,.311,.168,.291,base)
			_part(h,"cyl",0,.274,.016,.024,.098,.024,trim)
			_part(h,"box",0,.321,.016,.257,.018,.020,dye,0,-.18)
			_part(h,"fold",-.115,.322,-.002,.078,.072,.027,dye,0,-.18,PI/2)
			_part(h,"box",.106,.327,.035,.039,.079,.022,trim,.0,-.18,-.18)
		"two_ply":
			_part(h,"flared",0,.207,.017,.316,.159,.286,base)
			_part(h,"cyl",0,.199,.016,.314,.033,.290,dye)
			for s: int in [-1,1]:
				_part(h,"fold",s*.145,.171,.055,.110,.178,.141,base,-.14,0,s*.13)
				_part(h,"box",s*.147,.157,.002,.082,.022,.062,dye,0,0,s*.13)
			_part(h,"fold",0,.299,-.008,.088,.100,.071,trim)
		"plunger_paladin":
			_part(h,"taper",0,.190,0,.321,.105,.312,trim)
			_part(h,"flared",0,.253,.006,.229,.077,.210,dye)
			_part(h,"taper",0,.304,.006,.183,.052,.166,dye)
			_part(h,"cyl",0,.365,.006,.044,.095,.044,_paint(Color("#be8f5d")),0,0,-.10)
		"Mint":
			_part(h,"ball",0,.184,.012,.325,.158,.290,base)
			_part(h,"cyl",0,.162,.009,.317,.034,.290,paper)
			_part(h,"ball",-.059,.286,.021,.12,.065,.043,mint,0,0,-.55)
			_part(h,"ball",.022,.294,.019,.135,.060,.045,_paint(Color("#9ac86d")),0,0,.62)
		"Plum":
			_part(h,"ball",0,.198,.008,.334,.198,.311,base)
			_part(h,"ball",0,.137,.012,.37,.045,.32,dark)
			_part(h,"cyl",.017,.314,.014,.027,.071,.025,_paint(Color("#79583e")),0,0,-.24)
			_part(h,"ball",.061,.323,.012,.108,.040,.051,mint,0,0,.23)
		"Road Cone":
			_part(h,"box",0,.155,.009,.316,.036,.294,base,0,.10)
			_part(h,"cone",0,.264,.009,.268,.211,.246,base)
			_part(h,"taper",0,.270,.009,.153,.050,.145,paper)
		"Pearl":
			_part(h,"ball",0,.154,.011,.294,.076,.284,base)
			for i in 7:
				var ang:float=(i-3)*.24
				_part(h,"ball",sin(ang)*.095,.237+cos(ang)*.042,.059,.054,.210,.047,dye if i%2==0 else paper,0,0,-ang)
			_part(h,"ball",0,.187,-.076,.078,.077,.071,paper)
		"Frostbite":
			_part(h,"ball",0,.194,.020,.312,.168,.296,base)
			_part(h,"box",0,.169,-.105,.230,.080,.068,trim,-.16)
			for side: int in [-1,1]:
				_part(h,"ball",side*.136,.135,.052,.069,.132,.137,paper)
		"Afterburn":
			_part(h,"ball",0,.190,.015,.329,.177,.309,base)
			_part(h,"cyl",0,.151,.014,.321,.035,.295,dark)
			for k in 3:
				_part(h,"fold",0,.263+k*.012,-.061+k*.078,.065,.100-k*.006,.073,dye if k!=1 else gold,-.27)
		"Glitch":
			_part(h,"box",0,.205,.017,.285,.136,.224,dark)
			_part(h,"box",0,.211,-.1,.212,.083,.016,base)
			_part(h,"box",0,.217,-.112,.163,.019,.014,dye)
			for s: int in [-1,1]:
				_part(h,"cyl",s*.048,.295,.055,.017,.107,.017,trim,0,0,-s*.52)
				_part(h,"ball",s*.077,.343,.056,.030,.03,.03,dye)
		"diner_dash":
			var pancake:=_paint(Color("#c89055"))
			_part(h,"ball",0,.159,0,.328,.079,.288,pancake)
			_part(h,"ball",.007,.192,.002,.326,.067,.285,base,0,0,-.05)
			_part(h,"ball",-.015,.219,-.006,.306,.056,.270,pancake,0,0,.05)
			_part(h,"ball",-.02,.239,-.014,.206,.023,.180,_paint(Color("#9b643d")))
			_part(h,"box",-.046,.260,-.029,.096,.036,.079,trim,0,.28)
		"leaf_bag":
			_part(h,"taper",0,.165,.012,.294,.075,.27,base)
			_part(h,"fold",0,.239,.020,.267,.162,.208,paper,0,0,-.08)
			_part(h,"box",-.079,.249,-.030,.019,.129,.022,trim,0,0,-.24)
			_part(h,"box",-.108,.190,-.125,.081,.070,.025,dye,0,0,-.23)
		"dock_sock":
			_part(h,"ball",-.035,.206,.018,.304,.195,.279,base,0,0,.24)
			_part(h,"ball",-.09,.261,.022,.166,.086,.143,base,0,0,-.14)
			_part(h,"cyl",0,.155,.012,.314,.063,.295,dye)
			_part(h,"box",.07,.154,-.112,.061,.039,.023,trim,0,-.28)
		"duck_decoy":
			_part(h,"taper",0,.186,.015,.31,.112,.286,base)
			_part(h,"cyl",0,.141,.013,.36,.024,.343,base)
			_part(h,"ball",0,.257,.035,.177,.111,.192,dye,-.12)
			_part(h,"ball",0,.295,-.041,.119,.110,.119,dye)
			_part(h,"ball",0,.285,-.108,.095,.037,.061,_paint(Color("#e27749")))
			_part(h,"cone",0,.279,.111,.05,.06,.065,dye,-.61)
			for s: int in [-1,1]: _part(h,"ball",s*.046,.306,-.066,.017,.018,.018,dark)
		"origami_skipper":
			# Four folds, front and back apertures remain legible in silhouette.
			_part(h,"fold",0,.227,.020,.352,.167,.111,paper,0,0,-.02)
			_part(h,"fold",0,.209,-.058,.339,.121,.069,trim,.19,0,PI)
			_part(h,"fold",0,.210,.083,.344,.118,.067,dye,-.19,0,PI)
			_part(h,"box",.002,.207,-.096,.284,.017,.014,base,0,0,.014)
		"mushroom_forager":
			_part(h,"flared",0,.176,.005,.216,.101,.204,paper)
			_part(h,"ball",-.012,.222,.010,.411,.151,.381,_paint(Color("#c46759")),0,0,-.09)
			for v: Vector3 in [Vector3(-.101,.273,-.053),Vector3(.094,.245,-.112),Vector3(.027,.287,.023),Vector3(-.087,.267,.091),Vector3(.126,.25,.05)]:
				_part(h,"ball",v.x,v.y,v.z,.062,.022,.049,paper)
		"jelly_wrangler":
			_part(h,"ball",0,.224,.029,.369,.186,.321,dye)
			_part(h,"ring",0,.169,.029,.374,.19,.33,trim)
			for s: int in [-1,1]:
				_part(h,"ball",s*.134,.154,.084,.036,.108,.036,dye,0,0,s*.21)
				_part(h,"ball",s*.085,.144,.137,.035,.119,.035,trim,-.29)
			_part(h,"ball",-.061,.277,-.068,.059,.019,.035,paper)
		"lava_lamp":
			_part(h,"taper",0,.170,.007,.300,.067,.279,base)
			_part(h,"taper",0,.211,.017,.169,.055,.158,dark)
			_part(h,"flared",0,.255,.017,.150,.055,.141,dye)
			_part(h,"taper",0,.312,.017,.151,.061,.141,dye)
			_part(h,"taper",0,.363,.017,.114,.047,.106,trim)
			_part(h,"ball",-.020,.267,-.045,.052,.062,.022,trim,0,0,-.34)
			_part(h,"ball",.014,.321,-.037,.031,.031,.022,trim)
		"signal_captain":
			_part(h,"ball",0,.171,.01,.303,.109,.280,base)
			_part(h,"cyl",.017,.23,.031,.037,.067,.037,trim,0,0,-.25)
			_part(h,"flared",-.010,.278,.020,.235,.070,.214,dye,-.39,0,.60)
			_part(h,"ball",-.028,.3,.010,.183,.022,.173,trim,-.39,0,.60)
			_part(h,"cyl",-.051,.333,-.006,.017,.087,.017,dark,-.39,0,.60)
			_part(h,"ball",-.077,.367,-.022,.040,.04,.04,dye)
		"reel_operator":
			_part(h,"ball",0,.170,.008,.306,.101,.281,base)
			_part(h,"cyl",-.017,.221,.015,.336,.046,.308,dark,.16,0,-.13)
			_part(h,"cyl",-.018,.241,.017,.333,.019,.309,dye,.16,0,-.13)
			for k in 5:
				var a:=TAU*k/5
				var x:=cos(a)*.099
				var z:=sin(a)*.091
				_part(h,"cyl",-.018+x,.252-x*.13-z*.16,.017+z,.058,.008,.054,dark,.16,0,-.13)
			_part(h,"cyl",-.019,.26,.016,.032,.016,.032,trim)
			_part(h,"box",.148,.216,.066,.045,.022,.128,trim,.42,0,-.25)
		"spooder_swing":
			# Eight splayed legs on a soft plush beanie. Its own mismatched
			# bead eyes sit a full eye-height above Shitter's untouched face.
			_part(h,"ball",0,.197,.024,.307,.162,.297,base)
			_part(h,"ball",0,.230,-.071,.210,.127,.146,base)
			for s: int in [-1,1]:
				for k in 4:
					var z:=-.075+k*.061
					var width:=.163 + (.020 if k==1 or k==2 else 0.0)
					_part(h,"cyl",s*width,.210,z,.035,.122,.035,dye,0,0,-s*1.12)
					_part(h,"cyl",s*(width+.070),.188,z,.032,.093,.032,dye,0,0,s*.46)
					_part(h,"ball",s*(width+.088),.150,z,.049,.026,.049,trim)
				_part(h,"ball",s*.049,.245+(s*.009),-.139,.062 if s==-1 else .046,.060 if s==-1 else .048,.039,trim)
				_part(h,"ball",s*.049,.246+(s*.009),-.158,.022,.024,.014,dark)
		"rhythm_section":
			_part(h,"taper",0,.168,.013,.308,.085,.290,base)
			_part(h,"cyl",0,.234,.015,.031,.087,.031,trim)
			_part(h,"taper",0,.257,.015,.316,.037,.285,dye,.035)
			_part(h,"taper",-.003,.286,.013,.305,.042,.276,gold,-.10,0,.09)
			_part(h,"cyl",-.004,.321,.012,.035,.036,.035,dark)
		"cistern_oracle":
			_part(h,"ball",0,.202,.015,.323,.164,.31,base)
			_part(h,"tube",0,.16,.015,.332,.28,.309,dye,0,0,-.12)
			_part(h,"ball",0,.177,-.131,.075,.073,.037,gold)
			_part(h,"cyl",.073,.287,.015,.023,.179,.023,gold,0,0,-.77)
			_part(h,"ball",.144,.351,.016,.107,.103,.105,dye)
			_part(h,"ring",.146,.351,.016,.113,.12,.111,trim,0,0,-.12)
		"royal_high_tea":
			_part(h,"ball",0,.212,.012,.308,.177,.279,base)
			_part(h,"ring",.160,.224,.021,.171,.28,.162,trim,PI/2)
			_part(h,"taper",-.177,.242,.010,.112,.166,.103,base,0,0,.91)
			_part(h,"taper",-.217,.274,.010,.075,.071,.068,dye,0,0,.42)
			_part(h,"ball",0,.293,.012,.180,.036,.165,dye)
			_part(h,"ball",0,.320,.012,.058,.048,.054,trim)
			_part(h,"ring",0,.158,.012,.279,.15,.265,trim)
			_part(h,"ball",0,.225,-.127,.075,.039,.013,dye,0,0,-.72)
			_part(h,"ball",-.050,.224,-.116,.061,.032,.012,dye,0,.27,-.70)
			_part(h,"ball",.050,.224,-.116,.061,.032,.012,dye,0,-.27,-.70)
		"lord_of_rolls":
			_part(h,"flared",0,.170,.009,.313,.076,.295,trim)
			for k in 5:
				var a:=TAU*k/5 + .25
				var x:=sin(a)*.096
				var z:=cos(a)*.090
				var y:=.242+.022*cos(a)
				_part(h,"cyl",x,y,z,.116,.109,.110,paper)
				_part(h,"cyl",x,y+.056,z,.042,.006,.040,dark)
				_part(h,"box",x*1.31,y-.023,z*1.32,.044,.067,.018,base,0,a)
			_part(h,"fold",0,.305,.009,.087,.097,.074,gold)
	var out:=h.finish()
	out.resource_name="Rider hat: "+String(r[1])
	_hats[id]=out
	return out
