extends CanvasLayer
# Giving fish to the museum's aquarium wall (10 Dec), in the Terran datapad style like the relic cases
# (scripts/museum_donate.gd). Using one of the panels beside the tanks, or saying yes to Tar'Besh, opens this: the
# camera pulls back to show both tanks, a datapad strip along the top says what to do, and the fish in your bag
# that aren't in a tank yet sit in a tray along the bottom.
#   - Click a fish in the tray and it's let go into its tank: the west tank for the station's waters, the east one
#     for Everlight's (main.gd aquarium_tank_of). One of each kind, as with the relics.
#   - A fish in a tank stays there (as in Stardew's aquarium); hover a tank to see what's in it.
#   - Right-click, Esc, E or Done closes.
# main.gd owns the aquarium's state (aquarium_fish); this file only draws and takes clicks.

const ItemData = preload("res://scripts/item_data.gd")
const ShipScreen = preload("res://ui/ship_screen.gd")

const VIEW_ZOOM := 0.85                   # both tanks fit across the view
const VIEW_CENTRE := Vector2(520, 150)    # world point: the middle of the north wall, a little below it
const CELL := 30.0
const PAPER := Color("f4f1e8")

var world                                 # main.gd
var open := false
var tray_page := 0
var screen: ShipScreen
var _saved := {}


func _ready() -> void:
	layer = 14
	screen = ShipScreen.new()
	add_child(screen)
	screen.fill = true
	screen.paint = Callable(self, "_paint")
	screen.on_click = Callable(self, "_click")
	visible = false


func start() -> void:
	var cam: Camera2D = world.player._cam
	_saved = {"zoom": cam.zoom, "pos": cam.position, "smooth": cam.position_smoothing_enabled,
		"limits": [cam.limit_left, cam.limit_top, cam.limit_right, cam.limit_bottom]}
	cam.limit_left = -100000
	cam.limit_top = -100000
	cam.limit_right = 100000
	cam.limit_bottom = 100000
	cam.position_smoothing_enabled = false
	cam.zoom = Vector2.ONE * VIEW_ZOOM
	cam.position = VIEW_CENTRE - world.player.global_position
	cam.reset_smoothing()
	tray_page = 0
	open = true
	visible = true
	screen.redraw()


func close() -> void:
	if not open:
		return
	var cam: Camera2D = world.player._cam
	var lim: Array = _saved["limits"]
	cam.limit_left = int(lim[0])
	cam.limit_top = int(lim[1])
	cam.limit_right = int(lim[2])
	cam.limit_bottom = int(lim[3])
	cam.zoom = _saved["zoom"]
	cam.position = _saved["pos"]
	cam.position_smoothing_enabled = bool(_saved["smooth"])
	cam.reset_smoothing()
	open = false
	visible = false
	world._save_game()


func _process(_delta: float) -> void:
	if open:
		screen.redraw()


func handle_input(ev: InputEvent) -> void:
	if ev.is_action_pressed("cancel") or ev.is_action_pressed("interact"):
		close()


func _click(id: String, _p: Vector2, button: int) -> void:
	if button == MOUSE_BUTTON_RIGHT:
		close()
		return
	if button != MOUSE_BUTTON_LEFT:
		return
	if id == "done":
		close()
	elif id == "tray/prev" or id == "tray/next":
		tray_page += 1 if id == "tray/next" else -1
		world.sfx("click")
	elif id.begins_with("fish/"):
		world.aquarium_give(id.get_slice("/", 1))


# ---------------------------------------------------------------- layout (page pixels)

func _bag() -> Array:
	var out: Array = []
	for id in world.aquarium_kinds():
		if world._count(id) > 0 and not world.aquarium_fish.has(id):
			out.append(id)
	return out


func _top_rect() -> Rect2:
	return Rect2(10, 8, screen.page.x - 20, 30)


func _tray_rect() -> Rect2:
	return Rect2(10, screen.page.y - 54, screen.page.x - 20, 46)


func _cell_rect(i: int) -> Rect2:
	var tray: Rect2 = _tray_rect()
	return Rect2(tray.position.x + 10 + i * (CELL + 4), tray.position.y + 8, CELL, CELL)


func _per_page() -> int:
	return maxi(1, int((_tray_rect().size.x - 10 - 92 - 150) / (CELL + 4)))


func _done_rect() -> Rect2:
	var tray: Rect2 = _tray_rect()
	return Rect2(tray.end.x - 92, tray.position.y + 11, 82, 24)


