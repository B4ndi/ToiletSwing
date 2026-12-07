extends RefCounted
## Vertical safe insets in the game's canvas units, not native device pixels.
## Desktop/headless is intentionally unchanged.
static func vertical(viewport: Viewport) -> Vector2:
	if not OS.get_name() in ["iOS", "Android"]:
		return Vector2.ZERO
	var native_size := DisplayServer.window_get_size()
	var safe := DisplayServer.get_display_safe_area()
	if native_size.y <= 0 or not safe.has_area():
		return Vector2.ZERO
	var window_y := DisplayServer.window_get_position().y
	# Some mobile display drivers report an unavailable window position.
	if absi(window_y) > native_size.y:
		window_y = 0
	return from_rect(native_size.y, viewport.get_visible_rect().size.y, window_y, safe)

static func from_rect(native_height: int, logical_height: float, window_y: int, safe: Rect2i) -> Vector2:
	if native_height <= 0 or logical_height <= 0.0 or not safe.has_area():
		return Vector2.ZERO
	var upper := safe.position.y - window_y
	var lower := safe.end.y - window_y
	if upper >= native_height or lower <= 0:
		return Vector2.ZERO
	var scale := logical_height / float(native_height)
	return Vector2(maxi(0, upper), maxi(0, native_height - lower)) * scale
