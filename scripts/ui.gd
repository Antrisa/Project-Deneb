extends Control
# The hotbar (always on screen) and the menu (Tab or I): Inventory, Crafting, Map, Friends.
# Everything is drawn in _draw(); main.gd passes key presses to handle_input() while the menu is open.

const ItemData = preload("res://scripts/item_data.gd")
const MapData = preload("res://scripts/map_data.gd")
const NpcData = preload("res://scripts/npc_data.gd")

const SLOT := 18
const COLS := 8
const TABS := ["Pack", "Crafting", "Map", "Friends", "Journal"]
const TAB_W := 59.0
const HELP := [
	"Click: pick up, then again to put down or swap.    Click a page name or press 1-5.    Esc: close",
	"Click a recipe to craft it.    Click a page name or press 1-5.    Esc: close",
	"Point at a dot to see what is there.    You: red.  Residents: blue.    Esc: close",
	"One heart is 100 friendship. Talk each day and do requests.    Esc or click outside: close",
	"J opens this page.    Esc or click outside: close",
]
const PANEL := Rect2(10, 10, 300, 162)
const MAP_ORIGIN := Vector2(16, 32)
const HEART_POINTS := 100          # friendship points per heart (main.gd FRIEND_PER_HEART)
const DIM := Color(0.6, 0.7, 0.85)
const GOLD := Color(1.0, 0.824, 0.498)
const EDGE := Color(0.4, 0.5, 0.7)

var world                    # main.gd
var open := false
var tab := 0
var cursor := 0              # inventory slot under the cursor
var held := -1               # slot picked up to move, or -1
var craft_cursor := 0

var _font: Font
var _items_tex: Texture2D
var _hearts_tex: Texture2D
var _map_tex: Texture2D
var _panel_tex: Texture2D     # art/ui_panel.png: a 3x3 grid, stretched to fit
var _slot_tex: Texture2D      # art/ui_slot.png: empty, selected, being moved
var _tab_tex: Texture2D       # art/ui_tab.png: not chosen, chosen
var _blink := 0.0
var _last_mouse := Vector2(-1, -1)
var recap_open := false      # the end-of-day summary is showing
var _recap := {}


func _ready() -> void:
	_font = ThemeDB.fallback_font
	_items_tex = load("res://art/items.png")
	_panel_tex = load("res://art/ui_panel.png")
	_slot_tex = load("res://art/ui_slot.png")
	_tab_tex = load("res://art/ui_tab.png")
	_hearts_tex = load("res://art/hearts.png")
	_map_tex = load("res://art/station_map.png")
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size = Vector2(320, 180)


func _process(delta: float) -> void:
	_blink += delta
	# Moving the mouse moves the cursor in the menu (the keyboard still works too).
	if open:
		var at: Vector2 = mouse()
		if at != _last_mouse:
			_last_mouse = at
			if tab == 0:
				var slot: int = _inventory_slot_at(at)
				if slot != -1:
					cursor = slot
			elif tab == 1:
				var recipe: int = _recipe_at(at)
				if recipe != -1:
					craft_cursor = recipe
	queue_redraw()


# ---------------------------------------------------------------- mouse

func mouse() -> Vector2:
	return get_local_mouse_position()


func _hotbar_origin() -> Vector2:
	return Vector2(320 - 4 - COLS * SLOT, 180 - 2 - SLOT)


func hotbar_slot_at(at: Vector2) -> int:
	var origin: Vector2 = _hotbar_origin()
	if at.y < origin.y or at.y >= origin.y + SLOT or at.x < origin.x:
		return -1
	var slot: int = int((at.x - origin.x) / SLOT)
	return slot if slot < COLS else -1


func _menu_button_rect() -> Rect2:
	var origin: Vector2 = _hotbar_origin()
	return Rect2(origin.x - 24, origin.y, 22, SLOT)


func menu_button_at(at: Vector2) -> bool:
	return _menu_button_rect().has_point(at)


func _inventory_slot_pos(i: int) -> Vector2:
	var col: int = i % COLS
	var row: int = i / COLS
	var gap: int = 6 if row > 0 else 0
	return Vector2(80, 38) + Vector2(col * 20, row * 20 + gap)


