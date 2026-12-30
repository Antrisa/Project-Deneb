extends CanvasLayer
# Controller support (26 Dec 2026, for the Steam Deck). The game is written for keys and the mouse, so the pad is
# turned into those: each button sends the key or click that fits whatever is on the screen (_mode). Every screen
# keeps one way of being worked, and a new one only needs a line here if it wants something special.
#
#   WORLD     walking about. Left stick or D-pad walks (a light push walks slowly), A talks and uses, X or RT uses
#             the held item, B backs out, LB/RB change the hotbar slot, the right stick aims.
#   KEYS      the datapad, talk box, title and other screens that take arrows and Enter.
#   POINTER   the screens drawn for the mouse (ship screens, museum, hotel builder, card table). The D-pad and left
#             stick jump between the things you can click, the right stick moves the pointer freely, A clicks.
#
# main.gd keeps this node last among its children, so it sees pad events first and nothing else gets them raw. The left
# stick is not bound to the move_* actions: Input.get_vector adds up raw strengths, so a stick resting a hair off
# centre bent the D-pad's and the keyboard's straight lines. player.gd asks walk(); hotel_builder.gd reads left.
# Moving the real mouse hands the game straight back to it.

enum {WORLD, KEYS, POINTER}

const LT := 100                         # the triggers, numbered as if they were buttons
const RT := 101
const NOWHERE := Vector2(-4000, -4000)  # where the pointer waits when the pad isn't pointing at anything
const DEAD := 0.25                      # stick slack
const TILT := 0.55                      # how far the left stick goes before it counts as a step in a menu
const FIRST_REPEAT := 0.38
const NEXT_REPEAT := 0.12
const POINTER_SPEED := 330.0            # game pixels (of 640) a second at full tilt
const ARROWS := {Vector2i.UP: KEY_UP, Vector2i.DOWN: KEY_DOWN, Vector2i.LEFT: KEY_LEFT, Vector2i.RIGHT: KEY_RIGHT}
const DPAD := {JOY_BUTTON_DPAD_UP: Vector2i.UP, JOY_BUTTON_DPAD_DOWN: Vector2i.DOWN,
	JOY_BUTTON_DPAD_LEFT: Vector2i.LEFT, JOY_BUTTON_DPAD_RIGHT: Vector2i.RIGHT}

static var current = null               # the one in the running game, for say()

var world = null                        # main.gd
var active := false                     # the pad was used last (not the mouse)
var pointer := NOWHERE                  # in window pixels
var left := Vector2.ZERO
var right := Vector2.ZERO

var _queue: Array = []                  # events to send, in order
var _down := {}                         # button -> what its press sent, so letting go undoes just that
var _keys_down := {}                    # key -> how many buttons hold it
var _dpad: Array[Vector2i] = []         # directions held on the D-pad, newest last
var _step := Vector2i.ZERO              # the menu direction held (D-pad or left stick)
var _step_t := 0.0
var _arrows: Array[Vector2i] = []       # arrow keys held down in the world and Belt Runner
var _was := WORLD
var _was_screen: Object = null
var _mark: Node2D


func _ready() -> void:
	layer = 120
	current = self
	process_mode = Node.PROCESS_MODE_ALWAYS
	_mark = Node2D.new()
	_mark.draw.connect(_draw_mark)
	add_child(_mark)
	Input.joy_connection_changed.connect(_on_connection)


# Losing the window (Steam's own menu over the game) or the pad can swallow the letting go of a button.
func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and world != null:
		let_go()


func _on_connection(_device: int, connected: bool) -> void:
	if connected or not active:
		return
	let_go()
	if _mode() == WORLD and Input.get_connected_joypads().is_empty() and world.datapad != null:
		world.datapad.open_page("Pause")


func let_go() -> void:
	for b in _down.keys():
		_release(b)
	left = Vector2.ZERO
	right = Vector2.ZERO
	_hold_arrows([])


func _exit_tree() -> void:
	if current == self:
		current = null
	if active:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


# ---------------------------------------------------------------- what's on the screen

