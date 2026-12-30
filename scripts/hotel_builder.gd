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
#   - Every closed room with a door has its floor washed in its grade's colour. Point at one and a panel in the lower
#     left says its grade and stars, how its space, comfort and decoration rate ("Cramped" to "Very spacious"), and
#     what's holding it back, as in RimWorld.
#   - Esc or Q, or Done, goes back to the desk. Building by hand (main.gd _build) still works.
#   - Blueprint (30 Nov; "Plan" on the desk, or B here): lay out walls and doors for free, as see-through blue
#     outlines, and see the rooms they'd make graded before building anything. Right-click erases. "Build plan" puts
#     down every planned piece you have or can make, from your pack and then the desk; what's left stays planned.
#     The plan is saved with the hotel (hotel.gd plan).
# The world side (the tiles, the see-through piece under the pointer, the rooms' floors) is drawn in world space on
# a layer that follows the camera; the panels are a ShipScreen page (ui/ship_screen.gd), like the ship screens.

const ShipScreen = preload("res://ui/ship_screen.gd")
const ItemData = preload("res://scripts/item_data.gd")
const ShopData = preload("res://scripts/shop_data.gd")
const MapData = preload("res://scripts/map_data.gd")
const HotelScript = preload("res://scripts/hotel.gd")

const TILE := 16
const ART := 2.0 / 3.0
const PAN_SPEED := 300.0             # screen units a second, so the view moves at the same pace at any zoom
const ROOMS_EVERY := 0.5             # seconds between re-reading the rooms (co-op: the other player builds too)
# The room panel's words (RimWorld's "Cramped" to "Very spacious"): [at least this share of the most, word].
const SPACE_WORDS := [[1.0, "Very spacious"], [0.8, "Spacious"], [0.6, "Roomy"], [0.4, "Average"], [0.2, "Rather tight"],
	[0.0, "Cramped"]]
const COMFORT_WORDS := [[1.0, "Luxurious"], [0.75, "Cosy"], [0.5, "Comfortable"], [0.25, "Plain"], [0.0, "Uncomfortable"]]
const DECOR_WORDS := [[1.0, "Stunning"], [0.8, "Great"], [0.6, "Nice"], [0.4, "Decent"], [0.2, "Plain"], [0.0, "Shabby"]]
const UI_TOP := 70.0                 # page pixels the bars along the top cover (_paint; the blueprint bar too)
const PALETTE_SIZE := 8                # room for whole item names even with every recipe unlocked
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
var _rooms: Array = []               # [{"room", "grade", "n": its number, as on the desk's Rooms tab}]
var _rooms_t := 0.0
var _msg := ""
var _msg_t := 0.0
var _tex := {}
var blueprint := false
const PLAN := Color(0.45, 0.7, 1.0)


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

func start(plan_mode := false) -> void:
	if open or world.current_area != "hotel":
		return
	open = true
	blueprint = plan_mode
	if world.datapad != null:
		world.datapad.open_page("HUD")          # the desk's page closes
	cam = Camera2D.new()
	cam.position = world.player.position
	world.add_child(cam)
	_zoom_step = 1
	_apply_zoom()
	cam.make_current()
	if not HotelScript.FURNITURE.has(piece) or not _offered(piece) or (blueprint and not _plannable(piece)):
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
	if move == Vector2.ZERO and world.gamepad.active and world.gamepad.left.length() > world.gamepad.DEAD:
		move = world.gamepad.left
	if move != Vector2.ZERO:
		cam.position += move.normalized() * PAN_SPEED * delta / cam.zoom.x
		_clamp_cam()
	var m: Vector2 = ShipScreen.Gamepad.mouse_in_world(cam)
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
	if key != null and key.pressed and not key.echo and key.physical_keycode == KEY_B:
		_toggle_blueprint()
		return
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
	elif id == "blueprint":
		_toggle_blueprint()
	elif id == "buildplan":
		_build_plan()
	elif id == "palette/prev" or id == "palette/next":
		var list := _pieces()
		var page := _palette_page(list) + (1 if id == "palette/next" else -1)
		if page >= 0 and page * PALETTE_SIZE < list.size():
			piece = str(list[page * PALETTE_SIZE])
			world.sfx("hotbar", 1.0, -4.0)
	elif id.begins_with("piece:"):
		piece = id.substr(6)
		world.sfx("hotbar", 1.0, -4.0)
	elif id == "":
		if blueprint:
			if button == MOUSE_BUTTON_LEFT:
				_plan_at(_hover)
			elif button == MOUSE_BUTTON_RIGHT:
				_unplan_at(_hover)
		elif button == MOUSE_BUTTON_LEFT:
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
		if (not blueprint or _plannable(str(id))) and _offered(str(id)):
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
	return int(world._count(id)) + ShopData.pool_count(_desk(), id)


