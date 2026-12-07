extends RefCounted
## Render-only porcelain editions. The rider, its joints, the three stock
## fixture meshes and every collider remain the original, unmodified nodes.
## Shape and printed-glaze libraries are independent of inventory/save code.
const GLAZE := preload("res://ToiletEdition.gdshader")
const SLOT := &"ToiletEdition"
const TIERS := ["common", "uncommon", "rare", "legendary", "royal_flush"]
# id, name, rarity index, actual plumbing form, surface motif, three inks, copy.
const NEW := [
	["cabana_stripe","Cabana Stripe",0,"close",0,"#5abdb6","#fff0c6","#297276","One cream stripe on a clean mint two-piece toilet."],
	["quarry_ware","Quarry Ware",0,"skirt",1,"#d7b590","#6c776e","#755547","A simple skirted toilet with a stony clay rim."],
	["poppy_check","Poppy Check",0,"cassette",2,"#ef927b","#fff1cb","#99443e","A basic cassette toilet with one transfer-printed checker belt."],
	["delft_blue","Delft Blue",1,"pull",3,"#ede9d0","#305789","#72a6b5","Hand-painted cobalt scallops on old-fashioned pull-chain porcelain."],
	["soda_fountain","Soda Fountain",1,"valve",4,"#a3ceb9","#ec7765","#426c73","A mint flushometer with hand-pulled pink twists in the glaze."],
	["terracotta_corner","Terracotta Corner",1,"corner",5,"#bf5838","#ffe5a7","#714331","A hand-painted sunrise frieze on a terracotta corner cistern."],
	["night_ferry","Night Ferry",2,"marine",6,"#2e5468","#82c9c2","#f09a64","A ring of surf rolls around a navy porcelain marine pump toilet."],
	["ribbon_candy","Ribbon Candy",2,"one",4,"#e9b7bc","#b64262","#fff1c8","A single strawberry ribbon winds through the glaze on a one-piece toilet."],
	["rain_gauge","Rain Gauge",2,"valve",7,"#769eab","#d6e4cc","#37596b","One raindrop falls, then ripples spread through the glaze of a blue flushometer toilet."],
	["polar_porcelain","Polar Porcelain",3,"wall",8,"#232948","#7ff2c8","#c19eff","Aurora curtains sweep above snow that settles on a wall-hung night scene."],
	["lava_kiln","Lava Kiln",3,"kiln",9,"#292523","#f65522","#ffd18a","A molten vein lights in order, shedding embers across a black fireclay casting."],
	["peacock_pull","Peacock Pull",3,"pull",10,"#336b73","#e1ae62","#88c9a5","A brass pull-chain toilet with a bold peacock quill that opens and catches light."],
	["delft_dynasty","Delft Dynasty",4,"palace",11,"#f7e7bc","#213d83","#e7a953","A cobalt royal garden grows a rosette, gilds its petals, then sheds gold into the rim."],
	["moonlit_lotus","Moonlit Lotus",4,"lotus",12,"#382647","#f68dab","#82e9c6","A moon rises over a lotus: petals unfurl, jade ripples roll out, then the pond goes still."],
	["full_house","Full House",4,"card_room",13,"#762c40","#ffebbf","#e3a05b","Three hand-painted cards deal, turn and settle across a sinuous red corner cistern."]
]
const PREVIOUS := [
	["locker_t_number_two","Number Two",0,"close",14,"#eee3c4","#d65d49","#325665","A pair of red racing stripes across an ordinary cream cistern."],
	["locker_t_terrazzo","Speckled Throne",0,"skirt",1,"#a5c5a5","#cf7559","#365d59","A plain pistachio toilet with a narrow terrazzo dip at the base."],
	["locker_t_taxi","Cab Fare",1,"corner",2,"#e8ad43","#3f4546","#f5e6b8","A baked checker belt on a rounded yellow corner cistern. Still seats one."],
	["locker_t_diner","Cherry Diner",1,"deco",0,"#b74648","#efe2bf","#80b7ae","Cherry enamel, mint pinstripes and a stepped chrome-trimmed cistern."],
	["locker_t_spin_cycle","Spin Cycle",2,"one",22,"#c4d5cc","#527780","#f2b775","One soap bubble drifts up and pops on this rounded one-piece toilet."],
	["locker_t_koi_basin","Koi Basin",2,"flute",15,"#347d75","#ff9569","#fff0ba","An oversized persimmon koi swims across the glaze and leaves a wake."],
	["locker_t_boiler_room","Boiler Room",3,"valve",9,"#a5664c","#364e55","#edc07b","Copper veins heat up and send little embers along the heavy flush-valve pan."],
	["locker_t_moon_hopper","Moon Hopper",3,"marine",16,"#63798e","#d89d67","#a1dbca","A planet rolls through its painted orbit as a tracking signal chases it around a crew toilet."],
	["locker_t_crown_jewel","Crown Crapper",4,"regal",23,"#794969","#e0ad54","#96c6b6","An emerald rises into its golden crown, waking rays and a gilded ripple on the pedestal."],
	["locker_t_last_roll","Last Roll Express",4,"scroll",21,"#55998f","#f2ddbb","#ce644a","A cream ticket unrolls, receives a bright stamp, and sends perforations along the glaze."],
	["Golden Throne","Golden Throne",1,"deco",5,"#e8b63e","#f3d888","#936d40","Warm ochre porcelain with a painted fan across the stepped cistern."],
	["Duck Pond","Duck Pond",1,"close",24,"#8adbe5","#ffdd4e","#447a83","A yellow duck transfer on a powder-blue two-piece cistern."],
	["Portable Loo","Portable Loo",0,"cassette",14,"#2873b6","#eadc9b","#31536a","A blue portable cassette toilet with a pump button and a tank seam."],
	["Porcelain Pop","Porcelain Pop",0,"one",0,"#edb9a9","#c45d58","#f4dab9","Peach one-piece porcelain with a coral stripe and a cream seat."],
	["Marble Throne","Marble Throne",2,"flute",9,"#77968a","#e9dfc4","#c4a46e","A single white seam travels through streaks of green marble."],
	["UFO Loo","UFO Loo",3,"wall",16,"#829fa5","#91c3bb","#425965","A little planet orbits a wall-hung space WC while a mint signal follows."],
	["Disco Bowl","Disco Bowl",3,"close",18,"#655972","#b9c8a8","#d2a8b9","A mirrorball cluster in plum porcelain sends light down its tiled rim."]
]

