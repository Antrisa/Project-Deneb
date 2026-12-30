extends Control
# The ship screens' drawing surface (21 Nov 2026): one 768 x 432 page in the Terran field-datapad style, used by
# the battle (scripts/ship_battle.gd), the jump map (ship_map.gd), the event window (ship_event.gd) and the store
# (ship_store.gd). Zachary picked the Space UI pack's look for these screens; its parts (housing, panel liner,
# icons, fonts) are the datapad's own, in datapad/art, so the screens draw from those.
#
# It draws the way the datapad does (datapad/datapad.gd): the page is fitted to the window with whole-pixel steps
# where it can be (ui/pixel_grid.gd), and composed off-screen at the screen's own pixel size, so pixel art stays
# hard-edged and text is drawn sharp with a real font.
#
# A screen owns one of these, sets paint (called on every redraw to fill the page with the helpers below) and
# on_click (id, page position, mouse button), and calls redraw() each frame while it's open. Positions are page
# pixels: (0, 0) is the top-left of the 768 x 432 page. hit(id, rect) makes a clickable area; button() and
# solid_button() add their own.

const Art = preload("res://datapad/art.gd")
const PixelGrid = preload("res://ui/pixel_grid.gd")
const Gamepad = preload("res://scripts/gamepad.gd")

const DESIGN := Vector2(768, 432)
const INK := Color("373b36")
const MUTED := Color("595e55")
const RULE := Color("cbc7ba")
const OCHRE := Color("a45736")
const ORANGE := Color("ac5c36")
const IVORY := Color("fffdf7")
const SPACE := Color("10151f")
const SCOPE_TEXT := Color("bac9b0")
const HOSTILE_TEXT := Color("dec49b")
const PIP_ON := Color("6e9a76")
const PIP_OFF := Color("d6d1c4")
const PIP_RED := Color("c6403a")
const SHIELD := Color("6fb0c6")
# Depth and detail (8 Dec; Zachary: "make it all look pretty give it some detail and depth for the entire UI", then
# picked C with 45-degree details, docs/mockups/ui_depth_c_45.png): light from the top left; every panel, card and
# button sits on a soft shadow of warm purple-brown (never black, as the props' style has it); faces are lit a
# touch at the top; bars sit in recessed slots and glow a little when lit; the case is a bevelled casing with
# square screws, paper grain, a vent grille and a serial in its title row; big panels have a corner cut at 45.
const SHADE := Color(0.16, 0.1, 0.17)            # what shadows lean toward
const CASE := Color("c2643a")
const CASE_EDGE := Color("7e3f24")
const CASE_LIT := Color("da9471")
const CASE_DIM := Color("9d4f30")
const FACE_TOP := Color("f6f3eb")
const FACE_FOOT := Color("ebe7dc")
# The scope's own rows of text (the case is drawn from housing.png, 720 x 406, at 24, 13).
const STATUS_Y := 391

# Text: as datapad.gd, a real font at the screen's pixel size, measured with the bitmap fonts' advances.
# 23 Nov (Zachary: "some of the text looks low res"): the small "micro" capitals are a real font too now, a
# monospaced one (the bitmap's advance is 5 for every letter; cap height 7, baseline 9), so no text is a bitmap.
const TEXT_SIZE := {"label": 11.2, "body": 12.6, "strong": 14.0, "mid": 18.2, "title": 25.2, "clock": 21.0, "micro": 8.4}
const TEXT_BASE := {"label": 12, "body": 14, "strong": 15, "mid": 20, "title": 27, "clock": 20, "micro": 9}
const TEXT_BOLD := ["strong", "title", "clock"]

var paint: Callable = Callable()       # fills the page
var on_click: Callable = Callable()    # (id: String, at: Vector2, button: int); id is "" off the hit areas
var mouse := Vector2(-99, -99)          # the pointer, in page pixels
var hover_id := ""
var cmds: Array = []
var hits: Array = []                    # [id, Rect2]

# Fill mode (Zachary, 22 Nov: "we need all the space we can get"): the page grows to fill the window at a whole
# number of screen pixels per page pixel, instead of a 768 x 432 page with bars round it. page is its size then.
var fill := false
const PAINTED_W := 1200.0               # a backdrop this wide or wider is painted, not pixel art (backdrop_xf)
var page := DESIGN
var _off := Vector2.ZERO                # shift(): everything drawn and every hit area moves by this

var _layout := Transform2D.IDENTITY
var _bounds := Rect2i(0, 0, 768, 432)
var _px := 1.0
var _target := SubViewport.new()
var _raster := Node2D.new()
var _font: Font
var _font_bold: Font
var _font_mono: Font
var _scopes := {}
var _stars: Texture2D
var _grain: Texture2D


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_target.disable_3d = true
	_target.transparent_bg = true
	_target.gui_disable_input = true
	_target.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_NEAREST
	_target.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(_target)
	_target.add_child(_raster)
	_raster.draw.connect(_paint_native)
	_font = ThemeDB.fallback_font
	var bold := FontVariation.new()
	bold.base_font = _font
	bold.variation_embolden = 0.6
	_font_bold = bold
	var mono := SystemFont.new()
	mono.font_names = PackedStringArray(["Consolas", "DejaVu Sans Mono", "Menlo", "Liberation Mono", "Courier New", "monospace"])
	mono.font_weight = 600
	_font_mono = mono
	var composite := CanvasItemMaterial.new()
	composite.blend_mode = CanvasItemMaterial.BLEND_MODE_PREMULT_ALPHA
	material = composite
	_stars = _star_texture()


# Screen pixels per page pixel.
func px() -> float:
	return _px