# Materials count from both too.
func _material(id: String) -> int:
	return _have(id)


func _can_make(id: String) -> bool:
	var r: Dictionary = _recipe(id)
	if r.is_empty() or (r.has("learn") and not world._flag(str(r["learn"]))):
		return false
	var needs: Dictionary = r["needs"]
	for m in needs:
		if _material(str(m)) < int(needs[m]):
			return false
	return true


# Keep starred goods when a plain one is available in either store.
# Within a grade the pack has priority. Take only the exact stacks chosen.
func _take(id: String, n: int) -> void:
	var stock := _desk()
	var desk := stock.duplicate()
	for grade in ShopData.pool_ids(id):
		var from_pack := mini(n, world._own(grade))
		if from_pack > 0 and world.take_stack(grade,from_pack):
			n -= from_pack
		var held := int(desk.get(grade,0))
		var used := mini(n, held)
		if used > 0:
			n -= used
			if used == held:
				desk.erase(grade)
			else:
				desk[grade] = held - used
		if n == 0:
			break
	if desk != stock:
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
		world._give(id, made - 1)               # spare pieces go in your pack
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
	world.sfx("build_place", randf_range(0.95, 1.05))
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


# ---------------------------------------------------------------- the blueprint (30 Nov)

func _plannable(id: String) -> bool:
	var spec: Dictionary = HotelScript.FURNITURE.get(id, {})
	return bool(spec.get("wall", false)) or bool(spec.get("door", false))


func _toggle_blueprint() -> void:
	blueprint = not blueprint
	if blueprint and not _plannable(piece):
		piece = "hotel_wall"
	_say("Blueprint: plan walls and doors for free" if blueprint else "Building")
	world.sfx("click")


func _plan_at(t: Vector2i) -> void:
	if not _plannable(piece):
		world.sfx("deny")
		_say("Blueprints are for walls and doors")
		return
	var why: String = world.place_blocked(piece, t)
	if why != "":
		world.sfx("deny")
		_say(why)
		return
	world.hotel.plan[t] = piece
	world.sfx("click", 1.2, -6.0)
	_refresh_rooms()


func _unplan_at(t: Vector2i) -> void:
	if world.hotel.plan.erase(t):
		world.sfx("click", 0.9, -6.0)
		_refresh_rooms()


# Every planned piece that you have, or can make, goes down; the rest stay planned.
func _build_plan() -> void:
	var plan: Dictionary = world.hotel.plan
	var built := 0
	var why_not := ""
	for t in plan.keys():
		var id: String = str(plan[t])
		if world.place_blocked(id, t) != "":
			plan.erase(t)              # something's there now: drop it from the plan
			continue
		var why: String = _use_one(id)
		if why != "":
			why_not = why
			continue
		world.place_piece(id, t)
		plan.erase(t)
		built += 1
	if built > 0:
		world.sfx("build_place")
	elif why_not != "":
		world.sfx("deny")
	if plan.is_empty():
		_say("Built %d piece%s. The plan is done" % [built, "" if built == 1 else "s"])
	else:
		_say("Built %d; %d still planned. %s" % [built, plan.size(), why_not])
	_refresh_rooms()


# ---------------------------------------------------------------- the rooms

