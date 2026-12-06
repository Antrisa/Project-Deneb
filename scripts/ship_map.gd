extends CanvasLayer
# The jump map (21 Nov 2026): a big hexagon round Echo Landing (24 Nov: no circles), five rough rings out into the
# neutral zone, split by bent borders into four zones of control (Terran, Zaa'sh, Collective, and the Rabble's
# Reach). The shape is ShipData.MAP_EDGE / MAP_RINGS / MAP_BORDERS / MAP_ZONES (mock-up jump_map_hex_1080p.png). Drawn on the Terran field datapad
# (ui/ship_screen.gd): the map in the scope on the left, the next stop and your ship's stores on the right.
# Mock-up: datapad_map_x2.png in the Drive folder.
#
# Two modes. open_route(): a locked route (the first flight, ShipData.FIRST_FLIGHT), only the next stop can be jumped
# to and the other rings are drawn greyed out. open_run(): a free flight (scripts/ship_runs.gd), the day's stops
# with their links; you pick any linked stop, and Fold home ends the run.
# main.gd opens it with open_route() and gets on_jump.call(index) when the ship arrives at a stop; main.gd runs
# that stop (dialogue, a fight) and the map waits.

const ShipData = preload("res://scripts/ship_data.gd")
const ShipScreen = preload("res://ui/ship_screen.gd")
const KitCacheArt = preload("res://scripts/kit_cache_art.gd")

# The page fills the window (Zachary, 22 Nov), so the map's scope, its middle and its scale are worked out each
# frame (_layout): the hexagon grows with the scope. Map units are ShipData's (30 a ring).
var MAP_WIN := Rect2(53, 52, 420, 330)
var CENTER := Vector2(263, 217)
var zoom := 1.0
const MOVE_TIME := 0.9
const INK := Color("373b36")          # as ui/ship_screen.gd
const MUTED := Color("595e55")          # as ui/ship_screen.gd
const GOLD := Color("fadc5a")
const NAME_ON_MAP := Color("f0e6d0")
const KEY_KINDS := ["beacon", "distress", "store", "special"]

var world                          # main.gd
var open := false
var route: Array = []
var at := -1                       # the stop the ship is at; -1 is the Landing
var show_route := true             # false while S.A.R.A. is still asking for help
var story_votes := false           # co-op: the first flight's locked route, flown together: jumps are votes (3 Dec)
var title := ""
var on_jump: Callable = Callable()
var moving := 0.0                  # 0..1 while the ship travels to the next stop
var move_index := -1
var screen: ShipScreen
var dots: Array = []               # the other stops on the rings: [ring, angle, off, kind]
var pulse := 0.0
# Free flights (normal runs, scripts/ship_runs.gd): every stop linked to its neighbours; you pick where to go.
var free := false
var target := -1                   # the stop you've picked to jump to next
var on_fold: Callable = Callable()
var jumps := 0
var max_ring := 5                  # rings past this are shut on this run (drawn dim)


func _ready() -> void:
	layer = 9
	visible = false
	screen = ShipScreen.new()
	add_child(screen)
	screen.fill = true
	screen.paint = Callable(self, "_paint")
	screen.on_click = Callable(self, "_click")
	# The rest of the rings, for show (greyed out on the first flight).
	var rng := RandomNumberGenerator.new()
	rng.seed = 21
	# Mostly ordinary beacons, some distress signals, a few stores, and the odd special sector.
	var mix: Array = ["beacon", "beacon", "beacon", "beacon", "beacon", "beacon", "distress", "distress", "store", "special"]
	for ring in range(1, ShipData.RING_STOPS.size()):
		var n: int = ShipData.RING_STOPS[ring]
		var turn: float = rng.randf() * 360.0 / n
		for k in range(n):
			var ang: float = turn + k * 360.0 / n + rng.randf_range(-6.0, 6.0)
			dots.append([ring, ang, rng.randf_range(-4.0, 4.0), mix[rng.randi() % mix.size()]])


