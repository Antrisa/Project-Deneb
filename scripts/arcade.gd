extends CanvasLayer
# The community centre's games (9 Dec 2026). Zachary: "lets add to the community center and add 2 arcade machines,
# i think a play on astroids would be fun and easy, for the second i had an idea a while ago about a rouglite version
# of blackjack, you could unlock speels to change cards or give upgrades to the deck, make cards negative." And the
# three-in-a-row at the community table, which was Godot's grey default widgets, now drawn the same way.
#
# One screen for all three, in the Terran datapad's look (cream panels, ochre and orange, copper case flush to the
# window's edges), with the game itself on a dark scope screen in the middle:
#   - "Belt Runner" (scripts/arcade_rocks.gd), the left cabinet: Asteroids as a short roguelike.
#   - "Twenty-One Stars" (scripts/arcade_cards.gd), the right cabinet: blackjack as a roguelite.
#   - Three in a row (scripts/arcade_table.gd), the community table.
# main.gd keeps this as community_game (the name it had), opens it with start(kind), routes input to
# handle_input() while it's open, and saves best (each game's best run).
# Drawn in the base 640 x 360 canvas (the window shows it at a whole multiple), with the datapad's own bitmap fonts.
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

# (the colours are vars, not consts, so the games read them as host.INK and so on)
const NAMES := {"rocks": "Belt Runner", "cards": "Twenty-One Stars", "table": "Three in a row"}

var open := false
var main = null                 # main.gd
var game = null                 # the game on the screen
var kind := ""
var best := {}                  # game id -> best score (main.gd saves it)
var canvas: Node2D
var hits: Array = []            # [id, Rect2, enabled] for the buttons drawn this frame
var hover := ""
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
	open = false
	visible = false
	game = null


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
		hover = _hit_at(canvas.get_local_mouse_position())
		return
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		var id := _hit_at(canvas.get_local_mouse_position())
		if id != "":
			sfx("click")
			game.press(id)
		else:
			game.click()
		return
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_RIGHT:
		game.cancel()
		return
	if event.is_action_pressed("cancel"):
		game.cancel()
		return
	if event is InputEventKey and event.pressed and not event.echo:
		game.key(event.keycode)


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
	# the title row
	txt(Vector2(inner.position.x + 8, inner.position.y + 2), "TERRAN", "strong", OCHRE)
	txt(Vector2(inner.position.x + 52, inner.position.y + 5), "|  COMMUNITY ARCADE", "micro", MUTED)
	var title := str(NAMES.get(kind, ""))
	txt(Vector2(inner.position.x + 160, inner.position.y + 2), title, "strong", INK)
	var hint: String = game.hint()
	txt(Vector2(inner.end.x - 8 - width(hint, "micro"), inner.position.y + 5), hint, "micro", MUTED)
	canvas.draw_rect(Rect2(inner.position.x + 6, inner.position.y + 19, inner.size.x - 12, 1), RULE)
	game.draw(Rect2(inner.position.x + 6, inner.position.y + 23, inner.size.x - 12, inner.size.y - 29))


# ---------------------------------------------------------------- drawing helpers for the games
# A rectangle with its corners cut at 45 degrees (the game has no circles).
func cut_rect(r: Rect2, c: float) -> PackedVector2Array:
	return PackedVector2Array([r.position + Vector2(c, 0), Vector2(r.end.x - c, r.position.y), Vector2(r.end.x, r.position.y + c),
		r.end - Vector2(0, c), Vector2(r.end.x - c, r.end.y), Vector2(r.position.x + c, r.end.y),
		Vector2(r.position.x, r.end.y - c), r.position + Vector2(0, c)])


# Text in one of the datapad's bitmap fonts: micro, label, body or strong.
func txt(at: Vector2, s: String, font: String, col: Color) -> void:
	var f: Dictionary = Pad.FONTS[font]
	var atlas: Texture2D = Pad.TEXTURES["f_" + font]
	var x := at.x
	for i in s.length():
		var idx := clampi(s.unicode_at(i) - 32, 0, 94)
		if idx != 0:
			var area := Rect2((idx % 16) * int(f.cw), floori(idx / 16.0) * int(f.ch), int(f.cw), int(f.ch))
			canvas.draw_texture_rect_region(atlas, Rect2(roundf(x), roundf(at.y), int(f.cw), int(f.ch)), area, col)
		x += int(f.advance[idx])


func width(s: String, font: String) -> float:
	var f: Dictionary = Pad.FONTS[font]
	var w := 0.0
	for i in s.length():
		w += int(f.advance[clampi(s.unicode_at(i) - 32, 0, 94)])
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


# A cream datapad panel with a lit top edge and a shaded bottom one.
func panel(r: Rect2, fill: Color = PANEL) -> void:
	canvas.draw_rect(r, Color("#aa917c"))
	canvas.draw_rect(r.grow(-1), fill)
	canvas.draw_rect(Rect2(r.position + Vector2(1, 1), Vector2(r.size.x - 2, 1)), IVORY)
	canvas.draw_rect(Rect2(r.position.x + 1, r.end.y - 2, r.size.x - 2, 1), Color("#d4ccbe"))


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
	canvas.draw_rect(r, Color("#864c35") if lit else Color("#aa917c"))
	canvas.draw_rect(r.grow(-1), ORANGE if lit else (PANEL if enabled else Color("#dedbd2")))
	canvas.draw_rect(Rect2(r.position + Vector2(1, 1), Vector2(r.size.x - 2, 1)), Color("#e6ac84") if lit else IVORY)
	canvas.draw_rect(Rect2(r.position.x + 1, r.end.y - 2, r.size.x - 2, 1), Color("#985434") if lit else Color("#d4ccbe"))
	txt_c(r.get_center().x, r.position.y + (r.size.y - 13) / 2.0, label, "label", IVORY if lit else (INK if enabled else MUTED))


# A small octagon-ish dot (no circles): a cross of two rects.
func dot(c: Vector2, s: float, col: Color) -> void:
	canvas.draw_rect(Rect2(c.x - s, c.y - s * 0.5, s * 2, s), col)
	canvas.draw_rect(Rect2(c.x - s * 0.5, c.y - s, s, s * 2), col)