func _inventory_slot_at(at: Vector2) -> int:
	for i in world.slots.size():
		if Rect2(_inventory_slot_pos(i), Vector2(SLOT, SLOT)).has_point(at):
			return i
	return -1


func _recipe_at(at: Vector2) -> int:
	for i in ItemData.RECIPES.size():
		if Rect2(16, 36.0 + i * 26.0, 288, 22).has_point(at):
			return i
	return -1


# A click while the menu is open.
func handle_click(button: int) -> void:
	if button != MOUSE_BUTTON_LEFT:
		return
	var at: Vector2 = mouse()
	if not PANEL.has_point(at):
		open = false
		held = -1
		world.sfx("click", 0.8)
		return
	if at.y >= 13.0 and at.y <= 26.0:
		for i in TABS.size():
			var x: float = 16.0 + i * TAB_W
			if at.x >= x - 3.0 and at.x < x + TAB_W - 5.0:
				tab = i
				held = -1
				world.sfx("crew_order", 1.2, -4.0)
		return
	if tab == 0:
		var slot: int = _inventory_slot_at(at)
		if slot != -1:
			cursor = slot
			_pick_or_put()
	elif tab == 1:
		var recipe: int = _recipe_at(at)
		if recipe != -1:
			craft_cursor = recipe
			world.craft(recipe)


func _pick_or_put() -> void:
	if held == -1:
		var item: String = world.slots[cursor]
		if item != "":
			held = cursor
			world.sfx("click", 1.2)
	else:
		world.swap_slots(held, cursor)
		held = -1
		world.sfx("click", 0.9)


func show_menu(page: int = -1) -> void:
	open = true
	held = -1
	if page >= 0:
		tab = page


# The end-of-day summary. lines is [[where the credits came from, amount], ...].
func show_recap(day_done: int, lines: Array, net: int, total: int, talked: int) -> void:
	_recap = {"day": day_done, "lines": lines, "net": net, "total": total, "talked": talked}
	recap_open = true
	open = false


# ---------------------------------------------------------------- input (menu open)

func handle_input(event: InputEvent) -> void:
	if event.is_action_pressed("menu") or event.is_action_pressed("cancel") or (event.is_action_pressed("journal") and tab == 4):
		open = false
		held = -1
		world.sfx("click", 0.8)
		return
	if event.is_action_pressed("journal"):
		tab = 4
		held = -1
		return
	var key_event := event as InputEventKey
	if key_event != null and key_event.pressed and not key_event.echo:
		var key: int = key_event.physical_keycode
		if key >= KEY_1 and key <= KEY_5:
			tab = key - KEY_1
			held = -1
			world.sfx("crew_order", 1.2, -4.0)
			return
	if tab == 0:
		_inventory_input(event)
	elif tab == 1:
		_crafting_input(event)


func _inventory_input(event: InputEvent) -> void:
	var count: int = world.slots.size()
	if event.is_action_pressed("move_left", true):
		cursor = cursor - 1 if cursor % COLS > 0 else cursor + COLS - 1
	elif event.is_action_pressed("move_right", true):
		cursor = cursor + 1 if cursor % COLS < COLS - 1 else cursor - (COLS - 1)
	elif event.is_action_pressed("move_up", true):
		if cursor >= COLS:
			cursor -= COLS
	elif event.is_action_pressed("move_down", true):
		if cursor + COLS < count:
			cursor += COLS
	elif event.is_action_pressed("interact"):
		_pick_or_put()


func _crafting_input(event: InputEvent) -> void:
	var count: int = ItemData.RECIPES.size()
	if event.is_action_pressed("move_up", true):
		craft_cursor = (craft_cursor + count - 1) % count
	elif event.is_action_pressed("move_down", true):
		craft_cursor = (craft_cursor + 1) % count
	elif event.is_action_pressed("interact"):
		world.craft(craft_cursor)


# ---------------------------------------------------------------- drawing