# Show the map with a route. index: the stop the ship is at (-1 = just left the Landing).
func open_route(new_route: Array, index: int, cb: Callable, reveal: bool = true, heading: String = "") -> void:
	route = new_route
	at = index
	on_jump = cb
	show_route = reveal
	title = heading
	moving = 0.0
	open = true
	visible = true
	screen.redraw()


# A free flight: the day's stops (ShipRuns.make_run), starting at the Landing. cb.call(index) on arriving at a stop;
# fold_cb.call() when you fold home.
func open_run(stops: Array, cb: Callable, fold_cb: Callable, rings_open: int) -> void:
	open_route(stops, -1, cb, true, "")
	free = true
	target = -1
	jumps = 0
	on_fold = fold_cb
	max_ring = rings_open


func close() -> void:
	open = false
	visible = false
	on_jump = Callable()
	on_fold = Callable()
	free = false
	story_votes = false


# The stops linked to the one you're at (from the Landing: the first ring).
func linked() -> Array:
	if not free:
		return []
	if at < 0:
		var out: Array = []
		for i in range(route.size()):
			if int(route[i]["ring"]) == 1:
				out.append(i)
		return out
	return route[at]["links"]


func stop_pos(i: int) -> Vector2:
	if i < 0 or i >= route.size():
		return CENTER
	var s: Dictionary = route[i]
	return _at(ShipData.map_point(float(s["angle"]), int(s["ring"]), float(s.get("off", 0.0))))


# A map point (ShipData's units) on the page.
func _at(p: Vector2) -> Vector2:
	return CENTER + p * zoom


func next_index() -> int:
	if free:
		return target if linked().has(target) else -1
	return at + 1 if at + 1 < route.size() else -1


func can_jump() -> bool:
	return open and visible and show_route and moving == 0.0 and next_index() >= 0 and not world.dialogue.active


func can_fold() -> bool:
	return free and open and visible and moving == 0.0 and not world.dialogue.active


# Bram's 8 (Zachary, 23 Nov): the Moogli trade beacon. Out on a free flight, at a stop, one fuel cell calls the
# Ollo family's trader to you (main.gd _call_trader); once it's come, it stays at that stop for the rest of the run.
func has_beacon() -> bool:
	return free and world._flag("perk_moogli_trade_beacon")


func can_beacon() -> bool:
	if not (has_beacon() and open and visible and moving == 0.0 and at >= 0 and not world.dialogue.active):
		return false
	return trader_here() or int(world.fuel) > 0


func trader_here() -> bool:
	return at >= 0 and at < route.size() and bool(route[at].get("trader", false))


func jump() -> void:
	if not can_jump():
		return
	if int(world.fuel) <= 0:
		world.sfx("deny")
		world._toast("Out of fuel")
		return
	move_index = next_index()
	moving = 0.001
	jumps += 1
	world.sfx("map_jump")


# Co-op: the jump you both voted for (main.gd coop_act). It goes whatever this game's map was doing, so the two
# games can't come apart here. (Fuel: main.gd _arrive_run takes it; a ship with none rides its partner's wake.)
func jump_to(i: int) -> void:
	if not open or i < 0 or i >= route.size():
		return
	target = i
	move_index = i
	moving = 0.001
	jumps += 1
	world.sfx("map_jump")


func _process(delta: float) -> void:
	if not open:
		return
	pulse += delta
	if moving > 0.0:
		moving += delta / MOVE_TIME
		if moving >= 1.0:
			moving = 0.0
			at = move_index
			target = -1
			var cb: Callable = on_jump
			if cb.is_valid():
				cb.call(at)
	if open and visible:
		screen.redraw()


func handle_input(event: InputEvent) -> void:
	if event.is_action_pressed("interact") or event.is_action_pressed("use"):
		if _coop():
			if _vote_target() >= 0 and moving == 0.0 and show_route:
				world.link.vote("stop/%d" % _vote_target())
			return
		jump()


