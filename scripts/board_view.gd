extends CanvasLayer
# The notice-board screen (25 Dec): a cork board with the week's notes pinned to it. Using the community board on
# the fountain opens the "town" one, the board in Elder Ilvessa's house the "village" one.
#   - Six little notes (four on Everlight) and one big order down the right-hand side.
#   - Click a note to read it close up, then Take it on. Arrows and Enter work as well as the mouse.
#   - Notes you've taken say so and count up; finished ones are stamped.
#   - Right-click, Esc or Done steps back: from a note to the board, from the board to the game.
# scripts/bulletin_board.gd has the rules, scripts/board_data.gd the notes, tools/dev/bulletin_board.py the art.

const Board = preload("res://scripts/bulletin_board.gd")
const Data = preload("res://scripts/board_data.gd")
const ShopData = preload("res://scripts/shop_data.gd")
const ItemData = preload("res://scripts/item_data.gd")
const ShipScreen = preload("res://ui/ship_screen.gd")

const SIZE := Vector2(744, 416)                # the board on the page (its art at 2x)
const NOTE := Vector2(152, 156)
const ORDER := Vector2(180, 320)
const SHEET := Vector2(452, 304)
const COLS := 3
const INK := Color("4a3a38")
const FAINT := Color("7d6a60")
const STAMP := {"taken": Color("2f7d80"), "ready": Color("b0562c"), "done": Color("5c8a52")}

var world                                      # main.gd
var open := false
var which := "town"
var pick := 0                                  # the note the keys are on
var reading := ""                              # the note being read close up, or ""
var screen: ShipScreen
var _art := {}


func _ready() -> void:
	layer = 14
	screen = ShipScreen.new()
	add_child(screen)
	screen.fill = true
	screen.paint = _paint
	screen.on_click = _click
	visible = false


func start(board: String) -> void:
	which = board
	world.board.ensure()
	world.board_seen[which] = Board.week_of(world.day)
	pick = 0
	reading = ""
	open = true
	visible = true
	world.sfx("page_turn")
	screen.redraw()


func close() -> void:
	open = false
	visible = false


func _process(_delta: float) -> void:
	if open:
		screen.redraw()


# The little notes first, then the big order, which is always last.
func notes() -> Array:
	var all: Array = world.board.ids(which)
	return all.filter(func(id): return not _big(id)) + all.filter(_big)


func _big(id: String) -> bool:
	return Data.QUESTS[id]["kind"] == "order"


# ---------------------------------------------------------------- keys and clicks

func handle_input(ev: InputEvent) -> void:
	if ev.is_action_pressed("cancel"):
		_back()
	elif reading != "":
		if ev.is_action_pressed("interact"):
			_accept()
	elif ev.is_action_pressed("interact"):
		_read(pick)
	else:
		var small: int = notes().filter(func(id): return not _big(id)).size()
		var order: bool = notes().size() > small
		var step := 0
		if ev.is_action_pressed("move_right"):
			step = small - pick if order and pick < small and (pick % COLS == COLS - 1 or pick == small - 1) else 1
		elif ev.is_action_pressed("move_left"):
			step = mini(COLS, small) - 1 - pick if pick >= small else -1
		elif ev.is_action_pressed("move_down") and pick < small:
			step = COLS
		elif ev.is_action_pressed("move_up") and pick < small:
			step = -COLS
		if step != 0 and pick + step >= 0 and pick + step < notes().size() and not (absi(step) == COLS and pick + step >= small and pick < small and not ev.is_action_pressed("move_right")):
			pick += step
			world.sfx("ui_select")


func _click(id: String, _p: Vector2, button: int) -> void:
	if button == MOUSE_BUTTON_RIGHT:
		_back()
	elif button != MOUSE_BUTTON_LEFT:
		return
	elif id == "done" or id == "back":
		_back()
	elif id == "take":
		_accept()
	elif id.begins_with("note/") and reading == "":
		_read(int(id.get_slice("/", 1)))


func _back() -> void:
	if reading != "":
		reading = ""
		world.sfx("page_tick")
	else:
		close()


func _read(i: int) -> void:
	if i < notes().size():
		pick = i
		reading = notes()[i]
		world.sfx("page_turn")


func _accept() -> void:
	if world.board.state(reading) == "":
		world.board.take(reading)
	reading = ""


# ---------------------------------------------------------------- drawing

func _tex(name: String) -> Texture2D:
	if not _art.has(name):
		_art[name] = load("res://art/board/%s.png" % name)
	return _art[name]


func _sheet(name: String, at: Vector2, tint: Color = Color.WHITE) -> void:
	var t := _tex(name)
	screen.texture(t, Rect2(at, t.get_size() * 2.0), Rect2(), tint)


func _pin(at: Vector2, colour: int) -> void:
	screen.texture(_tex("pins"), Rect2(at - Vector2(8, 6), Vector2(18, 22)), Rect2(posmod(colour, 5) * 9, 0, 9, 11))


func _origin() -> Vector2:
	return ((screen.page - SIZE) * 0.5).floor()