static func _record(row: Array, is_new: bool) -> Dictionary:
	return {"id":("locker_t_" if is_new else "")+String(row[0]), "name":String(row[1]),
		"kind":"toilet", "tier":TIERS[int(row[2])], "base":Color(row[5]), "accent":Color(row[6]),
		"trim":Color(row[7]), "blurb":String(row[8]), "animated":int(row[2])>0}

static func entries() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for row: Array in NEW: result.append(_record(row, true))
	return result

static func previous_look(id: String) -> Dictionary:
	for row: Array in PREVIOUS:
		if row[0] == id: return _record(row, false)
	return {}

static func _find_row(id: String) -> Array:
	for row: Array in PREVIOUS:
		if row[0] == id: return row
	if id.begins_with("locker_t_"):
		var short_id := id.trim_prefix("locker_t_")
		for row: Array in NEW:
			if row[0] == short_id: return row
	return []

# Seven material slots per shared fixture: patterned external glaze, unbroken
# seat ring, metal plumbing, pale concave inner porcelain, water below the lip,
# plain biscuit/enamel, and coloured edge lining. Nothing is attached to a joint.
enum { EXTERIOR, SEAT, METAL, INTERIOR, WATER, PLAIN, LINING }
const SURFACES := ["Printed glaze","Hinged oval seat","Flush hardware","Porcelain well","Waterline","Solid porcelain","Glaze edging"]
static var _forms: Dictionary = {}
static var _prints: Dictionary = {}
static var _ceramics: Dictionary = {}

