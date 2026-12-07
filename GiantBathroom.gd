extends "res://Bathroom.gd"

const PIPE := preload("res://assets/props/overhead_pipe.glb")
const SINK := preload("res://assets/props/sink.glb")
const DRYER := preload("res://assets/props/hand_dryer.glb")
# A 12 m sink represents a 0.6 m basin at the bathroom fixture scale.
const FIXTURE_SCALE := 20.0
const STALL_DEPTH := 1.6 * FIXTURE_SCALE
const STALL_FRONT := 36.5
const ROOM_WIDTH := 2.0 * (STALL_FRONT + STALL_DEPTH + 0.5)
const LENGTH := 600.0
const FLOOR_HEIGHT := -16.0
const CEILING_HEIGHT := 63.75
const PROGRESS := "user://level1_controls.cfg"
const ATTACH := "Touch a beam to shoot.\nHold and drag up or down."
const DRAG := "Drag up to let rope out.\nDrag down to reel it in."
const STEER := "Swipe left or right while holding\nto steer your swing."
const LESSON_GESTURE := 14.0
const WALL_TILE := Color("#53938d")
const ROOF := Color("#465674")
const HONEY := Color("#e6ad50")
const CORAL := Color("#dc856f")
const CREAM := Color("#e8dfbd")
const GREY := Color("#949a9c")
const CAREER := "user://career.cfg"
const CourseProgression := preload("res://CourseProgression.gd")
const SwingTheme := preload("res://SwingTheme.gd")
const PhoneSafeArea := preload("res://PhoneSafeArea.gd")
const RiderCosmetics := preload("res://RiderCosmetics.gd")
const ToiletEdition := preload("res://ToiletEdition.gd")
const CosmeticTrail := preload("res://CosmeticTrail.gd")
const PearlRewards := preload("res://PearlRewards.gd")
const PearlFinish := preload("res://PearlFinish.gd")
const DailyRoll := preload("res://DailyRoll.gd")
const MAX_BANK := 9223372036854775807
const ChestWallet := preload("res://ChestWallet.gd")
const SkinCatalog := preload("res://SkinCatalog.gd")
const RiderEdition := preload("res://RiderEdition.gd")
const SkinReward := preload("res://SkinReward.gd")
const GOLD_MS := 25000
const SILVER_MS := 35000
const PAYOUT := [0, 50, 75, 100]
const COLOURS := {
	"Original": Color("#d91c1f"), "Ocean": Color("#277fc0"), "Mint": Color("#32bda2"),
	"Plum": Color("#9851ae"), "Pearl": Color("#f5e1ab"), "Road Cone": Color("#e87529"),
	"Frostbite": Color("#87c9ec"), "Afterburn": Color("#6d2e25"), "Glitch": Color("#266268"),
}
const SKIN_EFFECTS := {
	"Afterburn": "Animated ember paint · ember trail",
	"Glitch": "Animated scan bands · glitch trail",
	"UFO Loo": "Animated orbiting saucer lights",
	"Disco Bowl": "Animated color tiles",
}
const PACKS := {"com.b4ndi.toiletswing.coins250": 250, "com.b4ndi.toiletswing.coins1000": 1000}
func level_key() -> String: return "level1"
func level_goal() -> Vector3: return Vector3(0,6,-LENGTH)
func camera_target() -> Vector3: return goal

var menu := preload("res://ClubMenu.gd").new()
var home_button := Button.new()
var pearls := 0
var first_bonus := false
var owned_colours: Array = ["Original","Ocean"]
var equipped := "Original"
var toilet_skin := "Classic"
var trails_enabled := true
var cosmetic_trail: Node3D
var spectators: Node3D
var dryer_lift: Node3D
var owned_toilet_skins: Array = ["Classic"]
var transactions: Array = []
var shop_native
var race_seconds := 0.0
var best_ms := 0
const CourseRatings := preload("res://CourseRatings.gd")
var recorded_course_stars: Dictionary = {}
var cleared_courses: Dictionary = {}
var wallet := 0
var skin_earned_coins := 0
var skin_last_spin: Dictionary = {}
var _skin_pending_credit := 0
var _skin_migration_pending := false
var _last_spin_frame := -1
var skin_notice := ""
var skin_rng := RandomNumberGenerator.new()
var skin_save_in_progress := false
var pearl_equipped: Array[String] = []
var pearl_notice := ""
var pearl_finish_effect: Node3D
var daily_ledger: Dictionary = DailyRoll.sanitize(null)
var daily_earned_this_run := 0
var course_coins_this_run := 0
var earned_stars := 0
var reward_saved := false
var race_bar := PanelContainer.new()
var race_time := Label.new()
var race_speed := Label.new()
var race_rating := Label.new()
var course_progress := ProgressBar.new()
var best_marker := ColorRect.new()
var best_attempt := 0.0
var attempt_progress := 0.0
var learned := 0
var lesson := ""
var tutorial_grips := 0
var restart_button := Button.new()
var instruction := Label.new()
var prompt_safe_top := 0.0