# The open screen that is worked with a pointer, topmost first (the order main.gd _unhandled_input asks them).
func _pointer_screen() -> Object:
	for s in [world.ship_upgrades, world.ship_store, world.ship_event, world.battle, world.ship_map, world.community_game,
			world.museum_view, world.aquarium_view, world.board_view, world.mail_view, world.repair_view,
			world.hotel_builder, world.creator]:
		if s != null and s.open:
			if s == world.ship_event and not s.showing_window:
				continue
			return s
	return null


func _rocks() -> bool:
	var g = world.community_game
	return g != null and g.open and g.kind == "rocks" and str(g.game.state) != "refit"


func _in_pad_page() -> bool:
	return world.datapad != null and world.datapad.blocking()


func _title_up() -> bool:
	return world.title != null and is_instance_valid(world.title) and world.title.open


func _mode() -> int:
	if _title_up() or _in_pad_page() or world.dialogue.active or world.cutscene != null and world.cutscene.running:
		return KEYS
	if _rocks():
		return KEYS
	if _pointer_screen() != null:
		return POINTER
	if world.ui.open or world.ui.recap_open or world.seated or world.station_calendar != null and world.station_calendar.open:
		return KEYS
	return WORLD


# ---------------------------------------------------------------- the pad

func _input(event: InputEvent) -> void:
	if event is InputEventKey or event is InputEventMouseButton:
		if active and event.is_pressed() and not event.is_echo() and not event.has_meta(&"_from_gamepad"):
			_set_active(false)
		return
	if event is InputEventMouseMotion:
		if active and not event.pen_inverted and event.relative.length() > 1.5:
			_set_active(false)
		return
	if event is InputEventJoypadMotion:
		get_viewport().set_input_as_handled()
		_axis(event)
	elif event is InputEventJoypadButton:
		get_viewport().set_input_as_handled()
		if event.pressed:
			_press(event.button_index)
		else:
			_release(event.button_index)


func _axis(event: InputEventJoypadMotion) -> void:
	var v: float = event.axis_value
	match event.axis:
		JOY_AXIS_LEFT_X: left.x = v
		JOY_AXIS_LEFT_Y: left.y = v
		JOY_AXIS_RIGHT_X: right.x = v
		JOY_AXIS_RIGHT_Y: right.y = v
		JOY_AXIS_TRIGGER_LEFT, JOY_AXIS_TRIGGER_RIGHT:
			var b: int = LT if event.axis == JOY_AXIS_TRIGGER_LEFT else RT
			if v > 0.5:
				_press(b)
			elif v < 0.3:
				_release(b)
	if left.length() > DEAD or right.length() > DEAD:
		_set_active(true)


func _set_active(on: bool) -> void:
	if active == on:
		return
	active = on
	if not on:
		_hold_arrows([]) # _steps stops running when the keyboard or mouse takes over.
	Input.mouse_mode = Input.MOUSE_MODE_HIDDEN if on else Input.MOUSE_MODE_VISIBLE
	if world.datapad != null and world.datapad.pad != null:
		world.datapad.pad.control_scheme = "Pad" if on else "Keys"
		world.datapad.pad.refresh()
	if on:
		_was_screen = null
		_point_at(NOWHERE)


# (Two devices can report one press, a pad and Steam's copy of it: the second is ignored.)
func _press(b: int) -> void:
	_set_active(true)
	if _down.has(b):
		return
	_down[b] = []
	if DPAD.has(b):
		_dpad.append(DPAD[b])
		if _mode() == _was and _was != WORLD and not _rocks():
			_step = DPAD[b]                 # at once, so a tap shorter than a frame still counts
			_step_t = FIRST_REPEAT
			_take_step(_was, _step)
		return
	var mode := _mode()
	match mode:
		WORLD: _press_world(b)
		POINTER: _press_pointer(b)
		_: _press_keys(b)


func _release(b: int) -> void:
	if not _down.has(b):
		return
	var sent: Array = _down[b]
	_down.erase(b)
	if DPAD.has(b):
		_dpad.erase(DPAD[b])
	elif not sent.is_empty():
		if sent[0] == "key":
			_key_up(sent[1])
		else:
			_mouse(sent[1], false)