class Pottery extends RefCounted:
	var surfaces: Dictionary = {}
	var panel := Vector2.ZERO
	# Wider along the front and tapering to an actual inward 90-degree corner.
	const CORNER_OUTLINE := [
		Vector2(.97,-.55), Vector2(.99,-.38), Vector2(.82,-.12), Vector2(.46,.48),
		Vector2(.17,.88), Vector2(0,.98), Vector2(-.17,.88), Vector2(-.46,.48),
		Vector2(-.82,-.12), Vector2(-.99,-.38), Vector2(-.97,-.55), Vector2(-.87,-.79),
		Vector2(-.55,-.92), Vector2(0,-.96), Vector2(.55,-.92), Vector2(.87,-.79)]
	func bucket(slot: int) -> SurfaceTool:
		if not surfaces.has(slot):
			var s := SurfaceTool.new()
			s.begin(Mesh.PRIMITIVE_TRIANGLES)
			s.set_smooth_group(-1)
			surfaces[slot] = s
		return surfaces[slot]
	# Rings contain [y, half-width, half-length, centre-z]; a foot can project
	# towards the back while the bowl opening never leaves the rider's seat.
	func outline(row: Array, n: int, sides: int, power: float, special: String) -> Vector3:
		var a := TAU*float(n)/float(sides)
		var x := cos(a)
		var z := sin(a)
		if special == "corner":
			var pt: Vector2 = CORNER_OUTLINE[n % CORNER_OUTLINE.size()]
			x = pt.x; z = pt.y
		else:
			if not is_equal_approx(power, 1.0):
				x = signf(x)*pow(absf(x),power); z = signf(z)*pow(absf(z),power)
			if special == "flute":
				var relief := .958+.042*cos(8.0*a)
				x *= relief; z *= relief
		return Vector3(float(row[1])*x,float(row[0]),float(row[3])+float(row[2])*z)
	func loft(slot: int, rings: Array, power := 1.0, special := "", sides := 20, origin := Vector3.ZERO) -> void:
		if special == "corner": sides = CORNER_OUTLINE.size()
		var b := bucket(slot)
		var ymin := float(rings.front()[0])
		var ymax := ymin
		for r: Array in rings:
			ymin = minf(ymin,float(r[0])); ymax = maxf(ymax,float(r[0]))
		for j in range(rings.size()-1):
			var v0 := (float(rings[j][0])-ymin)/maxf(.001,ymax-ymin)
			var v1 := (float(rings[j+1][0])-ymin)/maxf(.001,ymax-ymin)
			for i in sides:
				var u0 := float(i)/sides
				var u1 := float(i+1)/sides
				var a := outline(rings[j],i,sides,power,special)+origin
				var c := outline(rings[j],i+1,sides,power,special)+origin
				var d := outline(rings[j+1],i+1,sides,power,special)+origin
				var e := outline(rings[j+1],i,sides,power,special)+origin
				face(b,a,c,d,Vector2(u0,v0),Vector2(u1,v0),Vector2(u1,v1))
				face(b,a,d,e,Vector2(u0,v0),Vector2(u1,v1),Vector2(u0,v1))
	func face(b: SurfaceTool, p: Vector3, q: Vector3, r: Vector3, pu: Vector2, qu: Vector2, ru: Vector2) -> void:
		# Godot faces are clockwise. Explicit face normals also stop nearly-flat
		# lid faces from leaking their lighting into the adjacent upright band.
		var normal := (r-p).cross(q-p).normalized()
		if normal.is_zero_approx(): return
		b.set_normal(normal); b.set_uv(pu); b.set_uv2(panel); b.add_vertex(p)
		b.set_normal(normal); b.set_uv(qu); b.set_uv2(panel); b.add_vertex(q)
		b.set_normal(normal); b.set_uv(ru); b.set_uv2(panel); b.add_vertex(r)
	func tube(slot: int, p: Vector3, q: Vector3, radius: float, top_radius := -1.0, sides := 10) -> void:
		var axis := q-p
		var prim := CylinderMesh.new()
		prim.radial_segments = sides; prim.rings = 0
		prim.bottom_radius = radius; prim.top_radius = top_radius if top_radius>0 else radius
		prim.height = axis.length()
		var pose := Transform3D(Basis(Quaternion(Vector3.UP,axis.normalized())),(p+q)*.5)
		bucket(slot).append_from(prim,0,pose)
	func box(slot: int, at: Vector3, size: Vector3) -> void:
		var b := BoxMesh.new(); b.size = size
		bucket(slot).append_from(b,0,Transform3D(Basis.IDENTITY,at))
	func bake() -> ArrayMesh:
		var result := ArrayMesh.new()
		for slot: int in SURFACES.size():
			if surfaces.has(slot):
				var b: SurfaceTool = surfaces[slot]
				b.index()
				b.commit(result)
				result.surface_set_name(result.get_surface_count()-1,SURFACES[slot])
		return result