func _ready():
	var career := ConfigFile.new()
	if career.load(CAREER) == OK:
		cleared_courses = CourseProgression.cleared_courses(career)
		recorded_course_stars = CourseRatings.read_all(career, cleared_courses)
		wallet = maxi(0, career.get_value("player", "coins", career.get_value("player", "cash", 0)))
		read_course_record(career)
		pearls = CourseProgression.recovered_pearls(career, cleared_courses.size())
		pearl_equipped = PearlRewards.sanitize_enabled(career.get_value("pearl_cabinet", "enabled", []))
		daily_ledger = DailyRoll.sanitize(career.get_value("daily_roll","ledger",{}))
		var saved_riders: Variant = career.get_value("player", "colours", owned_colours)
		var saved_toilets: Variant = career.get_value("player", "toilet_skins", owned_toilet_skins)
		if saved_riders is Array: owned_colours = saved_riders
		if saved_toilets is Array: owned_toilet_skins = saved_toilets
		for starter: String in SkinReward.STARTERS:
			var starter_pool: Array = owned_toilet_skins if starter == "Classic" else owned_colours
			if not starter in starter_pool: starter_pool.append(starter)
		equipped = career.get_value("player","equipped","Original")
		toilet_skin = career.get_value("player", "toilet_skin", "Classic")
		trails_enabled = career.get_value("player", "trails_enabled", true)
		transactions = career.get_value("store","delivered",[])
		skin_earned_coins = ChestWallet.from_career(career, wallet, transactions)
		var last: Variant = career.get_value("locker","last_skin","")
		if last is String and skin_owns(last):
			var entry := SkinReward.lookup(last)
			if not entry.is_empty() and not entry.starter:
				skin_last_spin = {"id":last, "tier":entry.tier}
		# Credit and the migration marker share exactly one atomic file replacement.
		# On failure the old save remains authoritative; the next save will retry.
		if not career.has_section_key("locker","wheel_version") and career.has_section_key("locker","state"):
			_skin_migration_pending = true
			if saved_riders is Array and saved_toilets is Array:
				_skin_pending_credit = SkinReward.legacy_credit(career.get_value("locker","state"), skin_owned_ids())
			if not _commit_locker_and_career(career):
				skin_notice = "Your old progress is safe. Conversion will retry when saving works."
	if SkinReward.lookup(equipped).get("kind") != "rider" or not equipped in owned_colours:
		equipped = "Original"
	if SkinReward.lookup(toilet_skin).get("kind") != "toilet" or not toilet_skin in owned_toilet_skins:
		toilet_skin = "Classic"
	skin_rng.randomize()
	rider_finish = rider_finish.duplicate()
	rider_finish.albedo_color = skin_rider_base(equipped)
	var saved := ConfigFile.new()
	if saved.load(PROGRESS)==OK: learned = clampi(saved.get_value("controls","completed",0),0,2)
	spawn_point = Vector3(0, 0.38, 0)
	goal = level_goal()
	landing_mark = goal
	course_label = "GIANT PUBLIC BATHROOM"
	fall_limit = FLOOR_HEIGHT - 4
	free_swing = true
	launch_tutorial = false
	super._ready()
	apply_toilet_skin(rider, toilet_skin, trails_enabled)
	apply_rider_skin(rider, equipped, trails_enabled)
	cosmetic_trail = CosmeticTrail.install(self)
	spectators = preload("res://SpectatorRagdolls.gd").install(self)
	if level_key() == "level1":
		dryer_lift = preload("res://DryerLift.gd").new()
		dryer_lift.name = "DryerLift"
		add_child(dryer_lift)
		dryer_lift.build()
	camera.far = LENGTH + 100
	hud.get_parent().add_child(menu)
	menu.setup(self)
	open_levels()
	if get_tree().has_meta("launch_selected_level"):
		var request = get_tree().get_meta("launch_selected_level")
		get_tree().remove_meta("launch_selected_level")
		if request == level_key(): launch_level()
	if ClassDB.class_exists("GodotIap"):
		shop_native = ClassDB.instantiate("GodotIap")
		# Finish outstanding receipts from earlier builds; no new purchases are offered.
		shop_native.connect("purchase_updated", deliver_purchase)
		shop_native.call("initConnection")

func daily_reward_quote() -> Dictionary:
	return DailyRoll.quote(daily_ledger, DailyRoll.today())

func pearl_reward_unlocked(id: String) -> bool:
	return PearlRewards.unlocked(id, pearls, cleared_courses)

func pearl_reward_enabled(id: String) -> bool:
	return PearlRewards.CABINET_ENABLED and id in pearl_equipped and pearl_reward_unlocked(id)

func toggle_pearl_reward(id: String) -> bool:
	if not PearlRewards.CABINET_ENABLED or mode != "home" or not pearl_reward_unlocked(id): return false
	var previous := pearl_equipped.duplicate()
	var equip := not id in pearl_equipped
	if equip: pearl_equipped.append(id)
	else: pearl_equipped.erase(id)
	var saved := save_career()
	pearl_notice = "" if saved else "Couldn't save. Your cosmetics are unchanged."
	if not saved: pearl_equipped.assign(previous)
	menu.show_page("PearlCabinet")
	return saved

func course_star_count(key: String) -> int:
	if not cleared_courses.has(key): return 0
	return int(recorded_course_stars.get(key, 1))

func course_is_unlocked(key: String) -> bool:
	var index := CourseProgression.index_of(key)
	if index < 0: return false
	return index == 0 or cleared_courses.has(key) or cleared_courses.has(CourseProgression.previous_on_path(key))

func launch_course(key: String) -> bool:
	if not course_is_unlocked(key): return false
	if key == level_key(): return launch_level()
	var target: String = CourseProgression.COURSES[CourseProgression.index_of(key)].scene
	if not ResourceLoader.exists(target): return false
	var tree := get_tree()
	tree.set_meta("launch_selected_level", key)
	if tree.change_scene_to_file(target) == OK: return true
	tree.remove_meta("launch_selected_level")
	return false

func launch_water_park():
	launch_course("level2")

func launch_bathroom():
	launch_course("level1")