func _press_world(b: int) -> void:
	match b:
		JOY_BUTTON_A: _hold_key(b, KEY_ENTER)
		JOY_BUTTON_X, RT: _hold_key(b, KEY_SPACE)
		LT: _hold_mouse(b, MOUSE_BUTTON_RIGHT)          # hands your partner what you hold (co-op), or as A
		JOY_BUTTON_B: _hold_key(b, KEY_Q)               # (not Escape: that opens the station menu)
		JOY_BUTTON_Y: _hold_key(b, KEY_V)
		JOY_BUTTON_START: _hold_key(b, KEY_ESCAPE)
		JOY_BUTTON_BACK: _hold_key(b, KEY_TAB)
		JOY_BUTTON_LEFT_SHOULDER: _hold_mouse(b, MOUSE_BUTTON_WHEEL_UP)
		JOY_BUTTON_RIGHT_SHOULDER: _hold_mouse(b, MOUSE_BUTTON_WHEEL_DOWN)
		JOY_BUTTON_RIGHT_STICK: _hold_key(b, KEY_R)
		JOY_BUTTON_LEFT_STICK: _hold_key(b, KEY_T)


func _press_keys(b: int) -> void:
	if _rocks():
		match b:
			JOY_BUTTON_X, RT: _hold_key(b, KEY_SPACE)
			JOY_BUTTON_A: _hold_key(b, KEY_SPACE if str(world.community_game.game.state) == "play" else KEY_ENTER)
			JOY_BUTTON_Y: _hold_key(b, KEY_B)
			JOY_BUTTON_START: _hold_key(b, KEY_ENTER)
			JOY_BUTTON_B: _hold_key(b, KEY_ESCAPE)
		return
	var page: bool = _in_pad_page() and not _title_up()
	match b:
		JOY_BUTTON_A:
			if pointer != NOWHERE:
				_hold_mouse(b, MOUSE_BUTTON_LEFT)
			else:
				_hold_key(b, KEY_ENTER)
		JOY_BUTTON_X:
			if page:
				_key(KEY_SHIFT, true)                   # half a stack, at a chest
				_key(KEY_ENTER, true)
				_key(KEY_ENTER, false)
				_key(KEY_SHIFT, false)
			else:
				_hold_key(b, KEY_SPACE)
		JOY_BUTTON_B: _hold_key(b, KEY_Q if world.seated and not page else KEY_ESCAPE)
		JOY_BUTTON_START: _hold_key(b, KEY_ENTER if _title_up() else KEY_ESCAPE)
		JOY_BUTTON_BACK:
			if page: _hold_key(b, KEY_TAB)
		JOY_BUTTON_Y:
			if page: _hold_key(b, KEY_V)
		JOY_BUTTON_LEFT_SHOULDER, JOY_BUTTON_RIGHT_SHOULDER:
			if page: _turn_tab(-1 if b == JOY_BUTTON_LEFT_SHOULDER else 1)
		LT, RT:
			if page: world.datapad.pad._wheel(b == RT)


# The datapad's tabs along the top, or a shop's.
func _turn_tab(by: int) -> void:
	var pad = world.datapad.pad
	if pad._overlay != "":
		return
	if pad.page in pad.TABS:
		pad.show_page(pad.TABS[posmod(pad.TABS.find(pad.page) + by, pad.TABS.size())])
		pad.ui_sound.emit("ui_select")
	elif pad.page == "Shop" and pad.shop_tabs.size() > 1:
		pad._activate("shoptab/%d" % posmod(pad.shop_tab + by, pad.shop_tabs.size()))