func _draw() -> void:
	if world == null:
		return
	if recap_open:
		_draw_recap()
	elif open:
		_draw_menu()
	elif not world.dialogue.active:
		_draw_hotbar()


func _txt(pos: Vector2, s: String, color: Color = Color.WHITE, font_size: int = 8) -> void:
	draw_string(_font, pos, s, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, color)


# Draws a picture laid out as a 3x3 grid so its corners stay sharp and the rest stretches.
func _nine(tex: Texture2D, r: Rect2, corner: float) -> void:
	var cw: float = tex.get_width() / 3.0
	var ch: float = tex.get_height() / 3.0
	var xs: Array = [r.position.x, r.position.x + corner, r.end.x - corner, r.end.x]
	var ys: Array = [r.position.y, r.position.y + corner, r.end.y - corner, r.end.y]
	for j in 3:
		for i in 3:
			var x0: float = xs[i]
			var x1: float = xs[i + 1]
			var y0: float = ys[j]
			var y1: float = ys[j + 1]
			draw_texture_rect_region(tex, Rect2(x0, y0, x1 - x0, y1 - y0), Rect2(i * cw, j * ch, cw, ch))


# Draws one picture of ui_tab.png (0 not chosen, 1 chosen); its middle third stretches sideways.
func _tab(r: Rect2, chosen: int) -> void:
	var fw: float = _tab_tex.get_width() / 2.0
	var third: float = fw / 3.0
	var h: float = _tab_tex.get_height()
	var xs: Array = [r.position.x, r.position.x + 4.0, r.end.x - 4.0, r.end.x]
	for i in 3:
		var x0: float = xs[i]
		var x1: float = xs[i + 1]
		draw_texture_rect_region(_tab_tex, Rect2(x0, r.position.y, x1 - x0, r.size.y), Rect2(chosen * fw + i * third, 0, third, h))


# state: 0 empty slot look, 1 selected, 2 being moved
func _draw_slot(pos: Vector2, item: String, state: int) -> void:
	var fw: float = _slot_tex.get_width() / 3.0
	draw_texture_rect_region(_slot_tex, Rect2(pos, Vector2(SLOT, SLOT)), Rect2(state * fw, 0, fw, _slot_tex.get_height()))
	if item == "":
		return
	var info: Dictionary = ItemData.ITEMS[item]
	var icon: int = info["icon"]
	# One art pixel to one screen pixel of the 640x360 picture: half an interface unit (24-pixel icons are 12 across).
	var isz: float = _items_tex.get_height() * 0.5
	draw_texture_rect_region(_items_tex, Rect2(pos + Vector2(9 - isz * 0.5, 9 - isz * 0.5), Vector2(isz, isz)), Rect2(icon * _items_tex.get_height(), 0, _items_tex.get_height(), _items_tex.get_height()))
	var q: int = ItemData.quality(item)        # silver or gold food (10 Dec): a little star in the corner
	if q > 0:
		draw_star(self, pos + Vector2(4, SLOT - 5), 3.2, Color(0.86, 0.9, 0.97) if q == 1 else Color(1.0, 0.78, 0.2))
	var n: int = world._own(item)
	if n > 1:
		var label: String = str(n)
		var w: float = 4.0 * label.length() + 1.0
		draw_rect(Rect2(pos + Vector2(SLOT - 1 - w, SLOT - 8), Vector2(w, 7)), Color(0, 0, 0, 0.65))
		_txt(pos + Vector2(SLOT - w, SLOT - 2), label, Color.WHITE, 6)


