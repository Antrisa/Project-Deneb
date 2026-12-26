extends CanvasLayer
# The community centre's games (9 Dec 2026). Zachary: "lets add to the community center and add 2 arcade machines,
# i think a play on astroids would be fun and easy, for the second i had an idea a while ago about a rouglite version
# of blackjack, you could unlock speels to change cards or give upgrades to the deck, make cards negative." And the
# three-in-a-row at the community table, which was Godot's grey default widgets, now drawn the same way.
#
# One screen for all three, in the Terran datapad's look (cream panels, ochre and orange, copper case flush to the
# window's edges), with the game itself on a dark scope screen in the middle:
#   - "Belt Runner" (scripts/arcade_rocks.gd), the left cabinet: Asteroids as a short roguelike.
#   - "The Gloaming Table" (scripts/arcade_cards.gd), the right cabinet: roguelite blackjack in a Fae casino,
#     with a look of its own (set_theme).
#   - Three in a row (scripts/arcade_table.gd), the community table.
# main.gd keeps this as community_game (the name it had), opens it with start(kind), routes input to
# handle_input() while it's open, and saves best (each game's best run).
# Drawn in the base 640 x 360 canvas (the window shows it at a whole multiple), with the datapad's own bitmap fonts.
const Gamepad = preload("res://scripts/gamepad.gd")
const Pad = preload("res://datapad/art.gd")
const Rocks = preload("res://scripts/arcade_rocks.gd")
const Cards = preload("res://scripts/arcade_cards.gd")
const Table = preload("res://scripts/arcade_table.gd")

var CREAM := Color("#f2efe7")
var PANEL := Color("#eae9df")
var IVORY := Color("#fffdf7")
var INK := Color("#373b36")
var MUTED := Color("#595e55")
var RULE := Color("#cbc7ba")
var OCHRE := Color("#a45736")
var ORANGE := Color("#ac5c36")
var TEAL := Color("#69877d")
var COPPER := Color("#c66d3c")
var COPPER_DARK := Color("#7a3f24")
var COPPER_LIT := Color("#eaa673")
var SCREEN := Color("#202924")
var SCREEN_LINE := Color("#2c3731")
var SCREEN_TEXT := Color("#bac9b0")
var RED := Color("#c3554a")
var GOLD := Color("#d8aa3f")
var BACK := Color("#2b302c")
var EDGE := Color("#aa917c")            # a panel's outline
var HILITE := Color("#fffdf7")          # its lit top line
var SHADE := Color("#d4ccbe")           # its shaded bottom line
var BTN_LIT_EDGE := Color("#864c35")
var BTN_LIT_TOP := Color("#e6ac84")
var BTN_LIT_BOT := Color("#985434")
var BTN_OFF := Color("#dedbd2")
var PANEL_HOVER := Color("#f7e6d6")
var BRAND := "TERRAN"
var SUB := "COMMUNITY ARCADE"