func _press_pointer(b: int) -> void:
	var screen := _pointer_screen()
	match b:
		JOY_BUTTON_A:
			_hold_mouse(b, MOUSE_BUTTON_LEFT)
			return
		JOY_BUTTON_B, JOY_BUTTON_START:
			_hold_key(b, KEY_ESCAPE)
			return
	if screen == world.battle:
		match b:
			JOY_BUTTON_X: _hold_mouse(b, MOUSE_BUTTON_RIGHT)
			JOY_BUTTON_Y: _hold_key(b, KEY_SPACE)
			JOY_BUTTON_BACK: _hold_key(b, KEY_TAB)
			LT: _hold_key(b, KEY_V)
			RT: _hold_key(b, KEY_Z)
			JOY_BUTTON_LEFT_SHOULDER: _turn_weapon(-1)
			JOY_BUTTON_RIGHT_SHOULDER: _turn_weapon(1)
	elif screen == world.hotel_builder:
		match b:
			JOY_BUTTON_X: _hold_mouse(b, MOUSE_BUTTON_RIGHT)
			JOY_BUTTON_Y: _hold_key(b, KEY_B)
			JOY_BUTTON_LEFT_SHOULDER: screen._cycle(-1)
			JOY_BUTTON_RIGHT_SHOULDER: screen._cycle(1)
	elif screen == world.community_game and screen.kind == "cards":
		match b:
			JOY_BUTTON_X: _hold_key(b, KEY_H)           # hit
			JOY_BUTTON_Y: _hold_key(b, KEY_S)           # end the turn
	elif screen == world.ship_upgrades and b == JOY_BUTTON_X:
		_hold_mouse(b, MOUSE_BUTTON_RIGHT)              # lets go of a picked gun


# The next gun, and the pointer onto their ship ready to aim it.
func _turn_weapon(by: int) -> void:
	var fight = world.battle
	var n: int = fight.weapons.size()
	if n == 0 or fight.offer_open or fight.look != "" or fight.result != "":
		return
	var at: int = fight.selected if fight.selected >= 0 else (-1 if by > 0 else n)
	for i in n:
		at = posmod(at + by, n)
		if str(fight.weapons[at]["id"]) != "":
			if at != fight.selected:
				fight._pick_weapon(at)
			break
	if fight.selected >= 0:
		var rooms: Array[Rect2] = _targets(fight, true)
		if not rooms.is_empty():
			_point_at(rooms[0].get_center())


# ---------------------------------------------------------------- sending

func _hold_key(b: int, code: int) -> void:
	_down[b] = ["key", code]
	_keys_down[code] = int(_keys_down.get(code, 0)) + 1
	if _keys_down[code] == 1:
		_key(code, true)


func _key_up(code: int) -> void:
	_keys_down[code] = maxi(0, int(_keys_down.get(code, 0)) - 1)
	if _keys_down[code] == 0:
		_key(code, false)


func _key(code: int, down: bool) -> void:
	var ev := InputEventKey.new()
	ev.keycode = code
	ev.physical_keycode = code
	ev.pressed = down
	_queue.append(ev)


func _hold_mouse(b: int, button: int) -> void:
	_down[b] = ["mouse", button]
	_mouse(button, true)


func _mouse(button: int, down: bool) -> void:
	var ev := InputEventMouseButton.new()
	ev.button_index = button
	ev.pressed = down
	ev.position = pointer
	ev.global_position = pointer
	_queue.append(ev)


func _point_at(at: Vector2) -> void:
	pointer = at
	var ev := InputEventMouseMotion.new()
	ev.position = at
	ev.global_position = at
	ev.pen_inverted = true                  # marks the motion as ours (_input)
	_queue.append(ev)


# ---------------------------------------------------------------- each frame

func _process(delta: float) -> void:
	if get_index() != get_parent().get_child_count() - 1:
		get_parent().move_child.call_deferred(self, -1)
	if active:
		var mode := _mode()
		var screen: Object = _pointer_screen() if mode == POINTER else null
		if mode != _was or screen != _was_screen:
			_changed(mode, screen)
		_steps(mode, delta)
		_glide(mode, delta)
	var send := _queue
	_queue = []
	for ev in send:
		# These events still belong to the pad. A real key or mouse press
		# can switch the hints back without having to move the mouse.
		ev.set_meta(&"_from_gamepad", true)
		Input.parse_input_event(ev)
	_mark.queue_redraw()