func redraw() -> void:
	if not is_node_ready() or not is_inside_tree():
		return
	if fill:
		var device := PixelGrid.to_pixels(self)
		var available := size * device.get_scale().abs()
		var fit := minf(available.x / DESIGN.x, available.y / DESIGN.y)
		# 23 Nov (Zachary: "the ui window itself is not taking up the whole screen"): scale the page by the exact
		# fit, so the designed 768 x 432 layout fills the window (2.5x at 1080p, 3.33x at 1440p) instead of
		# sitting in the middle of a bigger page at a whole-number step. Text is drawn at screen resolution, and
		# ship pictures still get whole screen pixels per art pixel (fit_scale), so both stay sharp.
		var step := maxf(fit, 0.01)
		page = (available / step).floor()
		var start := (device.origin + (available - page * step) * 0.5).round()
		_layout = device.affine_inverse() * Transform2D(0.0, Vector2.ONE * step, 0.0, start)
	else:
		page = DESIGN
		_layout = PixelGrid.layout(self)
	var extent := _layout.affine_inverse() * Rect2(Vector2.ZERO, size)
	var first := Vector2i(extent.position.floor())
	var last := Vector2i(extent.end.ceil())
	_bounds = Rect2i(first, (last - first).max(Vector2i.ONE))
	# A small window can fit the page at 5/6 scale. Rasterize its text
	# there, without a second nearest-neighbour reduction that drops strokes.
	_px = (get_viewport_transform() * get_global_transform() * _layout).get_scale().x
	if _px <= 0.0:
		_px = 1.0
	var native := Vector2i((Vector2(_bounds.size) * _px).ceil())
	if _target.size != native:
		_target.size = native
	_raster.scale = Vector2(_px, _px)
	_raster.position = -Vector2(_bounds.position) * _px
	cmds.clear()
	hits.clear()
	_off = Vector2.ZERO
	if paint.is_valid():
		paint.call()
	_raster.queue_redraw()
	_target.render_target_update_mode = SubViewport.UPDATE_ONCE
	queue_redraw()


func _draw() -> void:
	if not is_instance_valid(_target) or not _target.is_inside_tree():
		return
	draw_set_transform_matrix(_layout)
	draw_texture_rect(_target.get_texture(), Rect2(_bounds), false)


func _gui_input(event: InputEvent) -> void:
	var mouse_event := event as InputEventMouse
	if mouse_event == null:
		return
	mouse = _layout.affine_inverse() * mouse_event.position
	hover_id = hit_at(mouse)
	var press := event as InputEventMouseButton
	if press != null and press.pressed:
		accept_event()
		if on_click.is_valid():
			on_click.call(hover_id, mouse, press.button_index)


# A point in this control's own space (the screen's 640 x 360) as a page position: lets a screen pin page drawing
# to something in the world (scripts/hotel_builder.gd's room boxes).
func page_from_local(p: Vector2) -> Vector2:
	return _layout.affine_inverse() * p


func hit_at(p: Vector2) -> String:
	for j in range(hits.size() - 1, -1, -1):
		if (hits[j][1] as Rect2).has_point(p):
			return str(hits[j][0])
	return ""


func hit(id: String, r: Rect2) -> void:
	hits.append([id, Rect2(r.position + _off, r.size)])


func hovering(r: Rect2) -> bool:
	return Rect2(r.position + _off, r.size).has_point(mouse)


# In fill mode the status line and the button at its right end sit along the bottom of the page: shift() by these
# before drawing them as designed (status() at x 61, a button at x 625..707, y 388).
func bottom_left() -> Vector2:
	return Vector2(12.0 - 53.0, page.y - 418.0)


func bottom_right() -> Vector2:
	return Vector2(page.x - 14.0 - 707.0, page.y - 418.0)


# Move everything drawn after this (and its hit areas) by o page pixels, until the next shift(); shift(Vector2.ZERO)
# puts it back. Lets a screen lay out a block of its page as designed and then place the block anywhere.
func shift(o: Vector2) -> void:
	_off = o


# Snap a page position to the screen's pixel grid, so pixel art drawn there lines up with screen pixels.
func snap(p: Vector2) -> Vector2:
	return (p * _px).round() / _px


# The biggest scale at which a picture of this size fits the area, keeping each art pixel a whole number of screen
# pixels (2x, 1.5x at a 2x screen, and so on). Only a picture too big for one screen pixel per art pixel gets a
# fractional shrink. most: the largest scale wanted (0 for no limit). step: the screen pixels per art pixel go up
# in steps of this (1: whole pixels; 0.25 lets a picture that would just miss 2x be drawn at 1.75x, a little
# uneven but much bigger than 1x).
func fit_scale(picture: Vector2, area: Vector2, most: float = 0.0, step: float = 1.0) -> float:
	if picture.x <= 0.0 or picture.y <= 0.0:
		return 1.0
	var fit: float = minf(area.x / picture.x, area.y / picture.y)
	if most > 0.0:
		fit = minf(fit, most)
	if fit * _px >= 1.0:
		return floorf(fit * _px / step + 0.0001) * step / _px
	return fit


# A picture fitted into an area and centred there: picture pixels -> page pixels.
func fit_into(picture: Vector2, area: Rect2, margin: float = 0.0, most: float = 0.0, step: float = 1.0) -> Transform2D:
	var s: float = fit_scale(picture, area.size - Vector2(margin, margin) * 2.0, most, step)
	var top_left: Vector2 = snap(area.position + (area.size - picture * s) / 2.0)
	return Transform2D(0.0, Vector2(s, s), 0.0, top_left)


# ---------------------------------------------------------------- drawing commands

func rect(r: Rect2, col: Color) -> void:
	if r.size.x > 0.0 and r.size.y > 0.0:
		cmds.append(["r", Rect2(r.position + _off, r.size), col])


func outline(r: Rect2, col: Color, thick: float = 1.0) -> void:
	rect(Rect2(r.position, Vector2(r.size.x, thick)), col)
	rect(Rect2(r.position + Vector2(0, r.size.y - thick), Vector2(r.size.x, thick)), col)
	rect(Rect2(r.position, Vector2(thick, r.size.y)), col)
	rect(Rect2(r.position + Vector2(r.size.x - thick, 0), Vector2(thick, r.size.y)), col)