# On a co-op run, clicks are votes (scripts/net.gd). Also on the first flight flown together (story_votes): the
# route is locked, so the only vote is the next stop on it.
func _coop() -> bool:
	return (free or story_votes) and world.link != null and world.link.coop_run


func _vote_target() -> int:
	return target if free else next_index()


func _click(id: String, _p: Vector2, button: int) -> void:
	if button != MOUSE_BUTTON_LEFT:
		return
	if world.dialogue.active:
		world.dialogue.advance()
		return
	if id == "refit":
		if world.ship_upgrades != null and moving == 0.0:
			world.ship_upgrades.open_at("field")
		return
	if id == "solo":
		world.ask_fly_solo()             # leave the co-op run (asked first)
		return
	if id == "beacon":
		if can_beacon():
			world._call_trader()
		return
	if id == "fold" and _coop():
		if can_fold():
			world.link.vote("fold")
		return
	if id == "fold":
		if can_fold():
			var cb: Callable = on_fold
			if cb.is_valid():
				cb.call()
		return
	if id.begins_with("shut/"):
		# a stop on a ring your tank can't reach yet: S.A.R.A. says so (30 Nov)
		if moving == 0.0:
			world.out_of_range(int(id.get_slice("/", 1)))
		return
	if id.begins_with("stop/"):
		# free flight: click a linked stop to pick it, click it again (or Jump, or E) to go
		var i: int = int(id.get_slice("/", 1))
		if _coop():
			if moving == 0.0 and (free or (i == next_index() and show_route)):
				if free:
					target = i
				world.link.vote("stop/%d" % i)
			return
		if target == i:
			jump()
		else:
			target = i
			world.sfx("click", 1.3, -6.0)
		return
	if id == "jump" or id == "stop":
		if _coop():
			if _vote_target() >= 0 and moving == 0.0 and show_route:
				world.link.vote("stop/%d" % _vote_target())
			return
		jump()


# ---------------------------------------------------------------- drawing

# A filled diamond (the stops; no circles on this map), and a diamond outline round one.
func _diamond(c: Vector2, r: float, col: Color) -> void:
	screen.polygon(PackedVector2Array([c + Vector2(0, -r), c + Vector2(r, 0), c + Vector2(0, r), c + Vector2(-r, 0)]), col)


func _diamond_ring(c: Vector2, r: float, col: Color, thick: float = 1.0) -> void:
	var pts := [c + Vector2(0, -r), c + Vector2(r, 0), c + Vector2(0, r), c + Vector2(-r, 0)]
	for k in 4:
		screen.line(pts[k], pts[(k + 1) % 4], col, thick)


# A segmented line, FTL-style (30 Nov, Zachary: "segmated lines like FTL for jumping to each point"): dashes of
# `dash` px with `gap` px between, trimmed back `trim` px at both ends so it stops short of the stops' diamonds.
# `march` (0..1) slides the dashes along from a toward b, so the routes you can take crawl out from your ship.
const JUMP_GREEN := Color("72d46a")
func _dashed(a: Vector2, b: Vector2, col: Color, thick: float = 1.5, dash: float = 4.0, gap: float = 3.0,
		trim: float = 8.0, march: float = 0.0) -> void:
	var length: float = a.distance_to(b) - 2.0 * trim
	if length <= 1.0:
		return
	var dir: Vector2 = (b - a).normalized()
	var start: Vector2 = a + dir * trim
	var step: float = dash + gap
	var d: float = fposmod(march, 1.0) * step - step
	while d < length:
		var from: float = maxf(d, 0.0)
		var to: float = minf(d + dash, length)
		if to > from:
			screen.line((start + dir * from).round(), (start + dir * to).round(), col, thick)
		d += step


func _loop(points: Array, col: Color, thick: float = 1.0) -> void:
	for k in points.size():
		screen.line(_at(points[k]), _at(points[(k + 1) % points.size()]), col, thick)


func _hexagon(c: Vector2, r: float) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for k in 6:
		pts.append(c + Vector2.from_angle(deg_to_rad(60.0 * k)) * r)
	return pts


