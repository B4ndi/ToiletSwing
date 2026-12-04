extends RefCounted
## Shared arcade UI styles. There are no layout, input, or scene dependencies.

const INK := Color("#080c19")
const PETROL := Color("#111526")
const PANEL := Color("#1a2036")
const TILE := Color("#303b59")
const IVORY := Color("#f6f8ff")
const MUTED := Color("#b6c3df")
const CORAL := Color("#d4ff67")
const GOLD := Color("#efc67c")
const GROUT := Color("#445071")
const WHITE := Color("#fafbff")
const LIGHT_EDGE := Color("#fcf2d7")
const PUNCH := Color("#b2db4b")
const SELECTION := Color("#354981")
const SELECTION_EDGE := Color("#a8beff")

static var _display: SystemFont
static var _arrow: ImageTexture

static func display_font() -> Font:
	if _display == null:
		_display = SystemFont.new()
		_display.font_names = PackedStringArray(["Helvetica Neue", "Arial", "DejaVu Sans"])
		_display.font_weight = 800
	return _display

static func arrow_icon() -> ImageTexture:
	if _arrow == null:
		var svg := '<svg width="20" height="20" viewBox="0 0 20 20" xmlns="http://www.w3.org/2000/svg"><path d="M4 10h11m-5-5 5 5-5 5" fill="none" stroke="#fafbff" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"/></svg>'
		var pixels := Image.new()
		pixels.load_svg_from_string(svg)
		_arrow = ImageTexture.create_from_image(pixels)
	return _arrow

static func _plate(fill: Color, edge: Color, inset: float, heavy: int = 4) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = edge
	style.set_border_width_all(1)
	style.border_width_bottom = maxi(1, heavy - 2)
	style.set_corner_radius_all(13)
	style.anti_aliasing = true
	style.content_margin_left = inset
	style.content_margin_right = inset
	style.content_margin_top = maxf(4.0, inset - 4.0)
	style.content_margin_bottom = maxf(4.0, inset - 4.0) + float(heavy - 2)
	return style

static func panel(variant: String = "plate") -> StyleBoxFlat:
	match variant:
		"hud": return _plate(Color(PETROL, 0.96), GROUT, 10.0, 3)
		"ivory": return _plate(IVORY, LIGHT_EDGE, 14.0)
		"warning": return _plate(PETROL, CORAL, 14.0)
		"success": return _plate(PETROL, SELECTION_EDGE, 14.0)
		"scrim": return _plate(Color(INK, 0.91), Color(INK, 0.0), 0.0, 2)
		_: return _plate(PANEL, GROUT, 14.0)

static func _button_style(variant: String, state: String) -> StyleBoxFlat:
	var fill := TILE
	var edge := GROUT
	match variant:
		"primary":
			fill = CORAL
			edge = PUNCH
		"quiet":
			fill = PETROL
		"selected":
			fill = SELECTION
			edge = SELECTION_EDGE
		"locked":
			fill = PETROL
	match state:
		"hover": fill = fill.lightened(0.08)
		"pressed", "hover_pressed":
			# Preserve coral/ink contrast on press.
			fill = fill.darkened(0.10)
		"disabled":
			fill = PETROL
			edge = GROUT.darkened(0.24)
		"focus":
			var ring := _plate(Color.TRANSPARENT, GOLD, 12.0, 2)
			ring.set_expand_margin_all(2.0)
			return ring
	var flat := _plate(fill, edge, 12.0)
	if state == "pressed" or state == "hover_pressed":
		# Shift the face by one pixel but keep minimum sizes stable across states.
		flat.content_margin_top += 1.0
		flat.content_margin_bottom -= 1.0
	return flat

static func _button_color(variant: String) -> Color:
	match variant:
		"primary": return INK
		"locked": return MUTED
		_: return WHITE

static func button(control: Button, variant: String = "default") -> void:
	for state in ["normal", "hover", "pressed", "hover_pressed", "disabled", "focus"]:
		control.add_theme_stylebox_override(state, _button_style(variant, state))
	for property in ["font_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color", "font_focus_color"]:
		control.add_theme_color_override(property, _button_color(variant))
	control.add_theme_color_override("font_disabled_color", MUTED)
	control.add_theme_font_size_override("font_size", 17)
	control.custom_minimum_size.y = maxf(control.custom_minimum_size.y, 48.0)

static func label(control: Label, variant: String = "body") -> void:
	var tint := IVORY
	var font_size := 16
	match variant:
		"title":
			tint = WHITE
			font_size = 28
		"eyebrow":
			tint = GOLD
			font_size = 13
		"muted":
			tint = MUTED
			font_size = 13
		"ink": tint = INK
		"accent": tint = CORAL
		"stat":
			tint = WHITE
			font_size = 20
	control.add_theme_font_size_override("font_size", font_size)
	control.add_theme_color_override("font_color", tint)

static func make_theme() -> Theme:
	var theme := Theme.new()
	theme.default_font_size = 16
	theme.set_color("font_color", "Label", IVORY)
	theme.set_color("font_color", "RichTextLabel", IVORY)
	theme.set_color("default_color", "RichTextLabel", IVORY)
	theme.set_stylebox("panel", "Panel", panel())
	theme.set_stylebox("panel", "PanelContainer", panel())
	for state in ["normal", "hover", "pressed", "hover_pressed", "disabled", "focus"]:
		theme.set_stylebox(state, "Button", _button_style("default", state))
	for property in ["font_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color", "font_focus_color"]:
		theme.set_color(property, "Button", WHITE)
	theme.set_color("font_disabled_color", "Button", MUTED)
	theme.set_font_size("font_size", "Button", 17)
	theme.set_constant("separation", "VBoxContainer", 8)
	theme.set_constant("separation", "HBoxContainer", 8)
	theme.set_stylebox("scroll", "VScrollBar", _plate(INK, INK, 4.0, 2))
	theme.set_stylebox("grabber", "VScrollBar", _plate(GROUT, PETROL, 4.0, 2))
	theme.set_stylebox("grabber_highlight", "VScrollBar", _plate(MUTED, PETROL, 4.0, 2))
	theme.set_stylebox("grabber_pressed", "VScrollBar", _plate(IVORY, PETROL, 4.0, 2))
	return theme