func _refresh_rooms() -> void:
	_rooms_t = ROOMS_EVERY
	_rooms.clear()
	var list: Array = world.hotel.rooms(true)      # with the blueprint's walls and doors, so a plan shows its rooms
	for i in list.size():
		var room: Dictionary = list[i]
		_rooms.append({"room": room, "grade": world.hotel.grade(room), "n": i + 1})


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
			if str(z[0]) == "East guest wing" and world.wing_sealed:
				var sealed := Rect2(Vector2(int(z[1]), int(z[2])) * TILE, Vector2(int(z[3]) - int(z[1]) + 1, int(z[4]) - int(z[2]) + 1) * TILE)
				g.draw_rect(sealed, Color(0, 0, 0, 0.35))
				continue                     # sealed: shaded, and nothing can be built in it
			var r := Rect2(Vector2(int(z[1]), int(z[2])) * TILE, Vector2(int(z[3]) - int(z[1]) + 1, int(z[4]) - int(z[2]) + 1) * TILE)
			g.draw_rect(r, Color(1, 1, 1, 0.35), false, 1.0)
	# each room's floor, washed in its grade's colour
	var lit: Dictionary = _hovered_room()
	for e in _rooms:
		var tier: String = str(e["grade"]["tier"])
		var col: Color = TIER_COLOR.get(tier, Color.WHITE) if bool(e["grade"]["rentable"]) else BLOCKED
		col.a = 0.32 if not lit.is_empty() and lit["n"] == e["n"] else 0.14     # the room under the pointer, brighter
		for t in e["room"]["tiles"]:
			g.draw_rect(Rect2(Vector2(t) * TILE, Vector2(TILE, TILE)), col)
	# the blueprint: planned walls as blue outlines, planned doors as a blue doorway
	for t in world.hotel.plan:
		var r := Rect2(Vector2(t) * TILE, Vector2(TILE, TILE))
		if str(world.hotel.plan[t]) == "hotel_door":
			g.draw_rect(r.grow(-3.0), Color(PLAN, 0.25))
			g.draw_rect(r.grow(-3.0), Color(PLAN, 0.9), false, 1.0)
		else:
			g.draw_rect(r, Color(PLAN, 0.3 if blueprint else 0.18))
			g.draw_rect(r, Color(PLAN, 0.85 if blueprint else 0.5), false, 1.0)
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
	var fits: bool = world.place_blocked(piece, _hover) == "" and (blueprint or _have(piece) > 0 or _can_make(piece))
	if blueprint:
		fits = fits and _plannable(piece)
	var tint: Color = (PLAN if blueprint else FITS) if fits else BLOCKED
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
	_paint_room_info(page)
	# the bar along the top: what this is and the keys
	var bar := Rect2(roundf(page.x / 2.0 - 280.0), 8, 560, 26)
	screen.frame(bar, Color("f0ede4"), Color("bdb4a5"), Color("fffdf7"), Color("d9d4c7"))
	screen.hit("panel", bar)
	screen.text(bar.position.x + 10, bar.position.y + 6, "Blueprint" if blueprint else "Build", "strong",
			Color("3f6fa8") if blueprint else ShipScreen.INK)
	var keys: String = "CLICK: PLAN (FREE)    RIGHT-CLICK: ERASE    B: BUILD" if blueprint \
			else "CLICK: PLACE    RIGHT-CLICK: PICK UP    B: BLUEPRINT    TAB: NEXT"
	screen.text(bar.position.x + 92, bar.position.y + 9, ShipScreen.Gamepad.say(keys), "micro", ShipScreen.MUTED)
	screen.button("done", Rect2(bar.end.x - 62, bar.position.y + 3, 56, 20), "Done", false, "label")
	# the blueprint's own bar, under the top one: what's planned and building it
	if blueprint or not world.hotel.plan.is_empty():
		var walls := 0
		var doors := 0
		for t in world.hotel.plan:
			if str(world.hotel.plan[t]) == "hotel_door":
				doors += 1
			else:
				walls += 1
		var pb := Rect2(bar.position.x, bar.end.y + 4, 560, 24)
		screen.frame(pb, Color("e6eef6"), Color("9db4cc"), Color("f7fbff"), Color("c9d6e3"))
		screen.hit("panel", pb)
		screen.text(pb.position.x + 10, pb.position.y + 5,
				"Planned: %d wall%s, %d door%s" % [walls, "" if walls == 1 else "s", doors, "" if doors == 1 else "s"],
				"label", Color("3f6fa8"))
		screen.button("blueprint", Rect2(pb.end.x - 232, pb.position.y + 2, 100, 20),
				"Stop planning" if blueprint else "Blueprint", blueprint, "label")
		screen.button("buildplan", Rect2(pb.end.x - 126, pb.position.y + 2, 120, 20), "Build plan", false, "label",
				not world.hotel.plan.is_empty())
	_paint_palette(page)
	if _msg_t > 0.0 and _msg != "":
		var w: float = screen.width(_msg, "label") + 20.0
		var r := Rect2(roundf(page.x / 2.0 - w / 2.0), page.y - 136, w, 22)
		screen.frame(r, Color("fbf1e6"), Color("c9a58a"))
		screen.text_center(r.get_center().x, r.position.y + 5, _msg, "label", ShipScreen.OCHRE)