func launch_level() -> bool:
	if not course_is_unlocked(level_key()): return false
	menu.hide()
	start_intro()
	return true

func open_levels():
	if is_instance_valid(spectators): spectators.reset_attempt()
	mode = "home"
	lesson = ""
	release()
	panel.hide()
	menu.show_page("Levels")

func deliver_purchase(purchase: Dictionary):
	var sku: String = purchase.get("productId","")
	var id: String = purchase.get("transactionId","")
	if not PACKS.has(sku) or id.is_empty() or purchase.get("purchaseState") != "purchased": return
	if not id in transactions:
		var grant: int = PACKS[sku] * maxi(1,int(purchase.get("quantity",1)))
		transactions.append(id)
		wallet += grant
		if not save_career():
			wallet -= grant
			transactions.erase(id)
			# Leave the native transaction unfinished so StoreKit can redeliver it.
			return
	if shop_native: shop_native.call("finishTransaction",JSON.stringify({"purchase":purchase,"isConsumable":true}))

func choose_colour(key: String):
	# Equipping never charges or unlocks, including the old Pearl/coin entries.
	if mode != "home" or not key in owned_colours or SkinReward.lookup(key).get("kind") != "rider":
		return
	var previous := equipped
	equipped = key
	if save_career():
		rider_finish.albedo_color = skin_rider_base(key)
		apply_rider_skin(rider, key, trails_enabled)
		skin_notice = ""
	else:
		equipped = previous
		skin_notice = "Could not save your outfit."
	menu.skin_collection_kind = "rider"
	menu.show_page("SkinCollection")

func skin_rider_base(key: String) -> Color:
	return COLOURS.get(key, SkinCatalog.lookup(key).get("base", COLOURS.Original))

func apply_rider_skin(seat: Node3D, key: String, effects_enabled: bool = true) -> void:
	RiderCosmetics.apply(seat, "", skin_rider_base(key)) # clear old decorations, restore base mesh materials
	RiderEdition.apply(seat, key, effects_enabled)

func build_rider_skin_preview(parent: Node3D, key: String) -> Node3D:
	# make_passenger ordinarily registers the live ragdoll bones. Use a separate
	# registry/material for the preview, then restore the live objects intact.
	var gameplay_silhouette := silhouette
	var gameplay_sockets := sockets
	var gameplay_finish := rider_finish
	silhouette = {}
	sockets = {}
	rider_finish = gameplay_finish.duplicate()
	rider_finish.albedo_color = skin_rider_base(key)
	toilet(parent, Vector3.ZERO, true)
	rider_finish = gameplay_finish
	silhouette = gameplay_silhouette
	sockets = gameplay_sockets
	var preview_rider := parent.get_child(parent.get_child_count() - 1) as Node3D
	apply_rider_skin(preview_rider, key)
	return preview_rider


func toggle_cosmetic_trails():
	trails_enabled = not trails_enabled
	if not save_career():
		trails_enabled = not trails_enabled
	apply_rider_skin(rider, equipped, trails_enabled)
	apply_toilet_skin(rider, toilet_skin, trails_enabled)
	menu.show_page("SkinCollection")

func apply_toilet_skin(seat: Node3D, key: String, effects_enabled: bool = true) -> void:
	ToiletEdition.apply(seat, key, effects_enabled)

func choose_toilet_skin(key: String):
	if mode != "home" or not key in owned_toilet_skins or SkinReward.lookup(key).get("kind") != "toilet":
		return
	var previous := toilet_skin
	toilet_skin = key
	if save_career():
		apply_toilet_skin(rider, key, trails_enabled)
		skin_notice = ""
	else:
		toilet_skin = previous
		skin_notice = "Could not save your toilet."
	menu.skin_collection_kind = "toilet"
	menu.show_page("SkinCollection")

func skin_owned_ids() -> Array:
	return owned_colours + owned_toilet_skins

func skin_owns(id: String) -> bool:
	return id in owned_colours or id in owned_toilet_skins

func skin_reward_entries(kind: String = "") -> Array[Dictionary]:
	return SkinReward.entries(kind)

func skin_reward_lookup(id: String) -> Dictionary:
	return SkinReward.lookup(id)

func chest_earned_balance() -> int:
	return clampi(skin_earned_coins, 0, maxi(0, wallet))

func skin_spin_odds() -> Dictionary:
	return SkinReward.odds(skin_owned_ids())

func open_skin_spin() -> void:
	if mode != "home" or menu.page != "Skins" or skin_save_in_progress or menu.skin_wheel_revealing():
		return
	if _last_spin_frame == Engine.get_process_frames():
		return
	if _skin_migration_pending and not save_career():
		skin_notice = "Could not save. No coins spent."
		menu.show_page("Skins")
		return
	if skin_spin_odds().per_item.is_empty():
		skin_notice = "You own every skin."
		menu.show_page("Skins")
		return
	if not ChestWallet.can_open(skin_earned_coins, wallet, SkinReward.PRICE):
		skin_notice = "Earn more coins by finishing a course."
		menu.show_page("Skins")
		return
	skin_save_in_progress = true
	var previous_rng := skin_rng.state
	var result := SkinReward.draw(skin_owned_ids(), skin_rng)
	if result.is_empty():
		skin_save_in_progress = false
		return
	var id: String = result.id
	var pool: Array = owned_colours if SkinReward.lookup(id).kind == "rider" else owned_toilet_skins
	var previous_receipt := skin_last_spin
	wallet -= SkinReward.PRICE
	skin_earned_coins -= SkinReward.PRICE
	pool.append(id)
	skin_last_spin = {"id":id, "tier":result.tier}
	var saved := save_career()
	if saved:
		_last_spin_frame = Engine.get_process_frames()
		skin_notice = ""
	else:
		# A failed write cannot consume a spin, alter ownership, or leak a reveal.
		pool.erase(id)
		wallet += SkinReward.PRICE
		skin_earned_coins += SkinReward.PRICE
		skin_last_spin = previous_receipt
		skin_rng.state = previous_rng
		skin_notice = "Could not save. No coins spent."
	skin_save_in_progress = false
	menu.show_page("Skins", result if saved else {})