func line(a: Vector2, b: Vector2, col: Color, thick: float = 1.0) -> void:
	cmds.append(["l", a + _off, b + _off, col, thick])


func circle(c: Vector2, radius: float, col: Color) -> void:
	cmds.append(["c", c + _off, radius, col])


func ring(c: Vector2, radius: float, col: Color, thick: float = 1.0) -> void:
	cmds.append(["a", c + _off, radius, col, thick])


func ellipse(c: Vector2, radii: Vector2, col: Color, thick: float = 1.0) -> void:
	cmds.append(["e", c + _off, radii, col, thick])


func polygon(points: PackedVector2Array, col: Color) -> void:
	if points.size() >= 3:
		cmds.append(["p", _moved(points), col])


func polyline(points: PackedVector2Array, col: Color, thick: float = 1.0) -> void:
	if points.size() >= 2:
		cmds.append(["pl", _moved(points), col, thick])


func _moved(points: PackedVector2Array) -> PackedVector2Array:
	if _off == Vector2.ZERO:
		return points
	var out := PackedVector2Array()
	for v in points:
		out.append(v + _off)
	return out


# A texture, or part of one (src), drawn into a page rectangle.
func texture(tex: Texture2D, dest: Rect2, src: Rect2 = Rect2(), col: Color = Color.WHITE) -> void:
	if tex != null:
		cmds.append(["tx", tex, Rect2(dest.position + _off, dest.size), src, col])


# A picture drawn through a transform (picture pixels -> page), so it can turn and flip: pieces of a ship breaking
# up. src: the part of the picture (all of it when empty).
func texture_xf(tex: Texture2D, xf: Transform2D, src: Rect2 = Rect2(), col: Color = Color.WHITE) -> void:
	if tex != null:
		cmds.append(["txx", tex, Transform2D(0.0, _off) * xf, src if src.size != Vector2.ZERO else Rect2(Vector2.ZERO, tex.get_size()), col])


# One of the datapad's own pictures (datapad/art), tinted.
func img(id: String, r: Rect2, col: Color = Color.WHITE) -> void:
	if Art.TEXTURES.has(id):
		texture(Art.TEXTURES[id], r, Rect2(), col)


func text(x: float, y: float, s: String, font: String = "label", col: Color = INK) -> void:
	cmds.append(["t", x + _off.x, y + _off.y, s, font, col])


func text_right(right: float, y: float, s: String, font: String = "label", col: Color = INK) -> void:
	text(right - width(s, font), y, s, font, col)


func text_center(center_x: float, y: float, s: String, font: String = "label", col: Color = INK) -> void:
	text(roundf(center_x - width(s, font) / 2.0), y, s, font, col)


# As much of s as fits in w pixels.
func text_fit(x: float, y: float, w: float, s: String, font: String = "micro", col: Color = INK) -> void:
	var out: String = Gamepad.say(s)
	while out.length() > 0 and width(out, font) > w:
		out = out.left(out.length() - 1)
	if out != "":
		text(x, y, out, font, col)


func width(s: String, font: String = "label") -> int:
	var f: Dictionary = Art.FONTS[font]
	var total := 0
	for i in s.length():
		total += int(f.advance[clampi(s.unicode_at(i) - 32, 0, 94)])
	return total


func font_height(font: String) -> int:
	return int(Art.FONTS[font].ch)


func wrap_lines(s: String, w: float, font: String = "label") -> Array:
	var lines: Array = []
	for para in s.split("\n"):
		var ln := ""
		for word in para.split(" ", false):
			if ln != "" and width(ln + " " + word, font) > w:
				lines.append(ln)
				ln = word
			else:
				ln = word if ln == "" else ln + " " + word
		lines.append(ln)
	return lines


# Wrapped text; returns the y below the last line.
func wrap_text(x: float, y: float, w: float, s: String, font: String = "label", col: Color = INK, gap: float = 17.0) -> float:
	for ln in wrap_lines(s, w, font):
		text(x, y, ln, font, col)
		y += gap
	return y


# ---------------------------------------------------------------- the datapad's parts

# The dark of space behind the case, the case itself, and its title row: TERRAN | FIELD DATAPAD ... tag.
func case(tag: String, tag_color: Color = Color("62816e")) -> void:
	rect(Rect2(_bounds), SPACE)
	texture(_stars, Rect2(Vector2.ZERO, DESIGN))
	img("housing_shadow", Rect2(27, 17, 720, 406))
	img("housing", Rect2(24, 13, 720, 406))
	img("i_mark", Rect2(50, 26, 19, 19), OCHRE)
	text(75, 25, "TERRAN", "strong", INK)
	rect(Rect2(140, 31, 1, 12), Color("9d927c"))
	text(148, 30, "FIELD DATAPAD", "micro", MUTED)
	if tag != "":
		rect(Rect2(602, 35, 4, 4), tag_color)
		text(612, 30, tag.to_upper(), "micro", INK)