# Two looks. "pad" is the Terran datapad's (Belt Runner and the table). "fae" is The Gloaming Table's own: Zachary,
# 9 Dec: "i want the black jack to be its own thing ... like Fae casino": plum and violet, gold and firefly green.
const THEMES := {
	"pad": {"CREAM": "#f2efe7", "PANEL": "#eae9df", "IVORY": "#fffdf7", "INK": "#373b36", "MUTED": "#595e55", "RULE": "#cbc7ba",
		"OCHRE": "#a45736", "ORANGE": "#ac5c36", "TEAL": "#69877d", "COPPER": "#c66d3c", "COPPER_DARK": "#7a3f24",
		"COPPER_LIT": "#eaa673", "SCREEN": "#202924", "SCREEN_LINE": "#2c3731", "SCREEN_TEXT": "#bac9b0", "RED": "#c3554a",
		"GOLD": "#d8aa3f", "BACK": "#2b302c", "EDGE": "#aa917c", "HILITE": "#fffdf7", "SHADE": "#d4ccbe",
		"BTN_LIT_EDGE": "#864c35", "BTN_LIT_TOP": "#e6ac84", "BTN_LIT_BOT": "#985434", "BTN_OFF": "#dedbd2", "PANEL_HOVER": "#f7e6d6"},
	"fae": {"CREAM": "#1d1830", "PANEL": "#2b2344", "IVORY": "#fff6dc", "INK": "#eee6fa", "MUTED": "#c6badf", "RULE": "#4a3d6b",
		"OCHRE": "#e0b84e", "ORANGE": "#7a4fb0", "TEAL": "#7fd6b4", "COPPER": "#5b3f8f", "COPPER_DARK": "#2a1c47",
		"COPPER_LIT": "#b995e8", "SCREEN": "#16201c", "SCREEN_LINE": "#1f2c26", "SCREEN_TEXT": "#d9f2e2", "RED": "#e0607a",
		"GOLD": "#f0cc60", "BACK": "#120e20", "EDGE": "#6a55a0", "HILITE": "#4a3d6b", "SHADE": "#1a1430",
		"BTN_LIT_EDGE": "#3f2670", "BTN_LIT_TOP": "#a680dc", "BTN_LIT_BOT": "#5a3890", "BTN_OFF": "#221b36", "PANEL_HOVER": "#3a2f5c"},
}
const BRANDS := {"pad": ["TERRAN", "COMMUNITY ARCADE"], "fae": ["Glimmerjack", "FAE CASINO"]}


func set_theme(which: String) -> void:
	var t: Dictionary = THEMES[which]
	for k in t:
		set(k, Color(str(t[k])))
	BRAND = str(BRANDS[which][0])
	text_shadow = which == "fae"
	SUB = str(BRANDS[which][1])

# (the colours are vars, not consts, so the games read them as host.INK and so on)
const NAMES := {"rocks": "Belt Runner", "cards": "Glimmerjack", "table": "Three in a row"}

var open := false
var main = null                 # main.gd
var game = null                 # the game on the screen
var kind := ""
var best := {}                  # game id -> best score (main.gd saves it)
var canvas: Node2D
var hits: Array = []            # [id, Rect2, enabled] for the buttons drawn this frame
var hover := ""
var drag_id := ""               # a button held down that can be carried (the Gloaming Table's patrons and spells, 10 Dec)
var drag_from := Vector2.ZERO
var dragging := false           # ... and it has moved far enough to be a drag, not a click
var view := Rect2(0, 0, 640, 360)


func _ready() -> void:
	layer = 18
	canvas = Node2D.new()
	add_child(canvas)
	canvas.draw.connect(_draw_all)
	visible = false


# The community table's three in a row (main.gd's old call).
func start(which: String = "table") -> void:
	kind = which
	drag_id = ""
	dragging = false
	for ch in get_children():
		if ch != canvas:
			ch.queue_free()              # (a Glimmerjack opening left from before)
	set_theme("fae" if which == "cards" else "pad")
	match which:
		"rocks": game = Rocks.new(self)
		"cards": game = Cards.new(self)
		_: game = Table.new(self)
	open = true
	visible = true
	hover = ""
	if main != null:
		main.sfx("click")
	canvas.queue_redraw()


func hide_game() -> void:
	if kind == "cards" and game != null:
		game.save_market()
	open = false
	visible = false
	game = null
	for ch in get_children():
		if ch != canvas:
			ch.queue_free()              # (Glimmerjack's opening scene, if it was up)


# A run ended: keep the best.
func record(score: int) -> bool:
	if score > int(best.get(kind, 0)):
		best[kind] = score
		return true
	return false


func sfx(sound: String, pitch: float = 1.0, db: float = 0.0) -> void:
	if main != null:
		main.sfx(sound, pitch, db)


func _process(delta: float) -> void:
	if not open or game == null:
		return
	game.update(minf(delta, 0.05))
	canvas.queue_redraw()