# 30 Nov (Zachary: "i also cant see behind these room rating windows, i think do it like rimworld, mouse over a room
# and in the lower left a window appears staing rating a rerasons, space - crampt/spacious decor shabby-great"): the
# room under the pointer gets a panel in the lower left, above the pieces: its grade and stars, then a word and the
# points for its space, comfort and decoration, then what's holding it back.
func _paint_room_info(page: Vector2) -> void:
	var e: Dictionary = _hovered_room()
	if e.is_empty():
		_paint_lounge_info(page)
		return
	var gr: Dictionary = e["grade"]
	var room: Dictionary = e["room"]
	var r := Rect2(12, page.y - 108 - 8 - 112, 268, 112)
	screen.frame(r, Color("f0ede4"), Color("bdb4a5"), Color("fffdf7"), Color("d9d4c7"))
	screen.hit("panel", r)
	var x: float = r.position.x + 10
	var head := "Room %d" % int(e["n"])
	screen.text(x, r.position.y + 6, head, "strong", ShipScreen.INK)
	var tier: String = str(gr["tier"]) if bool(gr["rentable"]) else "not a guest room yet"
	screen.text(x + screen.width(head + "  ", "strong"), r.position.y + 6, tier, "strong",
			TIER_COLOR.get(str(gr["tier"]), ShipScreen.INK) if bool(gr["rentable"]) else ShipScreen.OCHRE)
	screen.text_right(r.end.x - 10, r.position.y + 9, "%.1f OF %.1f STARS" % [float(gr["total"]), HotelScript.ROOM_MAX],
			"micro", ShipScreen.MUTED)
	screen.rect(Rect2(r.position.x + 6, r.position.y + 25, r.size.x - 12, 1), ShipScreen.RULE)
	var rows := [
		["Space", float(gr["size"]), HotelScript.SIZE_MAX, SPACE_WORDS, "%d tiles" % room["tiles"].size()],
		["Comfort", float(gr["comfort"]), HotelScript.COMFORT_MAX, COMFORT_WORDS, ""],
		["Decor", float(gr["decor"]), HotelScript.DECOR_MAX, DECOR_WORDS, ""],
	]
	var y: float = r.position.y + 31
	for row in rows:
		var share: float = clampf(float(row[1]) / float(row[2]), 0.0, 1.0)
		screen.text(x, y, str(row[0]), "label", ShipScreen.MUTED)
		screen.text(x + 64, y, _word(share, row[3]), "label", _share_color(share))
		var pts := "%.2f / %.1f" % [float(row[1]), float(row[2])]
		if str(row[4]) != "":
			pts = str(row[4]).to_upper() + "   " + pts
		screen.text_right(r.end.x - 10, y + 3, pts.to_upper(), "micro", ShipScreen.MUTED)
		y += 17
	var note: String = str(gr["note"])
	if not world.hotel.is_open(str(room["id"])) and bool(gr["rentable"]):
		note = "Closed at the desk: no guests this weekend"
	var good: bool = note == "Guests will love it"
	screen.text_fit(x, r.end.y - 18, r.size.x - 20, note.to_upper(), "micro", Color("4f8a5d") if good else ShipScreen.OCHRE)