func _draw_hotbar() -> void:
	var origin: Vector2 = _hotbar_origin()
	for i in COLS:
		var item: String = world.slots[i]
		_draw_slot(origin + Vector2(i * SLOT, 0), item, 1 if i == world.selected else 0)
	# Health and energy: two bars above the hotbar (Stardew-style). Health was ten hearts until 11 Dec; it is 100 points
	# now. Each bar grows leftward with its max, up to twice its starting length (Z, 11 Dec: "grow both bars").
	var h_frac: float = clampf(float(world.hp) / float(maxi(1, world._max_hp())), 0.0, 1.0)
	var h_len: float = 79.0 * clampf(float(world._max_hp()) / float(world.MAX_HP), 1.0, 2.0)
	var hbar := Rect2(315 - h_len, origin.y - 9, h_len, 4)
	draw_rect(hbar.grow(1), Color(0.05, 0.05, 0.08, 0.8))
	draw_rect(Rect2(hbar.position, Vector2(hbar.size.x * h_frac, hbar.size.y)), Color(0.85, 0.3, 0.35))
	_txt(Vector2(hbar.position.x - 9, hbar.position.y + 4), "H", DIM, 6)
	# It turns red when you are nearly worn out.
	var e_frac: float = clampf(float(world.energy) / float(world.max_energy), 0.0, 1.0)
	var e_len: float = 79.0 * clampf(float(world.max_energy) / float(world.MAX_ENERGY), 1.0, 2.0)
	var bar := Rect2(315 - e_len, origin.y - 16, e_len, 4)
	draw_rect(bar.grow(1), Color(0.05, 0.05, 0.08, 0.8))
	draw_rect(Rect2(bar.position, Vector2(bar.size.x * e_frac, bar.size.y)), Color(0.9, 0.3, 0.25) if e_frac < 0.2 else Color(0.55, 0.9, 0.4))
	_txt(Vector2(bar.position.x - 9, bar.position.y + 4), "E", DIM, 6)
	# A small button to open the menu with the mouse.
	var button: Rect2 = _menu_button_rect()
	_tab(button, 0)
	_txt(button.position + Vector2(3, 12), "Menu", DIM, 6)
	var chosen: String = world.slots[world.selected]
	if chosen != "":
		var info: Dictionary = ItemData.ITEMS[chosen]
		var item_name: String = info["name"]
		_txt(origin + Vector2(1, -3), item_name, GOLD, 6)


func _draw_menu() -> void:
	_nine(_panel_tex, PANEL, 8.0)
	for i in TABS.size():
		var x: float = 16.0 + i * TAB_W
		_tab(Rect2(x - 3, 13, TAB_W - 4.0, 13), 1 if i == tab else 0)
		var tab_name: String = TABS[i]
		_txt(Vector2(x, 22), "%d %s" % [i + 1, tab_name], Color.WHITE if i == tab else DIM)
	draw_line(Vector2(10, 27), Vector2(310, 27), Color("7fd4ff"), 1.0)
	var help: String = HELP[tab]
	_txt(Vector2(16, 169), help, DIM, 6)
	if tab == 0:
		_draw_inventory()
	elif tab == 1:
		_draw_crafting()
	elif tab == 2:
		_draw_map()
	elif tab == 3:
		_draw_friends()
	else:
		_draw_journal()


func _draw_journal() -> void:
	var y := 40.0
	for entry in world.journal():
		var title: String = entry[0]
		var lines: Array = entry[1]
		var done: bool = entry[2]
		draw_rect(Rect2(18, y - 6, 5, 5), Color("7ee07a") if done else GOLD)
		_txt(Vector2(28, y), title, DIM if done else Color.WHITE)
		y += 9.0
		for line in lines:
			var text: String = line
			_txt(Vector2(28, y), text, DIM, 6)
			y += 8.0
		y += 5.0


func _draw_recap() -> void:
	draw_rect(Rect2(0, 0, 320, 180), Color(0.02, 0.03, 0.08, 0.8))
	var box := Rect2(70, 22, 180, 136)
	_nine(_panel_tex, box, 8.0)
	_txt(Vector2(82, 40), "Day %d is over" % int(_recap["day"]), GOLD, 10)
	var y := 56.0
	var lines: Array = _recap["lines"]
	if lines.is_empty():
		_txt(Vector2(82, y), "No credits came or went today.", DIM, 7)
		y += 10.0
	for entry in lines:
		var source: String = entry[0]
		var amount: int = entry[1]
		_txt(Vector2(82, y), source, Color.WHITE, 7)
		_txt(Vector2(206, y), "%+d" % amount, Color("b8f0b0") if amount > 0 else Color("f08a80"), 7)
		y += 9.0
		if y > 112.0:
			break
	draw_line(Vector2(82, 118), Vector2(238, 118), Color("7fd4ff"), 1.0)
	var net: int = _recap["net"]
	_txt(Vector2(82, 128), "Today", Color.WHITE)
	_txt(Vector2(206, 128), "%+d" % net, Color("b8f0b0") if net >= 0 else Color("f08a80"))
	_txt(Vector2(82, 138), "Credits", Color.WHITE)
	_txt(Vector2(206, 138), str(int(_recap["total"])), GOLD)
	_txt(Vector2(82, 147), "You talked to %d residents." % int(_recap["talked"]), DIM, 6)
	if int(_blink * 2.0) % 2 == 0:
		_txt(Vector2(190, 154), "Click", DIM, 6)