func read_course_record(data: ConfigFile) -> void:
	best_ms = maxi(0, data.get_value(level_key(), "best_ms", 0))
	best_attempt = clampf(data.get_value(level_key(), "best_attempt", 0.0), 0.0, LENGTH)

func write_course_record(data: ConfigFile) -> void:
	data.set_value(level_key(), "best_ms", best_ms)
	data.set_value(level_key(), "best_attempt", best_attempt)

func save_career() -> bool:
	var data := ConfigFile.new()
	var load_error := data.load(CAREER)
	if load_error != OK and load_error != ERR_FILE_NOT_FOUND:
		return false # Never replace an unreadable career with partial records.
	data.set_value("player","pearls",pearls)
	data.set_value("player","colours",owned_colours)
	data.set_value("player","equipped",equipped)
	data.set_value("player", "toilet_skin", toilet_skin)
	data.set_value("player", "trails_enabled", trails_enabled)
	data.set_value("player", "toilet_skins", owned_toilet_skins)
	data.set_value("store","delivered",transactions)
	write_course_record(data)
	if earned_stars > 0:
		data.set_value(level_key(), "best_stars", maxi(earned_stars, int(recorded_course_stars.get(level_key(), 0))))
	return _commit_locker_and_career(data)

func _commit_locker_and_career(data: ConfigFile) -> bool:
	# In a damaged max-integer wallet a credit must never wrap either balance.
	var credit := mini(_skin_pending_credit, 9223372036854775807 - maxi(0, wallet))
	data.set_value("player","coins",wallet + credit)
	data.set_value("player","earned_coins",skin_earned_coins + credit)
	data.set_value("locker","wheel_version",1)
	data.set_value("locker","last_skin",skin_last_spin.get("id",""))
	if not pearl_equipped.is_empty() or data.has_section("pearl_cabinet"):
		data.set_value("pearl_cabinet", "enabled", pearl_equipped)
	if int(daily_ledger.last_day) >= 0 or data.has_section("daily_roll"):
		data.set_value("daily_roll","ledger",daily_ledger)
	for obsolete: String in ["state","focus","last_open"]:
		if data.has_section_key("locker", obsolete):
			data.erase_section_key("locker", obsolete)
	if data.save(CAREER + ".tmp") != OK or DirAccess.rename_absolute(CAREER + ".tmp", CAREER) != OK:
		return false
	wallet += credit
	skin_earned_coins += credit
	_skin_pending_credit = 0
	_skin_migration_pending = false
	if credit > 0:
		skin_notice = "Old locker progress converted to %d earned coins." % credit
	return true


func configure_environment(env: Environment):
	env.ambient_light_color = Color("#c9deeb")
	env.ambient_light_energy = 0.37
	# Broad window light gives faces inside the closed hall distinct values.
	var window_light := DirectionalLight3D.new()
	window_light.rotation_degrees = Vector3(-36, -55, 0)
	window_light.light_color = Color("#fff0dc")
	window_light.light_energy = 0.64
	add_child(window_light)
	env.tonemap_mode = Environment.TONE_MAPPER_LINEAR

func dress_surface(panel: MeshInstance3D, surface: int):
	var finish := ShaderMaterial.new()
	finish.shader = preload("res://RoomFinish.gdshader")
	finish.set_shader_parameter("surface", surface)
	panel.material_override = finish