func _layout() -> void:
	var pg: Vector2 = screen.page
	MAP_WIN = Rect2(12, 46, pg.x - 24.0 - 241.0, pg.y - 96.0)
	CENTER = MAP_WIN.get_center().round()
	var edge: float = (ShipData.MAP_EDGE[0] as Vector2).length()
	zoom = minf(MAP_WIN.size.x / (2.0 * edge + 24.0), MAP_WIN.size.y / (1.732 * edge + 24.0))


func _paint() -> void:
	var s := screen
	_layout()
	s.case_fill("Jump map")
	s.scope(MAP_WIN, 3)
	# the zones, the dashed lines where two meet, and the big hexagon's rim
	for k in ShipData.ZONES.size():
		var pts := PackedVector2Array()
		for p in ShipData.MAP_ZONES[k]:
			pts.append(_at(p))
		s.polygon(pts, Color(ShipData.ZONES[k]["color"], 0.72))
	# the borders as dark dashes (30 Nov, Zachary: a different colour from the white jump routes)
	for border in ShipData.MAP_BORDERS:
		for i in range(1, border.size() - 1):
			var a: Vector2 = border[i]
			var b: Vector2 = border[i + 1]
			if not Geometry2D.is_point_in_polygon(a, PackedVector2Array(ShipData.MAP_EDGE)):
				break
			if not Geometry2D.is_point_in_polygon(b, PackedVector2Array(ShipData.MAP_EDGE)):
				b = b.normalized() * ShipData.map_ray(ShipData.MAP_EDGE, rad_to_deg(b.angle()))
			var dashes: int = maxi(1, int(_at(a).distance_to(_at(b)) / 5.6))
			for j in dashes:
				s.line(_at(a.lerp(b, float(j) / dashes)), _at(a.lerp(b, (j + 0.55) / dashes)), Color(0.07, 0.09, 0.1, 0.78), 1.6)
	_loop(ShipData.MAP_EDGE, Color(0.78, 0.82, 0.77, 0.67), 1.2)
	s.polygon(_hexagon(CENTER, 20.0 * zoom), Color("3d4946"))
	# (30 Nov, Zachary: no ring outlines; the rings still place the stops. A shut ring shows only as dim stops, and
	# clicking one says why you can't go yet.)
	for k in ShipData.ZONES.size():
		var z: Dictionary = ShipData.ZONES[k]
		var mid: float = 270.0 + 90.0 * k
		var rim: Vector2 = _at(Vector2.from_angle(deg_to_rad(mid)) * (ShipData.map_ray(ShipData.MAP_EDGE, mid) - 13.0))
		var label: String = str(z["name"]).to_upper()
		var half: float = s.width(label, "micro") / 2.0
		var x: float = clampf(rim.x, MAP_WIN.position.x + 10.0 + half, MAP_WIN.end.x - 10.0 - half)
		s.text_center(x, rim.y - 6.0, label, "micro", z["text"])
	# the other stops: not on this route (on a free flight, only the shut rings further out)
	for d in dots:
		var p: Vector2 = _at(ShipData.map_point(float(d[1]), int(d[0]), float(d[2])))
		if free:
			if int(d[0]) > max_ring:
				var shut := Rect2(p - Vector2(7, 7), Vector2(14, 14))
				var pointed: bool = moving == 0.0 and s.hovering(shut)
				_diamond(p, 3.2 if pointed else 2.4, Color(0.5, 0.53, 0.52) if pointed else Color(0.32, 0.35, 0.35))
				if moving == 0.0:
					s.hit("shut/%d" % int(d[0]), shut)
				if pointed:
					s.text_center(p.x, p.y - 16.0, "RING %d  -  OUT OF RANGE" % int(d[0]), "micro", Color("c9c3b3"))
			continue
		var near := false
		for i in range(route.size()):
			if stop_pos(i).distance_to(p) < 12.0:
				near = true
		if not near:
			_diamond(p, 3.0, Color(0.42, 0.46, 0.45))
	# the Landing
	s.polygon(_hexagon(CENTER, 9.0), Color("f0f0f0"))
	s.polygon(_hexagon(CENTER, 8.0), Color("64b4ff"))
	s.text_center(CENTER.x, CENTER.y - 8.0, "EL", "micro", Color("14203c"))
	var n: int = next_index()
	if free:
		_paint_free()
	elif show_route:
		# the set route: legs flown in faint grey dashes, the next leg in marching green, the rest dim green
		var prev: Vector2 = CENTER
		for i in range(route.size()):
			var here: Vector2 = stop_pos(i)
			if i <= at:
				_dashed(prev, here, Color(0.7, 0.74, 0.7, 0.45), 1.0, 3.0, 3.0, 7.0)
			elif i == n and moving == 0.0:
				_dashed(prev, here, JUMP_GREEN, 1.5, 4.0, 3.0, 8.0, pulse * 0.8)
			else:
				_dashed(prev, here, Color(JUMP_GREEN, 0.35), 1.0, 3.0, 4.0, 8.0)
			prev = here
		for i in range(route.size()):
			var stop: Dictionary = route[i]
			var kind: Dictionary = ShipData.STOP_KINDS[stop["kind"]]
			var here: Vector2 = stop_pos(i)
			var rad: float = 7.5 if str(stop["kind"]) == "special" else 6.0
			_diamond(here, rad + 1.0, Color("20262a"))
			_diamond(here, rad, kind["color"] if i > at else Color(kind["color"]).darkened(0.4))
			if i == n and moving == 0.0:
				_diamond_ring(here, rad + 4.0 + sin(pulse * 5.0), GOLD, 1.5)
				s.hit("stop", Rect2(here - Vector2(10, 10), Vector2(20, 20)))
				if s.hovering(Rect2(here - Vector2(10, 10), Vector2(20, 20))) and can_jump():
					_diamond_ring(here, rad + 7.5, Color("fff6ea"))
			s.text_center(here.x, here.y - rad - 13.0, str(stop["name"]).to_upper(), "micro", NAME_ON_MAP if i > at else Color("8f9c8a"))
	# your ship
	var ship: Vector2 = stop_pos(at)
	if moving > 0.0:
		ship = stop_pos(at).lerp(stop_pos(move_index), clampf(moving, 0.0, 1.0))
	var facing: Vector2 = (stop_pos(n) - ship).normalized() if n >= 0 else Vector2.RIGHT
	if facing == Vector2.ZERO:
		facing = Vector2.RIGHT
	var side := Vector2(-facing.y, facing.x)
	s.polygon(PackedVector2Array([ship + facing * 8.0, ship - facing * 5.0 + side * 5.0, ship - facing * 5.0 - side * 5.0]), Color("ff8c28"))
	_paint_side(n)