static func _bowl(p: Pottery, form: String, rarity: int) -> void:
	# Standard mounting height is .19 across all forms. The pan is modelled
	# all the way down into a hollow well: neither the seat nor the water is a lid.
	var w := .382
	var z := .434
	var front := -.057
	if form in ["marine","cassette"]: w = .360; z = .388; front = -.058
	if form in ["deco","pull","flute","lotus","palace","regal","scroll","card_room"]: w = .378; z = .451
	if form in ["wall","one","valve"]: w = .391; z = .462
	var bottom := [
		[-.344,.006,.006,.034],[-.344,.268,.297,.038],[-.315,.277,.303,.037],
		[-.269,.254,.268,.043],[-.235,.177,.168,.050],[-.155,.170,.188,.043],
		[-.102,.228,.255,.014],[-.051,.310,.326,-.014]]
	match form:
		"skirt","one","kiln":
			bottom = [[-.344,.006,.006,.07],[-.344,.247,.320,.078],[-.315,.263,.335,.081],
				[-.225,.269,.334,.080],[-.115,.283,.325,.072],[-.047,.320,.350,.018]]
		"pull","deco","flute","lotus","palace","regal","scroll","card_room":
			bottom = [[-.344,.006,.006,.050],[-.344,.259,.283,.054],[-.320,.266,.289,.054],
				[-.297,.244,.268,.055],[-.284,.244,.267,.056],[-.273,.222,.235,.058],
				[-.244,.213,.228,.057],[-.212,.145,.134,.062],[-.142,.137,.157,.059],
				[-.101,.189,.209,.040],[-.050,.288,.310,-.010]]
		"cassette":
			bottom = [[-.332,.006,.006,-.004],[-.332,.302,.365,.009],[-.308,.337,.400,.015],
				[-.177,.342,.410,.015],[-.166,.339,.406,.015],[-.153,.339,.405,.015],
				[-.136,.353,.422,.010],[-.024,.353,.420,.007],[.052,.344,.402,-.008]]
			p.loft(LINING,[[-.168,.342,.409,.015],[-.159,.343,.412,.015],[-.150,.344,.412,.015]],.48)
		"wall":
			bottom = [[-.174,.007,.007,.23],[-.174,.088,.112,.22],[-.152,.207,.209,.139],
				[-.115,.275,.312,.077],[-.048,.330,.403,-.003]]
		"marine":
			bottom = [[-.306,.004,.004,.08],[-.306,.201,.260,.076],[-.274,.210,.267,.075],
				[-.230,.179,.201,.063],[-.210,.136,.147,.058],[-.133,.138,.149,.053],
				[-.102,.214,.209,.032],[-.053,.289,.304,-.024]]
	# Keep the softly rectangular cassette base and circular bowl as separate
	# connected mouldings instead of producing a square hole for the rider.
	if form == "cassette":
		p.loft(EXTERIOR,bottom,.49)
		p.loft(PLAIN,[[.052,.344,.402,-.008],[.068,.359,.408,-.014],[.087,.351,.399,-.028],[.101,.344,.386,-.044]],.62)
		p.loft(PLAIN,[[.073,.340,.382,front],[.105,w*.97,z*.97,front],[.150,w,z,front]])
	else:
		bottom.append_array([[.012,w*.92,z*.91,front+.018],[.083,w*.975,z*.973,front],[.149,w,z,front]])
		var relief := form in ["flute","lotus","regal"]
		p.loft(EXTERIOR,bottom,1.0,"flute" if relief else "",32 if relief else 20)

	# Denser cast trim is part of the Legendary/Royal silhouette, not an add-on
	# prop. Raised lip is still below the identical seat mount, pedestal trim
	# follows the fixture's own style (a suspended pan never grows a foot).
	if rarity>=3:
		p.loft(LINING,[[.034,w*.943,z*.947,front+.010],[.043,w*.969,z*.970,front+.009],
			[.061,w*.981,z*.981,front+.005],[.077,w*.978,z*.980,front+.002]])
	if rarity==4:
		p.loft(METAL,[[.084,w*.978,z*.978,front],[.090,w*.993,z*.991,front],
			[.099,w*.996,z*.994,front],[.105,w*.986,z*.986,front]])
		p.loft(LINING,[[-.344,.263,.292,.054],[-.340,.272,.295,.054],[-.325,.273,.295,.054],[-.317,.265,.291,.054]])
		p.loft(METAL,[[-.299,.243,.268,.055],[-.294,.249,.274,.055],[-.283,.249,.271,.056],[-.268,.223,.237,.058]])
	# Ceramic lip below the separate, visibly thick seat ring.
	p.loft(PLAIN,[[.128,w*.992,z*.990,front],[.149,w*1.020,z*1.019,front],
		[.162,w*1.015,z*1.015,front],[.164,w*.790,z*.785,front]])
	p.loft(INTERIOR,[[.164,w*.793,z*.789,front],[.108,w*.727,z*.720,front],
		[.056,w*.572,z*.573,front+.009],[-.026,w*.411,z*.410,front+.028],
		[-.055,w*.217,z*.204,front+.055],[-.054,.002,.002,front+.057]])
	p.loft(WATER,[[-.015,w*.431,z*.431,front+.026],[-.013,.001,.001,front+.026]],1.0,"",24)
	p.loft(SEAT,[[.161,w*.814,z*.811,front],[.163,w*1.025,z*1.025,front],[.176,w*1.047,z*1.047,front],
		[.191,w*1.035,z*1.039,front],[.198,w*.984,z*.985,front],[.196,w*.800,z*.794,front],
		[.188,w*.778,z*.772,front],[.170,w*.779,z*.775,front],[.161,w*.814,z*.811,front]])
	# Hinge barrels of the actual seat, behind the body; inside the footprint.
	for x: float in [-.15,.15]:
		p.tube(METAL,Vector3(x-.033,.177,front+z*.82),Vector3(x+.033,.177,front+z*.82),.020)