# The case in fill mode: the same paper and rim as the datapad housing, drawn to fit the whole page, with the title
# row (TERRAN | FIELD DATAPAD ... tag) along its top. 8 Dec: a bevelled casing (dark outside, lit along its top and
# left, shaded along its bottom and right), the paper face lit from the top with a fine grain, square screws in
# its corners, the mark on a little badge plate, the words engraved, a vent grille and a serial after them.
func case_fill(tag: String, tag_color: Color = Color("62816e")) -> void:
	rect(Rect2(_bounds), SPACE)
	# flush with the edges of the window (Zachary, 24 Nov: "the UI border needs to expand ... to fit flush with the
	# edges of the screen"); the orange rim is the window's edge
	var r := Rect2(Vector2(_bounds.position), Vector2(_bounds.size))
	rect(r, CASE_EDGE)
	rect(r.grow(-1.0), CASE)
	rect(Rect2(r.position + Vector2(1, 1), Vector2(r.size.x - 2, 1)), CASE_LIT)
	rect(Rect2(r.position + Vector2(1, 1), Vector2(1, r.size.y - 2)), CASE.lerp(CASE_LIT, 0.6))
	rect(Rect2(r.position + Vector2(1, r.size.y - 2), Vector2(r.size.x - 2, 1)), CASE_DIM)
	rect(Rect2(r.position + Vector2(r.size.x - 2, 1), Vector2(1, r.size.y - 2)), CASE_DIM)
	var face := r.grow(-3.0)
	for i in range(8):
		rect(Rect2(face.position.x, face.position.y + i * face.size.y / 8.0, face.size.x, face.size.y / 8.0 + 0.5),
				FACE_TOP.lerp(FACE_FOOT, i / 7.0))
	_paint_grain(face)
	outline(face, Color(0.59, 0.33, 0.2, 0.55))                 # the paper's edge, tucked under the rim
	rect(Rect2(face.position + Vector2(1, 1), Vector2(face.size.x - 2, 1)), Color(1, 1, 1, 0.47))
	outline(r.grow(-6.0), Color("d6cebe"))
	rect(Rect2(r.position + Vector2(7, 7), Vector2(r.size.x - 14, 1)), IVORY)
	for at in [face.position + Vector2(1.5, 1.5), Vector2(face.end.x - 8.5, face.position.y + 1.5),
			Vector2(face.position.x + 1.5, face.end.y - 8.5), face.end - Vector2(8.5, 8.5)]:
		screw(at)
	# the mark on its badge plate; the words engraved (a light line a fraction under each)
	rect(Rect2(12, 7, 19, 19), Color(0.59, 0.33, 0.2, 0.24))
	rect(Rect2(13, 8, 17, 17), Color("e8d8c4"))
	outline(Rect2(13, 8, 17, 17), Color("bc9678"))
	rect(Rect2(14, 9, 15, 1), Color("fff6ea"))
	img("i_mark", Rect2(14, 9, 15, 15), OCHRE)
	text(34, 8.4, "TERRAN", "strong", Color(1, 1, 1, 0.9))
	text(34, 8, "TERRAN", "strong", INK)
	rect(Rect2(99, 13, 1, 12), Color("aaa08c"))
	rect(Rect2(100, 13, 1, 12), IVORY)
	text(107, 12.3, "FIELD DATAPAD", "micro", Color(1, 1, 1, 0.9))
	text(107, 12, "FIELD DATAPAD", "micro", MUTED)
	# a vent grille, and the case's serial
	for k in range(9):
		var vx: float = 186.0 + k * 5.0
		rect(Rect2(vx, 13, 2, 11), Color("968c7c"))
		rect(Rect2(vx, 13, 2, 1), Color("6e6458"))
		rect(Rect2(vx + 2, 13, 1, 11), IVORY)
	text(236, 12.3, "TFD-07", "micro", Color(1, 1, 1, 0.9))
	text(236, 12, "TFD-07", "micro", Color("aca494"))
	if tag != "":
		var w: float = width(tag.to_upper(), "micro")
		led(Rect2(page.x - 23 - w, 16, 5, 5), tag_color)
		text(page.x - 14 - w, 12, tag.to_upper(), "micro", INK)


# The face's fine grain: a small noise picture laid over it in tiles (white flecks and a few warm dark ones).
func _paint_grain(face: Rect2) -> void:
	if _grain == null:
		var image := Image.create_empty(256, 256, false, Image.FORMAT_RGBA8)
		var rng := RandomNumberGenerator.new()
		rng.seed = 7
		for i in range(3400):
			var white: bool = rng.randf() < 0.62
			image.set_pixel(rng.randi_range(0, 255), rng.randi_range(0, 255),
					Color(1, 1, 1, 0.16) if white else Color(0.47, 0.38, 0.31, 0.09))
		_grain = ImageTexture.create_from_image(image)
	var tile := 128.0                                            # (two texels to a page pixel)
	var y: float = face.position.y
	while y < face.end.y:
		var x: float = face.position.x
		var h: float = minf(tile, face.end.y - y)
		while x < face.end.x:
			var w: float = minf(tile, face.end.x - x)
			texture(_grain, Rect2(x, y, w, h), Rect2(0, 0, w * 2.0, h * 2.0))
			x += tile
		y += tile


# A square screw head (no circles): a lit plate, its edges shaded bottom and right, a slot across it.
func screw(at: Vector2, side: float = 7.0) -> void:
	rect(Rect2(at + Vector2(1, 1), Vector2(side, side)), Color(SHADE, 0.27))
	rect(Rect2(at, Vector2(side, side)), Color("b2a898"))
	rect(Rect2(at, Vector2(side, 1)), Color("e8e2d4"))
	rect(Rect2(at, Vector2(1, side)), Color("ded8ca"))
	rect(Rect2(at + Vector2(0, side - 1), Vector2(side, 1)), Color("786c60"))
	rect(Rect2(at + Vector2(side - 1, 0), Vector2(1, side)), Color("84786c"))
	line(at + Vector2(1.5, side - 1.5), at + Vector2(side - 1.5, 1.5), Color("5c5248"), 0.8)


# A raised paper frame (the panels, cards and buttons are all built on this). 8 Dec: on a soft shadow, its face lit
# a touch at the top. flat: no shadow (a greyed button).
func frame(r: Rect2, fill: Color, rim: Color = Color("b5ac9e"), hi: Color = Color("fffdf5"), edge: Color = Color("dad4c7"),
		flat: bool = false) -> void:
	if not flat:
		shadow(r)
	_face(r, fill)
	outline(r, rim)
	rect(Rect2(r.position + Vector2(1, 1), Vector2(r.size.x - 2, 1)), hi)
	rect(Rect2(r.position + Vector2(1, 1), Vector2(1, r.size.y - 3)), hi)
	rect(Rect2(r.position + Vector2(2, r.size.y - 2), Vector2(r.size.x - 3, 1)), edge)
	rect(Rect2(r.position + Vector2(r.size.x - 2, 2), Vector2(1, r.size.y - 4)), edge)