func handle_input(event: InputEvent) -> void:
	if game == null:
		return
	if event is InputEventMouseMotion:
		var was := hover
		hover = _hit_at(pointer_at())
		if drag_id != "" and not dragging and pointer_at().distance_to(drag_from) > 4.0:
			dragging = true
			sfx("gt_hover", 0.8, -8.0)
		if kind == "cards" and hover != "" and hover != was:
			sfx("gt_hover", randf_range(0.94, 1.08), -12.0)     # a glass tick as the pointer finds a button (10 Dec)
		return
	if event is InputEventMouseButton and not event.pressed and event.button_index == MOUSE_BUTTON_LEFT and drag_id != "":
		# a held patron or spell let go: dropped somewhere if it was carried, otherwise an ordinary click
		var held := drag_id
		var carried := dragging
		drag_id = ""
		dragging = false
		if carried:
			game.drop(held, pointer_at())
		else:
			sfx(str(game.press_sound(held)) if game.has_method("press_sound") else "click")
			game.press(held)
		return
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		var id := _hit_at(pointer_at())
		if id != "" and game.has_method("draggable") and game.draggable(id):
			drag_id = id                 # wait for the release: it may be a drag
			drag_from = pointer_at()
			dragging = false
			return
		if id != "":
			# the Gloaming Table's buttons make their own sounds (hit, double, a spell...); the rest a soft tock (10 Dec)
			sfx(str(game.press_sound(id)) if game.has_method("press_sound") else "click")
			game.press(id)
		else:
			game.click()
		return
	# (the right mouse button does nothing here: it used to close the game, and Zachary hit it by accident twice, 9 Dec)
	if event.is_action_pressed("cancel"):
		game.cancel()
		return
	if event is InputEventKey and event.pressed and not event.echo:
		game.key(event.keycode)


# The pointer on the canvas: the mouse, or the controller's.
func pointer_at() -> Vector2:
	return Gamepad.mouse_on(canvas)


func _hit_at(p: Vector2) -> String:
	for h in hits:
		if bool(h[2]) and (h[1] as Rect2).has_point(p):
			return str(h[0])
	return ""


# ---------------------------------------------------------------- the frame
func _draw_all() -> void:
	hits.clear()
	if game == null:
		return
	view = canvas.get_viewport_rect()
	var r := view
	canvas.draw_rect(r, BACK)
	# the case: copper, flush to the window's edges, with 45-degree corners on the cream inside
	canvas.draw_rect(r, COPPER_DARK)
	canvas.draw_rect(r.grow(-1), COPPER)
	canvas.draw_rect(Rect2(r.position + Vector2(1, 1), Vector2(r.size.x - 2, 1)), COPPER_LIT)
	var inner := r.grow(-4)
	canvas.draw_colored_polygon(cut_rect(inner, 4), CREAM)
	if kind == "cards":
		canvas.draw_texture(preload("res://art/arcade/enchant/frame.png"), Vector2.ZERO)    # Glimmerjack's enchanted frame (12 Dec)
	# the title row
	var tx := inner.position.x + 8
	txt(Vector2(tx, inner.position.y + 2), BRAND, "strong", OCHRE)
	tx += width(BRAND, "strong") + 6
	txt(Vector2(tx, inner.position.y + 5), "|  " + SUB, "micro", MUTED)
	tx += width("|  " + SUB, "micro") + 12
	var title := str(NAMES.get(kind, ""))
	if title != BRAND:
		txt(Vector2(tx, inner.position.y + 2), title, "strong", INK)
	var hint: String = Gamepad.say(game.hint())
	txt(Vector2(inner.end.x - 8 - width(hint, "micro"), inner.position.y + 5), hint, "micro", MUTED)
	canvas.draw_rect(Rect2(inner.position.x + 6, inner.position.y + 19, inner.size.x - 12, 1), RULE)
	game.draw(Rect2(inner.position.x + 6, inner.position.y + 23, inner.size.x - 12, inner.size.y - 29))