# Another screen came up: whatever was held is let go, and the pointer starts on something you can click.
func _changed(mode: int, screen: Object) -> void:
	_was = mode
	_was_screen = screen
	_hold_arrows([])
	for b in _down:
		var sent: Array = _down[b]
		if not sent.is_empty():
			_down[b] = []
			if sent[0] == "key":
				_key_up(sent[1])
			else:
				_mouse(sent[1], false)
	_step_t = FIRST_REPEAT
	if mode == POINTER:
		var spots := _targets(screen)
		if spots.is_empty():
			_was_screen = null              # nothing drawn yet: try again next frame
			_point_at(Vector2(get_window().size) * 0.5)
		else:
			_point_at(spots[0].get_center())
	elif pointer != NOWHERE:
		_point_at(NOWHERE)


# The D-pad, and the left stick where it isn't walking.
func _steps(mode: int, delta: float) -> void:
	if mode == WORLD:
		_hold_arrows(_dpad)
		_step = Vector2i.ZERO
		return
	var stick := Vector2i.ZERO
	if left.length() > TILT and not (mode == POINTER and _was_screen == world.hotel_builder):
		stick = Vector2i(int(signf(left.x)), 0) if absf(left.x) > absf(left.y) else Vector2i(0, int(signf(left.y)))
	if _rocks():
		var held: Array[Vector2i] = _dpad.duplicate()
		if absf(left.x) > TILT: held.append(Vector2i(int(signf(left.x)), 0))
		if left.y < -TILT: held.append(Vector2i.UP)
		_hold_arrows(held)
		return
	_hold_arrows([])
	var now: Vector2i = _dpad.back() if not _dpad.is_empty() else stick
	if now == Vector2i.ZERO:
		_step = now
		return
	if now != _step:
		_step = now
		_step_t = FIRST_REPEAT
	else:
		_step_t -= delta
		if _step_t > 0.0:
			return
		_step_t = NEXT_REPEAT
	_take_step(mode, now)


func _take_step(mode: int, now: Vector2i) -> void:
	if mode == POINTER:
		_jump(Vector2(now))
	else:
		if pointer != NOWHERE:
			_point_at(NOWHERE)
		_key(ARROWS[now], true)
		_key(ARROWS[now], false)


func _hold_arrows(want: Array) -> void:
	for d in _arrows.duplicate():
		if not want.has(d):
			_arrows.erase(d)
			_key(ARROWS[d], false)
	for d in want:
		if not _arrows.has(d):
			_arrows.append(d)
			_key(ARROWS[d], true)


# The right stick moves the pointer in menus (in the world it aims: aim_point, aim_dir).
func _glide(mode: int, delta: float) -> void:
	if mode == WORLD or right.length() < DEAD or _rocks():
		return
	var area := Vector2(get_window().size)
	var from := pointer if pointer != NOWHERE else area * 0.5
	var push := right.limit_length(1.0)
	push *= push.length()                   # gentle near the middle, for small targets
	var speed: float = POINTER_SPEED * get_window().get_final_transform().get_scale().x
	_point_at((from + push * speed * delta).clamp(Vector2.ZERO, area - Vector2.ONE))


# ---------------------------------------------------------------- jumping between the things you can click

# Their places in window pixels. A screen can add places that aren't buttons with pad_targets() (page positions).
func _targets(screen: Object, only_extra: bool = false) -> Array[Rect2]:
	var out: Array[Rect2] = []
	if screen == null:
		return out
	var rects: Array = []
	var to_window: Transform2D
	if screen == world.community_game:
		var cv: Node2D = screen.canvas
		to_window = cv.get_viewport_transform() * cv.get_global_transform()
		for h in screen.hits:
			if bool(h[2]):
				rects.append(h[1])
	else:
		var page = screen.screen
		to_window = page.get_viewport_transform() * page.get_global_transform() * page._layout
		if screen.has_method("pad_targets"):
			rects.append_array(screen.pad_targets())
		if not only_extra:
			for h in page.hits:
				if str(h[0]) != "panel":
					rects.append(h[1])
	var view := Rect2(Vector2.ZERO, Vector2(get_window().size))
	for r in rects:
		var at: Rect2 = to_window * (r as Rect2)
		if at.has_area() and view.has_point(at.get_center()):
			out.append(at)
	return out