# A free flight: every link drawn faintly, the ones from where you are in gold; the stops you can reach pulse, the
# one you've picked has a white ring; stops you've been to are dimmed. Names show for the picked or pointed-at stop.
func _paint_free() -> void:
	var s := screen
	var reach: Array = linked()
	# every jump on the map as a white segmented line, so you can plan a route (30 Nov, Zachary, after FTL's beacon
	# map); the jumps you can make from here in green, crawling out from your ship, brighter and thicker for the one
	# pointed at or picked
	for i in range(route.size()):
		for j in route[i]["links"]:
			if int(j) > i and not (i == at and reach.has(int(j))) and not (int(j) == at and reach.has(i)):
				_dashed(stop_pos(i), stop_pos(int(j)), Color(0.94, 0.93, 0.9, 0.62), 1.5, 4.0, 3.0, 8.0)
	if moving == 0.0:
		for i in reach:
			var to: Vector2 = stop_pos(int(i))
			var hot_line: bool = int(i) == target or s.hovering(Rect2(to - Vector2(9, 9), Vector2(18, 18)))
			if bool(route[int(i)].get("seen", false)):
				# been there already (30 Nov, Zachary: dark, so you don't jump back by accident): a dim grey line
				_dashed(stop_pos(at), to, Color(0.6, 0.62, 0.6, 0.75 if hot_line else 0.4), 1.5 if hot_line else 1.0,
						4.0, 3.0, 8.0)
				continue
			_dashed(stop_pos(at), to, JUMP_GREEN if hot_line else Color(JUMP_GREEN, 0.7), 2.0 if hot_line else 1.5,
					4.0, 3.0, 8.0, pulse * 0.8)
	else:
		_dashed(stop_pos(at), stop_pos(move_index), Color(JUMP_GREEN, 0.5), 1.0, 4.0, 3.0, 8.0)
	var named := -1
	for i in range(route.size()):
		var stop: Dictionary = route[i]
		var kind: Dictionary = ShipData.STOP_KINDS[stop["kind"]]
		var here: Vector2 = stop_pos(i)
		var rad: float = 7.5 if str(stop["kind"]) == "special" else 5.6
		var col: Color = kind["color"]
		var seen: bool = bool(stop.get("seen", false)) and i != at
		if seen:
			col = col.darkened(0.7)      # been there: dark, no pulse
		if str(stop["kind"]) == "cache":
			KitCacheArt.draw_marker(s, here, roundi(pulse * 1000.0), bool(stop.get("seen", false)))
		else:
			_diamond(here, rad + 1.0, Color("20262a"))
			_diamond(here, rad, col)
		var hot := Rect2(here - Vector2(9, 9), Vector2(18, 18))
		if reach.has(i) and moving == 0.0:
			if seen:
				_diamond_ring(here, rad + 4.0, Color(0.55, 0.57, 0.55, 0.6), 1.0)
			else:
				_diamond_ring(here, rad + 4.0 + sin(pulse * 5.0), GOLD, 1.5)
			s.hit("stop/%d" % i, hot)
			if s.hovering(hot):
				named = i
		if i == target:
			_diamond_ring(here, rad + 7.5, Color("fff6ea"), 1.5)
		if _coop() and world.link.partner_vote() == "stop/%d" % i:
			_diamond_ring(here, rad + 10.5, world.link.partner_colour, 2.0)     # your partner's vote
	_paint_tags([target, named])
	for i in [target, named]:
		if i >= 0:
			var here2: Vector2 = stop_pos(i)
			# above the stop, or below it when that would sit on the Landing
			var y: float = here2.y - 23.0 if here2.distance_to(CENTER) > 40.0 * zoom else here2.y + 12.0
			var been2: bool = bool(route[i].get("seen", false)) and i != at
			s.text_center(here2.x, y, str(route[i]["name"]).to_upper() + ("  -  VISITED" if been2 else ""), "micro",
					Color("9a9a90") if been2 else NAME_ON_MAP)
	if _coop():
		world.link.draw_cursor(s)