# The soft shadow under something raised: a little below and to the right, warm purple-brown.
func shadow(r: Rect2) -> void:
	rect(Rect2(r.position + Vector2(1, 2), r.size), Color(SHADE, 0.15))
	rect(Rect2(r.position + Vector2(2, 3), r.size - Vector2(1, 1)), Color(SHADE, 0.07))


func _face(r: Rect2, fill: Color) -> void:
	var bands: int = 4 if r.size.y > 20.0 else 2
	for i in range(bands):
		rect(Rect2(r.position.x, r.position.y + i * r.size.y / bands, r.size.x, r.size.y / bands + 0.5),
				lit(fill, 0.25).lerp(shade(fill, 0.06), i / float(bands - 1)))


func lit(c: Color, k: float) -> Color:
	return Color(c.lerp(Color.WHITE, k), c.a)


func shade(c: Color, k: float) -> Color:
	return Color(c.lerp(SHADE, k), c.a)


# A frame with its top-right corner cut off at 45 degrees (the big panels, the ship cards). marks: the big panels'
# details, a groove inside the cut and corner marks at the bottom.
func frame_cut(r: Rect2, fill: Color, cut: float, rim: Color = Color("bdb4a5"), marks: bool = false) -> void:
	var shape := PackedVector2Array([r.position, Vector2(r.end.x - cut, r.position.y), Vector2(r.end.x, r.position.y + cut),
			r.end, Vector2(r.position.x, r.end.y)])
	var lowered := PackedVector2Array()
	for v in shape:
		lowered.append(v + Vector2(1, 2))
	polygon(lowered, Color(SHADE, 0.15))
	for i in range(4):
		var band := Rect2(r.position.x, r.position.y + i * r.size.y / 4.0, r.size.x, r.size.y / 4.0 + 0.5)
		for piece in Geometry2D.intersect_polygons(_box(band), shape):
			polygon(piece, lit(fill, 0.25).lerp(shade(fill, 0.06), i / 3.0))
	var rimc := rim.darkened(0.12)
	rect(Rect2(r.position, Vector2(r.size.x - cut, 1)), rimc)
	rect(Rect2(r.position.x, r.end.y - 1, r.size.x, 1), rimc)
	rect(Rect2(r.position, Vector2(1, r.size.y)), rimc)
	rect(Rect2(r.end.x - 1, r.position.y + cut, 1, r.size.y - cut), rimc)
	line(Vector2(r.end.x - cut, r.position.y + 0.5), Vector2(r.end.x - 0.5, r.position.y + cut), rimc, 1.0)
	rect(Rect2(r.position + Vector2(1, 1), Vector2(r.size.x - cut - 1, 1)), Color("fffffc"))
	rect(Rect2(r.position + Vector2(1, 1), Vector2(1, r.size.y - 2)), IVORY)
	line(Vector2(r.end.x - cut + 0.5, r.position.y + 1.5), Vector2(r.end.x - 1.5, r.position.y + cut - 0.5), IVORY, 0.6)
	rect(Rect2(r.position.x + 1, r.end.y - 2, r.size.x - 2, 1), shade(fill, 0.14))
	rect(Rect2(r.end.x - 2, r.position.y + cut, 1, r.size.y - cut - 1), shade(fill, 0.1))
	if marks:
		var m := shade(fill, 0.22)
		rect(Rect2(r.position.x + 2, r.end.y - 3, 6, 1), m)
		rect(Rect2(r.position.x + 2, r.end.y - 8, 1, 6), m)
		rect(Rect2(r.end.x - 8, r.end.y - 3, 6, 1), m)
		rect(Rect2(r.end.x - 3, r.end.y - 8, 1, 6), m)
		line(Vector2(r.end.x - cut - 5, r.position.y + 3), Vector2(r.end.x - 3, r.position.y + cut + 5), m, 0.5)


func _box(r: Rect2) -> PackedVector2Array:
	return PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)])


# A heading on a small plate with its right end cut at 45 degrees, lit along the top, shaded underneath (the
# panels' REACTOR / WEAPONS / DRONES, a window's TARGET). Returns its width along the top.
func heading_tab(at: Vector2, words: String, col: Color = OCHRE) -> float:
	var w: float = width(words, "micro") + 18.0
	var pts := PackedVector2Array([at, at + Vector2(w, 0), at + Vector2(w - 10, 10), at + Vector2(0, 10)])
	var lowered := PackedVector2Array()
	for v in pts:
		lowered.append(v + Vector2(0.8, 1.2))
	polygon(lowered, Color(0.24, 0.12, 0.08, 0.24))
	polygon(pts, col)
	rect(Rect2(at, Vector2(w - 0.5, 0.6)), lit(col, 0.3))
	rect(Rect2(at + Vector2(0, 9.4), Vector2(w - 10, 0.6)), shade(col, 0.3))
	text(at.x + 5, at.y + 0.4, words, "micro", shade(col, 0.55))
	text(at.x + 5, at.y, words, "micro", Color("faf5ec"))
	return w


# What goes with a heading (free power, parts, missiles), on a quiet tab slanted the same way, nested against the
# heading's cut end. Returns its width along the top.
func extra_tab(heading_at: Vector2, heading_w: float, words: String, col: Color = MUTED) -> float:
	var x: float = heading_at.x + heading_w - 10.0 + 3.0
	var y: float = heading_at.y
	var w: float = width(words, "micro") + 22.0
	polygon(PackedVector2Array([Vector2(x + 10, y), Vector2(x + w, y), Vector2(x + w - 10, y + 10), Vector2(x, y + 10)]), Color("ded8ca"))
	rect(Rect2(x + 10, y, w - 10.5, 0.5), Color("f0ece2"))
	text(x + 13, y, words, "micro", col)
	return w