func _jump(dir: Vector2) -> void:
	var best := NOWHERE
	var best_score := INF
	var from := pointer
	# from the edge of the thing you're on, so a wide button doesn't hide its neighbours
	for r in _targets(_was_screen):
		var to: Vector2 = r.get_center()
		if r.has_point(from):
			continue
		var near := from.clamp(r.position, r.end)
		var ahead := (to - from).dot(dir)
		if ahead < 2.0:
			continue
		var aside := absf((near - from).cross(dir))
		var score := maxf((near - from).dot(dir), 0.0) + aside * 3.0 + absf((to - from).cross(dir)) * 0.2
		if score < best_score:
			best_score = score
			best = to
	if best != NOWHERE:
		_point_at(best)


# Code that asks where the mouse is, instead of waiting for its events, asks these: Godot answers with the real
# mouse, which the pad doesn't move.
static func _pointing() -> bool:
	return is_instance_valid(current) and current.active


static func mouse_on(item: CanvasItem) -> Vector2:
	if not _pointing():
		return item.get_local_mouse_position()
	return (item.get_viewport_transform() * item.get_global_transform()).affine_inverse() * current.pointer


static func mouse_in_world(item: CanvasItem) -> Vector2:
	if not _pointing():
		return item.get_global_mouse_position()
	return item.get_viewport_transform().affine_inverse() * current.pointer


# ---------------------------------------------------------------- walking

# The left stick as a direction to walk in, shorter than 1 for the slow walk (player.gd). Z, 26 Dec, on a Deck: "feels
# like im ice skating". The stick is therefore read as only the eight ways the arrow keys have, because the walk is drawn
# facing four ways and any angle between looks like sliding; and the feet stop as the stick is let go, not
# when it has sprung all the way back.
const WALK_FROM := 0.35                 # tilt that starts a walk
const SLOW_BELOW := 0.65                # under this it is the slow walk...
const FAST_ABOVE := 0.72                # ...until it passes this
const LETTING_GO := 0.15                # a drop this sudden is the stick springing back
const EIGHTH := PI / 4.0

var _heading := -1                      # which eighth of a turn, or -1 standing
var _strolling := false
var _peak := 0.0                        # the furthest tilt lately


func walk(delta: float) -> Vector2:
	if not active:
		return Input.get_vector("move_left", "move_right", "move_up", "move_down")
	if not _dpad.is_empty():
		_heading = -1
		_peak = 0.0
		var held := Vector2i.ZERO
		for d in _dpad:
			held += d
		return Vector2(held).normalized()
	var tilt := minf(left.length(), 1.0)
	var springing := tilt < _peak - LETTING_GO      # (measured before the peak fades, so a slow frame can't hide it)
	_peak = maxf(tilt, _peak - 4.0 * delta)
	if tilt < WALK_FROM or springing:
		_heading = -1
		if tilt < WALK_FROM:                # (the arrow keys still work with a pad in the other hand)
			return Input.get_vector("move_left", "move_right", "move_up", "move_down")
		return Vector2.ZERO
	_strolling = tilt < (FAST_ABOVE if _strolling and _heading >= 0 else SLOW_BELOW)
	# keep to the way you're going until the stick is clearly past the line to the next
	if _heading < 0 or absf(angle_difference(_heading * EIGHTH, left.angle())) > EIGHTH * 0.5 + 0.12:
		_heading = posmod(roundi(left.angle() / EIGHTH), 8)
	var way := Vector2(Vector2.RIGHT.rotated(_heading * EIGHTH).round()).normalized()
	return way * (0.5 if _strolling else 1.0)


# ---------------------------------------------------------------- aiming in the world

# Where the player is pointing: the mouse, or with a pad the tile beside you that the right stick leans to. With the
# stick at rest it is nowhere, so tools fall back to what you face and what is nearest.
func aim_point() -> Vector2:
	if not active:
		return world.get_global_mouse_position()
	if right.length() < 0.4:
		return NOWHERE
	var tile: Vector2i = world.player_tile() + Vector2i(right.normalized().round())
	return Vector2(tile * 16) + Vector2(8, 8)


