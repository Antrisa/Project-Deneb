extends Node
# Building the hotel from the management desk (Zachary, 30 Nov 2026): "have it in the hotel manegers desk to build
# so you dont have to walk around to build rooms and place furniture ... it way eaiser to build it zoomed out".
#   - "Build" on the desk's Rooms tab (scripts/hotel.gd desk_tabs) opens it. The camera pulls back over the whole
#     hotel, like Stardew's building placement with Robin, and WASD or the arrow keys move it about. The wheel
#     zooms between one and two screen pixels an art pixel. The clock stands still meanwhile.
#   - Along the bottom: every hotel piece (walls, doors, furniture: hotel.gd FURNITURE). Click one, or Tab and the
#     number keys. Each says how many you have, or MAKE when you can build one from materials.
#   - Click a tile: one piece goes down there (one wall per click). It comes from your pack, then the desk's own
#     storage (hotel.gd DESK_STORE, filled like a chest), and when you have none made it's built on the spot from
#     its recipe's materials, from your pack and then the desk. A recipe that makes two (walls) leaves the other in
#     your pack. Right-click a piece to pick it back up into your pack.
#   - Every closed room with a door shows a little box over it, as in RimWorld: its grade and its stars, or what it
#     still needs.
#   - Esc or Q, or Done, goes back to the desk. Building by hand (main.gd _build) still works.
# The world side (the tiles, the see-through piece under the pointer, the rooms' floors) is drawn in world space on
# a layer that follows the camera; the panels are a ShipScreen page (ui/ship_screen.gd), like the ship screens.

const ShipScreen = preload("res://ui/ship_screen.gd")
const ItemData = preload("res://scripts/item_data.gd")
const MapData = preload("res://scripts/map_data.gd")
const HotelScript = preload("res://scripts/hotel.gd")

const TILE := 16
const ART := 2.0 / 3.0
const PAN_SPEED := 300.0             # screen units a second, so the view moves at the same pace at any zoom
const ROOMS_EVERY := 0.5             # seconds between re-reading the rooms (co-op: the other player builds too)
const UI_TOP := 42.0                 # page pixels the bar along the top covers (_paint)
const UI_BOTTOM := 116.0             # ... and the pieces along the bottom (_paint_palette)
const TIER_COLOR := {"Luxurious": Color("b8862a"), "Comfortable": Color("4f8a5d"), "Decent": Color("595e55"),
	"Shabby": Color("a4472f")}
const FITS := Color(0.45, 1.0, 0.55)
const BLOCKED := Color(1.0, 0.35, 0.3)

var world                            # main.gd
var open := false
var piece := "hotel_wall"
var cam: Camera2D
var screen: ShipScreen
var _hud: CanvasLayer
var _over: CanvasLayer
var _ghost: Node2D
var _zoom_step := 1                  # 1: one screen pixel an art pixel; 2: two
var _hover := Vector2i(-9999, -9999) # the tile under the pointer, in the world
var _over_ui := false
var _rooms: Array = []               # [{"room", "grade", "at": world centre, "n": its number}]
var _rooms_t := 0.0
var _msg := ""
var _msg_t := 0.0
var _tex := {}


func _ready() -> void:
	_over = CanvasLayer.new()
	_over.layer = 1
	_over.follow_viewport_enabled = true          # draws in world space, over the station, under the panels
	add_child(_over)
	_ghost = Node2D.new()
	_ghost.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_ghost.draw.connect(_draw_world)
	_over.add_child(_ghost)
	_hud = CanvasLayer.new()
	_hud.layer = 14
	add_child(_hud)
	screen = ShipScreen.new()
	screen.fill = true
	screen.paint = Callable(self, "_paint")
	screen.on_click = Callable(self, "_click")
	_hud.add_child(screen)
	_over.visible = false
	_hud.visible = false


# ---------------------------------------------------------------- opening and closing

func start() -> void:
	if open or world.current_area != "hotel":
		return
	open = true
	if world.datapad != null:
		world.datapad.open_page("HUD")          # the desk's page closes
	cam = Camera2D.new()
	cam.position = world.player.position
	world.add_child(cam)
	_zoom_step = 1
	_apply_zoom()
	cam.make_current()
	if not HotelScript.FURNITURE.has(piece) or not _offered(piece):
		piece = "hotel_wall"
	_refresh_rooms()
	_over.visible = true
	_hud.visible = true
	_old_labels(false)                          # the zone name and the ship count would sit over the hotel
	_msg = ""
	world.sfx("datapad_open")