func build_room():
	var center := -LENGTH / 2
	var room_length := LENGTH + 24
	# The stall opens onto a short launch apron above the sunken course floor.
	dress_surface(box(Vector3(0,-0.5,5), Vector3(ROOM_WIDTH,1,14), Color("#688c89"),"break_floor"), 0)
	dress_surface(box(Vector3(0,FLOOR_HEIGHT - 0.5,center),Vector3(ROOM_WIDTH,1,room_length),Color("#688c89"),"break_floor"), 0)
	dress_surface(box(Vector3(0,CEILING_HEIGHT + 0.5,center),Vector3(ROOM_WIDTH,1,room_length),ROOF,"fixture"), 2)
	for x in [-ROOM_WIDTH / 2, ROOM_WIDTH / 2]:
		dress_surface(box(Vector3(x,(CEILING_HEIGHT + FLOOR_HEIGHT) / 2,center),Vector3(1,CEILING_HEIGHT - FLOOR_HEIGHT,room_length),WALL_TILE,"fixture"), 1)
	for z in [12.0,-12-LENGTH]:
		dress_surface(box(Vector3(0,(CEILING_HEIGHT + FLOOR_HEIGHT) / 2,z),Vector3(ROOM_WIDTH,CEILING_HEIGHT - FLOOR_HEIGHT,1),WALL_TILE,"fixture"), 1)
	for side in [-1, 1]:
		for depth in [58, 198, 369, 503]:
			build_outer_stalls(side, -depth)
	# Shared launch and finish catches connect the two divided sections.
	for depth in [28, 198, 265, 332, 507, 570]:
		var anchor := mount_fixture(PIPE, Vector3(0, 20, -depth), Vector3(PI / 2, 0, 0), Vector3(0, 3.18, -1))
		for x in [-5.55, 5.55]:
			var bottom := anchor.position + Vector3(x, 6.55, 0)
			conduit(bottom, Vector3(x, CEILING_HEIGHT, -depth), 0.58, METAL, true)
		if depth == 28: mark_first_beam(anchor)
	for span in [Vector2(55, 135), Vector2(367, 489)]:
		dress_surface(box(Vector3(0, (CEILING_HEIGHT + FLOOR_HEIGHT) / 2, -(span.x + span.y) / 2),
			Vector3(5, CEILING_HEIGHT - FLOOR_HEIGHT, span.y - span.x), WALL_TILE, "fixture"), 1)
		mark_fork_face(-span.x)
		for side in [-1, 1]:
			var small_target: bool = span.x == 367 and side == 1
			var depths := [76, 134] if span.x == 55 else [385, 453]
			for depth in depths:
				var reach := 9.0 if depth in [134, 385] else 14.0
				var pos := Vector3(side * reach, 19, -depth)
				var counter_width := reach - 2.5 - (4.5 if small_target else 3.0)
				box(Vector3(side * (2.5 + counter_width / 2), 21, -depth),
					Vector3(counter_width, 1, 6), WALL_TILE, "fixture")
				if small_target:
					dress_dryer_mount(pos)
				else:
					var pipe_base := Vector3(side * 3.05, FLOOR_HEIGHT, pos.z)
					var elbow := Vector3(pipe_base.x, pos.y - 2, pos.z)
					var inlet := Vector3(pos.x - side * 1.7, pos.y - 0.2, pos.z)
					conduit(pipe_base, elbow, 0.53, GREY, true)
					var bend := Vector3(inlet.x, elbow.y, inlet.z)
					conduit(elbow, bend, 0.53, GREY, true)
					conduit(bend, inlet, 0.56, GREY, true)
					conduit(pipe_base, pipe_base + Vector3.UP * 0.55, 0.82, METAL, true)
				mount_fixture(DRYER if small_target else SINK, pos,
					Vector3(0, side * PI / 2, 0), Vector3(-side * 2.0 if small_target else 0.0, -0.5, 0))
			for depth in range(int(span.x) + 11, int(span.y), 19):
				box(Vector3(side * 4, -5, -depth), Vector3(3, 22, 9), GREY, "fixture")

	if level_key() == "level1":
		build_dryer_return_grille()

# Mounting saddle and a wall-side feed. Use only render trim behind the dryer;
# the existing visible housing keeps its exact aiming surface.
func dress_dryer_mount(pos: Vector3):
	var enamel := Color("#9caaa3")
	var reach := pos.x - 4.0
	bathroom_trim(Vector3(2.63, 22, pos.z), Vector3(0.28, 6.0, 3.85), Color("#405d5d"))
	bathroom_trim(Vector3((2.70 + reach) * 0.5, 22.3, pos.z),
		Vector3(maxf(0.2, reach - 2.60), 0.65, 3.0), enamel)
	bathroom_trim(Vector3(2.81, 31.0, pos.z), Vector3(0.32, 13.4, 0.46), enamel)

# The return grille is flush on the existing floor beneath the optional updraft;
# horizontal matte slats and a short floor surround are not plunger targets.
func build_dryer_return_grille():
	var center := Vector3(20.25, FLOOR_HEIGHT + 0.033, -451.0)
	bathroom_trim(center, Vector3(9.2, 0.065, 17.3), Color("#415b5c"))
	bathroom_trim(center + Vector3(0, 0.055, 0), Vector3(7.55, 0.032, 15.65), Color("#1f3437"))
	for i in range(11):
		bathroom_trim(center + Vector3(0, 0.080, -7.0 + float(i) * 1.4),
			Vector3(7.50, 0.036, 0.49), Color("#739898"))
	for side in [-1, 1]:
		bathroom_trim(center + Vector3(side * 4.35, 0.104, 0), Vector3(0.23, 0.037, 16.75), Color("#e0c989"))
		bathroom_trim(center + Vector3(0, 0.104, side * 8.35), Vector3(8.74, 0.037, 0.23), Color("#e0c989"))


# Thin enamel bands read as signs mounted on the divider, not new catch faces.
# They are kept flush so the visible route and its collision still agree.
func bathroom_trim(pos: Vector3, bounds: Vector3, tint: Color) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = bounds
	var trim := part(self, pos, mesh, tint)
	trim.set_meta("solid_fixture", true) # Render only: no additional aim collider.
	trim.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return trim

func mark_fork_face(z: float):
	for side in [-1, 1]:
		var enamel := Color("#b1d4cc") if side == -1 else Color("#dc9c87")
		var inset := Color("#447773") if side == -1 else Color("#94594e")
		bathroom_trim(Vector3(side * 1.76, 16, z + 0.032), Vector3(0.97, 9.2, 0.064), inset)
		bathroom_trim(Vector3(side * 1.76, 16, z + 0.073), Vector3(0.44, 8.65, 0.035), enamel)
		bathroom_trim(Vector3(side * 2.523, 16, z - 7.0), Vector3(0.046, 1.25, 14.0), enamel)
		# Repeat the direction near the rider's eye at the divider nose.
		# Painted, flush and physically consistent with the existing wall.
		for level: float in [3.8,7.5,11.2]:
			var chevron_base := Vector3(side*1.28,level,z+0.044)
			for diagonal: float in [-1.0,1.0]:
				var slash := bathroom_trim(chevron_base + Vector3(0,diagonal*0.25,0),Vector3(1.10,0.16,0.052),enamel)
				slash.rotation.z = side*diagonal*-0.51