static func _tank(p: Pottery, form: String, rarity: int) -> void:
	p.panel = Vector2(1.0,0.0)
	var center := .326
	var h := .510
	var low := .105
	var width := .332
	var depth := .145
	var shape := ""
	var power := .49
	var has_chain := form in ["pull","scroll"]
	match form:
		"wall":
			# Compact wall carrier: the bowl cantilevers from a backing plate.
			# No foot underneath. Dual push buttons are on the face of the plate.
			p.loft(PLAIN,[[-.174,.211,.045,.310],[-.146,.252,.056,.316],[.119,.258,.065,.315],
				[.244,.231,.062,.317],[.250,.005,.005,.317]],.40)
			p.loft(EXTERIOR,[[.233,.008,.004,.386],[.238,.211,.045,.386],
				[.264,.236,.052,.386],[.504,.236,.052,.386],[.526,.211,.047,.386],[.528,.005,.004,.386]],.37)
			for s: float in [-1,1]:
				var face_z := .386+s*.050
				p.tube(METAL,Vector3(-.072,.397,face_z),Vector3(-.072,.397,face_z+s*.014),.062,.062,16)
				p.tube(LINING,Vector3(.060,.388,face_z),Vector3(.060,.388,face_z+s*.014),.039,.039,12)
			return
		"valve":
			# Exposed commercial flushometer: elbow, vacuum breaker, valve cap,
			# short wall feed, spud flange and a hand lever instead of a cistern.
			p.tube(METAL,Vector3(0,.068,.278),Vector3(0,.174,.331),.068,.074)
			p.tube(PLAIN,Vector3(0,.160,.331),Vector3(0,.197,.331),.091,.092)
			p.tube(METAL,Vector3(0,.194,.331),Vector3(0,.492,.331),.047)
			p.tube(LINING,Vector3(0,.293,.331),Vector3(0,.359,.331),.060,.055)
			p.tube(METAL,Vector3(0,.460,.331),Vector3(0,.562,.331),.092,.099,14)
			p.tube(SEAT,Vector3(0,.554,.331),Vector3(0,.588,.331),.109,.087,14)
			p.tube(METAL,Vector3(0,.506,.355),Vector3(0,.506,.518),.052)
			p.tube(PLAIN,Vector3(0,.506,.501),Vector3(0,.506,.531),.080)
			p.tube(METAL,Vector3(-.057,.514,.322),Vector3(-.228,.551,.29),.025,.030)
			return
		"marine":
			# Real manual seawater WC: a side-mounted pump and a T handgrip.
			p.tube(PLAIN,Vector3(.245,-.150,.192),Vector3(.375,-.167,.189),.057)
			p.tube(METAL,Vector3(.368,-.194,.190),Vector3(.368,.149,.190),.065,.058)
			p.tube(LINING,Vector3(.368,.119,.190),Vector3(.368,.163,.190),.076,.077)
			p.tube(METAL,Vector3(.368,.158,.190),Vector3(.368,.314,.190),.027)
			p.tube(SEAT,Vector3(.270,.312,.190),Vector3(.463,.312,.190),.034,.034)
			p.tube(PLAIN,Vector3(-.129,-.14,.17),Vector3(-.142,-.20,.324),.045)
			p.tube(PLAIN,Vector3(-.142,-.20,.324),Vector3(-.100,-.04,.374),.047)
			return
		"cassette":
			# Low water reservoir at the back of a removable cassette, no giant
			# site-cabin wall or props concealing the bowl. Bellows sits to one side.
			center=.304; h=.278; low=.069; width=.309; depth=.121; power=.40
		"pull","scroll":
			center=.354; h=.825; low=.565; width=.323; depth=.125
			if form == "scroll": width=.356; depth=.137; low=.477; power=.67
			p.tube(METAL,Vector3(0,.072,.287),Vector3(0,.181,center),.041,.051)
			p.tube(METAL,Vector3(0,.171,center),Vector3(0,low+.015,center),.038)
			p.tube(LINING,Vector3(0,.271,center),Vector3(0,.298,center),.051)
			p.tube(METAL,Vector3(0,low-.018,center),Vector3(0,low+.043,center),.064,.072)
			var chain_x := -.318
			p.tube(METAL,Vector3(-.255,low+.041,center),Vector3(chain_x,low+.040,center-.04),.017)
			p.tube(METAL,Vector3(chain_x,low+.04,center-.04),Vector3(chain_x,.340,center-.055),.009,.009,6)
			p.tube(LINING,Vector3(chain_x-.041,.326,center-.055),Vector3(chain_x+.041,.326,center-.055),.019,.019)
		"corner","card_room":
			center=.359; h=.540; low=.112; width=.375; depth=.205; shape="corner"; power=1.0
			if form == "card_room": h=.666; width=.397; depth=.218
		"deco":
			center=.327; h=.615; low=.122; width=.343; depth=.139; power=.39
		"flute","lotus":
			center=.342; h=.535; low=.082; width=.314; depth=.151; shape="flute"; power=.82
			if form == "lotus": h=.727; low=.121; width=.394; power=.70
		"regal","palace":
			center=.334; h=.667; low=.133; width=.378; depth=.155; power=.34
			if form == "regal": h=.715; width=.398; power=.55
		"kiln":
			center=.330; h=.560; low=.011; width=.370; depth=.153; power=.32
		"one":
			center=.301; h=.412; low=-.193; width=.309; depth=.174; power=.70
		"skirt":
			center=.328; h=.444; low=-.126; width=.318; depth=.144; power=.47
	var foot_profile: Array
	if form == "one":
		# Long uninterrupted sloping back, not a cistern balanced on the bowl.
		foot_profile = [[low,width*.73,depth*.86,center-.041],[low+.060,width*.81,depth*.99,center-.033],
			[.098,width*.88,depth*1.19,center-.032],[.211,width*.90,depth*1.13,center-.019],
			[.313,width*.98,depth*1.015,center-.008]]
	else:
		foot_profile = [[low,.005,.005,center],[low,width*.78,depth*.78,center],
			[low+.027,width*.89,depth*.83,center],[low+.048,width*.91,depth*.86,center]]
	if form in ["lotus","regal"]:
		# The lip of a traditional curved-top cistern. Broad panel and moulded
		# shoulders are still visibly a water tank, not a prop behind the rider.
		if form == "lotus":
			# Pinch the shoulders of the fluted tank like a cast Victorian
			# cistern. An elliptical moulded lid sits on top; no novelty hat.
			foot_profile.append_array([[h-.226,width,depth,center],[h-.131,width*.978,depth*1.025,center],
				[h-.084,width*.886,depth*.968,center],[h-.040,width*.831,depth*.931,center]])
			width*=.831; depth*=.931
		else:
			foot_profile.append_array([[h-.171,width,depth,center],[h-.091,width*.988,depth,center],
				[h-.040,width*.908,depth*.988,center]])
			width*=.908
	elif form in ["palace","kiln"]:
		foot_profile.append_array([[h-.126,width*.94,depth*.99,center],[h-.102,width*.945,depth*.99,center],
			[h-.085,width,depth,center],[h-.040,width,depth,center]])
	else:
		foot_profile.append_array([[h-.077,width*.990,depth*.989,center],[h-.040,width,depth,center]])
	var n := 32 if shape == "flute" else 20
	p.loft(EXTERIOR,foot_profile,power,shape,n)
	p.loft(LINING,[[h-.041,width,depth,center],[h-.035,width*1.021,depth*1.026,center],
		[h-.026,width*1.025,depth*1.032,center]],power,shape,n)
	if form == "lotus":
		p.loft(PLAIN,[[h-.026,width*1.026,depth*1.038,center],[h-.018,width*1.138,depth*1.124,center],
			[h+.005,width*1.173,depth*1.149,center],[h+.019,width*1.069,depth*1.118,center],
			[h+.038,width*.908,depth*.994,center],[h+.051,width*.613,depth*.647,center],
			[h+.053,.003,.003,center]],power,shape,n)
		p.loft(METAL,[[h-.018,width*1.140,depth*1.129,center],[h-.012,width*1.169,depth*1.154,center],
			[h-.003,width*1.178,depth*1.161,center],[h+.003,width*1.174,depth*1.153,center]],power,shape,n)
	else:
		p.loft(PLAIN,[[h-.027,width*1.028,depth*1.04,center],[h-.012,width*1.043,depth*1.07,center],
			[h+.004,width*1.023,depth*1.049,center],[h+.013,width*.941,depth*.980,center],
			[h+.013,.004,.004,center]],power,shape,n)
	if rarity>=3:
		p.loft(METAL,[[h-.020,width*1.036,depth*1.063,center],[h-.017,width*1.052,depth*1.082,center],
			[h-.011,width*1.052,depth*1.083,center],[h-.006,width*1.038,depth*1.074,center]],power,shape,n)
	if rarity==4:
		p.loft(LINING,[[low+.019,width*.87,depth*.823,center],[low+.024,width*.922,depth*.865,center],
			[low+.049,width*.932,depth*.907,center],[low+.059,width*.919,depth*.885,center]],power,shape,n)
		p.loft(METAL,[[low+.040,width*.929,depth*.894,center],[low+.045,width*.943,depth*.909,center],
			[low+.059,width*.931,depth*.907,center]],power,shape,n)
	if form in ["deco","pull","flute"]:
		# Glazed band below the lid accentuates the casting's architecture.
		p.loft(LINING,[[h-.110,width*.981,depth*.975,center],[h-.105,width*1.005,depth*1.009,center],
			[h-.091,width*1.008,depth*1.009,center],[h-.087,width*.983,depth*.984,center]],power,shape,n)
		if has_chain: return
	if form == "cassette":
		p.tube(LINING,Vector3(.191,h+.011,center),Vector3(.191,h+.059,center),.062,.056,12)
		p.tube(METAL,Vector3(.191,h+.058,center),Vector3(.191,h+.071,center),.056,.054,12)
	elif form in ["close","deco","flute","regal","lotus","palace"]:
		# Front-mounted lever readable from the side without projecting into the passenger.
		var zf := center-depth*.91
		p.tube(METAL,Vector3(-width*.49,h-.120,zf+.013),Vector3(-width*.49,h-.120,zf-.012),.030)
		p.tube(METAL,Vector3(-width*.49,h-.120,zf-.010),Vector3(-width*.79,h-.132,zf+.008),.014,.019)
	else:
		p.tube(METAL,Vector3(.074,h+.013,center-.018),Vector3(.074,h+.021,center-.018),.038,.038,16)
		p.tube(LINING,Vector3(.001,h+.013,center-.010),Vector3(.001,h+.021,center-.010),.024,.024,12)