func close() -> void:
	if not open:
		return
	open = false
	world.player._cam.make_current()
	if is_instance_valid(cam):
		cam.queue_free()
	cam = null
	_over.visible = false
	_hud.visible = false
	_old_labels(true)
	world.sfx("click")
	world.shops.open_later("Hotel")             # back to the desk


# main.gd's own labels (the zone's name, "Ship 0/3") on their layer, hidden while you build.
func _old_labels(on: bool) -> void:
	if world.hud_zone != null and world.hud_zone.get_parent() is CanvasLayer:
		(world.hud_zone.get_parent() as CanvasLayer).visible = on


# One screen pixel an art pixel at step 1 (two at step 2), whatever the window's size: sharp, and as much of the
# hotel as fits. Never closer than the game's own view.
func _zoom() -> float:
	var stretch: float = maxf(1.0, world.get_viewport().get_screen_transform().get_scale().x)
	var one: float = minf(1.0 / (stretch * ART), world.CAMERA_ZOOM / 2.0)
	return minf(one * _zoom_step, world.CAMERA_ZOOM)


func _apply_zoom() -> void:
	if cam != null:
		cam.zoom = Vector2.ONE * _zoom()
		_clamp_cam()


# The hotel's size in world units, and the camera kept inside it (centred where the view is the bigger).
func _map_size() -> Vector2:
	var rows: Array = MapData.AREAS["hotel"]["floor"]
	return Vector2(str(rows[0]).length() * TILE, rows.size() * TILE)


# 30 Nov (Zachary: "i cant pan any further down than this so i can built on the bottom of hotel its covered by the
# Ui"): the view may run past the hotel's top and bottom edges by as much as the bar and the pieces cover, and a
# tile more, so every row can be brought into the clear middle of the screen.
func _clamp_cam() -> void:
	var view: Vector2 = world.get_viewport().get_visible_rect().size / cam.zoom
	var size := _map_size()
	var page_h: float = maxf(1.0, screen.page.y)
	var under_top: float = view.y * UI_TOP / page_h + TILE          # world units hidden by the bar along the top
	var under_bottom: float = view.y * UI_BOTTOM / page_h + TILE    # ... and by the pieces along the bottom
	var p := cam.position
	p.x = size.x * 0.5 if view.x >= size.x else clampf(p.x, view.x * 0.5, size.x - view.x * 0.5)
	var lo: float = view.y * 0.5 - under_top
	var hi: float = size.y - view.y * 0.5 + under_bottom
	p.y = (lo + hi) * 0.5 if lo > hi else clampf(p.y, lo, hi)
	cam.position = p


# ---------------------------------------------------------------- each frame

func _process(delta: float) -> void:
	if not open:
		return
	if world.current_area != "hotel":
		close()
		return
	var move := Vector2(Input.get_axis("move_left", "move_right"), Input.get_axis("move_up", "move_down"))
	if move != Vector2.ZERO:
		cam.position += move.normalized() * PAN_SPEED * delta / cam.zoom.x
		_clamp_cam()
	var m: Vector2 = cam.get_global_mouse_position()
	_hover = Vector2i(floori(m.x / TILE), floori(m.y / TILE))
	_over_ui = screen.hover_id != ""
	_rooms_t -= delta
	if _rooms_t <= 0.0:
		_refresh_rooms()
	_msg_t = maxf(0.0, _msg_t - delta)
	screen.redraw()
	_ghost.queue_redraw()


func handle_input(event: InputEvent) -> void:
	if event.is_action_pressed("cancel"):
		close()
		return
	if event.is_action_pressed("menu"):          # Tab: the next piece (Shift+Tab, the one before)
		var k := event as InputEventKey
		_cycle(-1 if k != null and k.shift_pressed else 1)
		return
	var key := event as InputEventKey
	if key != null and key.pressed and not key.echo:
		var n: int = -1
		if key.physical_keycode >= KEY_1 and key.physical_keycode <= KEY_9:
			n = key.physical_keycode - KEY_1
		elif key.physical_keycode == KEY_0:
			n = 9
		var list := _pieces()
		if n >= 0 and n < list.size():
			piece = str(list[n])
			world.sfx("hotbar", 1.0, -4.0)