# ---------------------------------------------------------------- drawing helpers for the games
# A rectangle with its corners cut at 45 degrees (the game has no circles).
func cut_rect(r: Rect2, c: float) -> PackedVector2Array:
	return PackedVector2Array([r.position + Vector2(c, 0), Vector2(r.end.x - c, r.position.y), Vector2(r.end.x, r.position.y + c),
		r.end - Vector2(0, c), Vector2(r.end.x - c, r.end.y), Vector2(r.position.x + c, r.end.y),
		Vector2(r.position.x, r.end.y - c), r.position + Vector2(0, c)])


# The datapad's label, body and strong sheets have soft (anti-aliased) edges, which turn into fuzzy blocks when the
# window blows the 640 x 360 canvas up 3x or 4x (Zachary, 9 Dec: "some of the words are fuzzy hard to read, cards
# a little fuzzy on numbers"). The arcade draws them from hard-edged copies instead: same glyphs and spacing, each
# pixel fully on or off like the micro font's.
const CRISP := {
	"label": preload("res://art/arcade/font_label_crisp.png"),
	"body": preload("res://art/arcade/font_body_crisp.png"),
	"strong": preload("res://art/arcade/font_strong_crisp.png"),
}


# The label sheet is redrawn by hand for the arcade (10 Dec, Zachary: "alot of the text is also still hard to read";
# tools/dev/gloaming_font.py): a 5 x 7 pixel font with real descenders, so it has its own advances.
const LABEL_ADVANCE := [4,2,4,6,6,6,6,2,3,3,6,6,3,5,2,6,6,4,6,6,6,6,6,6,6,6,2,3,5,5,5,6,6,6,6,6,6,6,6,6,6,4,6,6,6,6,6,6,6,6,6,6,6,6,6,6,6,6,6,3,6,3,6,6,3,6,6,5,6,6,5,6,6,2,4,5,4,6,6,6,6,6,5,5,5,6,6,6,6,6,6,4,2,4,6]


func _advance(font: String, idx: int) -> int:
	if font == "label":
		return int(LABEL_ADVANCE[idx])
	return int(Pad.FONTS[font].advance[idx])


# Text in one of the datapad's bitmap fonts: micro, label, body or strong.
var text_shadow := false         # the fae look: light words get a dark drop shadow (set_theme)


func txt(at: Vector2, s: String, font: String, col: Color) -> void:
	var f: Dictionary = Pad.FONTS[font]
	var atlas: Texture2D = CRISP[font] if CRISP.has(font) else Pad.TEXTURES["f_" + font]
	# (Zachary, 10 Dec: "the text is still kinda hard to read everywhere"): in the fae look, light words sit on a
	# one-pixel dark shadow, down and to the right, so they stand off the busy felt and the patterned panels
	if text_shadow and col.get_luminance() > 0.35 and col.a > 0.5:
		var sx := at.x
		var sh := Color(0.03, 0.02, 0.07, 0.9 * col.a)
		for i in s.length():
			var si := clampi(s.unicode_at(i) - 32, 0, 94)
			if si != 0:
				var sa := Rect2((si % 16) * int(f.cw), floori(si / 16.0) * int(f.ch), int(f.cw), int(f.ch))
				canvas.draw_texture_rect_region(atlas, Rect2(roundf(sx) + 1, roundf(at.y) + 1, int(f.cw), int(f.ch)), sa, sh)
			sx += _advance(font, si)
	var x := at.x
	for i in s.length():
		var idx := clampi(s.unicode_at(i) - 32, 0, 94)
		if idx != 0:
			var area := Rect2((idx % 16) * int(f.cw), floori(idx / 16.0) * int(f.ch), int(f.cw), int(f.ch))
			canvas.draw_texture_rect_region(atlas, Rect2(roundf(x), roundf(at.y), int(f.cw), int(f.ch)), area, col)
		x += _advance(font, idx)


func width(s: String, font: String) -> float:
	var w := 0.0
	for i in s.length():
		w += _advance(font, clampi(s.unicode_at(i) - 32, 0, 94))
	return w