# Doors and partitions occupy only the new recess beyond the original 72 m hall.
func build_outer_stalls(side: int, z: float):
	var front := STALL_FRONT * side
	var divider_height := 1.9 * FIXTURE_SCALE
	var bay_width := 1.05 * FIXTURE_SCALE
	var door_width := 0.96 * FIXTURE_SCALE
	var paint := Color("#50787b")
	for i in range(4):
		var divider_z := z - bay_width * i
		box(Vector3(front + STALL_DEPTH * 0.5 * side, FLOOR_HEIGHT + divider_height * 0.5, divider_z),
			Vector3(STALL_DEPTH, divider_height, 0.035 * FIXTURE_SCALE), paint, "fixture")
		if i == 3: break
		var hinge := Vector3(front, FLOOR_HEIGHT + FIXTURE_SCALE, divider_z - (bay_width - door_width) * 0.5)
		var angle := -side * 0.9 if i == 1 else 0.0
		var door := box(hinge + Vector3(0, 0, -door_width * 0.5).rotated(Vector3.UP, angle),
			Vector3(0.035, 1.65, 0.96) * FIXTURE_SCALE, Color("#698e90"), "fixture")
		door.rotation.y = angle
		box(Vector3(-side * 0.028, 0, -0.38) * FIXTURE_SCALE,
			Vector3(0.024, 0.115, 0.04) * FIXTURE_SCALE, METAL, "", door)

func mount_fixture(scene: PackedScene, pos: Vector3, angles: Vector3, offset: Vector3) -> Node3D:
	var anchor := Node3D.new()
	add_child(anchor)
	anchor.position = pos
	anchor.add_to_group("course_anchors")
	var model := scene.instantiate() as Node3D
	anchor.add_child(model)
	model.position = offset
	model.rotation = angles
	var body := StaticBody3D.new()
	anchor.add_child(body)
	body.add_to_group("floor")
	for part_mesh: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		part_mesh.set_meta("solid_fixture", true)
		var collider := CollisionShape3D.new()
		collider.shape = part_mesh.mesh.create_trimesh_shape()
		body.add_child(collider)
		collider.global_transform = part_mesh.global_transform
	return anchor

func mark_first_beam(first_beam: Node3D):
	var mark := Label3D.new()
	first_beam.add_child(mark)
	mark.position = Vector3(0, -0.6, 0.55)
	mark.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	mark.set_meta(&"gameplay_sign", true)
	mark.text = "◎"
	mark.font_size = 64
	mark.outline_size = 10
	mark.pixel_size = 0.014

func build_finish():
	# Set the roll against a framed enamel field on the existing end wall.
	# This distinguishes the goal from the tiled hall without touching its catch volume.
	var rear_wall := -LENGTH - 11.5
	var field := Color("#345e64")
	var border := Color("#c7b78c")
	bathroom_trim(Vector3(0, 8.5, rear_wall + 0.034), Vector3(33, 26, 0.068), field)
	for x in [-16.5, 16.5]:
		bathroom_trim(Vector3(x, 8.5, rear_wall + 0.079), Vector3(1.45, 27.35, 0.039), border)
	for y in [-4.5, 21.5]:
		bathroom_trim(Vector3(0, y, rear_wall + 0.079), Vector3(31.55, 1.35, 0.039), border)
	bathroom_trim(Vector3(0, 20.32, rear_wall + 0.085), Vector3(31.55, 0.38, 0.043), Color("#88b5a9"))
	# Give the framed dispenser its own identity without putting another prop
	# into the roll's airspace. Everything is flush against the rear wall.
	for side in [-1, 1]:
		bathroom_trim(Vector3(side * 16.5, -10.4, rear_wall + 0.066),
			Vector3(1.45, 10.5, 0.11), Color("#657773"))
		bathroom_trim(Vector3(side * 15.17, 8.47, rear_wall + 0.112),
			Vector3(0.34, 19.3, 0.042), Color("#71958b"))
	bathroom_trim(Vector3(0, 16.80, rear_wall + 0.091), Vector3(23, 4.4, 0.052), Color("#233e42"))
	var plaque := Label3D.new()
	plaque.name = "PaperSupplyPlaque"
	add_child(plaque)
	plaque.position = Vector3(0, 16.82, rear_wall + 0.130)
	plaque.text = "PAPER SUPPLY"
	plaque.font = SwingTheme.display_font()
	plaque.font_size = 42
	plaque.outline_size = 0
	plaque.pixel_size = 0.068
	plaque.modulate = Color("#f3deb1")
	build_roll()
	roll.scale = Vector3.ONE*3
	var pad := box(Vector3(0,-0.09,goal.z),Vector3(29,0.2,21),GREY,"finish_pad") as MeshInstance3D
	var slate := StandardMaterial3D.new()
	slate.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	slate.albedo_color = Color("#485b70")
	pad.material_override = slate
	for pool in [true, false]:
		var quad := QuadMesh.new()
		quad.size = Vector2(23, 20) if pool else Vector2(13, 19)
		var glow := part(self, Vector3(0, 0.06 if pool else 9.56, goal.z), quad, IVORY)
		if pool: glow.rotation.x = -PI / 2
		glow.set_meta("solid_fixture", true) # Light has no plunger collision.
		glow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var aura := ShaderMaterial.new()
		aura.shader = preload("res://RollAura.gdshader")
		aura.set_shader_parameter("pool", pool)
		glow.material_override = aura