# Which way a blaster fires from this spot.
func aim_dir(from: Vector2) -> Vector2:
	if not active:
		return world.get_global_mouse_position() - from
	return right.normalized() * 64.0 if right.length() > 0.4 else world.player.facing()


# The co-op partner a pad can hand things to: the nearest within reach.
func partner_near(reach: float) -> int:
	var best := -1
	var near := reach
	for id in world.players:
		var ps = world.players[id]
		if ps == world.me or ps.avatar == null or not ps.avatar.visible:
			continue
		var d: float = world.player.position.distance_to(ps.avatar.position)
		if d <= near:
			near = d
			best = int(id)
	return best


# ---------------------------------------------------------------- words and the pointer's picture

const WORDS := [["CLICK: PLACE    RIGHT-CLICK: PICK UP    B: BLUEPRINT    TAB: NEXT", "A: PLACE    X: PICK UP    Y: BLUEPRINT    LB RB: PIECE"],
	["H HIT   S END TURN   D DOUBLE   P SPLIT   1-5 SPELLS   ESC LEAVE", "X HIT   Y END TURN   A CHOOSE   B LEAVE"],
	["1-5 PICK A DECK   ENTER PLAY   ESC LEAVE", "A CHOOSE   B LEAVE"], ["CLICK, SPACE OR ENTER TO PLAY   ESC", "A PLAY   B"],
	["W/A/D  FLY   SPACE  FIRE   B  CHARGE   ESC  PAUSE", "STICK  FLY   A  FIRE   Y  CHARGE   B  PAUSE"],
	["CLICK A SQUARE   ESC", "A  PLAY A SQUARE   B"], ["ESC LEAVE", "B LEAVE"],
	["CLICK: PLAN (FREE)    RIGHT-CLICK: ERASE    B: BUILD", "A: PLAN (FREE)    X: ERASE    Y: BUILD"],
	["Right click or Esc", "X or B"], ["Right click to", "X to"], ["Space or Resume", "Y or Resume"],
	["Right-click or Esc", "B"], ["Esc or right-click", "B"], ["Space or the left button", "X"],
	["right-click them", "press LT beside them"], ["Right-click", "Press A"], ["right-click", "press A"],
	["Press Space when", "Press A when"], ["Press Space", "Press X"], ["press Space", "press X"], ["Press C to", "Press C on a keyboard to"]]


# A hint written for the keyboard, in the pad's buttons while the pad is in use.
func words(text: String) -> String:
	if active:
		for w in WORDS:
			text = text.replace(w[0], w[1])
	return text


# words(), for scripts that don't hold the game: the talk box, the ship screens, the arcade.
static func say(text: String) -> String:
	return current.words(text) if is_instance_valid(current) else text


const ARROW := ["X", "XX", "XoX", "XooX", "XoooX", "XooooX", "XoooooX", "XooooooX", "XoooXXXX", "XoXoX", "XX XoX", "X  XoX", "    XX"]


func _draw_mark() -> void:
	if not active:
		return
	var mode := _was
	if mode != WORLD and pointer != NOWHERE:
		var at: Vector2 = (get_window().get_final_transform().affine_inverse() * pointer).round()
		for y in ARROW.size():
			for x in ARROW[y].length():
				var c: String = ARROW[y][x]
				if c != " ":
					_mark.draw_rect(Rect2(at + Vector2(x, y), Vector2.ONE), Color("2a1c2b") if c == "X" else Color("fffdf7"))
	elif mode == WORLD and right.length() > 0.4 and world._selected_use() == "blaster":
		var feet: Vector2 = world.player.get_global_transform_with_canvas().origin
		var spot: Vector2 = (feet + (Vector2(0, -9) + right.normalized() * 52.0) * world.CAMERA_ZOOM).round()
		for d in [Vector2.UP, Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT]:
			_mark.draw_rect(Rect2(spot + d * 4.0 - Vector2.ONE, Vector2(2, 2)), Color("fffdf7"))