# Pointing at the lounge (stage 4, 30 Nov): a panel like a room's, for things to do. The lounge's furniture, then
# each place on the station and whether it's open yet (hotel.gd activity_stars).
func _paint_lounge_info(page: Vector2) -> void:
	if _over_ui or not _in_zone(HotelScript.LOUNGE, _hover):
		return
	var places: Array = world.hotel.station_fun()
	var r := Rect2(12, page.y - 108 - 8 - (74 + 15 * places.size()), 268, 74 + 15 * places.size())
	screen.frame(r, Color("f0ede4"), Color("bdb4a5"), Color("fffdf7"), Color("d9d4c7"))
	screen.hit("panel", r)
	var x: float = r.position.x + 10
	screen.text(x, r.position.y + 6, "Lounge: things to do", "strong", ShipScreen.INK)
	screen.text_right(r.end.x - 10, r.position.y + 9, "%.2f OF 1 STAR" % float(world.hotel.activity_stars()), "micro", ShipScreen.MUTED)
	screen.rect(Rect2(r.position.x + 6, r.position.y + 25, r.size.x - 12, 1), ShipScreen.RULE)
	var share: float = float(world.hotel.lounge_stars()) / HotelScript.LOUNGE_MAX
	screen.text(x, r.position.y + 31, "Furniture", "label", ShipScreen.MUTED)
	screen.text(x + 64, r.position.y + 31, _word(share, DECOR_WORDS), "label", _share_color(share))
	screen.text_right(r.end.x - 10, r.position.y + 34, "%.1f / %.1f PTS   %.2f / %.1f" % [float(world.hotel.lounge_points()),
		HotelScript.LOUNGE_FULL, float(world.hotel.lounge_stars()), HotelScript.LOUNGE_MAX], "micro", ShipScreen.MUTED)
	var y: float = r.position.y + 50
	for p in places:
		var on: bool = bool(p[2])
		screen.text(x, y, str(p[0]), "label", ShipScreen.INK if on else Color("a8a69e"))
		screen.text_right(r.end.x - 10, y + 3, ("+%.2f" % float(p[1])) if on else "NOT YET", "micro",
			Color("4f8a5d") if on else Color("a8a69e"))
		y += 15
	screen.text_fit(x, r.end.y - 14, r.size.x - 20, "ARMCHAIRS, SHELVES, PLANTS AND RUGS IN HERE COUNT", "micro", ShipScreen.MUTED)


func _in_zone(zone_name: String, t: Vector2i) -> bool:
	for z in MapData.AREAS["hotel"]["zones"]:
		if str(z[0]) == zone_name and t.x >= int(z[1]) and t.x <= int(z[3]) and t.y >= int(z[2]) and t.y <= int(z[4]):
			return true
	return false


# The room whose floor is under the pointer ({} if none, or the pointer is on a panel).
func _hovered_room() -> Dictionary:
	if _over_ui:
		return {}
	for e in _rooms:
		if (e["room"]["tiles"] as Dictionary).has(_hover):
			return e
	return {}


# A word for how far along something is (0 to 1), from a ladder of [at least, word], best first.
static func _word(share: float, ladder: Array) -> String:
	for step in ladder:
		if share >= float(step[0]) - 0.001:
			return str(step[1])
	return str(ladder.back()[1])


static func _share_color(share: float) -> Color:
	if share < 0.35:
		return ShipScreen.OCHRE
	if share < 0.7:
		return ShipScreen.INK
	return Color("4f8a5d")


