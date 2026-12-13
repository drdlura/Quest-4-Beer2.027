class_name UiSkin
## One place for every UI color and frame, so the art pass can reskin the HUD,
## dialogue box and inventory without touching their code.
##
## To reskin with art: drop PNGs into res://assets/ui/ and they are used instead of
## the drawn placeholders:
##   panel.png  9-slice frame for every window (corners of PANEL_MARGIN px)
##   bar.png    9-slice frame around the health and stamina bars
## Anything missing falls back to the flat gothic look below.

const INK := Color(0.06, 0.05, 0.07, 0.94)      # window background
const INK_DARK := Color(0.03, 0.02, 0.04, 0.96)
const FRAME := Color("8a7a5a")                  # tarnished brass
const FRAME_DARK := Color("4a3e2c")
const TITLE := Color("e0c070")                  # gilded headings
const TEXT := Color("e8dcc0")                   # parchment
const MUTED := Color("9a9080")
const SELECTED := Color("f0e0b0")
const BLOOD := Color("a8322e")                  # health
const STAMINA := Color("5f9a44")
const DRAIN := Color("e8d8a0")                  # recently lost portion of a bar
const PANEL_MARGIN := 6


static func _tex(name: String) -> Texture2D:
	var path := "res://assets/ui/%s.png" % name
	return load(path) if ResourceLoader.exists(path) else null


## The frame for any window.
static func panel_style() -> StyleBox:
	var tex := _tex("panel")
	if tex:
		var box := StyleBoxTexture.new()
		box.texture = tex
		box.set_texture_margin_all(PANEL_MARGIN)
		box.set_content_margin_all(PANEL_MARGIN + 2)
		return box
	var flat := StyleBoxFlat.new()
	flat.bg_color = INK
	flat.border_color = FRAME
	flat.set_border_width_all(1)
	flat.set_corner_radius_all(1)
	flat.set_content_margin_all(6)
	flat.shadow_color = Color(0, 0, 0, 0.5)
	flat.shadow_size = 2
	return flat


## Gothic corner studs on a drawn frame (skipped when panel.png exists).
static func draw_corners(ci: CanvasItem, rect: Rect2) -> void:
	if _tex("panel"):
		return
	for c in [rect.position, Vector2(rect.end.x - 3, rect.position.y),
			Vector2(rect.position.x, rect.end.y - 3), rect.end - Vector2(3, 3)]:
		ci.draw_rect(Rect2(c, Vector2(3, 3)), FRAME)
		ci.draw_rect(Rect2(c + Vector2(1, 1), Vector2(1, 1)), TITLE)


## A bar with a dark frame, an amber "drain" trail and a highlight line.
static func draw_bar(ci: CanvasItem, rect: Rect2, ratio: float, trail: float, color: Color) -> void:
	var tex := _tex("bar")
	if tex:
		ci.draw_texture_rect(tex, rect.grow(2), false)
	else:
		ci.draw_rect(rect.grow(2), FRAME_DARK)
		ci.draw_rect(rect.grow(1), INK_DARK)
	ratio = clampf(ratio, 0.0, 1.0)
	trail = clampf(trail, ratio, 1.0)
	if trail > ratio:
		ci.draw_rect(Rect2(rect.position + Vector2(rect.size.x * ratio, 0), Vector2(rect.size.x * (trail - ratio), rect.size.y)), DRAIN)
	ci.draw_rect(Rect2(rect.position, Vector2(rect.size.x * ratio, rect.size.y)), color)
	ci.draw_rect(Rect2(rect.position, Vector2(rect.size.x * ratio, 1)), color.lightened(0.35))
	if rect.size.y > 3:
		ci.draw_rect(Rect2(rect.position + Vector2(0, rect.size.y - 1), Vector2(rect.size.x * ratio, 1)), color.darkened(0.35))


## A heading label in the skin's style.
static func heading(text: String) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_color_override("font_color", TITLE)
	return l