# A recessed slot (under a bar, a pip, a number): shade along its top and left, light along its bottom and right.
func well(r: Rect2, fill: Color = PIP_OFF) -> void:
	rect(r, shade(fill, 0.08))
	rect(Rect2(r.position, Vector2(r.size.x, 1)), shade(fill, 0.3))
	rect(Rect2(r.position, Vector2(1, r.size.y)), shade(fill, 0.22))
	rect(Rect2(r.position.x, r.end.y, r.size.x + 1, 1), Color(1, 1, 0.97, 0.9))
	rect(Rect2(r.end.x, r.position.y, 1, r.size.y + 1), Color(1, 1, 0.97, 0.9))


# A lit bar or pip: a faint glow round it, a highlight along its top, shade along its bottom.
func led(r: Rect2, col: Color, rim: Color = Color("4d5a4e")) -> void:
	rect(r.grow(1.0), Color(lit(col, 0.2), 0.24))
	rect(r, col)
	outline(r, rim.darkened(0.15))
	if r.size.x > 2.0 and r.size.y > 2.0:
		rect(Rect2(r.position + Vector2(1, 1), Vector2(r.size.x - 2, maxf(1.0, (r.size.y - 2.0) * 0.35))), lit(col, 0.45))
		rect(Rect2(r.position.x + 1, r.end.y - 1.5, r.size.x - 2, 0.5), shade(col, 0.25))


# Stripes at 45 degrees across a box (warning stripes: a and b alternating; step apart, band wide).
func stripes(r: Rect2, a: Color, b: Color, step: float = 6.0, band: float = 3.0) -> void:
	rect(r, a)
	var box := _box(r)
	var x: float = r.position.x - r.size.y
	while x < r.end.x:
		var stripe := PackedVector2Array([Vector2(x + r.size.y, r.position.y), Vector2(x + r.size.y + band, r.position.y),
				Vector2(x + band, r.end.y), Vector2(x, r.end.y)])
		for piece in Geometry2D.intersect_polygons(stripe, box):
			polygon(piece, b)
		x += step


# A box hatched at 45 degrees (an empty slot).
func hatch(r: Rect2, col: Color, step: float = 6.0) -> void:
	var box := _box(r)
	var x: float = r.position.x - r.size.y
	while x < r.end.x:
		var stripe := PackedVector2Array([Vector2(x + r.size.y, r.position.y), Vector2(x + r.size.y + 1.2, r.position.y),
				Vector2(x + 1.2, r.end.y), Vector2(x, r.end.y)])
		for piece in Geometry2D.intersect_polygons(stripe, box):
			polygon(piece, col)
		x += step


# A window cut into the case (the space view): it sits in a dark recessed bezel, shadow falling inward from its
# top and left, its corners cut at 45 with a lit line along each cut, corner brackets, and a ruler's ticks under it.
func bezel(r: Rect2) -> void:
	for i in range(6):
		var a: float = (120.0 - i * 20.0) / 255.0
		rect(Rect2(r.position.x, r.position.y + i, r.size.x, 1), Color(0.03, 0.04, 0.06, a))
		rect(Rect2(r.position.x + i, r.position.y, 1, r.size.y), Color(0.03, 0.04, 0.06, a))
	outline(r.grow(2.0), Color("968c7c"))
	outline(r.grow(1.0), Color("282c34"))
	rect(Rect2(r.position.x - 2, r.end.y + 2, r.size.x + 4, 1), IVORY)
	var cut := 10.0
	var outer := r.grow(2.0)
	for corner in [[outer.position, Vector2(1, 1)], [Vector2(outer.end.x, outer.position.y), Vector2(-1, 1)],
			[Vector2(outer.position.x, outer.end.y), Vector2(1, -1)], [outer.end, Vector2(-1, -1)]]:
		var c: Vector2 = corner[0]
		var d: Vector2 = corner[1]
		var a := c + Vector2(d.x * (cut + 2.0), 0)
		var b := c + Vector2(0, d.y * (cut + 2.0))
		polygon(PackedVector2Array([c, a, b]), Color("2c3038"))
		line(a, b, Color(0.78, 0.82, 0.77, 0.82), 0.6)
		# a bracket along each edge beyond the cut
		rect(Rect2(Vector2(minf(a.x, a.x + d.x * 10.0), c.y - (2.0 if d.y < 0 else 0.0) + d.y * 2.0), Vector2(10, 2)), Color(0.78, 0.82, 0.77, 0.78))
		rect(Rect2(Vector2(c.x - (2.0 if d.x < 0 else 0.0) + d.x * 2.0, minf(b.y, b.y + d.y * 10.0)), Vector2(2, 10)), Color(0.78, 0.82, 0.77, 0.78))
	var k := 0
	var x: float = r.position.x
	while x < r.end.x:
		rect(Rect2(x, r.end.y + 3, 0.8, 2.0 if k % 5 == 0 else 1.0), Color("a0968a"))
		x += 12.0
		k += 1


# A panel with an icon and a heading, ruled off underneath. icon: "power", "blaster", "map", "bolt", "mark"...
func panel(r: Rect2, icon: String, heading: String) -> void:
	frame(r, Color("f0ede4"), Color("bdb4a5"), Color("fffdf7"), Color("d9d4c7"))
	var x := r.position.x + 8.0
	if icon != "":
		img("i_" + icon, Rect2(r.position + Vector2(6, 5), Vector2(14, 14)), OCHRE)
		x = r.position.x + 24.0
	text(x, r.position.y + 4.4, heading, "strong", Color(1, 1, 1, 0.9))
	text(x, r.position.y + 4, heading, "strong", INK)
	rect(Rect2(r.position.x + 6, r.position.y + 22, r.size.x - 13, 1), RULE)
	rect(Rect2(r.position.x + 6, r.position.y + 23, r.size.x - 13, 1), IVORY)