func build_ui():
	super.build_ui()
	var skin := SwingTheme.make_theme()
	var hud_layer := hud.get_parent()
	for control: Control in hud_layer.find_children("*", "Control", true, false):
		control.theme = skin
	var layer := hud.get_parent()
	layer.add_child(race_bar)
	race_bar.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	race_bar.offset_left = 16
	race_bar.offset_right = -116
	race_bar.offset_top = 36
	race_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var frame := SwingTheme.panel("hud")
	frame.content_margin_left = 10
	frame.content_margin_right = 10
	frame.content_margin_top = 5
	frame.content_margin_bottom = 5
	race_bar.add_theme_stylebox_override("panel", frame)
	var stack := VBoxContainer.new()
	stack.mouse_filter = Control.MOUSE_FILTER_IGNORE
	race_bar.add_child(stack)
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stack.add_child(row)
	for label in [race_time, race_speed, race_rating]:
		row.add_child(label)
		label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		SwingTheme.label(label, "stat")
		label.add_theme_font_size_override("font_size", 18)
		label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	race_rating.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	race_rating.modulate = HONEY
	stack.add_child(course_progress)
	course_progress.mouse_filter = Control.MOUSE_FILTER_IGNORE
	course_progress.max_value = LENGTH
	course_progress.show_percentage = false
	course_progress.custom_minimum_size.y = 4
	course_progress.add_theme_stylebox_override("background", menu_surface(Color("#354949"), 2))
	course_progress.add_theme_stylebox_override("fill", menu_surface(HONEY, 2))
	best_marker.color = Color.WHITE
	best_marker.mouse_filter = Control.MOUSE_FILTER_IGNORE
	best_marker.size = Vector2(3, 12)
	best_marker.position.y = -4
	course_progress.add_child(best_marker)
	layer.add_child(restart_button)
	SwingTheme.button(restart_button, "hud")
	restart_button.text = "Restart"
	restart_button.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	restart_button.offset_left = -108
	restart_button.offset_right = -16
	restart_button.offset_top = 36
	restart_button.offset_bottom = 88
	restart_button.pressed.connect(restart)
	restart_button.gui_input.connect(handle_menu_touch.bind(restart_button))
	layer.add_child(home_button)
	home_button.text = "Levels"
	SwingTheme.button(home_button, "hud")
	home_button.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	home_button.offset_left = 16
	home_button.offset_right = 108
	home_button.offset_top = -80
	home_button.offset_bottom = -28
	home_button.pressed.connect(open_levels)
	home_button.gui_input.connect(handle_menu_touch.bind(home_button))
	layer.add_child(instruction)
	SwingTheme.style_prompt(instruction, true)
	instruction.hide()
	get_viewport().size_changed.connect(_refresh_phone_hud_insets)
	_refresh_phone_hud_insets()

func _refresh_phone_hud_insets() -> void:
	var safe := PhoneSafeArea.vertical(get_viewport())
	# Existing geometry is preserved on a screen without cutouts.
	prompt_safe_top = maxf(0.0, safe.x + 10.0 - 36.0)
	var chip_top := maxf(0.0, safe.x + 10.0 - 36.0)
	race_bar.offset_top = 36.0 + chip_top
	restart_button.offset_top = 36.0 + chip_top
	restart_button.offset_bottom = 88.0 + chip_top
	var foot := maxf(0.0, safe.y + 8.0 - 28.0)
	home_button.offset_top = -80.0 - foot
	home_button.offset_bottom = -28.0 - foot

func ready_to_swing():
	menu.hide()
	super.ready_to_swing()
	title.modulate = Color.WHITE
	title.text = "Giant Public Bathroom"
	detail.text = "600 m   ·   ★★★ 25 s   ·   ★★ 35 s\nCoins  %d" % wallet
	if best_ms > 0: detail.text += "   ·   Best  %.2f s" % (best_ms / 1000.0)

func begin():
	if mode == "end":
		restart()
		return
	super.begin()
	if mode == "play" and level_key() == "level1" and learned == 0: lesson = ATTACH

func prepare_course_velocity(dt: float):
	super.prepare_course_velocity(dt)
	if is_instance_valid(dryer_lift):
		dryer_lift.before_move(self, dt)


func reset():
	if is_instance_valid(pearl_finish_effect): pearl_finish_effect.queue_free()
	pearl_finish_effect = null
	lesson = ""
	tutorial_grips = 0
	if is_instance_valid(spectators): spectators.reset_attempt()
	super.reset()
	if is_instance_valid(dryer_lift):
		dryer_lift.reset()
	first_bonus = false
	attempt_progress = 0.0
	race_seconds = 0.0
	daily_earned_this_run = 0
	course_coins_this_run = 0
	earned_stars = 0
	reward_saved = false

func stars_for_time(ms: int) -> int:
	if ms <= GOLD_MS: return 3
	if ms <= SILVER_MS: return 2
	return 1