func _click(id: String, _at: Vector2, button: int) -> void:
	if button == MOUSE_BUTTON_WHEEL_UP or button == MOUSE_BUTTON_WHEEL_DOWN:
		var was := _zoom_step
		_zoom_step = clampi(_zoom_step + (1 if button == MOUSE_BUTTON_WHEEL_UP else -1), 1, 2)
		if _zoom_step != was:
			_apply_zoom()
		return
	if id == "done":
		close()
	elif id.begins_with("piece:"):
		piece = id.substr(6)
		world.sfx("hotbar", 1.0, -4.0)
	elif id == "":
		if button == MOUSE_BUTTON_LEFT:
			_place(_hover)
		elif button == MOUSE_BUTTON_RIGHT:
			_pick_up(_hover)


func _cycle(by: int) -> void:
	var list := _pieces()
	var i: int = maxi(0, list.find(piece))
	piece = str(list[posmod(i + by, list.size())])
	world.sfx("hotbar", 1.0, -4.0)


func _say(s: String) -> void:
	_msg = s
	_msg_t = 2.5


# ---------------------------------------------------------------- the pieces and where they come from

# The pieces on offer: every hotel piece, but the heirloom chair only once Tobbin has taught it (or you have one).
func _pieces() -> Array:
	var out: Array = []
	for id in HotelScript.FURNITURE:
		if _offered(str(id)):
			out.append(str(id))
	return out


func _offered(id: String) -> bool:
	var r: Dictionary = _recipe(id)
	if r.has("learn") and not world._flag(str(r["learn"])):
		return _have(id) > 0
	return true


func _recipe(id: String) -> Dictionary:
	for r in ItemData.RECIPES:
		if str(r["makes"]) == id:
			return r
	return {}


func _desk() -> Dictionary:
	return world.chest_items(HotelScript.DESK_STORE)


# Ready-made pieces in your pack and the desk.
func _have(id: String) -> int:
	return int(world._count(id)) + int(_desk().get(id, 0))


# Materials count from both too.
func _material(id: String) -> int:
	return int(world._count(id)) + int(_desk().get(id, 0))


func _can_make(id: String) -> bool:
	var r: Dictionary = _recipe(id)
	if r.is_empty() or (r.has("learn") and not world._flag(str(r["learn"]))):
		return false
	var needs: Dictionary = r["needs"]
	for m in needs:
		if _material(str(m)) < int(needs[m]):
			return false
	return true


# Take n of something, from your pack first and then the desk.
func _take(id: String, n: int) -> void:
	var from_pack: int = mini(n, int(world._count(id)))
	if from_pack > 0:
		world._give(id, -from_pack)
	var rest: int = n - from_pack
	if rest > 0:
		var desk: Dictionary = _desk().duplicate()
		desk[id] = int(desk.get(id, 0)) - rest
		if int(desk[id]) <= 0:
			desk.erase(id)
		world.chests[HotelScript.DESK_STORE] = desk


# One piece to set down: a made one, or one built from materials now. "" when it worked, else why not.
func _use_one(id: String) -> String:
	if _have(id) > 0:
		_take(id, 1)
		return ""
	var r: Dictionary = _recipe(id)
	if r.is_empty():
		return "You haven't got a %s" % _name(id).to_lower()
	if r.has("learn") and not world._flag(str(r["learn"])):
		return "%s has to teach you this one first" % str(r.get("teacher", "Someone"))
	if not _can_make(id):
		return "Not enough to make one: " + _needs_text(id)
	var needs: Dictionary = r["needs"]
	for m in needs:
		_take(str(m), int(needs[m]))
	var made: int = int(r.get("n", 1))
	if made > 1:
		world._give(id, made - 1)               # a pair of walls: the other goes in your pack
	return ""