func _paint() -> void:
	var s := screen
	var o := _origin()
	s.rect(Rect2(Vector2.ZERO, s.page), Color(0.1, 0.07, 0.12, 0.62))
	_sheet(which, o)
	# the heading, on a strip of card
	var title: String = "ECHO LANDING BULLETIN BOARD" if which == "town" else "EVERLIGHT FALLS NOTICE BOARD"
	s.frame(Rect2(o + Vector2(28, 24), Vector2(300, 28)), Color("f6eedb"))
	s.text(o.x + 40, o.y + 30, title, "strong", INK)
	var left: int = Board.days_left(world.day)
	var when := "New notes on Monday" + (", tomorrow" if left == 1 else ", in %d days" % left)
	s.text(o.x + 344, o.y + 25, when, "label", Color("4a2d28"))
	s.text(o.x + 344, o.y + 38, "Dinner in the mess hall at 6:00 pm, every day." if which == "town" else "Supper at the fire at six. All welcome.", "label", Color("4a2d28"))
	s.solid_button("done", Rect2(o + Vector2(SIZE.x - 106, 24), Vector2(78, 26)), "Done")
	var all := notes()
	if all.is_empty():
		_sheet("note_0", o + Vector2(290, 130))
		s.wrap_text(o.x + 304, o.y + 176, 126, "Nothing pinned up yet. Look again on Monday.", "body", INK)
	for i in all.size():
		_note(i, all[i], o)
	if reading != "":
		_close_up(o)


func _note(i: int, id: String, o: Vector2) -> void:
	var s := screen
	var q: Dictionary = Data.QUESTS[id]
	var big := _big(id)
	var at: Vector2 = o + (Vector2(530, 66) if big else Vector2(28 + (i % COLS) * 165, 62 + (i / COLS) * 168))
	var size: Vector2 = ORDER if big else NOTE
	var look := hash(id)
	at += Vector2(0, posmod(look, 5) - 2) if not big else Vector2.ZERO     # nobody pins straight
	var on: bool = reading == "" and (s.hovering(Rect2(at, size)) or (pick == i and not _mouse_used()))
	var state: String = world.board.state(id)
	_sheet("order" if big else "note_%d" % posmod(look / 7, 4), at, Color(0.9, 0.88, 0.84) if state == "done" else Color.WHITE)
	if on:
		s.outline(Rect2(at - Vector2(2, 2), size + Vector2(4, 4)), ShipScreen.ORANGE, 2.0)
	_pin(at + Vector2(size.x * 0.5, 4), look / 3)
	var x := at.x + 10
	var w := size.x - 20
	if big:
		s.text_center(at.x + size.x * 0.5, at.y + 17, "THIS WEEK'S BIG ORDER", "micro", ShipScreen.ORANGE)
		var y := s.wrap_text(x, at.y + 30, w, q["title"], "strong", INK, 16.0)
		_face(q["who"], Rect2(at.x + size.x * 0.5 - 28, y + 4, 56, 56))
		y += 68
		for item in q["needs"]:
			_icon(item, Rect2(x, y, 24, 24))
			var n: int = int(q["needs"][item])
			var name_of: String = "Any fish" if item == ShopData.ANY_FISH else world._item_name(item)
			s.text_fit(x + 30, y + 1, w - 30, name_of, "label", INK)
			var bits: String = "x%d" % n if state == "" else "%d of %d in" % [n if state == "done" else world.board.given(id, item), n]
			s.text(x + 30, y + 13, bits, "label", FAINT)
			y += 32
		s.wrap_text(x, y + 6, w, q["text"], "label", FAINT, 13.0)
	else:
		s.wrap_text(x, at.y + 13, w, q["title"], "strong", INK, 15.0)      # (two lines at most: the test measures them)
		_face(q["who"], Rect2(x + 2, at.y + 49, 42, 42))
		s.text_fit(x + 52, at.y + 54, w - 52, q["who"], "label", INK)
		s.text_fit(x + 52, at.y + 68, w - 52, {"errand": "An errand", "hunt": "A hunt"}.get(q["kind"], "A request"), "label", FAINT)
		_want(id, Vector2(x, at.y + 97), w)
	s.rect(Rect2(x, at.y + size.y - 30, w, 1), Color(0.35, 0.22, 0.2, 0.25))
	s.text(x, at.y + size.y - 25, "%d cr" % world.board.pay(id), "strong", ShipScreen.OCHRE)
	if big:
		s.text(x + 62, at.y + size.y - 23, "and a thank-you", "label", FAINT)
	if state != "":
		_stamp(id, Vector2(at.x + size.x - 12, at.y + size.y - (56 if big else 27)))
	if reading == "":
		s.hit("note/%d" % i, Rect2(at, size))


# What a little note wants, in pictures: the things and how many, or who to see, or how many to beat.
func _want(id: String, at: Vector2, w: float) -> void:
	var s := screen
	var q: Dictionary = Data.QUESTS[id]
	match str(q["kind"]):
		"errand":
			s.text_fit(at.x, at.y + 6, w, "See %s" % q["to"], "body", INK)
		"hunt":
			var got: String = "%d of %d beaten" % [world.board.beaten(id), int(q["n"])] if world.board.state(id) != "" else "Beat %d" % int(q["n"])
			s.text_fit(at.x, at.y + 6, w, got, "body", INK)
		_:
			var x := at.x
			for item in q["needs"]:
				_icon(item, Rect2(x, at.y, 24, 24))
				s.text(x + 27, at.y + 6, "x%d" % int(q["needs"][item]), "body", INK)
				x += 62