func txt_c(center_x: float, y: float, s: String, font: String, col: Color) -> void:
	txt(Vector2(roundf(center_x - width(s, font) / 2.0), y), s, font, col)


# Words wrapped to a width; returns the y under the last row.
func wrap(at: Vector2, w: float, s: String, font: String, col: Color, gap: float = 11.0) -> float:
	var y := at.y
	var line := ""
	for word in s.split(" ", false):
		var t: String = word if line == "" else line + " " + word
		if line != "" and width(t, font) > w:
			txt(Vector2(at.x, y), line, font, col)
			y += gap
			line = word
		else:
			line = t
	if line != "":
		txt(Vector2(at.x, y), line, font, col)
		y += gap
	return y


# How many lines wrap() would take for s at width w.
func lines(w: float, s: String, font: String) -> int:
	var n := 0
	var line := ""
	for word in s.split(" ", false):
		var t: String = word if line == "" else line + " " + word
		if line != "" and width(t, font) > w:
			n += 1
			line = word
		else:
			line = t
	return n + (1 if line != "" else 0)


# A cream datapad panel with a lit top edge and a shaded bottom one.
func panel(r: Rect2, hovered: bool = false) -> void:
	var fill: Color = PANEL_HOVER if hovered else PANEL
	canvas.draw_rect(r, EDGE)
	canvas.draw_rect(r.grow(-1), fill)
	canvas.draw_rect(Rect2(r.position + Vector2(1, 1), Vector2(r.size.x - 2, 1)), HILITE)
	canvas.draw_rect(Rect2(r.position.x + 1, r.end.y - 2, r.size.x - 2, 1), SHADE)


# The dark scope screen the games play on: a faint grid and scanlines inside a recessed frame.
func scope(r: Rect2) -> void:
	canvas.draw_rect(r.grow(2), Color("#1a201c"))
	canvas.draw_rect(r.grow(1), Color("#4b574d"))
	canvas.draw_rect(r, SCREEN)
	var x := r.position.x + 24.0
	while x < r.end.x:
		canvas.draw_rect(Rect2(x, r.position.y, 1, r.size.y), SCREEN_LINE)
		x += 24.0
	var y := r.position.y + 24.0
	while y < r.end.y:
		canvas.draw_rect(Rect2(r.position.x, y, r.size.x, 1), SCREEN_LINE)
		y += 24.0
	y = r.position.y
	while y < r.end.y:
		canvas.draw_rect(Rect2(r.position.x, y, r.size.x, 1), Color(0, 0, 0, 0.12))
		y += 2.0


# A button: orange when it's the main one or under the pointer, grey when it can't be used.
func button(id: String, r: Rect2, label: String, main_one: bool = false, enabled: bool = true) -> void:
	hits.append([id, r, enabled])
	var lit := enabled and (main_one or hover == id)
	canvas.draw_rect(r, BTN_LIT_EDGE if lit else EDGE)
	canvas.draw_rect(r.grow(-1), ORANGE if lit else (PANEL if enabled else BTN_OFF))
	canvas.draw_rect(Rect2(r.position + Vector2(1, 1), Vector2(r.size.x - 2, 1)), BTN_LIT_TOP if lit else HILITE)
	canvas.draw_rect(Rect2(r.position.x + 1, r.end.y - 2, r.size.x - 2, 1), BTN_LIT_BOT if lit else SHADE)
	txt_c(r.get_center().x, r.position.y + (r.size.y - 13) / 2.0, label, "label", IVORY if lit else (INK if enabled else MUTED))


# A small octagon-ish dot (no circles): a cross of two rects.
func dot(c: Vector2, s: float, col: Color) -> void:
	canvas.draw_rect(Rect2(c.x - s, c.y - s * 0.5, s * 2, s), col)
	canvas.draw_rect(Rect2(c.x - s * 0.5, c.y - s, s, s * 2), col)