# A button: raised on its shadow; pressed in while it's on (shade along its top, its orange bar along the
# bottom); flat and grey while it can't be used.
func button(id: String, r: Rect2, label: String, on: bool = false, font: String = "label", enabled: bool = true) -> void:
	if not enabled:
		frame(r, Color("e6e4de"), Color("d0c9bb"), Color("f2f0ea"), Color("dcd7cc"), true)
	elif on:
		rect(r, Color("e8c6a6"))
		outline(r, Color("a89a84"))
		rect(Rect2(r.position + Vector2(1, 1), Vector2(r.size.x - 2, 2)), Color("c49a78"))
		rect(Rect2(r.position + Vector2(1, 1), Vector2(1, r.size.y - 2)), Color("d2ac8a"))
	else:
		frame(r, Color("f0eee7"), Color("c3b8a5"), Color("fffdf6"), Color("d5cfc1"))
	var col := INK if on else MUTED
	if not enabled:
		col = Color("a8a69e")
	var y: float = r.position.y + floorf((r.size.y - font_height(font)) / 2.0) + 1.0 + (0.4 if on else 0.0)
	text_center(r.get_center().x, y, label, font, col)
	if on:
		rect(Rect2(r.position.x, r.end.y - 2, r.size.x, 2), ORANGE)
	if enabled:
		if hovering(r):
			outline(r, ORANGE)
		hit(id, r)


# The big solid button (Jump, Continue, Leave...): flat orange like the datapad's own orange buttons (Zachary,
# 8 Dec: "remove the gradient from the orange buttons to match the normal inventory buttons"), its edge lit along
# the top and left and shaded along the bottom and right, on the space screens' soft shadow; flat and pale while
# it can't be used.
func solid_button(id: String, r: Rect2, label: String, enabled: bool = true) -> void:
	var y: float = r.position.y + floorf((r.size.y - font_height("strong")) / 2.0) + 1.0
	if not enabled:
		rect(r, Color("c9b4a6"))
		outline(r, Color("a8968a"))
		rect(Rect2(r.position + Vector2(1, 1), Vector2(r.size.x - 2, 1)), Color("d6c6ba"))
		text_center(r.get_center().x, y, label, "strong", Color("fff6ea"))
		return
	shadow(r)
	rect(r, ORANGE)
	outline(r, Color("864c35"))
	rect(Rect2(r.position.x + 2, r.position.y + 1, r.size.x - 4, 1), Color("e6ac84"))
	rect(Rect2(r.position.x + 1, r.position.y + 2, 1, r.size.y - 4), Color("e6ac84"))
	rect(Rect2(r.position.x + 2, r.end.y - 2, r.size.x - 4, 1), Color("985434"))
	rect(Rect2(r.end.x - 2, r.position.y + 2, 1, r.size.y - 4), Color("985434"))
	text_center(r.get_center().x, y, label, "strong", IVORY)
	if hovering(r):
		outline(r, Color("f2c94c"))
	hit(id, r)


# The datapad's dark readout window, with its grid, ticks and corner marks. hostile: the enemy's, a warmer grey.
func scope(r: Rect2, pattern: int = 1, hostile: bool = false) -> void:
	texture(_scope_texture(int(r.size.x), int(r.size.y), pattern, hostile), r)


# A window onto a backdrop picture (24 Nov, Zachary's Space Backgrounds pack, 640 x 360): area is the whole scene
# the picture covers (both ship windows in a fight, so the two read as one view of space) and r the window showing
# its part. The picture covers area at a whole number of screen pixels per art pixel, centred; over it go the
# scope's grid dots, darker edges, rim and corner marks (Zachary's pick C, 24 Nov: the scene seen through the
# scope, behind the ships). No picture: a plain scope.
func backdrop(r: Rect2, tex: Texture2D, area: Rect2, hostile: bool = false) -> void:
	if tex == null:
		scope(r, 1, hostile)
		return
	var xf: Transform2D = backdrop_xf(tex, area)
	var k: float = xf.x.x
	texture(tex, r, Rect2((r.position - xf.origin) / k, r.size / k))
	texture(_scope_texture(int(r.size.x), int(r.size.y), 0, hostile, true), r)


# Where backdrop() puts a picture over an area: picture pixels -> page. It covers the area, centred. The pixel-art
# pack (640 x 360) goes up in whole screen pixels per art pixel; a painted picture (the 8 Dec handoff, 1920 x 1080)
# covers the area exactly, since rounding up would crop a third of it at some window sizes.
func backdrop_xf(tex: Texture2D, area: Rect2) -> Transform2D:
	var pic: Vector2 = tex.get_size()
	var cover: float = maxf(area.size.x / pic.x, area.size.y / pic.y)
	var k: float = cover if pic.x >= PAINTED_W else ceilf(cover * _px - 0.001) / _px
	var origin: Vector2 = (area.get_center() - pic * k * 0.5).round()
	return Transform2D(0.0, Vector2(k, k), 0.0, origin)


# A row of pips: n of them, the first filled ones lit.
func pips(x: float, y: float, n: int, filled: int, w: float = 5.0, h: float = 9.0, gap: float = 2.0,
		on: Color = PIP_ON, off: Color = PIP_OFF, rim_on: Color = Color("4d5a4e"), rim_off: Color = Color("bdb4a5")) -> void:
	# 8 Dec: lit ones are LEDs, the rest empty slots
	for i in range(n):
		var r := Rect2(x + i * (w + gap), y, w, h)
		if i < filled:
			led(r, on, rim_on)
		else:
			well(r, off)
			outline(r, Color(rim_off, 0.45))


# The bottom row of the case: a line of text on the left (what's happening, or what to do next).
func status(s: String, col: Color = INK) -> void:
	text_fit(61, STATUS_Y, 556, s, "label", col)


# ---------------------------------------------------------------- composing