# A tank's picture on the page: its sprite on screen (the camera does the zoom), mapped back onto the page.
func _tank_rect(tank: String) -> Rect2:
	var sp: Sprite2D = world.aquarium_tanks.get(tank)
	if sp == null or sp.texture == null:
		return Rect2()
	var scl: Vector2 = sp.global_scale
	var top_left: Vector2 = sp.global_position + sp.offset * scl
	var size: Vector2 = Vector2(sp.texture.get_width(), sp.texture.get_height()) * scl
	var to_view: Transform2D = sp.get_viewport().get_canvas_transform()
	var to_page: Transform2D = screen._layout.affine_inverse() * screen.get_global_transform().affine_inverse()
	var a: Vector2 = to_page * (to_view * top_left)
	var b: Vector2 = to_page * (to_view * (top_left + size))
	return Rect2(a, b - a).abs()


# ---------------------------------------------------------------- drawing

func _paint() -> void:
	var s := screen
	var mouse: Vector2 = s.mouse
	var tip := ""
	for tank in ["west", "east"]:
		var r: Rect2 = _tank_rect(tank)
		if r.size == Vector2.ZERO:
			continue
		if r.has_point(mouse):
			s.outline(r.grow(3), ShipScreen.ORANGE, 2.0)
			var names: Array = []
			for id in world.aquarium_fish:
				if world.aquarium_tank_of(str(id)) == tank and ItemData.ITEMS.has(str(id)):
					names.append(str(ItemData.ITEMS[str(id)]["name"]))
			var title: String = "Station waters" if tank == "west" else "Everlight waters"
			tip = "%s: %s" % [title, ", ".join(names) if not names.is_empty() else "empty"]
	# the strip along the top
	var top: Rect2 = _top_rect()
	s.frame(top, PAPER)
	s.img("i_mark", Rect2(top.position.x + 8, top.position.y + 8, 13, 13), ShipScreen.OCHRE)
	s.text(top.position.x + 27, top.position.y + 7, "AQUARIUM WALL", "strong", ShipScreen.INK)
	var how := "Click a fish below to let it go into its tank. One of each kind. Right-click or Esc when done."
	s.text_fit(top.position.x + 170, top.position.y + 10, top.size.x - 180, how, "label", ShipScreen.MUTED)
	# the tray of fish
	var tray: Rect2 = _tray_rect()
	s.frame(tray, PAPER)
	var pieces: Array = _bag()
	var per: int = _per_page()
	var pages: int = maxi(1, ceili(pieces.size() / float(per)))
	tray_page = clampi(tray_page, 0, pages - 1)
	var bag: Array = pieces.slice(tray_page * per, tray_page * per + per)
	if pieces.is_empty():
		s.text(tray.position.x + 12, tray.position.y + 16, "No new fish in your bag. Catch one the tanks don't have yet.", "label", ShipScreen.MUTED)
	for i in bag.size():
		var cr: Rect2 = _cell_rect(i)
		var id: String = bag[i]
		var on: bool = cr.has_point(mouse)
		s.frame(cr, Color("fffdf5") if on else Color("ece9e0"), ShipScreen.ORANGE if on else Color("b5ac9e"))
		_icon(id, cr.grow(-3))
		s.hit("fish/" + id, cr)
		if on:
			tip = "%s  -  into the %s tank" % [str(ItemData.ITEMS[id]["name"]), "station" if world.aquarium_tank_of(id) == "west" else "Everlight"]
	var after: float = _cell_rect(mini(per, maxi(bag.size(), 1))).position.x + 4.0 if not pieces.is_empty() else tray.position.x + 360.0
	if pages > 1:
		s.button("tray/prev", Rect2(after, tray.position.y + 13, 22, 20), "<", false, "label", tray_page > 0)
		s.button("tray/next", Rect2(after + 26, tray.position.y + 13, 22, 20), ">", false, "label", tray_page + 1 < pages)
		after += 54.0
	s.text(after, tray.position.y + 17, "%d OF %d IN THE TANKS" % [world.aquarium_fish.size(), world.aquarium_kinds().size()], "micro", ShipScreen.MUTED)
	s.solid_button("done", _done_rect(), "Done")
	if tip != "":
		var w: float = minf(s.width(tip, "label") + 14.0, s.page.x - 8.0)
		var at := Vector2(clampf(mouse.x + 12, 4, s.page.x - w - 4), clampf(mouse.y - 26, top.end.y + 4, tray.position.y - 24))
		s.frame(Rect2(at, Vector2(w, 20)), PAPER)
		s.text_fit(at.x + 7, at.y + 4, w - 10, tip, "label", ShipScreen.INK)


func _icon(id: String, r: Rect2) -> void:
	var tex: Texture2D = world.items_tex
	if tex == null or not ItemData.ITEMS.has(id):
		return
	var cell: int = tex.get_height()
	screen.texture(tex, r, Rect2(int(ItemData.ITEMS[id]["icon"]) * cell, 0, cell, cell))