func _needs_text(id: String) -> String:
	var r: Dictionary = _recipe(id)
	if r.is_empty():
		return "it isn't made, only bought"
	var parts: Array = []
	var needs: Dictionary = r["needs"]
	for m in needs:
		parts.append("%d %s (%d)" % [int(needs[m]), _name(str(m)).to_lower(), _material(str(m))])
	return ", ".join(parts)


func _name(id: String) -> String:
	return str(ItemData.ITEMS.get(id, {}).get("name", id.capitalize()))


# ---------------------------------------------------------------- placing and picking up

func _place(t: Vector2i) -> void:
	var why: String = world.place_blocked(piece, t)
	if why == "":
		why = _use_one(piece)
	if why != "":
		world.sfx("deny")
		_say(why)
		return
	world.place_piece(piece, t)
	world.sfx("crate_hit", 1.1, -6.0)
	_refresh_rooms()


# The hotel piece whose tiles cover t: furniture over a rug, so a right-click takes the furniture first.
func _piece_at(t: Vector2i) -> String:
	var found := ""
	for key in world.placed_nodes:
		var info: Dictionary = world.placed_nodes[key]
		var th: Dictionary = info["thing"]
		if str(th["area"]) != "hotel" or not HotelScript.FURNITURE.has(str(th["item"])):
			continue
		if not (info["tiles"] as Array).has(t):
			continue
		if found == "" or _is_rug(str(world.placed_nodes[found]["thing"]["item"])):
			found = str(key)
	return found


func _is_rug(id: String) -> bool:
	var spec: Dictionary = HotelScript.FURNITURE.get(id, {})
	return bool(spec.get("walk", false)) and not bool(spec.get("door", false))


func _pick_up(t: Vector2i) -> void:
	var key := _piece_at(t)
	if key == "":
		return
	var item: String = str(world.placed_nodes[key]["thing"]["item"])
	world._pick_up(key)
	if not world.placed_nodes.has(key):
		_say("Picked up: %s (in your pack)" % _name(item).to_lower())
	_refresh_rooms()


# ---------------------------------------------------------------- the rooms

func _refresh_rooms() -> void:
	_rooms_t = ROOMS_EVERY
	_rooms.clear()
	var list: Array = world.hotel.rooms()
	for i in list.size():
		var room: Dictionary = list[i]
		var sum := Vector2.ZERO
		for t in room["tiles"]:
			sum += Vector2(t) * TILE + Vector2(8, 8)
		var at: Vector2 = sum / maxf(1.0, float(room["tiles"].size()))
		_rooms.append({"room": room, "grade": world.hotel.grade(room), "at": at, "n": i + 1})


# A world position on the page (for the room boxes).
func _page_at(p: Vector2) -> Vector2:
	return screen.page_from_local(world.get_viewport().get_canvas_transform() * p)


# ---------------------------------------------------------------- drawing: the world

func _art(art_name: String) -> Texture2D:
	if not _tex.has(art_name):
		var path := "res://art/lunar/%s.png" % art_name
		_tex[art_name] = load(path) if ResourceLoader.exists(path) else null
	return _tex[art_name]