static func _form_mesh(form: String, rarity: int) -> ArrayMesh:
	var detail := maxi(0,rarity-2)
	var key := form+"/"+str(detail)
	if not _forms.has(key):
		var shop := Pottery.new()
		_bowl(shop,form,rarity); _tank(shop,form,rarity)
		_forms[key] = shop.bake()
	return _forms[key]

static func _ceramic(col: Color, rough: float, metal := 0.0) -> StandardMaterial3D:
	var key := "%s/%.2f/%.2f" % [col.to_html(false),rough,metal]
	if not _ceramics.has(key):
		var m := StandardMaterial3D.new()
		m.albedo_color = col; m.roughness = rough; m.metallic = metal; m.metallic_specular = .25
		_ceramics[key] = m
	return _ceramics[key]

static func _materials(row: Array, fx: bool) -> Array:
	var id := String(row[0])+("/on" if fx and int(row[2])>0 else "/off")
	if _prints.has(id): return _prints[id]
	var base := Color(row[5]); var ink := Color(row[6]); var gilt := Color(row[7]); var ivory := Color("#f5eddb")
	var glaze := ShaderMaterial.new(); glaze.shader = GLAZE
	glaze.set_shader_parameter("bisque",base); glaze.set_shader_parameter("ink",ink)
	glaze.set_shader_parameter("gild",gilt); glaze.set_shader_parameter("motif",int(row[4]))
	var rarity := int(row[2])
	glaze.set_shader_parameter("rarity",rarity)
	glaze.set_shader_parameter("motion_layers",rarity if fx else 0)
	# The seat and interior are quiet, unprinted colours even on maximal editions;
	# the white oval and recessed water make this readable at game-camera scale.
	var seat_tone := ivory.lerp(base,.13)
	var hardware := Color("#aebdb4").lerp(gilt,.24)
	var plain := base.lerp(ivory,.27)
	var lining := base.lerp(gilt,.12)
	match rarity:
		1:
			lining=gilt.lerp(ink,.17); plain=ivory.lerp(base,.38)
		2:
			lining=gilt; plain=base.lightened(.20)
			seat_tone=ivory.lerp(gilt,.40)
		3:
			hardware=Color("#b68d70").lerp(gilt,.30)
			plain=base.darkened(.10); lining=gilt.lerp(ink,.29)
			seat_tone=ivory.lerp(gilt,.43)
			if row[3]=="kiln": seat_tone=base.lerp(gilt,.44)
		4:
			hardware=Color("#efac52")
			plain=base.lerp(gilt,.08); lining=gilt.lerp(ink,.12)
			seat_tone=Color("#ffeaba").lerp(gilt,.18)
			if row[3]=="lotus": seat_tone=Color("#fceac4").lerp(gilt,.61)
	var palette := [glaze,_ceramic(seat_tone,.70),_ceramic(hardware,.44,.36),
		_ceramic(ivory.lerp(base,.10),.73),_ceramic(Color("#80acae").lerp(base,.16),.40),
		_ceramic(plain,.77),_ceramic(lining,.72)]
	_prints[id] = palette
	return palette

