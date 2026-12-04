extends Control
## A non-interactive comic caption positioned from the rider's animated head.

const INK := Color("#102326")
const PAPER := Color("#fff4d5")
const EDGE_MARGIN := 19.0
const GAP := 20.0
const PAD := Vector2(13, 8)
var game: Node3D
var caption := Label.new()
var face := Rect2()
var tip := Vector2.ZERO

static func install(layer: CanvasLayer, owner_game: Node3D) -> void:
	var bubble := new()
	bubble.game = owner_game
	bubble.name = "ShitterSpeech"
	layer.add_child(bubble)

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(caption)
	caption.mouse_filter = Control.MOUSE_FILTER_IGNORE
	caption.add_theme_color_override("font_color", INK)
	caption.add_theme_font_size_override("font_size", 17)
	hide()

func _process(_delta: float) -> void:
	var dialogue := ""
	match game.mode:
		"search":
			dialogue = "PAPER…?" if game.clock < 0.95 else "OH NO. EMPTY."
		"pickup":
			if game.clock > 1.1:
				dialogue = "THE PLUNGER"
	var head: Node3D = game.silhouette.get("head")
	if dialogue.is_empty() or not is_instance_valid(head) or not head.is_visible_in_tree():
		hide()
		return
	var camera: Camera3D = game.camera
	var head_top := head.global_position + Vector3.UP * 0.30
	var view := get_viewport_rect()
	if not camera.current or camera.is_position_behind(head_top) or not camera.is_position_in_frustum(head_top):
		hide()
		return
	tip = camera.unproject_position(head_top)
	if caption.text != dialogue:
		caption.text = dialogue
		caption.reset_size()
	var box_size := caption.get_combined_minimum_size() + PAD * 2.0
	if view.size.x < box_size.x + EDGE_MARGIN * 2.0 or not view.has_point(tip):
		hide()
		return
	var left := clampf(tip.x - 0.55 * box_size.x, EDGE_MARGIN, view.end.x - EDGE_MARGIN - box_size.x)
	var top := tip.y - GAP - box_size.y
	if top < EDGE_MARGIN:
		top = tip.y + GAP
	if top + box_size.y > view.end.y - EDGE_MARGIN:
		hide()
		return
	face = Rect2(Vector2(left, top).round(), box_size.ceil())
	caption.position = face.position + PAD
	show()
	queue_redraw()

func _draw() -> void:
	if face.size == Vector2.ZERO:
		return
	var border := 2.0
	var below := face.position.y > tip.y
	var edge_y := face.position.y if below else face.end.y
	var seam := 1.0 if below else -1.0
	var center := clampf(tip.x + 8.0, face.position.x + 16.0, face.end.x - 16.0)
	var tail := PackedVector2Array([Vector2(center - 9.0, edge_y + seam), tip, Vector2(center + 9.0, edge_y + seam)])
	draw_rect(Rect2(face.position + Vector2(2, 3), face.size), Color(INK, 0.42))
	draw_colored_polygon(tail, PAPER)
	draw_polyline(tail, INK, border, true)
	draw_rect(face, PAPER)
	draw_rect(face.grow(-border * 0.5), INK, false, border)
	# Erase the seam so the stem reads as part of the paper, not a pointer icon.
	draw_line(Vector2(center - 7.0, edge_y), Vector2(center + 7.0, edge_y), PAPER, border + 1.0)