# What every stop that isn't a plain beacon is, written under it without hovering (30 Nov, Zachary: "distress and
# shop on the jumps should be labeled without mouse hovering so we can plan routes"), in the stop's colour on a dark
# plate, like FTL's map. Under the stop, or over it when that would sit on another label; a stop you've been to is
# grey. The picked or pointed-at stop shows its full name instead.
const STOP_TAGS := {"distress": "DISTRESS", "store": "STORE", "nest": "NEST", "ooma": "OOMA", "wreck": "WRECK",
	"quiet": "QUIET", "contract": "WANTED", "cache": "CACHE", "storm": "STORM", "tidelight": "TIDELIGHT", "special": "SPECIAL",
	"quest": "QUEST"}


func _paint_tags(skip: Array) -> void:
	var s := screen
	var taken: Array = []
	for id in skip:
		if id >= 0 and str(route[id]["kind"]) == "cache":
			var seen_cache: bool = bool(route[id].get("seen", false)) and id != at
			var caption := str(route[id]["name"]).to_upper() + ("  -  VISITED" if seen_cache else "")
			var p: Vector2 = stop_pos(id)
			var y := p.y - 23.0 if p.distance_to(CENTER) > 40.0 * zoom else p.y + 12.0
			var w: float = s.width(caption, "micro") + 4.0
			var bounds := Rect2(roundf(p.x - w * 0.5), roundf(y), w, 11.0)
			taken.append(bounds)
			s.rect(bounds, Color(0.08, 0.09, 0.1, 0.90))
			break
	for i in range(route.size()):
		var stop: Dictionary = route[i]
		var kind_id: String = str(stop["kind"])
		if not STOP_TAGS.has(kind_id) or skip.has(i):
			continue
		var tag: String = STOP_TAGS[kind_id]
		var here: Vector2 = stop_pos(i)
		var w: float = s.width(tag, "micro") + 4.0
		var rad: float = 7.5 if kind_id == "special" else 5.6
		var plate := Rect2()
		for y in [here.y + rad + 2.0, here.y - rad - 11.0]:
			var r := Rect2(roundf(here.x - w / 2.0), roundf(y), roundf(w), 9.0)
			var clear := true
			for o in taken:
				if (o as Rect2).intersects(r):
					clear = false
					break
			if clear:
				plate = r
				break
		if plate.size == Vector2.ZERO:
			continue
		taken.append(plate)
		var been: bool = bool(stop.get("seen", false)) and i != at
		s.rect(plate, Color(0.08, 0.09, 0.1, 0.82))
		s.text_center(here.x, plate.position.y - 1.0, tag, "micro",
				Color("6f736c") if been else Color(ShipData.STOP_KINDS[kind_id]["color"]))