static func apply(seat: Node3D, key: String, effects_enabled: bool = true) -> void:
	if not is_instance_valid(seat) or seat.get_child_count()<3: return
	var bowl := seat.get_child(0) as MeshInstance3D
	var tank := seat.get_child(1) as MeshInstance3D
	var lever := seat.get_child(2) as MeshInstance3D
	if bowl == null or tank == null or lever == null: return
	var row := _find_row(key)
	var fx_steps := int(row[2]) if effects_enabled and not row.is_empty() else 0
	var existing := seat.get_node_or_null(NodePath(SLOT))
	if existing and not row.is_empty() and existing.get_meta("skin_id","")==key and existing.get_meta("active_steps",-1)==fx_steps:
		return
	if existing:
		seat.remove_child(existing); existing.queue_free()
	# Classic & unknown keys are the original untouched porcelain and hardware.
	var original := row.is_empty()
	bowl.visible = original; tank.visible = original; lever.visible = original
	if original: return
	var group := Node3D.new(); group.name = SLOT
	group.set_meta("skin_id",key); group.set_meta("fixture_form",row[3]); group.set_meta("motif",row[4])
	group.set_meta("rarity_steps",row[2]); group.set_meta("active_steps",fx_steps)
	seat.add_child(group)
	var instance := MeshInstance3D.new(); instance.name = "GlazedFixture"
	instance.mesh = _form_mesh(row[3],int(row[2]))
	instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	instance.set_meta(&"solid_fixture",true)
	var inks := _materials(row,effects_enabled)
	for i in instance.mesh.get_surface_count():
		instance.set_surface_override_material(i,inks[SURFACES.find((instance.mesh as ArrayMesh).surface_get_name(i))])
	group.add_child(instance)