func collect_roll():
	if roll_secured: return
	super.collect_roll()
	var ms := maxi(1, roundi(race_seconds * 1000))
	earned_stars = stars_for_time(ms)
	var previous_best := best_ms
	first_bonus = not cleared_courses.has(level_key())
	if first_bonus: pearls += 1
	best_ms = ms if best_ms == 0 else mini(best_ms, ms)
	# The day stamp and both wallets use the same atomic career save. Don't
	# claim a day if a damaged/saturated wallet cannot take the full bonus.
	var old_ledger := daily_ledger
	var capacity := mini(MAX_BANK - wallet, MAX_BANK - skin_earned_coins)
	course_coins_this_run = mini(PAYOUT[earned_stars], capacity)
	daily_earned_this_run = 0
	if course_is_unlocked(level_key()):
		var daily := daily_reward_quote()
		if daily.eligible and int(daily.coins) <= capacity - course_coins_this_run:
			daily_ledger = daily.state
			daily_earned_this_run = int(daily.coins)
	var grant := course_coins_this_run + daily_earned_this_run
	wallet += grant
	skin_earned_coins += grant
	reward_saved = save_career()
	if reward_saved:
		cleared_courses[level_key()] = true
		recorded_course_stars[level_key()] = maxi(earned_stars, int(recorded_course_stars.get(level_key(), 0)))
		if pearl_reward_enabled("royal_pearl"):
			pearl_finish_effect = PearlFinish.play(self)
	else:
		wallet -= grant
		skin_earned_coins -= grant
		daily_ledger = old_ledger
		daily_earned_this_run = 0
		course_coins_this_run = 0
		best_ms = previous_best
		if first_bonus: pearls -= 1
		first_bonus = false

func end_run(won: bool, reason: String):
	super.end_run(won, reason)
	if won and earned_stars > 0:
		panel.hide()
		menu.show_page("Victory")
	elif not won:
		if attempt_progress > best_attempt:
			best_attempt = attempt_progress
			if not save_career(): push_warning("Could not save best attempt")
		panel.hide()
		menu.show_page("Wipeout")

func restart():
	menu.hide()
	lesson=""
	gesture_pointer=-2
	reset()
	ready_to_swing()
	begin()

func remember(step: int):
	learned=step
	var saved:=ConfigFile.new()
	saved.set_value("controls","completed",step)
	if saved.save(PROGRESS)!=OK: push_warning("Could not save tutorial progress")
	lesson=""

func pointer_down(point: Vector2, id: int):
	var had_rope := attached
	super.pointer_down(point, id)
	if level_key() != "level1" or learned >= 2 or had_rope or not attached or held != id:
		return
	tutorial_grips += 1
	if learned == 0:
		lesson = DRAG
	elif tutorial_grips >= 2:
		lesson = STEER

func pointer_move(point: Vector2,id: int):
	# Always pass the input to the ordinary swing controls. The lesson just
	# observes the held finger to decide when to remove the pause.
	super.pointer_move(point, id)
	if not attached or id != held or lesson not in [DRAG, STEER]: return
	var delta := point - Vector2(touch_start, touch_height)
	var direction := absf(delta.y) if lesson == DRAG else absf(delta.x)
	var other := absf(delta.x) if lesson == DRAG else absf(delta.y)
	if direction >= LESSON_GESTURE and direction > other:
		remember(1 if lesson == DRAG else 2)

func pointer_up(id: int,canceled: bool):
	var left_rope_lesson := id == held and lesson == DRAG
	super.pointer_up(id, canceled)
	if left_rope_lesson:
		tutorial_grips = 0
		lesson = ATTACH

func uses_landing_goal() -> bool: return false

func ride_contact(body: Node3D, normal: Vector3) -> bool:
	if attached:
		if normal.y > 0.65 and body.is_in_group("floor"): return false
		player.velocity = player.velocity.slide(normal)
		return true
	if normal.y>0.65 or -player.velocity.dot(normal)>12: return false
	player.velocity=player.velocity.slide(normal)
	return true

func course_distance() -> float: return -player.position.z

func refresh_gameplay_prompts() -> void:
	# The same center line for lessons, trick feedback, and course notices.
	# Leave the rider and aiming lane clear; the prompt sits below the race controls.
	var in_run := mode == "play"
	var teaching := in_run and not lesson.is_empty()
	var active_feedback := aim_message_time > 0.0 or trick_remaining > 0.0 or trick_feedback > 0.0 or trick_window > 0.0
	var show_hud := (in_run and not teaching and (active_feedback or waiting_for_first_shot)) or mode in ["reveal", "crash", "landing"]
	var top := maxf(restart_button.get_global_rect().end.y, race_bar.get_global_rect().end.y) + 12.0 if in_run else 36.0 + prompt_safe_top
	SwingTheme.layout_prompt(hud, top, show_hud)
	SwingTheme.layout_prompt(instruction, get_viewport().get_visible_rect().size.y * 0.5, teaching, true)

func _physics_process(dt: float):
	home_button.visible = mode in ["ready","play"]
	race_bar.visible = mode == "play"
	restart_button.visible=mode=="play"
	instruction.text=lesson
	if mode == "play":
		if lesson == "" and not waiting_for_first_shot: race_seconds += dt
		var ms := roundi(race_seconds * 1000)
		var stars := stars_for_time(ms)
		race_time.text = "%d:%02d.%d" % [int(ms / 60000), int(ms / 1000) % 60, int(ms / 100) % 10]
		race_speed.text = "%d m/s" % roundi(player.velocity.length())
		race_rating.text = "★".repeat(stars) + "☆".repeat(3 - stars)
		attempt_progress = maxf(attempt_progress, clampf(course_distance(), 0.0, LENGTH))
		course_progress.value = course_distance()
		best_marker.visible = best_attempt > 0
		best_marker.position.x = clampf(course_progress.size.x * best_attempt / LENGTH - 1.5, 0, maxf(0, course_progress.size.x - 3))
	# Pause only simulation. The stock touch handlers stay live throughout.
	if mode == "play" and not lesson.is_empty(): return
	var before:=player.position
	super._physics_process(dt)
	if mode=="play" and crossed_free_swing_goal(before, player.position):
		collect_roll()