func _draw_world() -> void:
	if not open:
		return
	var g := _ghost
	# the guest wings, where closed rooms count as guest rooms
	for z in MapData.AREAS["hotel"]["zones"]:
		if HotelScript.GUEST_WINGS.has(str(z[0])):
			var r := Rect2(Vector2(int(z[1]), int(z[2])) * TILE, Vector2(int(z[3]) - int(z[1]) + 1, int(z[4]) - int(z[2]) + 1) * TILE)
			g.draw_rect(r, Color(1, 1, 1, 0.35), false, 1.0)
	# each room's floor, washed in its grade's colour
	for e in _rooms:
		var tier: String = str(e["grade"]["tier"])
		var col: Color = TIER_COLOR.get(tier, Color.WHITE) if bool(e["grade"]["rentable"]) else BLOCKED
		col.a = 0.16
		for t in e["room"]["tiles"]:
			g.draw_rect(Rect2(Vector2(t) * TILE, Vector2(TILE, TILE)), col)
	if _over_ui:
		return
	# a few tiles of grid round the pointer
	var span := 4
	var grid := Color(1, 1, 1, 0.12)
	for i in range(-span, span + 2):
		var x: float = (_hover.x + i) * TILE
		var y: float = (_hover.y + i) * TILE
		g.draw_line(Vector2(x, (_hover.y - span) * TILE), Vector2(x, (_hover.y + span + 1) * TILE), grid)
		g.draw_line(Vector2((_hover.x - span) * TILE, y), Vector2((_hover.x + span + 1) * TILE, y), grid)
	# the piece under the pointer, if any: a right-click picks it up
	var under := _piece_at(_hover)
	if under != "":
		for t in world.placed_nodes[under]["tiles"]:
			g.draw_rect(Rect2(Vector2(t) * TILE, Vector2(TILE, TILE)), Color(1.0, 0.85, 0.3, 0.5), false, 1.0)
	# the piece you're about to set down, see-through, green where it fits and red where it doesn't
	var spec: Dictionary = HotelScript.FURNITURE.get(piece, {})
	if spec.is_empty():
		return
	var w: int = int(spec["w"])
	var h: int = int(spec["h"])
	var fits: bool = world.place_blocked(piece, _hover) == "" and (_have(piece) > 0 or _can_make(piece))
	var tint: Color = FITS if fits else BLOCKED
	g.draw_rect(Rect2(Vector2(_hover) * TILE, Vector2(w, h) * TILE), Color(tint, 0.25))
	g.draw_rect(Rect2(Vector2(_hover) * TILE, Vector2(w, h) * TILE), Color(tint, 0.8), false, 1.0)
	var tex := _art(str(spec["art"]))
	if tex != null:
		var fw: float = tex.get_width()
		var fh: float = tex.get_height()
		var strip := _art("anim/" + str(spec["art"]))
		if strip != null:
			tex = strip                                  # an animated prop: its first frame
		var size := Vector2(fw, fh) * ART
		var pos := Vector2(_hover.x * TILE + (w * TILE - size.x) * 0.5, (_hover.y + h) * TILE - size.y)
		g.draw_texture_rect_region(tex, Rect2(pos, size), Rect2(0, 0, fw, fh), Color(1, 1, 1, 0.6) if fits else Color(1, 0.6, 0.6, 0.5))


# ---------------------------------------------------------------- drawing: the panels

func _paint() -> void:
	var page: Vector2 = screen.page
	_paint_rooms(page)
	# the bar along the top: what this is and the keys
	var bar := Rect2(roundf(page.x / 2.0 - 280.0), 8, 560, 26)
	screen.frame(bar, Color("f0ede4"), Color("bdb4a5"), Color("fffdf7"), Color("d9d4c7"))
	screen.hit("panel", bar)
	screen.text(bar.position.x + 10, bar.position.y + 6, "Build", "strong", ShipScreen.INK)
	screen.text(bar.position.x + 62, bar.position.y + 9,
		"CLICK: PLACE    RIGHT-CLICK: PICK UP    WASD: MOVE    WHEEL: ZOOM    TAB: NEXT PIECE", "micro", ShipScreen.MUTED)
	screen.button("done", Rect2(bar.end.x - 62, bar.position.y + 3, 56, 20), "Done", false, "label")
	_paint_palette(page)
	if _msg_t > 0.0 and _msg != "":
		var w: float = screen.width(_msg, "label") + 20.0
		var r := Rect2(roundf(page.x / 2.0 - w / 2.0), page.y - 136, w, 22)
		screen.frame(r, Color("fbf1e6"), Color("c9a58a"))
		screen.text_center(r.get_center().x, r.position.y + 5, _msg, "label", ShipScreen.OCHRE)


