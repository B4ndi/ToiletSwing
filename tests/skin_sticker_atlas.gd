extends SceneTree
## Cheap guard: every public wardrobe ID must keep a unique, nonempty sprite.
const STICKERS := preload("res://SkinStickerArt.gd")
const REWARD := preload("res://SkinReward.gd")
const SOURCE := "res://assets/menu/skin-stickers.png"

func _initialize() -> void:
	call_deferred("check")

func check() -> void:
	var records := REWARD.entries()
	var index_code: GDScript = load("res://SkinStickerIndex.gd")
	var seal: Variant = index_code.get_script_constant_map().get("ART_SOURCE_HASHES")
	if not seal is Dictionary or seal.size()!=4:
		push_error("Atlas lacks the four final art-source hashes; regenerate it before release.")
		quit(1)
		return
	for path: String in seal:
		if not FileAccess.file_exists(path) or FileAccess.get_sha256(path)!=String(seal[path]):
			push_error("Atlas artwork changed since the PNG was rendered: "+path)
			quit(1)
			return
	var image := Image.new()
	# Read source bytes here because this check also runs with the headless
	# renderer. The exported game uses the normal imported texture resource.
	var format_result := image.load_png_from_buffer(FileAccess.get_file_as_bytes(SOURCE))
	if format_result!=OK or image.is_empty() or STICKERS.CELLS.size()!=records.size():
		push_error("Missing atlas sprite(s): regenerate the native Sticker Book sprites before release.")
		quit(1)
		return
	var expected := Vector2i(
		STICKERS.COLUMNS*STICKERS.CELL,
		ceili(float(records.size())/STICKERS.COLUMNS)*STICKERS.CELL)
	if image.get_size()!=expected:
		push_error("Atlas and cell dimensions disagree: %s vs %s" % [image.get_size(),expected])
		quit(1)
		return
	var positions := {}
	var pictures := {}
	for item: Dictionary in records:
		var index: int = STICKERS.CELLS.get(item.id,-1)
		if index<0 or index>=records.size() or positions.has(index):
			push_error("Missing, invalid or duplicate atlas slot: "+String(item.id))
			quit(1)
			return
		positions[index] = item.id
		var xy := Vector2i(index%STICKERS.COLUMNS,floori(float(index)/STICKERS.COLUMNS))*STICKERS.CELL
		var image_region := image.get_region(Rect2i(xy,Vector2i.ONE*STICKERS.CELL))
		var ink := image_region.get_used_rect()
		if ink.size.x<20 or ink.size.y<20 or ink.position.x<4 or ink.position.y<4 or ink.end.x>STICKERS.CELL-4 or ink.end.y>STICKERS.CELL-4:
			push_error("Empty or clipped Sticker Book sprite: %s, %s" % [item.id,ink])
			quit(1)
			return
		var hash := HashingContext.new()
		hash.start(HashingContext.HASH_SHA256)
		hash.update(image_region.get_data())
		var pixels := hash.finish().hex_encode()
		if pictures.has(pixels):
			push_error("Two album stickers reuse the same picture: %s / %s" % [pictures[pixels],item.id])
			quit(1)
			return
		pictures[pixels] = item.id
	print("Sticker atlas: %d/%d skin IDs with separate, nonempty sprites." % [positions.size(),records.size()])
	quit(0)