func _draw_inventory() -> void:
	_txt(Vector2(16, 50), "Hotbar", DIM, 6)
	_txt(Vector2(16, 76), "Pack", DIM, 6)
	_txt(Vector2(246, 50), "%d credits" % world.credits, GOLD)
	for i in world.slots.size():
		var state := 0
		if i == held:
			state = 2
		if i == cursor:
			state = 1
		var item: String = world.slots[i]
		_draw_slot(_inventory_slot_pos(i), item, state)
	var under: String = world.slots[cursor]
	if under != "":
		var info: Dictionary = ItemData.ITEMS[under]
		_txt(Vector2(16, 122), "%s   x%d" % [info["name"], world._own(under)], GOLD)
		var desc: String = info["desc"]
		draw_multiline_string(_font, Vector2(16, 132), desc, HORIZONTAL_ALIGNMENT_LEFT, 288, 6, 3, Color.WHITE)
	elif held != -1:
		_txt(Vector2(16, 122), "Click where to put it.", DIM, 6)


func _draw_crafting() -> void:
	for i in ItemData.RECIPES.size():
		var recipe: Dictionary = ItemData.RECIPES[i]
		var makes: String = recipe["makes"]
		var needs: Dictionary = recipe["needs"]
		var y: float = 36.0 + i * 26.0
		_draw_slot(Vector2(18, y), makes, 1 if i == craft_cursor else 0)
		var info: Dictionary = ItemData.ITEMS[makes]
		var item_name: String = info["name"]
		_txt(Vector2(42, y + 8), item_name, Color.WHITE if i == craft_cursor else DIM)
		var ok := true
		var parts := PackedStringArray()
		for item in needs:
			var need: int = needs[item]
			var have: int = world.count_of(item)
			if have < need:
				ok = false
			var need_info: Dictionary = ItemData.ITEMS[item]
			parts.append("%d %s (you have %d)" % [need, need_info["name"], have])
		_txt(Vector2(42, y + 16), "Needs " + ", ".join(parts), Color("b8f0b0") if ok else Color("f08a80"), 6)
	_txt(Vector2(16, 150), "Ore becomes bars in ore processing on the Engineering Level. Bars become parts here.", DIM, 6)


func _map_point(area_name: String, tx: float, ty: float) -> Vector2:
	# Rooms that are their own small map are shown at their door on the level they belong to.
	if MapData.MAP_PARENT.has(area_name):
		var parent: Array = MapData.MAP_PARENT[area_name]
		var parent_area: String = parent[0]
		return _map_point(parent_area, float(parent[1]), float(parent[2]))
	if not MapData.MAP_LAYOUT.has(area_name):
		return MAP_ORIGIN
	var layout: Array = MapData.MAP_LAYOUT[area_name]
	var scale_px: float = layout[2]
	return MAP_ORIGIN + Vector2(float(layout[0]) + tx * scale_px, float(layout[1]) + ty * scale_px)