# RimWorld's room boxes: the grade, and the stars or what it still needs.
func _paint_rooms(page: Vector2) -> void:
	for e in _rooms:
		var gr: Dictionary = e["grade"]
		var room: Dictionary = e["room"]
		var head: String = str(gr["tier"]) if bool(gr["rentable"]) else "Not a guest room yet"
		var sub := ""
		if room["tiles"].size() < HotelScript.MIN_TILES:
			sub = "TOO SMALL: %d TILES AT LEAST" % HotelScript.MIN_TILES
		elif not bool(gr["rentable"]):
			sub = "NEEDS A BED"
		else:
			sub = "ROOM %d   %.1f OF %.1f STARS" % [int(e["n"]), float(gr["total"]), HotelScript.ROOM_MAX]
			if not world.hotel.is_open(str(room["id"])):
				sub += "   CLOSED"
		var w: float = maxf(screen.width(head, "strong"), screen.width(sub, "micro")) + 16.0
		var c: Vector2 = _page_at(e["at"])
		var r := Rect2(roundf(c.x - w / 2.0), roundf(c.y - 17.0), w, 34)
		if r.end.x < 0 or r.end.y < 0 or r.position.x > page.x or r.position.y > page.y:
			continue
		screen.frame(r, Color(1.0, 0.99, 0.96, 0.92), Color("bdb4a5"))
		var col: Color = TIER_COLOR.get(str(gr["tier"]), ShipScreen.INK) if bool(gr["rentable"]) else ShipScreen.OCHRE
		screen.text_center(r.get_center().x, r.position.y + 4, head, "strong", col)
		screen.text_center(r.get_center().x, r.position.y + 21, sub, "micro", ShipScreen.MUTED)


# The pieces along the bottom, and a line about the one you're on (or pointing at).
func _paint_palette(page: Vector2) -> void:
	var list := _pieces()
	var panel := Rect2(12, page.y - 108, page.x - 24, 100)
	screen.frame(panel, Color("f0ede4"), Color("bdb4a5"), Color("fffdf7"), Color("d9d4c7"))
	screen.hit("panel", panel)
	var gap := 4.0
	var tw: float = floorf(minf(52.0, (panel.size.x - 16.0 - gap * (list.size() - 1)) / maxf(1.0, list.size())))
	var shown := piece
	for i in list.size():
		var id: String = str(list[i])
		var r := Rect2(panel.position.x + 8 + i * (tw + gap), panel.position.y + 30, tw, 62)
		var have: int = _have(id)
		var make: bool = have <= 0 and _can_make(id)
		screen.button("piece:" + id, r, "", id == piece, "micro", true)
		if screen.hovering(r):
			shown = id
		var info: Dictionary = ItemData.ITEMS.get(id, {})
		if not info.is_empty():
			var xf: Transform2D = screen.fit_into(Vector2(24, 24), Rect2(r.position + Vector2(0, 3), Vector2(r.size.x, 30)))
			screen.texture_xf(world.items_tex, xf, Rect2(int(info["icon"]) * 24, 0, 24, 24),
					Color.WHITE if have > 0 or make else Color(1, 1, 1, 0.4))
		screen.text_fit(r.position.x + 3, r.position.y + 36, r.size.x - 6, _name(id).to_upper(), "micro", ShipScreen.INK)
		var count := "x%d" % have if have > 0 else ("MAKE" if make else "NONE")
		var col: Color = ShipScreen.INK if have > 0 else (Color("4f8a5d") if make else Color("a8a69e"))
		screen.text_center(r.get_center().x, r.position.y + 48, count, "micro", col)
	# the line along the panel's top
	var spec: Dictionary = HotelScript.FURNITURE.get(shown, {})
	var line := _name(shown)
	var have_n: int = _have(shown)
	if have_n > 0:
		line += ": %d in your pack, %d in the desk" % [int(world._count(shown)), int(_desk().get(shown, 0))]
	elif not _recipe(shown).is_empty():
		line += ": made from " + _needs_text(shown)
	screen.text_fit(panel.position.x + 10, panel.position.y + 8, panel.size.x - 200, line, "label", ShipScreen.INK)
	var stats: Array = []
	if spec.get("bed", false):
		stats.append("BED")
	if float(spec.get("comfort", 0.0)) > 0.0:
		stats.append("COMFORT +%.2f" % float(spec["comfort"]))
	if float(spec.get("beauty", 0.0)) > 0.0:
		stats.append("BEAUTY +%.2f" % float(spec["beauty"]))
	if spec.get("wall", false):
		stats.append("CLOSES A ROOM")
	if spec.get("door", false):
		stats.append("EVERY ROOM NEEDS ONE")
	screen.text_right(panel.end.x - 10, panel.position.y + 11, "   ".join(stats), "micro", ShipScreen.MUTED)
	screen.rect(Rect2(panel.position.x + 6, panel.position.y + 25, panel.size.x - 12, 1), ShipScreen.RULE)