func _paint_native() -> void:
	for c in cmds:
		match c[0]:
			"r": _raster.draw_rect(c[1], c[2])
			"l": _raster.draw_line(c[1], c[2], c[3], c[4])
			"c": _raster.draw_circle(c[1], c[2], c[3])
			"a": _raster.draw_arc(c[1], c[2], 0.0, TAU, maxi(12, int(c[2] * 2.0)), c[3], c[4])
			"e":
				var radii: Vector2 = c[2]
				var pts := PackedVector2Array()
				var steps: int = maxi(24, int((radii.x + radii.y) * 0.6))
				for i in range(steps + 1):
					var a: float = TAU * i / steps
					pts.append((c[1] as Vector2) + Vector2(cos(a) * radii.x, sin(a) * radii.y))
				_raster.draw_polyline(pts, c[3], c[4])
			"p": _raster.draw_colored_polygon(c[1], c[2])
			"pl": _raster.draw_polyline(c[1], c[2], c[3])
			"tx":
				var src: Rect2 = c[3]
				if src.size == Vector2.ZERO:
					_raster.draw_texture_rect(c[1], c[2], false, c[4])
				else:
					_raster.draw_texture_rect_region(c[1], c[2], src, c[4])
			"txx":
				var area: Rect2 = c[3]
				_raster.draw_set_transform_matrix(c[2])
				_raster.draw_texture_rect_region(c[1], Rect2(Vector2.ZERO, area.size), area, c[4])
				_raster.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
			"t": _paint_text(c[1], c[2], c[3], c[4], c[5])


func _paint_text(x: float, y: float, value: String, font_name: String, color: Color) -> void:
	var f: Dictionary = Art.FONTS[font_name]
	if TEXT_SIZE.has(font_name) and _font != null:
		var font: Font = _font_mono if font_name == "micro" else (_font_bold if font_name in TEXT_BOLD else _font)
		var font_size: int = maxi(1, roundi(float(TEXT_SIZE[font_name]) * _px))
		var base_y: float = roundf((float(y) + float(TEXT_BASE[font_name])) * _px)
		_raster.draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0 / _px, 1.0 / _px))
		for i in value.length():
			var idx := clampi(value.unicode_at(i) - 32, 0, 94)
			var advance: int = int(f.advance[idx])
			if idx != 0:
				var w: float = font.get_char_size(value.unicode_at(i), font_size).x
				_raster.draw_char(font, Vector2(roundf(x * _px + (advance * _px - w) / 2.0), base_y), value[i], font_size, color)
			x += advance
		_raster.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	else:
		var atlas: Texture2D = Art.TEXTURES["f_" + font_name]
		for i in value.length():
			var idx := clampi(value.unicode_at(i) - 32, 0, 94)
			if idx != 0:
				var area := Rect2((idx % 16) * f.cw, floori(idx / 16.0) * f.ch, f.cw, f.ch)
				_raster.draw_texture_rect_region(atlas, Rect2(roundf(x), roundf(y), f.cw, f.ch), area, color)
			x += int(f.advance[idx])


func _star_texture() -> Texture2D:
	var image := Image.create_empty(int(DESIGN.x), int(DESIGN.y), false, Image.FORMAT_RGBA8)
	var rng := RandomNumberGenerator.new()
	rng.seed = 2
	var colors := [Color("3a4660"), Color("566382"), Color("8090b0")]
	for i in range(260):
		image.set_pixel(rng.randi_range(0, int(DESIGN.x) - 1), rng.randi_range(0, int(DESIGN.y) - 1), colors[rng.randi_range(0, 2)])
	return ImageTexture.create_from_image(image)


# frame_only: just the rim, the ruler and the corner marks, clear inside (over a backdrop).
func _scope_texture(w: int, h: int, pattern: int, hostile: bool, frame_only: bool = false) -> Texture2D:
	var key := "%d,%d,%d,%s,%s" % [w, h, pattern, hostile, frame_only]
	if _scopes.has(key):
		return _scopes[key]
	w = maxi(w, 24)
	h = maxi(h, 24)
	var image := Image.create_empty(w, h, false, Image.FORMAT_RGBA8)
	if frame_only:
		# over a backdrop: the window's edges darken (a vignette), and the scope's grid dots show faintly
		for yy in range(h):
			for xx in range(w):
				var e: float = maxf(absf(float(xx) / w - 0.5), absf(float(yy) / h - 0.5)) * 2.0
				var a: float = pow(clampf((e - 0.55) / 0.45, 0.0, 1.0), 1.5) * 0.47
				if a > 0.0:
					image.set_pixel(xx, yy, Color(0.03, 0.04, 0.06, a))
		for xx in range(12, w, 14):
			for yy in range(10, h, 14):
				image.set_pixel(xx, yy, Color(0.47, 0.55, 0.5, 0.3))
	else:
		image.fill(Color("433f3c") if hostile else Color("3d4946"))
		var dots := [Color("708076"), Color("6b7972"), Color("5b6b62"), Color("7f8b7e")]
		for i in range(int(w * h / 180.0)):
			image.set_pixel((i * 71 + i * i * 13 + 19 * pattern) % w, (i * 41 + i * i * 11 + 7 * pattern) % h, dots[i % 4])
		var grid := Color("4e4844") if hostile else Color("48544e")
		for xx in range(12, w, 14):
			for yy in range(10, h, 14):
				image.set_pixel(xx, yy, grid)
	for xx in range(18, w - 13, 7):
		var t := 4 if (xx - 18) % 35 == 0 else 2
		for yy in range(h - 4 - t, h - 3):
			image.set_pixel(xx, yy, Color("788473"))
	var rims := [Color("343b35"), Color("806b66") if hostile else Color("71806b")]
	for k in range(2):
		for xx in range(k, w - k):
			image.set_pixel(xx, k, rims[k])
			image.set_pixel(xx, h - 1 - k, rims[k])
		for yy in range(k, h - k):
			image.set_pixel(k, yy, rims[k])
			image.set_pixel(w - 1 - k, yy, rims[k])
	var mark := Color("c8a89c") if hostile else Color("b5bc9c")
	for corner in [[6, 6, 1, 1], [w - 7, 6, -1, 1], [6, h - 7, 1, -1], [w - 7, h - 7, -1, -1]]:
		for i in range(8):
			image.set_pixel(corner[0], corner[1] + i * corner[3], mark)
		for i in range(10):
			image.set_pixel(corner[0] + i * corner[2], corner[1], mark)
	var tex := ImageTexture.create_from_image(image)
	_scopes[key] = tex
	return tex