func _draw_map() -> void:
	draw_texture(_map_tex, MAP_ORIGIN)
	for t in MapData.MAP_TITLES:
		var title: String = t[0]
		_txt(MAP_ORIGIN + Vector2(float(t[1]), float(t[2])), title, Color("9fdcff"), 6)
	var at: Vector2 = mouse()
	var near := ""
	var near_at := Vector2.ZERO
	for mark in MapData.MAP_MARKS:
		var mark_area: String = mark[1]
		var p: Vector2 = _map_point(mark_area, float(mark[2]), float(mark[3]))
		draw_rect(Rect2(p - Vector2(1.5, 1.5), Vector2(3, 3)), GOLD)
		if p.distance_to(at) <= 5.0:
			near = mark[4]
			near_at = p
	for r in world.residents:
		var r_area: String = r.area
		var r_tile: Vector2i = r.tile
		var rp: Vector2 = _map_point(r_area, r_tile.x, r_tile.y)
		draw_rect(Rect2(rp - Vector2(1, 1), Vector2(2, 2)), Color("7fd4ff"))
	var here: Vector2i = world.player_tile()
	var area_now: String = world.current_area
	var pp: Vector2 = _map_point(area_now, here.x, here.y)
	if int(_blink * 3.0) % 2 == 0:
		draw_rect(Rect2(pp - Vector2(2, 2), Vector2(4, 4)), Color.WHITE)
	draw_rect(Rect2(pp - Vector2(1, 1), Vector2(2, 2)), Color("ff6b6b"))
	if near != "":
		var w: float = _font.get_string_size(near, HORIZONTAL_ALIGNMENT_LEFT, -1, 7).x + 6.0
		var tip := Vector2(clampf(near_at.x - w / 2.0, 12.0, 308.0 - w), near_at.y - 13.0)
		draw_rect(Rect2(tip, Vector2(w, 10)), Color(0.04, 0.06, 0.12, 0.95))
		draw_rect(Rect2(tip, Vector2(w, 10)), GOLD, false, 1.0)
		_txt(tip + Vector2(3, 8), near, Color.WHITE, 7)


func _draw_friends() -> void:
	# All 35 residents, including the Everlight arrivals, fit above the help line.
	var rows := ceili(NpcData.PEOPLE.size() / 4.0)
	var pitch := mini(16, 132 / rows)
	var icon := float(pitch - 2)
	var i := 0
	for who in NpcData.PEOPLE:
		if not world.persons.has(who):
			continue
		var st: Dictionary = world.persons[who]
		var x: float = 15.0 + (i / rows) * 73.0
		var y: float = 32.0 + (i % rows) * pitch
		var portrait: Texture2D = st["portrait"]
		var side: float = portrait.get_height()      # each picture is square; the first is neutral
		draw_texture_rect_region(portrait, Rect2(x, y, icon, icon), Rect2(0, 0, side, side))
		draw_rect(Rect2(x - 0.5, y - 0.5, icon + 1, icon + 1), EDGE, false, 1.0)
		var met: bool = st["met"]
		var shown_name: String = who if met else "???"
		_txt(Vector2(x + 16, y + 6), shown_name, Color.WHITE if met else DIM, 7)
		var points: int = st["friendship"]
		var hearts: int = mini(10, points / HEART_POINTS)
		for h in 10:
			draw_texture_rect_region(_hearts_tex, Rect2(x + 16 + h * 5.5, y + 8, 5, 4.5), Rect2(0.0 if h < hearts else _hearts_tex.get_width() / 2.0, 0, _hearts_tex.get_width() / 2.0, _hearts_tex.get_height()))
		if st["talked_today"]:
			draw_rect(Rect2(x + icon - 4, y + 1, 3, 3), Color("7ee07a"))      # green dot: talked to today
		i += 1


# A five-pointed star (quality marks), outlined dark so it shows on any icon.
static func draw_star(on: CanvasItem, at: Vector2, r: float, color: Color) -> void:
	var pts := PackedVector2Array()
	for i in 10:
		var a: float = -PI / 2.0 + i * PI / 5.0
		pts.append(at + Vector2(cos(a), sin(a)) * (r if i % 2 == 0 else r * 0.45))
	var rim := PackedVector2Array()
	for p in pts:
		rim.append(at + (p - at) * 1.35)
	on.draw_colored_polygon(rim, Color(0.12, 0.08, 0.05, 0.9))
	on.draw_colored_polygon(pts, color)