func _stamp(id: String, right_top: Vector2) -> void:
	var state: String = world.board.state(id)
	var word := "DONE"
	if state == "taken":
		word = "READY" if Data.QUESTS[id]["kind"] != "errand" and world.board.ready_to_finish(id) else "TAKEN"
	var col: Color = STAMP[word.to_lower()]
	var w: float = screen.width(word, "label") + 12
	var r := Rect2(right_top.x - w, right_top.y, w, 18)
	screen.outline(r, col, 2.0)
	screen.text(r.position.x + 6, r.position.y + 3, word, "label", col)


# The note unpinned and held up: who wrote it, all it says, what you have towards it, and what it pays.
func _close_up(o: Vector2) -> void:
	var s := screen
	var id := reading
	var q: Dictionary = Data.QUESTS[id]
	var state: String = world.board.state(id)
	s.rect(Rect2(Vector2.ZERO, s.page), Color(0.1, 0.07, 0.12, 0.5))
	var at := (o + (SIZE - SHEET) * 0.5).floor()
	_sheet("sheet", at)
	_pin(at + Vector2(SHEET.x * 0.5, 6), hash(id) / 3)
	_face(q["who"], Rect2(at + Vector2(22, 24), Vector2(96, 96)))
	s.text_fit(at.x + 132, at.y + 24, SHEET.x - 154, q["title"], "mid", INK)
	var y := s.wrap_text(at.x + 132, at.y + 52, SHEET.x - 156, q["text"], "body", INK, 17.0)
	s.text(at.x + 132, y + 4, "- %s" % q["who"], "body", FAINT)
	y = at.y + 146
	s.rect(Rect2(at.x + 22, y - 8, SHEET.x - 44, 1), Color(0.35, 0.22, 0.2, 0.25))
	if q["kind"] == "errand":
		s.text(at.x + 22, y + 2, "Find %s and have a word. That's all there is to it." % q["to"], "body", INK)
	elif q["kind"] == "hunt":
		s.text(at.x + 22, y + 2, "Beaten: %d of %d. Then tell %s." % [world.board.beaten(id), int(q["n"]), q["who"]], "body", INK)
	else:
		for p in world.board.parts(id):
			_icon(p[0], Rect2(at.x + 22, y, 24, 24))
			var name_of: String = "Fish, any kind" if p[0] == ShopData.ANY_FISH else world._item_name(p[0])
			var enough: bool = int(p[1]) >= int(p[2])
			s.text(at.x + 54, y + 5, name_of, "body", INK)
			s.text_right(at.x + 270, y + 5, "%d / %d" % [p[1], p[2]], "body", STAMP["done"] if enough else ShipScreen.ORANGE)
			y += 28
		if _big(id):
			s.wrap_text(at.x + 290, at.y + 148, SHEET.x - 312, "Bring it a bit at a time if you like.", "label", FAINT, 14.0)
	var foot := at.y + SHEET.y - 88
	s.text(at.x + 22, foot, "Pays %d credits" % world.board.pay(id), "strong", ShipScreen.OCHRE)
	if q.has("gift"):
		for item in q["gift"]:
			_icon(item, Rect2(at.x + 170, foot - 4, 24, 24))
			s.text(at.x + 200, foot + 1, "+ %d %s" % [int(q["gift"][item]), world._item_name(item)], "body", INK)
	s.text(at.x + 22, foot + 20, "%s will think well of you for it, too." % (q["who"] if q["kind"] != "errand" else "%s and %s" % [q["who"], q["to"]]), "label", FAINT)
	var row := at.y + SHEET.y - 42
	if state == "":
		s.solid_button("take", Rect2(at.x + 22, row, 120, 28), "Take it on")
		s.button("back", Rect2(at.x + 152, row, 100, 28), "Leave it up")
	else:
		s.button("back", Rect2(at.x + 22, row, 100, 28), "Back")
		_stamp(id, Vector2(at.x + SHEET.x - 40, row + 5))


func _mouse_used() -> bool:
	return screen.hover_id.begins_with("note/")


func _face(who: String, r: Rect2) -> void:
	screen.rect(r.grow(2), Color("8a6656"))
	screen.rect(r, Color("d9cbb4"))
	var strip: Texture2D = world.persons[who]["portrait"] if world.persons.has(who) else null
	if strip != null:
		screen.texture(strip, r, Rect2(0, 0, strip.get_height(), strip.get_height()))


func _icon(item: String, r: Rect2) -> void:
	var id := "cave_trout" if item == ShopData.ANY_FISH else item
	var tex: Texture2D = world.items_tex
	if tex == null or not ItemData.ITEMS.has(id):
		return
	var cell: int = tex.get_height()
	screen.texture(tex, r, Rect2(int(ItemData.ITEMS[id]["icon"]) * cell, 0, cell, cell))