# Tab, the number keys and the shoulder buttons still pick from the same
# ordered list. The palette always opens to the selected piece's page.
func _palette_page(list: Array) -> int:
	return maxi(0, list.find(piece)) / PALETTE_SIZE


func _paint_piece(id: String, r: Rect2, index: int) -> void:
	var have: int = _have(id)
	var make: bool = have <= 0 and _can_make(id)
	screen.button("piece:" + id, r, "", id == piece, "micro")
	if index < 10 and not world.gamepad.active:
		screen.text(r.position.x + 4, r.position.y + 3, str((index + 1) % 10), "micro", ShipScreen.MUTED)
	var info: Dictionary = ItemData.ITEMS.get(id, {})
	if not info.is_empty():
		var xf: Transform2D = screen.fit_into(Vector2(24, 24), Rect2(r.position + Vector2(0, 2), Vector2(r.size.x, 24)))
		screen.texture_xf(world.items_tex, xf, Rect2(int(info["icon"]) * 24, 0, 24, 24),
				Color.WHITE if blueprint or have > 0 or make else Color(1, 1, 1, 0.66))
	var cx := r.get_center().x
	var room := r.size.x - 6
	var title := _name(id)
	var lines := screen.wrap_lines(title, room)
	# A hyphen can be a break inside a compound such as "Pressed-flower".
	if lines.any(func(line): return screen.width(line) > room):
		lines = screen.wrap_lines(title.replace("-", "-\n"), room)
	for i in lines.size():
		screen.text_center(cx, r.position.y + (29 if lines.size() == 1 else 22) + i * 12, lines[i], "label", ShipScreen.INK)
	var count := "x%d" % have if have > 0 else ("MAKE" if make else "NONE")
	var col: Color = ShipScreen.INK if have > 0 else (Color("386d48") if make else ShipScreen.MUTED)
	screen.text_center(cx, r.position.y + 48, "PLAN" if blueprint else count, "micro", Color("325784") if blueprint else col)


# The pieces along the bottom, and a line about the one you're on (or pointing at).
func _paint_palette(page: Vector2) -> void:
	var list := _pieces()
	var panel := Rect2(12, page.y - 108, page.x - 24, 100)
	screen.frame(panel, Color("f0ede4"), Color("bdb4a5"), Color("fffdf7"), Color("d9d4c7"))
	screen.hit("panel", panel)
	var gap := 4.0
	var tw := floorf((panel.size.x - 16.0 - 64.0 - gap * PALETTE_SIZE) / PALETTE_SIZE)
	var shown := piece
	var current := _palette_page(list)
	var first := current * PALETTE_SIZE
	var pages := ceili(list.size() / float(PALETTE_SIZE))
	for i in range(first, mini(first + PALETTE_SIZE, list.size())):
		var id: String = str(list[i])
		var r := Rect2(panel.position.x + 8 + (i - first) * (tw + gap), panel.position.y + 30, tw, 62)
		_paint_piece(id, r, i)
		if screen.hovering(r):
			shown = id
	if pages > 1:
		var x := panel.end.x - 72
		var y := panel.position.y + 30
		screen.button("palette/prev", Rect2(x, y, 64, 21), "Prev", false, "label", current > 0)
		screen.text_center(x + 32, y + 25, "%d / %d" % [current + 1, pages], "micro", ShipScreen.MUTED)
		screen.button("palette/next", Rect2(x, y + 41, 64, 21), "Next", false, "label", current + 1 < pages)
	elif blueprint:
		screen.text(panel.position.x + 16 + 2 * (tw + gap), panel.position.y + 42, "Plan a room", "strong", ShipScreen.INK)
		screen.text(panel.position.x + 16 + 2 * (tw + gap), panel.position.y + 63,
				"Enclose the room with walls and a door. Use Build plan when you have the materials.", "label", ShipScreen.MUTED)
	# the line along the panel's top
	var spec: Dictionary = HotelScript.FURNITURE.get(shown, {})
	var line := _name(shown)
	var have_n: int = _have(shown)
	if blueprint:
		line += "   /   Free to plan"
	elif have_n > 0:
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