func _paint_side(n: int) -> void:
	var s := screen
	s.shift(Vector2(s.page.x - 12.0 - 715.0, -6.0))   # the side column, as designed, against the right edge
	# the next stop
	var box := Rect2(480, 52, 235, 120)
	s.panel(box, "map", "Next stop")
	if free and n < 0:
		s.text(488, 80, "Pick a stop with a gold ring." if not linked().is_empty() else "Nowhere left to jump.", "label", MUTED)
	elif show_route and n >= 0:
		var stop: Dictionary = route[n]
		var kind: Dictionary = ShipData.STOP_KINDS[stop["kind"]]
		s.text_fit(488, 78, 219, str(stop["name"]), "mid", INK)
		var is_cache: bool = str(stop["kind"]) == "cache"
		if is_cache:
			KitCacheArt.draw_marker(s, Vector2(495, 107), roundi(pulse * 1000.0), bool(stop.get("seen", false)))
		else:
			_diamond(Vector2(491.5, 106.5), 5.0, Color("20262a"))
			_diamond(Vector2(491.5, 106.5), 4.0, kind["color"])
		var zone: Dictionary = ShipData.ZONES[ShipData.stop_zone_index(stop)]
		var been: String = "  (BEEN HERE)" if bool(stop.get("seen", false)) else ""
		if is_cache:
			var status := "SALVAGED" if bool(stop.get("seen", false)) else "CACHE"
			s.text_fit(506, 102, 201, "RING %d  %s  %s" % [int(stop["ring"]), str(zone["name"]).to_upper(), status], "micro", MUTED)
		else:
			s.text_fit(499, 102, 208, "%s, %s, RING %d%s" % [str(kind["label"]).to_upper(), str(zone["name"]).to_upper(), int(stop["ring"]), been], "micro", MUTED)
		var lines: Array = s.wrap_lines(str(stop["about"]), 219, "label")
		for i in range(mini(3, lines.size())):
			s.text(488, 117 + i * 15, lines[i], "label", INK)
	elif not show_route:
		s.text(488, 80, "Listening...", "label", MUTED)
	else:
		s.text(488, 80, "Journey's end.", "label", MUTED)
	# your ship's stores, and the key
	var ship_box := Rect2(480, 176, 235, 110)
	s.panel(ship_box, "bolt", "Ship")
	var full: int = world._hull_max()
	s.text(488, 203, "FUEL %d" % int(world.fuel), "micro", INK if int(world.fuel) > 0 else ShipScreen.PIP_RED)
	s.text(600, 203, "HULL %d / %d" % [int(world.ship_hull), full], "micro", INK if int(world.ship_hull) * 3 > full else ShipScreen.PIP_RED)
	s.text(488, 217, "MISSILES %d" % int(world.missiles), "micro", INK)
	s.text(600, 217, "PARTS %d" % int(world.drone_parts), "micro", INK)
	if has_beacon():
		# the scrip moves up beside the fuel, to make room for Bram's beacon (his 8)
		s.text(532, 203, "SCRIP %d" % int(world.credits), "micro", INK)
		s.button("beacon", Rect2(488, 227, 108, 18), "Ollo trader" if trader_here() else "Call trader: 1 fuel", false, "micro", can_beacon())
	else:
		s.text(488, 231, "SCRIP %d" % int(world.credits), "micro", INK)
	# FTL's Ship button (Zachary, 30 Nov: "in the run you should be able to upgrade ship like in FTL when at an empty
	# beacon or after a fight"): the upgrade screen, with what you carry, whenever you're on the map between stops.
	# On the story flights too (it was free flights only).
	s.button("refit", Rect2(600, 227, 108, 18), "Upgrade ship", false, "micro", moving == 0.0)
	for i in range(KEY_KINDS.size()):
		var kind2: Dictionary = ShipData.STOP_KINDS[KEY_KINDS[i]]
		var x: float = 488.0 + (i % 2) * 110.0
		var y: float = 252.0 + floorf(i / 2.0) * 14.0
		_diamond(Vector2(x + 3.5, y + 5.5), 5.0, Color("20262a"))
		_diamond(Vector2(x + 3.5, y + 5.5), 4.0, kind2["color"])
		s.text(x + 11, y + 1, str(kind2["label"]), "micro", MUTED)
	# the buttons
	var can: bool = can_jump()
	s.button("jump", Rect2(480, 292, 115, 26), "Jump (1 fuel)", can, "label", can)
	s.button("fold", Rect2(600, 292, 115, 26), "Fold home", false, "label", can_fold())
	# the flight
	var flight := Rect2(480, 324, 235, 58)
	s.panel(flight, "mark", title if title != "" else "Free flight")
	if free:
		s.text(488, 352, "DAY %d   JUMPS %d   RINGS 1-%d OPEN" % [int(world.day), jumps, max_ring], "micro", MUTED)
		if _coop():
			# co-op: leave your partner and fly the rest of the run alone (no more votes)
			s.button("solo", Rect2(488, 362, 100, 16), "Fly solo", false, "micro", moving == 0.0)
	elif route.size() > 0:
		s.text(488, 352, "STOP %d OF %d" % [clampi(at + 1, 0, route.size()), route.size()], "micro", MUTED)
		s.pips(560, 352, route.size(), at + 1, 9.0, 7.0, 3.0)
	var hint := "Click the stop with the gold ring to jump to it."
	if free:
		hint = "Click a gold-ringed stop to pick it, again (or Jump) to go. Fold home ends the run."
		if int(world.fuel) <= 0:
			hint = "Out of fuel. Fold home to end the run."
		if _coop():
			hint = "Co-op: click a stop to vote for it. You jump once you both pick the same one."
			if world.link.apart:
				hint = "You've come apart. Pick the next stop together and you meet up there."
			elif int(world.fuel) <= 0:
				hint = "Out of fuel: you ride your partner's fold wake while they have some."
	elif _coop():
		hint = "Together: click the stop with the gold ring to vote for it. You jump once you both have."
	if not show_route:
		hint = "S.A.R.A. is calling."
	elif n < 0:
		hint = "The route is done."
	elif moving > 0.0:
		hint = "Jumping..."
	if title != "":
		hint += "   Fold home: not on this flight."
	s.shift(s.bottom_left())
	s.status(hint)
	s.shift(s.bottom_right())
	s.solid_button("jump", Rect2(625, 388, 82, 22), "Jump", can)
	s.shift(Vector2.ZERO)
