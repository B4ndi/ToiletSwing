extends RefCounted
## Shared arcade UI styles. There are no layout, input, or scene dependencies.

# Sky, pool, cream concrete and coral canopy from the park.
const INK := Color("#173731")
const PETROL := Color("#16413d")
const PANEL := Color("#fff2d9")
const SKY := Color("#c6e4d9")
const TILE := Color("#e5f2e9")
const IVORY := Color("#fff8e9")
const MUTED := Color("#325950")
const HUD_MUTED := Color("#cde2d7")
const CORAL := Color("#ed9b82")
const GOLD := Color("#f7ce89")
const GROUT := Color("#6a9385")
const WHITE := Color("#fffaf1")
const LIGHT_EDGE := Color("#e0cdb0")
const PUNCH := Color("#b66f57")
const SELECTION := Color("#236858")
const SELECTION_EDGE := Color("#164b41")

const PROMPT_TEXT := Color("#fffaf1")
const PROMPT_BACKGROUND := Color("#183a35")
const PROMPT_PADDING := 14.0
static var _prompt_font: SystemFont
static var _display: SystemFont
static var _icons: Dictionary = {}

static func display_font() -> Font:
	if _display == null:
		_display = SystemFont.new()
		_display.font_names = PackedStringArray(["Helvetica Neue", "Arial", "DejaVu Sans"])
		_display.font_weight = 800
	return _display

static func style_prompt(control: Label, lesson := false) -> void:
	if _prompt_font == null:
		_prompt_font = SystemFont.new()
		_prompt_font.font_names = PackedStringArray(["Avenir Next", "Helvetica Neue", "DejaVu Sans"])
		_prompt_font.font_weight = 600
	control.add_theme_font_override("font", _prompt_font)
	control.add_theme_color_override("font_color", PROMPT_TEXT)
	control.add_theme_font_size_override("font_size", 20 if lesson else 18)
	control.add_theme_constant_override("outline_size", 0)
	var plate := _plate(PROMPT_BACKGROUND, Color("#72a395"), PROMPT_PADDING, 3)
	plate.content_margin_top = 8
	plate.content_margin_bottom = 8
	control.add_theme_stylebox_override("normal", plate)
	control.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	control.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	control.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	control.mouse_filter = Control.MOUSE_FILTER_IGNORE
	control.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)

static func layout_prompt(control: Label, top: float, active: bool, center_y := false) -> void:
	var copy := control.text.strip_edges()
	control.visible = active and not copy.is_empty()
	if not control.visible:
		return
	var width := control.get_viewport_rect().size.x
	var layout_key := [copy, width, top, center_y]
	if control.get_meta(&"prompt_layout", []) == layout_key:
		if center_y: control.position.y = top - control.size.y * 0.5
		return
	control.set_meta(&"prompt_layout", layout_key)
	var font := control.get_theme_font("font")
	var size := control.get_theme_font_size("font_size")
	var natural := font.get_multiline_string_size(copy, HORIZONTAL_ALIGNMENT_LEFT, -1, size)
	var card_width := ceilf(minf(natural.x + 2.0 * PROMPT_PADDING + 4.0, minf(394.0, width - 36.0)))
	# Set width and text height together; using a zero height first can
	# inherit the huge minimum from a label previously wrapped at 0 px.
	var wrapped := font.get_multiline_string_size(copy, HORIZONTAL_ALIGNMENT_CENTER,
		card_width - 2.0 * PROMPT_PADDING, size)
	var half := card_width * 0.5
	control.offset_left = -half
	control.offset_right = half
	var height := ceilf(wrapped.y + 18.0)
	var upper := top - height * 0.5 if center_y else top
	control.offset_top = upper
	control.offset_bottom = upper + height

static func icon(kind: String, light: bool = false) -> ImageTexture:
	var key := kind + (":light" if light else ":dark")
	if _icons.has(key):
		return _icons[key]
	var path := ""
	match kind:
		"levels": path = "M3 19h18M5 16v-4h4v-4h5V4h5v12"
		"skins": path = "M8 4 3 7l3 5 2-1v9h8v-9l2 1 3-5-5-3a4 4 0 0 1-8 0Z"
		"shop": path = "M5 8h14l1 12H4L5 8Zm4 2V6a3 3 0 0 1 6 0v4"
		"lock": path = "M6 10h12v10H6zM8 10V7a4 4 0 0 1 8 0v3m-4 4v2"
		"check": path = "m5 12 4 4 9-9"
		"play": path = "m9 5 10 7-10 7Z"
		"pearl": path = "m12 3 8 9-8 9-8-9Z"
		_: path = "M5 12h13m-6-6 6 6-6 6"
	var tint: String = (WHITE if light else INK).to_html(false)
	var svg := '<svg width="24" height="24" viewBox="0 0 24 24" xmlns="http://www.w3.org/2000/svg"><path d="%s" fill="none" stroke="#%s" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"/></svg>' % [path, tint]
	var pixels := Image.new()
	pixels.load_svg_from_string(svg)
	var texture := ImageTexture.create_from_image(pixels)
	_icons[key] = texture
	return texture

static func arrow_icon() -> ImageTexture:
	return icon("arrow")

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
		"success": return _plate(PETROL, Color("#addec9"), 14.0)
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
			fill = TILE
		"selected":
			fill = SELECTION
			edge = SELECTION_EDGE
		"locked":
			fill = Color("#dbe7db")
		"hud":
			fill = PETROL
	match state:
		"hover": fill = fill.lightened(0.08)
		"pressed", "hover_pressed":
			# Preserve coral/ink contrast on press.
			fill = fill.darkened(0.10)
		"disabled":
			fill = Color("#dbe7db")
			edge = GROUT
		"focus":
			var ring := _plate(Color.TRANSPARENT, PETROL, 12.0, 2)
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
		"selected", "hud": return WHITE
		"locked": return MUTED
		_: return INK

static func button(control: Button, variant: String = "default") -> void:
	for state in ["normal", "hover", "pressed", "hover_pressed", "disabled", "focus"]:
		control.add_theme_stylebox_override(state, _button_style(variant, state))
	for property in ["font_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color", "font_focus_color"]:
		control.add_theme_color_override(property, _button_color(variant))
	control.add_theme_color_override("font_disabled_color", MUTED)
	control.add_theme_color_override("icon_disabled_color", MUTED)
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
	theme.set_color("font_color", "Label", INK)
	theme.set_color("font_color", "RichTextLabel", INK)
	theme.set_color("default_color", "RichTextLabel", INK)
	theme.set_stylebox("panel", "Panel", panel())
	theme.set_stylebox("panel", "PanelContainer", panel())
	for state in ["normal", "hover", "pressed", "hover_pressed", "disabled", "focus"]:
		theme.set_stylebox(state, "Button", _button_style("default", state))
	for property in ["font_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color", "font_focus_color"]:
		theme.set_color(property, "Button", INK)
	theme.set_color("font_disabled_color", "Button", MUTED)
	theme.set_font_size("font_size", "Button", 17)
	theme.set_constant("separation", "VBoxContainer", 8)
	theme.set_constant("separation", "HBoxContainer", 8)
	theme.set_stylebox("scroll", "VScrollBar", _plate(TILE, TILE, 4.0, 2))
	theme.set_stylebox("grabber", "VScrollBar", _plate(GROUT, PETROL, 4.0, 2))
	theme.set_stylebox("grabber_highlight", "VScrollBar", _plate(MUTED, PETROL, 4.0, 2))
	theme.set_stylebox("grabber_pressed", "VScrollBar", _plate(IVORY, PETROL, 4.0, 2))
	return theme
